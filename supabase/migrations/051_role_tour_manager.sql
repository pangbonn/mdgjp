-- ============================================================
-- Migration 051: Add "Tour Manager" Role
--
-- Role สำหรับจัดการทัวร์ครบวงจร — ไม่รวมการเงิน
-- Permissions: Tours, Packages, Bookings, CMS, Seats, Reports(sales)
-- ไม่รวม: payments.*, finance.*, reports.finance
-- ============================================================

-- ── STEP 1: Insert Role ──────────────────────────────────────
INSERT INTO roles (name, description, color, is_system, is_active)
VALUES (
  'Tour Manager',
  'จัดการทัวร์และการจอง — ไม่มีสิทธิ์ด้านการเงิน',
  '#0EA5E9',
  false,
  true
)
ON CONFLICT (name) DO NOTHING;

-- ── STEP 2: Assign Permissions ───────────────────────────────
INSERT INTO role_permissions (role_id, permission_id)
SELECT
  (SELECT id FROM roles WHERE name = 'Tour Manager'),
  id
FROM permissions
WHERE code IN (
  -- Tours & Packages (CRUD)
  'tours.read',
  'tours.create',
  'tours.update',
  'tours.delete',
  'packages.read',
  'packages.create',
  'packages.update',
  'packages.delete',

  -- Bookings
  'bookings.read',
  'bookings.create',
  'bookings.update',
  'bookings.cancel',

  -- Seats
  'seats.read',
  'seats.assign_admin',

  -- Trips (read only)
  'trips.read',

  -- CMS
  'content.manage_tours',
  'content.manage_packages',
  'content.manage_coupons',
  'content.manage_reviews',
  'content.manage_vans',

  -- Customers (ดูข้อมูลลูกค้าได้)
  'admin.manage_customers',

  -- Reports (ยอดจอง ไม่ใช่การเงิน)
  'reports.sales'
)
ON CONFLICT DO NOTHING;
