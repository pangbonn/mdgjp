// ============================================================
// csStore.ts — Pinia Store สำหรับ Customer Service Module
// CS Module | Staff Web — Tour Booking System
//
// Schema ref: 015_cs_module.sql
// ============================================================

import { defineStore } from 'pinia'
import { ref, computed } from 'vue'
import { supabase } from '@/lib/supabase'

// ── Types ────────────────────────────────────────────────────────

export type TicketStatus   = 'open' | 'in_progress' | 'resolved' | 'closed'
export type TicketPriority = 'low' | 'medium' | 'high' | 'urgent'
export type TicketChannel  = 'direct' | 'line' | 'facebook' | 'phone' | 'email' | 'walk_in'

export interface SupportTicket {
  id:           string
  customer_id:  string
  booking_id:   string | null
  channel:      TicketChannel
  subject:      string
  status:       TicketStatus
  priority:     TicketPriority
  assigned_to:  string | null
  resolved_at:  string | null
  created_at:   string
  updated_at:   string
  // joined
  customer_name:   string
  booking_code:    string | null
  assigned_name:   string | null
  message_count:   number
}

export interface TicketMessage {
  id:          string
  ticket_id:   string
  sender_id:   string
  body:        string
  is_internal: boolean
  attachments: string[]
  created_at:  string
  // joined
  sender_name: string
  sender_is_staff: boolean
}

export interface StaffMember {
  id:   string
  name: string
}

