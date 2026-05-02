<template>
  <section class="max-w-7xl mx-auto px-6 py-20" id="category">
    <div class="text-center mb-16">
      <h2 class="text-4xl font-extrabold text-forest mb-4">{{ $t('categories.title') }}</h2>
      <p class="text-slate-500 font-medium">{{ $t('categories.subtitle') }}</p>
    </div>

    <div class="grid grid-cols-2 lg:grid-cols-4 gap-6">
      <NuxtLink
        v-for="(cat, i) in categories"
        :key="i"
        :to="`/tours?category=${slugs[i]}`"
        class="group p-8 bg-white border border-slate-100 rounded-3xl text-center hover:border-leaf hover:shadow-2xl transition-all"
      >
        <div class="w-16 h-16 bg-leaf/10 text-leaf rounded-2xl flex items-center justify-center mx-auto mb-6 group-hover:bg-leaf group-hover:text-white transition-all">
          <span class="material-symbols-outlined text-3xl">{{ icons[i] }}</span>
        </div>
        <h3 class="font-bold text-lg text-slate-800">{{ cat.title }}</h3>
        <p class="text-xs text-slate-400 mt-2">{{ cat.subtitle }}</p>
      </NuxtLink>
    </div>
  </section>
</template>

<script setup lang="ts">
const { tm, rt } = useI18n()

const icons = ['hiking', 'camping', 'waterfall_chart', 'mountain_flag']
const slugs  = ['one-day', 'camping', 'waterfall', 'peak']

const categories = computed(() =>
  (tm('categories.items') as Array<{ title: any; subtitle: any }>)
    .map(c => ({ title: rt(c.title), subtitle: rt(c.subtitle) }))
)
</script>
