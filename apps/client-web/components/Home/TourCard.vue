<template>
  <div class="bg-white rounded-3xl overflow-hidden shadow-xl border border-slate-100 group">
    <!-- Image -->
    <div class="relative h-64 overflow-hidden">
      <img
        :alt="tour.name"
        :src="tour.image"
        class="w-full h-full object-cover transition-transform duration-500 group-hover:scale-110"
      />
      <div
        class="absolute top-4 left-4 text-white text-xs font-bold px-3 py-1 rounded-full"
        :class="tour.badgeClass ?? 'bg-primary'"
      >
        {{ tour.badge }}
      </div>
    </div>

    <!-- Body -->
    <div class="p-6">
      <div class="flex justify-between items-start mb-2">
        <h3 class="text-xl font-bold text-forest">{{ tour.name }}</h3>
        <div class="flex items-center gap-1 text-amber-500 shrink-0 ml-2">
          <span class="material-symbols-outlined" style="font-size:16px">star</span>
          <span class="text-xs font-bold">{{ tour.rating }}</span>
        </div>
      </div>

      <p class="text-slate-500 text-sm mb-4 line-clamp-2">{{ tour.description }}</p>

      <div class="flex justify-between items-center pt-4 border-t border-slate-50">
        <span class="text-2xl font-bold text-primary">
          ฿{{ tour.price.toLocaleString() }}
          <span class="text-xs text-slate-400 font-normal">{{ $t('popular.per_person') }}</span>
        </span>
        <button
          class="bg-slate-100 px-4 py-2 rounded-xl text-primary font-bold text-sm hover:bg-primary hover:text-white transition-all"
          @click="$emit('book', tour)"
        >
          {{ $t('popular.book_trip') }}
        </button>
      </div>
    </div>
  </div>
</template>

<script setup lang="ts">
export interface TourCardData {
  id?: string
  name: string
  image: string
  badge: string
  badgeClass?: string
  rating: number
  description: string
  price: number
}

defineProps<{ tour: TourCardData }>()
defineEmits<{ book: [tour: TourCardData] }>()
</script>
