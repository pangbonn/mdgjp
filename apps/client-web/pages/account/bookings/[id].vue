<template>
  <div class="min-h-screen bg-mist pb-24">

    <!-- Header -->
    <div class="bg-forest text-white py-5 px-4 flex items-center gap-3">
      <button @click="navigateTo('/account/bookings')" class="text-white/70 hover:text-white">
        <ChevronLeft class="w-5 h-5" />
      </button>
      <div>
        <h1 class="font-bold text-base">รายละเอียดการจอง</h1>
        <p v-if="booking" class="text-white/60 text-xs font-mono">{{ booking.booking_code }}</p>
      </div>
    </div>

    <!-- Loading -->
    <div v-if="loading" class="flex justify-center py-20">
      <span class="loading loading-spinner loading-lg text-primary" />
    </div>

    <!-- Not found -->
    <div v-else-if="!booking" class="text-center py-20 px-4">
      <p class="text-slate-400 font-bold">ไม่พบข้อมูลการจอง</p>
      <NuxtLink to="/account/bookings" class="mt-3 inline-block text-primary font-bold text-sm hover:underline">← กลับรายการจอง</NuxtLink>
    </div>

    <div v-else class="max-w-2xl mx-auto px-4 py-5 space-y-4">

      <!-- ── Status Card ─────────────────────────────────────────── -->
      <div class="bg-white rounded-2xl border border-slate-200 shadow-sm overflow-hidden">
        <div class="flex items-center justify-between px-5 py-3 border-b border-slate-100 bg-slate-50">
          <span class="font-mono text-sm font-bold text-forest">#{{ booking.booking_code }}</span>
          <span class="text-xs font-bold px-3 py-1 rounded-full" :class="STATUS_MAP[booking.status]?.cls">
            {{ STATUS_MAP[booking.status]?.label ?? booking.status }}
          </span>
        </div>
        <div class="p-5 space-y-2 text-sm">
          <div class="flex justify-between">
            <span class="text-slate-500">ทัวร์</span>
            <span class="font-medium text-forest text-right max-w-[60%]">{{ booking.packages?.tours?.title_th }}</span>
          </div>
          <div class="flex justify-between">
            <span class="text-slate-500">แพ็คเกจ</span>
            <span class="font-medium text-forest">{{ booking.packages?.name }}</span>
          </div>
          <div class="flex justify-between">
            <span class="text-slate-500">วันเดินทาง</span>
            <span class="font-medium text-forest">
              {{ thaiDate(booking.packages?.departure_date ?? '') }} – {{ thaiDate(booking.packages?.return_date ?? '') }}
            </span>
          </div>
          <div class="flex justify-between">
            <span class="text-slate-500">ผู้เดินทาง</span>
            <span class="font-medium text-forest">{{ totalTravelers }} คน</span>
          </div>
          <div class="flex justify-between border-t border-slate-100 pt-2 mt-1">
            <span class="font-bold text-slate-600">ยอดรวม</span>
            <span class="font-black text-primary text-base">฿{{ Number(booking.total_price).toLocaleString() }}</span>
          </div>
        </div>
      </div>

      <!-- ── Action (pending/confirmed) ─────────────────────────── -->
      <div v-if="booking.status === 'pending'" class="bg-amber-50 rounded-2xl border border-amber-200 p-4 flex items-center justify-between gap-3">
        <p class="text-amber-700 text-sm font-medium flex items-center gap-2">
          <AlertCircle class="w-4 h-4 shrink-0" /> รอชำระมัดจำ
        </p>
        <NuxtLink :to="`/payment/${booking.id}`" class="bg-amber-500 hover:bg-amber-600 text-white text-sm font-bold px-4 py-2 rounded-xl transition shrink-0">
          ชำระเงิน →
        </NuxtLink>
      </div>
      <div v-else-if="booking.status === 'confirmed'" class="bg-blue-50 rounded-2xl border border-blue-200 p-4 flex items-center justify-between gap-3">
        <p class="text-blue-700 text-sm font-medium flex items-center gap-2">
          <AlertCircle class="w-4 h-4 shrink-0" /> รอชำระยอดที่เหลือ
        </p>
        <NuxtLink :to="`/payment/${booking.id}`" class="bg-blue-500 hover:bg-blue-600 text-white text-sm font-bold px-4 py-2 rounded-xl transition shrink-0">
          ชำระส่วนที่เหลือ →
        </NuxtLink>
      </div>

      <!-- ── Seat Selection (เมื่อ confirmed+) ──────────────────── -->
      <div v-if="isConfirmed && tripVans.length > 0" class="bg-white rounded-2xl border border-slate-200 shadow-sm p-5">
        <h2 class="font-bold text-forest text-sm mb-1 flex items-center gap-2">
          <BusFront class="w-4 h-4 text-primary" /> เลือกที่นั่งรถตู้
        </h2>
        <p class="text-xs text-slate-400 mb-4">กดที่นั่งที่ต้องการสำหรับแต่ละคน — ที่นั่งสีเขียวคือที่ว่าง</p>

        <!-- Van tabs (ถ้ามีหลายคัน) -->
        <div v-if="tripVans.length > 1" class="flex gap-2 mb-4 overflow-x-auto pb-1">
          <button
            v-for="(tv, i) in tripVans"
            :key="tv.id"
            class="px-3 py-1.5 rounded-lg text-xs font-bold whitespace-nowrap transition"
            :class="selectedVanIdx === i ? 'bg-primary text-white' : 'bg-slate-100 text-slate-500 hover:bg-slate-200'"
            @click="selectedVanIdx = i"
          >
            รถคัน {{ i + 1 }} — {{ tv.van?.name }}
          </button>
        </div>

        <!-- Traveler selector -->
        <div class="mb-4">
          <p class="text-xs text-slate-500 mb-2 font-medium">เลือกที่นั่งให้ใคร:</p>
          <div class="flex flex-wrap gap-2">
            <button
              v-for="(t, i) in travelers"
              :key="t.id"
              class="px-3 py-1.5 rounded-lg text-xs font-bold transition border"
              :class="selectedTravelerIdx === i
                ? 'bg-primary text-white border-primary'
                : 'bg-white text-slate-600 border-slate-200 hover:border-primary'"
              @click="selectedTravelerIdx = i"
            >
              {{ t.first_name_th }}
              <span v-if="getSeatFor(t.id)" class="ml-1 opacity-70">({{ getSeatFor(t.id) }})</span>
            </button>
          </div>
        </div>

        <!-- Seat grid -->
        <div v-if="currentVan" class="overflow-x-auto">
          <div class="inline-block min-w-full">
            <!-- Legend -->
            <div class="flex items-center gap-4 mb-3 text-xs text-slate-500">
              <span class="flex items-center gap-1.5"><span class="w-5 h-5 rounded bg-green-100 border border-green-300 inline-block" /> ว่าง</span>
              <span class="flex items-center gap-1.5"><span class="w-5 h-5 rounded bg-primary inline-block" /> ของฉัน</span>
              <span class="flex items-center gap-1.5"><span class="w-5 h-5 rounded bg-slate-200 border border-slate-300 inline-block" /> ถูกจองแล้ว</span>
              <span class="flex items-center gap-1.5"><span class="w-5 h-5 rounded bg-slate-400 inline-block" /> ล็อค</span>
            </div>

            <!-- Driver row label -->
            <div class="flex items-center gap-2 mb-2">
              <div class="w-8 h-8 rounded-lg bg-slate-100 flex items-center justify-center text-xs text-slate-400 font-bold">👨‍✈️</div>
              <span class="text-xs text-slate-400">คนขับ</span>
            </div>

            <!-- Seat rows -->
            <div class="space-y-1.5">
              <div v-for="row in currentVan.layout.rows" :key="row" class="flex items-center gap-1.5">
                <span class="w-5 text-xs text-slate-400 text-center font-mono">{{ row }}</span>
                <template v-for="col in currentVan.layout.columns" :key="col">
                  <!-- Aisle gap after column A (index 0) -->
                  <div v-if="col === currentVan.layout.columns[Math.floor(currentVan.layout.columns.length / 2)]" class="w-3" />
                  <button
                    class="w-9 h-9 rounded-lg text-xs font-bold transition border flex items-center justify-center"
                    :class="seatClass(row + '-' + col)"
                    :disabled="isSeatLocked(row + '-' + col) || isSeatTakenByOther(row + '-' + col)"
                    @click="selectSeat(row + '-' + col)"
                    :title="row + '-' + col"
                  >
                    {{ col }}
                  </button>
                </template>
              </div>
            </div>
          </div>
        </div>

        <!-- Save button -->
        <div v-if="pendingAssignments.length > 0" class="mt-4">
          <p v-if="seatError" class="text-red-500 text-xs mb-2">{{ seatError }}</p>
          <button
            class="w-full bg-primary text-white font-bold py-3 rounded-xl text-sm hover:bg-leaf transition disabled:opacity-50 flex items-center justify-center gap-2"
            :disabled="savingSeats"
            @click="saveSeats"
          >
            <span v-if="savingSeats" class="inline-block w-4 h-4 border-2 border-white/40 border-t-white rounded-full animate-spin" />
            บันทึกที่นั่ง ({{ pendingAssignments.length }} ที่นั่ง)
          </button>
        </div>
        <p v-else-if="savedAssignments.length > 0" class="mt-3 text-center text-sm text-green-600 font-medium">
          ✅ เลือกที่นั่งเรียบร้อยแล้ว
        </p>
      </div>

      <!-- ── Ticket / QR ──────────────────────────────────────────── -->
      <div v-if="isConfirmed && travelers.length > 0" class="space-y-3">
        <h2 class="font-bold text-forest text-sm px-1 flex items-center gap-2">
          <Ticket class="w-4 h-4 text-primary" /> ตั๋วการเดินทาง
        </h2>
        <div
          v-for="(t, i) in travelers"
          :key="t.id"
          class="bg-white rounded-2xl border border-slate-200 shadow-sm overflow-hidden"
        >
          <div class="bg-gradient-to-r from-forest to-leaf px-4 py-3 text-white flex items-center justify-between">
            <div>
              <div class="text-xs opacity-70">ใบที่ {{ i + 1 }} / {{ travelers.length }}</div>
              <div class="font-bold text-base">{{ t.title }} {{ t.first_name_th }} {{ t.last_name_th }}</div>
              <div v-if="t.first_name_en" class="text-xs opacity-75 font-mono">{{ t.first_name_en }} {{ t.last_name_en }}</div>
            </div>
            <div class="text-right space-y-1">
              <span class="text-xs font-semibold px-2 py-0.5 rounded-full bg-white/20 border border-white/30 block">
                {{ t.age_type === 'adult' ? 'ผู้ใหญ่' : t.age_type === 'child' ? 'เด็ก' : 'ทารก' }}
              </span>
              <span v-if="getSeatFor(t.id)" class="text-xs font-mono bg-white/20 px-2 py-0.5 rounded-full block">
                🪑 ที่นั่ง {{ getSeatFor(t.id) }}
              </span>
            </div>
          </div>
          <div class="flex items-center gap-4 px-4 py-4">
            <div class="flex-1 space-y-2 text-xs text-slate-600">
              <div class="flex gap-6">
                <div>
                  <div class="text-slate-400 mb-0.5">วันออกเดินทาง</div>
                  <div class="font-semibold text-forest text-sm">{{ thaiDate(booking.packages?.departure_date ?? '') }}</div>
                </div>
                <div>
                  <div class="text-slate-400 mb-0.5">วันกลับ</div>
                  <div class="font-semibold text-forest text-sm">{{ thaiDate(booking.packages?.return_date ?? '') }}</div>
                </div>
              </div>
              <div v-if="t.id_card_number" class="flex items-center gap-2">
                <CreditCard class="w-3 h-3 text-slate-400 shrink-0" />
                <span class="font-mono">{{ t.id_card_number }}</span>
              </div>
              <div v-if="t.passport_number" class="flex items-center gap-2">
                <BookOpen class="w-3 h-3 text-slate-400 shrink-0" />
                <span class="font-mono">{{ t.passport_number }}</span>
              </div>
              <div v-if="t.special_food && t.special_food !== 'none'" class="bg-amber-50 rounded-lg px-2.5 py-1.5 flex items-start gap-2">
                <Utensils class="w-3 h-3 text-amber-500 mt-0.5 shrink-0" />
                <span class="text-amber-700">{{ FOOD_MAP[t.special_food] ?? t.special_food }}
                  <span v-if="t.food_allergy_detail"> — {{ t.food_allergy_detail }}</span>
                </span>
              </div>
            </div>
            <div class="shrink-0 flex flex-col items-center gap-1">
              <img v-if="t.qrDataUrl" :src="t.qrDataUrl" alt="QR" class="w-20 h-20" />
              <div v-else class="w-20 h-20 bg-slate-100 rounded-lg flex items-center justify-center">
                <QrCode class="w-8 h-8 text-slate-300" />
              </div>
              <span class="text-[9px] text-slate-400 text-center">สแกน Check-in</span>
            </div>
          </div>
        </div>
      </div>

      <!-- ── Inclusions ──────────────────────────────────────────── -->
      <div v-if="inclusions.length" class="bg-white rounded-2xl border border-slate-200 shadow-sm p-5">
        <h2 class="font-bold text-forest text-sm mb-3 flex items-center gap-2">
          <CheckCircle2 class="w-4 h-4 text-green-500" /> สิ่งที่รวมในราคา
        </h2>
        <ul class="space-y-1.5">
          <li v-for="inc in inclusions" :key="inc" class="flex items-start gap-2 text-sm text-slate-600">
            <Check class="w-4 h-4 text-green-500 shrink-0 mt-0.5" />{{ inc }}
          </li>
        </ul>
      </div>

      <!-- ── Exclusions ──────────────────────────────────────────── -->
      <div v-if="exclusions.length" class="bg-white rounded-2xl border border-slate-200 shadow-sm p-5">
        <h2 class="font-bold text-forest text-sm mb-3 flex items-center gap-2">
          <XCircle class="w-4 h-4 text-red-400" /> ไม่รวมในราคา
        </h2>
        <ul class="space-y-1.5">
          <li v-for="exc in exclusions" :key="exc" class="flex items-start gap-2 text-sm text-slate-500">
            <X class="w-4 h-4 text-red-400 shrink-0 mt-0.5" />{{ exc }}
          </li>
        </ul>
      </div>

      <!-- ── Travelers ───────────────────────────────────────────── -->
      <div class="bg-white rounded-2xl border border-slate-200 shadow-sm p-5">
        <h2 class="font-bold text-forest text-sm mb-3 flex items-center gap-2">
          <Users class="w-4 h-4 text-primary" /> ผู้เดินทาง ({{ travelers.length }} คน)
        </h2>
        <div v-if="travelers.length === 0" class="text-slate-400 text-sm">ยังไม่มีข้อมูลผู้เดินทาง</div>
        <div v-else class="space-y-2">
          <div v-for="(t, i) in travelers" :key="t.id" class="flex items-center gap-3 py-2 border-b border-slate-50 last:border-0">
            <div class="w-7 h-7 rounded-full bg-primary/10 flex items-center justify-center text-primary text-xs font-bold shrink-0">{{ i + 1 }}</div>
            <div class="flex-1 min-w-0">
              <p class="text-sm font-medium text-forest">{{ t.title }} {{ t.first_name_th }} {{ t.last_name_th }}</p>
              <p v-if="t.first_name_en" class="text-xs text-slate-400 font-mono">{{ t.first_name_en }} {{ t.last_name_en }}</p>
            </div>
            <div class="text-right">
              <span class="text-xs text-slate-400">{{ t.age_type === 'adult' ? 'ผู้ใหญ่' : t.age_type === 'child' ? 'เด็ก' : 'ทารก' }}</span>
              <div v-if="getSeatFor(t.id)" class="text-xs font-mono text-primary font-bold">🪑 {{ getSeatFor(t.id) }}</div>
            </div>
          </div>
        </div>
      </div>

      <!-- ── Payments ────────────────────────────────────────────── -->
      <div class="bg-white rounded-2xl border border-slate-200 shadow-sm p-5">
        <h2 class="font-bold text-forest text-sm mb-3 flex items-center gap-2">
          <CreditCard class="w-4 h-4 text-primary" /> ประวัติการชำระเงิน
        </h2>
        <div v-if="!booking.payments?.length" class="text-slate-400 text-sm">ยังไม่มีรายการชำระเงิน</div>
        <div v-else class="space-y-2">
          <div v-for="p in booking.payments" :key="p.id" class="flex items-center justify-between py-2 border-b border-slate-50 last:border-0 text-sm">
            <div>
              <p class="font-medium text-forest">{{ PAY_TYPE[p.payment_type] ?? p.payment_type }}</p>
              <p class="text-xs text-slate-400">{{ PAY_METHOD[p.payment_method] ?? p.payment_method }}</p>
            </div>
            <div class="text-right">
              <p class="font-bold text-forest">฿{{ Number(p.amount).toLocaleString() }}</p>
              <span class="text-xs font-medium px-2 py-0.5 rounded-full" :class="PAY_STATUS[p.status]?.cls">
                {{ PAY_STATUS[p.status]?.label ?? p.status }}
              </span>
            </div>
          </div>
        </div>
      </div>

    </div>
  </div>
