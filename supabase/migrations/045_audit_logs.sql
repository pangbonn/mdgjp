-- ============================================================
-- Migration 045: Audit Logs
-- สร้างตาราง audit_logs + trigger function สำหรับ log การ
-- เปลี่ยนแปลงข้อมูลใน tables หลัก
-- ============================================================

-- ── 1. Create audit_logs table ───────────────────────────────
CREATE TABLE IF NOT EXISTS public.audit_logs (
  id          uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id     uuid        REFERENCES public.profiles(id) ON DELETE SET NULL,
  action      text        NOT NULL CHECK (action IN ('INSERT', 'UPDATE', 'DELETE')),
  table_name  text        NOT NULL,
  record_id   text,
  old_data    jsonb,
  new_data    jsonb,
  ip_address  text,
  user_agent  text,
  created_at  timestamptz NOT NULL DEFAULT now()
);

-- Index สำหรับ query บ่อยๆ
CREATE INDEX IF NOT EXISTS idx_audit_logs_created_at  ON public.audit_logs (created_at DESC);
CREATE INDEX IF NOT EXISTS idx_audit_logs_table_name  ON public.audit_logs (table_name);
CREATE INDEX IF NOT EXISTS idx_audit_logs_user_id     ON public.audit_logs (user_id);
CREATE INDEX IF NOT EXISTS idx_audit_logs_action      ON public.audit_logs (action);

-- ── 2. RLS ───────────────────────────────────────────────────
ALTER TABLE public.audit_logs ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "audit_logs_select"         ON public.audit_logs;
DROP POLICY IF EXISTS "audit_logs_insert_service" ON public.audit_logs;

-- เฉพาะ admin.view_audit_log ถึงจะอ่านได้
CREATE POLICY "audit_logs_select" ON public.audit_logs
  FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.user_roles ur
      JOIN public.role_permissions rp ON rp.role_id = ur.role_id
      JOIN public.permissions p       ON p.id = rp.permission_id
      WHERE ur.user_id = auth.uid()
        AND p.code = 'admin.view_audit_log'
    )
  );

-- Service role เขียนได้ (trigger ใช้ service_role key)
CREATE POLICY "audit_logs_insert_service" ON public.audit_logs
  FOR INSERT
  WITH CHECK (true);

-- ── 3. Trigger function ──────────────────────────────────────
CREATE OR REPLACE FUNCTION public.fn_audit_log()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_user_id   uuid;
  v_record_id text;
  v_old_data  jsonb;
  v_new_data  jsonb;
BEGIN
  -- ดึง user id จาก JWT (ถ้า RLS context มี)
  BEGIN
    v_user_id := auth.uid();
  EXCEPTION WHEN OTHERS THEN
    v_user_id := NULL;
  END;

  -- record_id — ดึงจาก jsonb เพื่อรองรับตารางที่ไม่มี column id
  IF TG_OP = 'DELETE' THEN
    v_old_data  := to_jsonb(OLD);
    v_new_data  := NULL;
    v_record_id := v_old_data->>'id';
  ELSIF TG_OP = 'INSERT' THEN
    v_old_data  := NULL;
    v_new_data  := to_jsonb(NEW);
    v_record_id := v_new_data->>'id';
  ELSE -- UPDATE
    v_old_data  := to_jsonb(OLD);
    v_new_data  := to_jsonb(NEW);
    v_record_id := v_new_data->>'id';
  END IF;

  INSERT INTO public.audit_logs (
    user_id, action, table_name, record_id,
    old_data, new_data
  ) VALUES (
    v_user_id,
    TG_OP,
    TG_TABLE_NAME,
    v_record_id,
    v_old_data,
    v_new_data
  );

  RETURN NULL; -- AFTER trigger ไม่ต้อง return row
END;
$$;

-- ── 4. Attach triggers to auditable tables ───────────────────
-- roles
DROP TRIGGER IF EXISTS trg_audit_roles ON public.roles;
CREATE TRIGGER trg_audit_roles
  AFTER INSERT OR UPDATE OR DELETE ON public.roles
  FOR EACH ROW EXECUTE FUNCTION public.fn_audit_log();

-- user_roles
DROP TRIGGER IF EXISTS trg_audit_user_roles ON public.user_roles;
CREATE TRIGGER trg_audit_user_roles
  AFTER INSERT OR UPDATE OR DELETE ON public.user_roles
  FOR EACH ROW EXECUTE FUNCTION public.fn_audit_log();

-- tours
DROP TRIGGER IF EXISTS trg_audit_tours ON public.tours;
CREATE TRIGGER trg_audit_tours
  AFTER INSERT OR UPDATE OR DELETE ON public.tours
  FOR EACH ROW EXECUTE FUNCTION public.fn_audit_log();

-- packages
DROP TRIGGER IF EXISTS trg_audit_packages ON public.packages;
CREATE TRIGGER trg_audit_packages
  AFTER INSERT OR UPDATE OR DELETE ON public.packages
  FOR EACH ROW EXECUTE FUNCTION public.fn_audit_log();

-- bookings
DROP TRIGGER IF EXISTS trg_audit_bookings ON public.bookings;
CREATE TRIGGER trg_audit_bookings
  AFTER INSERT OR UPDATE OR DELETE ON public.bookings
  FOR EACH ROW EXECUTE FUNCTION public.fn_audit_log();

-- payments
DROP TRIGGER IF EXISTS trg_audit_payments ON public.payments;
CREATE TRIGGER trg_audit_payments
  AFTER INSERT OR UPDATE OR DELETE ON public.payments
  FOR EACH ROW EXECUTE FUNCTION public.fn_audit_log();

-- system_settings (ถ้ามีตาราง)
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema = 'public' AND table_name = 'system_settings') THEN
    DROP TRIGGER IF EXISTS trg_audit_system_settings ON public.system_settings;
    CREATE TRIGGER trg_audit_system_settings
      AFTER INSERT OR UPDATE OR DELETE ON public.system_settings
      FOR EACH ROW EXECUTE FUNCTION public.fn_audit_log();
  END IF;
END $$;

-- refund_requests (ถ้ามีตาราง)
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema = 'public' AND table_name = 'refund_requests') THEN
    DROP TRIGGER IF EXISTS trg_audit_refund_requests ON public.refund_requests;
    CREATE TRIGGER trg_audit_refund_requests
      AFTER INSERT OR UPDATE OR DELETE ON public.refund_requests
      FOR EACH ROW EXECUTE FUNCTION public.fn_audit_log();
  END IF;
END $$;
