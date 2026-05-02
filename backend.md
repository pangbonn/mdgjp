# Tour Booking System — Backend (Supabase)

> โปรเจ็คนี้เป็นส่วน Backend ใช้ Supabase เป็น BaaS (Backend-as-a-Service)
> เป็น Shared Backend สำหรับทุก Frontend: Customer Web, Customer App, Staff Web, Staff App

---

## 1. System Overview

```
┌──────────────────────────────────────────────────────────────────┐
│                        Supabase (BaaS)                           │
├──────────┬───────────┬──────────┬──────────┬────────────────────┤
│  Auth    │PostgreSQL │ Storage  │  Edge    │   Realtime         │
│          │   DB      │ (Bucket) │Functions │   Subscriptions    │
├──────────┴───────────┴──────────┴──────────┴────────────────────┤
│  Row Level Security (RLS) │ Database Triggers │ pg_cron         │
└──────────────────────────────────────────────────────────────────┘
        │               │              │              │
        ▼               ▼              ▼              ▼
  ┌──────────┐  ┌──────────────┐  ┌─────────┐  ┌──────────────┐
  │ Customer │  │ Customer App │  │  Staff  │  │  Staff App   │
  │   Web    │  │  (Flutter)   │  │   Web   │  │  (Flutter)   │
  └──────────┘  └──────────────┘  └─────────┘  └──────────────┘
```

**โปรเจ็คที่เกี่ยวข้อง:**
- `customer-web.md` — เว็บลูกค้า (Vue.js + DaisyUI)
- `customer-app.md` — แอปลูกค้า (Flutter)
- `staff-web.md` — เว็บพนักงาน (Vue.js + DaisyUI)
- `staff-app.md` — แอปพนักงาน (Flutter)

---

## 2. Supabase Services

| Service | ใช้ทำอะไร |
|---------|----------|
| **Supabase Auth** | สมัคร/ล็อกอิน, **Google Sign-In**, Social Login, JWT, Session |
| **Supabase Database** | PostgreSQL เก็บข้อมูลทั้งหมด |
| **Supabase RLS** | ควบคุมสิทธิ์ user ดูเฉพาะ booking ตัวเอง, staff ดูตาม role/assignment |
| **Supabase Storage** | เก็บรูปทัวร์, รูปอุปกรณ์, สลิปโอนเงิน, รูปตรวจสภาพ, ลายเซ็น |
| **Supabase Edge Functions** | **สร้าง QR PromptPay (Slip2Go)**, **ตรวจสลิป (Slip2Go API)**, ส่ง FCM Push, ส่ง Email, สร้าง PDF |
| **Supabase Realtime** | อัพเดตสถานะจอง/อุปกรณ์ Real-time, Live Chat staff-ลูกค้า, สถานะทริป |
| **Database Triggers** | ลด available_seats เมื่อจอง, ลด stock อุปกรณ์, แจ้ง staff เมื่อมี booking ใหม่ |

---

## 3. Authentication & User Management (Supabase Auth)

| ฟีเจอร์ | รายละเอียด |
|---------|-----------|
| สมัครสมาชิก | Email, เบอร์โทร, Social Login (Google/Facebook/LINE/Apple) |
| เข้าสู่ระบบ | Email+Password, OTP ผ่าน SMS/Email, Magic Link |
| **Google Sign-In** | **ล็อกอินผ่าน Google Account** |
| โปรไฟล์ผู้ใช้ | ชื่อ, นามสกุล, เบอร์โทร, อีเมล, รูปโปรไฟล์ |
| ยืนยันตัวตน | Email verification, Phone verification |
| ลืมรหัสผ่าน | Reset ผ่าน Email (Supabase built-in) |
| Session | JWT Token + Refresh Token (Supabase built-in) |
| Role-Based Access | user, admin, staff_sales, staff_guide, staff_equipment, staff_finance, staff_cs, staff_content |

### 3.1 Google Sign-In

**Architecture:**

```
┌───────────────┐    ┌──────────────────┐    ┌─────────────────┐
│  Flutter App  │───▶│  Google OAuth 2.0 │───▶│  Supabase Auth  │
│  / Vue.js Web │    │  Consent Screen   │    │  (JWT Session)  │
│               │◀───│  Google Account   │◀───│  profiles table │
└───────────────┘    └──────────────────┘    └─────────────────┘
```

**Flow (Mobile — Flutter):**

