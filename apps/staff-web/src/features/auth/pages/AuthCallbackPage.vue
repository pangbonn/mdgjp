<script setup lang="ts">
import { onMounted, ref } from 'vue'
import { useRouter } from 'vue-router'
import { supabase } from '@/lib/supabase'
import { useAuthStore } from '@/stores/authStore'

const router    = useRouter()
const authStore = useAuthStore()
const error     = ref<string | null>(null)

onMounted(async () => {
  // Supabase จะ parse hash/code จาก URL อัตโนมัติเมื่อเรียก getSession
  const { data: { session }, error: err } = await supabase.auth.getSession()

  if (err || !session) {
    error.value = err?.message ?? 'ไม่สามารถยืนยันตัวตนได้ กรุณาลองอีกครั้ง'
    return
  }

  await authStore.initialize()
  router.replace('/sales')
})
</script>

<template>
  <div class="min-h-screen bg-base-200 flex items-center justify-center p-4">
    <div class="card bg-base-100 w-full max-w-sm shadow-xl">
      <div class="card-body items-center text-center gap-4">

        <template v-if="error">
          <svg class="w-12 h-12 text-error" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="1.5"
              d="M12 9v4m0 4h.01M21 12a9 9 0 11-18 0 9 9 0 0118 0z"/>
          </svg>
          <h2 class="text-lg font-bold">เข้าสู่ระบบไม่สำเร็จ</h2>
          <p class="text-sm text-base-content/60">{{ error }}</p>
          <button class="btn btn-primary btn-sm" @click="$router.replace('/login')">
            กลับหน้า Login
          </button>
        </template>

        <template v-else>
          <span class="loading loading-spinner loading-lg text-primary" />
          <p class="text-sm text-base-content/60">กำลังยืนยันตัวตน...</p>
        </template>

      </div>
    </div>
  </div>
</template>
