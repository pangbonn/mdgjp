<template>
  <div class="bg-white p-8 rounded-3xl border border-slate-100 shadow-lg">
    <div class="flex items-center gap-4 mb-4">
      <img :alt="review.name" :src="review.avatar" class="w-14 h-14 rounded-full object-cover border-2 border-leaf/20" referrerpolicy="no-referrer" />
      <div>
        <p class="font-bold text-forest">{{ review.name }}</p>
        <p v-if="review.trip" class="text-xs text-slate-400 italic">{{ $t('reviews.trip_label') }} {{ review.trip }}</p>
        <!-- Stars -->
        <div v-if="review.rating" class="flex gap-0.5 mt-1">
          <span
            v-for="i in 5" :key="i"
            class="text-base leading-none"
            :class="i <= review.rating ? 'text-amber-400' : 'text-slate-200'"
          >★</span>
        </div>
      </div>
    </div>

    <p class="text-slate-600 leading-relaxed font-medium mb-6">"{{ review.body }}"</p>

    <div v-if="review.photos.length" class="grid grid-cols-3 gap-2 overflow-hidden rounded-xl">
      <img
        v-for="(photo, i) in review.photos.slice(0, 3)"
        :key="i"
        :src="photo"
        alt="trip photo"
        class="h-20 w-full object-cover"
      />
    </div>
  </div>
</template>

<script setup lang="ts">
export interface ReviewCardData {
  id:     string
  name:   string
  avatar: string
  trip:   string
  body:   string
  photos: string[]
  rating: number
}

defineProps<{ review: ReviewCardData }>()
</script>
