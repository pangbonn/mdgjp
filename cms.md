# CMS Module — Tour Booking System

> **วัตถุประสงค์ของเอกสารนี้:** กำหนด scope, โครงสร้าง, และแผนงานสำหรับ CMS Module
> ให้ Agent ยึดเอกสารนี้เป็น source of truth และ **ห้ามทำงานนอก scope ที่ระบุ**

---

## 0. In Scope / Out of Scope

### ✅ IN SCOPE (CMS จัดการโดย role: `staff_content` + `admin`)

| หมวด | รายละเอียด |
|------|-----------|
| Tour Management | CRUD ทัวร์ (ข้อมูล, รูป, gallery, เงื่อนไข) |
| Package Management | CRUD แพ็คเกจ (วัน, ราคา, ที่นั่ง, กำหนดการ, โรงแรม) |
| Equipment Catalog | CRUD หมวดหมู่อุปกรณ์ + รายการอุปกรณ์ + ผูกกับทัวร์ |
| **Van Template** | **CRUD template layout รถตู้ (กำหนดแถว, คอลัมน์, ที่นั่ง lock)** |
| **Package Van Config** | **ผูก Van Template กับ Package + กำหนดจำนวนรถ + ที่นั่ง Staff** |
| **Admin Seat Map** | **Admin/Staff จัดที่นั่งแทนลูกค้าได้ + ดูภาพรวมที่นั่งทุกคัน** |
| **Cancellation Policy** | **กำหนด Policy คืนเงินต่อ Tour (tier ตามวัน) + Default Policy** |
| Banner Management | สร้าง/จัดการแบนเนอร์หน้าหลัก + หน้าต่างๆ |
| Coupon / Promo | สร้าง/จัดการโค้ดส่วนลด + Flash Sale |
| Blog / Article | CRUD บทความ (rich text, SEO, tag, category) |
| FAQ Management | CRUD คำถาม-ตอบ แบ่งหมวดหมู่ |
| Review Management | ดูรีวิว + ตอบกลับ + ซ่อน/แสดง |
| Media Library | จัดการไฟล์รูปภาพใน Supabase Storage |

### ❌ OUT OF SCOPE (อยู่ใน module อื่น — ห้าม agent ข้ามไปทำ)

| หมวด | อยู่ใน Module |
|------|-------------|
| Booking CRUD / Walk-in | Sales Module |
| Slip Verification / Payment | Finance Module |
| Trip Management / Check-in | Guide Module |
| Equipment Rental / Inspection | Equipment Module |
| Live Chat / Ticket | CS Module |
| Refund / Expense | Finance Module |
| **Customer Seat Selection (UI)** | **Customer Web / Customer App** |
| Staff Scheduling | Admin Module |
| User/Staff Management | Admin Module (ดู admin.md) |
| Role Management (Dynamic RBAC) | Admin Module (ดู admin.md) |
| Audit Log | Admin Module (ดู admin.md) |
| System Settings | Admin Module (ดู admin.md) |
| Financial Reports | Finance Module |

> **หมายเหตุ Van:** CMS จัดการ **Configuration** (Template + ผูกกับ Package + Admin จัดที่นั่ง)
> Customer-facing seat selection UI อยู่ใน Customer Web/App — ไม่อยู่ใน CMS

---

## 1. Tech Stack (ที่ CMS ใช้)

```
Platform:     Staff Web (Vue 3 + Composition API + <script setup>)
Build:        Vite
CSS:          TailwindCSS + DaisyUI
State:        Pinia
Router:       Vue Router 4 (Route Guard: staff_content / admin only)
Form:         VeeValidate + Yup
Rich Text:    Tiptap v2 (Tour descriptions, Blog)
Image Upload: Supabase Storage (via @supabase/supabase-js)
Backend:      Supabase (PostgreSQL + RLS + Storage)
i18n:         Vue I18n (ภาษาไทย เป็นหลัก + ฟิลด์ภาษาอังกฤษ)
```

---

## 2. Database Schema (CMS Tables)

> ตารางที่มีอยู่แล้ว (จาก backend.md) ใช้ได้เลย
> ตารางใหม่ที่ต้องสร้างเพิ่ม ทำ migration แยก

### 2.1 ตารางที่มีอยู่แล้ว + Fields ที่ต้องเพิ่ม (Migration)

```sql
-- ใช้ตามที่กำหนดใน backend.md แต่ต้องเพิ่ม fields ด้านล่าง

tours               -- ข้อมูลทัวร์หลัก (ไม่มีการเปลี่ยนแปลง)
equipment_categories -- หมวดหมู่อุปกรณ์ (ไม่มีการเปลี่ยนแปลง)
equipments          -- รายการอุปกรณ์ (ไม่มีการเปลี่ยนแปลง)
tour_equipments     -- ความสัมพันธ์ทัวร์-อุปกรณ์ (ไม่มีการเปลี่ยนแปลง)

-- packages: เพิ่ม fields สำหรับ Pickup + Payment settings
ALTER TABLE packages ADD COLUMN
  -- Pickup Point
  price_adult             NUMERIC,        -- base price (ราคาหน้างาน — ถูกสุด)
  walk_in_fee             NUMERIC DEFAULT 0,  -- ค่า fee เพิ่มถ้าจองหน้างาน
  allow_walk_in           BOOLEAN DEFAULT true,

  -- Payment / Installment
  min_deposit_amount      NUMERIC NOT NULL DEFAULT 0,
                          -- มัดจำขั้นต่ำ (ต้องจ่ายครั้งแรกอย่างน้อยเท่านี้)
                          -- หลังจากนั้น จ่ายเท่าไรก็ได้ ไม่จำกัดครั้ง
  full_payment_days_before INT NOT NULL DEFAULT 14,
                          -- ต้องจ่ายครบก่อนวันเดินทางกี่วัน
  allow_installment       BOOLEAN DEFAULT true;
                          -- false = ต้องจ่ายครั้งเดียวครบ

-- bookings: เพิ่ม fields ติดตามการชำระ + Pickup
ALTER TABLE bookings ADD COLUMN
  -- Pickup
  pickup_point_id         UUID REFERENCES package_pickup_points(id),
  is_walk_in              BOOLEAN DEFAULT false,
  pickup_price_snapshot   NUMERIC,        -- snapshot delta ณ เวลาจอง

  -- Payment tracking
  paid_amount             NUMERIC DEFAULT 0,
                          -- ยอดที่ Finance approve แล้วทั้งหมด (sum of approved payments)
  payment_deadline        DATE,
                          -- วันที่ต้องจ่ายครบ = departure_date - full_payment_days_before
                          -- set อัตโนมัติตอนสร้าง booking
  payment_overdue_alerted BOOLEAN DEFAULT false;
                          -- flag ว่าแจ้ง Staff แล้วหรือยัง (ป้องกัน alert ซ้ำ)

-- computed (ใช้ใน query):
-- remaining_amount = total_price - paid_amount
-- is_deposit_paid  = paid_amount >= package.min_deposit_amount
```

### 2.2 ตารางใหม่ที่ต้องสร้าง (CMS-specific)

