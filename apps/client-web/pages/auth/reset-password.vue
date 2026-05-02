<template>
  <div class="min-h-screen bg-mist flex items-center justify-center px-4">
    <div class="bg-white rounded-3xl shadow-xl w-full max-w-sm p-8 space-y-5">

      <!-- Logo -->
      <div class="text-center">
        <NuxtLink to="/" class="text-2xl font-bold text-forest">🌿 Marda Tour</NuxtLink>
        <p class="text-slate-400 text-sm mt-1">ตั้งรหัสผ่านใหม่</p>
      </div>

      <!-- Success -->
      <div v-if="done" class="text-center space-y-4 py-2">
        <div class="w-16 h-16 rounded-full bg-green-100 flex items-center justify-center mx-auto">
          <CheckCircle class="w-8 h-8 text-green-500" />
        </div>
        <p class="font-bold text-forest">เปลี่ยนรหัสผ่านสำเร็จ!</p>
        <p class="text-sm text-slate-500">กำลังพาคุณกลับหน้าหลัก...</p>
      </div>

      <!-- Form -->
      <template v-else>
        <p v-if="errMsg" class="text-red-500 text-sm text-center bg-red-50 rounded-xl py-2 px-3">{{ errMsg }}</p>

        <div>
          <label class="block text-xs font-bold text-slate-500 mb-1.5">รหัสผ่านใหม่ *</label>
          <div class="relative">
            <input
              v-model="password"
              :type="showPw ? 'text' : 'password'"
              placeholder="อย่างน้อย 6 ตัวอักษร"
              class="w-full border border-slate-200 rounded-xl px-4 py-3 pr-11 text-sm focus:outline-none focus:border-primary focus:ring-2 focus:ring-primary/20 transition"
            />
            <button type="button" class="absolute right-3 top-1/2 -translate-y-1/2 text-slate-400" @click="showPw = !showPw">
              <Eye v-if="!showPw" class="w-4 h-4" /><EyeOff v-else class="w-4 h-4" />
            </button>
          </div>
        </div>

        <div>
          <label class="block text-xs font-bold text-slate-500 mb-1.5">ยืนยันรหัสผ่านใหม่ *</label>
          <input
            v-model="confirm"
            :type="showPw ? 'text' : 'password'"
            placeholder="กรอกรหัสผ่านอีกครั้ง"
            class="w-full border border-slate-200 rounded-xl px-4 py-3 text-sm focus:outline-none focus:border-primary focus:ring-2 focus:ring-primary/20 transition"
            @keyup.enter="submit"
          />
        </div>

        <button
          :disabled="loading"
          class="w-full bg-primary text-white rounded-xl py-3 font-bold hover:bg-forest transition disabled:opacity-60 flex items-center justify-center gap-2"
          @click="submit"
        >
          <span v-if="loading" class="loading loading-spinner loading-sm" />
          <span v-else>บันทึกรหัสผ่านใหม่</span>
        </button>
      </template>
    </div>
  </div>
</template>

<script setup lang="ts">
import { CheckCircle, Eye, EyeOff } from 'lucide-vue-next'
import { useSupabase } from '~/composables/useSupabase'

const supabase = useSupabase()
const password = ref('')
const confirm  = ref('')
const showPw   = ref(false)
const loading  = ref(false)
const errMsg   = ref('')
const done     = ref(false)

async function submit() {
  errMsg.value = ''
  if (password.value.length < 6) { errMsg.value = 'รหัสผ่านต้องมีอย่างน้อย 6 ตัวอักษร'; return }
  if (password.value !== confirm.value) { errMsg.value = 'รหัสผ่านไม่ตรงกัน'; return }

  loading.value = true
  try {
    const { error } = await supabase.auth.updateUser({ password: password.value })
    if (error) { errMsg.value = error.message; return }
    done.value = true
    setTimeout(() => navigateTo('/'), 2000)
  } finally {
    loading.value = false
  }
}
</script>
