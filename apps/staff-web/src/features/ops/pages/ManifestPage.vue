<script setup lang="ts">
// ============================================================
// ManifestPage.vue — ใบรายชื่อผู้โดยสาร (Trip Manifest)
// Ops Module | Staff Web — Tour Booking System
//
// Route: /ops/manifest/:packageId  (name: 'ops-manifest')
// Permission: seats.read
// ============================================================

import { ref, computed, onMounted } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { useMasterDataStore } from '@/stores/masterDataStore'
import { supabase } from '@/lib/supabase'

const route      = useRoute()
const router     = useRouter()
const packageId  = route.params.packageId as string
const masterData = useMasterDataStore()

// ── Types ─────────────────────────────────────────────────
interface PackageInfo {
  name:           string
  departure_date: string
  return_date:    string
  tour_name:      string
  total_seats:    number
}

interface Traveler {
  id:                      string
  booking_id:              string
  booking_code:            string
  title:                   string
  first_name_th:           string
  last_name_th:            string
  first_name_en:           string | null
  last_name_en:            string | null
  age_type:                string
  gender:                  string
  id_card_number:          string | null
  passport_number:         string | null
  nationality:             string
  phone:                   string | null
  special_food:            string
  food_allergy_detail:     string | null
  special_needs:           string | null
  emergency_contact_name:  string | null
  emergency_contact_phone: string | null
  seat_code:               string | null   // null = unassigned
  van_order:               number | null
  van_name:                string | null
}

// ── State ─────────────────────────────────────────────────
const loading = ref(true)
const error   = ref<string | null>(null)
const pkgInfo = ref<PackageInfo | null>(null)
const travelers = ref<Traveler[]>([])

// Grouping
type VanGroup = { van_order: number; van_name: string; rows: Traveler[] }
const vanGroups  = computed<VanGroup[]>(() => {
  const assigned = travelers.value.filter(t => t.van_order !== null)
  const map = new Map<number, VanGroup>()
  for (const t of assigned) {
    const ord = t.van_order!
    if (!map.has(ord)) map.set(ord, { van_order: ord, van_name: t.van_name ?? `รถคันที่ ${ord}`, rows: [] })
    map.get(ord)!.rows.push(t)
  }
  // Sort each van's rows by seat_code numerically
  for (const g of map.values()) {
    g.rows.sort((a, b) => {
      const [ar, ac] = (a.seat_code ?? '').split('-')
      const [br, bc] = (b.seat_code ?? '').split('-')
      const rDiff = parseInt(ar ?? '0') - parseInt(br ?? '0')
      return rDiff !== 0 ? rDiff : (ac ?? '').localeCompare(bc ?? '')
    })
  }
  return [...map.values()].sort((a, b) => a.van_order - b.van_order)
})

const unassigned = computed(() => travelers.value.filter(t => t.van_order === null))

const specialCount = computed(() =>
  travelers.value.filter(t => t.special_food !== 'none' || t.special_needs).length
)

