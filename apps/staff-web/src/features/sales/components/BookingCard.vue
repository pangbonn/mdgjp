<script setup lang="ts">
// ============================================================
// BookingCard.vue — Card แสดงรายการจองแบบย่อ
// Sales Module | Staff Web — Tour Booking System
// ============================================================

import BookingStatusBadge from './BookingStatusBadge.vue'
import type { Booking } from '@/stores/bookingStore'

defineProps<{
  booking: Booking
}>()

defineEmits<{
  (e: 'click', id: string): void
}>()

function formatDate(iso: string | null) {
  if (!iso) return '—'
  return new Date(iso).toLocaleDateString('th-TH', {
    year: 'numeric', month: 'short', day: 'numeric',
  })
}

function formatPrice(n: number) {
  return n.toLocaleString('th-TH', { style: 'currency', currency: 'THB', minimumFractionDigits: 0 })
}
</script>

<template>
  <div
    class="card bg-base-100 border border-base-200 hover:border-primary/40 hover:shadow-md
           transition-all cursor-pointer"
    @click="$emit('click', booking.id)"
  >
    <div class="card-body p-4 gap-2">

      <!-- Header row -->
      <div class="flex items-start justify-between gap-2">
        <div class="min-w-0">
          <p class="font-semibold text-sm truncate">{{ booking.tour_title_th }}</p>
          <p class="text-xs text-base-content/50 truncate">{{ booking.package_name }}</p>
        </div>
        <BookingStatusBadge :status="booking.status" size="xs" class="shrink-0" />
      </div>

      <!-- Booking ref + traveler count -->
      <div class="flex items-center gap-3 text-xs text-base-content/60">
        <span class="font-mono">{{ booking.booking_code }}</span>
        <span>·</span>
        <span>{{ booking.num_adults + booking.num_children + booking.num_infants }} คน</span>
      </div>

      <!-- Customer name -->
      <div class="text-sm">
        <span class="text-base-content/70">ลูกค้า: </span>
        <span class="font-medium">{{ booking.customer_name ?? '—' }}</span>
      </div>

      <!-- Departure + Price -->
      <div class="flex items-end justify-between mt-1">
        <div class="text-xs text-base-content/50">
          เดินทาง {{ formatDate(booking.departure_date) }}
        </div>
        <div class="font-bold text-primary text-sm">
          {{ formatPrice(booking.total_price) }}
        </div>
      </div>

      <!-- Walk-in badge -->
      <div v-if="!!booking.created_by" class="mt-1">
        <span class="badge badge-xs badge-outline badge-info">Walk-in (Staff)</span>
      </div>

    </div>
  </div>
</template>
