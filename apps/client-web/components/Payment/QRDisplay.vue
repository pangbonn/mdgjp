<template>
  <div class="bg-white rounded-2xl border border-slate-200 shadow-sm p-5">
    <h3 class="font-bold text-forest text-sm mb-4 text-center">สแกน QR เพื่อชำระ {{ formatCurrency(amount) }}</h3>

    <div class="flex flex-col sm:flex-row items-center gap-6">
      <!-- QR Code (mock SVG placeholder) -->
      <div class="flex-shrink-0">
        <div class="w-44 h-44 rounded-2xl border-2 border-slate-200 bg-slate-50 flex items-center justify-center relative overflow-hidden">
          <!-- Mock QR pattern -->
          <svg viewBox="0 0 100 100" class="w-36 h-36 opacity-80" xmlns="http://www.w3.org/2000/svg">
            <rect x="5" y="5" width="35" height="35" rx="4" fill="none" stroke="#1B3329" stroke-width="3"/>
            <rect x="12" y="12" width="21" height="21" rx="2" fill="#1B3329"/>
            <rect x="60" y="5" width="35" height="35" rx="4" fill="none" stroke="#1B3329" stroke-width="3"/>
            <rect x="67" y="12" width="21" height="21" rx="2" fill="#1B3329"/>
            <rect x="5" y="60" width="35" height="35" rx="4" fill="none" stroke="#1B3329" stroke-width="3"/>
            <rect x="12" y="67" width="21" height="21" rx="2" fill="#1B3329"/>
            <rect x="48" y="48" width="6" height="6" fill="#1B3329"/>
            <rect x="58" y="48" width="6" height="6" fill="#1B3329"/>
            <rect x="68" y="48" width="6" height="6" fill="#1B3329"/>
            <rect x="78" y="48" width="6" height="6" fill="#1B3329"/>
            <rect x="88" y="48" width="6" height="6" fill="#1B3329"/>
            <rect x="48" y="58" width="6" height="6" fill="#1B3329"/>
            <rect x="68" y="58" width="6" height="6" fill="#1B3329"/>
            <rect x="48" y="68" width="6" height="6" fill="#1B3329"/>
            <rect x="58" y="68" width="6" height="6" fill="#1B3329"/>
            <rect x="78" y="68" width="6" height="6" fill="#1B3329"/>
            <rect x="48" y="78" width="6" height="6" fill="#1B3329"/>
            <rect x="68" y="78" width="6" height="6" fill="#1B3329"/>
            <rect x="88" y="78" width="6" height="6" fill="#1B3329"/>
            <rect x="48" y="88" width="6" height="6" fill="#1B3329"/>
            <rect x="78" y="88" width="6" height="6" fill="#1B3329"/>
            <rect x="88" y="88" width="6" height="6" fill="#1B3329"/>
          </svg>
          <!-- Expired overlay -->
          <div v-if="isExpired" class="absolute inset-0 bg-white/90 flex items-center justify-center rounded-2xl">
            <p class="text-red-500 font-bold text-sm text-center">QR หมดอายุ</p>
          </div>
        </div>
        <p class="text-center text-xs text-slate-400 mt-1">PromptPay</p>
      </div>

      <!-- Info + actions -->
      <div class="flex-1 w-full space-y-3">
        <div>
          <p class="text-slate-500 text-xs">ชำระให้</p>
          <p class="text-forest font-bold">บจก. มาร์ดา ทัวร์ จำกัด</p>
        </div>

        <div>
          <p class="text-slate-500 text-xs">จำนวนเงิน</p>
          <p class="text-primary font-bold text-xl">{{ formatCurrency(amount) }}</p>
        </div>

        <!-- Countdown -->
        <div v-if="!isExpired" class="flex items-center gap-2 bg-amber-50 rounded-xl px-3 py-2">
          <span class="material-symbols-outlined text-amber-600 text-sm">schedule</span>
          <span class="text-amber-700 text-sm font-medium">QR หมดอายุใน {{ countdown }}</span>
        </div>
        <div v-else class="bg-red-50 rounded-xl px-3 py-2">
          <p class="text-red-600 text-sm font-medium">QR หมดอายุแล้ว</p>
        </div>

        <div class="flex gap-2">
          <button
            class="flex-1 text-xs border border-slate-300 rounded-xl px-3 py-2 text-slate-600 hover:border-primary hover:text-primary transition"
            @click="copyAmount"
          >
            {{ copied ? '✓ คัดลอกแล้ว' : '📋 คัดลอกจำนวนเงิน' }}
          </button>
          <button
            v-if="isExpired"
            class="flex-1 text-xs bg-primary text-white rounded-xl px-3 py-2 font-bold"
            @click="emit('regenerate')"
          >สร้าง QR ใหม่</button>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup lang="ts">
import { formatCurrency, formatCountdown } from '~/utils/formatters'

const props = defineProps<{
  amount: number
  expiredIn?: number  // seconds, default 1800 (30 min)
}>()
const emit = defineEmits<{ 'regenerate': [] }>()

const remaining = ref(props.expiredIn ?? 1800)
const isExpired = computed(() => remaining.value <= 0)
const countdown = computed(() => formatCountdown(remaining.value))
const copied = ref(false)

let timer: ReturnType<typeof setInterval> | null = null
onMounted(() => {
  timer = setInterval(() => { if (remaining.value > 0) remaining.value-- }, 1000)
})
onUnmounted(() => { if (timer) clearInterval(timer) })

async function copyAmount() {
  await navigator.clipboard.writeText(String(props.amount)).catch(() => {})
  copied.value = true
  setTimeout(() => { copied.value = false }, 2000)
}
</script>
