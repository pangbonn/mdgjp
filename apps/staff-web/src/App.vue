<script setup lang="ts">
import { computed } from 'vue'
import { useRoute } from 'vue-router'
import AppLayout from '@/layouts/AppLayout.vue'

const route    = useRoute()
const isPublic  = computed(() => route.meta.public === true)
const noLayout  = computed(() => route.meta.noLayout === true)
</script>

<template>
  <!-- Public pages (login ฯลฯ) — ไม่มี sidebar -->
  <router-view v-if="isPublic" />

  <!-- No-layout pages (print, vouchers ฯลฯ) — ไม่มี sidebar แต่ต้อง login -->
  <router-view v-else-if="noLayout" />

  <!-- Protected pages — ครอบด้วย AppLayout -->
  <AppLayout v-else>
    <router-view />
  </AppLayout>
</template>
