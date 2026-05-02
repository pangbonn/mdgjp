<script setup lang="ts">
// ============================================================
// SchedulePage.vue — ตารางทัวร์ / Operations Schedule
// Ops Module | Staff Web — Tour Booking System
//
// Route: /ops/schedule  (name: 'ops-schedule')
// Permission: ไม่บังคับ — ทุก staff ที่ login แล้วดูได้
// ============================================================

import { ref, computed, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { supabase } from '@/lib/supabase'

const router = useRouter()

// ── Period filter ─────────────────────────────────────────
const today = new Date()

function firstDay(y: number, m: number) {
  return new Date(y, m, 1).toISOString().slice(0, 10)
}
function lastDay(y: number, m: number) {
  return new Date(y, m + 1, 0).toISOString().slice(0, 10)
}

const filterFrom = ref(firstDay(today.getFullYear(), today.getMonth()))
const filterTo   = ref(lastDay(today.getFullYear(), today.getMonth()))

// quick-jump helpers
function jumpMonth(delta: number) {
  const d = new Date(filterFrom.value + 'T00:00:00')
  d.setMonth(d.getMonth() + delta)
  filterFrom.value = firstDay(d.getFullYear(), d.getMonth())
  filterTo.value   = lastDay(d.getFullYear(), d.getMonth())
  fetchSchedule()
}

// ── Data types ────────────────────────────────────────────
interface ScheduleRow {
  package_id:     string
  package_name:   string
  tour_name:      string
  departure_date: string
  return_date:    string
  pkg_status:     string
  max_seats:      number
  seats_booked:   number
  trip_status:    string | null
  guide_name:     string | null
  van_name:       string | null
}

const rows    = ref<ScheduleRow[]>([])
const loading = ref(false)
const error   = ref<string | null>(null)

// ── Fetch ─────────────────────────────────────────────────
async function fetchSchedule() {
  loading.value = true
  error.value   = null
  try {
    const { data, error: err } = await supabase
      .from('packages')
      .select(`
        id, name, status, departure_date, return_date, total_seats, available_seats,
        tour:tours(title_th),
        trip_status:trip_statuses(status),
        trip_vans(
          guide:profiles!trip_vans_guide_id_fkey(first_name_th, last_name_th),
          van:vans(name)
        )
      `)
      .gte('departure_date', filterFrom.value)
      .lte('departure_date', filterTo.value)
      .neq('status', 'cancelled')
      .order('departure_date')

    if (err) throw err

    rows.value = (data ?? []).map((p: any) => {
      const firstVan = Array.isArray(p.trip_vans) ? p.trip_vans[0] : null
      const guide    = firstVan?.guide
      return {
        package_id:     p.id,
        package_name:   p.name,
        tour_name:      p.tour?.title_th ?? '—',
        departure_date: p.departure_date,
        return_date:    p.return_date,
        pkg_status:     p.status,
        max_seats:      p.total_seats ?? 0,
        seats_booked:   (p.total_seats ?? 0) - (p.available_seats ?? 0),
        trip_status:    p.trip_status?.status ?? null,
        guide_name:     guide
          ? `${guide.first_name_th ?? ''} ${guide.last_name_th ?? ''}`.trim()
          : null,
        van_name:       firstVan?.van?.name ?? null,
      }
    })
  } catch (e: any) {
    error.value = e.message
  } finally {
    loading.value = false
  }
}

onMounted(fetchSchedule)

// ── Summary stats ─────────────────────────────────────────
const todayStr = today.toISOString().slice(0, 10)

const departingToday = computed(() =>
  rows.value.filter(r => r.departure_date === todayStr).length
)

const onTrip = computed(() =>
  rows.value.filter(r => r.trip_status === 'departed').length
)

const totalPassengers = computed(() =>
  rows.value.reduce((s, r) => s + r.seats_booked, 0)
)

// ── Display helpers ───────────────────────────────────────
const pkgStatusLabel: Record<string, string> = {
  tentative: 'Tentative',
  open:      'เปิดรับจอง',
  full:      'เต็มแล้ว',
  closed:    'ปิดรับจอง',
  cancelled: 'ยกเลิก',
}
const pkgStatusClass: Record<string, string> = {
  tentative: 'badge-ghost',
  open:      'badge-success',
  full:      'badge-error',
  closed:    'badge-info',
  cancelled: 'badge-error',
}
const tripStatusLabel: Record<string, string> = {
  scheduled: 'รอออกเดินทาง',
  departed:  'กำลังเดินทาง',
  completed: 'เสร็จสิ้น',
  cancelled: 'ยกเลิก',
}
const tripStatusClass: Record<string, string> = {
  scheduled: 'badge-info',
  departed:  'badge-warning',
  completed: 'badge-success',
  cancelled: 'badge-error',
}

function fmtDate(s: string) {
  return new Date(s + 'T00:00:00').toLocaleDateString('th-TH', {
    weekday: 'short', month: 'short', day: 'numeric',
  })
}

function seatPct(row: ScheduleRow) {
  if (!row.max_seats) return 0
  return Math.round((row.seats_booked / row.max_seats) * 100)
}
function seatBarClass(row: ScheduleRow) {
  const pct = seatPct(row)
  if (pct >= 100) return 'progress-error'
  if (pct >= 70)  return 'progress-warning'
  return 'progress-success'
}

function isToday(date: string) {
  return date === todayStr
}
</script>

<template>
  <div class="p-4 md:p-6 max-w-6xl mx-auto space-y-5">

    <!-- Header + date filter -->
    <div class="flex flex-wrap items-end justify-between gap-4">
      <div>
        <h1 class="text-xl font-bold">ตารางทัวร์</h1>
        <p class="text-sm text-base-content/50 mt-0.5">Operations Schedule</p>
      </div>

      <!-- Month nav -->
      <div class="flex items-center gap-2 flex-wrap">
        <button class="btn btn-ghost btn-sm" @click="jumpMonth(-1)">‹</button>
        <div class="flex items-center gap-1.5">
          <input v-model="filterFrom" type="date" class="input input-bordered input-sm w-36" />
          <span class="text-base-content/40 text-sm">–</span>
          <input v-model="filterTo"   type="date" class="input input-bordered input-sm w-36" />
        </div>
        <button class="btn btn-ghost btn-sm" @click="jumpMonth(1)">›</button>
        <button class="btn btn-primary btn-sm" @click="fetchSchedule">ดู</button>
      </div>
    </div>

    <!-- Summary cards -->
    <div class="grid grid-cols-3 gap-3">
      <div class="stat bg-base-100 border border-base-200 rounded-xl p-4">
        <div class="stat-title text-xs">ออกเดินทางวันนี้</div>
        <div class="stat-value text-2xl text-warning">{{ departingToday }}</div>
        <div class="stat-desc text-xs">ทริป</div>
      </div>
      <div class="stat bg-base-100 border border-success/30 rounded-xl p-4">
        <div class="stat-title text-xs">กำลังเดินทาง</div>
        <div class="stat-value text-2xl text-success">{{ onTrip }}</div>
        <div class="stat-desc text-xs">ทริปที่ออกแล้ว</div>
      </div>
      <div class="stat bg-base-100 border border-base-200 rounded-xl p-4">
        <div class="stat-title text-xs">ผู้เดินทางในช่วงนี้</div>
        <div class="stat-value text-2xl">{{ totalPassengers }}</div>
        <div class="stat-desc text-xs">คนจาก {{ rows.length }} ทริป</div>
      </div>
    </div>

    <!-- Loading -->
    <div v-if="loading" class="flex justify-center py-12">
      <span class="loading loading-spinner loading-lg text-primary"></span>
    </div>

    <!-- Error -->
    <div v-else-if="error" class="alert alert-error text-sm">{{ error }}</div>

    <!-- Empty -->
    <div v-else-if="rows.length === 0" class="text-center py-16 text-base-content/40">
      <div class="text-4xl mb-2">📅</div>
      <p class="text-sm">ไม่มีทริปในช่วงเวลาที่เลือก</p>
    </div>

    <!-- Schedule table -->
    <div v-else class="card bg-base-100 border border-base-200 overflow-x-auto">
      <table class="table table-sm">
        <thead>
          <tr class="text-base-content/60">
            <th>วันออกเดินทาง</th>
            <th>ทัวร์ / แพ็กเกจ</th>
            <th>ที่นั่ง</th>
            <th>ไกด์</th>
            <th>รถ</th>
            <th>สถานะ</th>
            <th>ทริป</th>
            <th></th>
          </tr>
        </thead>
        <tbody>
          <tr
            v-for="row in rows"
            :key="row.package_id"
            class="hover cursor-pointer"
            :class="{ 'bg-warning/5': isToday(row.departure_date) }"
            @click="router.push({ name: 'guide-trip-detail', params: { packageId: row.package_id } })"
          >
            <!-- Date -->
            <td class="whitespace-nowrap">
              <div class="font-medium text-sm" :class="{ 'text-warning': isToday(row.departure_date) }">
                {{ fmtDate(row.departure_date) }}
                <span v-if="isToday(row.departure_date)" class="badge badge-xs badge-warning ml-1">วันนี้</span>
              </div>
              <div v-if="row.departure_date !== row.return_date" class="text-xs text-base-content/40">
                → {{ fmtDate(row.return_date) }}
              </div>
            </td>

            <!-- Tour / Package -->
            <td class="min-w-[160px]">
              <div class="font-semibold text-sm leading-snug">{{ row.tour_name }}</div>
              <div class="text-xs text-base-content/50">{{ row.package_name }}</div>
            </td>

            <!-- Seats -->
            <td class="min-w-[110px]">
              <div class="flex justify-between text-xs text-base-content/60 mb-0.5">
                <span>{{ row.seats_booked }}/{{ row.max_seats }}</span>
                <span>{{ seatPct(row) }}%</span>
              </div>
              <progress
                class="progress w-full h-1.5"
                :class="seatBarClass(row)"
                :value="row.seats_booked"
                :max="row.max_seats || 1"
              ></progress>
            </td>

            <!-- Guide -->
            <td class="text-sm text-base-content/70 whitespace-nowrap">
              {{ row.guide_name ?? '—' }}
            </td>

            <!-- Van -->
            <td class="text-sm text-base-content/70 whitespace-nowrap">
              {{ row.van_name ?? '—' }}
            </td>

            <!-- Package status -->
            <td>
              <span class="badge badge-sm" :class="pkgStatusClass[row.pkg_status] ?? 'badge-ghost'">
                {{ pkgStatusLabel[row.pkg_status] ?? row.pkg_status }}
              </span>
            </td>

            <!-- Trip status -->
            <td>
              <span
                v-if="row.trip_status"
                class="badge badge-sm"
                :class="tripStatusClass[row.trip_status] ?? 'badge-ghost'"
              >{{ tripStatusLabel[row.trip_status] ?? row.trip_status }}</span>
              <span v-else class="text-base-content/25 text-xs">—</span>
            </td>

            <!-- Actions -->
            <td @click.stop class="whitespace-nowrap">
              <button
                class="btn btn-ghost btn-xs gap-1"
                @click="router.push({ name: 'ops-seats', params: { packageId: row.package_id } })"
              >🪑 ที่นั่ง</button>
              <button
                class="btn btn-ghost btn-xs gap-1"
                @click="router.push({ name: 'ops-manifest', params: { packageId: row.package_id } })"
              >📋 Manifest</button>
            </td>
          </tr>
        </tbody>
      </table>
    </div>

  </div>
</template>
