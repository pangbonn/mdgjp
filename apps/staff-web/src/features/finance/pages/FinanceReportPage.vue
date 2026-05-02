<script setup lang="ts">
import { ref, computed, onMounted, watch } from 'vue'
import { supabase } from '@/lib/supabase'

// ── Period selector ──────────────────────────────────────────
const today    = new Date()
const year     = ref(today.getFullYear())
const month    = ref(today.getMonth() + 1) // 1-12

const months = [
  'มกราคม','กุมภาพันธ์','มีนาคม','เมษายน','พฤษภาคม','มิถุนายน',
  'กรกฎาคม','สิงหาคม','กันยายน','ตุลาคม','พฤศจิกายน','ธันวาคม',
]

// ── Report data ──────────────────────────────────────────────
interface MonthReport {
  total_revenue:  number
  total_refunds:  number
  total_expenses: number
  net:            number
  payment_count:  number
  refund_count:   number
  expense_count:  number
  by_category:    Record<string, number>   // expense categories
}

const report  = ref<MonthReport | null>(null)
const loading = ref(false)
const error   = ref<string | null>(null)

const categoryLabel: Record<string, string> = {
  transport:     'ค่าเดินทาง',
  accommodation: 'ค่าที่พัก',
  food:          'ค่าอาหาร',
  equipment:     'ค่าอุปกรณ์',
  marketing:     'ค่าการตลาด',
  other:         'อื่นๆ',
}

async function fetchReport() {
  loading.value = true
  error.value   = null
  report.value  = null
  try {
    const from = new Date(year.value, month.value - 1, 1).toISOString()
    const to   = new Date(year.value, month.value, 1).toISOString()

    const [paymentsRes, refundsRes, expensesRes] = await Promise.all([
      supabase
        .from('payments')
        .select('amount')
        .in('status', ['success', 'auto_approved'])
        .gte('created_at', from)
        .lt('created_at', to),
      supabase
        .from('refund_requests')
        .select('refund_amount')
        .in('status', ['approved', 'completed'])
        .gte('created_at', from)
        .lt('created_at', to),
      supabase
        .from('expenses')
        .select('amount, category')
        .eq('status', 'approved')
        .gte('expense_date', from.slice(0, 10))
        .lt('expense_date', to.slice(0, 10)),
    ])

    if (paymentsRes.error) throw paymentsRes.error
    if (refundsRes.error)  throw refundsRes.error
    if (expensesRes.error) throw expensesRes.error

    const total_revenue  = (paymentsRes.data ?? []).reduce((a, p) => a + Number(p.amount), 0)
    const total_refunds  = (refundsRes.data  ?? []).reduce((a, r) => a + Number(r.refund_amount), 0)
    const total_expenses = (expensesRes.data ?? []).reduce((a, e) => a + Number(e.amount), 0)

    const by_category: Record<string, number> = {}
    for (const e of expensesRes.data ?? []) {
      by_category[e.category] = (by_category[e.category] ?? 0) + Number(e.amount)
    }

    report.value = {
      total_revenue,
      total_refunds,
      total_expenses,
      net: total_revenue - total_refunds - total_expenses,
      payment_count:  paymentsRes.data?.length ?? 0,
      refund_count:   refundsRes.data?.length  ?? 0,
      expense_count:  expensesRes.data?.length ?? 0,
      by_category,
    }
  } catch (e: any) {
    error.value = e.message
  } finally {
    loading.value = false
  }
}

onMounted(fetchReport)
watch([year, month], fetchReport)

// ── Helpers ──────────────────────────────────────────────────
function fmt(n: number) {
  return n.toLocaleString('th-TH', { minimumFractionDigits: 2 })
}

const maxCategory = computed(() => {
  if (!report.value) return 0
  return Math.max(...Object.values(report.value.by_category), 1)
})
</script>

