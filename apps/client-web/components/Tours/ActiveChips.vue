<template>
  <div v-if="chips.length > 0" class="flex flex-wrap items-center gap-2">
    <span class="text-xs text-slate-400 font-bold uppercase tracking-wider">
      {{ $t('tours_page.active_filters_label') }}
    </span>
    <div
      v-for="chip in chips"
      :key="`${chip.key}-${chip.value}`"
      class="flex items-center gap-1.5 bg-white border border-slate-200 text-slate-600 px-3 py-1 rounded-full text-xs font-bold shadow-sm"
    >
      {{ chip.label }}
      <button
        class="material-symbols-outlined text-sm hover:text-red-500 transition-colors leading-none"
        @click="$emit('remove', chip.key, chip.value)"
      >close</button>
    </div>
    <button
      class="text-xs text-primary font-bold hover:underline ml-1"
      @click="$emit('clearAll')"
    >
      {{ $t('tours_page.clear_all') }}
    </button>
  </div>
</template>

<script setup lang="ts">
export interface FilterChip {
  key: string
  value: string
  label: string
}

defineProps<{ chips: FilterChip[] }>()
defineEmits<{
  remove: [key: string, value: string]
  clearAll: []
}>()
</script>
