<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { useFinanceStore, type RefundStatus } from '@/stores/financeStore'

const store = useFinanceStore()

// ── Filter ──────────────────────────────────────────────────
const filterStatus = ref<RefundStatus | ''>('')

const filtered = computed(() => {
  if (!filterStatus.value) return store.refunds
  return store.refunds.filter(r => r.status === filterStatus.value)
})

onMounted(() => store.fetchRefunds())

// ── Reject modal ─────────────────────────────────────────────
const rejectTarget = ref<string | null>(null)
const rejectReason = ref('')
const rejectError  = ref('')

function openReject(id: string) {
  rejectTarget.value = id
  rejectReason.value = ''
  rejectError.value  = ''
}

async function confirmReject() {
  if (!rejectReason.value.trim()) {
    rejectError.value = 'กรุณาระบุเหตุผล'
    return
  }
  await store.rejectRefund(rejectTarget.value!, rejectReason.value.trim())
  rejectTarget.value = null
}

// ── Complete modal ───────────────────────────────────────────
const completeTarget = ref<string | null>(null)

async function confirmComplete() {
  await store.completeRefund(completeTarget.value!)
  completeTarget.value = null
}

// ── Display helpers ──────────────────────────────────────────
const statusLabel: Record<string, string> = {
  pending:   'รออนุมัติ',
  approved:  'อนุมัติแล้ว',
  rejected:  'ปฏิเสธ',
  completed: 'คืนเงินแล้ว',
}
const statusClass: Record<string, string> = {
  pending:   'badge-warning',
  approved:  'badge-success',
  rejected:  'badge-error',
  completed: 'badge-info',
}
const typeLabel: Record<string, string> = {
  booking_cancel:     'ยกเลิกการจอง',
  equipment_deposit:  'คืนมัดจำอุปกรณ์',
}

function fmt(n: number) {
  return n.toLocaleString('th-TH', { minimumFractionDigits: 2 })
}
function fmtDate(s: string) {
  return new Date(s).toLocaleDateString('th-TH', { year: 'numeric', month: 'short', day: 'numeric' })
}
</script>

