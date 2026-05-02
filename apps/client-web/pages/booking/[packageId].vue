<template>
  <div class="min-h-screen bg-mist">

    <!-- Loading -->
    <div v-if="loading" class="flex justify-center items-center min-h-screen">
      <span class="loading loading-spinner loading-lg text-primary"></span>
    </div>

    <!-- Error / Not found -->
    <div v-else-if="!pkg" class="flex flex-col items-center justify-center min-h-screen text-slate-400 gap-3">
      <span class="material-symbols-outlined text-6xl">error</span>
      <p class="font-bold text-lg">{{ fetchError ?? 'ไม่พบแพ็คเกจนี้' }}</p>
      <NuxtLink to="/tours" class="text-primary font-bold hover:underline">กลับหน้าทัวร์ทั้งหมด</NuxtLink>
    </div>

    <!-- Main content -->
    <template v-else>
      <!-- Sticky progress bar -->
      <div class="sticky top-0 z-30 bg-white border-b border-slate-100 shadow-sm">
        <div class="max-w-5xl mx-auto px-4 py-2">
          <BookingStepsBar :step="currentStep" />
        </div>
      </div>

      <!-- Sticky mini-bar -->
      <BookingStickyBar
        :tour-title="pkg.tourTitle"
        :tour-image="pkg.tourImage"
        :package-name="selectedPkgOption?.name ?? ''"
        :date-label="draft.selectedDate"
        :total-adults="draft.numAdults"
        :total-price="grandTotal"
      />

      <!-- ─── Main 2-column layout ─── -->
      <div class="max-w-5xl mx-auto px-4 py-6 flex flex-col lg:flex-row gap-8 items-start">

        <!-- ─── LEFT: Price summary sidebar ─── -->
        <aside class="w-full lg:w-[280px] shrink-0 space-y-4 lg:sticky" style="top: 76px">

          <!-- Tour info card -->
          <div class="bg-white rounded-2xl border border-slate-200 shadow-sm overflow-hidden">
            <img
              :src="pkg.tourImage || DEFAULT_IMG"
              :alt="pkg.tourTitle"
              class="w-full h-36 object-cover"
              @error="(e) => ((e.target as HTMLImageElement).src = DEFAULT_IMG)"
            />
            <div class="p-4">
              <h3 class="font-bold text-forest text-sm leading-tight">{{ pkg.tourTitle }}</h3>
              <p class="text-xs text-slate-400 mt-1 flex items-center gap-1">
                <MapPin :size="11" class="shrink-0" />
                {{ pkg.tourLocation }} · {{ pkg.tourDurationDays }}วัน {{ pkg.tourDurationNights }}คืน
              </p>
              <div class="flex items-center gap-1 mt-1.5">
                <Star :size="12" class="text-amber-500 fill-amber-500 shrink-0" />
                <span class="text-xs font-bold text-amber-600">{{ pkg.tourRating }}</span>
                <span class="text-xs text-slate-400">· {{ pkg.tourBookingCount }} จอง</span>
              </div>
            </div>
          </div>

          <!-- Price breakdown card -->
          <div class="bg-white rounded-2xl border border-slate-200 shadow-sm p-4 space-y-2.5">
            <h4 class="font-bold text-forest text-sm">สรุปราคา</h4>

            <div v-if="selectedPkgOption" class="text-xs text-slate-500 space-y-1.5">
              <div class="flex justify-between">
                <span>แพ็กเกจ</span>
                <span class="font-semibold text-forest">{{ selectedPkgOption.name }}</span>
              </div>
              <div v-if="step1Data.selectedDate" class="flex items-center gap-1.5">
                <CalendarDays :size="11" class="shrink-0" />
                <span>{{ step1Data.selectedDate }}</span>
              </div>
            </div>

            <div class="border-t border-slate-100" />

            <template v-if="selectedPkgOption">
              <div v-if="step1Data.numAdults > 0" class="flex justify-between text-sm">
                <span class="text-slate-600">ผู้ใหญ่ × {{ step1Data.numAdults }}</span>
                <span class="text-slate-700">{{ formatCurrency(selectedPkgOption.priceAdult * step1Data.numAdults) }}</span>
              </div>
              <div v-if="step1Data.numChildren > 0" class="flex justify-between text-sm">
                <span class="text-slate-600">เด็ก × {{ step1Data.numChildren }}</span>
                <span class="text-slate-700">{{ formatCurrency(selectedPkgOption.priceChild * step1Data.numChildren) }}</span>
              </div>
              <div v-if="step1Data.numInfants > 0" class="flex justify-between text-sm">
                <span class="text-slate-600">เด็กอ่อน × {{ step1Data.numInfants }}</span>
                <span class="text-green-600 font-medium">ฟรี</span>
              </div>
            </template>

            <div v-if="pickupPriceDelta > 0" class="flex justify-between text-sm">
              <span class="text-slate-600">จุดรับ: {{ currentPickupName }}</span>
              <span class="text-slate-700">{{ formatCurrency(pickupPriceDelta) }}</span>
            </div>

            <div v-if="draft.rentalTotal > 0" class="flex justify-between text-sm">
              <span class="text-slate-600">ค่าเช่าอุปกรณ์</span>
              <span class="text-slate-700">{{ formatCurrency(draft.rentalTotal) }}</span>
            </div>

            <div v-if="draft.discountAmount > 0" class="flex justify-between text-sm text-green-600">
              <span>ส่วนลด</span>
              <span>−{{ formatCurrency(draft.discountAmount) }}</span>
            </div>

            <div class="border-t border-slate-100 pt-2.5 flex justify-between items-baseline">
              <span class="font-bold text-forest text-sm">ยอดรวม</span>
              <span class="font-bold text-forest text-xl">{{ formatCurrency(grandTotal) }}</span>
            </div>

            <div class="bg-green-50 rounded-xl px-3 py-2 flex justify-between text-xs">
              <span class="text-green-700 font-medium">มัดจำ {{ pkg.depositPercent }}%</span>
              <span class="text-green-700 font-bold">
                {{ formatCurrency(Math.round(grandTotal * pkg.depositPercent / 100)) }}
              </span>
            </div>
          </div>

          <!-- Refund account (step 4+) -->
          <div v-if="draft.refundBankInfo" class="bg-white rounded-2xl border border-slate-200 shadow-sm p-4">
            <p class="text-xs font-bold text-slate-500 mb-2.5 flex items-center gap-1.5">
              <Landmark :size="13" />
              บัญชีคืนเงิน
            </p>
            <div class="flex items-center gap-2.5">
              <div
                v-if="draft.refundBankInfo.type === 'bank' && draft.refundBankInfo.bankCode"
                class="w-8 h-8 rounded-full flex items-center justify-center text-[10px] font-extrabold shrink-0"
                :style="{ backgroundColor: bankColor(draft.refundBankInfo.bankCode), color: bankTextColor(draft.refundBankInfo.bankCode) }"
              >
                {{ bankAbbr(draft.refundBankInfo.bankCode) }}
              </div>
              <div v-else class="w-8 h-8 rounded-full bg-[#1a1f71] flex items-center justify-center shrink-0">
                <Smartphone :size="14" class="text-white" />
              </div>
              <div class="min-w-0">
                <p class="text-xs font-bold text-forest truncate">{{ draft.refundBankInfo.accountName }}</p>
                <p class="text-[10px] text-slate-400 truncate">
                  {{ draft.refundBankInfo.type === 'bank'
                    ? `${draft.refundBankInfo.bankName} · ${draft.refundBankInfo.accountNumber}`
                    : `พร้อมเพย์ · ${draft.refundBankInfo.promptpayId}` }}
                </p>
              </div>
            </div>
          </div>

          <!-- Trust badges -->
          <div class="bg-slate-50 rounded-2xl p-4 space-y-2.5 text-xs text-slate-500">
            <div class="flex items-center gap-2">
              <ShieldCheck :size="14" class="text-emerald-500 shrink-0" />
              ชำระเงินปลอดภัย SSL 256-bit
            </div>
            <div class="flex items-center gap-2">
              <CalendarCheck :size="14" class="text-emerald-500 shrink-0" />
              ยกเลิกฟรี 100% ก่อน {{ pkg.cancelFreeDays }} วัน
            </div>
            <div class="flex items-center gap-2">
              <BadgeCheck :size="14" class="text-emerald-500 shrink-0" />
              รับประกันความพอใจ 100%
            </div>
          </div>

        </aside>

        <!-- ─── RIGHT: Steps content ─── -->
        <div class="flex-1 min-w-0">

          <div v-show="currentStep === 1">
            <BookingStep1
              :pkg="pkg"
              :model-value="step1Data"
              :is-logged-in="isLoggedIn"
              @update:model-value="onStep1Update"
              @next="goToStep2"
              @soft-login="handleSoftLogin"
              @skip-login="() => {}"
            />
          </div>

          <div v-show="currentStep === 2">
            <BookingStep2
              :total-travelers="totalTravelers"
              :model-value="draft.travelers"
              :is-logged-in="isLoggedIn"
              :google-name="googleName"
              :user-profile="userProfile"
              :age-types="travelerAgeTypes"
              @update:model-value="draft.travelers = $event"
              @next="goToStep3Equipment"
              @back="currentStep = 1"
            />
          </div>

          <div v-show="currentStep === 3">
            <BookingStep3Equipment
              :tour-total="computedTourTotal"
              :duration-days="pkg.tourDurationDays"
              :tour-id="pkg.tourId"
              @next="onEquipmentNext"
              @back="currentStep = 2"
            />
          </div>

          <div v-show="currentStep === 4">
            <BookingStep4RefundAccount
              :model-value="draft.refundBankInfo"
              @update:model-value="draft.refundBankInfo = $event"
              @next="goToStep5"
              @back="currentStep = 3"
            />
          </div>

          <div v-show="currentStep === 5">
            <BookingStep3
              :draft="draft"
              :is-logged-in="isLoggedIn"
              :is-submitting="isSubmitting"
              :has-early-bird="hasEarlyBird"
              @update:coupon="onCouponUpdate"
              @confirm="handleConfirm"
              @back="currentStep = 4"
              @edit-step="onEditStep"
              @google-login="handleGoogleLogin"
            />
          </div>

          <!-- ─── Step 6: Payment ─── -->
          <div v-show="currentStep === 6">
            <div class="max-w-2xl mx-auto px-4 py-6 space-y-6">

              <!-- Header -->
              <div class="bg-white rounded-2xl border border-slate-200 shadow-sm p-5 text-center">
                <div class="text-3xl mb-2">🎉</div>
                <h1 class="font-bold text-forest text-xl">จองสำเร็จแล้ว!</h1>
                <p class="text-slate-500 text-sm mt-1">รอแค่ยืนยันการชำระเงินเพื่อรับที่นั่งของคุณ</p>
                <div class="mt-3 bg-amber-50 rounded-xl px-4 py-2 inline-flex items-center gap-2">
                  <span class="material-symbols-outlined text-amber-600 text-sm">schedule</span>
                  <span class="text-amber-700 text-sm font-medium">กรุณาชำระภายใน {{ paymentCountdown }}</span>
                </div>
              </div>

              <!-- Booking code + summary -->
              <div class="bg-white rounded-2xl border border-slate-200 shadow-sm p-4">
                <div class="flex items-center justify-between text-sm">
                  <span class="text-slate-500">รหัสการจอง</span>
                  <span class="font-mono font-bold text-forest">{{ confirmedBookingCode }}</span>
                </div>
                <div class="mt-3 space-y-1 text-sm border-t border-slate-100 pt-3">
                  <div class="flex justify-between">
                    <span class="text-slate-500">ทัวร์</span>
                    <span class="text-forest font-medium text-right max-w-[60%]">{{ draft.tourTitle }}</span>
                  </div>
                  <div class="flex justify-between">
                    <span class="text-slate-500">แพ็คเกจ</span>
                    <span class="text-forest font-medium">{{ draft.packageName }}</span>
                  </div>
                  <div class="flex justify-between">
                    <span class="text-slate-500">วันเดินทาง</span>
                    <span class="text-forest font-medium">{{ draft.selectedDate }}</span>
                  </div>
                  <div class="flex justify-between border-t border-slate-100 pt-1">
                    <span class="text-slate-500 font-bold">ยอดรวม</span>
                    <span class="text-primary font-bold text-base">{{ formatCurrency(confirmedTotalPrice) }}</span>
                  </div>
                </div>
              </div>

              <!-- Amount selector -->
              <div v-show="!paymentConfirmed" class="bg-white rounded-2xl border border-slate-200 shadow-sm p-5">
                <PaymentAmountSelector :total-price="confirmedTotalPrice" :deposit-percent="30" v-model="paymentType" />
              </div>

              <!-- Method selector -->
              <div v-show="!paymentConfirmed" class="bg-white rounded-2xl border border-slate-200 shadow-sm p-5">
                <PaymentMethodSelector v-model="paymentMethod" />
              </div>

              <!-- QR -->
              <div v-show="!paymentConfirmed && paymentMethod === 'qr'">
                <PaymentQRDisplay :amount="paymentAmount" :expired-in="1800" @regenerate="() => {}" />
              </div>

              <!-- Bank cards -->
              <div v-show="!paymentConfirmed && paymentMethod === 'bank'" class="space-y-3">
                <h3 class="font-bold text-forest text-sm px-1">บัญชีธนาคาร</h3>
                <PaymentBankCard
                  v-for="bank in MOCK_BANK_ACCOUNTS"
                  :key="bank.id"
                  :bank="bank"
                  :amount="paymentAmount"
                  :is-primary="bank.isPrimary"
                />
              </div>

              <!-- Slip uploader -->
              <div v-show="!paymentConfirmed" class="bg-white rounded-2xl border border-slate-200 shadow-sm p-5">
                <PaymentSlipUploader @file-selected="slipFile = $event" />
              </div>

              <!-- Submit -->
              <div v-show="!paymentConfirmed" class="space-y-3">
                <p v-if="paymentError" class="text-red-500 text-sm text-center">{{ paymentError }}</p>
                <button
                  class="w-full bg-primary text-white font-bold py-4 rounded-2xl text-base hover:bg-leaf transition-colors shadow-sm disabled:opacity-50 flex items-center justify-center gap-2"
                  :disabled="!slipFile || isPaymentSubmitting"
                  @click="handlePaymentSubmit"
                >
                  <span v-if="isPaymentSubmitting" class="inline-block w-4 h-4 border-2 border-white/40 border-t-white rounded-full animate-spin" />
                  {{ isPaymentSubmitting ? 'กำลังส่งข้อมูล...' : '✅ ยืนยันการชำระเงิน' }}
                </button>
                <p class="text-center text-xs text-slate-400">กรุณาอัปโหลดสลิปก่อนกดยืนยัน</p>
              </div>

              <!-- Confirmed -->
              <div v-show="paymentConfirmed" class="space-y-5">
                <div class="bg-white rounded-2xl border border-green-200 shadow-sm p-6 text-center">
                  <div class="text-4xl mb-3">✅</div>
                  <h2 class="font-bold text-forest text-xl mb-1">ส่งสลิปเรียบร้อยแล้ว!</h2>
                  <p class="text-slate-500 text-sm">เราจะตรวจสอบและยืนยันภายใน 30 นาที</p>
                  <p class="text-slate-400 text-xs mt-2">รหัสการจอง: <span class="font-mono font-bold text-forest">{{ confirmedBookingCode }}</span></p>
                </div>
                <NuxtLink to="/account/bookings" class="block w-full text-center bg-white border border-slate-200 rounded-2xl py-3 font-bold text-forest hover:border-primary transition">
                  ดูการจองของฉัน
                </NuxtLink>
                <NuxtLink to="/" class="block w-full text-center bg-slate-50 border border-slate-200 rounded-2xl py-3 font-medium text-slate-600 hover:border-primary transition">
                  กลับหน้าหลัก
                </NuxtLink>
              </div>

            </div>
          </div>

        </div>
      </div>
    </template>
  </div>
