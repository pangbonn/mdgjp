-- ============================================================
-- Migration 008: Bookings, Travelers, Vans, Seat Assignments
-- Tour Booking System
--
-- Tables:
--   bookings         — การจอง (FK → packages, profiles, coupons)
--   travelers        — ผู้เดินทางแต่ละคน (FK → bookings)
--   vans             — รถตู้ (master)
--   trip_vans        — รถที่ใช้แต่ละทริป (FK → packages, vans)
--   seat_assignments — การจัดที่นั่ง (FK → trip_vans, travelers, bookings)
--
-- ลำดับ: รันหลัง 007_tours_packages.sql
-- ============================================================

-- ============================================================
-- 1. BOOKINGS
-- ============================================================
CREATE TABLE IF NOT EXISTS bookings (
  id                    UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  booking_code          TEXT        UNIQUE NOT NULL,
                        -- format: BK-YYYYMMDD-XXXXX (generate ใน application หรือ trigger)

  -- ── ผู้จอง และแพ็คเกจ ─────────────────────────────────────
  user_id               UUID        NOT NULL REFERENCES profiles(id) ON DELETE RESTRICT,
  package_id            UUID        NOT NULL REFERENCES packages(id) ON DELETE RESTRICT,
  coupon_id             UUID        REFERENCES coupons(id) ON DELETE SET NULL,
  created_by            UUID        REFERENCES profiles(id) ON DELETE SET NULL,
                        -- null = ลูกค้าจองเอง, มีค่า = Staff สร้างให้ (walk-in)

  -- ── จำนวนผู้เดินทาง ────────────────────────────────────────
  num_adults            INT         NOT NULL DEFAULT 1 CHECK (num_adults >= 0),
  num_children          INT         NOT NULL DEFAULT 0 CHECK (num_children >= 0),
  num_infants           INT         NOT NULL DEFAULT 0 CHECK (num_infants >= 0),

  -- ── ราคา (snapshot ณ วันจอง — ไม่เปลี่ยนแปลงภายหลัง) ────
  package_price         NUMERIC(10,2) NOT NULL DEFAULT 0,  -- ราคาทัวร์รวม
  equipment_rental_price NUMERIC(10,2) NOT NULL DEFAULT 0, -- ค่าเช่าอุปกรณ์
  equipment_deposit     NUMERIC(10,2) NOT NULL DEFAULT 0,  -- มัดจำอุปกรณ์
  addon_price           NUMERIC(10,2) NOT NULL DEFAULT 0,  -- ค่าเพิ่มเติมอื่น ๆ
  discount_amount       NUMERIC(10,2) NOT NULL DEFAULT 0,  -- ส่วนลดรวม (coupon + promo)
  total_price           NUMERIC(10,2) NOT NULL DEFAULT 0,  -- ยอดสุทธิ

  -- ── สถานะ ─────────────────────────────────────────────────
  status                TEXT        NOT NULL DEFAULT 'pending'
                        CHECK (status IN (
                          'pending',          -- รอชำระมัดจำ
                          'confirmed',        -- ชำระมัดจำแล้ว รอชำระส่วนที่เหลือ
                          'partially_paid',   -- ชำระบางส่วนแล้ว
                          'fully_paid',       -- ชำระครบแล้ว
                          'cancelled',        -- ยกเลิกแล้ว
                          'completed'         -- ทริปเสร็จสิ้น
                        )),

  -- ── หมายเหตุ ──────────────────────────────────────────────
  notes                 TEXT,                -- หมายเหตุลูกค้า
  internal_notes        TEXT,                -- หมายเหตุ staff (ไม่แสดงลูกค้า)
  cancelled_at          TIMESTAMPTZ,
  cancelled_by          UUID        REFERENCES profiles(id) ON DELETE SET NULL,
  cancel_reason         TEXT,

  -- ── Timestamps ────────────────────────────────────────────
  created_at            TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at            TIMESTAMPTZ NOT NULL DEFAULT now(),

  CONSTRAINT chk_bookings_travelers CHECK (num_adults + num_children + num_infants > 0),
  CONSTRAINT chk_bookings_total     CHECK (total_price >= 0)
);