</template>

<script setup lang="ts">
import {
  ChevronLeft, Ticket, Users, CreditCard, CheckCircle2,
  Check, XCircle, X, AlertCircle, QrCode, Utensils, BookOpen, BusFront, Star,
} from 'lucide-vue-next'
import { useSupabase } from '~/composables/useSupabase'

definePageMeta({ middleware: 'auth' })

const route     = useRoute()
const supabase  = useSupabase()
const bookingId = route.params.id as string

// ─── Maps ─────────────────────────────────────────────────────────────────────
const STATUS_MAP: Record<string, { label: string; cls: string }> = {
  pending:        { label: 'รอชำระมัดจำ',  cls: 'bg-amber-100 text-amber-700' },
  confirmed:      { label: 'ยืนยันแล้ว',    cls: 'bg-blue-100 text-blue-700' },
  partially_paid: { label: 'ชำระบางส่วน',  cls: 'bg-indigo-100 text-indigo-700' },
  fully_paid:     { label: 'ชำระครบแล้ว',  cls: 'bg-green-100 text-green-700' },
  cancelled:      { label: 'ยกเลิกแล้ว',   cls: 'bg-red-100 text-red-700' },
  completed:      { label: 'เสร็จสิ้น',     cls: 'bg-slate-100 text-slate-600' },
}
const PAY_STATUS: Record<string, { label: string; cls: string }> = {
  pending:       { label: 'รอสลิป',        cls: 'bg-amber-50 text-amber-600' },
  verifying:     { label: 'กำลังตรวจสอบ',  cls: 'bg-blue-50 text-blue-600' },
  auto_approved: { label: 'อนุมัติแล้ว',   cls: 'bg-green-100 text-green-700' },
  success:       { label: 'สำเร็จ',         cls: 'bg-green-100 text-green-700' },
  rejected:      { label: 'ปฏิเสธ',        cls: 'bg-red-100 text-red-700' },
  expired:       { label: 'หมดอายุ',       cls: 'bg-slate-100 text-slate-500' },
}
const PAY_TYPE: Record<string, string> = { deposit: 'มัดจำ', remaining: 'ส่วนที่เหลือ', full: 'เต็มจำนวน' }
const PAY_METHOD: Record<string, string> = { promptpay_qr: 'PromptPay QR', bank_transfer: 'โอนธนาคาร' }
const FOOD_MAP: Record<string, string> = {
  vegetarian: 'มังสวิรัติ', vegan: 'วีแกน', halal: 'ฮาลาล', allergy: 'แพ้อาหาร', other: 'พิเศษอื่นๆ',
}

