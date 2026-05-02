-- ============================================================
-- Migration 030: Email Notification Triggers
-- Tour Booking System
--
-- ส่งอีเมลอัตโนมัติเมื่อ:
--   1. bookings INSERT        → booking_confirmed
--   2. payments UPDATE status → slip_received | payment_approved | payment_rejected
--
-- ต้องการ: pg_net extension + ตั้งค่า DB settings ก่อนใช้งาน
--
-- ⚠️  ONE-TIME SETUP (รันใน Supabase SQL Editor หลัง deploy):
--   SELECT set_config('app.supabase_url', 'https://YOURREF.supabase.co', false);
--   ALTER DATABASE postgres SET app.supabase_url    = 'https://YOURREF.supabase.co';
--   ALTER DATABASE postgres SET app.service_role_key = 'eyJhbGci...YOUR_SERVICE_ROLE_KEY';
--
-- รันหลัง: 029_traveler_seat_preference.sql
-- ============================================================

-- ── 1. Enable pg_net ─────────────────────────────────────────
CREATE EXTENSION IF NOT EXISTS pg_net;

-- ── 2. Helper: call send-email Edge Function ─────────────────
CREATE OR REPLACE FUNCTION _call_send_email(payload JSONB)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_url  TEXT;
  v_key  TEXT;
BEGIN
  v_url := current_setting('app.supabase_url', true);
  v_key := current_setting('app.service_role_key', true);

  -- Skip silently if not configured (dev / first deploy)
  IF v_url IS NULL OR v_url = '' OR v_key IS NULL OR v_key = '' THEN
    RAISE NOTICE '[email] app.supabase_url or app.service_role_key not set — skipping email';
    RETURN;
  END IF;

  PERFORM net.http_post(
    url     := v_url || '/functions/v1/send-email',
    headers := jsonb_build_object(
      'Content-Type',  'application/json',
      'Authorization', 'Bearer ' || v_key
    ),
    body    := payload::text,
    timeout_milliseconds := 8000
  );
END;
$$;

-- ── 3. Trigger: bookings AFTER INSERT ────────────────────────
CREATE OR REPLACE FUNCTION trigger_email_booking_confirmed()
RETURNS TRIGGER LANGUAGE plpgsql SECURITY DEFINER AS $$
BEGIN
  PERFORM _call_send_email(jsonb_build_object(
    'template',   'booking_confirmed',
    'booking_id', NEW.id
  ));
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS email_booking_confirmed ON bookings;
CREATE TRIGGER email_booking_confirmed
  AFTER INSERT ON bookings
  FOR EACH ROW
  EXECUTE FUNCTION trigger_email_booking_confirmed();

-- ── 4. Trigger: payments AFTER UPDATE (status change) ────────
CREATE OR REPLACE FUNCTION trigger_email_payment_status()
RETURNS TRIGGER LANGUAGE plpgsql SECURITY DEFINER AS $$
BEGIN
  -- Slip uploaded → verifying
  IF OLD.status IS DISTINCT FROM NEW.status AND NEW.status = 'verifying' THEN
    PERFORM _call_send_email(jsonb_build_object(
      'template',    'slip_received',
      'payment_id',  NEW.id
    ));

  -- Payment approved (auto or manual)
  ELSIF OLD.status IS DISTINCT FROM NEW.status
    AND NEW.status IN ('auto_approved', 'success') THEN
    PERFORM _call_send_email(jsonb_build_object(
      'template',    'payment_approved',
      'payment_id',  NEW.id
    ));

  -- Payment rejected (auto or manual)
  ELSIF OLD.status IS DISTINCT FROM NEW.status
    AND NEW.status IN ('auto_rejected', 'rejected') THEN
    PERFORM _call_send_email(jsonb_build_object(
      'template',    'payment_rejected',
      'payment_id',  NEW.id
    ));
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS email_payment_status ON payments;
CREATE TRIGGER email_payment_status
  AFTER UPDATE OF status ON payments
  FOR EACH ROW
  EXECUTE FUNCTION trigger_email_payment_status();
