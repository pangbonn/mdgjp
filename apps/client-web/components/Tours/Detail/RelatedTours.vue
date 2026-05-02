<template>
  <section class="mt-16 sm:mt-20">
    <h2 class="text-xl sm:text-2xl font-bold text-forest mb-8">{{ $t('tour_detail.related_title') }}</h2>
    <div class="grid grid-cols-1 sm:grid-cols-2 gap-6">
      <NuxtLink
        v-for="tour in tours"
        :key="tour.id"
        :to="`/tours/${tour.id}`"
        class="group cursor-pointer"
      >
        <div class="aspect-[16/9] rounded-2xl overflow-hidden mb-4 shadow-md">
          <img
            :src="tour.image"
            :alt="tour.title"
            class="w-full h-full object-cover group-hover:scale-110 transition-transform duration-500"
          />
        </div>
        <p class="text-xs font-bold text-primary mb-1">{{ tour.location }}</p>
        <h4 class="font-bold text-forest mb-1 leading-snug">{{ tour.title }}</h4>
        <p class="text-sm font-bold text-slate-700">
          {{ $t('tour_detail.related_from', { price: tour.price.toLocaleString() }) }}
        </p>
      </NuxtLink>
    </div>
  </section>
</template>

<script setup lang="ts">
export interface RelatedTour {
  id: string
  location: string
  title: string
  price: number
  image: string
}

defineProps<{
  tours: RelatedTour[]
}>()
</script>
