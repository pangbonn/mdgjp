<script setup lang="ts">
import { computed } from 'vue'
import { usePermission } from '@/composables/usePermission'

/**
 * PermissionGate — ห่อ UI ด้วยเงื่อนไข permission
 *
 * ตัวอย่าง:
 *   <!-- ต้องมี permission เดียว -->
 *   <PermissionGate permission="tours.create">
 *     <button>สร้างทัวร์</button>
 *   </PermissionGate>
 *
 *   <!-- ต้องมีอย่างน้อย 1 จากหลาย permission -->
 *   <PermissionGate :any-of="['bookings.read', 'bookings.read_own']">
 *     <BookingList />
 *   </PermissionGate>
 *
 *   <!-- ต้องมีครบทุก permission -->
 *   <PermissionGate :all-of="['payments.approve', 'payments.reject']">
 *     <SlipActions />
 *   </PermissionGate>
 *
 *   <!-- slot fallback เมื่อไม่มีสิทธิ์ -->
 *   <PermissionGate permission="admin.manage_roles">
 *     <RoleEditor />
 *     <template #fallback>
 *       <p class="text-error">ไม่มีสิทธิ์เข้าถึง</p>
 *     </template>
 *   </PermissionGate>
 */

const props = defineProps<{
  permission?: string
  anyOf?:      string[]
  allOf?:      string[]
}>()

const { can, canAny, canAll } = usePermission()

const allowed = computed(() => {
  if (props.permission) return can(props.permission)
  if (props.anyOf?.length) return canAny(props.anyOf)
  if (props.allOf?.length) return canAll(props.allOf)
  return true
})
</script>

<template>
  <slot v-if="allowed" />
  <slot v-else name="fallback" />
</template>
