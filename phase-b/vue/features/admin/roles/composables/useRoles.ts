// ============================================================
// useRoles.ts — Composable สำหรับ Role Management UI
// Phase B-8 | Admin Module — Tour Booking System
//
// ห่อ roleStore เพิ่ม UI logic: dialog confirm, toast, search filter
// ใช้ใน RoleListPage, RoleEditorPage
// ============================================================

import { ref, computed } from 'vue'
import { useRouter } from 'vue-router'
import { useRoleStore } from '@/stores/roleStore'
import type { CreateRolePayload, UpdateRolePayload } from '@/stores/roleStore'

export function useRoles() {
  const router    = useRouter()
  const roleStore = useRoleStore()

  // ── Search / Filter ───────────────────────────────────────
  const searchQuery = ref('')

  const filteredRoles = computed(() => {
    const q = searchQuery.value.trim().toLowerCase()
    if (!q) return roleStore.roles
    return roleStore.roles.filter(r =>
      r.name.toLowerCase().includes(q) ||
      (r.description ?? '').toLowerCase().includes(q)
    )
  })

  // ── Toast notifications (ใช้กับ DaisyUI toast หรือ custom) ──
  const toast = ref<{ type: 'success' | 'error'; message: string } | null>(null)

  function showToast(type: 'success' | 'error', message: string) {
    toast.value = { type, message }
    setTimeout(() => { toast.value = null }, 3000)
  }

  // ── Delete confirmation dialog ────────────────────────────
  const deleteTarget = ref<{ id: string; name: string } | null>(null)
  const deleteLoading = ref(false)

  function requestDelete(id: string, name: string) {
    deleteTarget.value = { id, name }
  }

  function cancelDelete() {
    deleteTarget.value = null
  }

  async function confirmDelete() {
    if (!deleteTarget.value) return
    deleteLoading.value = true
    try {
      await roleStore.deleteRole(deleteTarget.value.id)
      showToast('success', `ลบ Role "${deleteTarget.value.name}" แล้ว`)
      deleteTarget.value = null
    } catch (e: any) {
      showToast('error', e.message ?? 'ลบไม่สำเร็จ')
    } finally {
      deleteLoading.value = false
    }
  }

  // ── Create ────────────────────────────────────────────────
  async function createRole(payload: CreateRolePayload): Promise<string | null> {
    try {
      const id = await roleStore.createRole(payload)
      showToast('success', `สร้าง Role "${payload.name}" แล้ว`)
      return id
    } catch (e: any) {
      showToast('error', e.message ?? 'สร้างไม่สำเร็จ')
      return null
    }
  }

  // ── Update ────────────────────────────────────────────────
  async function updateRole(payload: UpdateRolePayload): Promise<boolean> {
    try {
      await roleStore.updateRole(payload)
      showToast('success', `บันทึก Role "${payload.name}" แล้ว`)
      return true
    } catch (e: any) {
      showToast('error', e.message ?? 'บันทึกไม่สำเร็จ')
      return false
    }
  }

  // ── Navigation helpers ────────────────────────────────────
  function goToCreate() {
    router.push({ name: 'admin-role-create' })
  }

  function goToEdit(id: string) {
    router.push({ name: 'admin-role-edit', params: { id } })
  }

  function goToList() {
    router.push({ name: 'admin-roles' })
  }

  // ── Init ──────────────────────────────────────────────────
  async function init() {
    await Promise.all([
      roleStore.fetchRoles(),
      roleStore.fetchAllPermissions(),
    ])
  }

  return {
    // Store passthrough
    roles:          roleStore.roles,
    allPermissions: roleStore.allPermissions,
    loading:        roleStore.loading,
    saving:         roleStore.saving,
    storeError:     roleStore.error,
    systemRoles:    roleStore.systemRoles,
    customRoles:    roleStore.customRoles,
    getRoleById:    roleStore.getRoleById,

    // Search
    searchQuery,
    filteredRoles,

    // Toast
    toast,

    // Delete dialog
    deleteTarget,
    deleteLoading,
    requestDelete,
    cancelDelete,
    confirmDelete,

    // Actions
    createRole,
    updateRole,
    init,

    // Nav
    goToCreate,
    goToEdit,
    goToList,
  }
}
