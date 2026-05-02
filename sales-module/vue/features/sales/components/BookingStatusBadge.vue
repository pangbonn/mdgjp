<script setup lang="ts">
// ============================================================
// BookingStatusBadge.vue — แสดงสถานะการจอง
// Sales Module | Staff Web — Tour Booking System
// ============================================================

defineProps<{
  status: string
  size?:  'xs' | 'sm' | 'md'
}>()

const STATUS_MAP: Record<string, { label: string; cls: string }> = {
  pending:    { label: 'รอชำระเงิน',  cls: 'badge-warning' },
  confirmed:  { label: 'ยืนยันแล้ว',  cls: 'badge-success' },
  cancelled:  { label: 'ยกเลิก',      cls: 'badge-error'   },
  completed:  { label: 'เสร็จสิ้น',   cls: 'badge-neutral' },
  no_show:    { label: 'ไม่มาขึ้น',   cls: 'badge-ghost'   },
}

function info(status: string) {
  return STATUS_MAP[status] ?? { label: status, cls: 'badge-ghost' }
}
</script>

<template>
  <span
    class="badge font-medium"
    :class="[info(status).cls, size === 'xs' ? 'badge-xs' : size === 'md' ? 'badge-md' : 'badge-sm']"
  >
    {{ info(status).label }}
  </span>
</template>
