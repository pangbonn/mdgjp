-- ============================================================
-- Migration 017: Guide Module — RLS Fix + Seed Data
-- Tour Booking System
--
-- 1. Fix trip_vans + vans SELECT policy
--    Guide ควรเห็น trip_vans ของตัวเองได้ (guide_id = auth.uid())
--
-- 2. Seed: vans, trip_vans, trip_statuses
-- ============================================================

-- ============================================================
-- 1. FIX RLS: trip_vans / vans
-- ============================================================

-- vans: guide ต้องเห็น van ที่ตัวเองขับ/ดูแล (ผ่าน trip_vans)
DROP POLICY IF EXISTS "vans_select" ON vans;
CREATE POLICY "vans_select" ON vans
  FOR SELECT USING (
    has_permission('seats.read')
    OR has_permission('trips.read')
    OR id IN (SELECT van_id FROM trip_vans WHERE guide_id = auth.uid())
  );

-- trip_vans: guide เห็นเฉพาะแถวของตัวเอง
DROP POLICY IF EXISTS "trip_vans_select" ON trip_vans;
CREATE POLICY "trip_vans_select" ON trip_vans
  FOR SELECT USING (
    has_permission('seats.read')
    OR has_permission('trips.read')
    OR guide_id = auth.uid()
  );

-- ============================================================
-- 2. SEED: vans + trip_vans + trip_statuses
-- ============================================================

DO $$
DECLARE
  v_staff1 UUID;
  v_staff2 UUID;

  -- Packages (from seed 016)
  v_pkg_samui_std  UUID;
  v_pkg_samui_prem UUID;
  v_pkg_cm_std     UUID;
  v_pkg_pp_std     UUID;

  -- Vans
  v_van1 UUID;
  v_van2 UUID;
  v_van3 UUID;
BEGIN

  -- ── Staff ─────────────────────────────────────────────────
  SELECT id INTO v_staff1 FROM profiles WHERE is_staff = true ORDER BY created_at LIMIT 1 OFFSET 0;
  SELECT id INTO v_staff2 FROM profiles WHERE is_staff = true ORDER BY created_at LIMIT 1 OFFSET 1;
  IF v_staff2 IS NULL THEN v_staff2 := v_staff1; END IF;

  -- ── Packages ──────────────────────────────────────────────
  SELECT p.id INTO v_pkg_samui_std
  FROM packages p WHERE p.name LIKE 'สมุย Standard%' LIMIT 1;

  SELECT p.id INTO v_pkg_samui_prem
  FROM packages p WHERE p.name LIKE 'สมุย Premium%' LIMIT 1;

  SELECT p.id INTO v_pkg_cm_std
  FROM packages p WHERE p.name LIKE 'เชียงใหม่ Classic%' LIMIT 1;

  SELECT p.id INTO v_pkg_pp_std
  FROM packages p WHERE p.name LIKE 'พีพี Standard%' LIMIT 1;

  -- ── Vans ──────────────────────────────────────────────────
  INSERT INTO vans (name, license_plate, total_seats, driver_name, driver_phone, is_active)
  VALUES
    ('รถตู้ VIP คันที่ 1', 'กข-1234 สุราษฎร์ธานี', 12, 'นายสมศักดิ์ ขับดี',   '0812345001', true),
    ('รถตู้ VIP คันที่ 2', 'กข-5678 เชียงใหม่',    12, 'นายประสิทธิ์ รถเร็ว', '0812345002', true),
    ('รถตู้ Standard',     'กข-9999 กระบี่',       10, 'นายบุญมี ขับเก่ง',    '0812345003', true)
  ON CONFLICT (license_plate) DO NOTHING;

  SELECT id INTO v_van1 FROM vans WHERE license_plate = 'กข-1234 สุราษฎร์ธานี';
  SELECT id INTO v_van2 FROM vans WHERE license_plate = 'กข-5678 เชียงใหม่';
  SELECT id INTO v_van3 FROM vans WHERE license_plate = 'กข-9999 กระบี่';

  -- ── Trip Vans (assign guide + van per package) ─────────────
  IF v_pkg_samui_std IS NOT NULL AND v_van1 IS NOT NULL THEN
    INSERT INTO trip_vans (package_id, van_id, guide_id, van_order)
    VALUES (v_pkg_samui_std, v_van1, v_staff1, 1)
    ON CONFLICT (package_id, van_id) DO NOTHING;
  END IF;

  IF v_pkg_samui_prem IS NOT NULL AND v_van1 IS NOT NULL THEN
    INSERT INTO trip_vans (package_id, van_id, guide_id, van_order)
    VALUES (v_pkg_samui_prem, v_van1, v_staff1, 1)
    ON CONFLICT (package_id, van_id) DO NOTHING;
  END IF;

  IF v_pkg_cm_std IS NOT NULL AND v_van2 IS NOT NULL THEN
    INSERT INTO trip_vans (package_id, van_id, guide_id, van_order)
    VALUES (v_pkg_cm_std, v_van2, v_staff2, 1)
    ON CONFLICT (package_id, van_id) DO NOTHING;
  END IF;

  IF v_pkg_pp_std IS NOT NULL AND v_van3 IS NOT NULL THEN
    INSERT INTO trip_vans (package_id, van_id, guide_id, van_order)
    VALUES (v_pkg_pp_std, v_van3, v_staff1, 1)
    ON CONFLICT (package_id, van_id) DO NOTHING;
  END IF;

  -- ── Trip Statuses ──────────────────────────────────────────
  -- สมุย Standard: กำลังออกเดินทาง (departed)
  IF v_pkg_samui_std IS NOT NULL THEN
    INSERT INTO trip_statuses (package_id, status, departed_at, notes, updated_by)
    VALUES (
      v_pkg_samui_std,
      'departed',
      now() - interval '6 hours',
      'ออกเดินทางจาก BKK เช้าตรู่ ทุกอย่างเป็นไปตามแผน',
      v_staff1
    )
    ON CONFLICT (package_id) DO UPDATE SET
      status      = EXCLUDED.status,
      departed_at = EXCLUDED.departed_at,
      notes       = EXCLUDED.notes;
  END IF;

  -- พีพี Standard: เสร็จสิ้นแล้ว
  IF v_pkg_pp_std IS NOT NULL THEN
    INSERT INTO trip_statuses (package_id, status, departed_at, completed_at, notes, updated_by)
    VALUES (
      v_pkg_pp_std,
      'completed',
      now() - interval '2 days',
      now() - interval '1 day',
      'ทริปเสร็จสิ้น ลูกค้าประทับใจมาก',
      v_staff1
    )
    ON CONFLICT (package_id) DO UPDATE SET
      status       = EXCLUDED.status,
      departed_at  = EXCLUDED.departed_at,
      completed_at = EXCLUDED.completed_at,
      notes        = EXCLUDED.notes;
  END IF;

  -- ── Trip Incidents (ตัวอย่าง) ──────────────────────────────
  IF v_pkg_samui_std IS NOT NULL THEN
    INSERT INTO trip_incidents (package_id, title, description, severity, status, reported_by)
    VALUES (
      v_pkg_samui_std,
      'อุปกรณ์ดำน้ำรั่ว',
      'หน้ากากดำน้ำของผู้เดินทาง 1 คนรั่ว ได้เปลี่ยนสำรองให้แล้ว ลูกค้าพอใจ',
      'low',
      'resolved',
      v_staff1
    );
  END IF;

  RAISE NOTICE '✅ Migration 017 complete: RLS fixed, 3 vans, 4 trip_vans, 2 trip_statuses, 1 incident';
END $$;
