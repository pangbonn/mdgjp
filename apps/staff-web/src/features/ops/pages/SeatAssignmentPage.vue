<script setup lang="ts">
// ============================================================
// SeatAssignmentPage.vue — จัดที่นั่งผู้โดยสาร
// Ops Module | Staff Web — Tour Booking System
//
// Route: /ops/seats/:packageId  (name: 'ops-seats')
// Permission: seats.read (ดู) | seats.assign_admin (แก้ไข)
// ============================================================

import { ref, computed, onMounted } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { useAuthStore } from '@/stores/authStore'
import { useMasterDataStore } from '@/stores/masterDataStore'
import { supabase } from '@/lib/supabase'

const route      = useRoute()
const router     = useRouter()
const auth       = useAuthStore()
const masterData = useMasterDataStore()

const packageId  = route.params.packageId as string
const canAssign  = computed(() => auth.permissions.includes('seats.assign_admin'))

// ── Types ─────────────────────────────────────────────────
interface SeatLayout {
  rows?:    number
  columns?: string[]
  locked?:  string[]   // seat_codes ที่ reserve ไว้ (คนขับ/ไกด์)
}

interface Van {
  id:           string
  name:         string
  license_plate: string
  total_seats:  number
  seat_layout:  SeatLayout
}

interface TripVan {
  id:          string
  van_order:   number
  van:         Van
  guide_id:    string | null
  guide:       { first_name_th: string; last_name_th: string } | null
}

interface GuideOption {
  id:            string
  first_name_th: string
  last_name_th:  string
}

interface Traveler {
  id:              string
  booking_id:      string
  booking_code:    string
  title:           string
  first_name_th:   string
  last_name_th:    string
  age_type:        string
  special_food:    string
  special_needs:   string | null
}

interface SeatAssignment {
  id:          string
  trip_van_id: string
  traveler_id: string
  booking_id:  string
  seat_code:   string
  is_locked:   boolean
}

interface PackageInfo {
  name:           string
  departure_date: string
  tour_name:      string
}

interface VanOption {
  id:            string
  name:          string
  license_plate: string
  total_seats:   number
}

// ── State ─────────────────────────────────────────────────
const loading      = ref(true)
const saving       = ref(false)
const error        = ref<string | null>(null)
const toast        = ref<{ type: 'success' | 'error'; message: string } | null>(null)

const pkgInfo      = ref<PackageInfo | null>(null)
const tripVans     = ref<TripVan[]>([])
const travelers    = ref<Traveler[]>([])
const assignments  = ref<SeatAssignment[]>([])

// Van management
const allVans         = ref<VanOption[]>([])
const addVanId        = ref('')
const showAddVan      = ref(false)
const removeVanTarget = ref<TripVan | null>(null)

// Guide assignment
const guides = ref<GuideOption[]>([])

const activeVanIdx = ref(0)

// ── Derived ───────────────────────────────────────────────
const activeVan = computed(() => tripVans.value[activeVanIdx.value] ?? null)

// Assignments for active van
const vanAssignments = computed(() =>
  activeVan.value
    ? assignments.value.filter(a => a.trip_van_id === activeVan.value!.id)
    : []
)

// Map seat_code → SeatAssignment for active van
const seatMap = computed(() => {
  const m: Record<string, SeatAssignment> = {}
  for (const a of vanAssignments.value) m[a.seat_code] = a
  return m
})

// traveler_id → Traveler lookup
const travelerMap = computed(() => {
  const m: Record<string, Traveler> = {}
  for (const t of travelers.value) m[t.id] = t
  return m
})

// Traveler IDs already assigned (in ANY van)
const assignedTravelerIds = computed(() =>
  new Set(assignments.value.map(a => a.traveler_id))
)

const unassignedTravelers = computed(() =>
  travelers.value.filter(t => !assignedTravelerIds.value.has(t.id))
)