</template>

<script setup lang="ts">
import { MapPin, Star, CalendarDays, ShieldCheck, CalendarCheck, BadgeCheck, Landmark, Smartphone } from 'lucide-vue-next'
import type { MockBankAccount } from '~/types/booking'
import { formatCurrency } from '~/utils/formatters'
import type { BookingStep, TourPackageMock, PackageOption, BookingDraft, Step1Data, AgeType, RentalItem, PackageDate } from '~/types/booking'
import { createEmptyTraveler } from '~/types/booking'
import { useBookingStore } from '~/stores/bookingStore'
import { useSupabase } from '~/composables/useSupabase'

const DEFAULT_IMG = 'https://placehold.co/600x240/e2e8f0/94a3b8?text=No+Image'

// ─── Route ───────────────────────────────────────────────────────────────────
const route     = useRoute()
const packageId = route.params.packageId as string

// ─── Fetch State ─────────────────────────────────────────────────────────────
const loading    = ref(true)
const fetchError = ref<string | null>(null)
const pkg        = ref<TourPackageMock | null>(null)

// ─── Helpers ─────────────────────────────────────────────────────────────────
const THAI_MONTHS = ['ม.ค.','ก.พ.','มี.ค.','เม.ย.','พ.ค.','มิ.ย.','ก.ค.','ส.ค.','ก.ย.','ต.ค.','พ.ย.','ธ.ค.']

