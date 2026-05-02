# Admin Module — Tour Booking System

> **วัตถุประสงค์:** กำหนด scope, โครงสร้าง, และแผนงานสำหรับ Admin Module
> Agent ยึดเอกสารนี้เป็น source of truth — **ห้ามทำงานนอก scope ที่ระบุ**
>
> Platform: Staff Web (Vue 3 + DaisyUI) — Route prefix `/admin/**`
> เข้าได้เฉพาะ `role = admin` เท่านั้น

---

## 0. In Scope / Out of Scope

### ✅ IN SCOPE

| หมวด | รายละเอียด |
|------|-----------|
| **Role Management** | สร้าง/แก้ไข/ลบ Role แบบ Dynamic + กำหนด Permissions |
| **Staff Management** | เพิ่ม/แก้ไข Staff Account + Assign หลาย Role ต่อคน |
| **Customer Management** | ดู/แก้ไขข้อมูลลูกค้า + ระงับ/ปลดล็อค account |
| **System Settings** | ตั้งค่าระบบ (บริษัท, ภาษี, สกุลเงิน, เวลา) |
| **Audit Log** | ดูประวัติการกระทำในระบบทั้งหมด |

### ❌ OUT OF SCOPE (อยู่ใน Module อื่น)

| หมวด | Module |
|------|--------|
| CRUD ทัวร์/แพ็คเกจ/บทความ | CMS Module |
| จัดการจอง / Walk-in | Sales Module |
| ตรวจสลิป / Refund | Finance Module |
| Trip / Check-in | Guide Module |
| รับ-คืนอุปกรณ์ | Equipment Module |
| Live Chat / Ticket | CS Module |

---

## 1. สถาปัตยกรรม RBAC (Dynamic Role-Based Access Control)

### 1.1 หลักการ

```
ก่อน (hardcode — ระบบเดิม):
  profiles.role = 'staff_sales'         ← TEXT เดี่ยว
  RLS: WHERE role = 'staff_sales'       ← ตายตัว

หลัง (Dynamic RBAC):
  user_roles (many-to-many)             ← 1 คน หลาย Role
  role_permissions (many-to-many)       ← 1 Role หลาย Permission
  has_permission('bookings.create')     ← check แบบ dynamic ใน RLS
```

### 1.2 Permission Code Convention

```
format: {module}.{action}

module:   tours | packages | bookings | payments | equipment
          trips | chat | finance | content | admin | reports

action:   read | create | update | delete | approve | assign
          checkin | handover | inspect | respond | export
```

### 1.3 Permission List ทั้งหมด (~45 codes)

```
── TOURS & PACKAGES ──────────────────────────
tours.read              ดูข้อมูลทัวร์
tours.create            สร้างทัวร์ใหม่
tours.update            แก้ไขทัวร์
tours.delete            ลบทัวร์
packages.read           ดูแพ็คเกจ
packages.create         สร้างแพ็คเกจ
packages.update         แก้ไขแพ็คเกจ
packages.delete         ลบแพ็คเกจ

── BOOKINGS ──────────────────────────────────
bookings.read           ดูรายการจองทั้งหมด
bookings.read_own       ดูรายการจองของตัวเอง (Sales)
bookings.create         สร้างจอง (Walk-in)
bookings.update         แก้ไขข้อมูลจอง
bookings.cancel         ยกเลิกจอง

── PAYMENTS ──────────────────────────────────
payments.read           ดูรายการชำระเงิน
payments.approve        อนุมัติสลิป
payments.reject         ปฏิเสธสลิป
payments.refund         อนุมัติ Refund
payments.refund_deposit อนุมัติคืนมัดจำอุปกรณ์

── EQUIPMENT ─────────────────────────────────
equipment.read          ดูอุปกรณ์
equipment.manage        CRUD อุปกรณ์ + Stock
equipment.handover      ส่งมอบอุปกรณ์ (เซ็น + รูป)
equipment.inspect       ตรวจสภาพเมื่อคืน
equipment.maintenance   แจ้งซ่อมบำรุง

── TRIPS ─────────────────────────────────────
trips.read              ดูทริปทั้งหมด
trips.read_own          ดูเฉพาะทริปที่ได้รับมอบหมาย
trips.checkin           เช็คอินลูกค้า
trips.update_status     อัปเดตสถานะทริป
trips.incident          รายงานปัญหา
trips.gallery           อัปโหลดรูปกิจกรรม
trips.announce          ส่งข้อความกลุ่ม

── SEATS ─────────────────────────────────────
seats.read              ดูผังที่นั่ง
seats.assign_admin      จัดที่นั่งแทนลูกค้า (Admin force)

── CHAT & TICKETS ────────────────────────────
chat.read               ดูประวัติแชท
chat.respond            ตอบแชทลูกค้า
chat.assign             มอบหมาย Ticket
tickets.manage          CRUD Ticket + Internal Note

── FINANCE ───────────────────────────────────
finance.read_reports    ดูรายงานการเงิน
finance.manage_expense  อนุมัติ/ปฏิเสธรายจ่าย
finance.export          Export Excel/PDF

── CONTENT (CMS) ─────────────────────────────
content.manage_tours    จัดการข้อมูลทัวร์ (CMS)
content.manage_packages จัดการแพ็คเกจ (CMS)
content.manage_equip    จัดการอุปกรณ์ Catalog (CMS)
content.manage_banners  จัดการแบนเนอร์
content.manage_coupons  จัดการโค้ดส่วนลด
content.manage_blog     จัดการบทความ
content.manage_faq      จัดการ FAQ
content.manage_reviews  จัดการรีวิว
content.manage_media    จัดการ Media Library
content.manage_vans     จัดการ Van Template
content.manage_policies จัดการ Cancellation Policy

── REPORTS ───────────────────────────────────
reports.sales           ดูรายงานยอดขาย
reports.finance         ดูรายงานการเงินรวม
reports.equipment       ดูรายงานอุปกรณ์
reports.export          Export รายงาน

── ADMIN ─────────────────────────────────────
admin.manage_staff      เพิ่ม/แก้ไข/ลบ Staff
admin.manage_customers  จัดการข้อมูลลูกค้า
admin.assign_roles      Assign Role ให้ User
admin.manage_roles      สร้าง/แก้ไข/ลบ Role
admin.view_audit_log    ดู Audit Log
admin.system_settings   ตั้งค่าระบบ
```

### 1.4 System Default Roles (is_system = true — ลบไม่ได้)

| Role | Permissions |
|------|------------|
| **Admin** | ทุก permission |
| **Sales** | tours.read, packages.read, bookings.read_own/create/update/cancel, payments.read, seats.read/assign_admin, trips.read, reports.sales |
| **Guide** | tours.read, packages.read, bookings.read, trips.read_own/checkin/update_status/incident/gallery/announce, seats.read/assign_admin |
| **Equipment** | equipment.read/manage/handover/inspect/maintenance, trips.read_own, payments.refund_deposit |
| **Finance** | payments.read/approve/reject/refund/refund_deposit, finance.read_reports/manage_expense/export, bookings.read, reports.finance/equipment/export |
| **CS** | chat.read/respond/assign, tickets.manage, bookings.read/update/cancel, tours.read, reports.sales |
| **Content** | content.manage_* (ทุก content permission) |

---

## 2. Database Schema

```sql
-- ============================================
-- RBAC TABLES
-- ============================================

roles
  id          UUID PK DEFAULT gen_random_uuid()
  name        TEXT UNIQUE NOT NULL     -- "ฝ่ายขาย", "ฝ่ายการตลาด"
  description TEXT
  color       TEXT DEFAULT '#6B7280'   -- สีใน UI (#hex)
  is_system   BOOLEAN DEFAULT false    -- true = ลบไม่ได้ (default roles)
  is_active   BOOLEAN DEFAULT true
  created_at  TIMESTAMPTZ DEFAULT now()
  updated_at  TIMESTAMPTZ DEFAULT now()

permissions
  id          UUID PK DEFAULT gen_random_uuid()
  code        TEXT UNIQUE NOT NULL     -- "tours.read", "bookings.create"
  name_th     TEXT NOT NULL            -- "ดูทัวร์", "สร้างจอง"
  module      TEXT NOT NULL            -- "tours"|"bookings"|"finance" ฯลฯ
  action      TEXT NOT NULL            -- "read"|"create"|"update"|"delete"
  description TEXT
  sort_order  INT DEFAULT 0
  -- ไม่มี created_at เพราะ dev เป็น seed data ไม่เปลี่ยนแปลง

role_permissions
  role_id       UUID FK → roles.id ON DELETE CASCADE
  permission_id UUID FK → permissions.id ON DELETE CASCADE
  PRIMARY KEY (role_id, permission_id)

user_roles
  user_id     UUID FK → profiles.id ON DELETE CASCADE
  role_id     UUID FK → roles.id ON DELETE CASCADE
  assigned_by UUID FK → profiles.id
  assigned_at TIMESTAMPTZ DEFAULT now()
  PRIMARY KEY (user_id, role_id)

-- ============================================
-- STAFF PROFILE (extend profiles)
-- ============================================
-- หมายเหตุ: profiles table มีอยู่แล้วใน backend.md
-- เพิ่ม fields สำหรับ Staff:

ALTER TABLE profiles ADD COLUMN
  employee_code     TEXT UNIQUE,          -- รหัสพนักงาน เช่น "EMP-001"
  department        TEXT,                 -- แผนก
  phone_internal    TEXT,                 -- เบอร์ภายใน
  start_date        DATE,                 -- วันเริ่มงาน
  is_staff          BOOLEAN DEFAULT false, -- true = Staff account
  is_active         BOOLEAN DEFAULT true,  -- false = ระงับ account
  deactivated_at    TIMESTAMPTZ,
  deactivated_by    UUID FK → profiles.id,
  notes             TEXT;                 -- หมายเหตุ internal

-- ============================================
-- AUDIT LOG
-- ============================================
audit_logs
  id            UUID PK DEFAULT gen_random_uuid()
  user_id       UUID FK → profiles.id     -- ใครทำ
  action        TEXT NOT NULL             -- "created" | "updated" | "deleted" | "approved" | "rejected"
  table_name    TEXT NOT NULL             -- "bookings" | "payments" | "tours" ฯลฯ
  record_id     UUID NOT NULL             -- id ของ record ที่ถูกกระทำ
  old_data      JSONB                     -- ข้อมูลก่อนเปลี่ยน (nullable สำหรับ create)
  new_data      JSONB                     -- ข้อมูลหลังเปลี่ยน (nullable สำหรับ delete)
  ip_address    INET
  user_agent    TEXT
  created_at    TIMESTAMPTZ DEFAULT now()

-- DB Trigger: บันทึก audit_log อัตโนมัติ
-- ทุก INSERT / UPDATE / DELETE ใน tables หลัก (bookings, payments, tours, packages...)
-- ต้องสร้าง trigger function: log_audit_event()

-- ============================================
-- SYSTEM SETTINGS
-- ============================================
system_settings
  key           TEXT PK                  -- "company_name", "vat_percent", "currency"
  value         JSONB NOT NULL            -- ค่าตั้ง (flexible type)
  description   TEXT
  updated_by    UUID FK → profiles.id
  updated_at    TIMESTAMPTZ DEFAULT now()

-- Seed data ตัวอย่าง:
-- key='company_name'     value='"Marda Tour"'
-- key='company_tax_id'   value='"0-1234-56789-01-2"'
-- key='company_address'  value='"123 ถ.สุขุมวิท กรุงเทพฯ"'
-- key='company_phone'    value='"02-xxx-xxxx"'
-- key='company_email'    value='"info@mardatour.com"'
-- key='vat_percent'      value='7'
-- key='currency'         value='"THB"'
-- key='timezone'         value='"Asia/Bangkok"'
-- key='booking_expire_hours' value='24'   -- pending booking หมดอายุกี่ชม.
-- key='slip_expire_hours'    value='2'    -- สลิปที่ upload หมดอายุกี่ชม.
```

### 2.1 RLS Policies

```sql
-- roles
  SELECT → staff ทุก role (ต้องดู role name ใน UI)
  INSERT / UPDATE / DELETE → has_permission('admin.manage_roles')

-- permissions
  SELECT → เปิดทุกคน (ต้องใช้ใน Permission Editor)
  INSERT / UPDATE / DELETE → ไม่อนุญาต (dev only — seed data)

-- role_permissions
  SELECT → staff ทุก role
  INSERT / DELETE → has_permission('admin.manage_roles')

-- user_roles
  SELECT → ตัวเอง + has_permission('admin.assign_roles')
  INSERT / DELETE → has_permission('admin.assign_roles')

-- audit_logs
  SELECT → has_permission('admin.view_audit_log')
  INSERT → SECURITY DEFINER trigger เท่านั้น (ไม่ให้ user insert เอง)
  UPDATE / DELETE → ไม่อนุญาต

-- system_settings
  SELECT → staff ทุก role (บาง key public)
  UPDATE → has_permission('admin.system_settings')
```

### 2.2 Helper Function (RLS Core)

