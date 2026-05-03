-- Migration 050: Exclude soft-deleted tours from v_tour_cards
-- Recreate view with deleted_at IS NULL filter

CREATE OR REPLACE VIEW v_tour_cards AS
SELECT
  t.id,
  t.title_th,
  t.title_en,
  t.location,
  t.duration_days,
  t.duration_nights,
  t.category,
  t.cover_image_url,
  t.gallery_urls,
  t.highlights,
  t.min_age,
  t.max_age,
  t.is_featured,
  t.sort_order,
  t.created_at,

  -- ── ราคา ──────────────────────────────────────────────────
  MIN(p.price_adult)                                  AS min_price,
  MIN(p.early_bird_discount)                          AS early_bird_discount,
  MIN(p.early_bird_deadline)                          AS early_bird_deadline,

  -- ── ที่นั่ง ────────────────────────────────────────────────
  SUM(p.available_seats)                              AS total_available_seats,
  SUM(p.total_seats)                                  AS total_seats,
  BOOL_OR(p.status = 'open')                          AS has_open_package,
  BOOL_OR(p.status = 'tentative')                     AS has_tentative_package,
  BOOL_OR(p.status = 'full')                          AS all_full,

  -- ── ยอดนิยม ───────────────────────────────────────────────
  COUNT(DISTINCT b.id)                                AS booking_count,
  COUNT(DISTINCT b.user_id)                           AS unique_travelers,

  -- ── รีวิว ─────────────────────────────────────────────────
  COUNT(DISTINCT r.id)                                AS review_count,
  ROUND(AVG(r.rating)::NUMERIC, 1)                    AS avg_rating

FROM tours t
LEFT JOIN packages p ON p.tour_id = t.id
  AND p.status IN ('tentative', 'open', 'full')
LEFT JOIN bookings b ON b.package_id = p.id
  AND b.status NOT IN ('cancelled')
LEFT JOIN reviews r ON r.tour_id = t.id
  AND r.is_published = true
WHERE t.is_active = true
  AND t.deleted_at IS NULL
GROUP BY t.id;
