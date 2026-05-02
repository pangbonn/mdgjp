-- ============================================================
-- Migration 007: Tours, Packages, Coupons
-- Tour Booking System
--
-- Tables:
--   tours            — ข้อมูลทัวร์ (master)
--   packages         — แพ็คเกจ/รอบเดินทาง (FK → tours)
--   coupons          — โค้ดส่วนลด (FK ถูกอ้างอิงใน bookings)
--   tour_equipments  — อุปกรณ์แนะนำต่อทัวร์ (FK → tours, equipments*)
--
-- *หมายเหตุ: tour_equipments FK → equipments สร้างหลัง Equipment Module migration
--   ถ้ายังไม่มี equipments table ให้ข้าม tour_equipments ไปก่อน
--
-- ลำดับ: รันหลัง 006_rls_policies.sql
-- ============================================================

-- ============================================================
-- 1. TOURS
-- ============================================================
CREATE TABLE IF NOT EXISTS tours (
  id               UUID        PRIMARY KEY DEFAULT gen_random_uuid(),

  -- ── เนื้อหา ──────────────────────────────────────────────
  title_th         TEXT        NOT NULL,
  title_en         TEXT,
  description_th   TEXT,
  description_en   TEXT,
  highlights       TEXT,                        -- จุดเด่น (plain text หรือ markdown)

  -- ── ข้อมูลทัวร์ ───────────────────────────────────────────
  location         TEXT        NOT NULL,        -- "ภูเก็ต", "เชียงใหม่", "ญี่ปุ่น"
  duration_days    INT         NOT NULL CHECK (duration_days >= 1),
  duration_nights  INT         NOT NULL DEFAULT 0 CHECK (duration_nights >= 0),
  category         TEXT        NOT NULL DEFAULT 'other'
                   CHECK (category IN ('nature','culture','adventure','family','luxury','cruise','other')),

  -- ── รูปภาพ ────────────────────────────────────────────────
  cover_image_url  TEXT,
  gallery_urls     JSONB       NOT NULL DEFAULT '[]',   -- ["url1","url2",...]

  -- ── เงื่อนไข ──────────────────────────────────────────────
  min_age          INT         CHECK (min_age >= 0),    -- null = ไม่จำกัด
  max_age          INT         CHECK (max_age >= 0),
  conditions       JSONB       NOT NULL DEFAULT '{}',   -- {"require_passport": true, ...}

  -- ── สถานะ ─────────────────────────────────────────────────
  is_active        BOOLEAN     NOT NULL DEFAULT true,

  -- ── Timestamps ────────────────────────────────────────────
  created_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at       TIMESTAMPTZ NOT NULL DEFAULT now(),

  CONSTRAINT chk_tours_age CHECK (min_age IS NULL OR max_age IS NULL OR min_age <= max_age)
);

CREATE INDEX IF NOT EXISTS idx_tours_is_active  ON tours(is_active);
CREATE INDEX IF NOT EXISTS idx_tours_category   ON tours(category);
CREATE INDEX IF NOT EXISTS idx_tours_location   ON tours(location);