function thaiDate(dateStr: string): string {
  const d = new Date(dateStr)
  return `${d.getDate()} ${THAI_MONTHS[d.getMonth()]} ${d.getFullYear() + 543 - 2500}`
}

function dateLabel(dep: string, ret: string): string {
  return `${thaiDate(dep)}–${thaiDate(ret)}`
}

// ─── Fetch ───────────────────────────────────────────────────────────────────
onMounted(async () => {
  const supabase = useSupabase()

  // 1. ดึง package ที่เลือก + tour
  const { data: pkgRow, error: pkgErr } = await supabase
    .from('packages')
    .select(`
      id, name, tour_id, departure_date, return_date,
      price_adult, price_child, price_infant,
      available_seats, total_seats, status,
      inclusions, exclusions,
      early_bird_discount, early_bird_deadline,
      tours (
        id, title_th, location, category,
        duration_days, duration_nights, min_age,
        cover_image_url
      )
    `)
    .eq('id', packageId)
    .single()

  if (pkgErr || !pkgRow) {
    fetchError.value = pkgErr?.message ?? 'ไม่พบแพ็คเกจ'
    loading.value = false
    return
  }

  const tour = pkgRow.tours as any

  // 2. ดึง packages ทั้งหมดของ tour นี้ (สำหรับ dates + options)
  const { data: allPkgs } = await supabase
    .from('packages')
    .select('id, name, departure_date, return_date, price_adult, price_child, price_infant, available_seats, total_seats, status, inclusions, early_bird_discount, early_bird_deadline')
    .eq('tour_id', pkgRow.tour_id)
    .in('status', ['open', 'full'])
    .order('departure_date', { ascending: true })

  // 3. ดึง pickup points ของ package นี้
  const { data: pickupRows } = await supabase
    .from('package_pickup_points')
    .select('id, name, address, map_url, pickup_time, price_delta_adult, price_delta_child, price_delta_infant, sort_order, notes')
    .eq('package_id', packageId)
    .eq('is_active', true)
    .order('sort_order', { ascending: true })

  // 4. Stats จาก v_tour_cards
  const { data: stats } = await supabase
    .from('v_tour_cards')
    .select('avg_rating, booking_count')
    .eq('id', pkgRow.tour_id)
    .single()

  const packages = (allPkgs ?? []) as any[]

  // ── Group packages by departure_date ──────────────────────────────────────
  const dateMap: Record<string, any[]> = {}
  for (const p of packages) {
    if (!dateMap[p.departure_date]) dateMap[p.departure_date] = []
    dateMap[p.departure_date].push(p)
  }

  // ── Build dates array ─────────────────────────────────────────────────────
  const now = new Date()
  const dates: PackageDate[] = Object.entries(dateMap).map(([dep, depPkgs]) => {
    const ret = depPkgs[0].return_date
    const minSeats = Math.min(...depPkgs.map((p: any) => p.available_seats))
    const allFull  = depPkgs.every((p: any) => p.status === 'full')
    const anyEb    = depPkgs.some((p: any) =>
      p.early_bird_discount != null &&
      p.early_bird_deadline != null &&
      new Date(p.early_bird_deadline) > now
    )
    const ebPkg    = depPkgs.find((p: any) => anyEb && p.early_bird_discount != null)
    return {
      label:            dateLabel(dep, ret),
      isoDate:          dep,
      status:           allFull ? 'full' : minSeats <= 3 ? 'almost' : 'available',
      seatsLeft:        minSeats,
      viewersCount:     0,
      hasEarlyBird:     anyEb,
      earlyBirdDeadline: ebPkg?.early_bird_deadline,
      earlyBirdPercent:  ebPkg?.early_bird_discount ? Number(ebPkg.early_bird_discount) : undefined,
    } as PackageDate
  })

  // ── Build PackageOptions for the initially selected date ──────────────────
  const initDate   = pkgRow.departure_date
  const initPkgs   = dateMap[initDate] ?? [pkgRow]
  const pkgOptions = buildOptions(initPkgs)

  // ── Pickup points ─────────────────────────────────────────────────────────
  const pickupPoints = (pickupRows ?? []).map((r: any) => ({
    id:              r.id,
    name:            r.name,
    address:         r.address ?? '',
    mapUrl:          r.map_url,
    pickupTime:      r.pickup_time ?? '',
    priceDeltaAdult: Number(r.price_delta_adult),
    priceDeltaChild: Number(r.price_delta_child),
    priceDeltaInfant: Number(r.price_delta_infant),
    sortOrder:       r.sort_order,
    notes:           r.notes,
  }))

  pkg.value = {
    packageId:        packageId,
    tourId:           pkgRow.tour_id,
    tourTitle:        tour.title_th,
    tourLocation:     tour.location,
    tourImage:        tour.cover_image_url ?? '',
    tourDurationDays: tour.duration_days,
    tourDurationNights: tour.duration_nights,
    tourRating:       Number(stats?.avg_rating ?? 0),
    tourBookingCount: Number(stats?.booking_count ?? 0).toLocaleString(),
    tourCategory:     tour.category,
    tourMinAge:       tour.min_age ?? 0,
    depositPercent:   30,
    cancelFreeDays:   15,
    packages:         pkgOptions,
    dates,
    pickupPoints,
    allowWalkIn:      false,
    walkInFeeAdult:   0,
    walkInFeeChild:   0,
    // เก็บ dateMap เพื่อ update options เมื่อเปลี่ยนวัน
    _dateMap:         dateMap,
  } as any

  // ── Init step1 ────────────────────────────────────────────────────────────
  step1Data.value.selectedPackageId = pkgRow.id
  step1Data.value.selectedDate      = dateLabel(initDate, pkgRow.return_date)
  step1Data.value.selectedIsoDate   = initDate

  loading.value = false

  // ── Auth state ────────────────────────────────────────────────────────────
  const { data: { session } } = await supabase.auth.getSession()
  isLoggedIn.value = !!session
  googleName.value = session?.user?.user_metadata?.full_name ?? session?.user?.email ?? undefined

  if (session?.user?.id) {
    const { data: profile } = await supabase
      .from('profiles')
      .select('first_name_th, last_name_th, first_name_en, last_name_en, nickname, gender, date_of_birth, doc_type, id_card_number, passport_number, food_preference, food_allergy_detail, emergency_name, emergency_phone, emergency_relation')
      .eq('id', session.user.id)
      .single()
    if (profile?.first_name_th) userProfile.value = profile
  }

  supabase.auth.onAuthStateChange((_e, s) => {
    isLoggedIn.value = !!s
    googleName.value = s?.user?.user_metadata?.full_name ?? s?.user?.email ?? undefined
  })

  // ── Restore draft from session ────────────────────────────────────────────
  bookingStore.loadDraftFromSession()
  if (bookingStore.draft?.packageId === packageId) {
    Object.assign(draft, bookingStore.draft)
    step1Data.value = {
      selectedPackageId: draft.packageName
        ? (pkgOptions.find(p => p.name === draft.packageName)?.id ?? pkgRow.id)
        : pkgRow.id,
      selectedDate:     draft.selectedDate,
      selectedIsoDate:  draft.selectedIsoDate,
      numAdults:        draft.numAdults,
      numChildren:      draft.numChildren,
      numInfants:       draft.numInfants,
      pickupPointId:    draft.pickupPointId ?? '',
    }
    // ถ้า return จาก Google login → กลับไป step สุดท้ายที่ค้างอยู่
    if (draft.travelers?.length > 0) {
      currentStep.value = 5
    }
  }
})

