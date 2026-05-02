<template>
  <div class="max-w-2xl mx-auto px-4 py-6 space-y-6">

    <!-- ─── Review Card ───────────────────────────────────────────────────── -->
    <div class="bg-white rounded-2xl border border-slate-200 shadow-sm overflow-hidden">
      <div class="px-4 py-3 bg-slate-50 border-b border-slate-100 flex items-center justify-between">
        <h3 class="font-bold text-forest text-sm">ข้อมูลการจอง</h3>
        <button class="text-xs text-primary font-medium hover:underline flex items-center gap-1" @click="emit('edit-step', 1)"><Pencil :size="11" /> แก้ไข</button>
      </div>
      <div class="px-4 py-3 space-y-2 text-sm">
        <div class="flex justify-between"><span class="text-slate-500">ทัวร์</span><span class="text-forest font-medium text-right max-w-[60%]">{{ draft.tourTitle }}</span></div>
        <div class="flex justify-between"><span class="text-slate-500">แพ็คเกจ</span><span class="text-forest font-medium">{{ draft.packageName }}</span></div>
        <div class="flex justify-between"><span class="text-slate-500">วันเดินทาง</span><span class="text-forest font-medium">{{ draft.selectedDate }}</span></div>
        <div class="flex justify-between"><span class="text-slate-500">ผู้โดยสาร</span><span class="text-forest font-medium">{{ totalPaxText }}</span></div>
        <div v-if="draft.pickupPointName" class="flex justify-between">
          <span class="text-slate-500">จุดขึ้นรถ</span>
          <span class="text-forest font-medium text-right max-w-[60%]">
            {{ draft.pickupPointName }}
            <span v-if="draft.pickupPointTime" class="text-slate-400 font-normal"> · {{ draft.pickupPointTime }} น.</span>
          </span>
        </div>
      </div>
    </div>

    <!-- ─── Traveler Summary ──────────────────────────────────────────────── -->
    <div class="bg-white rounded-2xl border border-slate-200 shadow-sm overflow-hidden">
      <div class="px-4 py-3 bg-slate-50 border-b border-slate-100 flex items-center justify-between">
        <h3 class="font-bold text-forest text-sm">ผู้โดยสาร</h3>
        <button class="text-xs text-primary font-medium hover:underline flex items-center gap-1" @click="emit('edit-step', 2)"><Pencil :size="11" /> แก้ไข</button>
      </div>
      <ul class="divide-y divide-slate-100">
        <li
          v-for="(t, i) in draft.travelers"
          :key="i"
          class="px-4 py-2.5 flex items-center justify-between text-sm"
        >
          <span class="text-forest font-medium">
            {{ i + 1 }}. {{ t.title }} {{ t.firstNameTh }} {{ t.lastNameTh }}
          </span>
          <span class="text-lg">{{ foodIcon(t.food) }}</span>
        </li>
      </ul>
    </div>

    <!-- ─── Coupon Input ───────────────────────────────────────────────────── -->
    <div class="bg-white rounded-2xl border border-slate-200 shadow-sm p-4">
      <p class="font-bold text-forest text-sm mb-3 flex items-center gap-1.5"><Ticket :size="15" /> มีโค้ดส่วนลดไหม?</p>
      <div class="flex gap-2">
        <input
          v-model="couponInput"
          type="text"
          placeholder="ใส่โค้ดส่วนลด"
          class="flex-1 border border-slate-300 rounded-xl px-3 py-2.5 text-sm text-forest focus:ring-2 focus:ring-primary focus:border-primary outline-none uppercase tracking-wider"
          @input="onCouponInput"
        />
        <button
          v-if="coupon.couponResult.value"
          class="px-4 py-2 text-slate-400 hover:text-red-500"
          @click="coupon.clearCoupon(); couponInput = ''"
        ><X :size="16" /></button>
      </div>

      <!-- Loading -->
      <p v-if="coupon.isValidating.value" class="text-slate-400 text-xs mt-2 flex items-center gap-1">
        <span class="inline-block w-3 h-3 border-2 border-primary/30 border-t-primary rounded-full animate-spin" />
        กำลังตรวจสอบ...
      </p>
      <!-- Success -->
      <div v-else-if="coupon.couponResult.value" class="flex items-center gap-2 mt-2">
        <CheckCircle2 :size="15" class="text-green-600 shrink-0" />
        <span class="text-green-600 text-sm font-bold">{{ coupon.couponResult.value.code }}</span>
        <span class="text-green-600 text-sm">— {{ coupon.couponResult.value.label }}</span>
        <span class="text-green-600 text-sm font-bold ml-auto">ประหยัด {{ formatCurrency(coupon.couponResult.value.discountAmount) }}</span>
      </div>
      <!-- Error -->
      <p v-else-if="coupon.couponError.value" class="text-red-500 text-xs mt-2 flex items-center gap-1">
        <XCircle :size="13" /> {{ coupon.couponError.value }}
      </p>
    </div>

    <!-- ─── Order Summary ─────────────────────────────────────────────────── -->
    <div class="bg-white rounded-2xl border border-slate-200 shadow-sm p-4">
      <h3 class="font-bold text-forest text-sm mb-3">สรุปยอด</h3>
      <div class="space-y-2 text-sm">
        <div class="flex justify-between text-slate-600">
          <span>{{ draft.packageName }} × {{ totalPax }} คน</span>
          <span>{{ formatCurrency(subtotal) }}</span>
        </div>
        <!-- Pickup price delta -->
        <div v-if="draft.pickupPriceDelta > 0" class="flex justify-between text-slate-600">
          <span>จุดรับ: {{ draft.pickupPointName }}</span>
          <span>{{ formatCurrency(draft.pickupPriceDelta) }}</span>
        </div>
        <!-- Rental items -->
        <div v-if="draft.rentalTotal > 0" class="flex justify-between text-slate-600">
          <span>ค่าเช่าอุปกรณ์ ({{ draft.rentalItems.length }} รายการ)</span>
          <span>{{ formatCurrency(draft.rentalTotal) }}</span>
        </div>
        <div v-if="coupon.couponResult.value" class="flex justify-between text-green-600">
          <span>ส่วนลด {{ coupon.couponResult.value.code }}</span>
          <span>−{{ formatCurrency(coupon.couponResult.value.discountAmount) }}</span>
        </div>
        <div class="border-t border-slate-100 pt-2 flex justify-between font-bold text-forest text-base">
          <span>ยอดรวมทั้งสิ้น</span>
          <span>{{ formatCurrency(finalTotal) }}</span>
        </div>
        <div class="flex justify-between text-slate-500 text-xs">
          <span>มัดจำขั้นต่ำ 30%</span>
          <span>{{ formatCurrency(depositAmount) }}</span>
        </div>
      </div>

      <!-- Early Bird alert -->
      <div v-if="hasEarlyBird" class="mt-3 bg-amber-50 border border-amber-200 rounded-xl px-3 py-2 text-xs text-amber-700 flex items-center gap-2">
        <Zap :size="13" class="shrink-0" />
        <span>ราคา Early Bird — จองตอนนี้ประหยัดกว่าราคาปกติ</span>
      </div>
    </div>

    <!-- ─── Cancellation Policy (Reframed) ───────────────────────────────── -->
    <div class="bg-green-50 rounded-2xl border border-green-200 p-4">
      <p class="font-bold text-forest text-sm mb-2 flex items-center gap-1.5"><ShieldCheck :size="15" class="text-green-600" /> นโยบายยืดหยุ่น — คุณสามารถ...</p>
      <ul class="space-y-1.5 text-sm">
        <li class="flex items-start gap-2 text-green-800">
          <Check :size="14" class="text-green-600 flex-shrink-0 mt-0.5" />
          ยกเลิกฟรี 100% หากยกเลิกก่อน 15 วันเดินทาง
        </li>
        <li class="flex items-start gap-2 text-green-800">
          <Check :size="14" class="text-green-600 flex-shrink-0 mt-0.5" />
          รับเครดิตทริปหน้า หากยกเลิก 7–14 วันก่อนเดินทาง
        </li>
      </ul>
      <details class="mt-2">
        <summary class="text-xs text-slate-400 cursor-pointer hover:text-slate-600">อ่านนโยบายฉบับเต็ม ›</summary>
        <p class="text-xs text-slate-500 mt-2 leading-relaxed">
          ยกเลิกน้อยกว่า 7 วันก่อนเดินทาง: ขอสงวนสิทธิ์ไม่คืนเงินทุกกรณี
        </p>
      </details>
    </div>

    <!-- ─── Checkbox Micro-Commitment ──────────────────────────────────────── -->
    <label class="flex items-start gap-3 cursor-pointer group">
      <input
        v-model="agreed"
        type="checkbox"
        class="mt-0.5 w-4 h-4 rounded border-slate-300 text-primary focus:ring-primary"
      />
      <span class="text-sm text-slate-600 group-hover:text-forest transition">
        ฉันยืนยันว่าข้อมูลทั้งหมดถูกต้อง และยอมรับนโยบายการจองและการยกเลิก
      </span>
    </label>

    <!-- ─── Auth Gate ─────────────────────────────────────────────────────── -->
    <div v-if="!isLoggedIn" class="bg-slate-50 rounded-2xl border border-slate-200 p-5 text-center">
      <p class="font-bold text-forest text-base mb-1 flex items-center justify-center gap-1.5"><KeyRound :size="18" /> ขั้นตอนสุดท้าย</p>
      <p class="text-slate-500 text-sm mb-4">ยืนยันตัวตนเพื่อรับที่นั่งของคุณ<br/>ข้อมูลที่กรอกไว้จะถูกบันทึกโดยอัตโนมัติ</p>
      <button
        class="w-full flex items-center justify-center gap-2 bg-white border-2 border-slate-300 rounded-xl px-4 py-3 font-bold text-forest hover:border-primary hover:shadow-sm transition disabled:opacity-50"
        :disabled="!agreed"
        @click="emit('google-login')"
      >
        <svg class="w-5 h-5" viewBox="0 0 24 24">
          <path fill="#4285F4" d="M22.56 12.25c0-.78-.07-1.53-.2-2.25H12v4.26h5.92c-.26 1.37-1.04 2.53-2.21 3.31v2.77h3.57c2.08-1.92 3.28-4.74 3.28-8.09z"/>
          <path fill="#34A853" d="M12 23c2.97 0 5.46-.98 7.28-2.66l-3.57-2.77c-.98.66-2.23 1.06-3.71 1.06-2.86 0-5.29-1.93-6.16-4.53H2.18v2.84C3.99 20.53 7.7 23 12 23z"/>
          <path fill="#FBBC05" d="M5.84 14.09c-.22-.66-.35-1.36-.35-2.09s.13-1.43.35-2.09V7.07H2.18C1.43 8.55 1 10.22 1 12s.43 3.45 1.18 4.93l3.66-2.84z"/>
          <path fill="#EA4335" d="M12 5.38c1.62 0 3.06.56 4.21 1.64l3.15-3.15C17.45 2.09 14.97 1 12 1 7.7 1 3.99 3.47 2.18 7.07l3.66 2.84c.87-2.6 3.3-4.53 6.16-4.53z"/>
        </svg>
        ยืนยันด้วย Google — ฟรี
      </button>
      <p class="text-xs text-slate-400 mt-2 flex items-center justify-center gap-1"><Lock :size="11" /> ปลอดภัย · ไม่โพสต์บน Facebook ของคุณ</p>
    </div>

    <!-- ─── Confirm Button (logged in) ───────────────────────────────────── -->
    <div v-else class="space-y-3">
      <p v-if="confirmError" class="text-red-500 text-sm text-center">{{ confirmError }}</p>
      <button
        class="w-full bg-primary text-white font-bold py-4 rounded-2xl text-base hover:bg-leaf transition-colors shadow-sm disabled:opacity-50 flex items-center justify-center gap-2"
        :disabled="!agreed || isSubmitting"
        @click="handleConfirm"
      >
        <span v-if="isSubmitting" class="inline-block w-4 h-4 border-2 border-white/40 border-t-white rounded-full animate-spin" />
        <CheckCircle2 v-if="!isSubmitting" :size="16" />
        {{ isSubmitting ? 'กำลังสร้างการจอง...' : 'ยืนยันและไปชำระเงิน' }}
      </button>
      <p class="text-center text-xs text-slate-400 flex items-center justify-center gap-1"><Lock :size="11" /> ชำระเงินผ่านระบบเข้ารหัส SSL 256-bit</p>
    </div>

    <!-- Back button -->
    <button
      class="w-full border-2 border-slate-300 text-slate-600 font-semibold py-3.5 rounded-2xl text-sm hover:border-primary hover:text-primary transition flex items-center justify-center gap-1.5"
      @click="emit('back')"
    >
      <ArrowLeft :size="16" /> ย้อนกลับ
    </button>

  </div>
