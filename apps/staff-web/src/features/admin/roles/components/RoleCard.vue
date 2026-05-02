<script setup lang="ts">
// ============================================================
// RoleCard.vue — Card แสดงข้อมูล Role ใน RoleListPage
// Phase B-3 | Admin Module — Tour Booking System
// ============================================================

import { computed } from 'vue'
import RoleBadge from './RoleBadge.vue'

interface Role {
  id:              string
  name:            string
  description:     string | null
  color:           string
  is_system:       boolean
  is_active:       boolean
  staff_count:     number
  permissions:     string[]    // permission IDs
  permissionCodes: string[]    // permission codes เช่น "bookings.view"
}

interface Props {
  role: Role
}

const props = defineProps<Props>()
const emit  = defineEmits<{
  edit:   [id: string]
  delete: [id: string]
}>()

// สรุป permissions ให้สั้นลง (แสดงแค่ 3 module หลัก)
const permissionSummary = computed(() => {
  const modules = [...new Set(props.role.permissionCodes.map(p => p.split('.')[0]))]
  if (modules.length <= 3) return modules.join(', ')
  return `${modules.slice(0, 3).join(', ')} +${modules.length - 3} อื่น ๆ`
})

const permissionCount = computed(() => props.role.permissions.length)
</script>

<template>
  <div
    class="card bg-base-100 shadow-sm border border-base-200 hover:shadow-md transition-shadow"
    :class="{ 'opacity-60': !role.is_active }"
  >
    <!-- แถบสีด้านซ้าย -->
    <div
      class="absolute left-0 top-0 bottom-0 w-1 rounded-l-2xl"
      :style="{ backgroundColor: role.color }"
    />

    <div class="card-body p-4 pl-5">
      <!-- Header -->
      <div class="flex items-start justify-between gap-2">
        <div class="flex items-center gap-2 flex-wrap">
          <RoleBadge :name="role.name" :color="role.color" size="md" />
          <!-- System / Custom badge -->
          <span
            v-if="role.is_system"
            class="badge badge-ghost badge-sm text-xs"
          >
            System
          </span>
          <span
            v-else
            class="badge badge-outline badge-sm text-xs"
          >
            Custom
          </span>
          <!-- Inactive -->
          <span v-if="!role.is_active" class="badge badge-error badge-sm text-xs">
            ปิดใช้งาน
          </span>
        </div>

        <!-- Actions (เฉพาะ Custom role) -->
        <div v-if="!role.is_system" class="flex gap-1 shrink-0">
          <button
            class="btn btn-ghost btn-xs"
            @click="emit('edit', role.id)"
          >
            แก้ไข
          </button>
          <button
            class="btn btn-ghost btn-xs text-error"
            @click="emit('delete', role.id)"
          >
            ลบ
          </button>
        </div>
        <!-- System role: edit only -->
        <div v-else class="shrink-0">
          <button
            class="btn btn-ghost btn-xs"
            @click="emit('edit', role.id)"
          >
            แก้ไข
          </button>
        </div>
      </div>

      <!-- Description -->
      <p v-if="role.description" class="text-sm text-base-content/60 mt-1">
        {{ role.description }}
      </p>

      <!-- Permission summary -->
      <div class="mt-2 flex items-center gap-2 flex-wrap">
        <span class="text-xs text-base-content/50">
          {{ permissionCount }} permissions:
        </span>
        <span class="text-xs text-base-content/70 font-mono">
          {{ permissionSummary || 'ไม่มี permission' }}
        </span>
      </div>

      <!-- Footer: staff count -->
      <div class="mt-2 pt-2 border-t border-base-200 flex items-center gap-1">
        <svg class="w-3.5 h-3.5 text-base-content/40" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
            d="M17 20h5v-2a3 3 0 00-5.356-1.857M17 20H7m10 0v-2c0-.656-.126-1.283-.356-1.857M7 20H2v-2a3 3 0 015.356-1.857M7 20v-2c0-.656.126-1.283.356-1.857m0 0a5.002 5.002 0 019.288 0M15 7a3 3 0 11-6 0 3 3 0 016 0z"/>
        </svg>
        <span class="text-xs text-base-content/50">
          Staff ที่ใช้ Role นี้:
          <strong class="text-base-content/80">{{ role.staff_count }} คน</strong>
        </span>
      </div>
    </div>
  </div>
</template>

<style scoped>
.card { position: relative; }
</style>
