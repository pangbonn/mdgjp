<template>
  <div class="space-y-6">
    <!-- Booking card -->
    <div class="bg-white rounded-[2rem] p-6 sm:p-8 border border-slate-100 shadow-[0_20px_60px_-15px_rgba(27,51,41,0.12)]">
      <!-- Price + Rating header -->
      <div class="flex justify-between items-start mb-6">
        <div>
          <p class="text-xs font-bold text-slate-400 uppercase tracking-widest mb-1">
            {{ $t('tour_detail.sidebar_price_label') }}
          </p>
          <div class="flex items-baseline gap-1">
            <span class="text-3xl font-extrabold text-primary">฿{{ selectedPackage.price.toLocaleString() }}</span>
            <span class="text-xs text-slate-400 font-bold">/ {{ $t('tour_detail.price_per_person_label') }}</span>
          </div>
        </div>
        <div class="text-right">
          <div class="flex text-amber-500 mb-1 justify-end">
            <Star v-for="n in 5" :key="n" :size="14" class="fill-amber-500" />
          </div>
          <p class="text-xs font-bold text-slate-600">{{ rating }} ({{ reviewCount }} {{ $t('tour_detail.reviews_suffix') }})</p>
        </div>
      </div>

      <!-- Inputs -->
      <div class="space-y-4 mb-8">
        <!-- Package select -->
        <div>
          <label class="text-xs font-bold text-slate-500 mb-2 block">{{ $t('tour_detail.sidebar_package_label') }}</label>
          <select
            v-model="selectedPackageId"
            class="w-full bg-slate-50 border-none rounded-xl px-5 py-3.5 font-bold text-forest text-sm focus:ring-primary"
          >
            <option
              v-for="pkg in packages"
              :key="pkg.id"
              :value="pkg.id"
            >
              {{ pkg.name }} (฿{{ pkg.price.toLocaleString() }})
            </option>
          </select>
        </div>

        <!-- Adults / Children -->
        <div class="grid grid-cols-2 gap-3">
          <div>
            <label class="text-xs font-bold text-slate-500 mb-2 block">{{ $t('tour_detail.sidebar_adults_label') }}</label>
            <div class="flex items-center justify-between bg-slate-50 rounded-xl px-4 py-2 border border-slate-100">
              <button class="text-slate-400 hover:text-primary transition-colors" @click="adults = Math.max(1, adults - 1)">
                <Minus :size="16" />
              </button>
              <span class="font-bold">{{ adults }}</span>
              <button class="text-slate-400 hover:text-primary transition-colors" @click="adults++">
                <Plus :size="16" />
              </button>
            </div>
          </div>
          <div>
            <label class="text-xs font-bold text-slate-500 mb-2 block">{{ $t('tour_detail.sidebar_children_label') }}</label>
            <div class="flex items-center justify-between bg-slate-50 rounded-xl px-4 py-2 border border-slate-100">
              <button class="text-slate-400 hover:text-primary transition-colors" @click="children = Math.max(0, children - 1)">
                <Minus :size="16" />
              </button>
              <span class="font-bold">{{ children }}</span>
              <button class="text-slate-400 hover:text-primary transition-colors" @click="children++">
                <Plus :size="16" />
              </button>
            </div>
          </div>
        </div>
      </div>

      <!-- CTAs -->
      <div class="space-y-3 mb-8">
        <button
          class="w-full py-4 bg-primary text-white rounded-2xl font-bold text-lg hover:bg-forest transition-all shadow-xl shadow-primary/20 flex items-center justify-center gap-2"
          @click="$emit('book', { packageId: selectedPackageId, adults, children, total: totalPrice })"
        >
          {{ $t('tour_detail.sidebar_book_btn') }} — ฿{{ totalPrice.toLocaleString() }}
        </button>
        <button class="w-full py-4 border-2 border-slate-100 text-slate-600 rounded-2xl font-bold hover:border-primary hover:text-primary transition-all flex items-center justify-center gap-2">
          <MessageCircle :size="18" />
          {{ $t('tour_detail.sidebar_chat_btn') }}
        </button>
      </div>

      <!-- Trust badges -->
      <div class="flex items-center justify-between pt-6 border-t border-slate-100">
        <div class="flex flex-col items-center gap-1 opacity-60">
          <BadgeCheck :size="20" class="text-emerald-600" />
          <span class="text-[10px] font-bold">SHA Plus+</span>
        </div>
        <div class="flex flex-col items-center gap-1 opacity-60">
          <ShieldCheck :size="20" class="text-emerald-600" />
          <span class="text-[10px] font-bold">Safe Travels</span>
        </div>
        <div class="flex flex-col items-center gap-1 opacity-60">
          <Shield :size="20" class="text-emerald-600" />
          <span class="text-[10px] font-bold">100% Secure</span>
        </div>
      </div>
    </div>

    <!-- App promo card -->
    <div class="bg-forest rounded-3xl p-6 sm:p-8 text-white relative overflow-hidden">
      <div class="relative z-10">
        <h5 class="font-bold text-lg mb-2">{{ $t('tour_detail.app_promo_title') }}</h5>
        <p class="text-slate-300 text-sm mb-4 leading-relaxed">{{ $t('tour_detail.app_promo_desc') }}</p>
        <button class="bg-white text-forest px-6 py-2 rounded-full text-sm font-bold">
          {{ $t('tour_detail.app_promo_btn') }}
        </button>
      </div>
      <Download :size="144" class="absolute -right-4 -bottom-4 text-white/5 select-none" />
    </div>
  </div>
</template>

<script setup lang="ts">
import { Star, Minus, Plus, MessageCircle, BadgeCheck, ShieldCheck, Shield, Download } from 'lucide-vue-next'
import type { TourPackage } from './PackageTable.vue'

const props = defineProps<{
  packages: TourPackage[]
  rating: number
  reviewCount: number
}>()

defineEmits<{
  book: [payload: { packageId: string; adults: number; children: number; total: number }]
}>()

const selectedPackageId = ref(props.packages.find(p => p.recommended)?.id ?? props.packages[0]?.id)
const adults = ref(2)
const children = ref(0)

const selectedPackage = computed(
  () => props.packages.find(p => p.id === selectedPackageId.value) ?? props.packages[0]
)

const totalPrice = computed(
  () => selectedPackage.value.price * (adults.value + children.value)
)
</script>
