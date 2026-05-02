-- Migration 041: เพิ่ม tour_id ใน reviews + backfill

ALTER TABLE reviews
  ADD COLUMN IF NOT EXISTS tour_id uuid REFERENCES tours(id) ON DELETE SET NULL;

-- Backfill จาก booking_id → packages → tour_id
UPDATE reviews r
SET    tour_id = p.tour_id
FROM   bookings b
JOIN   packages p ON p.id = b.package_id
WHERE  r.booking_id = b.id
  AND  r.tour_id IS NULL;

NOTIFY pgrst, 'reload schema';
