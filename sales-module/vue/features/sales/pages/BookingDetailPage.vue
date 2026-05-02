<script setup lang="ts">
// ============================================================
// BookingDetailPage.vue — รายละเอียดการจอง + จัดการ Payment
// Sales Module | Staff Web — Tour Booking System
//
// Route: /sales/bookings/:id  (name: 'booking-detail')
// ============================================================

import { ref, computed, onMounted } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import BookingStatusBadge from '../components/BookingStatusBadge.vue'
import { useBookingStore } from '@/stores/bookingStore'
import { usePayment } from '../composables/usePayment'

const route  = useRoute()
const router = useRouter()

const bookingStore = useBookingStore()
const bookingId    = route.params.id as string

const booking      = computed(() => bookingStore.selectedBooking)
const bookingRef   = computed(() => booking.value?.booking_ref ?? '')
const pageLoading  = ref(true)

// Payment composable (inits with bookingId + bookingRef for storage path)
const {
  payments, bankAccounts, loading: paymentLoading, saving: paymentSaving,
  toast,
  qrPaymentId, qrImageUrl, qrExpiry, openQR, closeQR,
  slipFile, slipPreviewUrl, uploadingSlip, onSlipFileChange, uploadSlip, clearSlip,
  verifyTarget, rejectDialog, rejectReason, verifying,
  openVerify, closeVerify, verifySlip, approvePayment, rejectPayment,
  paymentStatusInfo, formatPrice, formatDateTime,
  init: initPayment,
} = usePayment(bookingId, bookingRef.value)

// Tab state
type Tab = 'info' | 'payment' | 'travelers'
const activeTab = ref<Tab>('info')

onMounted(async () => {
  await bookingStore.fetchBookingById(bookingId)
  if (booking.value) {
    // Re-init payment with correct bookingRef now that we have it
    await initPayment()
  }
  pageLoading.value = false
})

function formatDate(iso: string | null) {
  if (!iso) return '—'
  return new Date(iso).toLocaleDateString('th-TH', { year: 'numeric', month: 'short', day: 'numeric' })
}

function formatDateLong(iso: string | null) {
  if (!iso) return '—'
  return new Date(iso).toLocaleString('th-TH', {
    year: 'numeric', month: 'short', day: 'numeric',
    hour: '2-digit', minute: '2-digit',
  })
}

const approveNotes = ref('')
</script>