```sql
-- ฟังก์ชันหลักสำหรับ check permission ใน RLS ทุกตาราง
CREATE OR REPLACE FUNCTION has_permission(perm_code TEXT)
RETURNS BOOLEAN
LANGUAGE sql STABLE SECURITY DEFINER
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM user_roles ur
    JOIN role_permissions rp ON ur.role_id = rp.role_id
    JOIN permissions p       ON rp.permission_id = p.id
    JOIN roles r             ON ur.role_id = r.id
    WHERE ur.user_id = auth.uid()
      AND p.code     = perm_code
      AND r.is_active = true
  );
$$;

-- ดึง permissions ทั้งหมดของ user (ใช้ใน Frontend)
CREATE OR REPLACE FUNCTION get_my_permissions()
RETURNS TEXT[]
LANGUAGE sql STABLE SECURITY DEFINER
AS $$
  SELECT ARRAY_AGG(DISTINCT p.code)
  FROM user_roles ur
  JOIN role_permissions rp ON ur.role_id = rp.role_id
  JOIN permissions p       ON rp.permission_id = p.id
  JOIN roles r             ON ur.role_id = r.id
  WHERE ur.user_id = auth.uid()
    AND r.is_active = true;
$$;

-- ตัวอย่าง RLS ที่ใช้ has_permission():
CREATE POLICY "tours_create" ON tours
  FOR INSERT WITH CHECK (has_permission('tours.create'));

CREATE POLICY "payments_approve" ON payments
  FOR UPDATE USING (has_permission('payments.approve'));
```

---

## 3. Migration Plan (จาก hardcode → Dynamic RBAC)

> ต้องทำก่อน deploy ระบบใดๆ เพราะ RLS ทุกตารางต้องเปลี่ยน

```
Step 1: สร้าง tables ใหม่ (roles, permissions, role_permissions, user_roles)
Step 2: Seed permissions (45 codes) — dev เขียน migration
Step 3: Seed default roles (Admin, Sales, Guide, Equipment, Finance, CS, Content)
Step 4: Seed role_permissions ตาม Permission Matrix จาก staff-web.md
Step 5: Migrate profiles.role → user_roles
        (ทุก profile ที่มี role = 'staff_sales' → สร้าง user_roles record)
Step 6: สร้าง has_permission() + get_my_permissions() functions
Step 7: เขียน RLS policies ใหม่ทุกตารางโดยใช้ has_permission()
Step 8: ลบ/deprecate profiles.role column (หรือ keep ไว้ backward compat)
```

---

## 4. Folder Structure

```
src/
├── features/
│   └── admin/เ
│       ├── roles/
│       │   ├── pages/
│       │   │   ├── RoleListPage.vue
│       │   │   └── RoleEditorPage.vue
│       │   ├── components/
│       │   │   ├── RoleCard.vue
│       │   │   ├── RoleForm.vue
│       │   │   ├── PermissionMatrix.vue     ← Checkbox grid แบ่งตาม module
│       │   │   └── RoleBadge.vue            ← Badge สี (reuse ทั่วทั้งระบบ)
│       │   └── composables/
│       │       └── useRoles.ts
│       │
│       ├── staff/
│       │   ├── pages/
│       │   │   ├── StaffListPage.vue
│       │   │   ├── StaffCreatePage.vue
│       │   │   └── StaffEditPage.vue
│       │   ├── components/
│       │   │   ├── StaffForm.vue
│       │   │   ├── StaffRoleAssigner.vue    ← เพิ่ม/ลบ roles ให้ staff
│       │   │   ├── StaffStatusBadge.vue     ← Active / Inactive / Suspended
│       │   │   └── StaffCard.vue
│       │   └── composables/
│       │       └── useStaff.ts
│       │
│       ├── customers/
│       │   ├── pages/
│       │   │   ├── CustomerListPage.vue
│       │   │   └── CustomerDetailPage.vue
│       │   ├── components/
│       │   │   ├── CustomerInfo.vue
│       │   │   ├── CustomerBookingHistory.vue
│       │   │   └── CustomerSuspendModal.vue
│       │   └── composables/
│       │       └── useCustomers.ts
│       │
│       ├── audit/
│       │   ├── pages/
│       │   │   └── AuditLogPage.vue
│       │   ├── components/
│       │   │   ├── AuditLogRow.vue
│       │   │   └── AuditDiffViewer.vue      ← แสดง before/after JSON diff
│       │   └── composables/
│       │       └── useAuditLog.ts
│       │
│       └── settings/
│           ├── pages/
│           │   └── SystemSettingsPage.vue
│           ├── components/
│           │   ├── CompanyInfoForm.vue
│           │   ├── TaxSettingsForm.vue
│           │   └── BookingSettingsForm.vue
│           └── composables/
│               └── useSettings.ts
│
├── router/
│   └── admin.routes.ts
│
└── stores/
    └── admin/
        ├── roleStore.ts
        ├── staffStore.ts
        ├── customerStore.ts
        ├── auditStore.ts
        └── settingsStore.ts
```

---

## 5. Routes

```typescript
// admin.routes.ts
const adminRoutes = [
  // Roles
  { path: '/admin/roles',          name: 'admin-role-list',   component: RoleListPage },
  { path: '/admin/roles/create',   name: 'admin-role-create', component: RoleEditorPage },
  { path: '/admin/roles/:id/edit', name: 'admin-role-edit',   component: RoleEditorPage },

  // Staff
  { path: '/admin/staff',           name: 'admin-staff-list',   component: StaffListPage },
  { path: '/admin/staff/create',    name: 'admin-staff-create', component: StaffCreatePage },
  { path: '/admin/staff/:id/edit',  name: 'admin-staff-edit',   component: StaffEditPage },

  // Customers
  { path: '/admin/customers',       name: 'admin-customer-list',   component: CustomerListPage },
  { path: '/admin/customers/:id',   name: 'admin-customer-detail', component: CustomerDetailPage },

  // Audit Log
  { path: '/admin/audit',           name: 'admin-audit',    component: AuditLogPage },

  // Settings
  { path: '/admin/settings',        name: 'admin-settings', component: SystemSettingsPage },
]

// Route Guard: เข้าได้เฉพาะ has_permission('admin.*')
// ตรวจจาก permissions array ที่ดึงมาตอน login
```

---

## 6. Pages — รายละเอียด

### 6.1 Role Management

#### RoleListPage `/admin/roles`
```
[+ สร้าง Role ใหม่]   [ค้นหา]

Cards:
  ┌──────────────────────────────────────────────┐
  │ 🔴 Admin                          [System]  │
  │ ทุก Permission — ลบไม่ได้                    │
  │ Staff ที่ใช้ Role นี้: 2 คน                  │
  └──────────────────────────────────────────────┘
  ┌──────────────────────────────────────────────┐
  │ 🟠 ฝ่ายขาย                        [System]  │
  │ bookings.*, payments.read, tours.read        │
  │ Staff: 3 คน                                 │
  └──────────────────────────────────────────────┘
  ┌──────────────────────────────────────────────┐
  │ 🟢 ฝ่ายการตลาด                    [Custom]  │
  │ tours.read, content.manage_blog              │
  │ Staff: 1 คน          [แก้ไข] [ลบ]           │
  └──────────────────────────────────────────────┘
```

#### RoleEditorPage `/admin/roles/create` หรือ `/admin/roles/:id/edit`
```
ข้อมูล Role:
  ชื่อ Role:   [ฝ่ายการตลาด       ]
  สี:          [🟢 #10B981 ▼     ]   ← Color picker
  คำอธิบาย:   [ดูแลโซเชียลและบทความ]

Permissions: (PermissionMatrix Component)
  ┌─ TOURS & PACKAGES ─────────────────────────────────┐
  │  ☑ tours.read          ดูทัวร์                     │
  │  ☐ tours.create        สร้างทัวร์ใหม่              │
  │  ☐ tours.update        แก้ไขทัวร์                  │
  │  ☐ tours.delete        ลบทัวร์                     │
  │  ☐ packages.read       ดูแพ็คเกจ                   │
  │  ...                                               │
  └────────────────────────────────────────────────────┘
  ┌─ CONTENT ──────────────────────────────────────────┐
  │  ☑ content.manage_tours    จัดการข้อมูลทัวร์       │
  │  ☑ content.manage_blog     จัดการบทความ            │
  │  ☐ content.manage_banners  จัดการแบนเนอร์          │
  │  ☐ content.manage_coupons  จัดการโค้ดส่วนลด        │
  │  ☐ content.manage_faq      จัดการ FAQ              │
  │  ...                                               │
  └────────────────────────────────────────────────────┘
  ┌─ BOOKINGS ─────────────────────────────────────────┐
  │  ☑ bookings.read       ดูรายการจอง                 │
  │  ☐ bookings.create     สร้างจอง                    │
  │  ☐ bookings.update     แก้ไขจอง                    │
  │  ☐ bookings.cancel     ยกเลิกจอง                   │
  └────────────────────────────────────────────────────┘
  ... (ทุก module)

  Preview: "Role นี้มีสิทธิ์ 4 permission"

Actions:
  [บันทึก]  [ยกเลิก]
  ถ้าเป็น System Role: [ไม่มีปุ่มลบ] + แจ้ง "System Role แก้ไขได้ แต่ลบไม่ได้"
```

---

### 6.2 Staff Management

#### StaffListPage `/admin/staff`
```
[+ เพิ่ม Staff]  [ค้นหา]  [Filter: Role / สถานะ]

Table:
  | รูป | ชื่อ | รหัส | แผนก | Roles | สถานะ | Actions |
  |-----|------|------|------|-------|-------|---------|
  | 👤  | สมชาย มีสุข | EMP-001 | ฝ่ายขาย | [Sales🟠][CS🔵] | 🟢 Active | แก้ไข / ระงับ |
  | 👤  | สุดา ใจดี   | EMP-002 | ทั่วไป  | [Finance💛]     | 🟢 Active | แก้ไข / ระงับ |
  | 👤  | วิชัย เก่ง  | EMP-003 | ไกด์    | [Guide🟡]       | 🔴 Inactive | แก้ไข / เปิดใช้ |
```

#### StaffCreatePage `/admin/staff/create`
```
Section 1: ข้อมูล Account
  - Email *        ← ใช้สร้าง Supabase Auth account
  - รหัสผ่านเริ่มต้น (auto-generate + copy)
  - ส่ง Email เชิญชวน (toggle)

Section 2: ข้อมูลส่วนตัว
  - ชื่อ (ไทย) * + ชื่อ (อังกฤษ)
  - นามสกุล (ไทย) * + นามสกุล (อังกฤษ)
  - เบอร์โทร *
  - รูปโปรไฟล์ (อัปโหลด หรือ default avatar)

Section 3: ข้อมูลการทำงาน
  - รหัสพนักงาน (auto-generate หรือกรอกเอง)
  - แผนก
  - เบอร์ภายใน
  - วันเริ่มงาน
  - หมายเหตุ (internal)

Section 4: StaffRoleAssigner
  Roles ที่มอบหมาย:
  ┌─────────────────────────────────────────────┐
  │  [🟠 ฝ่ายขาย ✕]  [🔵 CS ✕]               │
  │  [+ เพิ่ม Role ▼]                           │
  │     ☐ ฝ่ายขาย       ☐ ไกด์                 │
  │     ☐ ฝ่ายอุปกรณ์  ☐ การเงิน              │
  │     ☐ CS            ☐ Content              │
  │     ☐ ฝ่ายการตลาด (Custom)                 │
  └─────────────────────────────────────────────┘

  Permissions ที่จะได้รับ (รวมจากทุก Role):
  ✓ tours.read  ✓ bookings.read  ✓ bookings.create ...

Actions:
  [บันทึก + ส่ง Email เชิญ]  [ยกเลิก]
```

#### StaffEditPage `/admin/staff/:id/edit`
```
เหมือน Create แต่:
  - ไม่มี Section ตั้งรหัสผ่าน (มีปุ่ม "Reset Password" แยก)
  - มีปุ่ม "ระงับ Account" / "เปิดใช้งาน"
  - แสดงประวัติ Login ล่าสุด (last_sign_in_at จาก Supabase Auth)

Actions เพิ่มเติม:
  [Reset Password]   ← ส่ง reset email ให้ staff
  [ระงับ Account]    ← is_active = false + ยกเลิก session ปัจจุบัน
  [ดู Audit Log]     ← filter audit_log by user_id
```

---

### 6.3 Customer Management

#### CustomerListPage `/admin/customers`
```
[ค้นหา]  [Filter: สถานะ / วันสมัคร / ยอดจอง]

Table:
  | รูป | ชื่อ | อีเมล | เบอร์ | จองครั้งล่าสุด | ยอดรวม | สถานะ | Actions |
  |     |      |       |       | 15 ม.ค. 68    | 15,000 ฿ | Active | ดู / ระงับ |
```