// Seat grid from layout
const seatGrid = computed(() => {
  if (!activeVan.value) return []
  const layout = activeVan.value.van.seat_layout ?? {}
  const totalSeats = activeVan.value.van.total_seats
  const cols    = layout.columns?.length ? layout.columns : ['A', 'B', 'C']
  const numRows = layout.rows ?? Math.ceil(totalSeats / cols.length)
  const locked  = new Set(layout.locked ?? [])

  const grid: { code: string; row: number; col: string; isLocked: boolean }[][] = []
  for (let r = 1; r <= numRows; r++) {
    const row = []
    for (const col of cols) {
      const code = `${r}-${col}`
      row.push({ code, row: r, col, isLocked: locked.has(code) })
    }
    grid.push(row)
  }
  return grid
})

// Vans not yet assigned to this trip
const availableVans = computed(() => {
  const used = new Set(tripVans.value.map(tv => tv.van.id))
  return allVans.value.filter(v => !used.has(v.id))
})

// ── Selected traveler for assignment ──────────────────────
const selectedTravelerId = ref<string | null>(null)
const selectedTraveler   = computed(() =>
  selectedTravelerId.value ? travelerMap.value[selectedTravelerId.value] : null
)

// ── Fetch ─────────────────────────────────────────────────
async function fetchAll() {
  loading.value = true
  error.value   = null
  try {
    // All active vans (for add-van selector)
    const { data: vanData } = await supabase
      .from('vans')
      .select('id, name, license_plate, total_seats')
      .eq('is_active', true)
      .order('name')
    allVans.value = (vanData ?? []) as VanOption[]

    // All active staff (for guide assignment)
    const { data: guideData } = await supabase
      .from('profiles')
      .select('id, first_name_th, last_name_th')
      .eq('is_staff', true)
      .eq('is_active', true)
      .order('first_name_th')
    guides.value = (guideData ?? []) as GuideOption[]

    // Package info
    const { data: pkg, error: e1 } = await supabase
      .from('packages')
      .select('name, departure_date, tour:tours(title_th)')
      .eq('id', packageId)
      .single()
    if (e1) throw e1
    pkgInfo.value = {
      name:           pkg.name,
      departure_date: pkg.departure_date,
      tour_name:      (pkg as any).tour?.title_th ?? '—',
    }

    // Trip vans with van + guide details
    const { data: tvData, error: e2 } = await supabase
      .from('trip_vans')
      .select('id, van_order, guide_id, van:vans(id, name, license_plate, total_seats, seat_layout), guide:profiles!trip_vans_guide_id_fkey(first_name_th, last_name_th)')
      .eq('package_id', packageId)
      .order('van_order')
    if (e2) throw e2
    tripVans.value = (tvData ?? []) as unknown as TripVan[]

    if (tripVans.value.length === 0) {
      loading.value = false
      return
    }

    // Travelers via bookings (non-cancelled)
    const tq: any = supabase
      .from('travelers')
      .select(`
        id, booking_id, title, first_name_th, last_name_th,
        age_type, special_food, special_needs,
        booking:bookings!travelers_booking_id_fkey(booking_code, status)
      `)
    const { data: tData, error: e3 } = await tq
      .eq('booking.package_id', packageId)
      .neq('booking.status', 'cancelled')
    if (e3) throw e3

    travelers.value = ((tData ?? []) as any[])
      .filter(t => t.booking && t.booking.status !== 'cancelled')
      .map(t => ({
        id:            t.id,
        booking_id:    t.booking_id,
        booking_code:  t.booking?.booking_code ?? '—',
        title:         t.title,
        first_name_th: t.first_name_th,
        last_name_th:  t.last_name_th,
        age_type:      t.age_type,
        special_food:  t.special_food,
        special_needs: t.special_needs,
      }))

    // Seat assignments for all vans of this package
    const tripVanIds = tripVans.value.map(tv => tv.id)
    const { data: saData, error: e4 } = await supabase
      .from('seat_assignments')
      .select('id, trip_van_id, traveler_id, booking_id, seat_code, is_locked')
      .in('trip_van_id', tripVanIds)
    if (e4) throw e4
    assignments.value = (saData ?? []) as SeatAssignment[]

  } catch (e: any) {
    error.value = e.message
  } finally {
    loading.value = false
  }
}

onMounted(async () => {
  masterData.ensureLoaded()
  await fetchAll()
})

