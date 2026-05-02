<template>
  <div class="space-y-3">
    <h3 class="font-bold text-forest text-sm">จะชำระเงินเท่าไหร่?</h3>

    <!-- Full payment (default) -->
    <button
      class="w-full border-2 rounded-2xl p-4 text-left transition-all duration-200 relative"
      :class="modelValue === 'full'
        ? 'border-primary bg-green-50 shadow-md'
        : 'border-slate-200 bg-white hover:border-primary/50'"
      @click="emit('update:modelValue', 'full')"
    >
      <div class="absolute -top-3 right-4">
        <span class="bg-primary text-white text-xs font-bold px-3 py-1 rounded-full">⭐ แนะนำ</span>
      </div>

      <div class="flex items-start justify-between mt-1">
        <div>
          <p class="font-bold text-forest">💎 จ่ายเต็มจำนวน</p>
          <p class="text-primary font-bold text-xl mt-0.5">{{ formatCurrency(totalPrice) }}</p>
        </div>
        <div
          class="w-5 h-5 rounded-full border-2 flex items-center justify-center flex-shrink-0 mt-1"
          :class="modelValue === 'full' ? 'border-primary bg-primary' : 'border-slate-300'"
        >
          <div v-if="modelValue === 'full'" class="w-2 h-2 rounded-full bg-white" />
        </div>
      </div>

      <ul class="mt-2 space-y-1">
        <li class="text-sm text-green-700 flex items-center gap-2">
          <span class="text-green-600">✓</span> ยืนยันที่นั่ง 100% ทันที
        </li>
        <li class="text-sm text-green-700 flex items-center gap-2">
          <span class="text-green-600">✓</span> สบายใจ ไม่ต้องติดตามยอดค้างชำระ
        </li>
        <li class="text-sm text-slate-500 flex items-center gap-2">
          <span class="text-slate-400">💡</span> 67% ของลูกค้าเลือกวิธีนี้
        </li>
      </ul>
    </button>

    <!-- Deposit -->
    <button
      class="w-full border-2 rounded-2xl p-4 text-left transition-all duration-200"
      :class="modelValue === 'deposit'
        ? 'border-primary bg-green-50 shadow-md'
        : 'border-slate-200 bg-white hover:border-primary/50'"
      @click="emit('update:modelValue', 'deposit')"
    >
      <div class="flex items-start justify-between">
        <div>
          <p class="font-bold text-forest">มัดจำ {{ depositPercent }}%</p>
          <p class="text-forest font-bold text-xl mt-0.5">{{ formatCurrency(depositAmount) }}</p>
          <p class="text-slate-500 text-xs mt-1">
            ส่วนที่เหลือ {{ formatCurrency(remainingAmount) }} ชำระก่อนเดินทาง 7 วัน
          </p>
        </div>
        <div
          class="w-5 h-5 rounded-full border-2 flex items-center justify-center flex-shrink-0 mt-1"
          :class="modelValue === 'deposit' ? 'border-primary bg-primary' : 'border-slate-300'"
        >
          <div v-if="modelValue === 'deposit'" class="w-2 h-2 rounded-full bg-white" />
        </div>
      </div>
    </button>
  </div>
</template>

<script setup lang="ts">
import { formatCurrency, formatDepositAmount } from '~/utils/formatters'

const props = defineProps<{
  totalPrice: number
  depositPercent?: number
  modelValue: 'full' | 'deposit'
}>()

const emit = defineEmits<{ 'update:modelValue': [val: 'full' | 'deposit'] }>()

const pct = computed(() => props.depositPercent ?? 30)
const depositAmount  = computed(() => formatDepositAmount(props.totalPrice, pct.value))
const remainingAmount = computed(() => props.totalPrice - depositAmount.value)
</script>
