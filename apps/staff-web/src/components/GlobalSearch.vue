<script setup lang="ts">
// ============================================================
// GlobalSearch.vue — Global Search Modal (Ctrl+K / Cmd+K)
// Staff Web — Tour Booking System
//
// ค้นหาข้ามทุก module: จอง / แพ็กเกจ / ลูกค้า
// ============================================================

import { ref, computed, watch, onMounted, onUnmounted, nextTick } from 'vue'
import { useRouter } from 'vue-router'
import { supabase } from '@/lib/supabase'

const emit   = defineEmits<{ close: [] }>()
const router = useRouter()

// ── State ─────────────────────────────────────────────────
const query   = ref('')
const loading = ref(false)
const inputEl = ref<HTMLInputElement | null>(null)

interface BookingResult {
  type:         'booking'
  id:           string
  booking_code: string
  status:       string
  customer:     string
}
interface PackageResult {
  type:           'package'
  id:             string
  name:           string
  tour_name:      string
  departure_date: string
}
interface CustomerResult {
  type:  'customer'
  id:    string
  name:  string
  phone: string | null
  email: string
}

type Result = BookingResult | PackageResult | CustomerResult

const bookings  = ref<BookingResult[]>([])
const packages  = ref<PackageResult[]>([])
const customers = ref<CustomerResult[]>([])

const allResults = computed<Result[]>(() => [
  ...bookings.value,
  ...packages.value,
  ...customers.value,
])

const hasResults = computed(() => allResults.value.length > 0)

// ── Keyboard navigation ───────────────────────────────────
const activeIdx = ref(-1)

function clampIdx(n: number) {
  return Math.max(-1, Math.min(n, allResults.value.length - 1))
}

// ── Debounced search ──────────────────────────────────────
let debounceTimer: ReturnType<typeof setTimeout> | null = null

watch(query, (val) => {
  activeIdx.value = -1
  if (debounceTimer) clearTimeout(debounceTimer)
  if (!val.trim()) {
    bookings.value  = []
    packages.value  = []
    customers.value = []
    loading.value   = false
    return
  }
  loading.value = true
  debounceTimer = setTimeout(() => search(val.trim()), 280)
})

async function search(q: string) {
  const [bRes, pRes, cRes] = await Promise.allSettled([
    searchBookings(q),
    searchPackages(q),
    searchCustomers(q),
  ])
  if (bRes.status === 'fulfilled') bookings.value  = bRes.value
  if (pRes.status === 'fulfilled') packages.value  = pRes.value
  if (cRes.status === 'fulfilled') customers.value = cRes.value
  loading.value = false
}

async function searchBookings(q: string): Promise<BookingResult[]> {
  const { data } = await supabase
    .from('bookings')
    .select(`
      id, booking_code, status,
      customer:profiles!bookings_user_id_fkey(first_name_th, last_name_th)
    `)
    .ilike('booking_code', `%${q}%`)
    .limit(5)
  return (data ?? []).map((b: any) => ({
    type:         'booking',
    id:           b.id,
    booking_code: b.booking_code,
    status:       b.status,
    customer:     b.customer
      ? `${b.customer.first_name_th ?? ''} ${b.customer.last_name_th ?? ''}`.trim()
      : '—',
  }))
}

async function searchPackages(q: string): Promise<PackageResult[]> {
  const { data } = await supabase
    .from('packages')
    .select('id, name, departure_date, tour:tours(title_th)')
    .ilike('name', `%${q}%`)
    .neq('status', 'cancelled')
    .order('departure_date', { ascending: false })
    .limit(5)
  return (data ?? []).map((p: any) => ({
    type:           'package',
    id:             p.id,
    name:           p.name,
    tour_name:      p.tour?.title_th ?? '—',
    departure_date: p.departure_date,
  }))
}

