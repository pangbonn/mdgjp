# Marda Tours — Customer Web Blueprint

> เว็บไซต์ฝั่งลูกค้า — อ้างอิงสถานะจริง ณ 2026-02-22 (post-migration 020)
> Staff Web: `apps/staff-web/` | Backend DB: `supabase/migrations/`

---

## 1. Framework Recommendation

```
┌─────────────────────────────────────────────────────────────┐
│           RECOMMENDED: Nuxt 3 (SSR)                          │
│                                                              │
│  Framework:    Nuxt 3 (Vue 3 + Composition API)             │
│  Rendering:    SSR (ครั้งแรก) + SPA (navigation)            │
│  CSS:          TailwindCSS v3 + DaisyUI v4                   │
│  State:        Pinia (useNuxtApp / useState)                 │
│  Supabase:     @supabase/supabase-js + @nuxtjs/supabase      │
│  Form:         VeeValidate + Yup                             │
│  i18n:         @nuxtjs/i18n (ไทย + English)                 │
│  SEO:          useSeoMeta + nuxt-og-image                    │
│  Icons:        @iconify/vue (heroicons, lucide)              │
│  Deploy:       Vercel / Netlify (Edge Function)              │
└─────────────────────────────────────────────────────────────┘

เหตุผล: SSR จำเป็นสำหรับ SEO ทัวร์ (Google crawl หน้า tour detail)
       Nuxt 3 ใช้ Vue 3 เหมือน staff-web ทุกอย่าง
       @nuxtjs/supabase ช่วย handle auth cookie ฝั่ง server ได้ทันที
```

### Dependencies

```json
{
  "dependencies": {
    "nuxt": "^3.x",
    "@nuxtjs/supabase": "^1.x",
    "@nuxtjs/i18n": "^8.x",
    "@nuxtjs/tailwindcss": "^6.x",
    "daisyui": "^4.x",
    "pinia": "^2.x",
    "@pinia/nuxt": "^0.x",
    "vee-validate": "^4.x",
    "yup": "^1.x",
    "@vueuse/core": "^11.x",
    "@vueuse/nuxt": "^10.x",
    "dayjs": "^1.x",
    "swiper": "^11.x",
    "qrcode.vue": "^3.x"
  }
}
```

### Environment Variables

```env
SUPABASE_URL=https://xxx.supabase.co
SUPABASE_KEY=eyJxxx...                # anon key (public)
NUXT_PUBLIC_APP_URL=https://mardatours.com
NUXT_PUBLIC_SUPABASE_URL=${SUPABASE_URL}
NUXT_PUBLIC_SUPABASE_KEY=${SUPABASE_KEY}
```

---

## 2. Supabase Tables ที่ Client ใช้ได้

### 2.1 tours — ข้อมูลทัวร์ (master)

```typescript
interface Tour {
  id: string
  title_th: string
  title_en: string | null
  description_th: string | null
  description_en: string | null       // ← เพิ่มแล้ว (migration 011 + TourEditor fix)
  highlights: string | null           // markdown/plain text
  location: string
  duration_days: number
  duration_nights: number
  category: 'nature'|'culture'|'adventure'|'family'|'luxury'|'cruise'|'other'
  cover_image_url: string | null
  gallery_urls: string[]              // JSONB ["url1","url2"]
  min_age: number | null
  max_age: number | null
  conditions: Record<string, any>     // JSONB {"require_passport": true}
  is_active: boolean
  created_at: string
  updated_at: string
}
```

**RLS:** `is_active = true` → ทุกคน (anon + authenticated) อ่านได้

---

### 2.2 packages — แพ็คเกจ / รอบเดินทาง

```typescript
interface Package {
  id: string
  tour_id: string
  name: string                        // "Standard", "Premium", "VIP"
  departure_date: string              // "2026-03-15"
  return_date: string
  price_adult: number
  price_child: number
  price_infant: number
  total_seats: number
  available_seats: number
  inclusions: string[]                // JSONB
  exclusions: string[]                // JSONB
  itinerary: Array<{                  // JSONB
    day: number
    title: string
    activities: string[]
  }>
  hotel_info: string | null
  early_bird_discount: number | null  // % ส่วนลด
  early_bird_deadline: string | null
  min_participants: number            // สำหรับ tentative package
  status: 'tentative'|'open'|'full'|'closed'|'cancelled'
}
```

**RLS (post-migration 020):**
```sql
-- ลูกค้าเห็น: tentative + open + full
-- staff เห็น: ทั้งหมด (has_permission)
status IN ('tentative', 'open', 'full')
OR has_permission('packages.read')
OR has_permission('content.manage_packages')
```

> **tentative** = เปิดรับความสนใจ ยังไม่ถึง quota → แสดง "สนใจ" แทนปุ่มจอง
> **open** = เปิดจองปกติ
> **full** = เต็มแล้ว → แสดง "เต็ม" + อาจรับ waitlist

---

### 2.3 bookings — การจอง (ลูกค้าเห็นเฉพาะของตัวเอง)

```typescript
interface Booking {
  id: string
  booking_code: string                // "BK-20260308-A1B2C"
  user_id: string
  package_id: string
  coupon_id: string | null
  created_by: string | null           // null = จองเอง, มีค่า = staff สร้างให้
  num_adults: number
  num_children: number
  num_infants: number
  package_price: number
  equipment_rental_price: number
  equipment_deposit: number
  addon_price: number
  discount_amount: number
  total_price: number
  status: 'pending'|'confirmed'|'partially_paid'|'fully_paid'|'cancelled'|'completed'
  notes: string | null
  cancel_reason: string | null
  cancelled_at: string | null
  // ← เพิ่มจาก migration 021
  refund_bank_info: {
    type: 'bank' | 'promptpay'
    bank_name?: string        // "กสิกรไทย", "ไทยพาณิชย์"
    bank_code?: string        // "KBANK", "SCB", "BBL"
    account_number?: string
    account_name?: string
    promptpay_id?: string     // เบอร์โทร 10 หลัก
  }
}
```

**RLS:** ลูกค้าอ่าน/สร้างของตัวเอง (`user_id = auth.uid()`)
ลูกค้ายกเลิกเองได้เฉพาะ `status = 'pending'`

---

### 2.4 travelers — ผู้โดยสาร (ลูกค้าแก้ไขได้)

```typescript
interface Traveler {
  id: string
  booking_id: string
  title: 'นาย'|'นาง'|'นางสาว'|'เด็กชาย'|'เด็กหญิง'|'Mr.'|'Mrs.'|'Ms.'
  first_name_th: string
  last_name_th: string
  first_name_en: string | null
  last_name_en: string | null
  gender: 'male'|'female'|'other'
  date_of_birth: string | null
  age_type: 'adult'|'child'|'infant'
  id_card_number: string | null       // บัตรประชาชน 13 หลัก
  passport_number: string | null
  nationality: string                 // default "Thai"
  phone: string | null
  email: string | null
  special_food: 'none'|'vegetarian'|'vegan'|'halal'|'allergy'|'other'
  food_allergy_detail: string | null
  special_needs: string | null
  emergency_contact_name: string | null
  emergency_contact_phone: string | null
  emergency_contact_relation: string | null
}
```

**RLS (post-migration 020):**
- SELECT: ลูกค้าเห็นเฉพาะผู้โดยสารในการจองของตัวเอง
- INSERT: ลูกค้าเพิ่มได้ในการจองของตัวเอง
- UPDATE: ลูกค้าแก้ไขได้ (`travelers_update_own` — **ใหม่จาก migration 020**)

---

### 2.5 payments — การชำระเงิน

```typescript
interface Payment {
  id: string
  booking_id: string
  payment_ref: string                 // "PAY-20260308-X9Y2Z"
  amount: number
  payment_type: 'deposit'|'remaining'|'full'
  payment_method: 'promptpay_qr'|'bank_transfer'
  status: 'pending'|'verifying'|'auto_approved'|'pending_review'|'success'|'rejected'|'expired'
  slip_url: string | null
  slip_uploaded_at: string | null
  qr_payload: string | null
  qr_image_url: string | null
  qr_expired_at: string | null
  verified_amount: number | null
  sender_bank: string | null
  sender_name: string | null
  created_at: string
}
```

**RLS:** ลูกค้า SELECT/INSERT ของตัวเอง + อัปโหลดสลิปได้ (`status = 'pending'`)

---

### 2.6 bank_accounts — บัญชีบริษัท (แสดงหน้าชำระเงิน)

```typescript
interface BankAccount {
  id: string
  bank_name: string                   // "กสิกรไทย", "ไทยพาณิชย์"
  bank_code: string                   // "KBANK", "SCB", "BBL"
  account_number: string
  account_name: string
  promptpay_id: string | null
  promptpay_type: 'phone'|'tax_id' | null
  is_primary: boolean
  qr_image_url: string | null         // ← เพิ่มจาก migration 019
  is_active: boolean
}
```

**RLS:** `is_active = true` → ทุกคนอ่านได้ (ไม่ต้อง login)

---

### 2.7 coupons — ตรวจสอบโค้ดส่วนลด

```typescript
interface Coupon {
  id: string
  code: string
  discount_type: 'percent'|'fixed'
  discount_value: number
  min_order_amount: number
  max_uses: number | null
  current_uses: number
  valid_from: string
  valid_until: string | null
  is_active: boolean
}
```

**RLS:** `is_active = true` → ลูกค้าอ่านได้ (ตรวจโค้ด)

---

### 2.8 package_interests — แจ้งความสนใจ (tentative)

```typescript
interface PackageInterest {
  id: string
  package_id: string
  user_id: string | null              // null = ยังไม่ login
  name: string
  phone: string | null
  email: string | null
  notes: string | null
}
```

**RLS:** INSERT ไม่ต้อง login (`WITH CHECK (true)`)
ลูกค้า authenticated เห็นของตัวเอง

---

### 2.9 seat_assignments — เลือกที่นั่ง

**RLS:** ลูกค้า SELECT/INSERT/DELETE เฉพาะที่นั่งในการจองของตัวเอง

---

### 2.10 special_food_options — ตัวเลือกอาหาร (master data)

```typescript
interface SpecialFoodOption {
  code: string        // "none","vegetarian","vegan","halal","allergy","other"
  label_th: string
  label_en: string
  description_th: string | null
  icon: string        // emoji
  sort_order: number
}
```

**RLS:** `is_active = true` → ทุกคนอ่านได้ (ไม่ต้อง login)

---

## 3. RLS Matrix — สรุปสิทธิ์ Client

| Table | anon | authenticated (ลูกค้า) | หมายเหตุ |
|-------|------|----------------------|----------|
| `tours` | SELECT (active) | SELECT (active) | |
| `packages` | SELECT (tentative/open/full) | SELECT (tentative/open/full) | post-020 |
| `package_interests` | INSERT | SELECT (own) + INSERT | |
| `bookings` | ✗ | SELECT/INSERT (own), UPDATE cancel(pending) | |
| `travelers` | ✗ | SELECT/INSERT/UPDATE (own) | UPDATE ใหม่จาก 020 |
| `payments` | ✗ | SELECT/INSERT (own), UPDATE slip (pending) | |
| `refund_requests` | ✗ | SELECT/INSERT (own) | |
| `seat_assignments` | ✗ | SELECT/INSERT/DELETE (own) | |
| `bank_accounts` | SELECT (active) | SELECT (active) | |
| `coupons` | SELECT (active) | SELECT (active) | |
| `special_food_options` | SELECT (active) | SELECT (active) | |
| `vans` | ✗ | ✗ | staff only |
| `trip_vans` | ✗ | ✗ | staff only |

---

## 4. Supabase Query Examples

### 4.1 ดึงทัวร์ + แพ็คเกจ (Tour Detail Page)

```typescript
// ดึง tour + packages ที่ visible ต่อลูกค้า
const { data: tour } = await supabase
  .from('tours')
  .select(`
    *,
    packages (
      id, name, departure_date, return_date,
      price_adult, price_child, price_infant,
      available_seats, total_seats, status,
      inclusions, exclusions, itinerary,
      early_bird_discount, early_bird_deadline,
      min_participants
    )
  `)
  .eq('id', tourId)
  .eq('is_active', true)
  .single()

// packages ที่ได้: status IN ('tentative','open','full') → RLS กรองให้อัตโนมัติ
```

### 4.2 แจ้งความสนใจ tentative package

```typescript
await supabase.from('package_interests').insert({
  package_id: packageId,
  user_id: user?.id ?? null,          // null ได้ถ้ายังไม่ login
  name: form.name,
  phone: form.phone,
  email: form.email,
  notes: form.notes,
})
```

### 4.3 สร้าง Booking (รวม refund_bank_info)

```typescript
// ต้อง login แล้ว (Google Sign In ก่อนถึง step นี้)
const { data: booking } = await supabase
  .from('bookings')
  .insert({
    user_id: user.id,
    package_id: packageId,
    coupon_id: selectedCouponId ?? null,
    num_adults, num_children, num_infants,
    package_price, discount_amount, total_price,
    notes: customerNotes,
    // ช่องทางคืนเงินที่ลูกค้ากรอกใน Step 5
    refund_bank_info: refundBankInfo,
    // ตัวอย่าง refundBankInfo:
    // { type: 'bank', bank_name: 'กสิกรไทย', bank_code: 'KBANK',
    //   account_number: '1234567890', account_name: 'สมชาย ใจดี' }
    // { type: 'promptpay', promptpay_id: '0812345678' }
  })
  .select()
  .single()
```

### 4.4 สร้าง Payment + ดึง QR

```typescript
// 1. สร้าง payment record
const { data: payment } = await supabase
  .from('payments')
  .insert({
    booking_id: bookingId,
    amount: depositAmount,
    payment_type: 'deposit',            // หรือ 'full'
    payment_method: 'promptpay_qr',
  })
  .select()
  .single()

// 2. เรียก Edge Function สร้าง QR (ถ้า integrate Slip2Go)
// const { data: qr } = await supabase.functions.invoke('create-payment-qr', { body: { paymentId: payment.id } })
```

### 4.5 อัปโหลดสลิป

```typescript
// upload ไป storage
const { data: upload } = await supabase.storage
  .from('payment-slips')
  .upload(`${bookingId}/${paymentId}.jpg`, slipFile)

// update payment
await supabase.from('payments')
  .update({
    slip_url: supabase.storage.from('payment-slips').getPublicUrl(upload.path).data.publicUrl,
    slip_uploaded_at: new Date().toISOString(),
    status: 'verifying',
  })
  .eq('id', paymentId)
  .eq('status', 'pending')             // RLS ตรวจ status = pending
```

### 4.6 ดึงบัญชีธนาคาร (หน้าชำระเงิน)

```typescript
const { data: bankAccounts } = await supabase
  .from('bank_accounts')
  .select('*')
  .eq('is_active', true)
  .order('is_primary', { ascending: false })
// ไม่ต้อง auth → anon อ่านได้
```

### 4.7 ตรวจ Coupon

```typescript
const { data: coupon } = await supabase
  .from('coupons')
  .select('*')
  .eq('code', couponCode.toUpperCase())
  .eq('is_active', true)
  .single()

// validate ใน client:
const now = new Date()
const isValid =
  coupon &&
  new Date(coupon.valid_from) <= now &&
  (coupon.valid_until === null || new Date(coupon.valid_until) >= now) &&
  (coupon.max_uses === null || coupon.current_uses < coupon.max_uses) &&
  orderTotal >= coupon.min_order_amount
```

### 4.8 แก้ไข Traveler (post-migration 020)

```typescript
// ลูกค้าแก้ชื่อ/passport ของผู้โดยสารตัวเองได้
await supabase.from('travelers')
  .update({
    first_name_th, last_name_th,
    first_name_en, last_name_en,
    passport_number,
    special_food, food_allergy_detail,
  })
  .eq('id', travelerId)
  // RLS travelers_update_own ตรวจ booking_id → user_id = auth.uid()
```

---

## 5. Sitemap (โครงสร้างหน้าเว็บ)

```
Customer Web — Sitemap
 │
 ├── 🏠 หน้าแรก — /
 │   ├── [S1] Hero Banner + Quick Search
 │   ├── [S2] Trust Bar (ตัวเลขความน่าเชื่อถือ)
 │   ├── [S3] ทัวร์ยอดนิยม (booking_count DESC)
 │   ├── [S4] ที่นั่งใกล้เต็ม / Urgency
 │   ├── [S5] Early Bird Deals
 │   ├── [S6] หมวดหมู่ทัวร์
 │   ├── [S7] ทำไมต้องเลือกเรา (Why Us)
 │   ├── [S8] รีวิวจากลูกค้าจริง (is_featured reviews)
 │   ├── [S9] ทัวร์ที่กำลังจะเปิด (tentative — แจ้งสนใจ)
 │   └── [S10] CTA Banner ปิดท้าย
 │
 ├── 🔍 รายการทัวร์ — /tours
 │   ├── Filter Bar: location, category, duration_days, price range, departure month
 │   ├── Sort: ยอดนิยม | ราคาต่ำ-สูง | ราคาสูง-ต่ำ | ใหม่ล่าสุด | คะแนนรีวิว
 │   ├── Grid / List toggle
 │   ├── Active filter chips (ลบทีละอัน)
 │   ├── TourCard: รูป, badge, ชื่อ, location, duration, ราคา, rating, จำนวนจอง
 │   └── Pagination (หรือ Load More)
 │
 ├── 📋 รายละเอียดทัวร์ — /tours/:id
 │   ├── Breadcrumb + Gallery Swiper
 │   ├── Quick Info Bar: location, duration, category, min_age
 │   ├── Tabs: ข้อมูลทัวร์ | แพ็คเกจ & ราคา | รีวิว
 │   ├── [Tab 1] description_th/en, highlights, เงื่อนไข
 │   ├── [Tab 2] PackageCard × แต่ละแพ็คเกจ
 │   │   ├── open/full → ราคา, ที่นั่งเหลือ, Itinerary, [จองเลย]
 │   │   └── tentative → progress bar สนใจ/min, [แจ้งความสนใจ]
 │   ├── [Tab 3] รีวิวจากลูกค้า + avg rating breakdown
 │   └── Sticky Sidebar: สรุปราคา + CTA (desktop)
 │
 ├── 📝 Booking Flow — /booking/:packageId
 │   ├── Step 1: ยืนยันแพ็คเกจ + วันเดินทาง + จำนวนคน
 │   ├── Step 2: กรอกข้อมูลผู้เดินทาง (dynamic ตามจำนวน)
 │   │   └── special_food → ดึงจาก special_food_options
 │   ├── Step 3: กรอกช่องทางคืนเงิน (ธนาคาร หรือ พร้อมเพย์)  ← ใหม่
 │   ├── Step 4: ใส่คูปอง + สรุปยอด
 │   └── Step 5: ยืนยันการจอง → [Google Login ถ้ายังไม่ login] → redirect ชำระเงิน
 │
 ├── 💳 ชำระเงิน — /payment/:bookingId
 │   ├── เลือก: PromptPay QR / โอนธนาคาร
 │   ├── เลือก: จ่ายมัดจำ / จ่ายเต็ม
 │   ├── แสดง bank_accounts (is_primary ก่อน)
 │   ├── อัปโหลดสลิป → storage + update payment
 │   └── Confirmation (booking_code)
 │
 ├── 💺 เลือกที่นั่ง — /booking/:bookingId/seat
 │   ├── Guard: booking.status ∈ {confirmed, partially_paid, fully_paid}
 │   ├── Van Tab Selector (ถ้ามีหลายรถ)
 │   ├── Seat Map (render จาก van.seat_layout JSONB)
 │   │   └── 🟢 ว่าง | 🔴 จองแล้ว | 🟦 ของฉัน | 🟡 กำลังเลือก | 🔒 ล็อค
 │   ├── Click ที่นั่ง → Modal เลือก traveler → INSERT seat_assignments
 │   ├── Click ที่นั่งของฉัน → Modal ยืนยันยกเลิก → DELETE
 │   ├── Race condition: UNIQUE constraint → refresh + toast error
 │   ├── Summary panel: ครบทุกคนแล้วหรือยัง
 │   └── Deadline: เปลี่ยนได้จนถึง 1 วันก่อนเดินทาง
 │
 ├── 👤 My Account — /account (middleware: auth ทุกหน้า)
 │   ├── /account                — Dashboard (stats + upcoming trips)
 │   ├── /account/bookings       — การจองทั้งหมด (tab: ทั้งหมด/รอชำระ/ยืนยัน/เสร็จ/ยกเลิก)
 │   ├── /account/bookings/:id   — รายละเอียด: ทัวร์ + ผู้โดยสาร + ชำระ + refund + CTA
 │   ├── /account/travelers      — ผู้โดยสารรวมทุก booking (แก้ไขได้ via travelers_update_own)
 │   ├── /account/profile        — ข้อมูลส่วนตัว (ชื่อ, เบอร์, Line ID)
 │   ├── /account/coupons        — คูปองที่เคยใช้ + ยอดประหยัด
 │   └── /account/notifications  — การแจ้งเตือน (realtime subscription)
 │
 ├── 🔐 Auth
 │   ├── /auth/login       — แสดงปุ่ม "Sign in with Google" เท่านั้น
 │   │   (ไม่มี register / forgot-password — Google จัดการให้)
 │   └── /auth/callback    — รับ session + finalize pending booking
 │
 └── 📄 Static — /about, /contact, /faq, /terms, /cancellation-policy
```

---

## 6. Booking Flow (Frontend Detail)

