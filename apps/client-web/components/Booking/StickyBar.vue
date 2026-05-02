<template>
  <div
    v-show="visible"
    class="fixed top-0 left-0 right-0 z-50 bg-forest shadow-lg transition-transform duration-300"
    :class="show ? 'translate-y-0' : '-translate-y-full'"
  >
    <div class="max-w-3xl mx-auto px-4 py-2.5 flex items-center justify-between gap-4">
      <!-- Left: Tour info -->
      <div class="flex items-center gap-3 min-w-0">
        <img
          v-if="tourImage"
          :src="tourImage"
          alt=""
          class="w-10 h-10 rounded-lg object-cover flex-shrink-0"
        />
        <div class="min-w-0">
          <p class="text-white font-bold text-sm truncate">{{ tourTitle }}</p>
          <p class="text-slate-300 text-xs truncate">
            {{ packageName }} · {{ dateLabel }}
            <span v-if="totalAdults > 0"> · {{ totalAdults }} คน</span>
          </p>
        </div>
      </div>

      <!-- Right: Price -->
      <div class="flex-shrink-0 text-right">
        <p class="text-white font-bold text-base">{{ formatCurrency(totalPrice) }}</p>
        <p class="text-slate-400 text-xs">ยอดรวม</p>
      </div>
    </div>
  </div>
</template>

<script setup lang="ts">
import { formatCurrency } from '~/utils/formatters'

defineProps<{
  tourTitle: string
  tourImage?: string
  packageName: string
  dateLabel: string
  totalAdults: number
  totalPrice: number
}>()

const visible = ref(false)
const show    = ref(false)
let lastScrollY = 0

function onScroll() {
  const currentY = window.scrollY
  if (currentY > 200) {
    visible.value = true
    show.value = currentY < lastScrollY  // show only on scroll UP
  } else {
    visible.value = false
    show.value = false
  }
  lastScrollY = currentY
}

onMounted(() => {
  lastScrollY = window.scrollY
  window.addEventListener('scroll', onScroll, { passive: true })
})
onUnmounted(() => window.removeEventListener('scroll', onScroll))
</script>