async function searchCustomers(q: string): Promise<CustomerResult[]> {
  const { data } = await supabase
    .from('profiles')
    .select('id, first_name_th, last_name_th, phone, email')
    .eq('is_staff', false)
    .or(
      `first_name_th.ilike.%${q}%,last_name_th.ilike.%${q}%,phone.ilike.%${q}%,email.ilike.%${q}%`
    )
    .limit(5)
  return (data ?? []).map((c: any) => ({
    type:  'customer',
    id:    c.id,
    name:  `${c.first_name_th ?? ''} ${c.last_name_th ?? ''}`.trim() || c.email,
    phone: c.phone,
    email: c.email,
  }))
}

// ── Navigate to result ────────────────────────────────────
function goTo(result: Result) {
  close()
  if (result.type === 'booking') {
    router.push({ name: 'booking-detail', params: { id: result.id } })
  } else if (result.type === 'package') {
    router.push({ name: 'ops-seats', params: { packageId: result.id } })
  } else {
    router.push({ name: 'admin-customer-detail', params: { id: result.id } })
  }
}

function goActive() {
  if (activeIdx.value >= 0 && allResults.value[activeIdx.value]) {
    goTo(allResults.value[activeIdx.value]!)
  }
}

// ── Keyboard shortcuts ────────────────────────────────────
function onKeydown(e: KeyboardEvent) {
  if (e.key === 'Escape') { close(); return }
  if (e.key === 'ArrowDown') { e.preventDefault(); activeIdx.value = clampIdx(activeIdx.value + 1); scrollActive() }
  if (e.key === 'ArrowUp')   { e.preventDefault(); activeIdx.value = clampIdx(activeIdx.value - 1); scrollActive() }
  if (e.key === 'Enter')     { e.preventDefault(); goActive() }
}

function scrollActive() {
  nextTick(() => {
    document.querySelector('[data-active-result]')?.scrollIntoView({ block: 'nearest' })
  })
}

function close() {
  emit('close')
}

onMounted(() => {
  nextTick(() => inputEl.value?.focus())
})

// ── Helpers ───────────────────────────────────────────────
const statusLabel: Record<string, string> = {
  pending:        'รอชำระ',
  confirmed:      'ยืนยัน',
  fully_paid:     'ชำระครบ',
  partially_paid: 'ชำระบางส่วน',
  cancelled:      'ยกเลิก',
}
const statusClass: Record<string, string> = {
  pending:        'badge-warning',
  confirmed:      'badge-info',
  fully_paid:     'badge-success',
  partially_paid: 'badge-info',
  cancelled:      'badge-error',
}

function fmtDate(s: string) {
  return new Date(s + 'T00:00:00').toLocaleDateString('th-TH', { month: 'short', day: 'numeric', year: '2-digit' })
}

// Index within allResults for a given section item
function resultIdx(r: Result) {
  return allResults.value.indexOf(r)
}
</script>

