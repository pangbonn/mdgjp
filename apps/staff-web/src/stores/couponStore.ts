import { defineStore } from 'pinia'
import { ref } from 'vue'
import { supabase } from '@/lib/supabase'

export type DiscountType = 'percent' | 'fixed'

export interface Coupon {
  id: string
  code: string
  discount_type: DiscountType
  discount_value: number
  min_order_amount: number
  max_uses: number | null
  current_uses: number
  valid_from: string
  valid_until: string | null
  is_active: boolean
  created_at: string
}

export type CouponInsert = Omit<Coupon, 'id' | 'current_uses' | 'created_at'>
export type CouponUpdate = Partial<CouponInsert>

export const useCouponStore = defineStore('coupons', () => {
  const coupons = ref<Coupon[]>([])
  const loading = ref(false)

  async function fetchCoupons() {
    loading.value = true
    try {
      const { data, error } = await supabase
        .from('coupons').select('*').order('created_at', { ascending: false })
      if (error) throw error
      coupons.value = data ?? []
    } finally {
      loading.value = false
    }
  }

  async function createCoupon(payload: CouponInsert) {
    const { data, error } = await supabase
      .from('coupons').insert(payload).select().single()
    if (error) throw error
    if (data) coupons.value.unshift(data)
    return data
  }

  async function updateCoupon(id: string, payload: CouponUpdate) {
    const { data, error } = await supabase
      .from('coupons').update(payload).eq('id', id).select().single()
    if (error) throw error
    if (data) {
      const idx = coupons.value.findIndex(c => c.id === id)
      if (idx !== -1) coupons.value[idx] = data
    }
    return data
  }

  async function toggleActive(id: string) {
    const coupon = coupons.value.find(c => c.id === id)
    if (!coupon) return
    return updateCoupon(id, { is_active: !coupon.is_active })
  }

  return {
    coupons, loading,
    fetchCoupons, createCoupon, updateCoupon, toggleActive,
  }
})
