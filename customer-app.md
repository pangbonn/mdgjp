# Tour Booking System — Customer App (Flutter)

> แอปมือถือฝั่งลูกค้า สำหรับ Android + iOS (Single Codebase)
> Backend: ดู `backend.md`
> Shared Code กับ Staff App: ดู Monorepo Strategy ใน `staff-app.md`

---

## 1. Tech Stack

```
┌─────────────────────────────────────────────────────────┐
│              Customer App (Flutter)                       │
├─────────────────────────────────────────────────────────┤
│                                                          │
│  Framework:         Flutter (Dart)                       │
│  Platform:          Android + iOS (Single Codebase)      │
│  State Management:  Riverpod / Bloc                      │
│  Navigation:        GoRouter                             │
│  Auth:              Supabase Auth + Google Sign-In       │
│  Push Notification: Firebase Cloud Messaging (FCM)       │
│  Local Storage:     Hive / SharedPreferences             │
│  HTTP:              supabase_flutter SDK (built-in)      │
│                                                          │
└─────────────────────────────────────────────────────────┘
```

### Flutter Packages

| Package | ใช้ทำอะไร |
|---------|----------|
| `supabase_flutter` | เชื่อมต่อ Supabase ทุก service |
| `google_sign_in` | Google Login |
| `firebase_core` | Firebase Core — initialize Firebase |
| `firebase_messaging` | FCM Push Notification |
| `flutter_local_notifications` | แสดง notification ตอน foreground + จัดการ channels |
| `flutter_riverpod` / `flutter_bloc` | State Management |
| `go_router` | Navigation & Deep Linking |
| `cached_network_image` | แคชรูปภาพ |
| `qr_flutter` | แสดง QR Code PromptPay (data จาก Slip2Go API) |
| `image_picker` | ถ่ายรูปสลิป |
| `pdf` | สร้าง PDF ฝั่ง client |
| `hive` / `isar` | Offline Storage |
| `intl` | Multi-language, จัดรูปแบบวันที่/สกุลเงิน |
| `share_plus` | แชร์ทริป |
| `firebase_analytics` | ติดตาม user behavior + events |

---

## 2. Google Sign-In (Mobile)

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
[6. Supabase ตรวจสอบ + สร้าง Session]
       │
       ▼
[7. Database Trigger: สร้าง/อัพเดต profiles]
       │
       ▼
[8. ผู้ใช้ใหม่ → กรอกข้อมูลเพิ่ม / ผู้ใช้เก่า → Home]
```

**Setup:**

```yaml
# pubspec.yaml
dependencies:
  supabase_flutter: ^2.x.x
  google_sign_in: ^6.x.x
```

| Platform | Setup |
|----------|-------|
| Android | ใส่ SHA-1/SHA-256 ใน Google Cloud Console, `google-services.json` ใน `android/app/` |
| iOS | Bundle ID ใน Google Console, `GoogleService-Info.plist` ใน `ios/Runner/`, URL Schemes ใน Info.plist |
| Supabase | เปิด Google Provider + ใส่ Client ID/Secret |

---

## 3. Firebase Cloud Messaging (FCM)

### Setup

```yaml
# pubspec.yaml
dependencies:
  firebase_core: ^3.x.x
  firebase_messaging: ^15.x.x
  flutter_local_notifications: ^18.x.x
```

### FCM Token Management

```
[App เปิดครั้งแรก / ทุกครั้งที่เปิด]
       │
       ▼
[ขอ Permission (iOS แสดง Dialog, Android อัตโนมัติ)]
       │
       ▼
[ได้รับ FCM Token]
       │
       ▼
[บันทึก Token ลง Supabase → user_fcm_tokens]
   ├── user_id, fcm_token, device_type, device_name
       │
       ▼