function buildOptions(pkgs: any[]): PackageOption[] {
  return pkgs.map((p, idx) => ({
    id:          p.id,
    name:        p.name,
    priceAdult:  Number(p.price_adult),
    priceChild:  Number(p.price_child),
    priceInfant: Number(p.price_infant ?? 0),
    inclusions:  (p.inclusions as string[]) ?? [],
    recommended: idx === 1 || pkgs.length === 1,
  }))
}

// ─── When user changes date → update pkg.packages ────────────────────────────
function onStep1Update(val: Step1Data) {
  step1Data.value = val
  if (pkg.value && val.selectedIsoDate && (pkg.value as any)._dateMap) {
    const depPkgs = (pkg.value as any)._dateMap[val.selectedIsoDate]
    if (depPkgs?.length) {
      pkg.value = { ...pkg.value, packages: buildOptions(depPkgs) }
      // ถ้า selectedPackageId ไม่อยู่ใน options ใหม่ → reset ไปตัวแรก
      if (!pkg.value.packages.find(p => p.id === val.selectedPackageId)) {
        step1Data.value = { ...val, selectedPackageId: pkg.value.packages[0]?.id ?? '' }
      }
    }
  }
}

// ─── Auth State ───────────────────────────────────────────────────────────────
const isLoggedIn   = ref(false)
const googleName   = ref<string | undefined>(undefined)
const userProfile  = ref<Record<string, any> | null>(null)

