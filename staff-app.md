# Tour Booking System — Staff App (Flutter — Mobile + Tablet)

> แอปพนักงาน รองรับทั้ง Mobile (Phone) และ Tablet/iPad
> Backend: ดู `backend.md`
> Staff Web Portal: ดู `staff-web.md`
> Shared Code กับ Customer App: ดู Monorepo Strategy ด้านล่าง

---

## 1. Tech Stack

```
┌──────────────────────────────────────────────────────────────────────┐
│                     Staff App (Flutter)                              │
├──────────────────────────────────────────────────────────────────────┤
│                                                                      │
│  Framework:         Flutter (Dart)                                   │
│  Platform:          Android + iOS (Phone + Tablet/iPad)              │
│  State Management:  Riverpod (shared with Customer App)              │
│  Navigation:        GoRouter + Role-based Guards                     │
│  Auth:              Supabase Auth (Google Sign-In + Email/Password)  │
│  Realtime:          Supabase Realtime (สถานะทริป, แชท, แจ้งเตือน)   │
│  Push Notification: Firebase Cloud Messaging (FCM)                   │
│  Offline:           Hive / Drift (ข้อมูลทริปแคชออฟไลน์)            │
│  Responsive:        Material 3 Adaptive Layout                       │
│  Monorepo:          Melos (shared_core package)                      │
│                                                                      │
└──────────────────────────────────────────────────────────────────────┘
```

### Flutter Packages

| Package | ใช้ทำอะไร |
|---------|----------|
| `supabase_flutter` | เชื่อมต่อ Supabase (Auth, DB, Storage, Realtime) |
| `google_sign_in` | Google Login สำหรับ Staff |
| `firebase_core` | Firebase Core |
| `firebase_messaging` | FCM Push Notification |
| `flutter_local_notifications` | Local Notification + Channels |
| `flutter_riverpod` | State Management |
| `go_router` | Navigation + Role-based Guards |
| `mobile_scanner` | Scan QR Code เช็คอินลูกค้า |
| `signature_pad` | ลายเซ็นดิจิทัล (รับ-คืนอุปกรณ์) |
| `image_picker` | ถ่ายรูปสลิป/อุปกรณ์/ใบเสร็จ |
| `cached_network_image` | แคชรูปภาพ |
| `fl_chart` | กราฟ/Chart สำหรับ Report |
| `hive_flutter` | Offline Storage (ข้อมูลทริป) |
| `drift` | SQLite ORM สำหรับ Offline-first (ทางเลือก) |
| `connectivity_plus` | ตรวจสอบสถานะเน็ต (Online/Offline) |
| `photo_view` | Zoom ดูสลิป/รูปอุปกรณ์ |
| `flutter_quill` | Rich Text Editor (Blog/Content) |
| `table_calendar` | Calendar View (ตารางทริป/Shift) |
| `share_plus` | แชร์เอกสาร/รายงาน |
| `pdf` | สร้าง PDF Report ฝั่ง Client |
| `path_provider` | Local file storage path |
| `intl` | Multi-language + Format วันที่/สกุลเงิน |
| `flutter_adaptive_scaffold` | Material 3 Adaptive Layout |

---

## 2. Responsive Layout Strategy

```
Breakpoints:
 ├── Compact (Phone)     : width < 600dp   → BottomNavigationBar
 ├── Medium  (Tablet P)  : 600 <= width < 840dp → NavigationRail + Content
 └── Expanded (Tablet L) : width >= 840dp  → NavigationDrawer + Split
```

### Mobile (Phone) Layout

```
┌───────────────────────────────────┐
│  AppBar (ชื่อหน้า + Notification) │
├───────────────────────────────────┤
│                                   │
│         Content Area              │
│      (Single Column)              │
│                                   │
├───────────────────────────────────┤
│ 🏠  📋  🗺️  💰  👤              │
│ Home Booking Trip Finance Profile │
└───────────────────────────────────┘
```

### Tablet Portrait Layout

```
┌─────────────────────────────────────────────────┐
│  AppBar (ชื่อหน้า + Search + Notification)      │
├─────┬───────────────────────────────────────────┤
│     │                                           │
│  N  │         Content Area                      │
│  a  │      (Master-Detail Split)                │
│  v  │  ┌──────────┬────────────────────┐        │
│  R  │  │  List    │    Detail View     │        │
│  a  │  │  View    │                    │        │
│  i  │  │          │                    │        │
│  l  │  └──────────┴────────────────────┘        │
│     │                                           │
└─────┴───────────────────────────────────────────┘
```

