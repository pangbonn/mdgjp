<script setup lang="ts">
// ============================================================
// VoucherPage.vue — พิมพ์ตั๋วผู้เดินทางรายคน + QR Code
// Sales Module | Staff Web — Tour Booking System
//
// Route: /bookings/:id/vouchers  (meta: { noLayout: true })
// ไม่มี Sidebar — ออกแบบเพื่อพิมพ์โดยตรง
// ============================================================

import { ref, onMounted } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { useMasterDataStore } from '@/stores/masterDataStore'
import { supabase } from '@/lib/supabase'
import QRCode from 'qrcode'

const route      = useRoute()
const router     = useRouter()
const masterData = useMasterDataStore()

const bookingId = route.params.id as string

interface TravelerWithQR {
  id:            string
  title:         string
  first_name_th: string
  last_name_th:  string
  first_name_en: string
  last_name_en:  string
  age_type:      string
  passport_number: string | null
  id_card_number:  string | null
  special_food:    string | null
  food_allergy_detail: string | null
  emergency_contact_name:  string | null
  emergency_contact_phone: string | null
  qrDataUrl: string
}

interface BookingInfo {
  booking_code:   string
  tour_title_th:  string
  package_name:   string
  departure_date: string
  return_date:    string
  customer_name:  string
}

const booking   = ref<BookingInfo | null>(null)
const travelers = ref<TravelerWithQR[]>([])
const loading   = ref(true)
const error     = ref<string | null>(null)

function printPage() { window.print() }

function formatDate(s: string) {
  return new Date(s).toLocaleDateString('th-TH', {
    year: 'numeric', month: 'long', day: 'numeric',
  })
}

onMounted(async () => {
  masterData.ensureLoaded()
  try {
    const { data, error: err } = await supabase
      .from('bookings')
      .select(`
        booking_code,
        packages(name, departure_date, return_date, tours(title_th)),
        profiles!bookings_user_id_fkey(first_name_th, last_name_th),
        travelers(
          id, title, first_name_th, last_name_th, first_name_en, last_name_en,
          age_type, passport_number, id_card_number,
          special_food, food_allergy_detail,
          emergency_contact_name, emergency_contact_phone
        )
      `)
      .eq('id', bookingId)
      .single()

    if (err) throw err

    const d = data as any
    booking.value = {
      booking_code:   d.booking_code,
      tour_title_th:  d.packages?.tours?.title_th ?? '—',
      package_name:   d.packages?.name ?? '—',
      departure_date: d.packages?.departure_date ?? '',
      return_date:    d.packages?.return_date ?? '',
      customer_name:  d.profiles
        ? `${d.profiles.first_name_th} ${d.profiles.last_name_th}`
        : '—',
    }

    // Generate QR for each traveler
    travelers.value = await Promise.all(
      (d.travelers ?? []).map(async (t: any) => {
        const qrText   = `MARDA:${d.booking_code}:${t.id}`
        const qrDataUrl = await QRCode.toDataURL(qrText, {
          width:  180,
          margin: 1,
          color:  { dark: '#1a1a2e', light: '#ffffff' },
        })
        return { ...t, qrDataUrl }
      })
    )
  } catch (e: any) {
    error.value = e.message
  } finally {
    loading.value = false
  }
})
</script>

