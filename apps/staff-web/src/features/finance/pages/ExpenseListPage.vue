<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { useFinanceStore, type ExpenseStatus, type ExpenseCategory, type ExpensePaidMethod } from '@/stores/financeStore'
import { useAuthStore }   from '@/stores/authStore'
import { useCloudinaryUpload } from '@/composables/useCloudinaryUpload'

const store      = useFinanceStore()
const authStore  = useAuthStore()
const { uploadFile } = useCloudinaryUpload()

const canApprove = computed(() => authStore.permissions.includes('finance.manage_expense'))

// ── Filter ──────────────────────────────────────────────────
const filterStatus   = ref<ExpenseStatus | ''>('')
const filterCategory = ref<ExpenseCategory | ''>('')

const filtered = computed(() => {
  return store.expenses.filter(e => {
    if (filterStatus.value   && e.status   !== filterStatus.value)   return false
    if (filterCategory.value && e.category !== filterCategory.value) return false
    return true
  })
})

const totalAmount = computed(() =>
  filtered.value.reduce((acc, e) => acc + e.amount, 0)
)

onMounted(() => store.fetchExpenses())

// ── Add modal ────────────────────────────────────────────────
const showAdd   = ref(false)
const addError  = ref('')
const pendingReceipt = ref<File | null>(null)
const receiptPreview = ref<string | null>(null)

const form = ref({
  title:        '',
  category:     '' as ExpenseCategory | '',
  amount:       '',
  paid_method:  '' as ExpensePaidMethod | '',
  description:  '',
  expense_date: new Date().toISOString().slice(0, 10),
})

function openAdd() {
  form.value      = { title: '', category: '', amount: '', paid_method: '', description: '', expense_date: new Date().toISOString().slice(0, 10) }
  pendingReceipt.value = null
  receiptPreview.value = null
  addError.value  = ''
  showAdd.value   = true
}

function onReceiptSelect(e: Event) {
  const file = (e.target as HTMLInputElement).files?.[0]
  if (!file) return
  if (receiptPreview.value?.startsWith('blob:')) URL.revokeObjectURL(receiptPreview.value)
  pendingReceipt.value = file
  receiptPreview.value = URL.createObjectURL(file)
}

async function submitAdd() {
  const { title, category, amount, paid_method, expense_date } = form.value
  if (!title || !category || !amount || !paid_method || !expense_date) {
    addError.value = 'กรุณากรอกข้อมูลให้ครบ'
    return
  }
  addError.value = ''
  try {
    let receipt_url: string | undefined
    if (pendingReceipt.value) {
      receipt_url = await uploadFile(pendingReceipt.value)
    }
    await store.createExpense({
      title:        title.trim(),
      category:     category as ExpenseCategory,
      amount:       parseFloat(amount),
      paid_method:  paid_method as ExpensePaidMethod,
      description:  form.value.description.trim() || undefined,
      receipt_url,
      expense_date,
    })
    showAdd.value = false
  } catch (e: any) {
    addError.value = e.message ?? 'เกิดข้อผิดพลาด'
  }
}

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
  if (!rejectReason.value.trim()) { rejectError.value = 'กรุณาระบุเหตุผล'; return }
  await store.rejectExpense(rejectTarget.value!, rejectReason.value.trim())
  rejectTarget.value = null
}

// ── Display helpers ──────────────────────────────────────────
const categoryLabel: Record<string, string> = {
  transport:     'ค่าเดินทาง',
  accommodation: 'ค่าที่พัก',
  food:          'ค่าอาหาร',
  equipment:     'ค่าอุปกรณ์',
  marketing:     'ค่าการตลาด',
  other:         'อื่นๆ',
}
const categoryClass: Record<string, string> = {
  transport:     'badge-info',
  accommodation: 'badge-warning',
  food:          'badge-success',
  equipment:     'badge-secondary',
  marketing:     'badge-accent',
  other:         'badge-ghost',
}
const methodLabel: Record<string, string> = {
  cash:          'เงินสด',
  bank_transfer: 'โอนเงิน',
  credit_card:   'บัตรเครดิต',
  company_card:  'บัตรบริษัท',
}
const statusLabel: Record<string, string> = {
  pending:  'รออนุมัติ',
  approved: 'อนุมัติแล้ว',
  rejected: 'ปฏิเสธ',
}
const statusClass: Record<string, string> = {
  pending:  'badge-warning',
  approved: 'badge-success',
  rejected: 'badge-error',
}

function fmt(n: number) { return n.toLocaleString('th-TH', { minimumFractionDigits: 2 }) }
function fmtDate(s: string) {
  return new Date(s).toLocaleDateString('th-TH', { year: 'numeric', month: 'short', day: 'numeric' })
}
</script>

