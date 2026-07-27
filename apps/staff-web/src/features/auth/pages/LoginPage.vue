<script setup lang="ts">
// ============================================================
// LoginPage.vue — หน้าเข้าสู่ระบบ Staff Web
// ============================================================

import { ref } from 'vue'
import { useRouter, useRoute } from 'vue-router'
import { useAuthStore } from '@/stores/authStore'

const router    = useRouter()
const route     = useRoute()
const authStore = useAuthStore()

const email    = ref('')
const password = ref('')
const loading  = ref(false)
const error    = ref<string | null>(null)

async function login() {
  error.value   = null
  loading.value = true
  try {
    await authStore.signInWithEmail(email.value, password.value)
    // ถ้ามี redirect query (จาก guard) → ไปหน้านั้น, ถ้าไม่มี → หน้าหลัก
    const redirect = route.query.redirect as string | undefined
    router.push(redirect || '/sales')
  } catch (e: any) {
    error.value = e.message ?? 'เข้าสู่ระบบไม่สำเร็จ'
  } finally {
    loading.value = false
  }
}
</script>

<template>
  <div class="min-h-screen bg-base-200 flex items-center justify-center p-4">
    <div class="card bg-base-100 w-full max-w-sm shadow-xl">
      <div class="card-body gap-5">

        <div class="text-center">
          <h1 class="text-2xl font-bold">Marda Tour</h1>
          <p class="text-sm text-base-content/50 mt-1">Staff Portal</p>
        </div>

        <div v-if="error" class="alert alert-error text-sm">{{ error }}</div>

        <form class="space-y-4" @submit.prevent="login">
          <div class="form-control">
            <label class="label"><span class="label-text font-medium">Email</span></label>
            <input
              v-model="email"
              type="email"
              class="input input-bordered"
              placeholder="staff@mardatour.com"
              required
              autocomplete="email"
            />
          </div>

          <div class="form-control">
            <label class="label"><span class="label-text font-medium">Password</span></label>
            <input
              v-model="password"
              type="password"
              class="input input-bordered"
              placeholder="••••••••"
              required
              autocomplete="current-password"
            />
          </div>

          <button
            type="submit"
            class="btn btn-primary w-full"
            :disabled="loading"
          >
            <span v-if="loading" class="loading loading-spinner loading-sm" />
            <span>{{ loading ? 'กำลังเข้าสู่ระบบ...' : 'เข้าสู่ระบบ' }}</span>
          </button>
        </form>

      </div>
    </div>
  </div>
</template>
