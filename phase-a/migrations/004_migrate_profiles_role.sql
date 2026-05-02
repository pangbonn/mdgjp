-- ============================================================
-- Migration 004: Migrate profiles.role → user_roles
-- Phase A-4 | Admin Module — Tour Booking System
--
-- แปลง hardcoded role TEXT ใน profiles
-- ไปเป็น user_roles records (many-to-many)
--
-- Mapping:
--   'admin'            → Admin role
--   'staff_sales'      → Sales role
--   'staff_guide'      → Guide role
--   'staff_equipment'  → Equipment role
--   'staff_finance'    → Finance role
--   'staff_cs'         → CS role
--   'staff_content'    → Content role
--   'user'             → ไม่ต้องสร้าง user_roles (ลูกค้าทั่วไป)
--
-- หมายเหตุ: ไม่ลบ profiles.role column ทันที
--   → keep ไว้ backward compat ก่อน จน verify ทุก module ทำงานได้
--   → ลบทีหลังใน migration แยกต่างหาก (005_deprecate_role_column.sql)
--
-- รันหลัง: 003_seed_roles_and_permissions.sql
-- ============================================================

-- ใช้ system user เป็น assigned_by (null = migrated by system)
-- ในกรณีที่มี admin user อยู่แล้ว ให้แทน null ด้วย admin UUID จริง

DO $$
DECLARE
  v_admin_role_id     UUID;
  v_sales_role_id     UUID;
  v_guide_role_id     UUID;
  v_equipment_role_id UUID;
  v_finance_role_id   UUID;
  v_cs_role_id        UUID;
  v_content_role_id   UUID;
BEGIN
  -- ดึง role IDs
  SELECT id INTO v_admin_role_id     FROM roles WHERE name = 'Admin';
  SELECT id INTO v_sales_role_id     FROM roles WHERE name = 'Sales';
  SELECT id INTO v_guide_role_id     FROM roles WHERE name = 'Guide';
  SELECT id INTO v_equipment_role_id FROM roles WHERE name = 'Equipment';
  SELECT id INTO v_finance_role_id   FROM roles WHERE name = 'Finance';
  SELECT id INTO v_cs_role_id        FROM roles WHERE name = 'CS';
  SELECT id INTO v_content_role_id   FROM roles WHERE name = 'Content';

  -- migrate admin
  INSERT INTO user_roles (user_id, role_id, assigned_by)
  SELECT id, v_admin_role_id, NULL
  FROM profiles
  WHERE role = 'admin'
  ON CONFLICT DO NOTHING;

  -- migrate staff_sales
  INSERT INTO user_roles (user_id, role_id, assigned_by)
  SELECT id, v_sales_role_id, NULL
  FROM profiles
  WHERE role = 'staff_sales'
  ON CONFLICT DO NOTHING;

  -- migrate staff_guide
  INSERT INTO user_roles (user_id, role_id, assigned_by)
  SELECT id, v_guide_role_id, NULL
  FROM profiles
  WHERE role = 'staff_guide'
  ON CONFLICT DO NOTHING;

  -- migrate staff_equipment
  INSERT INTO user_roles (user_id, role_id, assigned_by)
  SELECT id, v_equipment_role_id, NULL
  FROM profiles
  WHERE role = 'staff_equipment'
  ON CONFLICT DO NOTHING;

  -- migrate staff_finance
  INSERT INTO user_roles (user_id, role_id, assigned_by)
  SELECT id, v_finance_role_id, NULL
  FROM profiles
  WHERE role = 'staff_finance'
  ON CONFLICT DO NOTHING;

  -- migrate staff_cs
  INSERT INTO user_roles (user_id, role_id, assigned_by)
  SELECT id, v_cs_role_id, NULL
  FROM profiles
  WHERE role = 'staff_cs'
  ON CONFLICT DO NOTHING;

  -- migrate staff_content
  INSERT INTO user_roles (user_id, role_id, assigned_by)
  SELECT id, v_content_role_id, NULL
  FROM profiles
  WHERE role = 'staff_content'
  ON CONFLICT DO NOTHING;

  -- อัปเดต is_staff = true สำหรับทุก staff profiles
  UPDATE profiles
  SET is_staff = true
  WHERE role IN ('admin', 'staff_sales', 'staff_guide', 'staff_equipment',
                 'staff_finance', 'staff_cs', 'staff_content');

  RAISE NOTICE 'Migration profiles.role → user_roles complete';
END $$;

-- ── Verification Query (รันแยกเพื่อตรวจสอบ) ─────────────────
-- SELECT p.email, p.role AS old_role, r.name AS new_role
-- FROM profiles p
-- JOIN user_roles ur ON ur.user_id = p.id
-- JOIN roles r ON r.id = ur.role_id
-- ORDER BY p.email;