const THAI_MONTHS = ['ม.ค.','ก.พ.','มี.ค.','เม.ย.','พ.ค.','มิ.ย.','ก.ค.','ส.ค.','ก.ย.','ต.ค.','พ.ย.','ธ.ค.']
function thaiDate(d: string) {
  if (!d) return '—'
  const dt = new Date(d)
  return `${dt.getDate()} ${THAI_MONTHS[dt.getMonth()]} ${dt.getFullYear() + 543 - 2500}`
}

// ─── Types ─────────────────────────────────────────────────────────────────────
interface TravelerRow {
  id: string; title: string
  first_name_th: string; last_name_th: string
  first_name_en: string | null; last_name_en: string | null
  age_type: string; id_card_number: string | null; passport_number: string | null
  special_food: string | null; food_allergy_detail: string | null
  qrDataUrl?: string
}

interface BookingDetail {
  id: string; booking_code: string; status: string; total_price: number
  num_adults: number; num_children: number; num_infants: number; package_id: string
  packages: {
    name: string; departure_date: string; return_date: string
    inclusions: string[] | null; exclusions: string[] | null
    tours: { title_th: string; location: string } | null
  } | null
  payments: { id: string; payment_type: string; payment_method: string; amount: number; status: string }[]
  travelers: TravelerRow[]
}

