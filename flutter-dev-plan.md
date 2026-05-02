# Marda Tour — Flutter App Development Plan

> อ้างอิง: `client-app.md` (Blueprint ฉบับสมบูรณ์)
> อัปเดต: 2026-03-10

---

## ภาพรวม

```
Phase 0  Project Setup & Core         1 สัปดาห์
Phase 1  Auth + Home + Tour List      1.5 สัปดาห์
Phase 2  Tour Detail + Booking        2 สัปดาห์
Phase 3  Payment + My Bookings        1.5 สัปดาห์
Phase 4  Reviews + Profile + About    1 สัปดาห์
Phase 5  Push Notification + Polish   1 สัปดาห์
─────────────────────────────────────────────────
รวม                                   ~8 สัปดาห์
```

---

## Phase 0 — Project Setup & Core Infrastructure

**เป้าหมาย:** โครงสร้างพร้อม run ได้, theme ตรงกับ web, Supabase เชื่อมต่อได้

### งาน

#### 0.1 สร้างโปรเจกต์
```bash
flutter create marda_app --org com.mardatour --platforms android,ios
cd marda_app
```

#### 0.2 pubspec.yaml — dependencies
```yaml
dependencies:
  flutter:
    sdk: flutter
  flutter_localizations:
    sdk: flutter

  # Supabase
  supabase_flutter: ^2.8.0

  # State
  flutter_riverpod: ^2.6.1
  riverpod_annotation: ^2.6.1

  # Navigation
  go_router: ^14.6.2

  # Auth
  google_sign_in: ^6.2.2

  # Image
  cached_network_image: ^3.4.1
  image_picker: ^1.1.2

  # Storage
  flutter_secure_storage: ^9.2.2

  # Push
  firebase_core: ^3.8.0
  firebase_messaging: ^15.1.5
  flutter_local_notifications: ^18.0.1

  # Deep Link
  app_links: ^6.3.3

  # Share
  share_plus: ^10.1.2

  # Utils
  intl: ^0.19.0
  url_launcher: ^6.3.1

  # Code quality
  freezed_annotation: ^2.4.4
  json_annotation: ^4.9.0

dev_dependencies:
  build_runner: ^2.4.13
  freezed: ^2.5.7
  json_serializable: ^6.8.0
  riverpod_generator: ^2.6.1
  flutter_lints: ^5.0.0
```

#### 0.3 โครงสร้าง lib/ (ตาม Blueprint)
```
lib/
├── main.dart
├── app.dart
├── core/
│   ├── supabase/supabase_client.dart
│   ├── theme/
│   │   ├── app_colors.dart
│   │   ├── app_text_styles.dart
│   │   ├── app_spacing.dart
│   │   └── app_theme.dart
│   ├── l10n/
│   │   ├── app_th.arb
│   │   └── app_en.arb
│   └── utils/
│       ├── currency.dart
│       ├── thai_date.dart
│       └── validators.dart
├── features/
│   ├── auth/
│   ├── home/
│   ├── tours/
│   ├── booking/
│   ├── bookings/
│   ├── reviews/
│   ├── account/
│   ├── about/
│   └── help/
└── shared/
    ├── widgets/
    └── models/
```

#### 0.4 core/theme — สอดคล้อง client-web
- `app_colors.dart` — ค่า hex ตาม Section 10.1 ของ Blueprint
- `app_text_styles.dart` — ตาม Section 10.2
- `app_theme.dart` — `buildAppTheme()` ตาม Section 10.4
- ทดสอบ: รัน app → สี AppBar / ปุ่ม / Card ตรงกับ web

#### 0.5 Supabase setup
```dart
// lib/core/supabase/supabase_client.dart
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> initSupabase() async {
  await Supabase.initialize(
    url:     const String.fromEnvironment('SUPABASE_URL'),
    anonKey: const String.fromEnvironment('SUPABASE_ANON_KEY'),
  );
}

final supabase = Supabase.instance.client;
```