<template>
  <div class="min-h-screen bg-gray-100">

    <!-- ── Toolbar (ซ่อนตอนพิมพ์) ─────────────────────────── -->
    <div class="no-print sticky top-0 z-10 bg-white border-b border-gray-200 px-6 py-3 flex items-center gap-3 shadow-sm">
      <button class="btn btn-ghost btn-sm" @click="router.back()">← กลับ</button>
      <span class="text-sm font-medium flex-1">
        ตั๋วผู้เดินทาง — {{ booking?.booking_code ?? '...' }}
        <span class="text-base-content/50">({{ travelers.length }} ใบ)</span>
      </span>
      <button class="btn btn-primary btn-sm gap-2" @click="printPage">
        <svg xmlns="http://www.w3.org/2000/svg" class="h-4 w-4" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2">
          <path stroke-linecap="round" stroke-linejoin="round" d="M17 17h2a2 2 0 002-2v-4a2 2 0 00-2-2H5a2 2 0 00-2 2v4a2 2 0 002 2h2m2 4h6a2 2 0 002-2v-4a2 2 0 00-2-2H9a2 2 0 00-2 2v4a2 2 0 002 2zm8-12V5a2 2 0 00-2-2H9a2 2 0 00-2 2v4h10z"/>
        </svg>
        พิมพ์ตั๋ว
      </button>
    </div>

    <!-- Loading -->
    <div v-if="loading" class="flex justify-center py-20 no-print">
      <span class="loading loading-spinner loading-lg text-primary"></span>
    </div>

    <div v-else-if="error" class="p-8 text-center text-error no-print">{{ error }}</div>

    <!-- ── Voucher cards ───────────────────────────────────── -->
    <div v-else class="voucher-container p-6 space-y-6 max-w-3xl mx-auto">
      <div
        v-for="(t, i) in travelers"
        :key="t.id"
        class="voucher-card bg-white rounded-2xl overflow-hidden shadow-md border border-gray-200"
      >
        <!-- Header strip -->
        <div class="bg-gradient-to-r from-blue-700 to-blue-500 px-6 py-4 text-white">
          <div class="flex items-center justify-between">
            <div>
              <div class="text-xs font-medium opacity-75 tracking-widest uppercase">Marda Tour · Travel Voucher</div>
              <div class="text-lg font-bold mt-0.5">{{ booking?.tour_title_th }}</div>
              <div class="text-sm opacity-80 mt-0.5">{{ booking?.package_name }}</div>
            </div>
            <div class="text-right text-xs opacity-80 space-y-0.5">
              <div class="font-mono font-bold text-base text-white">{{ booking?.booking_code }}</div>
              <div>ใบที่ {{ i + 1 }} / {{ travelers.length }}</div>
            </div>
          </div>
        </div>

        <!-- Body -->
        <div class="flex gap-0">
          <!-- Left: traveler info -->
          <div class="flex-1 px-6 py-4 space-y-3">

            <!-- Traveler name -->
            <div>
              <div class="text-[10px] text-gray-400 uppercase tracking-widest font-semibold">ผู้เดินทาง / Passenger</div>
              <div class="text-xl font-bold text-gray-800 mt-0.5">
                {{ t.title }} {{ t.first_name_th }} {{ t.last_name_th }}
              </div>
              <div v-if="t.first_name_en || t.last_name_en" class="text-sm font-mono text-gray-500">
                {{ t.first_name_en }} {{ t.last_name_en }}
              </div>
              <div class="mt-1">
                <span class="inline-block text-xs font-semibold px-2 py-0.5 rounded-full"
                  :class="{
                    'bg-blue-100 text-blue-700':   t.age_type === 'adult',
                    'bg-green-100 text-green-700':  t.age_type === 'child',
                    'bg-pink-100 text-pink-700':    t.age_type === 'infant',
                  }"
                >
                  {{ t.age_type === 'adult' ? 'ผู้ใหญ่' : t.age_type === 'child' ? 'เด็ก' : 'ทารก' }}
                </span>
              </div>
            </div>

            <!-- Trip dates -->
            <div class="grid grid-cols-2 gap-3">
              <div>
                <div class="text-[10px] text-gray-400 uppercase tracking-widest font-semibold">วันออกเดินทาง</div>
                <div class="text-sm font-semibold text-gray-700 mt-0.5">{{ formatDate(booking!.departure_date) }}</div>
              </div>
              <div>
                <div class="text-[10px] text-gray-400 uppercase tracking-widest font-semibold">วันกลับ</div>
                <div class="text-sm font-semibold text-gray-700 mt-0.5">{{ formatDate(booking!.return_date) }}</div>
              </div>
            </div>

            <!-- Documents -->
            <div class="grid grid-cols-2 gap-3">
              <div v-if="t.passport_number">
                <div class="text-[10px] text-gray-400 uppercase tracking-widest font-semibold">Passport</div>
                <div class="text-sm font-mono text-gray-700 mt-0.5">{{ t.passport_number }}</div>
              </div>
              <div v-if="t.id_card_number">
                <div class="text-[10px] text-gray-400 uppercase tracking-widest font-semibold">เลขบัตรประชาชน</div>
                <div class="text-sm font-mono text-gray-700 mt-0.5">{{ t.id_card_number }}</div>
              </div>
            </div>

            <!-- Special requirements -->
            <div v-if="t.special_food && t.special_food !== 'none'" class="bg-amber-50 border border-amber-200 rounded-lg px-3 py-2">
              <div class="text-[10px] text-amber-600 uppercase tracking-widest font-semibold">ข้อกำหนดพิเศษ</div>
              <div class="text-sm text-amber-800 mt-0.5">
                {{ masterData.foodLabel(t.special_food) || t.special_food }}
                <span v-if="t.food_allergy_detail"> — {{ t.food_allergy_detail }}</span>
              </div>
            </div>

            <!-- Emergency contact -->
            <div v-if="t.emergency_contact_name">
              <div class="text-[10px] text-gray-400 uppercase tracking-widest font-semibold">ผู้ติดต่อฉุกเฉิน</div>
              <div class="text-sm text-gray-600 mt-0.5">
                {{ t.emergency_contact_name }}
                <span v-if="t.emergency_contact_phone"> · {{ t.emergency_contact_phone }}</span>
              </div>
            </div>
          </div>

          <!-- Divider (dashed) -->
          <div class="w-px border-l-2 border-dashed border-gray-200 my-4"></div>

          <!-- Right: QR code -->
          <div class="w-44 flex flex-col items-center justify-center px-4 py-4 gap-2">
            <img :src="t.qrDataUrl" alt="QR" class="w-36 h-36" />
            <div class="text-[10px] text-gray-400 text-center">สแกนเพื่อ Check-in</div>
            <div class="text-[10px] font-mono text-gray-500 text-center break-all">{{ t.id.slice(0, 8) }}…</div>
          </div>
        </div>

        <!-- Footer strip -->
        <div class="bg-gray-50 border-t border-gray-100 px-6 py-2 flex items-center justify-between text-[11px] text-gray-400">
          <span>ผู้จอง: {{ booking?.customer_name }}</span>
          <span>ออกโดย Marda Tour Staff Portal</span>
        </div>
      </div>

      <!-- No travelers -->
      <div v-if="travelers.length === 0" class="text-center py-16 text-gray-400 no-print">
        ไม่มีข้อมูลผู้เดินทาง
      </div>
    </div>

  </div>
</template>

<style>
@media print {
  .no-print { display: none !important; }
  body { background: white !important; }
  .voucher-container { padding: 0 !important; max-width: 100% !important; }
  .voucher-card {
    box-shadow: none !important;
    border: 1px solid #e5e7eb !important;
    page-break-after: always;
    break-after: page;
  }
  .voucher-card:last-child { page-break-after: avoid; break-after: avoid; }
}
</style>