#### CustomerDetailPage `/admin/customers/:id`
```
Layout: 2 column

ซ้าย — ข้อมูลลูกค้า:
  - รูปโปรไฟล์ + ชื่อ + อีเมล + เบอร์
  - วันที่สมัคร / Login ล่าสุด
  - Auth Provider (Email / Google)
  - สถานะ Account
  - [ระงับ Account]  [Reset Password]

ขวา — ประวัติ:
  Tab [การจอง] [รีวิว] [กิจกรรม]

  Tab การจอง:
    รายการจองทั้งหมดของลูกค้าคนนี้
    (Booking ID, ทัวร์, วันที่, ยอด, สถานะ)

  Tab รีวิว:
    รีวิวที่เขียน (rating, ทัวร์, วันที่)

  Tab กิจกรรม (มาจาก audit_log):
    - สมัครสมาชิก 1 ม.ค. 68
    - จอง BK-001 5 ม.ค. 68
    - อัปโหลดสลิป 5 ม.ค. 68
```

---

### 6.4 Audit Log

#### AuditLogPage `/admin/audit`
```
[ค้นหา]  [Filter: ผู้ทำ / Action / Table / วันที่]

Table:
  | เวลา | ผู้ทำ | Action | Table | Record | รายละเอียด |
  | 10:30 | สมชาย | updated | bookings | BK-001 | [ดู Diff] |
  | 10:15 | สุดา  | approved | payments | PMT-005 | amount: 3,500 ฿ |
  | 09:00 | Admin | deleted | coupons | SUMMER20 | [ดู Diff] |

AuditDiffViewer (Modal — เมื่อกด "ดู Diff"):
  ┌─── ก่อน ────────────┬─── หลัง ───────────┐
  │ status: "pending"  │ status: "approved" │
  │ reviewed_by: null  │ reviewed_by: uuid  │
  │                    │ reviewed_at: ...   │
  └────────────────────┴────────────────────┘
```

---

### 6.5 System Settings

#### SystemSettingsPage `/admin/settings`
```
Tabs: [บริษัท] [การจอง] [ภาษี/การเงิน] [การแจ้งเตือน]

Tab บริษัท:
  CompanyInfoForm:
  - ชื่อบริษัท (ไทย/อังกฤษ) *
  - เลขทะเบียนนิติบุคคล / เลขประจำตัวผู้เสียภาษี
  - ที่อยู่ *
  - เบอร์โทร + Email บริษัท
  - เว็บไซต์
  - โลโก้บริษัท (อัปโหลด)
  - Social Media (LINE OA, Facebook Page, Instagram)

Tab การจอง:
  BookingSettingsForm:
  - Booking pending หมดอายุใน: [24] ชั่วโมง
    (ถ้าไม่จ่ายมัดจำภายในเวลานี้ → auto-cancel pending)
  - สลิปที่อัปโหลดหมดอายุใน: [2] ชั่วโมง
    (ถ้า Finance ไม่ approve ภายในเวลานี้ → แจ้ง Finance อีกครั้ง)
  - Seat selection deadline: [24] ชั่วโมงก่อนเดินทาง
  - Auto-assign seats ถ้าเกิน deadline: [☑ เปิด]

Tab ภาษี/การเงิน:
  TaxSettingsForm:
  - VAT: [7] %
  - WHT (ภาษีหัก ณ ที่จ่าย): [3] % (สำหรับ B2B)
  - สกุลเงินหลัก: [THB ▼]
  - บัญชีธนาคารบริษัท (สำหรับแสดงในหน้าชำระเงิน):
      + เพิ่มบัญชีได้หลายบัญชี
      | ธนาคาร | เลขบัญชี | ชื่อบัญชี | PromptPay |

Tab การแจ้งเตือน:
  - เตือนลูกค้าก่อน Departure: [3] วัน (push + email)
  - เตือน Payment Deadline ล่วงหน้า: [7] วัน และ [3] วัน
  - เตือน Staff เมื่อ booking ใหม่: [☑ เปิด]
  - Email template (Sender name, Reply-to)

Actions: [บันทึก]
```

---

## 7. Composable Pattern (useAuth — สำหรับ Permission Check ทั่วระบบ)

```typescript
// composables/useAuth.ts
// ใช้ทุก component ที่ต้องตรวจ permission

export function useAuth() {
  const authStore = useAuthStore()

  // ดึง permissions ทั้งหมดของ user ปัจจุบัน
  // (เรียก get_my_permissions() ตอน login → เก็บใน store)
  const permissions = computed(() => authStore.permissions) // string[]

  // Check permission เดี่ยว
  function hasPermission(code: string): boolean {
    return permissions.value.includes(code)
  }

  // Check หลาย permission (ต้องมีทุกอัน)
  function hasAllPermissions(codes: string[]): boolean {
    return codes.every(c => permissions.value.includes(c))
  }

  // Check หลาย permission (มีอย่างน้อย 1 อัน)
  function hasAnyPermission(codes: string[]): boolean {
    return codes.some(c => permissions.value.includes(c))
  }

  const isAdmin = computed(() => hasPermission('admin.system_settings'))

  return { permissions, hasPermission, hasAllPermissions, hasAnyPermission, isAdmin }
}

// ใช้ใน component:
// const { hasPermission } = useAuth()
// v-if="hasPermission('bookings.create')"

// ใช้ใน Route Guard:
// if (!hasPermission('admin.manage_roles')) router.push('/403')
```

---

## 8. Sidebar Navigation (แสดงตาม Permission)

```typescript
// แต่ละ nav item มี requiredPermission
// ถ้า user ไม่มี permission → ซ่อน item นั้น

const adminNavItems = [
  {
    label: 'จัดการ Role',
    icon: 'shield',
    to: '/admin/roles',
    permission: 'admin.manage_roles'
  },
  {
    label: 'จัดการ Staff',
    icon: 'users',
    to: '/admin/staff',
    permission: 'admin.manage_staff'
  },
  {
    label: 'จัดการลูกค้า',
    icon: 'user-circle',
    to: '/admin/customers',
    permission: 'admin.manage_customers'
  },
  {
    label: 'Audit Log',
    icon: 'clipboard-list',
    to: '/admin/audit',
    permission: 'admin.view_audit_log'
  },
  {
    label: 'ตั้งค่าระบบ',
    icon: 'cog',
    to: '/admin/settings',
    permission: 'admin.system_settings'
  }
]
```

---

## 9. Validation Rules

```typescript
roleSchema = {
  name: string().required().min(2).max(50)
         .test('unique', 'ชื่อซ้ำ', async val => await checkRoleNameUnique(val)),
  color: string().required().matches(/^#[0-9A-Fa-f]{6}$/),
  // permissions: ต้องเลือกอย่างน้อย 1
}

staffSchema = {
  email:         string().required().email(),
  first_name_th: string().required().min(2),
  last_name_th:  string().required().min(2),
  phone:         string().required().matches(/^0[0-9]{8,9}$/),
  employee_code: string().optional().matches(/^EMP-[0-9]{3,6}$/),
  start_date:    date().optional(),
  roles:         array().min(1, 'ต้องมีอย่างน้อย 1 Role'),
}

systemSettingsSchema = {
  company_name:  string().required(),
  company_tax_id: string().matches(/^[0-9]{13}$/).optional(),
  vat_percent:   number().min(0).max(100),
  booking_expire_hours: number().min(1).max(168),
}
```

---

## 10. แผนงาน (Work Plan)

### Phase A: RBAC Foundation ✅ เสร็จแล้ว (Migrations + Vue foundation)
**ระยะเวลา: Sprint 1**

| Task | รายละเอียด | Priority | สถานะ |
|------|-----------|----------|-------|
| A-0 | Migration: `profiles` table + `handle_new_user()` trigger | P0 | ✅ `000_profiles_table.sql` |
| A-1 | Migration: สร้าง `roles`, `permissions`, `role_permissions`, `user_roles`, `audit_logs`, `system_settings` | P0 | ✅ `001_rbac_tables.sql` |
| A-2 | Seed: 45 permission codes | P0 | ✅ `002_seed_permissions.sql` |
| A-3 | Seed: 7 default roles + role_permissions | P0 | ✅ `003_seed_roles_and_permissions.sql` |
| A-4 | Seed: Migrate profiles.role → user_roles | P0 | ✅ `004_migrate_profiles_role.sql` |
| A-5 | สร้าง `has_permission()` + `get_my_permissions()` + `log_audit_event()` | P0 | ✅ `005_rbac_functions.sql` |
| A-6 | เขียน RLS policies (RBAC tables + profiles) | P0 | ✅ `006_rls_policies.sql` |
| A-7 | `useAuth` composable + `authStore` Pinia | P0 | ✅ `vue/composables/useAuth.ts` + `vue/stores/authStore.ts` |
| A-8 | Route Guards + adminRoutes definition | P0 | ✅ `vue/router/guards.ts` |
| A-9 | Sidebar nav items ตาม permission | P0 | ✅ `vue/router/adminNavItems.ts` |
| A-extra | Migration: `tours`, `packages`, `coupons` + RLS + audit | P0 | ✅ `007_tours_packages.sql` |
| A-extra | Migration: `bookings`, `travelers`, `vans`, `seat_assignments` + RLS + audit | P0 | ✅ `008_bookings.sql` |
| A-extra | Migration: `payments`, `bank_accounts`, `slip_verification_logs`, `refund_requests` + RLS + audit | P0 | ✅ `009_payments.sql` |

**Deliverable:** ✅ Migrations ครบทุกตาราง + Vue foundation พร้อมใช้งาน

---

### Phase B: Role Management UI
**ระยะเวลา: Sprint 2 (สัปดาห์ที่ 2)**

| Task | Component/Page | Priority | Status |
|------|---------------|----------|--------|
| B-1 | PermissionMatrix Component (Checkbox grid แบ่ง module) | P0 | ✅ `PermissionMatrix.vue` |
| B-2 | RoleBadge Component (สีตาม role.color) | P0 | ✅ `RoleBadge.vue` |
| B-3 | RoleCard Component | P0 | ✅ `RoleCard.vue` |
| B-4 | RoleListPage | P0 | ✅ `RoleListPage.vue` |
| B-5 | RoleForm Component | P0 | ✅ `RoleForm.vue` |
| B-6 | RoleEditorPage (Create + Edit) | P0 | ✅ `RoleEditorPage.vue` |
| B-7 | roleStore (Pinia) | P0 | ✅ `roleStore.ts` |
| B-8 | ป้องกัน: ลบ is_system role ไม่ได้ | P0 | ✅ ใน `roleStore.deleteRole()` |
| B-8+ | useRoles composable (UI logic layer) | P1 | ✅ `useRoles.ts` |

**Deliverable:** Admin สร้าง/แก้ไข Role ได้ + กำหนด permissions ได้ ✅ **Phase B Complete**

---

### Phase C: Staff Management UI
**ระยะเวลา: Sprint 3 (สัปดาห์ที่ 3)**

| Task | Component/Page | Priority | Status |
|------|---------------|----------|--------|
| C-1 | StaffRoleAssigner Component (Multi-role picker) | P0 | ✅ `StaffRoleAssigner.vue` |
| C-2 | StaffStatusBadge Component | P0 | ✅ `StaffStatusBadge.vue` |
| C-3 | StaffListPage (Table + Filter) | P0 | ✅ `StaffListPage.vue` |
| C-4 | StaffForm Component | P0 | ✅ `StaffForm.vue` |
| C-5 | StaffCreatePage (สร้าง Supabase Auth account + profiles + user_roles) | P0 | ✅ `StaffCreatePage.vue` |
| C-6 | StaffEditPage (แก้ไข + Reset Password + Suspend) | P0 | ✅ `StaffEditPage.vue` |
| C-7 | Suspend: ยกเลิก Session ปัจจุบันทันที (Supabase Admin API) | P0 | ✅ Edge Function `staff-suspend` |
| C-8 | staffStore (Pinia) | P0 | ✅ `staffStore.ts` |
| C-8+ | useStaff composable | P1 | ✅ `useStaff.ts` |
| C-7+ | Reset Password via Edge Function | P0 | ✅ Edge Function `staff-reset-password` |

**Deliverable:** Admin เพิ่ม/แก้ไข Staff + Assign หลาย Role ได้ ✅ **Phase C Complete**

---

### Phase D: Customer Management + Audit Log + Settings
**ระยะเวลา: Sprint 4 (สัปดาห์ที่ 4)**

| Task | Component/Page | Priority | Status |
|------|---------------|----------|--------|
| D-1 | CustomerListPage | P0 | ✅ `CustomerListPage.vue` |
| D-2 | CustomerDetailPage (Info + Booking History + Activity) | P0 | ✅ `CustomerDetailPage.vue` |
| D-3 | CustomerSuspendModal | P0 | ✅ `CustomerSuspendModal.vue` |
| D-4 | Migration: `audit_logs` table | P0 | ✅ Phase A (`001_rbac_tables.sql`) |
| D-5 | DB Trigger: `log_audit_event()` ทุกตารางหลัก | P0 | ✅ Phase A (`005_rbac_functions.sql`) |
| D-6 | AuditDiffViewer Component (JSON before/after) | P1 | ✅ `AuditDiffViewer.vue` |
| D-7 | AuditLogPage (Table + Filter) | P0 | ✅ `AuditLogPage.vue` |
| D-8 | Migration: `system_settings` + Seed data | P0 | ✅ Phase A (`006_rls_policies.sql`) |
| D-9 | SystemSettingsPage (ทุก Tab) | P0 | ✅ `SystemSettingsPage.vue` |
| D-10 | Stores: customerStore, auditStore, settingsStore | P0 | ✅ 3 stores + 3 composables |
| D-10+ | Edge Function: customer-suspend | P0 | ✅ `customer-suspend/index.ts` |

