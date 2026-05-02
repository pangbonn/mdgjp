-- ============================================================
-- Migration 002: Seed Permissions (45 codes)
-- Phase A-2 | Admin Module — Tour Booking System
--
-- IMPORTANT: ห้ามแก้ไขไฟล์นี้ใน production
--   permission codes คือ contract ระหว่าง DB และ Frontend/RLS
--   ถ้าต้องเพิ่ม permission → เพิ่มท้าย + อัปเดต role_permissions
--
-- รันหลัง: 001_rbac_tables.sql
-- ============================================================

INSERT INTO permissions (code, name_th, module, action, sort_order) VALUES

-- ── TOURS & PACKAGES ────────────────────────────────────── (sort 100-199)
('tours.read',              'ดูข้อมูลทัวร์',          'tours',    'read',   100),
('tours.create',            'สร้างทัวร์ใหม่',         'tours',    'create', 101),
('tours.update',            'แก้ไขทัวร์',             'tours',    'update', 102),
('tours.delete',            'ลบทัวร์',                'tours',    'delete', 103),
('packages.read',           'ดูแพ็คเกจ',              'packages', 'read',   110),
('packages.create',         'สร้างแพ็คเกจ',           'packages', 'create', 111),
('packages.update',         'แก้ไขแพ็คเกจ',           'packages', 'update', 112),
('packages.delete',         'ลบแพ็คเกจ',              'packages', 'delete', 113),

-- ── BOOKINGS ────────────────────────────────────────────── (sort 200-299)
('bookings.read',           'ดูรายการจองทั้งหมด',     'bookings', 'read',   200),
('bookings.read_own',       'ดูจองของตัวเอง',         'bookings', 'read',   201),
('bookings.create',         'สร้างจอง (Walk-in)',     'bookings', 'create', 202),
('bookings.update',         'แก้ไขข้อมูลจอง',         'bookings', 'update', 203),
('bookings.cancel',         'ยกเลิกจอง',              'bookings', 'delete', 204),

-- ── PAYMENTS ────────────────────────────────────────────── (sort 300-399)
('payments.read',           'ดูรายการชำระเงิน',       'payments', 'read',   300),
('payments.approve',        'อนุมัติสลิป',            'payments', 'approve',301),
('payments.reject',         'ปฏิเสธสลิป',             'payments', 'reject', 302),
('payments.refund',         'อนุมัติ Refund',         'payments', 'refund', 303),
('payments.refund_deposit', 'อนุมัติคืนมัดจำอุปกรณ์', 'payments', 'refund', 304),

-- ── EQUIPMENT ───────────────────────────────────────────── (sort 400-499)
('equipment.read',          'ดูอุปกรณ์',              'equipment','read',   400),
('equipment.manage',        'CRUD อุปกรณ์ + Stock',   'equipment','manage', 401),
('equipment.handover',      'ส่งมอบอุปกรณ์',          'equipment','handover',402),
('equipment.inspect',       'ตรวจสภาพเมื่อคืน',       'equipment','inspect',403),
('equipment.maintenance',   'แจ้งซ่อมบำรุง',          'equipment','update', 404),

-- ── TRIPS ───────────────────────────────────────────────── (sort 500-599)
('trips.read',              'ดูทริปทั้งหมด',          'trips',    'read',   500),
('trips.read_own',          'ดูเฉพาะทริปที่ได้รับมอบหมาย', 'trips','read',  501),
('trips.checkin',           'เช็คอินลูกค้า',          'trips',    'checkin',502),
('trips.update_status',     'อัปเดตสถานะทริป',        'trips',    'update', 503),
('trips.incident',          'รายงานปัญหา',            'trips',    'create', 504),
('trips.gallery',           'อัปโหลดรูปกิจกรรม',      'trips',    'create', 505),
('trips.announce',          'ส่งข้อความกลุ่ม',        'trips',    'create', 506),

-- ── SEATS ───────────────────────────────────────────────── (sort 600-699)
('seats.read',              'ดูผังที่นั่ง',            'seats',    'read',   600),
('seats.assign_admin',      'จัดที่นั่งแทนลูกค้า',    'seats',    'assign', 601),

-- ── CHAT & TICKETS ──────────────────────────────────────── (sort 700-799)
('chat.read',               'ดูประวัติแชท',           'chat',     'read',   700),
('chat.respond',            'ตอบแชทลูกค้า',           'chat',     'respond',701),
('chat.assign',             'มอบหมาย Ticket',         'chat',     'assign', 702),
('tickets.manage',          'CRUD Ticket + Internal Note', 'tickets','manage',710),

-- ── FINANCE ─────────────────────────────────────────────── (sort 800-899)
('finance.read_reports',    'ดูรายงานการเงิน',         'finance',  'read',   800),
('finance.manage_expense',  'อนุมัติ/ปฏิเสธรายจ่าย',  'finance',  'manage', 801),
('finance.export',          'Export Excel/PDF',        'finance',  'export', 802),

-- ── CONTENT (CMS) ───────────────────────────────────────── (sort 900-999)
('content.manage_tours',    'จัดการข้อมูลทัวร์ (CMS)', 'content', 'manage', 900),
('content.manage_packages', 'จัดการแพ็คเกจ (CMS)',    'content',  'manage', 901),
('content.manage_equip',    'จัดการอุปกรณ์ Catalog',  'content',  'manage', 902),
('content.manage_banners',  'จัดการแบนเนอร์',         'content',  'manage', 903),
('content.manage_coupons',  'จัดการโค้ดส่วนลด',       'content',  'manage', 904),
('content.manage_blog',     'จัดการบทความ',           'content',  'manage', 905),
('content.manage_faq',      'จัดการ FAQ',             'content',  'manage', 906),
('content.manage_reviews',  'จัดการรีวิว',            'content',  'manage', 907),
('content.manage_media',    'จัดการ Media Library',   'content',  'manage', 908),
('content.manage_vans',     'จัดการ Van Template',    'content',  'manage', 909),
('content.manage_policies', 'จัดการ Cancellation Policy', 'content','manage',910),

-- ── REPORTS ─────────────────────────────────────────────── (sort 1000-1099)
('reports.sales',           'ดูรายงานยอดขาย',         'reports',  'read',   1000),
('reports.finance',         'ดูรายงานการเงินรวม',      'reports',  'read',   1001),
('reports.equipment',       'ดูรายงานอุปกรณ์',         'reports',  'read',   1002),
('reports.export',          'Export รายงาน',          'reports',  'export', 1003),

-- ── ADMIN ───────────────────────────────────────────────── (sort 1100-1199)
('admin.manage_staff',      'เพิ่ม/แก้ไข/ลบ Staff',   'admin',    'manage', 1100),
('admin.manage_customers',  'จัดการข้อมูลลูกค้า',     'admin',    'manage', 1101),
('admin.assign_roles',      'Assign Role ให้ User',   'admin',    'assign', 1102),
('admin.manage_roles',      'สร้าง/แก้ไข/ลบ Role',   'admin',    'manage', 1103),
('admin.view_audit_log',    'ดู Audit Log',           'admin',    'read',   1104),
('admin.system_settings',   'ตั้งค่าระบบ',            'admin',    'manage', 1105)

ON CONFLICT (code) DO NOTHING;  -- idempotent: รันซ้ำได้ปลอดภัย