</template>

<script setup lang="ts">
import { Pencil, Ticket, X, CheckCircle2, XCircle, Zap, ShieldCheck, Check, KeyRound, Lock, ArrowLeft } from 'lucide-vue-next'
import type { BookingDraft, FoodType } from '~/types/booking'
import { useCoupon } from '~/composables/useCoupon'
import { formatCurrency, formatDepositAmount } from '~/utils/formatters'

const props = defineProps<{
  draft: BookingDraft
  isLoggedIn: boolean
  isSubmitting?: boolean
  hasEarlyBird?: boolean
}>()

const emit = defineEmits<{
  'update:coupon': [code: string, amount: number]
  'confirm': []
  'back': []
  'edit-step': [step: number]
  'google-login': []
}>()

const agreed       = ref(false)
const couponInput  = ref('')
const confirmError = ref('')
const coupon = useCoupon()

const totalPax = computed(() => props.draft.numAdults + props.draft.numChildren + props.draft.numInfants)
const totalPaxText = computed(() => {
  const parts = []
  if (props.draft.numAdults   > 0) parts.push(`ผู้ใหญ่ ${props.draft.numAdults} คน`)
  if (props.draft.numChildren > 0) parts.push(`เด็ก ${props.draft.numChildren} คน`)
  if (props.draft.numInfants  > 0) parts.push(`เด็กอ่อน ${props.draft.numInfants} คน`)
  return parts.join(' · ')
})

