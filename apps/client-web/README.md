# TrekThai — Customer Web (`apps/client-web`)

เว็บไซต์ฝั่งลูกค้าสำหรับจองทัวร์เดินป่า สร้างด้วย **Nuxt 3 (SSR)** + **TailwindCSS** + **Supabase**

---

## Tech Stack

| Layer       | Technology                              |
|-------------|----------------------------------------|
| Framework   | Nuxt 3 (Vue 3 · Composition API · SSR) |
| Styling     | TailwindCSS v3 + @tailwindcss/forms    |
| State       | Pinia + `@pinia/nuxt`                  |
| i18n        | `@nuxtjs/i18n` — ไทย (default) / EN   |
| Database    | Supabase (`@supabase/supabase-js`)     |
| Icons       | Material Symbols Outlined (Google CDN) |
| Fonts       | Anuphan · Plus Jakarta Sans (Google Fonts) |

---

## Project Structure

```
apps/client-web/
├── assets/
│   └── css/
│       └── main.css              # @tailwind directives + hero-gradient
│
├── components/
│   ├── App/
│   │   ├── Navbar.vue            # Sticky navbar (language switcher, mobile menu)
│   │   └── Footer.vue            # Footer (links, trust badges)
│   │
│   ├── Home/                     # Components เฉพาะหน้าแรก (/)
│   │   ├── HeroSection.vue       # S1 — Hero banner + Search bar (destination/season/difficulty)
│   │   ├── TrustBar.vue          # S2 — Trust stats (25k+ คน, 100% ใบอนุญาต ...)
│   │   ├── PopularTours.vue      # S3 — ทัวร์ยอดนิยม (3 cards)
│   │   ├── TourCard.vue          # Card component ใช้ใน PopularTours
│   │   ├── UrgencySection.vue    # S4 — ที่นั่งใกล้เต็ม (urgency cards)
│   │   ├── EarlyBird.vue         # S5 — Early Bird deals banner
│   │   ├── CategoryGrid.vue      # S6 — หมวดหมู่ทัวร์ (4 categories)
│   │   ├── WhyUs.vue             # S7 — ทำไมต้องเลือกเรา
│   │   ├── ReviewsSection.vue    # S8 — รีวิวจากลูกค้า (3 cards)
│   │   ├── ReviewCard.vue        # Review card component
│   │   ├── UpcomingTours.vue     # S9 — ทริปที่กำลังจะเปิด (subscribe form)
│   │   └── CtaBanner.vue         # S10 — CTA banner ปิดท้าย
│   │
│   ├── Tours/                    # Components เฉพาะหน้า /tours (listing)
│   │   ├── TourCard.vue          # Card รายการทัวร์ — รองรับ mode="grid" | "list"
│   │   │                         #   mobile: แสดงแบบ grid (stacked) เสมอ
│   │   │                         #   sm+: ตาม mode prop
│   │   ├── FilterSidebar.vue     # Sidebar กรอง (location checkboxes, price range, duration)
│   │   ├── ActiveChips.vue       # Chips filter ที่ active อยู่ + ปุ่ม X ลบทีละอัน
│   │   ├── SortToolbar.vue       # จำนวนผล + Grid/List toggle (sm+ เท่านั้น) + Sort select
│   │   └── Pagination.vue        # Pagination พร้อม ellipsis
│   │
│   └── Tours/Detail/             # Components เฉพาะหน้า /tours/:id (detail)
│       ├── HeroImage.vue         # Hero banner ขนาดใหญ่ + badges + favorite/share + view photos
│       ├── QuickInfoBar.vue      # แถบ stats แนวนอน (location, duration, category, age, reviews, bookings)
│       ├── TrustStrip.vue        # 3 trust badges (จองง่าย, ปลอดภัย, ยกเลิกฟรี)
│       ├── DatePills.vue         # Pill buttons เลือกรอบการเดินทาง (พร้อม dot status)
│       ├── PackageTable.vue      # ตารางเปรียบเทียบแพ็กเกจ (Standard vs Premium)
│       ├── TentativeForm.vue     # ฟอร์มแจ้งความสนใจรอบใหม่ + progress bar
│       ├── BookingSidebar.vue    # Sticky sidebar: เลือกแพ็กเกจ, จำนวนคน, CTA + app promo
│       ├── FaqSection.vue        # FAQ accordion + นโยบายการยกเลิก
│       └── RelatedTours.vue      # Grid 2 คอลัมน์ ทัวร์ที่คล้ายกัน
│
├── i18n/
│   └── locales/
│       ├── th.json               # ภาษาไทย (default)
│       └── en.json               # English
│
├── layouts/
│   └── default.vue               # Layout หลัก: Navbar + <slot> + Footer
│
├── pages/
│   ├── index.vue                 # หน้าแรก — เรียงสอง component จาก Home/
│   └── tours/
│       ├── index.vue             # /tours — Tour Listing
│       │                         #   state: search, selectedLocations, selectedDuration
│       │                         #          priceMax, sort, viewMode, page
│       │                         #   TODO: connect Supabase (v_tour_cards view)
│       └── [id].vue              # /tours/:id — Tour Detail
│                                 #   state: activeTab, selectedDate
│                                 #   TODO: connect Supabase (tours + packages + reviews)
│
├── nuxt.config.ts                # Nuxt config (modules, i18n, css, runtimeConfig)
├── tailwind.config.ts            # Colors: primary, forest, leaf, earth, mist
└── package.json
```

