# Tour Booking System — Staff Portal (Vue.js + DaisyUI)

> เว็บไซต์สำหรับพนักงาน จัดการการจอง ทริป อุปกรณ์ การเงิน แชท
> Backend: ดู `backend.md`
> Staff App (Mobile/Tablet): ดู `staff-app.md`

---

## 1. Tech Stack

```
┌─────────────────────────────────────────────────────────┐
│              Staff Portal Stack                          │
├─────────────────────────────────────────────────────────┤
│                                                          │
│  Framework:    Vue 3 (Composition API + <script setup>) │
│  Build Tool:   Vite                                      │
│  CSS:          TailwindCSS + DaisyUI                     │
│  Router:       Vue Router 4 (Role-based Guards)          │
│  State:        Pinia                                     │
│  Supabase:     @supabase/supabase-js                     │
│  Realtime:     Supabase Realtime (Chat, สถานะทริป)       │
│  Form:         VeeValidate + Yup                         │
│  Utilities:    @vueuse/core                              │
│  Deploy:       Vercel / Netlify (แยก subdomain)          │
│                                                          │
└─────────────────────────────────────────────────────────┘
```

---

## 2. Staff Roles (ตำแหน่งพนักงาน)

```
Staff Roles
 │
 ├── 🧑‍💼 Sales / ฝ่ายขาย
 │   ├── รับจองทัวร์ให้ลูกค้า (Walk-in / โทรศัพท์)
 │   ├── ให้ข้อมูลทัวร์ / แนะนำแพ็คเกจ
 │   ├── จัดการการจอง (สร้าง/แก้ไข/ยกเลิก)
 │   ├── ตรวจสอบการชำระเงิน + ยืนยันสลิป
 │   └── ดูรายงานยอดขายของตัวเอง
 │
 ├── 🗺️ Tour Guide / ไกด์นำเที่ยว
 │   ├── ดูทริปที่ได้รับมอบหมาย
 │   ├── ดูรายชื่อลูกค้า + ข้อมูลผู้เดินทาง
 │   ├── เช็คอินลูกค้า ณ จุดนัดพบ
 │   ├── อัพเดตสถานะทริป
 │   ├── รายงานปัญหาระหว่างทริป
 │   └── บันทึกรูปภาพกิจกรรม
 │
 ├── 🎒 Equipment Officer / ฝ่ายอุปกรณ์
 │   ├── จัดเตรียมอุปกรณ์ก่อนทริป
 │   ├── ส่งมอบอุปกรณ์ + ถ่ายรูป + ให้ลูกค้าเซ็นรับ
 │   ├── รับคืนอุปกรณ์ + ตรวจสภาพ
 │   ├── จัดการ Stock
 │   └── แจ้งซ่อมบำรุง
 │
 ├── 💰 Finance / ฝ่ายการเงิน
 │   ├── ตรวจสอบ + ยืนยันสลิป
 │   ├── อนุมัติคืนเงิน (Refund) + มัดจำ
 │   ├── อนุมัติรายจ่าย + เบิกคืน
 │   ├── ออกใบเสร็จ / ใบกำกับภาษี
 │   └── ดูรายงานการเงิน
 │
 ├── 📞 Customer Service / ฝ่ายบริการลูกค้า
 │   ├── ตอบแชทลูกค้า (Live Chat)
 │   ├── จัดการข้อร้องเรียน (Ticket System)
 │   ├── ช่วยลูกค้าแก้ไขข้อมูลการจอง
 │   └── ติดตามรีวิวเชิงลบ
 │
 └── 📝 Content / ฝ่ายคอนเทนต์
     ├── สร้าง/แก้ไข ข้อมูลทัวร์ + รูปภาพ
     ├── จัดการโปรโมชั่น / แบนเนอร์
     ├── เขียนบทความ / Blog
     └── จัดการ FAQ
```

---

## 3. Permission Matrix (สิทธิ์การเข้าถึง)

| ฟีเจอร์ | Sales | Guide | Equipment | Finance | CS | Content |
|---------|-------|-------|-----------|---------|-----|---------|
| ดูทัวร์/แพ็คเกจ | R | R | R | R | R | CRUD |
| สร้าง Booking แทนลูกค้า | CRUD | R | R | R | RU | - |
| ดูรายชื่อผู้เดินทาง | R | R (เฉพาะทริปตัวเอง) | R | R | R | - |
| เช็คอินลูกค้า | - | CRUD | - | - | - | - |
| อัพเดตสถานะทริป | - | CRUD | - | - | - | - |
| ส่งมอบ/รับคืนอุปกรณ์ | - | - | CRUD | - | - | - |
| ตรวจสภาพอุปกรณ์ | - | - | CRUD | - | - | - |
| จัดการ Stock อุปกรณ์ | - | - | CRUD | - | - | - |
| ยืนยันการชำระเงิน | R | - | - | CRUD | R | - |
| อนุมัติ Refund | - | - | - | CRUD | - | - |
| อนุมัติคืนมัดจำ | - | - | R | CRUD | - | - |
| ตอบแชทลูกค้า | - | - | - | - | CRUD | - |
| จัดการ Ticket | - | - | - | - | CRUD | - |
| จัดการโปรโมชั่น | - | - | - | - | - | CRUD |
| จัดการเนื้อหา/Blog | - | - | - | - | - | CRUD |
| บันทึกรายจ่าย | CRU | CRU | CRU | CRUD | - | - |
| อนุมัติรายจ่าย | - | - | - | CRUD | - | - |
| จัดการที่นั่งรถตู้ | RU | RU | - | - | RU | - |
| ดูรายงานยอดขาย | R (ตัวเอง) | - | - | R (ทั้งหมด) | - | - |
| ดูรายงานรายจ่าย | - | - | R (ตัวเอง) | R (ทั้งหมด) | - | - |
| ดูรายงานอุปกรณ์ | - | - | R | R | - | - |

