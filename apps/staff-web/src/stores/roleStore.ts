// ============================================================
// roleStore.ts — Pinia Store สำหรับ Role Management
// Phase B-7 | Admin Module — Tour Booking System
// ============================================================

import { defineStore } from 'pinia'
import { ref, computed } from 'vue'
import { supabase } from '@/lib/supabase'

// ── Types ─────────────────────────────────────────────────────
export interface Permission {
  id:         string
  code:       string
  name_th:    string
  module:     string
  action:     string
  sort_order: number
}

export interface Role {
  id:          string
  name:        string
  description: string | null
  color:       string
  is_system:   boolean
  is_active:   boolean
  created_at:  string
  updated_at:  string
  // joined
  staff_count:      number
  permissions:      string[]    // permission IDs (ใช้กับ PermissionMatrix)
  permissionCodes:  string[]    // permission codes เช่น "bookings.view" (ใช้กับ RoleCard)
}

export interface CreateRolePayload {
  name:           string
  description?:   string
  color:          string
  permission_ids: string[]
}

export interface UpdateRolePayload extends CreateRolePayload {
  id: string
}

// ── Store ─────────────────────────────────────────────────────
export const useRoleStore = defineStore('role', () => {

  // ── State ──────────────────────────────────────────────────
  const roles          = ref<Role[]>([])
  const allPermissions = ref<Permission[]>([])
  const loading        = ref(false)
  const saving         = ref(false)
  const error          = ref<string | null>(null)

  // ── Getters ────────────────────────────────────────────────
  const systemRoles = computed(() => roles.value.filter(r => r.is_system))
  const customRoles = computed(() => roles.value.filter(r => !r.is_system))

  function getRoleById(id: string) {
    return roles.value.find(r => r.id === id)
  }

  // ── Actions ────────────────────────────────────────────────

  /** โหลด roles ทั้งหมด + staff_count + permissions ของแต่ละ role */
  async function fetchRoles() {
    loading.value = true
    error.value   = null
    try {
      // ดึง roles พร้อม count staff ที่ใช้แต่ละ role
      const { data: rolesData, error: rolesErr } = await supabase
        .from('roles')
        .select(`
          id, name, description, color, is_system, is_active, created_at, updated_at,
          user_roles(count),
          role_permissions(permission_id, permissions(code))
        `)
        .order('is_system', { ascending: false })
        .order('name')

      if (rolesErr) throw rolesErr

      roles.value = (rolesData ?? []).map((r: any) => ({
        id:          r.id,
        name:        r.name,
        description: r.description,
        color:       r.color,
        is_system:   r.is_system,
        is_active:   r.is_active,
        created_at:  r.created_at,
        updated_at:  r.updated_at,
        staff_count:     r.user_roles?.[0]?.count ?? 0,
        permissions:     (r.role_permissions ?? []).map((rp: any) => rp.permission_id),
        permissionCodes: (r.role_permissions ?? []).map((rp: any) => rp.permissions?.code ?? ''),
      }))
    } catch (e: any) {
      error.value = e.message
    } finally {
      loading.value = false
    }
  }

  /** โหลด permissions ทั้งหมด (สำหรับ PermissionMatrix) */
  async function fetchAllPermissions() {
    if (allPermissions.value.length > 0) return  // cache แล้ว

    const { data, error: err } = await supabase
      .from('permissions')
      .select('id, code, name_th, module, action, sort_order')
      .order('sort_order')

    if (err) throw err
    allPermissions.value = data ?? []
  }

  /** สร้าง Role ใหม่ + assign permissions */
  async function createRole(payload: CreateRolePayload): Promise<string> {
    saving.value = true
    error.value  = null
    try {
      // 1. INSERT role
      const { data: newRole, error: roleErr } = await supabase
        .from('roles')
        .insert({
          name:        payload.name,
          description: payload.description ?? null,
          color:       payload.color,
          is_system:   false,
        })
        .select('id')
        .single()

      if (roleErr) throw roleErr

      // 2. INSERT role_permissions
      if (payload.permission_ids.length > 0) {
        const { error: permErr } = await supabase
          .from('role_permissions')
          .insert(
            payload.permission_ids.map(pid => ({
              role_id:       newRole.id,
              permission_id: pid,
            }))
          )
        if (permErr) throw permErr
      }

      // 3. refresh local state
      await fetchRoles()
      return newRole.id
    } catch (e: any) {
      error.value = e.message
      throw e
    } finally {
      saving.value = false
    }
  }

  /** แก้ไข Role + sync permissions */
  async function updateRole(payload: UpdateRolePayload): Promise<void> {
    saving.value = true
    error.value  = null
    try {
      // 1. UPDATE role info
      const { error: roleErr } = await supabase
        .from('roles')
        .update({
          name:        payload.name,
          description: payload.description ?? null,
          color:       payload.color,
        })
        .eq('id', payload.id)

      if (roleErr) throw roleErr

      // 2. DELETE existing role_permissions แล้ว INSERT ใหม่ (sync)
      const { error: delErr } = await supabase
        .from('role_permissions')
        .delete()
        .eq('role_id', payload.id)

      if (delErr) throw delErr

      if (payload.permission_ids.length > 0) {
        const { error: permErr } = await supabase
          .from('role_permissions')
          .insert(
            payload.permission_ids.map(pid => ({
              role_id:       payload.id,
              permission_id: pid,
            }))
          )
        if (permErr) throw permErr
      }

      // 3. refresh
      await fetchRoles()
    } catch (e: any) {
      error.value = e.message
      throw e
    } finally {
      saving.value = false
    }
  }

  /** ลบ Role (เฉพาะ Custom role — is_system = false) */
  async function deleteRole(id: string): Promise<void> {
    const role = getRoleById(id)
    if (!role) throw new Error('ไม่พบ Role')
    // B-8: ป้องกัน ลบ system role
    if (role.is_system) throw new Error('ไม่สามารถลบ System Role ได้')
    if (role.staff_count > 0) {
      throw new Error(`ไม่สามารถลบได้ — มี Staff ${role.staff_count} คนใช้ Role นี้อยู่`)
    }

    saving.value = true
    error.value  = null
    try {
      const { error: err } = await supabase
        .from('roles')
        .delete()
        .eq('id', id)
        .eq('is_system', false)   // double-check ระดับ query

      if (err) throw err
      roles.value = roles.value.filter(r => r.id !== id)
    } catch (e: any) {
      error.value = e.message
      throw e
    } finally {
      saving.value = false
    }
  }

  /** ตรวจชื่อ role ซ้ำ (ใช้ใน Yup async validation) */
  async function isNameUnique(name: string, excludeId?: string): Promise<boolean> {
    const { data } = await supabase
      .from('roles')
      .select('id')
      .ilike('name', name)    // case-insensitive
      .limit(1)

    if (!data?.length) return true
    if (excludeId && data[0]?.id === excludeId) return true
    return false
  }

  return {
    // State
    roles, allPermissions, loading, saving, error,
    // Getters
    systemRoles, customRoles, getRoleById,
    // Actions
    fetchRoles, fetchAllPermissions,
    createRole, updateRole, deleteRole, isNameUnique,
  }
})
