-- ============================================================
-- Migration 006: RLS Policies (Dynamic RBAC)
-- Phase A-6 | Admin Module — Tour Booking System
--
-- แทนที่ hardcoded role text ด้วย has_permission()
-- ทุก policy ใหม่ใช้รูปแบบ: has_permission('module.action')
--
-- หมายเหตุ: DROP POLICY ก่อน CREATE ใหม่ (idempotent)
-- รันหลัง: 005_rbac_functions.sql
-- ============================================================

-- ============================================================
-- HELPER: ตรวจว่า user เป็น staff (is_staff = true)
-- ใช้แทน role text check เดิม
-- ============================================================
CREATE OR REPLACE FUNCTION is_staff_user()
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM profiles
    WHERE id = auth.uid() AND is_staff = true AND is_active = true
  );
$$;

-- ============================================================
-- ROLES TABLE
-- ============================================================
DROP POLICY IF EXISTS "roles_select" ON roles;
DROP POLICY IF EXISTS "roles_insert" ON roles;
DROP POLICY IF EXISTS "roles_update" ON roles;
DROP POLICY IF EXISTS "roles_delete" ON roles;

CREATE POLICY "roles_select" ON roles
  FOR SELECT
  USING (is_staff_user());  -- staff ทุก role ดูได้ (ใช้แสดง dropdown)

CREATE POLICY "roles_insert" ON roles
  FOR INSERT
  WITH CHECK (has_permission('admin.manage_roles'));

CREATE POLICY "roles_update" ON roles
  FOR UPDATE
  USING (has_permission('admin.manage_roles'))
  WITH CHECK (has_permission('admin.manage_roles'));

CREATE POLICY "roles_delete" ON roles
  FOR DELETE
  USING (has_permission('admin.manage_roles') AND is_system = false);
  -- ห้ามลบ system role แม้มี permission

-- ============================================================
-- PERMISSIONS TABLE (read-only สำหรับทุกคน)
-- ============================================================
DROP POLICY IF EXISTS "permissions_select" ON permissions;

CREATE POLICY "permissions_select" ON permissions
  FOR SELECT
  USING (is_staff_user());  -- staff ดูได้ (ใช้แสดงใน Permission Matrix)

-- INSERT/UPDATE/DELETE: ไม่มี policy → nobody can modify (dev only via migration)

-- ============================================================
-- ROLE_PERMISSIONS TABLE
-- ============================================================
DROP POLICY IF EXISTS "role_permissions_select" ON role_permissions;
DROP POLICY IF EXISTS "role_permissions_insert" ON role_permissions;
DROP POLICY IF EXISTS "role_permissions_delete" ON role_permissions;

CREATE POLICY "role_permissions_select" ON role_permissions
  FOR SELECT
  USING (is_staff_user());

CREATE POLICY "role_permissions_insert" ON role_permissions
  FOR INSERT
  WITH CHECK (has_permission('admin.manage_roles'));

CREATE POLICY "role_permissions_delete" ON role_permissions
  FOR DELETE
  USING (has_permission('admin.manage_roles'));

-- ============================================================
-- USER_ROLES TABLE
-- ============================================================
DROP POLICY IF EXISTS "user_roles_select_own"  ON user_roles;
DROP POLICY IF EXISTS "user_roles_select_admin" ON user_roles;
DROP POLICY IF EXISTS "user_roles_insert" ON user_roles;
DROP POLICY IF EXISTS "user_roles_delete" ON user_roles;

CREATE POLICY "user_roles_select_own" ON user_roles
  FOR SELECT
  USING (user_id = auth.uid());  -- ดู role ตัวเองเสมอ

CREATE POLICY "user_roles_select_admin" ON user_roles
  FOR SELECT
  USING (has_permission('admin.assign_roles'));  -- admin ดูของคนอื่นได้

CREATE POLICY "user_roles_insert" ON user_roles
  FOR INSERT
  WITH CHECK (has_permission('admin.assign_roles'));

CREATE POLICY "user_roles_delete" ON user_roles
  FOR DELETE
  USING (has_permission('admin.assign_roles'));

-- ============================================================
-- AUDIT_LOGS TABLE
-- ============================================================
DROP POLICY IF EXISTS "audit_logs_select" ON audit_logs;

CREATE POLICY "audit_logs_select" ON audit_logs
  FOR SELECT
  USING (has_permission('admin.view_audit_log'));

-- INSERT → SECURITY DEFINER trigger เท่านั้น (ไม่มี policy → client insert ไม่ได้)
-- UPDATE/DELETE → ไม่มี policy → nobody can modify