```
[1. ผู้ใช้กดปุ่ม "เข้าสู่ระบบด้วย Google"]
       │
       ▼
[2. Flutter เรียก google_sign_in package]
   ├── Android: เปิด Google Sign-In Dialog (One Tap)
   └── iOS: เปิด Google Sign-In Sheet
       │
       ▼
[3. ผู้ใช้เลือก Google Account + ยินยอม]
       │
       ▼
[4. ได้รับ Google ID Token + Access Token]
       │
       ▼
[5. ส่ง ID Token ไปที่ Supabase Auth]
   └── supabase.auth.signInWithIdToken(
         provider: OAuthProvider.google,
         idToken: googleIdToken,
         accessToken: googleAccessToken,
       )
       │
       ▼
[6. Supabase ตรวจสอบ Token กับ Google]
   ├── Token ถูกต้อง → สร้าง/อัพเดต user ใน auth.users
   └── Token ไม่ถูกต้อง → Return error
       │
       ▼
[7. Supabase สร้าง Session (JWT + Refresh Token)]
       │
       ▼
[8. Database Trigger: สร้าง/อัพเดต profiles]
   ├── ดึง displayName → first_name, last_name
   ├── ดึง email → email
   ├── ดึง photoUrl → avatar_url
   └── ตั้ง auth_provider = 'google'
       │
       ▼
[9. ผู้ใช้ใหม่ → หน้ากรอกข้อมูลเพิ่ม (เบอร์โทร ฯลฯ)]
   ผู้ใช้เก่า → เข้าหน้า Home ทันที
```

**Flow (Web — Vue.js):**

```
[1. ผู้ใช้กดปุ่ม "เข้าสู่ระบบด้วย Google"]
       │
       ▼
[2. เรียก supabase.auth.signInWithOAuth({ provider: 'google' })]
   └── Redirect ไปหน้า Google Consent Screen
       │
       ▼
[3. ผู้ใช้ยินยอม → Google Redirect กลับมาที่เว็บ พร้อม code]
       │
       ▼
[4. Supabase แลก code เป็น Session อัตโนมัติ]
       │
       ▼
[5. Router Guard ตรวจ Session → เข้าหน้า Home]
```

**Setup ที่ต้องทำ:**

| ขั้นตอน | Platform | รายละเอียด |
|---------|----------|-----------|
| 1 | Google Cloud Console | สร้าง Project + เปิด Google OAuth API |
| 2 | Google Cloud Console | สร้าง OAuth 2.0 Client ID (Web, Android, iOS) |
| 3 | Android | ใส่ SHA-1 / SHA-256 fingerprint ใน Google Console |
| 4 | iOS | ใส่ iOS Bundle ID + ดาวน์โหลด GoogleService-Info.plist |
| 5 | Supabase Dashboard | Authentication → Providers → เปิด Google → ใส่ Client ID + Client Secret |
| 6 | Flutter | เพิ่ม `google_sign_in` + `supabase_flutter` ใน pubspec.yaml |
| 7 | Android | ตั้งค่า `android/app/build.gradle` (minSdkVersion, SHA) |
| 8 | iOS | ตั้งค่า `ios/Runner/Info.plist` (URL Schemes, Client ID) |

**การจัดการ Account Linking:**

```
กรณีที่ 1: ผู้ใช้ใหม่ (ยังไม่เคยสมัคร)
  → สร้าง auth.users ใหม่ + สร้าง profiles ใหม่
  → Redirect ไปหน้ากรอกเบอร์โทร + ข้อมูลเพิ่มเติม

กรณีที่ 2: ผู้ใช้เก่า (เคยสมัครด้วย Email เดียวกัน)
  → Supabase จะ Link Google provider เข้ากับ account เดิม
  → ล็อกอินได้ทั้ง Email+Password และ Google

กรณีที่ 3: ผู้ใช้เก่า (เคยล็อกอินด้วย Google แล้ว)
  → ล็อกอินปกติ → เข้าหน้า Home ทันที
```

---

## 4. Database Schema (PostgreSQL)

