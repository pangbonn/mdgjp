// ============================================================
// useBookings.ts — Composable สำหรับ Booking List UI
// Sales Module | Staff Web — Tour Booking System
// ============================================================

import { ref, computed } from 'vue'
import { useRouter } from 'vue-router'
import { useBookingStore } from '@/stores/bookingStore'
import type { BookingFilters } from '@/stores/bookingStore'

export function useBookings() {
  const router       = useRouter()
  const bookingStore = useBookingStore()

  // ── Filters ──────────────────────────────────────────────
  const filters = ref<BookingFilters>({
    status:       '',
    search:       '',
    date_from:    '',
    date_to:      '',
    package_id:   '',
    is_walkin:    undefined,
  })

  // ── Toast ─────────────────────────────────────────────────
  const toast = ref<{ type: 'success' | 'error'; message: string } | null>(null)

  function showToast(type: 'success' | 'error', message: string) {
    toast.value = { type, message }
    setTimeout(() => { toast.value = null }, 3500)
  }

  // ── Cancel dialog ─────────────────────────────────────────
  const cancelTarget = ref<{ id: string; ref: string } | null>(null)
  const cancelReason = ref('')

  function requestCancel(id: string, bookingRef: string) {
    cancelTarget.value = { id, ref: bookingRef }
    cancelReason.value = ''
  }

  function dismissCancel() {
    cancelTarget.value = null
    cancelReason.value = ''
  }

  async function confirmCancel() {
    if (!cancelTarget.value) return
    try {
      await bookingStore.cancelBooking(
        cancelTarget.value.id,
        cancelReason.value || 'ยกเลิกโดยเจ้าหน้าที่',
      )
      showToast('success', 'ยกเลิกการจองแล้ว')
    } catch (e: any) {
      showToast('error', e.message ?? 'ยกเลิกไม่สำเร็จ')
    } finally {
      dismissCancel()
    }
  }

  // ── Stats (computed from booking list) ────────────────────
  const stats = computed(() => {
    const list = bookingStore.bookings
    return {
      total:     list.length,
      pending:   list.filter(b => b.status === 'pending').length,
      confirmed: list.filter(b => b.status === 'confirmed').length,
      walkin:    list.filter(b => b.is_walkin).length,
    }
  })

  // ── Actions ───────────────────────────────────────────────
  async function applyFilters() {
    await bookingStore.fetchBookings(filters.value)
  }

  async function resetFilters() {
    filters.value = {
      status: '', search: '', date_from: '', date_to: '',
      package_id: '', is_walkin: undefined,
    }
    await bookingStore.fetchBookings({})
  }

  function goToDetail(id: string) {
    router.push({ name: 'booking-detail', params: { id } })
  }

  function goToCreate() {
    router.push({ name: 'booking-walkin' })
  }

  async function init() {
    await bookingStore.fetchBookings(filters.value)
  }

  return {
    bookings:      bookingStore.bookings,
    loading:       bookingStore.loading,
    saving:        bookingStore.saving,

    filters,
    stats,

    toast,
    cancelTarget,
    cancelReason,

    applyFilters,
    resetFilters,
    requestCancel,
    dismissCancel,
    confirmCancel,
    goToDetail,
    goToCreate,
    init,
  }
}
