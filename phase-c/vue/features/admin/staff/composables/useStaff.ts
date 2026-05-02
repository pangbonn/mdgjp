// ============================================================
// useStaff.ts — Composable สำหรับ Staff Management UI
// Phase C-8 | Admin Module — Tour Booking System
//
// ห่อ staffStore เพิ่ม UI logic: search/filter, toast, dialogs, nav
// ใช้ใน StaffListPage, StaffCreatePage, StaffEditPage
// ============================================================

import { ref, computed } from 'vue'
import { useRouter } from 'vue-router'
import { useStaffStore } from '@/stores/staffStore'
import { useRoleStore } from '@/stores/roleStore'
import { useAuthStore } from '@/stores/authStore'
import type { UpdateStaffPayload } from '@/stores/staffStore'

export function useStaff() {
  const router     = useRouter()
  const staffStore = useStaffStore()
  const roleStore  = useRoleStore()
  const authStore  = useAuthStore()

  // ── Search / Filter ───────────────────────────────────────
  const searchQuery    = ref('')
  const filterRoleId   = ref('')     // '' = ทั้งหมด
  const filterDept     = ref('')     // '' = ทั้งหมด
  const filterStatus   = ref<'all' | 'active' | 'suspended'>('all')

  const filteredStaff = computed(() => {
    let list = staffStore.staffList

    // Filter by status
    if (filterStatus.value === 'active')    list = list.filter(s => s.is_active)
    if (filterStatus.value === 'suspended') list = list.filter(s => !s.is_active)

    // Filter by role
    if (filterRoleId.value) {
      list = list.filter(s => s.roles.some(r => r.role_id === filterRoleId.value))
    }

    // Filter by department
    if (filterDept.value) {
      list = list.filter(s =>
        (s.department ?? '').toLowerCase() === filterDept.value.toLowerCase()
      )
    }

    // Search
    const q = searchQuery.value.trim().toLowerCase()
    if (q) {
      list = list.filter(s =>
        `${s.first_name_th} ${s.last_name_th}`.toLowerCase().includes(q) ||
        (s.first_name_en ?? '').toLowerCase().includes(q) ||
        (s.last_name_en  ?? '').toLowerCase().includes(q) ||
        s.email.toLowerCase().includes(q) ||
        (s.employee_code ?? '').toLowerCase().includes(q)
      )
    }

    return list
  })

  // Unique departments สำหรับ dropdown filter
  const departments = computed(() => {
    const depts = staffStore.staffList
      .map(s => s.department)
      .filter((d): d is string => !!d)
    return [...new Set(depts)].sort()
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
      await staffStore.suspendStaff(suspendTarget.value.id, suspendReason.value || undefined)
      showToast('success', `ระงับ Staff "${suspendTarget.value.name}" แล้ว`)
      suspendTarget.value = null
    } catch (e: any) {
      showToast('error', e.message ?? 'ระงับไม่สำเร็จ')
    } finally {
      suspendLoading.value = false
    }
  }

  // ── Activate ──────────────────────────────────────────────
  async function activateStaff(id: string, name: string) {
    try {
      await staffStore.activateStaff(id)
      showToast('success', `เปิดใช้งาน Staff "${name}" แล้ว`)
    } catch (e: any) {
      showToast('error', e.message ?? 'เปิดใช้งานไม่สำเร็จ')
    }
  }

  // ── Update Staff ──────────────────────────────────────────
  async function updateStaff(payload: UpdateStaffPayload): Promise<boolean> {
    try {
      await staffStore.updateStaff(payload)
      showToast('success', 'บันทึกข้อมูล Staff แล้ว')
      return true
    } catch (e: any) {
      showToast('error', e.message ?? 'บันทึกไม่สำเร็จ')
      return false
    }
  }

  // ── Update Roles ──────────────────────────────────────────
  async function updateStaffRoles(staffId: string, roleIds: string[]): Promise<boolean> {
    try {
      await staffStore.updateStaffRoles(staffId, roleIds, authStore.user?.id ?? '')
      showToast('success', 'อัปเดต Roles แล้ว')
      return true
    } catch (e: any) {
      showToast('error', e.message ?? 'อัปเดต Roles ไม่สำเร็จ')
      return false
    }
  }

  // ── Reset Password ────────────────────────────────────────
  async function resetPassword(id: string, name: string): Promise<void> {
    try {
      await staffStore.resetPassword(id)
      showToast('success', `ส่งอีเมล Reset Password ไปยัง "${name}" แล้ว`)
    } catch (e: any) {
      showToast('error', e.message ?? 'ส่ง Reset Password ไม่สำเร็จ')
    }
  }

  // ── Init ──────────────────────────────────────────────────
  async function init() {
    await Promise.all([
      staffStore.fetchStaff(),
      roleStore.fetchRoles(),
    ])
  }

  // ── Navigation ────────────────────────────────────────────
  function goToList()         { router.push({ name: 'admin-staff' }) }
  function goToCreate()       { router.push({ name: 'admin-staff-create' }) }
  function goToEdit(id: string) { router.push({ name: 'admin-staff-edit', params: { id } }) }

  return {
    // Store passthrough
    staffList:   staffStore.staffList,
    loading:     staffStore.loading,
    saving:      staffStore.saving,
    storeError:  staffStore.error,
    activeStaff: staffStore.activeStaff,
    suspendedStaff: staffStore.suspendedStaff,
    getStaffById: staffStore.getStaffById,
    isEmailUnique: staffStore.isEmailUnique,

    // Roles (from roleStore)
    allRoles:    roleStore.roles,

    // Search/Filter
    searchQuery, filterRoleId, filterDept, filterStatus,
    filteredStaff, departments,

    // Toast
    toast,

    // Suspend dialog
    suspendTarget, suspendReason, suspendLoading,
    requestSuspend, cancelSuspend, confirmSuspend,

    // Actions
    activateStaff, updateStaff, updateStaffRoles, resetPassword,
    init,

    // Nav
    goToList, goToCreate, goToEdit,
  }
}