```sql
-- ============================================
-- AUTH (Supabase Auth จัดการให้ → auth.users)
-- ============================================

-- ตาราง profiles ขยายจาก auth.users
profiles
 ├── id (UUID, FK → auth.users.id)
 ├── email
 ├── phone
 ├── first_name_th, last_name_th
 ├── first_name_en, last_name_en
 ├── avatar_url
 ├── auth_provider (email / google / facebook / apple)
 ├── google_id (nullable — Google User ID)
 ├── role (user / admin / staff_sales / staff_guide / staff_equipment / staff_finance / staff_cs / staff_content)
 ├── is_profile_complete (boolean — กรอกข้อมูลครบหรือยัง)
 ├── created_at, updated_at

-- FCM Token สำหรับ Push Notification (1 user มีได้หลาย device)
user_fcm_tokens
 ├── id (UUID, PK)
 ├── user_id (FK → profiles.id)
 ├── fcm_token (TEXT, UNIQUE)
 ├── device_type (android / ios)
 ├── device_name
 ├── is_active (boolean)
 ├── created_at, updated_at

-- ============================================
-- TOUR & PACKAGE
-- ============================================

tours
 ├── id (UUID, PK)
 ├── title_th, title_en
 ├── description_th, description_en
 ├── highlights
 ├── location (ประเทศ/จังหวัด)
 ├── duration_days, duration_nights
 ├── category (nature / culture / adventure / family ...)
 ├── cover_image_url
 ├── gallery_urls (JSONB — array of image URLs)
 ├── min_age, max_age (nullable)
 ├── conditions (JSONB — เงื่อนไขพิเศษ)
 ├── is_active (boolean)
 ├── created_at, updated_at

packages
 ├── id (UUID, PK)
 ├── tour_id (FK → tours.id)
 ├── name (Standard / Premium / VIP)
 ├── departure_date
 ├── return_date
 ├── price_adult, price_child, price_infant
 ├── total_seats
 ├── available_seats
 ├── inclusions (JSONB — สิ่งที่รวม)
 ├── exclusions (JSONB — สิ่งที่ไม่รวม)
 ├── itinerary (JSONB — กำหนดการรายวัน)
 ├── hotel_info
 ├── early_bird_discount (nullable)
 ├── status (open / full / closed)
 ├── created_at, updated_at

-- ============================================
-- EQUIPMENT (อุปกรณ์เช่า)
-- ============================================

equipment_categories
 ├── id, name_th, name_en, icon_url, sort_order

equipments
 ├── id (UUID, PK)
 ├── category_id (FK → equipment_categories.id)
 ├── name_th, name_en
 ├── description
 ├── image_url
 ├── sizes (JSONB — ["S","M","L","XL"] or ["Free Size"])
 ├── price_per_day
 ├── price_per_trip
 ├── deposit_amount (ค่ามัดจำ)
 ├── total_stock
 ├── available_stock
 ├── condition (new / good / fair)
 ├── status (available / reserved / maintenance)
 ├── created_at, updated_at

-- อุปกรณ์ที่ผูกกับทัวร์ (แนะนำให้เช่า)
tour_equipments
 ├── id, tour_id (FK), equipment_id (FK), is_recommended, sort_order

-- ============================================
-- BOOKING (การจอง)
-- ============================================

bookings
 ├── id (UUID, PK)
 ├── booking_code (unique — BK-YYYYMMDD-XXXXX)
 ├── user_id (FK → profiles.id)
 ├── package_id (FK → packages.id)
 ├── status (pending / confirmed / partially_paid / fully_paid / cancelled / completed)
 ├── num_adults, num_children, num_infants
 ├── package_price
 ├── equipment_rental_price
 ├── equipment_deposit
 ├── addon_price
 ├── discount_amount
 ├── total_price
 ├── coupon_id (FK, nullable)
 ├── notes
 ├── created_at, updated_at

travelers
 ├── id (UUID, PK)
 ├── booking_id (FK → bookings.id)
 ├── title (นาย / นาง / นางสาว / เด็กชาย / เด็กหญิง)
 ├── first_name_th, last_name_th
 ├── first_name_en, last_name_en
 ├── gender (male / female)
 ├── date_of_birth
 ├── age_type (adult / child / infant)
 ├── id_card_number / passport_number
 ├── nationality
 ├── phone, email
 ├── special_food (vegetarian / halal / allergy / none)
 ├── special_needs
 ├── emergency_contact_name, emergency_contact_phone
 ├── created_at

equipment_rentals
 ├── id (UUID, PK)
 ├── booking_id (FK → bookings.id)
 ├── equipment_id (FK → equipments.id)
 ├── traveler_id (FK → travelers.id — ใครใช้)
 ├── size (S/M/L/XL/Free)
 ├── rental_type (per_day / per_trip)
 ├── rental_days
 ├── rental_price
 ├── deposit_amount
 ├── status (reserved / picked_up / in_use / returned / inspected / deposit_returned / deposit_deducted / cancelled)
 ├── pickup_date, return_date
 ├── pickup_photo_url (ถ่ายก่อนส่งมอบ)
 ├── return_photo_url (ถ่ายหลังคืน)
 ├── signature_url (ลายเซ็นดิจิทัล)
 ├── inspection_result (good / minor_damage / major_damage / lost)
 ├── inspection_notes
 ├── inspected_by (FK → profiles.id — Equipment Officer)
 ├── created_at, updated_at

-- ============================================
-- VAN & SEAT ASSIGNMENT (รถตู้ + ที่นั่ง)
-- ============================================

vans
 ├── id (UUID, PK)
 ├── name (เช่น "รถตู้ VIP คันที่ 1")
 ├── license_plate (ทะเบียนรถ)
 ├── total_seats (จำนวนที่นั่งทั้งหมด)
 ├── seat_layout (JSONB — ผังที่นั่ง rows/columns)
 ├── driver_name, driver_phone
 ├── is_active (boolean)
 ├── created_at, updated_at

trip_vans
 ├── id (UUID, PK)
 ├── package_id (FK → packages.id — ทริปไหน)
 ├── van_id (FK → vans.id — รถคันไหน)
 ├── guide_id (FK → profiles.id — Guide ดูแลรถคันนี้, nullable)
 ├── van_order (int — ลำดับรถ: คันที่ 1, 2, 3...)
 ├── created_at

seat_assignments
 ├── id (UUID, PK)
 ├── trip_van_id (FK → trip_vans.id — รถคันไหน)
 ├── traveler_id (FK → travelers.id — ผู้เดินทางคนไหน)
 ├── booking_id (FK → bookings.id)
 ├── seat_code (TEXT — เช่น "1-A", "2-B", "3-C")
 ├── seat_row (int)
 ├── seat_column (TEXT — A, B, C)
 ├── is_locked (boolean — ล็อคสำหรับคนขับ/ไกด์)
 ├── assigned_by (system / customer / staff)
 ├── created_at, updated_at

-- ============================================
-- PAYMENT (การชำระเงิน)
-- ============================================

payments
 ├── id (UUID, PK)
 ├── booking_id (FK → bookings.id)
 ├── payment_ref (unique — PAY-YYYYMMDD-XXXXX)
 ├── amount
 ├── payment_type (full / deposit / remaining)
 ├── payment_method (promptpay_qr / bank_transfer)
 ├── status (pending / verifying / auto_approved / pending_review / success / rejected / expired)
 ├── slip_url (Supabase Storage URL)
 ├── qr_payload (TEXT — QR data string จาก Slip2Go)
 ├── qr_image_url (TEXT — QR image URL จาก Slip2Go)
 ├── qr_expired_at (TIMESTAMPTZ)
 ├── verified_amount (จำนวนเงินจริงจาก Slip2Go)
 ├── verified_by (FK → profiles.id — Finance Staff, nullable)
 ├── verified_at
 ├── rejection_reason
 ├── transaction_ref (เลขอ้างอิงธนาคาร — unique เพื่อป้องกันซ้ำ)
 ├── sender_bank, sender_name
 ├── created_at, updated_at

slip_verification_logs
 ├── id (UUID, PK)
 ├── payment_id (FK → payments.id)
 ├── slip2go_response (JSONB — raw response จาก Slip2Go API)
 ├── is_valid (boolean)
 ├── amount_matched (boolean)
 ├── receiver_matched (boolean)
 ├── ref_unique (boolean — transaction ref ไม่ซ้ำ)
 ├── verification_method (auto / manual)
 ├── created_at

bank_accounts
 ├── id (UUID, PK)
 ├── bank_name (เช่น "กสิกรไทย")
 ├── bank_code (เช่น "KBANK")
 ├── account_number
 ├── account_name
 ├── promptpay_id (nullable — เบอร์โทร / Tax ID)
 ├── promptpay_type (phone / tax_id)
 ├── is_primary (boolean)
 ├── is_active (boolean)
 ├── created_at

refund_requests
 ├── id (UUID, PK)
 ├── booking_id (FK → bookings.id)
 ├── payment_id (FK → payments.id)
 ├── refund_type (booking_cancel / equipment_deposit)
 ├── original_amount
 ├── refund_amount
 ├── refund_percentage
 ├── reason
 ├── status (pending / approved / rejected / completed)
 ├── approved_by (FK → profiles.id)
 ├── bank_account_info (JSONB — บัญชีลูกค้าที่จะคืนเงินให้)
 ├── completed_at
 ├── created_at, updated_at

-- ============================================
-- EXPENSE (รายจ่าย)
-- ============================================

expense_categories
 ├── id, name_th, name_en, icon, sort_order

expenses
 ├── id (UUID, PK)
 ├── category_id (FK → expense_categories.id)
 ├── package_id (FK → packages.id, nullable — เฉพาะทริป / null = ทั่วไป)
 ├── amount
 ├── expense_date
 ├── paid_by (FK → profiles.id — Staff คนไหนจ่าย)
 ├── payment_method (cash / transfer / card)
 ├── receipt_urls (JSONB — array of Supabase Storage URLs)
 ├── notes
 ├── status (draft / submitted / approved / rejected)
 ├── approved_by (FK → profiles.id, nullable)
 ├── approved_at
 ├── rejection_reason
 ├── created_by (FK → profiles.id)
 ├── created_at, updated_at

reimbursements
 ├── id (UUID, PK)
 ├── expense_id (FK → expenses.id)
 ├── staff_id (FK → profiles.id)
 ├── amount
 ├── status (pending / approved / paid / rejected)
 ├── approved_by (FK → profiles.id, nullable)
 ├── paid_at
 ├── bank_account_info (JSONB)
 ├── created_at, updated_at

-- ============================================
-- REVIEW & COUPON
-- ============================================

reviews
 ├── id, booking_id (FK), user_id (FK), tour_id (FK)
 ├── rating (1-5), comment, photos (JSONB)
 ├── reply (TEXT — staff ตอบกลับ), replied_by, replied_at
 ├── is_visible, created_at

coupons
 ├── id, code (unique), discount_type (percent / fixed)
 ├── discount_value, min_order_amount
 ├── max_uses, current_uses
 ├── valid_from, valid_until
 ├── is_active, created_at

-- ============================================
-- USER FEATURES
-- ============================================

saved_travelers
 ├── id, user_id (FK), title, first_name_th, last_name_th
 ├── first_name_en, last_name_en, gender, date_of_birth
 ├── id_card_number, passport_number, nationality
 ├── phone, email, special_food, special_needs
 ├── created_at, updated_at

wishlists
 ├── id, user_id (FK), tour_id (FK), created_at

notifications
 ├── id, user_id (FK), title, body
 ├── type (booking / payment / reminder / promo / equipment)
 ├── data (JSONB — deep link info)
 ├── is_read, created_at

scheduled_notifications
 ├── id, user_id (FK), booking_id (FK, nullable)
 ├── notification_type, scheduled_at
 ├── is_sent, sent_at
 ├── created_at

-- ============================================
-- STAFF (พนักงาน)
-- ============================================

staff_profiles
 ├── id (FK → profiles.id)
 ├── employee_code, department, position
 ├── hire_date, supervisor_id (FK → profiles.id)
 ├── is_active, created_at

staff_assignments
 ├── id, staff_id (FK), package_id (FK), role_in_trip (guide / driver / equipment_officer)
 ├── assigned_at

staff_schedules
 ├── id, staff_id (FK), date, shift_type (morning / afternoon / full)
 ├── is_day_off, notes, created_at

-- ============================================
-- TRIP MANAGEMENT (จัดการทริป)
-- ============================================

trip_checkins
 ├── id, package_id (FK), traveler_id (FK)
 ├── checked_in_by (FK → profiles.id — Guide)
 ├── check_in_method (qr_scan / manual)
 ├── status (checked_in / no_show / late)
 ├── checked_in_at

trip_status_logs
 ├── id, package_id (FK), status (not_started / started / day_1 / day_2 / ... / completed)
 ├── updated_by (FK → profiles.id)
 ├── gps_lat, gps_lng (nullable)
 ├── notes, created_at

incident_reports
 ├── id, package_id (FK), reported_by (FK → profiles.id)
 ├── type (accident / illness / equipment_damage / other)
 ├── description, photo_urls (JSONB)
 ├── severity (low / medium / high / critical)
 ├── is_resolved, resolved_at, resolved_notes
 ├── created_at

-- ============================================
-- CUSTOMER SERVICE (บริการลูกค้า)
-- ============================================

support_tickets
 ├── id, ticket_code (unique), user_id (FK)
 ├── booking_id (FK, nullable)
 ├── subject, description
 ├── category (booking_change / cancel / complaint / inquiry / other)
 ├── priority (low / medium / high / urgent)
 ├── status (open / in_progress / resolved / closed)
 ├── assigned_to (FK → profiles.id)
 ├── created_at, updated_at, resolved_at

ticket_messages
 ├── id, ticket_id (FK), sender_id (FK → profiles.id)
 ├── message, attachment_urls (JSONB)
 ├── is_internal_note (boolean)
 ├── created_at

chat_conversations
 ├── id, user_id (FK), staff_id (FK, nullable)
 ├── status (waiting / active / closed)
 ├── created_at, updated_at

chat_messages
 ├── id, conversation_id (FK), sender_id (FK → profiles.id)
 ├── message, attachment_url
 ├── is_read, created_at

-- ============================================
-- STAFF ACTIVITY LOG
-- ============================================

staff_activity_logs
 ├── id, staff_id (FK → profiles.id)
 ├── action (verify_slip / approve_refund / check_in / update_trip_status / approve_expense / ...)
 ├── target_type (booking / payment / equipment_rental / expense / ticket)
 ├── target_id (UUID)
 ├── details (JSONB)
 ├── ip_address
 ├── created_at
```

