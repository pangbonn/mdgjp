---
name: project-overview
description: ภาพรวม Tour Booking System (mdgjp) — stack, apps, และโครงสร้างทั้งหมด
metadata:
  type: project
---

Tour Booking System สำหรับบริษัททัวร์ไทย (ชื่อใน Flutter: "Marda Tour", ชื่อใน client-web: "TrekThai")

**Why:** ระบบจองทัวร์ครบวงจรตั้งแต่ลูกค้าจองไปถึงพนักงานจัดการ

**How to apply:** ใช้เป็น context เมื่อถามเรื่อง feature ใดๆ ในโปรเจ็คนี้

## Apps
- `apps/client-web` — เว็บลูกค้า (Nuxt 3 + Vue 3 + Tailwind + Pinia + i18n TH/EN + Supabase)
- `apps/staff-web` — พอร์ทัลพนักงาน (Vue 3 + Vite + DaisyUI + Tailwind + Pinia + Supabase)
- `apps/client-app` — แอปมือถือลูกค้า (Flutter + Supabase + Riverpod + go_router + google_sign_in)

## Backend
- **Supabase** (PostgreSQL + Auth + Storage + Edge Functions)
- 50+ migrations ครอบคลุม: RBAC, tours, packages, bookings, payments, equipment, CS tickets, reviews, guide, notifications, audit logs
- Edge Functions: staff-create, staff-suspend, staff-reset-password, customer-suspend, generate-qr-promptpay, verify-slip, send-email, send-push

## Payment
- PromptPay QR + Bank Transfer
- ตรวจสลิปอัตโนมัติผ่าน Slip2Go API

## Notifications
- Firebase Cloud Messaging (Push) — ยังไม่เปิดใช้ใน Flutter (comment ไว้ใน pubspec.yaml)

## Reference Folders
- `phase-a/`, `phase-b/`, `phase-c/`, `phase-d/`, `sales-module/` — โค้ด reference/source ก่อน merge เข้า apps/
