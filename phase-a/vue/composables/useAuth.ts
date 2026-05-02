// ============================================================
// useAuth.ts — Composable สำหรับ Permission Check
// Phase A-7 | Admin Module — Tour Booking System
//
// ใช้ทุก component ที่ต้องตรวจ permission
// Wrap authStore เพื่อให้ API สั้นลง
//
// Usage:
//   const { hasPermission, isAdmin } = useAuth()
//   v-if="hasPermission('bookings.create')"
// ============================================================

import { computed } from 'vue'
import { useAuthStore } from '@/stores/authStore'  // ปรับ path ตาม project

export function useAuth() {
  const authStore = useAuthStore()

  // ── Permission Checks ─────────────────────────────────────

  /**
   * hasPermission(code) — ตรวจ permission เดี่ยว
   * @param code เช่น 'bookings.create', 'admin.manage_roles'
   */
  function hasPermission(code: string): boolean {
    return authStore.permissions.includes(code)
  }

  /**
   * hasAllPermissions(codes) — ต้องมีทุก permission ในรายการ
   * ใช้: ปุ่มที่ต้องการสิทธิ์หลายอย่างพร้อมกัน
   */
  function hasAllPermissions(codes: string[]): boolean {
    return codes.every(code => authStore.permissions.includes(code))
  }

  /**
   * hasAnyPermission(codes) — มีอย่างน้อย 1 permission ในรายการ
   * ใช้: แสดง section ที่ role ใดก็ได้เข้าถึงได้
   */
  function hasAnyPermission(codes: string[]): boolean {
    return codes.some(code => authStore.permissions.includes(code))
  }

  /**
   * hasModuleAccess(module) — ตรวจว่ามี permission ใด ๆ ใน module นั้น
   * ใช้: แสดง/ซ่อน sidebar section ทั้ง module
   * @param module เช่น 'bookings', 'finance', 'admin'
   */
  function hasModuleAccess(module: string): boolean {
    return authStore.permissions.some(p => p.startsWith(`${module}.`))
  }

  // ── Computed Shortcuts ────────────────────────────────────
  // (ไม่ต้อง import permission code ซ้ำในทุก component)

  const isAdmin = computed(() =>
    hasPermission('admin.system_settings')  // Admin มี permission นี้
  )

  const canManageRoles = computed(() =>
    hasPermission('admin.manage_roles')
  )

  const canManageStaff = computed(() =>
    hasPermission('admin.manage_staff')
  )

  const canManageCustomers = computed(() =>
    hasPermission('admin.manage_customers')
  )

  const canViewAuditLog = computed(() =>
    hasPermission('admin.view_audit_log')
  )

  const canManageSettings = computed(() =>
    hasPermission('admin.system_settings')
  )

  // ── User Info (re-export จาก store) ──────────────────────
  const user        = computed(() => authStore.user)
  const profile     = computed(() => authStore.profile)
  const roles       = computed(() => authStore.roles)
  const isLoggedIn  = computed(() => authStore.isLoggedIn)
  const isStaff     = computed(() => authStore.isStaff)
  const displayName = computed(() => authStore.displayName)

  return {
    // Permission functions
    hasPermission,
    hasAllPermissions,
    hasAnyPermission,
    hasModuleAccess,

    // Admin shortcuts
    isAdmin,
    canManageRoles,
    canManageStaff,
    canManageCustomers,
    canViewAuditLog,
    canManageSettings,

    // User info
    user, profile, roles, isLoggedIn, isStaff, displayName,
  }
}