// ─── Step State ───────────────────────────────────────────────────────────────
const currentStep  = ref<BookingStep>(1)
const isSubmitting = ref(false)

// ─── Step 1 Data ─────────────────────────────────────────────────────────────
const step1Data = ref<Step1Data>({
  selectedPackageId: '',
  selectedDate:      '',
  selectedIsoDate:   '',
  numAdults:         2,
  numChildren:       0,
  numInfants:        0,
  pickupPointId:     '',
})

const selectedPkgOption = computed<PackageOption | undefined>(() =>
  pkg.value?.packages.find(p => p.id === step1Data.value.selectedPackageId)
)

const hasEarlyBird = computed(() => {
  const d = pkg.value?.dates.find(d => d.isoDate === step1Data.value.selectedIsoDate)
  return d?.hasEarlyBird ?? false
})

// ─── Draft ────────────────────────────────────────────────────────────────────
const bookingStore = useBookingStore()

const draft = reactive<BookingDraft>({
  packageId:        packageId,
  tourTitle:        '',
  packageName:      '',
  selectedDate:     '',
  selectedIsoDate:  '',
  numAdults:        2,
  numChildren:      0,
  numInfants:       0,
  pricePerAdult:    0,
  pricePerChild:    0,
  pricePerInfant:   0,
  pickupPointId:    '',
  pickupPointName:  '',
  pickupPointTime:  '',
  pickupPriceDelta: 0,
  travelers:        [],
  rentalItems:      [],
  rentalTotal:      0,
  couponCode:       '',
  discountAmount:   0,
  totalPrice:       0,
  refundBankInfo:   null,
  createdAt:        new Date().toISOString(),
})