---

## 5. Edge Functions (Supabase — Deno)

```
supabase/functions/
 │
 ├── generate-qr-promptpay/
 │   ├── เรียก Slip2Go API → สร้าง PromptPay QR
 │   ├── Input: promptpay_id, account_name, amount
 │   ├── Output: qr_data (string) + qr_image_url
 │   └── เก็บ qr_payload + qr_expired_at ลง payments table
 │
 ├── verify-slip/
 │   ├── เรียก Slip2Go API → ตรวจสลิป
 │   ├── Input: slip_image_url หรือ slip_base64
 │   ├── Process:
 │   │   ├── 1. ส่งรูปสลิปไป Slip2Go
 │   │   ├── 2. รับผลลัพธ์ (amount, sender, receiver, ref, is_valid)
 │   │   ├── 3. เปรียบเทียบกับ payment record
 │   │   ├── 4. ตรวจ ref ไม่ซ้ำ (query slip_verification_logs)
 │   │   └── 5. อัพเดต payment status + บันทึก log
 │   ├── Output: verification_result (pass / fail / review)
 │   └── Side Effects:
 │       ├── pass → อัพเดต booking status + ส่ง notification
 │       ├── review → แจ้ง Finance Staff
 │       └── fail → แจ้งลูกค้า
 │
 ├── check-expired-payments/ (Scheduled — ทุก 5 นาที via pg_cron)
 │   ├── ตรวจ QR ที่หมดอายุ (qr_expired_at < now)
 │   └── อัพเดต status: expired → แจ้งลูกค้าสร้าง QR ใหม่
 │
 ├── send-fcm-notification/
 │   ├── ส่ง Push Notification ผ่าน Firebase Cloud Messaging HTTP v1 API
 │   ├── Input: user_id, title, body, data (deep link)
 │   ├── ดึง FCM Token จาก user_fcm_tokens
 │   └── ส่งไปทุก device ของ user
 │
 ├── send-email/
 │   ├── ส่ง Email (Booking Confirmation, Payment Receipt, etc.)
 │   └── ใช้ Resend / SendGrid
 │
 ├── generate-pdf/
 │   ├── สร้าง PDF (Voucher, Invoice, e-Tax Invoice)
 │   └── ใช้ pdf-lib (Deno)
 │
 └── scheduled-notifications/ (Scheduled — ทุกวัน 09:00 via pg_cron)
     ├── ตรวจ booking ที่ต้องเตือนชำระเงิน
     ├── ตรวจ booking ที่เดินทางใน 7 วัน
     ├── ตรวจ booking ที่เดินทางพรุ่งนี้
     ├── ตรวจ booking ที่ต้องคืนอุปกรณ์วันนี้
     └── ตรวจ booking ที่เดินทางเสร็จ 1 วัน → ขอรีวิว
```

