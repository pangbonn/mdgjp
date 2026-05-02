-- ============================================================
-- Migration 000: Profiles Table
-- Phase A-0 (รันก่อน 001) | Tour Booking System
--
-- ต้องรันไฟล์นี้ก่อนทุก migration อื่น
--
-- ── สิ่งที่สร้าง ──────────────────────────────────────────
--   1. profiles table (base + staff fields รวมกัน)
--   2. Trigger: handle_new_user() — auto-create profile เมื่อสมัครสมาชิก
--   3. RLS: profiles
--   4. Notes เกี่ยวกับ staff_profiles (ดูด้านล่าง)
--
-- ── Architectural Decision ────────────────────────────────
--   backend.md ออกแบบ staff_profiles เป็น table แยก (one-to-one กับ profiles)
--   admin.md ตัดสินใจ MERGE staff fields เข้า profiles โดยตรง
--
--   เหตุผลที่เลือก merge:
--     - ลด JOIN ที่ไม่จำเป็น (ทุก query ต้องรู้ is_staff อยู่แล้ว)
--     - staff fields เพิ่มขึ้นเป็น nullable columns — ไม่กระทบ customer rows
--     - ง่ายกว่าในการ query ผ่าน RLS (ไม่ต้อง JOIN staff_profiles)
--     - staff_profiles (backend.md) จึงไม่ถูกสร้างในโปรเจกต์นี้
--       แต่ field ที่สำคัญถูกรวมไว้ใน profiles แล้ว
--
-- ── ลำดับ migration ──────────────────────────────────────
--   000_profiles_table.sql        ← ไฟล์นี้
--   001_rbac_tables.sql           ← สร้าง RBAC tables (อ้างอิง profiles)
--   002–006                       ← seed + functions + RLS
-- ============================================================

