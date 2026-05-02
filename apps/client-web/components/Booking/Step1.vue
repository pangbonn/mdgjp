<template>
  <div class="max-w-2xl mx-auto px-4 py-6 space-y-8">

    <!-- ─── Tour Summary Card (mobile only — desktop shows sidebar) ────── -->
    <div class="lg:hidden bg-white rounded-2xl border border-slate-200 shadow-sm overflow-hidden flex gap-4 p-4">
      <img :src="pkg.tourImage" :alt="pkg.tourTitle" class="w-20 h-20 rounded-xl object-cover flex-shrink-0" />
      <div class="min-w-0">
        <h2 class="text-forest font-bold text-lg leading-tight line-clamp-2">{{ pkg.tourTitle }}</h2>
        <p class="text-slate-500 text-sm mt-1 flex items-center gap-1">
          <MapPin :size="13" class="shrink-0" />
          {{ pkg.tourLocation }} &nbsp;·&nbsp; {{ pkg.tourDurationDays }} วัน {{ pkg.tourDurationNights }} คืน
        </p>
        <p class="text-slate-500 text-sm mt-0.5">
          <span class="text-amber-500">★</span> {{ pkg.tourRating }} &nbsp;·&nbsp; จอง {{ pkg.tourBookingCount }} ครั้ง
        </p>
      </div>
    </div>

    <!-- ─── Package Selector ─────────────────────────────────────────────── -->
    <section>
      <h3 class="text-forest font-bold text-base mb-3">เลือกแพ็คเกจ</h3>

      <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
        <div
          v-for="p in pkg.packages"
          :key="p.id"
          class="border-2 rounded-2xl p-4 cursor-pointer transition-all duration-200 relative"
          :class="modelValue.selectedPackageId === p.id
            ? 'border-primary bg-green-50 shadow-md'
            : 'border-slate-200 bg-white hover:border-primary/50'"
          @click="selectPackage(p.id)"
        >
          <!-- Recommended badge -->
          <div v-if="p.recommended" class="absolute -top-3 left-4">
            <span class="bg-primary text-white text-xs font-bold px-3 py-1 rounded-full flex items-center gap-1"><Star :size="11" class="fill-white" /> แนะนำ</span>
          </div>

          <div class="flex items-start justify-between mb-3 mt-1">
            <div>
              <p class="font-bold text-forest text-base">{{ p.name }}</p>
              <p class="text-primary font-bold text-lg">{{ formatCurrency(p.priceAdult) }} <span class="text-slate-400 text-sm font-normal">/ คน</span></p>
            </div>
            <div
              class="w-5 h-5 rounded-full border-2 flex items-center justify-center flex-shrink-0 mt-1"
              :class="modelValue.selectedPackageId === p.id ? 'border-primary bg-primary' : 'border-slate-300'"
            >
              <div v-if="modelValue.selectedPackageId === p.id" class="w-2 h-2 rounded-full bg-white" />
            </div>
          </div>

          <ul class="space-y-1.5 text-sm">
            <li v-for="inc in p.inclusions" :key="inc" class="flex items-start gap-2">
              <Check :size="13" class="text-primary flex-shrink-0 mt-0.5" />
              <span class="text-slate-600">{{ inc }}</span>
            </li>
          </ul>
        </div>
      </div>

      <!-- Social Proof -->
      <p class="text-center text-sm text-slate-500 mt-3">
        💡 <strong class="text-forest">93%</strong> ของลูกค้าเลือก Premium
      </p>
    </section>

    <!-- ─── Date Picker ───────────────────────────────────────────────────── -->
    <section>
      <h3 class="text-forest font-bold text-base mb-3">เลือกวันเดินทาง</h3>

      <!-- Early Bird countdown (ถ้ามี) -->
      <div v-if="hasEarlyBird" class="bg-amber-50 border border-amber-200 rounded-xl px-4 py-2.5 mb-3 flex items-center gap-2">
        <Tag :size="15" class="text-amber-500 shrink-0" />
        <span class="text-amber-700 text-sm font-medium">
          ราคา Early Bird หมดอายุใน <strong>{{ earlyBirdCountdown }}</strong>
        </span>
      </div>

      <div class="grid grid-cols-2 sm:grid-cols-3 gap-3">
        <button
          v-for="d in pkg.dates"
          :key="d.isoDate"
          :disabled="d.status === 'full'"
          class="border-2 rounded-xl p-3 text-left transition-all duration-200 relative"
          :class="[
            modelValue.selectedDate === d.label
              ? 'border-primary bg-green-50 shadow-sm'
              : d.status === 'full'
                ? 'border-slate-200 bg-slate-50 opacity-50 cursor-not-allowed'
                : 'border-slate-200 bg-white hover:border-primary/50 cursor-pointer'
          ]"
          @click="d.status !== 'full' && selectDate(d)"
        >
          <!-- Status dot -->
          <div class="flex items-center gap-1.5 mb-1.5">
            <span
              class="w-2 h-2 rounded-full flex-shrink-0"
              :class="{
                'bg-emerald-500': d.status === 'available',
                'bg-amber-500':   d.status === 'almost',
                'bg-red-500':     d.status === 'full',
              }"
            />
            <span class="text-xs text-slate-500">
              {{ d.status === 'full' ? 'เต็ม' : d.status === 'almost' ? 'ใกล้เต็ม' : 'ว่าง' }}
            </span>
          </div>

          <p class="font-bold text-forest text-sm leading-tight">{{ d.label }}</p>

          <p v-if="d.status !== 'full'" class="text-xs text-slate-500 mt-1">
            เหลือ {{ d.seatsLeft }} ที่
          </p>

          <!-- Viewers social proof -->
          <p v-if="d.viewersCount > 1" class="text-xs text-amber-600 mt-0.5 flex items-center gap-1">
            <Eye :size="11" class="shrink-0" />
            {{ d.viewersCount }} คนดูอยู่
          </p>

          <!-- Selected indicator -->
          <div
            v-if="modelValue.selectedDate === d.label"
            class="absolute top-2 right-2 w-4 h-4 bg-primary rounded-full flex items-center justify-center"
          >
            <Check :size="11" class="text-white" />
          </div>
        </button>
      </div>
    </section>

    <!-- ─── Pax Counter ───────────────────────────────────────────────────── -->
    <section>
      <h3 class="text-forest font-bold text-base mb-3">จำนวนผู้เดินทาง</h3>

      <div class="bg-white rounded-2xl border border-slate-200 overflow-hidden divide-y divide-slate-100">
        <!-- Adults -->
        <div class="flex items-center justify-between px-4 py-3.5">
          <div>
            <p class="font-medium text-forest text-sm">ผู้ใหญ่</p>
            <p class="text-xs text-slate-400">อายุ {{ pkg.tourMinAge }} ปีขึ้นไป · {{ formatCurrency(selectedPkg?.priceAdult ?? 0) }}/คน</p>
          </div>
          <div class="flex items-center gap-3">
            <button
              class="w-9 h-9 rounded-full border-2 border-slate-300 flex items-center justify-center text-slate-600 font-bold text-lg transition hover:border-primary hover:text-primary disabled:opacity-40"
              :disabled="modelValue.numAdults <= 1"
              @click="decrement('adults')"
            >−</button>
            <span class="text-forest font-bold text-lg w-5 text-center">{{ modelValue.numAdults }}</span>
            <button
              class="w-9 h-9 rounded-full border-2 border-slate-300 flex items-center justify-center text-slate-600 font-bold text-lg transition hover:border-primary hover:text-primary disabled:opacity-40"
              :disabled="totalPax >= maxSeats"
              @click="increment('adults')"
            >+</button>
          </div>
        </div>

        <!-- Children -->
        <div class="flex items-center justify-between px-4 py-3.5">
          <div>
            <p class="font-medium text-forest text-sm">เด็ก</p>
            <p class="text-xs text-slate-400">อายุ 4–11 ปี · {{ formatCurrency(selectedPkg?.priceChild ?? 0) }}/คน</p>
          </div>
          <div class="flex items-center gap-3">
            <button
              class="w-9 h-9 rounded-full border-2 border-slate-300 flex items-center justify-center text-slate-600 font-bold text-lg transition hover:border-primary hover:text-primary disabled:opacity-40"
              :disabled="modelValue.numChildren <= 0"
              @click="decrement('children')"
            >−</button>
            <span class="text-forest font-bold text-lg w-5 text-center">{{ modelValue.numChildren }}</span>
            <button
              class="w-9 h-9 rounded-full border-2 border-slate-300 flex items-center justify-center text-slate-600 font-bold text-lg transition hover:border-primary hover:text-primary disabled:opacity-40"
              :disabled="totalPax >= maxSeats"
              @click="increment('children')"
            >+</button>
          </div>
        </div>

        <!-- Infants -->
        <div class="flex items-center justify-between px-4 py-3.5">
          <div>
            <p class="font-medium text-forest text-sm">เด็กอ่อน</p>
            <p class="text-xs text-slate-400">อายุต่ำกว่า 4 ปี · ฟรี</p>
          </div>
          <div class="flex items-center gap-3">
            <button
              class="w-9 h-9 rounded-full border-2 border-slate-300 flex items-center justify-center text-slate-600 font-bold text-lg transition hover:border-primary hover:text-primary disabled:opacity-40"
              :disabled="modelValue.numInfants <= 0"
              @click="decrement('infants')"
            >−</button>
            <span class="text-forest font-bold text-lg w-5 text-center">{{ modelValue.numInfants }}</span>
            <button
              class="w-9 h-9 rounded-full border-2 border-slate-300 flex items-center justify-center text-slate-600 font-bold text-lg transition hover:border-primary hover:text-primary disabled:opacity-40"
              :disabled="totalPax >= maxSeats"
              @click="increment('infants')"
            >+</button>
          </div>
        </div>
      </div>

      <!-- Price Preview -->
      <div class="bg-green-50 rounded-xl border border-green-200 px-4 py-3 mt-3 flex items-center justify-between">
        <p class="text-slate-600 text-sm">
          {{ selectedPkg?.name }} × {{ totalPax }} คน
        </p>
        <p class="text-forest font-bold text-lg">{{ formatCurrency(subtotal) }}</p>
      </div>
    </section>

    <!-- ─── Pickup Point ──────────────────────────────────────────────────── -->
    <section v-if="pkg.pickupPoints.length > 0">
      <h3 class="text-forest font-bold text-base mb-1">จุดรับผู้โดยสาร (จุดขึ้นรถ)</h3>
      <p class="text-sm text-slate-500 mb-3">เลือกจุดที่สะดวก — ราคาอาจแตกต่างตามจุดรับ</p>

      <div class="space-y-3">
        <!-- Pickup point cards -->
        <div
          v-for="pt in sortedPickupPoints"
          :key="pt.id"
          class="border-2 rounded-2xl p-4 cursor-pointer transition-all duration-200"
          :class="modelValue.pickupPointId === pt.id
            ? 'border-primary bg-green-50 shadow-md'
            : 'border-slate-200 bg-white hover:border-primary/50'"
          @click="selectPickup(pt.id)"
        >
          <div class="flex items-start justify-between gap-3">
            <div class="flex-1 min-w-0">
              <div class="flex items-center flex-wrap gap-2 mb-1">
                <p class="font-bold text-forest text-sm">{{ pt.name }}</p>
                <span
                  v-if="pt.priceDeltaAdult > 0"
                  class="text-xs bg-amber-50 text-amber-700 font-semibold px-2 py-0.5 rounded-full border border-amber-200"
                >+{{ formatCurrency(pt.priceDeltaAdult) }}/คน</span>
                <span
                  v-else
                  class="text-xs bg-green-50 text-green-700 font-semibold px-2 py-0.5 rounded-full border border-green-200"
                >ไม่มีค่าเพิ่ม</span>
              </div>
              <p class="text-slate-500 text-sm flex items-start gap-1.5">
                <MapPin :size="13" class="shrink-0 mt-0.5" />
                {{ pt.address }}
              </p>
              <p class="text-slate-500 text-sm flex items-center gap-1.5 mt-0.5">
                <Clock :size="13" class="shrink-0" />
                รับเวลา {{ pt.pickupTime }} น.
              </p>
              <p v-if="pt.notes" class="text-xs text-slate-400 mt-1 ml-5">{{ pt.notes }}</p>
            </div>
            <div
              class="w-5 h-5 rounded-full border-2 flex items-center justify-center flex-shrink-0 mt-0.5"
              :class="modelValue.pickupPointId === pt.id ? 'border-primary bg-primary' : 'border-slate-300'"
            >
              <div v-if="modelValue.pickupPointId === pt.id" class="w-2 h-2 rounded-full bg-white" />
            </div>
          </div>
        </div>

        <!-- Walk-in option -->
        <div
          v-if="pkg.allowWalkIn"
          class="border-2 rounded-2xl p-4 cursor-pointer transition-all duration-200"
          :class="modelValue.pickupPointId === 'walk_in'
            ? 'border-primary bg-green-50 shadow-md'
            : 'border-slate-200 bg-white hover:border-primary/50'"
          @click="selectPickup('walk_in')"
        >
          <div class="flex items-start justify-between gap-3">
            <div class="flex-1 min-w-0">
              <div class="flex items-center flex-wrap gap-2 mb-1">
                <p class="font-bold text-forest text-sm">หน้างาน (Walk-in)</p>
                <span
                  v-if="pkg.walkInFeeAdult > 0"
                  class="text-xs bg-amber-50 text-amber-700 font-semibold px-2 py-0.5 rounded-full border border-amber-200"
                >+{{ formatCurrency(pkg.walkInFeeAdult) }}/คน</span>
                <span
                  v-else
                  class="text-xs bg-green-50 text-green-700 font-semibold px-2 py-0.5 rounded-full border border-green-200"
                >ไม่มีค่าเพิ่ม</span>
              </div>
              <p class="text-slate-500 text-sm">เดินทางมาเองที่จุดเริ่มต้นทัวร์</p>
            </div>
            <div
              class="w-5 h-5 rounded-full border-2 flex items-center justify-center flex-shrink-0 mt-0.5"
              :class="modelValue.pickupPointId === 'walk_in' ? 'border-primary bg-primary' : 'border-slate-300'"
            >
              <div v-if="modelValue.pickupPointId === 'walk_in'" class="w-2 h-2 rounded-full bg-white" />
            </div>
          </div>
        </div>
      </div>
    </section>

    <!-- ─── Soft Login Banner ─────────────────────────────────────────────── -->
    <div v-if="!isLoggedIn" class="bg-slate-50 rounded-2xl border border-slate-200 p-4">
      <p class="font-bold text-forest text-sm mb-2">💡 เข้าสู่ระบบเพื่อประสบการณ์ที่ดีขึ้น</p>
      <ul class="space-y-1 mb-4">
        <li class="flex items-center gap-2 text-sm text-slate-600">
          <Check :size="13" class="text-primary shrink-0" /> autofill ชื่อ-นามสกุลจาก Google อัตโนมัติ
        </li>
        <li class="flex items-center gap-2 text-sm text-slate-600">
          <Check :size="13" class="text-primary shrink-0" /> บันทึกข้อมูลผู้โดยสารสำหรับทริปหน้า
        </li>
        <li class="flex items-center gap-2 text-sm text-slate-600">
          <Check :size="13" class="text-primary shrink-0" /> รับการแจ้งเตือนสถานะการจองทันที
        </li>
      </ul>
      <div class="flex flex-col sm:flex-row gap-2">
        <button
          class="flex-1 flex items-center justify-center gap-2 bg-white border border-slate-300 rounded-xl px-4 py-2.5 text-sm font-medium text-forest hover:border-primary hover:shadow-sm transition"
          @click="emit('soft-login')"
        >
          <svg class="w-4 h-4" viewBox="0 0 24 24"><path fill="#4285F4" d="M22.56 12.25c0-.78-.07-1.53-.2-2.25H12v4.26h5.92c-.26 1.37-1.04 2.53-2.21 3.31v2.77h3.57c2.08-1.92 3.28-4.74 3.28-8.09z"/><path fill="#34A853" d="M12 23c2.97 0 5.46-.98 7.28-2.66l-3.57-2.77c-.98.66-2.23 1.06-3.71 1.06-2.86 0-5.29-1.93-6.16-4.53H2.18v2.84C3.99 20.53 7.7 23 12 23z"/><path fill="#FBBC05" d="M5.84 14.09c-.22-.66-.35-1.36-.35-2.09s.13-1.43.35-2.09V7.07H2.18C1.43 8.55 1 10.22 1 12s.43 3.45 1.18 4.93l3.66-2.84z"/><path fill="#EA4335" d="M12 5.38c1.62 0 3.06.56 4.21 1.64l3.15-3.15C17.45 2.09 14.97 1 12 1 7.7 1 3.99 3.47 2.18 7.07l3.66 2.84c.87-2.6 3.3-4.53 6.16-4.53z"/></svg>
          เข้าสู่ระบบด้วย Google
        </button>
        <button
          class="text-sm text-slate-400 hover:text-slate-600 px-4 py-2.5"
          @click="emit('skip-login')"
        >
          ข้ามไปก่อน ›
        </button>
      </div>
    </div>

    <!-- ─── Validation Error ──────────────────────────────────────────────── -->
    <p v-if="validationError" class="text-red-500 text-sm text-center font-medium">
      {{ validationError }}
    </p>

    <!-- ─── Next Button ───────────────────────────────────────────────────── -->
    <button
      class="w-full bg-primary text-white font-bold py-4 rounded-2xl text-base hover:bg-leaf transition-colors shadow-sm disabled:opacity-50"
      @click="handleNext"
    >
      ถัดไป: ข้อมูลผู้โดยสาร →
    </button>

  </div>
