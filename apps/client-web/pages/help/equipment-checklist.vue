<template>
  <HelpLayout>
    <article class="space-y-6">

      <div class="bg-white rounded-2xl border border-slate-100 shadow-sm p-6">
        <div class="flex items-center gap-3 mb-1">
          <span class="material-symbols-outlined text-primary text-2xl">checklist</span>
          <h2 class="text-xl font-bold text-forest">{{ $t('help.equipment.title') }}</h2>
        </div>
        <p class="text-slate-500 text-sm">{{ $t('help.equipment.desc') }}</p>
      </div>

      <!-- Equipment groups -->
      <div
        v-for="(group, gi) in groups"
        :key="gi"
        class="bg-white rounded-2xl border border-slate-100 shadow-sm overflow-hidden"
      >
        <div class="px-6 py-4 border-b border-slate-50 flex items-center gap-2" :class="groupMeta[gi]?.bgClass">
          <span class="material-symbols-outlined" :class="groupMeta[gi]?.iconClass">{{ groupMeta[gi]?.icon }}</span>
          <h3 class="font-bold text-forest text-sm">{{ group.title }}</h3>
          <span class="ml-auto text-xs text-slate-400">
            {{ $t('help.equipment.items_count', { n: group.items.length }) }}
          </span>
        </div>
        <div class="p-5">
          <div class="grid grid-cols-1 sm:grid-cols-2 gap-2">
            <div
              v-for="(item, ii) in group.items"
              :key="ii"
              class="flex items-start gap-2.5 py-2 px-3 rounded-xl hover:bg-mist transition group cursor-default"
            >
              <div class="w-5 h-5 rounded border-2 border-slate-300 group-hover:border-primary mt-0.5 shrink-0 transition" />
              <div>
                <p class="text-sm font-medium text-slate-700">{{ item.name }}</p>
                <p v-if="item.note" class="text-xs text-slate-400">{{ item.note }}</p>
              </div>
              <span v-if="groupMeta[gi]?.required[ii]" class="ml-auto text-xs text-red-500 font-bold shrink-0">
                {{ $t('help.equipment.required_label') }}
              </span>
            </div>
          </div>
        </div>
      </div>

      <!-- Tips -->
      <div class="bg-green-50 border border-green-200 rounded-2xl p-5 text-sm text-green-800">
        <p class="font-bold mb-2">💡 {{ $t('help.equipment.tips_title') }}</p>
        <ul class="space-y-1.5 ml-2">
          <li v-for="tip in tips" :key="tip">• {{ tip }}</li>
        </ul>
      </div>

    </article>
  </HelpLayout>
</template>

<script setup lang="ts">
const { t, tm, rt } = useI18n()

useSeoMeta({ title: () => t('help.equipment.seo_title') })

// Static metadata (icons, required flags) — same for both languages
const groupMeta = [
  { icon: 'checkroom',  bgClass: 'bg-blue-50',   iconClass: 'text-blue-500',   required: [true, true, true, true, false, true, false, false] },
  { icon: 'backpack',   bgClass: 'bg-amber-50',  iconClass: 'text-amber-500',  required: [true, false, true, false, true, false] },
  { icon: 'emergency',  bgClass: 'bg-red-50',    iconClass: 'text-red-500',    required: [true, true, true, false, false, false] },
  { icon: 'water_drop', bgClass: 'bg-green-50',  iconClass: 'text-green-500',  required: [true, false, false, false] },
  { icon: 'soap',       bgClass: 'bg-purple-50', iconClass: 'text-purple-500', required: [true, true, false, false, true, false] },
]

interface EquipItem { name: string; note: string }
interface EquipGroup { title: string; items: EquipItem[] }

const groups = computed<EquipGroup[]>(() => {
  const raw = tm('help.equipment.groups') as Array<{ title: any; items: Array<{ name: any; note: any }> }>
  return raw.map(g => ({
    title: rt(g.title),
    items: g.items.map(it => ({ name: rt(it.name), note: rt(it.note) })),
  }))
})

const tips = computed<string[]>(() => {
  return (tm('help.equipment.tips') as any[]).map(t => rt(t))
})
</script>