### Tablet Landscape Layout

```
┌────────────────────────────────────────────────────────────┐
│  AppBar (Search + Quick Actions + Notification + Profile)  │
├──────────┬─────────────────────────────────────────────────┤
│          │                                                 │
│  Drawer  │              Content Area                       │
│  (Menu)  │  ┌──────────────┬───────────────────────────┐   │
│          │  │  List Panel   │   Detail Panel            │   │
│  🏠 Home │  │              │                           │   │
│  📋 จอง  │  │  - Item 1    │   รายละเอียดการจอง        │   │
│  🗺️ ทริป │  │  - Item 2    │   + ข้อมูลผู้เดินทาง     │   │
│  🎒 อุปกรณ์│  │  - Item 3    │   + สถานะชำระเงิน        │   │
│  💰 การเงิน│  │              │   + Actions               │   │
│  📞 CS   │  │              │                           │   │
│  📝 เนื้อหา│  └──────────────┴───────────────────────────┘   │
│  👤 โปรไฟล์│                                                 │
└──────────┴─────────────────────────────────────────────────┘
```

### Tablet-specific UX Enhancements

| ฟีเจอร์ | Mobile | Tablet |
|---------|--------|--------|
| Navigation | BottomNavigationBar (5 tabs) | NavigationRail / Persistent Drawer |
| Booking List | Card List (แนวตั้ง) | DataTable + Detail Panel (Split View) |
| Check-in | Full-screen List + QR Scanner | List ซ้าย + QR Scanner/Detail ขวา |
| Chat | Full-screen Chat | Chat List ซ้าย + Chat Window ขวา |
| Ticket | Full-screen List → Detail | Split View (List + Detail) |
| Expense Form | Multi-step (ทีละขั้น) | Single-page Form (เห็นทั้งหมด) |
| Signature Pad | Full-screen Overlay | Inline Panel |
| Financial Report | Summary Cards (scroll) | Charts + Tables Dashboard Grid |
| Equipment Inspect | รูปเต็มจอ + Form ด้านล่าง | รูปซ้าย + Form ขวา (Side-by-side) |
| Seat Map | Pinch-to-zoom | Full Seat Map (ไม่ต้อง zoom) |
| Trip Calendar | List View (แนวตั้ง) | Full Calendar Grid View |
| Content Editor | Simple Text Editor | Rich Text + Live Preview |

### Adaptive Widget Pattern

```dart
// ใช้ LayoutBuilder + breakpoints เพื่อ render UI ที่เหมาะกับขนาดจอ

Breakpoints:
  compact  : width < 600    → Phone Layout
  medium   : 600 <= width < 840  → Tablet Portrait
  expanded : width >= 840   → Tablet Landscape

Widget:
  ResponsiveLayout(
    compact:  () => MobileBookingList(),     // Card List
    medium:   () => TabletBookingList(),      // List + Detail
    expanded: () => DesktopBookingList(),     // Full Dashboard
  )

Navigation:
  compact  → Scaffold + BottomNavigationBar
  medium   → Scaffold + NavigationRail (side icons)
  expanded → Scaffold + NavigationDrawer (side menu with labels)
```

---

## 3. App Screens (Role-based)

