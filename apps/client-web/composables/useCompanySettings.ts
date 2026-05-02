// ============================================================
// useCompanySettings.ts — ดึง company info + social จาก system_settings
// cache ด้วย useState — fetch เฉพาะ client-side เพื่อหลีกเลี่ยง
// SSR serialization error กับ Pinia payload plugin
// ============================================================

import { useSupabase } from './useSupabase'

interface CompanySettings {
  company_name:     string
  company_logo_url: string
  social_line:      string
  social_facebook:  string
  social_tiktok:    string
  social_instagram: string
}

const KEYS: (keyof CompanySettings)[] = [
  'company_name',
  'company_logo_url',
  'social_line',
  'social_facebook',
  'social_tiktok',
  'social_instagram',
]

const DEFAULTS: CompanySettings = {
  company_name:     'Marda Tour',
  company_logo_url: '',
  social_line:      '',
  social_facebook:  '',
  social_tiktok:    '',
  social_instagram: '',
}

export function useCompanySettings() {
  const data  = useState<CompanySettings>('company_settings', () => ({ ...DEFAULTS }))
  const ready = useState<boolean>('company_settings_ready', () => false)

  async function fetch() {
    // ข้ามฝั่ง server — fetch เฉพาะ client เพื่อหลีกเลี่ยง Pinia SSR payload error
    if (!import.meta.client) return
    if (ready.value) return

    try {
      const sb = useSupabase()
      const { data: rows } = await sb
        .from('system_settings')
        .select('key, value')
        .in('key', KEYS)

      if (rows?.length) {
        // สร้าง plain object ใหม่ทั้งก้อน แทนการ mutate reactive proxy
        const result: CompanySettings = { ...DEFAULTS }
        for (const row of rows) {
          const k = row.key as keyof CompanySettings
          if (k in result) result[k] = String(row.value ?? '')
        }
        data.value = result
      }

      ready.value = true
    } catch {
      // silent — ใช้ DEFAULTS ต่อไป
    }
  }

  // ── Computed social URLs ──────────────────────────────────
  const logoUrl = computed(() => data.value.company_logo_url || '')

  const lineUrl = computed(() => {
    const id = data.value.social_line?.replace(/^@/, '')
    return id ? `https://line.me/R/ti/p/%40${id}` : ''
  })

  const facebookUrl = computed(() => {
    const id = data.value.social_facebook
    return id ? `https://facebook.com/${id}` : ''
  })

  const tiktokUrl = computed(() => {
    const id = data.value.social_tiktok?.replace(/^@/, '')
    return id ? `https://tiktok.com/@${id}` : ''
  })

  const instagramUrl = computed(() => {
    const id = data.value.social_instagram?.replace(/^@/, '')
    return id ? `https://instagram.com/${id}` : ''
  })

  return {
    data, ready,
    logoUrl, lineUrl, facebookUrl, tiktokUrl, instagramUrl,
    fetch,
  }
}
