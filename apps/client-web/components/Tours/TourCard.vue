<template>
  <!-- ─── Grid Mode ─── -->
  <div
    v-if="mode !== 'list'"
    class="bg-white rounded-2xl overflow-hidden border border-slate-200 group hover:border-primary/30 hover:shadow-xl transition-all flex flex-col shadow-sm cursor-pointer"
    @click="$emit('view', tour)"
  >
    <!-- Image -->
    <div class="relative aspect-[4/3] overflow-hidden">
      <img :alt="tour.title" :src="tour.image || DEFAULT_IMG" class="w-full h-full object-cover transition-transform duration-500 group-hover:scale-105" @error="onImgError" />
      <!-- Badges top-left -->
      <div class="absolute top-4 left-4 flex flex-col gap-2">
        <span
          v-for="badge in tour.badges"
          :key="badge.text"
          :class="badge.cls"
          class="text-white text-[10px] font-bold px-3 py-1 rounded shadow-md uppercase tracking-wider"
        >{{ badge.text }}</span>
      </div>
      <!-- Favorite button -->
      <button
        class="absolute top-4 right-4 w-10 h-10 bg-white/80 backdrop-blur-md rounded-full text-slate-600 flex items-center justify-center hover:bg-white hover:text-red-500 transition-all shadow-md"
        @click.stop
      >
        <span class="material-symbols-outlined text-xl">favorite</span>
      </button>
    </div>

    <!-- Body -->
    <div class="p-6 flex-1 flex flex-col">
      <div class="flex-1">
        <!-- Location + Duration -->
        <div class="flex items-center gap-3 text-xs font-bold text-slate-400 mb-3">
          <span class="flex items-center gap-1">
            <span class="material-symbols-outlined text-sm">location_on</span>
            {{ tour.location }}
          </span>
          <span class="flex items-center gap-1">
            <span class="material-symbols-outlined text-sm">schedule</span>
            {{ durationLabel }}
          </span>
        </div>
        <!-- Title -->
        <h3 class="text-lg font-bold text-forest mb-3 line-clamp-2 leading-snug">{{ tour.title }}</h3>
        <!-- Rating -->
        <div class="flex items-center gap-2">
          <div class="flex text-amber-400">
            <span v-for="n in 5" :key="n" class="material-symbols-outlined text-sm leading-none">star</span>
          </div>
          <span class="text-xs font-bold text-slate-500">{{ tour.rating }} · {{ tour.bookingCount }} {{ $t('tours_page.booking_count_label') }}</span>
        </div>
      </div>

      <!-- Price + CTA -->
      <div class="mt-5 pt-4 border-t border-slate-50">
        <div class="mb-2">
          <span v-if="tour.originalPrice" class="text-sm text-slate-400 line-through mr-2">฿{{ tour.originalPrice.toLocaleString() }}</span>
          <span class="text-2xl font-black text-forest">฿{{ tour.price.toLocaleString() }}</span>
          <span class="text-xs text-slate-400"> {{ $t('tours_page.per_person') }}</span>
        </div>
        <p v-if="showUrgency" class="text-xs font-bold text-red-500 mb-3 flex items-center gap-1">
          <span>🟠</span>
          {{ $t('tours_page.seats_left', { n: tour.seatsLeft }) }}
        </p>
        <button class="w-full py-3 bg-primary hover:bg-forest text-white font-bold rounded-xl transition-all tracking-wide shadow-md">
          {{ $t('tours_page.view_detail') }}
        </button>
      </div>
    </div>
  </div>

  <!-- ─── List Mode (desktop horizontal / mobile stacked) ─── -->
  <div
    v-else
    class="bg-white rounded-2xl overflow-hidden border border-slate-200 group hover:border-primary/30 hover:shadow-xl transition-all shadow-sm cursor-pointer"
    @click="$emit('view', tour)"
  >
    <!-- mobile: stacked | sm+: horizontal -->
    <div class="flex flex-col sm:flex-row sm:min-h-[180px]">

      <!-- Image: full width on mobile, fixed width on sm+ -->
      <div class="relative aspect-[4/3] sm:aspect-auto sm:w-48 md:w-56 flex-shrink-0 overflow-hidden">
        <img :alt="tour.title" :src="tour.image || DEFAULT_IMG" class="w-full h-full object-cover transition-transform duration-500 group-hover:scale-105" @error="onImgError" />
        <div class="absolute top-3 left-3 flex flex-col gap-1.5">
          <span
            v-for="badge in tour.badges"
            :key="badge.text"
            :class="badge.cls"
            class="text-white text-[10px] font-bold px-2 py-0.5 rounded shadow-md uppercase tracking-wider"
          >{{ badge.text }}</span>
        </div>
      </div>

      <!-- Body: stacked on mobile, side-by-side on sm+ -->
      <div class="p-5 flex-1 flex flex-col sm:flex-row gap-4">
        <div class="flex-1 min-w-0">
          <div class="flex items-center gap-3 text-xs font-bold text-slate-400 mb-2">
            <span class="flex items-center gap-1">
              <span class="material-symbols-outlined text-sm">location_on</span>{{ tour.location }}
            </span>
            <span class="flex items-center gap-1">
              <span class="material-symbols-outlined text-sm">schedule</span>{{ durationLabel }}
            </span>
          </div>
          <h3 class="text-base font-bold text-forest mb-2 line-clamp-2 leading-snug">{{ tour.title }}</h3>
          <div class="flex items-center gap-2">
            <div class="flex text-amber-400">
              <span v-for="n in 5" :key="n" class="material-symbols-outlined text-sm leading-none">star</span>
            </div>
            <span class="text-xs font-bold text-slate-500">{{ tour.rating }} · {{ tour.bookingCount }} {{ $t('tours_page.booking_count_label') }}</span>
          </div>
        </div>

        <!-- Price + CTA -->
        <div class="flex flex-row sm:flex-col sm:w-44 flex-shrink-0 sm:text-right justify-between sm:justify-center items-center sm:items-end gap-3">
          <div>
            <div>
              <span v-if="tour.originalPrice" class="text-sm text-slate-400 line-through mr-1">฿{{ tour.originalPrice.toLocaleString() }}</span>
              <span class="text-xl font-black text-forest">฿{{ tour.price.toLocaleString() }}</span>
              <span class="text-xs text-slate-400"> {{ $t('tours_page.per_person') }}</span>
            </div>
            <p v-if="showUrgency" class="text-xs font-bold text-red-500 mt-1">
              🟠 {{ $t('tours_page.seats_left', { n: tour.seatsLeft }) }}
            </p>
          </div>
          <button class="px-5 py-2.5 bg-primary hover:bg-forest text-white text-sm font-bold rounded-xl transition-all tracking-wide shadow-md whitespace-nowrap">
            {{ $t('tours_page.view_detail') }}
          </button>
        </div>
      </div>

    </div>
  </div>
</template>

<script setup lang="ts">
export interface TourListItem {
  id: string
  title: string
  location: string
  durationDays: number
  durationNights: number
  image: string
  rating: number
  bookingCount: string
  price: number
  originalPrice?: number
  seatsLeft?: number
  badges: Array<{ text: string; cls: string }>
}

const DEFAULT_IMG = 'https://placehold.co/600x450/e2e8f0/94a3b8?text=No+Image'

const props = withDefaults(defineProps<{
  tour: TourListItem
  mode?: 'grid' | 'list'
}>(), { mode: 'grid' })

function onImgError(e: Event) {
  (e.target as HTMLImageElement).src = DEFAULT_IMG
}

defineEmits<{ view: [tour: TourListItem] }>()

const showUrgency = computed(() =>
  props.tour.seatsLeft !== undefined && props.tour.seatsLeft <= 5
)

const durationLabel = computed(() => {
  const { durationDays, durationNights } = props.tour
  if (durationNights === 0) return '1 วัน ไป-กลับ'
  return `${durationDays} วัน ${durationNights} คืน`
})
</script>