</template>

<script setup lang="ts">
import { MapPin, Tag, Check, Eye, Star, Clock } from 'lucide-vue-next'
import type { TourPackageMock, PackageOption, PackageDate, Step1Data } from '~/types/booking'
import { formatCurrency, formatCountdown } from '~/utils/formatters'

const props = defineProps<{
  pkg: TourPackageMock
  modelValue: Step1Data
  isLoggedIn: boolean
}>()

const emit = defineEmits<{
  'update:modelValue': [val: Step1Data]
  'next': []
  'soft-login': []
  'skip-login': []
}>()

const validationError = ref('')

// ─── Selected package ────────────────────────────────────────────────────────
const selectedPkg = computed<PackageOption | undefined>(() =>
  props.pkg.packages.find(p => p.id === props.modelValue.selectedPackageId)
)

function selectPackage(id: string) {
  emit('update:modelValue', { ...props.modelValue, selectedPackageId: id })
}

// ─── Date selection ──────────────────────────────────────────────────────────
function selectDate(d: PackageDate) {
  emit('update:modelValue', { ...props.modelValue, selectedDate: d.label, selectedIsoDate: d.isoDate })
}

// ─── Pax ─────────────────────────────────────────────────────────────────────
const maxSeats = computed(() => {
  const d = props.pkg.dates.find(d => d.label === props.modelValue.selectedDate)
  return d?.seatsLeft ?? 20
})
const totalPax = computed(() => props.modelValue.numAdults + props.modelValue.numChildren + props.modelValue.numInfants)

