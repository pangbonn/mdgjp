// ============================================================
// staffStore.ts — Pinia Store สำหรับ Staff Management
// Phase C-8 | Admin Module — Tour Booking System
// ============================================================

import { defineStore } from 'pinia'
import { ref, computed } from 'vue'
import { supabase } from '@/lib/supabase'

// ── Types ─────────────────────────────────────────────────────
export interface StaffRole {
  role_id:     string
  role_name:   string
  role_color:  string
  assigned_at: string
}

export interface Staff {
  id:                  string
  email:               string
  phone:               string | null
  first_name_th:       string
  last_name_th:        string
  first_name_en:       string | null
  last_name_en:        string | null
  avatar_url:          string | null
  employee_code:       string | null
  department:          string | null
  position:            string | null
  phone_internal:      string | null
  start_date:          string | null
  notes:               string | null
  is_active:           boolean
  is_profile_complete: boolean
  deactivated_at:      string | null
  created_at:          string
  // joined
  roles: StaffRole[]
}

export interface UpdateStaffPayload {
  id:             string
  first_name_th:  string
  last_name_th:   string
  first_name_en?: string
  last_name_en?:  string
  phone?:         string
  employee_code?: string
  department?:    string
  position?:      string
  phone_internal?: string
  start_date?:    string
  notes?:         string
  avatar_url?:    string | null
}

