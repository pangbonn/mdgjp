# Marda Tour — Flutter Mobile App Blueprint

> วิเคราะห์จาก client-web (Nuxt 3) + DB schema ปัจจุบัน
> อัปเดต: 2026-03-10

---

## 1. Tech Stack

| Layer | Package / เหตุผล |
|-------|-----------------|
| Framework | Flutter 3.x (Dart) |
| State Management | **Riverpod 2.x** (AsyncNotifier + StateNotifier) |
| Backend | **Supabase** (Auth · DB · Storage · Realtime) |
| Supabase Client | `supabase_flutter ^2` |
| Navigation | `go_router ^14` |
| Secure Storage | `flutter_secure_storage` (token) |
| Image | `cached_network_image` |
| Image Picker | `image_picker` (slip / review photo) |
| i18n | `flutter_localizations` + `intl` (TH · EN) |
| Push Notification | `firebase_messaging` (FCM) |
| Deep Link | `app_links` |
| Share | `share_plus` |
| Maps | `url_launcher` → Google Maps |
| UI Kit | **Material 3** + custom AppTheme (forest / primary / leaf) |
| Code Gen | `freezed` + `json_serializable` (models) |
| DI | `riverpod_annotation` + `build_runner` |

---

## 2. สถาปัตยกรรม

```
lib/
├── main.dart
├── app.dart                      ← GoRouter + Theme + ProviderScope
├── core/
│   ├── supabase/
│   │   └── supabase_client.dart  ← singleton + provider
│   ├── theme/
│   │   ├── app_colors.dart
│   │   ├── app_text_styles.dart
│   │   └── app_theme.dart
│   ├── l10n/
│   │   ├── app_th.arb
│   │   └── app_en.arb
│   └── utils/
│       ├── currency.dart         ← formatThb(num)
│       ├── thai_date.dart        ← formatThaiDate(DateTime)
│       └── validators.dart
├── features/
│   ├── auth/
│   │   ├── providers/auth_provider.dart
│   │   └── screens/login_screen.dart
│   ├── home/
│   │   ├── providers/home_provider.dart
│   │   └── screens/home_screen.dart
│   ├── tours/
│   │   ├── providers/tours_provider.dart
│   │   ├── screens/
│   │   │   ├── tour_list_screen.dart
│   │   │   └── tour_detail_screen.dart
│   │   └── widgets/
│   │       ├── tour_card.dart
│   │       ├── tour_filter_sheet.dart
│   │       └── tour_review_list.dart   ← ใหม่
│   ├── booking/
│   │   ├── providers/booking_provider.dart
│   │   └── screens/
│   │       ├── step1_seat_screen.dart
│   │       ├── step2_travelers_screen.dart
│   │       ├── step3_equipment_screen.dart
│   │       ├── step4_refund_screen.dart
│   │       ├── step5_summary_screen.dart
│   │       └── step6_payment_screen.dart
│   ├── bookings/                        ← ประวัติ (my bookings)
│   │   ├── providers/bookings_provider.dart
│   │   └── screens/
│   │       ├── bookings_list_screen.dart
│   │       └── booking_detail_screen.dart
│   ├── reviews/                         ← ใหม่
│   │   ├── providers/review_provider.dart
│   │   └── screens/
│   │       ├── write_review_screen.dart ← จากประวัติการจอง (completed)
│   │       └── review_token_screen.dart ← จาก email link /review/[token]
│   ├── account/
│   │   ├── providers/profile_provider.dart
│   │   └── screens/profile_screen.dart
│   ├── about/                           ← ใหม่
│   │   └── screens/about_screen.dart
│   └── help/
│       └── screens/help_screen.dart
└── shared/
    ├── widgets/
    │   ├── star_rating.dart
    │   ├── status_badge.dart
    │   ├── loading_spinner.dart
    │   ├── avatar_widget.dart
    │   └── bottom_nav.dart
    └── models/                          ← freezed + json_serializable
        ├── tour.dart
        ├── package.dart
        ├── booking.dart
        ├── traveler.dart
        ├── payment.dart
        ├── review.dart                  ← ใหม่
        └── company_settings.dart
```

---

## 3. Data Models (Dart / Freezed)

### Tour

```dart
@freezed
class Tour with _$Tour {
  const factory Tour({
    required String id,
    required String titleTh,
    String? titleEn,
    required String location,
    required String category,
    required int durationDays,
    required int durationNights,
    int? minAge,
    String? coverImageUrl,
    List<String>? galleryUrls,
    // จาก v_tour_cards
    double? avgRating,
    int? reviewCount,
    int? bookingCount,
    int? totalAvailableSeats,
    double? minPrice,
    bool? isFeatured,
    String? descriptionTh,
    String? highlights,
  }) = _Tour;

  factory Tour.fromJson(Map<String, dynamic> json) => _$TourFromJson(json);
}
```

### Package

```dart
@freezed
class Package with _$Package {
  const factory Package({
    required String id,
    required String tourId,
    required String name,
    required String departureDate,
    required String returnDate,
    required double priceAdult,
    double? priceChild,
    required int availableSeats,
    required int totalSeats,
    List<String>? inclusions,
    List<String>? exclusions,
    required String status,         // open | full | cancelled | tentative
  }) = _Package;

  factory Package.fromJson(Map<String, dynamic> json) => _$PackageFromJson(json);
}
```

### Booking