---

## 6. Payment — Slip2Go Integration

### 6.1 Slip2Go API

```
Slip2Go (https://slip2go.com)
 │
 ├── บริการ AI ตรวจสลิปโอนเงิน + สร้าง QR PromptPay
 ├── เชื่อมต่อ API ธนาคารโดยตรง → ตรวจสอบถูกต้อง 100%
 ├── ป้องกันสลิปปลอม / สลิปตัดต่อ
 ├── รองรับธนาคาร 20+ แห่ง
 │   ├── กสิกรไทย (KBank), ไทยพาณิชย์ (SCB)
 │   ├── กรุงไทย (KTB), กรุงเทพ (BBL)
 │   ├── กรุงศรี (BAY), ทหารไทยธนชาต (TTB)
 │   ├── ออมสิน (GSB) และอื่นๆ อีก 13+ ธนาคาร
 │
 ├── API Endpoints:
 │   ├── ตรวจสลิปจาก QR Code (Scan QR บนสลิป)
 │   ├── ตรวจสลิปจากรูปภาพ (Image Upload)
 │   ├── ตรวจสลิปจาก Base64
 │   ├── ตรวจสลิปจาก URL (Supabase Storage URL)
 │   ├── สร้าง QR Code PromptPay (Data String)
 │   ├── สร้าง QR Code PromptPay (Image URL — ใช้ได้ 24 ชม.)
 │   └── ดึงข้อมูลสลิปเก่า / ข้อมูลบัญชี
 │
 ├── ข้อมูลที่ส่งกลับ:
 │   ├── amount, date/time, sender bank, sender name
 │   ├── receiver bank, receiver name, transaction ref
 │   └── is_valid (valid / invalid / suspicious)
 │
 └── ราคา:
     ├── ทดลองฟรี: 100 สลิป (7 วัน)
     ├── Basic: ฿88 / 400 สลิป / 30 วัน
     ├── Standard: ฿1,388 / 12,500 สลิป / 30 วัน
     ├── Premium: ฿4,888 / 50,000 สลิป / 30 วัน
     └── ส่วนลด: -5% (3 เดือน), -10% (6 เดือน)
```

