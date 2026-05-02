<script setup lang="ts">
// ============================================================
// StaffRoleAssigner.vue — Multi-role picker สำหรับ Staff
// Phase C-1 | Admin Module — Tour Booking System
//
// ใช้ใน StaffCreatePage, StaffEditPage:
//   <StaffRoleAssigner
//     v-model="selectedRoleIds"
//     :available-roles="roleStore.roles"
//   />
// ============================================================

import { computed } from 'vue'

interface Role {
  id:        string
  name:      string
  color:     string
  is_system: boolean
  is_active: boolean
}

interface Props {
  modelValue:     string[]   // selected role IDs
  availableRoles: Role[]
  disabled?:      boolean
}

const props = withDefaults(defineProps<Props>(), {
  disabled: false,
})

const emit = defineEmits<{
  'update:modelValue': [ids: string[]]
}>()

// ── Helpers ───────────────────────────────────────────────
function hexToRgba(hex: string, alpha: number): string {
  const r = parseInt(hex.slice(1, 3), 16)
  const g = parseInt(hex.slice(3, 5), 16)
  const b = parseInt(hex.slice(5, 7), 16)
  return `rgba(${r}, ${g}, ${b}, ${alpha})`
}

function isSelected(id: string): boolean {
  return props.modelValue.includes(id)
}

function toggle(id: string) {
  if (props.disabled) return
  const next = new Set(props.modelValue)
  next.has(id) ? next.delete(id) : next.add(id)
  emit('update:modelValue', [...next])
}

// Roles ที่ active เท่านั้น
const activeRoles = computed(() =>
  props.availableRoles.filter(r => r.is_active)
)

// Roles ที่เลือกไว้ (สำหรับ display summary)
const selectedRoles = computed(() =>
  activeRoles.value.filter(r => isSelected(r.id))
)
</script>

<template>
  <div class="space-y-3">

    <!-- Selected roles summary -->
    <div class="min-h-[2.5rem] flex flex-wrap gap-1.5 p-2 rounded-lg border border-base-200 bg-base-50">
      <span
        v-if="!selectedRoles.length"
        class="text-sm text-base-content/40 self-center px-1"
      >
        ยังไม่ได้เลือก Role
      </span>
      <span
        v-for="role in selectedRoles"
        :key="role.id"
        class="inline-flex items-center gap-1 rounded-full px-2.5 py-1 text-xs font-medium border"
        :style="{
          backgroundColor: hexToRgba(role.color, 0.15),
          color:           role.color,
          borderColor:     hexToRgba(role.color, 0.3),
        }"
      >
        <span class="w-1.5 h-1.5 rounded-full" :style="{ backgroundColor: role.color }" />
        {{ role.name }}
        <!-- Remove button -->
        <button
          v-if="!disabled"
          type="button"
          class="ml-0.5 opacity-60 hover:opacity-100 transition-opacity"
          @click="toggle(role.id)"
        >
          ✕
        </button>
      </span>
    </div>

    <!-- Role checkboxes -->
    <div class="grid grid-cols-1 sm:grid-cols-2 gap-1.5">
      <label
        v-for="role in activeRoles"
        :key="role.id"
        class="flex items-center gap-2.5 px-3 py-2 rounded-lg border transition-colors"
        :class="[
          disabled ? 'cursor-default opacity-60' : 'cursor-pointer hover:bg-base-100',
          isSelected(role.id)
            ? 'border-primary/30 bg-primary/5'
            : 'border-base-200 bg-transparent',
        ]"
      >
        <input
          type="checkbox"
          class="checkbox checkbox-sm checkbox-primary shrink-0"
          :checked="isSelected(role.id)"
          :disabled="disabled"
          @change="toggle(role.id)"
        />
        <!-- Role badge -->
        <span
          class="inline-flex items-center gap-1 rounded-full px-2 py-0.5 text-xs font-medium border"
          :style="{
            backgroundColor: hexToRgba(role.color, 0.15),
            color:           role.color,
            borderColor:     hexToRgba(role.color, 0.3),
          }"
        >
          <span class="w-1.5 h-1.5 rounded-full shrink-0" :style="{ backgroundColor: role.color }" />
          {{ role.name }}
        </span>
        <span v-if="role.is_system" class="badge badge-ghost badge-xs">System</span>
      </label>
    </div>

    <!-- Empty state -->
    <p v-if="!activeRoles.length" class="text-sm text-base-content/40 text-center py-3">
      ไม่พบ Role ที่ใช้งานอยู่
    </p>

  </div>
</template>