interface VanLayout { rows: number[]; columns: string[]; locked: string[] }
interface TripVanRow {
  id: string; van_order: number
  van: { id: string; name: string; seat_layout: VanLayout } | null
}

interface SeatAssignment {
  id: string; trip_van_id: string; traveler_id: string
  seat_code: string; is_locked: boolean
}

// ─── State ─────────────────────────────────────────────────────────────────────
const loading  = ref(true)
const booking  = ref<BookingDetail | null>(null)
const travelers = ref<TravelerRow[]>([])

// Seat selection
const tripVans          = ref<TripVanRow[]>([])
const savedAssignments  = ref<SeatAssignment[]>([])
const pendingAssignments = ref<{ traveler_id: string; seat_code: string; trip_van_id: string }[]>([])
const selectedVanIdx    = ref(0)
const selectedTravelerIdx = ref(0)
const savingSeats       = ref(false)
const seatError         = ref('')

const isConfirmed = computed(() =>
  ['confirmed', 'partially_paid', 'fully_paid', 'completed'].includes(booking.value?.status ?? '')
)
const totalTravelers = computed(() => {
  const b = booking.value; if (!b) return 0
  return b.num_adults + b.num_children + b.num_infants
})
const inclusions = computed(() => booking.value?.packages?.inclusions ?? [])
const exclusions = computed(() => booking.value?.packages?.exclusions ?? [])