<template>
  <div class="p-4 md:p-6 max-w-5xl mx-auto space-y-5">

    <!-- Back button -->
    <button class="btn btn-ghost btn-sm" @click="router.back()">← กลับ</button>

    <!-- Loading -->
    <div v-if="pageLoading" class="space-y-3">
      <div class="skeleton h-24 w-full rounded-xl" />
      <div class="skeleton h-64 w-full rounded-xl" />
    </div>

    <template v-else-if="booking">

      <!-- Header card -->
      <div class="card bg-base-100 border border-base-200">
        <div class="card-body p-4 gap-2">
          <div class="flex items-start justify-between gap-3">
            <div>
              <div class="flex items-center gap-2 flex-wrap">
                <h1 class="text-lg font-bold font-mono">{{ booking.booking_ref }}</h1>
                <BookingStatusBadge :status="booking.status" />
                <span v-if="booking.is_walkin" class="badge badge-xs badge-info badge-outline">Walk-in</span>
              </div>
              <p class="text-sm text-base-content/60 mt-0.5">
                {{ booking.tour_title_th }} · {{ booking.package_name }}
              </p>
            </div>
            <div class="text-right shrink-0">
              <div class="text-xl font-bold text-primary">{{ formatPrice(booking.total_price) }}</div>
              <div class="text-xs text-base-content/50">เดินทาง {{ formatDate(booking.departure_date) }}</div>
            </div>
          </div>
        </div>
      </div>

      <!-- Tabs -->
      <div class="tabs tabs-boxed">
        <button class="tab" :class="{ 'tab-active': activeTab === 'info' }"      @click="activeTab = 'info'">ข้อมูลการจอง</button>
        <button class="tab" :class="{ 'tab-active': activeTab === 'payment' }"   @click="activeTab = 'payment'">การชำระเงิน</button>
        <button class="tab" :class="{ 'tab-active': activeTab === 'travelers' }" @click="activeTab = 'travelers'">ผู้เดินทาง</button>
      </div>

      <!-- ── Tab: ข้อมูลการจอง ──────────────────────────────── -->
      <div v-if="activeTab === 'info'" class="card bg-base-100 border border-base-200">
        <div class="card-body gap-4">
          <h2 class="card-title text-base">ข้อมูลลูกค้า</h2>

          <div class="grid grid-cols-1 sm:grid-cols-2 gap-4 text-sm">
            <div>
              <div class="text-xs text-base-content/50 mb-0.5">ชื่อลูกค้า</div>
              <div class="font-medium">{{ booking.customer_name ?? '—' }}</div>
            </div>
            <div>
              <div class="text-xs text-base-content/50 mb-0.5">Email</div>
              <div>{{ booking.customer_email ?? '—' }}</div>
            </div>
            <div>
              <div class="text-xs text-base-content/50 mb-0.5">เบอร์โทร</div>
              <div>{{ booking.customer_phone ?? '—' }}</div>
            </div>
            <div>
              <div class="text-xs text-base-content/50 mb-0.5">จำนวนผู้เดินทาง</div>
              <div>{{ booking.total_travelers }} คน</div>
            </div>
            <div v-if="booking.notes" class="sm:col-span-2">
              <div class="text-xs text-base-content/50 mb-0.5">หมายเหตุ</div>
              <div class="text-base-content/80">{{ booking.notes }}</div>
            </div>
            <div>
              <div class="text-xs text-base-content/50 mb-0.5">วันที่สร้าง</div>
              <div>{{ formatDateLong(booking.created_at) }}</div>
            </div>
            <div v-if="booking.is_walkin">
              <div class="text-xs text-base-content/50 mb-0.5">จองโดยเจ้าหน้าที่</div>
              <div class="text-info font-medium">{{ booking.staff_name ?? 'Staff' }}</div>
            </div>
          </div>
        </div>
      </div>

      <!-- ── Tab: การชำระเงิน ───────────────────────────────── -->
      <div v-if="activeTab === 'payment'" class="space-y-4">

        <div v-if="paymentLoading" class="space-y-2">
          <div v-for="i in 3" :key="i" class="skeleton h-16 w-full rounded-lg" />
        </div>

        <!-- Bank accounts info -->
        <div v-if="bankAccounts.length" class="card bg-base-100 border border-base-200">
          <div class="card-body p-4 gap-2">
            <h3 class="font-semibold text-sm">บัญชีธนาคาร</h3>
            <div class="grid grid-cols-1 sm:grid-cols-2 gap-2">
              <div
                v-for="ba in bankAccounts"
                :key="ba.id"
                class="text-sm bg-base-200/50 rounded-lg p-2"
              >
                <div class="font-medium">{{ ba.bank_name }}</div>
                <div class="text-xs text-base-content/60">{{ ba.account_name }}</div>
                <div class="font-mono text-xs">{{ ba.account_no }}</div>
                <div v-if="ba.prompt_pay_no" class="text-xs text-primary">PromptPay: {{ ba.prompt_pay_no }}</div>
              </div>
            </div>
          </div>
        </div>

        <!-- Payment list -->
        <div v-for="p in payments" :key="p.id" class="card bg-base-100 border border-base-200">
          <div class="card-body p-4 gap-3">

            <!-- Payment header -->
            <div class="flex items-center justify-between gap-2">
              <div>
                <div class="flex items-center gap-2">
                  <span class="font-bold text-base text-primary">{{ formatPrice(p.amount) }}</span>
                  <span class="badge badge-sm" :class="paymentStatusInfo(p.status).cls">
                    {{ paymentStatusInfo(p.status).label }}
                  </span>
                </div>
                <div class="text-xs text-base-content/50">
                  {{ p.payment_method === 'bank_transfer' ? 'โอนธนาคาร'
                   : p.payment_method === 'promptpay'    ? 'PromptPay'
                   : p.payment_method === 'cash'         ? 'เงินสด'
                   : p.payment_method }}
                </div>
              </div>
              <div class="text-xs text-base-content/50 text-right">
                <div v-if="p.due_date">ครบกำหนด: {{ formatDate(p.due_date) }}</div>
                <div v-if="p.paid_at">ชำระเมื่อ: {{ formatDateLong(p.paid_at) }}</div>
              </div>
            </div>

            <!-- Slip preview -->
            <div v-if="p.slip_url" class="flex items-center gap-2">
              <a :href="p.slip_url" target="_blank">
                <img :src="p.slip_url" class="h-16 w-16 object-cover rounded-lg border" />
              </a>
              <div class="text-xs text-base-content/50">
                <div>อัปโหลด {{ formatDateLong(p.slip_uploaded_at) }}</div>
                <div v-if="p.verifier_name">ตรวจโดย: {{ p.verifier_name }}</div>
                <div v-if="p.reject_reason" class="text-error">เหตุผล: {{ p.reject_reason }}</div>
              </div>
            </div>

            <!-- Actions -->
            <div class="flex flex-wrap gap-2">

              <!-- Generate QR (for promptpay / pending) -->
              <button
                v-if="p.payment_method === 'promptpay' && p.status === 'pending'"
                class="btn btn-sm btn-outline"
                :class="{ loading: paymentSaving }"
                @click="openQR(p.id)"
              >
                สร้าง QR PromptPay
              </button>

              <!-- Upload slip (if pending/rejected) -->
              <label
                v-if="['pending', 'rejected'].includes(p.status)"
                class="btn btn-sm btn-outline cursor-pointer"
              >
                อัปโหลดสลิป
                <input type="file" class="hidden" accept="image/*" @change="onSlipFileChange" />
              </label>

              <!-- Staff: Verify slip -->
              <button
                v-if="p.status === 'verifying' || p.status === 'pending_review'"
                class="btn btn-sm btn-warning"
                @click="openVerify(p)"
              >
                ตรวจสลิป
              </button>

            </div>

            <!-- Slip upload preview (before submit) -->
            <div v-if="slipFile && slipPreviewUrl" class="flex items-center gap-3 mt-1">
              <img :src="slipPreviewUrl" class="h-20 w-20 object-cover rounded-lg border" />
              <div class="space-y-1">
                <div class="text-xs text-base-content/60">{{ slipFile.name }}</div>
                <div class="flex gap-2">
                  <button
                    class="btn btn-primary btn-xs"
                    :class="{ loading: uploadingSlip }"
                    :disabled="uploadingSlip"
                    @click="uploadSlip(p.id)"
                  >
                    ส่งสลิป
                  </button>
                  <button class="btn btn-ghost btn-xs" @click="clearSlip">ยกเลิก</button>
                </div>
              </div>
            </div>

          </div>
        </div>

        <!-- Empty payments -->
        <div v-if="!paymentLoading && !payments.length" class="text-center py-8 text-base-content/40 text-sm">
          ยังไม่มีรายการชำระเงิน
        </div>

      </div>

      <!-- ── Tab: ผู้เดินทาง ─────────────────────────────────── -->
      <div v-if="activeTab === 'travelers'" class="card bg-base-100 border border-base-200">
        <div class="card-body gap-4">
          <h2 class="card-title text-base">ผู้เดินทาง</h2>

          <div v-if="!booking.travelers?.length" class="text-sm text-base-content/50 italic">
            ไม่มีข้อมูลผู้เดินทาง
          </div>

          <div v-else class="overflow-x-auto">
            <table class="table table-sm">
              <thead>
                <tr>
                  <th>#</th>
                  <th>ชื่อ-นามสกุล (ไทย)</th>
                  <th>ชื่อ-นามสกุล (EN)</th>
                  <th>ประเภท</th>
                  <th>พาสปอร์ต</th>
                  <th>หมดอายุ</th>
                </tr>
              </thead>
              <tbody>
                <tr v-for="(t, i) in booking.travelers" :key="t.id ?? i">
                  <td>{{ i + 1 }}</td>
                  <td>{{ t.title }} {{ t.first_name_th }} {{ t.last_name_th }}</td>
                  <td class="font-mono text-xs">{{ t.first_name_en }} {{ t.last_name_en }}</td>
                  <td>
                    <span class="badge badge-xs badge-outline">
                      {{ t.traveler_type === 'adult' ? 'ผู้ใหญ่' : t.traveler_type === 'child' ? 'เด็ก' : 'ทารก' }}
                    </span>
                  </td>
                  <td class="font-mono text-xs">{{ t.passport_no ?? '—' }}</td>
                  <td class="text-xs">{{ t.passport_expiry ? formatDate(t.passport_expiry) : '—' }}</td>
                </tr>
              </tbody>
            </table>
          </div>
        </div>
      </div>

    </template>

    <!-- Not found -->
    <div v-else-if="!pageLoading" class="text-center py-16 text-base-content/40">
      <p>ไม่พบข้อมูลการจอง</p>
      <button class="btn btn-sm btn-ghost mt-3" @click="router.back()">กลับ</button>
    </div>

    <!-- ── QR Dialog ───────────────────────────────────────── -->
    <dialog class="modal" :open="!!qrPaymentId">
      <div class="modal-box text-center space-y-4">
        <h3 class="font-bold">QR PromptPay</h3>
        <img v-if="qrImageUrl" :src="qrImageUrl" class="mx-auto w-56 h-56 rounded-xl" />
        <p v-if="qrExpiry" class="text-xs text-base-content/50">
          หมดอายุ {{ formatDateTime(qrExpiry) }}
        </p>
        <div class="modal-action justify-center">
          <button class="btn btn-ghost" @click="closeQR">ปิด</button>
        </div>
      </div>
      <div class="modal-backdrop" @click="closeQR" />
    </dialog>

    <!-- ── Verify Slip Dialog ─────────────────────────────── -->
    <dialog class="modal" :open="!!verifyTarget">
      <div class="modal-box space-y-4">
        <h3 class="font-bold">ตรวจสอบสลิป</h3>

        <div v-if="verifyTarget?.slip_url">
          <img :src="verifyTarget.slip_url" class="w-full max-h-64 object-contain rounded-xl border" />
        </div>

        <div class="text-sm">
          <span class="font-medium">จำนวน:</span> {{ verifyTarget ? formatPrice(verifyTarget.amount) : '' }}
        </div>

        <!-- Approve notes -->
        <div class="form-control">
          <label class="label py-0"><span class="label-text text-xs">หมายเหตุ (ถ้ามี)</span></label>
          <input v-model="approveNotes" type="text" class="input input-bordered input-sm" placeholder="..." />
        </div>

        <!-- Reject reason (toggle) -->
        <div v-if="rejectDialog" class="form-control">
          <label class="label py-0"><span class="label-text text-xs text-error">เหตุผลปฏิเสธ <span class="text-error">*</span></span></label>
          <textarea
            v-model="rejectReason"
            class="textarea textarea-bordered textarea-sm"
            rows="2"
            placeholder="ระบุเหตุผล..."
          />
        </div>

        <div class="modal-action flex-col sm:flex-row gap-2">
          <!-- Auto verify -->
          <button
            class="btn btn-outline btn-sm"
            :class="{ loading: verifying }"
            :disabled="verifying"
            @click="verifySlip"
          >
            ตรวจอัตโนมัติ (Slip2Go)
          </button>
          <div class="flex gap-2 ml-auto">
            <button
              v-if="!rejectDialog"
              class="btn btn-error btn-sm btn-outline"
              @click="rejectDialog = true"
            >
              ปฏิเสธ
            </button>
            <button
              v-else
              class="btn btn-error btn-sm"
              :disabled="!rejectReason.trim()"
              @click="rejectPayment"
            >
              ยืนยันปฏิเสธ
            </button>
            <button class="btn btn-success btn-sm" @click="approvePayment(approveNotes || undefined)">
              อนุมัติ
            </button>
          </div>
        </div>

        <button class="btn btn-ghost btn-xs absolute top-2 right-2" @click="closeVerify">✕</button>
      </div>
      <div class="modal-backdrop" @click="closeVerify" />
    </dialog>

    <!-- Toast -->
    <div v-if="toast" class="toast toast-top toast-end z-50">
      <div class="alert shadow-lg" :class="toast.type === 'success' ? 'alert-success' : 'alert-error'">
        <span>{{ toast.message }}</span>
      </div>
    </div>

  </div>
</template>
