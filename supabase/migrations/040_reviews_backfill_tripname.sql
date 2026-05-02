-- Migration 040: backfill trip_name สำหรับ customer reviews ที่ยังไม่มีชื่อทริป

UPDATE reviews r
SET    trip_name = COALESCE(
         t.title_th,
         p.name
       )
FROM   bookings b
JOIN   packages p ON p.id = b.package_id
LEFT   JOIN tours t ON t.id = p.tour_id
WHERE  r.booking_id = b.id
  AND  (r.trip_name IS NULL OR r.trip_name = '');