[Listen onTokenRefresh → อัพเดต Token ใหม่ทุกครั้งที่เปลี่ยน]
```

### Notification Handling

```
Foreground → แสดง In-App Notification / Snackbar
Background → แสดง System Notification Tray
Terminated → แสดง System Notification Tray
แตะ Notification → Deep Link ไปหน้าที่เกี่ยวข้อง
```

### Notification Channels (Android)

| Channel ID | ชื่อ |
|------------|-----|
| `booking_channel` | การจอง |
| `payment_channel` | การชำระเงิน |
| `reminder_channel` | เตือนความจำ |
| `promo_channel` | โปรโมชั่น |
| `equipment_channel` | อุปกรณ์ |

---

## 4. App Screens

```
Customer App — Screen Flow
 │
 ├── 🔐 Auth
 │   ├── Splash Screen (ตรวจ Session)
 │   ├── Onboarding (ครั้งแรก)
 │   ├── Login (Email + Google Sign-In)
 │   ├── Register
 │   ├── Forgot Password
 │   └── Complete Profile (ผู้ใช้ใหม่จาก Google)
 │
 ├── 🏠 Home
 │   ├── Search Bar
 │   ├── Banner Carousel
 │   ├── Popular Tours
 │   ├── Flash Sale
 │   ├── Categories
 │   └── Recent Reviews
 │
 ├── 🔍 Tour Listing
 │   ├── Filter + Sort
 │   ├── Tour Cards (Grid / List)
 │   └── Infinite Scroll
 │
 ├── 📋 Tour Detail
 │   ├── Image Gallery (Swiper)
 │   ├── Tour Info
 │   ├── Package Selector (Tab)
 │   ├── Itinerary (Expandable Timeline)
 │   ├── Equipment Recommended
 │   ├── Calendar (Available Dates)
 │   ├── Reviews
 │   └── Actions: จอง / Wishlist / แชร์
 │
 ├── 📝 Booking Flow (Multi-Step)
 │   ├── Step 1: แพ็คเกจ + วันเดินทาง + จำนวนคน
 │   ├── Step 2: กรอกข้อมูลผู้เดินทาง
 │   │   └── เลือกจาก Saved Travelers
 │   ├── Step 3: เช่าอุปกรณ์ (Optional)
 │   ├── Step 4: Add-on
 │   ├── Step 5: สรุป + คูปอง
 │   └── Step 6: ชำระเงิน
 │
 ├── 💳 Payment
 │   ├── เลือกวิธี (PromptPay QR / โอนธนาคาร)
 │   ├── แสดง QR Code (qr_flutter)
 │   ├── แสดงข้อมูลบัญชี
 │   ├── ถ่ายรูป / เลือกสลิป (image_picker)
 │   ├── อัพโหลดสลิป
 │   ├── Countdown Timer
 │   └── Confirmation Screen
 │
 ├── 💺 Seat Selection
 │   ├── Seat Map (Interactive)
 │   ├── เลือกที่นั่งให้แต่ละคน
 │   └── ยืนยัน / ข้าม
 │
 ├── 🎒 Equipment Catalog
 │   ├── หมวดหมู่
 │   ├── รายละเอียดอุปกรณ์
 │   └── เช่าพร้อมทัวร์
 │
 ├── 👤 My Account
 │   ├── Profile
 │   ├── My Bookings
 │   │   ├── Upcoming (Countdown + Voucher + Seat)
 │   │   ├── Pending Payment
 │   │   ├── Past (Review + Rebook)
 │   │   └── Cancelled (Refund Status)
 │   ├── My Rentals
 │   │   ├── Active (สถานะ + วันคืน)
 │   │   └── Past (ผลตรวจ + มัดจำ)
 │   ├── Saved Travelers (CRUD)
 │   ├── Wishlist
 │   ├── Coupons
 │   ├── Notifications
 │   └── Settings (Theme, Language, Logout)
 │
 ├── ⭐ Review
 │   ├── Star Rating (1-5)
 │   ├── Text Comment
 │   └── Photo Upload
 │
 └── 💬 Live Chat
     └── Chat with CS Staff (Supabase Realtime)
