<script setup lang="ts">
// ============================================================
// CustomerListPage.vue — หน้าหลัก Customer Management
// Phase D-1 | Admin Module — Tour Booking System
//
// Route: /admin/customers  (name: 'admin-customers')
// ============================================================

import { onMounted } from 'vue'
import CustomerSuspendModal from '../components/CustomerSuspendModal.vue'
import { useCustomers } from '../composables/useCustomers'

const {
  loading,
  filteredCustomers,
  searchQuery,
  filterStatus,
  toast,
  suspendTarget,
  suspendReason,
  suspendLoading,
  requestSuspend,
  cancelSuspend,
  confirmSuspend,
  activateCustomer,
  goToDetail,
  init,
} = useCustomers()

onMounted(() => init())

function fullName(c: { first_name_th: string; last_name_th: string }) {
  return `${c.first_name_th} ${c.last_name_th}`
}

function formatDate(iso: string | null) {
  if (!iso) return '—'
  return new Date(iso).toLocaleDateString('th-TH', {
    year: 'numeric', month: 'short', day: 'numeric'
  })
}
</script>

<template>
  <div class="p-4 md:p-6 max-w-6xl mx-auto space-y-5">

    <!-- Page header -->
    <div>
      <h1 class="text-xl font-bold">จัดการลูกค้า</h1>
      <p class="text-sm text-base-content/50 mt-0.5">ดูข้อมูลและจัดการบัญชีลูกค้า</p>
    </div>

    <!-- Stats cards -->
    <div class="stats stats-horizontal shadow border border-base-200 w-full">
      <div class="stat">
        <div class="stat-title">ลูกค้าทั้งหมด</div>
        <div class="stat-value text-2xl">{{ filteredCustomers.length }}</div>
      </div>
      <div class="stat">
        <div class="stat-title">บัญชีใช้งาน</div>
        <div class="stat-value text-2xl text-success">
          {{ filteredCustomers.filter(c => c.is_active).length }}
        </div>
      </div>
      <div class="stat">
        <div class="stat-title">บัญชีระงับ</div>
        <div class="stat-value text-2xl text-error">
          {{ filteredCustomers.filter(c => !c.is_active).length }}
        </div>
      </div>
    </div>

    <!-- Search + filter -->
    <div class="flex flex-wrap gap-2">
      <label class="input input-bordered input-sm flex items-center gap-2 flex-1 min-w-48">
        <svg class="w-4 h-4 text-base-content/40 shrink-0" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
            d="M21 21l-4.35-4.35M17 11A6 6 0 115 11a6 6 0 0112 0z"/>
        </svg>
        <input v-model="searchQuery" type="text" placeholder="ค้นหาชื่อ, อีเมล, เบอร์..." class="grow" />
      </label>
      <select v-model="filterStatus" class="select select-bordered select-sm">
        <option value="all">ทุกสถานะ</option>
        <option value="active">ใช้งาน</option>
        <option value="suspended">ระงับ</option>
      </select>
    </div>

    <!-- Loading skeleton -->
    <div v-if="loading" class="overflow-x-auto">
      <table class="table table-sm">
        <tbody>
          <tr v-for="i in 6" :key="i">
            <td><div class="skeleton h-4 w-36" /></td>
            <td><div class="skeleton h-4 w-48" /></td>
            <td><div class="skeleton h-4 w-12" /></td>
            <td><div class="skeleton h-4 w-20" /></td>
            <td><div class="skeleton h-4 w-16" /></td>
          </tr>
        </tbody>
      </table>
    </div>

    <!-- Customer Table -->
    <div v-else-if="filteredCustomers.length" class="overflow-x-auto rounded-xl border border-base-200">
      <table class="table table-sm">
        <thead class="bg-base-200/50">
          <tr>
            <th>ลูกค้า</th>
            <th>ติดต่อ</th>
            <th class="text-center">การจอง</th>
            <th>จองล่าสุด</th>
            <th>สมัครเมื่อ</th>
            <th>สถานะ</th>
            <th class="text-right">จัดการ</th>
          </tr>
        </thead>
        <tbody>
          <tr
            v-for="customer in filteredCustomers"
            :key="customer.id"
            class="hover cursor-pointer"
            :class="{ 'opacity-60': !customer.is_active }"
            @click="goToDetail(customer.id)"
          >
            <!-- ชื่อ -->
            <td>
              <div class="flex items-center gap-2">
                <div class="avatar placeholder shrink-0">
                  <div class="bg-neutral text-neutral-content rounded-full w-8">
                    <span class="text-xs">{{ customer.first_name_th.charAt(0) }}</span>
                  </div>
                </div>
                <span class="font-medium text-sm">{{ fullName(customer) }}</span>
              </div>
            </td>

            <!-- ติดต่อ -->
            <td>
              <div class="text-sm">{{ customer.email }}</div>
              <div v-if="customer.phone" class="text-xs text-base-content/50">{{ customer.phone }}</div>
            </td>

            <!-- การจอง -->
            <td class="text-center">
              <span class="badge badge-ghost badge-sm">{{ customer.booking_count }}</span>
            </td>

            <!-- จองล่าสุด -->
            <td class="text-sm text-base-content/60">
              {{ formatDate(customer.last_booking_at) }}
            </td>

            <!-- สมัครเมื่อ -->
            <td class="text-sm text-base-content/60">
              {{ formatDate(customer.created_at) }}
            </td>

            <!-- สถานะ -->
            <td>
              <span
                class="inline-flex items-center gap-1 rounded-full px-2 py-0.5 text-xs font-medium border"
                :class="customer.is_active
                  ? 'bg-success/10 text-success border-success/30'
                  : 'bg-error/10 text-error border-error/30'"
              >
                <span class="w-1.5 h-1.5 rounded-full" :class="customer.is_active ? 'bg-success' : 'bg-error'" />
                {{ customer.is_active ? 'ใช้งาน' : 'ระงับ' }}
              </span>
            </td>

            <!-- Actions -->
            <td class="text-right" @click.stop>
              <div class="flex justify-end gap-1">
                <button class="btn btn-ghost btn-xs" @click="goToDetail(customer.id)">
                  ดูข้อมูล
                </button>
                <button
                  v-if="customer.is_active"
                  class="btn btn-ghost btn-xs text-error"
                  @click="requestSuspend(customer.id, fullName(customer))"
                >
                  ระงับ
                </button>
                <button
                  v-else
                  class="btn btn-ghost btn-xs text-success"
                  @click="activateCustomer(customer.id, fullName(customer))"
                >
                  เปิดใช้
                </button>
              </div>
            </td>
          </tr>
        </tbody>
      </table>
    </div>

    <!-- Empty state -->
    <div v-else class="flex flex-col items-center justify-center py-16 text-base-content/40">
      <svg class="w-12 h-12 mb-3" fill="none" stroke="currentColor" viewBox="0 0 24 24">
        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="1.5"
          d="M17 20h5v-2a3 3 0 00-5.356-1.857M17 20H7m10 0v-2c0-.656-.126-1.283-.356-1.857
             M7 20H2v-2a3 3 0 015.356-1.857M7 20v-2c0-.656.126-1.283.356-1.857
             m0 0a5.002 5.002 0 019.288 0M15 7a3 3 0 11-6 0 3 3 0 016 0z"/>
      </svg>
      <p class="text-sm">{{ searchQuery ? 'ไม่พบลูกค้าที่ค้นหา' : 'ยังไม่มีลูกค้า' }}</p>
    </div>

    <!-- Suspend Modal -->
    <CustomerSuspendModal
      :target="suspendTarget"
      :reason="suspendReason"
      :loading="suspendLoading"
      @update:reason="suspendReason = $event"
      @confirm="confirmSuspend"
      @cancel="cancelSuspend"
    />

    <!-- Toast -->
    <div v-if="toast" class="toast toast-top toast-end z-50">
      <div class="alert shadow-lg" :class="toast.type === 'success' ? 'alert-success' : 'alert-error'">
        <span>{{ toast.message }}</span>
      </div>
    </div>

  </div>
</template>
