-- ============================================================
-- Migration 009: Payments, Bank Accounts, Refunds
-- Tour Booking System
--
-- Tables:
--   bank_accounts           — บัญชีธนาคารบริษัท (master)
--   payments                — รายการชำระเงิน (FK → bookings)
--   slip_verification_logs  — log ผล verify สลิป (FK → payments)
--   refund_requests         — คำขอคืนเงิน (FK → bookings, payments)
--
-- ลำดับ: รันหลัง 008_bookings.sql
-- ============================================================

-- ============================================================
-- 1. BANK_ACCOUNTS (บัญชีธนาคารบริษัท — สำหรับแสดงหน้าชำระเงิน)
-- ============================================================
CREATE TABLE IF NOT EXISTS bank_accounts (
  id               UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  bank_name        TEXT        NOT NULL,   -- "กสิกรไทย", "ไทยพาณิชย์"
  bank_code        TEXT        NOT NULL,   -- "KBANK", "SCB", "BBL"
  account_number   TEXT        NOT NULL,
  account_name     TEXT        NOT NULL,
  promptpay_id     TEXT,                   -- เบอร์โทร หรือ Tax ID
  promptpay_type   TEXT        CHECK (promptpay_type IN ('phone','tax_id')),
  is_primary       BOOLEAN     NOT NULL DEFAULT false,
  is_active        BOOLEAN     NOT NULL DEFAULT true,
  created_at       TIMESTAMPTZ NOT NULL DEFAULT now(),

  CONSTRAINT chk_bank_accounts_promptpay CHECK (
    (promptpay_id IS NULL AND promptpay_type IS NULL) OR
    (promptpay_id IS NOT NULL AND promptpay_type IS NOT NULL)
  )
);

CREATE INDEX IF NOT EXISTS idx_bank_accounts_is_active ON bank_accounts(is_active);

