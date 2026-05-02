<template>
  <div class="bg-white border-b border-slate-100 px-4 py-3">
    <div class="max-w-5xl mx-auto">
      <!-- Progress % + Message -->
      <div class="flex items-center justify-between mb-2">
        <span class="text-sm font-bold text-primary">{{ progressPercent }}% เสร็จแล้ว</span>
        <span class="text-sm text-slate-500 font-medium">{{ progressMessage }}</span>
      </div>

      <!-- Progress Bar -->
      <div class="w-full bg-slate-100 rounded-full h-2 overflow-hidden">
        <div
          class="h-full bg-primary rounded-full transition-all duration-700 ease-out"
          :style="{ width: progressPercent + '%' }"
        />
      </div>

      <!-- Step dots (desktop) -->
      <div class="hidden sm:flex justify-between mt-2 text-xs text-slate-400">
        <span :class="step >= 1 ? 'text-primary font-semibold' : ''">ยืนยันการจอง</span>
        <span :class="step >= 2 ? 'text-primary font-semibold' : ''">ผู้โดยสาร</span>
        <span :class="step >= 3 ? 'text-primary font-semibold' : ''">อุปกรณ์</span>
        <span :class="step >= 4 ? 'text-primary font-semibold' : ''">บัญชีคืนเงิน</span>
        <span :class="step >= 5 ? 'text-primary font-semibold' : ''">สรุปและยืนยัน</span>
        <span :class="step >= 6 ? 'text-primary font-semibold' : ''">ชำระเงิน</span>
      </div>
    </div>
  </div>
</template>

<script setup lang="ts">
import type { BookingStep } from '~/types/booking'

const props = defineProps<{ step: BookingStep }>()

const progressMap: Record<BookingStep, number> = { 1: 17, 2: 34, 3: 51, 4: 68, 5: 85, 6: 100 }
const messageMap: Record<BookingStep, string> = {
  1: 'เริ่มต้นแล้ว!',
  2: 'กำลังดีมาก!',
  3: 'เกือบถึงแล้ว!',
  4: 'ใกล้เสร็จแล้ว!',
  5: 'เกือบเสร็จแล้ว!',
  6: 'ชำระเงินเพื่อรับที่นั่ง!',
}

const progressPercent = computed(() => progressMap[props.step])
const progressMessage  = computed(() => messageMap[props.step])
</script>
