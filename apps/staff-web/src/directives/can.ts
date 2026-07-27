import type { Directive, DirectiveBinding } from 'vue'
import { useAuthStore } from '@/stores/authStore'

/**
 * v-can directive — ซ่อน/แสดง element ตาม permission
 *
 * ตัวอย่าง:
 *   <button v-can="'tours.delete'">ลบทัวร์</button>
 *   <div v-can.any="['bookings.read', 'bookings.read_own']">...</div>
 *   <div v-can.all="['payments.approve', 'payments.reject']">...</div>
 *
 * modifiers:
 *   (ไม่มี)    → ต้องมี permission เดียวที่ระบุ
 *   .any       → มีอย่างน้อย 1 (ใช้ร่วมกับ array)
 *   .all       → ต้องมีครบทุกอัน (ใช้ร่วมกับ array)
 *   .hide      → ใช้ visibility:hidden แทน display:none (ยังกิน space อยู่)
 */
export const vCan: Directive<HTMLElement, string | string[]> = {
  mounted(el, binding) {
    applyPermission(el, binding)
  },
  updated(el, binding) {
    applyPermission(el, binding)
  },
}

function applyPermission(
  el: HTMLElement,
  binding: DirectiveBinding<string | string[]>
) {
  const auth        = useAuthStore()
  const permissions = auth.permissions
  const useHide     = !!binding.modifiers['hide']

  let allowed: boolean

  if (Array.isArray(binding.value)) {
    allowed = !!binding.modifiers['all']
      ? binding.value.every(p => permissions.includes(p))
      : binding.value.some(p => permissions.includes(p))
  } else {
    allowed = permissions.includes(binding.value)
  }

  if (useHide) {
    el.style.visibility = allowed ? '' : 'hidden'
  } else {
    el.style.display = allowed ? '' : 'none'
  }
}
