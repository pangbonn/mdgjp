// ============================================================
// customerStore.ts — Pinia Store สำหรับ Customer Management
// Phase D-10 | Admin Module — Tour Booking System
// ============================================================

import { defineStore } from 'pinia'
import { ref, computed } from 'vue'
import { supabase } from '@/lib/supabase'

// ── Types ─────────────────────────────────────────────────────
export interface Customer {
  id:                  string
  email:               string
  phone:               string | null
  first_name_th:       string
  last_name_th:        string
  avatar_url:          string | null
  is_active:           boolean
  is_profile_complete: boolean
  deactivated_at:      string | null
  created_at:          string
  // joined stats
  booking_count:       number
  last_booking_at:     string | null
}

export interface CustomerBooking {
  id:           string
  booking_code: string
  status:       string
  created_at:   string
  num_adults:   number
  num_children: number
  num_infants:  number
  total_price:  number
  // joined
  package_name: string
  tour_title:   string
  departure_date: string
}

// ── Store ─────────────────────────────────────────────────────
export const useCustomerStore = defineStore('customer', () => {

  // ── State ──────────────────────────────────────────────────
  const customers     = ref<Customer[]>([])
  const selectedCustomer = ref<Customer | null>(null)
  const customerBookings = ref<CustomerBooking[]>([])
  const loading       = ref(false)
  const detailLoading = ref(false)
  const saving        = ref(false)
  const error         = ref<string | null>(null)

  // ── Getters ────────────────────────────────────────────────
  const activeCustomers    = computed(() => customers.value.filter(c => c.is_active))
  const suspendedCustomers = computed(() => customers.value.filter(c => !c.is_active))

  function getCustomerById(id: string) {
    return customers.value.find(c => c.id === id)
  }

  // ── Actions ────────────────────────────────────────────────

  /** โหลด customers ทั้งหมด (is_staff = false) */
  async function fetchCustomers() {
    loading.value = true
    error.value   = null
    try {
      const { data, error: err } = await supabase
        .from('profiles')
        .select(`
          id, email, phone,
          first_name_th, last_name_th, avatar_url,
          is_active, is_profile_complete, deactivated_at, created_at
        `)
        .eq('is_staff', false)
        .order('created_at', { ascending: false })

      if (err) throw err

      // ดึง booking stats แยก
      const ids = (data ?? []).map(c => c.id)
      const { data: bookingStats } = await supabase
        .from('bookings')
        .select('user_id, created_at')
        .in('user_id', ids)
        .order('created_at', { ascending: false })

      // รวม stats
      const statsMap: Record<string, { count: number; last: string | null }> = {}
      for (const b of bookingStats ?? []) {
        if (!statsMap[b.user_id]) {
          statsMap[b.user_id] = { count: 0, last: null }
        }
        const entry = statsMap[b.user_id]
        if (entry) {
          entry.count++
          if (!entry.last) entry.last = b.created_at
        }
      }

      customers.value = (data ?? []).map((c: any) => ({
        id:                  c.id,
        email:               c.email,
        phone:               c.phone,
        first_name_th:       c.first_name_th,
        last_name_th:        c.last_name_th,
        avatar_url:          c.avatar_url,
        is_active:           c.is_active,
        is_profile_complete: c.is_profile_complete,
        deactivated_at:      c.deactivated_at,
        created_at:          c.created_at,
        booking_count:       statsMap[c.id]?.count ?? 0,
        last_booking_at:     statsMap[c.id]?.last  ?? null,
      }))
    } catch (e: any) {
      error.value = e.message
    } finally {
      loading.value = false
    }
  }

  /** โหลด customer detail + bookings */
  async function fetchCustomerDetail(id: string) {
    detailLoading.value = true
    error.value         = null
    try {
      // Profile
      const { data: profile, error: profileErr } = await supabase
        .from('profiles')
        .select(`
          id, email, phone,
          first_name_th, last_name_th, avatar_url,
          is_active, is_profile_complete, deactivated_at, created_at
        `)
        .eq('id', id)
        .single()

      if (profileErr) throw profileErr

      // Booking stats สำหรับ customer นี้
      const { data: bStats } = await supabase
        .from('bookings')
        .select('created_at')
        .eq('user_id', id)
        .order('created_at', { ascending: false })
        .limit(1)

      selectedCustomer.value = {
        ...profile,
        booking_count:   0,  // จะ update ด้านล่าง
        last_booking_at: bStats?.[0]?.created_at ?? null,
      }

      // Bookings list
      const { data: bookings, error: bookingErr } = await supabase
        .from('bookings')
        .select(`
          id, booking_code, status, created_at,
          num_adults, num_children, num_infants,
          subtotal_price, discount_amount, total_price,
          packages(
            name,
            departure_date,
            tours(title_th)
          )
        `)
        .eq('user_id', id)
        .order('created_at', { ascending: false })

      if (bookingErr) throw bookingErr

      customerBookings.value = (bookings ?? []).map((b: any) => ({
        id:             b.id,
        booking_code:   b.booking_code,
        status:         b.status,
        created_at:     b.created_at,
        num_adults:     b.num_adults,
        num_children:   b.num_children,
        num_infants:    b.num_infants,
        total_price:    b.total_price,
        package_name:   b.packages?.name ?? '—',
        tour_title:     b.packages?.tours?.title_th ?? '—',
        departure_date: b.packages?.departure_date ?? '—',
      }))

      // อัปเดต booking_count
      if (selectedCustomer.value) {
        selectedCustomer.value.booking_count = customerBookings.value.length
      }
    } catch (e: any) {
      error.value = e.message
    } finally {
      detailLoading.value = false
    }
  }

  /**
   * Suspend Customer — เรียก Edge Function customer-suspend
   */
  async function suspendCustomer(customerId: string, reason?: string): Promise<void> {
    saving.value = true
    error.value  = null
    try {
      const { data: { session } } = await supabase.auth.getSession()
      if (!session) throw new Error('Not authenticated')

      const res = await fetch(
        `${import.meta.env.VITE_SUPABASE_URL}/functions/v1/customer-suspend`,
        {
          method:  'POST',
          headers: {
            'Content-Type':  'application/json',
            'Authorization': `Bearer ${session.access_token}`,
          },
          body: JSON.stringify({ customer_id: customerId, reason }),
        }
      )

      const result = await res.json()
      if (!result.success) throw new Error(result.error ?? 'Suspend failed')

      await fetchCustomers()
    } catch (e: any) {
      error.value = e.message
      throw e
    } finally {
      saving.value = false
    }
  }

  /** Activate Customer — set is_active = true + unban auth user via Edge Function */
  async function activateCustomer(customerId: string): Promise<void> {
    saving.value = true
    error.value  = null
    try {
      const { data: { session } } = await supabase.auth.getSession()
      if (!session) throw new Error('Not authenticated')

      const res = await fetch(
        `${import.meta.env.VITE_SUPABASE_URL}/functions/v1/customer-suspend`,
        {
          method:  'POST',
          headers: {
            'Content-Type':  'application/json',
            'Authorization': `Bearer ${session.access_token}`,
          },
          body: JSON.stringify({ customer_id: customerId, action: 'activate' }),
        }
      )

      const result = await res.json()
      if (!result.success) throw new Error(result.error ?? 'Activate failed')

      await fetchCustomers()
    } catch (e: any) {
      error.value = e.message
      throw e
    } finally {
      saving.value = false
    }
  }

  return {
    // State
    customers, selectedCustomer, customerBookings,
    loading, detailLoading, saving, error,
    // Getters
    activeCustomers, suspendedCustomers, getCustomerById,
    // Actions
    fetchCustomers, fetchCustomerDetail,
    suspendCustomer, activateCustomer,
  }
})