```sql
-- ============================================
-- PICKUP POINTS (จุดขึ้นรถ)
-- ============================================
package_pickup_points
  id                  UUID PK DEFAULT gen_random_uuid()
  package_id          UUID FK → packages.id NOT NULL
  name                TEXT NOT NULL       -- "เชียงใหม่", "กรุงเทพฯ", "ชลบุรี"
  address             TEXT                -- ที่อยู่/จุดนัดพบ
  map_url             TEXT                -- Google Maps link
  pickup_time         TIME                -- เวลารับ เช่น 05:00, 07:30
  price_delta_adult   NUMERIC DEFAULT 0   -- บวกเพิ่มจาก packages.price_adult
  price_delta_child   NUMERIC DEFAULT 0
  price_delta_infant  NUMERIC DEFAULT 0
  sort_order          INT DEFAULT 0       -- ลำดับ route (รับจุดที่ 1 → 2 → ...)
  is_active           BOOLEAN DEFAULT true
  notes               TEXT                -- เช่น "ลงจากรถ BTS ทางออก 3"
  created_at          TIMESTAMPTZ DEFAULT now()

-- ราคาสุดท้ายต่อจุด:
--   pickup_point → price_adult + price_delta_adult
--   walk-in      → price_adult + walk_in_fee
-- ตัวอย่าง: base=2,500 | เชียงใหม่ delta=0 | กทม delta=1,000 | ชลบุรี delta=1,500
-- walk_in: 2,500 + 100 = 2,600

-- ============================================
-- PAYMENTS (ทยอยจ่าย — หลาย records ต่อ 1 booking)
-- ============================================
payments
  id                UUID PK DEFAULT gen_random_uuid()
  booking_id        UUID FK → bookings.id NOT NULL
  amount            NUMERIC NOT NULL          -- ยอดที่โอนครั้งนี้ (บาท)
  payment_method    TEXT NOT NULL             -- 'promptpay' | 'bank_transfer'
  bank_name         TEXT                      -- ธนาคารที่โอน เช่น "กสิกรไทย"
  transfer_ref      TEXT                      -- เลขอ้างอิงบนสลิป (Slip2Go ดึงให้)
  transfer_date     TIMESTAMPTZ               -- วัน-เวลาที่โอน (จากสลิป)
  slip_url          TEXT NOT NULL             -- Supabase Storage path
  status            TEXT NOT NULL DEFAULT 'pending_review'
                    -- 'pending_review' | 'approved' | 'rejected'
  slip2go_result    JSONB                     -- ผลตรวจอัตโนมัติ (Slip2Go response)
  reviewed_by       UUID FK → profiles.id     -- Finance staff ที่ตรวจ
  reviewed_at       TIMESTAMPTZ
  rejection_reason  TEXT                      -- เหตุผลถ้า reject (แจ้งลูกค้า)
  note              TEXT                      -- หมายเหตุ internal ของ staff
  created_at        TIMESTAMPTZ DEFAULT now()

-- Trigger หลัง INSERT/UPDATE payments:
--   ถ้า status = 'approved' → bookings.paid_amount += payments.amount
--   ถ้า paid_amount >= min_deposit_amount AND booking.status = 'pending'
--       → booking.status = 'partially_paid'
--   ถ้า paid_amount >= total_price
--       → booking.status = 'fully_paid'
--   ถ้า status เปลี่ยนจาก 'approved' → 'rejected'
--       → bookings.paid_amount -= payments.amount (rollback)

-- ============================================
-- BANNERS
-- ============================================
banners
  id            UUID PK DEFAULT gen_random_uuid()
  title         TEXT NOT NULL
  image_url     TEXT NOT NULL
  link_url      TEXT                        -- URL ปลายทางเมื่อกดแบนเนอร์ (nullable)
  link_type     TEXT                        -- 'tour' | 'package' | 'external' | 'none'
  link_ref_id   UUID                        -- tour_id หรือ package_id (nullable)
  position      TEXT NOT NULL               -- 'home_hero' | 'home_mid' | 'tour_list' | 'popup'
  sort_order    INT DEFAULT 0
  is_active     BOOLEAN DEFAULT true
  start_date    TIMESTAMPTZ                 -- แสดงตั้งแต่วันที่ (nullable = ทันที)
  end_date      TIMESTAMPTZ                 -- หมดอายุวันที่ (nullable = ไม่หมด)
  created_by    UUID FK → profiles.id
  created_at    TIMESTAMPTZ DEFAULT now()
  updated_at    TIMESTAMPTZ DEFAULT now()

-- ============================================
-- COUPONS / PROMO CODES
-- ============================================
coupons
  id              UUID PK DEFAULT gen_random_uuid()
  code            TEXT UNIQUE NOT NULL      -- รหัสโค้ด เช่น SUMMER20
  name            TEXT NOT NULL             -- ชื่อโปรโมชั่น (แสดงใน Admin)
  description     TEXT                      -- รายละเอียด (แสดงให้ลูกค้า)
  discount_type   TEXT NOT NULL             -- 'fixed' | 'percent'
  discount_value  NUMERIC NOT NULL          -- จำนวนเงิน หรือ % ส่วนลด
  max_discount    NUMERIC                   -- ส่วนลดสูงสุด (สำหรับ percent, nullable)
  min_order       NUMERIC DEFAULT 0         -- ยอดขั้นต่ำ
  usage_limit     INT                       -- จำนวนครั้งที่ใช้ได้ทั้งหมด (nullable = ไม่จำกัด)
  usage_per_user  INT DEFAULT 1             -- ต่อ user ใช้ได้กี่ครั้ง
  used_count      INT DEFAULT 0
  applicable_to   TEXT DEFAULT 'all'        -- 'all' | 'tour_ids' | 'package_ids'
  applicable_ids  UUID[]                    -- array of tour/package IDs (nullable)
  is_active       BOOLEAN DEFAULT true
  start_date      TIMESTAMPTZ NOT NULL
  end_date        TIMESTAMPTZ NOT NULL
  created_by      UUID FK → profiles.id
  created_at      TIMESTAMPTZ DEFAULT now()
  updated_at      TIMESTAMPTZ DEFAULT now()

-- ============================================
-- BLOG / ARTICLES
-- ============================================
blog_categories
  id          UUID PK DEFAULT gen_random_uuid()
  name_th     TEXT NOT NULL
  name_en     TEXT
  slug        TEXT UNIQUE NOT NULL
  sort_order  INT DEFAULT 0
  is_active   BOOLEAN DEFAULT true
  created_at  TIMESTAMPTZ DEFAULT now()

blog_posts
  id              UUID PK DEFAULT gen_random_uuid()
  category_id     UUID FK → blog_categories.id
  title_th        TEXT NOT NULL
  title_en        TEXT
  slug            TEXT UNIQUE NOT NULL      -- /blog/[slug]
  excerpt_th      TEXT                      -- ย่อหน้าแนะนำ
  excerpt_en      TEXT
  content_th      JSONB NOT NULL            -- Tiptap JSON content
  content_en      JSONB                     -- nullable ถ้าไม่มี EN version
  cover_image_url TEXT
  tags            TEXT[]                    -- array of tags
  seo_title_th    TEXT
  seo_desc_th     TEXT
  seo_title_en    TEXT
  seo_desc_en     TEXT
  status          TEXT DEFAULT 'draft'      -- 'draft' | 'published' | 'archived'
  published_at    TIMESTAMPTZ               -- nullable (set เมื่อ publish)
  author_id       UUID FK → profiles.id
  created_at      TIMESTAMPTZ DEFAULT now()
  updated_at      TIMESTAMPTZ DEFAULT now()

-- ============================================
-- FAQ
-- ============================================
faq_categories
  id          UUID PK DEFAULT gen_random_uuid()
  name_th     TEXT NOT NULL
  name_en     TEXT
  sort_order  INT DEFAULT 0
  is_active   BOOLEAN DEFAULT true
  created_at  TIMESTAMPTZ DEFAULT now()

faqs
  id              UUID PK DEFAULT gen_random_uuid()
  category_id     UUID FK → faq_categories.id
  question_th     TEXT NOT NULL
  question_en     TEXT
  answer_th       TEXT NOT NULL
  answer_en       TEXT
  sort_order      INT DEFAULT 0
  is_active       BOOLEAN DEFAULT true
  created_by      UUID FK → profiles.id
  created_at      TIMESTAMPTZ DEFAULT now()
  updated_at      TIMESTAMPTZ DEFAULT now()

-- ============================================
-- VAN MANAGEMENT
-- ============================================

-- Template layout รถตู้ (CMS สร้าง + จัดการ)
van_templates
  id              UUID PK DEFAULT gen_random_uuid()
  name            TEXT NOT NULL               -- เช่น "Toyota Commuter 12 ที่นั่ง"
  description     TEXT
  total_rows      INT NOT NULL                -- จำนวนแถว (ไม่รวมแถวคนขับ)
  seats_per_row   INT NOT NULL                -- ที่นั่งต่อแถว (ปกติ 3)
  has_back_bench  BOOLEAN DEFAULT false       -- มีเบาะยาวหลังสุดไหม
  back_bench_seats INT DEFAULT 0             -- จำนวนที่นั่งเบาะยาว (ถ้ามี)
  layout_config   JSONB NOT NULL             -- รายละเอียด layout ทุก seat (ดูด้านล่าง)
  image_url       TEXT                        -- รูปรถตู้ (optional)
  is_active       BOOLEAN DEFAULT true
  created_by      UUID FK → profiles.id
  created_at      TIMESTAMPTZ DEFAULT now()
  updated_at      TIMESTAMPTZ DEFAULT now()

-- layout_config JSONB format:
-- {
--   "driver": { "row": 0, "col": 0, "label": "คนขับ", "type": "locked" },
--   "seats": [
--     { "seat_id": "1-A", "row": 1, "col": 0, "label": "1A", "type": "passenger" },
--     { "seat_id": "1-B", "row": 1, "col": 1, "label": "1B", "type": "passenger" },
--     { "seat_id": "GUIDE", "row": 0, "col": 2, "label": "ไกด์", "type": "locked" }
--   ]
-- }
-- type: "passenger" | "locked" | "staff" | "empty" (ช่องว่าง)

-- ผูกรถตู้กับ Package (1 Package มีได้หลาย Van)
trip_vans
  id                UUID PK DEFAULT gen_random_uuid()
  package_id        UUID FK → packages.id NOT NULL
  van_template_id   UUID FK → van_templates.id NOT NULL
  van_number        INT NOT NULL DEFAULT 1    -- คันที่ 1, 2, 3...
  van_label         TEXT                      -- ชื่อ/ทะเบียน เช่น "คัน A", "กก-1234"
  guide_id          UUID FK → profiles.id     -- ไกด์ประจำรถคันนี้ (nullable)
  driver_name       TEXT                      -- ชื่อคนขับ (optional)
  locked_seats      TEXT[]                    -- seat_ids ที่ lock เพิ่มเติม (staff extra)
  max_passengers    INT NOT NULL              -- จำนวนที่นั่งผู้โดยสารจริง (total - locked)
  created_at        TIMESTAMPTZ DEFAULT now()
  updated_at        TIMESTAMPTZ DEFAULT now()

-- การจัดที่นั่งลูกค้า
seat_assignments
  id              UUID PK DEFAULT gen_random_uuid()
  trip_van_id     UUID FK → trip_vans.id NOT NULL
  booking_id      UUID FK → bookings.id NOT NULL
  traveler_id     UUID FK → travelers.id NOT NULL
  seat_id         TEXT NOT NULL               -- "1-A", "2-B" ฯลฯ (ตรงกับ layout_config)
  assigned_by     TEXT NOT NULL DEFAULT 'customer'  -- 'customer' | 'admin' | 'auto'
  assigned_at     TIMESTAMPTZ DEFAULT now()
  UNIQUE(trip_van_id, seat_id)               -- 1 ที่นั่ง = 1 คน เท่านั้น

-- ============================================
-- CANCELLATION POLICY
-- ============================================

-- Policy หลักต่อ Tour (ถ้าไม่กำหนด → ใช้ Default)
cancellation_policies
  id              UUID PK DEFAULT gen_random_uuid()
  tour_id         UUID FK → tours.id UNIQUE   -- NULL = Default Policy ของระบบ
  name            TEXT NOT NULL               -- เช่น "Policy มาตรฐาน", "ทัวร์ต่างประเทศ"
  description     TEXT                        -- หมายเหตุแสดงให้ลูกค้า
  is_default      BOOLEAN DEFAULT false        -- true = ใช้เมื่อ tour ไม่ได้กำหนด policy เอง
  is_active       BOOLEAN DEFAULT true
  created_by      UUID FK → profiles.id
  created_at      TIMESTAMPTZ DEFAULT now()
  updated_at      TIMESTAMPTZ DEFAULT now()

-- Tier ของ Policy (% คืนเงินตามจำนวนวันก่อนเดินทาง)
cancellation_policy_tiers
  id              UUID PK DEFAULT gen_random_uuid()
  policy_id       UUID FK → cancellation_policies.id NOT NULL
  days_before_min INT NOT NULL                -- ยกเลิกตั้งแต่กี่วันก่อน (inclusive)
  days_before_max INT                         -- ถึงกี่วันก่อน (NULL = ไม่มีขีดบน = จ่ายเกินกว่านี้)
  refund_percent  NUMERIC NOT NULL            -- % คืนเงิน (0-100)
  description     TEXT                        -- เช่น "คืน 80% ของราคาทัวร์"
  sort_order      INT DEFAULT 0

-- ตัวอย่าง Tier สำหรับ Policy มาตรฐาน:
-- days_before_min=31, days_before_max=NULL → refund 100%  (ยกเลิก > 30 วัน)
-- days_before_min=15, days_before_max=30   → refund 80%   (ยกเลิก 15-30 วัน)
-- days_before_min=7,  days_before_max=14   → refund 50%   (ยกเลิก 7-14 วัน)
-- days_before_min=1,  days_before_max=6    → refund 20%   (ยกเลิก 1-6 วัน)
-- days_before_min=0,  days_before_max=0    → refund 0%    (วันเดินทาง)

-- ============================================
-- REVIEWS (CMS ดู + ตอบกลับ เท่านั้น — สร้างโดย Booking System)
-- ============================================
reviews
  id              UUID PK DEFAULT gen_random_uuid()
  booking_id      UUID FK → bookings.id
  user_id         UUID FK → profiles.id
  tour_id         UUID FK → tours.id
  rating          INT NOT NULL              -- 1-5
  comment         TEXT
  images          TEXT[]                    -- รูปภาพจากลูกค้า (Supabase Storage)
  is_visible      BOOLEAN DEFAULT true      -- Content สามารถซ่อนรีวิวได้
  created_at      TIMESTAMPTZ DEFAULT now()

review_replies
  id          UUID PK DEFAULT gen_random_uuid()
  review_id   UUID FK → reviews.id UNIQUE  -- 1 review = 1 reply
  staff_id    UUID FK → profiles.id
  reply_text  TEXT NOT NULL
  created_at  TIMESTAMPTZ DEFAULT now()
  updated_at  TIMESTAMPTZ DEFAULT now()
```

