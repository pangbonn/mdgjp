// ============================================================
// usePayment.ts — Composable สำหรับ Payment UI
// Sales Module | Staff Web — Tour Booking System
// ============================================================

import { ref, onUnmounted } from 'vue'
import { usePaymentStore } from '@/stores/paymentStore'
import type { Payment } from '@/stores/paymentStore'

export function usePayment(bookingId: string, bookingRef: string) {
  const paymentStore = usePaymentStore()

  // ── Toast ─────────────────────────────────────────────────
  const toast = ref<{ type: 'success' | 'error'; message: string } | null>(null)

  function showToast(type: 'success' | 'error', message: string) {
    toast.value = { type, message }
    setTimeout(() => { toast.value = null }, 3500)
  }

  // ── QR Dialog ─────────────────────────────────────────────
  const qrPaymentId = ref<string | null>(null)
  const qrImageUrl  = ref<string | null>(null)
  const qrExpiry    = ref<string | null>(null)

  async function openQR(paymentId: string) {
    try {
      const result = await paymentStore.generateQR(paymentId)
      qrPaymentId.value = paymentId
      qrImageUrl.value  = result.qr_image_url
      qrExpiry.value    = result.expires_at
    } catch (e: any) {
      showToast('error', e.message ?? 'สร้าง QR ไม่สำเร็จ')
    }
  }

  function closeQR() {
    qrPaymentId.value = null
    qrImageUrl.value  = null
    qrExpiry.value    = null
  }

  // ── Slip upload ───────────────────────────────────────────
  const slipFile       = ref<File | null>(null)
  const slipPreviewUrl = ref<string | null>(null)
  const uploadingSlip  = ref(false)

  function onSlipFileChange(e: Event) {
    const file = (e.target as HTMLInputElement).files?.[0]
    if (!file) return
    slipFile.value = file
    slipPreviewUrl.value = URL.createObjectURL(file)
  }

  async function uploadSlip(paymentId: string) {
    if (!slipFile.value) return
    uploadingSlip.value = true
    try {
      await paymentStore.uploadSlip(paymentId, slipFile.value, bookingRef)
      showToast('success', 'อัปโหลดสลิปแล้ว รอตรวจสอบ')
      clearSlip()
    } catch (e: any) {
      showToast('error', e.message ?? 'อัปโหลดไม่สำเร็จ')
    } finally {
      uploadingSlip.value = false
    }
  }

  function clearSlip() {
    if (slipPreviewUrl.value) URL.revokeObjectURL(slipPreviewUrl.value)
    slipFile.value       = null
    slipPreviewUrl.value = null
  }

  // ── Slip verification (staff) ─────────────────────────────
  const verifyTarget  = ref<Payment | null>(null)
  const rejectDialog  = ref(false)
  const rejectReason  = ref('')
  const verifying     = ref(false)

  function openVerify(payment: Payment) {
    verifyTarget.value = payment
    rejectDialog.value = false
    rejectReason.value = ''
  }

  function closeVerify() {
    verifyTarget.value = null
    rejectDialog.value = false
    rejectReason.value = ''
  }

  async function verifySlip() {
    if (!verifyTarget.value) return
    verifying.value = true
    try {
      const result = await paymentStore.verifySlip(verifyTarget.value.id)
      if (result.matched) {
        showToast('success', `สลิปตรงกัน (confidence: ${Math.round(result.confidence * 100)}%)`)
      } else {
        showToast('error', `สลิปไม่ตรง — กรุณาตรวจสอบอีกครั้ง`)
      }
    } catch (e: any) {
      showToast('error', e.message ?? 'ตรวจสอบสลิปไม่สำเร็จ')
    } finally {
      verifying.value = false
    }
  }

  async function approvePayment(notes?: string) {
    if (!verifyTarget.value) return
    try {
      await paymentStore.approvePayment(verifyTarget.value.id, notes)
      showToast('success', 'อนุมัติการชำระเงินแล้ว')
      closeVerify()
    } catch (e: any) {
      showToast('error', e.message ?? 'อนุมัติไม่สำเร็จ')
    }
  }

  async function rejectPayment() {
    if (!verifyTarget.value || !rejectReason.value.trim()) return
    try {
      await paymentStore.rejectPayment(verifyTarget.value.id, rejectReason.value)
      showToast('success', 'ปฏิเสธการชำระเงินแล้ว')
      closeVerify()
    } catch (e: any) {
      showToast('error', e.message ?? 'ปฏิเสธไม่สำเร็จ')
    }
  }

  // ── Realtime subscription ─────────────────────────────────
  function startRealtime() {
    paymentStore.subscribeToPayments(bookingId, (updated) => {
      // Auto-show toast when payment status changes via realtime
      if (updated.status === 'success') {
        showToast('success', 'ชำระเงินสำเร็จ!')
      } else if (updated.status === 'rejected') {
        showToast('error', 'การชำระเงินถูกปฏิเสธ')
      }
    })
  }

  function stopRealtime() {
    paymentStore.unsubscribeFromPayments()
  }

  onUnmounted(() => stopRealtime())

  // ── Status helpers ────────────────────────────────────────
  const STATUS_MAP: Record<string, { label: string; cls: string }> = {
    pending:        { label: 'รอชำระ',          cls: 'badge-warning'  },
    verifying:      { label: 'กำลังตรวจสลิป',  cls: 'badge-info'     },
    auto_approved:  { label: 'อนุมัติอัตโนมัติ', cls: 'badge-success' },
    pending_review: { label: 'รอ Staff ตรวจ',   cls: 'badge-warning'  },
    auto_rejected:  { label: 'ปฏิเสธอัตโนมัติ', cls: 'badge-error'   },
    success:        { label: 'สำเร็จ',           cls: 'badge-success' },
    rejected:       { label: 'ปฏิเสธ',          cls: 'badge-error'   },
    expired:        { label: 'หมดเวลา',          cls: 'badge-ghost'   },
    refunded:       { label: 'คืนเงินแล้ว',      cls: 'badge-neutral' },
  }

  function paymentStatusInfo(status: string) {
    return STATUS_MAP[status] ?? { label: status, cls: 'badge-ghost' }
  }

  function formatPrice(n: number) {
    return n.toLocaleString('th-TH', { style: 'currency', currency: 'THB', minimumFractionDigits: 0 })
  }

  function formatDateTime(iso: string | null) {
    if (!iso) return '—'
    return new Date(iso).toLocaleString('th-TH', {
      year: 'numeric', month: 'short', day: 'numeric',
      hour: '2-digit', minute: '2-digit',
    })
  }

  // ── Init ──────────────────────────────────────────────────
  async function init() {
    await Promise.all([
      paymentStore.fetchPayments(bookingId),
      paymentStore.fetchBankAccounts(),
    ])
    startRealtime()
  }

  return {
    payments:    paymentStore.payments,
    bankAccounts: paymentStore.bankAccounts,
    loading:     paymentStore.loading,
    saving:      paymentStore.saving,

    toast,

    // QR
    qrPaymentId, qrImageUrl, qrExpiry,
    openQR, closeQR,

    // Slip upload
    slipFile, slipPreviewUrl, uploadingSlip,
    onSlipFileChange, uploadSlip, clearSlip,

    // Verification
    verifyTarget, rejectDialog, rejectReason, verifying,
    openVerify, closeVerify, verifySlip, approvePayment, rejectPayment,

    // Helpers
    paymentStatusInfo, formatPrice, formatDateTime,

    init,
  }
}
