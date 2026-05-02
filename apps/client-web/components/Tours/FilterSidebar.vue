<template>
  <aside class="w-full lg:w-72 flex-shrink-0">
    <div class="sticky top-24 space-y-0">
      <div class="bg-white p-6 rounded-2xl border border-slate-200 shadow-sm">

        <!-- Header -->
        <div class="flex items-center justify-between mb-6">
          <h3 class="font-bold text-forest flex items-center gap-2">
            <span class="material-symbols-outlined text-xl">tune</span>
            {{ $t('tours_page.filter_title') }}
          </h3>
          <button
            class="text-xs text-primary font-bold hover:underline"
            @click="$emit('clearAll')"
          >
            {{ $t('tours_page.clear_all') }}
          </button>
        </div>

        <!-- Location -->
        <div class="mb-7">
          <p class="text-xs font-bold text-slate-400 mb-4 uppercase tracking-widest">
            {{ $t('tours_page.location_label') }}
          </p>
          <div class="space-y-3">
            <label
              v-for="loc in locations"
              :key="loc"
              class="flex items-center gap-3 cursor-pointer group"
            >
              <input
                type="checkbox"
                :value="loc"
                :checked="selectedLocations.includes(loc)"
                class="rounded border-slate-300 text-primary focus:ring-primary h-4 w-4"
                @change="toggleLocation(loc)"
              />
              <span class="text-sm text-slate-600 group-hover:text-forest transition-colors">{{ loc }}</span>
            </label>
          </div>
        </div>

        <!-- Price Range -->
        <div class="mb-7">
          <p class="text-xs font-bold text-slate-400 mb-4 uppercase tracking-widest">
            {{ $t('tours_page.price_label') }}
          </p>
          <input
            type="range"
            :value="priceMax"
            min="1000"
            max="10000"
            step="500"
            class="w-full h-1.5 bg-slate-200 rounded-lg appearance-none cursor-pointer accent-primary mb-3"
            @input="$emit('update:priceMax', Number(($event.target as HTMLInputElement).value))"
          />
          <div class="flex justify-between text-xs font-bold text-slate-500">
            <span>฿1,000</span>
            <span class="text-primary font-extrabold">≤ ฿{{ priceMax.toLocaleString() }}</span>
            <span>฿10,000+</span>
          </div>
        </div>

        <!-- Duration -->
        <div>
          <p class="text-xs font-bold text-slate-400 mb-4 uppercase tracking-widest">
            {{ $t('tours_page.duration_label') }}
          </p>
          <div class="flex flex-wrap gap-2">
            <button
              v-for="opt in durationOptions"
              :key="opt.value"
              :class="selectedDuration === opt.value
                ? 'border-primary bg-primary/5 text-primary'
                : 'border-slate-200 bg-white text-slate-500 hover:border-primary hover:text-primary'"
              class="px-3 py-1.5 rounded-lg border text-xs font-bold transition-all"
              @click="$emit('update:selectedDuration', selectedDuration === opt.value ? null : opt.value)"
            >
              {{ opt.label }}
            </button>
          </div>
        </div>

      </div>
    </div>
  </aside>
</template>

<script setup lang="ts">
const props = defineProps<{
  locations: string[]
  selectedLocations: string[]
  selectedDuration: string | null
  priceMax: number
}>()

const emit = defineEmits<{
  'update:selectedLocations': [v: string[]]
  'update:selectedDuration': [v: string | null]
  'update:priceMax': [v: number]
  clearAll: []
}>()

const { t } = useI18n()

const durationOptions = computed(() => [
  { value: '1-2', label: t('tours_page.duration_1_2') },
  { value: '3-5', label: t('tours_page.duration_3_5') },
  { value: '5+',  label: t('tours_page.duration_5p') },
])

function toggleLocation(loc: string) {
  const next = props.selectedLocations.includes(loc)
    ? props.selectedLocations.filter(l => l !== loc)
    : [...props.selectedLocations, loc]
  emit('update:selectedLocations', next)
}
</script>