### 2.3 Storage Buckets (Supabase Storage)

```
Bucket: tour-images      (public)   — รูปทัวร์, cover, gallery
Bucket: equipment-images (public)   — รูปอุปกรณ์
Bucket: banner-images    (public)   — รูปแบนเนอร์
Bucket: blog-images      (public)   — รูปในบทความ
```

> **Path convention:**
> - `tour-images/{tour_id}/{filename}`
> - `equipment-images/{equipment_id}/{filename}`
> - `banner-images/{banner_id}/{filename}`
> - `blog-images/{post_id}/{filename}`

### 2.4 RLS Policies (ที่ต้องตั้ง)

```
tours, packages:
  SELECT → เปิดให้ทุกคน (ลูกค้าดูได้)
  INSERT / UPDATE / DELETE → staff_content, admin เท่านั้น

equipment_categories, equipments, tour_equipments:
  SELECT → เปิดให้ทุกคน
  INSERT / UPDATE / DELETE → staff_content, staff_equipment, admin

banners, coupons:
  SELECT → เปิดให้ทุกคน (ตรวจ is_active + วันที่ใน query)
  INSERT / UPDATE / DELETE → staff_content, admin

blog_categories, blog_posts, faq_categories, faqs:
  SELECT → เปิดให้ทุกคน (ตรวจ status = 'published' ใน query)
  INSERT / UPDATE / DELETE → staff_content, admin

reviews:
  SELECT → เปิดให้ทุกคน (ตรวจ is_visible = true ใน query)
  UPDATE (is_visible) → staff_content, admin
  INSERT → user (ผ่าน booking flow เท่านั้น)

review_replies:
  SELECT → เปิดให้ทุกคน
  INSERT / UPDATE / DELETE → staff_content, staff_cs, admin

package_pickup_points:
  SELECT → เปิดให้ทุกคน (ลูกค้าต้องเลือกจุดขึ้นรถ)
  INSERT / UPDATE / DELETE → staff_content, admin

payments:
  SELECT → user (เฉพาะ booking ตัวเอง), staff_finance, admin
  INSERT → user (เฉพาะ booking ตัวเอง, ต้อง status pending/partially_paid)
  UPDATE (status, reviewed_by, reviewed_at, rejection_reason, note)
       → staff_finance, admin เท่านั้น
  DELETE → ไม่อนุญาต (ใช้ rejection แทน)

van_templates:
  SELECT → staff ทุก role (ใช้ดูตอนจัด trip)
  INSERT / UPDATE / DELETE → staff_content, admin

trip_vans:
  SELECT → staff ทุก role + user (เฉพาะ trip ที่ตัวเองจอง)
  INSERT / UPDATE / DELETE → staff_content, admin, staff_sales

seat_assignments:
  SELECT → user (เฉพาะ booking ตัวเอง), staff ทุก role
  INSERT / UPDATE → user (เฉพาะ booking ตัวเอง, ต้อง fully_paid, ก่อน deadline)
                  + admin, staff_sales (ไม่มีข้อจำกัด)
  DELETE → admin, staff_sales

cancellation_policies, cancellation_policy_tiers:
  SELECT → เปิดให้ทุกคน (ลูกค้าต้องเห็น Policy ก่อนจอง)
  INSERT / UPDATE / DELETE → admin เท่านั้น
```

---

## 3. Folder Structure (Staff Web — CMS Feature)

```
src/
├── features/
│   └── cms/                          ← ทุกอย่างใน CMS อยู่ในนี้
│       ├── tours/
│       │   ├── pages/
│       │   │   ├── TourListPage.vue
│       │   │   ├── TourCreatePage.vue
│       │   │   └── TourEditPage.vue
│       │   ├── components/
│       │   │   ├── TourForm.vue        ← form หลัก (reuse ใน Create/Edit)
│       │   │   ├── TourGallery.vue     ← upload + จัดเรียงรูป
│       │   │   └── TourStatusBadge.vue
│       │   └── composables/
│       │       └── useTours.ts
│       │
│       ├── packages/
│       │   ├── pages/
│       │   │   ├── PackageListPage.vue
│       │   │   ├── PackageCreatePage.vue
│       │   │   └── PackageEditPage.vue
│       │   ├── components/
│       │   │   ├── PackageForm.vue
│       │   │   ├── ItineraryEditor.vue ← กำหนดการรายวัน (Dynamic rows)
│       │   │   ├── InclusionEditor.vue ← สิ่งที่รวม/ไม่รวม
│       │   │   └── PackageStatusBadge.vue
│       │   └── composables/
│       │       └── usePackages.ts
│       │
│       ├── equipment/
│       │   ├── pages/
│       │   │   ├── EquipmentCategoryPage.vue
│       │   │   ├── EquipmentListPage.vue
│       │   │   ├── EquipmentCreatePage.vue
│       │   │   └── EquipmentEditPage.vue
│       │   ├── components/
│       │   │   ├── EquipmentForm.vue
│       │   │   ├── EquipmentCategoryForm.vue
│       │   │   └── TourEquipmentLinker.vue ← ผูกอุปกรณ์กับทัวร์
│       │   └── composables/
│       │       └── useEquipment.ts
│       │
│       ├── banners/
│       │   ├── pages/
│       │   │   └── BannerPage.vue      ← List + Form ในหน้าเดียว
│       │   ├── components/
│       │   │   ├── BannerCard.vue
│       │   │   ├── BannerForm.vue
│       │   │   └── BannerPreview.vue
│       │   └── composables/
│       │       └── useBanners.ts
│       │
│       ├── coupons/
│       │   ├── pages/
│       │   │   ├── CouponListPage.vue
│       │   │   └── CouponFormPage.vue
│       │   ├── components/
│       │   │   ├── CouponForm.vue
│       │   │   ├── CouponStatusBadge.vue
│       │   │   └── CouponUsageStats.vue
│       │   └── composables/
│       │       └── useCoupons.ts
│       │
│       ├── blog/
│       │   ├── pages/
│       │   │   ├── BlogListPage.vue
│       │   │   ├── BlogCreatePage.vue
│       │   │   └── BlogEditPage.vue
│       │   ├── components/
│       │   │   ├── BlogForm.vue
│       │   │   ├── TiptapEditor.vue    ← Rich text editor (Tiptap v2)
│       │   │   ├── BlogCategoryManager.vue
│       │   │   └── BlogPreview.vue
│       │   └── composables/
│       │       └── useBlog.ts
│       │
│       ├── faq/
│       │   ├── pages/
│       │   │   └── FaqPage.vue         ← List + Form (Category + FAQ items)
│       │   ├── components/
│       │   │   ├── FaqCategoryCard.vue
│       │   │   ├── FaqForm.vue
│       │   │   └── FaqSortable.vue     ← Drag & Drop เรียงลำดับ
│       │   └── composables/
│       │       └── useFaq.ts
│       │
│       ├── packages/   (เพิ่ม components)
│       │   └── components/
│       │       ├── PackageForm.vue
│       │       ├── ItineraryEditor.vue
│       │       ├── InclusionEditor.vue
│       │       ├── PickupPointEditor.vue    ← NEW: Sortable list จุดขึ้นรถ + delta price
│       │       └── PaymentSettingsForm.vue  ← NEW: min_deposit, deadline days
│       │
│       ├── vans/
│       │   ├── pages/
│       │   │   ├── VanTemplatePage.vue      ← List + Create/Edit templates
│       │   │   ├── VanTemplateEditorPage.vue ← Visual layout editor
│       │   │   ├── PackageVanConfigPage.vue ← ผูกรถกับ Package + กำหนดจำนวน
│       │   │   └── SeatMapAdminPage.vue     ← ดูภาพรวม + จัดที่นั่งให้ลูกค้า
│       │   ├── components/
│       │   │   ├── VanLayoutEditor.vue      ← Grid editor กำหนด layout
│       │   │   ├── SeatMapViewer.vue        ← แสดง seat map (reuse ใน Admin + Customer)
│       │   │   ├── SeatCell.vue             ← ที่นั่งแต่ละช่อง (สี/สถานะ)
│       │   │   ├── TripVanCard.vue          ← แสดงรถตู้แต่ละคันใน Package
│       │   │   └── PassengerSeatAssigner.vue ← Drag ลูกค้าใส่ที่นั่ง (Admin)
│       │   └── composables/
│       │       └── useVans.ts
│       │
│       ├── policies/
│       │   ├── pages/
│       │   │   └── CancellationPolicyPage.vue ← Default + Tour-specific policies
│       │   ├── components/
│       │   │   ├── PolicyCard.vue
│       │   │   ├── PolicyTierEditor.vue     ← Dynamic rows tier (วัน + %)
│       │   │   └── RefundCalculatorPreview.vue ← Preview ว่าถ้ายกเลิกวันนี้ได้คืนเท่าไหร่
│       │   └── composables/
│       │       └── usePolicies.ts
│       │
│       ├── reviews/
│       │   ├── pages/
│       │   │   └── ReviewListPage.vue
│       │   ├── components/
│       │   │   ├── ReviewCard.vue
│       │   │   ├── ReviewReplyForm.vue
│       │   │   └── StarRating.vue
│       │   └── composables/
│       │       └── useReviews.ts
│       │
│       └── media/
│           ├── pages/
│           │   └── MediaLibraryPage.vue
│           ├── components/
│           │   ├── MediaUploader.vue   ← Drag & Drop อัพโหลด
│           │   ├── MediaGrid.vue
│           │   └── MediaPicker.vue     ← Modal เลือกรูปจาก Library
│           └── composables/
│               └── useMedia.ts
│
├── router/
│   └── cms.routes.ts                   ← Route definitions สำหรับ CMS
│
└── stores/
    └── cms/
        ├── tourStore.ts
        ├── packageStore.ts
        ├── equipmentStore.ts
        ├── bannerStore.ts
        ├── couponStore.ts
        ├── blogStore.ts
        ├── faqStore.ts
        ├── reviewStore.ts
    ├── vanStore.ts
    └── policyStore.ts
```