// ── Store ──────────────────────────────────────────────────────────
export const useCsStore = defineStore('cs', () => {

  // ── State ────────────────────────────────────────────────
  const tickets        = ref<SupportTicket[]>([])
  const activeTicket   = ref<SupportTicket | null>(null)
  const messages       = ref<TicketMessage[]>([])
  const staffList      = ref<StaffMember[]>([])
  const loading        = ref(false)
  const saving         = ref(false)
  const error          = ref<string | null>(null)

  // ── Getters ──────────────────────────────────────────────
  const openTickets       = computed(() => tickets.value.filter(t => t.status === 'open'))
  const inProgressTickets = computed(() => tickets.value.filter(t => t.status === 'in_progress'))
  const urgentTickets     = computed(() => tickets.value.filter(t => t.priority === 'urgent' && t.status !== 'closed'))

  // ── Fetch Tickets ─────────────────────────────────────────
  async function fetchTickets(statusFilter?: TicketStatus | TicketStatus[]) {
    loading.value = true
    error.value   = null
    try {
      let q = supabase
        .from('support_tickets')
        .select(`
          *,
          customer:profiles!support_tickets_customer_id_fkey(first_name_th, last_name_th),
          booking:bookings!support_tickets_booking_id_fkey(booking_code),
          assignee:profiles!support_tickets_assigned_to_fkey(first_name_th, last_name_th),
          message_count:ticket_messages(count)
        `)
        .order('priority', { ascending: false })
        .order('created_at',  { ascending: false })

      if (statusFilter) {
        if (Array.isArray(statusFilter)) q = q.in('status', statusFilter)
        else q = q.eq('status', statusFilter)
      }

      const { data, error: err } = await q
      if (err) throw err

      tickets.value = (data ?? []).map((t: any) => ({
        ...t,
        customer_name: t.customer
          ? `${t.customer.first_name_th} ${t.customer.last_name_th}`
          : '—',
        booking_code:  t.booking?.booking_code ?? null,
        assigned_name: t.assignee
          ? `${t.assignee.first_name_th} ${t.assignee.last_name_th}`
          : null,
        message_count: t.message_count?.[0]?.count ?? 0,
      }))
    } catch (e: any) {
      error.value = e.message
    } finally {
      loading.value = false
    }
  }

  // ── Fetch Ticket Detail + Messages ───────────────────────
  async function fetchTicketDetail(ticketId: string) {
    loading.value = true
    error.value   = null
    try {
      const [ticketRes, msgRes] = await Promise.all([
        supabase
          .from('support_tickets')
          .select(`
            *,
            customer:profiles!support_tickets_customer_id_fkey(first_name_th, last_name_th),
            booking:bookings!support_tickets_booking_id_fkey(booking_code),
            assignee:profiles!support_tickets_assigned_to_fkey(first_name_th, last_name_th)
          `)
          .eq('id', ticketId)
          .single(),
        supabase
          .from('ticket_messages')
          .select(`
            *,
            sender:profiles!ticket_messages_sender_id_fkey(first_name_th, last_name_th, role)
          `)
          .eq('ticket_id', ticketId)
          .order('created_at', { ascending: true }),
      ])

      if (ticketRes.error) throw ticketRes.error
      if (msgRes.error)    throw msgRes.error

      const t = ticketRes.data
      activeTicket.value = {
        ...t,
        customer_name: t.customer
          ? `${t.customer.first_name_th} ${t.customer.last_name_th}`
          : '—',
        booking_code:  t.booking?.booking_code ?? null,
        assigned_name: t.assignee
          ? `${t.assignee.first_name_th} ${t.assignee.last_name_th}`
          : null,
        message_count: 0,
      }

      messages.value = (msgRes.data ?? []).map((m: any) => ({
        ...m,
        attachments:      m.attachments ?? [],
        sender_name:      m.sender
          ? `${m.sender.first_name_th} ${m.sender.last_name_th}`
          : '—',
        sender_is_staff:  m.sender?.role !== 'customer',
      }))
    } catch (e: any) {
      error.value = e.message
    } finally {
      loading.value = false
    }
  }

  // ── Create Ticket ─────────────────────────────────────────
  async function createTicket(payload: {
    customer_id: string
    booking_id?:  string
    channel:      TicketChannel
    subject:      string
    priority:     TicketPriority
    body:         string          // first message
  }) {
    saving.value = true
    error.value  = null
    try {
      const { data: { session } } = await supabase.auth.getSession()

      const { data: ticket, error: tErr } = await supabase
        .from('support_tickets')
        .insert({
          customer_id: payload.customer_id,
          booking_id:  payload.booking_id ?? null,
          channel:     payload.channel,
          subject:     payload.subject,
          priority:    payload.priority,
          status:      'open',
        })
        .select()
        .single()

      if (tErr) throw tErr

      // Insert opening message
      await supabase.from('ticket_messages').insert({
        ticket_id:   ticket.id,
        sender_id:   session!.user.id,
        body:        payload.body,
        is_internal: false,
      })

      await fetchTickets()
    } catch (e: any) {
      error.value = e.message
      throw e
    } finally {
      saving.value = false
    }
  }

  // ── Update Status ─────────────────────────────────────────
  async function updateStatus(ticketId: string, status: TicketStatus) {
    saving.value = true
    error.value  = null
    try {
      const patch: any = { status }
      if (status === 'resolved') patch.resolved_at = new Date().toISOString()
      if (status === 'in_progress' && activeTicket.value?.status === 'open') {
        // auto-assign to current user if unassigned
        if (!activeTicket.value.assigned_to) {
          const { data: { session } } = await supabase.auth.getSession()
          patch.assigned_to = session!.user.id
        }
      }

      const { error: err } = await supabase
        .from('support_tickets')
        .update(patch)
        .eq('id', ticketId)

      if (err) throw err

      if (activeTicket.value?.id === ticketId) {
        Object.assign(activeTicket.value, patch)
      }
      const idx = tickets.value.findIndex(t => t.id === ticketId)
      if (idx >= 0) Object.assign(tickets.value[idx]!, patch)
    } catch (e: any) {
      error.value = e.message
      throw e
    } finally {
      saving.value = false
    }
  }

  // ── Assign Ticket ─────────────────────────────────────────
  async function assignTicket(ticketId: string, staffId: string | null) {
    saving.value = true
    error.value  = null
    try {
      const { error: err } = await supabase
        .from('support_tickets')
        .update({ assigned_to: staffId })
        .eq('id', ticketId)

      if (err) throw err

      const staff = staffList.value.find(s => s.id === staffId)
      if (activeTicket.value?.id === ticketId) {
        activeTicket.value.assigned_to   = staffId
        activeTicket.value.assigned_name = staff?.name ?? null
      }
    } catch (e: any) {
      error.value = e.message
      throw e
    } finally {
      saving.value = false
    }
  }

  // ── Add Message / Internal Note ───────────────────────────
  async function addMessage(ticketId: string, body: string, isInternal: boolean) {
    saving.value = true
    error.value  = null
    try {
      const { data: { session } } = await supabase.auth.getSession()

      const { data, error: err } = await supabase
        .from('ticket_messages')
        .insert({
          ticket_id:   ticketId,
          sender_id:   session!.user.id,
          body,
          is_internal: isInternal,
        })
        .select(`
          *,
          sender:profiles!ticket_messages_sender_id_fkey(first_name_th, last_name_th, role)
        `)
        .single()

      if (err) throw err

      messages.value.push({
        ...data,
        attachments:     data.attachments ?? [],
        sender_name:     data.sender
          ? `${data.sender.first_name_th} ${data.sender.last_name_th}`
          : '—',
        sender_is_staff: data.sender?.role !== 'customer',
      })

      // auto move to in_progress when first reply
      if (!isInternal && activeTicket.value?.status === 'open') {
        await updateStatus(ticketId, 'in_progress')
      }
    } catch (e: any) {
      error.value = e.message
      throw e
    } finally {
      saving.value = false
    }
  }

  // ── Fetch Staff List (for assign dropdown) ────────────────
  async function fetchStaffList() {
    try {
      const { data, error: err } = await supabase
        .from('profiles')
        .select('id, first_name_th, last_name_th')
        .eq('is_active', true)
        .neq('role', 'customer')
        .order('first_name_th')

      if (err) throw err
      staffList.value = (data ?? []).map((p: any) => ({
        id:   p.id,
        name: `${p.first_name_th} ${p.last_name_th}`,
      }))
    } catch (e: any) {
      error.value = e.message
    }
  }

  function clearActiveTicket() {
    activeTicket.value = null
    messages.value     = []
  }

  return {
    // State
    tickets, activeTicket, messages, staffList, loading, saving, error,
    // Getters
    openTickets, inProgressTickets, urgentTickets,
    // Actions
    fetchTickets, fetchTicketDetail, createTicket,
    updateStatus, assignTicket, addMessage,
    fetchStaffList, clearActiveTicket,
  }
})
