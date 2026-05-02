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
    <div v-if="loading && !logs.length" class="rounded-2xl border border-base-200 shadow-sm overflow-hidden">
      <div class="bg-base-300 px-4 py-3 flex gap-6">
        <div class="skeleton h-3 w-20 rounded" />
        <div class="skeleton h-3 w-28 rounded" />
        <div class="skeleton h-3 w-16 rounded" />
        <div class="skeleton h-3 w-16 rounded" />
        <div class="skeleton h-3 w-24 rounded" />
      </div>
      <div class="divide-y divide-base-200 bg-base-100">
        <div v-for="i in 8" :key="i" class="flex items-center gap-4 px-4 py-3">
          <div class="skeleton h-3 w-32 rounded" />
          <div class="skeleton h-3 w-36 rounded" />
          <div class="skeleton h-5 w-16 rounded-full" />
          <div class="skeleton h-3 w-20 rounded" />
          <div class="skeleton h-3 w-24 rounded ml-auto" />
        </div>
      </div>
    </div>

    <!-- Logs table -->
    <div v-else-if="logs.length" class="rounded-2xl border border-base-200 shadow-sm overflow-x-auto">
      <table class="w-full text-sm">
        <thead>
          <tr class="bg-base-300 text-base-content/70 text-xs font-semibold uppercase tracking-wide">
            <th class="px-3 py-3 w-8"></th>
            <th class="px-4 py-3 text-left whitespace-nowrap">เวลา</th>
            <th class="px-4 py-3 text-left">ผู้ดำเนินการ</th>
            <th class="px-4 py-3 text-left">Action</th>
            <th class="px-4 py-3 text-left hidden md:table-cell">ตาราง</th>
            <th class="px-4 py-3 text-left hidden lg:table-cell">Record ID</th>
          </tr>
        </thead>
        <tbody class="divide-y divide-base-200 bg-base-100">
          <template v-for="log in logs" :key="log.id">
            <!-- Main row -->
            <tr
              class="hover:bg-base-200/40 transition-colors cursor-pointer"
              @click="toggleExpand(log.id)"
            >
              <!-- Expand icon -->
              <td class="px-3 py-3">
                <svg
                  class="w-3.5 h-3.5 text-base-content/30 transition-transform duration-150"
                  :class="{ 'rotate-90': isExpanded(log.id) }"
                  fill="none" stroke="currentColor" viewBox="0 0 24 24"
                >
                  <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M9 5l7 7-7 7"/>
                </svg>
              </td>

              <!-- เวลา -->
              <td class="px-4 py-3 whitespace-nowrap">
                <span class="text-xs text-base-content/60 font-mono">{{ formatDateTime(log.created_at) }}</span>
              </td>

              <!-- ผู้ดำเนินการ -->
              <td class="px-4 py-3">
                <div class="font-medium leading-tight">{{ log.actor_name || 'System' }}</div>
                <div v-if="log.actor_email" class="text-xs text-base-content/40 mt-0.5">{{ log.actor_email }}</div>
              </td>

              <!-- Action -->
              <td class="px-4 py-3">
                <span
                  class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold font-mono"
                  :class="{
                    'bg-success/10 text-success':  log.action === 'INSERT',
                    'bg-warning/10 text-warning':  log.action === 'UPDATE',
                    'bg-error/10   text-error':    log.action === 'DELETE',
                  }"
                >
                  {{ log.action }}
                </span>
              </td>

              <!-- ตาราง -->
              <td class="px-4 py-3 hidden md:table-cell">
                <span class="inline-flex items-center px-2 py-0.5 rounded bg-base-200 text-xs font-mono text-base-content/60">
                  {{ TABLE_LABELS[log.table_name] ?? log.table_name }}
                </span>
              </td>

              <!-- Record ID -->
              <td class="px-4 py-3 hidden lg:table-cell">
                <span class="font-mono text-xs text-base-content/40 max-w-[12rem] block truncate">
                  {{ log.record_id ?? '—' }}
                </span>
              </td>
            </tr>

            <!-- Expanded diff row -->
            <tr v-if="isExpanded(log.id)">
              <td class="px-3 py-2" />
              <td colspan="5" class="px-4 py-4 bg-base-200/30">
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
    <div v-else class="flex flex-col items-center justify-center py-16 text-base-content/40 rounded-2xl border border-base-200">
      <svg class="w-10 h-10 mb-3" fill="none" stroke="currentColor" viewBox="0 0 24 24">
        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="1.5"
          d="M9 12h6m-6 4h6m2 5H7a2 2 0 01-2-2V5a2 2 0 012-2h5.586a1 1 0 01.707.293l5.414 5.414a1 1 0 01.293.707V19a2 2 0 01-2 2z"/>
      </svg>
      <p class="text-sm">ไม่พบ Audit Log ที่ตรงกับ filter</p>
      <button class="btn btn-sm btn-ghost mt-3" @click="resetFilters">ล้าง filter</button>
    </div>

    <!-- Load more -->
    <div v-if="hasMore" class="flex justify-center pt-2">
      <button
        class="btn btn-ghost btn-sm gap-2"
        :class="{ loading }"
        :disabled="loading"
        @click="loadMore"
      >
        <svg v-if="!loading" class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M19 9l-7 7-7-7"/>
        </svg>
        โหลดเพิ่มเติม
      </button>
    </div>

  </div>
</template>