---

## 4. Routes (Vue Router)

```typescript
// cms.routes.ts
const cmsRoutes = [
  // Tours
  { path: '/cms/tours',              name: 'cms-tour-list',      component: TourListPage },
  { path: '/cms/tours/create',       name: 'cms-tour-create',    component: TourCreatePage },
  { path: '/cms/tours/:id/edit',     name: 'cms-tour-edit',      component: TourEditPage },

  // Packages (nested ใต้ Tour)
  { path: '/cms/tours/:tourId/packages',          name: 'cms-package-list',   component: PackageListPage },
  { path: '/cms/tours/:tourId/packages/create',   name: 'cms-package-create', component: PackageCreatePage },
  { path: '/cms/tours/:tourId/packages/:id/edit', name: 'cms-package-edit',   component: PackageEditPage },

  // Equipment
  { path: '/cms/equipment',          name: 'cms-equipment-list',   component: EquipmentListPage },
  { path: '/cms/equipment/create',   name: 'cms-equipment-create', component: EquipmentCreatePage },
  { path: '/cms/equipment/:id/edit', name: 'cms-equipment-edit',   component: EquipmentEditPage },
  { path: '/cms/equipment/categories', name: 'cms-equipment-cat', component: EquipmentCategoryPage },

  // Banners
  { path: '/cms/banners',            name: 'cms-banners',        component: BannerPage },

  // Coupons
  { path: '/cms/coupons',            name: 'cms-coupon-list',    component: CouponListPage },
  { path: '/cms/coupons/create',     name: 'cms-coupon-create',  component: CouponFormPage },
  { path: '/cms/coupons/:id/edit',   name: 'cms-coupon-edit',    component: CouponFormPage },

  // Blog
  { path: '/cms/blog',               name: 'cms-blog-list',      component: BlogListPage },
  { path: '/cms/blog/create',        name: 'cms-blog-create',    component: BlogCreatePage },
  { path: '/cms/blog/:id/edit',      name: 'cms-blog-edit',      component: BlogEditPage },

  // FAQ
  { path: '/cms/faq',                name: 'cms-faq',            component: FaqPage },

  // Vans
  { path: '/cms/vans',                              name: 'cms-van-list',       component: VanTemplatePage },
  { path: '/cms/vans/create',                       name: 'cms-van-create',     component: VanTemplateEditorPage },
  { path: '/cms/vans/:id/edit',                     name: 'cms-van-edit',       component: VanTemplateEditorPage },
  { path: '/cms/packages/:packageId/vans',          name: 'cms-package-vans',   component: PackageVanConfigPage },
  { path: '/cms/packages/:packageId/seats',         name: 'cms-seat-admin',     component: SeatMapAdminPage },

  // Cancellation Policies
  { path: '/cms/policies',                          name: 'cms-policies',       component: CancellationPolicyPage },

  // Reviews
  { path: '/cms/reviews',            name: 'cms-reviews',        component: ReviewListPage },

  // Media
  { path: '/cms/media',              name: 'cms-media',          component: MediaLibraryPage },
]

// Route Guard: เข้าได้เฉพาะ role = 'staff_content' | 'admin'
```

---

## 5. Pages — รายละเอียดทุกหน้า

### 5.1 Tour Management

#### TourListPage `/cms/tours`
```
Layout:
  [+ สร้างทัวร์ใหม่]  [ค้นหา]  [Filter: สถานะ / หมวดหมู่]

Table:
  | รูป | ชื่อทัวร์ | หมวดหมู่ | ระยะเวลา | แพ็คเกจ | สถานะ | แก้ไขล่าสุด | Actions |
  | ... | ...       | ...      | ...      | 3 แพ็ค  | 🟢 Active | ...  | แก้ไข / ดูแพ็คเกจ / ซ่อน / ลบ |

Status Toggle: Active ↔ Inactive (ไม่แสดงในเว็บลูกค้า)
```

#### TourCreatePage / TourEditPage `/cms/tours/create` หรือ `/cms/tours/:id/edit`
```
Section 1: ข้อมูลพื้นฐาน
  - ชื่อทัวร์ (ไทย / อังกฤษ) *required
  - หมวดหมู่ (Dropdown: ธรรมชาติ / วัฒนธรรม / ผจญภัย / ครอบครัว / อื่นๆ)
  - สถานที่ (ประเทศ, จังหวัด/เมือง)
  - ระยะเวลา (จำนวนวัน - คืน)
  - สถานะ (Active / Inactive)

Section 2: รายละเอียด
  - คำอธิบาย (ไทย) — Tiptap Editor
  - คำอธิบาย (อังกฤษ) — Tiptap Editor (optional)
  - Highlights (list รายการ — Dynamic add/remove)
  - เงื่อนไข (อายุขั้นต่ำ, สุขภาพ, วีซ่า) — Tiptap / Text

Section 3: รูปภาพ
  - รูป Cover (1 รูป — required)
  - Gallery (หลายรูป — Drag & Drop เรียงลำดับ)
  - ปุ่ม "เลือกจาก Media Library" | "อัพโหลดใหม่"

Section 4: อุปกรณ์แนะนำ
  - TourEquipmentLinker Component
  - ค้นหาอุปกรณ์ + เพิ่ม + ตั้ง is_recommended + เรียงลำดับ

Actions:
  [บันทึก Draft]  [บันทึกและ Publish]  [Preview]  [ยกเลิก]
```

---

### 5.2 Package Management

#### PackageListPage `/cms/tours/:tourId/packages`
```
แสดงใน context ของทัวร์ที่เลือก
  Tour: [ชื่อทัวร์] → Packages

Table:
  | ชื่อแพ็คเกจ | วันเดินทาง | ราคาผู้ใหญ่ | ที่นั่งว่าง/ทั้งหมด | สถานะ | Actions |
  | Standard    | 15 มี.ค. 68 | 3,500 ฿  | 8/20              | เปิดจอง | แก้ไข / ลบ |
```

#### PackageCreatePage / PackageEditPage
```
Section 1: ข้อมูลหลัก
  - ชื่อแพ็คเกจ (Standard / Premium / VIP / Custom)
  - วันเดินทาง (Departure Date picker)
  - วันกลับ (Return Date picker) — คำนวณอัตโนมัติจากจำนวนวัน
  - จำนวนที่นั่งทั้งหมด
  - สถานะ (open / full / closed)

Section 2: ราคา
  - ราคาผู้ใหญ่ / ราคาเด็ก / ราคาทารก (ฟรี?)
  - Early Bird Discount (% หรือ จำนวนเงิน, ใช้ได้ถึงวันที่)

Section 3: สิ่งที่รวม / ไม่รวม
  - InclusionEditor Component (Dynamic list: เพิ่ม/ลบรายการ)
  - ช่อง Checkboxes มาตรฐาน: รถ / ที่พัก / อาหาร / ตั๋วเครื่องบิน / ประกัน / ไกด์

Section 4: กำหนดการ (Itinerary)
  - ItineraryEditor Component
  - 1 row = 1 วัน
  - แต่ละวัน: ชื่อวัน + รายละเอียด (Tiptap mini) + รูปภาพวัน (optional)
  - Drag & Drop เรียงวัน

Section 5: ที่พัก
  - ชื่อโรงแรม / ระดับ (1-5 ดาว) / รูปภาพโรงแรม (optional)

Section 6: จุดขึ้นรถ (Pickup Points)
  ┌─────────────────────────────────────────────────────┐
  │ ราคา Base (หน้างาน / ถูกที่สุด)                     │
  │   ผู้ใหญ่ [2,500] ฿  เด็ก [1,500] ฿  ทารก [0] ฿  │
  │                                                     │
  │ ☑ เปิดให้จองหน้างาน  ค่า Booking Fee: [100] ฿      │
  └─────────────────────────────────────────────────────┘

  จุดรับลูกค้า (Drag & Drop เรียง route)
  ┌──────────────────────────────────────────────────────┐
  │ ≡  จุดที่ 1                               [ลบ]      │
  │    ชื่อ: [เชียงใหม่    ]  เวลา: [07:30]             │
  │    ที่อยู่: [หน้า Big C สาขาเชียงใหม่  ]            │
  │    Maps URL: [https://maps.google.com/...  ]         │
  │    บวกเพิ่ม: ผู้ใหญ่ [+0   ] ฿  เด็ก [+0  ] ฿     │
  │    หมายเหตุ: [                             ]        │
  │    → ราคาสุดท้าย: ผู้ใหญ่ 2,500 ฿                  │
  ├──────────────────────────────────────────────────────┤
  │ ≡  จุดที่ 2                               [ลบ]      │
  │    ชื่อ: [กรุงเทพฯ     ]  เวลา: [05:00]             │
  │    ที่อยู่: [BTS อโศก ทางออก 3           ]          │
  │    บวกเพิ่ม: ผู้ใหญ่ [+1,000] ฿  เด็ก [+700] ฿    │
  │    → ราคาสุดท้าย: ผู้ใหญ่ 3,500 ฿                  │
  └──────────────────────────────────────────────────────┘
  [+ เพิ่มจุดขึ้นรถ]

  ราคาสุดท้าย = packages.price_adult + pickup_point.price_delta_adult
  walk-in     = packages.price_adult + packages.walk_in_fee

Section 7: การชำระเงิน (Payment Settings)
  ┌─────────────────────────────────────────────────────┐
  │ มัดจำขั้นต่ำ (ครั้งแรก):  [1,000] ฿               │
  │   หลังจากนั้น: จ่ายเท่าไรก็ได้ ทีละกี่ครั้งก็ได้   │
  │                                                     │
  │ ☑ อนุญาตผ่อนชำระ (ถ้าปิด = จ่ายครั้งเดียวครบ)     │
  │                                                     │
  │ กำหนดชำระครบก่อนเดินทาง: [14] วัน                  │
  │   (ถ้าออก 15 มี.ค. → Deadline = 1 มี.ค.)           │
  │                                                     │
  │ ถ้าถึง Deadline ยังไม่ครบ:                          │
  │   ☑ แจ้งเตือน Staff (Finance + Sales)              │
  │   ☐ Auto-cancel (ไม่เปิดใช้)                       │
  └─────────────────────────────────────────────────────┘

  Payment Timeline Preview:
  ┌─────────────────────────────────────────────────────┐
  │ ตัวอย่าง: ราคาผู้ใหญ่ 3,500 ฿                      │
  │                                                     │
  │  วันที่จอง ──────────────────── 15 มี.ค.           │
  │  [มัดจำ ≥ 1,000 ฿]         [ชำระครบ Deadline 1 มี.ค.]│
  │        ↑                                            │
  │  ทยอยโอนได้เรื่อยๆ จ่ายเท่าไรก็ได้                │
  └─────────────────────────────────────────────────────┘

Actions:
  [บันทึก]  [ยกเลิก]
```

