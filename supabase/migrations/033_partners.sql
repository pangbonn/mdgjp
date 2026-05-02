-- ============================================================
-- Migration 033: Partners / Sponsors table
-- ============================================================

CREATE TABLE IF NOT EXISTS partners (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name        TEXT NOT NULL,
  abbr        TEXT NOT NULL,           -- ตัวอักษรย่อสำหรับ avatar icon
  color       TEXT NOT NULL DEFAULT '#1B4332',  -- hex color ของ icon
  tag         TEXT NOT NULL DEFAULT '',         -- คำอธิบายสั้น เช่น "สายการบิน"
  url         TEXT NOT NULL DEFAULT '#',
  logo_url    TEXT,                    -- optional logo image URL
  sort_order  INT  NOT NULL DEFAULT 0,
  is_active   BOOLEAN NOT NULL DEFAULT true,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- RLS
ALTER TABLE partners ENABLE ROW LEVEL SECURITY;

-- ทุกคนอ่านได้ (public)
CREATE POLICY "partners_select_public" ON partners
  FOR SELECT USING (is_active = true);

-- staff เท่านั้นที่แก้ไขได้
CREATE POLICY "partners_all_staff" ON partners
  FOR ALL USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE id = auth.uid() AND role IN ('admin', 'manager', 'staff')
    )
  );

-- Seed ข้อมูลเริ่มต้น
INSERT INTO partners (name, abbr, color, tag, url, sort_order) VALUES
  ('ททท.',       'TAT', '#0057A8', 'การท่องเที่ยวแห่งประเทศไทย', 'https://www.tourismthailand.org', 1),
  ('Klook',      'KL',  '#FF5722', 'Online Travel Platform',       'https://www.klook.com',           2),
  ('AirAsia',    'AA',  '#E31837', 'สายการบิน',                    'https://www.airasia.com',         3),
  ('Agoda',      'AG',  '#5C2D91', 'ที่พักและโรงแรม',              'https://www.agoda.com',           4),
  ('กสิกรไทย',  'KBA', '#138f2d', 'ธนาคาร',                       'https://www.kasikornbank.com',    5),
  ('Slip2Go',    'S2G', '#1B4332', 'ยืนยันสลิป AI',                '#',                               6)
ON CONFLICT DO NOTHING;