const subtotal = computed(() =>
  props.draft.pricePerAdult  * props.draft.numAdults +
  props.draft.pricePerChild  * props.draft.numChildren +
  props.draft.pricePerInfant * props.draft.numInfants
)
const finalTotal = computed(() =>
  subtotal.value +
  (props.draft.pickupPriceDelta ?? 0) +
  (props.draft.rentalTotal ?? 0) -
  coupon.discountAmount.value
)
const depositAmount = computed(() => formatDepositAmount(finalTotal.value, 30))

// Watch coupon changes → notify parent
watch([() => coupon.couponResult.value, finalTotal], () => {
  emit('update:coupon', couponInput.value, coupon.discountAmount.value)
})

function onCouponInput() {
  coupon.validateCoupon(couponInput.value, subtotal.value + (props.draft.pickupPriceDelta ?? 0) + (props.draft.rentalTotal ?? 0))
}

const foodIconMap: Record<FoodType, string> = {
  none: '🍽️', vegetarian: '🥗', vegan: '🌱', halal: '☪️', allergy: '⚠️', other: '📝',
}
function foodIcon(f: FoodType): string { return foodIconMap[f] ?? '🍽️' }

function handleConfirm() {
  if (!agreed.value) {
    confirmError.value = 'กรุณายืนยันว่าข้อมูลถูกต้อง'
    return
  }
  confirmError.value = ''
  emit('confirm')
}
</script>