**Deliverable:** Admin จัดการลูกค้า + ดู Audit Log + ตั้งค่าระบบได้ ✅ **Phase D Complete**

---

## 11. Definition of Done (DoD)

### Database / Migration Layer
- [x] `profiles` table + `handle_new_user()` trigger พร้อมใช้งาน
- [x] RBAC tables ครบ (`roles`, `permissions`, `role_permissions`, `user_roles`)
- [x] `audit_logs` + `system_settings` พร้อมใช้งาน
- [x] `tours`, `packages`, `coupons` migration + RLS + audit trigger
- [x] `bookings`, `travelers`, `vans`, `seat_assignments` migration + RLS + audit trigger
- [x] `payments`, `bank_accounts`, `slip_verification_logs`, `refund_requests` migration + RLS + audit trigger
- [x] `has_permission()` + `get_my_permissions()` functions พร้อมใช้งาน
- [x] `log_audit_event()` trigger บันทึกทุก action อัตโนมัติ
- [x] ไม่มี hardcode role string ใน RLS policies
- [x] system_settings seed data ครบ

### Vue.js Layer
- [x] `authStore` Pinia — เก็บ permissions[], roles[], session
- [x] `useAuth` composable — `hasPermission()`, `hasModuleAccess()`
- [x] Route Guards ป้องกัน unauthorized route access (redirect 403)
- [x] Sidebar nav items แสดงตาม permission
- [x] Edge Function `staff-create` พร้อม deploy

### ยังต้องทำ (Phase B, C, D)
- [ ] Role สร้าง/แก้ไข/ลบได้จาก UI (System Role ลบไม่ได้)
- [ ] Permission Matrix แสดงครบ 45 codes แบ่งตาม module
- [ ] Staff สร้างได้ + Assign หลาย Role ต่อคน
- [ ] Suspend staff → session ปัจจุบันถูก revoke ทันที
- [ ] Vue components v-if ตาม permission — ไม่แสดง UI ที่ไม่มีสิทธิ์ (ต้องทำใน Phase B/C)
- [ ] System settings บันทึกและใช้งานได้จริงจาก UI

---

## 12. ข้อห้าม (Constraints สำหรับ Agent)

```
❌ ห้ามแก้ไข permissions table โดยตรง (dev เท่านั้น — seed data)
❌ ห้ามลบ System Roles (Admin, Sales, Guide, Equipment, Finance, CS, Content)
❌ ห้าม hardcode role string ใน RLS policies (ใช้ has_permission() เท่านั้น)
❌ ห้ามสร้าง Supabase Auth user โดยตรงจาก Client (ใช้ Admin API ใน Edge Function)
❌ ห้าม INSERT ใน audit_logs โดยตรงจาก application (trigger เท่านั้น)
❌ ห้ามให้ user ลบ payment records (reject เท่านั้น)
❌ ห้ามเปิด admin routes ให้ role อื่น (ตรวจ admin.* permission เสมอ)
```

---

## 13. Dependencies กับ Module อื่น

```
Admin Module (Phase A) ← ต้องเสร็จก่อน ทุก module
      │
      ├──▶ CMS Module เริ่มได้หลัง Phase A
      ├──▶ Sales Module เริ่มได้หลัง Phase A
      ├──▶ Finance Module เริ่มได้หลัง Phase A
      ├──▶ Guide Module เริ่มได้หลัง Phase A
      ├──▶ Equipment Module เริ่มได้หลัง Phase A
      └──▶ CS Module เริ่มได้หลัง Phase A

Phase B, C, D ทำพร้อมกับ Modules อื่นได้
(แต่ Phase A ต้องเสร็จก่อนเสมอ — เป็น Foundation)
```

---

## 14. องค์ความรู้ที่ต้องเข้าใจก่อนพัฒนา Admin Module

> อ่านส่วนนี้ก่อนเริ่ม code — ทุก concept ที่ระบุคือสิ่งที่ถูกใช้จริงในโปรเจกต์นี้

---

### 14.1 Dynamic RBAC (Role-Based Access Control)

**คืออะไร:**
ระบบควบคุมสิทธิ์แบบ "กำหนด Role ได้เอง" — แทนที่จะ hardcode ว่า role `staff_sales` ทำอะไรได้บ้าง ระบบใหม่ให้ Admin กำหนด Role และ Permission ได้ผ่าน UI

**ทำไมต้องเปลี่ยน:**
```
ระบบเดิม (hardcode):
  profiles.role = 'staff_sales'     ← TEXT เดี่ยว ต่อ 1 คน
  RLS: WHERE role = 'staff_sales'   ← แก้ permission ต้องแก้ code

ระบบใหม่ (dynamic):
  1 คน → หลาย Role (user_roles many-to-many)
  1 Role → หลาย Permission (role_permissions many-to-many)
  แก้ permission ได้จาก UI ไม่ต้องแตะ code
```

**โครงสร้างความสัมพันธ์:**
```
profiles (user)
    │ many-to-many
user_roles
    │ many-to-many
roles
    │ many-to-many
role_permissions
    │ many-to-many
permissions  ←── seed data คงที่ (45 codes) dev เท่านั้นที่แก้ได้
```

**สิ่งสำคัญ:**
- `permissions` table ไม่เปลี่ยนแปลง — เป็น "รายการสิทธิ์ทั้งหมดของระบบ" กำหนดโดย dev
- `roles` สร้างได้อิสระ — Admin สร้างเพิ่มได้ตามต้องการ
- System roles (`is_system = true`) ลบไม่ได้ แต่แก้ permissions ได้

---

### 14.2 Supabase Row Level Security (RLS)

**คืออะไร:**
กฎระดับ Database ที่ควบคุมว่า user คนไหนอ่าน/เขียนข้อมูลใดได้ ทำงานอัตโนมัติก่อนที่ query จะถึง application

**หลักการทำงาน:**
```
Client ส่ง query → PostgreSQL ตรวจ RLS Policy ก่อน → ถ้าผ่าน → Return data
                                                      ↓
                                               ถ้าไม่ผ่าน → Return empty / error
```

**ตัวอย่างที่ใช้ในระบบ:**
```sql
-- ก่อน (hardcode role text):
CREATE POLICY "bookings_read" ON bookings
  FOR SELECT USING (auth.jwt() ->> 'role' = 'staff_sales');

-- หลัง (dynamic permission):
CREATE POLICY "bookings_read" ON bookings
  FOR SELECT USING (has_permission('bookings.read'));
```

**สิ่งสำคัญ:**
- RLS เปิดใช้งานทุก table ในโปรเจกต์นี้ (`ALTER TABLE x ENABLE ROW LEVEL SECURITY`)
- ถ้าไม่มี policy → ไม่มีใครเข้าถึงได้เลย (default deny)
- `SECURITY DEFINER` function ทำงานด้วยสิทธิ์ของ function owner (ไม่ใช่ caller) — ใช้กับ `has_permission()` เพื่อให้ query ข้าม RLS ของตาราง permissions/user_roles ได้

---

### 14.3 PostgreSQL Functions & Triggers

**Functions ที่ใช้ใน Admin Module:**

```
has_permission(perm_code TEXT) → BOOLEAN
  ├── ใช้ใน: RLS policy ทุกตาราง
  ├── ทำงาน: ตรวจว่า auth.uid() มี permission code นั้นไหม
  └── ต้องเป็น STABLE SECURITY DEFINER

get_my_permissions() → TEXT[]
  ├── ใช้ใน: เรียกตอน login เพื่อเอาไปเก็บใน Pinia store
  ├── ทำงาน: คืน array ของ permission codes ทั้งหมดของ user
  └── Frontend ใช้ตรวจสิทธิ์แบบ offline (ไม่ต้อง query DB ทุกครั้ง)
```

**Triggers ที่ใช้ใน Admin Module:**

```
log_audit_event() → trigger function
  ├── ทำงาน: บันทึก audit_logs อัตโนมัติทุก INSERT/UPDATE/DELETE
  ├── ติดกับ: tables หลัก (bookings, payments, tours, packages ฯลฯ)
  └── SECURITY DEFINER — application INSERT ตรงไม่ได้
```

**JSONB คืออะไร:**
- ประเภทข้อมูลใน PostgreSQL สำหรับเก็บ JSON แบบ binary (query ได้เร็ว)
- ใช้ใน `audit_logs.old_data`, `audit_logs.new_data` เพื่อเก็บข้อมูลก่อน/หลังการเปลี่ยนแปลง
- ใช้ใน `system_settings.value` เพื่อให้ค่าตั้งค่าเก็บได้หลายประเภท (string, number, boolean, array)

---

### 14.4 Supabase Auth & Admin API

**Supabase Auth คืออะไร:**
ระบบ Authentication สำเร็จรูปที่ใช้ JWT token — ทุก request จาก client มี JWT ติดมาใน header Supabase จะ decode แล้วทำให้ `auth.uid()` ใช้งานได้ใน RLS

**วิธีสร้าง Staff Account:**
```
❌ ห้ามสร้างผ่าน Client SDK (client ไม่มีสิทธิ์สร้าง user คนอื่น)
✅ ต้องใช้ Supabase Admin API ผ่าน Edge Function

Flow:
  Admin กดปุ่ม "เพิ่ม Staff"
       ↓
  Client เรียก Edge Function (staff-create)
       ↓
  Edge Function ใช้ supabaseAdmin (service_role key)
  เรียก supabaseAdmin.auth.admin.createUser({ email, password })
       ↓
  สร้าง profiles record + user_roles records
       ↓
  Return ผลลัพธ์ให้ Client
```

**Session Management:**
- JWT token อายุสั้น (~1 ชม.) — Supabase auto-refresh ด้วย Refresh Token
- Suspend staff: เรียก `supabaseAdmin.auth.admin.signOut(userId)` ใน Edge Function
  → revoke session ทันที → staff ถูก logout อัตโนมัติ

---

### 14.5 Vue 3 Composition API & Pinia

**Composables (`useXxx.ts`) คืออะไร:**
ฟังก์ชันที่ reuse logic ระหว่าง components — ไม่ใช่ class แต่เป็น function ที่ return reactive state และ methods

```typescript
// composables/useRoles.ts
export function useRoles() {
  const roles = ref<Role[]>([])
  const loading = ref(false)

  async function fetchRoles() {
    loading.value = true
    const { data } = await supabase.from('roles').select('*')
    roles.value = data ?? []
    loading.value = false
  }

  return { roles, loading, fetchRoles }
}

// ใช้ใน Component:
const { roles, loading, fetchRoles } = useRoles()
```

**Pinia Store vs Composable:**
```
Pinia Store  → state ที่ share ระหว่างหลาย component / หลาย page
               ข้อมูลที่ดึงครั้งเดียวแล้วใช้ทั้งแอป (permissions, roles list)

Composable   → logic ที่ reuse ได้ มี local state ของตัวเอง
               ใช้ใน component เดียว หรือ group ของ component
```

**Store ที่ใช้ใน Admin Module:**
```
authStore      → permissions[], currentUser — โหลดตอน login ใช้ทั้งแอป
roleStore      → roles[], permissions[] — cache role list
staffStore     → staff list + pagination
customerStore  → customer list + pagination
auditStore     → audit log list + filters
settingsStore  → system settings key-value
```

---

### 14.6 VeeValidate + Yup (Form Validation)

**คืออะไร:**
- **VeeValidate** — Library จัดการ form state ใน Vue (error messages, touched, dirty, valid)
- **Yup** — Library สร้าง validation schema แบบ declarative

**ตัวอย่างที่ใช้ในระบบ:**
```typescript
import { useForm } from 'vee-validate'
import * as yup from 'yup'

const schema = yup.object({
  name: yup.string().required('กรุณากรอกชื่อ Role').min(2).max(50),
  color: yup.string().required().matches(/^#[0-9A-Fa-f]{6}$/, 'รูปแบบสีไม่ถูกต้อง'),
  permissions: yup.array().min(1, 'ต้องเลือกอย่างน้อย 1 Permission'),
})

const { handleSubmit, errors } = useForm({ validationSchema: schema })
```

**Pattern ที่ใช้:**
- Schema กำหนดใน `composables/useXxxForm.ts` แยกออกมา ไม่ฝังใน component
- Error message เป็นภาษาไทย
- Async validation (เช่น check role name ซ้ำ) ใช้ `.test()` ของ Yup

---

### 14.7 Vue Router 4 — Route Guards

**คืออะไร:**
ฟังก์ชันที่รันก่อน navigate ไปหน้าใหม่ — ใช้ป้องกัน unauthorized access

