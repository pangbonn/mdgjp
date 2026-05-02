<template>
  <div class="min-h-screen bg-slate-50">

    <!-- ─── Hero / Filter Bar ─── -->
    <section class="bg-white border-b border-slate-200 py-10 px-6">
      <div class="max-w-7xl mx-auto">

        <!-- Title -->
        <div class="mb-7">
          <h1 class="text-4xl font-extrabold text-forest mb-1">
            {{ $t('tours_page.title', { n: filteredTours.length }) }}
          </h1>
          <p class="text-slate-500">{{ $t('tours_page.subtitle') }}</p>
        </div>

        <!-- Category / Location Quick Pills (mobile-friendly horizontal scroll) -->
        <div class="flex items-center gap-2 overflow-x-auto pb-1 mb-7 scrollbar-hide">
          <button
            :class="selectedLocations.length === 0 && !selectedDuration
              ? 'bg-primary text-white shadow-sm'
              : 'bg-white border border-slate-200 text-slate-600 hover:border-primary hover:text-primary'"
            class="px-5 py-2 rounded-full font-bold text-sm whitespace-nowrap transition-all flex-shrink-0"
            @click="clearAll"
          >
            {{ $t('tours_page.cat_all') }}
          </button>
          <button
            v-for="loc in allLocations"
            :key="loc"
            :class="selectedLocations.includes(loc)
              ? 'bg-primary text-white shadow-sm'
              : 'bg-white border border-slate-200 text-slate-600 hover:border-primary hover:text-primary'"
            class="px-5 py-2 rounded-full font-bold text-sm whitespace-nowrap transition-all flex-shrink-0"
            @click="toggleLocationPill(loc)"
          >
            {{ loc }}
          </button>
        </div>

        <!-- Search -->
        <div class="relative max-w-2xl">
          <span class="material-symbols-outlined absolute left-4 top-1/2 -translate-y-1/2 text-slate-400">search</span>
          <input
            v-model="search"
            type="text"
            :placeholder="$t('tours_page.search_placeholder')"
            class="w-full pl-12 pr-4 py-3.5 bg-white border-slate-200 border rounded-2xl focus:ring-2 focus:ring-primary focus:border-primary text-forest placeholder:text-slate-400 shadow-sm text-sm"
          />
        </div>
      </div>
    </section>

    <!-- ─── Loading / Error ─── -->
    <div v-if="loading" class="flex justify-center items-center py-32">
      <span class="loading loading-spinner loading-lg text-primary"></span>
    </div>
    <div v-else-if="error" class="max-w-7xl mx-auto px-6 py-16 text-center text-red-500">
      <span class="material-symbols-outlined text-5xl mb-3 block">error</span>
      <p class="font-bold">เกิดข้อผิดพลาด: {{ error }}</p>
    </div>

    <!-- ─── Main Content ─── -->
    <main v-else class="max-w-7xl mx-auto px-6 py-10">
      <div class="flex flex-col lg:flex-row gap-8">

        <!-- Filter Sidebar (desktop) -->
        <div class="hidden lg:block">
          <ToursFilterSidebar
            :locations="allLocations"
            :selected-locations="selectedLocations"
            :selected-duration="selectedDuration"
            :price-max="priceMax"
            @update:selected-locations="selectedLocations = $event"
            @update:selected-duration="selectedDuration = $event"
            @update:price-max="priceMax = $event"
            @clear-all="clearAll"
          />
        </div>

        <!-- Right: Results -->
        <div class="flex-1 min-w-0">

          <!-- Active Chips -->
          <div class="mb-5">
            <ToursActiveChips
              :chips="activeChips"
              @remove="removeChip"
              @clear-all="clearAll"
            />
          </div>

          <!-- Sort Toolbar -->
          <div class="mb-6">
            <ToursSortToolbar
              :count="filteredTours.length"
              :sort="sort"
              :view-mode="viewMode"
              @update:sort="sort = $event"
              @update:view-mode="viewMode = $event"
            />
          </div>

          <!-- Tour Grid / List
               mobile: always grid (1 col) | sm+: respect viewMode -->
          <div
            class="grid grid-cols-1 gap-6"
            :class="viewMode === 'list'
              ? 'sm:grid-cols-none sm:flex sm:flex-col sm:gap-4'
              : 'md:grid-cols-2 xl:grid-cols-3'"
          >
            <ToursTourCard
              v-for="tour in pagedTours"
              :key="tour.id"
              :tour="tour"
              :mode="viewMode"
              @view="handleView"
            />
          </div>

          <!-- Empty state -->
          <div v-if="filteredTours.length === 0" class="py-24 text-center text-slate-400">
            <span class="material-symbols-outlined text-6xl mb-4 block">search_off</span>
            <p class="font-bold text-lg">ไม่พบทัวร์ที่ตรงกับเงื่อนไข</p>
            <button class="mt-4 text-primary font-bold hover:underline" @click="clearAll">ล้างตัวกรอง</button>
          </div>

          <!-- Pagination -->
          <ToursPagination
            v-if="totalPages > 1"
            :page="page"
            :total-pages="totalPages"
            @update:page="page = $event"
          />
        </div>

      </div>
    </main>
  </div>
</template>

<script setup lang="ts">
import type { TourListItem } from '~/components/Tours/TourCard.vue'
import type { FilterChip } from '~/components/Tours/ActiveChips.vue'
import { useSupabase, type TourCardRow } from '~/composables/useSupabase'

const { t } = useI18n()

// ─── SEO ───────────────────────────────────────────
useSeoMeta({
  title: () => t('tours_page.seo_title'),
  description: () => t('tours_page.seo_description'),
})

