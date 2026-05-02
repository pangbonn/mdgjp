<template>
  <header class="sticky top-0 z-50 bg-white/95 backdrop-blur-md border-b border-slate-200 dark:border-slate-800 px-6 md:px-20 py-4">
    <div class="max-w-7xl mx-auto flex items-center justify-between">
      <!-- Logo -->
      <NuxtLink to="/" class="flex items-center gap-2">
        <img
          v-if="logoUrl"
          :src="logoUrl"
          alt="logo"
          class="h-9 w-auto object-contain"
        />
        <template v-else>
          <div class="text-primary size-8">
            <svg fill="none" viewBox="0 0 48 48" xmlns="http://www.w3.org/2000/svg">
              <path d="M24 4L4 44H44L24 4Z" fill="currentColor" opacity="0.2" />
              <path d="M24 12L12 36H36L24 12Z" fill="currentColor" />
            </svg>
          </div>
          <span class="text-2xl font-bold tracking-tight text-forest">{{ company.company_name || 'Marda Tour' }}</span>
        </template>
      </NuxtLink>

      <!-- Desktop Nav -->
      <nav class="hidden lg:flex items-center gap-8">
        <NuxtLink to="/tours" class="text-sm font-semibold hover:text-leaf transition-colors">{{ $t('nav.all_tours') }}</NuxtLink>
        <NuxtLink to="/help"  class="text-sm font-semibold hover:text-leaf transition-colors">{{ $t('nav.help') }}</NuxtLink>
        <NuxtLink to="/about" class="text-sm font-semibold hover:text-leaf transition-colors">{{ $t('nav.about') }}</NuxtLink>
      </nav>

      <!-- Actions -->
      <div class="flex items-center gap-3">
        <!-- Language Switcher -->
        <div class="flex items-center gap-1 text-sm font-bold border border-slate-200 dark:border-slate-700 rounded-lg overflow-hidden">
          <NuxtLink
            :to="switchLocalePath('th')"
            class="px-2.5 py-1.5 transition-colors"
            :class="locale === 'th' ? 'bg-primary text-white' : 'hover:bg-slate-100 dark:hover:bg-slate-800 text-slate-500'"
          >TH</NuxtLink>
          <NuxtLink
            :to="switchLocalePath('en')"
            class="px-2.5 py-1.5 transition-colors"
            :class="locale === 'en' ? 'bg-primary text-white' : 'hover:bg-slate-100 dark:hover:bg-slate-800 text-slate-500'"
          >EN</NuxtLink>
        </div>

        <!-- Desktop only: Login / Account -->
        <NuxtLink
          v-if="isLoggedIn"
          to="/account/profile"
          class="hidden lg:flex items-center gap-1.5 text-sm font-bold px-4 py-2 rounded-lg bg-slate-100 dark:bg-slate-800 hover:bg-slate-200 dark:hover:bg-slate-700 transition-colors"
        >
          <img
            v-if="userAvatar"
            :src="userAvatar"
            class="w-5 h-5 rounded-full object-cover"
            referrerpolicy="no-referrer"
          />
          <UserCircle v-else class="w-4 h-4" />
          {{ $t('nav.my_account') }}
        </NuxtLink>
        <button
          v-else
          class="hidden lg:flex items-center gap-1.5 text-sm font-bold px-4 py-2 rounded-lg bg-slate-100 dark:bg-slate-800 hover:bg-slate-200 dark:hover:bg-slate-700 transition-colors"
          @click="showLoginDialog = true"
        >
          <UserCircle class="w-4 h-4" />
          {{ $t('nav.login') }}
        </button>

        <AppLoginDialog v-model="showLoginDialog" />

        <!-- Mobile hamburger only -->
        <button class="lg:hidden p-2" @click="mobileOpen = !mobileOpen">
          <span class="material-symbols-outlined">{{ mobileOpen ? 'close' : 'menu' }}</span>
        </button>
      </div>
    </div>

    <!-- Mobile Nav -->
    <nav v-if="mobileOpen" class="lg:hidden mt-4 pb-4 border-t border-slate-100 dark:border-slate-800 pt-4 flex flex-col gap-4">
      <NuxtLink to="/tours" class="text-sm font-semibold hover:text-leaf" @click="mobileOpen = false">{{ $t('nav.all_tours') }}</NuxtLink>
      <NuxtLink to="/help"  class="text-sm font-semibold hover:text-leaf" @click="mobileOpen = false">{{ $t('nav.help') }}</NuxtLink>
      <NuxtLink to="/about" class="text-sm font-semibold hover:text-leaf" @click="mobileOpen = false">{{ $t('nav.about') }}</NuxtLink>

      <div class="border-t border-slate-100 pt-3 mt-1">
        <NuxtLink
          v-if="isLoggedIn"
          to="/account/profile"
          class="flex items-center gap-2 text-sm font-bold px-3 py-2 rounded-lg bg-slate-100 hover:bg-slate-200 transition-colors w-full"
          @click="mobileOpen = false"
        >
          <img
            v-if="userAvatar"
            :src="userAvatar"
            class="w-5 h-5 rounded-full object-cover"
            referrerpolicy="no-referrer"
          />
          <UserCircle v-else class="w-4 h-4" />
          {{ $t('nav.my_account') }}
        </NuxtLink>
        <button
          v-else
          class="flex items-center gap-2 text-sm font-bold px-3 py-2 rounded-lg bg-slate-100 hover:bg-slate-200 transition-colors w-full"
          @click="showLoginDialog = true; mobileOpen = false"
        >
          <UserCircle class="w-4 h-4" />
          {{ $t('nav.login') }}
        </button>
      </div>
    </nav>
  </header>
</template>

<script setup lang="ts">
import { UserCircle } from 'lucide-vue-next'
import { useSupabase } from '~/composables/useSupabase'

defineEmits<{ login: [] }>()

const { locale } = useI18n()
const switchLocalePath = useSwitchLocalePath()
const mobileOpen = ref(false)
const showLoginDialog = ref(false)

const isLoggedIn = ref(false)
const userAvatar = ref('')

const { data: company, logoUrl, fetch: fetchSettings } = useCompanySettings()

onMounted(async () => {
  fetchSettings()

  const supabase = useSupabase()

  const { data: { session } } = await supabase.auth.getSession()
  isLoggedIn.value = !!session
  userAvatar.value = session?.user?.user_metadata?.avatar_url ?? ''

  supabase.auth.onAuthStateChange((_event, session) => {
    isLoggedIn.value = !!session
    userAvatar.value = session?.user?.user_metadata?.avatar_url ?? ''
  })
})
</script>
