-- ============================================================
-- Migration 022: Homepage Marketing Features
-- Tour Booking System
--
-- เพิ่ม:
--   1. tours.is_featured    — ขึ้น Hero Banner
--   2. tours.sort_order     — staff ควบคุม ordering หน้าแรก
--   3. reviews              — รีวิวจากลูกค้า (ต้องจองจริง)
--   4. view: v_tour_cards   — ข้อมูลพร้อมแสดงหน้าแรก/listing
--
-- รันหลัง: 021_booking_refund_bank_info.sql
-- ============================================================

-- ============================================================
-- 1. tours — เพิ่ม is_featured, sort_order
-- ============================================================
ALTER TABLE tours
  ADD COLUMN IF NOT EXISTS is_featured  BOOLEAN NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS sort_order   INT     NOT NULL DEFAULT 0;

COMMENT ON COLUMN tours.is_featured IS 'ขึ้น Hero Banner หน้าแรก (staff เปิด/ปิด)';
COMMENT ON COLUMN tours.sort_order  IS 'ลำดับการแสดงผลหน้าแรก (0 = แสดงก่อน)';

CREATE INDEX IF NOT EXISTS idx_tours_is_featured ON tours(is_featured) WHERE is_featured = true;
CREATE INDEX IF NOT EXISTS idx_tours_sort_order  ON tours(sort_order, created_at DESC);

-- ============================================================
-- 2. reviews — รีวิวจากลูกค้าที่จองจริง
-- ============================================================
CREATE TABLE IF NOT EXISTS reviews (
  id           UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  booking_id   UUID        NOT NULL REFERENCES bookings(id)  ON DELETE RESTRICT,
  tour_id      UUID        NOT NULL REFERENCES tours(id)     ON DELETE CASCADE,
  user_id      UUID        NOT NULL REFERENCES profiles(id)  ON DELETE RESTRICT,

  -- ── เนื้อหา ──────────────────────────────────────────────
  rating       INT         NOT NULL CHECK (rating BETWEEN 1 AND 5),
  title        TEXT,                           -- หัวข้อรีวิว (optional)
  body         TEXT        NOT NULL,           -- เนื้อหารีวิว
  photos       JSONB       NOT NULL DEFAULT '[]', -- ["url1","url2"] (Supabase Storage)

  -- ── การแสดงผล ─────────────────────────────────────────────
  is_published BOOLEAN     NOT NULL DEFAULT false,  -- staff อนุมัติก่อนแสดง
  is_featured  BOOLEAN     NOT NULL DEFAULT false,  -- แสดงหน้าแรก (testimonials section)
  published_at TIMESTAMPTZ,

  created_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at   TIMESTAMPTZ NOT NULL DEFAULT now(),

  -- 1 booking → 1 review ต่อทัวร์
  UNIQUE (booking_id, tour_id)
);

CREATE INDEX IF NOT EXISTS idx_reviews_tour_id     ON reviews(tour_id);
CREATE INDEX IF NOT EXISTS idx_reviews_is_published ON reviews(is_published) WHERE is_published = true;
CREATE INDEX IF NOT EXISTS idx_reviews_is_featured  ON reviews(is_featured)  WHERE is_featured  = true;
CREATE INDEX IF NOT EXISTS idx_reviews_rating       ON reviews(rating);

CREATE OR REPLACE TRIGGER reviews_updated_at
  BEFORE UPDATE ON reviews
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================================
-- 3. RLS: reviews
-- ============================================================
ALTER TABLE reviews ENABLE ROW LEVEL SECURITY;

-- ลูกค้าอ่านได้เฉพาะ published
CREATE POLICY "reviews_select_published" ON reviews
  FOR SELECT USING (is_published = true);

-- ลูกค้าอ่านรีวิวตัวเองได้ (รวม draft ที่ยังไม่ approve)
CREATE POLICY "reviews_select_own" ON reviews
  FOR SELECT USING (user_id = auth.uid());

-- ลูกค้าเขียนรีวิวได้เฉพาะการจองของตัวเอง (status = completed)
CREATE POLICY "reviews_insert" ON reviews
  FOR INSERT WITH CHECK (
    user_id = auth.uid()
    AND booking_id IN (
      SELECT id FROM bookings
      WHERE user_id = auth.uid()
        AND status = 'completed'
    )
  );

-- ลูกค้าแก้รีวิวตัวเองได้ (ก่อน publish)
CREATE POLICY "reviews_update_own" ON reviews
  FOR UPDATE
  USING  (user_id = auth.uid() AND is_published = false)
  WITH CHECK (user_id = auth.uid());

-- Staff อ่าน/approve/feature
CREATE POLICY "reviews_select_staff" ON reviews
  FOR SELECT USING (has_permission('bookings.read'));

CREATE POLICY "reviews_manage_staff" ON reviews
  FOR UPDATE
  USING     (has_permission('content.manage_tours'))
  WITH CHECK(has_permission('content.manage_tours'));

-- ============================================================
-- 4. View: v_tour_cards — ข้อมูลพร้อมใช้งานหน้าแรก / listing
--    ดึงครั้งเดียวได้: ราคาต่ำสุด, ที่นั่งรวม, จำนวนจอง, rating
-- ============================================================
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
GROUP BY t.id;

-- RLS-safe: view inherit policies ของ tours (is_active filter อยู่ใน WHERE)
-- anon / customer อ่าน v_tour_cards ได้เลย (เฉพาะ is_active tours)
