<template>
  <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
    <!-- Result count -->
    <p class="text-sm font-bold text-slate-500">
      {{ $t('tours_page.result_count', { n: count }) }}
    </p>

    <div class="flex items-center gap-3">
      <!-- Grid / List Toggle (desktop only — mobile always uses grid) -->
      <div class="hidden sm:flex bg-white border border-slate-200 rounded-lg overflow-hidden shadow-sm">
        <button
          :class="viewMode === 'grid' ? 'bg-primary text-white' : 'text-slate-400 hover:text-primary'"
          class="p-2 transition-colors flex items-center justify-center"
          @click="$emit('update:viewMode', 'grid')"
        >
          <span class="material-symbols-outlined text-xl">grid_view</span>
        </button>
        <div class="w-px bg-slate-200" />
        <button
          :class="viewMode === 'list' ? 'bg-primary text-white' : 'text-slate-400 hover:text-primary'"
          class="p-2 transition-colors flex items-center justify-center"
          @click="$emit('update:viewMode', 'list')"
        >
          <span class="material-symbols-outlined text-xl">view_list</span>
        </button>
      </div>

      <!-- Sort -->
      <div class="flex items-center gap-2">
        <span class="text-sm text-slate-500 font-bold hidden sm:inline">{{ $t('tours_page.sort_label') }}</span>
        <select
          :value="sort"
          class="text-sm font-bold border-slate-200 rounded-lg bg-white focus:ring-primary focus:border-primary py-1.5 pr-8 pl-3"
          @change="$emit('update:sort', ($event.target as HTMLSelectElement).value)"
        >
          <option value="popular">{{ $t('tours_page.sort_popular') }}</option>
          <option value="price_asc">{{ $t('tours_page.sort_price_asc') }}</option>
          <option value="price_desc">{{ $t('tours_page.sort_price_desc') }}</option>
          <option value="rating">{{ $t('tours_page.sort_rating') }}</option>
          <option value="newest">{{ $t('tours_page.sort_newest') }}</option>
        </select>
      </div>
    </div>
  </div>
</template>

<script setup lang="ts">
defineProps<{
  count: number
  sort: string
  viewMode: 'grid' | 'list'
}>()

defineEmits<{
  'update:sort': [v: string]
  'update:viewMode': [v: 'grid' | 'list']
}>()
</script>