<template>
  <!-- Backdrop -->
  <div
    class="fixed inset-0 bg-black/50 backdrop-blur-sm z-50 flex items-start justify-center pt-[10vh] px-4"
    @click.self="close"
    @keydown="onKeydown"
  >
    <div class="w-full max-w-xl bg-base-100 rounded-2xl shadow-2xl overflow-hidden flex flex-col max-h-[70vh]">

      <!-- Search input -->
      <div class="flex items-center gap-3 px-4 py-3 border-b border-base-200">
        <svg v-if="!loading" xmlns="http://www.w3.org/2000/svg" class="h-5 w-5 text-base-content/40 shrink-0" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2">
          <path stroke-linecap="round" stroke-linejoin="round" d="M21 21l-6-6m2-5a7 7 0 11-14 0 7 7 0 0114 0z" />
        </svg>
        <span v-else class="loading loading-spinner loading-xs text-primary shrink-0"></span>

        <input
          ref="inputEl"
          v-model="query"
          type="text"
          class="flex-1 bg-transparent outline-none text-base placeholder:text-base-content/30"
          placeholder="ค้นหาเลขจอง, แพ็กเกจ, ลูกค้า..."
          @keydown="onKeydown"
        />

        <kbd class="kbd kbd-sm text-base-content/30">Esc</kbd>
      </div>

      <!-- Results -->
      <div class="overflow-y-auto flex-1">

        <!-- Empty state -->
        <div v-if="!query.trim()" class="px-5 py-8 text-center text-base-content/30 text-sm">
          <div class="text-3xl mb-2">🔍</div>
          พิมพ์เพื่อค้นหา
        </div>

        <div v-else-if="!loading && !hasResults" class="px-5 py-8 text-center text-base-content/30 text-sm">
          ไม่พบผลลัพธ์สำหรับ "<span class="text-base-content/60">{{ query }}</span>"
        </div>

        <template v-else-if="hasResults">

          <!-- Bookings -->
          <div v-if="bookings.length">
            <div class="px-4 pt-3 pb-1 text-[10px] font-semibold text-base-content/40 uppercase tracking-widest">
              📋 การจอง
            </div>
            <button
              v-for="r in bookings"
              :key="r.id"
              class="w-full flex items-center gap-3 px-4 py-2.5 text-left transition-colors"
              :class="resultIdx(r) === activeIdx ? 'bg-primary/10' : 'hover:bg-base-200'"
              :data-active-result="resultIdx(r) === activeIdx ? true : undefined"
              @click="goTo(r)"
              @mouseenter="activeIdx = resultIdx(r)"
            >
              <span class="font-mono text-sm font-semibold text-primary">{{ r.booking_code }}</span>
              <span class="flex-1 text-sm text-base-content/70 truncate">{{ r.customer }}</span>
              <span class="badge badge-xs shrink-0" :class="statusClass[r.status] ?? 'badge-ghost'">
                {{ statusLabel[r.status] ?? r.status }}
              </span>
            </button>
          </div>

          <!-- Packages -->
          <div v-if="packages.length">
            <div class="px-4 pt-3 pb-1 text-[10px] font-semibold text-base-content/40 uppercase tracking-widest">
              🗓 แพ็กเกจ
            </div>
            <button
              v-for="r in packages"
              :key="r.id"
              class="w-full flex items-center gap-3 px-4 py-2.5 text-left transition-colors"
              :class="resultIdx(r) === activeIdx ? 'bg-primary/10' : 'hover:bg-base-200'"
              :data-active-result="resultIdx(r) === activeIdx ? true : undefined"
              @click="goTo(r)"
              @mouseenter="activeIdx = resultIdx(r)"
            >
              <div class="flex-1 min-w-0">
                <div class="text-sm font-medium truncate">{{ r.name }}</div>
                <div class="text-xs text-base-content/50 truncate">{{ r.tour_name }}</div>
              </div>
              <span class="text-xs text-base-content/40 shrink-0">{{ fmtDate(r.departure_date) }}</span>
            </button>
          </div>

          <!-- Customers -->
          <div v-if="customers.length">
            <div class="px-4 pt-3 pb-1 text-[10px] font-semibold text-base-content/40 uppercase tracking-widest">
              👤 ลูกค้า
            </div>
            <button
              v-for="r in customers"
              :key="r.id"
              class="w-full flex items-center gap-3 px-4 py-2.5 text-left transition-colors"
              :class="resultIdx(r) === activeIdx ? 'bg-primary/10' : 'hover:bg-base-200'"
              :data-active-result="resultIdx(r) === activeIdx ? true : undefined"
              @click="goTo(r)"
              @mouseenter="activeIdx = resultIdx(r)"
            >
              <div class="flex-1 min-w-0">
                <div class="text-sm font-medium truncate">{{ r.name }}</div>
                <div class="text-xs text-base-content/50 font-mono">{{ r.phone ?? r.email }}</div>
              </div>
            </button>
          </div>

        </template>
      </div>

      <!-- Footer hint -->
      <div class="px-4 py-2 border-t border-base-200 flex items-center gap-4 text-[11px] text-base-content/30">
        <span><kbd class="kbd kbd-xs">↑</kbd> <kbd class="kbd kbd-xs">↓</kbd> เลือก</span>
        <span><kbd class="kbd kbd-xs">↵</kbd> เปิด</span>
        <span><kbd class="kbd kbd-xs">Esc</kbd> ปิด</span>
      </div>

    </div>
  </div>
</template>