```dart
@freezed
class Booking with _$Booking {
  const factory Booking({
    required String id,
    required String bookingCode,
    required String status,         // pending | confirmed | partially_paid | fully_paid | completed | cancelled
    required double totalPrice,
    String? packageId,
    PackageSummary? package,        // join ชื่อทัวร์ + วันที่
    List<Payment>? payments,
    List<Traveler>? travelers,
    bool? isWalkIn,
  }) = _Booking;

  factory Booking.fromJson(Map<String, dynamic> json) => _$BookingFromJson(json);
}
```

### Review

```dart
@freezed
class Review with _$Review {
  const factory Review({
    required String id,
    String? bookingId,
    String? tourId,
    required String name,
    String? avatarUrl,
    String? tripName,
    required String body,
    int? rating,                    // 1-5
    List<String>? photoUrls,
    required String status,         // pending | approved | rejected
    required String source,         // cms | customer
    required bool isActive,
    String? reviewToken,
    int? sortOrder,
  }) = _Review;

  factory Review.fromJson(Map<String, dynamic> json) => _$ReviewFromJson(json);
}
```

---

## 4. Riverpod Providers

```dart
// auth
final authStateProvider  = StreamProvider<User?>(...)
final currentUserProvider = Provider<User?>(...) // from authState

// home
final heroSlidesProvider   = FutureProvider<List<HeroSlide>>(...)
final popularToursProvider = FutureProvider<List<Tour>>(...)
final homeReviewsProvider  = FutureProvider<List<Review>>(...)   // is_active=true, sort_order

// tours
final tourListProvider    = StateNotifierProvider<TourListNotifier, AsyncValue<List<Tour>>>(...)
final tourDetailProvider  = FutureProvider.family<Tour, String>((ref, id) => ...)
final tourReviewsProvider = FutureProvider.family<List<Review>, String>((ref, tourId) =>
  supabase.from('reviews').select(...).eq('tour_id', tourId).eq('is_active', true))

// booking flow (StateNotifier ถือ BookingDraft)
final bookingDraftProvider = StateNotifierProvider<BookingDraftNotifier, BookingDraft>(...)

// my bookings
final myBookingsProvider   = StreamProvider<List<Booking>>(...)   // realtime
final bookingDetailProvider = FutureProvider.family<Booking, String>(...)

// review
final myBookingReviewProvider = FutureProvider.family<Review?, String>(...)  // by bookingId
final writeReviewProvider     = StateNotifierProvider<WriteReviewNotifier, WriteReviewState>(...)

// profile
final profileProvider = StateNotifierProvider<ProfileNotifier, AsyncValue<Profile>>(...)

// company settings
final companySettingsProvider = FutureProvider<CompanySettings>(...)
```

---

## 5. หน้าจอทั้งหมด (Screens)

### 5.1 Bottom Navigation Bar

```
🏠 หน้าหลัก  |  🗺️ ทัวร์  |  📋 การจอง  |  👤 โปรไฟล์
```

> 4 แท็บ (ตัด Help ออกจาก BottomNav → ย้ายไปเมนู Profile)

---

### 5.2 หน้าหลัก (Home Screen)

**Route:** `/`

```
AppBar: 🌿 Marda Tour                    [TH|EN]
────────────────────────────────────────────────
Hero Banner (PageView swiper auto-play)
  ภาพ + ข้อความ + [จองทัวร์ตอนนี้]
────────────────────────────────────────────────
Trust Bar (Row): 🛡️ปลอดภัย · ✅จอง2,400+ · 💰คืนเงิน
────────────────────────────────────────────────
"ทัวร์ยอดนิยม"  [ดูทั้งหมด →]
  [TourCard] [TourCard] [TourCard]  ← horizontal scroll
────────────────────────────────────────────────
"หมวดหมู่" (GridView 2×3)
  [🥾เดินป่า] [🤿ดำน้ำ] [⛺แคมปิ้ง]
  [🏔️ผจญภัย] [🌊ทะเล]  [🌿ธรรมชาติ]
────────────────────────────────────────────────
Early Bird Banner 🔥 + countdown
────────────────────────────────────────────────
"ทริปเปิดใหม่"
  [TourCard] [TourCard]  ← horizontal
────────────────────────────────────────────────
"รีวิวจากลูกค้า"
  [ReviewCard] [ReviewCard]  ← horizontal
────────────────────────────────────────────────
"ทำไมต้อง Marda?" (WhyUs section)
────────────────────────────────────────────────
Footer: ติดต่อ · ช่วยเหลือ · เกี่ยวกับเรา
```

**Actions:**
- กด TourCard → `router.push('/tours/:id')`
- กด Category → `router.push('/tours?category=เดินป่า')`
- กด ReviewCard → ขยาย dialog (แสดงรูปและรีวิวเต็ม)

---

### 5.3 รายการทัวร์ (Tour List Screen)

**Route:** `/tours`

```
AppBar: "ทัวร์ทั้งหมด"                  [⚙️]
SearchBar: 🔍 ค้นหาชื่อทัวร์ / สถานที่...
Location chips (scroll):  ทั้งหมด · เชียงใหม่ · ภาคเหนือ · ...
─── พบ N ทัวร์  [เรียงตาม ▼] ──────────────
TourCard (vertical list, lazy load)
  [รูป]  🔥ยอดนิยม / ⚡ที่นั่งใกล้เต็ม
  ชื่อทัวร์
  ⭐ 4.9 (124 รีวิว)
  📍 เชียงใหม่ · 3 วัน 2 คืน
  เริ่มต้น ฿2,900
```