```
[1. เลือกทัวร์] → [2. เลือกแพ็คเกจ + วันเดินทาง]
       │
       ▼
[3. ระบุจำนวนผู้เดินทาง (adults/children/infants)]
       │
       ▼
[4. กรอกข้อมูล travelers (Dynamic Form × จำนวนคน)]
   ├── title, ชื่อ-นามสกุล (TH + EN), gender, date_of_birth
   ├── id_card_number หรือ passport_number
   ├── special_food (ดึงจาก special_food_options table)
   ├── food_allergy_detail (แสดงเมื่อ special_food = 'allergy')
   └── emergency_contact_name, phone, relation
       │
       ▼
[5. *** กรอกช่องทางคืนเงิน ***]          ← ใหม่
   เลือก: [○ บัญชีธนาคาร]  [○ พร้อมเพย์]
   ─── ธนาคาร ───
   ├── ธนาคาร (select: KBANK / SCB / BBL / KTB / BAY ...)
   ├── เลขที่บัญชี (input: ตัวเลข)
   └── ชื่อบัญชี (input: ภาษาไทย)
   ─── พร้อมเพย์ ───
   └── หมายเลขพร้อมเพย์ (input: เบอร์โทร 10 หลัก)
       │
       ▼
[6. ใส่ Coupon Code (ถ้ามี)]
   → supabase.from('coupons').select().eq('code', xxx)
       │
       ▼
[7. สรุปรายการ + ยืนยัน]
   ─── *** ถ้ายังไม่ login → Google Sign In ที่นี่ *** ───
   → supabase.from('bookings').insert({ ..., refund_bank_info: {...} })
   → supabase.from('travelers').insert([...])
       │
       ▼
[8. ชำระเงิน]
   → supabase.from('payments').insert(...)
   → อัปโหลดสลิป → storage → update payment.status = 'verifying'
       │
       ▼
[9. Confirmation Page]
   → แสดง booking_code, ยอดที่จ่าย, สถานะ
   → CTA: "เลือกที่นั่ง" (ถ้า payment approved)
```

---

## 7. Refund Bank Info UI (Booking Step 5)

```
┌─────────────────────────────────────────────┐
│   ช่องทางรับเงินคืน (กรณียกเลิกการจอง)        │
│                                               │
│   ℹ️ กรุณากรอกข้อมูลให้ครบถ้วน               │
│      เพื่อรับเงินคืนได้รวดเร็วหากมีการยกเลิก  │
│                                               │
│  ┌──────────────────────────────────────┐    │
│  │  [● บัญชีธนาคาร]  [○ พร้อมเพย์]    │    │
│  └──────────────────────────────────────┘    │
│                                               │
│  ─── กรอกข้อมูลบัญชีธนาคาร ──────────────── │
│                                               │
│  ธนาคาร *                                     │
│  ┌──────────────────────────────────────┐    │
│  │  🏦 เลือกธนาคาร               ▾     │    │
│  │  ─────────────────────────────────  │    │
│  │  กสิกรไทย (KBANK)                  │    │
│  │  ไทยพาณิชย์ (SCB)                  │    │
│  │  กรุงไทย (KTB)                     │    │
│  │  กรุงเทพ (BBL)                     │    │
│  │  กรุงศรี (BAY)                     │    │
│  │  ทหารไทยธนชาต (TTB)               │    │
│  └──────────────────────────────────────┘    │
│                                               │
│  เลขที่บัญชี *                                │
│  ┌──────────────────────────────────────┐    │
│  │  _ _ _ - _ - _ _ _ _ _ - _          │    │
│  └──────────────────────────────────────┘    │
│                                               │
│  ชื่อบัญชี *                                  │
│  ┌──────────────────────────────────────┐    │
│  │  ชื่อ-นามสกุล ตามสมุดบัญชี          │    │
│  └──────────────────────────────────────┘    │
│                                               │
│           [← ย้อนกลับ]  [ถัดไป →]           │
└─────────────────────────────────────────────┘

─── เมื่อเลือก พร้อมเพย์ ──────────────────────

┌─────────────────────────────────────────────┐
│  ─── กรอกหมายเลขพร้อมเพย์ ──────────────── │
│                                               │
│  หมายเลขพร้อมเพย์ *                           │
│  ┌──────────────────────────────────────┐    │
│  │  📱  0 8 _ - _ _ _ - _ _ _ _        │    │
│  └──────────────────────────────────────┘    │
│  (เบอร์โทรศัพท์ 10 หลัก)                     │
│                                               │
│           [← ย้อนกลับ]  [ถัดไป →]           │
└─────────────────────────────────────────────┘
```

### Validation Rules

```typescript
// composables/useRefundBank.ts
import * as yup from 'yup'

const bankSchema = yup.object({
  type: yup.string().oneOf(['bank', 'promptpay']).required(),
  // bank
  bank_name:      yup.string().when('type', { is: 'bank', then: s => s.required('กรุณาเลือกธนาคาร') }),
  bank_code:      yup.string().when('type', { is: 'bank', then: s => s.required() }),
  account_number: yup.string().when('type', {
    is: 'bank',
    then: s => s.required('กรุณากรอกเลขที่บัญชี')
                 .matches(/^\d{10,12}$/, 'เลขที่บัญชีต้องเป็นตัวเลข 10-12 หลัก'),
  }),
  account_name:   yup.string().when('type', { is: 'bank', then: s => s.required('กรุณากรอกชื่อบัญชี') }),
  // promptpay
  promptpay_id:   yup.string().when('type', {
    is: 'promptpay',
    then: s => s.required('กรุณากรอกเบอร์พร้อมเพย์')
                 .matches(/^0\d{9}$/, 'เบอร์โทรต้องขึ้นต้นด้วย 0 และมี 10 หลัก'),
  }),
})
```

### รายชื่อธนาคาร (constant)

```typescript
// utils/banks.ts
export const THAI_BANKS = [
  { code: 'KBANK', name: 'กสิกรไทย',       color: '#138f2d' },
  { code: 'SCB',   name: 'ไทยพาณิชย์',     color: '#4e2e7f' },
  { code: 'KTB',   name: 'กรุงไทย',         color: '#1ba5e1' },
  { code: 'BBL',   name: 'กรุงเทพ',         color: '#1e4598' },
  { code: 'BAY',   name: 'กรุงศรี',         color: '#fec43b' },
  { code: 'TTB',   name: 'ทหารไทยธนชาต',   color: '#ecf0f1' },
  { code: 'GSB',   name: 'ออมสิน',          color: '#eb198d' },
  { code: 'BAAC',  name: 'เพื่อการเกษตร',  color: '#4b9b1d' },
  { code: 'UOB',   name: 'ยูโอบี',          color: '#0b3979' },
  { code: 'CIMB',  name: 'ซีไอเอ็มบี',     color: '#c1272d' },
] as const
```

---

## 8. Payment UI

```
┌─────────────────────────────────────────────┐
│           ชำระเงิน                            │
│  รหัสการจอง: BK-20260308-A1B2C              │
│  ยอดรวม: ฿12,500 | มัดจำ: ฿3,000            │
│                                               │
│  ┌──────────────────────────────────────┐    │
│  │  [● PromptPay QR]  [○ โอนธนาคาร]  │    │
│  └──────────────────────────────────────┘    │
│                                               │
│  ┌─────────────┐  สแกน QR เพื่อชำระเงิน      │
│  │             │  PromptPay: บจก.มาร์ดา       │
│  │   QR Code   │  (bank_accounts.qr_image_url │
│  │             │   หรือสร้าง dynamic)          │
│  └─────────────┘                              │
│  ⏰ QR หมดอายุใน: 29:45                       │
│  [📥 บันทึก QR]  [📋 Copy จำนวนเงิน]         │
│                                               │
│  ─────── หรือ โอนธนาคาร ──────────────────── │
│  ธนาคาร: กสิกรไทย                             │
│  ชื่อบัญชี: บริษัท มาร์ดา ทัวร์ จำกัด         │
│  เลขบัญชี: xxx-x-xxxxx-x                     │
│                                               │
│  โอนแล้ว? อัปโหลดสลิป:                       │
│  ┌──────────────────────────────────────┐    │
│  │  📎 ลากไฟล์ หรือ คลิกเลือก          │    │
│  │  JPG, PNG, PDF (ไม่เกิน 5MB)        │    │
│  └──────────────────────────────────────┘    │
│  [✅ ส่งสลิป]                                │
└─────────────────────────────────────────────┘
```

---

## 8. Seat Selection UI

```
ผังที่นั่งรถตู้ (ตัวอย่าง van.seat_layout)

    ┌──────────────────────────────────┐
    │  🚐 หน้ารถ                       │
    │  ┌──────┐           ┌──────┐    │
    │  │ คนขับ │           │ ไกด์  │    │
    │  │  🔒  │           │  🔒  │    │
    │  └──────┘           └──────┘    │
    │─────────────── ประตู ───────────│
    │  ┌──────┐  ┌──────┐  ┌──────┐  │
    │  │ 1-A  │  │ 1-B  │  │ 1-C  │  │  แถวที่ 1
    │  │  🟢  │  │  🔴  │  │  🟢  │  │
    │  └──────┘  └──────┘  └──────┘  │
    │  ┌──────┐  ┌──────┐  ┌──────┐  │
    │  │ 2-A  │  │ 2-B  │  │ 2-C  │  │  แถวที่ 2
    │  │  🟡  │  │  🟢  │  │  🟢  │  │
    │  └──────┘  └──────┘  └──────┘  │
    └──────────────────────────────────┘

🟢 ว่าง  🔴 ถูกจองแล้ว  🟡 กำลังเลือก  🔒 ล็อค (คนขับ/ไกด์)

ดึงข้อมูล:
  trip_vans → seat_layout (van.seat_layout)
  seat_assignments → occupied seats
  ลูกค้าเลือกได้เฉพาะ assigned_by = 'customer', booking_id ของตัวเอง
```

---

## 9. DaisyUI Components หลัก

| Component | ใช้ในหน้า | หมายเหตุ |
|-----------|----------|---------|
| `Navbar` | ทุกหน้า | Logo, Search, Login/Avatar |
| `Hero` | Home | Banner + CTA |
| `Card` | Tour Listing | TourCard: รูป, ชื่อ, ราคา, badge สถานะ |
| `Badge` | Tour Card | "ใกล้เต็ม", "Tentative", "Early Bird" |
| `Carousel` / `Swiper` | Home, Tour Detail | Gallery รูปภาพ |
| `Steps` | Booking Flow | Multi-step progress |
| `Tab` | Tour Detail, My Bookings | แพ็คเกจ, สถานะการจอง |
| `Collapse` | Tour Detail | Itinerary รายวัน |
| `Modal` | ทั่วไป | ยืนยันจอง, แจ้งสนใจ, เลือก Traveler |
| `Form Controls` | Booking, Auth | Input, Select, Checkbox |
| `Alert` | ทั่วไป | success/error |
| `Countdown` | Payment | QR timeout, วันเดินทาง |
| `Timeline` | Tour Detail | Itinerary |
| `Rating` | Review | ดาว 1–5 |
| `Stat` | My Account | ยอดจอง, ทริปที่ผ่านมา |
| `Toast` | ทั่วไป | flash notifications |
| `Drawer` | Mobile | Side menu |

---

## 10. Folder Structure (Nuxt 3)

```
customer-web/
├── assets/
│   └── css/main.css            # @tailwind base/components/utilities
├── components/
│   ├── common/
│   │   ├── AppNavbar.vue
│   │   ├── AppFooter.vue
│   │   └── LoadingSpinner.vue
│   ├── tour/
│   │   ├── TourCard.vue
│   │   ├── TourFilter.vue
│   │   ├── TourGallery.vue
│   │   └── PackageCard.vue
│   ├── booking/
│   │   ├── BookingSteps.vue
│   │   ├── TravelerForm.vue    # dynamic × num_travelers
│   │   └── CouponInput.vue
│   ├── payment/
│   │   ├── BankAccountCard.vue
│   │   ├── SlipUploader.vue
│   │   └── QRDisplay.vue
│   └── seat/
│       ├── SeatMap.vue         # render จาก van.seat_layout
│       └── SeatSelector.vue
├── composables/
│   ├── useTours.ts             # fetchTours, searchTours
│   ├── usePackages.ts          # fetchPackages, checkAvailability
│   ├── useBooking.ts           # createBooking, bookingState
│   ├── usePayment.ts           # createPayment, uploadSlip, fetchBankAccounts
│   ├── useCoupon.ts            # validateCoupon, calcDiscount
│   └── useSeat.ts              # fetchSeatMap, assignSeat
├── layouts/
│   ├── default.vue             # Navbar + Footer
│   └── auth.vue                # ไม่มี Navbar
├── pages/
│   ├── index.vue               # Home
│   ├── tours/
│   │   ├── index.vue           # Tour Listing
│   │   └── [id].vue            # Tour Detail
│   ├── booking/
│   │   ├── [packageId].vue     # Booking Flow
│   │   └── [bookingId]/
│   │       └── seat.vue        # Seat Selection
│   ├── payment/
│   │   └── [bookingId].vue     # Payment Page
│   ├── account/
│   │   ├── index.vue           # Dashboard
│   │   ├── bookings.vue        # My Bookings
│   │   ├── bookings/
│   │   │   └── [id].vue        # Booking Detail
│   │   ├── travelers.vue       # Saved Travelers (แก้ไขได้)
│   │   └── profile.vue
│   └── auth/
│       ├── login.vue
│       ├── register.vue
│       └── callback.vue        # Supabase OAuth callback
├── server/
│   └── api/                    # Nuxt server routes ถ้าต้องการ
├── stores/
│   ├── authStore.ts
│   ├── cartStore.ts            # booking-in-progress state
│   └── notificationStore.ts
├── types/
│   └── database.ts             # TypeScript interfaces ตามหัวข้อ 2
├── utils/
│   ├── formatters.ts           # formatCurrency, formatDate
│   ├── couponCalc.ts           # calcDiscount(coupon, total)
│   └── seatLayout.ts           # parse van.seat_layout JSONB → grid
├── nuxt.config.ts
├── tailwind.config.ts
├── package.json
└── .env
```

---

## 11. DaisyUI Theme

```ts
// tailwind.config.ts
export default {
  plugins: [require('daisyui')],
  daisyui: {
    themes: [{
      marda: {
        "primary":   "#16A34A",    // เขียว (ธรรมชาติ/ท่องเที่ยว)
        "secondary": "#0EA5E9",    // ฟ้า (ทะเล)
        "accent":    "#F59E0B",    // เหลือง (CTA/ไฮไลท์)
        "neutral":   "#1F2937",
        "base-100":  "#FFFFFF",
        "success":   "#22C55E",
        "warning":   "#EAB308",
        "error":     "#EF4444",
        "info":      "#06B6D4",
      }
    }, 'dark'],
    darkTheme: 'dark',
  },
}
```

---

## 12. Auth Flow — Google Only + Lazy Auth

### หลักการ

```
✅ ดูทัวร์ / ค้นหา / เลือกแพ็คเกจ    → ไม่ต้อง login
✅ กรอกข้อมูลผู้โดยสาร (step 1–3)    → ไม่ต้อง login (เก็บใน Pinia/localStorage ชั่วคราว)
🔐 ขั้นตอนชำระเงิน                  → REQUIRE Google login → redirect กลับมาต่อ
✅ My Account / ประวัติการจอง        → ต้อง login
```

**เหตุผล:**
- ลูกค้าสามารถสำรวจและวางแผนเดินทางได้ก่อน ไม่มี friction ตั้งแต่ต้น
- ต้อง login ก่อนจ่ายเงินเพื่อผูก `bookings.user_id` ให้ถูกต้อง
- Google Only — ไม่มีหน้า register/forgot password ให้ดูแล

---

### Booking Flow + Auth Gate

```
[Step 1–4: กรอกข้อมูล — ไม่ต้อง login]
  → เก็บ booking draft ใน Pinia store + sessionStorage
     {
       packageId, numAdults, numChildren, numInfants,
       travelers: [...],
       refundBankInfo: { type, bank_name, account_number, account_name, promptpay_id },
       couponCode,
     }
       │
       ▼
[Step 4: "ยืนยันและชำระเงิน" — ตรวจ session]
  │
  ├── มี session แล้ว → สร้าง booking + travelers ใน DB → ไปหน้าชำระเงิน
  │
  └── ยังไม่ login → แสดง Modal/Redirect:
        "กรุณาเข้าสู่ระบบด้วย Google เพื่อยืนยันการจอง"
        [ปุ่ม Sign in with Google]
              │
              ▼
        supabase.auth.signInWithOAuth({
          provider: 'google',
          options: {
            redirectTo: `${APP_URL}/auth/callback`,
            queryParams: { next: '/booking/confirm' }
          }
        })
              │
              ▼
        [auth/callback.vue]
          → รับ session
          → อ่าน draft จาก sessionStorage
          → สร้าง booking + travelers ใน DB
          → redirect /payment/:bookingId
```

---

### Google OAuth Setup

```typescript
// composables/useAuth.ts
export function useAuth() {
  const supabase = useSupabaseClient()
  const user = useSupabaseUser()

  async function signInWithGoogle(redirectAfter?: string) {
    const next = redirectAfter ?? '/account'
    await supabase.auth.signInWithOAuth({
      provider: 'google',
      options: {
        redirectTo: `${useRuntimeConfig().public.appUrl}/auth/callback?next=${encodeURIComponent(next)}`,
        scopes: 'email profile',
      },
    })
  }

  async function signOut() {
    await supabase.auth.signOut()
    navigateTo('/')
  }

  return { user, signInWithGoogle, signOut }
}
```

```vue
<!-- pages/auth/callback.vue -->
<script setup lang="ts">
// @nuxtjs/supabase จัดการ session ให้อัตโนมัติ
// รับ ?next= แล้ว redirect ต่อ
const route = useRoute()
const { finalizePendingBooking } = useBookingStore()

onMounted(async () => {
  // ถ้ามี draft booking รอใน sessionStorage → สร้างใน DB
  await finalizePendingBooking()

  const next = route.query.next as string ?? '/account'
  navigateTo(next)
})
</script>
```

---

### Route Guards

```typescript
// middleware/auth.ts — ใช้กับ /account/** เท่านั้น
export default defineNuxtRouteMiddleware((to) => {
  const user = useSupabaseUser()
  if (!user.value) {
    return navigateTo(`/auth/login?next=${encodeURIComponent(to.fullPath)}`)
  }
})

// middleware/guest.ts — ป้องกัน login ซ้ำ
export default defineNuxtRouteMiddleware(() => {
  const user = useSupabaseUser()
  if (user.value) return navigateTo('/account')
})
```

```typescript
// pages/auth/login.vue — แค่ปุ่ม Google เดียว
// ไม่มีหน้า register / forgot-password
definePageMeta({ middleware: 'guest' })

const { signInWithGoogle } = useAuth()
const route = useRoute()
const next = route.query.next as string

// กด Google Sign In
await signInWithGoogle(next)
```

---

### Auth Trigger (สำคัญ — ต้องตรวจก่อน deploy)

```sql
-- ต้องมี trigger นี้ใน Supabase ไม่งั้น profiles row ไม่ถูกสร้าง
-- ตรวจที่: Supabase Dashboard → Database → Functions → handle_new_user
CREATE OR REPLACE FUNCTION handle_new_user()
RETURNS TRIGGER LANGUAGE plpgsql SECURITY DEFINER AS $$
BEGIN
  INSERT INTO public.profiles (id, email, first_name_th)
  VALUES (
    NEW.id,
    NEW.email,
    COALESCE(NEW.raw_user_meta_data->>'name', split_part(NEW.email, '@', 1))
  )
  ON CONFLICT (id) DO NOTHING;
  RETURN NEW;
END;
$$;

CREATE OR REPLACE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION handle_new_user();
```

---

## 13. Pre-Launch Checklist

### DB / Backend

- [ ] **Auth trigger**: ตรวจว่ามี DB trigger สร้าง `profiles` row อัตโนมัติเมื่อ user สมัคร
      (`supabase/migrations/000_profiles_table.sql` หรือ Supabase dashboard → Auth → Hooks)
- [ ] **`tours.slug` column**: ถ้าต้องการ SEO URL `/tours/phuket-snorkeling` ต้องเพิ่ม column + unique index
      (ปัจจุบันใช้ id → `/tours/:id`)
- [ ] **Storage buckets**: ตรวจว่ามี bucket `payment-slips` (public/private) + `tour-images`
      พร้อม RLS policy อนุญาต authenticated upload
- [ ] **Email notifications**: Edge Function `notify-booking` ส่งอีเมลยืนยันการจอง
      (ปัจจุบัน staff-web มี notification system แต่ยังไม่มี email สำหรับลูกค้า)
- [ ] **Google OAuth**: ตั้งค่า Supabase Auth → Providers → Google
      เพิ่ม `https://customer-web-url/auth/callback` ใน Authorized Redirect URIs
      และเพิ่มใน Google Cloud Console → OAuth 2.0 Client → Authorized redirect URIs
- [ ] **Lazy Auth draft**: ตรวจว่า `sessionStorage` เก็บ booking draft ถูก key และ callback.vue อ่านแล้ว clear ทิ้ง
- [ ] **No email/password**: ลบหน้า `/auth/register` และ `/auth/forgot-password` ออกจาก router (Google-only)
- [ ] **CORS**: supabase anon key จำกัด origin ถ้าต้องการ (Supabase → Settings → API)
- [ ] **RLS ตรวจสอบ**: deploy migration 020 แล้ว (ยืนยัน: tentative packages visible, travelers_update_own active)
- [ ] **Migration 021**: deploy `021_booking_refund_bank_info.sql` — เพิ่ม `refund_bank_info` column ใน bookings
- [ ] **Staff Web — BookingDetailPage**: แสดง `refund_bank_info` จาก booking เมื่อ Finance ต้องคืนเงิน
      (ปัจจุบัน Cancel modal ให้ staff กรอกเอง → ควร pre-fill จาก booking.refund_bank_info)