// ── Fetch ─────────────────────────────────────────────────
onMounted(async () => {
  masterData.ensureLoaded()
  try {
    // Package info
    const { data: pkg, error: e1 } = await supabase
      .from('packages')
      .select('name, departure_date, return_date, total_seats, tour:tours(title_th)')
      .eq('id', packageId)
      .single()
    if (e1) throw e1
    pkgInfo.value = {
      name:           pkg.name,
      departure_date: pkg.departure_date,
      return_date:    pkg.return_date,
      tour_name:      (pkg as any).tour?.title_th ?? '—',
      total_seats:    pkg.total_seats ?? 0,
    }

    // Travelers with seat assignments
    const { data: tvData } = await supabase
      .from('trip_vans')
      .select('id, van_order, van:vans(name)')
      .eq('package_id', packageId)
      .order('van_order')
    const tripVans: { id: string; van_order: number; van_name: string }[] =
      ((tvData ?? []) as any[]).map(tv => ({
        id:        tv.id,
        van_order: tv.van_order,
        van_name:  tv.van?.name ?? `รถคันที่ ${tv.van_order}`,
      }))

    // Seat assignments map: traveler_id → { seat_code, trip_van_id }
    const tripVanIds = tripVans.map(tv => tv.id)
    let seatMap: Record<string, { seat_code: string; trip_van_id: string }> = {}
    if (tripVanIds.length) {
      const { data: saData } = await supabase
        .from('seat_assignments')
        .select('traveler_id, seat_code, trip_van_id')
        .in('trip_van_id', tripVanIds)
      for (const sa of (saData ?? []) as any[]) {
        seatMap[sa.traveler_id] = { seat_code: sa.seat_code, trip_van_id: sa.trip_van_id }
      }
    }

    const tripVanMap: Record<string, { van_order: number; van_name: string }> = {}
    for (const tv of tripVans) tripVanMap[tv.id] = { van_order: tv.van_order, van_name: tv.van_name }

    // Travelers
    const tq: any = supabase
      .from('travelers')
      .select(`
        id, booking_id, title, first_name_th, last_name_th,
        first_name_en, last_name_en, age_type, gender,
        id_card_number, passport_number, nationality, phone,
        special_food, food_allergy_detail, special_needs,
        emergency_contact_name, emergency_contact_phone,
        booking:bookings!travelers_booking_id_fkey(booking_code, status)
      `)
    const { data: tData, error: e3 } = await tq
      .eq('booking.package_id' as any, packageId)
      .neq('booking.status' as any, 'cancelled')
    if (e3) throw e3

    travelers.value = ((tData ?? []) as any[])
      .filter(t => t.booking && t.booking.status !== 'cancelled')
      .map(t => {
        const seat     = seatMap[t.id]
        const vanInfo  = seat ? tripVanMap[seat.trip_van_id] : null
        return {
          id:                      t.id,
          booking_id:              t.booking_id,
          booking_code:            t.booking?.booking_code ?? '—',
          title:                   t.title,
          first_name_th:           t.first_name_th,
          last_name_th:            t.last_name_th,
          first_name_en:           t.first_name_en,
          last_name_en:            t.last_name_en,
          age_type:                t.age_type,
          gender:                  t.gender,
          id_card_number:          t.id_card_number,
          passport_number:         t.passport_number,
          nationality:             t.nationality,
          phone:                   t.phone,
          special_food:            t.special_food,
          food_allergy_detail:     t.food_allergy_detail,
          special_needs:           t.special_needs,
          emergency_contact_name:  t.emergency_contact_name,
          emergency_contact_phone: t.emergency_contact_phone,
          seat_code:               seat?.seat_code ?? null,
          van_order:               vanInfo?.van_order ?? null,
          van_name:                vanInfo?.van_name ?? null,
        }
      })
  } catch (e: any) {
    error.value = e.message
  } finally {
    loading.value = false
  }
})

// ── Helpers ───────────────────────────────────────────────
const ageLabel: Record<string, string> = {
  adult: 'ผู้ใหญ่', child: 'เด็ก', infant: 'ทารก',
}

function fmtDate(s: string) {
  return new Date(s + 'T00:00:00').toLocaleDateString('th-TH', {
    weekday: 'short', year: 'numeric', month: 'short', day: 'numeric',
  })
}

function printPage() {
  window.print()
}
</script>