**ที่ใช้ใน Admin Module:**
```typescript
// router/admin.routes.ts
const adminRoutes = [
  {
    path: '/admin/roles',
    component: RoleListPage,
    meta: { requiresPermission: 'admin.manage_roles' }
  },
  // ...
]

// Global Navigation Guard:
router.beforeEach((to, from) => {
  const { hasPermission } = useAuth()

  // ต้อง login ก่อน
  if (to.meta.requiresAuth && !authStore.isLoggedIn) {
    return { name: 'login' }
  }

  // ต้องมี permission
  if (to.meta.requiresPermission) {
    if (!hasPermission(to.meta.requiresPermission)) {
      return { name: '403' }
    }
  }
})
```

**ระดับการป้องกัน (Defense in Depth):**
```
1. Route Guard       → ป้องกันการเข้าหน้า (redirect ก่อนถึง component)
2. Component v-if    → ซ่อน UI element ที่ไม่มีสิทธิ์
3. API/Supabase RLS  → ป้องกันระดับ Database (สุดท้าย แม้ bypass UI ก็ไม่ได้ข้อมูล)
```

---

### 14.8 Supabase Edge Functions

**คืออะไร:**
Serverless functions รันบน Deno (ไม่ใช่ Node.js) — Deploy อยู่ใน Supabase โดยตรง

**ใช้ใน Admin Module เมื่อไหร่:**
```
✅ ต้องใช้ Edge Function:
   - สร้าง Staff Account (ต้องใช้ service_role key — ห้ามเปิด client)
   - Suspend Staff (เรียก Supabase Admin API)
   - Reset Password (ส่ง reset email ให้ staff)
   - ส่ง invitation email

❌ ไม่ต้องใช้ (query ปกติผ่าน RLS ได้เลย):
   - CRUD Role, Permission
   - CRUD ข้อมูล Staff (profiles, user_roles)
   - อ่าน Audit Log
   - อ่าน/เขียน System Settings
```

**ตัวอย่างโครงสร้าง Edge Function:**
```typescript
// supabase/functions/staff-create/index.ts
import { createClient } from '@supabase/supabase-js'

Deno.serve(async (req) => {
  // ใช้ service_role key → bypass RLS
  const supabaseAdmin = createClient(
    Deno.env.get('SUPABASE_URL')!,
    Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!
  )

  const { email, password, ...profileData } = await req.json()

  // สร้าง Auth user
  const { data: authUser } = await supabaseAdmin.auth.admin.createUser({
    email, password, email_confirm: true
  })

  // สร้าง profile
  await supabaseAdmin.from('profiles').insert({
    id: authUser.user.id,
    ...profileData,
    is_staff: true,
  })

  return new Response(JSON.stringify({ success: true }))
})
```

---

### 14.9 DaisyUI + TailwindCSS

**คืออะไร:**
- **TailwindCSS** — Utility-first CSS framework (class ตรงๆ ไม่มี component สำเร็จรูป)
- **DaisyUI** — Component library ที่สร้างบน Tailwind มี theme ให้เลือก

**Component DaisyUI ที่ใช้บ่อยใน Admin:**
```
Table    → <table class="table table-zebra">
Modal    → <dialog class="modal">
Badge    → <span class="badge badge-primary">
Card     → <div class="card bg-base-100 shadow">
Checkbox → <input type="checkbox" class="checkbox">
Select   → <select class="select select-bordered">
Button   → <button class="btn btn-primary">
Alert    → <div class="alert alert-error">
Tabs     → <div role="tablist" class="tabs tabs-boxed">
```

**Theme:**
ระบบใช้ DaisyUI theme — เปลี่ยนสีทั้งระบบได้จาก `tailwind.config.js` ไม่ต้องแก้ทีละ component

---

### 14.10 ภาพรวม Data Flow ของ Admin Module

```
[Admin เปิดหน้า /admin/roles]
         │
         ▼
[Route Guard ตรวจ has_permission('admin.manage_roles')]
  ไม่ผ่าน → redirect /403
  ผ่าน    → โหลด RoleListPage
         │
         ▼
[RoleListPage mount → เรียก roleStore.fetchRoles()]
         │
         ▼
[Supabase query: SELECT * FROM roles]
         │
         ▼
[RLS ตรวจ: has_permission('admin.manage_roles')]
  ไม่ผ่าน → return empty
  ผ่าน    → return data
         │
         ▼
[แสดง RoleCard components]
         │
         ▼
[Admin กด "แก้ไข" → RoleEditorPage]
         │
         ▼
[กดบันทึก → VeeValidate ตรวจ schema]
  ไม่ผ่าน → แสดง error messages
  ผ่าน    → เรียก roleStore.updateRole()
         │
         ▼
[Supabase UPDATE roles SET ...]
         │
         ▼
[RLS ตรวจ: has_permission('admin.manage_roles') ก่อน UPDATE]
         │
         ▼
[DB Trigger log_audit_event() บันทึก audit_log อัตโนมัติ]
         │
         ▼
[roleStore อัปเดต local state → UI re-render]
```

---

### 14.11 สรุป Tech Stack ของ Admin Module

| ชั้น | Technology | ใช้ทำอะไร |
|------|-----------|-----------|
| **UI Framework** | Vue 3 + Composition API | Components, Reactivity, Lifecycle |
| **CSS** | TailwindCSS + DaisyUI | Styling, Theme, UI Components |
| **State** | Pinia | Global state (permissions, roles, staff lists) |
| **Routing** | Vue Router 4 | Navigation + Permission Guards |
| **Form** | VeeValidate + Yup | Validation + Error Messages |
| **Auth** | Supabase Auth | JWT, Session, Login/Logout |
| **Database** | PostgreSQL (Supabase) | ข้อมูลทั้งหมด |
| **Security** | RLS + has_permission() | ป้องกันระดับ DB |
| **Server Logic** | Supabase Edge Functions | Admin API calls (create/suspend staff) |
| **Real-time** | Supabase Realtime | (ไม่ใช้ใน Admin Module) |
| **Utilities** | @vueuse/core | Composable utilities (useDebounce ฯลฯ) |

---

## 15. องค์ความรู้จากการพัฒนา Phase A

> บันทึกโดย Agent หลังพัฒนา Phase A เสร็จ
> ไฟล์อยู่ใน `phase-a/` — สามารถ copy เข้าโปรเจกต์จริงได้เลย

---

### 15.1 โครงสร้างไฟล์ที่สร้างใน Phase A

```
phase-a/
├── migrations/
│   ├── 000_profiles_table.sql        ← ต้องรันก่อนทุกอย่าง: CREATE TABLE profiles + handle_new_user() trigger
│   ├── 001_rbac_tables.sql           ← A-1: สร้าง RBAC tables (roles, permissions, role_permissions, user_roles, audit_logs, system_settings)
│   ├── 002_seed_permissions.sql      ← A-2: seed 45 permission codes
│   ├── 003_seed_roles_and_permissions.sql  ← A-3: seed 7 default roles + mappings
│   ├── 004_migrate_profiles_role.sql ← A-4: migrate profiles.role → user_roles
│   ├── 005_rbac_functions.sql        ← A-5: has_permission(), get_my_permissions(), audit trigger
│   └── 006_rls_policies.sql          ← A-6: RLS policies ทุกตาราง + system_settings seed
│
├── vue/
│   ├── stores/
│   │   └── authStore.ts              ← A-7: Pinia store (session, permissions, roles)
│   ├── composables/
│   │   └── useAuth.ts                ← A-7: permission check composable
│   └── router/
│       ├── guards.ts                 ← A-8: route guards + adminRoutes definition
│       └── adminNavItems.ts          ← A-9: sidebar nav items ตาม permission
│
└── edge-functions/
    └── staff-create/
        └── index.ts                  ← Deno Edge Function สร้าง Staff account
```

---

### 15.2 ลำดับการ Deploy (สำคัญมาก)

```
ต้องรัน migration ตามลำดับเลขเสมอ:

000 → 001 → 002 → 003 → 004 → 005 → 006

เหตุผล:
  000 สร้าง profiles table + handle_new_user() trigger (ทุกอย่างอ้างอิง profiles)
  001 สร้าง RBAC tables (FK → profiles.id ต้องมี profiles ก่อน)
  002 seed permissions ที่ 003 ต้องอ้างอิง (role_permissions)
  003 seed roles ที่ 004 ต้อง query เพื่อ migrate
  004 migrate data ที่ 005 ต้อง trigger กับ tables
  005 สร้าง has_permission() ที่ 006 ต้องใช้ใน RLS policies
```

**วิธีรันใน Supabase:**
```bash
# วิธี 1: Supabase SQL Editor (รันทีละไฟล์)
# วิธี 2: Supabase CLI
supabase db push  # ถ้าใช้ migration folder ของ Supabase
# วิธี 3: psql
psql "postgresql://..." -f 001_rbac_tables.sql
```

---

### 15.3 Decisions และเหตุผล

#### D-1: ทำไม permissions table ไม่มี created_at
```
เหตุผล: permissions เป็น seed data คงที่ — dev กำหนดตอน build ไม่เปลี่ยนแปลง
ถ้าต้องการเพิ่ม permission ใหม่ → เพิ่มใน 002_seed_permissions.sql แล้ว migrate
ห้าม INSERT ผ่าน application เด็ดขาด
```

#### D-2: ทำไม profiles.role column ยังไม่ลบ (Migration 004)
```
เหตุผล: backward compatibility ระหว่างที่ modules อื่นยังใช้ role column อยู่
แผน: หลัง modules ทั้งหมด migrate มาใช้ has_permission() แล้ว
     ค่อยสร้าง migration 007_deprecate_role_column.sql
```

#### D-3: ทำไม is_staff_user() แยกออกจาก has_permission()
```
เหตุผล: บาง SELECT policy ต้องการให้ staff ทุกคนเห็น (เช่น roles list สำหรับ dropdown)
โดยไม่ต้องมี specific permission — is_staff_user() ตรวจแค่ว่าเป็น staff หรือไม่
has_permission() ตรวจ specific action permission
```

#### D-4: ทำไม authStore.initialize() เรียกครั้งเดียว
```
เหตุผล: ป้องกัน race condition เมื่อ user refresh page
  - Page refresh → browser โหลด app ใหม่
  - authStore.initialized = false
  - Route guard รอ initialize() ก่อน navigate
  - ถ้าไม่รอ → user อาจถูก redirect to login ทั้งที่มี valid session อยู่
```

#### D-5: ทำไม Edge Function ต้องตรวจ caller permission ก่อน
```
เหตุผล: Edge Function ใช้ service_role key → bypass RLS ทุกตาราง
ถ้าไม่ตรวจ permission ของ caller → ใครก็สามารถเรียก endpoint แล้วสร้าง staff ได้
Pattern: ตรวจ caller JWT → has_permission('admin.manage_staff') → ค่อย execute ด้วย service_role
```

#### D-6: ทำไม get_my_permissions() ใช้ ARRAY_AGG(DISTINCT ... ORDER BY p.code)
```
เหตุผล:
  DISTINCT → ป้องกัน duplicate ถ้า user มีหลาย role ที่มี permission ซ้ำกัน
  ORDER BY → ผลลัพธ์ consistent ทุกครั้ง (ง่ายต่อการ debug + test)
```

---

### 15.4 Patterns ที่ใช้ซ้ำได้ (Copy-Paste Patterns)

#### Pattern: ตรวจ permission ใน Vue component
```vue
<script setup lang="ts">
import { useAuth } from '@/composables/useAuth'
const { hasPermission } = useAuth()
</script>

<template>
  <!-- ซ่อน element ถ้าไม่มีสิทธิ์ -->
  <button v-if="hasPermission('bookings.create')" class="btn btn-primary">
    สร้างจอง
  </button>

  <!-- แสดง section ถ้ามี permission ใด ๆ ใน module -->
  <div v-if="hasModuleAccess('finance')">
    <!-- finance section -->
  </div>
</template>
```

#### Pattern: protect Route ด้วย permission
```typescript
// ใน router definition
{
  path: '/sales/bookings',
  component: BookingListPage,
  meta: {
    requiresAuth:       true,
    requiresStaff:      true,
    requiresPermission: 'bookings.read',  // เดี่ยว
    // requiresAnyOf: ['bookings.read', 'bookings.read_own'],  // หลายอัน
  }
}
```

#### Pattern: เรียก Supabase RPC function
```typescript
// เรียก has_permission (ตรวจจาก server side)
const { data: hasPerm } = await supabase.rpc('has_permission', {
  perm_code: 'admin.manage_roles'
})

// เรียก get_my_permissions ตอน login
const { data: perms } = await supabase.rpc('get_my_permissions')
// perms = ['bookings.read', 'tours.read', ...]
```

#### Pattern: Audit Trigger เพิ่ม table ใหม่
```sql
-- copy pattern นี้สำหรับทุก table ที่ต้องการ audit
CREATE OR REPLACE TRIGGER audit_[table_name]
  AFTER INSERT OR UPDATE OR DELETE ON [table_name]
  FOR EACH ROW EXECUTE FUNCTION log_audit_event();
```