```bash
# run with env
flutter run --dart-define=SUPABASE_URL=https://xxx.supabase.co \
            --dart-define=SUPABASE_ANON_KEY=eyJ...
```

#### 0.6 GoRouter skeleton
```dart
// lib/app.dart — routes เปล่า ทุก route → placeholder scaffold
final router = GoRouter(routes: [
  GoRoute(path: '/',        builder: (_, __) => const HomeScreen()),
  GoRoute(path: '/login',   builder: (_, __) => const LoginScreen()),
  GoRoute(path: '/tours',   builder: (_, __) => const TourListScreen()),
  // ... ทุก route จาก Blueprint Section 6
]);
```

#### 0.7 Firebase setup
- สร้าง Firebase project
- เพิ่ม Android / iOS app
- ดาวน์โหลด config files
- `flutterfire configure`

### ✅ Done เมื่อ:
- [ ] `flutter run` ขึ้น Home placeholder
- [ ] Supabase เชื่อมต่อ → query `v_tour_cards` ได้
- [ ] Theme สีถูกต้อง (ตรวจสอบกับ Figma/Web screenshot)
- [ ] Firebase initialized ไม่ crash

---

## Phase 1 — Auth + Home + Tour List

**เป้าหมาย:** ลูกค้า login ด้วย Google ได้, เห็นหน้าหลักครบ, เลือกดูทัวร์ได้

### 1.1 Auth — Google Login + Email/Password + OTP

**ไฟล์:** `features/auth/`

```
providers/auth_provider.dart    ← authStateProvider, currentUserProvider
screens/login_screen.dart       ← UI (4 views ใน widget เดียวกัน)
```

#### Views (AnimatedSwitcher ระหว่าง views)

```
view = 'method'     → เลือก Google / Email
view = 'email-form' → ฟอร์ม Email + Password (toggle login/register)
view = 'otp'        → กรอก OTP 6 หลัก
view = 'success'    → ✅ สำเร็จ
```

#### Google Login Flow
```
กด [G ยืนยันด้วย Google]
  → google_sign_in.signIn()
  → supabase.auth.signInWithIdToken(idToken, accessToken)
  → authStateProvider อัปเดต
  → บันทึก FCM token → profiles.fcm_token
  → Navigator.pop() กลับหน้าเดิม
```

#### Email Login Flow
```
กรอก email + password → signInWithPassword()
  → สำเร็จ: authStateProvider อัปเดต → success view
  → error "Email not confirmed": resend OTP → ไป otp view
  → error "Invalid credentials": แสดง error message
```

#### Email Register Flow
```
กรอก email + password + confirm → signUp()
  → Supabase ส่ง OTP 6 หลักไปที่ email
  → ไป otp view + countdown 60s

กรอก OTP → verifyOtp(email, token, type: 'signup')
  → สำเร็จ: session สร้าง → success view
  → error: แสดง "OTP ไม่ถูกต้อง" → clear inputs → focus box แรก
```

#### Forgot Password Flow
```
กรอก email → resetPasswordForEmail()
  → Supabase ส่งลิงก์ไปที่ email
  → ไป otp view (แจ้งให้ตรวจสอบอีเมล)

กด link ในอีเมล → deep link marda://auth/callback?type=recovery
  → navigate ไป ResetPasswordScreen
  → กรอก password ใหม่ → updateUser(password: newPw)
```

**Widgets:**
- Logo + brand name (สี forest)
- Benefits list (3 bullet)
- Google button (Google Brand Guidelines)
- Mode toggle pill (เข้าสู่ระบบ / สมัครสมาชิก)
- OTP boxes: 6 × `SizedBox(width:44)` TextFormField
  - auto-advance เมื่อกรอก 1 หลัก
  - auto-backspace เมื่อกด delete บน box ว่าง
  - รองรับ paste ทั้ง 6 หลักพร้อมกัน
- Countdown + resend button
- Reset password screen (standalone)

**iOS:** `CFBundleURLSchemes` + `GIDClientID` ใน `Info.plist`
**Android:** SHA-1 fingerprint ใน Firebase Console

### 1.2 Home Screen

