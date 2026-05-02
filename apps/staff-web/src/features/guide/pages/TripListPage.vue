<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { useGuideStore, type TripRunStatus } from '@/stores/guideStore'

const router = useRouter()
const store  = useGuideStore()

type Tab = 'scheduled' | 'departed' | 'completed' | 'all'
const activeTab = ref<Tab>('scheduled')

const tabs: { key: Tab; label: string }[] = [
  { key: 'scheduled', label: 'รอออกเดินทาง' },
  { key: 'departed',  label: 'กำลังเดินทาง'  },
  { key: 'completed', label: 'เสร็จสิ้น'     },
  { key: 'all',       label: 'ทั้งหมด'        },
]

const filtered = computed(() => {
  if (activeTab.value === 'all') return store.trips
  return store.trips.filter(t => t.trip_status === activeTab.value)
})

onMounted(() => store.fetchTrips())

// ── Display helpers ──────────────────────────────────────────
const statusLabel: Record<TripRunStatus, string> = {
  scheduled: 'รอออกเดินทาง',
  departed:  'กำลังเดินทาง',
  completed: 'เสร็จสิ้น',
  cancelled: 'ยกเลิก',
}
const statusClass: Record<TripRunStatus, string> = {
  scheduled: 'badge-info',
  departed:  'badge-warning',
  completed: 'badge-success',
  cancelled: 'badge-error',
}

function fmtDate(s: string) {
  return new Date(s + 'T00:00:00').toLocaleDateString('th-TH', {
    year: 'numeric', month: 'short', day: 'numeric',
  })
}

function checkinPct(t: typeof store.trips[0]) {
  if (!t.total_travelers) return 0
  return Math.round((t.checkin_count / t.total_travelers) * 100)
}
</script>

<template>
  <div class="p-6 space-y-5 max-w-4xl mx-auto">

    <!-- Header -->
    <div>
      <h1 class="text-2xl font-bold">ทริปของฉัน</h1>
      <p class="text-base-content/50 text-sm mt-0.5">My Trips</p>
    </div>

    <!-- Tabs -->
    <div class="tabs tabs-boxed bg-base-200 w-fit">
      <button
        v-for="tab in tabs"
        :key="tab.key"
        class="tab"
        :class="{ 'tab-active': activeTab === tab.key }"
        @click="activeTab = tab.key"
      >{{ tab.label }}</button>
    </div>

    <!-- Loading -->
    <div v-if="store.loading" class="flex justify-center py-12">
      <span class="loading loading-spinner loading-lg text-primary"></span>
    </div>

    <!-- Empty -->
    <div v-else-if="filtered.length === 0" class="text-center py-16 text-base-content/40">
      ไม่มีทริปในหมวดนี้
    </div>

    <!-- Trip cards -->
    <div v-else class="space-y-3">
      <div
        v-for="trip in filtered"
        :key="trip.package_id"
        class="card bg-base-100 border border-base-200 cursor-pointer hover:border-primary/40 hover:shadow-sm transition-all"
        @click="router.push({ name: 'guide-trip-detail', params: { packageId: trip.package_id } })"
      >
        <div class="card-body p-5">
          <div class="flex items-start justify-between gap-3">
            <!-- Trip info -->
            <div class="flex-1 min-w-0">
              <div class="font-semibold text-base leading-snug">{{ trip.tour_title_th }}</div>
              <div class="text-sm text-base-content/60 mt-0.5">{{ trip.package_name }}</div>

              <!-- Meta row -->
              <div class="flex flex-wrap items-center gap-x-4 gap-y-1 mt-2 text-sm text-base-content/60">
                <span>
                  📅 {{ fmtDate(trip.departure_date) }}
                  <span v-if="trip.departure_date !== trip.return_date">
                    → {{ fmtDate(trip.return_date) }}
                  </span>
                </span>
                <span v-if="trip.van_name">🚐 {{ trip.van_name }}</span>
                <span v-if="trip.guide_name">👤 {{ trip.guide_name }}</span>
              </div>
            </div>

            <!-- Status badge -->
            <span class="badge badge-sm shrink-0" :class="statusClass[trip.trip_status]">
              {{ statusLabel[trip.trip_status] }}
            </span>
          </div>

          <!-- Check-in progress -->
          <div class="mt-3">
            <div class="flex justify-between text-xs text-base-content/60 mb-1">
              <span>เช็คอินแล้ว {{ trip.checkin_count }}/{{ trip.total_travelers }} คน</span>
              <span>{{ checkinPct(trip) }}%</span>
            </div>
            <progress
              class="progress w-full"
              :class="checkinPct(trip) === 100 ? 'progress-success' : 'progress-primary'"
              :value="trip.checkin_count"
              :max="trip.total_travelers || 1"
            ></progress>
          </div>
        </div>
      </div>
    </div>

  </div>
</template>