function increment(type: 'adults' | 'children' | 'infants') {
  const v = { ...props.modelValue }
  if (type === 'adults')   v.numAdults++
  if (type === 'children') v.numChildren++
  if (type === 'infants')  v.numInfants++
  emit('update:modelValue', v)
}
function decrement(type: 'adults' | 'children' | 'infants') {
  const v = { ...props.modelValue }
  if (type === 'adults'   && v.numAdults   > 1) v.numAdults--
  if (type === 'children' && v.numChildren > 0) v.numChildren--
  if (type === 'infants'  && v.numInfants  > 0) v.numInfants--
  emit('update:modelValue', v)
}

// ─── Price ───────────────────────────────────────────────────────────────────
const subtotal = computed(() => {
  if (!selectedPkg.value) return 0
  return (
    selectedPkg.value.priceAdult   * props.modelValue.numAdults +
    selectedPkg.value.priceChild   * props.modelValue.numChildren +
    selectedPkg.value.priceInfant  * props.modelValue.numInfants
  )
})

// ─── Early Bird countdown ────────────────────────────────────────────────────
const selectedDate = computed(() => props.pkg.dates.find(d => d.label === props.modelValue.selectedDate))
const hasEarlyBird = computed(() => selectedDate.value?.hasEarlyBird ?? false)
const earlyBirdSeconds = ref(3600 * 36) // mock 36 hours
let earlyBirdTimer: ReturnType<typeof setInterval> | null = null
const earlyBirdCountdown = computed(() => formatCountdown(earlyBirdSeconds.value))

onMounted(() => {
  earlyBirdTimer = setInterval(() => {
    if (earlyBirdSeconds.value > 0) earlyBirdSeconds.value--
  }, 1000)
})
onUnmounted(() => { if (earlyBirdTimer) clearInterval(earlyBirdTimer) })

// ─── Pickup Point ────────────────────────────────────────────────────────────
const sortedPickupPoints = computed(() =>
  [...props.pkg.pickupPoints].sort((a, b) => a.sortOrder - b.sortOrder)
)

function selectPickup(id: string) {
  emit('update:modelValue', { ...props.modelValue, pickupPointId: id })
}

// ─── Validate & next ─────────────────────────────────────────────────────────
function handleNext() {
  validationError.value = ''
  if (!props.modelValue.selectedDate) {
    validationError.value = 'กรุณาเลือกวันเดินทาง'
    return
  }
  if (props.modelValue.numAdults < 1) {
    validationError.value = 'ต้องมีผู้ใหญ่อย่างน้อย 1 คน'
    return
  }
  if (props.pkg.pickupPoints.length > 0 && !props.modelValue.pickupPointId) {
    validationError.value = 'กรุณาเลือกจุดรับผู้โดยสาร'
    return
  }
  emit('next')
}
</script>