**ไฟล์:** `features/home/`

```
providers/home_provider.dart
  ├── heroSlidesProvider   → from('hero_slides')
  ├── popularToursProvider → from('v_tour_cards').eq('is_featured', true)
  └── homeReviewsProvider  → from('reviews').eq('is_active', true)

screens/home_screen.dart
widgets/
  ├── hero_banner.dart       ← PageView + auto-play timer
  ├── tour_card_horizontal.dart
  ├── category_grid.dart
  ├── early_bird_banner.dart
  └── review_card.dart
```

**Sections ตาม Blueprint:**
1. AppBar: โลโก้ + [TH|EN] switcher
2. Hero Banner (PageView, auto-play 5s, dot indicator)
3. Trust Bar (Row 3 items)
4. ทัวร์ยอดนิยม (horizontal scroll)
5. หมวดหมู่ (GridView 2×3)
6. Early Bird Banner
7. ทริปเปิดใหม่ (horizontal scroll)
8. รีวิวจากลูกค้า (horizontal scroll)
9. ทำไมต้อง Marda?

### 1.3 Tour List Screen

**ไฟล์:** `features/tours/`

```
providers/tours_provider.dart
  └── tourListProvider (StateNotifier)
      ├── state: List<Tour>
      ├── filter: TourFilter(category, priceRange, days)
      └── search: String

screens/tour_list_screen.dart
widgets/
  ├── tour_card.dart           ← vertical card
  ├── tour_filter_sheet.dart   ← bottom sheet
  └── location_chip_row.dart
```

**UI:**
- AppBar "ทัวร์ทั้งหมด" + [⚙️] filter button
- SearchBar (debounce 300ms)
- Location chips (horizontal scroll)
- จำนวนผลลัพธ์ + sort dropdown
- ListView.builder (lazy load)
- Filter bottom sheet (RangeSlider, FilterChip rows)

### ✅ Done เมื่อ:
- [ ] Google login ทำงานได้บน Android + iOS
- [ ] หน้าหลักแสดงครบทุก section
- [ ] Tour list แสดง, ค้นหาได้, filter ได้
- [ ] กด card → navigate ไป Tour Detail (placeholder)

---

## Phase 2 — Tour Detail + Booking Flow

**เป้าหมาย:** ดูรายละเอียดทัวร์ได้ครบ, จองผ่าน 6 ขั้นตอนได้

### 2.1 Tour Detail Screen

**ไฟล์:** `features/tours/screens/tour_detail_screen.dart`

```
providers/
  ├── tourDetailProvider(id)   → tours + packages + stats
  └── tourReviewsProvider(id)  → reviews (lazy, โหลดเมื่อกดแท็บ)

widgets/
  ├── tour_gallery.dart        ← PageView + counter + zoom
  ├── tour_quick_info_bar.dart ← Row ไอคอน
  ├── tour_tab_bar.dart        ← ข้อมูล / แพ็กเกจ / รีวิว
  ├── tour_package_table.dart  ← Date chips + package rows
  └── tour_review_list.dart    ← ReviewCard list
```

**Sticky Bottom CTA:**
```dart
Positioned(
  bottom: 0,
  child: SafeArea(
    child: Container(
      color: Colors.white,
      padding: EdgeInsets.all(16),
      child: Row(children: [
        Text('เริ่มต้น ฿2,900', style: AppTextStyles.price),
        SizedBox(width: 16),
        Expanded(child: ElevatedButton(
          onPressed: () => context.go('/booking/$packageId'),
          child: Text('จองเลย →'),
        )),
      ]),
    ),
  ),
)
```

### 2.2 Booking Flow — State Management

```dart
// features/booking/providers/booking_provider.dart

@freezed
class BookingDraft with _$BookingDraft {
  const factory BookingDraft({
    required String packageId,
    String?        selectedDate,
    String?        selectedPackageOptionId,
    @Default(1) int adults,
    @Default(0) int children,
    @Default(0) int infants,
    String?        pickupPointId,
    @Default([]) List<TravelerDraft> travelers,
    @Default({}) Map<String, int> equipmentQty,  // equipmentId → qty
    RefundBank?    refundBank,
    String?        couponCode,
    double?        discount,
    @Default(0) int currentStep,
  }) = _BookingDraft;
}

class BookingNotifier extends StateNotifier<BookingDraft> { ... }
```