// ── Actions ───────────────────────────────────────────────
async function assignSeat(seatCode: string) {
  if (!canAssign.value || !selectedTravelerId.value || !activeVan.value) return

  // Already occupied?
  if (seatMap.value[seatCode]) return

  const traveler = travelerMap.value[selectedTravelerId.value]
  if (!traveler) return

  saving.value = true
  try {
    const payload = {
      trip_van_id:  activeVan.value.id,
      traveler_id:  selectedTravelerId.value,
      booking_id:   traveler.booking_id,
      seat_code:    seatCode,
      seat_row:     parseInt(seatCode),
      seat_column:  seatCode.split('-')[1] ?? '',
      assigned_by:  'staff',
    }
    const { data, error: err } = await supabase
      .from('seat_assignments')
      .insert(payload)
      .select('id, trip_van_id, traveler_id, booking_id, seat_code, is_locked')
      .single()
    if (err) throw err
    assignments.value.push(data as SeatAssignment)
    selectedTravelerId.value = null
    showToast('success', `จัดที่นั่ง ${seatCode} สำเร็จ`)
  } catch (e: any) {
    showToast('error', e.message)
  } finally {
    saving.value = false
  }
}

async function addVan() {
  if (!addVanId.value || !canAssign.value) return
  saving.value = true
  try {
    const nextOrder = tripVans.value.length + 1
    const { data, error: err } = await supabase
      .from('trip_vans')
      .insert({ package_id: packageId, van_id: addVanId.value, van_order: nextOrder })
      .select('id, van_order, van:vans(id, name, license_plate, total_seats, seat_layout)')
      .single()
    if (err) throw err
    tripVans.value.push(data as unknown as TripVan)
    addVanId.value   = ''
    showAddVan.value = false
    showToast('success', 'เพิ่มรถเข้าทริปแล้ว')
  } catch (e: any) {
    showToast('error', e.message)
  } finally {
    saving.value = false
  }
}

async function removeVan() {
  const tv = removeVanTarget.value
  if (!tv || !canAssign.value) return
  saving.value = true
  try {
    const { error: err } = await supabase.from('trip_vans').delete().eq('id', tv.id)
    if (err) throw err
    tripVans.value    = tripVans.value.filter(t => t.id !== tv.id)
    assignments.value = assignments.value.filter(a => a.trip_van_id !== tv.id)
    if (activeVanIdx.value >= tripVans.value.length) activeVanIdx.value = 0
    removeVanTarget.value = null
    showToast('success', 'ลบรถออกจากทริปแล้ว')
  } catch (e: any) {
    showToast('error', e.message)
  } finally {
    saving.value = false
  }
}

async function assignGuide(tripVan: TripVan, guideId: string | null) {
  if (!canAssign.value) return
  saving.value = true
  try {
    const { error: err } = await supabase
      .from('trip_vans')
      .update({ guide_id: guideId || null })
      .eq('id', tripVan.id)
    if (err) throw err

    // Update local state
    const tv = tripVans.value.find(t => t.id === tripVan.id)
    if (tv) {
      tv.guide_id = guideId || null
      tv.guide    = guideId
        ? (guides.value.find(g => g.id === guideId) ?? null)
        : null
    }

    const name = guideId
      ? guides.value.find(g => g.id === guideId)
      : null
    showToast('success', name ? `มอบหมายไกด์: ${name.first_name_th} ${name.last_name_th}` : 'ยกเลิกไกด์แล้ว')
  } catch (e: any) {
    showToast('error', e.message)
  } finally {
    saving.value = false
  }
}

async function unassignSeat(assignment: SeatAssignment) {
  if (!canAssign.value) return
  saving.value = true
  try {
    const { error: err } = await supabase
      .from('seat_assignments')
      .delete()
      .eq('id', assignment.id)
    if (err) throw err
    assignments.value = assignments.value.filter(a => a.id !== assignment.id)
    showToast('success', `ยกเลิกที่นั่ง ${assignment.seat_code} แล้ว`)
  } catch (e: any) {
    showToast('error', e.message)
  } finally {
    saving.value = false
  }
}

function showToast(type: 'success' | 'error', message: string) {
  toast.value = { type, message }
  setTimeout(() => { toast.value = null }, 3000)
}

// ── Helpers ───────────────────────────────────────────────
const ageIcon: Record<string, string> = {
  adult: '', child: '👶', infant: '🍼',
}

