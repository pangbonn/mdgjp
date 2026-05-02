<template>
  <div class="min-h-screen bg-mist flex items-center justify-center px-4">
    <div class="bg-white rounded-2xl border border-slate-200 shadow-sm p-8 w-full max-w-sm text-center space-y-5">

      <!-- Logo -->
      <div>
        <p class="text-2xl font-bold text-forest">🌿 Marda Tour</p>
        <p class="text-slate-400 text-sm mt-1">ยืนยันตัวตนเพื่อรับที่นั่งของคุณ</p>
      </div>

      <!-- Benefits -->
      <div class="bg-green-50 rounded-xl p-4 text-left space-y-2">
        <p class="text-xs font-bold text-forest">ทำไมต้องเข้าสู่ระบบ?</p>
        <div class="flex items-center gap-2 text-sm text-green-800">
          <span class="text-green-600">✓</span> autofill ชื่อ-นามสกุลจาก Google
        </div>
        <div class="flex items-center gap-2 text-sm text-green-800">
          <span class="text-green-600">✓</span> บันทึกข้อมูลผู้โดยสารสำหรับทริปหน้า
        </div>
        <div class="flex items-center gap-2 text-sm text-green-800">
          <span class="text-green-600">✓</span> รับการแจ้งเตือนสถานะการจองทันที
        </div>
      </div>

      <!-- Error -->
      <p v-if="errMsg" class="text-red-500 text-sm font-medium">{{ errMsg }}</p>

      <!-- Google button -->
      <button
        :disabled="loading"
        class="w-full flex items-center justify-center gap-3 bg-white border-2 border-slate-300 rounded-xl px-4 py-3.5 font-bold text-forest hover:border-primary hover:shadow-sm transition disabled:opacity-60 disabled:cursor-not-allowed"
        @click="signInWithGoogle"
      >
        <span v-if="loading" class="loading loading-spinner loading-sm text-primary" />
        <template v-else>
          <svg class="w-5 h-5 flex-shrink-0" viewBox="0 0 24 24">
            <path fill="#4285F4" d="M22.56 12.25c0-.78-.07-1.53-.2-2.25H12v4.26h5.92c-.26 1.37-1.04 2.53-2.21 3.31v2.77h3.57c2.08-1.92 3.28-4.74 3.28-8.09z"/>
            <path fill="#34A853" d="M12 23c2.97 0 5.46-.98 7.28-2.66l-3.57-2.77c-.98.66-2.23 1.06-3.71 1.06-2.86 0-5.29-1.93-6.16-4.53H2.18v2.84C3.99 20.53 7.7 23 12 23z"/>
            <path fill="#FBBC05" d="M5.84 14.09c-.22-.66-.35-1.36-.35-2.09s.13-1.43.35-2.09V7.07H2.18C1.43 8.55 1 10.22 1 12s.43 3.45 1.18 4.93l3.66-2.84z"/>
            <path fill="#EA4335" d="M12 5.38c1.62 0 3.06.56 4.21 1.64l3.15-3.15C17.45 2.09 14.97 1 12 1 7.7 1 3.99 3.47 2.18 7.07l3.66 2.84c.87-2.6 3.3-4.53 6.16-4.53z"/>
          </svg>
        </template>
        ยืนยันด้วย Google — ฟรี
      </button>

      <!-- Reassurance -->
      <p class="text-xs text-slate-400">🔒 ปลอดภัย · ไม่โพสต์บน Facebook ของคุณ · ไม่มีค่าใช้จ่าย</p>

      <!-- Back link -->
      <button class="text-xs text-slate-400 hover:text-slate-600 underline" @click="$router.back()">
        ← กลับไปหน้าก่อน
      </button>
    </div>
  </div>
</template>

<script setup lang="ts">
import { useSupabase } from '~/composables/useSupabase'

definePageMeta({ middleware: 'guest' })

const loading = ref(false)
const errMsg  = ref('')

async function signInWithGoogle() {
  loading.value = true
  errMsg.value  = ''
  const supabase    = useSupabase()
  const redirectTo  = `${window.location.origin}/auth/callback`
  const { error } = await supabase.auth.signInWithOAuth({
    provider: 'google',
    options:  { redirectTo },
  })
  if (error) {
    errMsg.value  = error.message
    loading.value = false
  }
  // ถ้าสำเร็จ browser จะ redirect ไป Google โดยอัตโนมัติ
}
</script>
