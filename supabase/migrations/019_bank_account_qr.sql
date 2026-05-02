-- ============================================================
-- Migration 019: Bank Account QR Code
-- Tour Booking System
--
-- เพิ่ม qr_code_url column ให้ bank_accounts
-- เก็บ URL รูป QR Code PromptPay (Cloudinary)
-- ============================================================

ALTER TABLE bank_accounts
  ADD COLUMN IF NOT EXISTS qr_code_url TEXT;
