import type { CouponResult } from '~/types/booking'
import { useSupabase } from '~/composables/useSupabase'

export function useCoupon() {
  const couponCode    = ref('')
  const couponResult  = ref<CouponResult | null>(null)
  const isValidating  = ref(false)
  const couponError   = ref('')

  let debounceTimer: ReturnType<typeof setTimeout> | null = null

  async function validateCoupon(code: string, orderTotal: number) {
    if (debounceTimer) clearTimeout(debounceTimer)

    if (!code.trim()) {
      couponResult.value = null
      couponError.value = ''
      return
    }

    isValidating.value = true
    couponError.value = ''

    debounceTimer = setTimeout(async () => {
      const upper    = code.trim().toUpperCase()
      const supabase = useSupabase()
      const now      = new Date().toISOString()

      const { data, error } = await supabase
        .from('coupons')
        .select('code,discount_type,discount_value,min_order_amount,max_uses,current_uses,valid_from,valid_until,is_active')
        .eq('code', upper)
        .eq('is_active', true)
        .single()

      if (error || !data) {
        couponResult.value = null
        couponError.value  = 'โค้ดนี้ไม่ถูกต้องหรือหมดอายุแล้ว'
        isValidating.value = false
        return
      }

      // ตรวจสอบช่วงเวลา
      if (data.valid_from && now < data.valid_from) {
        couponResult.value = null
        couponError.value  = 'โค้ดนี้ยังไม่ถึงกำหนดใช้งาน'
        isValidating.value = false
        return
      }
      if (data.valid_until && now > data.valid_until) {
        couponResult.value = null
        couponError.value  = 'โค้ดนี้หมดอายุแล้ว'
        isValidating.value = false
        return
      }

      // ตรวจสอบจำนวนครั้งที่ใช้
      if (data.max_uses !== null && data.current_uses >= data.max_uses) {
        couponResult.value = null
        couponError.value  = 'โค้ดนี้ถูกใช้ครบแล้ว'
        isValidating.value = false
        return
      }

      // ตรวจสอบยอดขั้นต่ำ
      const minOrder = Number(data.min_order_amount ?? 0)
      if (orderTotal < minOrder) {
        couponResult.value = null
        couponError.value  = `ยอดสั่งซื้อขั้นต่ำ ${minOrder.toLocaleString('th-TH')} บาท`
        isValidating.value = false
        return
      }

      const val            = Number(data.discount_value)
      const discountAmount = data.discount_type === 'percent'
        ? Math.floor(orderTotal * val / 100)
        : val

      couponResult.value = {
        code:          upper,
        discountType:  data.discount_type as 'percent' | 'fixed',
        discountValue: val,
        discountAmount,
        label: data.discount_type === 'percent' ? `ส่วนลด ${val}%` : `ลด ฿${val.toLocaleString()}`,
      }
      couponError.value  = ''
      isValidating.value = false
    }, 500)
  }

  function clearCoupon() {
    couponCode.value = ''
    couponResult.value = null
    couponError.value = ''
  }

  const discountAmount = computed(() => couponResult.value?.discountAmount ?? 0)

  return {
    couponCode,
    couponResult,
    isValidating,
    couponError,
    discountAmount,
    validateCoupon,
    clearCoupon,
  }
}
