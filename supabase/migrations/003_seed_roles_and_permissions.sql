-- ============================================================
-- Migration 003: Seed Default Roles + Role-Permission Mappings
-- Phase A-3 | Admin Module — Tour Booking System
--
-- สร้าง 7 System Roles:
--   Admin, Sales, Guide, Equipment, Finance, CS, Content
--   is_system = true → ลบไม่ได้ผ่าน UI
--
-- รันหลัง: 002_seed_permissions.sql
-- ============================================================

-- ── STEP 1: Insert Default Roles ─────────────────────────────
INSERT INTO roles (name, description, color, is_system, is_active) VALUES
  ('Admin',     'ผู้ดูแลระบบทั้งหมด — มีทุก permission',              '#EF4444', true, true),
  ('Sales',     'ฝ่ายขาย — จัดการจอง, ลูกค้า, รายงานยอดขาย',        '#F97316', true, true),
  ('Guide',     'ไกด์นำเที่ยว — ดูแลทริป, เช็คอิน, รายงานปัญหา',    '#EAB308', true, true),
  ('Equipment', 'ฝ่ายอุปกรณ์ — ส่งมอบ, ตรวจสภาพ, จัดการ Stock',    '#22C55E', true, true),
  ('Finance',   'ฝ่ายการเงิน — อนุมัติสลิป, Refund, รายงานการเงิน', '#3B82F6', true, true),
  ('CS',        'บริการลูกค้า — แชท, Ticket, แก้ไขจอง',             '#8B5CF6', true, true),
  ('Content',   'ฝ่ายคอนเทนต์ — CMS ทัวร์, บทความ, แบนเนอร์',     '#EC4899', true, true)
ON CONFLICT (name) DO NOTHING;

-- ── STEP 2: Role-Permission Mappings ─────────────────────────
-- ใช้ subquery ดึง id แทนการ hardcode UUID
-- idempotent: ON CONFLICT DO NOTHING

-- ─── ADMIN → ทุก permission ───────────────────────────────────
INSERT INTO role_permissions (role_id, permission_id)
SELECT
  (SELECT id FROM roles WHERE name = 'Admin'),
  id
FROM permissions
ON CONFLICT DO NOTHING;

-- ─── SALES ────────────────────────────────────────────────────
INSERT INTO role_permissions (role_id, permission_id)
SELECT
  (SELECT id FROM roles WHERE name = 'Sales'),
  id
FROM permissions
WHERE code IN (
  'tours.read',
  'packages.read',
  'bookings.read_own',
  'bookings.create',
  'bookings.update',
  'bookings.cancel',
  'payments.read',
  'seats.read',
  'seats.assign_admin',
  'trips.read',
  'reports.sales'
)
ON CONFLICT DO NOTHING;

-- ─── GUIDE ────────────────────────────────────────────────────
INSERT INTO role_permissions (role_id, permission_id)
SELECT
  (SELECT id FROM roles WHERE name = 'Guide'),
  id
FROM permissions
WHERE code IN (
  'tours.read',
  'packages.read',
  'bookings.read',
  'trips.read_own',
  'trips.checkin',
  'trips.update_status',
  'trips.incident',
  'trips.gallery',
  'trips.announce',
  'seats.read',
  'seats.assign_admin'
)
ON CONFLICT DO NOTHING;

-- ─── EQUIPMENT ────────────────────────────────────────────────
INSERT INTO role_permissions (role_id, permission_id)
SELECT
  (SELECT id FROM roles WHERE name = 'Equipment'),
  id
FROM permissions
WHERE code IN (
  'equipment.read',
  'equipment.manage',
  'equipment.handover',
  'equipment.inspect',
  'equipment.maintenance',
  'trips.read_own',
  'payments.refund_deposit'
)
ON CONFLICT DO NOTHING;

-- ─── FINANCE ──────────────────────────────────────────────────
INSERT INTO role_permissions (role_id, permission_id)
SELECT
  (SELECT id FROM roles WHERE name = 'Finance'),
  id
FROM permissions
WHERE code IN (
  'payments.read',
  'payments.approve',
  'payments.reject',
  'payments.refund',
  'payments.refund_deposit',
  'finance.read_reports',
  'finance.manage_expense',
  'finance.export',
  'bookings.read',
  'reports.finance',
  'reports.equipment',
  'reports.export'
)
ON CONFLICT DO NOTHING;

-- ─── CS (Customer Service) ────────────────────────────────────
INSERT INTO role_permissions (role_id, permission_id)
SELECT
  (SELECT id FROM roles WHERE name = 'CS'),
  id
FROM permissions
WHERE code IN (
  'chat.read',
  'chat.respond',
  'chat.assign',
  'tickets.manage',
  'bookings.read',
  'bookings.update',
  'bookings.cancel',
  'tours.read',
  'reports.sales'
)
ON CONFLICT DO NOTHING;

-- ─── CONTENT ──────────────────────────────────────────────────
INSERT INTO role_permissions (role_id, permission_id)
SELECT
  (SELECT id FROM roles WHERE name = 'Content'),
  id
FROM permissions
WHERE code LIKE 'content.%'
ON CONFLICT DO NOTHING;
