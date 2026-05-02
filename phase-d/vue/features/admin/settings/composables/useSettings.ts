// ============================================================
// useSettings.ts — Composable สำหรับ System Settings UI
// Phase D | Admin Module — Tour Booking System
// ============================================================

import { ref } from 'vue'
import { useSettingsStore } from '@/stores/settingsStore'
import type { SettingsData } from '@/stores/settingsStore'

export function useSettings() {
  const settingsStore = useSettingsStore()

  const toast = ref<{ type: 'success' | 'error'; message: string } | null>(null)

  function showToast(type: 'success' | 'error', message: string) {
    toast.value = { type, message }
    setTimeout(() => { toast.value = null }, 3500)
  }

  async function saveSection(changes: Partial<SettingsData>) {
    try {
      await settingsStore.updateSettings(changes)
      showToast('success', 'บันทึกการตั้งค่าแล้ว')
    } catch (e: any) {
      showToast('error', e.message ?? 'บันทึกไม่สำเร็จ')
    }
  }

  async function init() {
    await settingsStore.fetchSettings()
  }

  return {
    settings:    settingsStore.settings,
    saving:      settingsStore.saving,
    loading:     settingsStore.loading,
    storeError:  settingsStore.error,
    toast,
    saveSection,
    init,
  }
}
