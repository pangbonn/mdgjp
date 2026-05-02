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

    // รอให้ store initialize (ป้องกัน race condition ตอน refresh page)
    if (!authStore.initialized) {
      await authStore.initialize()
    }

    // ── Guard 1: ต้อง Login ─────────────────────────────────
    if (to.meta.requiresAuth && !authStore.isLoggedIn) {
      return {
        name: 'login',
        query: { redirect: to.fullPath }  // redirect กลับหลัง login
      }
    }

    // ── Guard 2: ต้องเป็น Staff ─────────────────────────────
    if (to.meta.requiresStaff && !authStore.isStaff) {
      return { name: '403' }  // ลูกค้าทั่วไปเข้า staff area ไม่ได้
    }

    // ── Guard 3: ตรวจ Permission เดี่ยว ─────────────────────
    if (to.meta.requiresPermission) {
      const hasPermission = authStore.permissions.includes(to.meta.requiresPermission)
      if (!hasPermission) {
        return { name: '403' }
      }
    }

    // ── Guard 4: ตรวจ Any Permission ────────────────────────
    if (to.meta.requiresAnyOf && to.meta.requiresAnyOf.length > 0) {
      const hasAny = to.meta.requiresAnyOf.some(p => authStore.permissions.includes(p))
      if (!hasAny) {
        return { name: '403' }
      }
    }

    // ผ่านทุก guard → ไปต่อ
    return true
  })
}

// ── Admin Routes Definition ───────────────────────────────────
// คัดลอกไปใส่ใน router/index.ts หรือ router/admin.routes.ts
export const adminRoutes = [
  {
    path: '/admin',
    component: () => import('@/layouts/AdminLayout.vue'),
    meta: { requiresAuth: true, requiresStaff: true },
    children: [

      // ── Role Management ──────────────────────────────────
      {
        path: 'roles',
        name: 'admin-role-list',
        component: () => import('@/features/admin/roles/pages/RoleListPage.vue'),
        meta: { requiresPermission: 'admin.manage_roles' }
      },
      {
        path: 'roles/create',
        name: 'admin-role-create',
        component: () => import('@/features/admin/roles/pages/RoleEditorPage.vue'),
        meta: { requiresPermission: 'admin.manage_roles' }
      },
      {
        path: 'roles/:id/edit',
        name: 'admin-role-edit',
        component: () => import('@/features/admin/roles/pages/RoleEditorPage.vue'),
        meta: { requiresPermission: 'admin.manage_roles' }
      },

      // ── Staff Management ─────────────────────────────────
      {
        path: 'staff',
        name: 'admin-staff-list',
        component: () => import('@/features/admin/staff/pages/StaffListPage.vue'),
        meta: { requiresPermission: 'admin.manage_staff' }
      },
      {
        path: 'staff/create',
        name: 'admin-staff-create',
        component: () => import('@/features/admin/staff/pages/StaffCreatePage.vue'),
        meta: { requiresPermission: 'admin.manage_staff' }
      },
      {
        path: 'staff/:id/edit',
        name: 'admin-staff-edit',
        component: () => import('@/features/admin/staff/pages/StaffEditPage.vue'),
        meta: { requiresPermission: 'admin.manage_staff' }
      },

      // ── Customer Management ──────────────────────────────
      {
        path: 'customers',
        name: 'admin-customer-list',
        component: () => import('@/features/admin/customers/pages/CustomerListPage.vue'),
        meta: { requiresPermission: 'admin.manage_customers' }
      },
      {
        path: 'customers/:id',
        name: 'admin-customer-detail',
        component: () => import('@/features/admin/customers/pages/CustomerDetailPage.vue'),
        meta: { requiresPermission: 'admin.manage_customers' }
      },

      // ── Audit Log ────────────────────────────────────────
      {
        path: 'audit',
        name: 'admin-audit',
        component: () => import('@/features/admin/audit/pages/AuditLogPage.vue'),
        meta: { requiresPermission: 'admin.view_audit_log' }
      },

      // ── System Settings ──────────────────────────────────
      {
        path: 'settings',
        name: 'admin-settings',
        component: () => import('@/features/admin/settings/pages/SystemSettingsPage.vue'),
        meta: { requiresPermission: 'admin.system_settings' }
      },
    ]
  },

  // ── Error Pages ───────────────────────────────────────────
  {
    path: '/403',
    name: '403',
    component: () => import('@/pages/ForbiddenPage.vue'),
  },
]
