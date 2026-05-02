<template>
  <section class="bg-white border-y border-slate-100 py-14">
    <div class="max-w-6xl mx-auto px-6">

      <div class="text-center mb-10">
        <p class="text-xs font-bold uppercase tracking-widest text-slate-400 mb-2">Trusted Partners</p>
        <h2 class="text-2xl font-extrabold text-forest">พันธมิตรร่วมทาง</h2>
        <p class="text-slate-400 text-sm mt-2">ร่วมมือกับองค์กรชั้นนำ เพื่อประสบการณ์ท่องเที่ยวที่ดีที่สุด</p>
      </div>

      <!-- Partner grid -->
      <div class="flex flex-wrap justify-center gap-4">
        <a
          v-for="p in partners"
          :key="p.name"
          :href="p.url"
          target="_blank"
          rel="noopener noreferrer"
          class="group flex flex-col items-center justify-center gap-2 rounded-2xl border border-slate-100 bg-slate-50 hover:bg-white hover:border-primary/30 hover:shadow-md transition-all duration-300 p-5 text-center w-36"
        >
          <!-- Logo image ถ้ามี ไม่งั้นใช้ abbr icon -->
          <div class="h-10 flex items-center justify-center transition-transform group-hover:scale-110 shrink-0">
            <img
              v-if="p.logo_url"
              :src="p.logo_url"
              :alt="p.name"
              class="h-10 w-auto object-contain"
              @error="(e) => { (e.target as HTMLImageElement).style.display='none'; (e.target as HTMLImageElement).nextElementSibling?.removeAttribute('style') }"
            />
            <div
              v-if="p.logo_url"
              class="w-10 h-10 rounded-xl items-center justify-center text-lg font-black text-white hidden"
              :style="{ backgroundColor: p.color }"
            >{{ p.abbr }}</div>
            <div
              v-else
              class="w-10 h-10 rounded-xl flex items-center justify-center text-lg font-black text-white"
              :style="{ backgroundColor: p.color }"
            >{{ p.abbr }}</div>
          </div>
          <div>
            <p class="text-xs font-bold text-forest leading-tight">{{ p.name }}</p>
            <p class="text-[10px] text-slate-400 mt-0.5">{{ p.tag }}</p>
          </div>
        </a>
      </div>

      <p class="text-center text-xs text-slate-400 mt-8">
        สนใจเป็นพันธมิตรกับ Marda Tour?
        <a href="mailto:info@mardatour.com" class="text-primary font-semibold hover:underline ml-1">ติดต่อเราได้เลย →</a>
      </p>

    </div>
  </section>
</template>

<script setup lang="ts">
import { useSupabase } from '~/composables/useSupabase'

interface Partner {
  id: string
  name: string
  abbr: string
  color: string
  tag: string
  url: string
  logo_url: string | null
}

const supabase = useSupabase()
const partners = ref<Partner[]>([])

const { data } = await useAsyncData('partners', async () => {
  const { data } = await supabase
    .from('partners')
    .select('id, name, abbr, color, tag, url, logo_url')
    .eq('is_active', true)
    .order('sort_order', { ascending: true })
  return data ?? []
})

partners.value = data.value ?? []
</script>
