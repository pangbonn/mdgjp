<script setup lang="ts">
// ============================================================
// NotificationBell.vue — Bell icon + dropdown สำหรับ AppLayout
// Staff Web — Tour Booking System
// ============================================================

import { ref, onMounted, onUnmounted } from 'vue'
import { useRouter } from 'vue-router'
import { useNotifications } from '@/composables/useNotifications'

const router = useRouter()
const { total, items, fetchCounts, subscribe } = useNotifications()

const open    = ref(false)
const bellRef = ref<HTMLElement | null>(null)

onMounted(async () => {
  await fetchCounts()
  subscribe()
  window.addEventListener('click', onWindowClick)
})

onUnmounted(() => {
  window.removeEventListener('click', onWindowClick)
})

function onWindowClick(e: MouseEvent) {
  if (bellRef.value && !bellRef.value.contains(e.target as Node)) {
    open.value = false
  }
}

function navigate(route: { name: string; query?: Record<string, string> }) {
  open.value = false
  router.push(route)
}

const typeIcon: Record<string, string> = {
  slip:    '🧾',
  booking: '📋',
  ticket:  '🎧',
}
</script>

<template>
  <div ref="bellRef" class="relative">

    <!-- Bell button -->
    <button
      class="btn btn-ghost btn-sm btn-square relative"
      :class="{ 'text-warning': total > 0 }"
      aria-label="การแจ้งเตือน"
      @click.stop="open = !open"
    >
      <svg xmlns="http://www.w3.org/2000/svg" class="h-5 w-5" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2">
        <path stroke-linecap="round" stroke-linejoin="round" d="M15 17h5l-1.405-1.405A2.032 2.032 0 0118 14.158V11a6.002 6.002 0 00-4-5.659V5a2 2 0 10-4 0v.341C7.67 6.165 6 8.388 6 11v3.159c0 .538-.214 1.055-.595 1.436L4 17h5m6 0v1a3 3 0 11-6 0v-1m6 0H9" />
      </svg>
      <!-- Badge -->
      <span
        v-if="total > 0"
        class="absolute -top-0.5 -right-0.5 min-w-[18px] h-[18px] px-1 rounded-full bg-error text-white text-[10px] font-bold flex items-center justify-center leading-none"
      >{{ total > 99 ? '99+' : total }}</span>
    </button>

    <!-- Dropdown -->
    <Transition
      enter-active-class="transition ease-out duration-100"
      enter-from-class="opacity-0 scale-95"
      enter-to-class="opacity-100 scale-100"
      leave-active-class="transition ease-in duration-75"
      leave-from-class="opacity-100 scale-100"
      leave-to-class="opacity-0 scale-95"
    >
      <div
        v-if="open"
        class="absolute right-0 top-full mt-1 w-72 bg-base-100 border border-base-200 rounded-xl shadow-xl z-50 overflow-hidden origin-top-right"
      >
        <!-- Header -->
        <div class="px-4 py-2.5 border-b border-base-200 flex items-center justify-between">
          <span class="font-semibold text-sm">การแจ้งเตือน</span>
          <span v-if="total > 0" class="badge badge-warning badge-sm">{{ total }} รายการ</span>
        </div>

        <!-- Items -->
        <div v-if="items.length" class="divide-y divide-base-200">
          <button
            v-for="item in items"
            :key="item.id"
            class="w-full flex items-start gap-3 px-4 py-3 hover:bg-base-200 transition-colors text-left"
            @click="navigate(item.route)"
          >
            <span class="text-lg shrink-0 mt-0.5">{{ typeIcon[item.type] }}</span>
            <div class="flex-1 min-w-0">
              <div class="text-sm font-medium leading-snug">{{ item.label }}</div>
              <div class="text-xs text-base-content/50 mt-0.5">{{ item.sub }}</div>
            </div>
            <svg xmlns="http://www.w3.org/2000/svg" class="h-4 w-4 text-base-content/30 shrink-0 mt-1" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2">
              <path stroke-linecap="round" stroke-linejoin="round" d="M9 5l7 7-7 7" />
            </svg>
          </button>
        </div>

        <!-- Empty -->
        <div v-else class="px-4 py-6 text-center text-base-content/40 text-sm">
          <div class="text-2xl mb-1">✓</div>
          ไม่มีงานรอดำเนินการ
        </div>
      </div>
    </Transition>

  </div>
</template>
