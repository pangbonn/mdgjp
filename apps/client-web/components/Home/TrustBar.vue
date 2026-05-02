<template>
  <section class="bg-forest py-10">
    <div class="max-w-7xl mx-auto px-6 grid grid-cols-2 md:grid-cols-4 gap-8">
      <div
        v-for="(stat, i) in stats"
        :key="i"
        class="flex items-center justify-center gap-4 text-white/90"
        :class="{ 'border-l border-white/10': i > 0 }"
      >
        <span class="material-symbols-outlined text-4xl text-leaf">{{ icons[i] }}</span>
        <div class="text-left">
          <p class="text-2xl font-bold">{{ stat.value }}</p>
          <p class="text-xs opacity-70">{{ stat.label }}</p>
        </div>
      </div>
    </div>
  </section>
</template>

<script setup lang="ts">
const { tm, rt } = useI18n()

const icons = ['group_add', 'verified', 'task_alt', 'health_and_safety']

const stats = computed(() =>
  (tm('trust.stats') as Array<{ value: any; label: any }>)
    .map(s => ({ value: rt(s.value), label: rt(s.label) }))
)
</script>
