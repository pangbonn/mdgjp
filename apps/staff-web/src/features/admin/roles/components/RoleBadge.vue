<script setup lang="ts">
// ============================================================
// RoleBadge.vue — Badge สีสำหรับแสดง Role
// Phase B-2 | Admin Module — Tour Booking System
//
// ใช้: ทั่วทั้งระบบที่ต้องแสดง role ของ staff
//   <RoleBadge :name="role.name" :color="role.color" />
//   <RoleBadge name="Admin" color="#EF4444" size="sm" />
// ============================================================

interface Props {
  name:  string
  color: string          // #hex เช่น "#EF4444"
  size?: 'xs' | 'sm' | 'md'
}

const props = withDefaults(defineProps<Props>(), {
  size: 'sm',
})

// แปลง hex → rgba สำหรับ background (opacity 15%)
function hexToRgba(hex: string, alpha: number): string {
  const r = parseInt(hex.slice(1, 3), 16)
  const g = parseInt(hex.slice(3, 5), 16)
  const b = parseInt(hex.slice(5, 7), 16)
  return `rgba(${r}, ${g}, ${b}, ${alpha})`
}

const badgeStyle = {
  backgroundColor: hexToRgba(props.color, 0.15),
  color:           props.color,
  borderColor:     hexToRgba(props.color, 0.3),
}

const sizeClass = {
  xs: 'text-xs px-1.5 py-0.5',
  sm: 'text-xs px-2 py-1',
  md: 'text-sm px-3 py-1',
}
</script>

<template>
  <span
    class="inline-flex items-center gap-1 rounded-full border font-medium"
    :class="sizeClass[size]"
    :style="badgeStyle"
  >
    <!-- จุดสี -->
    <span
      class="rounded-full shrink-0"
      :class="size === 'xs' ? 'w-1.5 h-1.5' : 'w-2 h-2'"
      :style="{ backgroundColor: color }"
    />
    {{ name }}
  </span>
</template>
