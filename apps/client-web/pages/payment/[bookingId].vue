<template>
  <div class="min-h-screen bg-mist">
    <div class="max-w-2xl mx-auto px-4 py-6 space-y-6">

      <!-- Loading -->
      <div v-if="loading" class="flex justify-center py-24">
        <span class="loading loading-spinner loading-lg text-primary" />
      </div>

      <!-- Not found -->
      <div v-else-if="!booking" class="text-center py-24 text-slate-400">
        <p class="font-bold text-lg">ไม่พบข้อมูลการจอง</p>
        <NuxtLink to="/account/bookings" class="mt-3 inline-block text-primary font-bold hover:underline">
          ดูการจองทั้งหมด →
        </NuxtLink>
      </div>

      <template v-else>
        <!-- ─── Header ──────────────────────────────────────────────────── -->
        <div class="bg-white rounded-2xl border border-slate-200 shadow-sm p-5 text-center">
          <div class="text-3xl mb-2">🎉</div>
          <h1 class="font-bold text-forest text-xl">จองสำเร็จแล้ว!</h1>
          <p class="text-slate-500 text-sm mt-1">รอแค่ยืนยันการชำระเงินเพื่อรับที่นั่งของคุณ</p>
          <div class="mt-3 bg-amber-50 rounded-xl px-4 py-2 inline-flex items-center gap-2">
            <span class="material-symbols-outlined text-amber-600 text-sm">schedule</span>
            <span class="text-amber-700 text-sm font-medium">กรุณาชำระภายใน {{ paymentCountdown }}</span>
          </div>
        </div>

        <!-- ─── Booking Summary ──────────────────────────────────────────── -->
        <div class="bg-white rounded-2xl border border-slate-200 shadow-sm p-4 space-y-2 text-sm">
          <div class="flex justify-between">
            <span class="text-slate-500">รหัสการจอง</span>
            <span class="font-mono font-bold text-forest">{{ booking.booking_code }}</span>
          </div>
          <div class="flex justify-between">
            <span class="text-slate-500">ทัวร์</span>
            <span class="text-forest font-medium text-right max-w-[60%]">{{ booking.packages?.tours?.title_th }}</span>
          </div>
          <div class="flex justify-between">
            <span class="text-slate-500">แพ็คเกจ</span>
            <span class="text-forest font-medium">{{ booking.packages?.name }}</span>
          </div>
          <div class="flex justify-between">
            <span class="text-slate-500">วันเดินทาง</span>
            <span class="text-forest font-medium">
              {{ booking.packages ? thaiDate(booking.packages.departure_date) : '—' }}
            </span>
          </div>
          <div class="flex justify-between border-t border-slate-100 pt-2">
            <span class="text-slate-500 font-bold">ยอดรวม</span>
            <span class="text-primary font-bold text-base">{{ formatCurrency(booking.total_price) }}</span>
          </div>
        </div>

        <!-- ─── Amount Selector ─────────────────────────────────────────── -->
        <div v-show="!isConfirmed" class="bg-white rounded-2xl border border-slate-200 shadow-sm p-5">
          <PaymentAmountSelector
            :total-price="booking.total_price"
            :deposit-percent="30"
            v-model="paymentType"
          />
        </div>

        <!-- ─── Method Selector ─────────────────────────────────────────── -->
        <div v-show="!isConfirmed" class="bg-white rounded-2xl border border-slate-200 shadow-sm p-5">
          <PaymentMethodSelector v-model="paymentMethod" />
        </div>

        <!-- ─── QR Display ──────────────────────────────────────────────── -->
        <div v-show="!isConfirmed && paymentMethod === 'qr'">
          <PaymentQRDisplay :amount="paymentAmount" :expired-in="1800" @regenerate="() => {}" />
        </div>

        <!-- ─── Bank Cards ───────────────────────────────────────────────── -->
        <div v-show="!isConfirmed && paymentMethod === 'bank'" class="space-y-3">
          <h3 class="font-bold text-forest text-sm px-1">บัญชีธนาคาร</h3>
          <div v-if="bankLoading" class="flex justify-center py-4">
            <span class="loading loading-spinner loading-sm text-primary" />
          </div>
          <PaymentBankCard
            v-for="bank in bankAccounts"
            :key="bank.id"
            :bank="bank"
            :amount="paymentAmount"
            :is-primary="bank.isPrimary"
          />
        </div>

        <!-- ─── Slip Uploader ────────────────────────────────────────────── -->
        <div v-show="!isConfirmed" class="bg-white rounded-2xl border border-slate-200 shadow-sm p-5">
          <PaymentSlipUploader @file-selected="slipFile = $event" />
        </div>

        <!-- ─── Submit ───────────────────────────────────────────────────── -->
        <div v-show="!isConfirmed" class="space-y-3">
          <p v-if="submitError" class="text-red-500 text-sm text-center">{{ submitError }}</p>
          <button
            class="w-full bg-primary text-white font-bold py-4 rounded-2xl text-base hover:bg-leaf transition-colors shadow-sm disabled:opacity-50 flex items-center justify-center gap-2"
            :disabled="!slipFile || isSubmitting"
            @click="handleSubmit"
          >
            <span v-if="isSubmitting" class="inline-block w-4 h-4 border-2 border-white/40 border-t-white rounded-full animate-spin" />
            {{ isSubmitting ? 'กำลังส่งข้อมูล...' : '✅ ยืนยันการชำระเงิน' }}
          </button>
          <p class="text-center text-xs text-slate-400">กรุณาอัปโหลดสลิปก่อนกดยืนยัน</p>
        </div>

        <!-- ─── Confirmed ────────────────────────────────────────────────── -->
        <div v-show="isConfirmed" class="space-y-5">
          <div class="bg-white rounded-2xl border border-green-200 shadow-sm p-6 text-center">
            <div class="text-4xl mb-3">✅</div>
            <h2 class="font-bold text-forest text-xl mb-1">ส่งสลิปเรียบร้อยแล้ว!</h2>
            <p class="text-slate-500 text-sm">เราจะตรวจสอบและยืนยันภายใน 30 นาที</p>
            <p class="text-slate-400 text-xs mt-2">
              รหัสการจอง: <span class="font-mono font-bold text-forest">{{ booking.booking_code }}</span>
            </p>
          </div>

          <div class="bg-white rounded-2xl border border-slate-200 shadow-sm p-5">
            <h3 class="font-bold text-forest text-sm mb-4">ขั้นตอนถัดไป</h3>
            <div class="space-y-4">
              <div v-for="(item, i) in statusTimeline" :key="i" class="flex items-start gap-3">
                <div
                  class="w-6 h-6 rounded-full flex items-center justify-center flex-shrink-0 text-xs font-bold"
                  :class="item.done ? 'bg-primary text-white' : 'bg-slate-100 text-slate-400'"
                >{{ item.done ? '✓' : i + 1 }}</div>
                <div>
                  <p class="text-sm font-medium text-forest">{{ item.title }}</p>
                  <p class="text-xs text-slate-400">{{ item.subtitle }}</p>
                </div>
              </div>
            </div>
          </div>

          <NuxtLink
            to="/account/bookings"
            class="block w-full text-center bg-primary text-white rounded-2xl py-3 font-bold hover:bg-forest transition"
          >ดูการจองของฉัน</NuxtLink>
          <NuxtLink
            to="/"
            class="block w-full text-center bg-white border border-slate-200 rounded-2xl py-3 font-bold text-forest hover:border-primary transition"
          >กลับหน้าหลัก</NuxtLink>
        </div>
      </template>
    </div>
  </div>
