<template>
  <section class="bg-mist dark:bg-slate-900/50 py-20" id="limited">
    <div class="max-w-7xl mx-auto px-6">
      <!-- Header -->
      <div class="flex items-center gap-4 mb-12">
        <div class="bg-red-500 text-white p-3 rounded-2xl shadow-lg shadow-red-500/20">
          <span class="material-symbols-outlined text-3xl">notifications_active</span>
        </div>
        <div>
          <h2 class="text-4xl font-extrabold text-forest">{{ $t('urgency.title') }}</h2>
          <p class="text-red-600 font-bold">{{ $t('urgency.subtitle') }}</p>
        </div>
      </div>

      <!-- Loading -->
      <div v-if="loading" class="grid grid-cols-1 lg:grid-cols-2 gap-8">
        <div v-for="i in 2" :key="i" class="bg-white p-6 rounded-[2rem] shadow-lg flex items-center gap-6 border border-red-100 animate-pulse">
          <div class="w-40 h-40 bg-slate-200 rounded-2xl shrink-0" />
          <div class="flex-1 space-y-3">
            <div class="h-4 bg-slate-200 rounded w-1/3" />
            <div class="h-5 bg-slate-200 rounded w-2/3" />
            <div class="h-4 bg-slate-100 rounded w-full" />
            <div class="h-8 bg-slate-200 rounded w-1/4" />
          </div>
        </div>
      </div>

      <!-- Cards -->
      <div v-else-if="tours.length > 0" class="grid grid-cols-1 lg:grid-cols-2 gap-8">
        <div
          v-for="(tour, i) in tours"
          :key="tour.id"
          class="bg-white p-6 rounded-[2rem] shadow-lg flex items-center gap-6 border border-red-100"
        >
          <img
            :alt="tour.title_th"
            :src="tour.cover_image_url ?? fallbackImages[i % fallbackImages.length]"
            class="w-40 h-40 object-cover rounded-2xl shrink-0"
          />
          <div class="flex-1 min-w-0">
            <div class="flex justify-between items-center mb-2">
              <span class="text-xs font-bold text-red-600 bg-red-50 px-3 py-1 rounded-full uppercase">
                {{ $t('urgency.seats_left', { n: tour.total_available_seats ?? 0 }) }}
              </span>
            </div>
            <h3 class="text-xl font-bold text-forest mb-1">{{ tour.title_th }}</h3>
            <p class="text-sm text-slate-500 mb-4">{{ tour.location }} · {{ tour.duration_days }} วัน {{ tour.duration_nights }} คืน</p>
            <div class="flex justify-between items-end">
              <p class="text-2xl font-bold text-primary">฿{{ Number(tour.min_price ?? 0).toLocaleString() }}</p>
              <button
                class="bg-red-600 hover:bg-red-700 text-white px-6 py-2 rounded-xl font-bold transition-all shadow-md"
                @click="navigateTo(`/tours/${tour.id}`)"
              >
                {{ $t('urgency.book_now') }}
              </button>
            </div>
          </div>
        </div>
      </div>

      <!-- Empty -->
      <p v-else class="text-slate-400 text-center py-8">ขณะนี้ไม่มีทัวร์ที่ใกล้เต็ม</p>
    </div>
  </section>
</template>

<script setup lang="ts">
import { useSupabase, type TourCardRow } from '~/composables/useSupabase'

const fallbackImages = [
  'https://lh3.googleusercontent.com/aida-public/AB6AXuC-Ix9ow6SJPZNXi5WjWQIjS0C8RwCtPgqwj6k_eOCMDGn81yc2GR_MLUWl2VzDaHr_yJ0Mq55ux4jq-3DOJ1lpr51hG-M8cLNMGJ8gxeU0v0UACoeLQ2mZVXfLsp1al_N8m5_klSZ5b0pUonBjHpzbIIwCM61Rvo4Bb32FGU23fIZv-BCXOgw7JBZCY1nQKL26uvx81ln4si4ZkZd-GqEypwAjkVsJYcs66Sd-8PyVum9T4w2hklliy6fNCDfpz1QoAXoi8hFJC7G2',
  'https://lh3.googleusercontent.com/aida-public/AB6AXuCtDDTK1yo_1j_xkJbCodpYbXi2Xo1zAELSZVvMYXGpwiNKk_xUAxtNAeAtsIZLVUvTFCLNX05ZWSv_N3PcROsgIyiEGXAHVPtsUI2J2lEuYPfjYBFpu4r-2GWkH_MGNFd_B3aducDkDG5vASgYTgsd9BUyr3fCsPrVABJoq50N6dfhf3-zEVyjPmkXbr1reQ7lgI6XputNStSNH80Uf_ICngfi5A2WpVyD43zTd5DJwt_5XDz5po3sC17CaunHaFqkA_niXA47cvCh',
]

const loading = ref(true)
const tours   = ref<TourCardRow[]>([])

onMounted(async () => {
  try {
    const sb = useSupabase()
    const { data, error } = await sb
      .from('v_tour_cards')
      .select('*')
      .eq('has_open_package', true)
      .lte('total_available_seats', 18)
      .order('total_available_seats', { ascending: true })
      .limit(2)

    if (error) throw error
    tours.value = data as TourCardRow[]
  } catch (e) {
    console.error('[UrgencySection] Supabase error:', e)
  } finally {
    loading.value = false
  }
})
</script>