### 6.2 Slip2Go Setup

| ขั้นตอน | รายละเอียด |
|---------|-----------|
| 1 | สมัครบัญชี Slip2Go ที่ https://app.slip2go.com |
| 2 | เลือกแพ็คเกจ (เริ่มต้น Basic ฿88/เดือน หรือ ทดลองฟรี 100 สลิป) |
| 3 | เปิดใช้งาน API Connect ใน Dashboard |
| 4 | ได้รับ API Key / Token |
| 5 | เพิ่มข้อมูลบัญชีธนาคาร / PromptPay ID ของบริษัท |
| 6 | เก็บ API Key ใน Supabase Edge Function Secrets |
| 7 | สร้าง Edge Functions (generate-qr, verify-slip) |
| 8 | ทดสอบ: สร้าง QR → โอนเงิน → อัพโหลดสลิป → ตรวจสอบ |

### 6.3 Payment Status Flow

```
pending ──▶ verifying ──▶ auto_approved ──▶ success
                │                              ▲
                ├──▶ pending_review ────────────┘
                │         │                (Finance ยืนยัน)
                │         └──▶ rejected ──▶ pending (ให้ชำระใหม่)
                │
                └──▶ auto_rejected ──▶ pending (ให้อัพโหลดใหม่)

expired (หมดเวลา 30 นาที ไม่อัพโหลดสลิป) ──▶ pending (สร้าง QR ใหม่)
```

