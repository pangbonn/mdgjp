import { computed } from 'vue'
import { useAuthStore } from '@/stores/authStore'

/**
 * usePermission — ตรวจ permission ของ user ปัจจุบัน
 *
 * ใช้ใน <script setup>:
 *   const { can, canAny, canAll, hasRole } = usePermission()
 *   if (can('tours.create')) { ... }
 *
 * ใช้ใน template:
 *   <button v-if="can('tours.delete')">ลบ</button>
 */
export function usePermission() {
  const auth = useAuthStore()

  /** มี permission นี้ไหม */
  const can = (permission: string): boolean =>
    auth.permissions.includes(permission)

  /** มีอย่างน้อย 1 permission จากรายการ */
  const canAny = (permissions: string[]): boolean =>
    permissions.some(p => auth.permissions.includes(p))

  /** มีครบทุก permission ในรายการ */
  const canAll = (permissions: string[]): boolean =>
    permissions.every(p => auth.permissions.includes(p))

  /** มี role นี้ไหม (ชื่อ role เช่น 'Admin', 'Tour Manager') */
  const hasRole = (roleName: string): boolean =>
    auth.roles.some(r => r.role_name === roleName)

  /** เป็น Admin หรือเปล่า (Admin มีทุก permission) */
  const isAdmin = computed(() => auth.roles.some(r => r.role_name === 'Admin'))

  return { can, canAny, canAll, hasRole, isAdmin }
}