const currentVan = computed(() => {
  const tv = tripVans.value[selectedVanIdx.value]
  if (!tv?.van) return null
  const layout = tv.van.seat_layout
  // Normalize rows to array of numbers
  const rows = typeof layout.rows === 'number'
    ? Array.from({ length: layout.rows }, (_, i) => i + 1)
    : layout.rows
  return { ...tv, layout: { ...layout, rows } }
})

// Seat helpers
function getSeatFor(travelerId: string): string | null {
  const pending = pendingAssignments.value.find(a => a.traveler_id === travelerId)
  if (pending) return pending.seat_code
  const saved = savedAssignments.value.find(a => a.traveler_id === travelerId)
  return saved?.seat_code ?? null
}

function isSeatLocked(code: string) {
  return currentVan.value?.layout.locked?.includes(code) ?? false
}

function isSeatTakenByOther(code: string) {
  const tv = tripVans.value[selectedVanIdx.value]
  if (!tv) return false
  // Taken by someone else (not this booking)
  const inSaved = savedAssignments.value.find(a =>
    a.seat_code === code && a.trip_van_id === tv.id &&
    !travelers.value.some(t => t.id === a.traveler_id)
  )
  return !!inSaved
}

function isMySeat(code: string) {
  const tv = tripVans.value[selectedVanIdx.value]
  if (!tv) return false
  const inPending = pendingAssignments.value.find(a => a.seat_code === code && a.trip_van_id === tv.id)
  if (inPending) return true
  const inSaved = savedAssignments.value.find(a =>
    a.seat_code === code && a.trip_van_id === tv.id &&
    travelers.value.some(t => t.id === a.traveler_id)
  )
  return !!inSaved
}