// ── Store ─────────────────────────────────────────────────────
export const useStaffStore = defineStore('staff', () => {

  // ── State ──────────────────────────────────────────────────
  const staffList    = ref<Staff[]>([])
  const loading      = ref(false)
  const saving       = ref(false)
  const error        = ref<string | null>(null)

  // ── Getters ────────────────────────────────────────────────
  const activeStaff   = computed(() => staffList.value.filter(s => s.is_active))
  const suspendedStaff = computed(() => staffList.value.filter(s => !s.is_active))

  function getStaffById(id: string) {
    return staffList.value.find(s => s.id === id)
  }

  // ── Actions ────────────────────────────────────────────────

  /** โหลด staff ทั้งหมด (is_staff = true) พร้อม roles */
  async function fetchStaff() {
    loading.value = true
    error.value   = null
    try {
      const { data, error: err } = await supabase
        .from('profiles')
        .select(`
          id, email, phone,
          first_name_th, last_name_th, first_name_en, last_name_en,
          avatar_url, employee_code, department, position,
          phone_internal, start_date, notes,
          is_active, is_profile_complete, deactivated_at, created_at,
          user_roles!user_id(
            assigned_at,
            roles(id, name, color)
          )
        `)
        .eq('is_staff', true)
        .order('first_name_th')

      if (err) throw err

      staffList.value = (data ?? []).map((s: any) => ({
        id:                  s.id,
        email:               s.email,
        phone:               s.phone,
        first_name_th:       s.first_name_th,
        last_name_th:        s.last_name_th,
        first_name_en:       s.first_name_en,
        last_name_en:        s.last_name_en,
        avatar_url:          s.avatar_url,
        employee_code:       s.employee_code,
        department:          s.department,
        position:            s.position,
        phone_internal:      s.phone_internal,
        start_date:          s.start_date,
        notes:               s.notes,
        is_active:           s.is_active,
        is_profile_complete: s.is_profile_complete,
        deactivated_at:      s.deactivated_at,
        created_at:          s.created_at,
        roles: (s.user_roles ?? []).map((ur: any) => ({
          role_id:    ur.roles?.id,
          role_name:  ur.roles?.name,
          role_color: ur.roles?.color,
          assigned_at: ur.assigned_at,
        })).filter((r: StaffRole) => r.role_id),
      }))
    } catch (e: any) {
      error.value = e.message
    } finally {
      loading.value = false
    }
  }

  /** แก้ไขข้อมูล profile ของ staff (ไม่รวม email และ password) */
  async function updateStaff(payload: UpdateStaffPayload): Promise<void> {
    saving.value = true
    error.value  = null
    try {
      const { id, ...fields } = payload
      const updateData: Record<string, any> = {
        first_name_th:  fields.first_name_th,
        last_name_th:   fields.last_name_th,
        first_name_en:  fields.first_name_en ?? null,
        last_name_en:   fields.last_name_en  ?? null,
        phone:          fields.phone          ?? null,
        employee_code:  fields.employee_code  ?? null,
        department:     fields.department     ?? null,
        position:       fields.position       ?? null,
        phone_internal: fields.phone_internal ?? null,
        start_date:     fields.start_date     ?? null,
        notes:          fields.notes          ?? null,
      }
      if ('avatar_url' in fields) updateData.avatar_url = fields.avatar_url
      const { error: err } = await supabase
        .from('profiles')
        .update(updateData)
        .eq('id', id)

      if (err) throw err
      await fetchStaff()
    } catch (e: any) {
      error.value = e.message
      throw e
    } finally {
      saving.value = false
    }
  }

  /** Sync roles ของ staff: DELETE all → INSERT new */
  async function updateStaffRoles(
    staffId: string,
    roleIds: string[],
    assignedBy: string,
  ): Promise<void> {
    saving.value = true
    error.value  = null
    try {
      // DELETE existing
      const { error: delErr } = await supabase
        .from('user_roles')
        .delete()
        .eq('user_id', staffId)

      if (delErr) throw delErr

      // INSERT new
      if (roleIds.length > 0) {
        const { error: insErr } = await supabase
          .from('user_roles')
          .insert(
            roleIds.map(roleId => ({
              user_id:     staffId,
              role_id:     roleId,
              assigned_by: assignedBy,
            }))
          )
        if (insErr) throw insErr
      }

      await fetchStaff()
    } catch (e: any) {
      error.value = e.message
      throw e
    } finally {
      saving.value = false
    }
  }

  /**
   * Suspend Staff — เรียก Edge Function staff-suspend
   * (ต้องใช้ Admin API จึงต้องผ่าน Edge Function)
   */
  async function suspendStaff(staffId: string, reason?: string): Promise<void> {
    saving.value = true
    error.value  = null
    try {
      const { data: { session } } = await supabase.auth.getSession()
      if (!session) throw new Error('Not authenticated')

      const res = await fetch(
        `${import.meta.env.VITE_SUPABASE_URL}/functions/v1/staff-suspend`,
        {
          method:  'POST',
          headers: {
            'Content-Type':  'application/json',
            'Authorization': `Bearer ${session.access_token}`,
          },
          body: JSON.stringify({ staff_id: staffId, reason }),
        }
      )

      const result = await res.json()
      if (!result.success) throw new Error(result.error ?? 'Suspend failed')

      await fetchStaff()
    } catch (e: any) {
      error.value = e.message
      throw e
    } finally {
      saving.value = false
    }
  }

  /** Activate Staff — set is_active = true */
  async function activateStaff(staffId: string): Promise<void> {
    saving.value = true
    error.value  = null
    try {
      const { error: err } = await supabase
        .from('profiles')
        .update({
          is_active:      true,
          deactivated_at: null,
          deactivated_by: null,
        })
        .eq('id', staffId)

      if (err) throw err

      // Supabase Admin: unban user (ผ่าน Edge Function)
      const { data: { session } } = await supabase.auth.getSession()
      if (session) {
        await fetch(
          `${import.meta.env.VITE_SUPABASE_URL}/functions/v1/staff-suspend`,
          {
            method:  'POST',
            headers: {
              'Content-Type':  'application/json',
              'Authorization': `Bearer ${session.access_token}`,
            },
            body: JSON.stringify({ staff_id: staffId, action: 'activate' }),
          }
        )
      }

      await fetchStaff()
    } catch (e: any) {
      error.value = e.message
      throw e
    } finally {
      saving.value = false
    }
  }

  /**
   * Reset Password — เรียก Edge Function staff-reset-password
   */
  async function resetPassword(staffId: string): Promise<void> {
    saving.value = true
    error.value  = null
    try {
      const { data: { session } } = await supabase.auth.getSession()
      if (!session) throw new Error('Not authenticated')

      const res = await fetch(
        `${import.meta.env.VITE_SUPABASE_URL}/functions/v1/staff-reset-password`,
        {
          method:  'POST',
          headers: {
            'Content-Type':  'application/json',
            'Authorization': `Bearer ${session.access_token}`,
          },
          body: JSON.stringify({ staff_id: staffId }),
        }
      )

      const result = await res.json()
      if (!result.success) throw new Error(result.error ?? 'Reset failed')
    } catch (e: any) {
      error.value = e.message
      throw e
    } finally {
      saving.value = false
    }
  }

  /** ตรวจ email ซ้ำ (ใช้ใน Yup async validation) */
  async function isEmailUnique(email: string, excludeId?: string): Promise<boolean> {
    try {
      const { data, error } = await supabase
        .from('profiles')
        .select('id')
        .ilike('email', email)
        .eq('is_staff', true)
        .limit(1)

      if (error) return true
      if (!data?.length) return true
      if (excludeId && data[0]?.id === excludeId) return true
      return false
    } catch {
      return true
    }
  }

  return {
    // State
    staffList, loading, saving, error,
    // Getters
    activeStaff, suspendedStaff, getStaffById,
    // Actions
    fetchStaff,
    updateStaff, updateStaffRoles,
    suspendStaff, activateStaff, resetPassword,
    isEmailUnique,
  }
})