### Frontend

- [ ] **SEO meta**: `useSeoMeta()` ใน tour detail page (title, description, og:image = cover_image_url)
- [ ] **i18n**: แปล label ทั้งหมด (ไทย default, English toggle)
- [ ] **Responsive**: ทดสอบ mobile 375px (booking flow + seat map)
- [ ] **Error handling**: ถ้า booking insert fail (available_seats = 0 ระหว่างจอง)
- [ ] **Race condition**: seat selection — ตรวจซ้ำก่อน insert (UNIQUE constraint บน seat_assignments)
- [ ] **Payment timeout**: QR PromptPay หมดอายุ → แสดง UI ให้สร้างใหม่
- [ ] **Coupon current_uses**: ตรวจใน client แต่ DB trigger/RLS ไม่ได้ auto-increment
      → ต้องเรียก Edge Function หรือ RPC `use_coupon(coupon_id)` เพื่อ atomic increment

### Deploy

- [ ] สร้าง Vercel project → ชี้ repo `apps/customer-web/`
- [ ] ตั้ง Environment Variables: `SUPABASE_URL`, `SUPABASE_KEY`, `NUXT_PUBLIC_APP_URL`
- [ ] Custom domain + SSL
- [ ] Google Search Console + Sitemap (`/sitemap.xml` — nuxt-simple-sitemap)

---

## 14. สรุปสิ่งที่ Staff Web เตรียมไว้ให้ Customer Web แล้ว

| ฟีเจอร์ | Staff Web | พร้อมใช้ |
|---------|----------|---------|
| Tour catalog (ไทย + อังกฤษ) | TourEditorPage (description_en เพิ่มแล้ว) | ✅ |
| Package management | PackageListPage + clone | ✅ |
| Bank accounts + QR | MasterDataPage (migration 019) | ✅ |
| Coupon codes | MasterDataPage | ✅ |
| Special food options | MasterDataPage (migration 018) | ✅ |
| Booking + Traveler create | DB schema + RLS | ✅ |
| Payment + Slip upload | DB schema + RLS | ✅ |
| Seat assignment | SeatAssignmentPage + RLS | ✅ |
| Tentative interest | PackageInterestPage + RLS | ✅ |
| Cancel booking | BookingDetailPage (migration cancel) | ✅ |
| Traveler self-update | travelers_update_own (migration 020) | ✅ |
| Customer auth (view own) | RLS bookings/travelers/payments | ✅ |
| Refund bank info (ตอนจอง) | bookings.refund_bank_info (migration 021) | 🔧 ต้อง deploy |
| Guide info (ลูกค้าเห็น) | trip_vans.guide_id (staff assign) | ✅ (read-only) |
| Email notification ลูกค้า | ❌ ยังไม่มี Edge Function | 🔧 ต้องสร้าง |
| Review system | reviews table (migration 022) | 🔧 ต้อง deploy |
| tours.is_featured / sort_order | migration 022 | 🔧 ต้อง deploy |
| Homepage view v_tour_cards | migration 022 | 🔧 ต้อง deploy |
| Equipment rental web | ❌ ยังไม่ expose ลูกค้า | 🔧 Phase ถัดไป |

---

## 15. Homepage — Marketing Design (pages/index.vue)

> **หลักการ:** AIDA Framework — Attention → Interest → Desire → Action
> เรียงจาก "ดึงดูด" → "สร้างความน่าเชื่อถือ" → "กระตุ้นตัดสินใจ" → "ปิดการขาย"

---

### [S1] Hero Banner + Quick Search

**เป้าหมาย:** Attention — ดึงดูดสายตาและให้ค้นหาได้ทันที

```
┌─────────────────────────────────────────────────────────┐
│                                                          │
│   [ภาพพื้นหลัง: cover_image_url จาก tours.is_featured]  │
│   (Carousel อัตโนมัติ ถ้ามีหลาย featured tour)           │
│                                                          │
│        ✈️  เที่ยวไทย เที่ยวต่างประเทศ                    │
│        กับทีมไกด์มืออาชีพที่ใส่ใจทุกรายละเอียด           │
│                                                          │
│   ┌─────────────────────────────────────────────────┐   │
│   │ 📍 สถานที่    🗓 วันเดินทาง    👥 จำนวนคน      │   │
│   │  [ภูเก็ต ▾]  [15 มี.ค. ▾]   [2 คน ▾]  [ค้นหา]│   │
│   └─────────────────────────────────────────────────┘   │
│                                                          │
│   ─────────────── หรือเลือกดู ───────────────────────   │
│   [🌿 ธรรมชาติ] [🏛 วัฒนธรรม] [🧗 ผจญภัย] [💎 Luxury]   │
│                                                          │
└─────────────────────────────────────────────────────────┘
```

**Data Source:**
```typescript
// v_tour_cards — ดึง featured tours
const { data: featuredTours } = await useSupabaseClient()
  .from('v_tour_cards')
  .select('id, title_th, cover_image_url, min_price, location')
  .eq('is_featured', true)
  .order('sort_order')
  .limit(5)

// distinct locations สำหรับ dropdown
const { data: locations } = await useSupabaseClient()
  .from('tours')
  .select('location')
  .eq('is_active', true)
  // .csv() แล้วใช้ Set() deduplicate ใน client
```

---

### [S2] Trust Bar (ตัวเลขความน่าเชื่อถือ)

**เป้าหมาย:** สร้าง Social Proof ทันทีหลัง Hero — ลูกค้าเชื่อก่อนเลื่อนต่อ

```
┌──────────────────────────────────────────────────────────┐
│                                                           │
│   [🧳 500+]      [🗺 50+]       [⭐ 4.9]      [🏅 5 ปี]  │
│   ลูกค้าพึงพอใจ  ทัวร์ให้เลือก  คะแนนเฉลี่ย  ประสบการณ์  │
│                                                           │
│   ✅ ใบอนุญาตนำเที่ยว  🔒 ชำระเงินปลอดภัย  🛡 ประกันภัย  │
│                                                           │
└──────────────────────────────────────────────────────────┘
```

**Data Source:**
```typescript
// คำนวณจาก DB จริง (Supabase RPC)
const { data: stats } = await useSupabaseClient()
  .rpc('get_site_stats')
// → { total_customers, completed_trips, avg_rating, total_tours }

// หรือ static ก็ได้ช่วงแรก แล้วค่อยเปลี่ยนทีหลัง
const SITE_STATS = {
  customers:  '500+',
  tours:      '50+',
  rating:     '4.9',
  experience: '5 ปี',
}
```

```sql
-- RPC สำหรับ site stats (เพิ่มใน migration หรือ dashboard)
CREATE OR REPLACE FUNCTION get_site_stats()
RETURNS JSON LANGUAGE sql SECURITY DEFINER AS $$
  SELECT json_build_object(
    'total_customers',  (SELECT COUNT(DISTINCT user_id) FROM bookings WHERE status != 'cancelled'),
    'completed_trips',  (SELECT COUNT(*) FROM bookings WHERE status = 'completed'),
    'avg_rating',       (SELECT ROUND(AVG(rating)::NUMERIC, 1) FROM reviews WHERE is_published = true),
    'total_tours',      (SELECT COUNT(*) FROM tours WHERE is_active = true)
  )
$$;
```

---

### [S3] ทัวร์ยอดนิยม

**เป้าหมาย:** Social Proof — "คนอื่นเลือกแล้ว ฉันก็ควรเลือก"

```
┌──────────────────────────────────────────────────────────┐
│  🔥 ทัวร์ยอดนิยม              [ดูทั้งหมด →]             │
│                                                           │
│  ┌──────────┐  ┌──────────┐  ┌──────────┐               │
│  │ [รูปภาพ]  │  │ [รูปภาพ]  │  │ [รูปภาพ]  │               │
│  │          │  │          │  │          │               │
│  │ 🔥ยอดนิยม│  │          │  │ ใกล้เต็ม │               │
│  ├──────────┤  ├──────────┤  ├──────────┤               │
│  │ ภูเก็ต  3วัน│ เชียงใหม่ 4วัน│ โตเกียว 7วัน│              │
│  │ ⭐4.9 (38)│  │ ⭐4.8 (24)│  │ ⭐4.7 (19)│               │
│  │ 🧍128 คนจอง│ 🧍89 คนจอง│  │ 🧍67 คนจอง│               │
│  │ เริ่ม ฿3,500│ เริ่ม ฿2,800│ เริ่ม ฿29,900│              │
│  │ [จองเลย]  │  │ [จองเลย]  │  │ [จองเลย]  │               │
│  └──────────┘  └──────────┘  └──────────┘               │
└──────────────────────────────────────────────────────────┘
```

**Data Source:**
```typescript
// v_tour_cards — sort by booking_count DESC
const { data: popularTours } = await useSupabaseClient()
  .from('v_tour_cards')
  .select(`
    id, title_th, location, duration_days,
    cover_image_url, min_price,
    booking_count, unique_travelers,
    avg_rating, review_count,
    total_available_seats, has_open_package
  `)
  .eq('has_open_package', true)
  .order('booking_count', { ascending: false })
  .limit(6)
```

**Badge Logic (client-side):**
```typescript
function getTourBadge(tour: TourCard) {
  const pct = tour.total_available_seats / (tour.total_seats || 1)
  if (pct <= 0.1)  return { label: '🔴 เหลือที่นั่งน้อยมาก', color: 'badge-error' }
  if (pct <= 0.3)  return { label: '🟡 ใกล้เต็มแล้ว', color: 'badge-warning' }
  if (tour.booking_count >= 50) return { label: '🔥 ยอดนิยม', color: 'badge-primary' }
  return null
}
```

---

### [S4] ที่นั่งใกล้เต็ม — Urgency

**เป้าหมาย:** Scarcity + FOMO — กระตุ้นตัดสินใจเร็ว

```
┌──────────────────────────────────────────────────────────┐
│  ⚡ จองด่วน! ที่นั่งเหลือน้อย                            │
│                                                           │
│  ┌────────────────────────────────────────────────────┐  │
│  │ [รูป] ภูเก็ต 3D2N | ออก 15 มี.ค. | เหลือ 3 ที่นั่ง │  │
│  │ ████████████████████░░░ 90% เต็ม                   │  │
│  │ ราคา ฿5,900/คน                     [จองเลย →]     │  │
│  ├────────────────────────────────────────────────────┤  │
│  │ [รูป] เชียงราย 4D3N | ออก 20 มี.ค. | เหลือ 5 ที่นั่ง│  │
│  │ ████████████████░░░░░ 80% เต็ม                    │  │
│  │ ราคา ฿4,200/คน                     [จองเลย →]     │  │
│  └────────────────────────────────────────────────────┘  │
└──────────────────────────────────────────────────────────┘
```

**Data Source:**
```typescript
// packages ที่ available_seats < 30% และ departure_date > today
const { data: urgentPackages } = await useSupabaseClient()
  .from('packages')
  .select(`
    id, name, departure_date, price_adult,
    available_seats, total_seats,
    tour:tours(id, title_th, cover_image_url, location)
  `)
  .in('status', ['open', 'full'])
  .gt('departure_date', new Date().toISOString().slice(0, 10))
  .lt('available_seats', 10)          // เหลือน้อยกว่า 10 ที่
  .order('available_seats', { ascending: true })
  .limit(4)
```

---

### [S5] Early Bird Deals

**เป้าหมาย:** Price Anchoring — แสดงว่าประหยัดได้เท่าไหร่ + deadline urgency

```
┌──────────────────────────────────────────────────────────┐
│  🐦 Early Bird — จองก่อน ราคาพิเศษ                       │
│                                                           │
│  ┌──────────┐  ┌──────────┐  ┌──────────┐               │
│  │ [รูป]    │  │ [รูป]    │  │ [รูป]    │               │
│  │          │  │          │  │          │               │
│  │ -15% OFF │  │ -20% OFF │  │ -10% OFF │               │
│  ├──────────┤  ├──────────┤  ├──────────┤               │
│  │ ญี่ปุ่น  │  │ ยุโรป   │  │ เกาหลี  │               │
│  │ ~~฿39,900~~│ ~~฿89,000~~│ ~~฿25,000~~│              │
│  │ ฿33,915  │  │ ฿71,200  │  │ ฿22,500  │               │
│  │ ⏰ หมดใน  │  │ ⏰ หมดใน  │  │ ⏰ หมดใน  │               │
│  │ 3 วัน    │  │ 7 วัน   │  │ 12 วัน  │               │
│  │ [จองเลย] │  │ [จองเลย] │  │ [จองเลย] │               │
│  └──────────┘  └──────────┘  └──────────┘               │
└──────────────────────────────────────────────────────────┘
```

**Data Source:**
```typescript
const today = new Date().toISOString().slice(0, 10)

const { data: earlyBirds } = await useSupabaseClient()
  .from('packages')
  .select(`
    id, price_adult, early_bird_discount, early_bird_deadline,
    departure_date, available_seats,
    tour:tours(id, title_th, cover_image_url, location)
  `)
  .in('status', ['open'])
  .not('early_bird_discount', 'is', null)
  .gte('early_bird_deadline', today)       // ยังไม่หมดอายุ
  .gt('departure_date', today)
  .order('early_bird_deadline', { ascending: true })   // ใกล้หมดก่อน
  .limit(4)

// คำนวณราคาหลังลด
const discountedPrice = (pkg: Package) =>
  pkg.price_adult * (1 - (pkg.early_bird_discount ?? 0) / 100)

// นับวันที่เหลือ
const daysLeft = (deadline: string) =>
  Math.ceil((new Date(deadline).getTime() - Date.now()) / 86400000)
```

---

### [S6] หมวดหมู่ทัวร์

**เป้าหมาย:** Discovery — ช่วยคนที่ยังไม่รู้ว่าอยากไปไหน

```
┌──────────────────────────────────────────────────────────┐
│  🗺 เลือกสไตล์การท่องเที่ยวของคุณ                        │
│                                                           │
│  ┌────────┐ ┌────────┐ ┌────────┐ ┌────────┐ ┌────────┐ │
│  │   🌿   │ │   🏛   │ │   🧗   │ │  👨‍👩‍👧  │ │   💎   │ │
│  │ธรรมชาติ│ │วัฒนธรรม│ │ผจญภัย  │ │ครอบครัว│ │ Luxury │ │
│  │ 12 ทัวร์│ │ 8 ทัวร์│ │ 6 ทัวร์│ │ 9 ทัวร์│ │ 4 ทัวร์│ │
│  └────────┘ └────────┘ └────────┘ └────────┘ └────────┘ │
│                         ┌────────┐                       │
│                         │   🚢   │                       │
│                         │Cruise  │                       │
│                         │ 3 ทัวร์│                       │
│                         └────────┘                       │
└──────────────────────────────────────────────────────────┘
```

**Data Source:**
```typescript
// นับทัวร์แต่ละหมวด
const { data: categories } = await useSupabaseClient()
  .from('tours')
  .select('category')
  .eq('is_active', true)
// group by category ใน client → Map<category, count>

const CATEGORY_META = {
  nature:    { label: 'ธรรมชาติ',   icon: '🌿', color: 'bg-green-100'  },
  culture:   { label: 'วัฒนธรรม',  icon: '🏛',  color: 'bg-yellow-100' },
  adventure: { label: 'ผจญภัย',    icon: '🧗',  color: 'bg-orange-100' },
  family:    { label: 'ครอบครัว',  icon: '👨‍👩‍👧', color: 'bg-blue-100'   },
  luxury:    { label: 'Luxury',    icon: '💎',  color: 'bg-purple-100' },
  cruise:    { label: 'Cruise',    icon: '🚢',  color: 'bg-cyan-100'   },
  other:     { label: 'อื่นๆ',     icon: '🗺',  color: 'bg-gray-100'   },
}
```

---

### [S7] ทำไมต้องเลือกเรา (Why Us)

**เป้าหมาย:** Trust Building — ขจัดความกังวลก่อนตัดสินใจ

```
┌──────────────────────────────────────────────────────────┐
│  💚 ทำไมลูกค้าไว้วางใจมาร์ดาทัวร์?                       │
│                                                           │
│  ┌────────────────┐  ┌────────────────┐                  │
│  │  🏅 ได้รับใบ    │  │  🌐 ไกด์ท้องถิ่น │                │
│  │  อนุญาตนำเที่ยว │  │  พูดไทย-อังกฤษ  │                │
│  │  อย่างถูกต้อง   │  │  ดูแลตลอดทริป  │                │
│  └────────────────┘  └────────────────┘                  │
│  ┌────────────────┐  ┌────────────────┐                  │
│  │  🔒 ชำระเงิน   │  │  📞 ซัพพอร์ต   │                  │
│  │  ผ่านระบบ      │  │  24 ชั่วโมง    │                  │
│  │  ที่ปลอดภัย    │  │  ตลอดการเดินทาง │                  │
│  └────────────────┘  └────────────────┘                  │
│  ┌────────────────┐  ┌────────────────┐                  │
│  │  🔄 ยกเลิกได้  │  │  🎯 แผนการ     │                  │
│  │  ภายใน 48 ชม.  │  │  เดินทาง       │                  │
│  │  คืนเงิน 100%  │  │  ครอบคลุม      │                  │
│  └────────────────┘  └────────────────┘                  │
└──────────────────────────────────────────────────────────┘
```

**Data Source:** Static content ทั้งหมด (ไม่ต้องดึง DB)

---

### [S8] รีวิวจากลูกค้าจริง

**เป้าหมาย:** Social Proof ที่น่าเชื่อถือที่สุด — รีวิวจากคนที่จองจริง

```
┌──────────────────────────────────────────────────────────┐
│  ⭐ เสียงจากลูกค้าจริง                     [ดูทั้งหมด →] │
│                                                           │
│  ┌─────────────────────────────────────────────────────┐ │
│  │  ⭐⭐⭐⭐⭐                                            │ │
│  │  "บริการดีมาก ไกด์ใส่ใจ อธิบายละเอียด                │ │
│  │   แผนการเดินทางครบครัน ประทับใจมากค่ะ!"              │ │
│  │                                                     │ │
│  │  [รูปโปรไฟล์] สมหญิง ว. | ทัวร์ภูเก็ต 3 วัน         │ │
│  │  มีนาคม 2026                                       │ │
│  └─────────────────────────────────────────────────────┘ │
│                                                           │
│  [←]  ● ○ ○ ○  [→]      (carousel 3-4 รีวิว)           │
└──────────────────────────────────────────────────────────┘
```

**Data Source:**
```typescript
// reviews ที่ is_featured = true และ is_published = true
const { data: featuredReviews } = await useSupabaseClient()
  .from('reviews')
  .select(`
    id, rating, title, body, created_at,
    tour:tours(title_th),
    reviewer:profiles(first_name_th, last_name_th, avatar_url)
  `)
  .eq('is_featured', true)
  .eq('is_published', true)
  .order('published_at', { ascending: false })
  .limit(6)
// RLS: is_published = true → anon อ่านได้
```

**หมายเหตุ:** ช่วงเปิดตัว ยังไม่มีรีวิว → ให้ Staff กรอก `is_featured = true` ด้วยตนเองผ่าน Supabase Dashboard หรือสร้าง ReviewManagePage ใน staff-web

---

### [S9] ทัวร์ที่กำลังจะเปิด (Tentative)

**เป้าหมาย:** FOMO + Lead Generation — เก็บ contact ก่อนเปิดจอง

```
┌──────────────────────────────────────────────────────────┐
│  🔔 ทัวร์ที่กำลังจะเปิดเร็วๆ นี้                          │
│     แจ้งความสนใจก่อน เพื่อรับข้อเสนอพิเศษ!               │
│                                                           │
│  ┌──────────────────────────────────────────────────┐    │
│  │ [รูป] มัลดีฟส์ 5D4N                               │    │
│  │ ราคาเริ่มต้น ~฿45,000/คน                           │    │
│  │ ▓▓▓▓▓▓▓▓░░░░░░░░░░  8/20 คน สนใจแล้ว           │    │
│  │ ต้องการ 20 คน เพื่อเปิดรอบ                         │    │
│  │                          [แจ้งความสนใจ →]         │    │
│  └──────────────────────────────────────────────────┘    │
└──────────────────────────────────────────────────────────┘
```

**Data Source:**
```typescript
const { data: tentativeTours } = await useSupabaseClient()
  .from('packages')
  .select(`
    id, min_participants,
    tour:tours(id, title_th, cover_image_url, location),
    interest_count:package_interests(count)
  `)
  .eq('status', 'tentative')
  .order('created_at', { ascending: false })
  .limit(3)
```

---

### [S10] CTA Banner ปิดท้าย

**เป้าหมาย:** Action — ปิดการขายสำหรับคนที่อ่านมาถึงล่าง

```
┌──────────────────────────────────────────────────────────┐
│                                                           │
│   [พื้นหลังสี Primary]                                    │
│                                                           │
│        🌏 พร้อมออกเดินทางแล้วหรือยัง?                    │
│     ทัวร์คุณภาพ ราคาโปร จองได้วันนี้!                     │
│                                                           │
│              [🔍 ค้นหาทัวร์เลย]                          │
│         หรือ LINE: @mardatours  📞 02-XXX-XXXX          │
│                                                           │
└──────────────────────────────────────────────────────────┘
```

