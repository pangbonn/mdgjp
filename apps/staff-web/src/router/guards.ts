// ============================================================
// guards.ts — Vue Router Navigation Guards
// Phase A-8 | Admin Module — Tour Booking System
//
// ป้องกัน unauthorized route access ด้วย permission system
// ทำงาน 3 ชั้น:
//   1. ต้อง login ก่อน (requiresAuth)
//   2. ต้องเป็น staff (requiresStaff)
//   3. ต้องมี permission ที่กำหนด (requiresPermission)
//
// วิธีใช้:
//   import { setupGuards } from '@/router/guards'
//   setupGuards(router)
// ============================================================

import type { Router, RouteLocationNormalized } from 'vue-router'
import { useAuthStore }   from '@/stores/authStore'

// ── Route Meta Type Augmentation ─────────────────────────────
// เพิ่ม type ให้ route.meta ใน router ทั้งหมด
declare module 'vue-router' {
  interface RouteMeta {
    public?:             boolean   // true = เข้าได้โดยไม่ต้อง login (login page)
    noLayout?:           boolean   // true = ไม่มี sidebar (print, voucher, callback)
    requiresAuth?:       boolean   // true = ต้อง login
    requiresStaff?:      boolean   // true = ต้องเป็น staff
    requiresPermission?: string    // permission code เช่น 'admin.manage_roles'
    requiresAnyOf?:      string[]  // มีอย่างน้อย 1 permission จากรายการ
  }
}

// ── Setup Guards ─────────────────────────────────────────────
export function setupGuards(router: Router): void {

  router.beforeEach(async (to: RouteLocationNormalized) => {
    const authStore = useAuthStore()

    // ── หน้า public (login) — ผ่านเสมอ ──────────────────────
    if (to.meta.public) return true

    // รอให้ store initialize (ป้องกัน race condition ตอน refresh page)
    if (!authStore.initialized) {
      await authStore.initialize()
    }

    // ── ถ้ายังไม่ login → ไป login page เสมอ ─────────────────
    if (!authStore.isLoggedIn) {
      return { name: 'login', query: { redirect: to.fullPath } }
    }

    // ── Guard 1: ต้องเป็น Staff ──────────────────────────────
    if (to.meta.requiresStaff && !authStore.isStaff) {
      return { name: 'login' }
    }

    // ── Guard 2: ตรวจ Permission เดี่ยว ─────────────────────
    if (to.meta.requiresPermission) {
      const hasPermission = authStore.permissions.includes(to.meta.requiresPermission)
      if (!hasPermission) {
        return { name: 'unauthorized' }
      }
    }

    // ── Guard 3: ตรวจ Any Permission ────────────────────────
    if (to.meta.requiresAnyOf && to.meta.requiresAnyOf.length > 0) {
      const hasAny = to.meta.requiresAnyOf.some(p => authStore.permissions.includes(p))
      if (!hasAny) {
        return { name: 'unauthorized' }
      }
    }

    // ผ่านทุก guard → ไปต่อ
    return true
  })
}
