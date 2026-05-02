<template>
  <div class="mb-8">
    <h3 class="text-xl font-bold text-forest mb-5 flex items-center gap-2">
      <CalendarDays :size="22" />
      {{ $t('tour_detail.select_date_label') }}
    </h3>
    <div class="flex flex-wrap gap-3">
      <button
        v-for="date in dates"
        :key="date.label"
        :class="modelValue === date.label
          ? 'border-2 border-primary bg-primary/5 text-primary'
          : 'border border-slate-200 hover:border-primary text-slate-600'"
        class="px-4 sm:px-5 py-2.5 sm:py-3 rounded-full font-bold flex items-center gap-2 transition-all text-sm sm:text-base"
        @click="$emit('update:modelValue', date.label)"
      >
        <span
          :class="{
            'bg-red-500':    date.status === 'full',
            'bg-orange-400': date.status === 'almost',
            'bg-green-500':  date.status === 'available',
          }"
          class="w-2.5 h-2.5 rounded-full shrink-0"
        />
        {{ date.label }}
      </button>
    </div>
    <!-- Legend -->
    <div class="flex flex-wrap gap-4 mt-4 text-xs text-slate-400 font-bold">
      <span class="flex items-center gap-1.5"><span class="w-2 h-2 rounded-full bg-green-500" />{{ $t('tour_detail.date_available') }}</span>
      <span class="flex items-center gap-1.5"><span class="w-2 h-2 rounded-full bg-orange-400" />{{ $t('tour_detail.date_almost_full') }}</span>
      <span class="flex items-center gap-1.5"><span class="w-2 h-2 rounded-full bg-red-500" />{{ $t('tour_detail.date_full') }}</span>
    </div>
  </div>
</template>

<script setup lang="ts">
import { CalendarDays } from 'lucide-vue-next'

export interface TourDate {
  label: string
  status: 'full' | 'almost' | 'available'
}

defineProps<{
  dates: TourDate[]
  modelValue: string
}>()

defineEmits<{ 'update:modelValue': [v: string] }>()
</script>