<template>
  <div class="p-6 space-y-5 max-w-6xl mx-auto">

    <!-- Header -->
    <div class="flex items-center justify-between gap-4 flex-wrap">
      <div>
        <h1 class="text-2xl font-bold">รายจ่าย</h1>
        <p class="text-base-content/50 text-sm mt-0.5">Expense Management</p>
      </div>
      <button class="btn btn-primary btn-sm gap-2" @click="openAdd">
        <svg xmlns="http://www.w3.org/2000/svg" class="h-4 w-4" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2">
          <path stroke-linecap="round" stroke-linejoin="round" d="M12 4v16m8-8H4" />
        </svg>
        เพิ่มรายจ่าย
      </button>
    </div>

    <!-- Filters -->
    <div class="flex flex-wrap gap-3 items-center">
      <select v-model="filterStatus" class="select select-bordered select-sm">
        <option value="">สถานะ: ทั้งหมด</option>
        <option value="pending">รออนุมัติ</option>
        <option value="approved">อนุมัติแล้ว</option>
        <option value="rejected">ปฏิเสธ</option>
      </select>
      <select v-model="filterCategory" class="select select-bordered select-sm">
        <option value="">ประเภท: ทั้งหมด</option>
        <option v-for="(label, val) in categoryLabel" :key="val" :value="val">{{ label }}</option>
      </select>
      <div class="ml-auto text-sm text-base-content/60">
        รวม <span class="font-semibold text-base-content">฿{{ fmt(totalAmount) }}</span>
        ({{ filtered.length }} รายการ)
      </div>
    </div>

    <!-- Loading -->
    <div v-if="store.loading" class="flex justify-center py-12">
      <span class="loading loading-spinner loading-lg text-primary"></span>
    </div>

    <!-- Empty -->
    <div v-else-if="filtered.length === 0" class="text-center py-16 text-base-content/40">
      ไม่พบรายการรายจ่าย
    </div>

    <!-- Table -->
    <div v-else class="card bg-base-100 border border-base-200 overflow-x-auto">
      <table class="table table-sm">
        <thead>
          <tr class="text-base-content/60">
            <th>วันที่</th>
            <th>รายการ</th>
            <th>ประเภท</th>
            <th>วิธีจ่าย</th>
            <th>จำนวนเงิน</th>
            <th>ผู้บันทึก</th>
            <th>ใบเสร็จ</th>
            <th>สถานะ</th>
            <th v-if="canApprove">อนุมัติ</th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="e in filtered" :key="e.id" class="hover">
            <td class="whitespace-nowrap text-sm">{{ fmtDate(e.expense_date) }}</td>
            <td>
              <div class="font-medium text-sm">{{ e.title }}</div>
              <div v-if="e.description" class="text-xs text-base-content/50 max-w-[160px] truncate" :title="e.description">
                {{ e.description }}
              </div>
            </td>
            <td>
              <span class="badge badge-sm" :class="categoryClass[e.category]">
                {{ categoryLabel[e.category] ?? e.category }}
              </span>
            </td>
            <td class="text-sm text-base-content/70">{{ methodLabel[e.paid_method] ?? e.paid_method }}</td>
            <td class="font-semibold whitespace-nowrap">฿{{ fmt(e.amount) }}</td>
            <td class="text-sm text-base-content/70">{{ e.submitter_name ?? '—' }}</td>
            <td>
              <a
                v-if="e.receipt_url"
                :href="e.receipt_url"
                target="_blank"
                class="btn btn-ghost btn-xs gap-1"
              >
                <svg xmlns="http://www.w3.org/2000/svg" class="h-3.5 w-3.5" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2">
                  <path stroke-linecap="round" stroke-linejoin="round" d="M15 12a3 3 0 11-6 0 3 3 0 016 0z" />
                  <path stroke-linecap="round" stroke-linejoin="round" d="M2.458 12C3.732 7.943 7.523 5 12 5c4.478 0 8.268 2.943 9.542 7-1.274 4.057-5.064 7-9.542 7-4.477 0-8.268-2.943-9.542-7z" />
                </svg>
                ดู
              </a>
              <span v-else class="text-base-content/30 text-xs">—</span>
            </td>
            <td>
              <span class="badge badge-sm" :class="statusClass[e.status]">
                {{ statusLabel[e.status] ?? e.status }}
              </span>
              <div v-if="e.rejection_reason" class="text-xs text-error mt-0.5 max-w-[100px] truncate" :title="e.rejection_reason">
                {{ e.rejection_reason }}
              </div>
              <div v-if="e.approved_by && e.status === 'approved'" class="text-xs text-base-content/40 mt-0.5">
                {{ e.approver_name }}
              </div>
            </td>
            <td v-if="canApprove">
              <div v-if="e.status === 'pending'" class="flex gap-1">
                <button
                  class="btn btn-success btn-xs"
                  :disabled="store.saving"
                  @click="store.approveExpense(e.id)"
                >อนุมัติ</button>
                <button
                  class="btn btn-error btn-xs btn-outline"
                  :disabled="store.saving"
                  @click="openReject(e.id)"
                >ปฏิเสธ</button>
              </div>
              <span v-else class="text-base-content/30 text-xs">—</span>
            </td>
          </tr>
        </tbody>
      </table>
    </div>

    <!-- Add Expense Modal -->
    <dialog class="modal" :class="{ 'modal-open': showAdd }">
      <div class="modal-box max-w-lg">
        <h3 class="font-bold text-lg mb-4">เพิ่มรายจ่าย</h3>

        <div class="space-y-3">
          <!-- Title -->
          <label class="form-control">
            <div class="label"><span class="label-text">รายการ <span class="text-error">*</span></span></div>
            <input v-model="form.title" type="text" class="input input-bordered input-sm" placeholder="ค่าน้ำมัน, ค่าอาหาร..." />
          </label>

          <!-- Category + Method -->
          <div class="grid grid-cols-2 gap-3">
            <label class="form-control">
              <div class="label"><span class="label-text">ประเภท <span class="text-error">*</span></span></div>
              <select v-model="form.category" class="select select-bordered select-sm">
                <option value="">เลือกประเภท</option>
                <option v-for="(label, val) in categoryLabel" :key="val" :value="val">{{ label }}</option>
              </select>
            </label>
            <label class="form-control">
              <div class="label"><span class="label-text">วิธีจ่าย <span class="text-error">*</span></span></div>
              <select v-model="form.paid_method" class="select select-bordered select-sm">
                <option value="">เลือกวิธีจ่าย</option>
                <option v-for="(label, val) in methodLabel" :key="val" :value="val">{{ label }}</option>
              </select>
            </label>
          </div>

          <!-- Amount + Date -->
          <div class="grid grid-cols-2 gap-3">
            <label class="form-control">
              <div class="label"><span class="label-text">จำนวนเงิน (฿) <span class="text-error">*</span></span></div>
              <input v-model="form.amount" type="number" min="0.01" step="0.01" class="input input-bordered input-sm" placeholder="0.00" />
            </label>
            <label class="form-control">
              <div class="label"><span class="label-text">วันที่เกิดรายจ่าย <span class="text-error">*</span></span></div>
              <input v-model="form.expense_date" type="date" class="input input-bordered input-sm" />
            </label>
          </div>

          <!-- Description -->
          <label class="form-control">
            <div class="label"><span class="label-text">หมายเหตุ</span></div>
            <textarea v-model="form.description" class="textarea textarea-bordered textarea-sm" rows="2" placeholder="รายละเอียดเพิ่มเติม..."></textarea>
          </label>

          <!-- Receipt upload -->
          <label class="form-control">
            <div class="label"><span class="label-text">ใบเสร็จ (รูปภาพ)</span></div>
            <input type="file" accept="image/*,application/pdf" class="file-input file-input-bordered file-input-sm w-full" @change="onReceiptSelect" />
          </label>
          <div v-if="receiptPreview" class="mt-2">
            <img :src="receiptPreview" alt="receipt preview" class="h-24 object-contain rounded border border-base-200" />
          </div>

          <!-- Error -->
          <div v-if="addError" class="alert alert-error py-2 text-sm">{{ addError }}</div>
        </div>

        <div class="modal-action">
          <button class="btn btn-ghost" @click="showAdd = false">ยกเลิก</button>
          <button class="btn btn-primary" :disabled="store.saving" @click="submitAdd">
            <span v-if="store.saving" class="loading loading-spinner loading-xs"></span>
            บันทึก
          </button>
        </div>
      </div>
      <div class="modal-backdrop" @click="showAdd = false"></div>
    </dialog>

    <!-- Reject Modal -->
    <dialog class="modal" :class="{ 'modal-open': rejectTarget !== null }">
      <div class="modal-box">
        <h3 class="font-bold text-lg mb-4">ปฏิเสธรายจ่าย</h3>
        <label class="form-control">
          <div class="label"><span class="label-text">เหตุผล <span class="text-error">*</span></span></div>
          <textarea
            v-model="rejectReason"
            class="textarea textarea-bordered"
            :class="{ 'textarea-error': rejectError }"
            rows="3"
            placeholder="ระบุเหตุผล..."
          ></textarea>
          <div v-if="rejectError" class="label"><span class="label-text-alt text-error">{{ rejectError }}</span></div>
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

  </div>
</template>