function seatClass(code: string) {
  if (isSeatLocked(code)) return 'bg-slate-400 text-white border-slate-400 cursor-not-allowed'
  if (isMySeat(code)) return 'bg-primary text-white border-primary'
  if (isSeatTakenByOther(code)) return 'bg-slate-200 text-slate-400 border-slate-300 cursor-not-allowed'
  return 'bg-green-50 text-green-700 border-green-300 hover:bg-green-100'
}

function selectSeat(code: string) {
  const tv = tripVans.value[selectedVanIdx.value]
  const traveler = travelers.value[selectedTravelerIdx.value]
  if (!tv || !traveler) return
  if (isSeatLocked(code) || isSeatTakenByOther(code)) return

  // Remove any previous pending for this traveler
  pendingAssignments.value = pendingAssignments.value.filter(a => a.traveler_id !== traveler.id)

  // Toggle off if clicking same seat
  const existingSaved = savedAssignments.value.find(a => a.traveler_id === traveler.id && a.seat_code === code)
  if (existingSaved) return  // already saved — do nothing

  pendingAssignments.value.push({ traveler_id: traveler.id, seat_code: code, trip_van_id: tv.id })

  // Auto-advance to next traveler without a seat
  const nextIdx = travelers.value.findIndex((t, i) => i > selectedTravelerIdx.value && !getSeatFor(t.id))
  if (nextIdx >= 0) selectedTravelerIdx.value = nextIdx
}

