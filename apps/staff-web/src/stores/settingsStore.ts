// ============================================================
// settingsStore.ts — Pinia Store สำหรับ System Settings
// Phase D-10 | Admin Module — Tour Booking System
//
// system_settings schema: { key TEXT PK, value JSONB, description TEXT }
// value เป็น JSONB → string/number/boolean/array ต้อง JSON.parse/stringify
// ============================================================

import { defineStore } from 'pinia'
import { ref, computed } from 'vue'
import { supabase } from '@/lib/supabase'

// ── Settings Key Map (ทุก key ที่ seed ไว้ใน migration 006) ──
export interface SettingsData {
  // บริษัท
  company_name:     string
  company_name_en:  string
  company_tax_id:   string
  company_address:  string
  company_phone:    string
  company_email:    string
  company_website:  string
  company_logo_url: string
  // การเงิน
  vat_percent:     number
  wht_percent:     number
  currency:        string
  // ระบบ / เวลา
  timezone:              string
  booking_expire_hours:  number
  slip_expire_hours:     number
  seat_deadline_hours:   number
  auto_assign_seats:     boolean
  // การแจ้งเตือน
  notify_before_days:  number
  payment_remind_days: number[]
  // Social Media
  social_line:      string
  social_facebook:  string
  social_tiktok:    string
  social_instagram: string
}

// ── Store ─────────────────────────────────────────────────────
export const useSettingsStore = defineStore('settings', () => {

  // ── State ──────────────────────────────────────────────────
  // เก็บ raw map key → value (JSONB parsed)
  const rawSettings = ref<Record<string, any>>({})
  const loading     = ref(false)
  const saving      = ref(false)
  const error       = ref<string | null>(null)
  const initialized = ref(false)

  // ── Getters ────────────────────────────────────────────────
  // computed settings object ที่ type-safe
  const settings = computed((): Partial<SettingsData> => ({
    company_name:     rawSettings.value.company_name     ?? '',
    company_name_en:  rawSettings.value.company_name_en  ?? '',
    company_tax_id:   rawSettings.value.company_tax_id   ?? '',
    company_address:  rawSettings.value.company_address  ?? '',
    company_phone:    rawSettings.value.company_phone    ?? '',
    company_email:    rawSettings.value.company_email    ?? '',
    company_website:  rawSettings.value.company_website  ?? '',
    company_logo_url: rawSettings.value.company_logo_url ?? '',
    vat_percent:     rawSettings.value.vat_percent     ?? 7,
    wht_percent:     rawSettings.value.wht_percent     ?? 3,
    currency:        rawSettings.value.currency        ?? 'THB',
    timezone:              rawSettings.value.timezone              ?? 'Asia/Bangkok',
    booking_expire_hours:  rawSettings.value.booking_expire_hours  ?? 24,
    slip_expire_hours:     rawSettings.value.slip_expire_hours     ?? 2,
    seat_deadline_hours:   rawSettings.value.seat_deadline_hours   ?? 24,
    auto_assign_seats:     rawSettings.value.auto_assign_seats     ?? true,
    notify_before_days:    rawSettings.value.notify_before_days    ?? 3,
    payment_remind_days:   rawSettings.value.payment_remind_days   ?? [7, 3],
    social_line:      rawSettings.value.social_line      ?? '',
    social_facebook:  rawSettings.value.social_facebook  ?? '',
    social_tiktok:    rawSettings.value.social_tiktok    ?? '',
    social_instagram: rawSettings.value.social_instagram ?? '',
  }))

  // ── Actions ────────────────────────────────────────────────

  /** โหลด settings ทั้งหมด (cache — โหลดครั้งเดียว) */
  async function fetchSettings(force = false) {
    if (initialized.value && !force) return

    loading.value = true
    error.value   = null
    try {
      const { data, error: err } = await supabase
        .from('system_settings')
        .select('key, value')

      if (err) throw err

      // Parse JSONB values
      const map: Record<string, any> = {}
      for (const row of data ?? []) {
        map[row.key] = row.value   // Supabase client auto-parses JSONB
      }

      rawSettings.value = map
      initialized.value = true
    } catch (e: any) {
      error.value = e.message
    } finally {
      loading.value = false
    }
  }

  /** อัปเดต settings หลาย keys พร้อมกัน (upsert) */
  async function updateSettings(changes: Partial<SettingsData>): Promise<void> {
    saving.value = true
    error.value  = null
    try {
      const rows = Object.entries(changes).map(([key, value]) => ({
        key,
        value,  // Supabase client handles JSONB serialization
      }))

      // upsert ทีละ key (system_settings key = PK)
      for (const row of rows) {
        const { error: err } = await supabase
          .from('system_settings')
          .update({ value: row.value })
          .eq('key', row.key)

        if (err) throw err
      }

      // อัปเดต local state
      Object.assign(rawSettings.value, changes)
    } catch (e: any) {
      error.value = e.message
      throw e
    } finally {
      saving.value = false
    }
  }

  /** อ่านค่า setting เดี่ยว */
  function get<T = any>(key: keyof SettingsData): T | undefined {
    return rawSettings.value[key] as T
  }

  return {
    rawSettings, settings,
    loading, saving, error, initialized,
    fetchSettings, updateSettings, get,
  }
})
