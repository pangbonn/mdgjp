// ============================================================
// useNotifications.ts — Notification counts + Supabase Realtime
// Staff Web — Tour Booking System
// ============================================================

import { ref, computed } from 'vue'
import { defineStore } from 'pinia'
import { supabase } from '@/lib/supabase'
import { useAuthStore } from '@/stores/authStore'

export interface NotifItem {
  id:      string
  label:   string
  sub:     string
  route:   { name: string; query?: Record<string, string> }
  type:    'slip' | 'booking' | 'ticket'
}

// Pinia store — singleton: subscribe ครั้งเดียวไม่ว่าจะใช้ใน component กี่ตัว
export const useNotifications = defineStore('notifications', () => {
  const auth = useAuthStore()

  const slipCount    = ref(0)
  const bookingCount = ref(0)
  const ticketCount  = ref(0)
  const items        = ref<NotifItem[]>([])

  const total = computed(() => slipCount.value + bookingCount.value + ticketCount.value)

  // ── Fetch ────────────────────────────────────────────────
  async function fetchCounts() {
    const tasks: Promise<void>[] = []

    if (auth.permissions.includes('payments.approve')) {
      tasks.push(
        (async () => {
          const { count } = await supabase
            .from('payments')
            .select('id', { count: 'exact', head: true })
            .in('status', ['verifying', 'pending_review'])
          slipCount.value = count ?? 0
        })()
      )
    }

    if (
      auth.permissions.includes('bookings.read') ||
      auth.permissions.includes('bookings.read_own')
    ) {
      tasks.push(
        (async () => {
          const { count } = await supabase
            .from('bookings')
            .select('id', { count: 'exact', head: true })
            .eq('status', 'pending')
          bookingCount.value = count ?? 0
        })()
      )
    }

    if (auth.permissions.includes('chat.read')) {
      tasks.push(
        (async () => {
          const { count } = await supabase
            .from('support_tickets')
            .select('id', { count: 'exact', head: true })
            .in('status', ['open', 'in_progress'])
          ticketCount.value = count ?? 0
        })()
      )
    }

    await Promise.allSettled(tasks)
    buildItems()
  }

  function buildItems() {
    const list: NotifItem[] = []

    if (slipCount.value > 0) {
      list.push({
        id:    'slips',
        label: `${slipCount.value} สลิปรอตรวจสอบ`,
        sub:   'กรุณายืนยันการชำระเงิน',
        route: { name: 'slip-verification' },
        type:  'slip',
      })
    }

    if (bookingCount.value > 0) {
      list.push({
        id:    'bookings',
        label: `${bookingCount.value} การจองรอชำระเงิน`,
        sub:   'ลูกค้ายังไม่ได้อัปโหลดสลิป',
        route: { name: 'booking-list', query: { status: 'pending' } },
        type:  'booking',
      })
    }

    if (ticketCount.value > 0) {
      list.push({
        id:    'tickets',
        label: `${ticketCount.value} CS Ticket ที่ยังเปิดอยู่`,
        sub:   'มีการสอบถามรอการตอบกลับ',
        route: { name: 'cs-tickets' },
        type:  'ticket',
      })
    }

    items.value = list
  }

  // ── Realtime (subscribe ครั้งเดียวเท่านั้น) ──────────────
  let channel: ReturnType<typeof supabase.channel> | null = null

  function subscribe() {
    if (channel) return  // ป้องกัน subscribe ซ้ำ
    channel = supabase
      .channel('notif-counts')
      .on('postgres_changes', { event: '*', schema: 'public', table: 'payments' },        () => fetchCounts())
      .on('postgres_changes', { event: '*', schema: 'public', table: 'bookings' },        () => fetchCounts())
      .on('postgres_changes', { event: '*', schema: 'public', table: 'support_tickets' }, () => fetchCounts())
      .subscribe()
  }

  function unsubscribe() {
    if (channel) {
      supabase.removeChannel(channel)
      channel = null
    }
  }

  return { total, slipCount, bookingCount, ticketCount, items, fetchCounts, subscribe, unsubscribe }
})
