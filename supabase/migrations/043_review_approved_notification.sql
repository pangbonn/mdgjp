-- Migration 043: FCM token + trigger เมื่อ review ได้รับการอนุมัติ

-- 1. เพิ่ม fcm_token ใน profiles (Flutter app บันทึกหลัง login)
ALTER TABLE profiles
  ADD COLUMN IF NOT EXISTS fcm_token text;

-- 2. Helper: ส่ง push notification ผ่าน send-push Edge Function
CREATE OR REPLACE FUNCTION _call_send_push(payload JSONB)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, vault
AS $$
DECLARE
  v_url TEXT := 'https://vwcmkuoydhbjafryzrmq.supabase.co/functions/v1/send-push';
  v_key TEXT;
BEGIN
  SELECT decrypted_secret INTO v_key
  FROM vault.decrypted_secrets
  WHERE name = 'service_role_key'
  LIMIT 1;

  IF v_key IS NULL OR v_key = '' THEN
    RAISE NOTICE '[push] Vault secret "service_role_key" not found — skipping push';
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

-- 3. Trigger function: review.status → 'approved' → email + push
CREATE OR REPLACE FUNCTION trigger_review_approved()
RETURNS TRIGGER LANGUAGE plpgsql SECURITY DEFINER AS $$
DECLARE
  v_user_id uuid;
BEGIN
  IF OLD.status IS DISTINCT FROM NEW.status AND NEW.status = 'approved' THEN

    -- หา user_id จาก booking ที่ผูกกับรีวิว
    IF NEW.booking_id IS NOT NULL THEN
      SELECT user_id INTO v_user_id
      FROM bookings
      WHERE id = NEW.booking_id;
    END IF;

    IF v_user_id IS NOT NULL THEN
      -- Email แจ้งลูกค้าว่ารีวิวได้รับการเผยแพร่
      PERFORM _call_send_email(jsonb_build_object(
        'template',  'review_approved',
        'review_id', NEW.id::text,
        'user_id',   v_user_id::text
      ));

      -- Push notification ผ่าน FCM
      PERFORM _call_send_push(jsonb_build_object(
        'template',   'review_approved',
        'user_id',    v_user_id::text,
        'trip_name',  COALESCE(NEW.trip_name, ''),
        'tour_id',    COALESCE(NEW.tour_id::text, '')
      ));
    END IF;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_review_approved ON reviews;
CREATE TRIGGER trg_review_approved
  AFTER UPDATE ON reviews
  FOR EACH ROW EXECUTE FUNCTION trigger_review_approved();