### 2.3 Step 1 — เลือกแพ็กเกจ

**ไฟล์:** `features/booking/screens/step1_seat_screen.dart`

- Mini tour card (รูป + ชื่อ + ดาว)
- Date chips (horizontal scroll, จาก packages.departure_date unique)
- Package selector (RadioListTile)
- Counter ผู้ใหญ่/เด็ก/ทารก (Row [−][N][+])
- Pickup point selector (จาก `package_pickup_points`)
- Price summary (bottom sheet pinned)
- [ถัดไป] → validate → step 2

### 2.4 Step 2 — ข้อมูลผู้โดยสาร

**ไฟล์:** `features/booking/screens/step2_travelers_screen.dart`

- PageView (1 form ต่อ 1 traveler)
- Pre-fill จาก Google profile (ถ้า login)
- Validation (VeeValidate-style ด้วย Form + GlobalKey)
- Fields: คำนำหน้า, ชื่อ TH/EN, ชื่อเล่น, เพศ, วันเกิด, เอกสาร, อาหารพิเศษ
- Emergency contact (ExpandableSection)

### 2.5 Step 3 — เช่าอุปกรณ์

**ไฟล์:** `features/booking/screens/step3_equipment_screen.dart`

```dart
// query: from('equipment_rentals').eq('is_available', true)
// card: ชื่อ + ราคา/วัน × จำนวนวัน + counter
// คำนวณ: qty × daily_rate × duration_days
```

### 2.6 Step 4 — บัญชีคืนเงิน

**ไฟล์:** `features/booking/screens/step4_refund_screen.dart`

- Radio: ธนาคาร / พร้อมเพย์
- ถ้าธนาคาร: Dropdown ธนาคาร + เลขบัญชี + ชื่อ
- ถ้าพร้อมเพย์: เลขโทร/บัตร
- [ข้ามขั้นตอนนี้] button

### 2.7 Step 5 — สรุปและยืนยัน

**ไฟล์:** `features/booking/screens/step5_summary_screen.dart`

- แสดงข้อมูลทั้งหมดจาก BookingDraft
- Coupon field → validate → `from('coupons').eq('code', code).single()`
- Breakdown ราคา (ListTile ต่อรายการ)
- Checkbox ยืนยัน
- ถ้ายังไม่ login → แสดงปุ่ม Google Sign-In
- กด "ยืนยัน" → สร้าง Booking + Travelers ใน DB

```dart
// สร้าง booking
final booking = await supabase.from('bookings').insert({
  'user_id':      user.id,
  'package_id':   draft.selectedPackageOptionId,
  'total_price':  totalPrice,
  'num_adults':   draft.adults,
  'num_children': draft.children,
  'num_infants':  draft.infants,
  'pickup_point_id': draft.pickupPointId,
  'coupon_code':  draft.couponCode,
}).select('id, booking_code').single();

// บันทึก travelers
await supabase.from('travelers').insert(
  draft.travelers.map((t) => {...t.toJson(), 'booking_id': booking['id']}).toList()
);

// navigate → step 6
context.go('/booking/${booking['id']}/payment');
```

### 2.8 Step 6 — ชำระเงิน

**ไฟล์:** `features/booking/screens/step6_payment_screen.dart`

- แสดง booking_code + countdown timer
- เลือก: เต็มจำนวน / มัดจำ 30%
- เลือกวิธี: QR / โอนธนาคาร
- QR: เรียก `generate-qr-promptpay` Edge Function
- Countdown 30 นาที (Timer.periodic)
- อัปโหลดสลิป: `image_picker` → Supabase Storage → บันทึก payment
- [ยืนยันการชำระเงิน] → navigate ไป Booking Detail