<template>
  <div class="p-6 space-y-5 max-w-6xl mx-auto">

    <!-- Header -->
    <div class="flex items-center justify-between gap-4 flex-wrap">
      <div>
        <h1 class="text-2xl font-bold">Refund Management</h1>
        <p class="text-base-content/50 text-sm mt-0.5">คำขอคืนเงินทั้งหมด</p>
      </div>
    </div>

    <!-- Filter -->
    <div class="flex gap-2 flex-wrap">
      <button
        v-for="(label, val) in { '': 'ทั้งหมด', pending: 'รออนุมัติ', approved: 'อนุมัติแล้ว', rejected: 'ปฏิเสธ', completed: 'คืนเงินแล้ว' }"
        :key="val"
        class="btn btn-sm"
        :class="filterStatus === val ? 'btn-primary' : 'btn-ghost'"
        @click="filterStatus = val as any"
      >{{ label }}</button>
    </div>

    <!-- Loading -->
    <div v-if="store.loading" class="flex justify-center py-12">
      <span class="loading loading-spinner loading-lg text-primary"></span>
    </div>

    <!-- Empty -->
    <div v-else-if="filtered.length === 0" class="text-center py-16 text-base-content/40">
      ไม่พบรายการ Refund
    </div>

    <!-- Table -->
    <div v-else class="card bg-base-100 border border-base-200 overflow-x-auto">
      <table class="table table-sm">
        <thead>
          <tr class="text-base-content/60">
            <th>วันที่</th>
            <th>รหัสจอง</th>
            <th>ประเภท</th>
            <th>เหตุผล</th>
            <th>จำนวนเงิน</th>
            <th>บัญชีรับเงิน</th>
            <th>สถานะ</th>
            <th>ดำเนินการ</th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="r in filtered" :key="r.id" class="hover">
            <td class="whitespace-nowrap text-sm">{{ fmtDate(r.created_at) }}</td>
            <td>
              <span class="font-mono text-xs">{{ r.booking_code ?? r.booking_id.slice(0, 8) }}</span>
            </td>
            <td>
              <span class="badge badge-ghost badge-sm">{{ typeLabel[r.refund_type] ?? r.refund_type }}</span>
            </td>
            <td class="max-w-[200px]">
              <p class="truncate text-sm" :title="r.reason">{{ r.reason }}</p>
            </td>
            <td class="whitespace-nowrap">
              <div class="text-sm">
                <span class="text-base-content/50 line-through mr-1">฿{{ fmt(r.original_amount) }}</span>
                <span class="font-semibold text-error">฿{{ fmt(r.refund_amount) }}</span>
              </div>
              <div v-if="r.refund_percentage != null" class="text-xs text-base-content/40">
                {{ r.refund_percentage }}%
              </div>
            </td>
            <td class="text-sm">
              <div v-if="r.bank_account_info?.account_number">
                <div>{{ r.bank_account_info.bank_name }}</div>
                <div class="font-mono text-xs text-base-content/60">{{ r.bank_account_info.account_number }}</div>
                <div class="text-xs text-base-content/60">{{ r.bank_account_info.account_name }}</div>
              </div>
              <div v-else-if="r.bank_account_info?.promptpay_id" class="text-xs">
                PromptPay: {{ r.bank_account_info.promptpay_id }}
              </div>
              <span v-else class="text-base-content/30">—</span>
            </td>
            <td>
              <span class="badge badge-sm" :class="statusClass[r.status]">
                {{ statusLabel[r.status] ?? r.status }}
              </span>
              <div v-if="r.rejection_reason" class="text-xs text-error mt-0.5 max-w-[120px] truncate" :title="r.rejection_reason">
                {{ r.rejection_reason }}
              </div>
            </td>
            <td>
              <div v-if="r.status === 'pending'" class="flex gap-1">
                <button
                  class="btn btn-success btn-xs"
                  :disabled="store.saving"
                  @click="store.approveRefund(r.id)"
                >อนุมัติ</button>
                <button
                  class="btn btn-error btn-xs btn-outline"
                  :disabled="store.saving"
                  @click="openReject(r.id)"
                >ปฏิเสธ</button>
              </div>
              <button
                v-else-if="r.status === 'approved'"
                class="btn btn-info btn-xs"
                :disabled="store.saving"
                @click="completeTarget = r.id"
              >บันทึกคืนเงินแล้ว</button>
              <span v-else class="text-base-content/30 text-xs">—</span>
            </td>
          </tr>
        </tbody>
      </table>
    </div>

    <!-- Reject Modal -->
    <dialog class="modal" :class="{ 'modal-open': rejectTarget !== null }">
      <div class="modal-box">
        <h3 class="font-bold text-lg mb-4">ปฏิเสธคำขอ Refund</h3>
        <label class="form-control">
          <div class="label"><span class="label-text">เหตุผล <span class="text-error">*</span></span></div>
          <textarea
            v-model="rejectReason"
            class="textarea textarea-bordered"
            :class="{ 'textarea-error': rejectError }"
            rows="3"
            placeholder="ระบุเหตุผลที่ปฏิเสธ..."
          ></textarea>
          <div v-if="rejectError" class="label">
            <span class="label-text-alt text-error">{{ rejectError }}</span>
          </div>
        </label>
        <div class="modal-action">
          <button class="btn btn-ghost" @click="rejectTarget = null">ยกเลิก</button>
          <button class="btn btn-error" :disabled="store.saving" @click="confirmReject">
            <span v-if="store.saving" class="loading loading-spinner loading-xs"></span>
            ยืนยันปฏิเสธ
          </button>
        </div>
      </div>
      <div class="modal-backdrop" @click="rejectTarget = null"></div>
    </dialog>

    <!-- Complete Modal -->
    <dialog class="modal" :class="{ 'modal-open': completeTarget !== null }">
      <div class="modal-box">
        <h3 class="font-bold text-lg mb-2">ยืนยันการคืนเงิน</h3>
        <p class="text-base-content/70">บันทึกว่าได้โอนเงินคืนให้ลูกค้าแล้ว?</p>
        <div class="modal-action">
          <button class="btn btn-ghost" @click="completeTarget = null">ยกเลิก</button>
          <button class="btn btn-info" :disabled="store.saving" @click="confirmComplete">
            <span v-if="store.saving" class="loading loading-spinner loading-xs"></span>
            ยืนยัน
          </button>
        </div>
      </div>
      <div class="modal-backdrop" @click="completeTarget = null"></div>
    </dialog>

  </div>
</template>
