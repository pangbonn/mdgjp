// ============================================================
// paymentStore.ts — Pinia Store สำหรับ Payment Management
// Sales Module | Staff Web — Tour Booking System
//
// Schema ref: 009_payments.sql
// Covers: payments, bank_accounts, QR generation, slip upload
// ============================================================

import { defineStore } from 'pinia'
import { ref } from 'vue'
import { supabase } from '@/lib/supabase'

// ── Types ─────────────────────────────────────────────────────
export type PaymentMethod = 'bank_transfer' | 'promptpay' | 'credit_card' | 'cash'
export type PaymentStatus =
  | 'pending'
  | 'verifying'
  | 'auto_approved'
  | 'pending_review'
  | 'auto_rejected'
  | 'success'
  | 'rejected'
  | 'expired'
  | 'refunded'

export interface Payment {
  id:                string
  booking_id:        string
  amount:            number
  payment_method:    PaymentMethod
  status:            PaymentStatus
  due_date:          string | null
  paid_at:           string | null
  slip_url:          string | null
  slip_uploaded_at:  string | null
  verified_by:       string | null
  verified_at:       string | null
  rejection_reason:  string | null
  qr_payload:        string | null
  qr_expired_at:     string | null
  created_at:        string
  updated_at:        string
  // joined
  verifier_name:     string | null
}

export interface BankAccount {
  id:             string
  bank_name:      string
  bank_code:      string
  account_name:   string
  account_number: string
  promptpay_id:   string | null
  promptpay_type: string | null
  is_primary:     boolean
  is_active:      boolean
  qr_code_url:    string | null
}

export interface QRResult {
  qr_payload:    string
  qr_image_url:  string   // base64 data URL or remote URL from Slip2Go
  expires_at:    string
}

export interface SlipVerifyResult {
  matched:       boolean
  amount:        number | null
  sender_name:   string | null
  receiver_name: string | null
  ref_number:    string | null
  transferred_at: string | null
  confidence:    number          // 0-1
}

