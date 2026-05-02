<template>
  <div>
    <HomeHeroSection />
    <HomeTrustBar />
    <HomePopularTours />
    <HomeUrgencySection />
    <HomeEarlyBird />
    <HomeCategoryGrid />
    <HomeWhyUs />
    <HomeReviewsSection />
    <HomePartnersSection />
    <HomeUpcomingTours />
    <HomeCtaBanner />
  </div>
</template>

<script setup lang="ts">
const { t } = useI18n()

useSeoMeta({
  title: () => t('seo.home_title'),
  description: () => t('seo.home_description'),
  ogTitle: () => t('seo.home_title'),
  ogDescription: () => t('seo.home_description'),
})
</script>