```
Staff App — Screen Flow
 │
 ├── 🔐 Auth
 │   ├── Login (Email/Password + Google Sign-In)
 │   ├── Forgot Password
 │   └── Role-based Redirect (เปิดหน้า Dashboard ตาม Role)
 │
 ├── 🏠 Dashboard (แตกต่างตาม Role)
 │   ├── [Sales] สรุปยอดขาย, Booking ใหม่, สลิปรอตรวจ, Quick Actions
 │   ├── [Guide] ทริปวันนี้, ทริปถัดไป, จำนวนเช็คอิน, Quick Actions
 │   ├── [Equipment] อุปกรณ์ต้องจัดเตรียม, รอส่งมอบ, รอรับคืน, Stock Alert
 │   ├── [Finance] สลิปรอตรวจ, Refund รออนุมัติ, รายจ่ายรออนุมัติ, สรุปรายได้-รายจ่าย
 │   ├── [CS] แชทรอตอบ, Ticket Open, รีวิวเชิงลบ
 │   └── [Content] Draft ที่ยังไม่เผยแพร่, ทัวร์ข้อมูลไม่ครบ
 │
 ├── 📋 Booking Management
 │   ├── รายการ Booking (Search + Filter)
 │   │   ├── [Mobile] Card List
 │   │   └── [Tablet] DataTable + Detail Panel
 │   ├── Booking Detail + Actions
 │   ├── Walk-in Booking Form
 │   │   ├── [Mobile] Multi-step Form
 │   │   └── [Tablet] Side-by-side Form
 │   └── Slip Verification (Pinch-to-zoom + Slip2Go data)
 │
 ├── 🗺️ Trip Management (Guide)
 │   ├── My Trips (Upcoming / In Progress / Completed)
 │   │   ├── [Mobile] Trip Card List
 │   │   └── [Tablet] Calendar View + Trip List
 │   ├── Trip Detail (Itinerary + Customer List + Equipment + Seat Map)
 │   ├── Check-in (QR Scan + Manual + Swipe-to-check-in)
 │   ├── Trip Status Update (Start → Day 1 → ... → Complete)
 │   ├── Incident Report (Form + Camera + Severity)
 │   ├── Group Announcement
 │   └── Trip Gallery (Camera + Upload)
 │
 ├── 🎒 Equipment Management (Equipment Officer)
 │   ├── Today's Preparation (Checklist)
 │   ├── Hand Over (Camera + Signature Pad + Confirm)
 │   │   ├── [Mobile] Full-screen Signature
 │   │   └── [Tablet] Inline Signature Panel
 │   ├── Return & Inspect (Before/After Photos + Result + Notes)
 │   ├── Stock Management (Inventory + CRUD + Maintenance)
 │   │   └── [Tablet] Grid View
 │   └── Equipment Report (Charts)
 │
 ├── 💰 Finance
 │   ├── Slip Verification (Swipe Right=Approve / Left=Reject)
 │   │   └── [Tablet] Side-by-side: สลิป | ข้อมูล Booking
 │   ├── Refund Management
 │   ├── Deposit Refund
 │   ├── Expense Management
 │   │   ├── Expense List (Filter)
 │   │   ├── Add Expense (Camera + Gallery upload)
 │   │   ├── Approve Expense
 │   │   └── Reimbursement
 │   └── Financial Report
 │       ├── [Mobile] Summary Cards
 │       └── [Tablet] Charts + DataTable Dashboard
 │
 ├── 📞 Customer Service
 │   ├── Live Chat (Supabase Realtime + Quick Replies)
 │   │   └── [Tablet] Chat List + Chat Window Split
 │   ├── Ticket System (CRUD + Internal Notes)
 │   │   └── [Tablet] List + Detail Split
 │   └── Review Management
 │
 ├── 📝 Content Management
 │   ├── Tour Editor (CRUD + Media Upload)
 │   ├── Banner / Promo
 │   ├── Blog (Rich Text Editor)
 │   │   ├── [Mobile] Simplified Editor
 │   │   └── [Tablet] Full Editor + Preview
 │   └── FAQ
 │
 ├── 🔔 Notification Center
 │   ├── All Notifications (Mark Read/Unread)
 │   ├── Deep Link → Related Screen
 │   └── Filter by Type
 │
 └── 👤 My Profile
     ├── Personal Info + Avatar
     ├── Change Password
     ├── My Schedule / Shift
     ├── Activity Log
     ├── Stats
     ├── Theme (Light / Dark)
     ├── Language (TH / EN)
     └── Logout
```

---

## 4. Offline Mode (สำหรับ Guide ระหว่างทริป)

```
Offline Capabilities:
 │
 ├── ข้อมูลที่แคชไว้ Offline (Hive / Drift)
 │   ├── ข้อมูลทริปปัจจุบัน (itinerary, กำหนดการ)
 │   ├── รายชื่อลูกค้า + ข้อมูลสำคัญ
 │   ├── รายการอุปกรณ์ที่ลูกค้าเช่า
 │   ├── Seat Map ของรถตู้
 │   ├── Voucher / เอกสารที่เกี่ยวข้อง
 │   └── ข้อมูลผู้ติดต่อฉุกเฉิน
 │
 ├── Actions ที่ทำ Offline ได้ (Queue → Sync เมื่อ Online)
 │   ├── เช็คอินลูกค้า
 │   ├── อัพเดตสถานะทริป
 │   ├── บันทึกหมายเหตุ
 │   ├── ถ่ายรูป (เก็บใน local → upload ภายหลัง)
 │   └── บันทึกรายจ่าย (Draft)
 │
 └── Sync Strategy
     ├── Auto-sync เมื่อกลับมา Online
     ├── Conflict Resolution: Server-wins
     ├── แสดง Sync Status Badge (synced / pending / error)
     └── Manual Sync Button
```

