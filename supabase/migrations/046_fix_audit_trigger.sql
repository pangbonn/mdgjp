-- ============================================================
-- Migration 046: Fix audit trigger — handle tables without id column
-- ============================================================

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
  -- ดึง user id จาก JWT context
  BEGIN
    v_user_id := auth.uid();
  EXCEPTION WHEN OTHERS THEN
    v_user_id := NULL;
  END;

  -- ใช้ to_jsonb ก่อน แล้วดึง id จาก jsonb
  -- รองรับตารางที่ไม่มี column "id" (เช่น user_roles ที่ใช้ composite PK)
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

  RETURN NULL;
END;
$$;