async function saveSeats() {
  if (pendingAssignments.value.length === 0) return
  savingSeats.value = true
  seatError.value = ''
  try {
    const inserts = pendingAssignments.value.map(a => ({
      trip_van_id:  a.trip_van_id,
      traveler_id:  a.traveler_id,
      booking_id:   bookingId,
      seat_code:    a.seat_code,
      seat_row:     parseInt(a.seat_code.split('-')[0] ?? '1'),
      seat_column:  a.seat_code.split('-')[1] ?? 'A',
      assigned_by:  'customer',
    }))

    const { error } = await supabase
      .from('seat_assignments')
      .upsert(inserts, { onConflict: 'trip_van_id,seat_code' })

    if (error) throw error

    // Move pending → saved
    for (const a of pendingAssignments.value) {
      savedAssignments.value = savedAssignments.value.filter(s => s.traveler_id !== a.traveler_id)
      savedAssignments.value.push({ id: '', trip_van_id: a.trip_van_id, traveler_id: a.traveler_id, seat_code: a.seat_code, is_locked: false })
    }
    pendingAssignments.value = []
  } catch (e: any) {
    seatError.value = e.message ?? 'บันทึกที่นั่งไม่สำเร็จ'
  } finally {
    savingSeats.value = false
  }
}

// ─── Fetch ─────────────────────────────────────────────────────────────────────
onMounted(async () => {
  const { data: { session } } = await supabase.auth.getSession()
  if (!session) { navigateTo('/auth/login'); return }

  // Fetch booking
  const { data } = await supabase
    .from('bookings')
    .select(`
      id, booking_code, status, total_price, num_adults, num_children, num_infants, package_id,
      packages(name, departure_date, return_date, inclusions, exclusions, tours(title_th, location)),
      payments(id, payment_type, payment_method, amount, status),
      travelers(id, title, first_name_th, last_name_th, first_name_en, last_name_en,
        age_type, id_card_number, passport_number, special_food, food_allergy_detail)
    `)
    .eq('id', bookingId)
    .eq('user_id', session.user.id)
    .single()

  booking.value = data as BookingDetail | null
  loading.value = false

  if (!booking.value) return

  // Generate QR codes when confirmed
  if (isConfirmed.value && booking.value.travelers?.length) {
    const QRCode = await import('qrcode').then(m => m.default ?? m)
    travelers.value = await Promise.all(
      booking.value.travelers.map(async (t) => {
        const qrDataUrl = await QRCode.toDataURL(
          `MARDA:${booking.value!.booking_code}:${t.id}`,
          { width: 160, margin: 1, color: { dark: '#1B4332', light: '#ffffff' } }
        )
        return { ...t, qrDataUrl }
      })
    )
  } else {
    travelers.value = booking.value.travelers ?? []
  }

  // Fetch trip vans + seat assignments (only when confirmed)
  if (isConfirmed.value && booking.value.packages) {
    const { data: vansData } = await supabase
      .from('trip_vans')
      .select('id, van_order, van:vans(id, name, seat_layout)')
      .eq('package_id', booking.value.package_id)
      .order('van_order')

    tripVans.value = (vansData ?? []) as TripVanRow[]

    if (tripVans.value.length > 0) {
      const vanIds = tripVans.value.map(tv => tv.id)
      const { data: seatsData } = await supabase
        .from('seat_assignments')
        .select('id, trip_van_id, traveler_id, seat_code, is_locked')
        .in('trip_van_id', vanIds)

      savedAssignments.value = (seatsData ?? []) as SeatAssignment[]
    }
  }
})
</script>
