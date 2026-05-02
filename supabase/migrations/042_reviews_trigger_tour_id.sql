-- Migration 042: อัปเดต trigger ให้ set tour_id เมื่อสร้าง pending review

CREATE OR REPLACE FUNCTION trigger_email_review_invitation()
RETURNS TRIGGER LANGUAGE plpgsql SECURITY DEFINER AS $$
DECLARE
  booking_rec RECORD;
  review_id   uuid;
  v_tour_id   uuid;
BEGIN
  IF NEW.status = 'completed' AND (OLD.status IS DISTINCT FROM 'completed') THEN
    -- หา tour_id จาก package
    SELECT tour_id INTO v_tour_id FROM packages WHERE id = NEW.package_id;

    FOR booking_rec IN
      SELECT id FROM bookings
      WHERE  package_id = NEW.package_id
        AND  status IN ('confirmed', 'completed', 'fully_paid')
    LOOP
      INSERT INTO reviews (booking_id, tour_id, source, status, is_active, sort_order, body, photo_urls)
      VALUES (booking_rec.id, v_tour_id, 'customer', 'pending', false, 999, '', '{}')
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
