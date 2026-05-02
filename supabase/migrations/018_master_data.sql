-- ============================================================
-- Migration 018: Master Data Tables
-- Tour Booking System
--
-- สร้างตาราง master data ที่ทั้ง staff-web และ customer-web
-- ใช้ร่วมกันผ่าน Supabase public API
--
-- ── ตารางที่สร้าง ─────────────────────────────────────────
--   special_food_options — ตัวเลือกอาหารพิเศษของผู้โดยสาร
-- ============================================================

-- ============================================================
-- 1. SPECIAL_FOOD_OPTIONS
-- ============================================================
CREATE TABLE IF NOT EXISTS special_food_options (
  id          UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  code        TEXT        NOT NULL UNIQUE,   -- ค่าที่เก็บใน travelers.special_food
  label_th    TEXT        NOT NULL,          -- ชื่อภาษาไทย (แสดงใน UI)
  label_en    TEXT        NOT NULL,          -- ชื่อภาษาอังกฤษ (customer web)
  description_th TEXT,                       -- คำอธิบายเพิ่มเติม (แสดงในฟอร์มลูกค้า)
  icon        TEXT        NOT NULL DEFAULT '',
  sort_order  INT         NOT NULL DEFAULT 0,
  is_active   BOOLEAN     NOT NULL DEFAULT true,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_special_food_options_code      ON special_food_options(code);
CREATE INDEX IF NOT EXISTS idx_special_food_options_sort      ON special_food_options(sort_order) WHERE is_active;

CREATE OR REPLACE TRIGGER special_food_options_updated_at
  BEFORE UPDATE ON special_food_options
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================================
-- 2. SEED DATA
-- ============================================================
INSERT INTO special_food_options (code, label_th, label_en, description_th, icon, sort_order) VALUES
  ('none',       'ทานได้ทุกอย่าง',   'No restriction',   NULL,                                             '',   0),
  ('vegetarian', 'มังสวิรัติ',        'Vegetarian',       'ไม่ทานเนื้อสัตว์ ทานได้นม/ไข่',               '🥦', 1),
  ('vegan',      'วีแกน',             'Vegan',            'ไม่ทานผลิตภัณฑ์จากสัตว์ทุกชนิด',              '🌱', 2),
  ('halal',      'ฮาลาล',             'Halal',            'อาหารฮาลาลตามหลักศาสนาอิสลาม',                '☪️', 3),
  ('allergy',    'แพ้อาหาร',          'Food allergy',     'มีอาหารที่แพ้ — กรุณาระบุรายละเอียด',          '⚠️', 4),
  ('other',      'ความต้องการอื่นๆ',  'Other',            'ความต้องการด้านอาหารอื่น — กรุณาระบุรายละเอียด', '🍽', 5)
ON CONFLICT (code) DO UPDATE SET
  label_th       = EXCLUDED.label_th,
  label_en       = EXCLUDED.label_en,
  description_th = EXCLUDED.description_th,
  icon           = EXCLUDED.icon,
  sort_order     = EXCLUDED.sort_order,
  updated_at     = now();

-- ============================================================
-- 3. RLS
-- ============================================================
ALTER TABLE special_food_options ENABLE ROW LEVEL SECURITY;

-- Public read — ทั้ง staff และ customer web (ไม่ต้อง login) อ่านได้
CREATE POLICY "special_food_options_public_read" ON special_food_options
  FOR SELECT USING (is_active = true);

-- Staff admin เท่านั้น insert/update/delete
CREATE POLICY "special_food_options_admin_manage" ON special_food_options
  FOR ALL USING (has_permission('admin.system_settings'));