CREATE OR REPLACE TRIGGER tours_updated_at
  BEFORE UPDATE ON tours
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================================
-- 2. PACKAGES (รอบเดินทาง)
-- ============================================================
CREATE TABLE IF NOT EXISTS packages (
  id                   UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  tour_id              UUID        NOT NULL REFERENCES tours(id) ON DELETE RESTRICT,

  -- ── ชื่อและวันเดินทาง ─────────────────────────────────────
  name                 TEXT        NOT NULL,             -- "Standard", "Premium", "VIP"
  departure_date       DATE        NOT NULL,
  return_date          DATE        NOT NULL,

  -- ── ราคา ──────────────────────────────────────────────────
  price_adult          NUMERIC(10,2) NOT NULL CHECK (price_adult >= 0),
  price_child          NUMERIC(10,2) NOT NULL DEFAULT 0  CHECK (price_child >= 0),
  price_infant         NUMERIC(10,2) NOT NULL DEFAULT 0  CHECK (price_infant >= 0),

  -- ── ที่นั่ง ────────────────────────────────────────────────
  total_seats          INT         NOT NULL CHECK (total_seats > 0),
  available_seats      INT         NOT NULL CHECK (available_seats >= 0),

  -- ── รายละเอียดแพ็คเกจ ─────────────────────────────────────
  inclusions           JSONB       NOT NULL DEFAULT '[]',  -- ["อาหาร 3 มื้อ","โรงแรม 4 ดาว"]
  exclusions           JSONB       NOT NULL DEFAULT '[]',  -- ["ตั๋วเครื่องบิน","ทิปไกด์"]
  itinerary            JSONB       NOT NULL DEFAULT '[]',  -- [{day:1, title:..., activities:[...]}]
  hotel_info           TEXT,                               -- ชื่อโรงแรม / ระดับดาว

  -- ── ส่วนลด early bird ─────────────────────────────────────
  early_bird_discount  NUMERIC(5,2),   -- % ส่วนลด (null = ไม่มี)
  early_bird_deadline  DATE,           -- วันสุดท้ายที่ได้ราคา early bird

  -- ── สถานะ ─────────────────────────────────────────────────
  status               TEXT        NOT NULL DEFAULT 'open'
                       CHECK (status IN ('open','full','closed','cancelled')),

  -- ── Timestamps ────────────────────────────────────────────
  created_at           TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at           TIMESTAMPTZ NOT NULL DEFAULT now(),

  CONSTRAINT chk_packages_dates        CHECK (return_date >= departure_date),
  CONSTRAINT chk_packages_seats        CHECK (available_seats <= total_seats),
  CONSTRAINT chk_packages_early_bird   CHECK (
    (early_bird_discount IS NULL AND early_bird_deadline IS NULL) OR
    (early_bird_discount IS NOT NULL AND early_bird_deadline IS NOT NULL)
  )
);

CREATE INDEX IF NOT EXISTS idx_packages_tour_id        ON packages(tour_id);
CREATE INDEX IF NOT EXISTS idx_packages_status         ON packages(status);
CREATE INDEX IF NOT EXISTS idx_packages_departure_date ON packages(departure_date);

CREATE OR REPLACE TRIGGER packages_updated_at
  BEFORE UPDATE ON packages
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Trigger: auto-update status เป็น 'full' เมื่อ available_seats = 0
CREATE OR REPLACE FUNCTION update_package_status()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
  IF NEW.available_seats = 0 AND NEW.status = 'open' THEN
    NEW.status := 'full';
  ELSIF NEW.available_seats > 0 AND NEW.status = 'full' THEN
    NEW.status := 'open';
  END IF;
  RETURN NEW;
END;
$$;

CREATE OR REPLACE TRIGGER packages_auto_status
  BEFORE UPDATE OF available_seats ON packages
  FOR EACH ROW EXECUTE FUNCTION update_package_status();

-- ============================================================
-- 3. COUPONS (โค้ดส่วนลด)
-- ============================================================
CREATE TABLE IF NOT EXISTS coupons (
  id                UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  code              TEXT        UNIQUE NOT NULL,          -- "SUMMER20", "NEW2025"
  discount_type     TEXT        NOT NULL
                    CHECK (discount_type IN ('percent','fixed')),
  discount_value    NUMERIC(10,2) NOT NULL CHECK (discount_value > 0),
                    -- percent: 0-100, fixed: จำนวนเงิน
  min_order_amount  NUMERIC(10,2) NOT NULL DEFAULT 0,     -- ยอดขั้นต่ำที่ใช้ได้
  max_uses          INT,                                   -- null = ไม่จำกัด
  current_uses      INT         NOT NULL DEFAULT 0 CHECK (current_uses >= 0),
  valid_from        TIMESTAMPTZ NOT NULL DEFAULT now(),
  valid_until       TIMESTAMPTZ,                           -- null = ไม่หมดอายุ
  is_active         BOOLEAN     NOT NULL DEFAULT true,
  created_at        TIMESTAMPTZ NOT NULL DEFAULT now(),

  CONSTRAINT chk_coupons_percent  CHECK (discount_type != 'percent' OR discount_value <= 100),
  CONSTRAINT chk_coupons_uses     CHECK (max_uses IS NULL OR current_uses <= max_uses),
  CONSTRAINT chk_coupons_dates    CHECK (valid_until IS NULL OR valid_until > valid_from)
);

