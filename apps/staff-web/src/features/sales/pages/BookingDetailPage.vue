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
import TravelerForm from '../components/TravelerForm.vue'
import { useBookingStore, type Traveler } from '@/stores/bookingStore'
import { useAuthStore } from '@/stores/authStore'
import { useMasterDataStore } from '@/stores/masterDataStore'
import { usePayment } from '../composables/usePayment'
import { supabase } from '@/lib/supabase'

const route  = useRoute()
const router = useRouter()

const bookingStore = useBookingStore()
const auth         = useAuthStore()
const masterData   = useMasterDataStore()
const bookingId    = route.params.id as string
const canAdmin     = computed(() => auth.permissions.includes('bookings.update'))

const booking      = computed(() => bookingStore.selectedBooking)
const bookingRef   = computed(() => booking.value?.booking_code ?? '')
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
  bookingStore.selectedBooking = null  // reset stale data
  masterData.ensureLoaded()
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

// ── Internal Notes ────────────────────────────────────────
const editingNotes = ref(false)
const notesText    = ref('')
const notesSaving  = ref(false)

function startEditNotes() {
  notesText.value    = booking.value?.internal_notes ?? ''
  editingNotes.value = true
}

async function saveNotes() {
  notesSaving.value = true
  try {
    await bookingStore.updateInternalNotes(bookingId, notesText.value)
    editingNotes.value = false
  } finally {
    notesSaving.value = false
  }
}

// ── Status management ─────────────────────────────────────
const statusSaving = ref(false)

async function setBookingStatus(status: string) {
  statusSaving.value = true
  try {
    await bookingStore.updateBookingStatus(bookingId, status)
  } finally {
    statusSaving.value = false
  }
}

// ── Traveler management ───────────────────────────────────
const emptyTraveler = (): Omit<Traveler, 'id' | 'booking_id'> => ({
  title: 'นาย', first_name_th: '', last_name_th: '',
  first_name_en: '', last_name_en: '', gender: 'male',
  date_of_birth: '', age_type: 'adult',
  id_card_number: '', passport_number: '',
  phone: '', email: '',
  special_food: '', food_allergy_detail: '',
  emergency_contact_name: '', emergency_contact_phone: '',
})

// Edit existing traveler
const editTarget  = ref<Traveler | null>(null)
const editForm    = ref(emptyTraveler())
const editError   = ref('')

function openEdit(t: Traveler) {
  editTarget.value = t
  editForm.value   = { ...t } as any
  editError.value  = ''
}

async function submitEdit() {
  if (!editForm.value.first_name_th.trim()) { editError.value = 'กรุณาระบุชื่อ'; return }
  editError.value = ''
  try {
    await bookingStore.updateTraveler(editTarget.value!.id!, editForm.value)
    editTarget.value = null
  } catch (e: any) {
    editError.value = e.message ?? 'เกิดข้อผิดพลาด'
  }
}

// Delete traveler
const deleteTarget = ref<Traveler | null>(null)

async function confirmDelete() {
  await bookingStore.deleteTraveler(deleteTarget.value!.id!)
  deleteTarget.value = null
}

// Add new traveler
const showAddModal = ref(false)
const addForm      = ref(emptyTraveler())
const addError     = ref('')

function openAdd() {
  addForm.value  = emptyTraveler()
  addError.value = ''
  showAddModal.value = true
}

async function submitAdd() {
  if (!addForm.value.first_name_th.trim()) { addError.value = 'กรุณาระบุชื่อ'; return }
  addError.value = ''
  try {
    await bookingStore.addTraveler(bookingId, addForm.value)
    showAddModal.value = false
  } catch (e: any) {
    addError.value = e.message ?? 'เกิดข้อผิดพลาด'
  }
}

// ── Cancel Booking + Auto Refund ──────────────────────────
const showCancelModal    = ref(false)
const cancelReason       = ref('')
const cancelRefundAmt    = ref(0)
const cancelBankName     = ref('')
const cancelAccountNo    = ref('')
const cancelAccountName  = ref('')
const cancelPromptpay    = ref('')
const cancelling         = ref(false)
const cancelError        = ref('')

const paidPayments = computed(() =>
  payments.value.filter(p => ['success', 'auto_approved'].includes(p.status))
)
const totalPaid = computed(() =>
  paidPayments.value.reduce((sum, p) => sum + p.amount, 0)
)

function openCancel() {
  cancelReason.value      = ''
  cancelRefundAmt.value   = totalPaid.value
  cancelBankName.value    = ''
  cancelAccountNo.value   = ''
  cancelAccountName.value = ''
  cancelPromptpay.value   = ''
  cancelError.value       = ''
  showCancelModal.value   = true
}