### ✅ Done เมื่อ:
- [ ] Tour Detail แสดงข้อมูล + รีวิว
- [ ] Booking 6 ขั้นตอนไปจนถึงการชำระเงิน
- [ ] สลิปอัปโหลดขึ้น Supabase Storage ได้
- [ ] Booking ปรากฏใน staff-web

---

## Phase 3 — Payment + My Bookings

**เป้าหมาย:** ดูประวัติการจองได้, ติดตามสถานะ realtime

### 3.1 Bookings List Screen

**ไฟล์:** `features/bookings/screens/bookings_list_screen.dart`

```dart
// Realtime stream
final myBookingsProvider = StreamProvider<List<Booking>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value([]);
  return supabase
    .from('bookings')
    .stream(primaryKey: ['id'])
    .eq('user_id', user.id)
    .order('created_at', ascending: false)
    .map((rows) => rows.map(Booking.fromJson).toList());
});
```

- FilterTabBar: ทั้งหมด / รอ / ยืนยัน / เสร็จ / ยกเลิก
- BookingCard: code, ชื่อทัวร์, วันที่, ราคา, status badge
- กด card → `/bookings/:id`

### 3.2 Booking Detail Screen

**ไฟล์:** `features/bookings/screens/booking_detail_screen.dart`

- Status badge (สีตาม AppColors.status*)
- ข้อมูลทัวร์ + วันที่ + จุดรับ
- Travelers expandable list
- Payment summary (ยอดรวม / ชำระแล้ว / ค้างชำระ)
- ปุ่มตามสถานะ:
  - `pending/partially_paid` → [💳 ชำระเงิน]
  - `completed` + ยังไม่รีวิว → [⭐ เขียนรีวิว]
  - `confirmed/fully_paid` → [❌ ยกเลิก] + [🔗 แชร์]
- ติดต่อ Marda: `url_launcher` → LINE / โทร

### ✅ Done เมื่อ:
- [ ] My Bookings แสดงรายการ, filter ได้
- [ ] Status อัปเดต realtime เมื่อ staff อนุมัติ
- [ ] Booking Detail แสดงข้อมูลครบ
- [ ] ปุ่มตามสถานะทำงานถูกต้อง

---

## Phase 4 — Reviews + Profile + About + Help

**เป้าหมาย:** ลูกค้าเขียนรีวิวได้, จัดการโปรไฟล์ได้

### 4.1 Write Review Screen

**ไฟล์:** `features/reviews/screens/write_review_screen.dart`

```dart
// เงื่อนไข: booking.status = 'completed'
// เข้าถึงจาก BookingDetail กด [⭐ เขียนรีวิว]

// providers/review_provider.dart
final myBookingReviewProvider = FutureProvider.family<Review?, String>((ref, bookingId) =>
  supabase.from('reviews').select('*').eq('booking_id', bookingId).maybeSingle()
    .then((r) => r != null ? Review.fromJson(r) : null));
```

**UI:**
- ชื่อทริป (trip_name จาก booking)
- Star rating picker (5 ดาว, tap เพื่อเลือก, สี amber)
- ชื่อ (pre-fill จาก Google) + preview avatar
- Textarea รีวิว (multiline)
- รูปถ่าย: `image_picker` max 3 รูป → upload → `photo_urls[]`
- [ส่งรีวิว] → UPDATE reviews (status='pending')
- หลัง submit → แสดง "ขอบคุณ! รีวิวจะแสดงหลังได้รับการอนุมัติ"

### 4.2 Profile Screen

**ไฟล์:** `features/account/screens/profile_screen.dart`

```dart
// โหลด: from('profiles').select('*').eq('id', user.id).single()
// บันทึก: from('profiles').update({...}).eq('id', user.id)

// Completion bar
double get completion {
  int filled = 0;
  if (nameThFirst != null) filled++;
  if (phone != null) filled++;
  if (dateOfBirth != null) filled++;
  if (nationality != null) filled++;
  if (idCardNumber != null || passportNumber != null) filled++;
  return filled / 5;
}
```

