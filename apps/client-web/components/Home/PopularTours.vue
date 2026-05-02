<template>
  <section class="max-w-7xl mx-auto px-6 py-20" id="popular">
    <div class="flex justify-between items-end mb-12">
      <div>
        <h2 class="text-4xl font-extrabold text-forest mb-4">{{ $t('popular.title') }}</h2>
        <p class="text-slate-500 text-lg">{{ $t('popular.subtitle') }}</p>
      </div>
      <NuxtLink
        to="/tours"
        class="text-primary font-bold flex items-center gap-2 hover:underline shrink-0 ml-4"
      >
        {{ $t('popular.view_all') }}
        <span class="material-symbols-outlined">arrow_forward</span>
      </NuxtLink>
    </div>

    <!-- Loading skeleton -->
    <div v-if="loading" class="grid grid-cols-1 md:grid-cols-3 gap-8">
      <div v-for="i in 3" :key="i" class="bg-white rounded-3xl overflow-hidden shadow-xl border border-slate-100 animate-pulse">
        <div class="h-64 bg-slate-200" />
        <div class="p-6 space-y-3">
          <div class="h-5 bg-slate-200 rounded w-3/4" />
          <div class="h-4 bg-slate-100 rounded w-full" />
          <div class="h-4 bg-slate-100 rounded w-2/3" />
          <div class="h-8 bg-slate-200 rounded w-1/3 mt-4" />
        </div>
      </div>
    </div>

    <!-- Tour cards -->
    <div v-else class="grid grid-cols-1 md:grid-cols-3 gap-8">
      <HomeTourCard
        v-for="tour in tours"
        :key="tour.id"
        :tour="tour"
        @book="handleBook"
      />
    </div>
  </section>
</template>

<script setup lang="ts">
import type { TourCardData } from '~/components/Home/TourCard.vue'
import { useSupabase, type TourCardRow } from '~/composables/useSupabase'

// ─── Fallback images (ใช้เมื่อ cover_image_url = null) ───────────────────────
const fallbackImages = [
  'https://lh3.googleusercontent.com/aida-public/AB6AXuDWBoTAoTLKwFPDVmDLjbIfAyw0TQKGka6GmDL65T16nUb5nxqCGqH0m-cCnB-V0gj37zcd-6rs98vDlLWv3i7kirXG6Oc7ftgXhJ86Nc-jYXCP4XRU8NvFBJ3wgZMbat2G5YilsPcfnKu5v0Q-qwRvzVoPiyxGkYSpAjO0K5K9LCgfJKvuMSXtj8sgbFpcFfQexi67yCqc-aQ6j2IImIfDt7_-LrV4t4iWuA_YvqMhvt-ibYxCEF4F1qlFaxQi3lLm1YzQqnIh3LHg',
  'https://lh3.googleusercontent.com/aida-public/AB6AXuAqJJQoGurfBIqTUCBjuT66wY21aiftFiPd4jEJaiypVrx1_t0r9lAA6YO0M4bLubb-l1ohps_ko5RwfnbDnUywN3c7QH5GqnuGeEGBn37GFoctT9A8fJTQ3-oIgG3iF__BIrI5Bzh8sULdBVsQ5qj-NV4DB9xb9xo1pmssKIu6bSFAxYzZFL0wgNqk6TOOPE9QgylYkRS_Z4qSzbvBzXWTH4K3j8E67ZSx0pBZYYTPk8gtbjDA-2kbAtFYXm21M09El3h_NMfWqgpp',
  'https://lh3.googleusercontent.com/aida-public/AB6AXuDV63AQvjTmSpkdlAQtH3OC2dyDPbR3D2X2gQzS-O-03RSpJVd8aLgZc0I_GkfMMN6xGTLjqPm2GU9DvlyM8PWVYJ_vWeG-4iUXl0n8QpWYauXycpNynOb8a72NT4t5TRwrFCuQBiwcyo0cdnknVcnjdcGeeKf-9vqD20AniLFfiO5cEGM5wOuPcAqe5ZL208Mm_fm9c0ONHPQ7Am2318jFS1gl3yYs0JLqRWfXAefWIZfm8OJAwy3ZdsZTMasKtyc6crkWzm4zzFF6',
]

const categoryLabel: Record<string, string> = {
  nature: 'ธรรมชาติ', culture: 'วัฒนธรรม', adventure: 'ผจญภัย',
  family: 'ครอบครัว', luxury: 'ลักชูรี', cruise: 'ล่องเรือ', other: 'ทัวร์',
}
const categoryBadge: Record<string, string> = {
  nature: 'bg-primary', culture: 'bg-earth', adventure: 'bg-leaf',
  family: 'bg-primary', luxury: 'bg-earth', cruise: 'bg-leaf', other: 'bg-primary',
}

const loading = ref(true)
const tours   = ref<TourCardData[]>([])

function rowToCard(row: TourCardRow, idx: number): TourCardData {
  return {
    id:          row.id,
    name:        row.title_th,
    image:       row.cover_image_url ?? fallbackImages[idx % fallbackImages.length],
    badge:       categoryLabel[row.category] ?? 'ทัวร์',
    badgeClass:  categoryBadge[row.category] ?? 'bg-primary',
    rating:      Number(row.avg_rating ?? 4.8),
    description: `${row.location} · ${row.duration_days} วัน ${row.duration_nights} คืน`,
    price:       Number(row.min_price ?? 0),
  }
}

onMounted(async () => {
  try {
    const sb = useSupabase()
    const { data, error } = await sb
      .from('v_tour_cards')
      .select('*')
      .eq('has_open_package', true)
      .order('booking_count', { ascending: false })
      .limit(3)

    if (error) throw error
    tours.value = (data as TourCardRow[]).map(rowToCard)
  } catch (e) {
    console.error('[PopularTours] Supabase error:', e)
  } finally {
    loading.value = false
  }
})

function handleBook(tour: TourCardData) {
  navigateTo(`/tours/${tour.id ?? encodeURIComponent(tour.name)}`)
}
</script>