const computedTourTotal = computed(() => {
  const o = selectedPkgOption.value
  if (!o) return 0
  return o.priceAdult  * step1Data.value.numAdults +
         o.priceChild  * step1Data.value.numChildren +
         o.priceInfant * step1Data.value.numInfants
})

const currentPickupName = computed(() => {
  const ptId = step1Data.value.pickupPointId
  if (!ptId || !pkg.value) return ''
  if (ptId === 'walk_in') return 'หน้างาน (Walk-in)'
  return pkg.value.pickupPoints.find(p => p.id === ptId)?.name ?? ''
})

const pickupPriceDelta = computed(() => {
  const ptId = step1Data.value.pickupPointId
  if (!ptId || !pkg.value) return 0
  if (ptId === 'walk_in') {
    return pkg.value.walkInFeeAdult  * step1Data.value.numAdults +
           pkg.value.walkInFeeChild  * step1Data.value.numChildren
  }
  const pt = pkg.value.pickupPoints.find(p => p.id === ptId)
  if (!pt) return 0
  return pt.priceDeltaAdult   * step1Data.value.numAdults +
         pt.priceDeltaChild   * step1Data.value.numChildren +
         pt.priceDeltaInfant  * step1Data.value.numInfants
})

const grandTotal = computed(() =>
  computedTourTotal.value + pickupPriceDelta.value + draft.rentalTotal - draft.discountAmount
)

const totalTravelers = computed(() =>
  step1Data.value.numAdults + step1Data.value.numChildren + step1Data.value.numInfants
)

const travelerAgeTypes = computed<AgeType[]>(() => {
  const types: AgeType[] = []
  for (let i = 0; i < step1Data.value.numAdults;   i++) types.push('adult')
  for (let i = 0; i < step1Data.value.numChildren; i++) types.push('child')
  for (let i = 0; i < step1Data.value.numInfants;  i++) types.push('infant')
  return types
})

// ─── Navigation ───────────────────────────────────────────────────────────────
function syncDraftFromStep1() {
  if (!pkg.value) return
  const o   = selectedPkgOption.value
  const ptId = step1Data.value.pickupPointId
  const pt   = pkg.value.pickupPoints.find(p => p.id === ptId)

  draft.packageId        = packageId
  draft.tourTitle        = pkg.value.tourTitle
  draft.packageName      = o?.name ?? ''
  draft.selectedDate     = step1Data.value.selectedDate
  draft.selectedIsoDate  = step1Data.value.selectedIsoDate
  draft.numAdults        = step1Data.value.numAdults
  draft.numChildren      = step1Data.value.numChildren
  draft.numInfants       = step1Data.value.numInfants
  draft.pricePerAdult    = o?.priceAdult  ?? 0
  draft.pricePerChild    = o?.priceChild  ?? 0
  draft.pricePerInfant   = o?.priceInfant ?? 0
  draft.pickupPointId    = ptId
  draft.pickupPointName  = ptId === 'walk_in' ? 'หน้างาน (Walk-in)' : (pt?.name ?? '')
  draft.pickupPointTime  = ptId === 'walk_in' ? '' : (pt?.pickupTime ?? '')
  draft.pickupPriceDelta = pickupPriceDelta.value
  draft.totalPrice       = grandTotal.value
}

function ensureTravelers() {
  const types = travelerAgeTypes.value
  if (draft.travelers.length !== types.length) {
    draft.travelers = types.map((t, i) => draft.travelers[i] ?? createEmptyTraveler(t))
  }
}

function goToStep2() {
  syncDraftFromStep1()
  ensureTravelers()

  // Auto-fill first traveler from user profile (if logged in and form is empty)
  const p = userProfile.value
  if (p && draft.travelers.length > 0 && !draft.travelers[0]?.firstNameTh) {
    const t = draft.travelers[0]!
    draft.travelers[0] = {
      ...t,
      firstNameTh:      p.first_name_th     || t.firstNameTh,
      lastNameTh:       p.last_name_th      || t.lastNameTh,
      firstNameEn:      p.first_name_en     || t.firstNameEn,
      lastNameEn:       p.last_name_en      || t.lastNameEn,
      nickname:         p.nickname          || t.nickname,
      gender:           p.gender            || t.gender,
      dateOfBirth:      p.date_of_birth     || t.dateOfBirth,
      docType:          p.doc_type          || t.docType,
      idCardNumber:     p.id_card_number    || t.idCardNumber,
      passportNumber:   p.passport_number   || t.passportNumber,
      food:             p.food_preference   || t.food,
      foodAllergyDetail: p.food_allergy_detail || t.foodAllergyDetail,
      emergencyName:    p.emergency_name    || t.emergencyName,
      emergencyPhone:   p.emergency_phone   || t.emergencyPhone,
      emergencyRelation: p.emergency_relation || t.emergencyRelation,
    }
  }

  bookingStore.setDraft({ ...draft })
  currentStep.value = 2
  window.scrollTo({ top: 0, behavior: 'smooth' })
}

