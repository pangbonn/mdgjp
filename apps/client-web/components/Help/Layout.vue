<template>
  <div class="min-h-screen bg-background-light">

    <!-- ─── Header ───────────────────────────────────────────────────────── -->
    <div class="bg-forest text-white py-12 px-4">
      <div class="max-w-5xl mx-auto">
        <div class="flex items-center gap-2 text-white/50 text-sm mb-3">
          <NuxtLink to="/" class="hover:text-white transition">{{ $t('help.breadcrumb') }}</NuxtLink>
          <span>/</span>
          <span class="text-white">{{ $t('help.header_title') }}</span>
        </div>
        <h1 class="text-3xl font-bold">{{ $t('help.header_title') }}</h1>
        <p class="text-white/60 mt-1">{{ $t('help.header_desc') }}</p>
      </div>
    </div>

    <!-- ─── Content ──────────────────────────────────────────────────────── -->
    <div class="max-w-5xl mx-auto px-4 py-10 flex gap-8 items-start">

      <!-- ══ Sidebar ═══════════════════════════════════════════════════════ -->
      <aside class="w-60 shrink-0 hidden md:block sticky top-24">
        <nav class="bg-white rounded-2xl border border-slate-100 shadow-sm overflow-hidden">
          <NuxtLink
            v-for="item in menuItems"
            :key="item.path"
            :to="item.path"
            class="flex items-center gap-3 px-4 py-3.5 text-sm font-medium border-b border-slate-50 last:border-0 transition"
            :class="$route.path === item.path
              ? 'text-primary bg-primary/5 border-l-2 border-l-primary'
              : 'text-slate-600 hover:bg-mist'"
          >
            <span class="material-symbols-outlined text-base">{{ item.icon }}</span>
            {{ $t(item.labelKey) }}
          </NuxtLink>
        </nav>

        <!-- Contact card -->
        <div class="bg-white rounded-2xl border border-slate-100 shadow-sm p-5 mt-4 space-y-3">
          <p class="text-xs font-bold text-forest">{{ $t('help.contact_title') }}</p>
          <a href="tel:0812345678" class="flex items-center gap-2 text-sm text-slate-600 hover:text-primary transition">
            <span class="material-symbols-outlined text-base text-primary">call</span>
            081-234-5678
          </a>
          <div class="flex items-center gap-2 text-sm text-slate-600">
            <span class="material-symbols-outlined text-base text-green-500">chat</span>
            LINE: @mardatour
          </div>
          <p class="text-xs text-slate-400">{{ $t('help.contact_hours') }}</p>
        </div>
      </aside>

      <!-- ══ Main slot ══════════════════════════════════════════════════════ -->
      <main class="flex-1 min-w-0">
        <!-- Mobile: menu chips -->
        <div class="md:hidden flex flex-wrap gap-2 mb-6">
          <NuxtLink
            v-for="item in menuItems"
            :key="item.path"
            :to="item.path"
            class="flex items-center gap-1.5 px-3 py-2 rounded-xl text-xs font-medium border transition"
            :class="$route.path === item.path
              ? 'border-primary text-primary bg-primary/5'
              : 'border-slate-200 text-slate-600 hover:border-primary/40'"
          >
            <span class="material-symbols-outlined text-sm">{{ item.icon }}</span>
            {{ $t(item.labelKey) }}
          </NuxtLink>
        </div>
        <slot />
      </main>
    </div>
  </div>
</template>

<script setup lang="ts">
const menuItems = [
  { path: '/help/trekking-preparation', labelKey: 'help.menu.trekking_preparation', icon: 'hiking' },
  { path: '/help/equipment-checklist',  labelKey: 'help.menu.equipment_checklist',  icon: 'checklist' },
  { path: '/help/refund-policy',        labelKey: 'help.menu.refund_policy',         icon: 'currency_exchange' },
  { path: '/help/travel-insurance',     labelKey: 'help.menu.travel_insurance',      icon: 'health_and_safety' },
]
</script>
