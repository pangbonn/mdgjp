// ============================================================
// masterDataStore.ts — Pinia Store สำหรับ Master Data
// Staff Web — Tour Booking System
//
// ดึงข้อมูล master data ครั้งเดียวตอนแรกใช้ แล้ว cache ไว้
// customer-web ก็ใช้ Supabase query ตรงๆ ได้เหมือนกัน (RLS public read)
// ============================================================

import { defineStore } from 'pinia'
import { ref, computed } from 'vue'
import { supabase } from '@/lib/supabase'

export interface FoodOption {
  id:             string
  code:           string
  label_th:       string
  label_en:       string
  description_th: string | null
  icon:           string
  sort_order:     number
}

export const useMasterDataStore = defineStore('masterData', () => {

  // ── State ──────────────────────────────────────────────────
  const foodOptions = ref<FoodOption[]>([])
  const loaded      = ref(false)
  const loading     = ref(false)

  // ── Computed helpers ───────────────────────────────────────

  /** Map code → FoodOption (สำหรับ lookup เร็วๆ) */
  const foodByCode = computed<Record<string, FoodOption>>(() => {
    const m: Record<string, FoodOption> = {}
    for (const o of foodOptions.value) m[o.code] = o
    return m
  })

  /** คืน label_th จาก code */
  function foodLabel(code: string): string {
    return foodByCode.value[code]?.label_th ?? code
  }

  /** คืน icon จาก code */
  function foodIcon(code: string): string {
    return foodByCode.value[code]?.icon ?? ''
  }

  /** คืน label_en จาก code */
  function foodLabelEn(code: string): string {
    return foodByCode.value[code]?.label_en ?? code
  }

  // ── Fetch ──────────────────────────────────────────────────

  async function fetchFoodOptions() {
    if (loaded.value || loading.value) return
    loading.value = true
    try {
      const { data, error } = await supabase
        .from('special_food_options')
        .select('id, code, label_th, label_en, description_th, icon, sort_order')
        .order('sort_order')
      if (error) throw error
      foodOptions.value = data ?? []
      loaded.value = true
    } finally {
      loading.value = false
    }
  }

  /** เรียกครั้งแรก (lazy) — ถ้าโหลดแล้วข้ามไป */
  async function ensureLoaded() {
    if (!loaded.value) await fetchFoodOptions()
  }

  return {
    foodOptions, loaded, loading,
    foodByCode, foodLabel, foodIcon, foodLabelEn,
    fetchFoodOptions, ensureLoaded,
  }
})