**Data Source:** Static content

---

### สรุป Data Queries ทั้งหมดของหน้าแรก

```typescript
// pages/index.vue — useAsyncData parallel fetching
const [
  { data: featuredTours },   // S1 Hero
  { data: popularTours },    // S3 ยอดนิยม
  { data: urgentPackages },  // S4 ใกล้เต็ม
  { data: earlyBirds },      // S5 Early Bird
  { data: featuredReviews }, // S8 รีวิว
  { data: tentativePkgs },   // S9 กำลังจะเปิด
  { data: stats },           // S2 Trust Bar
] = await Promise.all([
  useSupabaseClient().from('v_tour_cards')
    .select('id,title_th,cover_image_url,min_price,location')
    .eq('is_featured', true).order('sort_order').limit(5),

  useSupabaseClient().from('v_tour_cards')
    .select('id,title_th,cover_image_url,location,duration_days,min_price,booking_count,avg_rating,review_count,total_available_seats,has_open_package')
    .eq('has_open_package', true).order('booking_count', { ascending: false }).limit(6),

  useSupabaseClient().from('packages')
    .select('id,price_adult,available_seats,total_seats,departure_date,tour:tours(id,title_th,cover_image_url)')
    .in('status', ['open']).gt('departure_date', today).lt('available_seats', 10)
    .order('available_seats', { ascending: true }).limit(4),

  useSupabaseClient().from('packages')
    .select('id,price_adult,early_bird_discount,early_bird_deadline,departure_date,tour:tours(id,title_th,cover_image_url)')
    .eq('status', 'open').not('early_bird_discount','is',null).gte('early_bird_deadline', today)
    .order('early_bird_deadline', { ascending: true }).limit(4),

  useSupabaseClient().from('reviews')
    .select('id,rating,body,created_at,tour:tours(title_th),reviewer:profiles(first_name_th,avatar_url)')
    .eq('is_featured', true).eq('is_published', true).limit(6),

  useSupabaseClient().from('packages')
    .select('id,min_participants,tour:tours(id,title_th,cover_image_url),interest_count:package_interests(count)')
    .eq('status', 'tentative').limit(3),

  useSupabaseClient().rpc('get_site_stats'),
])
```

> **หมายเหตุ Nuxt 3:** ใช้ `useAsyncData` + `$fetch` หรือ `useLazyAsyncData` สำหรับ sections ที่ไม่ critical SEO
> — S1, S2, S3 ควร fetch ที่ server (SSR) เพื่อ Core Web Vitals
> — S4–S10 fetch ที่ client ได้ (lazy) เพื่อลด TTFB

---

## 16. Tour Listing Page — /tours (pages/tours/index.vue)

> **สถานะ:** ✅ สร้างแล้ว (2026-02-25) — mock data, พร้อม connect Supabase

### Component Structure

```
pages/tours/index.vue              ← orchestrator: state + filter + sort + pagination
│
├── components/Tours/
│   ├── TourCard.vue               ← card (grid + list mode), props: tour, mode
│   ├── FilterSidebar.vue          ← desktop sidebar (location, price range, duration)
│   ├── ActiveChips.vue            ← แสดง active filter chips + X button
│   ├── SortToolbar.vue            ← result count + grid/list toggle + sort select
│   └── Pagination.vue             ← pagination with ellipsis
│
└── i18n: tours_page.*             ← th.json + en.json
```

---

### Layout (Desktop / Mobile)

```
DESKTOP
┌──────────────────────────────────────────────────────────────┐
│ Navbar                                                        │
├──────────────────────────────────────────────────────────────┤
│ WHITE SECTION: Title · Location Pills (scroll) · Search Bar  │
├────────────────────────────────────┬─────────────────────────┤
│  Filter Sidebar (lg:w-72 sticky)   │  Results Area           │
│  ┌──────────────────────────────┐  │  ActiveChips            │
│  │ ☑ เชียงใหม่                  │  │  SortToolbar (count + ⊞☰)│
│  │ ☐ กาญจนบุรี                 │  │                         │
│  │ ──── ราคา ────               │  │  [Card][Card][Card]     │
│  │ ▓▓▓░░ ≤ ฿5,000              │  │  [Card][Card][Card]     │
│  │ [1-2][3-5][5+]               │  │  [Card][Card][Card]     │
│  └──────────────────────────────┘  │                         │
│                                    │  Pagination             │
└────────────────────────────────────┴─────────────────────────┘

MOBILE
┌─────────────────────────────┐
│ พบ N ทัวร์ทั่วไทย           │
│ [ทั้งหมด][เชียงใหม่][กาญจฯ] │  ← horizontal scroll pills
│ [🔍 ค้นหา...]               │
│ ActiveChips (ถ้ามี)          │
│ count  [⊞☰]  [เรียงตาม ▾]  │
│ [Card 1 col เต็มจอ]          │
│ [หน้า X/N] [< ก่อนหน้า][ถัดไป >] │
└─────────────────────────────┘
```

---

### TourCard — ข้อมูลที่แสดง

```
Grid Mode (aspect 4:3):
┌──────────────────────────────┐
│  [รูป]  🔖ยอดนิยม  🏷️-15%OFF │  ← badges top-left, ❤ top-right
├──────────────────────────────┤
│ 📍เชียงใหม่  ⏱ 3วัน2คืน      │
│ ทัวร์พิชิตยอดดอยหลวงเชียงดาว │  ← line-clamp-2
│ ⭐⭐⭐⭐⭐ 4.9 · 128 คนจอง    │
├──────────────────────────────┤
│ ~~฿5,000~~  ฿4,250 /ท่าน   │
│ 🟠 เหลือ 3 ที่นั่งสุดท้าย    │  ← แสดงเฉพาะ seatsLeft ≤ 5
│ [    ดูรายละเอียด    ]       │
└──────────────────────────────┘

List Mode:
┌──────┬──────────────────────┬──────────────┐
│ [รูป] │ 📍loc ⏱dur           │ ~~5k~~ 4,250 │
│      │ ชื่อทริป (2 บรรทัด)   │ /ท่าน        │
│      │ ⭐4.9 · 128 คนจอง    │ [รายละเอียด] │
└──────┴──────────────────────┴──────────────┘
```

---

### Filter State (pages/tours/index.vue)

```typescript
interface TourListItem {
  id: string
  title: string
  location: string
  durationDays: number
  durationNights: number
  image: string
  rating: number
  bookingCount: string
  price: number
  originalPrice?: number   // early bird — แสดง strikethrough
  seatsLeft?: number       // urgency — แสดงถ้า ≤ 5
  badges: Array<{ text: string; cls: string }>
}

// State ใน page
const search            = ref('')
const selectedLocations = ref<string[]>([])   // multi-select จาก pills + sidebar
const selectedDuration  = ref<string | null>(null)  // '1-2' | '3-5' | '5+'
const priceMax          = ref(10000)
const sort              = ref('popular')       // default = ยอดนิยม
const viewMode          = ref<'grid' | 'list'>('grid')
const page              = ref(1)
const PAGE_SIZE         = 9
```

---

### Connect Supabase (TODO เมื่อ backend พร้อม)

```typescript
// แทน mock allTours ด้วย:
const { data: tours } = await useSupabaseClient()
  .from('v_tour_cards')
  .select(`
    id, title_th, location,
    duration_days, duration_nights,
    cover_image_url,
    min_price, early_bird_discount,
    booking_count, avg_rating,
    total_available_seats, has_open_package
  `)
  .eq('has_open_package', true)
  .order('booking_count', { ascending: false })

// Map ให้ตรง TourListItem interface
```

---

### SEO

```typescript
useSeoMeta({
  title: () => t('tours_page.seo_title'),
  description: () => t('tours_page.seo_description'),
})
// i18n keys อยู่ใน tours_page.seo_title / tours_page.seo_description
```

---

## 17. Tour Detail Page — /tours/:id (pages/tours/[id].vue)

### Layout Overview (Desktop)

```
┌───────────────────────────────────────────────────────────────┐
│ Navbar                                                         │
├───────────────────────────────────────────────────────────────┤
│ หน้าแรก > ทัวร์ > ภูเก็ต > ภูเก็ต สวรรค์ทะเลใต้    Breadcrumb│
├──────────────────────────────────────────┬────────────────────┤
│                                          │  Sticky Sidebar    │
│  [===== Gallery Swiper (4:3) =====]      │ ┌────────────────┐ │
│  [thumb][thumb][thumb][thumb]            │ │ เริ่ม ฿4,250/คน│ │
│                                          │ │ ⭐4.9 (38 รีวิว)│ │
│  📍ภูเก็ต  ⏱3วัน2คืน  🗂ธรรมชาติ  👶8+ │ │ 🟡 เหลือ 5 ที่ │ │
│                                          │ │                │ │
│  ┌──────┬─────────────┬────────────┐    │ │ เลือกแพ็คเกจ   │ │
│  │ข้อมูล│ แพ็คเกจ&ราคา│   รีวิว   │    │ │ [Standard ▾]   │ │
│  └──────┴─────────────┴────────────┘    │ │ วันเดินทาง     │ │
│                                          │ │ [15 มี.ค. ▾]   │ │
│  [Tab Content]                           │ │ จำนวนคน        │ │
│                                          │ │ [-] 2 [+]      │ │
│                                          │ │                │ │
│                                          │ │ รวม ฿8,500     │ │
│                                          │ │ [จองเลย →]     │ │
│                                          │ └────────────────┘ │
├──────────────────────────────────────────┴────────────────────┤
│ [Mobile Bottom Bar]  เริ่ม ฿4,250   [จองเลย →]               │
└───────────────────────────────────────────────────────────────┘
```

---

### Tab 1 — ข้อมูลทัวร์

```
┌───────────────────────────────────────────────────────────────┐
│  ✨ ไฮไลท์                                                     │
│  • ดำน้ำดูปะการังที่เกาะราชา                                   │  ← highlights (markdown)
│  • ชมพระอาทิตย์ตกที่แหลมพรหมเทพ                              │
│  • อาหารทะเลสดๆ ริมหาด                                        │
│                                                               │
│  ───────────────────────────────────────────────────────────  │
│  📝 รายละเอียดทัวร์                      [TH] [EN]            │  ← toggle ภาษา
│  description_th / description_en (ตามที่ toggle)               │
│                                                               │
│  ───────────────────────────────────────────────────────────  │
│  ✅ สิ่งที่รวมในราคา        ❌ ไม่รวมในราคา                    │
│  • อาหาร 3 มื้อ/วัน         • ตั๋วเครื่องบิน                 │  ← inclusions/exclusions
│  • โรงแรม 3 ดาว             • ค่าทิปไกด์                      │    จาก packages[selected]
│  • รถรับ-ส่งสนามบิน          • ค่าใช้จ่ายส่วนตัว              │
│                                                               │
│  ───────────────────────────────────────────────────────────  │
│  📋 เงื่อนไขการเดินทาง                                         │
│  • อายุขั้นต่ำ: 8 ปี  (min_age)                               │
│  • ต้องมีหนังสือเดินทาง (conditions.require_passport)         │
└───────────────────────────────────────────────────────────────┘
```

---

### Tab 2 — แพ็คเกจ & ราคา

**Package Card (1 card ต่อ 1 แพ็คเกจ):**

```
┌───────────────────────────────────────────────────────────────┐
│  Standard Package                              🟢 เปิดรับจอง  │
│                                                               │
│  วันเดินทาง:  ●15 มี.ค.  ○22 มี.ค.  ○5 เม.ย.               │  ← ปุ่มเลือกวัน
│               (แต่ละวัน = แต่ละ packages row)                 │
│                                                               │
│  ราคา:   ผู้ใหญ่  ฿4,250/คน      ← price_adult              │
│          เด็ก    ฿3,200/คน      ← price_child               │
│          ทารก   ฿1,500/คน       ← price_infant              │
│                                                               │
│  🏨 โรงแรม: Patong Beach Hotel (hotel_info)                  │
│                                                               │
│  ที่นั่ง: ██████████████░░░░░  เหลือ 5 ที่นั่ง               │  ← progress bar
│                                                               │
│  🕐 กำหนดการ                              [펼치기 ▾]          │  ← Accordion
│  ├── Day 1: สนามบิน → เช็คอินโรงแรม → ดินเนอร์             │
│  ├── Day 2: ดำน้ำเกาะราชา → ชมพระอาทิตย์ตก                 │
│  └── Day 3: เช้า Free → เช็คเอาท์ → สนามบิน                │
│                                                               │
│                                          [จองแพ็คเกจนี้ →]   │
└───────────────────────────────────────────────────────────────┘

─── Tentative Package ───────────────────────────────────────────
┌───────────────────────────────────────────────────────────────┐
│  VIP Package (Tentative)              🟡 รอเปิดรับจอง        │
│                                                               │
│  ยังต้องการผู้สนใจอีก 12 คน เพื่อเปิดรอบนี้                   │
│  ████████░░░░░░░░░░░░░  8 / 20 คน                           │  ← interest_count / min_participants
│                                                               │
│  ราคาประมาณ: ฿12,000/คน   วันเดินทาง: เม.ย. 2026            │
│                                                               │
│  [🔔 แจ้งความสนใจ — รับแจ้งเมื่อเปิดจอง]                    │
└───────────────────────────────────────────────────────────────┘
```

**Data Source:**
```typescript
// pages/tours/[id].vue
const { data: tour } = await useSupabaseClient()
  .from('tours')
  .select(`
    id, title_th, title_en,
    description_th, description_en,
    highlights, location, duration_days, duration_nights,
    category, cover_image_url, gallery_urls,
    min_age, max_age, conditions,
    packages (
      id, name, departure_date, return_date,
      price_adult, price_child, price_infant,
      available_seats, total_seats, status,
      inclusions, exclusions, itinerary, hotel_info,
      early_bird_discount, early_bird_deadline,
      min_participants
    )
  `)
  .eq('id', tourId)
  .eq('is_active', true)
  // packages RLS: status IN ('tentative','open','full') → กรองอัตโนมัติ
  .single()

// interest count สำหรับ tentative packages
const tentativeIds = tour?.packages
  .filter(p => p.status === 'tentative')
  .map(p => p.id) ?? []

const { data: interests } = tentativeIds.length
  ? await useSupabaseClient()
      .from('package_interests')
      .select('package_id, count:id.count()')
      .in('package_id', tentativeIds)
  : { data: [] }
```

---

### Tab 3 — รีวิว

```
┌───────────────────────────────────────────────────────────────┐
│  ⭐ 4.9 คะแนนเฉลี่ย  จากทั้งหมด 38 รีวิว                     │
│                                                               │
│  ⭐⭐⭐⭐⭐  ████████████████████  32 (84%)                    │
│  ⭐⭐⭐⭐    ████░░░░░░░░░░░░░░░   5 (13%)                    │
│  ⭐⭐⭐      █░░░░░░░░░░░░░░░░░   1 ( 3%)                    │
│  ⭐⭐        ░░░░░░░░░░░░░░░░░   0                           │
│  ⭐          ░░░░░░░░░░░░░░░░░   0                           │
│                                                               │
│  ─────────────────────────────────────────────────────────   │
│  [รูปโปรไฟล์] สมหญิง ว.     ⭐⭐⭐⭐⭐   มีนาคม 2026         │
│  "บริการดีมาก ไกด์ใส่ใจ อธิบายละเอียด ประทับใจมากค่ะ!"      │
│  [รูป1][รูป2]                                                │
│                                                               │
│  [รูปโปรไฟล์] ประสิทธิ์ ก.   ⭐⭐⭐⭐⭐   กุมภาพันธ์ 2026      │
│  "ทริปนี้ดีมากเลย วิวสวย อาหารอร่อย จะกลับมาอีกแน่นอน"      │
│                                                               │
│                         [โหลดรีวิวเพิ่มเติม]                 │
└───────────────────────────────────────────────────────────────┘
```

**Data Source:**
```typescript
// ดึง reviews แยก (lazy fetch เมื่อ click tab)
const { data: reviews } = await useSupabaseClient()
  .from('reviews')
  .select(`
    id, rating, title, body, photos, created_at,
    reviewer:profiles(first_name_th, last_name_th, avatar_url)
  `)
  .eq('tour_id', tourId)
  .eq('is_published', true)
  .order('created_at', { ascending: false })
  .range(0, 9)   // 10 รีวิวแรก, load more กด

// คำนวณ rating breakdown ใน client
const ratingBreakdown = computed(() => {
  const counts = [0, 0, 0, 0, 0]   // index 0 = 1 ดาว
  reviews.value?.forEach(r => counts[r.rating - 1]++)
  return counts.map((c, i) => ({
    stars: i + 1,
    count: c,
    pct: Math.round((c / (reviews.value?.length || 1)) * 100),
  })).reverse()   // 5 ดาว ก่อน
})
```

---

### SEO (Nuxt 3 — สำคัญมาก)

```typescript
// pages/tours/[id].vue — SSR fetch + SEO meta
useSeoMeta({
  title:          () => `${tour.value?.title_th} | มาร์ดาทัวร์`,
  description:    () => tour.value?.description_th?.slice(0, 160),
  ogTitle:        () => tour.value?.title_th,
  ogDescription:  () => tour.value?.description_th?.slice(0, 160),
  ogImage:        () => tour.value?.cover_image_url ?? '/og-default.jpg',
  ogType:         'website',
})

// JSON-LD Structured Data (Google Rich Results)
useSchemaOrg([{
  '@type': 'TouristAttraction',
  name:        tour.value?.title_th,
  description: tour.value?.description_th,
  image:       tour.value?.cover_image_url,
  aggregateRating: tour.value?.avg_rating ? {
    '@type':      'AggregateRating',
    ratingValue:  tour.value.avg_rating,
    reviewCount:  tour.value.review_count,
  } : undefined,
}])
```

---

### Sticky Bottom Bar (Mobile)

```
┌──────────────────────────────────────────────────────────────┐
│  เริ่ม ฿4,250/คน   ⭐4.9 (38)      [จองเลย →]               │
└──────────────────────────────────────────────────────────────┘
← แสดงเมื่อ scroll ผ่าน Hero Gallery บน mobile (useScrollY)
```

```typescript
const { y: scrollY } = useWindowScroll()
const showBottomBar = computed(() => scrollY.value > 400)
```

---

## 18. Booking Flow — /booking/:packageId (pages/booking/[packageId].vue)

### Step Progress Bar (ทุก step)

```
┌──────────────────────────────────────────────────────────────┐
│  ① ยืนยัน → ② ผู้โดยสาร → ③ คืนเงิน → ④ สรุป → ⑤ ยืนยัน   │
│  ●━━━━━━━━━━○━━━━━━━━━━○━━━━━━━━━━○━━━━━━━━━━○               │
│  (step ปัจจุบัน = filled circle, ผ่านแล้ว = check ✓)         │
└──────────────────────────────────────────────────────────────┘
```

---

### Step 1 — ยืนยันแพ็คเกจ + วันเดินทาง + จำนวนคน

```
┌──────────────────────────────────────────────────────────────┐
│  📋 ยืนยันรายละเอียดการจอง                                    │
│                                                               │
│  ┌────────────────────────────────────────────────────────┐  │
│  │ [cover_image_url]  ภูเก็ต สวรรค์ทะเลใต้               │  │
│  │                    📍 ภูเก็ต  ⏱ 3วัน 2คืน             │  │
│  │                    แพ็คเกจ: Standard                   │  │
│  └────────────────────────────────────────────────────────┘  │
│                                                               │
│  วันเดินทาง *                                                 │
│  ┌──────────────────────────────────────────────────────┐    │
│  │  ● 15 มี.ค. 2026   (เหลือ 8 ที่นั่ง)                │    │
│  │  ○ 22 มี.ค. 2026   (เหลือ 15 ที่นั่ง)               │    │  ← packages ที่ status=open
│  │  ○  5 เม.ย. 2026   (เหลือ 20 ที่นั่ง)               │    │    ของ tour เดียวกัน
│  └──────────────────────────────────────────────────────┘    │
│                                                               │
│  จำนวนผู้เดินทาง *                                            │
│  ┌────────────────────────────────────────┐                  │
│  │  ผู้ใหญ่  (฿4,250/คน)   [−]  2  [+]  │                  │
│  │  เด็ก    (฿3,200/คน)   [−]  0  [+]  │                  │
│  │  ทารก   (฿1,500/คน)   [−]  0  [+]  │                  │
│  └────────────────────────────────────────┘                  │
│  ⚠️ เหลือที่นั่งอีก 8 ที่  |  คุณเลือก 2 คน                  │
│                                                               │
│  ┌──────────────────────────────────────────────────────┐    │
│  │  สรุปราคาเบื้องต้น                                    │    │
│  │  ผู้ใหญ่  2 × ฿4,250  =  ฿8,500                     │    │
│  │  รวมทั้งหมด             ฿8,500                        │    │
│  └──────────────────────────────────────────────────────┘    │
│                                                               │
│                                        [ถัดไป: ผู้โดยสาร →]  │
└──────────────────────────────────────────────────────────────┘
```

