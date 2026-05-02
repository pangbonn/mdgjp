-- ============================================================
-- 024_social_media_settings.sql
-- เพิ่ม settings ช่องทาง Social Media
-- LINE | Facebook | TikTok | Instagram
-- ============================================================

INSERT INTO system_settings (key, value, description) VALUES
  ('social_line',      '"@mardatour"',  'LINE Official Account ID'),
  ('social_facebook',  '"mardatour"',   'Facebook Page username หรือ URL'),
  ('social_tiktok',    '"@mardatour"',  'TikTok username'),
  ('social_instagram', '"@mardatour"',  'Instagram username')
ON CONFLICT (key) DO NOTHING;