**Sections:**
- Avatar + ชื่อ + email + progress bar
- Form (ชื่อ TH/EN, โทร, วันเกิด, สัญชาติ, เลขบัตร)
- [บันทึก]
- การจองล่าสุด (3 รายการ mini cards)
- เมนู: ศูนย์ช่วยเหลือ / เกี่ยวกับเรา / เปลี่ยนภาษา
- [ออกจากระบบ] → ลบ fcm_token → signOut

### 4.3 About Screen

**ไฟล์:** `features/about/screens/about_screen.dart`

- โลโก้ + ชื่อบริษัท (จาก `company_settings`)
- เรื่องราวของเรา
- Partners logos (จาก `partners`)
- ช่องทางติดต่อ + Social links

### 4.4 Help Screen

**ไฟล์:** `features/help/screens/help_screen.dart`

- ListTile เมนูย่อย (navigate ไป subscreen)
- FAQ Accordion (ExpansionTile)

### ✅ Done เมื่อ:
- [ ] เขียนรีวิวได้ รูปอัปโหลดได้ → ปรากฏใน staff-web รอ approve
- [ ] Profile อ่าน/แก้ไข/บันทึกได้
- [ ] About แสดงข้อมูลบริษัทจริง
- [ ] Help ครบทุกหัวข้อ

---

## Phase 5 — Push Notification + Deep Link + Polish

**เป้าหมาย:** ระบบ notification ทำงานครบ, UX ขัดเงา

### 5.1 Push Notification

```dart
// main.dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await initSupabase();

  // Android notification channel
  const channel = AndroidNotificationChannel(
    'marda_default', 'Marda Tour',
    importance: Importance.high,
  );
  final flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
  await flutterLocalNotificationsPlugin
    .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
    ?.createNotificationChannel(channel);

  // Background handler (ต้องอยู่นอก class)
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  runApp(const ProviderScope(child: MardaApp()));
}

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}
```

**Events ที่ต้องทดสอบ:**
- อนุมัติรีวิวบน staff-web → push มาถึง mobile ✓
- อนุมัติ payment → push ✓
- ยืนยัน booking → push ✓

### 5.2 Deep Link

```dart
// app.dart — ฟัง app_links
void _setupDeepLinks() {
  AppLinks().uriLinkStream.listen((uri) {
    // marda://tours/abc-123 → /tours/abc-123
    // marda://bookings/xyz  → /bookings/xyz
    // marda://review/token  → /review/token
    final path = '/${uri.pathSegments.join('/')}';
    _router.go(path);
  });
}
```

**AndroidManifest.xml:**
```xml
<intent-filter android:autoVerify="true">
  <action android:name="android.intent.action.VIEW" />
  <category android:name="android.intent.category.DEFAULT" />
  <category android:name="android.intent.category.BROWSABLE" />
  <data android:scheme="marda" />
</intent-filter>
```

### 5.3 UX Polish

| รายการ | รายละเอียด |
|--------|-----------|
| Loading states | Shimmer skeleton สำหรับ TourCard / ReviewCard |
| Empty states | รูปน่ารัก + ข้อความ (ไม่มีการจอง / ไม่พบทัวร์) |
| Error handling | SnackBar สีแดง + ปุ่ม "ลองอีกครั้ง" |
| Pull to refresh | RefreshIndicator สีตาม primary |
| Scroll to top | DoubleBack → scroll to top → back ครั้งสอง exit |
| Haptic feedback | `HapticFeedback.lightImpact()` เมื่อกด star rating |
| Image error | Placeholder icon เมื่อโหลดรูปไม่ได้ |
| Form UX | TextInputAction.next ระหว่าง fields |
| Back gesture | iOS swipe back ไม่ติด |
| Safe area | ทุก screen รองรับ notch + home indicator |
| Keyboard | `resizeToAvoidBottomInset: true` บน form screens |

### 5.4 i18n (ภาษาไทย + อังกฤษ)

