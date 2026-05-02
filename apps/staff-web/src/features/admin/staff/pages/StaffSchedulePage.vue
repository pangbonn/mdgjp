<script setup lang="ts">
// ============================================================
// StaffSchedulePage.vue — ตารางงาน Staff (Weekly Schedule)
// Route: /admin/staff/schedule  (name: 'admin-staff-schedule')
// ============================================================

import { ref, computed, onMounted, watch } from 'vue'
import { useStaffScheduleStore, SHIFT_CONFIG } from '@/stores/staffScheduleStore'
import { useAuthStore } from '@/stores/authStore'
import type { ShiftType, StaffWithShifts, WeekPackage } from '@/stores/staffScheduleStore'

const store    = useStaffScheduleStore()
const authStore = useAuthStore()

// ── Week navigation ──────────────────────────────────────────
const today      = new Date()
const weekOffset = ref(0)

const weekDays = computed(() => {
  const days: { date: Date; dateStr: string; dayName: string; dayNum: string; isToday: boolean; isWeekend: boolean }[] = []
  const base = new Date(today)
  const day  = base.getDay()
  const diff = day === 0 ? -6 : 1 - day
  base.setDate(base.getDate() + diff + weekOffset.value * 7)

  const thDays = ['อา', 'จ', 'อ', 'พ', 'พฤ', 'ศ', 'ส']
  for (let i = 0; i < 7; i++) {
    const d = new Date(base)
    d.setDate(base.getDate() + i)
    const dateStr  = d.toISOString().split('T')[0]!
    const todayStr = today.toISOString().split('T')[0]!
    days.push({
      date:      d,
      dateStr,
      dayName:   thDays[d.getDay()]!,
      dayNum:    d.getDate().toString(),
      isToday:   dateStr === todayStr,
      isWeekend: d.getDay() === 0 || d.getDay() === 6,
    })
  }
  return days
})

const weekLabel = computed(() => {
  const first  = weekDays.value[0]!.date
  const last   = weekDays.value[6]!.date
  const months = ['ม.ค.','ก.พ.','มี.ค.','เม.ย.','พ.ค.','มิ.ย.','ก.ค.','ส.ค.','ก.ย.','ต.ค.','พ.ย.','ธ.ค.']
  return `${first.getDate()} ${months[first.getMonth()]} – ${last.getDate()} ${months[last.getMonth()]} ${last.getFullYear() + 543}`
})

const dateRange = computed(() => ({
  from: weekDays.value[0]!.dateStr,
  to:   weekDays.value[6]!.dateStr,
}))

// ── Filter ───────────────────────────────────────────────────
const filterDept   = ref('')
const filterSearch = ref('')

const departments = computed(() => {
  const depts = [...new Set(store.staffList.map(s => s.department).filter(Boolean))]
  return depts as string[]
})

const filteredStaff = computed(() =>
  store.staffList.filter(s => {
    const matchDept   = !filterDept.value || s.department === filterDept.value
    const q           = filterSearch.value.toLowerCase()
    const matchSearch = !q || `${s.first_name_th} ${s.last_name_th}`.toLowerCase().includes(q)
    return matchDept && matchSearch
  })
)

// ── Day stats ─────────────────────────────────────────────────
function dayStats(dateStr: string) {
  const counts: Record<ShiftType, number> = { morning:0, afternoon:0, evening:0, fullday:0, off:0, leave:0 }
  for (const s of store.staffList) {
    const shift = s.shifts[dateStr]
    if (shift) counts[shift.shift_type]++
  }
  return counts
}

// ── Modal: กำหนดกะ + ทริป ────────────────────────────────────
const modalOpen      = ref(false)
const modalStaff     = ref<StaffWithShifts | null>(null)
const modalDate      = ref('')
const modalShiftType = ref<ShiftType>('morning')
const modalNotes     = ref('')
const saving         = ref(false)

// trip assignment loading state
const assignSaving = ref<Record<string, boolean>>({})  // key = packageId

function openModal(staff: StaffWithShifts, dateStr: string) {
  modalStaff.value     = staff
  modalDate.value      = dateStr
  const existing       = staff.shifts[dateStr]
  modalShiftType.value = existing?.shift_type ?? 'morning'
  modalNotes.value     = existing?.notes ?? ''
  modalOpen.value      = true
}

