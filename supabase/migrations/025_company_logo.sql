-- ============================================================
-- 025_company_logo.sql
-- เพิ่ม setting สำหรับเก็บ URL โลโก้บริษัท (อัปโหลดผ่าน Cloudinary)
-- ============================================================

INSERT INTO system_settings (key, value, description) VALUES
  ('company_logo_url', '""', 'URL โลโก้บริษัท (Cloudinary CDN URL)')
ON CONFLICT (key) DO NOTHING;