-- ============================================================
-- 1. PROFILES TABLE
-- ============================================================
CREATE TABLE IF NOT EXISTS profiles (

  -- ── Identity (ผูกกับ Supabase Auth) ───────────────────────
  id              UUID        PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  email           TEXT        NOT NULL,
  phone           TEXT,

  -- ── ชื่อ (ภาษาไทยบังคับ, อังกฤษ optional) ────────────────
  first_name_th   TEXT,
  last_name_th    TEXT,
  first_name_en   TEXT,
  last_name_en    TEXT,

  -- ── รูปโปรไฟล์ ────────────────────────────────────────────
  avatar_url      TEXT,

  -- ── Auth Provider ─────────────────────────────────────────
  auth_provider   TEXT        NOT NULL DEFAULT 'email'
                  CHECK (auth_provider IN ('email', 'google', 'facebook', 'apple', 'phone')),
  google_id       TEXT,                       -- Google User ID (nullable)

  -- ── Legacy Role (hardcode — จะ deprecated หลัง RBAC เสร็จ) ─
  -- หมายเหตุ: ห้ามใช้ column นี้ใน RLS หรือ business logic ใหม่
  --   ใช้ has_permission() จาก user_roles แทนทุกกรณี
  --   column นี้เก็บไว้ชั่วคราว จะลบใน migration 007_deprecate_role_column.sql
  role            TEXT        NOT NULL DEFAULT 'user'
                  CHECK (role IN (
                    'user',
                    'admin',
                    'staff_sales',
                    'staff_guide',
                    'staff_equipment',
                    'staff_finance',
                    'staff_cs',
                    'staff_content'
                  )),

  -- ── สถานะโปรไฟล์ ──────────────────────────────────────────
  is_profile_complete BOOLEAN NOT NULL DEFAULT false,
                  -- false = ยังไม่กรอกข้อมูลครบ (เบอร์โทร, ชื่อ ฯลฯ)
                  -- Redirect ไปหน้า complete-profile ถ้า false

  -- ── Staff Fields (nullable — เฉพาะ staff เท่านั้นที่มีค่า) ─
  -- (merged จาก staff_profiles ใน backend.md — ดู Architectural Decision ด้านบน)
  is_staff            BOOLEAN NOT NULL DEFAULT false,
  is_active           BOOLEAN NOT NULL DEFAULT true,
                  -- false = ระงับ account (ใช้ทั้ง customer และ staff)

  employee_code       TEXT    UNIQUE,         -- "EMP-001" (staff เท่านั้น)
  department          TEXT,                   -- แผนก เช่น "ฝ่ายขาย"
  position            TEXT,                   -- ตำแหน่ง เช่น "Sales Executive"
  phone_internal      TEXT,                   -- เบอร์ภายใน เช่น "ext.101"
  start_date          DATE,                   -- วันเริ่มงาน
  supervisor_id       UUID REFERENCES profiles(id) ON DELETE SET NULL,
                  -- หัวหน้างาน (nullable, self-referential)
  deactivated_at      TIMESTAMPTZ,            -- เวลาที่ระงับ account
  deactivated_by      UUID REFERENCES profiles(id) ON DELETE SET NULL,
                  -- ใคร deactivate (admin)
  notes               TEXT,                   -- หมายเหตุ internal (ไม่แสดงต่อ user)

  -- ── Timestamps ────────────────────────────────────────────
  created_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at      TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Index สำหรับ query ที่ใช้บ่อย
CREATE INDEX IF NOT EXISTS idx_profiles_email        ON profiles(email);
CREATE INDEX IF NOT EXISTS idx_profiles_is_staff     ON profiles(is_staff);
CREATE INDEX IF NOT EXISTS idx_profiles_is_active    ON profiles(is_active);
CREATE INDEX IF NOT EXISTS idx_profiles_employee_code ON profiles(employee_code) WHERE employee_code IS NOT NULL;

-- ============================================================
-- 2. AUTO-UPDATE updated_at
-- ============================================================
-- (ใช้ function update_updated_at_column() จาก 001_rbac_tables.sql)
-- ถ้ารันไฟล์นี้แยก ให้สร้าง function ก่อน:
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;

CREATE OR REPLACE TRIGGER profiles_updated_at
  BEFORE UPDATE ON profiles
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

-- ============================================================
-- 3. TRIGGER: handle_new_user()
--    สร้าง profiles row อัตโนมัติเมื่อ user สมัครสมาชิก
--
--    Supabase Auth trigger นี้คือ pattern มาตรฐาน
--    อ้างอิง: https://supabase.com/docs/guides/auth/managing-user-data
--
--    ทำงาน:
--      - Email signup → สร้าง profile เปล่า รอให้กรอก first_name_th ฯลฯ
--      - Google login → ดึง name + avatar จาก raw_user_meta_data
--      - Staff (สร้างผ่าน Edge Function) → ส่ง metadata เพิ่มเติมมาด้วย
-- ============================================================
CREATE OR REPLACE FUNCTION handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_first_name_th TEXT;
  v_last_name_th  TEXT;
  v_avatar_url    TEXT;
  v_provider      TEXT;
  v_google_id     TEXT;
BEGIN
  -- ดึง auth_provider
  v_provider := NEW.app_metadata ->> 'provider';
  IF v_provider IS NULL THEN
    v_provider := 'email';
  END IF;

  -- Google login: ดึงชื่อจาก raw_user_meta_data
  IF v_provider = 'google' THEN
    -- Google ส่ง full_name หรือ name มาใน metadata
    v_first_name_th := split_part(
      COALESCE(NEW.raw_user_meta_data ->> 'full_name', NEW.raw_user_meta_data ->> 'name', ''),
      ' ', 1
    );
    v_last_name_th := split_part(
      COALESCE(NEW.raw_user_meta_data ->> 'full_name', NEW.raw_user_meta_data ->> 'name', ''),
      ' ', 2
    );
    v_avatar_url   := NEW.raw_user_meta_data ->> 'avatar_url';
    v_google_id    := NEW.raw_user_meta_data ->> 'provider_id';
  ELSE
    -- Email / Phone signup: อาจส่ง first_name_th มาใน metadata (เช่น staff-create edge function)
    v_first_name_th := NEW.raw_user_meta_data ->> 'first_name_th';
    v_last_name_th  := NEW.raw_user_meta_data ->> 'last_name_th';
    v_avatar_url    := NULL;
    v_google_id     := NULL;
  END IF;

  INSERT INTO public.profiles (
    id,
    email,
    phone,
    first_name_th,
    last_name_th,
    avatar_url,
    auth_provider,
    google_id,
    role,
    is_profile_complete
  ) VALUES (
    NEW.id,
    COALESCE(NEW.email, ''),
    NEW.phone,
    v_first_name_th,
    v_last_name_th,
    v_avatar_url,
    v_provider,
    v_google_id,
    'user',    -- default role — staff เปลี่ยน role ได้ภายหลัง
    CASE
      WHEN v_first_name_th IS NOT NULL AND v_first_name_th != '' THEN false
      ELSE false
    END
  )
  ON CONFLICT (id) DO UPDATE SET
    -- อัปเดต email ถ้า user เปลี่ยน (เช่น Google login ครั้งแรก)
    email         = EXCLUDED.email,
    avatar_url    = COALESCE(EXCLUDED.avatar_url, profiles.avatar_url),
    google_id     = COALESCE(EXCLUDED.google_id, profiles.google_id),
    auth_provider = EXCLUDED.auth_provider,
    updated_at    = now();

  RETURN NEW;
END;
$$;

-- ผูก trigger กับ auth.users (รันหลังจาก INSERT ทุกครั้ง)
CREATE OR REPLACE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION handle_new_user();

-- ============================================================
-- 4. ENABLE ROW LEVEL SECURITY
-- ============================================================
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;

-- RLS policies สำหรับ profiles อยู่ใน 006_rls_policies.sql
-- (ต้องรันหลัง 005 เพราะใช้ has_permission() และ is_staff_user())

-- ── Temporary policies (ใช้ระหว่าง dev ก่อนที่ 006 จะรัน) ──
-- ลบออกได้เมื่อรัน 006 แล้ว
CREATE POLICY "profiles_select_own_temp" ON profiles
  FOR SELECT
  USING (id = auth.uid());

CREATE POLICY "profiles_update_own_temp" ON profiles
  FOR UPDATE
  USING (id = auth.uid())
  WITH CHECK (id = auth.uid());