**Data Source:**
```typescript
// ดึง packages ทั้งหมดของ tour เดิม (เพื่อให้เลือกวันเดินทาง)
// packageId ที่ส่งมาจาก Tour Detail = แพ็คเกจที่กด "จองเลย"
const { data: pkg } = await useSupabaseClient()
  .from('packages')
  .select(`
    id, name, departure_date, return_date,
    price_adult, price_child, price_infant,
    available_seats, total_seats, status,
    tour:tours(id, title_th, cover_image_url, location, duration_days, duration_nights)
  `)
  .eq('id', packageId)
  .single()

// ดึง sibling packages (วันอื่นๆ ของ tour เดียวกัน)
const { data: siblingPackages } = await useSupabaseClient()
  .from('packages')
  .select('id, name, departure_date, available_seats, status')
  .eq('tour_id', pkg.tour.id)
  .in('status', ['open'])
  .gt('departure_date', new Date().toISOString().slice(0, 10))
  .order('departure_date')

// Validation ก่อนไป step ถัดไป
function validateStep1(): string | null {
  if (!selectedPackageId.value) return 'กรุณาเลือกวันเดินทาง'
  const chosen = siblingPackages.value?.find(p => p.id === selectedPackageId.value)
  const total = numAdults.value + numChildren.value
  if (total <= 0) return 'กรุณาระบุจำนวนผู้เดินทาง'
  if (chosen && total > chosen.available_seats) return `ที่นั่งไม่เพียงพอ (เหลือ ${chosen.available_seats} ที่)`
  return null
}
```

---

### Step 2 — กรอกข้อมูลผู้โดยสาร

```
┌──────────────────────────────────────────────────────────────┐
│  👤 ผู้โดยสารคนที่ 1 (ผู้ใหญ่)                               │
│  ─────────────────────────────────────────────────────────── │
│  คำนำหน้า *        ชื่อ (ไทย) *         นามสกุล (ไทย) *      │
│  [นาย ▾]          [สมชาย          ]    [ใจดี            ]   │
│                                                               │
│  ชื่อ (EN)                  นามสกุล (EN)                      │
│  [Somchai          ]        [Jaidee          ]               │
│                                                               │
│  เพศ *             วันเกิด                อายุ                │
│  [● ชาย  ○ หญิง]  [DD/MM/YYYY    📅]    คำนวณอัตโนมัติ      │
│                                                               │
│  เอกสารเดินทาง                                                │
│  [● บัตรประชาชน  ○ Passport]                                 │
│  [1 - _ _ _ _ - _ _ _ _ _ - _ _ - _]   (13 หลัก)            │
│                                                               │
│  อาหารพิเศษ *                                                 │
│  ┌──────────────────────────────────────────────────────┐    │
│  │  🥦 มังสวิรัติ  🌱 วีแกน  ☪️ ฮาลาล  ⚠️ แพ้อาหาร   │    │  ← special_food_options
│  │  🍽 อื่นๆ       ✅ ทานได้ทุกอย่าง (default)          │    │
│  └──────────────────────────────────────────────────────┘    │
│                                                               │
│  ├── [เมื่อเลือก "แพ้อาหาร"] ────────────────────────────── │
│  │  ระบุรายละเอียดที่แพ้ *                                    │
│  │  [อาหารทะเล, กุ้ง                              ]          │
│  └─────────────────────────────────────────────────────────  │
│                                                               │
│  ความต้องการพิเศษ                                             │
│  [ต้องการวีลแชร์ / ห้องพักชั้นล่าง ฯลฯ          ]           │
│                                                               │
│  ผู้ติดต่อฉุกเฉิน                               [▾ ขยาย]    │
│  ├── ชื่อ: [_______________]                                  │
│  ├── เบอร์: [_______________]                                 │
│  └── ความสัมพันธ์: [คู่สมรส / พ่อแม่ / เพื่อน ▾]            │
│                                                               │
├──────────────────────────────────────────────────────────────┤
│  👤 ผู้โดยสารคนที่ 2 (ผู้ใหญ่)   [펼치기 ▾ กรอกข้อมูล]      │
│  (collapse ได้ เปิด-ปิด ทีละคน)                               │
├──────────────────────────────────────────────────────────────┤
│                          [← ย้อนกลับ]  [ถัดไป: คืนเงิน →]   │
└──────────────────────────────────────────────────────────────┘
```

**Data Source:**
```typescript
// ดึง special_food_options ครั้งแรก (server-side, cache ไว้)
const { data: foodOptions } = await useSupabaseClient()
  .from('special_food_options')
  .select('code, label_th, label_en, icon, description_th')
  .eq('is_active', true)
  .order('sort_order')
// → ไม่ต้อง auth (public read)

// สร้าง TravelerForm แบบ dynamic ตามจำนวนคน
const travelers = ref<TravelerForm[]>(
  Array.from({ length: numAdults + numChildren + numInfants }, (_, i) => ({
    age_type: i < numAdults ? 'adult' : i < numAdults + numChildren ? 'child' : 'infant',
    title: '', first_name_th: '', last_name_th: '',
    first_name_en: '', last_name_en: '',
    gender: '', date_of_birth: '',
    doc_type: 'id_card',
    id_card_number: '', passport_number: '',
    special_food: 'none', food_allergy_detail: '', special_needs: '',
    emergency_contact_name: '', emergency_contact_phone: '', emergency_contact_relation: '',
  }))
)

// Validation Schema (Yup — per traveler)
const travelerSchema = yup.object({
  title:          yup.string().required('กรุณาเลือกคำนำหน้า'),
  first_name_th:  yup.string().required('กรุณากรอกชื่อภาษาไทย'),
  last_name_th:   yup.string().required('กรุณากรอกนามสกุลภาษาไทย'),
  gender:         yup.string().oneOf(['male','female','other']).required(),
  id_card_number: yup.string().when('doc_type', {
    is: 'id_card',
    then: s => s.matches(/^\d{13}$/, 'บัตรประชาชนต้องมี 13 หลัก').required(),
  }),
  passport_number: yup.string().when('doc_type', {
    is: 'passport',
    then: s => s.required('กรุณากรอกเลข Passport'),
  }),
  special_food:   yup.string().required(),
  food_allergy_detail: yup.string().when('special_food', {
    is: 'allergy',
    then: s => s.required('กรุณาระบุรายละเอียดที่แพ้'),
  }),
})
```

---

### Step 3 — ช่องทางคืนเงิน

*(UI ออกแบบไว้แล้วใน Section 7 — ใช้ร่วมกันได้)*

**Pinia Draft Store:**
```typescript
// stores/bookingDraftStore.ts
interface BookingDraft {
  packageId:      string
  selectedDate:   string    // departure_date ที่เลือก
  numAdults:      number
  numChildren:    number
  numInfants:     number
  travelers:      TravelerForm[]
  refundBankInfo: RefundBankInfo
  couponCode:     string
  couponData:     Coupon | null
  step:           1 | 2 | 3 | 4 | 5
}

export const useBookingDraftStore = defineStore('bookingDraft', {
  state: (): BookingDraft => ({ ... }),
  getters: {
    subtotal: (s) =>
      s.numAdults    * (pkg?.price_adult  ?? 0) +
      s.numChildren  * (pkg?.price_child  ?? 0) +
      s.numInfants   * (pkg?.price_infant ?? 0),
    discount: (s) => {
      if (!s.couponData) return 0
      return s.couponData.discount_type === 'percent'
        ? Math.floor(subtotal * s.couponData.discount_value / 100)
        : s.couponData.discount_value
    },
    total: (s) => subtotal - discount,
  },
  // persist ไว้ใน sessionStorage (pinia-plugin-persistedstate)
  persist: { storage: sessionStorage },
})
```

---

### Step 4 — ใส่คูปอง + สรุปราคา

```
┌──────────────────────────────────────────────────────────────┐
│  🎟 คูปองส่วนลด                                               │
│  ┌──────────────────────────────┐  ┌────────────────┐        │
│  │  SUMMER20                    │  │  ✅ ใช้โค้ด    │        │
│  └──────────────────────────────┘  └────────────────┘        │
│  ✅ ส่วนลด 20%  (ลด ฿1,700)   [✕ ยกเลิกโค้ด]               │
│                                                               │
│  ─────────────────── สรุปรายการ ──────────────────────────── │
│  ┌──────────────────────────────────────────────────────┐    │
│  │  ภูเก็ต สวรรค์ทะเลใต้  |  Standard  |  15 มี.ค.    │    │
│  │                                                      │    │
│  │  ผู้ใหญ่    2 คน × ฿4,250     =  ฿8,500            │    │
│  │  เด็ก       1 คน × ฿3,200     =  ฿3,200            │    │
│  │  ─────────────────────────────────────────────────  │    │
│  │  ราคารวม                          ฿11,700           │    │
│  │  ส่วนลดคูปอง SUMMER20 (-20%)     -฿2,340           │    │
│  │  ─────────────────────────────────────────────────  │    │
│  │  💰 ยอดสุทธิ                      ฿9,360           │    │
│  │                                                      │    │
│  │  ├── มัดจำ (30%)                  ฿2,808           │    │
│  │  └── ส่วนที่เหลือ                 ฿6,552           │    │
│  └──────────────────────────────────────────────────────┘    │
│                                                               │
│  ℹ️ ชำระมัดจำก่อนได้  ส่วนที่เหลือชำระก่อนวันเดินทาง 30 วัน │
│                                                               │
│                        [← ย้อนกลับ]  [ถัดไป: ยืนยัน →]      │
└──────────────────────────────────────────────────────────────┘
```

**Data Source:**
```typescript
// validate coupon
async function applyCoupon(code: string) {
  const { data: coupon } = await useSupabaseClient()
    .from('coupons')
    .select('*')
    .eq('code', code.toUpperCase().trim())
    .eq('is_active', true)
    .single()

  if (!coupon) throw new Error('ไม่พบโค้ดนี้ในระบบ')

  const now = new Date()
  if (new Date(coupon.valid_from) > now)
    throw new Error('โค้ดนี้ยังไม่ถึงวันใช้งาน')
  if (coupon.valid_until && new Date(coupon.valid_until) < now)
    throw new Error('โค้ดนี้หมดอายุแล้ว')
  if (coupon.max_uses !== null && coupon.current_uses >= coupon.max_uses)
    throw new Error('โค้ดนี้ถูกใช้ครบจำนวนแล้ว')
  if (draft.subtotal < coupon.min_order_amount)
    throw new Error(`ยอดซื้อขั้นต่ำ ฿${coupon.min_order_amount.toLocaleString()}`)

  draft.couponData = coupon
}

// คำนวณมัดจำ (30% ของยอดสุทธิ — หรือ config ได้)
const DEPOSIT_RATE = 0.30
const depositAmount = computed(() => Math.ceil(draft.total * DEPOSIT_RATE))
```

---

### Step 5 — ยืนยัน + Google Login Gate

```
┌──────────────────────────────────────────────────────────────┐
│  ✅ ตรวจสอบข้อมูลก่อนยืนยัน                                  │
│                                                               │
│  ทัวร์:    ภูเก็ต สวรรค์ทะเลใต้  (Standard)                  │
│  วันไป:   15 มี.ค. 2026    วันกลับ: 17 มี.ค. 2026            │
│  ผู้โดยสาร: 2 ผู้ใหญ่, 1 เด็ก                                │
│                                                               │
│  ┌── ผู้โดยสาร ─────────────────────────────────────────┐    │
│  │  1. นาย สมชาย ใจดี   (ผู้ใหญ่)  🍽 ทานได้ทุกอย่าง   │    │
│  │  2. นาง สมหญิง ใจดี  (ผู้ใหญ่)  🥦 มังสวิรัติ        │    │
│  │  3. เด็กชาย สมศักดิ์  (เด็ก)    🍽 ทานได้ทุกอย่าง   │    │
│  └────────────────────────────────────────────────────────┘  │
│                                                               │
│  ┌── คืนเงิน ──────────────────────────────────────────┐    │
│  │  🏦 กสิกรไทย  |  1234-5-67890-1  |  สมชาย ใจดี     │    │
│  └────────────────────────────────────────────────────────┘  │
│                                                               │
│  💰 ยอดสุทธิ ฿9,360   |   มัดจำ ฿2,808                      │
│                                                               │
│  ☑️ ฉันยอมรับเงื่อนไขการจองและนโยบายการยกเลิก               │
│                                                               │
│  ─── ยังไม่ได้เข้าสู่ระบบ ──────────────────────────────    │
│  ┌──────────────────────────────────────────────────────┐    │
│  │  🔐 เข้าสู่ระบบด้วย Google เพื่อยืนยันการจอง         │    │
│  │                                                      │    │
│  │          [G  Continue with Google]                   │    │
│  │                                                      │    │
│  │  ข้อมูลที่คุณกรอกจะถูกบันทึกไว้                      │    │
│  └──────────────────────────────────────────────────────┘    │
│                                                               │
│  ─── ถ้า login แล้ว ──────────────────────────────────────── │
│                              [✅ ยืนยันและชำระเงิน →]        │
└──────────────────────────────────────────────────────────────┘
```

**Finalize Booking (หลัง Google login):**
```typescript
// stores/bookingDraftStore.ts
async function finalizePendingBooking() {
  const draft = useBookingDraftStore()
  if (!draft.packageId) return   // ไม่มี draft ที่ค้างอยู่

  const user = useSupabaseUser()
  if (!user.value) return        // ยังไม่ login

  const sb = useSupabaseClient()

  // 1. สร้าง Booking
  const { data: booking, error: bErr } = await sb
    .from('bookings')
    .insert({
      user_id:          user.value.id,
      package_id:       draft.packageId,
      coupon_id:        draft.couponData?.id ?? null,
      num_adults:       draft.numAdults,
      num_children:     draft.numChildren,
      num_infants:      draft.numInfants,
      package_price:    draft.subtotal,
      discount_amount:  draft.discount,
      total_price:      draft.total,
      refund_bank_info: draft.refundBankInfo,
    })
    .select('id, booking_code')
    .single()
  if (bErr) throw bErr

  // 2. Insert travelers ทั้งหมด
  const { error: tErr } = await sb
    .from('travelers')
    .insert(draft.travelers.map(t => ({
      booking_id:       booking.id,
      title:            t.title,
      first_name_th:    t.first_name_th,
      last_name_th:     t.last_name_th,
      first_name_en:    t.first_name_en || null,
      last_name_en:     t.last_name_en  || null,
      gender:           t.gender,
      date_of_birth:    t.date_of_birth || null,
      age_type:         t.age_type,
      id_card_number:   t.doc_type === 'id_card'  ? t.id_card_number  : null,
      passport_number:  t.doc_type === 'passport' ? t.passport_number : null,
      special_food:     t.special_food,
      food_allergy_detail: t.food_allergy_detail || null,
      special_needs:    t.special_needs || null,
      emergency_contact_name:     t.emergency_contact_name     || null,
      emergency_contact_phone:    t.emergency_contact_phone    || null,
      emergency_contact_relation: t.emergency_contact_relation || null,
    })))
  if (tErr) throw tErr

  // 3. ล้าง draft + redirect ไปชำระเงิน
  draft.$reset()
  await navigateTo(`/payment/${booking.id}`)
}
```

---

### หน้าชำระเงิน — /payment/:bookingId

```
┌──────────────────────────────────────────────────────────────┐
│  💳 ชำระเงิน                                                  │
│                                                               │
│  รหัสการจอง: BK-20260315-A1B2C                               │
│  ทัวร์: ภูเก็ต สวรรค์ทะเลใต้  |  15 มี.ค. 2026             │
│  ยอดรวม: ฿9,360                                              │
│                                                               │
│  ─── เลือกจำนวนที่ชำระ ─────────────────────────────────── │
│  [● ชำระมัดจำ  ฿2,808 (30%)]                                 │
│  [○ ชำระเต็มจำนวน  ฿9,360]                                   │
│                                                               │
│  ─── วิธีชำระเงิน ──────────────────────────────────────── │
│  [● PromptPay QR]  [○ โอนธนาคาร]                            │
│                                                               │
│  ── PromptPay QR ─────────────────────────────────────────  │
│  ┌────────────────────────────────────────────────────────┐  │
│  │  [QR Code Image — qr_image_url จาก bank_accounts]     │  │
│  │  หรือ Dynamic QR (ถ้า integrate Slip2Go)              │  │
│  │                                                        │  │
│  │  PromptPay: บจก. มาร์ดา ทัวร์  |  ฿2,808            │  │
│  │  ⏰ QR หมดอายุใน 29:45                                │  │
│  │  [📥 บันทึก QR]  [📋 Copy เบอร์]                      │  │
│  └────────────────────────────────────────────────────────┘  │
│                                                               │
│  ── โอนธนาคาร ────────────────────────────────────────────  │
│  (แสดงเมื่อเลือก "โอนธนาคาร")                               │
│  ┌────────────────────────────────────────────────────────┐  │
│  │  🏦 กสิกรไทย (Primary)           SCB  |  KTB           │  │  ← bank_accounts ที่ active
│  │  ─────────────────────────────────────────────────   │  │
│  │  ชื่อบัญชี: บริษัท มาร์ดา ทัวร์ จำกัด              │  │
│  │  เลขที่บัญชี: 123-4-56789-0                          │  │
│  │  [📋 Copy]                                            │  │
│  └────────────────────────────────────────────────────────┘  │
│                                                               │
│  ─── อัปโหลดสลิป ───────────────────────────────────────── │
│  ┌────────────────────────────────────────────────────────┐  │
│  │  📎 ลากไฟล์มาวาง หรือ คลิกเพื่อเลือก               │  │
│  │  JPG, PNG, PDF (ไม่เกิน 5MB)                          │  │
│  │  [preview รูปสลิปที่เลือก]                            │  │
│  └────────────────────────────────────────────────────────┘  │
│                                                               │
│                              [📤 ส่งสลิปยืนยันการชำระเงิน]   │
└──────────────────────────────────────────────────────────────┘
```

---

### หน้ายืนยัน — Confirmation

```
┌──────────────────────────────────────────────────────────────┐
│                                                               │
│                    ✅ รับสลิปเรียบร้อยแล้ว                   │
│              กำลังตรวจสอบการชำระเงินของคุณ                    │
│                                                               │
│  รหัสการจอง: BK-20260315-A1B2C                               │
│  ─────────────────────────────────────────────────────────   │
│  ทัวร์:    ภูเก็ต สวรรค์ทะเลใต้                               │
│  วันเดินทาง: 15 มี.ค. 2026  (วันกลับ: 17 มี.ค.)             │
│  ผู้โดยสาร: 2 ผู้ใหญ่, 1 เด็ก                                │
│  ยอดชำระมัดจำ: ฿2,808                                        │
│  สถานะ: 🟡 รอตรวจสอบสลิป                                     │
│  ─────────────────────────────────────────────────────────   │
│                                                               │
│  📧 เราจะแจ้งผลการตรวจสอบทาง Email ภายใน 1-2 ชั่วโมง        │
│                                                               │
│  ┌─────────────────────────────────────────────────────┐    │
│  │  [📋 ดูการจองของฉัน]    [💺 เลือกที่นั่งรถตู้]     │    │
│  └─────────────────────────────────────────────────────┘    │
│                                                               │
│  [← กลับหน้าแรก]                                             │
└──────────────────────────────────────────────────────────────┘
```

---

### สรุป Queries ทั้ง Booking Flow

```typescript
// Step 1 — init
supabase.from('packages').select('..., tour:tours(...)').eq('id', packageId)
supabase.from('packages').select('id, departure_date, available_seats').eq('tour_id', tourId).in('status', ['open'])

// Step 2 — food options (server-side, cache)
supabase.from('special_food_options').select('code, label_th, icon').eq('is_active', true)

// Step 4 — coupon
supabase.from('coupons').select('*').eq('code', code).eq('is_active', true).single()

// Step 5 — finalize (หลัง login)
supabase.from('bookings').insert({ ... })          // สร้าง booking
supabase.from('travelers').insert([...])           // insert ทุก traveler

// Payment page
supabase.from('bank_accounts').select('*').eq('is_active', true).order('is_primary', { ascending: false })
supabase.from('payments').insert({ booking_id, amount, payment_type, payment_method })
supabase.storage.from('payment-slips').upload(...)
supabase.from('payments').update({ slip_url, slip_uploaded_at, status: 'verifying' }).eq('id', paymentId)
```

---

## 19. My Account — /account/** (pages/account/)

> ทุกหน้าในกลุ่มนี้ต้อง login (middleware: auth)
> Layout: Sidebar navigation (desktop) | Bottom Tab Bar (mobile)

### Account Layout

```
Desktop:
┌─────────────────────────────────────────────────────────────┐
│ Navbar                                                       │
├──────────────┬──────────────────────────────────────────────┤
│  Sidebar     │                                               │
│  ──────────  │   [Page Content]                             │
│  [รูปโปรไฟล์]│                                               │
│  สมชาย ใจดี  │                                               │
│  ──────────  │                                               │
│  📋 การจอง   │                                               │
│  👤 โปรไฟล์  │                                               │
│  🧳 ผู้โดยสาร │                                               │
│  🔔 แจ้งเตือน │                                               │
│  🎟 คูปอง    │                                               │
│  ──────────  │                                               │
│  🚪 ออกจาก   │                                               │
│     ระบบ     │                                               │
└──────────────┴──────────────────────────────────────────────┘

Mobile Bottom Tab Bar:
┌──────────────────────────────────────────────────────────────┐
│  [📋จอง]  [👤โปรไฟล์]  [🧳โดยสาร]  [🔔แจ้งเตือน]  [🎟คูปอง] │
└──────────────────────────────────────────────────────────────┘
```

---

### /account — Dashboard

