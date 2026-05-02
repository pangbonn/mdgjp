-- ============================================================
-- Migration 021: Booking Refund Bank Info
-- Tour Booking System
--
-- เพิ่ม column refund_bank_info ใน bookings
-- เพื่อเก็บช่องทางคืนเงินที่ลูกค้ากรอกตอนจอง
-- (ก่อนถึงขั้นชำระเงิน)
--
-- Structure (JSONB):
-- {
--   "type": "bank" | "promptpay",
--   "bank_name":      "กสิกรไทย",
--   "bank_code":      "KBANK",
--   "account_number": "xxx-x-xxxxx-x",
--   "account_name":   "สมชาย ใจดี",
--   "promptpay_id":   "0812345678"
-- }
--
-- รันหลัง: 020_client_web_rls_fixes.sql
-- ============================================================

ALTER TABLE bookings
  ADD COLUMN IF NOT EXISTS refund_bank_info JSONB NOT NULL DEFAULT '{}';

COMMENT ON COLUMN bookings.refund_bank_info IS
  'ช่องทางคืนเงินที่ลูกค้ากรอกตอนจอง: {type, bank_name, bank_code, account_number, account_name, promptpay_id}';

-- Index เพื่อ query ง่าย (staff filter by type)
CREATE INDEX IF NOT EXISTS idx_bookings_refund_bank_type
  ON bookings ((refund_bank_info->>'type'))
  WHERE refund_bank_info != '{}';
