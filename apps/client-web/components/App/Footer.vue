<template>
  <footer class="bg-forest text-slate-400 py-16 border-t border-white/5">
    <div class="max-w-7xl mx-auto px-6 grid grid-cols-1 md:grid-cols-4 gap-12 mb-16">
      <!-- Brand -->
      <div class="col-span-1">
        <div class="flex items-center gap-2 mb-6">
          <img
            v-if="logoUrl"
            :src="logoUrl"
            alt="logo"
            class="h-8 w-auto object-contain brightness-0 invert"
          />
          <template v-else>
            <div class="text-leaf size-6">
              <svg fill="none" viewBox="0 0 48 48" xmlns="http://www.w3.org/2000/svg">
                <path d="M24 4L4 44H44L24 4Z" fill="currentColor" />
              </svg>
            </div>
            <span class="text-xl font-bold text-white">{{ company.company_name || 'Marda Tour' }}</span>
          </template>
        </div>
        <p class="text-sm leading-relaxed mb-6">{{ $t('footer.brand_desc') }}</p>

        <!-- Social links -->
        <div class="flex gap-4 flex-wrap">
          <a
            v-if="lineUrl"
            :href="lineUrl"
            target="_blank" rel="noopener"
            class="hover:text-leaf transition-colors"
            aria-label="LINE"
          >
            <svg class="w-5 h-5 fill-current" viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg">
              <path d="M12 2C6.477 2 2 6.09 2 11.139c0 2.534 1.137 4.81 2.965 6.457L4.2 21.08a.5.5 0 0 0 .683.575l4.066-1.896A11.03 11.03 0 0 0 12 20.278c5.523 0 10-4.09 10-9.139C22 6.09 17.523 2 12 2zm-3.5 12.5h-1a.5.5 0 0 1-.5-.5V9.5a.5.5 0 0 1 .5-.5h1a.5.5 0 0 1 .5.5V14a.5.5 0 0 1-.5.5zm7.5 0h-1.25l-2.5-3.25V14a.5.5 0 0 1-.5.5h-1a.5.5 0 0 1-.5-.5V9.5a.5.5 0 0 1 .5-.5h1.25L14.5 12.3V9.5a.5.5 0 0 1 .5-.5h1a.5.5 0 0 1 .5.5V14a.5.5 0 0 1-.5.5z"/>
            </svg>
          </a>
          <a
            v-if="facebookUrl"
            :href="facebookUrl"
            target="_blank" rel="noopener"
            class="hover:text-leaf transition-colors"
            aria-label="Facebook"
          >
            <svg class="w-5 h-5 fill-current" viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg">
              <path d="M24 12.073C24 5.404 18.627 0 12 0S0 5.404 0 12.073c0 6.027 4.388 11.023 10.125 11.927v-8.437H7.078v-3.49h3.047V9.41c0-3.025 1.792-4.697 4.532-4.697 1.313 0 2.686.235 2.686.235v2.97h-1.513c-1.491 0-1.956.93-1.956 1.884v2.25h3.328l-.532 3.49h-2.796v8.437C19.612 23.096 24 18.1 24 12.073z"/>
            </svg>
          </a>
          <a
            v-if="tiktokUrl"
            :href="tiktokUrl"
            target="_blank" rel="noopener"
            class="hover:text-leaf transition-colors"
            aria-label="TikTok"
          >
            <svg class="w-5 h-5 fill-current" viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg">
              <path d="M19.59 6.69a4.83 4.83 0 0 1-3.77-4.25V2h-3.45v13.67a2.89 2.89 0 0 1-2.88 2.5 2.89 2.89 0 0 1-2.89-2.89 2.89 2.89 0 0 1 2.89-2.89c.28 0 .54.04.79.1V9.01a6.35 6.35 0 0 0-.79-.05 6.34 6.34 0 0 0-6.34 6.34 6.34 6.34 0 0 0 6.34 6.34 6.34 6.34 0 0 0 6.33-6.34V8.73a8.18 8.18 0 0 0 4.78 1.52V6.79a4.85 4.85 0 0 1-1.01-.1z"/>
            </svg>
          </a>
          <a
            v-if="instagramUrl"
            :href="instagramUrl"
            target="_blank" rel="noopener"
            class="hover:text-leaf transition-colors"
            aria-label="Instagram"
          >
            <svg class="w-5 h-5 fill-current" viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg">
              <path d="M12 2.163c3.204 0 3.584.012 4.85.07 3.252.148 4.771 1.691 4.919 4.919.058 1.265.069 1.645.069 4.849 0 3.205-.012 3.584-.069 4.849-.149 3.225-1.664 4.771-4.919 4.919-1.266.058-1.644.07-4.85.07-3.204 0-3.584-.012-4.849-.07-3.26-.149-4.771-1.699-4.919-4.92-.058-1.265-.07-1.644-.07-4.849 0-3.204.013-3.583.07-4.849.149-3.227 1.664-4.771 4.919-4.919 1.266-.057 1.645-.069 4.849-.069zm0-2.163c-3.259 0-3.667.014-4.947.072-4.358.2-6.78 2.618-6.98 6.98-.059 1.281-.073 1.689-.073 4.948 0 3.259.014 3.668.072 4.948.2 4.358 2.618 6.78 6.98 6.98 1.281.058 1.689.072 4.948.072 3.259 0 3.668-.014 4.948-.072 4.354-.2 6.782-2.618 6.979-6.98.059-1.28.073-1.689.073-4.948 0-3.259-.014-3.667-.072-4.947-.196-4.354-2.617-6.78-6.979-6.98-1.281-.059-1.69-.073-4.949-.073zm0 5.838a6.162 6.162 0 1 0 0 12.324 6.162 6.162 0 0 0 0-12.324zM12 16a4 4 0 1 1 0-8 4 4 0 0 1 0 8zm6.406-11.845a1.44 1.44 0 1 0 0 2.881 1.44 1.44 0 0 0 0-2.881z"/>
            </svg>
          </a>
          <!-- fallback ถ้าไม่มี social เลย -->
          <span v-if="!lineUrl && !facebookUrl && !tiktokUrl && !instagramUrl" class="text-xs text-slate-600 italic">
            —
          </span>
        </div>
      </div>

      <!-- Popular Routes -->
      <div>
        <h4 class="font-bold text-white mb-6">{{ $t('footer.popular_routes_title') }}</h4>
        <ul class="space-y-3 text-sm">
          <li v-for="(route, i) in (tm('footer.popular_routes') as any[])" :key="i">
            <a class="hover:text-leaf transition-colors" href="#">{{ rt(route) }}</a>
          </li>
        </ul>
      </div>

      <!-- Help -->
      <div>
        <h4 class="font-bold text-white mb-6">{{ $t('footer.help_title') }}</h4>
        <ul class="space-y-3 text-sm">
          <li v-for="(link, i) in (tm('footer.help_links') as any[])" :key="i">
            <a class="hover:text-leaf transition-colors" href="#">{{ rt(link) }}</a>
          </li>
        </ul>
      </div>

      <!-- Trust -->
      <div>
        <h4 class="font-bold text-white mb-6">{{ $t('footer.trust_title') }}</h4>
        <div class="space-y-4">
          <div class="flex items-center gap-2 text-xs">
            <span class="material-symbols-outlined text-leaf">verified</span>
            <span>TAT License: 11/12345</span>
          </div>
          <div class="flex items-center gap-2 text-xs">
            <span class="material-symbols-outlined text-leaf">verified</span>
            <span>SHA Plus+ Certified</span>
          </div>
        </div>
      </div>
    </div>

    <!-- Bottom Bar -->
    <div class="max-w-7xl mx-auto px-6 pt-8 border-t border-white/5 flex flex-col md:flex-row justify-between items-center gap-4 text-xs font-medium">
      <p>{{ $t('footer.copyright') }}</p>
      <div class="flex gap-6">
        <a class="hover:text-white transition-colors" href="#">{{ $t('footer.privacy') }}</a>
        <a class="hover:text-white transition-colors" href="#">{{ $t('footer.terms') }}</a>
      </div>
    </div>
  </footer>
</template>

<script setup lang="ts">
const { tm, rt } = useI18n()

const { data: company, logoUrl, lineUrl, facebookUrl, tiktokUrl, instagramUrl, fetch: fetchSettings } = useCompanySettings()
onMounted(fetchSettings)
</script>
