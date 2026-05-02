<template>
  <div
    class="rounded-2xl border-2 p-4 transition-all duration-200"
    :class="isPrimary ? 'border-primary shadow-sm' : 'border-slate-200'"
  >
    <!-- Header -->
    <div class="flex items-center justify-between mb-3">
      <div class="flex items-center gap-2">
        <div
          class="w-8 h-8 rounded-lg flex items-center justify-center text-xs font-bold"
          :style="{ backgroundColor: bankInfo?.color ?? '#ccc', color: bankInfo?.textColor ?? '#fff' }"
        >
          {{ bankInfo?.code ?? '?' }}
        </div>
        <span class="font-bold text-forest text-sm">{{ bankInfo?.name ?? bank.bankCode }}</span>
      </div>
      <span v-if="isPrimary" class="text-xs bg-primary text-white font-bold px-2 py-0.5 rounded-full">หลัก</span>
    </div>

    <!-- Account info -->
    <div class="space-y-1 text-sm mb-3">
      <div class="flex justify-between items-center">
        <span class="text-slate-500 text-xs">ชื่อบัญชี</span>
        <span class="text-forest font-medium text-right">{{ bank.accountName }}</span>
      </div>
      <div class="flex justify-between items-center">
        <span class="text-slate-500 text-xs">เลขที่บัญชี</span>
        <div class="flex items-center gap-2">
          <span class="text-forest font-mono font-bold tracking-wider">{{ formatAccountNo(bank.accountNumber) }}</span>
          <button
            class="text-xs text-primary hover:underline"
            @click="copyAccountNo"
          >{{ copiedNo ? '✓' : '📋' }}</button>
        </div>
      </div>
    </div>

    <!-- Amount copy -->
    <div class="bg-slate-50 rounded-xl px-3 py-2 flex items-center justify-between">
      <div>
        <p class="text-xs text-slate-500">โอนจำนวนเงิน</p>
        <p class="text-primary font-bold text-lg">{{ formatCurrency(amount) }}</p>
      </div>
      <button
        class="text-xs border border-primary text-primary rounded-xl px-3 py-1.5 hover:bg-green-50 transition"
        @click="copyAmount"
      >{{ copiedAmt ? '✓ คัดลอกแล้ว' : '📋 คัดลอก' }}</button>
    </div>
  </div>
</template>

<script setup lang="ts">
import type { MockBankAccount } from '~/types/booking'
import { getBankByCode } from '~/utils/banks'
import { formatCurrency } from '~/utils/formatters'

const props = defineProps<{
  bank: MockBankAccount
  amount: number
  isPrimary?: boolean
}>()

const bankInfo = computed(() => getBankByCode(props.bank.bankCode))
const copiedNo  = ref(false)
const copiedAmt = ref(false)

function formatAccountNo(no: string): string {
  // xxx-x-xxxxx-x format
  if (no.length === 10) {
    return `${no.slice(0,3)}-${no.slice(3,4)}-${no.slice(4,9)}-${no.slice(9)}`
  }
  return no
}

async function copyAccountNo() {
  await navigator.clipboard.writeText(props.bank.accountNumber).catch(() => {})
  copiedNo.value = true
  setTimeout(() => { copiedNo.value = false }, 2000)
}

async function copyAmount() {
  await navigator.clipboard.writeText(String(props.amount)).catch(() => {})
  copiedAmt.value = true
  setTimeout(() => { copiedAmt.value = false }, 2000)
}
</script>