#### Pattern: RLS Policy มาตรฐาน
```sql
-- SELECT: ตรวจ permission
CREATE POLICY "[table]_select" ON [table]
  FOR SELECT
  USING (has_permission('[module].read'));

-- INSERT: ตรวจ permission ใน WITH CHECK
CREATE POLICY "[table]_insert" ON [table]
  FOR INSERT
  WITH CHECK (has_permission('[module].create'));

-- UPDATE: ตรวจทั้ง USING (row ที่จะแก้) และ WITH CHECK (row ใหม่)
CREATE POLICY "[table]_update" ON [table]
  FOR UPDATE
  USING (has_permission('[module].update'))
  WITH CHECK (has_permission('[module].update'));

-- DELETE
CREATE POLICY "[table]_delete" ON [table]
  FOR DELETE
  USING (has_permission('[module].delete'));
```

---

### 15.5 Gotchas & สิ่งที่ต้องระวัง

#### ⚠️ DROP POLICY ก่อน CREATE ใหม่
```sql
-- ถ้าไม่ DROP ก่อน → ERROR: policy already exists
-- migration 006 ใช้ DROP POLICY IF EXISTS ทุก policy
-- ทำให้ idempotent: รันซ้ำได้ปลอดภัย
```

#### ⚠️ SECURITY DEFINER + search_path
```sql
-- ต้องตั้ง SET search_path = public เสมอใน SECURITY DEFINER function
-- ป้องกัน search_path injection attack
CREATE FUNCTION has_permission(...)
  SECURITY DEFINER
  SET search_path = public  -- ← ขาดตรงนี้ = security vulnerability
```

#### ⚠️ race condition ตอน app initialize
```typescript
// ❌ ผิด: เรียก hasPermission ก่อน initialize เสร็จ
const canEdit = hasPermission('bookings.update')  // permissions = [] เสมอ

// ✅ ถูก: รอ initialize ก่อน
await authStore.initialize()
const canEdit = hasPermission('bookings.update')
// หรือใช้ route guard ที่รอ initialized แล้ว
```

#### ⚠️ Edge Function: Service Role Key ต้องเก็บเป็น Secret
```bash
# ตั้ง secret ใน Supabase CLI:
supabase secrets set SUPABASE_SERVICE_ROLE_KEY=eyJh...

# ห้าม hardcode ใน code
# ห้าม commit ลง git
# ห้าม expose ให้ client (frontend)
```

#### ⚠️ System Roles: ลบไม่ได้แต่แก้ permissions ได้
```sql
-- RLS policy roles_delete มีเงื่อนไข is_system = false
-- ถ้าพยายาม DELETE system role → row ไม่ถูกลบ (RLS block)
-- UI ควรซ่อนปุ่มลบสำหรับ is_system = true ด้วย (UX)
```

#### ⚠️ permissions table: ห้าม INSERT จาก application
```sql
-- ไม่มี RLS INSERT policy → auto-deny
-- ถ้าต้องเพิ่ม permission code ใหม่ → เพิ่มใน migration SQL เท่านั้น
```

---

### 15.6 การทดสอบ Phase A (Verification Steps)

```sql
-- 1. ตรวจ tables ที่สร้าง
SELECT table_name FROM information_schema.tables
WHERE table_schema = 'public'
AND table_name IN ('roles','permissions','role_permissions','user_roles','audit_logs','system_settings');

-- 2. ตรวจ permissions count (ต้องได้ 45+)
SELECT COUNT(*) FROM permissions;

-- 3. ตรวจ default roles (ต้องได้ 7)
SELECT name, is_system, color FROM roles ORDER BY name;

-- 4. ตรวจ Admin role มีทุก permission
SELECT COUNT(*) FROM role_permissions rp
JOIN roles r ON rp.role_id = r.id
WHERE r.name = 'Admin';
-- ต้องได้เท่ากับ SELECT COUNT(*) FROM permissions;

-- 5. ทดสอบ has_permission() (login ด้วย admin account ก่อน)
SELECT has_permission('admin.manage_roles');   -- ต้องได้ true (admin)
SELECT has_permission('content.manage_blog');  -- ต้องได้ false (ถ้าไม่มี Content role)

-- 6. ทดสอบ get_my_permissions()
SELECT get_my_permissions();  -- ต้องได้ array ของ permission codes

-- 7. ตรวจ audit trigger ทำงาน
UPDATE system_settings SET value = '"Marda Tour"' WHERE key = 'company_name';
SELECT * FROM audit_logs WHERE table_name = 'system_settings' ORDER BY created_at DESC LIMIT 1;
```

```typescript
// 8. ทดสอบ Route Guard ใน Vue (Browser)
// ลองเข้า /admin/roles โดยไม่ login → ต้อง redirect /login
// ลองเข้า /admin/roles ด้วย Sales account → ต้อง redirect /403
// เข้า /admin/roles ด้วย Admin account → ต้องเข้าได้ปกติ

// 9. ทดสอบ permission check ใน component
const { hasPermission } = useAuth()
console.log(hasPermission('admin.manage_roles'))  // true (admin) / false (อื่น ๆ)
```

---

### 15.7 สิ่งที่ต้องทำใน Module อื่น หลัง Phase A เสร็จ

```
ทุก Module ที่จะพัฒนาต่อต้องทำสิ่งเหล่านี้:

1. Import useAuth ใน component ที่ต้องตรวจสิทธิ์
   import { useAuth } from '@/composables/useAuth'

2. ใส่ meta.requiresPermission ในทุก route ที่ sensitive
   { meta: { requiresPermission: 'bookings.create' } }

3. ใส่ v-if="hasPermission(...)" กับปุ่ม/section ที่ sensitive

4. เขียน RLS policy ทุก table ใหม่ใช้ has_permission()
   ไม่ใช้ role text เด็ดขาด (เช่น auth.jwt() ->> 'role' = 'staff_sales')

5. ถ้าต้องการ audit บน table ใหม่:
   CREATE TRIGGER audit_[table] AFTER INSERT OR UPDATE OR DELETE ON [table]
   FOR EACH ROW EXECUTE FUNCTION log_audit_event();
```

---

### 15.8 สถานะ Migration ทั้งหมด (อัปเดต: เสร็จแล้ว)

| ไฟล์ | Tables | สถานะ |
|------|--------|-------|
| `000_profiles_table.sql` | profiles | ✅ Done |
| `001_rbac_tables.sql` | roles, permissions, role_permissions, user_roles, audit_logs, system_settings | ✅ Done |
| `002_seed_permissions.sql` | — (seed data) | ✅ Done |
| `003_seed_roles_and_permissions.sql` | — (seed data) | ✅ Done |
| `004_migrate_profiles_role.sql` | — (data migration) | ✅ Done |
| `005_rbac_functions.sql` | — (functions + triggers) | ✅ Done |
| `006_rls_policies.sql` | RBAC tables + profiles RLS + system_settings seed | ✅ Done |
| `007_tours_packages.sql` | tours, packages, coupons | ✅ Done |
| `008_bookings.sql` | bookings, travelers, vans, trip_vans, seat_assignments | ✅ Done |
| `009_payments.sql` | payments, bank_accounts, slip_verification_logs, refund_requests | ✅ Done |

**Tables ที่ยังต้องสร้าง (ใน Module migration ของตัวเอง):**

| Table | Module | หมายเหตุ |
|-------|--------|---------|
| `equipment_categories`, `equipments`, `equipment_rentals`, `tour_equipments` | Equipment Module | equipment_rentals FK → bookings (bookings มีแล้ว) |
| `staff_assignments`, `staff_schedules` | Guide/Staff Module | FK → profiles, packages (มีแล้ว) |
| `trip_checkins`, `trip_status_logs`, `incident_reports` | Guide Module | FK → packages, profiles (มีแล้ว) |
| `expense_categories`, `expenses`, `reimbursements` | Finance Module | FK → profiles, packages (มีแล้ว) |
| `support_tickets`, `ticket_messages`, `chat_conversations`, `chat_messages` | CS Module | FK → profiles, bookings (มีแล้ว) |
| `reviews`, `saved_travelers`, `wishlists`, `notifications` | Customer Module | FK → profiles, tours, bookings (มีแล้ว) |

---

### 15.9 Triggers ที่สร้างใน Migrations (สรุป)

| Trigger | Table | ทำงาน |
|---------|-------|-------|
| `on_auth_user_created` | `auth.users` | auto-create profiles row เมื่อสมัคร |
| `profiles_updated_at` | profiles | auto-update updated_at |
| `roles_updated_at` | roles | auto-update updated_at |
| `audit_roles` | roles | บันทึก audit_log ทุก change |
| `audit_user_roles` | user_roles | บันทึก audit_log ทุก assign/ถอน |
| `audit_system_settings` | system_settings | บันทึก audit_log ทุก change |
| `packages_updated_at` | packages | auto-update updated_at |
| `packages_auto_status` | packages | auto เปลี่ยน status → `full` เมื่อ available_seats = 0 |
| `bookings_updated_at` | bookings | auto-update updated_at |
| `bookings_generate_code` | bookings | auto สร้าง `BK-YYYYMMDD-XXXXX` |
| `bookings_status_change` | bookings | ลด/คืน available_seats เมื่อ confirm/cancel |
| `audit_bookings` | bookings | บันทึก audit_log ทุก change |
| `payments_updated_at` | payments | auto-update updated_at |
| `payments_generate_ref` | payments | auto สร้าง `PAY-YYYYMMDD-XXXXX` |
| `payments_on_success` | payments | อัปเดต booking.status เมื่อชำระสำเร็จ |
| `audit_payments` | payments | บันทึก audit_log ทุก change |
| `audit_refund_requests` | refund_requests | บันทึก audit_log ทุก change |

---

### 15.10 ขั้นตอนต่อไป (Next Steps)

```
Phase B: Role Management UI ✅ COMPLETE
  ✅ Vue components: PermissionMatrix, RoleBadge, RoleCard, RoleForm
  ✅ Vue pages: RoleListPage, RoleEditorPage
  ✅ roleStore.ts (Pinia)
  ✅ useRoles.ts (composable)

Phase C: Staff Management UI ✅ COMPLETE
  ✅ Vue components: StaffStatusBadge, StaffRoleAssigner, StaffForm
  ✅ Vue pages: StaffListPage, StaffCreatePage, StaffEditPage
  ✅ staffStore.ts (Pinia)
  ✅ useStaff.ts (composable)
  ✅ Edge Functions: staff-suspend, staff-reset-password

Phase D: Customer + Audit + Settings UI
  → สร้าง Vue components: CustomerListPage, AuditLogPage, SystemSettingsPage
  → สร้าง customerStore, auditStore, settingsStore

Module Migrations (ทำคู่กับ Phase B/C/D):
  → Equipment Module migration (equipments, equipment_rentals, tour_equipments)
  → Guide Module migration (trip_checkins, trip_status_logs, incident_reports)
  → Finance Module migration (expenses, reimbursements)
  → CS Module migration (support_tickets, chat_conversations)
```

---

## 16. Phase B Development Knowledge (Role Management UI)

### 16.1 File Structure ที่สร้างใน Phase B

```
phase-b/
└── vue/
    ├── stores/
    │   └── roleStore.ts                  # Pinia store — CRUD + fetchRoles + isNameUnique
    └── features/
        └── admin/
            └── roles/
                ├── components/
                │   ├── RoleBadge.vue     # Badge สีตาม hex color (xs/sm/md)
                │   ├── RoleCard.vue      # Card ใน list (badge + perms summary + staff count)
                │   ├── RoleForm.vue      # Form ชื่อ/สี/คำอธิบาย (VeeValidate + Yup)
                │   └── PermissionMatrix.vue  # Checkbox grid grouped by module
                ├── composables/
                │   └── useRoles.ts       # UI logic: search, toast, delete dialog, nav
                └── pages/
                    ├── RoleListPage.vue  # /admin/roles
                    └── RoleEditorPage.vue # /admin/roles/new | /admin/roles/:id/edit
```

### 16.2 Pattern: Store → Composable → Page (3-Layer UI)

```
roleStore.ts (Pinia)
  ↓  raw CRUD + Supabase calls + error string
useRoles.ts (composable)
  ↓  UI logic: toast, delete dialog, search filter, router nav
RoleListPage / RoleEditorPage
  ↓  ใช้ useRoles() เท่านั้น — ไม่ import roleStore โดยตรง
```

- **roleStore**: pure data layer — ไม่มี UI state (ไม่มี toast, dialog)
- **useRoles**: ห่อ store เพิ่ม `toast ref`, `deleteTarget ref`, `filteredRoles computed`, navigation helpers
- **Pages**: เรียกแค่ `useRoles()` — ง่ายสำหรับ agent มาแก้ต่อ

### 16.3 RoleForm + RoleEditorPage: การ submit ข้าม component

RoleForm ไม่มีปุ่ม Submit ในตัว — ใช้ **named slot `#actions`**:
```html
<!-- RoleEditorPage -->
<RoleForm ref="roleFormRef" @submit="onFormSubmit">
  <template #actions />   ← ว่างเปล่า (suppress default)
</RoleForm>

<!-- ปุ่ม Save อยู่นอก RoleForm, ต่ำกว่า PermissionMatrix -->
<button @click="roleFormRef?.$el?.querySelector('form')?.requestSubmit()">
  บันทึก
</button>
```

Flow: `button.click` → `form.requestSubmit()` → VeeValidate `handleSubmit` validates → `emit('submit', values)` → parent `onFormSubmit(values)`