// ─── Filter / Sort State ────────────────────────────
const search            = ref('')
const selectedLocations = ref<string[]>([])
const selectedDuration  = ref<string | null>(null)
const priceMax          = ref(10000)
const sort              = ref('popular')
const viewMode          = ref<'grid' | 'list'>('grid')
const page              = ref(1)
const PAGE_SIZE         = 9

// ─── Supabase Data ──────────────────────────────────
const loading  = ref(true)
const error    = ref<string | null>(null)
const rawTours = ref<TourCardRow[]>([])

function mapToListItem(row: TourCardRow): TourListItem {
  const now = new Date()
  const hasEarlyBird =
    row.early_bird_discount != null &&
    row.early_bird_deadline != null &&
    new Date(row.early_bird_deadline) > now

  const basePrice       = row.min_price ?? 0
  const discountedPrice = hasEarlyBird
    ? Math.round(basePrice * (1 - (row.early_bird_discount! / 100)))
    : basePrice

  const badges: TourListItem['badges'] = []
  if (row.is_featured) badges.push({ text: 'ยอดนิยม', cls: 'bg-primary' })
  if (hasEarlyBird)    badges.push({ text: `-${row.early_bird_discount}% OFF`, cls: 'bg-orange-500' })
  if (row.all_full)    badges.push({ text: 'เต็มแล้ว', cls: 'bg-slate-400' })

  return {
    id:             row.id,
    title:          row.title_th,
    location:       row.location,
    durationDays:   row.duration_days,
    durationNights: row.duration_nights,
    image:          row.cover_image_url ?? '',
    rating:         Number(row.avg_rating ?? 0),
    bookingCount:   Number(row.booking_count).toLocaleString(),
    price:          discountedPrice,
    originalPrice:  hasEarlyBird ? basePrice : undefined,
    seatsLeft:      row.total_available_seats ?? undefined,
    badges,
  }
}

onMounted(async () => {
  const supabase = useSupabase()
  const { data, error: err } = await supabase
    .from('v_tour_cards')
    .select('*')
    .order('sort_order', { ascending: true })
    .order('booking_count', { ascending: false })

  if (err) {
    error.value = err.message
  } else {
    rawTours.value = (data as TourCardRow[]) ?? []
  }
  loading.value = false
})

const allTours = computed<TourListItem[]>(() => rawTours.value.map(mapToListItem))


// ─── Derived: Locations list ─────────────────────────
const allLocations = computed(() =>
  [...new Set(allTours.value.map(t => t.location))].sort()
)

// ─── Filter + Sort ───────────────────────────────────
const filteredTours = computed(() => {
  let result = [...allTours.value]

  if (search.value.trim()) {
    const q = search.value.trim().toLowerCase()
    result = result.filter(t =>
      t.title.toLowerCase().includes(q) || t.location.toLowerCase().includes(q)
    )
  }
  if (selectedLocations.value.length > 0) {
    result = result.filter(t => selectedLocations.value.includes(t.location))
  }
  if (selectedDuration.value === '1-2') {
    result = result.filter(t => t.durationDays <= 2)
  } else if (selectedDuration.value === '3-5') {
    result = result.filter(t => t.durationDays >= 3 && t.durationDays <= 5)
  } else if (selectedDuration.value === '5+') {
    result = result.filter(t => t.durationDays > 5)
  }
  if (priceMax.value < 10000) {
    result = result.filter(t => t.price <= priceMax.value)
  }

  // Sort
  if (sort.value === 'price_asc')  result.sort((a, b) => a.price - b.price)
  if (sort.value === 'price_desc') result.sort((a, b) => b.price - a.price)
  if (sort.value === 'rating')     result.sort((a, b) => b.rating - a.rating)

  return result
})

// Reset page when filter changes
watch([search, selectedLocations, selectedDuration, priceMax, sort], () => { page.value = 1 })

// ─── Pagination ──────────────────────────────────────
const totalPages = computed(() => Math.max(1, Math.ceil(filteredTours.value.length / PAGE_SIZE)))
const pagedTours = computed(() => {
  const start = (page.value - 1) * PAGE_SIZE
  return filteredTours.value.slice(start, start + PAGE_SIZE)
})

// ─── Active Chips ────────────────────────────────────
const activeChips = computed<FilterChip[]>(() => {
  const chips: FilterChip[] = []
  selectedLocations.value.forEach(loc => chips.push({ key: 'location', value: loc, label: loc }))
  if (selectedDuration.value) {
    const labels: Record<string, string> = {
      '1-2': t('tours_page.duration_1_2'),
      '3-5': t('tours_page.duration_3_5'),
      '5+':  t('tours_page.duration_5p'),
    }
    chips.push({ key: 'duration', value: selectedDuration.value, label: labels[selectedDuration.value] })
  }
  return chips
})

// ─── Actions ─────────────────────────────────────────
function toggleLocationPill(loc: string) {
  selectedLocations.value = selectedLocations.value.includes(loc)
    ? selectedLocations.value.filter(l => l !== loc)
    : [...selectedLocations.value, loc]
}

function removeChip(key: string, value: string) {
  if (key === 'location') selectedLocations.value = selectedLocations.value.filter(l => l !== value)
  if (key === 'duration') selectedDuration.value = null
}

function clearAll() {
  search.value = ''
  selectedLocations.value = []
  selectedDuration.value = null
  priceMax.value = 10000
}

function handleView(tour: TourListItem) {
  navigateTo(`/tours/${tour.id}`)
}
</script>
