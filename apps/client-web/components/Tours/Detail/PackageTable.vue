<template>
  <div class="overflow-hidden border border-slate-100 rounded-3xl shadow-sm mb-10">
    <table class="w-full text-left border-collapse">
      <thead>
        <tr class="bg-slate-50">
          <th class="p-4 sm:p-6 font-bold text-slate-500 text-sm sm:text-base">
            {{ $t('tour_detail.package_compare_title') }}
          </th>
          <th
            v-for="pkg in packages"
            :key="pkg.id"
            class="p-4 sm:p-6 font-bold text-center text-sm sm:text-base"
            :class="pkg.recommended ? 'text-primary' : 'text-forest'"
          >
            {{ pkg.name }}
            <span
              v-if="pkg.recommended"
              class="block text-[10px] bg-primary text-white px-2 py-0.5 rounded-full mt-1 mx-auto w-fit"
            >
              {{ $t('tour_detail.package_recommended') }}
            </span>
          </th>
        </tr>
      </thead>
      <tbody class="divide-y divide-slate-50">
        <tr v-for="feature in packages[0].features" :key="feature.label">
          <td class="p-4 sm:p-6 text-sm text-slate-600">{{ feature.label }}</td>
          <td
            v-for="pkg in packages"
            :key="pkg.id"
            class="p-4 sm:p-6 text-center"
          >
            <CheckCircle2
              v-if="pkg.features.find(f => f.label === feature.label)?.included"
              :size="20"
              class="text-green-500 mx-auto"
            />
            <span v-else class="text-slate-300 font-bold">—</span>
          </td>
        </tr>
        <!-- Price row -->
        <tr class="bg-primary/5">
          <td class="p-4 sm:p-6 font-bold text-sm sm:text-base">{{ $t('tour_detail.price_per_person_label') }}</td>
          <td
            v-for="pkg in packages"
            :key="pkg.id"
            class="p-4 sm:p-6 text-center font-bold text-lg sm:text-xl"
            :class="pkg.recommended ? 'text-primary' : 'text-forest'"
          >
            ฿{{ pkg.price.toLocaleString() }}
          </td>
        </tr>
      </tbody>
    </table>
  </div>
</template>

<script setup lang="ts">
import { CheckCircle2 } from 'lucide-vue-next'

export interface TourPackage {
  id: string
  name: string
  price: number
  recommended: boolean
  features: Array<{ label: string; included: boolean }>
}

defineProps<{
  packages: TourPackage[]
}>()
</script>