</template>

<script setup lang="ts">
import { formatCurrency } from '~/utils/formatters'
import { useSupabase } from '~/composables/useSupabase'
import type { MockBankAccount } from '~/types/booking'

const route     = useRoute()
const supabase  = useSupabase()
const bookingId = route.params.bookingId as string

// ─── Booking data from DB ─────────────────────────────────────────────────────
const loading = ref(true)

interface BookingData {
  id: string
  booking_code: string
  total_price: number
  status: string
  packages: {
    name: string
    departure_date: string
    return_date: string
    tours: { title_th: string; location: string } | null
  } | null
}

const booking = ref<BookingData | null>(null)

// ─── Bank accounts from DB ────────────────────────────────────────────────────
const bankLoading  = ref(true)
const bankAccounts = ref<MockBankAccount[]>([])

// ─── Thai date helper ─────────────────────────────────────────────────────────
const THAI_MONTHS = ['ม.ค.','ก.พ.','มี.ค.','เม.ย.','พ.ค.','มิ.ย.','ก.ค.','ส.ค.','ก.ย.','ต.ค.','พ.ย.','ธ.ค.']
function thaiDate(d: string) {
  const dt = new Date(d)
  return `${dt.getDate()} ${THAI_MONTHS[dt.getMonth()]} ${dt.getFullYear() + 543 - 2500}`
}

