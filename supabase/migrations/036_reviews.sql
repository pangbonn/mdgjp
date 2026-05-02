-- Migration 036: ตาราง reviews — สร้างหรือ patch structure ที่มีอยู่

-- สร้างใหม่ถ้ายังไม่มี
CREATE TABLE IF NOT EXISTS reviews (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid()
);

-- Drop NOT NULL ที่อาจขัดขวาง (idempotent)
ALTER TABLE reviews
  ALTER COLUMN booking_id DROP NOT NULL;

DO $$ BEGIN
  BEGIN ALTER TABLE reviews ALTER COLUMN tour_id DROP NOT NULL; EXCEPTION WHEN others THEN NULL; END;
  BEGIN ALTER TABLE reviews ALTER COLUMN user_id DROP NOT NULL; EXCEPTION WHEN others THEN NULL; END;
  BEGIN ALTER TABLE reviews ALTER COLUMN package_id DROP NOT NULL; EXCEPTION WHEN others THEN NULL; END;
END $$;

-- เพิ่ม columns ที่ขาด
ALTER TABLE reviews
  ADD COLUMN IF NOT EXISTS name         text NOT NULL DEFAULT '',
  ADD COLUMN IF NOT EXISTS avatar_url   text,
  ADD COLUMN IF NOT EXISTS trip_name    text,
  ADD COLUMN IF NOT EXISTS body         text NOT NULL DEFAULT '',
  ADD COLUMN IF NOT EXISTS photo_urls   text[] NOT NULL DEFAULT '{}',
  ADD COLUMN IF NOT EXISTS sort_order   int  NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS is_active    bool NOT NULL DEFAULT true,
  ADD COLUMN IF NOT EXISTS created_at   timestamptz NOT NULL DEFAULT now();

-- RLS
ALTER TABLE reviews ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "reviews_select_public" ON reviews;
DROP POLICY IF EXISTS "reviews_all_staff"     ON reviews;

CREATE POLICY "reviews_select_public" ON reviews
  FOR SELECT USING (is_active = true);

CREATE POLICY "reviews_all_staff" ON reviews
  FOR ALL USING (auth.role() = 'authenticated')
  WITH CHECK (auth.role() = 'authenticated');