-- ============================================================
-- 2. PAYMENTS (รายการชำระเงิน)
-- ============================================================
CREATE TABLE IF NOT EXISTS payments (
  id                  UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  booking_id          UUID        NOT NULL REFERENCES bookings(id) ON DELETE RESTRICT,
  payment_ref         TEXT        UNIQUE NOT NULL,
                      -- format: PAY-YYYYMMDD-XXXXX

  -- ── จำนวนเงินและประเภท ────────────────────────────────────
  amount              NUMERIC(10,2) NOT NULL CHECK (amount > 0),
  payment_type        TEXT        NOT NULL
                      CHECK (payment_type IN ('deposit','remaining','full')),
                      -- deposit = มัดจำ, remaining = ส่วนที่เหลือ, full = จ่ายครบครั้งเดียว
  payment_method      TEXT        NOT NULL
                      CHECK (payment_method IN ('promptpay_qr','bank_transfer')),

  -- ── สถานะ ─────────────────────────────────────────────────
  status              TEXT        NOT NULL DEFAULT 'pending'
                      CHECK (status IN (
                        'pending',          -- รอลูกค้าอัปโหลดสลิป
                        'verifying',        -- อยู่ระหว่าง verify (auto หรือ manual)
                        'auto_approved',    -- Slip2Go ยืนยันผ่านอัตโนมัติ
                        'pending_review',   -- รอ Finance review (auto verify ไม่ผ่าน)
                        'success',          -- Finance อนุมัติแล้ว
                        'rejected',         -- ปฏิเสธ
                        'expired'           -- QR หมดอายุ / ไม่จ่ายในเวลา
                      )),

  -- ── สลิป ──────────────────────────────────────────────────
  slip_url            TEXT,                   -- Supabase Storage URL ของสลิป
  slip_uploaded_at    TIMESTAMPTZ,

  -- ── QR PromptPay (จาก Slip2Go API) ───────────────────────
  qr_payload          TEXT,                   -- QR data string
  qr_image_url        TEXT,                   -- QR image URL
  qr_expired_at       TIMESTAMPTZ,

  -- ── ผลยืนยันสลิป ──────────────────────────────────────────
  verified_amount     NUMERIC(10,2),          -- จำนวนเงินจริงจาก Slip2Go
  transaction_ref     TEXT        UNIQUE,     -- เลขอ้างอิงธนาคาร (ป้องกันซ้ำ)
  sender_bank         TEXT,
  sender_name         TEXT,

  -- ── การ approve โดย Finance ───────────────────────────────
  verified_by         UUID        REFERENCES profiles(id) ON DELETE SET NULL,
  verified_at         TIMESTAMPTZ,
  rejection_reason    TEXT,

  -- ── Timestamps ────────────────────────────────────────────
  created_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at          TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_payments_booking_id    ON payments(booking_id);
CREATE INDEX IF NOT EXISTS idx_payments_status        ON payments(status);
CREATE INDEX IF NOT EXISTS idx_payments_transaction_ref ON payments(transaction_ref) WHERE transaction_ref IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_payments_created_at    ON payments(created_at DESC);

CREATE OR REPLACE TRIGGER payments_updated_at
  BEFORE UPDATE ON payments
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Trigger: auto-generate payment_ref
CREATE OR REPLACE FUNCTION generate_payment_ref()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
  IF NEW.payment_ref IS NULL OR NEW.payment_ref = '' THEN
    NEW.payment_ref := 'PAY-' ||
      TO_CHAR(now(), 'YYYYMMDD') || '-' ||
      UPPER(SUBSTRING(gen_random_uuid()::TEXT, 1, 5));
  END IF;
  RETURN NEW;
END;
$$;

CREATE OR REPLACE TRIGGER payments_generate_ref
  BEFORE INSERT ON payments
  FOR EACH ROW EXECUTE FUNCTION generate_payment_ref();

-- Trigger: อัปเดต booking.status เมื่อ payment success
CREATE OR REPLACE FUNCTION handle_payment_success()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_total_paid    NUMERIC;
  v_booking_total NUMERIC;
BEGIN
  -- เฉพาะเมื่อ status เปลี่ยนเป็น success หรือ auto_approved
  IF NEW.status NOT IN ('success','auto_approved') OR
     OLD.status IN ('success','auto_approved') THEN
    RETURN NEW;
  END IF;

  -- คำนวณยอดที่จ่ายแล้วทั้งหมดของ booking นี้
  SELECT COALESCE(SUM(amount), 0)
  INTO v_total_paid
  FROM payments
  WHERE booking_id = NEW.booking_id
    AND status IN ('success','auto_approved')
    AND id != NEW.id;

  v_total_paid := v_total_paid + NEW.amount;

  -- ดึง total_price ของ booking
  SELECT total_price INTO v_booking_total
  FROM bookings WHERE id = NEW.booking_id;

  -- อัปเดต booking status
  IF v_total_paid >= v_booking_total THEN
    UPDATE bookings SET status = 'fully_paid' WHERE id = NEW.booking_id;
  ELSE
    UPDATE bookings
    SET status = CASE
      WHEN status = 'pending' THEN 'confirmed'   -- จ่ายมัดจำแล้ว
      ELSE 'partially_paid'
    END
    WHERE id = NEW.booking_id AND status IN ('pending','confirmed','partially_paid');
  END IF;

  RETURN NEW;
END;
$$;

CREATE OR REPLACE TRIGGER payments_on_success
  AFTER UPDATE OF status ON payments
  FOR EACH ROW EXECUTE FUNCTION handle_payment_success();

-- ============================================================
-- 3. SLIP_VERIFICATION_LOGS (log ผล verify จาก Slip2Go API)
-- ============================================================
CREATE TABLE IF NOT EXISTS slip_verification_logs (
  id                   UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  payment_id           UUID        NOT NULL REFERENCES payments(id) ON DELETE CASCADE,
  slip2go_response     JSONB       NOT NULL DEFAULT '{}',  -- raw response จาก Slip2Go API
  is_valid             BOOLEAN     NOT NULL,
  amount_matched       BOOLEAN     NOT NULL,
  receiver_matched     BOOLEAN     NOT NULL,
  ref_unique           BOOLEAN     NOT NULL,  -- transaction_ref ไม่ซ้ำกับในระบบ
  verification_method  TEXT        NOT NULL DEFAULT 'auto'
                       CHECK (verification_method IN ('auto','manual')),
  created_at           TIMESTAMPTZ NOT NULL DEFAULT now()
  -- ไม่มี UPDATE/DELETE — เป็น immutable log
);

CREATE INDEX IF NOT EXISTS idx_slip_logs_payment_id ON slip_verification_logs(payment_id);

-- ============================================================
-- 4. REFUND_REQUESTS (คำขอคืนเงิน)
-- ============================================================
CREATE TABLE IF NOT EXISTS refund_requests (
  id                UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  booking_id        UUID        NOT NULL REFERENCES bookings(id) ON DELETE RESTRICT,
  payment_id        UUID        NOT NULL REFERENCES payments(id)  ON DELETE RESTRICT,

  -- ── ประเภทและจำนวน ─────────────────────────────────────────
  refund_type       TEXT        NOT NULL
                    CHECK (refund_type IN ('booking_cancel','equipment_deposit')),
  original_amount   NUMERIC(10,2) NOT NULL CHECK (original_amount > 0),
  refund_amount     NUMERIC(10,2) NOT NULL CHECK (refund_amount >= 0),
  refund_percentage NUMERIC(5,2)  CHECK (refund_percentage BETWEEN 0 AND 100),
  reason            TEXT        NOT NULL,

  -- ── สถานะ ─────────────────────────────────────────────────
  status            TEXT        NOT NULL DEFAULT 'pending'
                    CHECK (status IN ('pending','approved','rejected','completed')),
  approved_by       UUID        REFERENCES profiles(id) ON DELETE SET NULL,
  approved_at       TIMESTAMPTZ,
  rejection_reason  TEXT,

  -- ── ข้อมูลบัญชีลูกค้าที่จะคืนเงินให้ ─────────────────────
  bank_account_info JSONB       NOT NULL DEFAULT '{}',
                    -- { bank_name, account_number, account_name, promptpay_id }

  completed_at      TIMESTAMPTZ,
  created_at        TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at        TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_refund_requests_booking_id ON refund_requests(booking_id);
CREATE INDEX IF NOT EXISTS idx_refund_requests_status     ON refund_requests(status);

CREATE OR REPLACE TRIGGER refund_requests_updated_at
  BEFORE UPDATE ON refund_requests
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================================
-- 5. ENABLE RLS
-- ============================================================
ALTER TABLE bank_accounts          ENABLE ROW LEVEL SECURITY;
ALTER TABLE payments               ENABLE ROW LEVEL SECURITY;
ALTER TABLE slip_verification_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE refund_requests        ENABLE ROW LEVEL SECURITY;

-- ── RLS: bank_accounts ────────────────────────────────────────
-- ลูกค้าดูได้ (ใช้แสดงหน้าชำระเงิน), admin manage ได้
CREATE POLICY "bank_accounts_select" ON bank_accounts
  FOR SELECT USING (is_active = true OR has_permission('admin.system_settings'));

CREATE POLICY "bank_accounts_manage" ON bank_accounts
  FOR ALL USING (has_permission('admin.system_settings'));

-- ── RLS: payments ─────────────────────────────────────────────
-- ลูกค้าดูได้เฉพาะ payments ของตัวเอง
CREATE POLICY "payments_select_own" ON payments
  FOR SELECT USING (
    booking_id IN (SELECT id FROM bookings WHERE user_id = auth.uid())
  );

CREATE POLICY "payments_select_staff" ON payments
  FOR SELECT USING (has_permission('payments.read'));

-- ลูกค้าสร้าง payment + อัปโหลดสลิปของตัวเองได้
CREATE POLICY "payments_insert" ON payments
  FOR INSERT WITH CHECK (
    booking_id IN (SELECT id FROM bookings WHERE user_id = auth.uid())
    OR has_permission('bookings.create')  -- Staff สร้าง walk-in payment
  );

-- เฉพาะลูกค้าอัปโหลดสลิป (slip_url, slip_uploaded_at)
CREATE POLICY "payments_upload_slip" ON payments
  FOR UPDATE
  USING (
    booking_id IN (SELECT id FROM bookings WHERE user_id = auth.uid())
    AND status = 'pending'
  )
  WITH CHECK (
    booking_id IN (SELECT id FROM bookings WHERE user_id = auth.uid())
  );

-- Finance approve/reject
CREATE POLICY "payments_approve" ON payments
  FOR UPDATE
  USING     (has_permission('payments.approve') OR has_permission('payments.reject'))
  WITH CHECK(has_permission('payments.approve') OR has_permission('payments.reject'));

-- ── RLS: slip_verification_logs ───────────────────────────────
CREATE POLICY "slip_logs_select" ON slip_verification_logs
  FOR SELECT USING (has_permission('payments.read'));
-- INSERT เฉพาะจาก Edge Function (service_role) — ไม่มี policy INSERT = deny

-- ── RLS: refund_requests ──────────────────────────────────────
CREATE POLICY "refund_select_own" ON refund_requests
  FOR SELECT USING (
    booking_id IN (SELECT id FROM bookings WHERE user_id = auth.uid())
  );

CREATE POLICY "refund_select_staff" ON refund_requests
  FOR SELECT USING (has_permission('payments.refund') OR has_permission('payments.refund_deposit'));

CREATE POLICY "refund_insert" ON refund_requests
  FOR INSERT WITH CHECK (
    booking_id IN (SELECT id FROM bookings WHERE user_id = auth.uid())
    OR has_permission('bookings.cancel')
  );

CREATE POLICY "refund_approve" ON refund_requests
  FOR UPDATE
  USING     (has_permission('payments.refund') OR has_permission('payments.refund_deposit'))
  WITH CHECK(has_permission('payments.refund') OR has_permission('payments.refund_deposit'));

-- ============================================================
-- 6. AUDIT TRIGGERS
-- ============================================================
CREATE OR REPLACE TRIGGER audit_payments
  AFTER INSERT OR UPDATE OR DELETE ON payments
  FOR EACH ROW EXECUTE FUNCTION log_audit_event();

CREATE OR REPLACE TRIGGER audit_refund_requests
  AFTER INSERT OR UPDATE OR DELETE ON refund_requests
  FOR EACH ROW EXECUTE FUNCTION log_audit_event();
