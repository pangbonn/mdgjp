<script setup lang="ts">
// ============================================================
// SlipVerificationPage.vue — คิวสลิปรอตรวจ
// Sales Module | Staff Web — Tour Booking System
//
// Route: /sales/slip-verify  (name: 'slip-verification')
// Shows all payments in 'verifying' or 'pending_review' status
// ============================================================

import { ref, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { supabase } from '@/lib/supabase'
import { usePaymentStore } from '@/stores/paymentStore'
import type { Payment } from '@/stores/paymentStore'

const router       = useRouter()
const paymentStore = usePaymentStore()

// ── State ──────────────────────────────────────────────────
const pendingSlips  = ref<(Payment & { booking_ref: string; customer_name: string | null })[]>([])
const loading       = ref(false)
const toast         = ref<{ type: 'success' | 'error'; message: string } | null>(null)

// Verify dialog
const verifyTarget  = ref<typeof pendingSlips.value[0] | null>(null)
const rejectDialog  = ref(false)
const rejectReason  = ref('')
const approveNotes  = ref('')
const verifying     = ref(false)

// ── Fetch pending slips ────────────────────────────────────
async function fetchPendingSlips() {
  loading.value = true
  try {
    const { data, error } = await supabase
      .from('payments')
      .select(`
        *,
        booking:bookings!payments_booking_id_fkey(
          booking_code,
          customer:profiles!bookings_user_id_fkey(first_name_th, last_name_th)
        )
      `)
      .in('status', ['verifying', 'pending_review'])
      .order('slip_uploaded_at', { ascending: true })

    if (error) throw error

    pendingSlips.value = (data ?? []).map((p: any) => ({
      ...p,
      verifier_name: null,
      booking_ref:   p.booking?.booking_code ?? '—',
      customer_name: p.booking?.customer
        ? `${p.booking.customer.first_name_th} ${p.booking.customer.last_name_th}`
        : null,
    }))
  } catch (e: any) {
    showToast('error', e.message ?? 'โหลดข้อมูลไม่สำเร็จ')
  } finally {
    loading.value = false
  }
}

// ── Toast ─────────────────────────────────────────────────
function showToast(type: 'success' | 'error', message: string) {
  toast.value = { type, message }
  setTimeout(() => { toast.value = null }, 3500)
}

// ── Verify dialog ─────────────────────────────────────────
function openVerify(slip: typeof pendingSlips.value[0]) {
  verifyTarget.value = slip
  rejectDialog.value = false
  rejectReason.value = ''
  approveNotes.value = ''
}

function closeVerify() {
  verifyTarget.value = null
  rejectDialog.value = false
}

async function runAutoVerify() {
  if (!verifyTarget.value) return
  verifying.value = true
  try {
    const result = await paymentStore.verifySlip(verifyTarget.value.id)
    if (result.matched) {
      showToast('success', `สลิปตรงกัน ✓ (${Math.round(result.confidence * 100)}%)`)
    } else {
      showToast('error', 'สลิปไม่ตรง — กรุณาตรวจสอบเอง')
    }
  } catch (e: any) {
    showToast('error', e.message ?? 'ตรวจสอบไม่สำเร็จ')
  } finally {
    verifying.value = false
  }
}

async function approve() {
  if (!verifyTarget.value) return
  try {
    await paymentStore.approvePayment(verifyTarget.value.id)
    showToast('success', 'อนุมัติสำเร็จ')
    closeVerify()
    await fetchPendingSlips()
  } catch (e: any) {
    showToast('error', e.message ?? 'อนุมัติไม่สำเร็จ')
  }
}

async function reject() {
  if (!verifyTarget.value || !rejectReason.value.trim()) return
  try {
    await paymentStore.rejectPayment(verifyTarget.value.id, rejectReason.value, 'payment_rejected')
    showToast('success', 'ปฏิเสธสำเร็จ')
    closeVerify()
    await fetchPendingSlips()
  } catch (e: any) {
    showToast('error', e.message ?? 'ปฏิเสธไม่สำเร็จ')
  }
}

async function rejectSlipInvalid() {
  if (!verifyTarget.value || !rejectReason.value.trim()) return
  try {
    await paymentStore.rejectPayment(verifyTarget.value.id, rejectReason.value, 'slip_invalid')
    showToast('success', 'แจ้งสลิปผิดสำเร็จ')
    closeVerify()
    await fetchPendingSlips()
  } catch (e: any) {
    showToast('error', e.message ?? 'เกิดข้อผิดพลาด')
  }
}

// ── Helpers ────────────────────────────────────────────────
function formatPrice(n: number) {
  return n.toLocaleString('th-TH', { style: 'currency', currency: 'THB', minimumFractionDigits: 0 })
}

function formatDateTime(iso: string | null) {
  if (!iso) return '—'
  return new Date(iso).toLocaleString('th-TH', {
    year: 'numeric', month: 'short', day: 'numeric',
    hour: '2-digit', minute: '2-digit',
  })
}

const STATUS_LABELS: Record<string, string> = {
  verifying:      'กำลังตรวจสลิป',
  pending_review: 'รอ Staff ตรวจ',
}

onMounted(() => fetchPendingSlips())
</script>

<template>
  <div class="p-4 md:p-6 max-w-5xl mx-auto space-y-5">

    <!-- Header -->
    <div class="flex items-center justify-between">
      <div>
        <h1 class="text-xl font-bold">คิวสลิปรอตรวจ</h1>
        <p class="text-sm text-base-content/50 mt-0.5">
          สลิปที่รอการตรวจสอบ
          <span class="font-medium text-base-content/70">({{ pendingSlips.length }} รายการ)</span>
        </p>
      </div>
      <button class="btn btn-ghost btn-sm" @click="fetchPendingSlips">
        รีเฟรช
      </button>
    </div>

    <!-- Loading -->
    <div v-if="loading" class="space-y-2">
      <div v-for="i in 5" :key="i" class="skeleton h-20 w-full rounded-lg" />
    </div>

    <!-- List -->
    <div v-else-if="pendingSlips.length" class="space-y-3">
      <div
        v-for="slip in pendingSlips"
        :key="slip.id"
        class="card bg-base-100 border border-base-200 hover:border-primary/30 transition-colors"
      >
        <div class="card-body p-4">
          <div class="flex items-start gap-4">

            <!-- Slip thumbnail -->
            <a v-if="slip.slip_url" :href="slip.slip_url" target="_blank" class="shrink-0">
              <img :src="slip.slip_url" class="w-16 h-16 object-cover rounded-lg border" />
            </a>
            <div v-else class="w-16 h-16 bg-base-200 rounded-lg flex items-center justify-center text-xs text-base-content/40">
              ไม่มีสลิป
            </div>

            <!-- Info -->
            <div class="flex-1 min-w-0 space-y-1">
              <div class="flex items-center gap-2 flex-wrap">
                <span class="font-mono font-medium text-sm">{{ slip.booking_ref }}</span>
                <span class="badge badge-xs badge-warning">{{ STATUS_LABELS[slip.status] ?? slip.status }}</span>
              </div>
              <div class="text-sm text-base-content/70">{{ slip.customer_name ?? '—' }}</div>
              <div class="text-xs text-base-content/50">
                อัปโหลด: {{ formatDateTime(slip.slip_uploaded_at) }}
              </div>
            </div>

            <!-- Amount + actions -->
            <div class="shrink-0 text-right space-y-2">
              <div class="font-bold text-primary">{{ formatPrice(slip.amount) }}</div>
              <div class="flex gap-2 justify-end">
                <button
                  class="btn btn-xs btn-outline"
                  @click="router.push({ name: 'booking-detail', params: { id: slip.booking_id } })"
                >
                  ดูการจอง
                </button>
                <button class="btn btn-xs btn-warning" @click="openVerify(slip)">
                  ตรวจสอบ
                </button>
              </div>
            </div>

          </div>
        </div>
      </div>
    </div>

    <!-- Empty -->
    <div v-else class="text-center py-16 text-base-content/40">
      <p class="text-lg">✓ ไม่มีสลิปรอตรวจ</p>
      <p class="text-sm mt-1">สลิปทั้งหมดได้รับการตรวจสอบแล้ว</p>
    </div>

    <!-- ── Verify Dialog ────────────────────────────────────── -->
    <dialog class="modal" :open="!!verifyTarget">
      <div class="modal-box space-y-4 max-w-lg">
        <h3 class="font-bold">ตรวจสอบสลิป</h3>

        <div class="flex gap-4 items-start">
          <img
            v-if="verifyTarget?.slip_url"
            :src="verifyTarget.slip_url"
            class="w-40 h-40 object-contain rounded-xl border shrink-0"
          />
          <div class="space-y-1 text-sm">
            <div><span class="text-base-content/50">เลขที่จอง:</span> <span class="font-mono">{{ verifyTarget?.booking_ref }}</span></div>
            <div><span class="text-base-content/50">ลูกค้า:</span> {{ verifyTarget?.customer_name }}</div>
            <div><span class="text-base-content/50">จำนวน:</span> <span class="font-bold text-primary">{{ verifyTarget ? formatPrice(verifyTarget.amount) : '' }}</span></div>
            <div><span class="text-base-content/50">อัปโหลด:</span> {{ formatDateTime(verifyTarget?.slip_uploaded_at ?? null) }}</div>
          </div>
        </div>

        <!-- Auto verify -->
        <button
          class="btn btn-outline btn-sm w-full"
          :class="{ loading: verifying }"
          :disabled="verifying"
          @click="runAutoVerify"
        >
          ตรวจสอบอัตโนมัติ (Slip2Go AI)
        </button>

        <!-- Notes -->
        <div class="form-control">
          <label class="label py-0"><span class="label-text text-xs">หมายเหตุอนุมัติ</span></label>
          <input v-model="approveNotes" type="text" class="input input-bordered input-sm" placeholder="..." />
        </div>

        <!-- Reject reason -->
        <div v-if="rejectDialog" class="form-control">
          <label class="label py-0"><span class="label-text text-xs text-error">เหตุผลปฏิเสธ *</span></label>
          <textarea
            v-model="rejectReason"
            class="textarea textarea-bordered textarea-sm"
            rows="2"
            placeholder="เช่น ยอดเงินไม่ตรง, ชื่อบัญชีไม่ตรง"
          />
        </div>

        <div class="flex gap-2 justify-end flex-wrap">
          <button class="btn btn-ghost btn-sm" @click="closeVerify">ปิด</button>

          <!-- ยังไม่ได้กด reject -->
          <template v-if="!rejectDialog">
            <button class="btn btn-warning btn-sm btn-outline" @click="rejectDialog = true">
              ⚠️ สลิปผิด
            </button>
            <button class="btn btn-error btn-sm btn-outline" @click="rejectDialog = true">
              ปฏิเสธ
            </button>
            <button class="btn btn-success btn-sm" @click="approve">
              ✅ อนุมัติ
            </button>
          </template>

          <!-- กด reject แล้ว → เลือกประเภท -->
          <template v-else>
            <button
              class="btn btn-warning btn-sm"
              :disabled="!rejectReason.trim()"
              @click="rejectSlipInvalid"
            >
              ⚠️ แจ้งสลิปผิด
            </button>
            <button
              class="btn btn-error btn-sm"
              :disabled="!rejectReason.trim()"
              @click="reject"
            >
              ยืนยันปฏิเสธ
            </button>
          </template>
        </div>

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