> R = Read, CRUD = Create/Read/Update/Delete, - = ไม่มีสิทธิ์

---

## 4. Staff Dashboard

```
Staff Portal — Dashboard
 │
 ├── 📊 ภาพรวม (Overview)
 │   ├── สรุปงานวันนี้ (Today's Tasks)
 │   ├── การจองใหม่ที่ต้องดูแล
 │   ├── ทริปที่กำลังจะออกเดินทาง
 │   ├── Notification / การแจ้งเตือน
 │   └── Quick Actions ตาม Role
 │
 ├── 🗓️ ตารางงาน (My Schedule)
 │   ├── ปฏิทินแสดงทริปที่ได้รับมอบหมาย
 │   ├── กะทำงาน / Shift
 │   ├── วันหยุด / วันลา
 │   └── ดู Schedule ของทีม (หัวหน้า)
 │
 ├── 📋 จัดการการจอง (Booking Management)
 │   ├── รายการจองทั้งหมด (Filter ตามสถานะ/วันที่/ทัวร์)
 │   ├── สร้างการจองใหม่ (Walk-in Booking)
 │   ├── ดูรายละเอียดการจอง
 │   ├── แก้ไขข้อมูลผู้เดินทาง
 │   ├── เปลี่ยนแพ็คเกจ / วันเดินทาง
 │   ├── ยกเลิกการจอง + ระบุเหตุผล
 │   └── พิมพ์ Voucher / เอกสาร
 │
 ├── 🗺️ จัดการทริป (Trip Management) — สำหรับ Guide
 │   ├── ทริปของฉัน (Upcoming / In Progress / Completed)
 │   ├── รายละเอียดทริป
 │   │   ├── ข้อมูลทัวร์ + กำหนดการ
 │   │   ├── รายชื่อลูกค้า + ข้อมูลสำคัญ
 │   │   ├── อุปกรณ์ที่ลูกค้าเช่า
 │   │   └── หมายเหตุจาก Admin / CS
 │   ├── เช็คอินลูกค้า (Scan QR / Manual)
 │   ├── อัพเดตสถานะทริป (Start → Day 1 → ... → Complete)
 │   ├── รายงานปัญหา (Incident Report)
 │   ├── ส่งข้อความถึงลูกค้าทั้งกลุ่ม
 │   └── อัพโหลดรูปภาพกิจกรรม
 │
 ├── 🎒 จัดการอุปกรณ์ (Equipment Management)
 │   ├── รายการอุปกรณ์ที่ต้องจัดเตรียม (แยกตามทริป)
 │   ├── ส่งมอบอุปกรณ์ (ถ่ายรูป + Digital Signature + อัพเดตสถานะ)
 │   ├── รับคืนอุปกรณ์ (ตรวจสภาพ + ถ่ายรูป + ผลตรวจ)
 │   ├── จัดการ Stock (Inventory + เพิ่ม/ลด + แจ้งซ่อม)
 │   └── รายงานอุปกรณ์
 │
 ├── 💰 การเงิน (Finance)
 │   ├── สลิปรอตรวจสอบ (ดูสลิป + ข้อมูล Booking + ยืนยัน/ปฏิเสธ)
 │   ├── คืนเงิน (Refund Management)
 │   ├── คืนมัดจำอุปกรณ์
 │   ├── บันทึกรายจ่าย (Expense Management)
 │   │   ├── เพิ่มรายจ่ายใหม่ (ประเภท, จำนวน, วิธีจ่าย, อัพโหลดหลักฐาน)
 │   │   ├── รายการรายจ่ายทั้งหมด (Filter + Sort + Export)
 │   │   ├── อนุมัติรายจ่าย
 │   │   └── เบิกคืน (Reimbursement)
 │   ├── ออกเอกสาร (ใบเสร็จ / ใบกำกับภาษี)
 │   └── รายงานการเงิน
 │       ├── รายได้-รายจ่าย (รายวัน/สัปดาห์/เดือน)
 │       ├── รายจ่ายแยกตามประเภท (Pie Chart)
 │       ├── กำไร-ขาดทุน ต่อทริป
 │       └── สรุปมัดจำคืน/หัก + เบิกคืน Staff
 │
 ├── 📞 บริการลูกค้า (Customer Service)
 │   ├── Live Chat (รอตอบ / กำลังสนทนา / ประวัติ + Quick Replies)
 │   ├── Ticket System (สร้าง / จัดการ / มอบหมาย / SLA)
 │   ├── ช่วยลูกค้าจัดการ Booking
 │   └── ติดตามรีวิว (ตอบกลับรีวิวเชิงลบ)
 │
 ├── 📝 คอนเทนต์ (Content Management)
 │   ├── จัดการข้อมูลทัวร์ (CRUD + รูปภาพ + วิดีโอ)
 │   ├── แบนเนอร์ / โปรโมชั่น
 │   ├── บทความ / Blog
 │   ├── FAQ
 │   └── Preview ก่อนเผยแพร่
 │
 └── 👤 โปรไฟล์ของฉัน
     ├── ข้อมูลส่วนตัว
     ├── เปลี่ยนรหัสผ่าน
     ├── ประวัติการทำงาน (Activity Log)
     └── สถิติ
```

