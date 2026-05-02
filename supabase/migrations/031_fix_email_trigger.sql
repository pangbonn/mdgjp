-- ============================================================
-- Migration 031: Fix email trigger — use Vault + hardcoded URL
-- แก้ปัญหา:
--   1. ALTER DATABASE SET ไม่ได้บน Supabase hosted → ใช้ Vault แทน
--   2. ส่งเมลซ้ำ (trigger + app code) → trigger จัดการแค่ auto events
--      paymentStore จัดการ manual approve/reject เอง
--
-- หลัง push migration รัน 1 ครั้งใน SQL Editor:
--   SELECT vault.create_secret(
--     'service_role_key',
--     'eyJhbGci...YOUR_SERVICE_ROLE_KEY',
--     'Supabase service role key for internal email triggers'
--   );
-- ============================================================

-- ── อัปเดต helper function: URL hardcode, key จาก Vault ─────
CREATE OR REPLACE FUNCTION _call_send_email(payload JSONB)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, vault
AS $$
DECLARE
  -- Project URL คงที่ (ไม่ใช่ secret)
  v_url TEXT := 'https://vwcmkuoydhbjafryzrmq.supabase.co/functions/v1/send-email';
  v_key TEXT;
BEGIN
  -- อ่าน service role key จาก Supabase Vault
  SELECT decrypted_secret INTO v_key
  FROM vault.decrypted_secrets
  WHERE name = 'service_role_key'
  LIMIT 1;

  IF v_key IS NULL OR v_key = '' THEN
    RAISE NOTICE '[email] Vault secret "service_role_key" not found — skipping email';
    RETURN;
  END IF;

  PERFORM net.http_post(
    url     := v_url,
    headers := jsonb_build_object(
      'Content-Type',  'application/json',
      'Authorization', 'Bearer ' || v_key
    ),
    body    := payload::text,
    timeout_milliseconds := 8000
  );
END;
$$;

-- ── อัปเดต payment trigger: จัดการแค่ auto events ───────────
-- manual approve/reject → paymentStore ส่งเองแล้ว (ไม่ต้องซ้ำ)
CREATE OR REPLACE FUNCTION trigger_email_payment_status()
RETURNS TRIGGER LANGUAGE plpgsql SECURITY DEFINER AS $$
BEGIN
  -- Slip uploaded → verifying (ลูกค้าอัปโหลดสลิป)
  IF OLD.status IS DISTINCT FROM NEW.status AND NEW.status = 'verifying' THEN
    PERFORM _call_send_email(jsonb_build_object(
      'template',   'slip_received',
      'payment_id', NEW.id
    ));

  -- Auto approved โดย Slip2Go AI
  ELSIF OLD.status IS DISTINCT FROM NEW.status AND NEW.status = 'auto_approved' THEN
    PERFORM _call_send_email(jsonb_build_object(
      'template',   'payment_approved',
      'payment_id', NEW.id
    ));

  -- Auto rejected โดย Slip2Go AI
  ELSIF OLD.status IS DISTINCT FROM NEW.status AND NEW.status = 'auto_rejected' THEN
    PERFORM _call_send_email(jsonb_build_object(
      'template',   'payment_rejected',
      'payment_id', NEW.id
    ));

  -- manual 'success' / 'rejected' → paymentStore จัดการเองแล้ว
  END IF;

  RETURN NEW;
END;
$$;
