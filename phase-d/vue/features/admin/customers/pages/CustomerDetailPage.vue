<script setup lang="ts">
// ============================================================
// CustomerDetailPage.vue — หน้าดูรายละเอียดลูกค้า
// Phase D-2 | Admin Module — Tour Booking System
//
// Route: /admin/customers/:id  (name: 'admin-customer-detail')
// ============================================================

import { computed, onMounted, ref } from 'vue'
import { useRoute } from 'vue-router'
import CustomerSuspendModal from '../components/CustomerSuspendModal.vue'
import { useCustomers } from '../composables/useCustomers'
import { useCustomerStore } from '@/stores/customerStore'

const route      = useRoute()
const customerId = computed(() => route.params.id as string)

const customerStore = useCustomerStore()
const {
  toast,
  suspendTarget,
  suspendReason,
  suspendLoading,
  requestSuspend,
  cancelSuspend,
  confirmSuspend,
  activateCustomer,
  goToList,
} = useCustomers()

onMounted(() => customerStore.fetchCustomerDetail(customerId.value))

const customer = computed(() => customerStore.selectedCustomer)
const bookings = computed(() => customerStore.customerBookings)
const loading  = computed(() => customerStore.detailLoading)

// Booking status display
const STATUS_LABELS: Record<string, { label: string; class: string }> = {
  pending:       { label: 'รอยืนยัน',   class: 'badge-warning' },
  confirmed:     { label: 'ยืนยันแล้ว', class: 'badge-success' },
  partially_paid:{ label: 'ชำระบางส่วน',class: 'badge-info' },
  fully_paid:    { label: 'ชำระครบ',    class: 'badge-success' },
  cancelled:     { label: 'ยกเลิก',     class: 'badge-error' },
  completed:     { label: 'เสร็จสิ้น',  class: 'badge-ghost' },
}

function formatDate(iso: string | null) {
  if (!iso) return '—'
  return new Date(iso).toLocaleDateString('th-TH', { year: 'numeric', month: 'short', day: 'numeric' })
}

function formatPrice(n: number) {
  return n.toLocaleString('th-TH', { style: 'currency', currency: 'THB', minimumFractionDigits: 0 })
}

const fullName = computed(() =>
  customer.value ? `${customer.value.first_name_th} ${customer.value.last_name_th}` : ''
)

// Tab
const activeTab = ref<'info' | 'bookings'>('info')
</script>