-- ============================================================
-- SYSTEM_SETTINGS TABLE
-- ============================================================
DROP POLICY IF EXISTS "system_settings_select" ON system_settings;
DROP POLICY IF EXISTS "system_settings_update" ON system_settings;

CREATE POLICY "system_settings_select" ON system_settings
  FOR SELECT
  USING (is_staff_user());  -- staff ทุกคนดูได้ (บาง key ใช้ทั่วระบบ)

CREATE POLICY "system_settings_update" ON system_settings
  FOR UPDATE
  USING (has_permission('admin.system_settings'))
  WITH CHECK (has_permission('admin.system_settings'));

-- ============================================================
-- PROFILES TABLE (Staff visibility)
-- ============================================================
DROP POLICY IF EXISTS "profiles_select_own"   ON profiles;
DROP POLICY IF EXISTS "profiles_select_staff"  ON profiles;
DROP POLICY IF EXISTS "profiles_update_own"    ON profiles;
DROP POLICY IF EXISTS "profiles_update_admin"  ON profiles;

CREATE POLICY "profiles_select_own" ON profiles
  FOR SELECT
  USING (id = auth.uid());  -- ดูตัวเองเสมอ

CREATE POLICY "profiles_select_staff" ON profiles
  FOR SELECT
  USING (has_permission('admin.manage_staff') OR has_permission('admin.manage_customers'));

CREATE POLICY "profiles_update_own" ON profiles
  FOR UPDATE
  USING (id = auth.uid())
  WITH CHECK (id = auth.uid());

CREATE POLICY "profiles_update_admin" ON profiles
  FOR UPDATE
  USING (has_permission('admin.manage_staff'));

-- ============================================================
-- NOTE: RLS สำหรับ tours, packages, bookings, payments
--   ⚠️ ไม่ได้อยู่ใน Phase A — tables เหล่านี้ยังไม่ได้สร้าง
--
--   ให้เพิ่ม RLS ใน migration ของ module นั้น ๆ แทน:
--     tours, packages  → CMS Module migration
--     bookings         → Sales Module migration
--     payments         → Finance Module migration
--
--   Pattern ที่ใช้ (copy ไปใส่ใน migration ของแต่ละ module):
--
--   CREATE POLICY "[table]_select" ON [table]
--     FOR SELECT USING (has_permission('[module].read'));
--
--   CREATE POLICY "[table]_insert" ON [table]
--     FOR INSERT WITH CHECK (has_permission('[module].create'));
--
--   CREATE POLICY "[table]_update" ON [table]
--     FOR UPDATE
--     USING (has_permission('[module].update'))
--     WITH CHECK (has_permission('[module].update'));
--
--   CREATE POLICY "[table]_delete" ON [table]
--     FOR DELETE USING (has_permission('[module].delete'));
-- ============================================================

-- ============================================================
-- SEED: system_settings default values
-- ============================================================
INSERT INTO system_settings (key, value, description) VALUES
  ('company_name',          '"Marda Tour"',                        'ชื่อบริษัท'),
  ('company_name_en',       '"Marda Tour Co., Ltd."',              'ชื่อบริษัท (อังกฤษ)'),
  ('company_tax_id',        '"0000000000000"',                     'เลขประจำตัวผู้เสียภาษี 13 หลัก'),
  ('company_address',       '"กรุณาอัปเดตที่อยู่บริษัท"',         'ที่อยู่บริษัท'),
  ('company_phone',         '"02-000-0000"',                       'เบอร์โทรบริษัท'),
  ('company_email',         '"info@mardatour.com"',                'Email บริษัท'),
  ('company_website',       '"https://mardatour.com"',             'เว็บไซต์'),
  ('vat_percent',           '7',                                   'อัตรา VAT (%)'),
  ('wht_percent',           '3',                                   'ภาษีหัก ณ ที่จ่าย (%) สำหรับ B2B'),
  ('currency',              '"THB"',                               'สกุลเงินหลัก'),
  ('timezone',              '"Asia/Bangkok"',                      'Timezone'),
  ('booking_expire_hours',  '24',                                  'ชั่วโมงที่ pending booking หมดอายุ'),
  ('slip_expire_hours',     '2',                                   'ชั่วโมงที่สลิปรอ approve หมดอายุ'),
  ('seat_deadline_hours',   '24',                                  'ชั่วโมงก่อนเดินทางที่ปิดเลือกที่นั่ง'),
  ('auto_assign_seats',     'true',                                'Auto-assign seats เมื่อเกิน deadline'),
  ('notify_before_days',    '3',                                   'แจ้งเตือนลูกค้าก่อนเดินทาง (วัน)'),
  ('payment_remind_days',   '[7, 3]',                              'เตือน payment deadline ล่วงหน้า (วัน)')
ON CONFLICT (key) DO NOTHING;