async function saveShift() {
  if (!modalStaff.value) return
  saving.value = true
  try {
    await store.upsertShift({
      staff_id:   modalStaff.value.id,
      shift_date: modalDate.value,
      shift_type: modalShiftType.value,
      notes:      modalNotes.value || null,
    })
    modalOpen.value = false
  } catch {
    // error in store.error
  } finally {
    saving.value = false
  }
}

async function clearShift() {
  if (!modalStaff.value) return
  saving.value = true
  try {
    await store.deleteShift(modalStaff.value.id, modalDate.value)
    modalOpen.value = false
  } finally {
    saving.value = false
  }
}

async function toggleAssignment(pkg: WeekPackage) {
  if (!modalStaff.value) return
  const staffId = modalStaff.value.id
  assignSaving.value[pkg.id] = true
  try {
    if (store.isAssigned(pkg.id, staffId)) {
      await store.unassignPackage(pkg.id, staffId)
    } else {
      await store.assignPackage(pkg.id, staffId, authStore.user?.id ?? '')
    }
  } finally {
    delete assignSaving.value[pkg.id]
  }
}

// ── Staff detail panel (ดูทริปทั้งสัปดาห์ของ staff) ──────────
const panelStaff = ref<StaffWithShifts | null>(null)

function openPanel(staff: StaffWithShifts) {
  panelStaff.value = panelStaff.value?.id === staff.id ? null : staff
}

const panelTrips = computed(() => {
  if (!panelStaff.value) return []
  return weekDays.value.flatMap(day => {
    const pkgs = store.staffPackagesOnDate(panelStaff.value!.id, day.dateStr)
    return pkgs.map(p => ({ ...p, dateStr: day.dateStr, dayName: day.dayName }))
  })
})

// ── Jump to date ─────────────────────────────────────────────
const datePickerRef = ref<HTMLInputElement | null>(null)

function handleJumpDate(e: Event) {
  const val = (e.target as HTMLInputElement).value
  if (!val) return
  const target = new Date(val + 'T00:00:00')
  const base   = new Date(today)
  const day    = base.getDay()
  const diff   = day === 0 ? -6 : 1 - day
  base.setDate(base.getDate() + diff)
  base.setHours(0, 0, 0, 0)
  const diffMs = target.getTime() - base.getTime()
  weekOffset.value = Math.round(diffMs / (7 * 24 * 60 * 60 * 1000))
  ;(e.target as HTMLInputElement).value = ''
}

// ── Load ─────────────────────────────────────────────────────
async function loadWeek() {
  await store.fetchSchedule(dateRange.value.from, dateRange.value.to)
}

watch(weekOffset, loadWeek)
onMounted(loadWeek)

// ── Helpers ──────────────────────────────────────────────────
function getInitials(staff: StaffWithShifts) {
  return `${staff.first_name_th[0] ?? ''}${staff.last_name_th[0] ?? ''}`
}

const thMonths = ['ม.ค.','ก.พ.','มี.ค.','เม.ย.','พ.ค.','มิ.ย.','ก.ค.','ส.ค.','ก.ย.','ต.ค.','พ.ย.','ธ.ค.']
function formatModalDate(str: string) {
  if (!str) return ''
  const d = new Date(str)
  const dayNames = ['อาทิตย์','จันทร์','อังคาร','พุธ','พฤหัสบดี','ศุกร์','เสาร์']
  return `${dayNames[d.getDay()]} ${d.getDate()} ${thMonths[d.getMonth()]} ${d.getFullYear() + 543}`
}

function tripLabel(pkg: WeekPackage) {
  // ตัดชื่อให้สั้น
  const name = pkg.tour_name || pkg.name
  return name.length > 14 ? name.slice(0, 13) + '…' : name
}

function cellClass(staff: StaffWithShifts, dateStr: string): string | string[] {
  const shift = staff.shifts[dateStr]
  if (!shift) return 'text-base-content/20 hover:text-base-content/40 hover:bg-base-200/50'
  const cfg = SHIFT_CONFIG[shift.shift_type]
  return [cfg.bgClass, cfg.textClass, 'border-transparent hover:opacity-80']
}

