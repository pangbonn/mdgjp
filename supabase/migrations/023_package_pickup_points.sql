-- ============================================================
-- Migration 023: Package Pickup Points + Booking Pickup Fields
-- Tour Booking System
--
-- สร้าง:
--   1. package_pickup_points — จุดรับผู้โดยสาร (FK → packages)
--   2. bookings — เพิ่ม pickup_point_id, is_walk_in, pickup_price_snapshot
--
-- รันหลัง: 022_homepage_marketing.sql
-- ============================================================

-- ============================================================
-- 1. PACKAGE_PICKUP_POINTS
-- ============================================================
CREATE TABLE IF NOT EXISTS package_pickup_points (
  id                  UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  package_id          UUID        NOT NULL REFERENCES packages(id) ON DELETE CASCADE,

  -- ── ข้อมูลจุดรับ ───────────────────────────────────────────
  name                TEXT        NOT NULL,   -- "เชียงใหม่", "กรุงเทพฯ", "ชลบุรี"
  address             TEXT,                   -- "ลานจอดรถ ม.เชียงใหม่ / MBK Gate 3"
  map_url             TEXT,                   -- Google Maps share link
  pickup_time         TIME,                   -- 05:00 / 07:30

  -- ── ราคาเพิ่มต่อคน (บวกจาก packages.price_*) ─────────────
  price_delta_adult   NUMERIC(10,2) NOT NULL DEFAULT 0,
  price_delta_child   NUMERIC(10,2) NOT NULL DEFAULT 0,
  price_delta_infant  NUMERIC(10,2) NOT NULL DEFAULT 0,

  -- ── ลำดับ route (รถรับจุดที่ 1 → 2 → 3 ...) ────────────────
  sort_order          INT         NOT NULL DEFAULT 0,

  -- ── สถานะ ─────────────────────────────────────────────────
  is_active           BOOLEAN     NOT NULL DEFAULT true,

  -- ── หมายเหตุ ──────────────────────────────────────────────
  notes               TEXT,                   -- "ลงจาก BTS ทางออก 3"

  created_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at          TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_pickup_points_package_id  ON package_pickup_points(package_id);
CREATE INDEX IF NOT EXISTS idx_pickup_points_sort_order  ON package_pickup_points(package_id, sort_order);

CREATE OR REPLACE TRIGGER pickup_points_updated_at
  BEFORE UPDATE ON package_pickup_points
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================================
-- 2. BOOKINGS — เพิ่ม pickup fields
-- ============================================================
ALTER TABLE bookings
  ADD COLUMN IF NOT EXISTS pickup_point_id       UUID        REFERENCES package_pickup_points(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS is_walk_in            BOOLEAN     NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS pickup_price_snapshot NUMERIC(10,2) NOT NULL DEFAULT 0;
                            -- snapshot ราคาเพิ่ม (delta × จำนวนคน) ณ วันจอง

CREATE INDEX IF NOT EXISTS idx_bookings_pickup_point_id ON bookings(pickup_point_id) WHERE pickup_point_id IS NOT NULL;

-- ============================================================
-- 3. RLS: package_pickup_points
-- ============================================================
ALTER TABLE package_pickup_points ENABLE ROW LEVEL SECURITY;

-- ลูกค้า + anon อ่านได้ (ใช้แสดงหน้า booking)
CREATE POLICY "pickup_points_public_read" ON package_pickup_points
  FOR SELECT USING (is_active = true);

-- Staff (content/admin) manage ได้
CREATE POLICY "pickup_points_staff_manage" ON package_pickup_points
  FOR ALL USING (
    has_permission('content.manage_packages')
    OR has_permission('admin.system_settings')
  );

-- ============================================================
-- 4. SEED: ตัวอย่าง pickup points สำหรับ packages ที่มีอยู่
-- (ใช้ first package ที่ status = 'open' เป็นตัวอย่าง)
-- ============================================================
DO $$
DECLARE
  v_pkg_id UUID;
BEGIN
  SELECT id INTO v_pkg_id FROM packages WHERE status = 'open' LIMIT 1;

  IF v_pkg_id IS NOT NULL THEN
    INSERT INTO package_pickup_points
      (package_id, name, address, pickup_time, price_delta_adult, price_delta_child, price_delta_infant, sort_order, notes)
    VALUES
      (v_pkg_id, 'เชียงใหม่ (จุดหลัก)', 'ลานจอดรถ ม.เชียงใหม่ ประตู 1',   '05:00', 0,    0,    0, 1, NULL),
      (v_pkg_id, 'กรุงเทพฯ',            'BTS อนุสาวรีย์ชัยฯ ทางออก 2',   '04:00', 1000, 800,  0, 2, 'ลงจาก BTS เดิน 50 เมตร'),
      (v_pkg_id, 'ชลบุรี',              'หน้า Big C ชลบุรี',               '06:00', 1500, 1200, 0, 3, NULL)
    ON CONFLICT DO NOTHING;
  END IF;
END;
$$;
