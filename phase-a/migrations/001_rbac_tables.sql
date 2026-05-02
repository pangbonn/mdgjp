-- ============================================================
-- Migration 001: RBAC Tables
-- Phase A-1 | Admin Module — Tour Booking System
--
-- สร้าง tables:
--   roles, permissions, role_permissions, user_roles
--   + audit_logs, system_settings
--
-- หมายเหตุ: Staff fields ใน profiles ถูกสร้างใน 000_profiles_table.sql แล้ว
--   ไม่ต้อง ALTER TABLE profiles ในไฟล์นี้อีก
--
-- รันใน: Supabase SQL Editor (หรือ supabase db push)
-- ลำดับ: ต้องรันหลัง 000_profiles_table.sql
-- ============================================================

-- ============================================================
-- 1. ROLES
-- ============================================================
CREATE TABLE IF NOT EXISTS roles (
  id          UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  name        TEXT        UNIQUE NOT NULL,        -- "Admin", "ฝ่ายขาย"
  description TEXT,
  color       TEXT        NOT NULL DEFAULT '#6B7280',  -- #hex สำหรับ Badge สี
  is_system   BOOLEAN     NOT NULL DEFAULT false,  -- true = ลบไม่ได้
  is_active   BOOLEAN     NOT NULL DEFAULT true,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ============================================================
-- 2. PERMISSIONS (seed data — dev เท่านั้น ไม่ให้ user แก้)
-- ============================================================
CREATE TABLE IF NOT EXISTS permissions (
  id          UUID  PRIMARY KEY DEFAULT gen_random_uuid(),
  code        TEXT  UNIQUE NOT NULL,   -- "tours.read", "bookings.create"
  name_th     TEXT  NOT NULL,          -- "ดูทัวร์", "สร้างจอง"
  module      TEXT  NOT NULL,          -- "tours" | "bookings" | ...
  action      TEXT  NOT NULL,          -- "read" | "create" | ...
  description TEXT,
  sort_order  INT   NOT NULL DEFAULT 0
  -- ไม่มี created_at เพราะเป็น static seed data
);

-- ============================================================
-- 3. ROLE ↔ PERMISSION (many-to-many)
-- ============================================================
CREATE TABLE IF NOT EXISTS role_permissions (
  role_id       UUID NOT NULL REFERENCES roles(id)       ON DELETE CASCADE,
  permission_id UUID NOT NULL REFERENCES permissions(id)  ON DELETE CASCADE,
  PRIMARY KEY (role_id, permission_id)
);

-- ============================================================
-- 4. USER ↔ ROLE (many-to-many)
-- ============================================================
CREATE TABLE IF NOT EXISTS user_roles (
  user_id     UUID        NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  role_id     UUID        NOT NULL REFERENCES roles(id)    ON DELETE CASCADE,
  assigned_by UUID        REFERENCES profiles(id),          -- ใครเป็นคน assign
  assigned_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, role_id)
);

-- ============================================================
-- 5. NOTE: Staff fields อยู่ใน 000_profiles_table.sql แล้ว
--    (employee_code, department, position, phone_internal,
--     start_date, supervisor_id, is_staff, is_active,
--     deactivated_at, deactivated_by, notes)
--    ไม่ต้อง ALTER TABLE ที่นี่
-- ============================================================

-- ============================================================
-- 6. AUDIT LOGS
-- ============================================================
CREATE TABLE IF NOT EXISTS audit_logs (
  id          UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id     UUID        REFERENCES profiles(id),  -- ใครทำ (null = system)
  action      TEXT        NOT NULL,                  -- "created"|"updated"|"deleted"|"approved"
  table_name  TEXT        NOT NULL,                  -- "bookings"|"payments"|...
  record_id   UUID,                                  -- id ของ record ที่ถูกกระทำ (nullable สำหรับ composite-key tables)
  old_data    JSONB,                                 -- ข้อมูลก่อนเปลี่ยน
  new_data    JSONB,                                 -- ข้อมูลหลังเปลี่ยน
  ip_address  INET,
  user_agent  TEXT,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- audit_logs ไม่มี UPDATE/DELETE — ใช้สำหรับ audit trail เท่านั้น
-- index สำหรับ filter ที่ใช้บ่อย
CREATE INDEX IF NOT EXISTS idx_audit_logs_user_id    ON audit_logs(user_id);
CREATE INDEX IF NOT EXISTS idx_audit_logs_table_name ON audit_logs(table_name);
CREATE INDEX IF NOT EXISTS idx_audit_logs_record_id  ON audit_logs(record_id);
CREATE INDEX IF NOT EXISTS idx_audit_logs_created_at ON audit_logs(created_at DESC);

-- ============================================================
-- 7. SYSTEM SETTINGS
-- ============================================================
CREATE TABLE IF NOT EXISTS system_settings (
  key         TEXT        PRIMARY KEY,              -- "company_name", "vat_percent"
  value       JSONB       NOT NULL,                 -- flexible type (string/number/array)
  description TEXT,
  updated_by  UUID        REFERENCES profiles(id),
  updated_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ============================================================
-- 8. AUTO-UPDATE updated_at TRIGGER (สำหรับ roles)
--    update_updated_at_column() ถูกสร้างใน 000_profiles_table.sql แล้ว
--    ใช้ CREATE OR REPLACE ได้เลย (idempotent)
-- ============================================================
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;

CREATE OR REPLACE TRIGGER roles_updated_at
  BEFORE UPDATE ON roles
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

-- ============================================================
-- 9. ENABLE ROW LEVEL SECURITY
-- ============================================================
ALTER TABLE roles             ENABLE ROW LEVEL SECURITY;
ALTER TABLE permissions       ENABLE ROW LEVEL SECURITY;
ALTER TABLE role_permissions  ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_roles        ENABLE ROW LEVEL SECURITY;
ALTER TABLE audit_logs        ENABLE ROW LEVEL SECURITY;
ALTER TABLE system_settings   ENABLE ROW LEVEL SECURITY;
