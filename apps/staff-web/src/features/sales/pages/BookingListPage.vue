<script setup lang="ts">
// ============================================================
// BookingListPage.vue — รายการจองทั้งหมด
// Sales Module | Staff Web — Tour Booking System
//
// Route: /sales/bookings  (name: 'booking-list')
// ============================================================

import { onMounted } from 'vue'
import BookingStatusBadge from '../components/BookingStatusBadge.vue'
import { useBookings } from '../composables/useBookings'

const {
  bookings, loading, saving,
  filters, stats,
  toast, cancelTarget, cancelReason,
  applyFilters, resetFilters,
  requestCancel, dismissCancel, confirmCancel,
  goToDetail, goToCreate,
  init,
} = useBookings()

onMounted(() => init())

function formatDate(iso: string | null) {
  if (!iso) return '—'
  return new Date(iso).toLocaleDateString('th-TH', { year: 'numeric', month: 'short', day: 'numeric' })
}

function formatPrice(n: number) {
  return n.toLocaleString('th-TH', { style: 'currency', currency: 'THB', minimumFractionDigits: 0 })
}
</script>

<template>
  <div class="p-4 md:p-6 max-w-7xl mx-auto space-y-5">

    <!-- Header -->
    <div class="flex items-center justify-between">
      <div>
        <h1 class="text-xl font-bold">รายการจอง</h1>
        <p class="text-sm text-base-content/50 mt-0.5">จัดการการจองและการชำระเงิน</p>
      </div>
      <button class="btn btn-primary btn-sm" @click="goToCreate">
        + จองใหม่ (Walk-in)
      </button>
    </div>

    <!-- Stats cards -->
    <div class="grid grid-cols-2 sm:grid-cols-4 gap-3">
      <div class="stat bg-base-100 border border-base-200 rounded-xl p-3">
        <div class="stat-title text-xs">ทั้งหมด</div>
        <div class="stat-value text-xl">{{ stats.total }}</div>
      </div>
      <div class="stat bg-base-100 border border-base-200 rounded-xl p-3">
        <div class="stat-title text-xs">รอชำระ</div>
        <div class="stat-value text-xl text-warning">{{ stats.pending }}</div>
      </div>
      <div class="stat bg-base-100 border border-base-200 rounded-xl p-3">
        <div class="stat-title text-xs">ยืนยันแล้ว</div>
        <div class="stat-value text-xl text-success">{{ stats.confirmed }}</div>
      </div>
      <div class="stat bg-base-100 border border-base-200 rounded-xl p-3">
        <div class="stat-title text-xs">Walk-in</div>
        <div class="stat-value text-xl text-info">{{ stats.walkin }}</div>
      </div>
    </div>

    <!-- Filters -->
    <div class="card bg-base-100 border border-base-200">
      <div class="card-body py-3 gap-3">
        <div class="flex flex-wrap gap-2 items-end">

          <div class="form-control">
            <label class="label py-0"><span class="label-text text-xs">สถานะ</span></label>
            <select v-model="filters.status" class="select select-bordered select-sm">
              <option value="">ทุกสถานะ</option>
              <option value="pending">รอชำระ</option>
              <option value="confirmed">ยืนยันแล้ว</option>
              <option value="cancelled">ยกเลิก</option>
              <option value="completed">เสร็จสิ้น</option>
              <option value="no_show">ไม่มาขึ้น</option>
            </select>
          </div>

          <div class="form-control">
            <label class="label py-0"><span class="label-text text-xs">ตั้งแต่วันที่</span></label>
            <input v-model="filters.date_from" type="date" class="input input-bordered input-sm" />
          </div>

          <div class="form-control">
            <label class="label py-0"><span class="label-text text-xs">ถึงวันที่</span></label>
            <input v-model="filters.date_to" type="date" class="input input-bordered input-sm" />
          </div>

          <div class="form-control flex-1 min-w-[180px]">
            <label class="label py-0"><span class="label-text text-xs">ค้นหา (ชื่อ / เลขที่จอง)</span></label>
            <input
              v-model="filters.search"
              type="text"
              class="input input-bordered input-sm"
              placeholder="ค้นหา..."
              @keyup.enter="applyFilters"
            />
          </div>

          <div class="flex gap-2 pb-0.5">
            <button class="btn btn-primary btn-sm" @click="applyFilters">ค้นหา</button>
            <button class="btn btn-ghost btn-sm" @click="resetFilters">รีเซ็ต</button>
          </div>
        </div>
      </div>
    </div>

    <!-- Loading -->
    <div v-if="loading && !bookings.length" class="space-y-2">
      <div v-for="i in 6" :key="i" class="skeleton h-14 w-full rounded-lg" />
    </div>

    <!-- Table -->
    <div v-else-if="bookings.length" class="overflow-x-auto rounded-xl border border-base-200">
      <table class="table table-sm">
        <thead class="bg-base-200/50">
          <tr>
            <th>เลขที่จอง</th>
            <th>ลูกค้า</th>
            <th>ทัวร์ / Package</th>
            <th>เดินทาง</th>
            <th>จำนวน</th>
            <th>ราคารวม</th>
            <th>สถานะ</th>
            <th></th>
          </tr>
        </thead>
        <tbody>
          <tr
            v-for="b in bookings"
            :key="b.id"
            class="hover cursor-pointer"
            @click="goToDetail(b.id)"
          >
            <td>
              <span class="font-mono text-xs">{{ b.booking_code }}</span>
              <div v-if="!!b.created_by" class="badge badge-xs badge-info badge-outline ml-1">Walk-in</div>
            </td>
            <td>
              <div class="text-sm font-medium">{{ b.customer_name ?? '—' }}</div>
              <div class="text-xs text-base-content/40">{{ b.customer_email }}</div>
            </td>
            <td>
              <div class="text-sm truncate max-w-[150px]">{{ b.tour_title_th }}</div>
              <div class="text-xs text-base-content/40 truncate max-w-[150px]">{{ b.package_name }}</div>
            </td>
            <td class="text-xs text-base-content/70 whitespace-nowrap">
              {{ formatDate(b.departure_date) }}
            </td>
            <td class="text-center">{{ b.num_adults + b.num_children + b.num_infants }}</td>
            <td class="font-medium">{{ formatPrice(b.total_price) }}</td>
            <td>
              <BookingStatusBadge :status="b.status" />
            </td>
            <td @click.stop>
              <button
                v-if="b.status !== 'cancelled' && b.status !== 'completed'"
                class="btn btn-ghost btn-xs text-error"
                @click="requestCancel(b.id, b.booking_code)"
              >
                ยกเลิก
              </button>
            </td>
          </tr>
        </tbody>
      </table>
    </div>

    <!-- Empty -->
    <div v-else class="text-center py-16 text-base-content/40">
      <p class="text-sm">ไม่พบรายการจอง</p>
      <button class="btn btn-sm btn-ghost mt-3" @click="resetFilters">ล้าง filter</button>
    </div>

    <!-- Cancel confirm dialog -->
    <dialog class="modal" :open="!!cancelTarget">
      <div class="modal-box">
        <h3 class="font-bold text-base">ยืนยันยกเลิกการจอง</h3>
        <p class="text-sm text-base-content/70 mt-2">
          เลขที่จอง <span class="font-mono font-medium">{{ cancelTarget?.ref }}</span>
        </p>
        <div class="form-control mt-4">
          <label class="label py-0"><span class="label-text">เหตุผล (ถ้ามี)</span></label>
          <textarea
            v-model="cancelReason"
            class="textarea textarea-bordered textarea-sm"
            rows="2"
            placeholder="ระบุเหตุผล..."
          />
        </div>
        <div class="modal-action">
          <button class="btn btn-ghost btn-sm" @click="dismissCancel">ยกเลิก</button>
          <button
            class="btn btn-error btn-sm"
            :class="{ loading: saving }"
            :disabled="saving"
            @click="confirmCancel"
          >
            ยืนยันยกเลิก
          </button>
        </div>
      </div>
      <div class="modal-backdrop" @click="dismissCancel" />
    </dialog>

    <!-- Toast -->
    <div v-if="toast" class="toast toast-top toast-end z-50">
      <div class="alert shadow-lg" :class="toast.type === 'success' ? 'alert-success' : 'alert-error'">
        <span>{{ toast.message }}</span>
      </div>
    </div>

  </div>
</template>
