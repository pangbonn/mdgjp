-- ============================================================
-- Migration 020: Client Web RLS Fixes
-- Tour Booking System
--
-- แก้ช่องโหว่ 3 จุดก่อนสร้าง Customer Web:
--
--   1. packages_select → เพิ่ม 'tentative' ให้ลูกค้าเห็น
--      (เพื่อให้ลูกค้าแจ้งความสนใจได้)
--
--   2. travelers_update_own → ลูกค้าแก้ผู้โดยสารของตัวเองได้
--      (แก้ชื่อ / passport ก่อนวันเดินทาง)
--
-- รันหลัง: 019_bank_account_qr.sql
-- ============================================================

-- ============================================================
-- 1. PACKAGES SELECT: เพิ่ม 'tentative' ให้ client เห็น
-- ============================================================
-- Drop นโยบายเดิม (migration 007 สร้างไว้)
DROP POLICY IF EXISTS "packages_select" ON packages;

-- สร้างใหม่: ลูกค้าเห็น tentative/open/full, staff เห็นทั้งหมด
CREATE POLICY "packages_select" ON packages
  FOR SELECT
  USING (
    status IN ('tentative', 'open', 'full')
    OR has_permission('packages.read')
    OR has_permission('content.manage_packages')
  );

-- ============================================================
-- 2. TRAVELERS UPDATE: ลูกค้าแก้ผู้โดยสารของตัวเองได้
-- ============================================================
-- สร้าง policy เพิ่ม (ไม่ลบของเดิม travelers_update ของ staff)
CREATE POLICY "travelers_update_own" ON travelers
  FOR UPDATE
  USING (
    booking_id IN (
      SELECT id FROM bookings WHERE user_id = auth.uid()
    )
  )
  WITH CHECK (
    booking_id IN (
      SELECT id FROM bookings WHERE user_id = auth.uid()
    )
  );
