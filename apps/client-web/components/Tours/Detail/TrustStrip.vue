<template>
  <div class="bg-emerald-50/50 border border-emerald-100 rounded-2xl p-5 flex flex-wrap gap-6 sm:gap-8 items-center justify-center mb-10">
    <div class="flex items-center gap-2 text-emerald-800 font-bold text-sm">
      <CheckCircle2 :size="18" class="text-emerald-600 shrink-0" />
      {{ $t('tour_detail.trust_easy_book') }}
    </div>
    <div class="flex items-center gap-2 text-emerald-800 font-bold text-sm">
      <Lock :size="18" class="text-emerald-600 shrink-0" />
      {{ $t('tour_detail.trust_secure') }}
    </div>
    <div class="flex items-center gap-2 text-emerald-800 font-bold text-sm">
      <CalendarCheck :size="18" class="text-emerald-600 shrink-0" />
      {{ $t('tour_detail.trust_cancel') }}
    </div>
  </div>
</template>

<script setup lang="ts">
import { CheckCircle2, Lock, CalendarCheck } from 'lucide-vue-next'
</script>
