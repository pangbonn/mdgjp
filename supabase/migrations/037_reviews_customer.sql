-- Migration 037: เพิ่ม columns customer reviews + trigger

ALTER TABLE reviews
  ADD COLUMN IF NOT EXISTS booking_id    uuid REFERENCES bookings(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS rating        int  CHECK (rating BETWEEN 1 AND 5),
  ADD COLUMN IF NOT EXISTS review_token  uuid DEFAULT gen_random_uuid(),
  ADD COLUMN IF NOT EXISTS status        text NOT NULL DEFAULT 'approved'
                                         CHECK (status IN ('pending','approved','rejected')),
  ADD COLUMN IF NOT EXISTS source        text NOT NULL DEFAULT 'cms'
                                         CHECK (source IN ('cms','customer'));

-- unique constraints
ALTER TABLE reviews
  DROP CONSTRAINT IF EXISTS reviews_review_token_key;
ALTER TABLE reviews
  ADD CONSTRAINT reviews_review_token_key UNIQUE (review_token);

ALTER TABLE reviews
  DROP CONSTRAINT IF EXISTS reviews_booking_id_unique;
ALTER TABLE reviews
  ADD CONSTRAINT reviews_booking_id_unique UNIQUE (booking_id);

-- Trigger เมื่อ trip_statuses.status → 'completed'
CREATE OR REPLACE FUNCTION trigger_email_review_invitation()
RETURNS TRIGGER LANGUAGE plpgsql SECURITY DEFINER AS $$
DECLARE
  booking_rec RECORD;
  review_id   uuid;
BEGIN
  IF NEW.status = 'completed' AND (OLD.status IS DISTINCT FROM 'completed') THEN
    FOR booking_rec IN
      SELECT id FROM bookings
      WHERE  package_id = NEW.package_id
        AND  status IN ('confirmed', 'completed', 'fully_paid')
    LOOP
      INSERT INTO reviews (booking_id, source, status, is_active, sort_order, body, photo_urls)
      VALUES (booking_rec.id, 'customer', 'pending', false, 999, '', '{}')
      ON CONFLICT (booking_id) DO NOTHING
      RETURNING id INTO review_id;

      IF review_id IS NOT NULL THEN
        PERFORM _call_send_email(jsonb_build_object(
          'template',   'review_invitation',
          'booking_id', booking_rec.id::text
        ));
      END IF;
    END LOOP;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_trip_completed_review ON trip_statuses;
CREATE TRIGGER trg_trip_completed_review
  AFTER UPDATE ON trip_statuses
  FOR EACH ROW EXECUTE FUNCTION trigger_email_review_invitation();