```
┌──────────────────────────────────────────────────────────────┐
│  👋 สวัสดี, สมชาย!                                           │
│                                                               │
│  ┌────────────┐ ┌────────────┐ ┌────────────┐ ┌───────────┐ │
│  │  📋  3     │ │  ✈️  1     │ │  ✅  8     │ │  ⭐  4.9  │ │
│  │ การจองทั้งหมด│ │ ทริปที่กำลัง│ │ ทริปที่    │ │  คะแนน   │ │
│  │            │ │   จะมาถึง  │ │  เสร็จสิ้น │ │  เฉลี่ย  │ │
│  └────────────┘ └────────────┘ └────────────┘ └───────────┘ │
│                                                               │
│  ─── ทริปที่กำลังจะมาถึง ─────────────────────────────────── │
│  ┌──────────────────────────────────────────────────────┐    │
│  │ [รูป]  ภูเก็ต สวรรค์ทะเลใต้                          │    │
│  │        15 มี.ค. 2026  (อีก 20 วัน)  🟡 รอตรวจสลิป  │    │
│  │        BK-20260315-A1B2C                             │    │
│  │        [ดูรายละเอียด]  [💳 ชำระส่วนที่เหลือ]         │    │
│  └──────────────────────────────────────────────────────┘    │
│                                                               │
│  ─── Quick Actions ────────────────────────────────────────  │
│  [🔍 ค้นหาทัวร์ใหม่]  [📋 ดูการจองทั้งหมด]  [🧳 ผู้โดยสาร]  │
└──────────────────────────────────────────────────────────────┘
```

**Data Source:**
```typescript
const user = useSupabaseUser()

// bookings stats + upcoming
const { data: bookings } = await useSupabaseClient()
  .from('bookings')
  .select(`
    id, booking_code, status, total_price, created_at,
    package:packages(
      departure_date, return_date,
      tour:tours(title_th, cover_image_url)
    ),
    payments(id, status, amount)
  `)
  .eq('user_id', user.value!.id)
  .order('created_at', { ascending: false })

const stats = computed(() => ({
  total:     bookings.value?.length ?? 0,
  upcoming:  bookings.value?.filter(b =>
    ['pending','confirmed','partially_paid','fully_paid'].includes(b.status)
  ).length ?? 0,
  completed: bookings.value?.filter(b => b.status === 'completed').length ?? 0,
}))

const upcomingBookings = computed(() =>
  bookings.value
    ?.filter(b => ['confirmed','partially_paid','fully_paid'].includes(b.status))
    .sort((a, b) =>
      new Date(a.package.departure_date).getTime() -
      new Date(b.package.departure_date).getTime()
    )
    .slice(0, 3)
)
```

---

### /account/bookings — การจองทั้งหมด

```
┌──────────────────────────────────────────────────────────────┐
│  📋 การจองของฉัน                                              │
│                                                               │
│  [ทั้งหมด(12)] [รอชำระ(2)] [ยืนยันแล้ว(1)] [เสร็จสิ้น(8)] [ยกเลิก(1)] │
│                                                               │
│  ┌──────────────────────────────────────────────────────┐    │
│  │  ภูเก็ต สวรรค์ทะเลใต้                   🟡 รอตรวจสลิป│    │
│  │  15–17 มี.ค. 2026   |   2 ผู้ใหญ่, 1 เด็ก           │    │
│  │  BK-20260315-A1B2C  |  ฿9,360  (มัดจำ ฿2,808)       │    │
│  │                          [ดูรายละเอียด →]            │    │
│  ├──────────────────────────────────────────────────────┤    │
│  │  เชียงใหม่ มนต์เสน่ห์                    ✅ ชำระครบแล้ว│    │
│  │  20–23 ม.ค. 2026   |   2 ผู้ใหญ่                    │    │
│  │  BK-20260120-B3C4D  |  ฿6,800                       │    │
│  │  [💺 เลือกที่นั่ง]  [ดูรายละเอียด →]                 │    │
│  ├──────────────────────────────────────────────────────┤    │
│  │  โตเกียว ซากุระ                           ✅ เสร็จสิ้น│    │
│  │  15–22 มี.ค. 2025  |  ฿29,900                       │    │
│  │  [⭐ เขียนรีวิว]  [ดูรายละเอียด →]                   │    │
│  └──────────────────────────────────────────────────────┘    │
└──────────────────────────────────────────────────────────────┘
```

**Status Badge Logic:**
```typescript
const STATUS_DISPLAY = {
  pending:         { label: 'รอชำระมัดจำ',   color: 'badge-warning'  },
  confirmed:       { label: 'ยืนยันแล้ว',     color: 'badge-info'     },
  partially_paid:  { label: 'ชำระบางส่วน',   color: 'badge-info'     },
  fully_paid:      { label: 'ชำระครบแล้ว',   color: 'badge-success'  },
  cancelled:       { label: 'ยกเลิกแล้ว',    color: 'badge-error'    },
  completed:       { label: 'เสร็จสิ้น',      color: 'badge-neutral'  },
} as const

// Payment status override (แสดงแทน booking status ถ้า pending)
function getDisplayStatus(booking: Booking) {
  const latestPayment = booking.payments?.at(-1)
  if (latestPayment?.status === 'verifying')     return { label: '🟡 รอตรวจสลิป',   color: 'badge-warning' }
  if (latestPayment?.status === 'pending_review') return { label: '🕐 รอ Finance อนุมัติ', color: 'badge-warning' }
  if (latestPayment?.status === 'rejected')       return { label: '❌ สลิปไม่ผ่าน',   color: 'badge-error'   }
  return STATUS_DISPLAY[booking.status]
}

// CTA ตาม status
function getBookingCTA(booking: Booking) {
  if (booking.status === 'pending')                     return { label: '💳 ชำระมัดจำ',        route: `/payment/${booking.id}` }
  if (booking.status === 'confirmed')                   return { label: '💳 ชำระส่วนที่เหลือ',  route: `/payment/${booking.id}` }
  if (booking.status === 'fully_paid')                  return { label: '💺 เลือกที่นั่ง',       route: `/booking/${booking.id}/seat` }
  if (booking.status === 'completed' && !booking.reviewed) return { label: '⭐ เขียนรีวิว',    route: `/review/${booking.id}` }
  return null
}
```

---

### /account/bookings/:id — รายละเอียดการจอง

```
┌──────────────────────────────────────────────────────────────┐
│  ← การจองของฉัน                                              │
│  BK-20260315-A1B2C              🟡 รอตรวจสลิป               │
│                                                               │
│  ┌── ข้อมูลทัวร์ ──────────────────────────────────────────┐ │
│  │ [รูป]  ภูเก็ต สวรรค์ทะเลใต้  (Standard)               │ │
│  │        📍 ภูเก็ต  |  15–17 มี.ค. 2026  |  3วัน2คืน    │ │
│  │        🏨 Patong Beach Hotel                           │ │
│  └────────────────────────────────────────────────────────┘ │
│                                                               │
│  ┌── ผู้โดยสาร ────────────────────────────────────────────┐ │
│  │  1. นาย สมชาย ใจดี      ผู้ใหญ่  🍽 ทานได้ทุกอย่าง   │ │
│  │     บัตรประชาชน: 1-2345-67890-12-3     [✏️ แก้ไข]     │ │
│  │  2. นาง สมหญิง ใจดี     ผู้ใหญ่  🥦 มังสวิรัติ        │ │
│  │     บัตรประชาชน: 3-4567-89012-34-5     [✏️ แก้ไข]     │ │
│  │  3. เด็กชาย สมศักดิ์ ใจดี  เด็ก  🍽 ทานได้ทุกอย่าง  │ │
│  │     บัตรประชาชน: 5-6789-01234-56-7     [✏️ แก้ไข]     │ │
│  └────────────────────────────────────────────────────────┘ │
│                                                               │
│  ┌── สรุปราคา ─────────────────────────────────────────────┐ │
│  │  ราคาทัวร์                              ฿11,700        │ │
│  │  ส่วนลดคูปอง SUMMER20                  -฿2,340        │ │
│  │  ยอดสุทธิ                               ฿9,360        │ │
│  │  ────────────────────────────────────────────────────  │ │
│  │  ชำระมัดจำแล้ว                          ฿2,808 ✅      │ │
│  │  ยังค้างชำระ                            ฿6,552        │ │
│  └────────────────────────────────────────────────────────┘ │
│                                                               │
│  ┌── ประวัติการชำระเงิน ───────────────────────────────────┐ │
│  │  PAY-20260315-X1Y2Z  |  ฿2,808  |  PromptPay          │ │
│  │  15 มี.ค. 2026 09:45          🟡 รอตรวจสลิป           │ │
│  │  [🔍 ดูสลิป]                                           │ │
│  └────────────────────────────────────────────────────────┘ │
│                                                               │
│  ┌── สถานะคืนเงิน (ถ้ามี refund_request) ─────────────────┐ │
│  │  ประเภท: ยกเลิกการจอง                                   │ │
│  │  ยอดคืน: ฿2,808  |  สถานะ: 🕐 รอ Finance อนุมัติ     │ │
│  │  คืนไปที่: กสิกรไทย  123-4-56789-0                    │ │
│  └────────────────────────────────────────────────────────┘ │
│                                                               │
│  ─────────────────────────────────────────────────────────   │
│  [💳 ชำระส่วนที่เหลือ ฿6,552]   [💺 เลือกที่นั่ง]           │
│  [🔴 ยกเลิกการจอง]  (แสดงเฉพาะ status = pending)           │
└──────────────────────────────────────────────────────────────┘
```

**Data Source:**
```typescript
// /account/bookings/[id].vue
const { data: booking } = await useSupabaseClient()
  .from('bookings')
  .select(`
    id, booking_code, status,
    num_adults, num_children, num_infants,
    package_price, discount_amount, total_price,
    cancel_reason, cancelled_at,
    package:packages(
      id, name, departure_date, return_date, hotel_info,
      tour:tours(title_th, cover_image_url, location, duration_days, duration_nights)
    ),
    coupon:coupons(code, discount_type, discount_value),
    travelers(
      id, title, first_name_th, last_name_th,
      age_type, id_card_number, passport_number,
      special_food, food_allergy_detail
    ),
    payments(
      id, payment_ref, amount, payment_type, payment_method,
      status, slip_url, created_at
    ),
    refund_requests(
      id, refund_type, refund_amount, status,
      bank_account_info, created_at
    )
  `)
  .eq('id', bookingId)
  .eq('user_id', user.value!.id)   // ← RLS ก็กรองให้ แต่ใส่ไว้เพื่อ explicit
  .single()

// ยอดที่ชำระแล้ว
const totalPaid = computed(() =>
  booking.value?.payments
    .filter(p => ['success','auto_approved'].includes(p.status))
    .reduce((s, p) => s + p.amount, 0) ?? 0
)
const remaining = computed(() =>
  (booking.value?.total_price ?? 0) - totalPaid.value
)
```

**Traveler Edit Modal:**
```typescript
// ลูกค้าแก้ผู้โดยสารของตัวเองได้ (travelers_update_own — migration 020)
async function saveTraveler(traveler: TravelerForm) {
  const { error } = await useSupabaseClient()
    .from('travelers')
    .update({
      first_name_th:    traveler.first_name_th,
      last_name_th:     traveler.last_name_th,
      first_name_en:    traveler.first_name_en || null,
      last_name_en:     traveler.last_name_en  || null,
      passport_number:  traveler.passport_number || null,
      id_card_number:   traveler.id_card_number  || null,
      special_food:     traveler.special_food,
      food_allergy_detail: traveler.food_allergy_detail || null,
      special_needs:    traveler.special_needs || null,
    })
    .eq('id', traveler.id)
  if (error) throw error
}
```

---

### /account/travelers — ผู้โดยสารที่บันทึกไว้

```
┌──────────────────────────────────────────────────────────────┐
│  🧳 ผู้โดยสารของฉัน                                          │
│  (รวมจากทุกการจองที่เคยทำ)                                    │
│                                                               │
│  ┌──────────────────────────────────────────────────────┐    │
│  │  👤 นาย สมชาย ใจดี                        [✏️ แก้ไข]│    │
│  │  ผู้ใหญ่  |  บัตรประชาชน: 1-2345-xxxxx-12-3        │    │
│  │  🍽 ทานได้ทุกอย่าง                                   │    │
│  │  จากการจอง: ภูเก็ต (มี.ค.26), เชียงใหม่ (ม.ค.26)    │    │
│  ├──────────────────────────────────────────────────────┤    │
│  │  👩 นาง สมหญิง ใจดี                       [✏️ แก้ไข]│    │
│  │  ผู้ใหญ่  |  Passport: AB1234567                     │    │
│  │  🥦 มังสวิรัติ                                        │    │
│  │  จากการจอง: ภูเก็ต (มี.ค.26)                         │    │
│  └──────────────────────────────────────────────────────┘    │
│                                                               │
│  💡 แก้ไขข้อมูลได้จนถึงก่อนวันเดินทาง                       │
└──────────────────────────────────────────────────────────────┘
```

**Data Source:**
```typescript
// ดึง travelers ทั้งหมดที่อยู่ใน booking ของ user นี้
// RLS travelers_select_own กรองให้อัตโนมัติ
const { data: travelers } = await useSupabaseClient()
  .from('travelers')
  .select(`
    id, title, first_name_th, last_name_th,
    first_name_en, last_name_en, age_type,
    id_card_number, passport_number,
    special_food, food_allergy_detail,
    special_needs,
    booking:bookings(
      id, booking_code,
      package:packages(
        departure_date,
        tour:tours(title_th)
      )
    )
  `)
  .order('created_at', { ascending: false })

// deduplicate ตามชื่อ (แสดงล่าสุด)
const uniqueTravelers = computed(() => {
  const seen = new Set<string>()
  return travelers.value?.filter(t => {
    const key = `${t.first_name_th}-${t.last_name_th}`
    if (seen.has(key)) return false
    seen.add(key)
    return true
  }) ?? []
})
```

---

### /account/profile — ข้อมูลส่วนตัว

```
┌──────────────────────────────────────────────────────────────┐
│  👤 โปรไฟล์ของฉัน                                            │
│                                                               │
│          ┌──────────┐                                        │
│          │  [รูป]   │  ← avatar_url จาก Google              │
│          │  📷 เปลี่ยน│  (อัปโหลดใหม่หรือใช้ Google photo)   │
│          └──────────┘                                        │
│                                                               │
│  ชื่อ (ไทย) *                นามสกุล (ไทย) *                  │
│  [สมชาย            ]        [ใจดี              ]             │
│                                                               │
│  ชื่อ (EN)                   นามสกุล (EN)                     │
│  [Somchai           ]        [Jaidee             ]           │
│                                                               │
│  อีเมล (จาก Google — แก้ไขไม่ได้)                             │
│  [somchai@gmail.com                          🔒]             │
│                                                               │
│  เบอร์โทรศัพท์                                                │
│  [0812345678                                  ]              │
│                                                               │
│  Line ID                                                      │
│  [@somchai                                    ]              │
│                                                               │
│                              [💾 บันทึกข้อมูล]                │
└──────────────────────────────────────────────────────────────┘
```

**Data Source:**
```typescript
// ดึง profile ของ user ที่ login (profiles.id = auth.uid())
const { data: profile } = await useSupabaseClient()
  .from('profiles')
  .select('id, email, first_name_th, last_name_th, first_name_en, last_name_en, phone, avatar_url')
  .eq('id', user.value!.id)
  .single()

// อัปเดต profile
async function saveProfile(form: ProfileForm) {
  const { error } = await useSupabaseClient()
    .from('profiles')
    .update({
      first_name_th: form.first_name_th,
      last_name_th:  form.last_name_th,
      first_name_en: form.first_name_en || null,
      last_name_en:  form.last_name_en  || null,
      phone:         form.phone || null,
    })
    .eq('id', user.value!.id)
  if (error) throw error
}
```

---

### /account/coupons — คูปองที่เคยใช้

```
┌──────────────────────────────────────────────────────────────┐
│  🎟 คูปองที่เคยใช้                                            │
│                                                               │
│  ┌──────────────────────────────────────────────────────┐    │
│  │  SUMMER20                              ✅ ใช้แล้ว    │    │
│  │  ลด 20%  |  ใช้กับ: ภูเก็ต สวรรค์ทะเลใต้             │    │
│  │  ประหยัดไป: ฿2,340  |  15 มี.ค. 2026               │    │
│  ├──────────────────────────────────────────────────────┤    │
│  │  NEWYEAR25                             ✅ ใช้แล้ว    │    │
│  │  ลด ฿500  |  ใช้กับ: เชียงใหม่ มนต์เสน่ห์             │    │
│  │  ประหยัดไป: ฿500  |  20 ม.ค. 2026                  │    │
│  └──────────────────────────────────────────────────────┘    │
│                                                               │
│  💡 ติดตามโปรโมชั่นใหม่ผ่าน Line: @mardatours               │
└──────────────────────────────────────────────────────────────┘
```

**Data Source:**
```typescript
// bookings ที่มี coupon_id → join coupons
const { data: usedCoupons } = await useSupabaseClient()
  .from('bookings')
  .select(`
    id, booking_code, discount_amount, created_at,
    coupon:coupons(code, discount_type, discount_value),
    package:packages(tour:tours(title_th))
  `)
  .eq('user_id', user.value!.id)
  .not('coupon_id', 'is', null)
  .order('created_at', { ascending: false })
```

---

### /account/notifications — การแจ้งเตือน

```
┌──────────────────────────────────────────────────────────────┐
│  🔔 การแจ้งเตือน                           [อ่านทั้งหมด]     │
│                                                               │
│  ┌──────────────────────────────────────────────────────┐    │
│  │  🟢 ●  ✅ ชำระเงินสำเร็จ!                           │    │
│  │  การจอง BK-20260315-A1B2C ได้รับการยืนยันแล้ว       │    │
│  │  15 มี.ค. 2026 · 10:30 น.                          │    │
│  ├──────────────────────────────────────────────────────┤    │
│  │  🔵 ●  💺 เปิดให้เลือกที่นั่งแล้ว!                  │    │
│  │  ทัวร์ภูเก็ต 15 มี.ค. — สามารถเลือกที่นั่งได้แล้ว   │    │
│  │  14 มี.ค. 2026 · 08:00 น.            [เลือกที่นั่ง →]│    │
│  ├──────────────────────────────────────────────────────┤    │
│  │     ⏰ อย่าลืมชำระส่วนที่เหลือ!                     │    │
│  │  ทัวร์ภูเก็ต 15 มี.ค. — ครบกำหนดชำระ ภายใน 7 วัน   │    │
│  │  13 มี.ค. 2026 · 09:00 น.            [ชำระเงิน →]  │    │
│  └──────────────────────────────────────────────────────┘    │
└──────────────────────────────────────────────────────────────┘
```

**Data Source (Realtime):**
```typescript
// subscribe notifications แบบ realtime
// (ต้องมี notifications table — ตรวจสอบก่อน deploy)
const { data: notifications } = await useSupabaseClient()
  .from('notifications')
  .select('id, type, title, body, data, is_read, created_at')
  .eq('user_id', user.value!.id)
  .order('created_at', { ascending: false })
  .limit(20)

// Realtime subscription
useSupabaseClient()
  .channel('notifications')
  .on('postgres_changes', {
    event: 'INSERT',
    schema: 'public',
    table: 'notifications',
    filter: `user_id=eq.${user.value!.id}`,
  }, (payload) => {
    notifications.value?.unshift(payload.new as Notification)
  })
  .subscribe()

// mark as read
async function markAllRead() {
  await useSupabaseClient()
    .from('notifications')
    .update({ is_read: true })
    .eq('user_id', user.value!.id)
    .eq('is_read', false)
}
```

---

### สรุป Queries ทั้ง My Account

```typescript
// /account (dashboard)
supabase.from('bookings').select('id,booking_code,status,total_price,package(departure_date,tour(title_th,cover_image_url)),payments(status,amount)').eq('user_id', uid)

// /account/bookings
supabase.from('bookings').select('id,booking_code,status,...').eq('user_id', uid).order('created_at',{ascending:false})

// /account/bookings/:id
supabase.from('bookings').select('..., travelers(...), payments(...), refund_requests(...)').eq('id', bookingId).eq('user_id', uid).single()

// /account/travelers
supabase.from('travelers').select('..., booking:bookings(booking_code,package(...))').order('created_at',{ascending:false})
// RLS กรองให้ only own travelers

// /account/profile
supabase.from('profiles').select('*').eq('id', uid).single()
supabase.from('profiles').update({...}).eq('id', uid)

// /account/coupons
supabase.from('bookings').select('discount_amount,coupon:coupons(...),package:packages(tour:tours(title_th))').eq('user_id', uid).not('coupon_id','is',null)

// /account/notifications
supabase.from('notifications').select('*').eq('user_id', uid).order('created_at',{ascending:false}).limit(20)
```

---

## 20. Seat Selection — /booking/:bookingId/seat (pages/booking/[bookingId]/seat.vue)

> เข้าได้เมื่อ booking.status = 'fully_paid' หรือ 'confirmed'
> middleware: auth + ตรวจ booking เป็นของ user นี้

### เงื่อนไขการใช้งาน

```typescript
// Guard ก่อนเข้าหน้า
const canSelectSeat = computed(() =>
  ['confirmed', 'partially_paid', 'fully_paid'].includes(booking.value?.status ?? '')
)

// เปลี่ยนที่นั่งได้จนถึงก่อน departure_date 24 ชม.
const canChange = computed(() => {
  const dep = new Date(booking.value?.package.departure_date ?? '')
  return dep.getTime() - Date.now() > 24 * 60 * 60 * 1000
})
```

---

### Layout Overview

