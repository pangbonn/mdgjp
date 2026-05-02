// ============================================================
// financeStore.ts — Pinia Store สำหรับ Finance Module
// Finance Module | Staff Web — Tour Booking System
//
// Schema ref:
//   009_payments.sql → refund_requests
//   012_expenses.sql → expenses
// ============================================================

import { defineStore } from 'pinia'
import { ref, computed } from 'vue'
import { supabase } from '@/lib/supabase'

// ── Types ──────────────────────────────────────────────────────

export type RefundStatus   = 'pending' | 'approved' | 'rejected' | 'completed'
export type RefundType     = 'booking_cancel' | 'equipment_deposit'
export type ExpenseStatus  = 'pending' | 'approved' | 'rejected'
export type ExpenseCategory = 'transport' | 'accommodation' | 'food' | 'equipment' | 'marketing' | 'other'
export type ExpensePaidMethod = 'cash' | 'bank_transfer' | 'credit_card' | 'company_card'

export interface RefundRequest {
  id:                string
  booking_id:        string
  payment_id:        string
  refund_type:       RefundType
  original_amount:   number
  refund_amount:     number
  refund_percentage: number | null
  reason:            string
  status:            RefundStatus
  approved_by:       string | null
  approved_at:       string | null
  rejection_reason:  string | null
  bank_account_info: {
    bank_name?:       string
    account_number?:  string
    account_name?:    string
    promptpay_id?:    string
  }
  completed_at:      string | null
  created_at:        string
  updated_at:        string
  // joined
  booking_code?:     string
  approver_name?:    string | null
}

export interface Expense {
  id:               string
  title:            string
  category:         ExpenseCategory
  amount:           number
  paid_method:      ExpensePaidMethod
  description:      string | null
  receipt_url:      string | null
  expense_date:     string
  status:           ExpenseStatus
  submitted_by:     string
  approved_by:      string | null
  approved_at:      string | null
  rejection_reason: string | null
  created_at:       string
  updated_at:       string
  // joined
  submitter_name?:  string
  approver_name?:   string | null
}

export interface FinanceSummary {
  pending_slips:    number
  pending_refunds:  number
  pending_expenses: number
  total_revenue:    number   // payments success ของเดือนนี้
  total_expenses:   number   // expenses approved ของเดือนนี้
  total_refunds:    number   // refunds approved ของเดือนนี้
}