<template>
  <div class="p-4 md:p-6 max-w-5xl mx-auto space-y-5">

    <!-- Header -->
    <div class="flex items-center gap-3">
      <button class="btn btn-ghost btn-sm" @click="goToList">
        <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M15 19l-7-7 7-7"/>
        </svg>
        กลับ
      </button>
      <div class="flex items-center gap-2">
        <h1 class="text-xl font-bold">{{ fullName || 'ข้อมูลลูกค้า' }}</h1>
        <span
          v-if="customer"
          class="inline-flex items-center gap-1 rounded-full px-2 py-0.5 text-xs font-medium border"
          :class="customer.is_active
            ? 'bg-success/10 text-success border-success/30'
            : 'bg-error/10 text-error border-error/30'"
        >
          <span class="w-1.5 h-1.5 rounded-full" :class="customer.is_active ? 'bg-success' : 'bg-error'" />
          {{ customer.is_active ? 'ใช้งาน' : 'ระงับ' }}
        </span>
      </div>
    </div>

    <!-- Loading -->
    <div v-if="loading" class="space-y-4">
      <div class="card bg-base-100 border border-base-200 p-6">
        <div v-for="i in 4" :key="i" class="skeleton h-4 w-full mb-3" />
      </div>
    </div>

    <!-- Not found -->
    <div v-else-if="!customer" class="text-center py-16 text-base-content/40">
      ไม่พบข้อมูลลูกค้า
    </div>

    <template v-else>
      <!-- Stats row -->
      <div class="stats stats-horizontal shadow border border-base-200 w-full">
        <div class="stat">
          <div class="stat-title">การจองทั้งหมด</div>
          <div class="stat-value text-2xl">{{ customer.booking_count }}</div>
        </div>
        <div class="stat">
          <div class="stat-title">จองล่าสุด</div>
          <div class="stat-value text-lg">{{ formatDate(customer.last_booking_at) }}</div>
        </div>
        <div class="stat">
          <div class="stat-title">สมัครเมื่อ</div>
          <div class="stat-value text-lg">{{ formatDate(customer.created_at) }}</div>
        </div>
      </div>

      <!-- Tabs -->
      <div class="tabs tabs-boxed w-fit">
        <button
          class="tab"
          :class="{ 'tab-active': activeTab === 'info' }"
          @click="activeTab = 'info'"
        >
          ข้อมูลส่วนตัว
        </button>
        <button
          class="tab"
          :class="{ 'tab-active': activeTab === 'bookings' }"
          @click="activeTab = 'bookings'"
        >
          ประวัติการจอง ({{ customer.booking_count }})
        </button>
      </div>

      <!-- Tab: Info -->
      <div v-if="activeTab === 'info'" class="card bg-base-100 border border-base-200">
        <div class="card-body">
          <dl class="grid grid-cols-1 sm:grid-cols-2 gap-x-8 gap-y-4">
            <div>
              <dt class="text-xs text-base-content/50 mb-0.5">ชื่อ-นามสกุล</dt>
              <dd class="font-medium">{{ fullName }}</dd>
            </div>
            <div>
              <dt class="text-xs text-base-content/50 mb-0.5">อีเมล</dt>
              <dd>{{ customer.email }}</dd>
            </div>
            <div>
              <dt class="text-xs text-base-content/50 mb-0.5">เบอร์โทร</dt>
              <dd>{{ customer.phone || '—' }}</dd>
            </div>
            <div>
              <dt class="text-xs text-base-content/50 mb-0.5">โปรไฟล์สมบูรณ์</dt>
              <dd>
                <span
                  class="badge badge-sm"
                  :class="customer.is_profile_complete ? 'badge-success' : 'badge-warning'"
                >
                  {{ customer.is_profile_complete ? 'ครบถ้วน' : 'ไม่ครบถ้วน' }}
                </span>
              </dd>
            </div>
            <div v-if="!customer.is_active">
              <dt class="text-xs text-base-content/50 mb-0.5">ระงับเมื่อ</dt>
              <dd class="text-error">{{ formatDate(customer.deactivated_at) }}</dd>
            </div>
          </dl>

          <!-- Actions -->
          <div class="divider my-2" />
          <div class="flex gap-2">
            <button
              v-if="customer.is_active"
              class="btn btn-outline btn-error btn-sm"
              @click="requestSuspend(customer.id, fullName)"
            >
              ระงับบัญชี
            </button>
            <button
              v-else
              class="btn btn-outline btn-success btn-sm"
              @click="activateCustomer(customer.id, fullName)"
            >
              เปิดใช้งาน
            </button>
          </div>
        </div>
      </div>

      <!-- Tab: Bookings -->
      <div v-if="activeTab === 'bookings'">
        <div v-if="!bookings.length" class="text-center py-10 text-base-content/40 text-sm">
          ยังไม่มีประวัติการจอง
        </div>
        <div v-else class="overflow-x-auto rounded-xl border border-base-200">
          <table class="table table-sm">
            <thead class="bg-base-200/50">
              <tr>
                <th>รหัสจอง</th>
                <th>ทัวร์</th>
                <th>วันเดินทาง</th>
                <th class="text-center">ผู้เดินทาง</th>
                <th class="text-right">ยอด</th>
                <th>สถานะ</th>
                <th>วันที่จอง</th>
              </tr>
            </thead>
            <tbody>
              <tr v-for="booking in bookings" :key="booking.id" class="hover">
                <td class="font-mono text-xs">{{ booking.booking_code }}</td>
                <td>
                  <div class="text-sm font-medium">{{ booking.tour_title }}</div>
                  <div class="text-xs text-base-content/50">{{ booking.package_name }}</div>
                </td>
                <td class="text-sm">{{ formatDate(booking.departure_date) }}</td>
                <td class="text-center text-sm">
                  {{ booking.num_adults }}A
                  <span v-if="booking.num_children"> / {{ booking.num_children }}C</span>
                  <span v-if="booking.num_infants"> / {{ booking.num_infants }}I</span>
                </td>
                <td class="text-right text-sm font-medium">{{ formatPrice(booking.total_price) }}</td>
                <td>
                  <span
                    class="badge badge-sm"
                    :class="STATUS_LABELS[booking.status]?.class ?? 'badge-ghost'"
                  >
                    {{ STATUS_LABELS[booking.status]?.label ?? booking.status }}
                  </span>
                </td>
                <td class="text-xs text-base-content/50">{{ formatDate(booking.created_at) }}</td>
              </tr>
            </tbody>
          </table>
        </div>
      </div>
    </template>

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
