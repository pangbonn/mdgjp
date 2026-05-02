-- ============================================================
-- Migration 005: RBAC Helper Functions
-- Phase A-5 | Admin Module — Tour Booking System
--
-- Functions:
--   has_permission(perm_code)    → ใช้ใน RLS policies
--   get_my_permissions()         → ใช้ใน Frontend ตอน login
--   log_audit_event()            → trigger function สำหรับ audit_logs
--
-- รันหลัง: 004_migrate_profiles_role.sql
-- ============================================================

-- ============================================================
-- 1. has_permission(perm_code TEXT) → BOOLEAN
--    ตรวจว่า user ปัจจุบัน (auth.uid()) มี permission code นั้นไหม
--    SECURITY DEFINER: รันด้วยสิทธิ์ owner → bypass RLS ของ tables ที่ query
--    STABLE: ไม่แก้ไข DB แต่อาจ return ต่างกันขึ้นกับ input
-- ============================================================
CREATE OR REPLACE FUNCTION has_permission(perm_code TEXT)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM user_roles   ur
    JOIN role_permissions rp ON ur.role_id     = rp.role_id
    JOIN permissions   p    ON rp.permission_id = p.id
    JOIN roles         r    ON ur.role_id       = r.id
    WHERE ur.user_id   = auth.uid()
      AND p.code       = perm_code
      AND r.is_active  = true
  );
$$;

-- ============================================================
-- 2. get_my_permissions() → TEXT[]
--    คืน array ของ permission codes ทั้งหมดของ user ปัจจุบัน
--    Frontend เรียกครั้งเดียวตอน login → เก็บใน Pinia store
--    ไม่ต้อง query DB ทุกครั้งที่ check permission
-- ============================================================
CREATE OR REPLACE FUNCTION get_my_permissions()
RETURNS TEXT[]
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT ARRAY_AGG(DISTINCT p.code ORDER BY p.code)
  FROM user_roles   ur
  JOIN role_permissions rp ON ur.role_id     = rp.role_id
  JOIN permissions   p    ON rp.permission_id = p.id
  JOIN roles         r    ON ur.role_id       = r.id
  WHERE ur.user_id   = auth.uid()
    AND r.is_active  = true;
$$;

-- ============================================================
-- 3. get_user_roles() → TABLE(role_id, role_name, role_color)
--    ดึง roles ของ user ปัจจุบัน (ใช้ใน Frontend แสดง badge)
-- ============================================================
CREATE OR REPLACE FUNCTION get_my_roles()
RETURNS TABLE (
  role_id    UUID,
  role_name  TEXT,
  role_color TEXT
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT r.id, r.name, r.color
  FROM user_roles ur
  JOIN roles r ON ur.role_id = r.id
  WHERE ur.user_id  = auth.uid()
    AND r.is_active = true
  ORDER BY r.name;
$$;

-- ============================================================
-- 4. log_audit_event() → TRIGGER FUNCTION
--    บันทึก audit_logs อัตโนมัติทุก INSERT/UPDATE/DELETE
--    SECURITY DEFINER: client INSERT ตรงไม่ได้ — trigger เท่านั้น
-- ============================================================
CREATE OR REPLACE FUNCTION log_audit_event()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_action    TEXT;
  v_record_id UUID;
  v_old_data  JSONB;
  v_new_data  JSONB;
  v_id_text   TEXT;
BEGIN
  -- ดึง id แบบ safe ผ่าน row_to_json (รองรับ composite-key tables ที่ไม่มี column id)
  BEGIN
    IF TG_OP = 'DELETE' THEN
      v_id_text := row_to_json(OLD) ->> 'id';
    ELSE
      v_id_text := row_to_json(NEW) ->> 'id';
    END IF;
    -- cast TEXT → UUID (ถ้า null หรือไม่ใช่ UUID format → NULL)
    IF v_id_text IS NOT NULL THEN
      v_record_id := v_id_text::UUID;
    END IF;
  EXCEPTION WHEN OTHERS THEN
    v_record_id := NULL;
  END;

  -- กำหนด action + data
  IF TG_OP = 'INSERT' THEN
    v_action   := 'created';
    v_old_data := NULL;
    v_new_data := to_jsonb(NEW);
  ELSIF TG_OP = 'UPDATE' THEN
    v_action   := 'updated';
    v_old_data := to_jsonb(OLD);
    v_new_data := to_jsonb(NEW);
  ELSIF TG_OP = 'DELETE' THEN
    v_action   := 'deleted';
    v_old_data := to_jsonb(OLD);
    v_new_data := NULL;
  END IF;

  INSERT INTO audit_logs (
    user_id, action, table_name, record_id, old_data, new_data
  ) VALUES (
    auth.uid(),
    v_action,
    TG_TABLE_NAME,
    v_record_id,   -- NULL ได้ (composite-key tables)
    v_old_data,
    v_new_data
  );

  RETURN NULL;  -- AFTER trigger ไม่ต้อง return row
END;
$$;

-- ============================================================
-- 5. ติด Audit Trigger กับ RBAC Tables (Phase A เท่านั้น)
--
--    ⚠️ ห้ามใส่ trigger ของ tables ที่ยังไม่ได้สร้าง!
--       (bookings, payments, tours, packages ยังไม่มีใน Phase A)
--
--    Tables ที่ต้องเพิ่ม trigger ใน migration ของ module นั้น ๆ:
--      bookings   → Sales Module migration
--      payments   → Finance Module migration
--      tours      → CMS Module migration
--      packages   → CMS Module migration
--
--    Pattern ที่ใช้ซ้ำ (copy ไปใส่ใน migration ของแต่ละ module):
--      CREATE OR REPLACE TRIGGER audit_[table_name]
--        AFTER INSERT OR UPDATE OR DELETE ON [table_name]
--        FOR EACH ROW EXECUTE FUNCTION log_audit_event();
-- ============================================================

-- roles (บันทึกเมื่อ Admin สร้าง/แก้ไข/ลบ Role)
CREATE OR REPLACE TRIGGER audit_roles
  AFTER INSERT OR UPDATE OR DELETE ON roles
  FOR EACH ROW EXECUTE FUNCTION log_audit_event();

-- user_roles (บันทึกเมื่อ assign/ถอน role)
CREATE OR REPLACE TRIGGER audit_user_roles
  AFTER INSERT OR DELETE ON user_roles
  FOR EACH ROW EXECUTE FUNCTION log_audit_event();

-- system_settings
CREATE OR REPLACE TRIGGER audit_system_settings
  AFTER UPDATE ON system_settings
  FOR EACH ROW EXECUTE FUNCTION log_audit_event();