```
Desktop:
┌─────────────────────────────────────────────────────────────┐
│  ← กลับ  |  💺 เลือกที่นั่ง  |  ภูเก็ต สวรรค์ฯ 15 มี.ค.   │
├────────────────────────────────┬────────────────────────────┤
│                                │                            │
│  [Tab: 🚐 รถคันที่ 1 (ไกด์: สม)]│   Traveler Assignment      │
│  [Tab: 🚐 รถคันที่ 2]           │   ─────────────────────    │
│                                │   👤 สมชาย ใจดี            │
│  ┌──────────────────────────┐  │       ที่นั่ง: 2-B  ✅       │
│  │   🚐 รถตู้  VIP คันที่ 1 │  │   👩 สมหญิง ใจดี           │
│  │   ─────────────────────  │  │       ที่นั่ง: ยังไม่เลือก  │
│  │   [SEAT MAP]             │  │   👦 สมศักดิ์ ใจดี          │
│  └──────────────────────────┘  │       ที่นั่ง: ยังไม่เลือก  │
│                                │   ─────────────────────    │
│  [Legend]                      │   [✅ บันทึกที่นั่ง]        │
│                                │                            │
└────────────────────────────────┴────────────────────────────┘

Mobile:
┌──────────────────────────────────────────┐
│  💺 เลือกที่นั่ง | ภูเก็ต 15 มี.ค.      │
│  [🚐 รถคันที่ 1 ▾] (dropdown เลือกรถ)   │
├──────────────────────────────────────────┤
│  [Seat Map — scrollable]                  │
├──────────────────────────────────────────┤
│  ผู้โดยสาร: 👤 — 👩 2-B ✅ — 👦 —       │
│                    [✅ บันทึก]            │
└──────────────────────────────────────────┘
```

---

### Seat Map (หัวใจของหน้านี้)

```
รถตู้ VIP คันที่ 1  (ทะเบียน กก-1234)
ไกด์: สมพล รักงาน

    ┌────────────────────────────────────────┐
    │  🚐 หน้ารถ                              │
    │  ┌────────┐              ┌────────┐    │
    │  │ คนขับ  │              │ ไกด์   │    │
    │  │  🔒    │              │  🔒    │    │
    │  └────────┘              └────────┘    │
    │──────────────── ประตู ─────────────────│
    │  ┌──────┐   ┌──────┐   ┌──────┐       │
    │  │ 1-A  │   │ 1-B  │   │ 1-C  │       │   แถว 1
    │  │  🟢  │   │ สม  │   │  🟢  │       │   1-B = จองโดย booking อื่น
    │  │      │   │ 🔴   │   │      │       │
    │  └──────┘   └──────┘   └──────┘       │
    │  ┌──────┐   ┌──────┐   ┌──────┐       │
    │  │ 2-A  │   │ 2-B  │   │ 2-C  │       │   แถว 2
    │  │  🟢  │   │สมชาย │   │  🟢  │       │   2-B = ของ booking เรา (สมชาย)
    │  │      │   │ 🟦   │   │      │       │
    │  └──────┘   └──────┘   └──────┘       │
    │  ┌──────┐   ┌──────┐   ┌──────┐       │
    │  │ 3-A  │   │ 3-B  │   │ 3-C  │       │   แถว 3
    │  │ 🟡กำลัง│  │  🟢  │   │  🟢  │       │   3-A = กำลังเลือก (selected)
    │  │ เลือก │  │      │   │      │       │
    │  └──────┘   └──────┘   └──────┘       │
    └────────────────────────────────────────┘

  Legend:
  🟢 ว่าง    🔴 จองแล้ว (booking อื่น)
  🟦 ของฉัน  🟡 กำลังเลือก  🔒 ล็อค (คนขับ/ไกด์)
```

---

### Seat State Logic

```typescript
// utils/seatLayout.ts
interface SeatLayout {
  rows:    number           // จำนวนแถว
  columns: string[]         // ["A","B","C"]
  locked:  string[]         // ["1-A", "1-C"] คนขับ/ไกด์
}

type SeatStatus = 'available' | 'occupied' | 'mine' | 'locked' | 'selecting'

interface SeatCell {
  code:       string       // "2-B"
  row:        number
  column:     string
  status:     SeatStatus
  travelerName?: string    // ชื่อผู้โดยสารที่นั่งนี้ (ถ้า 'mine')
  traveler_id?: string
}

function buildSeatGrid(
  layout:      SeatLayout,
  assignments: SeatAssignment[],   // ทุก booking ของ trip_van นี้
  myBookingId: string,
  selecting:   string | null,      // seat_code ที่ hover/click อยู่
): SeatCell[][] {
  return Array.from({ length: layout.rows }, (_, r) =>
    layout.columns.map(col => {
      const code   = `${r + 1}-${col}`
      const assign = assignments.find(a => a.seat_code === code)

      let status: SeatStatus = 'available'
      if (layout.locked.includes(code))         status = 'locked'
      else if (code === selecting)              status = 'selecting'
      else if (assign?.booking_id === myBookingId) status = 'mine'
      else if (assign)                          status = 'occupied'

      return {
        code, row: r + 1, column: col, status,
        travelerName: assign?.traveler
          ? `${assign.traveler.first_name_th}`
          : undefined,
        traveler_id: assign?.traveler_id,
      }
    })
  )
}

// สีและ CSS class ตาม status
const SEAT_STYLE: Record<SeatStatus, string> = {
  available: 'bg-green-100 border-green-400 hover:bg-green-200 cursor-pointer',
  occupied:  'bg-red-100   border-red-400   cursor-not-allowed opacity-60',
  mine:      'bg-blue-200  border-blue-500  cursor-pointer',
  locked:    'bg-gray-200  border-gray-400  cursor-not-allowed',
  selecting: 'bg-yellow-200 border-yellow-500 ring-2 ring-yellow-400',
}
```

---

### Traveler Assignment Modal

```
┌──────────────────────────────────────────────────────────────┐
│  💺 เลือกที่นั่ง 3-A                                          │
│  ─────────────────────────────────────────────────────────── │
│  เลือกผู้โดยสารที่จะนั่งที่นั่งนี้:                            │
│                                                               │
│  ┌──────────────────────────────────────────────────────┐    │
│  │  ○  👤 นาย สมชาย ใจดี      (ผู้ใหญ่)                │    │
│  │     ปัจจุบัน: ที่นั่ง 2-B  [ย้ายมาที่นี่]             │    │
│  ├──────────────────────────────────────────────────────┤    │
│  │  ●  👩 นาง สมหญิง ใจดี     (ผู้ใหญ่)                │    │
│  │     ปัจจุบัน: ยังไม่ได้เลือก                          │    │
│  ├──────────────────────────────────────────────────────┤    │
│  │  ○  👦 เด็กชาย สมศักดิ์ ใจดี (เด็ก)                │    │
│  │     ปัจจุบัน: ยังไม่ได้เลือก                          │    │
│  └──────────────────────────────────────────────────────┘    │
│                                                               │
│              [ยกเลิก]          [✅ ยืนยัน]                   │
└──────────────────────────────────────────────────────────────┘
```

---

### Assignment Flow

```
[ลูกค้า click ที่นั่ง 3-A (ว่าง)]
  │
  ├── status = 'available' → เปิด Modal เลือก traveler
  │     → เลือก สมหญิง → [ยืนยัน]
  │     → INSERT seat_assignments
  │         { trip_van_id, traveler_id, booking_id,
  │           seat_code: '3-A', seat_row: 3, seat_column: 'A',
  │           assigned_by: 'customer' }
  │     → อัปเดต local state ทันที (optimistic update)
  │
  ├── status = 'mine' → เปิด Modal ยืนยันยกเลิก
  │     "ต้องการยกเลิกที่นั่ง 2-B ของ สมชาย?"
  │     → [ยืนยัน] → DELETE seat_assignments WHERE id = xxx
  │     → อัปเดต local state
  │
  └── status = 'occupied' / 'locked' → ไม่ทำอะไร (cursor-not-allowed)
```

---

### Data Source

```typescript
// pages/booking/[bookingId]/seat.vue
const supabase = useSupabaseClient()
const user     = useSupabaseUser()

// 1. ดึง booking + package_id + travelers ของ booking นี้
const { data: booking } = await supabase
  .from('bookings')
  .select(`
    id, booking_code, status,
    package_id,
    package:packages(
      departure_date,
      tour:tours(title_th)
    ),
    travelers(
      id, first_name_th, last_name_th, age_type, title
    )
  `)
  .eq('id', bookingId)
  .eq('user_id', user.value!.id)
  .single()

// 2. ดึง trip_vans ของ package นี้ (พร้อมไกด์และ seat_layout)
const { data: tripVans } = await supabase
  .from('trip_vans')
  .select(`
    id, van_order,
    van:vans(id, name, license_plate, total_seats, seat_layout),
    guide:profiles!trip_vans_guide_id_fkey(first_name_th, last_name_th)
  `)
  .eq('package_id', booking.value!.package_id)
  .order('van_order')

// 3. ดึง seat_assignments ทั้งหมดของแต่ละ trip_van
//    (รวมทุก booking เพื่อรู้ว่าที่นั่งไหนถูกจองแล้ว)
const tripVanIds = tripVans.value?.map(tv => tv.id) ?? []
const { data: allAssignments } = await supabase
  .from('seat_assignments')
  .select(`
    id, trip_van_id, booking_id, traveler_id,
    seat_code, seat_row, seat_column, is_locked,
    traveler:travelers(first_name_th, last_name_th)
  `)
  .in('trip_van_id', tripVanIds)
// RLS: ลูกค้าเห็น assignment ของ booking ตัวเอง
//      + staff เห็นทั้งหมด
// ** ปัญหา: ลูกค้าไม่เห็น assignment ของ booking อื่น → ไม่รู้ที่นั่งไหนถูกจอง **
// แก้: เพิ่ม RLS policy "seat_assignments_select_trip" ให้อ่านได้ทุก booking
//      ของ trip_van เดียวกัน (ดู migration แนะนำด้านล่าง)
```

**⚠️ RLS Gap — ต้องแก้ก่อน deploy:**
```sql
-- migration 023 (แนะนำ)
-- ลูกค้าต้องเห็น seat_assignments ทั้งหมดของ trip_van
-- เพื่อรู้ว่าที่นั่งไหนถูกจองแล้ว (แต่ไม่เห็นข้อมูลผู้โดยสารคนอื่น)
CREATE POLICY "seat_assignments_select_trip" ON seat_assignments
  FOR SELECT USING (
    trip_van_id IN (
      SELECT tv.id FROM trip_vans tv
      JOIN bookings b ON b.package_id = tv.package_id
      WHERE b.user_id = auth.uid()
    )
  );
-- select เฉพาะ seat_code (ไม่ต้อง join traveler) ก็พอสำหรับแสดง occupied
```

---

### Insert / Delete Seat Assignment

```typescript
// กดยืนยันใน modal → assign seat
async function assignSeat(tripVanId: string, travelerId: string, seatCode: string) {
  const [row, col] = seatCode.split('-')

  // ลบ assignment เดิมของ traveler นี้ก่อน (ถ้ามี)
  const existing = myAssignments.value.find(a => a.traveler_id === travelerId)
  if (existing) {
    await supabase.from('seat_assignments').delete().eq('id', existing.id)
  }

  // insert ใหม่
  const { error } = await supabase
    .from('seat_assignments')
    .insert({
      trip_van_id:   tripVanId,
      traveler_id:   travelerId,
      booking_id:    bookingId,
      seat_code:     seatCode,
      seat_row:      parseInt(row),
      seat_column:   col,
      assigned_by:   'customer',
    })

  if (error?.code === '23505') {
    // UNIQUE constraint → ที่นั่งถูกจองไปแล้วระหว่างนี้ (race condition)
    toast.error('ที่นั่งนี้ถูกจองไปแล้ว กรุณาเลือกใหม่')
    await refreshAssignments()   // reload จาก DB
    return
  }
  if (error) throw error

  // optimistic update local state
  updateLocalAssignment(tripVanId, travelerId, seatCode)
  closeModal()
}

// ยกเลิกที่นั่ง
async function releaseSeat(assignmentId: string) {
  const { error } = await supabase
    .from('seat_assignments')
    .delete()
    .eq('id', assignmentId)
  if (error) throw error
  removeLocalAssignment(assignmentId)
}
```

---

### Traveler Assignment Summary

```
┌──────────────────────────────────────────────────────────────┐
│  📋 สรุปที่นั่ง                                               │
│                                                               │
│  👤 นาย สมชาย ใจดี          ที่นั่ง 2-B  🚐 รถคันที่ 1  ✅   │
│  👩 นาง สมหญิง ใจดี          ที่นั่ง 3-A  🚐 รถคันที่ 1  ✅   │
│  👦 เด็กชาย สมศักดิ์ ใจดี    ที่นั่ง —    ยังไม่เลือก  ⚠️   │
│                                                               │
│  ⚠️ กรุณาเลือกที่นั่งให้ครบทุกคน (เหลืออีก 1 คน)            │
│                                                               │
│              [✅ บันทึกที่นั่งทั้งหมด]                        │
│  💡 เปลี่ยนที่นั่งได้จนถึง 14 มี.ค. 2026 เวลา 15:00 น.      │
└──────────────────────────────────────────────────────────────┘
```

```typescript
// computed: ผู้โดยสารที่ยังไม่มีที่นั่ง
const unassignedTravelers = computed(() =>
  booking.value?.travelers.filter(t =>
    !myAssignments.value.some(a => a.traveler_id === t.id)
  ) ?? []
)

const allAssigned = computed(() => unassignedTravelers.value.length === 0)

// คำนวณ deadline เปลี่ยนที่นั่ง
const changeDeadline = computed(() => {
  const dep = new Date(booking.value?.package.departure_date ?? '')
  dep.setDate(dep.getDate() - 1)   // 1 วันก่อนเดินทาง
  dep.setHours(15, 0, 0, 0)
  return dep
})
```

---

### Multi-Van Scenario

```
ถ้าทริปมีหลายรถ (trip_vans มี > 1 row):

┌──────────────────────────────────────────────────────────────┐
│  เลือกรถที่จะนั่ง:                                            │
│  [🚐 รถคันที่ 1 — VIP  (เหลือ 5/10)]  ← tab active          │
│  [🚐 รถคันที่ 2 — Standard  (เหลือ 8/10)]                    │
│                                                               │
│  ⚠️ ผู้โดยสารในการจองเดียวกันสามารถนั่งต่างรถกันได้          │
│     แต่แนะนำให้นั่งรถเดียวกันเพื่อสะดวก                      │
└──────────────────────────────────────────────────────────────┘
```

```typescript
// state: รถที่กำลัง active
const activeVanId = ref<string>(tripVans.value?.[0]?.id ?? '')

const activeVan    = computed(() => tripVans.value?.find(tv => tv.id === activeVanId.value))
const activeSeatGrid = computed(() =>
  buildSeatGrid(
    activeVan.value?.van.seat_layout ?? { rows: 0, columns: [], locked: [] },
    allAssignments.value.filter(a => a.trip_van_id === activeVanId.value),
    bookingId,
    selecting.value,
  )
)
```

---

### สรุป Queries ทั้งหน้า

```typescript
// init (parallel fetch)
const [booking, tripVans, allAssignments] = await Promise.all([
  supabase.from('bookings')
    .select('id,booking_code,status,package_id,package:packages(departure_date,tour:tours(title_th)),travelers(id,first_name_th,last_name_th,age_type,title)')
    .eq('id', bookingId).eq('user_id', uid).single(),

  supabase.from('trip_vans')
    .select('id,van_order,van:vans(name,license_plate,total_seats,seat_layout),guide:profiles!trip_vans_guide_id_fkey(first_name_th,last_name_th)')
    .eq('package_id', packageId).order('van_order'),

  supabase.from('seat_assignments')
    .select('id,trip_van_id,booking_id,traveler_id,seat_code,seat_row,seat_column,is_locked,traveler:travelers(first_name_th)')
    .in('trip_van_id', tripVanIds),
])

// assign seat
supabase.from('seat_assignments').delete().eq('id', existingId)  // ลบเดิม
supabase.from('seat_assignments').insert({ trip_van_id, traveler_id, booking_id, seat_code, seat_row, seat_column, assigned_by:'customer' })

// release seat
supabase.from('seat_assignments').delete().eq('id', assignmentId)
```

---

## 21. UX/UI Design Prompts & Psychology Framework

> ส่วนนี้กำหนด **"เหตุผลเชิงจิตวิทยา"** เบื้องหลังทุก design decision
> ใช้เป็น prompt สำหรับ designer / developer ในการออกแบบ component
> อัปเดต: 2026-03-03

---

### 21.1 Design Philosophy — จิตวิทยาผู้ใช้งาน

| หลักการ | สาระ | ตัวอย่างใน Marda |
|--------|------|-----------------|
| **Hick's Law** | ตัวเลือกน้อย = ตัดสินใจเร็ว | Booking Flow แต่ละ Step มีเป้าหมายเดียว |
| **Miller's Law** | คนจำได้ 7±2 chunk | จัดกลุ่มฟอร์มผู้โดยสาร: Personal / Document / Special |
| **Peak-End Rule** | จำ peak + ending | Confirmation Page ต้องสร้าง delight (animation + วลีอบอุ่น) |
| **Progress Principle** | ความก้าวหน้า = แรงจูงใจ | Step progress bar + Profile Completion % |
| **Zeigarnik Effect** | คนอยากทำให้ครบ | Profile Bar "สมบูรณ์ 80%" ดึงให้กรอกต่อ |
| **Loss Aversion** | กลัวเสียมากกว่ากลัวพลาด | "เหลือ 2 วัน" แทน "อีก 2 วัน" |
| **Social Proof** | คนทำตามคนอื่น | "234 คนเดินทางกับเราแล้ว", rating จริง |
| **Scarcity** | ของน้อย = มีค่า | "เหลือ 3 ที่นั่ง" (available ≤ 5) |
| **Anchoring** | ราคาแรกที่เห็น = จุดอ้างอิง | ~~฿3,000~~ → **฿2,500** (Early Bird) |
| **Trust Signals** | ลดความกังวล = เพิ่ม conversion | SSL badge, ไอคอน bank verified, cancel policy |
| **Autonomy Bias** | ให้ควบคุมได้ = ไม่กดดัน | "ข้ามก่อน" ในทุก optional step |
| **Fitts's Law** | ขนาด ∝ ความง่ายกด | Touch target ≥ 44px, CTA Button เต็มความกว้าง mobile |
| **Recognition > Recall** | เห็นแล้วรู้ทันที ดีกว่าต้องจำ | Status = สี + icon + text ครบ 3 อย่างเสมอ |
| **Feedback Loop** | User ต้องรู้ว่าระบบรับรู้ action | Micro-animation ทุก interaction สำคัญ |

---

### 21.2 Design System

#### Color Palette

```
Primary:    #0284C7  sky-600    — ฟ้าทะเล → ความไว้วางใจ, ผ่อนคลาย
Secondary:  #0D9488  teal-600   — เขียวน้ำทะเล → ธรรมชาติ, สดชื่น
Accent:     #F97316  orange-500 — CTA หลัก → urgency แบบ warm (ไม่ aggressive)
Success:    #16A34A  green-600
Warning:    #D97706  amber-600
Error:      #DC2626  red-600
Surface:    #F8FAFC  slate-50   — พื้นหลัง (ไม่ขาวจัด → ลด eye strain)
Card:       #FFFFFF  white
Text:       #0F172A  slate-900
Muted:      #64748B  slate-500
```

**จิตวิทยาสี:**
- ฟ้า/เขียวทะเล → ใช้เป็น primary เพราะสื่อถึง "ทะเล ท่องเที่ยว ปลอดภัย"
- ส้ม Accent → CTA เท่านั้น (ไม่ใช้ decoration) ทำให้ user โฟกัส action ได้ถูก
- ไม่ใช้สีแดงใน CTA — แดง = danger, ใช้เฉพาะ error/cancel

#### Status Color Map (ใช้ทั้งระบบ ห้ามเบี่ยงเบน)

```
pending        → amber-600  + clock icon     "รอชำระมัดจำ"
confirmed      → sky-600    + check icon     "ยืนยันแล้ว"
partially_paid → violet-600 + card icon      "ชำระบางส่วน"
fully_paid     → green-600  + sparkle icon   "ชำระครบแล้ว"
cancelled      → red-600    + x-circle icon  "ยกเลิกแล้ว"
completed      → slate-500  + flag icon      "เสร็จสิ้น"
verifying      → amber-500  + loader icon    "รอตรวจสลิป"
rejected       → red-600    + alert icon     "สลิปไม่ผ่าน"
```

**กฎ:** ทุก status ต้องแสดง `สี + ไอคอน + ข้อความ` ครบ 3 องค์ประกอบเสมอ
(อย่าพึ่งสีเพียงอย่างเดียว — colorblind accessibility)

#### Typography

```
Font Family: Noto Sans Thai, Inter, system-ui (fallback)

Display:   36px / 700  — ชื่อทัวร์ใน Hero, Confirmation headline
Heading-1: 28px / 700  — Page title
Heading-2: 22px / 600  — Section title
Heading-3: 18px / 600  — Card title, Sub-section
Body:      16px / 400  — เนื้อหาทั่วไป (ไม่ต่ำกว่านี้บน mobile → ป้องกัน iOS zoom)
Small:     14px / 400  — Label, helper text, badge text
Tiny:      12px / 400  — Timestamp, legal text
```

---

### 21.3 UX Prompt — หน้าข้อมูลผู้ใช้งาน (`/account/profile`)

> **เป้าหมาย:** ให้ user รู้สึก "เป็นเจ้าของโปรไฟล์" + อยากกรอกข้อมูลให้ครบ
> **DB:** `profiles` table — fields ดู Section 2

#### Design Prompt

