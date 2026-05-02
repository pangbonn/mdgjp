-- Migration 035: แก้ RLS partners ให้ staff แก้ไขได้

-- ลบ policy เดิม
DROP POLICY IF EXISTS "partners_select_public" ON partners;
DROP POLICY IF EXISTS "partners_all_staff"     ON partners;

-- ทุกคนอ่าน active ได้ (public)
CREATE POLICY "partners_select_public" ON partners
  FOR SELECT USING (is_active = true);

-- staff/admin อ่านได้ทั้งหมด (รวม inactive)
CREATE POLICY "partners_select_staff" ON partners
  FOR SELECT USING (
    auth.role() = 'authenticated'
  );

-- staff/admin INSERT
CREATE POLICY "partners_insert_staff" ON partners
  FOR INSERT WITH CHECK (auth.role() = 'authenticated');

-- staff/admin UPDATE
CREATE POLICY "partners_update_staff" ON partners
  FOR UPDATE USING (auth.role() = 'authenticated')
  WITH CHECK (auth.role() = 'authenticated');

-- staff/admin DELETE
CREATE POLICY "partners_delete_staff" ON partners
  FOR DELETE USING (auth.role() = 'authenticated');
