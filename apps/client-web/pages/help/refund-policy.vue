<template>
  <HelpLayout>
    <article class="space-y-6">

      <div class="bg-white rounded-2xl border border-slate-100 shadow-sm p-6">
        <div class="flex items-center gap-3 mb-1">
          <span class="material-symbols-outlined text-primary text-2xl">currency_exchange</span>
          <h2 class="text-xl font-bold text-forest">{{ $t('help.refund.title') }}</h2>
        </div>
        <p class="text-slate-500 text-sm">{{ $t('help.refund.desc') }}</p>
      </div>

      <!-- Refund table -->
      <div class="bg-white rounded-2xl border border-slate-100 shadow-sm overflow-hidden">
        <div class="px-6 py-4 border-b border-slate-50 bg-primary/5">
          <h3 class="font-bold text-forest text-sm flex items-center gap-2">
            <span class="material-symbols-outlined text-primary">schedule</span>
            {{ $t('help.refund.table_title') }}
          </h3>
        </div>
        <div class="p-6 space-y-3">
          <div
            v-for="(row, i) in rows"
            :key="i"
            class="flex items-center justify-between py-3 px-4 rounded-xl border"
            :class="rowMeta[i]?.bgClass"
          >
            <div>
              <p class="font-bold text-sm" :class="rowMeta[i]?.textClass">{{ row.label }}</p>
              <p v-if="row.sub" class="text-xs text-slate-500 mt-0.5">{{ row.sub }}</p>
            </div>
            <div class="text-right">
              <p class="text-lg font-bold" :class="rowMeta[i]?.textClass">{{ row.pct }}%</p>
              <p class="text-xs text-slate-500">{{ $t('help.refund.refund_back_label') }}</p>
            </div>
          </div>
        </div>
      </div>

      <!-- How to cancel -->
      <div class="bg-white rounded-2xl border border-slate-100 shadow-sm overflow-hidden">
        <div class="px-6 py-4 border-b border-slate-50 bg-primary/5">
          <h3 class="font-bold text-forest text-sm flex items-center gap-2">
            <span class="material-symbols-outlined text-primary">assignment</span>
            {{ $t('help.refund.how_title') }}
          </h3>
        </div>
        <div class="p-6">
          <ol class="space-y-4">
            <li v-for="(step, i) in steps" :key="i" class="flex gap-3 text-sm text-slate-700">
              <span class="w-6 h-6 rounded-full bg-primary text-white text-xs font-bold flex items-center justify-center shrink-0 mt-0.5">{{ i + 1 }}</span>
              <div>
                <p class="font-bold">{{ step.title }}</p>
                <p class="text-slate-500 mt-0.5">{{ step.body }}</p>
              </div>
            </li>
          </ol>
        </div>
      </div>

      <!-- Special cases -->
      <div class="bg-white rounded-2xl border border-slate-100 shadow-sm overflow-hidden">
        <div class="px-6 py-4 border-b border-slate-50 bg-amber-50">
          <h3 class="font-bold text-forest text-sm flex items-center gap-2">
            <span class="material-symbols-outlined text-amber-500">warning</span>
            {{ $t('help.refund.special_title') }}
          </h3>
        </div>
        <div class="p-6 space-y-3 text-sm text-slate-700">
          <div v-for="(sp, i) in specials" :key="i" class="flex items-start gap-2">
            <span class="font-bold mt-0.5 shrink-0" :class="sp.ok ? 'text-leaf' : 'text-red-400'">
              {{ sp.ok ? '✓' : '✗' }}
            </span>
            <span>{{ sp.text }}</span>
          </div>
        </div>
      </div>

      <!-- Contact CTA -->
      <div class="bg-forest text-white rounded-2xl p-5 flex items-center justify-between">
        <div>
          <p class="font-bold">{{ $t('help.refund.contact_cta') }}</p>
          <p class="text-white/70 text-sm mt-0.5">{{ $t('help.refund.contact_sub') }}</p>
        </div>
        <a href="tel:0812345678" class="bg-white text-forest font-bold text-sm px-5 py-2.5 rounded-xl hover:bg-mist transition">
          {{ $t('help.refund.contact_btn') }}
        </a>
      </div>

    </article>
  </HelpLayout>
</template>

<script setup lang="ts">
const { t, tm, rt } = useI18n()

useSeoMeta({ title: () => t('help.refund.seo_title') })

// Static styles (same for both languages)
const rowMeta = [
  { bgClass: 'border-green-200 bg-green-50',   textClass: 'text-green-700' },
  { bgClass: 'border-amber-200 bg-amber-50',   textClass: 'text-amber-700' },
  { bgClass: 'border-orange-200 bg-orange-50', textClass: 'text-orange-700' },
  { bgClass: 'border-red-200 bg-red-50',       textClass: 'text-red-600' },
  { bgClass: 'border-slate-200 bg-slate-50',   textClass: 'text-slate-600' },
]

interface RefundRow   { label: string; sub: string; pct: number }
interface RefundStep  { title: string; body: string }
interface RefundSpec  { ok: boolean; text: string }

const rows = computed<RefundRow[]>(() =>
  (tm('help.refund.rows') as Array<{ label: any; sub: any; pct: number }>)
    .map(r => ({ label: rt(r.label), sub: rt(r.sub), pct: r.pct }))
)

const steps = computed<RefundStep[]>(() =>
  (tm('help.refund.steps') as Array<{ title: any; body: any }>)
    .map(s => ({ title: rt(s.title), body: rt(s.body) }))
)

const specials = computed<RefundSpec[]>(() =>
  (tm('help.refund.specials') as Array<{ ok: boolean; text: any }>)
    .map(s => ({ ok: s.ok, text: rt(s.text) }))
)
</script>
