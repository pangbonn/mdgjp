<template>
  <section class="bg-mist py-24" id="upcoming">
    <div class="max-w-7xl mx-auto px-6 flex flex-col lg:flex-row items-center gap-16">
      <!-- Left -->
      <div class="flex-1">
        <span class="text-leaf font-bold uppercase tracking-widest text-sm mb-4 block">
          {{ $t('upcoming.tag') }}
        </span>
        <h2 class="text-4xl font-extrabold text-forest mb-6">{{ $t('upcoming.title') }}</h2>

        <!-- Loading -->
        <div v-if="loading" class="space-y-4 mb-8">
          <div v-for="i in 3" :key="i" class="flex items-center gap-4 bg-white p-4 rounded-2xl shadow-sm border border-slate-100 animate-pulse">
            <div class="w-6 h-6 bg-slate-200 rounded" />
            <div class="flex-1 space-y-2">
              <div class="h-4 bg-slate-200 rounded w-2/3" />
              <div class="h-3 bg-slate-100 rounded w-1/3" />
            </div>
            <div class="w-16 h-5 bg-slate-200 rounded" />
          </div>
        </div>

        <!-- Trip list from DB -->
        <div v-else-if="trips.length > 0" class="space-y-4 mb-8">
          <div
            v-for="trip in trips"
            :key="trip.id"
            class="flex items-center gap-4 bg-white p-4 rounded-2xl shadow-sm border border-slate-100 cursor-pointer hover:border-primary/30 transition"
            @click="navigateTo(`/tours/${trip.tours?.id}`)"
          >
            <span class="material-symbols-outlined text-earth">{{ categoryIcon(trip.tours?.category) }}</span>
            <div class="flex-1 min-w-0">
              <p class="font-bold truncate">{{ trip.tours?.title_th }}</p>
              <p class="text-xs text-slate-500">เปิดรับจอง · ออกเดินทาง {{ formatDate(trip.departure_date) }}</p>
            </div>
            <span class="bg-earth/10 text-earth text-[10px] font-bold px-2 py-1 rounded shrink-0">
              {{ trip.available_seats }} ที่ว่าง
            </span>
          </div>
        </div>

        <!-- Empty state -->
        <div v-else class="space-y-4 mb-8">
          <p class="text-slate-400 py-4">ยังไม่มีทริปเปิดใหม่ในขณะนี้</p>
        </div>

        <!-- Subscribe form -->
        <form class="flex gap-2" @submit.prevent="subscribe">
          <input
            v-model="email"
            class="flex-1 bg-white border-slate-200 rounded-xl px-4 py-3 focus:ring-primary focus:border-primary text-sm"
            :placeholder="$t('upcoming.subscribe_placeholder')"
            type="email"
            required
          />
          <button class="bg-primary text-white font-bold px-6 py-3 rounded-xl hover:bg-forest transition-all shrink-0" type="submit">
            {{ $t('upcoming.subscribe_button') }}
          </button>
        </form>
      </div>

      <!-- Right: Images -->
      <div class="flex-1 w-full">
        <div class="grid grid-cols-2 gap-4">
          <img :src="images[0]" alt="new trail" class="rounded-3xl h-60 w-full object-cover mt-8" />
          <img :src="images[1]" alt="new trail" class="rounded-3xl h-60 w-full object-cover" />
        </div>
      </div>
    </div>
  </section>
</template>

<script setup lang="ts">
import { useSupabase, type UpcomingPackageRow } from '~/composables/useSupabase'

const { t } = useI18n()

const email   = ref('')
const loading = ref(true)
const trips   = ref<UpcomingPackageRow[]>([])

const images = [
  'https://lh3.googleusercontent.com/aida-public/AB6AXuBOEBxTdL97KsVfq_IkxwO77kwZEkCXmZd1ER43gJdmBAJWQNs1zKkNqO_bYB49mvTpHfKZ2hb6ND0QpTO22wncMVX0qnNTNw9sBBfmuODh9445qOsIjTMA0AAzU_lJC0cUWfuGlYgdkvBuJVyELUoWMXkvkFOpZpla9_NOPdnZ9TlnlUTezLk37az3X6Fv8M3f0jjUDiSZCOd0k2r8IFAhn9zLU06eXvz8QSrNpa46cPXTlknoqlByrRH1qaO-9MYf6rQH9hmbNVdc',
  'https://lh3.googleusercontent.com/aida-public/AB6AXuDnWKW1I6_vojfsNCuZLUqmskpiw0YTpyT7tj74NHmLEVE9lNn3Dg9bf_kMNmGH2PJw3oCB4e14NwDeovGN8lslHO6GA8JQm53rBOmsBo7BOy2LVAbdyErG3SHyjPg2KPigv_vvOIMsV6odSLVPNvhvT44n2Yp-A1TQi6KDdFqNlA6G9I9MPmWTfD6TUnsfKLucIkajNwIUZ8tnFM2P3Pv_dN2TgwjVn6cEA2EcknpXe3pe9sLKbf8bM25kDPSBr49itgUKdb7YeAzv',
]

function categoryIcon(cat?: string): string {
  const map: Record<string, string> = {
    nature: 'landscape', culture: 'temple_buddhist', adventure: 'hiking',
    family: 'family_restroom', luxury: 'hotel', cruise: 'sailing',
  }
  return map[cat ?? ''] ?? 'travel_explore'
}

function formatDate(iso: string): string {
  if (!iso) return ''
  const d = new Date(iso)
  return d.toLocaleDateString('th-TH', { day: 'numeric', month: 'short', year: '2-digit' })
}

onMounted(async () => {
  try {
    const sb = useSupabase()
    const today = new Date().toISOString().slice(0, 10)
    const { data, error } = await sb
      .from('packages')
      .select('id, name, departure_date, return_date, status, available_seats, total_seats, tours(id, title_th, location, category)')
      .in('status', ['tentative', 'open'])
      .gte('departure_date', today)
      .order('departure_date', { ascending: true })
      .limit(3)

    if (error) throw error
    trips.value = data as UpcomingPackageRow[]
  } catch (e) {
    console.error('[UpcomingTours] Supabase error:', e)
  } finally {
    loading.value = false
  }
})

function subscribe() {
  alert(t('upcoming.subscribe_success', { email: email.value }))
  email.value = ''
}
</script>
