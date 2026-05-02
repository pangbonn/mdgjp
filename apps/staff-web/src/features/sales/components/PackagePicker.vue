<script setup lang="ts">
// ============================================================
// PackagePicker.vue — เลือก Tour + Package สำหรับ Walk-in Booking
// Sales Module | Staff Web — Tour Booking System
//
// Usage:
//   <PackagePicker v-model:tourId="tourId" v-model:packageId="packageId" />
// ============================================================

import { computed, watch } from 'vue'
import type { Tour, Package } from '@/stores/bookingStore'

const props = defineProps<{
  tourId:    string | null
  packageId: string | null
  tours:     Tour[]
  packages:  Package[]        // filtered by tourId (passed from parent/composable)
  loading:   boolean
  disabled?: boolean
}>()

const emit = defineEmits<{
  (e: 'update:tourId',    v: string | null): void
  (e: 'update:packageId', v: string | null): void
  (e: 'tourChange',       tourId: string):   void
}>()

// Reset package when tour changes
watch(() => props.tourId, () => {
  emit('update:packageId', null)
})

const selectedPackage = computed<Package | undefined>(
  () => props.packages.find(p => p.id === props.packageId)
)

function formatDate(iso: string) {
  return new Date(iso).toLocaleDateString('th-TH', {
    year: 'numeric', month: 'short', day: 'numeric',
  })
}

function formatPrice(n: number) {
  return n.toLocaleString('th-TH', { minimumFractionDigits: 0 })
}

function onTourChange(e: Event) {
  const val = (e.target as HTMLSelectElement).value
  emit('update:tourId', val || null)
  if (val) emit('tourChange', val)
}
</script>

<template>
  <div class="space-y-4">

    <!-- Step 1: เลือกทัวร์ -->
    <div class="form-control">
      <label class="label">
        <span class="label-text font-medium">เลือกทัวร์ <span class="text-error">*</span></span>
      </label>
      <select
        :value="tourId ?? ''"
        :disabled="disabled || loading"
        class="select select-bordered"
        @change="onTourChange"
      >
        <option value="">-- เลือกทัวร์ --</option>
        <option v-for="t in tours" :key="t.id" :value="t.id">
          {{ t.title_th }}
          <template v-if="t.duration_days"> ({{ t.duration_days }}D{{ t.duration_nights }}N)</template>
        </option>
      </select>
    </div>

    <!-- Step 2: เลือก Package -->
    <div v-if="tourId" class="form-control">
      <label class="label">
        <span class="label-text font-medium">เลือก Package / รอบเดินทาง <span class="text-error">*</span></span>
      </label>

      <div v-if="loading" class="skeleton h-12 w-full rounded-lg" />

      <div v-else-if="!packages.length" class="text-sm text-base-content/50 italic py-2">
        ไม่มี package ที่เปิดจองในขณะนี้
      </div>

      <!-- Package cards (radio-style) -->
      <div v-else class="space-y-2">
        <label
          v-for="pkg in packages"
          :key="pkg.id"
          class="flex items-start gap-3 p-3 border rounded-lg cursor-pointer transition-colors"
          :class="packageId === pkg.id
            ? 'border-primary bg-primary/5'
            : 'border-base-200 hover:border-primary/40'"
        >
          <input
            type="radio"
            :name="'pkg-' + tourId"
            :value="pkg.id"
            :checked="packageId === pkg.id"
            :disabled="disabled || pkg.available_seats === 0"
            class="radio radio-primary radio-sm mt-0.5 shrink-0"
            @change="emit('update:packageId', pkg.id)"
          />

          <div class="flex-1 min-w-0">
            <div class="flex items-center justify-between gap-2">
              <span class="font-medium text-sm">{{ pkg.name }}</span>
              <span
                class="badge badge-xs"
                :class="pkg.available_seats > 5
                  ? 'badge-success'
                  : pkg.available_seats > 0
                    ? 'badge-warning'
                    : 'badge-error'"
              >
                {{ pkg.available_seats > 0 ? `เหลือ ${pkg.available_seats} ที่` : 'เต็ม' }}
              </span>
            </div>
            <div class="text-xs text-base-content/60 mt-0.5">
              {{ formatDate(pkg.departure_date) }} → {{ formatDate(pkg.return_date) }}
            </div>
            <div class="text-xs text-base-content/70 mt-1 space-x-3">
              <span>ผู้ใหญ่ ฿{{ formatPrice(pkg.price_adult) }}</span>
              <span>เด็ก ฿{{ formatPrice(pkg.price_child) }}</span>
              <span>ทารก ฿{{ formatPrice(pkg.price_infant) }}</span>
            </div>
          </div>
        </label>
      </div>
    </div>

    <!-- Selected package summary -->
    <div
      v-if="selectedPackage"
      class="bg-base-200/50 rounded-lg p-3 text-sm space-y-1"
    >
      <div class="font-medium text-base-content/80">สรุป Package ที่เลือก</div>
      <div class="text-base-content/60 text-xs">
        {{ selectedPackage.tour_title_th }} · {{ selectedPackage.name }}
      </div>
      <div class="text-xs text-base-content/60">
        {{ formatDate(selectedPackage.departure_date) }} — {{ formatDate(selectedPackage.return_date) }}
      </div>
    </div>

  </div>
</template>
