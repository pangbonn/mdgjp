<template>
  <HelpLayout>
    <article class="space-y-6">

      <div class="bg-white rounded-2xl border border-slate-100 shadow-sm p-6">
        <div class="flex items-center gap-3 mb-1">
          <span class="material-symbols-outlined text-primary text-2xl">health_and_safety</span>
          <h2 class="text-xl font-bold text-forest">{{ $t('help.insurance.title') }}</h2>
        </div>
        <p class="text-slate-500 text-sm">{{ $t('help.insurance.desc') }}</p>
      </div>

      <!-- Coverage included -->
      <div class="bg-white rounded-2xl border border-slate-100 shadow-sm overflow-hidden">
        <div class="px-6 py-4 border-b border-slate-50 bg-primary/5">
          <h3 class="font-bold text-forest text-sm flex items-center gap-2">
            <span class="material-symbols-outlined text-primary">verified_user</span>
            {{ $t('help.insurance.coverage_title') }}
          </h3>
        </div>
        <div class="p-6">
          <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
            <div
              v-for="(cov, i) in coverages"
              :key="i"
              class="flex items-start gap-3 p-4 rounded-xl border border-green-100 bg-green-50"
            >
              <span class="material-symbols-outlined text-leaf text-xl shrink-0">{{ coverageIcons[i] }}</span>
              <div>
                <p class="font-bold text-forest text-sm">{{ cov.title }}</p>
                <p class="text-xs text-slate-500 mt-0.5">{{ cov.detail }}</p>
                <p class="text-sm font-bold text-leaf mt-1">{{ cov.amount }}</p>
              </div>
            </div>
          </div>
        </div>
      </div>

      <!-- Exclusions -->
      <div class="bg-white rounded-2xl border border-slate-100 shadow-sm overflow-hidden">
        <div class="px-6 py-4 border-b border-slate-50 bg-red-50">
          <h3 class="font-bold text-forest text-sm flex items-center gap-2">
            <span class="material-symbols-outlined text-red-500">block</span>
            {{ $t('help.insurance.exclusion_title') }}
          </h3>
        </div>
        <div class="p-6 space-y-2 text-sm text-slate-700">
          <div v-for="exc in exclusions" :key="exc" class="flex items-start gap-2">
            <span class="text-red-400 font-bold mt-0.5 shrink-0">✗</span>
            <span>{{ exc }}</span>
          </div>
        </div>
      </div>

      <!-- How to claim -->
      <div class="bg-white rounded-2xl border border-slate-100 shadow-sm overflow-hidden">
        <div class="px-6 py-4 border-b border-slate-50 bg-primary/5">
          <h3 class="font-bold text-forest text-sm flex items-center gap-2">
            <span class="material-symbols-outlined text-primary">assignment_turned_in</span>
            {{ $t('help.insurance.claim_title') }}
          </h3>
        </div>
        <div class="p-6">
          <ol class="space-y-4">
            <li v-for="(step, i) in claimSteps" :key="i" class="flex gap-3 text-sm text-slate-700">
              <span class="w-6 h-6 rounded-full bg-primary text-white text-xs font-bold flex items-center justify-center shrink-0">{{ i + 1 }}</span>
              <div>
                <p class="font-bold">{{ step.title }}</p>
                <p class="text-slate-500 mt-0.5">{{ step.body }}</p>
              </div>
            </li>
          </ol>
        </div>
      </div>

      <!-- Upgrade -->
      <div class="bg-earth/10 border border-earth/30 rounded-2xl p-5 text-sm">
        <div class="flex items-start gap-3">
          <span class="material-symbols-outlined text-earth text-xl shrink-0">upgrade</span>
          <div>
            <p class="font-bold text-earth">{{ $t('help.insurance.upgrade_title') }}</p>
            <p class="text-slate-600 mt-1">{{ $t('help.insurance.upgrade_body') }}</p>
            <a href="tel:0812345678" class="inline-flex items-center gap-1 mt-2 text-earth font-bold hover:underline">
              <span class="material-symbols-outlined text-base">call</span>
              {{ $t('help.insurance.upgrade_cta') }}
            </a>
          </div>
        </div>
      </div>

    </article>
  </HelpLayout>
</template>

<script setup lang="ts">
const { t, tm, rt } = useI18n()

useSeoMeta({ title: () => t('help.insurance.seo_title') })

const coverageIcons = ['local_hospital', 'flight_takeoff', 'personal_injury', 'luggage']

interface Coverage  { title: string; detail: string; amount: string }
interface ClaimStep { title: string; body: string }

const coverages = computed<Coverage[]>(() =>
  (tm('help.insurance.coverages') as Array<{ title: any; detail: any; amount: any }>)
    .map(c => ({ title: rt(c.title), detail: rt(c.detail), amount: rt(c.amount) }))
)

const exclusions = computed<string[]>(() =>
  (tm('help.insurance.exclusions') as any[]).map(e => rt(e))
)

const claimSteps = computed<ClaimStep[]>(() =>
  (tm('help.insurance.claim_steps') as Array<{ title: any; body: any }>)
    .map(s => ({ title: rt(s.title), body: rt(s.body) }))
)
</script>