function cellShortLabel(staff: StaffWithShifts, dateStr: string): string {
  const shift = staff.shifts[dateStr]
  if (!shift) return ''
  return SHIFT_CONFIG[shift.shift_type].shortLabel
}
</script>

<template>
  <div class="p-4 md:p-6 max-w-full mx-auto space-y-4">

    <!-- ── Modal: กำหนดกะ + ทริป ──────────────────────────── -->
    <Teleport to="body">
      <Transition name="modal-fade">
        <div v-if="modalOpen" class="fixed inset-0 z-50 flex items-center justify-center p-4" @click.self="modalOpen = false">
          <div class="absolute inset-0 bg-black/50 backdrop-blur-sm" @click="modalOpen = false" />
          <div class="relative z-10 bg-base-100 rounded-2xl shadow-2xl w-full max-w-sm max-h-[90vh] flex flex-col">

            <!-- Header -->
            <div class="flex items-center justify-between p-5 border-b border-base-200 shrink-0">
              <div>
                <p class="font-semibold">{{ modalStaff?.first_name_th }} {{ modalStaff?.last_name_th }}</p>
                <p class="text-xs text-base-content/50 mt-0.5">{{ formatModalDate(modalDate) }}</p>
              </div>
              <button class="btn btn-ghost btn-circle btn-sm" @click="modalOpen = false">
                <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                  <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M6 18L18 6M6 6l12 12"/>
                </svg>
              </button>
            </div>

            <div class="overflow-y-auto flex-1">
              <!-- กะ -->
              <div class="p-5 space-y-4 border-b border-base-200">
                <p class="text-sm font-medium">กะการทำงาน</p>
                <div class="grid grid-cols-3 gap-2">
                  <button
                    v-for="(cfg, type) in SHIFT_CONFIG"
                    :key="type"
                    type="button"
                    class="rounded-xl border-2 py-3 px-2 text-center transition-all text-sm font-medium"
                    :class="modalShiftType === type
                      ? `${cfg.bgClass} ${cfg.textClass} border-current scale-105 shadow-sm`
                      : 'border-base-200 hover:border-base-300'"
                    @click="modalShiftType = type as ShiftType"
                  >
                    <div class="text-lg leading-none mb-1">
                      {{ type === 'morning' ? '🌅' : type === 'afternoon' ? '🌞' : type === 'evening' ? '🌙' : type === 'fullday' ? '📅' : type === 'off' ? '🏖️' : '🤒' }}
                    </div>
                    <div>{{ cfg.label }}</div>
                    <div v-if="cfg.defaultStart" class="text-xs opacity-70 mt-0.5">
                      {{ cfg.defaultStart }}–{{ cfg.defaultEnd }}
                    </div>
                  </button>
                </div>

                <div class="form-control">
                  <label class="label py-1"><span class="label-text text-sm">หมายเหตุ</span></label>
                  <input
                    v-model="modalNotes"
                    type="text"
                    class="input input-bordered input-sm"
                    placeholder="เช่น OT, ประชุม"
                    :disabled="saving"
                  />
                </div>
              </div>

              <!-- ── ทริปที่ดูแลวันนี้ ──────────────────────── -->
              <div class="p-5 space-y-3">
                <div class="flex items-center justify-between">
                  <p class="text-sm font-medium">ทริปที่ดูแล</p>
                  <span class="text-xs text-base-content/40">{{ formatModalDate(modalDate) }}</span>
                </div>

                <div v-if="store.packagesOnDate(modalDate).length === 0" class="py-4 text-center text-xs text-base-content/40">
                  ไม่มีทริปออกเดินทางวันนี้
                </div>

                <div v-else class="space-y-2">
                  <label
                    v-for="pkg in store.packagesOnDate(modalDate)"
                    :key="pkg.id"
                    class="flex items-center gap-3 p-3 rounded-xl border cursor-pointer transition-all"
                    :class="store.isAssigned(pkg.id, modalStaff?.id ?? '')
                      ? 'border-primary bg-primary/5'
                      : 'border-base-200 hover:border-base-300'"
                  >
                    <input
                      type="checkbox"
                      class="checkbox checkbox-primary checkbox-sm shrink-0"
                      :checked="store.isAssigned(pkg.id, modalStaff?.id ?? '')"
                      :disabled="!!assignSaving[pkg.id]"
                      @change="toggleAssignment(pkg)"
                    />
                    <div class="flex-1 min-w-0">
                      <p class="text-sm font-medium leading-tight truncate">{{ pkg.tour_name }}</p>
                      <p class="text-xs text-base-content/50 truncate">{{ pkg.name }}</p>
                    </div>
                    <span
                      v-if="assignSaving[pkg.id]"
                      class="loading loading-spinner loading-xs opacity-40"
                    />
                  </label>
                </div>
              </div>
            </div>

            <!-- Footer -->
            <div class="flex items-center gap-2 p-5 pt-0 shrink-0 border-t border-base-200">
              <button
                v-if="modalStaff?.shifts[modalDate]"
                class="btn btn-ghost btn-sm text-error gap-1"
                :disabled="saving"
                @click="clearShift"
              >
                <svg class="w-3.5 h-3.5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                  <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M19 7l-.867 12.142A2 2 0 0116.138 21H7.862a2 2 0 01-1.995-1.858L5 7m5 4v6m4-6v6m1-10V4a1 1 0 00-1-1h-4a1 1 0 00-1 1v3M4 7h16"/>
                </svg>
                ล้างกะ
              </button>
              <div class="flex-1" />
              <button class="btn btn-ghost btn-sm" :disabled="saving" @click="modalOpen = false">ยกเลิก</button>
              <button
                class="btn btn-primary btn-sm gap-1"
                :class="{ loading: saving }"
                :disabled="saving"
                @click="saveShift"
              >
                บันทึก
              </button>
            </div>

          </div>
        </div>
      </Transition>
    </Teleport>

    <!-- ── Header ─────────────────────────────────────────── -->
    <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
      <div>
        <h1 class="text-xl font-bold">ตารางงาน Staff</h1>
        <p class="text-sm text-base-content/50 mt-0.5">จัดกะและมอบหมายทริปรายสัปดาห์</p>
      </div>
      <div class="flex items-center gap-1 flex-wrap justify-end">

        <!-- ← ปุ่ม -4 สัปดาห์ -->
        <button class="btn btn-ghost btn-sm btn-circle" title="ย้อน 4 สัปดาห์" @click="weekOffset -= 4">
          <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M11 19l-7-7 7-7M18 19l-7-7 7-7"/>
          </svg>
        </button>

        <!-- ← ปุ่ม -1 สัปดาห์ -->
        <button class="btn btn-ghost btn-sm btn-circle" @click="weekOffset--">
          <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M15 19l-7-7 7-7"/>
          </svg>
        </button>

        <!-- label สัปดาห์ปัจจุบัน + กด reset -->
        <button
          class="btn btn-ghost btn-sm px-3 font-medium min-w-[190px] text-center"
          @click="weekOffset = 0"
        >
          {{ weekLabel }}
          <span v-if="weekOffset === 0" class="badge badge-primary badge-xs ml-1">สัปดาห์นี้</span>
        </button>

        <!-- → ปุ่ม +1 สัปดาห์ -->
        <button class="btn btn-ghost btn-sm btn-circle" @click="weekOffset++">
          <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M9 5l7 7-7 7"/>
          </svg>
        </button>

        <!-- → ปุ่ม +4 สัปดาห์ -->
        <button class="btn btn-ghost btn-sm btn-circle" title="ข้าม 4 สัปดาห์" @click="weekOffset += 4">
          <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M13 5l7 7-7 7M6 5l7 7-7 7"/>
          </svg>
        </button>

        <!-- ปุ่ม date picker — กดเลือกวันที่ไปเลย -->
        <label
          class="btn btn-ghost btn-sm btn-circle"
          title="เลือกวันที่"
        >
          <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
              d="M8 7V3m8 4V3m-9 8h10M5 21h14a2 2 0 002-2V7a2 2 0 00-2-2H5a2 2 0 00-2 2v12a2 2 0 002 2z"/>
          </svg>
          <input
            ref="datePickerRef"
            type="date"
            class="sr-only"
            @change="handleJumpDate"
          />
        </label>

        <!-- Quick jump dropdown -->
        <div class="dropdown dropdown-end">
          <label tabindex="0" class="btn btn-ghost btn-sm gap-1 text-xs" title="ไปที่...">
            ไปที่...
            <svg class="w-3 h-3" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M19 9l-7 7-7-7"/>
            </svg>
          </label>
          <ul tabindex="0" class="dropdown-content menu menu-sm shadow bg-base-100 rounded-box w-44 z-30 border border-base-200">
            <li><a @click="weekOffset = 0">สัปดาห์นี้</a></li>
            <li><a @click="weekOffset = 1">สัปดาห์หน้า</a></li>
            <li><a @click="weekOffset = 2">อีก 2 สัปดาห์</a></li>
            <li class="divider my-0" />
            <li><a @click="weekOffset += 4">+1 เดือน</a></li>
            <li><a @click="weekOffset += 8">+2 เดือน</a></li>
            <li><a @click="weekOffset += 13">+3 เดือน</a></li>
          </ul>
        </div>

      </div>
    </div>

    <!-- ── Filters ────────────────────────────────────────── -->
    <div class="flex flex-wrap gap-2 items-center">
      <label class="input input-bordered input-sm flex items-center gap-2 w-52">
        <svg class="w-4 h-4 text-base-content/40 shrink-0" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M21 21l-4.35-4.35M17 11A6 6 0 115 11a6 6 0 0112 0z"/>
        </svg>
        <input v-model="filterSearch" type="text" placeholder="ค้นหาชื่อ..." class="grow" />
      </label>
      <select v-model="filterDept" class="select select-bordered select-sm">
        <option value="">ทุกแผนก</option>
        <option v-for="d in departments" :key="d" :value="d">{{ d }}</option>
      </select>
      <div class="ml-auto flex flex-wrap gap-2">
        <span
          v-for="(cfg, type) in SHIFT_CONFIG"
          :key="type"
          class="inline-flex items-center gap-1 text-xs px-2 py-0.5 rounded-full"
          :class="[cfg.bgClass, cfg.textClass]"
        >{{ cfg.label }}</span>
      </div>
    </div>

    <!-- ── Error ──────────────────────────────────────────── -->
    <div v-if="store.error" class="alert alert-error text-sm">{{ store.error }}</div>

    <!-- ── Main layout: Grid + Panel ─────────────────────── -->
    <div class="flex gap-4 items-start">

      <!-- Schedule Table -->
      <div class="rounded-2xl border border-base-200 overflow-hidden shadow-sm flex-1 min-w-0">
        <div class="overflow-x-auto">
          <table class="w-full text-sm border-collapse">
            <thead>
              <tr class="bg-base-300">
                <th class="px-4 py-3 text-left font-semibold w-48 sticky left-0 bg-base-300 z-10 border-r border-base-200">
                  Staff <span class="font-normal text-base-content/50">({{ filteredStaff.length }})</span>
                </th>
                <th
                  v-for="day in weekDays"
                  :key="day.dateStr"
                  class="px-2 py-2 text-center font-semibold min-w-[130px]"
                  :class="[
                    day.isToday   ? 'bg-primary/15 text-primary' : '',
                    day.isWeekend ? 'bg-base-200/60' : '',
                  ]"
                >
                  <div class="text-xs font-medium">{{ day.dayName }}</div>
                  <div
                    class="w-8 h-8 rounded-full flex items-center justify-center mx-auto mt-1 font-bold text-sm"
                    :class="day.isToday ? 'bg-primary text-primary-content' : ''"
                  >
                    {{ day.dayNum }}
                  </div>
                  <!-- Trip count badge -->
                  <div class="flex justify-center gap-1 mt-1 flex-wrap">
                    <span
                      v-if="store.packagesOnDate(day.dateStr).length > 0"
                      class="text-xs px-1.5 py-0.5 rounded-full bg-primary/15 text-primary font-medium"
                    >
                      {{ store.packagesOnDate(day.dateStr).length }} ทริป
                    </span>
                    <template v-for="(cfg, type) in SHIFT_CONFIG" :key="type">
                      <span
                        v-if="dayStats(day.dateStr)[type as ShiftType] > 0 && type !== 'off'"
                        class="text-xs px-1 rounded"
                        :class="[cfg.bgClass, cfg.textClass]"
                      >{{ dayStats(day.dateStr)[type as ShiftType] }}</span>
                    </template>
                  </div>
                </th>
              </tr>
            </thead>

            <tbody class="bg-base-100 divide-y divide-base-200">
              <template v-if="store.loading">
                <tr v-for="i in 5" :key="i">
                  <td class="px-4 py-3 sticky left-0 bg-base-100 border-r border-base-200">
                    <div class="flex items-center gap-2">
                      <div class="skeleton w-8 h-8 rounded-full shrink-0" />
                      <div class="space-y-1">
                        <div class="skeleton h-3 w-24" />
                        <div class="skeleton h-2.5 w-16" />
                      </div>
                    </div>
                  </td>
                  <td v-for="d in 7" :key="d" class="px-2 py-3">
                    <div class="skeleton h-12 w-full rounded-lg" />
                  </td>
                </tr>
              </template>

              <tr v-else-if="filteredStaff.length === 0">
                <td :colspan="8" class="py-16 text-center text-base-content/40">ไม่พบ Staff</td>
              </tr>

              <tr
                v-for="staff in filteredStaff"
                :key="staff.id"
                class="hover:bg-base-50 transition-colors group"
                :class="{ 'bg-primary/3': panelStaff?.id === staff.id }"
              >
                <!-- Staff info — click to open panel -->
                <td
                  class="px-4 py-2 sticky left-0 bg-base-100 group-hover:bg-base-50 border-r border-base-200 transition-colors z-[1] cursor-pointer"
                  :class="{ 'bg-primary/5 group-hover:bg-primary/8': panelStaff?.id === staff.id }"
                  @click="openPanel(staff)"
                >
                  <div class="flex items-center gap-2.5 min-w-0">
                    <div class="w-8 h-8 rounded-full overflow-hidden shrink-0 border border-base-200 bg-base-200 flex items-center justify-center text-xs font-bold text-base-content/60">
                      <img v-if="staff.avatar_url" :src="staff.avatar_url" class="w-full h-full object-cover" />
                      <span v-else>{{ getInitials(staff) }}</span>
                    </div>
                    <div class="min-w-0">
                      <p class="font-medium truncate text-sm leading-tight">{{ staff.first_name_th }} {{ staff.last_name_th }}</p>
                      <p class="text-xs text-base-content/40 truncate">{{ staff.department ?? '—' }}</p>
                    </div>
                    <svg
                      class="w-3.5 h-3.5 text-base-content/30 shrink-0 transition-transform"
                      :class="{ 'rotate-90 text-primary': panelStaff?.id === staff.id }"
                      fill="none" stroke="currentColor" viewBox="0 0 24 24"
                    >
                      <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M9 5l7 7-7 7"/>
                    </svg>
                  </div>
                </td>

                <!-- Shift + trip cells -->
                <td
                  v-for="day in weekDays"
                  :key="day.dateStr"
                  class="px-1 py-1 text-center align-middle"
                  :class="day.isWeekend ? 'bg-base-50' : ''"
                >
                  <button
                    class="w-full min-h-[64px] rounded-xl border-2 border-dashed border-transparent hover:border-base-300 transition-all text-xs font-medium flex flex-col items-start justify-start gap-0.5 px-1.5 py-1.5 text-left"
                    :class="cellClass(staff, day.dateStr)"
                    @click="openModal(staff, day.dateStr)"
                  >
                    <!-- Shift label -->
                    <div class="w-full flex items-center justify-center">
                      <template v-if="staff.shifts[day.dateStr]">
                        <span class="font-semibold">{{ cellShortLabel(staff, day.dateStr) }}</span>
                      </template>
                      <template v-else>
                        <svg class="w-4 h-4 opacity-30" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 4v16m8-8H4"/>
                        </svg>
                      </template>
                    </div>

                    <!-- Trip chips -->
                    <div
                      v-if="store.staffPackagesOnDate(staff.id, day.dateStr).length > 0"
                      class="w-full flex flex-col gap-0.5 mt-0.5"
                    >
                      <span
                        v-for="pkg in store.staffPackagesOnDate(staff.id, day.dateStr)"
                        :key="pkg.id"
                        class="w-full text-[9px] px-1.5 py-0.5 rounded bg-white/60 text-base-content/70 font-medium truncate leading-tight border border-white/40"
                      >
                        {{ tripLabel(pkg) }}
                      </span>
                    </div>
                  </button>
                </td>
              </tr>
            </tbody>
          </table>
        </div>
      </div>

      <!-- ── Staff Trip Panel ──────────────────────────────── -->
      <Transition name="slide-in">
        <div
          v-if="panelStaff"
          class="w-72 shrink-0 rounded-2xl border border-base-200 shadow-sm bg-base-100 overflow-hidden"
        >
          <!-- Panel header -->
          <div class="bg-base-300 px-4 py-3 flex items-center justify-between">
            <div class="flex items-center gap-2.5">
              <div class="w-8 h-8 rounded-full overflow-hidden border border-base-200 bg-base-200 flex items-center justify-center text-xs font-bold text-base-content/60">
                <img v-if="panelStaff.avatar_url" :src="panelStaff.avatar_url" class="w-full h-full object-cover" />
                <span v-else>{{ getInitials(panelStaff) }}</span>
              </div>
              <div>
                <p class="font-semibold text-sm leading-tight">{{ panelStaff.first_name_th }} {{ panelStaff.last_name_th }}</p>
                <p class="text-xs text-base-content/50">{{ panelStaff.department ?? '—' }}</p>
              </div>
            </div>
            <button class="btn btn-ghost btn-xs btn-circle" @click="panelStaff = null">
              <svg class="w-3.5 h-3.5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M6 18L18 6M6 6l12 12"/>
              </svg>
            </button>
          </div>

          <div class="p-4">
            <p class="text-xs font-semibold text-base-content/50 uppercase tracking-wide mb-3">ทริปที่ดูแลสัปดาห์นี้</p>

            <div v-if="panelTrips.length === 0" class="py-8 text-center text-base-content/40">
              <svg class="w-8 h-8 mx-auto mb-2 opacity-30" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                <path stroke-linecap="round" stroke-linejoin="round" stroke-width="1.5"
                  d="M9 20l-5.447-2.724A1 1 0 013 16.382V5.618a1 1 0 011.447-.894L9 7m0 13l6-3m-6 3V7m6 10l4.553 2.276A1 1 0 0021 18.382V7.618a1 1 0 00-.553-.894L15 4m0 13V4m0 0L9 7"/>
              </svg>
              <p class="text-xs">ยังไม่มีทริปที่ได้รับมอบหมาย</p>
            </div>

            <div v-else class="space-y-2">
              <div
                v-for="trip in panelTrips"
                :key="`${trip.id}-${trip.dateStr}`"
                class="p-3 rounded-xl border border-base-200 bg-base-50"
              >
                <div class="flex items-start gap-2">
                  <span class="shrink-0 text-xs font-semibold bg-primary/10 text-primary px-1.5 py-0.5 rounded mt-0.5">
                    {{ trip.dayName }}
                  </span>
                  <div class="min-w-0">
                    <p class="text-sm font-medium leading-tight truncate">{{ trip.tour_name }}</p>
                    <p class="text-xs text-base-content/50 mt-0.5">{{ trip.name }}</p>
                  </div>
                </div>
              </div>
            </div>

            <!-- รวม count -->
            <div v-if="panelTrips.length > 0" class="mt-4 pt-3 border-t border-base-200 text-xs text-base-content/40 text-center">
              รับผิดชอบ {{ panelTrips.length }} ทริป ในสัปดาห์นี้
            </div>
          </div>
        </div>
      </Transition>

    </div>

    <p class="text-xs text-base-content/40 text-center">
      คลิกช่องกริดเพื่อกำหนดกะและมอบหมายทริป · คลิกชื่อ Staff เพื่อดูรายการทริปทั้งสัปดาห์
    </p>

  </div>
</template>

<style scoped>
.modal-fade-enter-active,
.modal-fade-leave-active { transition: opacity 0.2s ease }
.modal-fade-enter-from,
.modal-fade-leave-to     { opacity: 0 }

.slide-in-enter-active,
.slide-in-leave-active { transition: all 0.2s ease }
.slide-in-enter-from,
.slide-in-leave-to     { opacity: 0; transform: translateX(20px) }
</style>