---

### 5.3 Equipment Management

#### EquipmentCategoryPage `/cms/equipment/categories`
```
Layout: 2 คอลัมน์
  ซ้าย: รายการหมวดหมู่ (Sortable list)
    - ชื่อ (ไทย/อังกฤษ) + Icon + จำนวนอุปกรณ์
    - Actions: แก้ไข / ลบ / ซ่อน
  ขวา: Form สร้าง/แก้ไขหมวดหมู่
    - ชื่อ (ไทย) * + ชื่อ (อังกฤษ)
    - Icon (emoji หรืออัพโหลดไอคอน)
    - เรียงลำดับ
```

#### EquipmentListPage `/cms/equipment`
```
[+ เพิ่มอุปกรณ์]  [ค้นหา]  [Filter: หมวดหมู่ / สถานะ]

Table:
  | รูป | ชื่อ | หมวดหมู่ | ราคา/วัน | Stock | สถานะ | Actions |
```

#### EquipmentCreatePage / EquipmentEditPage
```
Section 1: ข้อมูลหลัก
  - หมวดหมู่ (Dropdown)
  - ชื่ออุปกรณ์ (ไทย / อังกฤษ)
  - รายละเอียด / สเปค

Section 2: ราคา & Stock
  - ราคาเช่า/วัน
  - ราคาเช่า/ทริป (optional)
  - ค่ามัดจำ (Deposit)
  - จำนวน Stock ทั้งหมด
  - สภาพ (ใหม่ / ดี / พอใช้)

Section 3: ไซส์
  - มีไซส์ไหม? (Toggle)
  - ถ้ามี: เพิ่มไซส์ที่รองรับ (S/M/L/XL หรือกำหนดเอง)

Section 4: รูปภาพ
  - รูปหลัก (1 รูป)
  - รูปเพิ่มเติม (optional)
```

---

### 5.4 Van Management & Seat Assignment

#### VanTemplatePage `/cms/vans`
```
[+ สร้าง Template ใหม่]  [ค้นหา]

Cards:
  ┌──────────────────────────────────┐
  │ 🚐 Toyota Commuter 12 ที่นั่ง    │
  │ 4 แถว × 3 คอลัมน์               │
  │ ที่นั่งผู้โดยสาร: 10             │
  │ Lock: คนขับ, ไกด์               │
  │ [แก้ไข Layout]  [ลบ]            │
  └──────────────────────────────────┘
```

#### VanTemplateEditorPage `/cms/vans/create` หรือ `/cms/vans/:id/edit`
```
Section 1: ข้อมูลรถ
  - ชื่อรถ (เช่น "Toyota Commuter", "VIP Van 9 ที่นั่ง")
  - รูปรถ (optional)
  - จำนวนแถว (1-6)
  - ที่นั่งต่อแถว (1-4)
  - มีเบาะยาวหลังสุดไหม (Toggle) + จำนวนที่นั่ง

Section 2: VanLayoutEditor (Visual Grid)
  ┌─────────────────────────────────────┐
  │       กำหนด Layout ที่นั่ง           │
  │  ┌────────┐            ┌────────┐  │
  │  │คนขับ🔒 │            │ไกด์ 🔒 │  │  ← คลิกเปลี่ยน type
  │  └────────┘            └────────┘  │
  │  ┌──────┐ ┌──────┐ ┌──────┐       │
  │  │ 1-A  │ │ 1-B  │ │ 1-C  │       │  ← คลิกที่นั่ง → เลือก type
  │  │ 👤   │ │ 👤   │ │ 👤   │       │
  │  └──────┘ └──────┘ └──────┘       │
  │  ...                               │
  └─────────────────────────────────────┘

  Type ของแต่ละ cell:
  👤 passenger (ที่นั่งผู้โดยสาร) — สีขาว
  🔒 locked (คนขับ/ไกด์/สต๊าฟ) — สีเทา
  ⬜ empty (ช่องว่าง/ทางเดิน)    — สีอ่อน

  ด้านขวา: สรุป
  - ที่นั่งผู้โดยสารรวม: 10
  - ที่นั่ง Lock: 2
  - รวมทั้งหมด: 12

Actions:
  [บันทึก Template]  [Preview]  [ยกเลิก]
```

#### PackageVanConfigPage `/cms/packages/:packageId/vans`
```
Context: Package "เชียงใหม่ Standard | 15 มี.ค. 68"

[+ เพิ่มรถตู้]

รายการรถตู้ในทริปนี้:
┌─────────────────────────────────────────────┐
│ 🚐 คันที่ 1                                  │
│ Template: Toyota Commuter 12 ที่นั่ง          │
│ ป้ายทะเบียน/ชื่อ: "คัน A"                   │
│ ไกด์: สมชาย มีสุข                            │
│ คนขับ: นายวิชัย                              │
│ ที่นั่งผู้โดยสาร: 10 / จองแล้ว: 7            │
│ [จัดการที่นั่ง] [แก้ไข] [ลบ]                 │
└─────────────────────────────────────────────┘
┌─────────────────────────────────────────────┐
│ 🚐 คันที่ 2                                  │
│ Template: Toyota Commuter 12 ที่นั่ง          │
│ ป้ายทะเบียน/ชื่อ: "คัน B"                   │
│ ไกด์: ยังไม่กำหนด                            │
│ ที่นั่งผู้โดยสาร: 10 / จองแล้ว: 3            │
│ [จัดการที่นั่ง] [แก้ไข] [ลบ]                 │
└─────────────────────────────────────────────┘

Auto-assign Policy:
  ◉ เติมรถคันแรกให้เต็มก่อน (Sequential)
  ○ กระจายเท่าๆ กัน (Balanced)
  [บันทึก Policy]
```

#### SeatMapAdminPage `/cms/packages/:packageId/seats`
```
Context: Package "เชียงใหม่ Standard | 15 มี.ค. 68"

Tab: [🚐 คันที่ 1 (7/10)]  [🚐 คันที่ 2 (3/10)]

────────── ผัง + รายชื่อลูกค้า ──────────
┌─────────────────────────────────────────────────┐
│     SeatMapViewer (คันที่ 1 — แบบ Admin)        │
│                                                  │
│  ┌──────┐              ┌──────┐                 │
│  │คนขับ 🔒│              │ไกด์ สมชาย│            │
│  └──────┘              └──────┘                 │
│  ┌──────┐ ┌──────┐ ┌──────┐                    │
│  │ 1-A  │ │ 1-B  │ │ 1-C  │                    │
│  │สมศรี │ │ ว่าง │ │สมชาย │  ← ชื่อผู้โดยสาร    │
│  │ 🟢  │ │ ⬜  │ │ 🟢  │                    │
│  └──────┘ └──────┘ └──────┘                    │
│  ...                                             │
└─────────────────────────────────────────────────┘

────────── รายชื่อผู้โดยสารที่ยังไม่มีที่นั่ง ──────────
  - วิชัย มีสุข (Booking BK-001)      [จัดที่นั่ง]
  - สุดา ใจดี (Booking BK-003)        [จัดที่นั่ง]

Actions บน Seat Cell (Admin คลิก):
  Modal เลือกผู้โดยสาร:
    Dropdown: เลือกลูกค้า (ที่ยังไม่มีที่นั่ง)
    [ยืนยันจัดที่นั่ง]  [ล้างที่นั่ง]

[Auto-assign ที่เหลือทั้งหมด]  [Export รายชื่อ + ที่นั่ง (PDF/Excel)]

สัญลักษณ์ (Admin View เพิ่มจาก Customer View):
  🟢 มีลูกค้า — แสดงชื่อย่อ
  ⬜ ว่าง — admin คลิกจัดได้
  🔴 ลูกค้าเลือกเอง — แสดงชื่อ + 🙋
  🔒 Lock (คนขับ/ไกด์/สต๊าฟ)
  🟡 กำลังเลือก (Realtime — มีลูกค้า active อยู่)
```

**Business Rules ที่ต้อง enforce:**
```
1. ลูกค้าเลือกที่นั่งได้เมื่อ:
   - booking.status = 'fully_paid' หรือ 'confirmed'
   - ปัจจุบัน < (departure_date - 24 ชม.)
   - ยังไม่เคยเลือก หรือ ยังอยู่ในช่วงเปลี่ยนได้

2. Admin/Staff จัดที่นั่งได้ทุกเวลา (ไม่มีข้อจำกัดวันที่)

3. ทารก (infant) ไม่ต้องเลือกที่นั่ง → ไม่แสดงใน assigner

4. 1 seat_id ใน trip_van เดียวกัน → UNIQUE (enforce ที่ DB)

5. เมื่อ Admin จัดที่นั่ง → ส่ง notification ให้ลูกค้า (push + email)

6. ถ้าถึง (departure_date - 24 ชม.) ยังไม่มีที่นั่ง:
   → trigger auto-assign → เรียง booking_code → เติมตามลำดับ
```

---

### 5.5 Cancellation Policy

#### CancellationPolicyPage `/cms/policies`
```
Layout: 2 ส่วน

── ส่วนที่ 1: Default Policy ──────────────────────
  [แก้ไข Default Policy]

  Policy มาตรฐานของบริษัท:
  ┌─────────────────────────────────────────┐
  │ ยกเลิกก่อนเดินทาง     │ คืนเงิน        │
  ├─────────────────────────────────────────┤
  │ มากกว่า 30 วัน         │ 100%           │
  │ 15 – 30 วัน            │ 80%            │
  │ 7 – 14 วัน             │ 50%            │
  │ 1 – 6 วัน              │ 20%            │
  │ วันเดินทาง (0 วัน)     │ 0%             │
  └─────────────────────────────────────────┘
  หมายเหตุลูกค้า: "การยกเลิก..."

── ส่วนที่ 2: Tour-specific Policies ──────────────
  [+ เพิ่ม Policy เฉพาะทัวร์]

  รายการ Override Policies:
  ┌─────────────────────────────────────────┐
  │ ทัวร์ต่างประเทศ (เชื่อมกับ 5 ทัวร์)    │
  │ > 45 วัน: 100% | 30-45: 70% | ...      │
  │ [แก้ไข] [ลบ]                            │
  └─────────────────────────────────────────┘

PolicyCard + PolicyTierEditor (Modal หรือ Panel):
  Section 1: ข้อมูล Policy
    - ชื่อ Policy (ใช้ภายใน)
    - หมายเหตุแสดงให้ลูกค้า (Textarea)
    - เชื่อมกับทัวร์ใด (Multi-select Searchable Dropdown)

  Section 2: PolicyTierEditor (Dynamic rows)
    ┌─────────────────────────────────────────────┐
    │ ยกเลิกก่อน    │ ถึง          │ คืนเงิน     │
    ├─────────────────────────────────────────────┤
    │ [  31  ] วัน  │ ไม่จำกัด     │ [ 100 ] %  │
    │ [  15  ] วัน  │ [ 30 ] วัน  │ [ 80  ] %  │
    │ [   7  ] วัน  │ [ 14 ] วัน  │ [ 50  ] %  │
    │ [   1  ] วัน  │ [  6 ] วัน  │ [ 20  ] %  │
    │ [   0  ] วัน  │ [  0 ] วัน  │ [  0  ] %  │
    │ [+ เพิ่ม tier]                              │
    └─────────────────────────────────────────────┘
    Validation: tiers ต้องไม่ overlap, คลุมทุก range

  Section 3: RefundCalculatorPreview
    "ถ้าลูกค้ายกเลิกวันนี้ (วันที่ X) สำหรับทริปวันที่ Y"
    "เหลือ Z วัน → คืน 80% = ฿ 2,800 จาก ฿ 3,500"

Actions:
  [บันทึก]  [ยกเลิก]
```

