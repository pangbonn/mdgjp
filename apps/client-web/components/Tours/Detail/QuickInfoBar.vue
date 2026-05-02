<template>
  <div class="bg-white border-y border-slate-100 py-5 mb-8 overflow-x-auto hide-scrollbar">
    <div class="flex items-center min-w-[600px] px-2">
      <template v-for="(item, i) in items" :key="i">
        <div class="flex flex-col items-center gap-1 flex-1">
          <component :is="item.icon" :size="20" class="text-primary" />
          <span class="text-xs font-bold text-slate-600 uppercase tracking-wide whitespace-nowrap">{{ item.value }}</span>
        </div>
        <div v-if="i < items.length - 1" class="h-10 w-px bg-slate-100 shrink-0" />
      </template>
    </div>
  </div>
</template>

<script setup lang="ts">
import { MapPin, Clock, LayoutGrid, Baby, MessageSquare, Users } from 'lucide-vue-next'

const props = defineProps<{
  location: string
  durationDays: number
  durationNights: number
  category: string
  minAge: number
  reviewCount: number
  bookingCount: string
}>()

const { t } = useI18n()

const durationLabel = computed(() =>
  props.durationNights === 0
    ? `1 ${t('tour_detail.day_label')}`
    : `${props.durationDays}${t('tour_detail.day_label')} ${props.durationNights}${t('tour_detail.night_label')}`
)

const items = computed(() => [
  { icon: MapPin,        value: props.location },
  { icon: Clock,         value: durationLabel.value },
  { icon: LayoutGrid,    value: props.category },
  { icon: Baby,          value: `${props.minAge}+ ${t('tour_detail.age_label')}` },
  { icon: MessageSquare, value: `${props.reviewCount} ${t('tour_detail.reviews_suffix')}` },
  { icon: Users,         value: t('tour_detail.bookings_count', { n: props.bookingCount }) },
])
</script>

<style scoped>
.hide-scrollbar::-webkit-scrollbar { display: none; }
.hide-scrollbar { -ms-overflow-style: none; scrollbar-width: none; }
</style>