function fmtDate(s: string) {
  return new Date(s + 'T00:00:00').toLocaleDateString('th-TH', {
    weekday: 'short', year: 'numeric', month: 'short', day: 'numeric',
  })
}

const assignedCount = computed(() => assignments.value.length)
const totalTravelers = computed(() => travelers.value.length)
</script>

<template>
  <div class="p-4 md:p-6 max-w-6xl mx-auto space-y-5">

    <!-- Back -->
    <button class="btn btn-ghost btn-sm gap-1 -ml-2" @click="router.back()">
      <svg xmlns="http://www.w3.org/2000/svg" class="h-4 w-4" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2">
        <path stroke-linecap="round" stroke-linejoin="round" d="M15 19l-7-7 7-7" />
      </svg>
      ย้อนกลับ
    </button>

    <!-- Header -->
    <div v-if="pkgInfo">
      <h1 class="text-xl font-bold">จัดที่นั่งผู้โดยสาร</h1>
      <p class="text-sm text-base-content/60 mt-0.5">
        {{ pkgInfo.tour_name }} · {{ pkgInfo.name }} · {{ fmtDate(pkgInfo.departure_date) }}
      </p>
      <div class="flex gap-3 mt-2 text-sm text-base-content/60">
        <span>👥 {{ totalTravelers }} คน</span>
        <span>✅ จัดที่นั่งแล้ว {{ assignedCount }} คน</span>
        <span :class="unassignedTravelers.length > 0 ? 'text-warning' : 'text-success'">
          {{ unassignedTravelers.length > 0 ? `⚠️ ยังไม่จัด ${unassignedTravelers.length} คน` : '✓ ครบทุกคน' }}
        </span>
      </div>
    </div>

    <!-- Van management panel (always shown when canAssign, after first load) -->
    <div v-if="!loading && canAssign" class="card bg-base-100 border border-base-200">
      <div class="card-body p-4 gap-3">

        <div class="flex items-center justify-between gap-2">
          <h2 class="font-semibold text-sm">🚐 รถตู้ในทริปนี้</h2>
          <button
            v-if="availableVans.length"
            class="btn btn-primary btn-xs gap-1"
            :disabled="saving"
            @click="showAddVan = !showAddVan; addVanId = ''"
          >
            {{ showAddVan ? 'ยกเลิก' : '+ เพิ่มรถ' }}
          </button>
        </div>

        <!-- Current vans list -->
        <div v-if="tripVans.length" class="space-y-2">
          <div
            v-for="tv in tripVans"
            :key="tv.id"
            class="flex flex-wrap items-center gap-3 p-2 rounded-lg bg-base-200/60 text-sm"
          >
            <span class="text-base-content/40 text-xs font-mono w-5 text-center shrink-0">{{ tv.van_order }}</span>
            <div class="flex-1 min-w-0">
              <span class="font-medium">{{ tv.van.name }}</span>
              <span class="text-xs text-base-content/50 ml-2 font-mono">{{ tv.van.license_plate }}</span>
              <span class="text-xs text-base-content/40 ml-2">· {{ tv.van.total_seats }} ที่นั่ง</span>
            </div>
            <!-- Guide assignment -->
            <div class="flex items-center gap-1.5 shrink-0">
              <span class="text-xs text-base-content/40">ไกด์:</span>
              <select
                class="select select-bordered select-xs w-40"
                :disabled="saving || !canAssign"
                :value="tv.guide_id ?? ''"
                @change="assignGuide(tv, ($event.target as HTMLSelectElement).value)"
              >
                <option value="">— ยังไม่มี —</option>
                <option v-for="g in guides" :key="g.id" :value="g.id">
                  {{ g.first_name_th }} {{ g.last_name_th }}
                </option>
              </select>
            </div>
            <span class="badge badge-xs">
              {{ assignments.filter(a => a.trip_van_id === tv.id).length }}/{{ tv.van.total_seats }}
            </span>
            <button
              class="btn btn-ghost btn-xs text-error"
              :disabled="saving"
              @click="removeVanTarget = tv"
            >ลบ</button>
          </div>
        </div>

        <p v-else class="text-sm text-base-content/40">ยังไม่มีรถตู้ — เพิ่มรถเพื่อเริ่มจัดที่นั่ง</p>

        <!-- Add van form -->
        <div v-if="showAddVan" class="flex items-center gap-2 flex-wrap border-t border-base-200 pt-3">
          <select v-model="addVanId" class="select select-bordered select-sm flex-1 min-w-[200px]">
            <option value="" disabled>เลือกรถตู้...</option>
            <option v-for="v in availableVans" :key="v.id" :value="v.id">
              {{ v.name }} ({{ v.license_plate }}) · {{ v.total_seats }} ที่นั่ง
            </option>
          </select>
          <button
            class="btn btn-primary btn-sm"
            :disabled="!addVanId || saving"
            @click="addVan"
          >
            <span v-if="saving" class="loading loading-spinner loading-xs"></span>
            เพิ่ม
          </button>
        </div>

      </div>
    </div>

    <!-- Loading -->
    <div v-if="loading" class="flex justify-center py-12">
      <span class="loading loading-spinner loading-lg text-primary"></span>
    </div>

    <!-- Error -->
    <div v-else-if="error" class="alert alert-error text-sm">{{ error }}</div>

    <!-- No vans -->
    <div v-else-if="tripVans.length === 0" class="text-center py-16 text-base-content/40">
      <div class="text-4xl mb-2">🚐</div>
      <p class="text-sm">ยังไม่มีรถตู้ที่ assign ให้ทริปนี้</p>
      <p class="text-xs mt-1">กรุณา assign รถตู้ใน Admin → รถตู้ ก่อน</p>
    </div>

    <template v-else>
      <!-- Van tabs -->
      <div class="tabs tabs-boxed bg-base-200 w-fit">
        <button
          v-for="(tv, idx) in tripVans"
          :key="tv.id"
          class="tab gap-2"
          :class="{ 'tab-active': activeVanIdx === idx }"
          @click="activeVanIdx = idx; selectedTravelerId = null"
        >
          🚐 คันที่ {{ tv.van_order }} — {{ tv.van.name }}
          <span class="badge badge-xs">
            {{ assignments.filter(a => a.trip_van_id === tv.id).length }}/{{ tv.van.total_seats }}
          </span>
        </button>
      </div>

      <!-- Main: grid + unassigned list -->
      <div class="grid grid-cols-1 lg:grid-cols-[1fr_280px] gap-5">

        <!-- ══ Left: Seat Grid ════════════════════════════ -->
        <div class="card bg-base-100 border border-base-200">
          <div class="card-body p-4 gap-3">
            <div class="flex items-center justify-between gap-2 flex-wrap">
              <div>
                <h2 class="font-semibold">{{ activeVan?.van.name }}</h2>
                <p class="text-xs text-base-content/50 mt-0.5">
                  {{ activeVan?.van.license_plate }} · {{ activeVan?.van.total_seats }} ที่นั่ง
                </p>
              </div>
              <!-- Legend -->
              <div class="flex gap-3 text-xs text-base-content/60 flex-wrap">
                <span class="flex items-center gap-1">
                  <span class="inline-block w-4 h-4 rounded bg-base-200 border border-base-300"></span> ว่าง
                </span>
                <span class="flex items-center gap-1">
                  <span class="inline-block w-4 h-4 rounded bg-primary/20 border border-primary/50"></span> มีคน
                </span>
                <span class="flex items-center gap-1">
                  <span class="inline-block w-4 h-4 rounded bg-warning/20 border border-warning/40"></span> เลือก
                </span>
                <span class="flex items-center gap-1">
                  <span class="inline-block w-4 h-4 rounded bg-base-300 opacity-60"></span> ล็อค
                </span>
              </div>
            </div>

            <!-- Grid -->
            <div v-if="seatGrid.length" class="overflow-x-auto">
              <div class="inline-block min-w-[200px]">
                <!-- Column headers -->
                <div class="flex gap-1.5 mb-1 ml-8">
                  <div
                    v-for="col in (activeVan?.van.seat_layout?.columns ?? ['A','B','C'])"
                    :key="col"
                    class="w-14 text-center text-xs font-semibold text-base-content/40"
                  >{{ col }}</div>
                </div>

                <!-- Rows -->
                <div
                  v-for="(row, ri) in seatGrid"
                  :key="ri"
                  class="flex items-center gap-1.5 mb-1.5"
                >
                  <!-- Row number -->
                  <div class="w-6 text-right text-xs text-base-content/40 shrink-0">{{ ri + 1 }}</div>

                  <!-- Seats -->
                  <div
                    v-for="seat in row"
                    :key="seat.code"
                    class="w-14 h-10 rounded-lg border text-xs font-medium flex flex-col items-center justify-center cursor-pointer transition-all select-none relative"
                    :class="{
                      // Locked (driver/guide)
                      'bg-base-300 border-base-300 opacity-50 cursor-default': seat.isLocked,
                      // Occupied
                      'bg-primary/15 border-primary/40 hover:bg-primary/25':
                        !seat.isLocked && seatMap[seat.code],
                      // Empty + traveler selected = clickable
                      'bg-base-200 border-base-300 hover:bg-warning/20 hover:border-warning/50':
                        !seat.isLocked && !seatMap[seat.code] && selectedTravelerId && canAssign,
                      // Empty, no selection
                      'bg-base-200 border-base-300':
                        !seat.isLocked && !seatMap[seat.code] && !selectedTravelerId,
                    }"
                    :title="seat.isLocked ? 'ล็อค (คนขับ/ไกด์)' : seatMap[seat.code] ? 'คลิกเพื่อยกเลิก' : 'คลิกเพื่อจัด'"
                    @click="seat.isLocked ? null : seatMap[seat.code] ? unassignSeat(seatMap[seat.code]!) : assignSeat(seat.code)"
                  >
                    <span class="text-[10px] text-base-content/40 leading-none">{{ seat.code }}</span>
                    <template v-if="seatMap[seat.code]">
                      <span class="text-[10px] font-semibold text-primary leading-tight text-center px-0.5 truncate w-full text-center">
                        {{ travelerMap[seatMap[seat.code]?.traveler_id ?? '']?.first_name_th ?? '?' }}
                      </span>
                    </template>
                    <span v-else-if="seat.isLocked" class="text-base leading-none">🔒</span>
                  </div>
                </div>
              </div>
            </div>

            <!-- Assigned list for this van -->
            <div v-if="vanAssignments.length" class="mt-2 border-t border-base-200 pt-3">
              <div class="text-xs font-semibold text-base-content/50 mb-2 uppercase tracking-wide">
                ที่นั่งที่จัดแล้ว ({{ vanAssignments.length }})
              </div>
              <div class="space-y-1">
                <div
                  v-for="a in vanAssignments.sort((x, y) => x.seat_code.localeCompare(y.seat_code, undefined, { numeric: true }))"
                  :key="a.id"
                  class="flex items-center gap-2 text-sm"
                >
                  <span class="badge badge-ghost badge-sm font-mono w-10 shrink-0">{{ a.seat_code }}</span>
                  <span class="flex-1 truncate">
                    {{ travelerMap[a.traveler_id]?.title }}
                    {{ travelerMap[a.traveler_id]?.first_name_th }}
                    {{ travelerMap[a.traveler_id]?.last_name_th }}
                    <span class="text-base-content/40 text-xs ml-1">
                      {{ ageIcon[travelerMap[a.traveler_id]?.age_type ?? ''] }}
                      {{ masterData.foodIcon(travelerMap[a.traveler_id]?.special_food ?? '') }}
                    </span>
                  </span>
                  <span class="text-xs text-base-content/40 font-mono shrink-0">
                    {{ travelerMap[a.traveler_id] ? `#${(travelers.indexOf(travelerMap[a.traveler_id]!) + 1)}` : '' }}
                  </span>
                  <button
                    v-if="canAssign"
                    class="btn btn-ghost btn-xs text-error"
                    :disabled="saving"
                    @click="unassignSeat(a)"
                  >✕</button>
                </div>
              </div>
            </div>

          </div>
        </div>

        <!-- ══ Right: Unassigned travelers ══════════════ -->
        <div class="card bg-base-100 border border-base-200">
          <div class="card-body p-4 gap-3">
            <div class="font-semibold text-sm">
              ยังไม่จัดที่นั่ง ({{ unassignedTravelers.length }})
            </div>

            <p v-if="canAssign" class="text-xs text-base-content/50">
              เลือกผู้โดยสาร แล้วคลิกที่นั่งที่ต้องการ
            </p>

            <div v-if="unassignedTravelers.length === 0" class="text-center py-6 text-base-content/40 text-sm">
              ✓ ทุกคนมีที่นั่งแล้ว
            </div>

            <div v-else class="space-y-1.5 overflow-y-auto max-h-[420px]">
              <div
                v-for="t in unassignedTravelers"
                :key="t.id"
                class="flex items-center gap-2 p-2 rounded-lg text-sm transition-colors cursor-pointer border"
                :class="{
                  'border-primary bg-primary/10': selectedTravelerId === t.id,
                  'border-transparent hover:bg-base-200': selectedTravelerId !== t.id,
                }"
                @click="canAssign ? (selectedTravelerId = selectedTravelerId === t.id ? null : t.id) : null"
              >
                <!-- Index -->
                <div class="w-5 text-center text-xs text-base-content/30 shrink-0 font-mono">
                  {{ travelers.indexOf(t) + 1 }}
                </div>
                <!-- Info -->
                <div class="flex-1 min-w-0">
                  <div class="font-medium leading-snug truncate">
                    {{ t.title }} {{ t.first_name_th }} {{ t.last_name_th }}
                    {{ ageIcon[t.age_type] }}
                  </div>
                  <div class="text-xs text-base-content/40 font-mono">
                    {{ t.booking_code }}
                    <span v-if="t.special_food !== 'none'" class="ml-1">
                      {{ masterData.foodIcon(t.special_food) }}
                    </span>
                    <span v-if="t.special_needs" class="ml-1 text-warning">⚠️</span>
                  </div>
                </div>
                <!-- Check indicator -->
                <div
                  v-if="canAssign"
                  class="w-4 h-4 rounded-full border-2 shrink-0 transition-colors"
                  :class="selectedTravelerId === t.id
                    ? 'bg-primary border-primary'
                    : 'border-base-300'"
                ></div>
              </div>
            </div>

            <!-- Selected traveler badge -->
            <div
              v-if="selectedTraveler"
              class="bg-primary/10 rounded-lg px-3 py-2 text-xs text-primary font-medium"
            >
              เลือก: {{ selectedTraveler.first_name_th }} {{ selectedTraveler.last_name_th }}
              — คลิกที่นั่งเพื่อจัด
              <button class="ml-2 link link-error" @click="selectedTravelerId = null">ยกเลิก</button>
            </div>

          </div>
        </div>

      </div>
    </template>

    <!-- Remove van confirm -->
    <dialog class="modal" :class="{ 'modal-open': !!removeVanTarget }">
      <div class="modal-box max-w-sm space-y-3">
        <h3 class="font-bold">ลบรถออกจากทริป?</h3>
        <p class="text-sm text-base-content/70">
          ลบ <span class="font-semibold">{{ removeVanTarget?.van.name }}</span>
          ({{ removeVanTarget?.van.license_plate }})
        </p>
        <p
          v-if="removeVanTarget && assignments.some(a => a.trip_van_id === removeVanTarget!.id)"
          class="text-xs text-warning"
        >
          ⚠️ รถคันนี้มีการจัดที่นั่งแล้ว — การลบจะยกเลิกที่นั่งทั้งหมดของรถคันนี้ด้วย
        </p>
        <div class="modal-action mt-2">
          <button class="btn btn-ghost btn-sm" :disabled="saving" @click="removeVanTarget = null">ยกเลิก</button>
          <button class="btn btn-error btn-sm" :disabled="saving" @click="removeVan">
            <span v-if="saving" class="loading loading-spinner loading-xs"></span>
            ลบรถ
          </button>
        </div>
      </div>
      <div class="modal-backdrop" @click="removeVanTarget = null" />
    </dialog>

    <!-- Toast -->
    <div v-if="toast" class="toast toast-top toast-end z-50">
      <div class="alert shadow-lg" :class="toast.type === 'success' ? 'alert-success' : 'alert-error'">
        <span>{{ toast.message }}</span>
      </div>
    </div>

  </div>
</template>