**Logic การคำนวณ Refund (ใช้ใน Booking System ตอนยกเลิก):**
```
function calculateRefund(booking, cancelDate):
  daysBeforeDeparture = departure_date - cancelDate  (วัน)

  policy = tour.cancellation_policy ?? system_default_policy

  tier = policy.tiers.find(t =>
    daysBeforeDeparture >= t.days_before_min &&
    (t.days_before_max == null || daysBeforeDeparture <= t.days_before_max)
  )

  refundAmount = booking.package_price * (tier.refund_percent / 100)
  // หมายเหตุ: ค่าเช่าอุปกรณ์คำนวณแยกตาม equipment policy

  return { refund_percent: tier.refund_percent, refund_amount: refundAmount }
```

> **ข้อสำคัญ:** Logic นี้ต้องอยู่ใน **Supabase Edge Function** (`calculate-refund`)
> ไม่ใช่ Client-side เพื่อป้องกันการ manipulate

---

### 5.7 Banner Management

#### BannerPage `/cms/banners`
```
Layout: Tab ตาม position
  [Home Hero] [Home Mid] [Tour List Top] [Popup]

แต่ละ Tab:
  - Grid แสดงแบนเนอร์ที่ active + inactive
  - Drag & Drop เรียงลำดับ
  - Quick toggle: เปิด/ปิด
  - [+ เพิ่มแบนเนอร์]

BannerForm (Modal):
  - ชื่อแบนเนอร์ (ใช้ภายใน Admin)
  - รูปภาพ (อัพโหลด — แสดง recommended size)
  - Position (Dropdown)
  - Link ปลายทาง:
      ประเภท: ทัวร์ / แพ็คเกจ / URL ภายนอก / ไม่มี
      เลือก Tour หรือ Package (Searchable dropdown)
  - วันที่แสดง (start_date - end_date, optional)
  - เปิด/ปิด

BannerPreview Component:
  - Preview แบนเนอร์ตามขนาดจริง (desktop / mobile toggle)
```

---

### 5.8 Coupon / Promo Code

#### CouponListPage `/cms/coupons`
```
[+ สร้างโค้ดใหม่]  [ค้นหา]  [Filter: สถานะ / ประเภท]

Table:
  | โค้ด | ชื่อ | ส่วนลด | ใช้ไปแล้ว | วันหมดอายุ | สถานะ | Actions |
  | SUMMER20 | ซัมเมอร์ 20% | 20% | 45/100 | 31 มี.ค. | 🟢 Active | แก้ไข / ดูสถิติ / ปิด |

CouponUsageStats (Modal/Panel):
  - กราฟการใช้งานรายวัน
  - รายชื่อผู้ใช้ + วันที่ + ยอดประหยัด
```

#### CouponFormPage `/cms/coupons/create` หรือ `/cms/coupons/:id/edit`
```
Section 1: ข้อมูลโค้ด
  - รหัสโค้ด (auto-generate หรือกำหนดเอง) — ตรวจ unique
  - ชื่อโปรโมชั่น (แสดงใน Admin)
  - รายละเอียด (แสดงให้ลูกค้า)

Section 2: เงื่อนไขส่วนลด
  - ประเภทส่วนลด: จำนวนเงิน (฿) / เปอร์เซ็นต์ (%)
  - มูลค่าส่วนลด
  - ส่วนลดสูงสุด (สำหรับ %) optional
  - ยอดขั้นต่ำ

Section 3: เงื่อนไขการใช้
  - จำนวนครั้งทั้งหมด (unlimited / จำกัด)
  - ต่อ user กี่ครั้ง
  - ใช้ได้กับ: ทั้งหมด / เฉพาะทัวร์ที่เลือก / เฉพาะแพ็คเกจที่เลือก

Section 4: ระยะเวลา
  - วันเริ่ม / วันสิ้นสุด (required)
  - เปิด/ปิดใช้งาน
```

---

### 5.9 Blog Management

#### BlogListPage `/cms/blog`
```
[+ เขียนบทความใหม่]  [ค้นหา]  [Filter: หมวดหมู่ / สถานะ / ผู้เขียน]

Table:
  | รูป Cover | ชื่อบทความ | หมวดหมู่ | ผู้เขียน | วันที่ | สถานะ | Actions |
  |           | ...       | ...      | ...     | ...   | Draft / Published | แก้ไข / Preview / ลบ |

[จัดการหมวดหมู่ Blog] → BlogCategoryManager (Modal)
```

#### BlogCreatePage / BlogEditPage
```
Layout: 2-column (ซ้าย: Editor, ขวา: Settings)

ซ้าย — Editor:
  - ชื่อบทความ (ไทย / อังกฤษ)
  - TiptapEditor (Full rich text)
    Extensions: Bold, Italic, Heading, Link, Image, BulletList, OrderedList, Blockquote, Code, HorizontalRule, Table

ขวา — Settings Panel:
  - สถานะ: Draft / Published / Archived
  - วันที่เผยแพร่ (ตั้งเวลาล่วงหน้าได้)
  - หมวดหมู่
  - Tags (free-form)
  - รูป Cover (MediaPicker)
  - Excerpt (ย่อหน้าแนะนำ)
  - SEO: slug / meta title / meta description

Actions:
  [บันทึก Draft]  [Publish]  [Preview] (เปิด tab ใหม่)
```

---

### 5.10 FAQ Management

#### FaqPage `/cms/faq`
```
Layout: 2-column
  ซ้าย: รายการหมวดหมู่ (Sortable)
    - เลือกหมวดหมู่ → แสดง FAQ ในหมวดนั้น
    - [+ เพิ่มหมวดหมู่]
    - Actions: แก้ไข / ลบ

  ขวา: FAQ Items ของหมวดหมู่ที่เลือก
    - FaqSortable: Drag & Drop เรียงลำดับ
    - แต่ละ item แสดง: คำถาม + Actions (แก้ไข / ลบ / ซ่อน)
    - [+ เพิ่มคำถาม]

FaqForm (Modal หรือ Inline):
  - คำถาม (ไทย / อังกฤษ)
  - คำตอบ (ไทย / อังกฤษ) — Textarea หรือ Tiptap mini
  - หมวดหมู่
  - เปิด/ปิดแสดง
```

---

### 5.11 Review Management

#### ReviewListPage `/cms/reviews`
```
[ค้นหา]  [Filter: ดาว (1-5) / ทัวร์ / ตอบแล้ว/ยังไม่ตอบ / แสดง/ซ่อน]

Cards (ไม่ใช่ Table เพราะมีรูปและข้อความยาว):
  ┌─────────────────────────────────────────────────┐
  │ [รูปโปรไฟล์] ชื่อลูกค้า    ★★★★☆ (4/5)         │
  │ ทัวร์: เชียงใหม่ 3 วัน 2 คืน │ 15 ม.ค. 68      │
  │ "รีวิวจากลูกค้า..."                              │
  │ [รูปจากลูกค้า ถ้ามี]                             │
  │                                                 │
  │ [ตอบกลับ] [ซ่อนรีวิว] [ดูการจอง]              │
  │                                                 │
  │ Reply (ถ้ามีแล้ว):                              │
  │  "ขอบคุณที่ไว้วางใจ..." — สมชาย (CS) 16 ม.ค.  │
  └─────────────────────────────────────────────────┘

ReviewReplyForm (Inline หรือ Modal):
  - Textarea ตอบกลับ
  - [ส่ง] [ยกเลิก]
```

---

### 5.12 Media Library

#### MediaLibraryPage `/cms/media`
```
[อัพโหลดรูป]  [ค้นหา]  [Filter: bucket]

Grid View:
  - แสดงรูปทั้งหมดใน Storage
  - คลิกรูป → แสดง detail panel (URL, ขนาด, วันที่, Copy URL, ลบ)

MediaUploader:
  - Drag & Drop zone
  - รองรับ: JPG, PNG, WebP, GIF
  - ขนาดสูงสุด: 5MB ต่อรูป
  - อัพโหลดได้หลายรูปพร้อมกัน

MediaPicker (Modal — ใช้ใน Form อื่นๆ):
  - ค้นหา + เลือกรูปที่มีอยู่แล้ว
  - หรืออัพโหลดใหม่ได้ใน Modal
```

---

## 6. Shared Components (ใช้ข้าม Feature ใน CMS)

```
components/cms/
├── CmsLayout.vue           ← Sidebar navigation ของ CMS section
├── MediaPicker.vue         ← Modal เลือกรูปจาก Library (ใช้ใน Tour, Blog, Banner)
├── TiptapEditor.vue        ← Rich text editor (ใช้ใน Tour, Package, Blog, FAQ)
├── SortableList.vue        ← Drag & Drop list (ใช้ใน FAQ, Banner, Gallery)
├── StatusBadge.vue         ← Badge สถานะ (Active/Draft/Published/Archived)
├── ConfirmModal.vue        ← Modal ยืนยันก่อนลบ
├── ImageUploader.vue       ← อัพโหลดรูปเดี่ยว (cover image)
├── MultiImageUploader.vue  ← อัพโหลดหลายรูป + เรียงลำดับ (gallery)
├── SlugInput.vue           ← Input + auto-generate slug จากชื่อ + ตรวจ unique
│
│   ── Van & Seat Components (shared) ──
├── SeatMapViewer.vue       ← แสดง Seat Map จาก layout_config (ใช้ใน Admin + export)
│                             Props: layout, assignments, mode ('admin'|'readonly')
├── SeatCell.vue            ← Cell แต่ละที่นั่ง (สี + สถานะ + tooltip)
└── RefundCalculatorPreview.vue ← Preview คำนวณเงินคืน (ใช้ใน Policy + Booking cancel)
```

