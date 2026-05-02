<script setup lang="ts">
// ============================================================
// SalesDashboardPage.vue — หน้าหลัก Sales Module
// Sales Module | Staff Web — Tour Booking System
//
// Route: /sales  (name: 'sales-dashboard')
// ============================================================

import { ref, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import BookingStatusBadge from '../components/BookingStatusBadge.vue'
import { supabase } from '@/lib/supabase'

const router = useRouter()

// ── Stats ─────────────────────────────────────────────────
interface DashStats {
  totalBookingsToday:   number
  pendingPayments:      number
  pendingSlips:         number
  totalRevenueThisMonth: number
}

const stats   = ref<DashStats | null>(null)
const loading = ref(true)

// Recent bookings (last 10)
const recentBookings = ref<{
  id: string
  booking_code: string
  tour_title_th: string
  customer_name: string | null
  total_price: number
  status: string
  created_at: string
}[]>([])

async function fetchDashboard() {
  loading.value = true
  try {
    const todayStart = new Date()
    todayStart.setHours(0, 0, 0, 0)

    const monthStart = new Date()
    monthStart.setDate(1)
    monthStart.setHours(0, 0, 0, 0)

    const [
      { count: todayCount },
      { count: pendingPayments },
      { count: pendingSlips },
      { data: revenueData },
      { data: recent },
    ] = await Promise.all([
      supabase.from('bookings')
        .select('*', { count: 'exact', head: true })
        .gte('created_at', todayStart.toISOString()),

      supabase.from('bookings')
        .select('*', { count: 'exact', head: true })
        .eq('status', 'pending'),

      supabase.from('payments')
        .select('*', { count: 'exact', head: true })
        .in('status', ['verifying', 'pending_review']),

      supabase.from('payments')
        .select('amount')
        .in('status', ['success', 'auto_approved'])
        .gte('verified_at', monthStart.toISOString()),

      supabase.from('bookings')
        .select(`
          id, booking_code, total_price, status, created_at,
          package:packages!bookings_package_id_fkey(
            tours!packages_tour_id_fkey(title_th)
          ),
          customer:profiles!bookings_user_id_fkey(first_name_th, last_name_th)
        `)
        .order('created_at', { ascending: false })
        .limit(8),
    ])

    const totalRevenue = (revenueData ?? []).reduce((sum: number, p: any) => sum + (p.amount ?? 0), 0)

    stats.value = {
      totalBookingsToday:    todayCount  ?? 0,
      pendingPayments:       pendingPayments ?? 0,
      pendingSlips:          pendingSlips ?? 0,
      totalRevenueThisMonth: totalRevenue,
    }

    recentBookings.value = (recent ?? []).map((b: any) => ({
      id:            b.id,
      booking_code:  b.booking_code,
      tour_title_th: b.package?.tours?.title_th ?? '—',
      customer_name: b.customer
        ? `${b.customer.first_name_th} ${b.customer.last_name_th}`
        : null,
      total_price: b.total_price,
      status:      b.status,
      created_at:  b.created_at,
    }))
  } catch (e: any) {
    console.error('Dashboard load error:', e)
  } finally {
    loading.value = false
  }
}

function formatPrice(n: number) {
  return n.toLocaleString('th-TH', { style: 'currency', currency: 'THB', minimumFractionDigits: 0 })
}

function formatTime(iso: string) {
  return new Date(iso).toLocaleTimeString('th-TH', { hour: '2-digit', minute: '2-digit' })
}

onMounted(() => fetchDashboard())
</script>

<template>
  <div class="p-4 md:p-6 max-w-6xl mx-auto space-y-6">

    <!-- Header -->
    <div class="flex items-center justify-between">
      <div>
        <h1 class="text-xl font-bold">Sales Dashboard</h1>
        <p class="text-sm text-base-content/50 mt-0.5">ภาพรวมการขายและการจอง</p>
      </div>
      <button class="btn btn-primary btn-sm" @click="router.push({ name: 'booking-walkin' })">
        + จองใหม่ (Walk-in)
      </button>
    </div>

    <!-- Loading skeleton -->
    <div v-if="loading" class="grid grid-cols-2 sm:grid-cols-4 gap-4">
      <div v-for="i in 4" :key="i" class="skeleton h-24 rounded-xl" />
    </div>

    <!-- Stats cards -->
    <div v-else-if="stats" class="grid grid-cols-2 sm:grid-cols-4 gap-4">

      <div
        class="stat bg-base-100 border border-base-200 rounded-xl p-4 cursor-pointer hover:border-primary/40 transition-colors"
        @click="router.push({ name: 'booking-list' })"
      >
        <div class="stat-title text-xs">จองวันนี้</div>
        <div class="stat-value text-2xl">{{ stats.totalBookingsToday }}</div>
        <div class="stat-desc text-xs">รายการ</div>
      </div>

      <div
        class="stat bg-base-100 border border-warning/40 rounded-xl p-4 cursor-pointer hover:border-warning/70 transition-colors"
        @click="router.push({ name: 'booking-list', query: { status: 'pending' } })"
      >
        <div class="stat-title text-xs">รอชำระเงิน</div>
        <div class="stat-value text-2xl text-warning">{{ stats.pendingPayments }}</div>
        <div class="stat-desc text-xs">รายการ</div>
      </div>

      <div
        class="stat bg-base-100 border border-error/40 rounded-xl p-4 cursor-pointer hover:border-error/70 transition-colors"
        @click="router.push({ name: 'slip-verification' })"
      >
        <div class="stat-title text-xs">สลิปรอตรวจ</div>
        <div class="stat-value text-2xl text-error">{{ stats.pendingSlips }}</div>
        <div class="stat-desc text-xs">
          <span v-if="stats.pendingSlips > 0" class="animate-pulse">● รอการดำเนินการ</span>
          <span v-else>ไม่มีรายการ</span>
        </div>
      </div>

      <div class="stat bg-base-100 border border-success/40 rounded-xl p-4">
        <div class="stat-title text-xs">รายได้เดือนนี้</div>
        <div class="stat-value text-xl text-success">
          {{ formatPrice(stats.totalRevenueThisMonth) }}
        </div>
        <div class="stat-desc text-xs">จากการชำระสำเร็จ</div>
      </div>

    </div>

    <!-- Quick actions -->
    <div class="grid grid-cols-2 sm:grid-cols-3 gap-3">
      <button
        class="btn btn-outline btn-sm justify-start gap-2"
        @click="router.push({ name: 'booking-walkin' })"
      >
        <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 4v16m8-8H4"/>
        </svg>
        จอง Walk-in ใหม่
      </button>
      <button
        class="btn btn-outline btn-sm justify-start gap-2"
        @click="router.push({ name: 'booking-list' })"
      >
        <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M9 5H7a2 2 0 00-2 2v12a2 2 0 002 2h10a2 2 0 002-2V7a2 2 0 00-2-2h-2M9 5a2 2 0 002 2h2a2 2 0 002-2M9 5a2 2 0 012-2h2a2 2 0 012 2"/>
        </svg>
        รายการจองทั้งหมด
      </button>
      <button
        class="btn btn-outline btn-sm justify-start gap-2"
        :class="{ 'btn-error': stats && stats.pendingSlips > 0 }"
        @click="router.push({ name: 'slip-verification' })"
      >
        <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M9 12l2 2 4-4m6 2a9 9 0 11-18 0 9 9 0 0118 0z"/>
        </svg>
        ตรวจสลิป
        <span v-if="stats && stats.pendingSlips > 0" class="badge badge-error badge-xs">{{ stats.pendingSlips }}</span>
      </button>
    </div>

    <!-- Recent bookings -->
    <div class="card bg-base-100 border border-base-200">
      <div class="card-body p-4 gap-3">
        <div class="flex items-center justify-between">
          <h2 class="font-semibold">การจองล่าสุด</h2>
          <button class="btn btn-ghost btn-xs" @click="router.push({ name: 'booking-list' })">
            ดูทั้งหมด →
          </button>
        </div>

        <div v-if="loading" class="space-y-2">
          <div v-for="i in 4" :key="i" class="skeleton h-10 w-full rounded-lg" />
        </div>

        <div v-else-if="recentBookings.length" class="overflow-x-auto">
          <table class="table table-sm">
            <thead>
              <tr>
                <th>เลขที่จอง</th>
                <th>ลูกค้า</th>
                <th>ทัวร์</th>
                <th>ราคา</th>
                <th>สถานะ</th>
                <th>เวลา</th>
              </tr>
            </thead>
            <tbody>
              <tr
                v-for="b in recentBookings"
                :key="b.id"
                class="hover cursor-pointer"
                @click="router.push({ name: 'booking-detail', params: { id: b.id } })"
              >
                <td class="font-mono text-xs">{{ b.booking_code }}</td>
                <td class="text-sm">{{ b.customer_name ?? '—' }}</td>
                <td class="text-xs text-base-content/70 max-w-[120px] truncate">{{ b.tour_title_th }}</td>
                <td class="font-medium text-sm">{{ formatPrice(b.total_price) }}</td>
                <td><BookingStatusBadge :status="b.status" size="xs" /></td>
                <td class="text-xs text-base-content/50">{{ formatTime(b.created_at) }}</td>
              </tr>
            </tbody>
          </table>
        </div>

        <div v-else class="text-center py-6 text-base-content/40 text-sm">
          ยังไม่มีการจองวันนี้
        </div>
      </div>
    </div>

  </div>
</template>
