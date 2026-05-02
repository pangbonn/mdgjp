-- Migration 038: RLS ให้ลูกค้าอ่าน/เขียน/อัปเดต review ของตัวเอง

DROP POLICY IF EXISTS "reviews_select_public"      ON reviews;
DROP POLICY IF EXISTS "reviews_select_own_booking" ON reviews;
DROP POLICY IF EXISTS "reviews_update_own_booking" ON reviews;
DROP POLICY IF EXISTS "reviews_insert_own_booking" ON reviews;

-- SELECT: public เห็น active, staff เห็นทั้งหมด, ลูกค้าเห็น review ของตัวเอง
CREATE POLICY "reviews_select_public" ON reviews
  FOR SELECT USING (
    is_active = true
    OR auth.role() = 'authenticated'
    OR booking_id IN (
      SELECT id FROM bookings WHERE user_id = auth.uid()
    )
  );

-- UPDATE: ลูกค้าอัปเดต review ที่ยัง pending ของตัวเอง
CREATE POLICY "reviews_update_own_booking" ON reviews
  FOR UPDATE USING (
    status = 'pending'
    AND booking_id IN (
      SELECT id FROM bookings WHERE user_id = auth.uid()
    )
  )
  WITH CHECK (
    booking_id IN (
      SELECT id FROM bookings WHERE user_id = auth.uid()
    )
  );

-- INSERT: ลูกค้าสร้าง review ของ booking ตัวเอง
CREATE POLICY "reviews_insert_own_booking" ON reviews
  FOR INSERT WITH CHECK (
    source = 'customer'
    AND status = 'pending'
    AND booking_id IN (
      SELECT id FROM bookings
      WHERE user_id = auth.uid()
        AND status IN ('confirmed', 'completed', 'fully_paid')
    )
  );

NOTIFY pgrst, 'reload schema';
