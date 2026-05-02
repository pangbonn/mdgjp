<script setup lang="ts">
// ============================================================
// AuditLogPage.vue — หน้า Audit Log
// Phase D-7 | Admin Module — Tour Booking System
//
// Route: /admin/audit  (name: 'admin-audit')
// ============================================================

import { onMounted } from 'vue'
import AuditDiffViewer from '../components/AuditDiffViewer.vue'
import { useAuditLog } from '../composables/useAuditLog'

const {
  logs,
  loading,
  hasMore,
  totalCount,
  AUDITABLE_TABLES,
  filters,
  applyFilters,
  resetFilters,
  loadMore,
  toggleExpand,
  isExpanded,
  actionStyle,
  init,
} = useAuditLog()

onMounted(() => init())

function formatDateTime(iso: string) {
  return new Date(iso).toLocaleString('th-TH', {
    year:   'numeric',
    month:  'short',
    day:    'numeric',
    hour:   '2-digit',
    minute: '2-digit',
    second: '2-digit',
  })
}

const TABLE_LABELS: Record<string, string> = {
  roles:            'Roles',
  user_roles:       'User Roles',
  system_settings:  'Settings',
  tours:            'Tours',
  packages:         'Packages',
  bookings:         'Bookings',
  payments:         'Payments',
  refund_requests:  'Refund',
}
</script>

<template>
  <div class="p-4 md:p-6 max-w-7xl mx-auto space-y-5">

    <!-- Header -->
    <div class="flex items-center justify-between">
      <div>
        <h1 class="text-xl font-bold">Audit Log</h1>
        <p class="text-sm text-base-content/50 mt-0.5">
          ประวัติการเปลี่ยนแปลงข้อมูลในระบบ
          <span class="font-medium text-base-content/70">({{ totalCount.toLocaleString() }} รายการ)</span>
        </p>
      </div>
    </div>

    <!-- Filters -->
    <div class="card bg-base-100 border border-base-200">
      <div class="card-body py-3 gap-3">
        <div class="flex flex-wrap gap-2 items-end">
          <!-- Table filter -->
          <div class="form-control">
            <label class="label py-0"><span class="label-text text-xs">ตาราง</span></label>
            <select v-model="filters.table_name" class="select select-bordered select-sm">
              <option value="">ทุกตาราง</option>
              <option v-for="t in AUDITABLE_TABLES" :key="t" :value="t">
                {{ TABLE_LABELS[t] ?? t }}
              </option>
            </select>
          </div>

          <!-- Action filter -->
          <div class="form-control">
            <label class="label py-0"><span class="label-text text-xs">Action</span></label>
            <select v-model="filters.action" class="select select-bordered select-sm">
              <option value="">ทุก Action</option>
              <option value="INSERT">INSERT</option>
              <option value="UPDATE">UPDATE</option>
              <option value="DELETE">DELETE</option>
            </select>
          </div>

          <!-- Date from -->
          <div class="form-control">
            <label class="label py-0"><span class="label-text text-xs">ตั้งแต่วันที่</span></label>
            <input v-model="filters.date_from" type="date" class="input input-bordered input-sm" />
          </div>

          <!-- Date to -->
          <div class="form-control">
            <label class="label py-0"><span class="label-text text-xs">ถึงวันที่</span></label>
            <input v-model="filters.date_to" type="date" class="input input-bordered input-sm" />
          </div>

          <!-- Buttons -->
          <div class="flex gap-2">
            <button class="btn btn-primary btn-sm" @click="applyFilters">
              ค้นหา
            </button>
            <button class="btn btn-ghost btn-sm" @click="resetFilters">
              รีเซ็ต
            </button>
          </div>
        </div>
      </div>
    </div>

    <!-- Loading skeleton -->
    <div v-if="loading && !logs.length" class="space-y-2">
      <div v-for="i in 8" :key="i" class="skeleton h-12 w-full rounded-lg" />
    </div>

    <!-- Logs table -->
    <div v-else-if="logs.length" class="overflow-x-auto rounded-xl border border-base-200">
      <table class="table table-sm">
        <thead class="bg-base-200/50">
          <tr>
            <th class="w-8"></th>
            <th>เวลา</th>
            <th>ผู้ดำเนินการ</th>
            <th>Action</th>
            <th>ตาราง</th>
            <th>Record ID</th>
          </tr>
        </thead>
        <tbody>
          <template v-for="log in logs" :key="log.id">
            <!-- Main row -->
            <tr
              class="hover cursor-pointer"
              @click="toggleExpand(log.id)"
            >
              <!-- Expand icon -->
              <td>
                <svg
                  class="w-3.5 h-3.5 text-base-content/40 transition-transform"
                  :class="{ 'rotate-90': isExpanded(log.id) }"
                  fill="none" stroke="currentColor" viewBox="0 0 24 24"
                >
                  <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M9 5l7 7-7 7"/>
                </svg>
              </td>

              <!-- เวลา -->
              <td class="text-xs text-base-content/70 whitespace-nowrap">
                {{ formatDateTime(log.created_at) }}
              </td>

              <!-- ผู้ดำเนินการ -->
              <td>
                <div class="text-sm">{{ log.actor_name || 'System' }}</div>
                <div v-if="log.actor_email" class="text-xs text-base-content/40">{{ log.actor_email }}</div>
              </td>

              <!-- Action -->
              <td>
                <span class="badge badge-sm font-mono" :class="actionStyle(log.action)">
                  {{ log.action }}
                </span>
              </td>

              <!-- ตาราง -->
              <td class="font-mono text-xs text-base-content/70">
                {{ TABLE_LABELS[log.table_name] ?? log.table_name }}
              </td>

              <!-- Record ID -->
              <td class="font-mono text-xs text-base-content/50 max-w-[10rem] truncate">
                {{ log.record_id ?? '—' }}
              </td>
            </tr>

            <!-- Expanded diff row -->
            <tr v-if="isExpanded(log.id)">
              <td />
              <td colspan="5" class="bg-base-50 py-3">
                <AuditDiffViewer
                  :old-data="log.old_data"
                  :new-data="log.new_data"
                  :action="log.action"
                />
              </td>
            </tr>
          </template>
        </tbody>
      </table>
    </div>

    <!-- Empty state -->
    <div v-else class="text-center py-16 text-base-content/40">
      <p class="text-sm">ไม่พบ Audit Log ที่ตรงกับ filter</p>
      <button class="btn btn-sm btn-ghost mt-3" @click="resetFilters">ล้าง filter</button>
    </div>

    <!-- Load more -->
    <div v-if="hasMore" class="flex justify-center">
      <button
        class="btn btn-ghost btn-sm"
        :class="{ loading }"
        :disabled="loading"
        @click="loadMore"
      >
        โหลดเพิ่มเติม
      </button>
    </div>

  </div>
</template>
