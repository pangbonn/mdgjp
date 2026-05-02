-- ============================================================
-- Migration 011: เพิ่ม profile_image_url ใน tours
-- CMS Module — Tour Booking System
--
-- cover_image_url  = รูปหน้าปก (banner / hero)
-- profile_image_url = รูปประจำทัวร์ (thumbnail / card)
-- gallery_urls     = รูป gallery สูงสุด 5 รูป (มีอยู่แล้ว)
--
-- รันหลัง: 010_package_interests.sql
-- ============================================================

ALTER TABLE tours
  ADD COLUMN IF NOT EXISTS profile_image_url TEXT;