<template>
  <div class="p-6 space-y-6 max-w-4xl mx-auto">

    <!-- Header -->
    <div class="flex flex-wrap items-end gap-4">
      <div>
        <h1 class="text-2xl font-bold">รายงานการเงิน</h1>
        <p class="text-base-content/50 text-sm mt-0.5">Finance Report</p>
      </div>

      <!-- Period selector -->
      <div class="flex gap-2 ml-auto">
        <select v-model="month" class="select select-bordered select-sm">
          <option v-for="(m, i) in months" :key="i + 1" :value="i + 1">{{ m }}</option>
        </select>
        <select v-model="year" class="select select-bordered select-sm">
          <option v-for="y in [today.getFullYear() - 1, today.getFullYear()]" :key="y" :value="y">{{ y + 543 }}</option>
        </select>
      </div>
    </div>

    <!-- Loading -->
    <div v-if="loading" class="flex justify-center py-12">
      <span class="loading loading-spinner loading-lg text-primary"></span>
    </div>

    <!-- Error -->
    <div v-else-if="error" class="alert alert-error">{{ error }}</div>

    <template v-else-if="report">

      <!-- Summary cards -->
      <div class="grid grid-cols-2 sm:grid-cols-4 gap-4">
        <div class="card bg-base-100 border border-base-200">
          <div class="card-body p-4">
            <div class="text-xs text-base-content/50 uppercase tracking-wide">รายรับ</div>
            <div class="text-xl font-bold text-success mt-1">฿{{ fmt(report.total_revenue) }}</div>
            <div class="text-xs text-base-content/40">{{ report.payment_count }} รายการ</div>
          </div>
        </div>
        <div class="card bg-base-100 border border-base-200">
          <div class="card-body p-4">
            <div class="text-xs text-base-content/50 uppercase tracking-wide">Refund คืนแล้ว</div>
            <div class="text-xl font-bold text-error mt-1">฿{{ fmt(report.total_refunds) }}</div>
            <div class="text-xs text-base-content/40">{{ report.refund_count }} รายการ</div>
          </div>
        </div>
        <div class="card bg-base-100 border border-base-200">
          <div class="card-body p-4">
            <div class="text-xs text-base-content/50 uppercase tracking-wide">รายจ่าย</div>
            <div class="text-xl font-bold text-error mt-1">฿{{ fmt(report.total_expenses) }}</div>
            <div class="text-xs text-base-content/40">{{ report.expense_count }} รายการ</div>
          </div>
        </div>
        <div class="card border-2" :class="report.net >= 0 ? 'bg-success/10 border-success/30' : 'bg-error/10 border-error/30'">
          <div class="card-body p-4">
            <div class="text-xs uppercase tracking-wide" :class="report.net >= 0 ? 'text-success/70' : 'text-error/70'">รายรับสุทธิ</div>
            <div class="text-xl font-bold mt-1" :class="report.net >= 0 ? 'text-success' : 'text-error'">
              {{ report.net >= 0 ? '+' : '' }}฿{{ fmt(report.net) }}
            </div>
          </div>
        </div>
      </div>

      <!-- Expense by category -->
      <div class="card bg-base-100 border border-base-200">
        <div class="card-body">
          <h2 class="card-title text-base">รายจ่ายแยกตามประเภท</h2>
          <div class="divider my-1"></div>

          <div v-if="Object.keys(report.by_category).length === 0" class="text-base-content/40 text-sm py-4 text-center">
            ไม่มีรายจ่ายในเดือนนี้
          </div>

          <div v-else class="space-y-3">
            <div
              v-for="(amount, cat) in report.by_category"
              :key="cat"
              class="space-y-1"
            >
              <div class="flex justify-between text-sm">
                <span>{{ categoryLabel[cat] ?? cat }}</span>
                <span class="font-semibold">฿{{ fmt(amount) }}</span>
              </div>
              <progress
                class="progress progress-error w-full"
                :value="amount"
                :max="maxCategory"
              ></progress>
            </div>
          </div>
        </div>
      </div>

      <!-- P&L summary -->
      <div class="card bg-base-100 border border-base-200">
        <div class="card-body">
          <h2 class="card-title text-base">สรุปกำไร-ขาดทุน</h2>
          <div class="divider my-1"></div>
          <div class="space-y-2 text-sm">
            <div class="flex justify-between">
              <span class="text-base-content/70">รายรับจากการชำระเงิน</span>
              <span class="text-success font-medium">+฿{{ fmt(report.total_revenue) }}</span>
            </div>
            <div class="flex justify-between">
              <span class="text-base-content/70">หัก: Refund คืนให้ลูกค้า</span>
              <span class="text-error font-medium">-฿{{ fmt(report.total_refunds) }}</span>
            </div>
            <div class="flex justify-between">
              <span class="text-base-content/70">หัก: รายจ่ายพนักงาน</span>
              <span class="text-error font-medium">-฿{{ fmt(report.total_expenses) }}</span>
            </div>
            <div class="divider my-1"></div>
            <div class="flex justify-between font-bold text-base">
              <span>กำไรสุทธิ</span>
              <span :class="report.net >= 0 ? 'text-success' : 'text-error'">
                {{ report.net >= 0 ? '+' : '' }}฿{{ fmt(report.net) }}
              </span>
            </div>
          </div>
        </div>
      </div>

    </template>
  </div>
</template>
