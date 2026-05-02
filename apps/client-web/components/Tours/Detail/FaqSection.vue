<template>
  <section class="bg-white border-t border-slate-100 pt-16 pb-10 mt-20">
    <div class="max-w-7xl mx-auto px-4 sm:px-6">
      <div class="grid grid-cols-1 md:grid-cols-2 gap-12 sm:gap-16">
        <!-- FAQ -->
        <div>
          <h3 class="text-xl font-bold text-forest mb-8">{{ $t('tour_detail.faq_title') }}</h3>
          <div class="space-y-4">
            <details
              v-for="(faq, i) in faqs"
              :key="i"
              class="group bg-slate-50 rounded-2xl p-5 sm:p-6 cursor-pointer"
            >
              <summary class="flex items-center justify-between gap-4 font-bold text-slate-800 list-none">
                <span>{{ faq.q }}</span>
                <ChevronDown :size="20" class="group-open:rotate-180 transition-transform shrink-0" />
              </summary>
              <p class="mt-4 text-sm text-slate-500 leading-relaxed">{{ faq.a }}</p>
            </details>
          </div>
        </div>

        <!-- Cancellation Policy -->
        <div>
          <h3 class="text-xl font-bold text-forest mb-8">{{ $t('tour_detail.cancel_policy_title') }}</h3>
          <div class="bg-slate-50 rounded-3xl p-6 sm:p-8">
            <ul class="space-y-4 text-sm text-slate-600">
              <li
                v-for="(item, i) in cancelPolicy"
                :key="i"
                class="flex items-start gap-3"
              >
                <span
                  :class="{
                    'text-green-600':  item.color === 'green',
                    'text-orange-500': item.color === 'orange',
                    'text-red-500':    item.color === 'red',
                  }"
                  class="font-bold mt-0.5 shrink-0"
                >●</span>
                <span>{{ item.text }}</span>
              </li>
            </ul>
          </div>
        </div>
      </div>
    </div>
  </section>
</template>

<script setup lang="ts">
import { ChevronDown } from 'lucide-vue-next'

export interface FaqItem {
  q: string
  a: string
}

export interface CancelPolicyItem {
  color: 'green' | 'orange' | 'red'
  text: string
}

defineProps<{
  faqs: FaqItem[]
  cancelPolicy: CancelPolicyItem[]
}>()
</script>
