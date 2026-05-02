// ============================================================
// auditStore.ts — Pinia Store สำหรับ Audit Log
// Phase D-10 | Admin Module — Tour Booking System
// ============================================================

import { defineStore } from 'pinia'
import { ref } from 'vue'
import { supabase } from '@/lib/supabase'

// ── Types ─────────────────────────────────────────────────────
export interface AuditLog {
  id:         string
  user_id:    string | null
  action:     'INSERT' | 'UPDATE' | 'DELETE'
  table_name: string
  record_id:  string | null
  old_data:   Record<string, any> | null
  new_data:   Record<string, any> | null
  ip_address: string | null
  user_agent: string | null
  created_at: string
  // joined
  actor_name:  string | null   // first_name_th + last_name_th
  actor_email: string | null
}

export interface AuditFilters {
  table_name?: string
  action?:     'INSERT' | 'UPDATE' | 'DELETE' | ''
  user_id?:    string
  date_from?:  string   // ISO date YYYY-MM-DD
  date_to?:    string
  search?:     string   // ค้นหา record_id หรือ actor_email
}

const PAGE_SIZE = 50

// ── Store ─────────────────────────────────────────────────────
export const useAuditStore = defineStore('audit', () => {

  // ── State ──────────────────────────────────────────────────
  const logs        = ref<AuditLog[]>([])
  const loading     = ref(false)
  const error       = ref<string | null>(null)
  const page        = ref(1)
  const hasMore     = ref(false)
  const totalCount  = ref(0)

  // ── Actions ────────────────────────────────────────────────

  /** โหลด audit logs พร้อม filters + pagination */
  async function fetchLogs(filters: AuditFilters = {}, resetPage = true) {
    loading.value = true
    error.value   = null

    if (resetPage) {
      page.value = 1
      logs.value = []
    }

    try {
      let query = supabase
        .from('audit_logs')
        .select(`
          id, user_id, action, table_name, record_id,
          old_data, new_data, ip_address, user_agent, created_at,
          profiles!audit_logs_user_id_fkey(first_name_th, last_name_th, email)
        `, { count: 'exact' })
        .order('created_at', { ascending: false })
        .range((page.value - 1) * PAGE_SIZE, page.value * PAGE_SIZE - 1)

      // Apply filters
      if (filters.table_name) query = query.eq('table_name', filters.table_name)
      if (filters.action)     query = query.eq('action', filters.action)
      if (filters.user_id)    query = query.eq('user_id', filters.user_id)
      if (filters.date_from)  query = query.gte('created_at', filters.date_from + 'T00:00:00')
      if (filters.date_to)    query = query.lte('created_at', filters.date_to   + 'T23:59:59')
      if (filters.search)     query = query.or(
        `record_id.ilike.%${filters.search}%`
      )

      const { data, error: err, count } = await query

      if (err) throw err

      const mapped: AuditLog[] = (data ?? []).map((l: any) => ({
        id:         l.id,
        user_id:    l.user_id,
        action:     l.action,
        table_name: l.table_name,
        record_id:  l.record_id,
        old_data:   l.old_data,
        new_data:   l.new_data,
        ip_address: l.ip_address,
        user_agent: l.user_agent,
        created_at: l.created_at,
        actor_name:  l.profiles
          ? `${l.profiles.first_name_th ?? ''} ${l.profiles.last_name_th ?? ''}`.trim()
          : null,
        actor_email: l.profiles?.email ?? null,
      }))

      if (resetPage) {
        logs.value = mapped
      } else {
        logs.value.push(...mapped)
      }

      totalCount.value = count ?? 0
      hasMore.value    = logs.value.length < (count ?? 0)
    } catch (e: any) {
      error.value = e.message
    } finally {
      loading.value = false
    }
  }

  /** โหลดหน้าถัดไป */
  async function loadMore(filters: AuditFilters = {}) {
    page.value++
    await fetchLogs(filters, false)
  }

  /** Tables ที่มีใน audit_logs (สำหรับ filter dropdown) */
  const AUDITABLE_TABLES = [
    'roles', 'user_roles', 'system_settings',
    'tours', 'packages', 'bookings', 'payments',
    'refund_requests',
  ] as const

  return {
    logs, loading, error, page, hasMore, totalCount,
    fetchLogs, loadMore,
    AUDITABLE_TABLES,
    PAGE_SIZE,
  }
})