function goToStep3Equipment() {
  bookingStore.setDraft({ ...draft })
  currentStep.value = 3
  window.scrollTo({ top: 0, behavior: 'smooth' })
}

function onEquipmentNext(items: RentalItem[], total: number) {
  draft.rentalItems = items
  draft.rentalTotal = total
  draft.totalPrice  = grandTotal.value
  bookingStore.setDraft({ ...draft })
  currentStep.value = 4
  window.scrollTo({ top: 0, behavior: 'smooth' })
}

function goToStep5() {
  bookingStore.setDraft({ ...draft })
  currentStep.value = 5
  window.scrollTo({ top: 0, behavior: 'smooth' })
}

function onCouponUpdate(code: string, amount: number) {
  draft.couponCode     = code
  draft.discountAmount = amount
  draft.totalPrice     = grandTotal.value
}

function onEditStep(s: number) {
  currentStep.value = s <= 1 ? 1 : s <= 2 ? 2 : s <= 3 ? 3 : 4
}

async function handleConfirm() {
  if (!isLoggedIn.value) return
  isSubmitting.value = true
  try {
    syncDraftFromStep1()
    draft.totalPrice = grandTotal.value

    const supabase = useSupabase()
    const { data: { session } } = await supabase.auth.getSession()
    if (!session) { isSubmitting.value = false; return }

    // 1. สร้าง booking
    const { data: booking, error: bookingErr } = await supabase
      .from('bookings')
      .insert({
        package_id:       step1Data.value.selectedPackageId,
        user_id:          session.user.id,
        status:           'pending',
        num_adults:       draft.numAdults,
        num_children:     draft.numChildren,
        num_infants:      draft.numInfants,
        package_price:    draft.totalPrice,
        discount_amount:  draft.discountAmount || 0,
        total_price:      draft.totalPrice - (draft.discountAmount || 0),
        notes:            null,
      })
      .select('id, booking_code')
      .single()

    if (bookingErr || !booking) {
      console.error('booking error:', bookingErr?.message)
      isSubmitting.value = false
      return
    }

    // 2. บันทึก travelers
    if (draft.travelers.length > 0) {
      const travelerRows = draft.travelers.map(t => ({
        booking_id:                  booking.id,
        title:                       t.title,
        first_name_th:               t.firstNameTh,
        last_name_th:                t.lastNameTh,
        first_name_en:               t.firstNameEn || null,
        last_name_en:                t.lastNameEn  || null,
        nickname:                    t.nickname     || null,
        gender:                      t.gender       || 'other',
        date_of_birth:               t.dateOfBirth  || null,
        age_type:                    t.ageType,
        id_card_number:              t.docType === 'id_card'   ? (t.idCardNumber   || null) : null,
        passport_number:             t.docType === 'passport'  ? (t.passportNumber || null) : null,
        special_food:                t.food,
        food_allergy_detail:         t.foodAllergyDetail || null,
        emergency_contact_name:      t.emergencyName    || null,
        emergency_contact_phone:     t.emergencyPhone   || null,
        emergency_contact_relation:  t.emergencyRelation || null,
      }))
      await supabase.from('travelers').insert(travelerRows)
    }

    // snapshot ราคา + booking id ณ ตอน confirm
    confirmedBookingId.value  = booking.id
    confirmedTotalPrice.value = grandTotal.value

    // booking_code ถูก generate โดย DB trigger — ถ้า null ให้ refetch
    let code = booking.booking_code
    if (!code) {
      const { data: refetched } = await supabase
        .from('bookings').select('booking_code').eq('id', booking.id).single()
      code = refetched?.booking_code ?? null
    }
    confirmedBookingCode.value = code ?? `BK-${new Date().toISOString().slice(0,10).replace(/-/g,'')}-${booking.id.slice(0,5).toUpperCase()}`

    bookingStore.clearDraft()
    currentStep.value = 6
    window.scrollTo({ top: 0, behavior: 'smooth' })
  } finally {
    isSubmitting.value = false
  }
}

function handleSoftLogin() { /* soft login handled via onAuthStateChange */ }

async function handleGoogleLogin() {
  // บันทึก draft ก่อน redirect
  syncDraftFromStep1()
  draft.totalPrice = grandTotal.value
  bookingStore.setDraft({ ...draft })
  await bookingStore.saveDraftToSession()

  const supabase    = useSupabase()
  // redirect กลับมาที่หน้า booking นี้ (ผ่าน callback) เพื่อ restore draft
  const redirectTo  = `${window.location.origin}/auth/callback?redirect=/booking/${packageId}`
  const { error }   = await supabase.auth.signInWithOAuth({
    provider: 'google',
    options:  { redirectTo },
  })
  if (error) {
    console.error('Google login error:', error.message)
  }
}