---

## 7. Pinia Stores

```typescript
// tourStore.ts — ตัวอย่าง pattern ที่ทุก Store ควรใช้
export const useTourStore = defineStore('tour', () => {
  const tours = ref<Tour[]>([])
  const currentTour = ref<Tour | null>(null)
  const isLoading = ref(false)
  const error = ref<string | null>(null)

  async function fetchTours(filters?: TourFilters) { ... }
  async function fetchTourById(id: string) { ... }
  async function createTour(data: CreateTourDto) { ... }
  async function updateTour(id: string, data: UpdateTourDto) { ... }
  async function deleteTour(id: string) { ... }
  async function toggleTourStatus(id: string) { ... }

  return { tours, currentTour, isLoading, error,
           fetchTours, fetchTourById, createTour, updateTour, deleteTour, toggleTourStatus }
})
```

---

## 8. Validation Rules (Yup Schemas)

```typescript
// tours
tourSchema = {
  title_th: string().required().min(5).max(200),
  title_en: string().optional().min(5).max(200),
  category: string().required().oneOf(['nature','culture','adventure','family','other']),
  duration_days: number().required().min(1).max(30),
  duration_nights: number().required().min(0),
  cover_image_url: string().required(),
}

// packages
packageSchema = {
  name: string().required().min(2).max(100),
  departure_date: date().required().min(today),
  return_date: date().required().min(ref('departure_date')),
  price_adult: number().required().min(0),
  price_child: number().required().min(0),
  price_infant: number().required().min(0),
  total_seats: number().required().min(1).max(500),
}

// coupons
couponSchema = {
  code: string().required().min(3).max(20).uppercase().matches(/^[A-Z0-9]+$/),
  discount_type: string().required().oneOf(['fixed','percent']),
  discount_value: number().required().min(1),
  start_date: date().required(),
  end_date: date().required().min(ref('start_date')),
}

// blog
blogSchema = {
  title_th: string().required().min(5).max(300),
  slug: string().required().matches(/^[a-z0-9-]+$/),
  content_th: object().required(),
  status: string().required().oneOf(['draft','published','archived']),
}
```

---

## 9. แผนงาน (Work Plan)

> ⚠️ **ต้องรอ Admin Phase A เสร็จก่อน** (RBAC Foundation)
> RLS ทุกตารางใน CMS ต้องใช้ `has_permission()` ซึ่งสร้างใน Admin Phase A
> ดูรายละเอียด `admin.md` — Phase A

### Phase 0: Foundation — Database & Storage Setup
**ระยะเวลา: Sprint 2 (หลัง Admin Phase A เสร็จ)**

| Task | รายละเอียด | ไฟล์/ตาราง |
|------|-----------|-----------|
| 0-1 | สร้าง Migration SQL สำหรับ CMS tables ใหม่ | `banners`, `coupons`, `blog_categories`, `blog_posts`, `faq_categories`, `faqs`, `review_replies` |
| 0-2 | ตั้งค่า Storage Buckets | `tour-images`, `equipment-images`, `banner-images`, `blog-images` |
| 0-3 | เขียน RLS Policies ทุกตาราง | ดู Section 2.4 |
| 0-4 | ใส่ Seed Data ตัวอย่าง | 3 tours, 2 packages, 5 equipments, 1 banner |
| 0-5 | ตั้งค่า Route Guard CMS | `/cms/**` → staff_content / admin only |

**Deliverable:** Database พร้อมใช้ + ไม่มี unauthorized access

---

### Phase 1: Tour & Package Management
**ระยะเวลา: Sprint 2-3 (สัปดาห์ที่ 2-3)**

| Task | Component/Page | Priority |
|------|---------------|----------|
| 1-1 | TourListPage (Table + Filter + Search) | P0 |
| 1-2 | TourForm Component (Section 1-2: Basic info + Description) | P0 |
| 1-3 | MultiImageUploader + MediaPicker (Gallery) | P0 |
| 1-4 | TourCreatePage + TourEditPage | P0 |
| 1-5 | TourEquipmentLinker Component | P1 |
| 1-6 | PackageListPage | P0 |
| 1-7 | ItineraryEditor Component | P0 |
| 1-8 | InclusionEditor Component | P0 |
| 1-9 | PackageCreatePage + PackageEditPage | P0 |
| 1-10 | tourStore + packageStore (Pinia) | P0 |

**Deliverable:** CRUD ทัวร์และแพ็คเกจครบ + upload รูปได้

---

### Phase 1.5: Van & Seat Management
**ระยะเวลา: Sprint 3.5 (สัปดาห์ที่ 3 ปลาย – 4 ต้น)**
> ทำหลัง Phase 1 เสร็จ เพราะต้องมี Package ก่อนถึงผูก Van ได้

| Task | Component/Page | Priority |
|------|---------------|----------|
| 1.5-1 | Migration: `van_templates`, `trip_vans`, `seat_assignments` | P0 |
| 1.5-2 | RLS + Unique constraint บน `seat_assignments` | P0 |
| 1.5-3 | SeatCell Component (สี/สถานะ/tooltip) | P0 |
| 1.5-4 | SeatMapViewer Component (render จาก layout_config JSONB) | P0 |
| 1.5-5 | VanLayoutEditor Component (Visual grid click-to-set type) | P0 |
| 1.5-6 | VanTemplatePage (List + Cards) | P0 |
| 1.5-7 | VanTemplateEditorPage (Create + Edit) | P0 |
| 1.5-8 | PackageVanConfigPage (ผูก van กับ package + auto-assign policy) | P0 |
| 1.5-9 | SeatMapAdminPage (ดูภาพรวม + จัดที่นั่งแทนลูกค้า) | P0 |
| 1.5-10 | PassengerSeatAssigner Component (Modal เลือกลูกค้าใส่ที่นั่ง) | P0 |
| 1.5-11 | Auto-assign function (Edge Function: `auto-assign-seats`) | P1 |
| 1.5-12 | vanStore (Pinia) | P0 |

**Business Rules ที่ต้อง implement ใน Phase นี้:**
- UNIQUE constraint บน (trip_van_id, seat_id) — ระดับ DB
- ลูกค้าเลือกได้เฉพาะ booking ตัวเอง + status = fully_paid + ก่อน deadline
- Admin ไม่มีข้อจำกัด — จัดที่นั่งได้ทุกเวลา
- Infant ไม่แสดงใน assigner

**Deliverable:** Admin จัดที่นั่งให้ลูกค้าได้ + Van template กำหนดได้ + ผูกกับ Package ได้

---

### Phase 1.6: Cancellation Policy
**ระยะเวลา: Sprint 4 ต้น (พร้อมกับหรือหลัง Phase 1.5)**

| Task | Component/Page | Priority |
|------|---------------|----------|
| 1.6-1 | Migration: `cancellation_policies`, `cancellation_policy_tiers` | P0 |
| 1.6-2 | RLS: admin เท่านั้น INSERT/UPDATE/DELETE | P0 |
| 1.6-3 | Seed: Default Policy มาตรฐาน (5 tiers) | P0 |
| 1.6-4 | PolicyTierEditor Component (Dynamic rows + validation) | P0 |
| 1.6-5 | RefundCalculatorPreview Component | P0 |
| 1.6-6 | CancellationPolicyPage (Default + Tour-specific) | P0 |
| 1.6-7 | Edge Function: `calculate-refund` (logic คำนวณ refund) | P0 |
| 1.6-8 | เชื่อม Policy กับ TourEditPage (เลือก override policy ได้) | P1 |
| 1.6-9 | policyStore (Pinia) | P0 |

**Validation ที่ต้อง enforce:**
- Tiers ต้องไม่ overlap กัน
- Tiers ต้องครอบคลุมทุก range (ตั้งแต่ 0 วัน ขึ้นไป)
- `refund_percent` ต้องอยู่ระหว่าง 0 – 100
- ต้องมี Default Policy อย่างน้อย 1 รายการ (is_default = true)

**Deliverable:** กำหนด Cancellation Policy ได้ + `calculate-refund` Edge Function พร้อมใช้

---

### Phase 1.7: Pickup Points + Installment Payment
**ระยะเวลา: Sprint 4 (ควบคู่กับ Phase 1.6)**

| Task | รายละเอียด | Priority |
|------|-----------|----------|
| 1.7-1 | Migration: `package_pickup_points` table | P0 |
| 1.7-2 | Migration: `payments` table | P0 |
| 1.7-3 | ALTER TABLE `packages` เพิ่ม payment + walk-in fields | P0 |
| 1.7-4 | ALTER TABLE `bookings` เพิ่ม paid_amount, payment_deadline, pickup fields | P0 |
| 1.7-5 | DB Trigger: อัปเดต `bookings.paid_amount` เมื่อ payment approved | P0 |
| 1.7-6 | DB Trigger: อัปเดต `bookings.status` อัตโนมัติ (partially_paid / fully_paid) | P0 |
| 1.7-7 | RLS: payments — user ดูเฉพาะตัวเอง, Finance CRUD | P0 |
| 1.7-8 | `PickupPointEditor` Component (Sortable rows + delta price + preview) | P0 |
| 1.7-9 | `PaymentSettingsForm` Component (min_deposit, days_before, allow_installment) | P0 |
| 1.7-10 | เพิ่ม Section 6 + 7 ใน `PackageCreatePage / PackageEditPage` | P0 |
| 1.7-11 | Edge Function: `verify-slip` (Slip2Go integration) | P0 |
| 1.7-12 | Edge Function: `check-payment-deadline` (pg_cron ทุกวัน) | P0 |
| 1.7-13 | Edge Function: `notify-payment-reminder` (7 วัน + 3 วัน ก่อน deadline) | P1 |
| 1.7-14 | Validation: payment_deadline = departure_date - full_payment_days_before | P0 |

**Business Rules ที่ต้อง enforce:**
- ครั้งแรกต้องจ่าย >= min_deposit_amount → ถึงจะ approve ได้
- ทุกครั้งที่จ่าย → ต้องมีสลิป → Finance ต้อง approve ก่อน paid_amount เพิ่ม
- ถึง deadline ยังไม่ครบ → แจ้ง Staff เท่านั้น (ไม่ Auto-cancel)
- ลบ payment ไม่ได้ → ใช้ reject แทน

**Deliverable:** Package กำหนดจุดขึ้นรถ + มัดจำ + ทยอยจ่ายได้ครบ

---

### Phase 2: Equipment Catalog
**ระยะเวลา: Sprint 4 (สัปดาห์ที่ 4)**