---

## 5. Staff Notifications

| เหตุการณ์ | แจ้งไปยัง Role | ช่องทาง |
|----------|---------------|---------|
| มี Booking ใหม่ | Sales, CS | Web Push, FCM |
| ลูกค้าอัพโหลดสลิป | Finance | Web Push, FCM |
| มีคำขอยกเลิก Booking | Sales, CS, Finance | Web Push, FCM |
| ทริปออกเดินทางพรุ่งนี้ | Guide, Equipment | Web Push, FCM |
| ลูกค้ายังไม่ชำระเงิน (ใกล้ Deadline) | Sales, CS | Web Push |
| มี Incident Report จาก Guide | Admin, CS | Web Push, FCM, Email |
| อุปกรณ์ถูกส่งคืน รอตรวจ | Equipment | Web Push |
| ผลตรวจอุปกรณ์ รอ Finance อนุมัติ | Finance | Web Push |
| มีแชทใหม่จากลูกค้า | CS | Web Push, FCM |
| มี Ticket ใหม่ / Ticket Escalated | CS, Admin | Web Push, FCM |
| รีวิวเชิงลบ (< 3 ดาว) | CS, Admin | Web Push, Email |
| อุปกรณ์ Stock ใกล้หมด | Equipment, Admin | Web Push |
| มีรายจ่ายรออนุมัติ | Finance, Admin | Web Push |
| รายจ่ายถูกอนุมัติ/ปฏิเสธ | Staff ผู้บันทึก | Web Push, FCM |
| มีคำขอเบิกคืนใหม่ | Finance | Web Push |
| ลูกค้าเลือกที่นั่งรถตู้แล้ว | Guide (ของทริป) | Web Push |

---

## 6. Folder Structure

```
staff-portal/
 ├── src/
 │   ├── components/
 │   │   ├── common/            # Navbar, Sidebar, Breadcrumb, DataTable
 │   │   ├── booking/           # BookingTable, BookingDetail, WalkInForm
 │   │   ├── trip/              # TripCard, CheckInList, IncidentForm, TripTimeline
 │   │   ├── equipment/         # HandOverForm, ReturnForm, StockTable, InspectionForm
 │   │   ├── finance/           # SlipVerifier, RefundApproval, DepositRefund, ExpenseForm
 │   │   ├── chat/              # ChatWindow, ChatList, QuickReplySelector
 │   │   └── ticket/            # TicketList, TicketDetail, TicketForm
 │   ├── composables/
 │   │   ├── useStaffAuth.js    # Login + role-based guard
 │   │   ├── useBookings.js     # CRUD bookings
 │   │   ├── useTrips.js        # trip management, check-in
 │   │   ├── useEquipment.js    # hand over, return, stock
 │   │   ├── useFinance.js      # payment verify, refund, expense
 │   │   ├── useChat.js         # Supabase Realtime chat
 │   │   └── useTickets.js      # ticket CRUD
 │   ├── layouts/
 │   │   └── StaffLayout.vue    # Sidebar + Topbar Layout
 │   ├── pages/
 │   │   ├── DashboardPage.vue
 │   │   ├── SchedulePage.vue
 │   │   ├── booking/
 │   │   ├── trip/
 │   │   ├── equipment/
 │   │   ├── finance/
 │   │   ├── chat/
 │   │   ├── ticket/
 │   │   ├── content/
 │   │   └── profile/
 │   ├── router/
 │   │   └── index.js           # Role-based route guards
 │   ├── stores/
 │   │   ├── staffAuthStore.js
 │   │   ├── bookingStore.js
 │   │   ├── tripStore.js
 │   │   ├── equipmentStore.js
 │   │   ├── financeStore.js
 │   │   └── chatStore.js
 │   └── lib/
 │       ├── supabase.js
 │       ├── permissions.js     # Role-based permission check
 │       └── formatters.js
 ├── tailwind.config.js
 ├── vite.config.js
 └── .env
```

---

## 7. Deploy

```
Deploy:
 ├── Vercel / Netlify (แยก subdomain: staff.yourdomain.com)
 └── Cloudflare Pages

Environment Variables:
 ├── VITE_SUPABASE_URL
 ├── VITE_SUPABASE_ANON_KEY
 └── VITE_APP_URL
```
