-- ============================================================
-- Migration 012: Expenses
-- Tour Booking System
--
-- Tables:
--   expenses  — รายจ่ายของพนักงาน (ส่งอนุมัติ Finance)
--
-- ลำดับ: รันหลัง 009_payments.sql
-- ============================================================

CREATE TABLE IF NOT EXISTS expenses (
  id                UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  title             TEXT        NOT NULL,
  category          TEXT        NOT NULL
                    CHECK (category IN (
                      'transport',      -- ค่าเดินทาง
                      'accommodation',  -- ค่าที่พัก
                      'food',           -- ค่าอาหาร
                      'equipment',      -- ค่าอุปกรณ์
                      'marketing',      -- ค่าการตลาด
                      'other'           -- อื่นๆ
                    )),
  amount            NUMERIC(10,2) NOT NULL CHECK (amount > 0),
  paid_method       TEXT        NOT NULL
                    CHECK (paid_method IN (
                      'cash',           -- เงินสด
                      'bank_transfer',  -- โอนเงิน
                      'credit_card',    -- บัตรเครดิต
                      'company_card'    -- บัตรบริษัท
                    )),
  description       TEXT,
  receipt_url       TEXT,               -- Cloudinary URL ใบเสร็จ

  -- ── วันที่เกิดรายจ่าย (ไม่ใช่วันที่บันทึก) ──────────────
  expense_date      DATE        NOT NULL DEFAULT CURRENT_DATE,

  -- ── สถานะ ─────────────────────────────────────────────────
  status            TEXT        NOT NULL DEFAULT 'pending'
                    CHECK (status IN ('pending', 'approved', 'rejected')),

  -- ── ผู้บันทึก + ผู้อนุมัติ ────────────────────────────────
  submitted_by      UUID        NOT NULL REFERENCES profiles(id) ON DELETE RESTRICT,
  approved_by       UUID        REFERENCES profiles(id) ON DELETE SET NULL,
  approved_at       TIMESTAMPTZ,
  rejection_reason  TEXT,

  created_at        TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at        TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_expenses_submitted_by ON expenses(submitted_by);
CREATE INDEX IF NOT EXISTS idx_expenses_status       ON expenses(status);
CREATE INDEX IF NOT EXISTS idx_expenses_expense_date ON expenses(expense_date DESC);
CREATE INDEX IF NOT EXISTS idx_expenses_category     ON expenses(category);

CREATE OR REPLACE TRIGGER expenses_updated_at
  BEFORE UPDATE ON expenses
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================================
-- RLS
-- ============================================================
ALTER TABLE expenses ENABLE ROW LEVEL SECURITY;

-- ดูได้เฉพาะรายจ่ายของตัวเอง (Staff ทั่วไป)
CREATE POLICY "expenses_select_own" ON expenses
  FOR SELECT USING (submitted_by = auth.uid());

-- Finance + Admin ดูทั้งหมดได้
CREATE POLICY "expenses_select_finance" ON expenses
  FOR SELECT USING (has_permission('finance.manage_expense'));

-- เพิ่มรายจ่ายได้ทุกคน (staff ทุกคน)
CREATE POLICY "expenses_insert" ON expenses
  FOR INSERT WITH CHECK (submitted_by = auth.uid());

-- แก้ไขของตัวเองได้เฉพาะตอน pending
CREATE POLICY "expenses_update_own" ON expenses
  FOR UPDATE
  USING (submitted_by = auth.uid() AND status = 'pending')
  WITH CHECK (submitted_by = auth.uid());

-- Finance อนุมัติ/ปฏิเสธได้
CREATE POLICY "expenses_approve" ON expenses
  FOR UPDATE
  USING     (has_permission('finance.manage_expense'))
  WITH CHECK(has_permission('finance.manage_expense'));

-- ============================================================
-- Audit Trigger
-- ============================================================
CREATE OR REPLACE TRIGGER audit_expenses
  AFTER INSERT OR UPDATE OR DELETE ON expenses
  FOR EACH ROW EXECUTE FUNCTION log_audit_event();
