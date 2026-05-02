-- Migration 028: สร้าง Storage bucket สำหรับ payment slips
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'payment-slips',
  'payment-slips',
  true,
  10485760,  -- 10MB
  ARRAY['image/jpeg','image/png','image/webp','image/heic','application/pdf']
)
ON CONFLICT (id) DO NOTHING;

-- RLS: ลูกค้า upload สลิปของตัวเองได้
CREATE POLICY "payment_slips_insert" ON storage.objects
  FOR INSERT WITH CHECK (
    bucket_id = 'payment-slips'
    AND auth.role() = 'authenticated'
  );

CREATE POLICY "payment_slips_select" ON storage.objects
  FOR SELECT USING (bucket_id = 'payment-slips');