// ── Store ──────────────────────────────────────────────────────
export const usePaymentStore = defineStore('payment', () => {

  // ── State ──────────────────────────────────────────────────
  const payments      = ref<Payment[]>([])
  const bankAccounts  = ref<BankAccount[]>([])
  const loading       = ref(false)
  const saving        = ref(false)
  const error         = ref<string | null>(null)

  // ── Fetch payments for a booking ───────────────────────────
  async function fetchPayments(bookingId: string) {
    loading.value = true
    error.value   = null
    try {
      const { data, error: err } = await supabase
        .from('payments')
        .select(`
          *,
          verifier:profiles!payments_verified_by_fkey(first_name_th, last_name_th)
        `)
        .eq('booking_id', bookingId)
        .order('created_at', { ascending: true })

      if (err) throw err

      payments.value = (data ?? []).map((p: any) => ({
        ...p,
        verifier_name: p.verifier
          ? `${p.verifier.first_name_th} ${p.verifier.last_name_th}`
          : null,
      }))
    } catch (e: any) {
      error.value = e.message
    } finally {
      loading.value = false
    }
  }

  // ── Fetch bank accounts ────────────────────────────────────
  async function fetchBankAccounts() {
    if (bankAccounts.value.length > 0) return  // cached

    const { data, error: err } = await supabase
      .from('bank_accounts')
      .select('*')
      .eq('is_active', true)
      .order('is_primary', { ascending: false })

    if (err) throw err
    bankAccounts.value = data ?? []
  }

  // ── Generate PromptPay QR ──────────────────────────────────
  // Calls Edge Function generate-qr-promptpay
  async function generateQR(paymentId: string): Promise<QRResult> {
    saving.value = true
    try {
      const { data: { session } } = await supabase.auth.getSession()
      const res = await fetch(
        `${import.meta.env.VITE_SUPABASE_URL}/functions/v1/generate-qr-promptpay`,
        {
          method: 'POST',
          headers: {
            'Content-Type':  'application/json',
            'Authorization': `Bearer ${session?.access_token}`,
          },
          body: JSON.stringify({ payment_id: paymentId }),
        }
      )

      if (!res.ok) {
        const body = await res.json().catch(() => ({}))
        throw new Error(body.error ?? `HTTP ${res.status}`)
      }

      const result: QRResult = await res.json()

      // Update local payment record with qr data
      const idx = payments.value.findIndex(p => p.id === paymentId)
      if (idx >= 0) {
        const entry = payments.value[idx]
        if (entry) {
          entry.qr_payload   = result.qr_payload
          entry.qr_expired_at = result.expires_at
        }
      }

      return result
    } finally {
      saving.value = false
    }
  }

  // ── Upload payment slip ────────────────────────────────────
  async function uploadSlip(
    paymentId: string,
    file: File,
    bookingRef: string,
  ): Promise<string> {
    saving.value = true
    try {
      // 1. Upload file to Supabase Storage
      const ext      = file.name.split('.').pop() ?? 'jpg'
      const filePath = `slips/${bookingRef}/${paymentId}.${ext}`

      const { error: uploadErr } = await supabase.storage
        .from('payments')
        .upload(filePath, file, { upsert: true })

      if (uploadErr) throw uploadErr

      // 2. Get public URL
      const { data: urlData } = supabase.storage
        .from('payments')
        .getPublicUrl(filePath)

      const slipUrl = urlData.publicUrl

      // 3. Update payment record
      const now = new Date().toISOString()
      const { error: updateErr } = await supabase
        .from('payments')
        .update({
          slip_url:         slipUrl,
          slip_uploaded_at: now,
          status:           'verifying',
        })
        .eq('id', paymentId)

      if (updateErr) throw updateErr

      // 4. Update local state
      const idx = payments.value.findIndex(p => p.id === paymentId)
      if (idx >= 0) {
        const entry = payments.value[idx]
        if (entry) {
          entry.slip_url         = slipUrl
          entry.slip_uploaded_at = now
          entry.status           = 'verifying'
        }
      }

      return slipUrl
    } finally {
      saving.value = false
    }
  }

  // ── Verify slip (staff action) ─────────────────────────────
  // Calls Edge Function verify-slip which uses Slip2Go API
  async function verifySlip(paymentId: string): Promise<SlipVerifyResult> {
    saving.value = true
    try {
      const { data: { session } } = await supabase.auth.getSession()
      const res = await fetch(
        `${import.meta.env.VITE_SUPABASE_URL}/functions/v1/verify-slip`,
        {
          method: 'POST',
          headers: {
            'Content-Type':  'application/json',
            'Authorization': `Bearer ${session?.access_token}`,
          },
          body: JSON.stringify({ payment_id: paymentId }),
        }
      )

      if (!res.ok) {
        const body = await res.json().catch(() => ({}))
        throw new Error(body.error ?? `HTTP ${res.status}`)
      }

      return await res.json() as SlipVerifyResult
    } finally {
      saving.value = false
    }
  }

  // ── Approve payment (manual, staff) ───────────────────────
  async function approvePayment(paymentId: string) {
    saving.value = true
    try {
      const { data: { session } } = await supabase.auth.getSession()
      const staffId = session?.user.id

      const now = new Date().toISOString()
      const { error: err } = await supabase
        .from('payments')
        .update({
          status:      'success',
          verified_by: staffId,
          verified_at: now,
        })
        .eq('id', paymentId)

      if (err) throw err

      // Update booking status to confirmed
      const payment = payments.value.find(p => p.id === paymentId)
      if (payment) {
        await supabase
          .from('bookings')
          .update({ status: 'confirmed' })
          .eq('id', payment.booking_id)
          .eq('status', 'pending')

        // Update local state
        const idx = payments.value.findIndex(p => p.id === paymentId)
        if (idx >= 0) {
          const entry = payments.value[idx]
          if (entry) {
            entry.status      = 'success'
            entry.verified_by = staffId ?? null
            entry.verified_at = now
          }
        }
      }

      // Send email notification (fire-and-forget, DB trigger handles this
      // but we also call directly in case trigger isn't configured)
      _sendEmailNotification('payment_approved', undefined, paymentId)
    } finally {
      saving.value = false
    }
  }

  // ── Reject payment (manual, staff) ─────────────────────────
  async function rejectPayment(paymentId: string, reason: string, emailTemplate: 'payment_rejected' | 'slip_invalid' = 'payment_rejected') {
    saving.value = true
    try {
      const { data: { session } } = await supabase.auth.getSession()
      const staffId = session?.user.id

      const now = new Date().toISOString()
      const { error: err } = await supabase
        .from('payments')
        .update({
          status:           'rejected',
          verified_by:      staffId,
          verified_at:      now,
          rejection_reason: reason,
        })
        .eq('id', paymentId)

      if (err) throw err

      const idx = payments.value.findIndex(p => p.id === paymentId)
      if (idx >= 0) {
        const entry = payments.value[idx]
        if (entry) {
          entry.status           = 'rejected'
          entry.verified_by      = staffId ?? null
          entry.verified_at      = now
          entry.rejection_reason = reason
        }
      }

      // Send email notification (payment_rejected หรือ slip_invalid)
      _sendEmailNotification(emailTemplate, undefined, paymentId)
    } finally {
      saving.value = false
    }
  }

  // ── Internal: fire-and-forget email notification ───────────
  function _sendEmailNotification(
    template: string,
    bookingId?: string,
    paymentId?: string,
  ) {
    supabase.functions.invoke('send-email', {
      body: { template, booking_id: bookingId, payment_id: paymentId },
    }).catch(e => console.warn('[paymentStore] send-email failed:', e))
  }

  // ── Create payment record ──────────────────────────────────
  // Used when staff creates a new payment installment for a booking
  async function createPayment(payload: {
    booking_id:     string
    amount:         number
    payment_method: PaymentMethod
    due_date?:      string
    notes?:         string
  }): Promise<Payment> {
    saving.value = true
    try {
      const { data, error: err } = await supabase
        .from('payments')
        .insert({
          booking_id:     payload.booking_id,
          amount:         payload.amount,
          payment_method: payload.payment_method,
          due_date:       payload.due_date ?? null,
          notes:          payload.notes ?? null,
          status:         'pending',
        })
        .select()
        .single()

      if (err) throw err

      const newPayment: Payment = { ...data, verifier_name: null }
      payments.value.push(newPayment)
      return newPayment
    } finally {
      saving.value = false
    }
  }

  // ── Subscribe to payment status changes (realtime) ─────────
  let channel: ReturnType<typeof supabase.channel> | null = null

  function subscribeToPayments(bookingId: string, onUpdate: (p: Payment) => void) {
    channel = supabase
      .channel(`payments:booking:${bookingId}`)
      .on(
        'postgres_changes',
        {
          event:  'UPDATE',
          schema: 'public',
          table:  'payments',
          filter: `booking_id=eq.${bookingId}`,
        },
        (payload) => {
          const updated = payload.new as any
          const idx = payments.value.findIndex(p => p.id === updated.id)
          if (idx >= 0) {
            const existing = payments.value[idx]
            payments.value[idx] = { ...existing, ...updated } as Payment
            const entry = payments.value[idx]
            if (entry) onUpdate(entry)
          }
        }
      )
      .subscribe()
  }

  function unsubscribeFromPayments() {
    if (channel) {
      supabase.removeChannel(channel)
      channel = null
    }
  }

  // ── Reset ──────────────────────────────────────────────────
  function reset() {
    payments.value     = []
    loading.value      = false
    saving.value       = false
    error.value        = null
  }

  return {
    payments,
    bankAccounts,
    loading,
    saving,
    error,

    fetchPayments,
    fetchBankAccounts,
    generateQR,
    uploadSlip,
    verifySlip,
    approvePayment,
    rejectPayment,
    createPayment,
    subscribeToPayments,
    unsubscribeFromPayments,
    reset,
  }
})