---

## i18n Namespaces

| Namespace     | ใช้ที่                          |
|---------------|--------------------------------|
| `nav`         | Navbar (ทุกหน้า)                |
| `hero`        | HeroSection (หน้าแรก)          |
| `trust`       | TrustBar                       |
| `popular`     | PopularTours + TourCard        |
| `urgency`     | UrgencySection                 |
| `early_bird`  | EarlyBird                      |
| `categories`  | CategoryGrid                   |
| `why_us`      | WhyUs                          |
| `reviews`     | ReviewsSection + ReviewCard    |
| `upcoming`    | UpcomingTours                  |
| `cta`         | CtaBanner                      |
| `footer`      | Footer                         |
| `seo`         | Home page SEO meta             |
| `tours_page`  | /tours — ทุก component ใน Tours/ |
| `tour_detail` | /tours/:id — ทุก component ใน Tours/Detail/ |

---

## Pages Status

| Route         | Component                       | สถานะ              |
|---------------|---------------------------------|--------------------|
| `/`           | `pages/index.vue`               | ✅ Done (static)   |
| `/tours`      | `pages/tours/index.vue`         | ✅ Done (mock data)|
| `/tours/:id`  | `pages/tours/[id].vue`          | ✅ Done (mock data)|
| `/booking/:packageId` | `pages/booking/[packageId].vue` | ❌ ยังไม่สร้าง |
| `/payment/:bookingId` | `pages/payment/[bookingId].vue` | ❌ ยังไม่สร้าง |
| `/account/**` | `pages/account/`                | ❌ ยังไม่สร้าง     |

---

## Color Palette (TailwindCSS)

| Token              | Hex       | ใช้สำหรับ                     |
|--------------------|-----------|-------------------------------|
| `primary`          | `#2D5A27` | CTA buttons, active states    |
| `forest`           | `#1B3329` | Headings, dark sections       |
| `leaf`             | `#4F772D` | Accents, hover, badges        |
| `earth`            | `#936639` | Warm accents, earth tones     |
| `mist`             | `#F2F4F3` | Section backgrounds           |
| `background-light` | `#FAFAF9` | Page background               |

---

## Environment Variables

```env
SUPABASE_URL=https://xxx.supabase.co
SUPABASE_ANON_KEY=eyJxxx...
```

ตั้งใน `.env` (root ของ `apps/client-web/`) — อ่านผ่าน `nuxt.config.ts` → `runtimeConfig.public`

---

## Dev Setup

```bash
cd apps/client-web

# ติดตั้ง dependencies
npm install

# ลบ .nuxt cache (ถ้ามีปัญหา)
rm -rf .nuxt .output

# Generate virtual modules
npx nuxt prepare

# Start dev server
npm run dev
# → http://localhost:3000 (หรือ 3001 ถ้า port 3000 ถูกใช้)
```

---

## Known Issues / Notes

- **`tm()` + `rt()`** — `@nuxtjs/i18n` v9+ คืน AST object จาก `tm()` ต้อง `rt()` ก่อน render เสมอ
- **Mock data** — `/tours` ใช้ข้อมูลจำลอง 9 รายการ, `/tours/:id` ใช้ข้อมูลจำลอง 1 รายการ ยังไม่ได้ต่อ Supabase
- **Mobile list mode** — ซ่อน Grid/List toggle บน mobile (`hidden sm:flex`) เพราะ mobile บังคับ grid เสมอ
- **Tour detail tabs** — Tab "ข้อมูลทัวร์" และ "รีวิว" ยังเป็น placeholder รอต่อ Supabase

---

## Reference Docs

| ไฟล์                     | เนื้อหา                                     |
|--------------------------|---------------------------------------------|
| `../../customer-web.md`  | Blueprint เต็ม (Supabase schema, page specs, booking flow) |
| `../../project_info.md`  | System overview ทั้ง project               |