**Filter Bottom Sheet (กด ⚙️):**
```
ตัวกรอง                              [รีเซ็ต]
──────────────────────────────────────────
ช่วงราคา: ฿0 ──────●────── ฿20,000
ระยะเวลา: [1-2วัน] [3-4วัน] [5+วัน]
หมวดหมู่: [✓เดินป่า] [ดำน้ำ] [แคมปิ้ง]
ระดับความยาก: [ง่าย] [ปานกลาง] [ยาก]
──────────────────────────────────────────
             [แสดงผล N ทัวร์]
```

---

### 5.4 รายละเอียดทัวร์ (Tour Detail Screen)

**Route:** `/tours/:id`

```
AppBar (transparent overlay):  ←    ❤️  📤
────────────────────────────────────────────────
Photo Gallery (PageView) + counter "3/12"
  badges: [ยอดนิยม🔥] [⭐4.9 (124)] [เต็ม 3!]
────────────────────────────────────────────────
ชื่อทัวร์ · N วัน N คืน
📍 สถานที่
────────────────────────────────────────────────
Quick Info Bar (Row):
  📅 N วัน | 📍 ที่ตั้ง | 👶 อายุ N+ | 👥 จอง N ครั้ง
────────────────────────────────────────────────
TabBar: [ข้อมูล] [แพ็กเกจ & ราคา] [รีวิว (N)]
────────────────────────────────────────────────
Tab: ข้อมูล
  คำอธิบายทัวร์...
  จุดเด่น ✨ (highlight box)

Tab: แพ็กเกจ & ราคา
  Date chips (scroll): [12-14 ม.ค.✓] [19-21 ม.ค.]
  Package rows:
    ○ Standard  ฿2,900/คน
    ● Premium   ฿3,900/คน  ⭐แนะนำ
    [ที่ว่าง: 5]

Tab: รีวิว (N)
  ReviewCard × N (fetch from reviews ที่ tour_id = id, is_active = true)
  ── ว่างเปล่า: "ยังไม่มีรีวิวสำหรับทัวร์นี้" ──
────────────────────────────────────────────────
ทัวร์ที่คุณอาจชอบ (horizontal scroll)
════════════════════════════════════════════════
Sticky Bottom CTA:
  เริ่มต้น ฿2,900     [จองเลย →]
```

**Provider:** `tourDetailProvider(id)` + `tourReviewsProvider(id)` (lazy load เมื่อกดแท็บรีวิว)

---

### 5.5 Booking Flow (Step 1–6)

**Route:** `/booking/:packageId` (เก็บ state ใน `bookingDraftProvider`)

#### Progress Bar (sticky)
```
[1]──[2]──[3]──[4]──[5]──[6]
จอง  คน  อุปกรณ์ คืนเงิน สรุป ชำระ
```

#### Step 1 — เลือกแพ็กเกจ
- Date chips (scroll)
- Package selector (radio)
- จำนวนผู้โดยสาร (ผู้ใหญ่ / เด็ก / ทารก)
- จุดรับ (radio, จาก `package_pickup_points`)
- Price summary (bottom sheet pinned)

#### Step 2 — ข้อมูลผู้โดยสาร
- ปุ่ม "ใช้ข้อมูล Google" (ถ้า login)
- คำนำหน้า, ชื่อ-นามสกุล TH / EN, ชื่อเล่น
- เพศ, วันเกิด
- เอกสาร (บัตรปชช. / Passport)
- อาหารพิเศษ (chip selector)
- ผู้ติดต่อฉุกเฉิน (ไม่บังคับ)
- loop ตามจำนวน traveler

#### Step 3 — เช่าอุปกรณ์
- รายการจาก `equipment_rentals` ที่ is_available = true
- Counter [−][N][+] ต่อรายการ
- ค่าเช่ารวม (computed)

#### Step 4 — บัญชีคืนเงิน (ไม่บังคับ)
- Radio: ธนาคาร / พร้อมเพย์
- ข้ามได้

#### Step 5 — สรุปและยืนยัน
- ตรวจสอบข้อมูลทั้งหมด
- กรอกโค้ดส่วนลด (`coupons` validate)
- Breakdown ราคา (ค่าทัวร์ + จุดรับ + อุปกรณ์ − ส่วนลด)
- Checkbox ยืนยัน
- ถ้ายังไม่ login → แสดงปุ่ม Google Sign-In ก่อน

#### Step 6 — ชำระเงิน
- แสดง booking_code
- เลือก: เต็มจำนวน / มัดจำ 30%
- วิธี: QR PromptPay / โอนธนาคาร
- QR code + countdown timer (23:59:00)
- อัปโหลดสลิป (`image_picker` → Supabase Storage `payment_slips/`)
- [ยืนยันการชำระเงิน]

---

### 5.6 ประวัติการจอง (Bookings List Screen)

**Route:** `/bookings` (tab 3)

```
AppBar: "การจองของฉัน"
Filter tabs: [ทั้งหมด] [รอ] [ยืนยันแล้ว] [เสร็จสิ้น] [ยกเลิก]
─────────────────────────────────────────────
BookingCard:
  BK-XXXXXXXX-XXX
  ดอยอินทนนท์ · 12-14 ม.ค. 68 · 2 คน
  ฿7,825  🟡 รอชำระเงิน
  [ชำระเงิน]  หรือ  [ดูรายละเอียด]
─────────────────────────────────────────────
(Realtime subscribe — status badge อัปเดตอัตโนมัติ)
```

