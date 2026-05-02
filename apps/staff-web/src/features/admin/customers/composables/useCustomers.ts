// ============================================================
// useCustomers.ts — Composable สำหรับ Customer Management UI
// Phase D | Admin Module — Tour Booking System
// ============================================================

import { ref, computed } from 'vue'
import { useRouter } from 'vue-router'
import { useCustomerStore } from '@/stores/customerStore'

export function useCustomers() {
  const router        = useRouter()
  const customerStore = useCustomerStore()

  // ── Search / Filter ───────────────────────────────────────
  const searchQuery  = ref('')
  const filterStatus = ref<'all' | 'active' | 'suspended'>('all')

  const filteredCustomers = computed(() => {
    let list = customerStore.customers

    if (filterStatus.value === 'active')    list = list.filter(c => c.is_active)
    if (filterStatus.value === 'suspended') list = list.filter(c => !c.is_active)

    const q = searchQuery.value.trim().toLowerCase()
    if (q) {
      list = list.filter(c =>
        `${c.first_name_th} ${c.last_name_th}`.toLowerCase().includes(q) ||
        c.email.toLowerCase().includes(q) ||
        (c.phone ?? '').includes(q)
      )
    }
    return list
  })

  // ── Toast ──────────────────────────────────────────────────
  const toast = ref<{ type: 'success' | 'error'; message: string } | null>(null)

  function showToast(type: 'success' | 'error', message: string) {
    toast.value = { type, message }
    setTimeout(() => { toast.value = null }, 3500)
  }

  // ── Suspend Dialog ────────────────────────────────────────
  const suspendTarget  = ref<{ id: string; name: string } | null>(null)
  const suspendReason  = ref('')
  const suspendLoading = ref(false)

  function requestSuspend(id: string, name: string) {
    suspendTarget.value = { id, name }
    suspendReason.value = ''
  }

  function cancelSuspend() {
    suspendTarget.value = null
  }

  async function confirmSuspend() {
    if (!suspendTarget.value) return
    suspendLoading.value = true
    try {
      await customerStore.suspendCustomer(suspendTarget.value.id, suspendReason.value || undefined)
      showToast('success', `ระงับบัญชี "${suspendTarget.value.name}" แล้ว`)
      suspendTarget.value = null
    } catch (e: any) {
      showToast('error', e.message ?? 'ระงับไม่สำเร็จ')
    } finally {
      suspendLoading.value = false
    }
  }

  async function activateCustomer(id: string, name: string) {
    try {
      await customerStore.activateCustomer(id)
      showToast('success', `เปิดใช้งาน "${name}" แล้ว`)
    } catch (e: any) {
      showToast('error', e.message ?? 'เปิดใช้งานไม่สำเร็จ')
    }
  }

  // ── Navigation ────────────────────────────────────────────
  function goToList()           { router.push({ name: 'admin-customers' }) }
  function goToDetail(id: string) { router.push({ name: 'admin-customer-detail', params: { id } }) }

  async function init() {
    await customerStore.fetchCustomers()
  }

  return {
    // Store
    customers:    customerStore.customers,
    loading:      customerStore.loading,
    saving:       customerStore.saving,
    storeError:   customerStore.error,

    // Search/Filter
    searchQuery, filterStatus, filteredCustomers,

    // Toast
    toast,

    // Suspend dialog
    suspendTarget, suspendReason, suspendLoading,
    requestSuspend, cancelSuspend, confirmSuspend,
    activateCustomer,

    // Nav
    goToList, goToDetail, init,
  }
}