**สิ่งที่ต้อง expose จาก RoleForm:** `resetForm` (ใช้หลัง create สำเร็จ)

### 16.4 PermissionMatrix: v-model pattern

```html
<PermissionMatrix
  v-model="selectedPermissionIds"   <!-- string[] of permission IDs -->
  :all-permissions="allPermissions"
  :readonly="isSystemRole"          <!-- optional — ดูอย่างเดียว -->
/>
```

- ภายใน: `emit('update:modelValue', [...nextSet])`
- มี Select All (global) + Select Module (per group) ทั้ง indeterminate state
- merge `packages` → `tours` group, `tickets` → `chat` group ใน MODULE_ORDER

### 16.5 roleStore: fetchRoles Query Pattern

```typescript
// joined query — count + permissions ใน request เดียว
.select(`
  id, name, description, color, is_system, is_active, created_at, updated_at,
  user_roles(count),
  role_permissions(permission_id)
`)
// map result:
staff_count: r.user_roles?.[0]?.count ?? 0,
permissions: (r.role_permissions ?? []).map((rp: any) => rp.permission_id),
```

Supabase aggregate count ส่งมาเป็น `[{ count: N }]` ต้อง access `[0].count`

### 16.6 isNameUnique: Async Yup Validation

```typescript
// ใน roleStore
async function isNameUnique(name: string, excludeId?: string): Promise<boolean> {
  const { data } = await supabase
    .from('roles').select('id').ilike('name', name).limit(1)
  if (!data?.length) return true
  if (excludeId && data[0].id === excludeId) return true  // exclude self (edit mode)
  return false
}

// ใน RoleForm Yup schema
name: yup.string().test('unique', 'ชื่อ Role นี้มีอยู่แล้ว', async (val) => {
  if (!val) return true
  return await roleStore.isNameUnique(val, props.excludeId)
})
```

**excludeId prop** ต้องส่งจาก RoleEditorPage ในกรณี edit เพื่อ exclude ตัวเอง

### 16.7 deleteRole: Double Guard Pattern

```typescript
async function deleteRole(id: string): Promise<void> {
  const role = getRoleById(id)
  if (role.is_system) throw new Error('ไม่สามารถลบ System Role ได้')  // guard 1: client
  if (role.staff_count > 0) throw new Error(`มี Staff ${role.staff_count} คน...`)  // guard 2: client

  await supabase.from('roles').delete()
    .eq('id', id)
    .eq('is_system', false)   // guard 3: database level (double-check)
}
```

### 16.8 RoleBadge: HexToRgba สำหรับ Background 15%

```typescript
function hexToRgba(hex: string, alpha: number): string {
  const r = parseInt(hex.slice(1, 3), 16)
  const g = parseInt(hex.slice(3, 5), 16)
  const b = parseInt(hex.slice(5, 7), 16)
  return `rgba(${r}, ${g}, ${b}, ${alpha})`
}
// bg = 15% opacity, border = 30% opacity, text = full color
```

RoleForm ใช้ hex + opacity string แบบ shorthand: `color + '26'` (hex 15%) และ `color + '4D'` (hex 30%)

### 16.9 Routes ที่ต้อง Register

```typescript
// ใน router (ต้อง register เอง — Phase B ไม่ได้สร้าง router file)
{
  path: '/admin/roles',
  name: 'admin-roles',
  component: () => import('@/features/admin/roles/pages/RoleListPage.vue'),
  meta: { requiresPermission: 'admin.manage_roles' }
},
{
  path: '/admin/roles/new',
  name: 'admin-role-create',
  component: () => import('@/features/admin/roles/pages/RoleEditorPage.vue'),
  meta: { requiresPermission: 'admin.manage_roles' }
},
{
  path: '/admin/roles/:id/edit',
  name: 'admin-role-edit',
  component: () => import('@/features/admin/roles/pages/RoleEditorPage.vue'),
  meta: { requiresPermission: 'admin.manage_roles' }
},
```

Route guard ตรวจ `admin.manage_roles` permission ผ่าน `authStore.permissions` array (Phase A `guards.ts`)

### 16.10 สิ่งที่ Phase B ยังไม่ได้ทำ (ทำใน Phase C+)

| Item | หมายเหตุ |
|------|---------|
| Register routes | เพิ่มใน router/index.ts ของ project จริง |
| RoleListPage: toggle is_active | ยังไม่มีปุ่ม enable/disable role |
| System role permission-only edit | RoleEditorPage แสดง warning แต่ RoleForm ยังไม่ disable fields สำหรับ system role |
| Permission loading state ใน PermissionMatrix | ขณะ fetchAllPermissions ยังไม่มี skeleton |
| Breadcrumbs navigation | ใช้ปุ่ม "กลับ" อย่างเดียว |


---

## 17. Phase C Development Knowledge (Staff Management UI)

### 17.1 File Structure ที่สร้างใน Phase C

```
phase-c/
├── edge-functions/
│   ├── staff-suspend/
│   │   └── index.ts           # Suspend/Activate staff (ban_duration Admin API)
│   └── staff-reset-password/
│       └── index.ts           # Generate recovery link → ส่ง email
└── vue/
    ├── stores/
    │   └── staffStore.ts      # Pinia — fetchStaff, updateStaff, updateStaffRoles, suspend, activate, resetPassword
    └── features/
        └── admin/
            └── staff/
                ├── components/
                │   ├── StaffStatusBadge.vue    # "ใช้งาน"(green) / "ระงับ"(red)
                │   ├── StaffRoleAssigner.vue   # Multi-role checkbox picker + selected badge summary
                │   └── StaffForm.vue           # VeeValidate — mode="create"|"edit"
                ├── composables/
                │   └── useStaff.ts             # UI logic: filter, toast, suspend dialog, nav
                └── pages/
                    ├── StaffListPage.vue       # /admin/staff — table + multi-filter
                    ├── StaffCreatePage.vue     # /admin/staff/new — StaffForm + StaffRoleAssigner → Edge Fn
                    └── StaffEditPage.vue       # /admin/staff/:id/edit — edit + Danger Zone
```

### 17.2 StaffForm: mode="create" vs mode="edit"

```html
<!-- Create mode: แสดง email + password fields -->
<StaffForm mode="create" @submit="onFormSubmit" />

<!-- Edit mode: ซ่อน email + password -->
<StaffForm mode="edit" :initial-values="staffData" @submit="onFormSubmit" />
```

Yup schema ต่างกัน:
- `createSchema` = ครบทุก field รวม email (async unique check) + password (min 8)
- `editSchema` = createSchema.omit(['email', 'password'])

### 17.3 Suspend Staff: การยกเลิก Session ทันที

```
Client → Edge Function staff-suspend
  → auth.admin.updateUserById(staffId, { ban_duration: '876600h' })
    → Supabase Auth revokes ALL active sessions immediately
  → profiles: is_active = false, deactivated_at = now(), deactivated_by = caller_id
```

**ทำไมต้องผ่าน Edge Function:**  
`auth.admin` API ต้องการ `service_role` key ซึ่ง client-side access ไม่ได้

**Unban (activate):**  
`auth.admin.updateUserById(staffId, { ban_duration: 'none' })`

### 17.4 staffStore: fetchStaff Query (nested join)

```typescript
supabase.from('profiles')
  .select(`
    ...,
    user_roles(
      assigned_at,
      roles(id, name, color)   ← join ผ่าน user_roles → roles
    )
  `)
  .eq('is_staff', true)

// map result:
roles: (s.user_roles ?? []).map((ur: any) => ({
  role_id:    ur.roles?.id,
  role_name:  ur.roles?.name,
  role_color: ur.roles?.color,
  assigned_at: ur.assigned_at,
})).filter((r) => r.role_id)  // ← กรอง rows ที่ join ไม่ได้
```

Supabase nested join: `table(join_table(target_table(fields)))`

### 17.5 updateStaffRoles: Delete-then-Insert Pattern

```typescript
// DELETE ทั้งหมดก่อน
await supabase.from('user_roles').delete().eq('user_id', staffId)

// INSERT ใหม่ทั้งหมด (sync)
await supabase.from('user_roles').insert(
  roleIds.map(roleId => ({ user_id: staffId, role_id: roleId, assigned_by: callerId }))
)
```

Pattern เดียวกับ updateRole ใน roleStore — ง่ายและ atomic เพียงพอสำหรับ admin operation

### 17.6 StaffRoleAssigner: Multi-select UI Pattern

```html
<!-- Selected badges summary ด้านบน (removable) -->
<span v-for="role in selectedRoles" @click="toggle(role.id)">{{ role.name }} ✕</span>

<!-- Checkbox grid ด้านล่าง -->
<label v-for="role in activeRoles">
  <input type="checkbox" :checked="isSelected(role.id)" @change="toggle(role.id)" />
  <RoleBadge :name="role.name" :color="role.color" />
</label>
```

ใช้ `new Set(props.modelValue)` เหมือน PermissionMatrix — emit array ไม่ emit Set

### 17.7 Routes ที่ต้อง Register สำหรับ Phase C

```typescript
{
  path: '/admin/staff',
  name: 'admin-staff',
  component: () => import('@/features/admin/staff/pages/StaffListPage.vue'),
  meta: { requiresPermission: 'admin.manage_staff' }
},
{
  path: '/admin/staff/new',
  name: 'admin-staff-create',
  component: () => import('@/features/admin/staff/pages/StaffCreatePage.vue'),
  meta: { requiresPermission: 'admin.manage_staff' }
},
{
  path: '/admin/staff/:id/edit',
  name: 'admin-staff-edit',
  component: () => import('@/features/admin/staff/pages/StaffEditPage.vue'),
  meta: { requiresPermission: 'admin.manage_staff' }
},
```

### 17.8 Edge Functions ที่ต้อง Deploy

```bash
# สำหรับ Phase A (สร้าง staff)
supabase functions deploy staff-create

# สำหรับ Phase C (suspend/activate + reset password)
supabase functions deploy staff-suspend
supabase functions deploy staff-reset-password
```

Environment variables ที่ Edge Functions ต้องการ:
- `SUPABASE_URL` (อัตโนมัติ)
- `SUPABASE_ANON_KEY` (อัตโนมัติ)
- `SUPABASE_SERVICE_ROLE_KEY` (อัตโนมัติ)
- `SITE_URL` (ต้อง set เอง — ใช้ใน reset password redirect)
- `ENVIRONMENT` (ต้อง set เอง — 'development' = return dev_link ใน response)

### 17.9 StaffCreatePage: ทำไมไม่ใช้ staffStore.createStaff()

การสร้าง Staff ต้องเรียก Edge Function `staff-create` โดยตรงจาก page เพราะ:
1. ใช้ `service_role` key → ต้องผ่าน Edge Function ไม่ใช่ client SDK
2. Logic หลายขั้นตอน (create auth user → update profile → insert roles) อยู่ใน Edge Function แล้ว
3. `staffStore` ไม่มี `createStaff()` — ใช้แค่ fetch + update (หลังสร้างแล้ว)

### 17.10 สิ่งที่ Phase C ยังไม่ได้ทำ

| Item | หมายเหตุ |
|------|---------|
| Register routes | เพิ่มใน router/index.ts ของ project จริง |
| Pagination ใน StaffListPage | ตอนนี้ load ทั้งหมด — ถ้า staff เยอะต้องทำ pagination |
| Avatar upload | UI ยังไม่มี — ใช้ Supabase Storage เมื่อ implement |
| Supervisor selector | profiles.supervisor_id ยังไม่ใช้ใน UI |
| Staff profile incomplete warning | is_profile_complete = false ยังไม่ handle ใน UI |


---

## 18. Phase D Development Knowledge (Customer, Audit Log, Settings)

### 18.1 File Structure ที่สร้างใน Phase D

```
phase-d/
├── edge-functions/
│   └── customer-suspend/
│       └── index.ts             # Suspend/Activate customer (same pattern as staff-suspend)
└── vue/
    ├── stores/
    │   ├── customerStore.ts     # fetchCustomers, fetchCustomerDetail, suspend, activate
    │   ├── auditStore.ts        # fetchLogs (paginated + filtered), loadMore
    │   └── settingsStore.ts     # fetchSettings (cached), updateSettings (JSONB)
    └── features/
        └── admin/
            ├── customers/
            │   ├── components/
            │   │   └── CustomerSuspendModal.vue   # Modal ยืนยัน suspend
            │   ├── composables/
            │   │   └── useCustomers.ts
            │   └── pages/
            │       ├── CustomerListPage.vue       # /admin/customers — table + stats
            │       └── CustomerDetailPage.vue     # /admin/customers/:id — tabs: info + bookings
            ├── audit/
            │   ├── components/
            │   │   └── AuditDiffViewer.vue        # INSERT/UPDATE/DELETE diff viewer
            │   ├── composables/
            │   │   └── useAuditLog.ts
            │   └── pages/
            │       └── AuditLogPage.vue           # /admin/audit — expandable rows + filters
            └── settings/
                ├── composables/
                │   └── useSettings.ts
                └── pages/
                    └── SystemSettingsPage.vue     # /admin/settings — 4 tabs
```