| Task | Component/Page | Priority |
|------|---------------|----------|
| 2-1 | EquipmentCategoryPage (Sortable list + Form) | P0 |
| 2-2 | EquipmentListPage | P0 |
| 2-3 | EquipmentForm Component | P0 |
| 2-4 | EquipmentCreatePage + EquipmentEditPage | P0 |
| 2-5 | TourEquipmentLinker (ผูกอุปกรณ์กับทัวร์) | P1 |
| 2-6 | equipmentStore (Pinia) | P0 |

**Deliverable:** CRUD อุปกรณ์ครบ + ผูกกับทัวร์ได้

---

### Phase 3: Promotional Content
**ระยะเวลา: Sprint 5 (สัปดาห์ที่ 5)**

| Task | Component/Page | Priority |
|------|---------------|----------|
| 3-1 | BannerCard + BannerForm + BannerPreview | P0 |
| 3-2 | BannerPage (Tab + Sortable) | P0 |
| 3-3 | CouponListPage + CouponUsageStats | P0 |
| 3-4 | CouponForm Component | P0 |
| 3-5 | CouponFormPage (Create + Edit) | P0 |
| 3-6 | bannerStore + couponStore | P0 |

**Deliverable:** จัดการแบนเนอร์และโค้ดส่วนลดครบ

---

### Phase 4: Blog Management
**ระยะเวลา: Sprint 6 (สัปดาห์ที่ 6)**

| Task | Component/Page | Priority |
|------|---------------|----------|
| 4-1 | TiptapEditor Component (setup + extensions) | P0 |
| 4-2 | BlogCategoryManager (Modal) | P0 |
| 4-3 | BlogListPage | P0 |
| 4-4 | BlogForm + Settings Panel | P0 |
| 4-5 | BlogCreatePage + BlogEditPage | P0 |
| 4-6 | SlugInput Component (auto-generate + unique check) | P0 |
| 4-7 | BlogPreview (iframe หรือ route ใหม่) | P1 |
| 4-8 | blogStore | P0 |

**Deliverable:** เขียนบทความด้วย rich text ได้ + SEO fields + draft/publish flow

---

### Phase 5: FAQ & Reviews
**ระยะเวลา: Sprint 7 (สัปดาห์ที่ 7)**

| Task | Component/Page | Priority |
|------|---------------|----------|
| 5-1 | FaqCategoryCard + FaqForm | P0 |
| 5-2 | FaqSortable (Drag & Drop) | P0 |
| 5-3 | FaqPage (2-column layout) | P0 |
| 5-4 | ReviewCard + StarRating | P0 |
| 5-5 | ReviewReplyForm | P0 |
| 5-6 | ReviewListPage (Filter + Cards) | P0 |
| 5-7 | faqStore + reviewStore | P0 |

**Deliverable:** จัดการ FAQ + ตอบรีวิวลูกค้าได้

---

### Phase 6: Media Library & Polish
**ระยะเวลา: Sprint 8 (สัปดาห์ที่ 8)**

| Task | Component/Page | Priority |
|------|---------------|----------|
| 6-1 | MediaUploader Component (Drag & Drop) | P0 |
| 6-2 | MediaGrid + Detail Panel | P0 |
| 6-3 | MediaLibraryPage | P0 |
| 6-4 | ปรับ MediaPicker ให้ใช้ Library แทน upload ใหม่ทุกครั้ง | P1 |
| 6-5 | CmsLayout (Sidebar navigation) — ครบทุก section | P0 |
| 6-6 | Loading states, Empty states, Error states ทุกหน้า | P0 |
| 6-7 | ConfirmModal ก่อนลบทุกจุด | P0 |
| 6-8 | Toast notifications (success / error) | P0 |

**Deliverable:** CMS พร้อม production — UX สมบูรณ์

---

## 10. Definition of Done (DoD)

> Agent ถือว่า Task เสร็จก็ต่อเมื่อผ่านทุกข้อ:

- [ ] CRUD ทำงานได้ครบ (Create / Read / Update / Delete)
- [ ] Form validation ทำงาน + แสดง error message ชัดเจน
- [ ] Loading state แสดงขณะรอข้อมูล
- [ ] Empty state แสดงเมื่อไม่มีข้อมูล
- [ ] Error state แสดงเมื่อ request ล้มเหลว
- [ ] ConfirmModal ก่อน Delete ทุกจุด
- [ ] Toast แจ้งผลทุก action (success / error)
- [ ] RLS: ผู้ใช้ที่ไม่มีสิทธิ์เข้าถึงไม่ได้
- [ ] Image upload ทำงานได้ + แสดง preview
- [ ] ไม่มี console.error ขณะใช้งานปกติ
- [ ] Responsive: ใช้งานได้บน Desktop (1280px+) และ Tablet (768px+)

---

## 11. ข้อห้าม (Constraints สำหรับ Agent)

```
❌ ห้ามสร้างระบบ Booking / Payment ใน CMS feature
❌ ห้ามแก้ไข tables นอก CMS scope (bookings, travelers, payments, etc.)
❌ ห้ามสร้าง Edge Functions ที่ไม่เกี่ยวกับ CMS
❌ ห้าม hardcode credentials หรือ API keys
❌ ห้ามใช้ library นอกเหนือจากที่กำหนดใน Tech Stack
❌ ห้ามแก้ไข RLS ของ tables อื่นที่ไม่ใช่ CMS
❌ ห้ามลบ/แก้ไข migration ที่มีอยู่แล้ว (เพิ่มใหม่เท่านั้น)
❌ ห้ามสร้าง API endpoint ที่ bypass RLS
```

---

## 12. Dependencies ระหว่าง Phase

```
Phase 0 (Foundation — DB + RLS + Storage)
    │
    ├──▶ Phase 1 (Tours & Packages)
    │         │
    │         ├──▶ Phase 1.5 (Van & Seat)    ← ต้องมี Package ก่อน
    │         │         │
    │         │         └──▶ Phase 1.6 (Cancellation Policy)  ← ต้องมี Tour ก่อน (ผูก Policy)
    │         │
    │         └──▶ Phase 2 (Equipment)       ← ต้องมี Tour ก่อน (TourEquipmentLinker)
    │
    ├──▶ Phase 3 (Promotions)   ← independent หลัง Phase 0
    │         └── Coupon ผูกกับ Tour → รอ Phase 1 เสร็จก่อน
    │
    ├──▶ Phase 4 (Blog)         ← independent หลัง Phase 0
    │
    ├──▶ Phase 5 (FAQ + Reviews) ← independent หลัง Phase 0
    │
    └──▶ Phase 6 (Media + Polish) ← ต้องทุก Phase เสร็จก่อน

Critical Path: Admin-A → 0 → 1 → 1.5 → 1.6 → 1.7 → 2 → 6
Parallel Path: Admin-A → 0 → 3, 4, 5 → 6

Phase 1.5, 1.6, 1.7 รันพร้อมกันได้ (แต่ต้องรอ Phase 1 เสร็จก่อน)
Phase 3, 4, 5 รันพร้อมกันได้ทันที (independent หลัง Phase 0)
```

---

## 13. Edge Functions ที่ CMS ต้องการ

| Function | Trigger | ทำอะไร |
|----------|---------|--------|
| `auto-assign-seats` | pg_cron ทุกคืน หรือ on-demand | จัดที่นั่ง auto ก่อน deadline 24 ชม. |
| `calculate-refund` | เรียกจาก Booking Module ตอน cancel | คำนวณ refund จาก Policy + departure_date |
| `check-payment-deadline` | pg_cron ทุกวัน 08:00 | ตรวจ bookings ที่ถึง payment_deadline แต่ paid_amount < total_price → set payment_overdue_alerted = true + notify Staff |
| `notify-payment-reminder` | pg_cron ทุกวัน 09:00 | ส่งเตือนลูกค้าที่ยังค้างชำระ ล่วงหน้า 7 วัน + 3 วัน ก่อน deadline |
| `verify-slip` | เรียกจาก Customer/Staff upload slip | ตรวจสลิปผ่าน Slip2Go API → return result |

> **ทุก Function ให้เขียนใน `supabase/functions/` directory**
> ห้ามคำนวณ refund / ตรวจสลิป บน Client-side

---

## 14. Booking Status Flow (สมบูรณ์)

```
                    ┌─────────────┐
                    │   pending   │  ← จองแล้ว ยังไม่จ่าย
                    └──────┬──────┘
                           │ จ่ายมัดจำ >= min_deposit_amount
                           │ (Finance approve payment)
                    ┌──────▼──────┐
                    │partially_   │  ← จ่ายบางส่วน
                    │   paid      │
                    └──────┬──────┘
              ┌────────────┼────────────────────────┐
              │ ทยอยโอนได้เรื่อยๆ         ถึง deadline ยังไม่ครบ
              │ (จ่ายเท่าไรก็ได้)          → แจ้ง Staff (ไม่ Auto-cancel)
              │                           → Staff ตัดสินใจ manual cancel
              │ paid_amount >= total_price
       ┌──────▼──────┐
       │  fully_paid │  ← จ่ายครบ → เลือกที่นั่งได้
       └──────┬──────┘
              │ ออกเดินทาง
       ┌──────▼──────┐
       │  completed  │
       └─────────────┘

  cancelled  ← Staff cancel manually (ทุก status ยกเว้น completed)
```

## 15. Payment History UI (Customer Side — Out of Scope CMS แต่ต้องรู้ Data)

> CMS จัดการ config เท่านั้น — UI ฝั่งลูกค้าอยู่ใน Customer Web/App
> แต่ data model ที่ CMS กำหนดต้องรองรับ UI นี้

```
หน้า "การชำระเงิน" ของลูกค้า:

  ยอดรวมทั้งหมด:    3,500 ฿
  จ่ายแล้ว:         2,500 ฿  ████████░░  71%
  ยังค้าง:          1,000 ฿
  Deadline:         1 มีนาคม 2568

  [โอนเพิ่ม]  ← ปุ่มเปิดหน้าอัปโหลดสลิปใหม่

  ประวัติการชำระ:
  ┌────────────────────────────────────────────────┐
  │ ✅ 1,000 ฿  |  15 ม.ค. 68  |  กสิกรไทย  |  อนุมัติ  │
  │ ✅ 1,000 ฿  |  28 ม.ค. 68  |  กสิกรไทย  |  อนุมัติ  │
  │ ✅  500 ฿   |  5 ก.พ. 68   |  PromptPay |  อนุมัติ  │
  │ ⏳  500 ฿   |  10 ก.พ. 68  |  PromptPay |  รอตรวจ   │
  └────────────────────────────────────────────────┘
  รวมที่รอตรวจ: 500 ฿ (ถ้าอนุมัติ จะเหลือค้าง 500 ฿)
```
