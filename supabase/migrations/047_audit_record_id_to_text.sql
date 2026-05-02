-- Migration 047: Change audit_logs.record_id from uuid to text
-- เพื่อรองรับตารางที่ใช้ composite PK (ไม่มี uuid id)

ALTER TABLE public.audit_logs
  ALTER COLUMN record_id TYPE text USING record_id::text;