CREATE INDEX IF NOT EXISTS idx_coupons_code      ON coupons(code);
CREATE INDEX IF NOT EXISTS idx_coupons_is_active ON coupons(is_active);

-- ============================================================
-- 4. ENABLE RLS
-- ============================================================
ALTER TABLE tours    ENABLE ROW LEVEL SECURITY;
ALTER TABLE packages ENABLE ROW LEVEL SECURITY;
ALTER TABLE coupons  ENABLE ROW LEVEL SECURITY;

-- ── RLS: tours ───────────────────────────────────────────────
-- ลูกค้าเห็นเฉพาะ active, staff เห็นทั้งหมด
CREATE POLICY "tours_select" ON tours
  FOR SELECT
  USING (is_active = true OR has_permission('tours.read'));

CREATE POLICY "tours_insert" ON tours
  FOR INSERT
  WITH CHECK (has_permission('tours.create') OR has_permission('content.manage_tours'));

CREATE POLICY "tours_update" ON tours
  FOR UPDATE
  USING     (has_permission('tours.update') OR has_permission('content.manage_tours'))
  WITH CHECK(has_permission('tours.update') OR has_permission('content.manage_tours'));

CREATE POLICY "tours_delete" ON tours
  FOR DELETE
  USING (has_permission('tours.delete') OR has_permission('content.manage_tours'));

-- ── RLS: packages ─────────────────────────────────────────────
CREATE POLICY "packages_select" ON packages
  FOR SELECT
  USING (status IN ('open','full') OR has_permission('packages.read'));

CREATE POLICY "packages_insert" ON packages
  FOR INSERT
  WITH CHECK (has_permission('packages.create') OR has_permission('content.manage_packages'));

CREATE POLICY "packages_update" ON packages
  FOR UPDATE
  USING     (has_permission('packages.update') OR has_permission('content.manage_packages'))
  WITH CHECK(has_permission('packages.update') OR has_permission('content.manage_packages'));

CREATE POLICY "packages_delete" ON packages
  FOR DELETE
  USING (has_permission('packages.delete') OR has_permission('content.manage_packages'));

-- ── RLS: coupons ──────────────────────────────────────────────
-- ลูกค้าตรวจ coupon ได้ (เฉพาะ active), admin manage ได้ทั้งหมด
CREATE POLICY "coupons_select_active" ON coupons
  FOR SELECT
  USING (is_active = true OR has_permission('content.manage_coupons'));

CREATE POLICY "coupons_insert" ON coupons
  FOR INSERT WITH CHECK (has_permission('content.manage_coupons'));

CREATE POLICY "coupons_update" ON coupons
  FOR UPDATE
  USING     (has_permission('content.manage_coupons'))
  WITH CHECK(has_permission('content.manage_coupons'));

CREATE POLICY "coupons_delete" ON coupons
  FOR DELETE USING (has_permission('content.manage_coupons'));

-- ============================================================
-- 5. AUDIT TRIGGERS
-- ============================================================
CREATE OR REPLACE TRIGGER audit_tours
  AFTER INSERT OR UPDATE OR DELETE ON tours
  FOR EACH ROW EXECUTE FUNCTION log_audit_event();

CREATE OR REPLACE TRIGGER audit_packages
  AFTER INSERT OR UPDATE OR DELETE ON packages
  FOR EACH ROW EXECUTE FUNCTION log_audit_event();