> ต้อง login — ถ้ายังไม่ login redirect ไป `/login`

---

### 5.7 รายละเอียดการจอง (Booking Detail Screen)

**Route:** `/bookings/:id`

```
AppBar: ← BK-XXXXXXXX-XXX
Status badge: 🟡 รอชำระ / 🟢 ยืนยัน / 🔵 เสร็จสิ้น / 🔴 ยกเลิก
──────────────────────────────────────────────
ชื่อทัวร์  N วัน N คืน
📅 วันเดินทาง
📍 จุดรับ: ชื่อจุดรับ · เวลา
👥 ผู้โดยสาร N คน
──────────────────────────────────────────────
ผู้โดยสาร (expandable list)
  1. นาย สมชาย ใจดี   🍽️ ปกติ
  2. นางสาว สมหญิง ดี  🥗 มังสวิรัติ
──────────────────────────────────────────────
การชำระเงิน
  ยอดรวม     ฿7,825
  ชำระแล้ว   ฿0
  ค้างชำระ   ฿7,825
  [ประวัติสลิป]
──────────────────────────────────────────────
[📞 ติดต่อ Marda]   [🔗 แชร์]

(ถ้า status = 'pending' หรือ 'partially_paid')
[💳 ชำระเงิน]

(ถ้า status = 'completed' และยังไม่ได้รีวิว)
[⭐ เขียนรีวิวทริปนี้]   ← ใหม่

(ถ้า status = 'confirmed' / 'fully_paid')
[❌ ยกเลิกการจอง]
```

---

### 5.8 เขียนรีวิว (Write Review Screen)

**Route:** `/bookings/:id/review`
**เงื่อนไข:** booking.status = `'completed'`

```
AppBar: ← เขียนรีวิว

────── ชื่อทัวร์ (trip_name) ─────────────────
ทริป: ดอยอินทนนท์ 3 วัน 2 คืน
──────────────────────────────────────────────
ให้คะแนน *
  ☆ ☆ ☆ ☆ ☆  (กดเลือก 1-5 ดาว → amber)
──────────────────────────────────────────────
ชื่อของคุณ *
  [สมชาย ใจดี        ]  ← prefill จาก Google
  [รูปโปรไฟล์ Google จะแสดงพร้อมรีวิว]
──────────────────────────────────────────────
รีวิวของคุณ *
  [TextArea — เล่าประสบการณ์...      ]
──────────────────────────────────────────────
เพิ่มรูปถ่าย (ไม่บังคับ)
  [+] [รูป1] [รูป2]  ← image_picker, max 3
──────────────────────────────────────────────
            [ส่งรีวิว]
──────────────────────────────────────────────
(หลัง submit → ✅ "ขอบคุณสำหรับรีวิว!")
(แจ้ง: รีวิวจะแสดงหลังได้รับการอนุมัติ)
```

**Provider:** `writeReviewProvider` — UPDATE `reviews` ที่ `booking_id` = bookingId และ `status='pending'`

---

### 5.9 โปรไฟล์ (Profile Screen)

**Route:** `/profile` (tab 4)

```
AppBar: "โปรไฟล์ของฉัน"
──────────────────────────────────────────────
[รูป Google]  ชื่อ-นามสกุล
              อีเมล
              ความสมบูรณ์: 75% [████████░░░]
──────────────────────────────────────────────
ข้อมูลส่วนตัว (form)
  ชื่อ-นามสกุล (TH) / (EN)
  เบอร์โทรศัพท์
  วันเกิด [DatePicker]
  สัญชาติ
  เลขบัตร / Passport
──────────────────────────────────────────────
            [💾 บันทึก]
──────────────────────────────────────────────
การจองล่าสุด (mini cards, 3 รายการ)
  [ดูทั้งหมด →] → /bookings
──────────────────────────────────────────────
──── เมนูอื่น ────
  ❓ ศูนย์ช่วยเหลือ  →  /help
  ℹ️ เกี่ยวกับเรา     →  /about
  🌐 เปลี่ยนภาษา     → locale switcher
──────────────────────────────────────────────
  [🚪 ออกจากระบบ]
```

---

### 5.10 ศูนย์ช่วยเหลือ (Help Screen)

**Route:** `/help`

```
AppBar: ← ศูนย์ช่วยเหลือ
──────────────────────────────────────────────
🥾 เตรียมตัวเดินป่า
📦 checklist อุปกรณ์
💰 นโยบายคืนเงิน
🛡️ ประกันการเดินทาง
📞 ติดต่อเรา (อีเมล / LINE / โทร)
──────────────────────────────────────────────
คำถามที่พบบ่อย (FAQ Accordion)
  ▶ ต้องเตรียมตัวอย่างไร?
  ▶ มีห้องน้ำระหว่างทางไหม?
  ▶ ยกเลิกได้ไหม?
```

---

### 5.11 เกี่ยวกับเรา (About Screen)

**Route:** `/about`

```
AppBar: ← เกี่ยวกับเรา
──────────────────────────────────────────────
[โลโก้ Marda]
ชื่อบริษัท (จาก company_settings)
──────────────────────────────────────────────
เรื่องราวของเรา  (คำอธิบาย)
──────────────────────────────────────────────
ทีมงาน / Partners
  [โลโก้ partner] × N  ← จาก partners table
──────────────────────────────────────────────
ช่องทางการติดต่อ
  📧 อีเมล
  📞 โทรศัพท์
  📱 LINE Official
  🌐 เว็บไซต์
──────────────────────────────────────────────
Social Media links (จาก social_media_settings)
```