CREATE INDEX IF NOT EXISTS idx_bookings_user_id    ON bookings(user_id);
CREATE INDEX IF NOT EXISTS idx_bookings_package_id ON bookings(package_id);
CREATE INDEX IF NOT EXISTS idx_bookings_status     ON bookings(status);
CREATE INDEX IF NOT EXISTS idx_bookings_created_by ON bookings(created_by) WHERE created_by IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_bookings_created_at ON bookings(created_at DESC);

CREATE OR REPLACE TRIGGER bookings_updated_at
  BEFORE UPDATE ON bookings
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Trigger: ลด available_seats เมื่อ booking confirmed
-- (เรียกด้วย status change → confirmed/fully_paid)
CREATE OR REPLACE FUNCTION handle_booking_status_change()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  -- เมื่อจอง confirmed ครั้งแรก → ลด available_seats
  IF OLD.status = 'pending' AND NEW.status IN ('confirmed','fully_paid') THEN
    UPDATE packages
    SET available_seats = available_seats - (NEW.num_adults + NEW.num_children)
    WHERE id = NEW.package_id;
  END IF;

  -- เมื่อยกเลิก จาก confirmed → คืน available_seats
  IF OLD.status IN ('confirmed','partially_paid','fully_paid') AND NEW.status = 'cancelled' THEN
    UPDATE packages
    SET available_seats = available_seats + (NEW.num_adults + NEW.num_children)
    WHERE id = NEW.package_id;
    -- บันทึกเวลายกเลิก
    NEW.cancelled_at := now();
  END IF;

  RETURN NEW;
END;
$$;

CREATE OR REPLACE TRIGGER bookings_status_change
  BEFORE UPDATE OF status ON bookings
  FOR EACH ROW EXECUTE FUNCTION handle_booking_status_change();

-- Trigger: auto-generate booking_code ถ้าไม่ส่งมา
CREATE OR REPLACE FUNCTION generate_booking_code()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
  IF NEW.booking_code IS NULL OR NEW.booking_code = '' THEN
    NEW.booking_code := 'BK-' ||
      TO_CHAR(now(), 'YYYYMMDD') || '-' ||
      UPPER(SUBSTRING(gen_random_uuid()::TEXT, 1, 5));
  END IF;
  RETURN NEW;
END;
$$;

CREATE OR REPLACE TRIGGER bookings_generate_code
  BEFORE INSERT ON bookings
  FOR EACH ROW EXECUTE FUNCTION generate_booking_code();

