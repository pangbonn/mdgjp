-- ============================================================
-- Migration 032: Email triggers สำหรับสถานะการจอง
-- เพิ่มเติมจาก 030/031:
--   bookings UPDATE status → 'confirmed'  → ticket_confirmed
--   bookings UPDATE status → 'cancelled'  → booking_cancelled
-- ============================================================

-- ── Trigger fn: ออกตั๋ว (booking confirmed) ───────────────────
CREATE OR REPLACE FUNCTION trigger_email_ticket_confirmed()
RETURNS TRIGGER LANGUAGE plpgsql SECURITY DEFINER AS $$
BEGIN
  IF OLD.status IS DISTINCT FROM NEW.status AND NEW.status = 'confirmed' THEN
    PERFORM _call_send_email(jsonb_build_object(
      'template',   'ticket_confirmed',
      'booking_id', NEW.id
    ));
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS email_ticket_confirmed ON bookings;
CREATE TRIGGER email_ticket_confirmed
  AFTER UPDATE OF status ON bookings
  FOR EACH ROW
  EXECUTE FUNCTION trigger_email_ticket_confirmed();

-- ── Trigger fn: ยกเลิกการจอง ──────────────────────────────────
CREATE OR REPLACE FUNCTION trigger_email_booking_cancelled()
RETURNS TRIGGER LANGUAGE plpgsql SECURITY DEFINER AS $$
BEGIN
  IF OLD.status IS DISTINCT FROM NEW.status AND NEW.status = 'cancelled' THEN
    PERFORM _call_send_email(jsonb_build_object(
      'template',   'booking_cancelled',
      'booking_id', NEW.id
    ));
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS email_booking_cancelled ON bookings;
CREATE TRIGGER email_booking_cancelled
  AFTER UPDATE OF status ON bookings
  FOR EACH ROW
  EXECUTE FUNCTION trigger_email_booking_cancelled();