// ─── Payment State (Step 6) ───────────────────────────────────────────────────
const paymentType        = ref<'full' | 'deposit'>('full')
const paymentMethod      = ref<'qr' | 'bank'>('qr')
const slipFile           = ref<File | null>(null)
const isPaymentSubmitting = ref(false)
const paymentConfirmed   = ref(false)
const paymentError       = ref('')
const confirmedBookingCode = ref('')
const confirmedBookingId   = ref('')
const confirmedTotalPrice  = ref(0)

const paymentAmount = computed(() =>
  paymentType.value === 'full' ? confirmedTotalPrice.value : Math.ceil(confirmedTotalPrice.value * 0.3)
)

const paymentSeconds = ref(24 * 60 * 60)
const paymentCountdown = computed(() => {
  const h = Math.floor(paymentSeconds.value / 3600)
  const m = Math.floor((paymentSeconds.value % 3600) / 60)
  const s = paymentSeconds.value % 60
  return `${String(h).padStart(2,'0')}:${String(m).padStart(2,'0')}:${String(s).padStart(2,'0')}`
})
let paymentTimer: ReturnType<typeof setInterval> | null = null
watch(() => currentStep.value, (step) => {
  if (step === 6 && !paymentTimer) {
    paymentTimer = setInterval(() => { if (paymentSeconds.value > 0) paymentSeconds.value-- }, 1000)
  }
})
onUnmounted(() => { if (paymentTimer) clearInterval(paymentTimer) })

async function handlePaymentSubmit() {
  if (!slipFile.value) {
    paymentError.value = 'กรุณาอัปโหลดสลิปการโอนเงิน'
    return
  }
  if (!confirmedBookingId.value) {
    paymentError.value = 'ไม่พบข้อมูลการจอง'
    return
  }
  paymentError.value = ''
  isPaymentSubmitting.value = true

  try {
    const supabase = useSupabase()
    const { data: { session } } = await supabase.auth.getSession()
    if (!session) { paymentError.value = 'กรุณาเข้าสู่ระบบก่อน'; isPaymentSubmitting.value = false; return }

    // 1. Upload slip to Supabase Storage
    const ext      = slipFile.value.name.split('.').pop() ?? 'jpg'
    const filePath = `slips/${confirmedBookingId.value}/${Date.now()}.${ext}`
    const { error: uploadErr } = await supabase.storage
      .from('payment-slips')
      .upload(filePath, slipFile.value, { upsert: true })

    if (uploadErr) {
      paymentError.value = 'อัปโหลดสลิปไม่สำเร็จ: ' + uploadErr.message
      isPaymentSubmitting.value = false
      return
    }

    const { data: { publicUrl } } = supabase.storage
      .from('payment-slips')
      .getPublicUrl(filePath)

    // 2. Insert payment record
    const { error: payErr } = await supabase
      .from('payments')
      .insert({
        booking_id:       confirmedBookingId.value,
        amount:           paymentAmount.value,
        payment_method:   paymentMethod.value === 'qr' ? 'promptpay' : 'bank_transfer',
        status:           'verifying',
        slip_url:         publicUrl,
        slip_uploaded_at: new Date().toISOString(),
      })

    if (payErr) {
      paymentError.value = 'บันทึกการชำระเงินไม่สำเร็จ: ' + payErr.message
      isPaymentSubmitting.value = false
      return
    }

    isPaymentSubmitting.value = false
    paymentConfirmed.value = true
    window.scrollTo({ top: 0, behavior: 'smooth' })
  } catch (e: any) {
    paymentError.value = e.message ?? 'เกิดข้อผิดพลาด'
    isPaymentSubmitting.value = false
  }
}

const MOCK_BANK_ACCOUNTS: MockBankAccount[] = [
  {
    id: 'kbank-1', bankCode: 'KBANK', bankName: 'กสิกรไทย',
    accountNumber: '0521234567', accountName: 'บจก. มาร์ดา ทัวร์',
    promptpayId: '0812345678', qrImageUrl: null, isPrimary: true,
  },
  {
    id: 'scb-1', bankCode: 'SCB', bankName: 'ไทยพาณิชย์',
    accountNumber: '1112345678', accountName: 'บจก. มาร์ดา ทัวร์',
    promptpayId: null, qrImageUrl: null, isPrimary: false,
  },
]

// ─── Bank display helpers ─────────────────────────────────────────────────────
const BANK_META: Record<string, { abbr: string; color: string; textColor: string }> = {
  KBANK: { abbr: 'KBA', color: '#138f2d', textColor: '#fff' },
  SCB:   { abbr: 'SCB', color: '#4e2d8c', textColor: '#fff' },
  KTB:   { abbr: 'KTB', color: '#1ba5e1', textColor: '#fff' },
  BBL:   { abbr: 'BBL', color: '#1e4598', textColor: '#fff' },
  TTB:   { abbr: 'TTB', color: '#fc4f1f', textColor: '#fff' },
  BAY:   { abbr: 'BAY', color: '#fec43b', textColor: '#333' },
  GSB:   { abbr: 'GSB', color: '#eb198d', textColor: '#fff' },
  BAAC:  { abbr: 'BAAC', color: '#4b9b1f', textColor: '#fff' },
}
function bankColor(code: string)     { return BANK_META[code]?.color     ?? '#94a3b8' }
function bankTextColor(code: string) { return BANK_META[code]?.textColor ?? '#fff' }
function bankAbbr(code: string)      { return BANK_META[code]?.abbr      ?? code.slice(0, 3) }
</script>