### 6.4 Fraud Prevention

```
มาตรการป้องกัน:
 ├── ตรวจ Transaction Ref ไม่ซ้ำ (ป้องกันใช้สลิปเดิมซ้ำ)
 ├── ตรวจวันเวลาโอน (ต้องภายใน 24 ชม.)
 ├── ตรวจบัญชีปลายทาง (ต้องตรงกับบัญชีบริษัท)
 ├── ตรวจจำนวนเงิน (ต้อง >= จำนวนที่ต้องจ่าย)
 ├── Slip2Go ตรวจสลิปปลอม/ตัดต่อ (AI Detection)
 ├── Rate Limit — จำกัดจำนวนครั้งอัพโหลดสลิปต่อ Booking (สูงสุด 5 ครั้ง)
 ├── QR Code หมดอายุ 30 นาที (ป้องกัน replay)
 └── Staff Activity Log — บันทึกทุกการยืนยัน/ปฏิเสธสลิป
```

---

## 7. Firebase Cloud Messaging (FCM)

### Architecture

```
┌─────────────┐     ┌──────────────────────┐     ┌─────────────────┐
│ Flutter App │────▶│  Firebase Cloud       │────▶│  Android (FCM)  │
│             │     │  Messaging (FCM)      │     └─────────────────┘
│ firebase_   │     │                       │     ┌─────────────────┐
│ messaging   │     │  ┌─────────────────┐  │────▶│  iOS (APNs)     │
└─────────────┘     │  │ FCM Server Key  │  │     └─────────────────┘
                    │  └─────────────────┘  │
┌─────────────┐     │                       │
│  Supabase   │────▶│  HTTP v1 API /        │
│  Edge       │     │  Admin SDK            │
│  Functions  │     └──────────────────────┘
└─────────────┘
```

### Firebase Setup

| ขั้นตอน | รายละเอียด |
|---------|-----------|
| 1 | สร้าง Firebase Project ใน Firebase Console |
| 2 | เพิ่ม Android App → ดาวน์โหลด `google-services.json` → ใส่ใน `android/app/` |
| 3 | เพิ่ม iOS App → ดาวน์โหลด `GoogleService-Info.plist` → ใส่ใน `ios/Runner/` |
| 4 | iOS: เปิด Push Notifications + Background Modes ใน Xcode |
| 5 | iOS: สร้าง APNs Key ใน Apple Developer → อัพโหลดใน Firebase Console |
| 6 | สร้าง Firebase Service Account Key (JSON) → ใส่ใน Supabase Edge Function secrets |
| 7 | Flutter: เพิ่ม `firebase_core`, `firebase_messaging`, `flutter_local_notifications` |
| 8 | Flutter: เรียก `FirebaseMessaging.instance.requestPermission()` ตอนเปิด App |
| 9 | Flutter: เก็บ FCM Token → บันทึกลง Supabase `user_fcm_tokens` table |
| 10 | Supabase: สร้าง Edge Function สำหรับส่ง FCM ผ่าน HTTP v1 API |