**Provider:** `companySettingsProvider` + `partnersProvider`

---

### 5.12 Login Screen

**Route:** `/login` (standalone, ไม่มี BottomNav)

```
┌─────────────────────────────┐
│                             │
│     🌿 Marda Tour           │
│                             │
│  ทำไมต้องเข้าสู่ระบบ?       │
│  ✓ autofill ชื่อจาก Google  │
│  ✓ บันทึกประวัติการจอง      │
│  ✓ รับแจ้งเตือนสถานะทันที   │
│                             │
│  [G ยืนยันด้วย Google — ฟรี]│
│                             │
│  🔒 ปลอดภัย · ไม่มีค่าใช้จ่าย│
└─────────────────────────────┘
```

> `google_sign_in` native → Supabase `signInWithIdToken`

---

## 6. Navigation Flow (GoRouter)

```
/
├── /login
├── /auth/callback
├── /tours
│    └── /tours/:id
│         └── /booking/:packageId  (Step 1-6, ShellRoute)
├── /bookings                       (ต้อง login → guard)
│    ├── /bookings/:id
│    └── /bookings/:id/review       (completed only)
├── /profile                        (ต้อง login)
├── /help
│    ├── /help/trekking-preparation
│    ├── /help/equipment-checklist
│    ├── /help/refund-policy
│    └── /help/travel-insurance
├── /about
└── /review/:token                  ← Deep link จาก email
```

**Auth Guard:**
```dart
redirect: (context, state) {
  final isLoggedIn = ref.read(authStateProvider).value != null;
  final protectedPaths = ['/bookings', '/profile'];
  if (!isLoggedIn && protectedPaths.any(state.uri.path.startsWith)) {
    return '/login?next=${state.uri}';
  }
  return null;
}
```

---

## 7. Supabase Integration

| ฟีเจอร์ | API |
|---------|-----|
| Google Login | `supabase.auth.signInWithIdToken(provider: OAuthProvider.google, ...)` |
| Auto Session | `supabase.auth.onAuthStateChange` → update `authStateProvider` |
| ดึงทัวร์ (list) | `from('v_tour_cards').select(...)` |
| ดึงทัวร์ (detail) | `from('tours').select('*,packages(...)').eq('id', id).single()` |
| Pickup Points | `from('package_pickup_points').select('*,pickup_points(*)').eq('package_id', pkgId)` |
| สร้าง Booking | `from('bookings').insert({...}).select('id,booking_code').single()` |
| บันทึก Travelers | `from('travelers').insert([...])` |
| Coupon Validate | `from('coupons').eq('code', code).eq('is_active', true).single()` |
| อัปโหลดสลิป | `storage.from('payment_slips').upload('$bookingId/$timestamp.jpg', file)` |
| บันทึก Payment | `from('payments').insert({booking_id, amount, slip_url, payment_type: 'deposit'/'full'})` |
| ดึง My Bookings | `from('bookings').select('id,booking_code,status,total_price,packages(name,departure_date)').eq('user_id', uid).order('created_at', ascending: false)` |
| Realtime Booking | `supabase.from('bookings').stream(primaryKey: ['id']).eq('user_id', uid)` |
| ดึงรีวิว (tour) | `from('reviews').select(...).eq('tour_id', id).eq('is_active', true)` |
| ดึงรีวิว (home) | `from('reviews').select(...).eq('is_active', true).order('sort_order')` |
| ดึง Review ของฉัน | `from('reviews').select('*').eq('booking_id', bookingId).maybeSingle()` |
| ส่งรีวิว (update) | `from('reviews').update({name, body, rating, avatar_url, trip_name, status:'pending'}).eq('id', reviewId)` |
| ส่งรีวิว (insert) | `from('reviews').insert({booking_id, tour_id, name, body, rating, source:'customer', status:'pending', ...})` |
| Company Settings | `from('company_settings').select('*').single()` |
| Partners | `from('partners').select('*').eq('is_active', true).order('sort_order')` |
| Update Profile | `from('profiles').update({...}).eq('id', uid)` |

---

## 8. Push Notification (FCM)

### 8.1 สถาปัตยกรรม

```
Flutter app login
    │ บันทึก FCM token → profiles.fcm_token
    ▼
DB Trigger (event เกิดขึ้น)
    │ _call_send_push(payload)
    ▼
Edge Function: send-push
    │ อ่าน profiles.fcm_token ของ user_id
    │ เรียก FCM HTTP API (Legacy)
    ▼
Firebase Cloud Messaging → อุปกรณ์ผู้ใช้
```

### 8.2 Events ทั้งหมด

