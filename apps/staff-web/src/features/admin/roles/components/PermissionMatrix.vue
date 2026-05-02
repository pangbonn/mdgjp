<script setup lang="ts">
// ============================================================
// PermissionMatrix.vue — Checkbox grid แบ่งตาม module
// Phase B-1 | Admin Module — Tour Booking System
//
// ใช้ใน RoleEditorPage:
//   <PermissionMatrix
//     v-model="selectedPermissionIds"
//     :all-permissions="allPermissions"
//   />
// ============================================================

import { computed } from 'vue'

interface Permission {
  id:       string
  code:     string
  name_th:  string
  module:   string
  action:   string
  sort_order: number
}

interface Props {
  modelValue:     string[]     // selected permission IDs
  allPermissions: Permission[]
  readonly?:      boolean      // true = ดูอย่างเดียว (ไม่ให้แก้)
}

const props = defineProps<Props>()
const emit  = defineEmits<{
  'update:modelValue': [ids: string[]]
}>()

// ── Label ภาษาไทยของแต่ละ module ──────────────────────────
const MODULE_LABELS: Record<string, string> = {
  tours:     'ทัวร์ & แพ็คเกจ',
  packages:  'ทัวร์ & แพ็คเกจ',   // merge กับ tours
  bookings:  'การจอง',
  payments:  'การชำระเงิน',
  equipment: 'อุปกรณ์',
  trips:     'ทริป & ไกด์',
  seats:     'ที่นั่ง',
  chat:      'แชท & Ticket',
  tickets:   'แชท & Ticket',      // merge กับ chat
  finance:   'การเงิน',
  content:   'คอนเทนต์ (CMS)',
  reports:   'รายงาน',
  admin:     'Admin',
}

// แสดง module ไหนบ้าง (ลำดับคงที่) — merge tours+packages, chat+tickets
const MODULE_ORDER = [
  'tours', 'bookings', 'payments', 'equipment',
  'trips', 'seats', 'chat', 'finance', 'content', 'reports', 'admin',
]

// จัดกลุ่ม permissions ตาม module (merge packages→tours, tickets→chat)
const grouped = computed(() => {
  const map: Record<string, Permission[]> = {}

  for (const p of props.allPermissions) {
    // merge packages → tours, tickets → chat
    const mod = p.module === 'packages' ? 'tours'
              : p.module === 'tickets'  ? 'chat'
              : p.module

    if (!map[mod]) map[mod] = []
    map[mod].push(p)
  }

  // sort ตาม sort_order ใน แต่ละ module
  for (const mod in map) {
    map[mod]!.sort((a, b) => a.sort_order - b.sort_order)
  }

  return MODULE_ORDER
    .filter(mod => (map[mod]?.length ?? 0) > 0)
    .map(mod => ({
      module: mod,
      label:  MODULE_LABELS[mod] ?? mod,
      permissions: map[mod] ?? [] as Permission[],
    }))
})

// ── Selection helpers ──────────────────────────────────────
const selected = computed(() => new Set(props.modelValue))

function isSelected(id: string): boolean {
  return selected.value.has(id)
}

function isModuleAllSelected(perms: Permission[]): boolean {
  return perms.every(p => selected.value.has(p.id))
}

function isModulePartial(perms: Permission[]): boolean {
  const count = perms.filter(p => selected.value.has(p.id)).length
  return count > 0 && count < perms.length
}

function toggle(id: string) {
  if (props.readonly) return
  const next = new Set(props.modelValue)
  next.has(id) ? next.delete(id) : next.add(id)
  emit('update:modelValue', [...next])
}

function toggleModule(perms: Permission[]) {
  if (props.readonly) return
  const allSelected = isModuleAllSelected(perms)
  const next = new Set(props.modelValue)
  for (const p of perms) {
    allSelected ? next.delete(p.id) : next.add(p.id)
  }
  emit('update:modelValue', [...next])
}

function toggleAll() {
  if (props.readonly) return
  const allIds = props.allPermissions.map(p => p.id)
  const allSelected = allIds.every(id => selected.value.has(id))
  emit('update:modelValue', allSelected ? [] : allIds)
}

const selectedCount  = computed(() => props.modelValue.length)
const totalCount     = computed(() => props.allPermissions.length)
const allSelected    = computed(() => selectedCount.value === totalCount.value)
</script>

<template>
  <div class="space-y-3">
    <!-- Header: Select All + count -->
    <div class="flex items-center justify-between">
      <label class="flex items-center gap-2 cursor-pointer select-none">
        <input
          type="checkbox"
          class="checkbox checkbox-sm checkbox-primary"
          :checked="allSelected"
          :indeterminate="selectedCount > 0 && !allSelected"
          :disabled="readonly"
          @change="toggleAll"
        />
        <span class="text-sm font-medium">เลือกทั้งหมด</span>
      </label>
      <span class="text-sm text-base-content/60">
        เลือกแล้ว
        <strong class="text-primary">{{ selectedCount }}</strong>
        / {{ totalCount }} permission
      </span>
    </div>

    <!-- Module groups -->
    <div
      v-for="group in grouped"
      :key="group.module"
      class="border border-base-200 rounded-xl overflow-hidden"
    >
      <!-- Module header -->
      <div class="bg-base-200/50 px-4 py-2 flex items-center justify-between">
        <label class="flex items-center gap-2 cursor-pointer select-none">
          <input
            type="checkbox"
            class="checkbox checkbox-sm checkbox-primary"
            :checked="isModuleAllSelected(group.permissions)"
            :indeterminate="isModulePartial(group.permissions)"
            :disabled="readonly"
            @change="toggleModule(group.permissions)"
          />
          <span class="text-sm font-semibold">{{ group.label }}</span>
        </label>
        <span class="text-xs text-base-content/50">
          {{ group.permissions.filter(p => isSelected(p.id)).length }}
          / {{ group.permissions.length }}
        </span>
      </div>

      <!-- Permissions grid -->
      <div class="divide-y divide-base-200">
        <label
          v-for="perm in group.permissions"
          :key="perm.id"
          class="flex items-center gap-3 px-4 py-2.5 hover:bg-base-50 transition-colors"
          :class="[
            readonly ? 'cursor-default' : 'cursor-pointer',
            isSelected(perm.id) ? 'bg-primary/5' : '',
          ]"
        >
          <input
            type="checkbox"
            class="checkbox checkbox-sm checkbox-primary shrink-0"
            :checked="isSelected(perm.id)"
            :disabled="readonly"
            @change="toggle(perm.id)"
          />
          <div class="flex-1 min-w-0">
            <span class="text-sm">{{ perm.name_th }}</span>
            <span class="ml-2 text-xs text-base-content/40 font-mono">
              {{ perm.code }}
            </span>
          </div>
        </label>
      </div>
    </div>

    <!-- Empty state -->
    <div
      v-if="!allPermissions.length"
      class="text-center py-8 text-base-content/40"
    >
      ไม่พบ permissions
    </div>
  </div>
</template>
