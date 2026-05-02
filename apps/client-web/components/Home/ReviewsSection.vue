<template>
  <section class="max-w-7xl mx-auto px-6 py-24">
    <div class="text-center mb-16">
      <h2 class="text-4xl font-extrabold text-forest mb-4">{{ $t('reviews.title') }}</h2>
      <p class="text-slate-500 font-medium">{{ $t('reviews.subtitle') }}</p>
    </div>

    <div class="grid grid-cols-1 md:grid-cols-3 gap-8">
      <HomeReviewCard
        v-for="review in reviews"
        :key="review.id"
        :review="review"
      />
    </div>
  </section>
</template>

<script setup lang="ts">
import { useSupabase } from '~/composables/useSupabase'
import type { ReviewCardData } from '~/components/Home/ReviewCard.vue'

const supabase = useSupabase()

const { data } = await useAsyncData('reviews', async () => {
  const { data } = await supabase
    .from('reviews')
    .select('id, name, avatar_url, trip_name, body, photo_urls, rating')
    .eq('is_active', true)
    .order('sort_order', { ascending: true })
  return data ?? []
})

const reviews = computed<ReviewCardData[]>(() =>
  (data.value ?? []).map(r => ({
    id:     r.id,
    name:   r.name,
    avatar: r.avatar_url ?? '',
    trip:   r.trip_name ?? '',
    body:   r.body,
    photos: r.photo_urls ?? [],
    rating: r.rating ?? 0,
  }))
)
</script>
