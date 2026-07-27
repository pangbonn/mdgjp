<script setup lang="ts">
import { useRouter } from 'vue-router'
import { useAuthStore } from '@/stores/authStore'

const router    = useRouter()
const authStore = useAuthStore()
</script>

<template>
  <div class="min-h-[80vh] flex flex-col items-center justify-center p-6 text-center">

    <!-- Icon -->
    <div class="w-20 h-20 rounded-full bg-error/10 flex items-center justify-center mb-5">
      <svg class="w-10 h-10 text-error" fill="none" stroke="currentColor" viewBox="0 0 24 24">
        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="1.5"
          d="M12 15v2m0 0v2m0-2h2m-2 0H10m2-5V9m0 0V7m0 2h2m-2 0H10M21 12a9 9 0 11-18 0 9 9 0 0118 0z"/>
      </svg>
    </div>

    <!-- Text -->
    <h1 class="text-2xl font-bold mb-2">ไม่มีสิทธิ์เข้าถึง</h1>
    <p class="text-base-content/50 text-sm max-w-xs mb-1">
      คุณไม่มีสิทธิ์ใช้งานหน้านี้
    </p>
    <p class="text-base-content/40 text-xs max-w-xs mb-6">
      หากคิดว่านี่เป็นข้อผิดพลาด กรุณาติดต่อผู้ดูแลระบบเพื่อขอสิทธิ์เพิ่มเติม
    </p>

    <!-- Role badges -->
    <div v-if="authStore.roles.length" class="flex flex-wrap justify-center gap-1.5 mb-6">
      <span
        v-for="r in authStore.roles"
        :key="r.role_id"
        class="badge badge-sm font-medium text-white"
        :style="{ backgroundColor: r.role_color }"
      >
        {{ r.role_name }}
      </span>
    </div>

    <!-- Actions -->
    <div class="flex gap-2">
      <button class="btn btn-ghost btn-sm" @click="router.back()">
        <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M15 19l-7-7 7-7"/>
        </svg>
        ย้อนกลับ
      </button>
      <button class="btn btn-primary btn-sm" @click="router.push({ name: 'sales-dashboard' })">
        หน้าหลัก
      </button>
    </div>

  </div>
</template>
