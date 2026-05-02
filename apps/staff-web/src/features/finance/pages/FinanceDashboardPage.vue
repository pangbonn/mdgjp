<script setup lang="ts">
import { onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { useFinanceStore } from '@/stores/financeStore'
import { useAuthStore } from '@/stores/authStore'

const router       = useRouter()
const financeStore = useFinanceStore()
const authStore    = useAuthStore()

onMounted(() => financeStore.fetchSummary())

function fmt(n: number) {
  return n.toLocaleString('th-TH', { minimumFractionDigits: 2 })
}
</script>

<template>
  <div class="p-6 space-y-6 max-w-5xl mx-auto">

    <!-- Header -->
    <div>
      <h1 class="text-2xl font-bold">Finance Dashboard</h1>
      <p class="text-base-content/50 text-sm mt-0.5">ภาพรวมการเงิน — เดือนนี้</p>
    </div>

    <!-- Loading -->
    <div v-if="financeStore.loading" class="flex justify-center py-12">
      <span class="loading loading-spinner loading-lg text-primary"></span>
    </div>

    <template v-else>

      <!-- รายการรอดำเนินการ -->
      <div class="grid grid-cols-1 sm:grid-cols-3 gap-4">

        <!-- สลิปรอตรวจ -->
        <div
          class="card bg-base-100 border border-base-200 cursor-pointer hover:border-warning transition-colors"
          @click="router.push({ name: 'slip-verification' })"
        >
          <div class="card-body p-5">
            <div class="text-xs text-base-content/50 uppercase tracking-wide">สลิปรอตรวจ</div>
            <div class="text-3xl font-bold text-warning mt-1">
              {{ financeStore.summary.pending_slips }}
            </div>
            <div class="text-sm text-base-content/60">รายการ</div>
          </div>
        </div>

        <!-- Refund รออนุมัติ -->
        <div
          v-if="authStore.permissions.includes('payments.refund') || authStore.permissions.includes('payments.refund_deposit')"
          class="card bg-base-100 border border-base-200 cursor-pointer hover:border-error transition-colors"
          @click="router.push({ name: 'finance-refunds' })"
        >
          <div class="card-body p-5">
            <div class="text-xs text-base-content/50 uppercase tracking-wide">Refund รออนุมัติ</div>
            <div class="text-3xl font-bold text-error mt-1">
              {{ financeStore.summary.pending_refunds }}
            </div>
            <div class="text-sm text-base-content/60">รายการ</div>
          </div>
        </div>

        <!-- Expense รออนุมัติ -->
        <div
          v-if="authStore.permissions.includes('finance.manage_expense')"
          class="card bg-base-100 border border-base-200 cursor-pointer hover:border-info transition-colors"
          @click="router.push({ name: 'finance-expenses' })"
        >
          <div class="card-body p-5">
            <div class="text-xs text-base-content/50 uppercase tracking-wide">รายจ่ายรออนุมัติ</div>
            <div class="text-3xl font-bold text-info mt-1">
              {{ financeStore.summary.pending_expenses }}
            </div>
            <div class="text-sm text-base-content/60">รายการ</div>
          </div>
        </div>

      </div>

      <!-- สรุปเดือนนี้ -->
      <div class="card bg-base-100 border border-base-200">
        <div class="card-body">
          <h2 class="card-title text-base">สรุปเดือนนี้</h2>
          <div class="divider my-1"></div>

          <div class="space-y-3">
            <!-- รายรับ -->
            <div class="flex justify-between items-center">
              <span class="text-base-content/70">รายรับ (payments อนุมัติแล้ว)</span>
              <span class="font-semibold text-success">
                +฿{{ fmt(financeStore.summary.total_revenue) }}
              </span>
            </div>
            <!-- Refund ที่คืนแล้ว -->
            <div class="flex justify-between items-center">
              <span class="text-base-content/70">Refund ที่อนุมัติแล้ว</span>
              <span class="font-semibold text-error">
                -฿{{ fmt(financeStore.summary.total_refunds) }}
              </span>
            </div>
            <!-- รายจ่าย -->
            <div class="flex justify-between items-center">
              <span class="text-base-content/70">รายจ่ายที่อนุมัติแล้ว</span>
              <span class="font-semibold text-error">
                -฿{{ fmt(financeStore.summary.total_expenses) }}
              </span>
            </div>
            <div class="divider my-1"></div>
            <!-- กำไรสุทธิ -->
            <div class="flex justify-between items-center">
              <span class="font-semibold">รายรับสุทธิ</span>
              <span
                class="font-bold text-lg"
                :class="
                  financeStore.summary.total_revenue
                  - financeStore.summary.total_refunds
                  - financeStore.summary.total_expenses >= 0
                    ? 'text-success'
                    : 'text-error'
                "
              >
                ฿{{ fmt(
                  financeStore.summary.total_revenue
                  - financeStore.summary.total_refunds
                  - financeStore.summary.total_expenses
                ) }}
              </span>
            </div>
          </div>
        </div>
      </div>

      <!-- Quick actions -->
      <div class="flex flex-wrap gap-3">
        <button
          v-if="authStore.permissions.includes('payments.refund') || authStore.permissions.includes('payments.refund_deposit')"
          class="btn btn-outline btn-sm"
          @click="router.push({ name: 'finance-refunds' })"
        >จัดการ Refund</button>
        <button
          class="btn btn-outline btn-sm"
          @click="router.push({ name: 'finance-expenses' })"
        >รายการรายจ่าย</button>
        <button
          v-if="authStore.permissions.includes('finance.read_reports')"
          class="btn btn-outline btn-sm"
          @click="router.push({ name: 'finance-report' })"
        >รายงานการเงิน</button>
      </div>

    </template>
  </div>
</template>