onMounted(async () => {
  // Fetch booking + packages + tours
  const { data: bk } = await supabase
    .from('bookings')
    .select(`
      id, booking_code, total_price, status,
      packages (
        name, departure_date, return_date,
        tours ( title_th, location )
      )
    `)
    .eq('id', bookingId)
    .single()

  booking.value = bk as BookingData | null
  loading.value = false

  // Fetch bank accounts
  const { data: banks } = await supabase
    .from('bank_accounts')
    .select('id, bank_name, bank_code, account_number, account_name, promptpay_id, is_primary')
    .eq('is_active', true)
    .order('is_primary', { ascending: false })

  bankAccounts.value = ((banks ?? []) as any[]).map(b => ({
    id:            b.id,
    bankCode:      b.bank_code,
    bankName:      b.bank_name,
    accountNumber: b.account_number,
    accountName:   b.account_name,
    promptpayId:   b.promptpay_id ?? null,
    qrImageUrl:    null,
    isPrimary:     b.is_primary,
  }))
  bankLoading.value = false
})

// ─── Payment State ────────────────────────────────────────────────────────────
const paymentType   = ref<'full' | 'deposit'>('full')
const paymentMethod = ref<'qr' | 'bank'>('qr')
const slipFile      = ref<File | null>(null)
const isSubmitting  = ref(false)
const isConfirmed   = ref(false)
const submitError   = ref('')

const paymentAmount = computed(() => {
  const total = booking.value?.total_price ?? 0
  return paymentType.value === 'full' ? total : Math.ceil(total * 0.3)
})

// ─── 24h Countdown ────────────────────────────────────────────────────────────
const paymentSeconds  = ref(24 * 60 * 60)
const paymentCountdown = computed(() => {
  const h = Math.floor(paymentSeconds.value / 3600)
  const m = Math.floor((paymentSeconds.value % 3600) / 60)
  const s = paymentSeconds.value % 60
  return `${String(h).padStart(2,'0')}:${String(m).padStart(2,'0')}:${String(s).padStart(2,'0')}`
})
let paymentTimer: ReturnType<typeof setInterval> | null = null
onMounted(() => {
  paymentTimer = setInterval(() => { if (paymentSeconds.value > 0) paymentSeconds.value-- }, 1000)
})
onUnmounted(() => { if (paymentTimer) clearInterval(paymentTimer) })

// ─── Submit ───────────────────────────────────────────────────────────────────
async function handleSubmit() {
  if (!slipFile.value) {
    submitError.value = 'กรุณาอัปโหลดสลิปการโอนเงิน'
    return
  }
  submitError.value  = ''
  isSubmitting.value = true

  try {
    const { data: { session } } = await supabase.auth.getSession()
    if (!session) { submitError.value = 'กรุณาเข้าสู่ระบบก่อน'; isSubmitting.value = false; return }

    // 1. Upload slip to Supabase Storage
    const ext      = slipFile.value.name.split('.').pop() ?? 'jpg'
    const filePath = `slips/${bookingId}/${Date.now()}.${ext}`
    const { error: uploadErr } = await supabase.storage
      .from('payment-slips')
      .upload(filePath, slipFile.value, { upsert: true })

    if (uploadErr) {
      submitError.value = 'อัปโหลดสลิปไม่สำเร็จ: ' + uploadErr.message
      isSubmitting.value = false
      return
    }

    const { data: { publicUrl } } = supabase.storage
      .from('payment-slips')
      .getPublicUrl(filePath)

    // 2. Insert payment record
    const { error: payErr } = await supabase
      .from('payments')
      .insert({
        booking_id:       bookingId,
        amount:           paymentAmount.value,
        payment_method:   paymentMethod.value === 'qr' ? 'promptpay' : 'bank_transfer',
        status:           'verifying',
        slip_url:         publicUrl,
        slip_uploaded_at: new Date().toISOString(),
      })

    if (payErr) {
      submitError.value = 'บันทึกการชำระเงินไม่สำเร็จ: ' + payErr.message
      isSubmitting.value = false
      return
    }

    isSubmitting.value = false
    isConfirmed.value  = true
    window.scrollTo({ top: 0, behavior: 'smooth' })
  } catch (e: any) {
    submitError.value  = e.message ?? 'เกิดข้อผิดพลาด'
    isSubmitting.value = false
  }
}

// ─── Status Timeline ──────────────────────────────────────────────────────────
const statusTimeline = computed(() => [
  { title: 'ส่งสลิปแล้ว',       subtitle: 'สลิปของคุณถูกส่งเรียบร้อย',       done: isConfirmed.value },
  { title: 'ตรวจสอบการชำระเงิน', subtitle: 'ทีมงานจะตรวจสอบภายใน 30 นาที',   done: false },
  { title: 'ยืนยันการจอง',       subtitle: 'คุณจะได้รับอีเมลยืนยันที่นั่ง',  done: false },
  { title: 'พร้อมเดินทาง!',      subtitle: 'เตรียมตัวให้พร้อม เราจะส่งรายละเอียดก่อนเดินทาง', done: false },
])
</script>