// ── Store ───────────────────────────────────────────────────────
export const useFinanceStore = defineStore('finance', () => {

  // ── State ─────────────────────────────────────────────────
  const refunds  = ref<RefundRequest[]>([])
  const expenses = ref<Expense[]>([])
  const summary  = ref<FinanceSummary>({
    pending_slips:    0,
    pending_refunds:  0,
    pending_expenses: 0,
    total_revenue:    0,
    total_expenses:   0,
    total_refunds:    0,
  })
  const loading  = ref(false)
  const saving   = ref(false)
  const error    = ref<string | null>(null)

  // ── Getters ────────────────────────────────────────────────
  const pendingRefunds  = computed(() => refunds.value.filter(r => r.status === 'pending'))
  const pendingExpenses = computed(() => expenses.value.filter(e => e.status === 'pending'))

  // ── Fetch Refunds ──────────────────────────────────────────
  async function fetchRefunds(status?: RefundStatus) {
    loading.value = true
    error.value   = null
    try {
      let q = supabase
        .from('refund_requests')
        .select(`
          *,
          booking:bookings!refund_requests_booking_id_fkey(booking_code),
          approver:profiles!refund_requests_approved_by_fkey(first_name_th, last_name_th)
        `)
        .order('created_at', { ascending: false })

      if (status) q = q.eq('status', status)

      const { data, error: err } = await q
      if (err) throw err

      refunds.value = (data ?? []).map((r: any) => ({
        ...r,
        booking_code:  r.booking?.booking_code ?? null,
        approver_name: r.approver
          ? `${r.approver.first_name_th} ${r.approver.last_name_th}`
          : null,
      }))
    } catch (e: any) {
      error.value = e.message
    } finally {
      loading.value = false
    }
  }

  // ── Approve Refund ─────────────────────────────────────────
  async function approveRefund(refundId: string) {
    saving.value = true
    error.value  = null
    try {
      const { data: { session } } = await supabase.auth.getSession()
      const now = new Date().toISOString()

      const { error: err } = await supabase
        .from('refund_requests')
        .update({
          status:      'approved',
          approved_by: session?.user.id,
          approved_at: now,
        })
        .eq('id', refundId)

      if (err) throw err

      const idx = refunds.value.findIndex(r => r.id === refundId)
      if (idx >= 0) {
        const r = refunds.value[idx]
        if (r) {
          r.status      = 'approved'
          r.approved_at = now
        }
      }
    } catch (e: any) {
      error.value = e.message
      throw e
    } finally {
      saving.value = false
    }
  }

  // ── Reject Refund ──────────────────────────────────────────
  async function rejectRefund(refundId: string, reason: string) {
    saving.value = true
    error.value  = null
    try {
      const { data: { session } } = await supabase.auth.getSession()
      const now = new Date().toISOString()

      const { error: err } = await supabase
        .from('refund_requests')
        .update({
          status:           'rejected',
          approved_by:      session?.user.id,
          approved_at:      now,
          rejection_reason: reason,
        })
        .eq('id', refundId)

      if (err) throw err

      const idx = refunds.value.findIndex(r => r.id === refundId)
      if (idx >= 0) {
        const r = refunds.value[idx]
        if (r) {
          r.status           = 'rejected'
          r.rejection_reason = reason
        }
      }
    } catch (e: any) {
      error.value = e.message
      throw e
    } finally {
      saving.value = false
    }
  }

  // ── Mark Refund Completed ──────────────────────────────────
  async function completeRefund(refundId: string) {
    saving.value = true
    error.value  = null
    try {
      const now = new Date().toISOString()
      const { error: err } = await supabase
        .from('refund_requests')
        .update({ status: 'completed', completed_at: now })
        .eq('id', refundId)

      if (err) throw err

      const idx = refunds.value.findIndex(r => r.id === refundId)
      if (idx >= 0) {
        const r = refunds.value[idx]
        if (r) r.status = 'completed'
      }
    } catch (e: any) {
      error.value = e.message
      throw e
    } finally {
      saving.value = false
    }
  }

  // ── Fetch Expenses ─────────────────────────────────────────
  async function fetchExpenses(opts?: { status?: ExpenseStatus; category?: ExpenseCategory }) {
    loading.value = true
    error.value   = null
    try {
      let q = supabase
        .from('expenses')
        .select(`
          *,
          submitter:profiles!expenses_submitted_by_fkey(first_name_th, last_name_th),
          approver:profiles!expenses_approved_by_fkey(first_name_th, last_name_th)
        `)
        .order('created_at', { ascending: false })

      if (opts?.status)   q = q.eq('status', opts.status)
      if (opts?.category) q = q.eq('category', opts.category)

      const { data, error: err } = await q
      if (err) throw err

      expenses.value = (data ?? []).map((e: any) => ({
        ...e,
        submitter_name: e.submitter
          ? `${e.submitter.first_name_th} ${e.submitter.last_name_th}`
          : null,
        approver_name: e.approver
          ? `${e.approver.first_name_th} ${e.approver.last_name_th}`
          : null,
      }))
    } catch (e: any) {
      error.value = e.message
    } finally {
      loading.value = false
    }
  }

  // ── Create Expense ─────────────────────────────────────────
  async function createExpense(payload: {
    title:        string
    category:     ExpenseCategory
    amount:       number
    paid_method:  ExpensePaidMethod
    description?: string
    receipt_url?: string
    expense_date: string
  }): Promise<Expense> {
    saving.value = true
    error.value  = null
    try {
      const { data: { session } } = await supabase.auth.getSession()

      const { data, error: err } = await supabase
        .from('expenses')
        .insert({
          ...payload,
          submitted_by: session!.user.id,
          status:       'pending',
        })
        .select(`
          *,
          submitter:profiles!expenses_submitted_by_fkey(first_name_th, last_name_th)
        `)
        .single()

      if (err) throw err

      const newExpense: Expense = {
        ...data,
        submitter_name: data.submitter
          ? `${data.submitter.first_name_th} ${data.submitter.last_name_th}`
          : null,
        approver_name: null,
      }
      expenses.value.unshift(newExpense)
      return newExpense
    } catch (e: any) {
      error.value = e.message
      throw e
    } finally {
      saving.value = false
    }
  }

  // ── Approve Expense ────────────────────────────────────────
  async function approveExpense(expenseId: string) {
    saving.value = true
    error.value  = null
    try {
      const { data: { session } } = await supabase.auth.getSession()
      const now = new Date().toISOString()

      const { error: err } = await supabase
        .from('expenses')
        .update({
          status:      'approved',
          approved_by: session?.user.id,
          approved_at: now,
        })
        .eq('id', expenseId)

      if (err) throw err

      const idx = expenses.value.findIndex(e => e.id === expenseId)
      if (idx >= 0) {
        const e = expenses.value[idx]
        if (e) {
          e.status      = 'approved'
          e.approved_at = now
        }
      }
    } catch (e: any) {
      error.value = e.message
      throw e
    } finally {
      saving.value = false
    }
  }

  // ── Reject Expense ─────────────────────────────────────────
  async function rejectExpense(expenseId: string, reason: string) {
    saving.value = true
    error.value  = null
    try {
      const { data: { session } } = await supabase.auth.getSession()
      const now = new Date().toISOString()

      const { error: err } = await supabase
        .from('expenses')
        .update({
          status:           'rejected',
          approved_by:      session?.user.id,
          approved_at:      now,
          rejection_reason: reason,
        })
        .eq('id', expenseId)

      if (err) throw err

      const idx = expenses.value.findIndex(e => e.id === expenseId)
      if (idx >= 0) {
        const e = expenses.value[idx]
        if (e) {
          e.status           = 'rejected'
          e.rejection_reason = reason
        }
      }
    } catch (e: any) {
      error.value = e.message
      throw e
    } finally {
      saving.value = false
    }
  }

  // ── Fetch Summary (Dashboard + Report) ────────────────────
  async function fetchSummary() {
    loading.value = true
    error.value   = null
    try {
      const startOfMonth = new Date()
      startOfMonth.setDate(1)
      startOfMonth.setHours(0, 0, 0, 0)
      const monthISO = startOfMonth.toISOString()

      const [slipsRes, refundsRes, expensesRes, revenueRes, expTotalRes, refTotalRes] =
        await Promise.all([
          // สลิปรอตรวจ
          supabase.from('payments').select('id', { count: 'exact', head: true }).eq('status', 'pending_review'),
          // refund รออนุมัติ
          supabase.from('refund_requests').select('id', { count: 'exact', head: true }).eq('status', 'pending'),
          // expense รออนุมัติ
          supabase.from('expenses').select('id', { count: 'exact', head: true }).eq('status', 'pending'),
          // รายรับเดือนนี้ (payments success/auto_approved)
          supabase.from('payments').select('amount').in('status', ['success', 'auto_approved']).gte('created_at', monthISO),
          // รายจ่ายที่อนุมัติเดือนนี้
          supabase.from('expenses').select('amount').eq('status', 'approved').gte('created_at', monthISO),
          // refund ที่อนุมัติเดือนนี้
          supabase.from('refund_requests').select('refund_amount').in('status', ['approved', 'completed']).gte('created_at', monthISO),
        ])

      const sumAmount = (rows: any[] | null) =>
        (rows ?? []).reduce((acc: number, r: any) => acc + Number(r.amount ?? r.refund_amount ?? 0), 0)

      summary.value = {
        pending_slips:    slipsRes.count    ?? 0,
        pending_refunds:  refundsRes.count  ?? 0,
        pending_expenses: expensesRes.count ?? 0,
        total_revenue:    sumAmount(revenueRes.data),
        total_expenses:   sumAmount(expTotalRes.data),
        total_refunds:    sumAmount(refTotalRes.data),
      }
    } catch (e: any) {
      error.value = e.message
    } finally {
      loading.value = false
    }
  }

  return {
    // State
    refunds, expenses, summary, loading, saving, error,
    // Getters
    pendingRefunds, pendingExpenses,
    // Actions
    fetchRefunds, approveRefund, rejectRefund, completeRefund,
    fetchExpenses, createExpense, approveExpense, rejectExpense,
    fetchSummary,
  }
})