-- ============================================================
-- 2. TRAVELERS (ผู้เดินทางแต่ละคนในการจอง)
-- ============================================================
CREATE TABLE IF NOT EXISTS travelers (
  id                       UUID  PRIMARY KEY DEFAULT gen_random_uuid(),
  booking_id               UUID  NOT NULL REFERENCES bookings(id) ON DELETE CASCADE,

  -- ── ข้อมูลส่วนตัว ─────────────────────────────────────────
  title                    TEXT  NOT NULL
                           CHECK (title IN ('นาย','นาง','นางสาว','เด็กชาย','เด็กหญิง','Mr.','Mrs.','Ms.')),
  first_name_th            TEXT  NOT NULL,
  last_name_th             TEXT  NOT NULL,
  first_name_en            TEXT,
  last_name_en             TEXT,
  gender                   TEXT  NOT NULL CHECK (gender IN ('male','female','other')),
  date_of_birth            DATE,
  age_type                 TEXT  NOT NULL CHECK (age_type IN ('adult','child','infant')),

  -- ── เอกสาร ────────────────────────────────────────────────
  id_card_number           TEXT,          -- เลขบัตรประชาชน 13 หลัก
  passport_number          TEXT,          -- เลข Passport
  nationality              TEXT  NOT NULL DEFAULT 'Thai',

  -- ── ข้อมูลติดต่อ ───────────────────────────────────────────
  phone                    TEXT,
  email                    TEXT,

  -- ── ข้อมูลพิเศษ ────────────────────────────────────────────
  special_food             TEXT  NOT NULL DEFAULT 'none'
                           CHECK (special_food IN ('none','vegetarian','vegan','halal','allergy','other')),
  food_allergy_detail      TEXT,          -- รายละเอียดถ้า special_food = 'allergy'
  special_needs            TEXT,          -- ความต้องการพิเศษอื่น ๆ

  -- ── ผู้ติดต่อฉุกเฉิน ──────────────────────────────────────
  emergency_contact_name   TEXT,
  emergency_contact_phone  TEXT,
  emergency_contact_relation TEXT,        -- "คู่สมรส", "พ่อแม่", "เพื่อน"

  created_at               TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_travelers_booking_id ON travelers(booking_id);

-- ============================================================
-- 3. VANS (รถตู้ — master data)
-- ============================================================
CREATE TABLE IF NOT EXISTS vans (
  id            UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  name          TEXT        NOT NULL,             -- "รถตู้ VIP คันที่ 1"
  license_plate TEXT        UNIQUE NOT NULL,      -- ทะเบียนรถ
  total_seats   INT         NOT NULL CHECK (total_seats > 0),
  seat_layout   JSONB       NOT NULL DEFAULT '{}',
                -- { rows: 5, columns: ["A","B","C"], locked: ["1-A"] }
  driver_name   TEXT,
  driver_phone  TEXT,
  is_active     BOOLEAN     NOT NULL DEFAULT true,
  created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE OR REPLACE TRIGGER vans_updated_at
  BEFORE UPDATE ON vans
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================================
-- 4. TRIP_VANS (รถที่ใช้แต่ละทริป)
-- ============================================================
CREATE TABLE IF NOT EXISTS trip_vans (
  id         UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  package_id UUID        NOT NULL REFERENCES packages(id) ON DELETE CASCADE,
  van_id     UUID        NOT NULL REFERENCES vans(id)     ON DELETE RESTRICT,
  guide_id   UUID        REFERENCES profiles(id) ON DELETE SET NULL,
  van_order  INT         NOT NULL DEFAULT 1,  -- ลำดับรถ: คันที่ 1, 2, 3...
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),

  UNIQUE (package_id, van_id)
);

CREATE INDEX IF NOT EXISTS idx_trip_vans_package_id ON trip_vans(package_id);

-- ============================================================
-- 5. SEAT_ASSIGNMENTS (การจัดที่นั่ง)
-- ============================================================
CREATE TABLE IF NOT EXISTS seat_assignments (
  id           UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  trip_van_id  UUID        NOT NULL REFERENCES trip_vans(id)  ON DELETE CASCADE,
  traveler_id  UUID        NOT NULL REFERENCES travelers(id)   ON DELETE CASCADE,
  booking_id   UUID        NOT NULL REFERENCES bookings(id)    ON DELETE CASCADE,
  seat_code    TEXT        NOT NULL,  -- "1-A", "2-B", "3-C"
  seat_row     INT         NOT NULL,
  seat_column  TEXT        NOT NULL,  -- "A", "B", "C"
  is_locked    BOOLEAN     NOT NULL DEFAULT false,  -- ล็อคสำหรับคนขับ/ไกด์
  assigned_by  TEXT        NOT NULL DEFAULT 'customer'
               CHECK (assigned_by IN ('customer','staff','system')),
  created_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at   TIMESTAMPTZ NOT NULL DEFAULT now(),

  UNIQUE (trip_van_id, seat_code)  -- 1 ที่นั่งต่อ 1 รถ ต่อ 1 คน
);

CREATE INDEX IF NOT EXISTS idx_seat_assignments_trip_van_id ON seat_assignments(trip_van_id);
CREATE INDEX IF NOT EXISTS idx_seat_assignments_booking_id  ON seat_assignments(booking_id);
CREATE INDEX IF NOT EXISTS idx_seat_assignments_traveler_id ON seat_assignments(traveler_id);

CREATE OR REPLACE TRIGGER seat_assignments_updated_at
  BEFORE UPDATE ON seat_assignments
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================================
-- 6. ENABLE RLS
-- ============================================================
ALTER TABLE bookings         ENABLE ROW LEVEL SECURITY;
ALTER TABLE travelers        ENABLE ROW LEVEL SECURITY;
ALTER TABLE vans             ENABLE ROW LEVEL SECURITY;
ALTER TABLE trip_vans        ENABLE ROW LEVEL SECURITY;
ALTER TABLE seat_assignments ENABLE ROW LEVEL SECURITY;

-- ── RLS: bookings ─────────────────────────────────────────────
CREATE POLICY "bookings_select_own" ON bookings
  FOR SELECT USING (user_id = auth.uid());

CREATE POLICY "bookings_select_all" ON bookings
  FOR SELECT USING (has_permission('bookings.read'));

CREATE POLICY "bookings_select_own_created" ON bookings
  FOR SELECT USING (
    has_permission('bookings.read_own') AND created_by = auth.uid()
  );

CREATE POLICY "bookings_insert" ON bookings
  FOR INSERT WITH CHECK (
    user_id = auth.uid()                  -- ลูกค้าจองเอง
    OR has_permission('bookings.create')  -- Staff walk-in
  );

CREATE POLICY "bookings_update" ON bookings
  FOR UPDATE
  USING     (has_permission('bookings.update'))
  WITH CHECK(has_permission('bookings.update'));

CREATE POLICY "bookings_cancel" ON bookings
  FOR UPDATE
  USING (
    (user_id = auth.uid() AND status = 'pending')  -- ลูกค้ายกเลิกเองได้เฉพาะ pending
    OR has_permission('bookings.cancel')
  );

-- ── RLS: travelers ────────────────────────────────────────────
-- ลูกค้าดูได้เฉพาะ travelers ของตัวเอง
CREATE POLICY "travelers_select_own" ON travelers
  FOR SELECT USING (
    booking_id IN (SELECT id FROM bookings WHERE user_id = auth.uid())
  );

CREATE POLICY "travelers_select_staff" ON travelers
  FOR SELECT USING (has_permission('bookings.read'));

CREATE POLICY "travelers_insert" ON travelers
  FOR INSERT WITH CHECK (
    booking_id IN (SELECT id FROM bookings WHERE user_id = auth.uid())
    OR has_permission('bookings.create')
  );

CREATE POLICY "travelers_update" ON travelers
  FOR UPDATE
  USING (has_permission('bookings.update'))
  WITH CHECK (has_permission('bookings.update'));

-- ── RLS: vans ─────────────────────────────────────────────────
CREATE POLICY "vans_select" ON vans
  FOR SELECT USING (has_permission('seats.read') OR has_permission('trips.read'));

CREATE POLICY "vans_manage" ON vans
  FOR ALL USING (has_permission('admin.system_settings'));

-- ── RLS: trip_vans ────────────────────────────────────────────
CREATE POLICY "trip_vans_select" ON trip_vans
  FOR SELECT USING (has_permission('seats.read') OR has_permission('trips.read'));

CREATE POLICY "trip_vans_manage" ON trip_vans
  FOR ALL USING (has_permission('seats.assign_admin'));

-- ── RLS: seat_assignments ─────────────────────────────────────
CREATE POLICY "seat_assignments_select" ON seat_assignments
  FOR SELECT USING (
    booking_id IN (SELECT id FROM bookings WHERE user_id = auth.uid())
    OR has_permission('seats.read')
  );

CREATE POLICY "seat_assignments_insert" ON seat_assignments
  FOR INSERT WITH CHECK (
    booking_id IN (SELECT id FROM bookings WHERE user_id = auth.uid())
    OR has_permission('seats.assign_admin')
  );

CREATE POLICY "seat_assignments_update" ON seat_assignments
  FOR UPDATE
  USING     (has_permission('seats.assign_admin'))
  WITH CHECK(has_permission('seats.assign_admin'));

CREATE POLICY "seat_assignments_delete" ON seat_assignments
  FOR DELETE USING (
    booking_id IN (SELECT id FROM bookings WHERE user_id = auth.uid())
    OR has_permission('seats.assign_admin')
  );

-- ============================================================
-- 7. AUDIT TRIGGERS
-- ============================================================
CREATE OR REPLACE TRIGGER audit_bookings
  AFTER INSERT OR UPDATE OR DELETE ON bookings
  FOR EACH ROW EXECUTE FUNCTION log_audit_event();