| Template | Trigger | หัวข้อ | ช่องทาง |
|----------|---------|--------|---------|
| `booking_confirmed` | `bookings.status → confirmed` | 🎉 "การจองได้รับการยืนยันแล้ว!" | Email + Push |
| `payment_approved` | `payments.status → approved/auto_approved` | ✅ "ชำระเงินสำเร็จ! ที่นั่งยืนยันแล้ว" | Email + Push |
| `payment_rejected` | `payments.status → rejected/auto_rejected` | ❌ "ไม่สามารถยืนยันการชำระเงินได้" | Email + Push |
| `trip_upcoming` | cron 1 วันก่อน departure_date | 🎒 "พรุ่งนี้ออกเดินทางแล้ว!" | Push |
| `trip_completed` | `bookings.status → completed` | 🌿 "ทริปจบแล้ว ขอบคุณที่มากับเรา!" | Push |
| `review_invitation` | `trip_statuses.status → completed` (trigger) | ⭐ "เขียนรีวิวทริปนี้ได้เลย" | **Email + Push** |
| `review_approved` | `reviews.status → approved` (trigger) | ⭐ "รีวิวของคุณได้รับการเผยแพร่แล้ว!" | **Email + Push** ← ใหม่ |

### 8.3 FCM Token lifecycle (Flutter)

```dart
// lib/features/auth/providers/auth_provider.dart

// 1. หลัง login สำเร็จ → บันทึก FCM token
Future<void> _saveFcmToken(String userId) async {
  final token = await FirebaseMessaging.instance.getToken();
  if (token == null) return;
  await supabase.from('profiles').update({'fcm_token': token}).eq('id', userId);
}

// 2. FCM token หมดอายุ → อัปเดตอัตโนมัติ
FirebaseMessaging.instance.onTokenRefresh.listen((newToken) async {
  final user = supabase.auth.currentUser;
  if (user == null) return;
  await supabase.from('profiles').update({'fcm_token': newToken}).eq('id', user.id);
});

// 3. ออกจากระบบ → ลบ token
Future<void> signOut() async {
  final user = supabase.auth.currentUser;
  if (user != null) {
    await supabase.from('profiles').update({'fcm_token': null}).eq('id', user.id);
  }
  await supabase.auth.signOut();
}
```

### 8.4 Notification Handler (Flutter)

```dart
// lib/app.dart หรือ main.dart

void setupFcmHandlers(BuildContext context) {
  // Foreground message
  FirebaseMessaging.onMessage.listen((RemoteMessage msg) {
    final data = msg.data;
    // แสดง in-app banner (flutter_local_notifications)
    showInAppNotification(context, msg.notification?.title, msg.notification?.body);
  });

  // Background / terminated → กด notification → navigate
  FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage msg) {
    _navigateFromPush(context, msg.data);
  });

  // App terminated แล้ว user กด notification
  FirebaseMessaging.instance.getInitialMessage().then((msg) {
    if (msg != null) _navigateFromPush(context, msg.data);
  });
}

void _navigateFromPush(BuildContext context, Map<String, dynamic> data) {
  final screen = data['screen'] as String?;
  if (screen == null) return;
  // GoRouter navigate
  GoRouter.of(context).go(screen);
}
```

### 8.5 Android Channel Setup

```dart
// ใน main() ก่อน runApp
const AndroidNotificationChannel channel = AndroidNotificationChannel(
  'marda_default',          // id ตรงกับ migration
  'Marda Tour',
  description: 'การแจ้งเตือนจาก Marda Tour',
  importance: Importance.high,
);
```

### 8.6 Env Vars ที่ต้องตั้ง

| Key | ค่า | ที่ตั้ง |
|-----|-----|--------|
| `FCM_SERVER_KEY` | Firebase → Project Settings → Cloud Messaging → Server Key | Supabase Dashboard → Edge Functions → Secrets |

---

## 9. Deep Link

| Link | ปลายทาง |
|------|---------|
| `marda://tours/:id` | Tour Detail Screen |
| `marda://bookings/:id` | Booking Detail Screen |
| `marda://review/:token` | Review Token Screen (จาก email) |
| `https://marda.app/review/:token` | Review Token Screen (web fallback) |

> ใช้ `app_links` package + configure AndroidManifest + Info.plist

---

## 10. UI Design System (สอดคล้องกับ client-web)

### 10.1 Color Palette

```dart
// lib/core/theme/app_colors.dart
// ตรงกับ Tailwind colors ใน client-web (tailwind.config.ts)

class AppColors {
  // ── Brand ──────────────────────────────────────────────────
  static const forest  = Color(0xFF1A3C2E); // text-forest  → text หลัก / AppBar bg
  static const primary = Color(0xFF2D7D46); // bg-primary   → ปุ่มหลัก / active tab
  static const leaf    = Color(0xFF3D9A5C); // text-leaf    → hover / secondary action
  static const mist    = Color(0xFFF0F5F1); // bg-mist      → background ทั่วไป

  // ── Neutral (จาก Tailwind slate) ───────────────────────────
  static const slate50  = Color(0xFFF8FAFC); // bg-white card
  static const slate100 = Color(0xFFF1F5F9); // border / divider
  static const slate200 = Color(0xFFE2E8F0); // border stronger
  static const slate400 = Color(0xFF94A3B8); // placeholder text
  static const slate500 = Color(0xFF64748B); // text รอง
  static const slate600 = Color(0xFF475569); // body text
  static const slate700 = Color(0xFF334155); // text เข้ม

  // ── Accent ─────────────────────────────────────────────────
  static const amber   = Color(0xFFFBBC05); // ดาว rating / early bird 🔥
  static const amber50 = Color(0xFFFFFBEB); // early bird bg

  // ── Semantic ────────────────────────────────────────────────
  static const error   = Color(0xFFDC2626); // red-600
  static const success = Color(0xFF16A34A); // green-600
  static const warning = Color(0xFFD97706); // amber-600
  static const info    = Color(0xFF2563EB); // blue-600

  // ── Booking Status (ตรงกับ web) ────────────────────────────
  static const statusPending   = Color(0xFFF59E0B); // 🟡 amber-400
  static const statusConfirmed = Color(0xFF10B981); // 🟢 emerald-500
  static const statusPaid      = Color(0xFF3B82F6); // 🔵 blue-500
  static const statusCompleted = Color(0xFF6366F1); // 🔵 indigo-500
  static const statusCancelled = Color(0xFFEF4444); // 🔴 red-500
}
```

