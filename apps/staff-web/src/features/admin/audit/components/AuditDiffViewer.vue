<script setup lang="ts">
// ============================================================
// AuditDiffViewer.vue — แสดง JSON diff ระหว่าง old/new data
// Phase D-6 | Admin Module — Tour Booking System
//
// ใช้ใน AuditLogPage (expandable row detail):
//   <AuditDiffViewer :old-data="log.old_data" :new-data="log.new_data" />
// ============================================================

import { computed } from 'vue'

interface Props {
  oldData: Record<string, any> | null
  newData: Record<string, any> | null
  action:  'INSERT' | 'UPDATE' | 'DELETE'
}

const props = defineProps<Props>()

// รวม keys ทั้งหมดจาก old และ new
const allKeys = computed(() => {
  const keys = new Set<string>()
  if (props.oldData) Object.keys(props.oldData).forEach(k => keys.add(k))
  if (props.newData) Object.keys(props.newData).forEach(k => keys.add(k))
  // ข้าม timestamp เพื่อ noise reduction
  keys.delete('updated_at')
  keys.delete('created_at')
  return [...keys].sort()
})

interface DiffRow {
  key:      string
  oldVal:   string
  newVal:   string
  changed:  boolean
}

const diffRows = computed((): DiffRow[] => {
  return allKeys.value.map(key => {
    const oldVal = props.oldData?.[key]
    const newVal = props.newData?.[key]
    const oldStr = oldVal === undefined ? '—' : JSON.stringify(oldVal)
    const newStr = newVal === undefined ? '—' : JSON.stringify(newVal)
    return {
      key,
      oldVal: oldStr,
      newVal: newStr,
      changed: oldStr !== newStr,
    }
  })
})

// สำหรับ INSERT — แสดงแค่ new data
// สำหรับ DELETE — แสดงแค่ old data
// สำหรับ UPDATE — แสดง diff
const isInsert = computed(() => props.action === 'INSERT')
const isDelete = computed(() => props.action === 'DELETE')
</script>

<template>
  <div class="text-xs font-mono">
    <!-- INSERT: แสดง new data ทั้งหมด -->
    <template v-if="isInsert && newData">
      <div
        v-for="row in diffRows"
        :key="row.key"
        class="flex gap-2 py-0.5 bg-success/5 px-2 rounded"
      >
        <span class="text-success font-bold w-4 shrink-0">+</span>
        <span class="text-base-content/60 shrink-0 w-36 truncate">{{ row.key }}</span>
        <span class="text-success break-all">{{ row.newVal }}</span>
      </div>
    </template>

    <!-- DELETE: แสดง old data ทั้งหมด -->
    <template v-else-if="isDelete && oldData">
      <div
        v-for="row in diffRows"
        :key="row.key"
        class="flex gap-2 py-0.5 bg-error/5 px-2 rounded"
      >
        <span class="text-error font-bold w-4 shrink-0">−</span>
        <span class="text-base-content/60 shrink-0 w-36 truncate">{{ row.key }}</span>
        <span class="text-error line-through break-all">{{ row.oldVal }}</span>
      </div>
    </template>

    <!-- UPDATE: แสดงเฉพาะ field ที่เปลี่ยน -->
    <template v-else>
      <div v-if="!diffRows.some(r => r.changed)" class="text-base-content/40 italic px-2 py-1">
        ไม่พบการเปลี่ยนแปลง
      </div>
      <template v-for="row in diffRows" :key="row.key">
        <div v-if="row.changed" class="mb-1">
          <div class="text-base-content/50 px-2 py-0.5">{{ row.key }}</div>
          <div class="flex gap-2 py-0.5 bg-error/5 px-2 rounded">
            <span class="text-error font-bold w-4 shrink-0">−</span>
            <span class="text-error line-through break-all">{{ row.oldVal }}</span>
          </div>
          <div class="flex gap-2 py-0.5 bg-success/5 px-2 rounded">
            <span class="text-success font-bold w-4 shrink-0">+</span>
            <span class="text-success break-all">{{ row.newVal }}</span>
          </div>
        </div>
      </template>
    </template>
  </div>
</template>