### 18.2 settingsStore: JSONB Value Handling

system_settings เก็บ `value JSONB` — Supabase JS client auto-parse JSON:
```typescript
// ดึงมาโดยตรง (ไม่ต้อง JSON.parse)
const map: Record<string, any> = {}
for (const row of data) {
  map[row.key] = row.value   // ← already parsed: number, boolean, string, array
}

// บันทึก (ไม่ต้อง JSON.stringify)
await supabase.from('system_settings')
  .update({ value: 7 })        // ← ส่ง native JS value
  .eq('key', 'vat_percent')
```

### 18.3 SystemSettingsPage: Local Reactive State Pattern

Settings page ใช้ `reactive()` แยกต่างหากสำหรับแต่ละ tab:
```typescript
const company = reactive({ company_name: '', ... })
const finance = reactive({ vat_percent: 7, ... })

// Sync เมื่อ store โหลดเสร็จ
watch(settings, (s) => {
  Object.assign(company, { company_name: s.company_name ?? '', ... })
}, { immediate: true })

// Save เฉพาะ section
async function saveCompany() {
  await saveSection({ ...company })  // spread reactive → plain object
}
```

**ทำไมไม่ bind v-model กับ store โดยตรง:**  
ป้องกัน user กด save ค้างแล้ว reactive state พัง — edit locally → save เมื่อกด button

### 18.4 auditStore: Pagination Pattern

```typescript
const PAGE_SIZE = 50

// ครั้งแรก: resetPage = true → clear logs.value
await fetchLogs(filters, true)

// Load more: resetPage = false → push(...mapped) ต่อท้าย
page.value++
await fetchLogs(filters, false)

// hasMore = logs.value.length < totalCount
```

ใช้ Supabase `.range(from, to)` + `{ count: 'exact' }` เพื่อรู้ total count

### 18.5 AuditDiffViewer: INSERT/UPDATE/DELETE Display Logic

```
INSERT:  แสดง new_data ทั้งหมด (สีเขียว +)
DELETE:  แสดง old_data ทั้งหมด (สีแดง −)
UPDATE:  แสดงเฉพาะ field ที่ changed (old ขีดทับแดง + new เขียว)
         skip timestamp keys (updated_at, created_at) เพื่อ reduce noise
```

ทุก key ถูก JSON.stringify ก่อน compare เพื่อ deep equality

### 18.6 CustomerListPage: สถิติ Booking count (2-query approach)

```typescript
// query 1: profiles
const { data } = await supabase.from('profiles').select('id, ...')

// query 2: booking stats grouped
const ids = data.map(c => c.id)
const { data: bookingStats } = await supabase
  .from('bookings').select('user_id, created_at').in('user_id', ids)

// merge ใน JS (ไม่ใช้ GROUP BY เพราะ Supabase PostgREST ไม่รองรับ aggregate โดยตรง)
const statsMap: Record<string, { count: number; last: string | null }> = {}
```

**Alternative:** ใช้ Supabase RPC function ที่ return booking stats ถ้า performance เป็นปัญหา

### 18.7 CustomerDetailPage: fetchCustomerDetail แยกจาก fetchCustomers

- `fetchCustomers()` → list view (ไม่ include bookings ประหยัด bandwidth)
- `fetchCustomerDetail(id)` → detail view (include full booking history)
- `selectedCustomer` เก็บ customer detail ที่กำลังดู (แยกจาก `customers[]`)

### 18.8 Routes ที่ต้อง Register สำหรับ Phase D

```typescript
{ path: '/admin/customers',    name: 'admin-customers',        meta: { requiresPermission: 'admin.manage_customers' } },
{ path: '/admin/customers/:id',name: 'admin-customer-detail',  meta: { requiresPermission: 'admin.manage_customers' } },
{ path: '/admin/audit',        name: 'admin-audit',            meta: { requiresPermission: 'admin.view_audit_log' } },
{ path: '/admin/settings',     name: 'admin-settings',         meta: { requiresPermission: 'admin.system_settings' } },
```

### 18.9 Edge Functions ที่ต้อง Deploy (Phase D)

```bash
supabase functions deploy customer-suspend
```

Pattern เหมือนกับ `staff-suspend` แต่ตรวจ `admin.manage_customers` permission แทน

### 18.10 Admin Module: DoD ที่เสร็จสมบูรณ์ทั้งหมด

| Phase | Deliverable | Status |
|-------|-------------|--------|
| A | Migrations (000-009) + RBAC Functions + RLS + Auth Stores + Edge Fn | ✅ |
| B | Role Management UI (RoleBadge, RoleCard, PermissionMatrix, roleStore, useRoles, Pages) | ✅ |
| C | Staff Management UI (StaffForm, StaffRoleAssigner, staffStore, useStaff, Pages, Edge Fns) | ✅ |
| D | Customer UI + Audit Log + Settings (Stores, Pages, Edge Fn) | ✅ |

**Admin Module เสร็จสมบูรณ์** — ถัดไปคือ Module อื่น (Sales, CMS, Finance, Guide, Equipment, CS)

---

## Section 19 — Sales Module Development Knowledge (Phase E)

### 19.1 โครงสร้างไฟล์ Sales Module

```
sales-module/
├── vue/
│   ├── stores/
│   │   ├── bookingStore.ts      ← Pinia store: bookings + tours + packages
│   │   └── paymentStore.ts      ← Pinia store: payments + slip + QR + realtime
│   └── features/sales/
│       ├── components/
│       │   ├── BookingStatusBadge.vue   ← badge 5 สถานะ
│       │   ├── BookingCard.vue          ← card รายการจอง
│       │   ├── PackagePicker.vue        ← เลือก Tour → Package (2-step)
│       │   └── TravelerForm.vue         ← ฟอร์ม 1 คน (v-model pattern)
│       ├── composables/
│       │   ├── useBookings.ts           ← BookingList UI logic
│       │   ├── useWalkInBooking.ts      ← Walk-in 4-step flow
│       │   └── usePayment.ts            ← Payment UI + realtime
│       └── pages/
│           ├── SalesDashboardPage.vue   ← /sales (name: sales-dashboard)
│           ├── BookingListPage.vue      ← /sales/bookings (name: booking-list)
│           ├── BookingDetailPage.vue    ← /sales/bookings/:id (name: booking-detail)
│           ├── WalkInBookingPage.vue    ← /sales/bookings/walk-in (name: booking-walkin)
│           └── SlipVerificationPage.vue ← /sales/slip-verify (name: slip-verification)
└── edge-functions/
    ├── generate-qr-promptpay/index.ts
    └── verify-slip/index.ts
```

### 19.2 bookingStore ที่สำคัญ

**Types ที่ export:**
- `Tour`, `Package`, `Traveler`, `Booking`, `CreateBookingPayload`, `BookingFilters`

**Key actions:**
- `fetchBookings(filters)` — client-side search filter หลัง fetch
- `fetchBookingById(id)` — ดึง detail + travelers (ใส่ใน `selectedBooking`)
- `createBooking(payload, staffId)` — INSERT booking + travelers; `created_by = staffId` = walk-in
- `cancelBooking(id, reason)` — ใส่ `.not('status', 'eq', 'completed')` guard
- `fetchTours()` — cached (ตรวจ `tours.value.length > 0` ก่อน)
- `fetchPackagesByTour(tourId)` — เฉพาะ open + departure_date >= today
- `findCustomerByEmail(email)` — ค้นหาลูกค้าเดิมก่อนสร้างใหม่

**Walk-in booking:** `created_by = staffId` → `is_walkin` computed จาก `created_by IS NOT NULL`

### 19.3 paymentStore ที่สำคัญ

**Types:** `Payment`, `BankAccount`, `QRResult`, `SlipVerifyResult`, `PaymentStatus`, `PaymentMethod`

**Key actions:**
- `generateQR(paymentId)` — calls Edge Fn `generate-qr-promptpay`; อัปเดต local state ด้วย
- `uploadSlip(paymentId, file, bookingRef)` — Storage path: `slips/{bookingRef}/{paymentId}.{ext}` → UPDATE status='verifying'
- `verifySlip(paymentId)` — calls Edge Fn `verify-slip`; Edge Fn อัปเดต DB เอง
- `approvePayment(paymentId, notes)` — UPDATE payment + UPDATE booking status='confirmed'
- `rejectPayment(paymentId, reason)` — UPDATE payment status='rejected'
- `subscribeToPayments(bookingId, cb)` / `unsubscribeFromPayments()` — Supabase Realtime

### 19.4 Walk-in Booking Flow (4 Steps)

```
Step 1: PackagePicker
  - เลือก Tour (select dropdown จาก fetchTours())
  - onTourChange() → fetchPackagesByTour() → แสดง package cards (radio)
  - step1Valid = tourId && packageId

Step 2: Customer Info
  - กรอก email → lookupCustomer() → ค้นหาใน profiles
  - ถ้าเจอ: auto-fill ชื่อ, บอก "พบในระบบ"
  - ถ้าไม่เจอ: กรอกชื่อใหม่ → createBooking จะ upsert customer
  - step2Valid = email && nameTh

Step 3: TravelerForm[] (dynamic add/remove)
  - addTraveler('adult'|'child'|'infant')
  - priceBreakdown computed จาก selectedPackage.price_* × count per type
  - step3Valid = travelers >= 1 + required fields filled

Step 4: Confirm Summary
  - แสดงสรุป tour, customer, travelers, price breakdown
  - submit() → bookingStore.createBooking(payload, staffId)
  - navigate to booking-detail หลัง success
```

### 19.5 TravelerForm Pattern

```vue
<!-- ใช้ patch() แทน v-model โดยตรง เพราะ prop เป็น object -->
function patch(field, value) {
  emit('update:modelValue', { ...props.modelValue, [field]: value })
}

<!-- Auto-uppercase name EN -->
@input="patch('first_name_en', $event.target.value.toUpperCase())"
```

### 19.6 Payment Status Flow

```
pending
  └─ generateQR() → QR แสดง → ลูกค้าโอน
  └─ uploadSlip() → status = 'verifying'
       └─ verifySlip() Edge Fn
            ├─ confidence >= 0.85 + matched → 'auto_approved' + booking='confirmed'
            ├─ confidence 0.50-0.84          → 'pending_review' (รอ staff)
            └─ confidence < 0.50            → 'auto_rejected'
  └─ staff approvePayment() → 'success' + booking='confirmed'
  └─ staff rejectPayment()  → 'rejected'
```

**Thresholds:** `AUTO_APPROVE_THRESHOLD = 0.85`, `PENDING_REVIEW_THRESHOLD = 0.50`

### 19.7 Edge Functions

**generate-qr-promptpay:**
- ตรวจ `sales.create` permission
- ถ้ามี `SLIP2GO_API_KEY` → เรียก Slip2Go API
- ถ้าไม่มี → build EMV QR payload เอง (พร้อม CRC16 checksum) + ใช้ promptpay.io
- persist `qr_payload` + `qr_expires_at` ลงตาราง payments
- expiry = 2 ชั่วโมง

**verify-slip:**
- ตรวจ `sales.update` permission
- เรียก Slip2Go verify API ด้วย `slip_url` + `expected_amount` + `qr_data`
- Dev mode: ถ้าไม่มี `SLIP2GO_API_KEY` → return mock response (confidence=0.95)
- `applyVerificationResult()` → UPDATE payment + UPDATE booking (ถ้า auto_approved)

### 19.8 usePayment Composable Lifecycle

```ts
// init ใน onMounted ของ BookingDetailPage
await paymentStore.fetchPayments(bookingId)
await paymentStore.fetchBankAccounts()
paymentStore.subscribeToPayments(bookingId, onUpdate)

// cleanup ใน onUnmounted (auto via composable)
onUnmounted(() => paymentStore.unsubscribeFromPayments())
```

### 19.9 Sales Module Routes

```ts
{ path: '/sales',                  name: 'sales-dashboard',    meta: { requiresPermission: 'sales.read' } },
{ path: '/sales/bookings',         name: 'booking-list',       meta: { requiresPermission: 'sales.read' } },
{ path: '/sales/bookings/walk-in', name: 'booking-walkin',     meta: { requiresPermission: 'sales.create' } },
{ path: '/sales/bookings/:id',     name: 'booking-detail',     meta: { requiresPermission: 'sales.read' } },
{ path: '/sales/slip-verify',      name: 'slip-verification',  meta: { requiresPermission: 'sales.update' } },
```

### 19.10 Sales Module: DoD

| Phase | Deliverable | Status |
|-------|-------------|--------|
| E-1 | bookingStore + paymentStore (Pinia stores) | ✅ |
| E-2 | Core components: BookingStatusBadge, BookingCard, PackagePicker, TravelerForm | ✅ |
| E-3 | Composables: useBookings, useWalkInBooking, usePayment | ✅ |
| E-4 | Pages: SalesDashboard, BookingList, BookingDetail, WalkInBooking, SlipVerification | ✅ |
| E-5 | Edge Functions: generate-qr-promptpay, verify-slip | ✅ |

**Sales Module เสร็จสมบูรณ์** — ถัดไปคือ CMS Module