### 10.2 Typography

```dart
// lib/core/theme/app_text_styles.dart
// Font: System default (iOS: SF Pro, Android: Roboto)
// ตรงกับ web ที่ใช้ system font stack

class AppTextStyles {
  // ── Headings (ตรงกับ font-extrabold / font-bold) ───────────
  static const h1 = TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.forest, height: 1.2);
  static const h2 = TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.forest, height: 1.3);
  static const h3 = TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.forest, height: 1.4);

  // ── Body ────────────────────────────────────────────────────
  static const bodyLg  = TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: AppColors.slate600, height: 1.6);
  static const body    = TextStyle(fontSize: 14, fontWeight: FontWeight.w400, color: AppColors.slate600, height: 1.6);
  static const bodySm  = TextStyle(fontSize: 13, fontWeight: FontWeight.w400, color: AppColors.slate500, height: 1.5);

  // ── Label / Caption ─────────────────────────────────────────
  static const label   = TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.slate500, letterSpacing: 0.5);
  static const caption = TextStyle(fontSize: 11, fontWeight: FontWeight.w400, color: AppColors.slate400, height: 1.4);

  // ── Price ────────────────────────────────────────────────────
  static const price   = TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.primary, height: 1.2);
  static const priceXl = TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.forest,  height: 1.1);
}
```

### 10.3 Spacing & Radius

```dart
// lib/core/theme/app_spacing.dart
// ตรงกับ Tailwind spacing (1 unit = 4px)

class AppSpacing {
  static const xs  = 4.0;   // p-1
  static const sm  = 8.0;   // p-2
  static const md  = 12.0;  // p-3
  static const lg  = 16.0;  // p-4
  static const xl  = 24.0;  // p-6
  static const xl2 = 32.0;  // p-8
  static const xl3 = 48.0;  // p-12
}

class AppRadius {
  static const sm  = 8.0;   // rounded-lg
  static const md  = 12.0;  // rounded-xl
  static const lg  = 16.0;  // rounded-2xl  ← ใช้บ่อยที่สุด (card)
  static const xl  = 24.0;  // rounded-3xl  (review card)
  static const full = 999.0; // rounded-full (avatar, badge)
}
```

### 10.4 MaterialTheme Setup

```dart
// lib/core/theme/app_theme.dart
ThemeData buildAppTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      primary:          AppColors.primary,
      onPrimary:        Colors.white,
      secondary:        AppColors.leaf,
      surface:          Colors.white,
      surfaceContainerHighest: AppColors.mist,
      error:            AppColors.error,
    ),
    scaffoldBackgroundColor: AppColors.mist,
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.forest,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: AppTextStyles.h3.copyWith(color: Colors.white),
    ),
    cardTheme: CardTheme(
      color: Colors.white,
      elevation: 2,
      shadowColor: Colors.black.withOpacity(0.06),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: const BorderSide(color: AppColors.slate100),
      ),
      margin: EdgeInsets.zero,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor:    AppColors.primary,
        foregroundColor:    Colors.white,
        textStyle:          const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        shape:              RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.sm)),
        padding:            const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        elevation:          2,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.forest,
        side:            const BorderSide(color: AppColors.slate200),
        shape:           RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.sm)),
        textStyle:       const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        padding:         const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled:      true,
      fillColor:   AppColors.slate50,
      border:      OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.sm), borderSide: const BorderSide(color: AppColors.slate200)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.sm), borderSide: const BorderSide(color: AppColors.slate200)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.sm), borderSide: const BorderSide(color: AppColors.primary, width: 2)),
      labelStyle:  AppTextStyles.bodySm,
      hintStyle:   AppTextStyles.bodySm.copyWith(color: AppColors.slate400),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    tabBarTheme: TabBarTheme(
      labelColor:         AppColors.primary,
      unselectedLabelColor: AppColors.slate500,
      indicatorColor:     AppColors.primary,
      labelStyle:         const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      unselectedLabelStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.slate100, thickness: 1),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor:      Colors.white,
      selectedItemColor:    AppColors.primary,
      unselectedItemColor:  AppColors.slate400,
      selectedLabelStyle:   const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
      unselectedLabelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w400),
      type: BottomNavigationBarType.fixed,
      elevation: 8,
    ),
    chipTheme: ChipThemeData(
      backgroundColor:  AppColors.slate100,
      selectedColor:    AppColors.primary.withOpacity(0.15),
      labelStyle:       const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.slate600),
      shape:            RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.full)),
      padding:          const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    ),
  );
}
```

### 10.5 Shared Widgets (เทียบกับ client-web)