---

## 5. Folder Structure

```
staff_app/
 ├── lib/
 │   ├── main.dart
 │   ├── app.dart                              # MaterialApp + Theme + GoRouter
 │   │
 │   ├── core/
 │   │   ├── config/
 │   │   │   ├── app_config.dart               # Environment, Supabase URL/Key
 │   │   │   ├── theme.dart                    # Light/Dark Theme
 │   │   │   └── constants.dart
 │   │   ├── responsive/
 │   │   │   ├── breakpoints.dart              # compact / medium / expanded
 │   │   │   ├── responsive_layout.dart        # ResponsiveLayout widget
 │   │   │   └── responsive_utils.dart         # isTablet, isPhone helpers
 │   │   ├── router/
 │   │   │   ├── app_router.dart               # GoRouter config
 │   │   │   └── role_guard.dart               # Role-based route guards
 │   │   ├── services/
 │   │   │   ├── supabase_service.dart
 │   │   │   ├── auth_service.dart
 │   │   │   ├── fcm_service.dart
 │   │   │   ├── notification_service.dart
 │   │   │   ├── offline_service.dart          # Offline queue + sync
 │   │   │   └── camera_service.dart
 │   │   ├── extensions/
 │   │   └── utils/
 │   │       ├── formatters.dart
 │   │       └── validators.dart
 │   │
 │   ├── features/
 │   │   ├── auth/
 │   │   │   ├── data/auth_repository.dart
 │   │   │   ├── providers/auth_provider.dart
 │   │   │   └── presentation/ (login_screen, widgets/)
 │   │   │
 │   │   ├── dashboard/
 │   │   │   ├── providers/dashboard_provider.dart
 │   │   │   └── presentation/
 │   │   │       ├── dashboard_screen.dart      # Role-based
 │   │   │       └── widgets/ (sales_, guide_, equipment_, finance_, cs_, content_dashboard)
 │   │   │
 │   │   ├── booking/
 │   │   │   ├── data/booking_repository.dart
 │   │   │   ├── providers/booking_provider.dart
 │   │   │   └── presentation/
 │   │   │       ├── booking_list_screen.dart
 │   │   │       ├── booking_detail_screen.dart
 │   │   │       ├── walk_in_booking_screen.dart
 │   │   │       ├── slip_verification_screen.dart
 │   │   │       └── widgets/ (booking_card, booking_data_table, slip_viewer)
 │   │   │
 │   │   ├── trip/
 │   │   │   ├── data/trip_repository.dart
 │   │   │   ├── providers/trip_provider.dart
 │   │   │   └── presentation/
 │   │   │       ├── my_trips_screen.dart
 │   │   │       ├── trip_detail_screen.dart
 │   │   │       ├── check_in_screen.dart
 │   │   │       ├── qr_scanner_screen.dart
 │   │   │       ├── incident_report_screen.dart
 │   │   │       ├── trip_gallery_screen.dart
 │   │   │       ├── seat_map_screen.dart
 │   │   │       └── widgets/ (trip_card, trip_timeline, check_in_progress, seat_map_widget)
 │   │   │
 │   │   ├── equipment/
 │   │   │   ├── data/equipment_repository.dart
 │   │   │   ├── providers/equipment_provider.dart
 │   │   │   └── presentation/
 │   │   │       ├── preparation_screen.dart
 │   │   │       ├── hand_over_screen.dart
 │   │   │       ├── return_inspect_screen.dart
 │   │   │       ├── stock_management_screen.dart
 │   │   │       ├── equipment_report_screen.dart
 │   │   │       └── widgets/ (equipment_checklist, photo_compare, inspection_form, signature_pad)
 │   │   │
 │   │   ├── finance/
 │   │   │   ├── data/finance_repository.dart
 │   │   │   ├── providers/finance_provider.dart
 │   │   │   └── presentation/
 │   │   │       ├── slip_verify_screen.dart
 │   │   │       ├── refund_screen.dart
 │   │   │       ├── deposit_refund_screen.dart
 │   │   │       ├── expense_list_screen.dart
 │   │   │       ├── expense_form_screen.dart
 │   │   │       ├── expense_approval_screen.dart
 │   │   │       ├── reimbursement_screen.dart
 │   │   │       ├── financial_report_screen.dart
 │   │   │       └── widgets/ (slip_swipe_card, expense_card, receipt_upload, report_chart)
 │   │   │
 │   │   ├── chat/
 │   │   │   ├── data/chat_repository.dart
 │   │   │   ├── providers/chat_provider.dart
 │   │   │   └── presentation/ (chat_list_screen, chat_screen, widgets/)
 │   │   │
 │   │   ├── ticket/
 │   │   │   ├── data/ticket_repository.dart
 │   │   │   ├── providers/ticket_provider.dart
 │   │   │   └── presentation/ (ticket_list_screen, ticket_detail_screen, widgets/)
 │   │   │
 │   │   ├── content/
 │   │   │   ├── data/content_repository.dart
 │   │   │   ├── providers/content_provider.dart
 │   │   │   └── presentation/ (tour_editor, blog_editor, banner, faq, widgets/)
 │   │   │
 │   │   ├── notification/
 │   │   │   └── presentation/ (notification_screen)
 │   │   │
 │   │   └── profile/
 │   │       └── presentation/ (profile, schedule, activity_log, settings)
 │   │
 │   ├── shared/
 │   │   ├── models/
 │   │   │   ├── booking_model.dart
 │   │   │   ├── trip_model.dart
 │   │   │   ├── equipment_model.dart
 │   │   │   ├── expense_model.dart
 │   │   │   ├── chat_model.dart
 │   │   │   ├── ticket_model.dart
 │   │   │   └── user_model.dart
 │   │   └── widgets/
 │   │       ├── adaptive_scaffold.dart         # Responsive scaffold
 │   │       ├── adaptive_navigation.dart       # Bottom/Rail/Drawer
 │   │       ├── data_table_widget.dart         # Tablet DataTable
 │   │       ├── empty_state.dart
 │   │       ├── error_widget.dart
 │   │       ├── loading_widget.dart
 │   │       ├── photo_viewer.dart
 │   │       ├── status_badge.dart
 │   │       └── search_bar.dart
 │   │
 │   └── l10n/
 │       ├── app_th.arb
 │       └── app_en.arb
 │
 ├── assets/ (images, icons, fonts)
 ├── test/ (unit, widget, integration)
 ├── android/
 ├── ios/
 ├── pubspec.yaml
 └── analysis_options.yaml
```

