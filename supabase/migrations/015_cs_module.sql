-- ============================================================
-- Migration 015: Customer Service Module
-- Tour Booking System
--
-- Tables:
--   support_tickets  — ticket แจ้งปัญหา / คำถามจากลูกค้า
--   ticket_messages  — ข้อความในแต่ละ ticket (reply + internal note)
--
-- ลำดับ: รันหลัง 008_bookings.sql
-- ============================================================

-- ============================================================
-- 1. SUPPORT_TICKETS
-- ============================================================
CREATE TABLE IF NOT EXISTS support_tickets (
  id          UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  customer_id UUID        NOT NULL REFERENCES profiles(id) ON DELETE RESTRICT,
  booking_id  UUID        REFERENCES bookings(id)  ON DELETE SET NULL,

  channel     TEXT        NOT NULL DEFAULT 'direct'
              CHECK (channel IN ('direct','line','facebook','phone','email','walk_in')),
  subject     TEXT        NOT NULL,
  status      TEXT        NOT NULL DEFAULT 'open'
              CHECK (status IN ('open','in_progress','resolved','closed')),
  priority    TEXT        NOT NULL DEFAULT 'medium'
              CHECK (priority IN ('low','medium','high','urgent')),

  assigned_to UUID        REFERENCES profiles(id) ON DELETE SET NULL,
  resolved_at TIMESTAMPTZ,

  created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_support_tickets_customer_id  ON support_tickets(customer_id);
CREATE INDEX IF NOT EXISTS idx_support_tickets_status       ON support_tickets(status);
CREATE INDEX IF NOT EXISTS idx_support_tickets_assigned_to  ON support_tickets(assigned_to);
CREATE INDEX IF NOT EXISTS idx_support_tickets_priority     ON support_tickets(priority);

CREATE OR REPLACE TRIGGER support_tickets_updated_at
  BEFORE UPDATE ON support_tickets
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================================
-- 2. TICKET_MESSAGES
-- ============================================================
CREATE TABLE IF NOT EXISTS ticket_messages (
  id          UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  ticket_id   UUID        NOT NULL REFERENCES support_tickets(id) ON DELETE CASCADE,
  sender_id   UUID        NOT NULL REFERENCES profiles(id) ON DELETE RESTRICT,
  body        TEXT        NOT NULL,
  is_internal BOOLEAN     NOT NULL DEFAULT false,  -- true = internal note (staff only)
  attachments JSONB       NOT NULL DEFAULT '[]',
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_ticket_messages_ticket_id ON ticket_messages(ticket_id);
CREATE INDEX IF NOT EXISTS idx_ticket_messages_sender_id ON ticket_messages(sender_id);

-- ============================================================
-- 3. ENABLE RLS
-- ============================================================
ALTER TABLE support_tickets  ENABLE ROW LEVEL SECURITY;
ALTER TABLE ticket_messages  ENABLE ROW LEVEL SECURITY;

-- ── RLS: support_tickets ──────────────────────────────────
-- CS staff อ่านได้ทั้งหมด
CREATE POLICY "tickets_select" ON support_tickets
  FOR SELECT USING (
    has_permission('chat.read')
    OR has_permission('tickets.manage')
    OR customer_id = auth.uid()  -- ลูกค้าเห็นของตัวเอง
  );

CREATE POLICY "tickets_insert" ON support_tickets
  FOR INSERT WITH CHECK (
    has_permission('tickets.manage')
    OR auth.uid() = customer_id  -- ลูกค้าสร้างเองได้
  );

CREATE POLICY "tickets_update" ON support_tickets
  FOR UPDATE
  USING     (has_permission('tickets.manage') OR has_permission('chat.respond'))
  WITH CHECK(has_permission('tickets.manage') OR has_permission('chat.respond'));

-- ── RLS: ticket_messages ──────────────────────────────────
CREATE POLICY "ticket_messages_select" ON ticket_messages
  FOR SELECT USING (
    -- CS staff เห็นทั้ง public และ internal
    has_permission('chat.read') OR has_permission('tickets.manage')
    OR (
      -- ลูกค้าเห็นเฉพาะ public messages ของตัวเอง
      is_internal = false
      AND ticket_id IN (SELECT id FROM support_tickets WHERE customer_id = auth.uid())
    )
  );

CREATE POLICY "ticket_messages_insert" ON ticket_messages
  FOR INSERT WITH CHECK (
    -- Staff ส่ง reply หรือ internal note
    has_permission('chat.respond') OR has_permission('tickets.manage')
    -- ลูกค้าส่ง message ของ ticket ตัวเอง (is_internal ต้อง false)
    OR (
      is_internal = false
      AND ticket_id IN (SELECT id FROM support_tickets WHERE customer_id = auth.uid())
    )
  );

-- ============================================================
-- 4. AUDIT TRIGGERS
-- ============================================================
CREATE OR REPLACE TRIGGER audit_support_tickets
  AFTER INSERT OR UPDATE OR DELETE ON support_tickets
  FOR EACH ROW EXECUTE FUNCTION log_audit_event();

CREATE OR REPLACE TRIGGER audit_ticket_messages
  AFTER INSERT OR UPDATE OR DELETE ON ticket_messages
  FOR EACH ROW EXECUTE FUNCTION log_audit_event();