```
Web component            → Flutter widget
─────────────────────────────────────────────────────
TourCard.vue             → TourCard extends StatelessWidget
  bg-white rounded-2xl   →   Card (radius 16, elevation 2)
  border border-slate-100→   CardTheme borderSide slate100
  shadow-lg              →   elevation + shadowColor
  font-bold text-forest  →   AppTextStyles.h3

ReviewCard.vue           → ReviewCard extends StatelessWidget
  rounded-3xl            →   BorderRadius.circular(24)
  text-amber-400 ★       →   Icon(Icons.star, color: AppColors.amber)
  avatar rounded-full    →   CircleAvatar + CachedNetworkImage

StatusBadge.vue          → StatusBadge extends StatelessWidget
  🟡 รอชำระ amber        →   Container(color: amber50, textColor: amber)
  🟢 ยืนยัน green        →   Container(color: green50, textColor: success)
  🔵 เสร็จสิ้น indigo    →   Container(color: indigo50, textColor: completed)
  🔴 ยกเลิก red          →   Container(color: red50, textColor: error)

Button "จองเลย"          → ElevatedButton (style: primary)
  bg-primary text-white  →   backgroundColor: AppColors.primary

Input field              → TextFormField (InputDecorationTheme)
  border-slate-200       →   borderSide: slate200
  focus:border-primary   →   focusedBorder: primary width:2

Tab navigation           → TabBar (TabBarTheme)
  border-b-2 border-primary →  indicatorColor: primary
  text-primary font-bold →   labelColor: primary, labelStyle bold

Bottom sheet             → showModalBottomSheet(...)
  rounded-t-3xl          →   shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.vertical(top: Radius.circular(24)))
```

### 10.6 Loading States

```dart
// ตรงกับ DaisyUI loading-spinner บน web
// ใช้ CircularProgressIndicator สีตาม primary

Widget loadingSpinner({Color color = AppColors.primary}) =>
  CircularProgressIndicator(color: color, strokeWidth: 2.5);

// Skeleton loading (แทน shimmer สำหรับ card list)
// ใช้ shimmer package หรือ Container with grey animated color
```

---

## 11. ลำดับการพัฒนา

| Phase | หน้าจอ / ฟีเจอร์ | Priority |
|-------|----------------|----------|
| **1** | Project Setup: Flutter + Supabase + GoRouter + Riverpod + Theme | 🔴 |
| **1** | Google Login Screen + auth guard | 🔴 |
| **1** | Home Screen (hero + popular tours + reviews) | 🔴 |
| **1** | Tour List Screen + Filter | 🔴 |
| **2** | Tour Detail Screen (tab: info / packages / reviews) | 🔴 |
| **2** | Booking Step 1 (seat/package/pickup) | 🔴 |
| **2** | Booking Step 2 (travelers form) | 🔴 |
| **3** | Booking Step 3-6 (equipment → payment + slip upload) | 🟡 |
| **3** | Bookings List + Booking Detail | 🟡 |
| **3** | Write Review Screen (จาก booking completed) | 🟡 |
| **4** | Profile Screen (view/edit) | 🟡 |
| **4** | About Screen | 🟡 |
| **4** | Help Screen + subpages | 🟡 |
| **5** | Push Notification (FCM setup + handlers) | 🟢 |
| **5** | Deep Link (`marda://`) + Review Token Screen | 🟢 |
| **5** | Realtime booking status (Supabase stream) | 🟢 |
| **6** | Offline cache (tour list) | 🟢 |
| **6** | Biometric login | 🟢 |
| **6** | Share tour (share_plus) | 🟢 |
| **6** | Open pickup point in Google Maps | 🟢 |

---

## 12. Checklist ก่อน dev

### Firebase / FCM
- [ ] สร้าง Firebase project → เพิ่ม Android app (package: `com.mardatour.app`) + iOS app
- [ ] ดาวน์โหลด `google-services.json` → `android/app/` และ `GoogleService-Info.plist` → `ios/Runner/`
- [ ] เปิด Cloud Messaging ใน Firebase console
- [ ] copy **FCM Server Key** → Supabase Dashboard → Edge Functions → Secrets → `FCM_SERVER_KEY`
- [ ] สร้าง Android Notification Channel `marda_default` ใน `MainActivity.kt`
- [ ] ขอ permission `POST_NOTIFICATIONS` (Android 13+) + `UNUserNotificationCenter` (iOS)

### Supabase
- [ ] เปิด Google OAuth ใน Supabase Auth → copy Client ID / Secret
- [ ] ตั้ง Redirect URL: `marda://auth/callback`
- [ ] Vault: รัน `SELECT vault.create_secret('service_role_key', '...', '...')` ใน SQL Editor (ถ้ายังไม่ได้ทำ)
- [ ] ทดสอบ RLS: anon อ่านทัวร์/รีวิวได้ · authenticated เขียนรีวิวได้ · profiles อ่าน/เขียนแค่ของตัวเอง

### Flutter Project
- [ ] กำหนด App Scheme `marda://` ใน `AndroidManifest.xml` + `Info.plist`
- [ ] สร้าง `lib/core/supabase/supabase_client.dart` (SUPABASE_URL + SUPABASE_ANON_KEY จาก `.env`)
- [ ] ตั้ง `flutter_secure_storage` สำหรับ session token
- [ ] รัน `dart run build_runner build --delete-conflicting-outputs` (freezed + riverpod_annotation)
- [ ] ตั้ง `AppTheme` ตาม Section 10.4 ให้ตรงกับสี client-web
- [ ] ทดสอบ FCM token registration หลัง Google login
- [ ] ทดสอบ push notification end-to-end: อนุมัติรีวิวบน staff-web → รับ push บน device