```
PROMPT: ออกแบบหน้าโปรไฟล์ที่ให้ความรู้สึก "ส่วนตัวและปลอดภัย"
        ไม่ใช่ form กรอกข้อมูลธรรมดา แต่เป็นพื้นที่ของ user เอง

LAYOUT:
- Hero: Avatar 96px กลางหน้า + ชื่อ + อีเมล (Identity anchor)
- Completion Bar: ทันทีใต้ avatar (Zeigarnik Effect)
- Form: 2-column บน desktop, 1-column บน mobile
- Sticky Save button: float bottom บน mobile
```

#### Profile Completion Bar

```
แสดง % จาก field ที่กรอก:
  first_name_th   → 20%
  last_name_th    → 20%
  phone           → 20%
  first_name_en   → 10%
  last_name_en    → 10%
  avatar_url      → 10%  (non-google)
  date_of_birth   → 10%  (จาก travelers ที่ user เคยกรอก)

แสดง: [████████░░] 80% สมบูรณ์ — "เพิ่มเบอร์โทรเพื่อรับ SMS เตือนทริป"
benefit message เปลี่ยนตาม field ที่ขาด:
  phone missing   → "รับ SMS เตือนก่อนเดินทาง"
  en_name missing → "จำเป็นถ้าท่านเดินทางต่างประเทศ"
  avatar missing  → "เพื่อให้ไกด์จำหน้าคุณได้"
```

#### Psychology Notes

```
✦ Identity Ownership:
  - แสดงชื่อ user ในทุก page (Navbar + Sidebar)
  - Avatar upload: ให้ user ควบคุม visual identity ของตัวเอง
  - ไม่ใช้ "บัญชีของคุณ" — ใช้ชื่อจริง: "โปรไฟล์ของสมชาย"

✦ Auto-save UX:
  - debounce 1.5 วินาที → save อัตโนมัติ
  - แสดง: "กำลังบันทึก..." → "บันทึกแล้ว ✓" (สีเขียว fade-out)
  - ลด anxiety ว่าจะกด Save ลืม

✦ Privacy Assurance:
  - เลขบัตร ปชช. แสดงเป็น "1-2345-xxxxx-12-3" (mask)
  - Passport แสดง "AB12xxx7"
  - Tooltip: "ข้อมูลนี้ใช้สำหรับยืนยันตัวตนในทริปเท่านั้น"

✦ Trust Badge:
  - "อีเมลยืนยันแล้ว ✓" — สีเขียว
  - "เชื่อมต่อด้วย Google" — logo Google + สีเทา
  - ไม่แสดงปุ่ม "เปลี่ยนรหัสผ่าน" สำหรับ Google user
```

---

### 21.4 UX Prompt — สถานะการจอง (Booking Status)

> **เป้าหมาย:** ลูกค้าเข้าใจสถานะได้ทันที + รู้ action ถัดไปโดยไม่ต้องคิด
> **DB:** `bookings`, `payments`, `travelers`, `seat_assignments`

#### Design Prompt (รายการจอง)

```
PROMPT: ออกแบบ Booking Card ที่ "Action-First" — สิ่งที่ต้องทำ
        ต้องอยู่ตรงหน้า ไม่ต้อง scroll หา ลูกค้าเห็น card แล้วรู้ทันทีว่า
        ต้องกดอะไรต่อ

Card Priority Hierarchy (จาก top ลง bottom):
  1. STATUS BADGE — เห็นก่อนทุกอย่าง (สี + icon + text)
  2. TOUR NAME + DATE — context
  3. CTA BUTTON — action ที่ต้องทำ (prominent, orange)
  4. PRICE SUMMARY — supporting info
  5. BOOKING CODE — reference (เล็กสุด, copy ได้)
```

#### Journey Progress Stepper

```
PROMPT: แสดง "เส้นทาง" ของการจองเหมือน user กำลังเดินทาง
        ทุก step ที่ผ่านแล้ว = ความสำเร็จ, step ถัดไป = สิ่งที่รอคอย

Steps:
  [✅] จองแล้ว
  [✅] ชำระมัดจำ
  [🔵] รอชำระส่วนที่เหลือ  ← CURRENT (highlight + pulse animation)
  [ ○] เลือกที่นั่ง
  [ ○] เดินทาง
  [ ○] เสร็จสิ้น / รีวิว

Desktop: Horizontal stepper (แสดงทุก step)
Mobile:  "ขั้นตอน 3 จาก 6 — รอชำระส่วนที่เหลือ" (compact)

Animation:
  - step ปัจจุบัน: pulse/glow เล็กน้อย (แสดงว่า active)
  - เมื่อ status เปลี่ยน: step เก่า animate เป็น ✅ (success sweep)
```

#### Urgency Patterns (Payment Deadline)

```
PROMPT: แสดง urgency แบบ "helpful warning" ไม่ใช่ "scare tactic"
        เป้าหมาย: ช่วย user ไม่พลาด deadline ไม่ใช่กดดัน

กฎการแสดง:
  remaining > 7 วัน  → ไม่แสดง urgency
  remaining 4-7 วัน  → info banner (สีฟ้า): "ต้องชำระก่อน 22 มี.ค."
  remaining 1-3 วัน  → warning banner (สีส้ม): "⚠️ ชำระก่อนพรุ่งนี้ เพื่อรักษาการจอง"
  remaining < 24 ชม. → error banner (สีแดง): "🚨 วันสุดท้ายวันนี้ — ชำระตอนนี้"
  overdue            → "การจองอาจถูกยกเลิก กรุณาติดต่อเจ้าหน้าที่"

Countdown Timer:
  แสดงเมื่อ remaining ≤ 24 ชม.
  Format: "เหลืออีก 14:32:05"
  ไม่แสดง countdown ถ้าเกิน 24 ชม. (กดดันเกินไป)
```

#### Seat Selection Reminder

```
PROMPT: แสดง reminder เลือกที่นั่งในจังหวะที่เหมาะ — ไม่รบกวน
        แต่ก็ไม่ให้ลืม

แสดงเมื่อ:
  booking.status IN ('confirmed', 'fully_paid')
  AND ไม่มี seat_assignments ของ booking นี้
  AND วันเดินทาง > 3 วันข้างหน้า

UI: Soft banner สีฟ้าอ่อน บน Booking Detail:
  "💺 ยังไม่ได้เลือกที่นั่ง — เลือกก่อนที่นั่งดีๆ จะเต็ม"
  [เลือกที่นั่งเลย →]

ไม่แสดงเป็น modal/popup (annoying) — ใช้ inline banner เท่านั้น
```

#### Booking Confirmation Page (Peak-End Rule)

```
PROMPT: Confirmation Page คือ peak moment ที่ user จะจดจำระบบ
        ต้องทำให้ memorable ด้วย 3 องค์ประกอบ:
        1. Visual Delight (animation)
        2. Personal Touch (ใช้ชื่อ user)
        3. Clear Next Step (ไม่ปล่อยให้หลง)

Headline: "🎉 ยืนยันการจองแล้ว คุณ[ชื่อ]!"
          → ใช้ชื่อจริง (ไม่ใช้ "สำเร็จแล้ว" ทั่วๆ ไป)

Sub-message (เปลี่ยนตามทัวร์):
  ทัวร์ทะเล   → "ทะเลรอคุณอยู่แล้ว ☀️"
  ทัวร์เชียงใหม่ → "ดอยรอคุณอยู่ ⛰️"
  ทัวร์ญี่ปุ่น  → "サクラが咲く頃に会いましょう 🌸"

Animation: Confetti เล็กน้อย (ไม่ excessive) หรือ wave animation
Duration: 2 วินาที แล้ว fade → content

Next Step Cards (3 cards):
  [💳 ชำระมัดจำ]   [💺 เลือกที่นั่ง]   [📅 เพิ่มในปฏิทิน]
  ← ทำแบบ priority: card 1 ใหญ่กว่า = สำคัญกว่า
```

---

### 21.5 UX Prompt — การเลือกที่นั่ง (`/booking/:bookingId/seat`)

> **เป้าหมาย:** สนุก + ง่าย เหมือนเลือกที่นั่งเครื่องบิน แต่เรียบง่ายกว่า
> **DB:** `trip_vans`, `vans.seat_layout` (JSONB), `seat_assignments`, `travelers`
> **Psychology:** Control + Gamification + Spatial Reasoning

#### Design Prompt (Seat Map)

```
PROMPT: ออกแบบ Seat Map ที่ใช้ Mental Model "เลือกที่นั่งเครื่องบิน"
        ที่ user คุ้นเคย แต่ scale ลงมาสำหรับรถตู้ 10-15 ที่นั่ง
        ต้องเห็นภาพรวมทั้งคันรถ ไม่ต้อง scroll ข้างใน seat map

Spatial Design Rules:
  - แสดง overhead view (มองจากบน) ของรถตู้
  - "หัวรถ" ชัดเจน (ไอคอนรถ + ป้ายคนขับ)
  - ช่องประตู: แสดงเป็น gap ระหว่าง row 1 กับ row 2
  - Row numbers: ซ้ายของ grid (1, 2, 3...)
  - Column letters: บนของ grid (A, B, C) ตาม seat_layout.columns
  - ขนาด seat button: 52×52px desktop / 44×44px mobile (Fitts's Law)
  - Gap ระหว่าง seat: 8px
  - Gap aisle กลาง: 16px (ถ้า columns > 2)
```

#### Seat States & Colors

```
STATE           COLOR                BORDER          CURSOR      TOOLTIP
available       white                sky-200         pointer     "ที่นั่ง [code] — กดเพื่อเลือก"
occupied_other  slate-200            slate-300       not-allowed "ที่นั่งนี้ถูกจองแล้ว"
locked          slate-100            slate-200       not-allowed "สำรองสำหรับคนขับ/ไกด์"
mine_1          traveler-color[0]    traveler-color  pointer     "สมชาย — กดเพื่อเปลี่ยน"
mine_2          traveler-color[1]    traveler-color  pointer     "สมหญิง — กดเพื่อเปลี่ยน"
mine_N          traveler-color[N-1]  traveler-color  pointer     "[ชื่อ] — กดเพื่อเปลี่ยน"
selecting       sky-100              sky-400         default     (กำลังเลือกอยู่)

Traveler Colors (ชุด 6 สี rotate):
  #0EA5E9 (sky)    #10B981 (emerald)   #F59E0B (amber)
  #8B5CF6 (violet) #EC4899 (pink)      #06B6D4 (cyan)

แสดงอักษรย่อ 2 ตัวกลาง seat: "สม" / "สห" / "สศ"
```

#### Traveler Assignment Popup

```
PROMPT: เมื่อกด seat ว่าง → แสดง Bottom Sheet (mobile) / Popover (desktop)
        ที่เลือกชื่อได้ง่าย ไม่ต้อง scroll

Bottom Sheet Layout (Mobile):
┌─────────────────────────────────────┐
│  ▬▬▬  (drag handle)                │
│  ที่นั่ง 3-B                         │
│  ─────────────────────────────────  │
│  เลือกให้ใคร?                        │
│                                     │
│  [🟦 สมชาย ใจดี]     ← ที่นั่ง: 2-B ✅│
│  [🟩 สมหญิง ใจดี]    ← ยังไม่มีที่นั่ง│  ← highlight
│  [🟧 สมศักดิ์ ใจดี]   ← ยังไม่มีที่นั่ง│
│                                     │
│  [ยกเลิก]                           │
└─────────────────────────────────────┘

UX Rules:
  - traveler ที่ยังไม่มีที่นั่ง: แสดงก่อน + highlight เล็กน้อย (ช่วย guide)
  - traveler ที่มีที่นั่งแล้ว: แสดงหลัง + แสดง seat code เดิม
  - tap traveler → ปิด sheet ทันที + seat เปลี่ยนสีทันที (optimistic UI)
  - ถ้ากดเลือก traveler ที่มีที่นั่งแล้ว → ย้ายที่นั่งนั้น (ไม่ต้องถาม confirm)
```

#### Gamification & Progress

```
PROMPT: สร้าง sense of completion ระหว่างเลือกที่นั่ง
        เพื่อให้ user อยากเลือกให้ครบทุกคน

Progress Bar (ใต้ seat map):
  "เลือกแล้ว 1/3 คน"
  [███░░░░░░░] 33%

เมื่อเลือกครบทุกคน:
  Progress bar เปลี่ยนเป็น: [██████████] 100% สีเขียว ✓
  ปุ่ม "ยืนยันที่นั่ง" → enable + เปลี่ยนจากเทาเป็นสีส้ม (CTA)
  เล่น micro-animation: เช็คมาร์คเล็กๆ บน traveler chips

Traveler Chip Status:
  [🟦 สมชาย — 2-B ✅]   [🟩 สมหญิง ...]   [🟧 สมศักดิ์ ...]
  ← chip เปลี่ยนสีเมื่อได้ที่นั่ง + แสดง seat code

ปุ่ม "ข้ามก่อน" (Autonomy):
  - แสดงเป็น ghost button เล็กๆ ใต้ CTA
  - ข้อความ: "เลือกทีหลังได้ — ระบบจะจัดให้ถ้าไม่เลือก"
  - ลด anxiety ทำให้ user กล้าเลือกโดยไม่กลัวกดผิด
```

#### Multi-Van UX

```
PROMPT: ถ้าทริปมีรถตู้หลายคัน → ช่วย user เลือกรถได้ง่าย
        พร้อม hint ว่ารถไหนที่นั่งดีกว่า

Tab Design:
  [🚐 รถคันที่ 1 — VIP] [🚐 รถคันที่ 2 — Standard]
   เหลือ 5/10                เหลือ 8/10

  ถ้า available ≤ 3 → แสดง badge "เกือบเต็ม!" สีส้ม
  แนะนำ: แสดง tooltip "รถ VIP มีที่นั่งน้อยกว่า — เลือกเร็วๆ"

Cross-van Warning:
  ถ้าผู้โดยสารกระจายต่างรถ → banner:
  "⚠️ สมชาย และ สมหญิง จะนั่งต่างรถกัน — แน่ใจหรือไม่?"
  [เปลี่ยนให้นั่งรถเดียวกัน]  [ยืนยัน ต่างรถได้]
```

#### Micro-interactions Checklist

```
✦ กดที่นั่งว่าง:
    → ripple effect เล็กน้อย + bottom sheet เลื่อนขึ้น (300ms)

✦ เลือก traveler ใน popup:
    → popup ปิด (200ms) + seat เปลี่ยนสีทันที (optimistic UI)
    → traveler chip update ทันที

✦ กดที่นั่งของตัวเอง (เพื่อเปลี่ยน):
    → shake animation เล็กน้อย + popup แสดง "ต้องการเปลี่ยน?"

✦ เลือกครบทุกคน:
    → progress bar animate เป็น 100%
    → ปุ่ม "ยืนยัน" pulse 1 ครั้ง (เรียกความสนใจ)

✦ กด "ยืนยันที่นั่ง":
    → loading spinner (กำลัง save)
    → success: เล่น check animation + toast "บันทึกที่นั่งแล้ว ✓"
    → redirect กลับ booking detail หลัง 1.5 วินาที

✦ Error (seat ถูกแย่งก่อน save):
    → seat เปลี่ยนเป็น "จองแล้ว" ทันที + toast error
    → "ที่นั่ง 3-B ถูกจองไปแล้ว — กรุณาเลือกที่นั่งอื่น"
    → ไม่ redirect ออก ให้ user เลือกใหม่ได้เลย
```

---

### 21.6 UX Prompt — หน้าแรก (Hero + Social Proof)

> **เป้าหมาย:** สร้าง Desire ท่องเที่ยวทันทีที่เปิดหน้าแรก
> **Psychology:** First Impression + Aspirational + Trust

#### Design Prompt

```
PROMPT: Hero Section ต้องตอบคำถาม 3 ข้อใน 3 วินาที:
        1. "นี่คือเว็บอะไร?" → "จองทัวร์คุณภาพ"
        2. "เหมาะกับฉันไหม?" → ภาพ + หมวดหมู่ทัวร์
        3. "ฉันจะเริ่มต้นอย่างไร?" → Search bar ชัดเจน

Hero Image/Video:
  - ใช้ภาพ/วิดีโอคุณภาพสูง ของทัวร์จริงที่บริษัทเคยพาไป
  - ไม่ใช้ stock photo (ทำลาย trust)
  - Parallax scroll เล็กน้อย (depth = premium feel)
  - Overlay gradient: transparent → #0F172A (bottom 30%)

Headline Copy:
  "ค้นพบการเดินทางที่ใช่ สำหรับคุณ"
  → "ที่ใช่สำหรับคุณ" = Personalization + Aspiration
  → ไม่ใช้ "ราคาถูก" / "ดีที่สุด" (ฟังดู generic)

Social Proof Banner (ใต้ Hero):
  [🏆 จัดทัวร์กว่า 1,200 ครั้ง] [⭐ 4.9/5 จาก 890 รีวิว] [👥 ลูกค้า 5,000+ คน]
  → ตัวเลขจริงจาก DB (booking_count, avg_rating, unique_travelers)
  → ไม่ใช้ตัวเลขปลอม
```

#### Tour Card (Listing)

```
PROMPT: Tour Card ต้องสื่อ "value" ให้ชัดเจน
        ก่อน user กดอ่านรายละเอียด

Hierarchy ข้อมูลใน Card:
  1. ภาพ (emotion) — สูง 200px, object-fit: cover
  2. Badge ซ้อนบนภาพ: [Early Bird -15%] [เหลือ 3 ที่!]
  3. ชื่อทัวร์ + Location icon
  4. Rating stars + จำนวนรีวิว (social proof)
  5. วันเดินทาง + กี่วัน
  6. ราคาตัดขีด + ราคาจริง (anchoring)
  7. CTA Button "จองเลย" (สีส้ม)

Scarcity Badge (แสดงเฉพาะเมื่อ available_seats ≤ 5):
  background: red-500, text: white
  "เหลือ [N] ที่นั่ง!" — ไม่แสดงถ้า > 5 (ไม่ต้องการ false scarcity)

Early Bird Badge:
  background: amber-400, text: slate-900
  "-[N]% Early Bird" — แสดงจาก packages.early_bird_discount
  แสดงเฉพาะก่อน packages.early_bird_deadline
```

---

### 21.7 Accessibility Checklist

```
Contrast:
  ✓ Body text (#0F172A บน #FFFFFF) = 19.1:1 — WCAG AAA
  ✓ Muted text (#64748B บน #FFFFFF) = 5.1:1 — WCAG AA
  ✓ White text บน Primary (#0284C7) = 4.7:1 — WCAG AA
  ✗ ห้ามใช้ white text บน amber-400 (contrast ไม่ผ่าน)

Touch Targets:
  ✓ ทุก interactive element ≥ 44×44px (Apple HIG / WCAG 2.5.5)
  ✓ Seat buttons บน mobile: 44×44px minimum
  ✓ Form inputs: height ≥ 48px

Keyboard Navigation:
  ✓ Seat map: Tab เลื่อน seat / Enter เลือก / Arrow keys ขยับ
  ✓ ทุก modal มี focus trap
  ✓ Escape ปิด modal/popup ได้เสมอ

Screen Reader:
  ✓ ทุก icon-only button มี aria-label
  ✓ Seat state: aria-label="ที่นั่ง 2-B จองโดยสมชาย"
  ✓ Status badge: role="status" aria-live="polite"
  ✓ Loading: aria-busy="true" + aria-label="กำลังโหลด..."

Motion:
  ✓ เคารพ prefers-reduced-motion
  ✓ ถ้า user ตั้ง reduced motion → ปิด confetti, parallax, slide animation
  ✓ Fade เท่านั้นที่ยังคงไว้ (ไม่ disorienting)

Font Size:
  ✓ Input font-size ≥ 16px (ป้องกัน iOS Safari zoom)
  ✓ ไม่ใช้ font-size < 12px ใน production content
```

---

### 21.8 Performance & Loading UX

```
Loading States (ทุก page ต้องมี):

Skeleton Loading:
  - Tour cards: shimmer skeleton ขนาดเดียวกับ card จริง
  - Booking list: skeleton 3 rows
  - Seat map: grid skeleton ขนาดเท่า layout จริง
  - ห้ามใช้ spinner เพียงอย่างเดียว (ไม่รู้ว่าจะรอนานแค่ไหน)

Error States:
  - ทุก error ต้องมี: ข้อความชัดเจน + action ที่ทำได้ + ไม่ blame user
  - "ไม่สามารถโหลดข้อมูลได้" → [ลองอีกครั้ง]
  - Seat ถูกแย่ง → "เลือกที่นั่งอื่น" (ไม่ใช่ "Error 409")

Empty States:
  - ไม่มีการจอง: ภาพ illustration + "ยังไม่มีการจอง" + [ค้นหาทัวร์]
  - ไม่มีคูปอง: "ยังไม่มีคูปอง — ติดตามโปรโมชั่นได้ที่หน้าแรก"
  - ทุก empty state ต้องมี CTA ที่ meaningful

Optimistic UI:
  - Seat selection: เปลี่ยนสีทันที ก่อน API respond
  - ถ้า API error: revert สีกลับ + แสดง toast error
  - เพิ่ม perceived performance ≈ 300ms

Image Loading:
  - ใช้ blur placeholder (base64 LQIP) ก่อนรูปจริงโหลด
  - Tour cover: lazy load นอก viewport
  - Avatar: eager load (มองเห็นทันที)
```

---

> **อ้างอิง DB:** migrations 000–022
> **อัปเดต:** 2026-03-03
> **ดู:** `admin.md`, `cms.md`, `customer-app.md`, `backend.md`