async function confirmCancel() {
  if (!cancelReason.value.trim()) { cancelError.value = 'กรุณาระบุเหตุผลการยกเลิก'; return }

  cancelling.value  = true
  cancelError.value = ''
  try {
    // 1. ยกเลิกการจอง
    await bookingStore.cancelBooking(bookingId, cancelReason.value, auth.user?.id ?? undefined)

    // 2. สร้าง refund_request ถ้ามียอดที่ชำระแล้ว
    if (cancelRefundAmt.value > 0 && paidPayments.value.length > 0) {
      const firstPaid = paidPayments.value[0]!
      const { error: rErr } = await supabase.from('refund_requests').insert({
        booking_id:        bookingId,
        payment_id:        firstPaid.id,
        refund_type:       'booking_cancel',
        original_amount:   totalPaid.value,
        refund_amount:     cancelRefundAmt.value,
        refund_percentage: totalPaid.value > 0
          ? Math.round((cancelRefundAmt.value / totalPaid.value) * 100)
          : null,
        reason:            cancelReason.value,
        status:            'pending',
        bank_account_info: {
          bank_name:      cancelBankName.value    || undefined,
          account_number: cancelAccountNo.value   || undefined,
          account_name:   cancelAccountName.value || undefined,
          promptpay_id:   cancelPromptpay.value   || undefined,
        },
      })
      if (rErr) throw rErr
    }

    showCancelModal.value = false
    await bookingStore.fetchBookingById(bookingId)
    toast.value = { type: 'success', message: 'ยกเลิกการจองเรียบร้อย' }
    setTimeout(() => { toast.value = null }, 3500)
  } catch (e: any) {
    cancelError.value = e.message ?? 'เกิดข้อผิดพลาด'
  } finally {
    cancelling.value = false
  }
}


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

    <!-- Error / Not found -->
    <div v-else-if="!booking" class="card bg-base-100 border border-base-200 p-8 text-center">
      <div class="text-4xl mb-3">📋</div>
      <h2 class="font-bold text-lg mb-1">ไม่พบข้อมูลการจอง</h2>
      <p v-if="bookingStore.error" class="text-error text-sm mb-3">{{ bookingStore.error }}</p>
      <p v-else class="text-base-content/50 text-sm mb-3">ไม่พบการจอง ID: {{ bookingId }}</p>
      <button class="btn btn-primary btn-sm mx-auto" @click="router.push('/sales/bookings')">กลับรายการจอง</button>
    </div>

    <template v-else-if="booking">

      <!-- Header card -->
      <div class="card bg-base-100 border border-base-200">
        <div class="card-body p-4 gap-2">
          <div class="flex items-start justify-between gap-3">
            <div>
              <div class="flex items-center gap-2 flex-wrap">
                <h1 class="text-lg font-bold font-mono">{{ booking.booking_code }}</h1>
                <BookingStatusBadge :status="booking.status" />
                <span v-if="!!booking.created_by" class="badge badge-xs badge-info badge-outline">Walk-in</span>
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
              <div>{{ booking.num_adults + booking.num_children + booking.num_infants }} คน</div>
            </div>
            <div v-if="booking.notes" class="sm:col-span-2">
              <div class="text-xs text-base-content/50 mb-0.5">หมายเหตุ</div>
              <div class="text-base-content/80">{{ booking.notes }}</div>
            </div>
            <div>
              <div class="text-xs text-base-content/50 mb-0.5">วันที่สร้าง</div>
              <div>{{ formatDateLong(booking.created_at) }}</div>
            </div>
            <div v-if="!!booking.created_by">
              <div class="text-xs text-base-content/50 mb-0.5">จองโดยเจ้าหน้าที่</div>
              <div class="text-info font-medium">Staff</div>
            </div>
          </div>

          <!-- Admin actions -->
          <template v-if="canAdmin">
            <div class="divider my-1"></div>

            <!-- Status change -->
            <div>
              <div class="text-sm font-medium mb-2">เปลี่ยนสถานะ (Admin)</div>
              <div class="flex flex-wrap gap-2">
                <button
                  v-if="!['completed','cancelled'].includes(booking.status)"
                  class="btn btn-success btn-sm"
                  :disabled="statusSaving"
                  @click="setBookingStatus('completed')"
                >
                  <span v-if="statusSaving" class="loading loading-spinner loading-xs"></span>
                  ✓ เสร็จสิ้น
                </button>
                <button
                  v-if="!['no_show','cancelled','completed'].includes(booking.status)"
                  class="btn btn-ghost btn-sm text-warning border-warning/30"
                  :disabled="statusSaving"
                  @click="setBookingStatus('no_show')"
                >
                  ไม่มาขึ้น (No Show)
                </button>
                <button
                  v-if="booking.status === 'no_show' || booking.status === 'completed'"
                  class="btn btn-ghost btn-sm"
                  :disabled="statusSaving"
                  @click="setBookingStatus('confirmed')"
                >
                  ← คืนเป็น Confirmed
                </button>
                <button
                  v-if="!['cancelled','completed'].includes(booking.status)"
                  class="btn btn-error btn-sm btn-outline"
                  :disabled="statusSaving"
                  @click="openCancel"
                >
                  ✕ ยกเลิกการจอง
                </button>
              </div>
            </div>

            <!-- Internal Notes -->
            <div>
              <div class="flex items-center justify-between mb-1.5">
                <div class="text-sm font-medium">Internal Notes</div>
                <button v-if="!editingNotes" class="btn btn-ghost btn-xs" @click="startEditNotes">แก้ไข</button>
              </div>
              <div v-if="!editingNotes">
                <div v-if="booking.internal_notes" class="text-sm bg-warning/10 border border-warning/20 rounded-lg px-3 py-2 text-base-content/80">
                  {{ booking.internal_notes }}
                </div>
                <div v-else class="text-sm text-base-content/35 italic">ยังไม่มี internal notes</div>
              </div>
              <div v-else class="space-y-2">
                <textarea
                  v-model="notesText"
                  class="textarea textarea-bordered textarea-sm w-full"
                  rows="3"
                  placeholder="บันทึกภายใน (staff เห็นเท่านั้น)..."
                ></textarea>
                <div class="flex gap-2">
                  <button class="btn btn-primary btn-sm" :disabled="notesSaving" @click="saveNotes">
                    <span v-if="notesSaving" class="loading loading-spinner loading-xs"></span>
                    บันทึก
                  </button>
                  <button class="btn btn-ghost btn-sm" @click="editingNotes = false">ยกเลิก</button>
                </div>
              </div>
            </div>
          </template>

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
                <div class="font-mono text-xs">{{ ba.account_number }}</div>
                <div v-if="ba.promptpay_id" class="text-xs text-primary">PromptPay: {{ ba.promptpay_id }}</div>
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
                <div v-if="p.rejection_reason" class="text-error">เหตุผล: {{ p.rejection_reason }}</div>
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
      <div v-if="activeTab === 'travelers'" class="space-y-3">

        <!-- Toolbar -->
        <div class="flex flex-wrap items-center justify-between gap-2">
          <span class="text-sm font-medium">ผู้เดินทาง {{ booking.travelers?.length ?? 0 }} คน</span>
          <div class="flex gap-2">
            <button class="btn btn-sm btn-outline gap-1" @click="openAdd">
              <svg xmlns="http://www.w3.org/2000/svg" class="h-4 w-4" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2">
                <path stroke-linecap="round" stroke-linejoin="round" d="M12 4v16m8-8H4"/>
              </svg>
              เพิ่มผู้เดินทาง
            </button>
            <button
              class="btn btn-sm btn-primary gap-1"
              @click="router.push({ name: 'booking-vouchers', params: { id: bookingId } })"
            >
              🎫 พิมพ์ตั๋ว
            </button>
          </div>
        </div>

        <div v-if="!booking.travelers?.length" class="card bg-base-100 border border-base-200">
          <div class="card-body text-sm text-base-content/50 italic text-center py-8">
            ไม่มีข้อมูลผู้เดินทาง
          </div>
        </div>

        <!-- Traveler cards -->
        <div v-else class="space-y-3">
          <div
            v-for="(t, i) in booking.travelers"
            :key="t.id ?? i"
            class="card bg-base-100 border border-base-200"
          >
            <div class="card-body p-4 gap-2">
              <div class="flex items-start justify-between gap-3">
                <div class="flex-1 min-w-0">
                  <!-- Name + type -->
                  <div class="flex flex-wrap items-center gap-2">
                    <span class="font-semibold text-sm">{{ i + 1 }}. {{ t.title }} {{ t.first_name_th }} {{ t.last_name_th }}</span>
                    <span class="badge badge-xs badge-outline">
                      {{ t.age_type === 'adult' ? 'ผู้ใหญ่' : t.age_type === 'child' ? 'เด็ก' : 'ทารก' }}
                    </span>
                  </div>
                  <!-- EN name -->
                  <div v-if="t.first_name_en || t.last_name_en" class="text-xs font-mono text-base-content/55 mt-0.5">
                    {{ t.first_name_en }} {{ t.last_name_en }}
                  </div>
                  <!-- Details row -->
                  <div class="flex flex-wrap gap-x-4 gap-y-0.5 text-xs text-base-content/55 mt-1.5">
                    <span v-if="t.passport_number">🛂 {{ t.passport_number }}</span>
                    <span v-if="t.id_card_number">🪪 {{ t.id_card_number }}</span>
                    <span v-if="t.phone">📞 {{ t.phone }}</span>
                    <span v-if="t.special_food && t.special_food !== 'none'">
                      🍽️ {{ masterData.foodLabel(t.special_food) || t.special_food }}
                      <span v-if="t.food_allergy_detail"> ({{ t.food_allergy_detail }})</span>
                    </span>
                  </div>
                  <!-- Emergency contact -->
                  <div v-if="t.emergency_contact_name" class="text-xs text-base-content/45 mt-1">
                    🆘 ผู้ติดต่อฉุกเฉิน: {{ t.emergency_contact_name }}
                    <span v-if="t.emergency_contact_phone"> · {{ t.emergency_contact_phone }}</span>
                  </div>
                </div>
                <!-- Actions -->
                <div class="flex gap-1 shrink-0">
                  <button class="btn btn-ghost btn-xs" @click="openEdit(t)">แก้ไข</button>
                  <button class="btn btn-ghost btn-xs text-error" @click="deleteTarget = t">ลบ</button>
                </div>
              </div>
            </div>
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
            <button class="btn btn-success btn-sm" @click="approvePayment()">
              อนุมัติ
            </button>
          </div>
        </div>

        <button class="btn btn-ghost btn-xs absolute top-2 right-2" @click="closeVerify">✕</button>
      </div>
      <div class="modal-backdrop" @click="closeVerify" />
    </dialog>

    <!-- ── Edit Traveler Modal ───────────────────────────── -->
    <dialog class="modal" :class="{ 'modal-open': editTarget !== null }">
      <div class="modal-box max-w-xl overflow-y-auto max-h-[90vh]">
        <h3 class="font-bold text-lg mb-4">แก้ไขข้อมูลผู้เดินทาง</h3>
        <TravelerForm v-if="editTarget" v-model="editForm" :index="0" />
        <div v-if="editError" class="alert alert-error py-2 text-sm mt-3">{{ editError }}</div>
        <div class="modal-action mt-4">
          <button class="btn btn-ghost" @click="editTarget = null">ยกเลิก</button>
          <button class="btn btn-primary" :disabled="bookingStore.saving" @click="submitEdit">
            <span v-if="bookingStore.saving" class="loading loading-spinner loading-xs"></span>
            บันทึก
          </button>
        </div>
      </div>
      <div class="modal-backdrop" @click="editTarget = null"></div>
    </dialog>

    <!-- ── Delete Confirm Modal ──────────────────────────── -->
    <dialog class="modal" :class="{ 'modal-open': deleteTarget !== null }">
      <div class="modal-box">
        <h3 class="font-bold text-lg">ยืนยันการลบ</h3>
        <p class="py-4 text-sm">
          ลบ <strong>{{ deleteTarget?.title }} {{ deleteTarget?.first_name_th }} {{ deleteTarget?.last_name_th }}</strong> ออกจากการจองนี้?
        </p>
        <div class="modal-action">
          <button class="btn btn-ghost" @click="deleteTarget = null">ยกเลิก</button>
          <button class="btn btn-error" :disabled="bookingStore.saving" @click="confirmDelete">
            <span v-if="bookingStore.saving" class="loading loading-spinner loading-xs"></span>
            ลบ
          </button>
        </div>
      </div>
      <div class="modal-backdrop" @click="deleteTarget = null"></div>
    </dialog>

    <!-- ── Add Traveler Modal ────────────────────────────── -->
    <dialog class="modal" :class="{ 'modal-open': showAddModal }">
      <div class="modal-box max-w-xl overflow-y-auto max-h-[90vh]">
        <h3 class="font-bold text-lg mb-4">เพิ่มผู้เดินทาง</h3>
        <TravelerForm v-model="addForm" :index="0" />
        <div v-if="addError" class="alert alert-error py-2 text-sm mt-3">{{ addError }}</div>
        <div class="modal-action mt-4">
          <button class="btn btn-ghost" @click="showAddModal = false">ยกเลิก</button>
          <button class="btn btn-primary" :disabled="bookingStore.saving" @click="submitAdd">
            <span v-if="bookingStore.saving" class="loading loading-spinner loading-xs"></span>
            เพิ่ม
          </button>
        </div>
      </div>
      <div class="modal-backdrop" @click="showAddModal = false"></div>
    </dialog>

    <!-- ── Cancel Booking Modal ──────────────────────────── -->
    <dialog class="modal" :class="{ 'modal-open': showCancelModal }">
      <div class="modal-box space-y-4 max-w-lg">
        <h3 class="font-bold text-base text-error">ยกเลิกการจอง</h3>

        <!-- Booking summary -->
        <div class="bg-base-200 rounded-lg px-4 py-3 text-sm space-y-0.5">
          <div class="font-semibold font-mono">{{ booking?.booking_code }}</div>
          <div class="text-base-content/60">{{ booking?.tour_title_th }} · {{ booking?.package_name }}</div>
          <div class="text-base-content/40 text-xs mt-1">ยอดรวม {{ formatPrice(booking?.total_price ?? 0) }}</div>
        </div>

        <!-- Reason -->
        <div class="form-control">
          <label class="label py-0">
            <span class="label-text text-xs">เหตุผลการยกเลิก <span class="text-error">*</span></span>
          </label>
          <textarea
            v-model="cancelReason"
            class="textarea textarea-bordered textarea-sm"
            rows="3"
            placeholder="ระบุเหตุผล..."
          />
        </div>

        <!-- Refund section (แสดงเมื่อมียอดชำระแล้ว) -->
        <template v-if="totalPaid > 0">
          <div class="divider my-0 text-xs text-base-content/40">คืนเงิน</div>

          <div class="alert alert-info py-2 text-sm">
            ลูกค้าชำระแล้ว {{ formatPrice(totalPaid) }} — ระบุจำนวนที่ต้องการคืน
          </div>

          <!-- Refund amount -->
          <div class="form-control">
            <label class="label py-0">
              <span class="label-text text-xs">ยอดคืนเงิน (บาท)</span>
            </label>
            <input
              v-model.number="cancelRefundAmt"
              type="number"
              min="0"
              :max="totalPaid"
              class="input input-bordered input-sm"
            />
          </div>

          <!-- Bank info -->
          <div class="grid grid-cols-2 gap-2">
            <div class="form-control col-span-2 sm:col-span-1">
              <label class="label py-0"><span class="label-text text-xs">ธนาคาร</span></label>
              <input v-model="cancelBankName" type="text" class="input input-bordered input-sm" placeholder="เช่น กสิกรไทย" />
            </div>
            <div class="form-control col-span-2 sm:col-span-1">
              <label class="label py-0"><span class="label-text text-xs">เลขบัญชี</span></label>
              <input v-model="cancelAccountNo" type="text" class="input input-bordered input-sm" placeholder="xxx-x-xxxxx-x" />
            </div>
            <div class="form-control col-span-2 sm:col-span-1">
              <label class="label py-0"><span class="label-text text-xs">ชื่อบัญชี</span></label>
              <input v-model="cancelAccountName" type="text" class="input input-bordered input-sm" placeholder="ชื่อ-นามสกุล" />
            </div>
            <div class="form-control col-span-2 sm:col-span-1">
              <label class="label py-0"><span class="label-text text-xs">PromptPay (ถ้ามี)</span></label>
              <input v-model="cancelPromptpay" type="text" class="input input-bordered input-sm" placeholder="เบอร์หรือเลขบัตร" />
            </div>
          </div>

          <p class="text-xs text-base-content/40">
            ระบบจะสร้างคำขอคืนเงินให้ Finance ทีม — ต้องได้รับการอนุมัติก่อนโอนเงิน
          </p>
        </template>

        <p v-if="cancelError" class="text-error text-sm">{{ cancelError }}</p>

        <div class="modal-action mt-2">
          <button class="btn btn-ghost btn-sm" :disabled="cancelling" @click="showCancelModal = false">ยกเลิก</button>
          <button class="btn btn-error btn-sm" :disabled="cancelling" @click="confirmCancel">
            <span v-if="cancelling" class="loading loading-spinner loading-xs"></span>
            ยืนยันยกเลิกการจอง
          </button>
        </div>
      </div>
      <div class="modal-backdrop" @click="showCancelModal = false" />
    </dialog>

    <!-- Toast -->
    <div v-if="toast" class="toast toast-top toast-end z-50">
      <div class="alert shadow-lg" :class="toast.type === 'success' ? 'alert-success' : 'alert-error'">
        <span>{{ toast.message }}</span>
      </div>
    </div>

  </div>
</template>
