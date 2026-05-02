<template>
  <div class="flex flex-col sm:flex-row justify-between items-center gap-4 pt-10 pb-6">
    <!-- Prev -->
    <button
      :disabled="page <= 1"
      class="w-full sm:w-auto px-7 py-3 rounded-xl border border-slate-200 text-slate-500 font-bold bg-white hover:bg-slate-50 transition-all flex items-center justify-center gap-2 shadow-sm disabled:opacity-40 disabled:cursor-not-allowed"
      @click="$emit('update:page', page - 1)"
    >
      <span class="material-symbols-outlined text-lg">chevron_left</span>
      {{ $t('tours_page.prev') }}
    </button>

    <!-- Page numbers (desktop) -->
    <div class="hidden sm:flex items-center gap-2">
      <template v-for="p in pageNumbers" :key="p">
        <span v-if="p === '...'" class="px-2 text-slate-400 font-bold select-none">…</span>
        <button
          v-else
          :class="p === page
            ? 'bg-primary text-white'
            : 'hover:bg-slate-100 text-slate-500'"
          class="w-10 h-10 rounded-lg font-bold transition-colors text-sm"
          @click="$emit('update:page', p as number)"
        >{{ p }}</button>
      </template>
    </div>

    <!-- Mobile: page X / N -->
    <p class="sm:hidden text-sm text-slate-500 font-bold">หน้า {{ page }} / {{ totalPages }}</p>

    <!-- Next -->
    <button
      :disabled="page >= totalPages"
      class="w-full sm:w-auto px-7 py-3 rounded-xl border border-slate-200 text-slate-500 font-bold bg-white hover:bg-slate-50 transition-all flex items-center justify-center gap-2 shadow-sm disabled:opacity-40 disabled:cursor-not-allowed"
      @click="$emit('update:page', page + 1)"
    >
      {{ $t('tours_page.next') }}
      <span class="material-symbols-outlined text-lg">chevron_right</span>
    </button>
  </div>
</template>

<script setup lang="ts">
const props = defineProps<{
  page: number
  totalPages: number
}>()

defineEmits<{ 'update:page': [v: number] }>()

// Generate page number array with ellipsis
const pageNumbers = computed(() => {
  const total = props.totalPages
  const current = props.page
  if (total <= 7) return Array.from({ length: total }, (_, i) => i + 1)

  const pages: (number | string)[] = [1]
  if (current > 3) pages.push('...')
  for (let i = Math.max(2, current - 1); i <= Math.min(total - 1, current + 1); i++) {
    pages.push(i)
  }
  if (current < total - 2) pages.push('...')
  pages.push(total)
  return pages
})
</script>
