<template>
  <div class="bg-slate-50 border-2 border-dashed border-slate-200 rounded-3xl p-6 sm:p-8 text-center">
    <h4 class="font-bold text-lg text-slate-700 mb-2">{{ $t('tour_detail.tentative_title') }}</h4>
    <p class="text-sm text-slate-500 mb-6">{{ $t('tour_detail.tentative_desc', { month }) }}</p>

    <!-- Progress bar -->
    <div class="max-w-md mx-auto mb-6">
      <div class="flex justify-between text-xs font-bold text-slate-400 mb-2">
        <span>{{ $t('tour_detail.tentative_interested', { n: interestedCount }) }}</span>
        <span>{{ $t('tour_detail.tentative_need', { n: neededCount }) }}</span>
      </div>
      <div class="h-3 bg-slate-200 rounded-full overflow-hidden">
        <div
          class="h-full bg-earth rounded-full transition-all"
          :style="{ width: `${Math.min(100, Math.round(interestedCount / (interestedCount + neededCount) * 100))}%` }"
        />
      </div>
    </div>

    <!-- Email form -->
    <form class="flex flex-col sm:flex-row gap-3 max-w-lg mx-auto" @submit.prevent="handleSubmit">
      <input
        v-model="email"
        type="email"
        :placeholder="$t('tour_detail.tentative_email_placeholder')"
        class="flex-1 rounded-2xl border-slate-200 focus:ring-primary focus:border-primary px-5 sm:px-6 py-3 sm:py-4 text-sm"
        required
      />
      <button
        type="submit"
        class="bg-earth text-white px-6 sm:px-8 py-3 sm:py-4 rounded-2xl font-bold hover:bg-forest transition-all text-sm whitespace-nowrap"
      >
        {{ $t('tour_detail.tentative_notify_btn') }}
      </button>
    </form>
  </div>
</template>

<script setup lang="ts">
defineProps<{
  month: string
  interestedCount: number
  neededCount: number
}>()

const email = ref('')

function handleSubmit() {
  // TODO: submit interest via Supabase
  email.value = ''
}
</script>
