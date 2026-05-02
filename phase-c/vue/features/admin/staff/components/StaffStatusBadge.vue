<script setup lang="ts">
// ============================================================
// StaffStatusBadge.vue — Badge แสดงสถานะ Staff
// Phase C-2 | Admin Module — Tour Booking System
//
// ใช้: ทั่วระบบที่ต้องแสดงสถานะ staff
//   <StaffStatusBadge :is-active="staff.is_active" />
//   <StaffStatusBadge :is-active="false" size="sm" />
// ============================================================

interface Props {
  isActive: boolean
  size?:    'xs' | 'sm' | 'md'
}

const props = withDefaults(defineProps<Props>(), {
  size: 'sm',
})

const sizeClass = {
  xs: 'text-xs px-1.5 py-0.5',
  sm: 'text-xs px-2 py-1',
  md: 'text-sm px-3 py-1',
}
</script>

<template>
  <span
    class="inline-flex items-center gap-1 rounded-full font-medium border"
    :class="[
      sizeClass[size],
      isActive
        ? 'bg-success/10 text-success border-success/30'
        : 'bg-error/10 text-error border-error/30',
    ]"
  >
    <span
      class="rounded-full shrink-0"
      :class="[
        size === 'xs' ? 'w-1.5 h-1.5' : 'w-2 h-2',
        isActive ? 'bg-success' : 'bg-error',
      ]"
    />
    {{ isActive ? 'ใช้งาน' : 'ระงับ' }}
  </span>
</template>