### Notification Channels (Android)

| Channel ID | ชื่อ | รายละเอียด |
|------------|-----|-----------|
| `booking_channel` | การจอง | จองสำเร็จ, ยืนยันชำระเงิน, เปลี่ยนแปลง |
| `payment_channel` | การชำระเงิน | เตือนจ่าย, คืนเงิน, มัดจำ |
| `reminder_channel` | เตือนความจำ | ก่อนเดินทาง, รับ/คืนอุปกรณ์ |
| `promo_channel` | โปรโมชั่น | ทัวร์แนะนำ, ส่วนลด, Flash Sale |
| `equipment_channel` | อุปกรณ์ | สถานะเช่า, ตรวจสภาพ, คืนมัดจำ |
| `staff_channel` | สำหรับ Staff | Booking ใหม่, สลิปรอตรวจ, ทริปพรุ่งนี้ |

### Notification Payload ตัวอย่าง

```json
{
  "message": {
    "token": "user_fcm_token_here",
    "notification": {
      "title": "จองสำเร็จ!",
      "body": "การจองทัวร์เชียงใหม่ 3 วัน 2 คืน ได้รับการยืนยันแล้ว",
      "image": "https://xxx.supabase.co/storage/v1/tour-images/chiangmai.jpg"
    },
    "data": {
      "type": "booking_confirmed",
      "booking_id": "BK-20260208-001",
      "deep_link": "/bookings/BK-20260208-001"
    },
    "android": {
      "priority": "high",
      "notification": {
        "channel_id": "booking_channel",
        "click_action": "FLUTTER_NOTIFICATION_CLICK"
      }
    },
    "apns": {
      "payload": {
        "aps": { "badge": 1, "sound": "default" }
      }
    }
  }
}
```

### Scheduled Notifications (pg_cron)

```
ทุกวัน 09:00 → ตรวจ booking ที่ต้องเตือนชำระเงิน
ทุกวัน 09:00 → ตรวจ booking ที่เดินทางใน 7 วัน
ทุกวัน 09:00 → ตรวจ booking ที่เดินทางพรุ่งนี้
ทุกวัน 18:00 → ตรวจ booking ที่ต้องคืนอุปกรณ์วันนี้
ทุกวัน 10:00 → ตรวจ booking ที่เดินทางเสร็จ 1 วัน → ขอรีวิว
```

---

## 8. Storage Buckets (Supabase Storage)

| Bucket | เก็บอะไร | Access |
|--------|---------|--------|
| `tour-images` | รูปภาพทัวร์ / Gallery | Public (ใครก็ดูได้) |
| `equipment-images` | รูปอุปกรณ์ | Public |
| `payment-slips` | สลิปโอนเงิน | Private (เฉพาะ owner + staff) |
| `equipment-photos` | รูปตรวจสภาพอุปกรณ์ (ก่อน/หลัง) | Private (เฉพาะ staff) |
| `signatures` | ลายเซ็นดิจิทัล | Private (เฉพาะ staff) |
| `expense-receipts` | ใบเสร็จ/สลิปรายจ่ายของ Staff | Private (เฉพาะ staff) |
| `user-avatars` | รูปโปรไฟล์ผู้ใช้ | Public |
| `trip-gallery` | รูปภาพกิจกรรมจาก Guide | Public (หลังอนุมัติ) |
| `blog-images` | รูปภาพบทความ/Blog | Public |
| `documents` | PDF Voucher, Invoice, e-Tax | Private (เฉพาะ owner) |

---

## 9. Monitoring & CI/CD

```
CI/CD:
 ├── GitHub Actions
 ├── Supabase CLI (DB Migration)
 │   ├── supabase db push (deploy migrations)
 │   ├── supabase functions deploy (deploy edge functions)
 │   └── supabase db reset (reset local dev)
 └── Environment: Staging → Production

Monitoring:
 ├── Sentry (Error Tracking — Edge Functions)
 ├── Supabase Dashboard (DB metrics, Auth metrics)
 └── Firebase Analytics
```