---

## 6. Monorepo Strategy (Shared Code กับ Customer App)

```
Monorepo Structure (Recommended):
 │
 ├── packages/
 │   ├── shared_core/              # Shared between Staff & Customer App
 │   │   ├── lib/
 │   │   │   ├── models/           # Shared data models
 │   │   │   ├── services/         # Supabase, FCM, Auth services
 │   │   │   ├── theme/            # Shared theme (แยก brand color)
 │   │   │   ├── utils/            # Formatters, Validators
 │   │   │   └── widgets/          # Shared base widgets
 │   │   └── pubspec.yaml
 │   │
 │   ├── customer_app/             # Customer-facing App
 │   │   ├── lib/
 │   │   └── pubspec.yaml          # depends on shared_core
 │   │
 │   └── staff_app/                # Staff App
 │       ├── lib/
 │       └── pubspec.yaml          # depends on shared_core
 │
 ├── melos.yaml                    # Monorepo management (Melos)
 └── pubspec.yaml                  # Root workspace

Shared Code:
 ├── Data Models (booking, tour, equipment, payment, user)
 ├── Supabase Service (client init, auth, storage)
 ├── FCM Service (token management, notification handling)
 ├── Theme (base colors, typography — แยก accent color ต่อ app)
 ├── Utils (formatters, validators, extensions)
 └── Base Widgets (loading, error, empty state, status badge)

App-specific Code:
 ├── Customer App: booking flow, payment UI, wishlist, review
 └── Staff App: responsive layouts, role-based dashboard, check-in, equipment inspect, expense, chat
```

---

## 7. Deploy

```
Android:
 ├── Google Play Console
 ├── Fastlane (Build + Deploy)
 └── GitHub Actions (CI/CD)

iOS:
 ├── App Store Connect
 ├── Fastlane (Build + Deploy)
 └── GitHub Actions (CI/CD)

Tablet Support:
 ├── Android: ทำงานบน Tablet ทุกยี่ห้อ (Samsung, Huawei, Lenovo, etc.)
 └── iOS: ทำงานบน iPad ทุกรุ่น (iPad, iPad Air, iPad Pro)

Environment:
 ├── SUPABASE_URL
 ├── SUPABASE_ANON_KEY
 ├── GOOGLE_WEB_CLIENT_ID
 └── Firebase config files
```
