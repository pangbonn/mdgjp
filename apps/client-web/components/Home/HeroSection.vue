<template>
  <section class="relative w-full h-[700px] overflow-hidden">
    <!-- Background -->
    <div class="absolute inset-0 bg-cover bg-center" :style="{ backgroundImage: `url('${heroBg}')` }">
      <div class="hero-gradient absolute inset-0" />
    </div>

    <!-- Content -->
    <div class="relative max-w-7xl mx-auto px-6 h-full flex flex-col justify-center items-center text-center text-white">
      <!-- Hot Badge -->
      <div class="mb-6 flex items-center gap-2 bg-white/10 backdrop-blur-md border border-white/20 px-4 py-1.5 rounded-full">
        <span class="w-2 h-2 bg-red-500 rounded-full animate-pulse" />
        <span class="text-sm font-bold uppercase tracking-wider">{{ $t('hero.badge') }}</span>
      </div>

      <!-- Headline with highlighted word -->
      <h1 class="text-5xl md:text-7xl font-extrabold mb-6 leading-tight max-w-4xl drop-shadow-2xl">
        <i18n-t keypath="hero.headline_line1" tag="span" class="block">
          <template #forest>
            <span class="text-leaf">{{ $t('hero.headline_highlight') }}</span>
          </template>
        </i18n-t>
        <br />
        <span>{{ $t('hero.headline_line2') }}</span>
      </h1>
      <p class="text-xl md:text-2xl mb-12 opacity-90 max-w-2xl font-medium">
        {{ $t('hero.subtext') }}
      </p>

      <!-- Search Bar -->
      <div class="w-full max-w-4xl bg-white dark:bg-slate-900 p-3 rounded-3xl shadow-2xl border border-slate-200/50 flex flex-col md:flex-row gap-2">
        <!-- Destination -->
        <div class="flex-1 flex items-center gap-3 px-4 py-3">
          <span class="material-symbols-outlined text-primary">location_on</span>
          <div class="text-left w-full">
            <label class="block text-[10px] font-bold text-slate-400 uppercase">
              {{ $t('hero.search.destination_label') }}
            </label>
            <input
              v-model="search.destination"
              class="w-full bg-transparent border-none p-0 focus:ring-0 text-slate-800 dark:text-white font-semibold placeholder:text-slate-400 text-sm"
              :placeholder="$t('hero.search.destination_placeholder')"
              type="text"
            />
          </div>
        </div>

        <div class="w-px bg-slate-200 dark:bg-slate-700 hidden md:block my-2" />

        <!-- Season -->
        <div class="flex-1 flex items-center gap-3 px-4 py-3">
          <span class="material-symbols-outlined text-primary">calendar_month</span>
          <div class="text-left w-full">
            <label class="block text-[10px] font-bold text-slate-400 uppercase">
              {{ $t('hero.search.season_label') }}
            </label>
            <select
              v-model="search.seasonIdx"
              class="w-full bg-transparent border-none p-0 focus:ring-0 text-slate-800 dark:text-white font-semibold text-sm"
            >
              <option v-for="(s, i) in (tm('hero.search.seasons') as any[])" :key="i" :value="i">
                {{ rt(s) }}
              </option>
            </select>
          </div>
        </div>

        <button
          class="bg-primary hover:bg-forest text-white px-8 py-4 rounded-2xl font-bold flex items-center justify-center gap-2 transition-all shadow-lg"
          @click="handleSearch"
        >
          <span class="material-symbols-outlined">search</span>
          {{ $t('hero.search.button') }}
        </button>
      </div>
    </div>
  </section>
</template>

<script setup lang="ts">
const heroBg = 'https://lh3.googleusercontent.com/aida-public/AB6AXuApSYUmrVs6Wxx2bfaovNX0zAdFw44wNZnLv0rsroFqiNWt07BvGowOtgSL9xGgUZO_8V08NO677lc2B5aXzlfw08dZHbsh2S5Siws4hNDoUw6_7mJ7TcEYX-P3qaNaZcmvgMXqCulSnZ3HdjaYe6EGUaRYzeN5ohUHvIBtws680eJKHZfh3CER7_ZUpazKXIhwp-tyirW-amrCPJuZzIpsMV9wqen92Kng5aApreYvZWQcTUTL-zuMcUXuJ2EAv9K_gfc3FU3pr74b'

const { tm, rt } = useI18n()

const search = reactive({
  destination: '',
  seasonIdx: 0,
})

const router = useRouter()

function handleSearch() {
  const seasons = tm('hero.search.seasons') as string[]
  const levels  = tm('hero.search.levels')  as string[]
  const query: Record<string, string> = {}
  if (search.destination) query.q = search.destination
  if (search.seasonIdx > 0) query.season = String(search.seasonIdx)
  router.push({ path: '/tours', query })
}
</script>
