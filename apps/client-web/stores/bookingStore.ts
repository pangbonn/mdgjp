import { defineStore } from 'pinia'
import type { BookingDraft } from '~/types/booking'

const SESSION_KEY = 'marda_booking_draft'

export const useBookingStore = defineStore('booking', () => {
  const draft = ref<BookingDraft | null>(null)
  const confirmedBookingId = ref<string | null>(null)
  const confirmedBookingCode = ref<string | null>(null)

  // ─── Persist to sessionStorage ────────────────────────────────────────────
  function saveDraftToSession() {
    if (import.meta.client && draft.value) {
      sessionStorage.setItem(SESSION_KEY, JSON.stringify(draft.value))
    }
  }

  function loadDraftFromSession(): BookingDraft | null {
    if (!import.meta.client) return null
    try {
      const raw = sessionStorage.getItem(SESSION_KEY)
      if (!raw) return null
      const parsed = JSON.parse(raw) as BookingDraft
      draft.value = parsed
      return parsed
    } catch {
      return null
    }
  }

  function clearDraft() {
    draft.value = null
    if (import.meta.client) {
      sessionStorage.removeItem(SESSION_KEY)
    }
  }

  // ─── Actions ──────────────────────────────────────────────────────────────
  function setDraft(newDraft: BookingDraft) {
    draft.value = newDraft
    saveDraftToSession()
  }

  function updateDraft(partial: Partial<BookingDraft>) {
    if (draft.value) {
      Object.assign(draft.value, partial)
      saveDraftToSession()
    }
  }

  // ─── Finalize (called from auth/callback) ─────────────────────────────────
  async function finalizePendingBooking(): Promise<string | null> {
    const d = loadDraftFromSession()
    if (!d) return null

    // TODO: replace with Supabase
    // const { data: booking } = await supabase.from('bookings').insert({...}).select().single()
    // const { data: travelers } = await supabase.from('travelers').insert([...])

    // Mock: generate booking code
    await new Promise(r => setTimeout(r, 600))
    const code = `BK-${new Date().toISOString().slice(0,10).replace(/-/g,'')}-${Math.random().toString(36).slice(2,7).toUpperCase()}`
    const id = `mock-${Date.now()}`

    confirmedBookingId.value = id
    confirmedBookingCode.value = code
    clearDraft()
    return id
  }

  return {
    draft,
    confirmedBookingId,
    confirmedBookingCode,
    setDraft,
    updateDraft,
    clearDraft,
    saveDraftToSession,
    loadDraftFromSession,
    finalizePendingBooking,
  }
})