```

---

## 5. Folder Structure

```
customer_app/
 ├── lib/
 │   ├── main.dart
 │   ├── app.dart                         # MaterialApp + Theme + GoRouter
 │   │
 │   ├── core/
 │   │   ├── config/
 │   │   │   ├── app_config.dart          # Supabase URL/Key
 │   │   │   ├── theme.dart               # Light/Dark Theme
 │   │   │   └── constants.dart
 │   │   ├── router/
 │   │   │   └── app_router.dart          # GoRouter config + guards
 │   │   ├── services/
 │   │   │   ├── supabase_service.dart    # Supabase client
 │   │   │   ├── auth_service.dart        # Login, Google Sign-In
 │   │   │   ├── fcm_service.dart         # Firebase Messaging
 │   │   │   └── notification_service.dart # Local Notifications
 │   │   └── utils/
 │   │       ├── formatters.dart
 │   │       └── validators.dart
 │   │
 │   ├── features/
 │   │   ├── auth/
 │   │   │   ├── data/auth_repository.dart
 │   │   │   ├── providers/auth_provider.dart
 │   │   │   └── presentation/
 │   │   │       ├── splash_screen.dart
 │   │   │       ├── onboarding_screen.dart
 │   │   │       ├── login_screen.dart
 │   │   │       ├── register_screen.dart
 │   │   │       └── complete_profile_screen.dart
 │   │   │
 │   │   ├── home/
 │   │   │   ├── providers/home_provider.dart
 │   │   │   └── presentation/
 │   │   │       ├── home_screen.dart
 │   │   │       └── widgets/ (banner, popular_tours, categories)
 │   │   │
 │   │   ├── tour/
 │   │   │   ├── data/tour_repository.dart
 │   │   │   ├── providers/tour_provider.dart
 │   │   │   └── presentation/
 │   │   │       ├── tour_list_screen.dart
 │   │   │       ├── tour_detail_screen.dart
 │   │   │       └── widgets/ (tour_card, gallery, itinerary, filter)
 │   │   │
 │   │   ├── booking/
 │   │   │   ├── data/booking_repository.dart
 │   │   │   ├── providers/booking_provider.dart
 │   │   │   └── presentation/
 │   │   │       ├── booking_flow_screen.dart
 │   │   │       ├── traveler_form_screen.dart
 │   │   │       ├── equipment_picker_screen.dart
 │   │   │       ├── addon_screen.dart
 │   │   │       ├── summary_screen.dart
 │   │   │       └── confirmation_screen.dart
 │   │   │
 │   │   ├── payment/
 │   │   │   ├── data/payment_repository.dart
 │   │   │   ├── providers/payment_provider.dart
 │   │   │   └── presentation/
 │   │   │       ├── payment_screen.dart
 │   │   │       ├── slip_upload_screen.dart
 │   │   │       └── widgets/ (qr_display, slip_uploader, bank_info)
 │   │   │
 │   │   ├── seat/
 │   │   │   ├── providers/seat_provider.dart
 │   │   │   └── presentation/
 │   │   │       ├── seat_selection_screen.dart
 │   │   │       └── widgets/seat_map_widget.dart
 │   │   │
 │   │   ├── equipment/
 │   │   │   ├── data/equipment_repository.dart
 │   │   │   ├── providers/equipment_provider.dart
 │   │   │   └── presentation/
 │   │   │       ├── equipment_catalog_screen.dart
 │   │   │       └── equipment_detail_screen.dart
 │   │   │
 │   │   ├── account/
 │   │   │   ├── providers/account_provider.dart
 │   │   │   └── presentation/
 │   │   │       ├── profile_screen.dart
 │   │   │       ├── my_bookings_screen.dart
 │   │   │       ├── my_rentals_screen.dart
 │   │   │       ├── saved_travelers_screen.dart
 │   │   │       ├── wishlist_screen.dart
 │   │   │       ├── coupons_screen.dart
 │   │   │       └── settings_screen.dart
 │   │   │
 │   │   ├── review/
 │   │   │   └── presentation/review_screen.dart
 │   │   │
 │   │   ├── chat/
 │   │   │   ├── providers/chat_provider.dart
 │   │   │   └── presentation/chat_screen.dart
 │   │   │
 │   │   └── notification/
 │   │       └── presentation/notification_screen.dart
 │   │
 │   ├── shared/
 │   │   ├── models/
 │   │   │   ├── tour_model.dart
 │   │   │   ├── package_model.dart
 │   │   │   ├── booking_model.dart
 │   │   │   ├── equipment_model.dart
 │   │   │   ├── payment_model.dart
 │   │   │   └── user_model.dart
 │   │   └── widgets/
 │   │       ├── loading_widget.dart
 │   │       ├── error_widget.dart
 │   │       ├── empty_state.dart
 │   │       └── status_badge.dart
 │   │
 │   └── l10n/
 │       ├── app_th.arb
 │       └── app_en.arb
 │
 ├── assets/
 │   ├── images/
 │   ├── icons/
 │   └── fonts/
 │
 ├── test/
 │   ├── unit/
 │   ├── widget/
 │   └── integration/
 │
 ├── android/
 ├── ios/
 ├── pubspec.yaml
 └── analysis_options.yaml
```

---

## 6. Deploy

```
Android:
 ├── Google Play Console
 ├── Fastlane (Build + Deploy)
 └── GitHub Actions (CI/CD)

iOS:
 ├── App Store Connect
 ├── Fastlane (Build + Deploy)
 ├── Apple Developer Account
 └── GitHub Actions (CI/CD)

Environment:
 ├── SUPABASE_URL
 ├── SUPABASE_ANON_KEY
 ├── GOOGLE_WEB_CLIENT_ID
 └── Firebase config files (google-services.json / GoogleService-Info.plist)
```
