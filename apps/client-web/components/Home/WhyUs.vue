<template>
  <section class="bg-forest py-24 text-white">
    <div class="max-w-7xl mx-auto px-6 grid grid-cols-1 lg:grid-cols-2 gap-20 items-center">
      <!-- Text Side -->
      <div>
        <h2 class="text-4xl font-extrabold mb-8 leading-tight">
          {{ $t('why_us.title') }}
          <br /><span class="text-leaf">{{ $t('why_us.title_highlight') }}</span>
        </h2>

        <div class="space-y-8">
          <div v-for="(feature, i) in features" :key="i" class="flex gap-4">
            <span class="material-symbols-outlined text-leaf text-4xl shrink-0">{{ icons[i] }}</span>
            <div>
              <h4 class="text-xl font-bold mb-2">{{ feature.title }}</h4>
              <p class="text-slate-400 text-sm leading-relaxed">{{ feature.description }}</p>
            </div>
          </div>
        </div>
      </div>

      <!-- Image Side -->
      <div class="relative">
        <div class="aspect-square rounded-[3rem] overflow-hidden border-8 border-white/5">
          <img alt="Trek guide team" :src="guideImage" class="w-full h-full object-cover" />
        </div>
        <div class="absolute -bottom-10 -left-10 bg-white p-8 rounded-3xl shadow-2xl hidden md:block">
          <div class="flex items-center gap-4 mb-2">
            <div class="flex text-amber-500">
              <span v-for="i in 5" :key="i" class="material-symbols-outlined" style="font-size:20px">star</span>
            </div>
            <span class="text-slate-900 font-bold">4.9/5</span>
          </div>
          <p class="text-slate-500 text-xs font-bold uppercase">{{ $t('why_us.rating_label') }}</p>
        </div>
      </div>
    </div>
  </section>
</template>

<script setup lang="ts">
const { tm, rt } = useI18n()

const guideImage = 'https://lh3.googleusercontent.com/aida-public/AB6AXuA9aMOT0DEaKMJVNr3lzLAi7GhwgYM39L5984jkFFvcIxdra4lftenLkgx_y-UyqbfN8okPC_EIOpOOqoPR24ScX2S5V8SE0feFLe-ym9_6D_87pp9LcsxIQmPdLZWVQAQdFfw8uFxqojEewRMva_d6zXiHdbLwQK2OLzvfU4zukVLE6koeTq_NwZGq0wpgQk1YUWUSCkrt4XfERLeFPt_BznZ_CiXtjpnlj9Eux2rjeh3CcF2b8M-toN9B83sZSIfIhNnDc_p4fDJ8'

const icons = ['forest', 'medical_services', 'eco']

const features = computed(() =>
  (tm('why_us.features') as Array<{ title: any; description: any }>)
    .map(f => ({ title: rt(f.title), description: rt(f.description) }))
)
</script>
