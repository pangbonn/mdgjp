-- ============================================================
-- Migration 029: Traveler Seat Preference + Package Seat Occupancy
-- Tour Booking System
--
-- 1. เพิ่ม seat_preference TEXT ให้ travelers
-- 2. สร้าง function get_package_seat_occupancy()
--    — SECURITY DEFINER เพื่อให้ลูกค้าดูได้ว่าใครจองที่นั่งไหนใน package เดียวกัน
--    — คืนเฉพาะข้อมูลที่จำเป็น: seat_code, display_name, traveler_id, is_my_booking
--
-- รันหลัง: 028_payment_slips_bucket.sql
-- ============================================================

-- ============================================================
-- 1. เพิ่ม seat_preference
-- ============================================================
ALTER TABLE travelers ADD COLUMN IF NOT EXISTS seat_preference TEXT;

-- ============================================================
-- 2. Function: get_package_seat_occupancy
-- ============================================================
CREATE OR REPLACE FUNCTION get_package_seat_occupancy(p_package_id UUID)
RETURNS TABLE(
  seat_code      TEXT,
  display_name   TEXT,
  traveler_id    UUID,
  is_my_booking  BOOLEAN
)
LANGUAGE sql
SECURITY DEFINER
STABLE
SET search_path = public
AS $$
  SELECT
    t.seat_preference                                          AS seat_code,
    COALESCE(NULLIF(TRIM(t.nickname), ''), t.first_name_th, '?') AS display_name,
    t.id                                                       AS traveler_id,
    (b.user_id = auth.uid())                                   AS is_my_booking
  FROM travelers t
  JOIN bookings  b ON b.id = t.booking_id
  WHERE b.package_id    = p_package_id
    AND t.seat_preference IS NOT NULL
    AND b.status NOT IN ('cancelled')
$$;

-- อนุญาตให้ authenticated users เรียกใช้
GRANT EXECUTE ON FUNCTION get_package_seat_occupancy(UUID) TO authenticated;
