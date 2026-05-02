<template>
  <section class="max-w-7xl mx-auto px-6 py-24">
    <div class="bg-primary rounded-[3rem] p-12 md:p-24 text-center text-white relative overflow-hidden shadow-2xl">
      <div class="absolute inset-0 opacity-10 pointer-events-none flex items-start justify-center overflow-hidden">
        <span class="material-symbols-outlined" style="font-size:400px; line-height:1">landscape</span>
      </div>

      <div class="relative z-10">
        <h2 class="text-4xl md:text-6xl font-extrabold mb-8 leading-tight">
          {{ $t('cta.title') }}
        </h2>
        <p class="text-xl opacity-80 mb-12 max-w-2xl mx-auto">
          {{ $t('cta.description') }}
        </p>

        <div class="flex flex-col sm:flex-row gap-6 justify-center">
          <NuxtLink
            to="/tours"
            class="bg-white text-primary px-12 py-5 rounded-2xl font-bold text-xl hover:bg-mist transition-all shadow-xl"
          >
            {{ $t('cta.book_now') }}
          </NuxtLink>
          <a
            :href="lineUrl || 'https://line.me'"
            target="_blank"
            rel="noopener"
            class="bg-forest/50 backdrop-blur-md border border-white/20 px-12 py-5 rounded-2xl font-bold text-xl hover:bg-forest transition-all flex items-center justify-center gap-2"
          >
            <span class="material-symbols-outlined">chat</span>
            {{ $t('cta.line') }}
          </a>
        </div>

        <div class="mt-16 pt-12 border-t border-white/10 flex flex-col items-center gap-6">
          <p class="font-bold text-sm uppercase tracking-widest opacity-60">
            {{ $t('cta.newsletter_label') }}
          </p>
          <div class="flex w-full max-w-md bg-white p-1.5 rounded-2xl">
            <input
              v-model="newsletterEmail"
              class="flex-1 border-none bg-transparent text-slate-900 px-4 py-3 focus:ring-0 text-sm"
              :placeholder="$t('cta.newsletter_placeholder')"
              type="email"
            />
            <button
              class="bg-earth text-white font-bold px-8 py-3 rounded-xl hover:bg-primary transition-all"
              @click="subscribeNewsletter"
            >
              {{ $t('cta.newsletter_cta') }}
            </button>
          </div>
        </div>
      </div>
    </div>
  </section>
</template>

<script setup lang="ts">
const { t } = useI18n()
const newsletterEmail = ref('')

function subscribeNewsletter() {
  if (!newsletterEmail.value) return
  alert(t('cta.newsletter_success', { email: newsletterEmail.value }))
  newsletterEmail.value = ''
}

const { lineUrl, fetch: fetchSettings } = useCompanySettings()
onMounted(fetchSettings)
</script>