<template>
  <div class="p-4 md:p-6 max-w-5xl mx-auto space-y-5 print:p-0 print:max-w-none">

    <!-- Controls (hidden when printing) -->
    <div class="flex items-center gap-3 flex-wrap print:hidden">
      <button class="btn btn-ghost btn-sm gap-1 -ml-2" @click="router.back()">
        <svg xmlns="http://www.w3.org/2000/svg" class="h-4 w-4" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2">
          <path stroke-linecap="round" stroke-linejoin="round" d="M15 19l-7-7 7-7" />
        </svg>
        ย้อนกลับ
      </button>
      <div class="flex-1"></div>
      <button class="btn btn-primary btn-sm gap-2" @click="printPage">
        <svg xmlns="http://www.w3.org/2000/svg" class="h-4 w-4" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2">
          <path stroke-linecap="round" stroke-linejoin="round" d="M17 17h2a2 2 0 002-2v-4a2 2 0 00-2-2H5a2 2 0 00-2 2v4a2 2 0 002 2h2m2 4h6a2 2 0 002-2v-4a2 2 0 00-2-2H9a2 2 0 00-2 2v4a2 2 0 002 2zm8-12V5a2 2 0 00-2-2H9a2 2 0 00-2 2v4h10z" />
        </svg>
        พิมพ์
      </button>
    </div>

    <!-- Loading -->
    <div v-if="loading" class="flex justify-center py-12 print:hidden">
      <span class="loading loading-spinner loading-lg text-primary"></span>
    </div>

    <!-- Error -->
    <div v-else-if="error" class="alert alert-error text-sm print:hidden">{{ error }}</div>

    <template v-else-if="pkgInfo">

      <!-- Header -->
      <div class="text-center space-y-1 pb-4 border-b border-base-200 print:border-black">
        <h1 class="text-xl font-bold print:text-2xl">ใบรายชื่อผู้โดยสาร</h1>
        <p class="text-base font-semibold">{{ pkgInfo.tour_name }}</p>
        <p class="text-sm text-base-content/70 print:text-black">{{ pkgInfo.name }}</p>
        <p class="text-sm">
          {{ fmtDate(pkgInfo.departure_date) }}
          <template v-if="pkgInfo.departure_date !== pkgInfo.return_date">
            → {{ fmtDate(pkgInfo.return_date) }}
          </template>
        </p>
        <div class="flex justify-center gap-6 text-sm text-base-content/60 print:text-black pt-1">
          <span>ผู้โดยสารทั้งหมด <strong class="text-base-content">{{ travelers.length }}</strong> คน</span>
          <span v-if="specialCount > 0" class="text-warning print:text-black">
            ⚠️ มีความต้องการพิเศษ <strong>{{ specialCount }}</strong> คน
          </span>
          <span v-if="unassigned.length > 0" class="text-error print:text-black">
            ยังไม่จัดที่นั่ง <strong>{{ unassigned.length }}</strong> คน
          </span>
        </div>
      </div>

      <!-- Van groups -->
      <div
        v-for="(group, gi) in vanGroups"
        :key="group.van_order"
        class="space-y-2 print:break-inside-avoid"
        :class="{ 'print:break-before-page': gi > 0 }"
      >
        <!-- Van header -->
        <div class="flex items-center gap-3 py-1">
          <span class="font-bold text-base">🚐 {{ group.van_name }} (คันที่ {{ group.van_order }})</span>
          <span class="badge badge-sm">{{ group.rows.length }} คน</span>
        </div>

        <!-- Traveler table -->
        <div class="overflow-x-auto border border-base-200 rounded-xl print:border-black print:rounded-none">
          <table class="table table-xs print:text-xs">
            <thead class="bg-base-200 print:bg-gray-100">
              <tr>
                <th class="w-8 text-center">ที่นั่ง</th>
                <th class="w-6 text-center">#</th>
                <th>ชื่อ-นามสกุล</th>
                <th>ประเภท</th>
                <th>เอกสาร</th>
                <th>อาหาร / ความต้องการ</th>
                <th>ติดต่อฉุกเฉิน</th>
                <th>เบอร์โทร</th>
              </tr>
            </thead>
            <tbody>
              <tr
                v-for="(t, idx) in group.rows"
                :key="t.id"
                :class="{ 'bg-warning/5 print:bg-yellow-50': t.special_food !== 'none' || t.special_needs }"
              >
                <td class="text-center font-mono font-bold text-primary print:text-black">
                  {{ t.seat_code ?? '—' }}
                </td>
                <td class="text-center text-base-content/40 text-xs">{{ idx + 1 }}</td>
                <td>
                  <div class="font-medium whitespace-nowrap">
                    {{ t.title }} {{ t.first_name_th }} {{ t.last_name_th }}
                  </div>
                  <div v-if="t.first_name_en" class="text-xs text-base-content/50">
                    {{ t.first_name_en }} {{ t.last_name_en }}
                  </div>
                  <div class="text-xs text-base-content/40 font-mono">{{ t.booking_code }}</div>
                </td>
                <td class="whitespace-nowrap text-xs">
                  <div>{{ ageLabel[t.age_type] ?? t.age_type }}</div>
                  <div class="text-base-content/50">{{ t.nationality }}</div>
                </td>
                <td class="font-mono text-xs whitespace-nowrap">
                  <div v-if="t.id_card_number">🪪 {{ t.id_card_number }}</div>
                  <div v-if="t.passport_number">📘 {{ t.passport_number }}</div>
                  <span v-if="!t.id_card_number && !t.passport_number" class="text-base-content/30">—</span>
                </td>
                <td class="text-xs max-w-[160px]">
                  <div v-if="t.special_food !== 'none'" class="font-medium">
                    {{ masterData.foodLabel(t.special_food) }}
                  </div>
                  <div v-if="t.food_allergy_detail" class="text-base-content/60">
                    {{ t.food_allergy_detail }}
                  </div>
                  <div v-if="t.special_needs" class="text-warning print:text-black">
                    ⚠️ {{ t.special_needs }}
                  </div>
                  <span v-if="t.special_food === 'none' && !t.special_needs" class="text-base-content/30">—</span>
                </td>
                <td class="text-xs whitespace-nowrap">
                  <div v-if="t.emergency_contact_name">{{ t.emergency_contact_name }}</div>
                  <div v-if="t.emergency_contact_phone" class="font-mono">{{ t.emergency_contact_phone }}</div>
                  <span v-if="!t.emergency_contact_name" class="text-base-content/30">—</span>
                </td>
                <td class="font-mono text-xs whitespace-nowrap">
                  {{ t.phone ?? '—' }}
                </td>
              </tr>
            </tbody>
          </table>
        </div>
      </div>

      <!-- Unassigned travelers -->
      <div v-if="unassigned.length" class="space-y-2 print:break-inside-avoid">
        <div class="flex items-center gap-3 py-1">
          <span class="font-bold text-base text-warning print:text-black">⚠️ ยังไม่จัดที่นั่ง</span>
          <span class="badge badge-warning badge-sm">{{ unassigned.length }} คน</span>
        </div>
        <div class="overflow-x-auto border border-warning/40 rounded-xl print:border-black print:rounded-none">
          <table class="table table-xs print:text-xs">
            <thead class="bg-warning/10 print:bg-gray-100">
              <tr>
                <th>#</th>
                <th>ชื่อ-นามสกุล</th>
                <th>ประเภท</th>
                <th>อาหาร / ความต้องการ</th>
                <th>เบอร์โทร</th>
              </tr>
            </thead>
            <tbody>
              <tr v-for="(t, idx) in unassigned" :key="t.id">
                <td class="text-base-content/40 text-xs">{{ idx + 1 }}</td>
                <td>
                  <div class="font-medium">{{ t.title }} {{ t.first_name_th }} {{ t.last_name_th }}</div>
                  <div class="text-xs text-base-content/40 font-mono">{{ t.booking_code }}</div>
                </td>
                <td class="text-xs">{{ ageLabel[t.age_type] ?? t.age_type }}</td>
                <td class="text-xs">
                  <span v-if="t.special_food !== 'none'">{{ masterData.foodLabel(t.special_food) }}</span>
                  <span v-if="t.special_needs" class="ml-1">⚠️ {{ t.special_needs }}</span>
                  <span v-if="t.special_food === 'none' && !t.special_needs" class="text-base-content/30">—</span>
                </td>
                <td class="font-mono text-xs">{{ t.phone ?? '—' }}</td>
              </tr>
            </tbody>
          </table>
        </div>
      </div>

      <!-- Print footer -->
      <div class="hidden print:block text-center text-xs text-gray-400 pt-4 border-t border-gray-200 mt-6">
        พิมพ์วันที่ {{ new Date().toLocaleDateString('th-TH', { year: 'numeric', month: 'long', day: 'numeric' }) }}
        · Marda Tour Staff Portal
      </div>

    </template>

  </div>
</template>

<style>
@media print {
  @page { size: A4 landscape; margin: 12mm; }
  body { font-size: 10px; }
  .print\:break-before-page { break-before: page; }
}
</style>
