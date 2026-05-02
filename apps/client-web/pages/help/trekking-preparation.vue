<template>
  <HelpLayout>
    <article class="space-y-6">

      <!-- Title card -->
      <div class="bg-white rounded-2xl border border-slate-100 shadow-sm p-6">
        <div class="flex items-center gap-3 mb-1">
          <span class="material-symbols-outlined text-primary text-2xl">hiking</span>
          <h2 class="text-xl font-bold text-forest">{{ $t('help.trekking.title') }}</h2>
        </div>
        <p class="text-slate-500 text-sm">{{ $t('help.trekking.desc') }}</p>
      </div>

      <!-- Sections -->
      <div
        v-for="(sec, i) in sections"
        :key="i"
        class="bg-white rounded-2xl border border-slate-100 shadow-sm overflow-hidden"
      >
        <div class="px-6 py-4 border-b border-slate-50 flex items-center gap-2 bg-primary/5">
          <span class="material-symbols-outlined text-primary">{{ sectionIcons[i] }}</span>
          <h3 class="font-bold text-forest">{{ sec.title }}</h3>
        </div>
        <div class="p-6 space-y-4 text-sm text-slate-700 leading-relaxed">

          <!-- Intro paragraph -->
          <p v-if="sec.intro">{{ sec.intro }}</p>

          <!-- OK items -->
          <ul v-if="sec.items?.length" class="space-y-2 ml-2">
            <li v-for="item in sec.items" :key="item" class="flex items-start gap-2">
              <span class="text-primary mt-0.5 font-bold shrink-0">✓</span>
              <span>{{ item }}</span>
            </li>
          </ul>

          <!-- Avoid items (section 3) -->
          <ul v-if="sec.avoid?.length" class="space-y-2 ml-2">
            <li v-for="item in sec.avoid" :key="item" class="flex items-start gap-2">
              <span class="text-red-400 mt-0.5 font-bold shrink-0">✗</span>
              <span>{{ item }}</span>
            </li>
          </ul>

          <!-- Warning box (section 1) -->
          <div v-if="sec.warning" class="bg-amber-50 border border-amber-200 rounded-xl p-4 text-amber-800 text-xs">
            ⚠️ {{ sec.warning }}
          </div>
        </div>
      </div>

    </article>
  </HelpLayout>
</template>

<script setup lang="ts">
const { t, tm, rt } = useI18n()

useSeoMeta({ title: () => t('help.trekking.seo_title') })

const sectionIcons = ['fitness_center', 'medical_services', 'bedtime', 'restaurant']

interface TrekkingSection {
  title: string
  intro?: string
  items?: string[]
  avoid?: string[]
  warning?: string
}

const sections = computed<TrekkingSection[]>(() => {
  const raw = tm('help.trekking.sections') as Array<{
    title: any; intro?: any; items?: any[]; avoid?: any[]; warning?: any
  }>
  return raw.map(s => ({
    title:   rt(s.title),
    intro:   s.intro   ? rt(s.intro)   : undefined,
    warning: s.warning ? rt(s.warning) : undefined,
    items:   s.items   ? (s.items as any[]).map(i => rt(i))   : undefined,
    avoid:   s.avoid   ? (s.avoid as any[]).map(i => rt(i))   : undefined,
  }))
})
</script>