```arb
// lib/l10n/app_th.arb
{
  "nav_tours": "ทัวร์ทั้งหมด",
  "nav_bookings": "การจอง",
  "nav_profile": "โปรไฟล์",
  "book_now": "จองเลย",
  "reviews_title": "รีวิวจากลูกค้า",
  "review_write": "เขียนรีวิว",
  "review_submitted": "ส่งรีวิวแล้ว ขอบคุณ!",
  "review_pending_note": "รีวิวจะแสดงหลังได้รับการอนุมัติ",
  "review_approved_push": "รีวิวของคุณได้รับการเผยแพร่แล้ว! ⭐"
  // ...
}
```

### ✅ Done เมื่อ:
- [ ] Push notification ครบทุก event
- [ ] Deep link เปิดหน้าถูกต้อง
- [ ] Shimmer skeleton แสดงระหว่างโหลด
- [ ] Empty / error states ครบทุกหน้า
- [ ] ทดสอบบน Android จริง + iOS Simulator

---

## Testing Checklist (ก่อน Release)

### Functional
- [ ] Google login / logout บน Android + iOS
- [ ] ดูทัวร์ (ไม่ต้อง login)
- [ ] จองทัวร์ end-to-end (Step 1→6)
- [ ] อัปโหลดสลิป → staff-web เห็น
- [ ] staff approve → push + email ถึง customer
- [ ] เขียนรีวิว → staff approve → push "เผยแพร่แล้ว" ถึง customer
- [ ] Profile แก้ไขได้

### Performance
- [ ] Tour list 50+ รายการ scroll smooth
- [ ] รูปโหลดจาก Supabase Storage ไม่กระตุก (cached_network_image)
- [ ] Cold start < 3 วินาที

### Edge Cases
- [ ] ไม่มี internet → ข้อความ error ชัดเจน
- [ ] FCM token หมดอายุ → ลบและบันทึกใหม่อัตโนมัติ
- [ ] Session หมดอายุ → redirect ไป /login
- [ ] Booking completed แต่ไม่มี review row → แสดงฟอร์มรีวิว

---

## สิ่งที่ต้องเตรียมก่อนเริ่ม Phase 0

| รายการ | ผู้รับผิดชอบ | สถานะ |
|--------|------------|-------|
| Firebase project สร้างแล้ว | Dev | ⬜ |
| `google-services.json` + `GoogleService-Info.plist` | Dev | ⬜ |
| FCM Server Key บันทึกใน Supabase Secrets | Dev | ⬜ |
| Supabase Google OAuth เปิดแล้ว | Dev | ⬜ |
| App bundle ID ตัดสินใจแล้ว (`com.mardatour.app`) | PM | ⬜ |
| รูป app icon + splash screen ออกแบบแล้ว | Designer | ⬜ |
| ทดสอบว่า Vault `service_role_key` ตั้งแล้ว | Dev | ⬜ |

---

## ไทม์ไลน์ (ตามลำดับ Phase)

```
สัปดาห์ที่  1      2      3      4      5      6      7      8
           ├──────┤──────┤──────┤──────┤──────┤──────┤──────┤──────┤
Phase 0    [████████]
Phase 1           [████████████]
Phase 2                  [██████████████████]
Phase 3                               [████████████]
Phase 4                                      [████████]
Phase 5                                             [████████]
Testing                                                    [██████]
```

> **หมายเหตุ:** ไทม์ไลน์นี้สมมติว่ามี dev 1 คนทำงานเต็มเวลา
> หาก parallel กัน 2 คน Phase 1-2 และ Phase 4 ทำพร้อมกันได้

---

## ไฟล์อ้างอิง

| ไฟล์ | รายละเอียด |
|------|-----------|
| `client-app.md` | Blueprint ฉบับสมบูรณ์ (UI, Data Models, Providers, API) |
| `supabase/migrations/` | DB schema ทั้งหมด |
| `supabase/functions/send-push/index.ts` | FCM Edge Function |
| `supabase/functions/send-email/index.ts` | Email templates ทั้งหมด |
| `apps/client-web/` | Web app อ้างอิง UI/UX |
