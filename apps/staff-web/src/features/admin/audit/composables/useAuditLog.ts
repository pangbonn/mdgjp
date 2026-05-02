// ============================================================
// useAuditLog.ts — Composable สำหรับ Audit Log UI
// Phase D | Admin Module — Tour Booking System
// ============================================================

import { ref } from 'vue'
import { storeToRefs } from 'pinia'
import { useAuditStore } from '@/stores/auditStore'
import type { AuditFilters } from '@/stores/auditStore'

export function useAuditLog() {
  const auditStore = useAuditStore()
  const { logs, loading, hasMore, totalCount } = storeToRefs(auditStore)

  // ── Filters ───────────────────────────────────────────────
  const filters = ref<AuditFilters>({
    table_name: '',
    action:     '',
    user_id:    '',
    date_from:  '',
    date_to:    '',
    search:     '',
  })

  // ── Expanded rows (detail view) ───────────────────────────
  const expandedIds = ref<Set<string>>(new Set())

  function toggleExpand(id: string) {
    if (expandedIds.value.has(id)) {
      expandedIds.value.delete(id)
    } else {
      expandedIds.value.add(id)
    }
  }

  function isExpanded(id: string) {
    return expandedIds.value.has(id)
  }

  // ── Actions ───────────────────────────────────────────────
  async function applyFilters() {
    expandedIds.value.clear()
    await auditStore.fetchLogs(filters.value, true)
  }

  async function resetFilters() {
    filters.value = { table_name: '', action: '', user_id: '', date_from: '', date_to: '', search: '' }
    expandedIds.value.clear()
    await auditStore.fetchLogs({}, true)
  }

  async function loadMore() {
    await auditStore.loadMore(filters.value)
  }

  async function init() {
    await auditStore.fetchLogs({}, true)
  }

  // Action badge styles
  const ACTION_STYLES: Record<string, string> = {
    INSERT: 'badge-success',
    UPDATE: 'badge-warning',
    DELETE: 'badge-error',
  }

  function actionStyle(action: string) {
    return ACTION_STYLES[action] ?? 'badge-ghost'
  }

  return {
    // Store (reactive refs via storeToRefs)
    logs, loading, hasMore, totalCount,
    AUDITABLE_TABLES: auditStore.AUDITABLE_TABLES,

    // Filters
    filters, applyFilters, resetFilters, loadMore,

    // Expand
    expandedIds, toggleExpand, isExpanded,

    // Helpers
    actionStyle, init,
  }
}
