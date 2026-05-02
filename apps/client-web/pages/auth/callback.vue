<template>
  <div class="min-h-screen bg-mist flex items-center justify-center px-4">
    <div class="text-center space-y-4">
      <div class="w-12 h-12 border-4 border-primary/30 border-t-primary rounded-full animate-spin mx-auto" />
      <p class="font-bold text-forest">กำลังยืนยันตัวตน...</p>
      <p class="text-slate-400 text-sm">{{ statusText }}</p>
    </div>
  </div>
</template>

<script setup lang="ts">
import { useSupabase } from '~/composables/useSupabase'
import { useBookingStore } from '~/stores/bookingStore'

const route        = useRoute()
const bookingStore = useBookingStore()
const statusText   = ref('กรุณารอสักครู่')

onMounted(async () => {
  const supabase = useSupabase()

  // PKCE flow: Supabase ส่ง ?code= กลับมา ต้อง exchange เป็น session
  const code = route.query.code as string | undefined
  if (code) {
    const { data, error } = await supabase.auth.exchangeCodeForSession(code)
    if (error) {
      statusText.value = `เกิดข้อผิดพลาด: ${error.message}`
      setTimeout(() => navigateTo('/auth/login'), 2000)
      return
    }
    // Reset password flow → ไปหน้าตั้งรหัสผ่านใหม่
    if ((data?.session as any)?.user?.recovery_sent_at || route.query.type === 'recovery') {
      await navigateTo('/auth/reset-password')
      return
    }
  }

  // ตรวจสอบ session
  const { data: { session } } = await supabase.auth.getSession()
  if (!session) {
    statusText.value = 'ไม่พบ session กรุณาลองใหม่'
    setTimeout(() => navigateTo('/auth/login'), 2000)
    return
  }

  // ถ้ามี ?redirect= (เช่น กลับจาก booking page) → ไปที่นั่นเลย
  // draft ยังอยู่ใน sessionStorage, booking page จะ restore เองและ user กด confirm
  const redirect = route.query.redirect as string | undefined
  if (redirect) {
    await navigateTo(redirect)
    return
  }

  statusText.value = 'กำลังโหลดข้อมูลการจอง...'

  // ไม่มี redirect → ถ้ามี pending booking → finalize แล้วไปชำระเงิน
  bookingStore.loadDraftFromSession()
  if (bookingStore.draft) {
    statusText.value = 'กำลังสร้างการจอง...'
    await bookingStore.finalizePendingBooking()
    const bookingId = bookingStore.confirmedBookingId
    if (bookingId) {
      await navigateTo(`/payment/${bookingId}`)
      return
    }
  }

  await navigateTo('/')
})
</script>
