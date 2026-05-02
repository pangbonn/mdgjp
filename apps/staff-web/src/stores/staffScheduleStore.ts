// ============================================================
// staffScheduleStore.ts — Pinia Store สำหรับ Staff Schedule
// ============================================================

import { defineStore } from 'pinia'
import { ref, computed } from 'vue'
import { supabase }      from '@/lib/supabase'

// ── Types ──────────────────────────────────────────────────────
export type ShiftType = 'morning' | 'afternoon' | 'evening' | 'fullday' | 'off' | 'leave'

export interface StaffShift {
  id:         string
  staff_id:   string
  shift_date: string    // YYYY-MM-DD
  shift_type: ShiftType
  start_time: string | null
  end_time:   string | null
  notes:      string | null
  created_by: string | null
  created_at: string
}

export interface WeekPackage {
  id:             string
  name:           string
  tour_name:      string
  departure_date: string   // YYYY-MM-DD
  return_date:    string
  status:         string
}

export interface StaffWithShifts {
  id:            string
  first_name_th: string
  last_name_th:  string
  avatar_url:    string | null
  department:    string | null
  position:      string | null
  is_active:     boolean
  shifts:        Record<string, StaffShift>   // key = YYYY-MM-DD
}

export interface UpsertShiftPayload {
  staff_id:   string
  shift_date: string
  shift_type: ShiftType
  start_time?: string | null
  end_time?:   string | null
  notes?:      string | null
}

// ── Shift config (default times + colors) ─────────────────────
export const SHIFT_CONFIG: Record<ShiftType, {
  label: string
  shortLabel: string
  defaultStart: string
  defaultEnd:   string
  color:    string
  bgClass:  string
  textClass: string
}> = {
  morning:   { label: 'เช้า',     shortLabel: 'เช้า',  defaultStart: '08:00', defaultEnd: '17:00', color: '#F59E0B', bgClass: 'bg-amber-100',   textClass: 'text-amber-800'   },
  afternoon: { label: 'บ่าย',     shortLabel: 'บ่าย',  defaultStart: '13:00', defaultEnd: '22:00', color: '#3B82F6', bgClass: 'bg-blue-100',    textClass: 'text-blue-800'    },
  evening:   { label: 'เย็น',     shortLabel: 'เย็น',  defaultStart: '17:00', defaultEnd: '00:00', color: '#8B5CF6', bgClass: 'bg-violet-100',  textClass: 'text-violet-800'  },
  fullday:   { label: 'เต็มวัน',  shortLabel: 'เต็ม',  defaultStart: '08:00', defaultEnd: '18:00', color: '#10B981', bgClass: 'bg-emerald-100', textClass: 'text-emerald-800' },
  off:       { label: 'หยุด',     shortLabel: 'หยุด',  defaultStart: '',      defaultEnd: '',      color: '#9CA3AF', bgClass: 'bg-base-200',    textClass: 'text-base-content/40' },
  leave:     { label: 'ลา',       shortLabel: 'ลา',    defaultStart: '',      defaultEnd: '',      color: '#EF4444', bgClass: 'bg-red-100',     textClass: 'text-red-700'     },
}

// ── Store ──────────────────────────────────────────────────────
export const useStaffScheduleStore = defineStore('staffSchedule', () => {

  const staffList    = ref<StaffWithShifts[]>([])
  const weekPackages = ref<WeekPackage[]>([])
  // assignmentSet: Set ของ "packageId:staffId" เพื่อ O(1) lookup
  const assignmentSet = ref<Set<string>>(new Set())
  const loading   = ref(false)
  const saving    = ref(false)
  const error     = ref<string | null>(null)

  // ── Computed helpers ──────────────────────────────────────────

  /** packages ที่ออกเดินทางในวันนั้น */
  function packagesOnDate(date: string): WeekPackage[] {
    return weekPackages.value.filter(p => p.departure_date === date)
  }

  /** packages ที่ staff คนนี้ได้รับมอบหมายในวันนั้น */
  function staffPackagesOnDate(staffId: string, date: string): WeekPackage[] {
    return packagesOnDate(date).filter(p => assignmentSet.value.has(`${p.id}:${staffId}`))
  }

  /** staff ที่ assigned ให้ package นี้ */
  function isAssigned(packageId: string, staffId: string): boolean {
    return assignmentSet.value.has(`${packageId}:${staffId}`)
  }

  // ── Fetch staff + shifts + packages + assignments ──────────────
  async function fetchSchedule(dateFrom: string, dateTo: string) {
    loading.value = true
    error.value   = null
    try {
      const [profilesRes, shiftsRes, packagesRes, assignmentsRes] = await Promise.all([
        // 1. staff ทั้งหมด
        supabase
          .from('profiles')
          .select('id, first_name_th, last_name_th, avatar_url, department, position, is_active')
          .eq('is_staff', true)
          .order('first_name_th'),

        // 2. shifts ในช่วงสัปดาห์
        supabase
          .from('staff_shifts')
          .select('*')
          .gte('shift_date', dateFrom)
          .lte('shift_date', dateTo),

        // 3. packages ที่ departure_date อยู่ในสัปดาห์
        supabase
          .from('packages')
          .select('id, name, departure_date, return_date, status, tours(title_th)')
          .gte('departure_date', dateFrom)
          .lte('departure_date', dateTo)
          .neq('status', 'cancelled')
          .order('departure_date'),

        // 4. package_staff assignments สำหรับ packages ในสัปดาห์
        supabase
          .from('package_staff')
          .select('package_id, staff_id'),
      ])

      if (profilesRes.error)   throw profilesRes.error
      if (shiftsRes.error)     throw shiftsRes.error
      if (packagesRes.error)   throw packagesRes.error
      if (assignmentsRes.error) throw assignmentsRes.error

      // Map shifts
      const shiftMap: Record<string, Record<string, StaffShift>> = {}
      for (const s of (shiftsRes.data ?? [])) {
        if (!shiftMap[s.staff_id]) shiftMap[s.staff_id] = {}
        shiftMap[s.staff_id]![s.shift_date] = s
      }

      staffList.value = (profilesRes.data ?? []).map(p => ({
        ...p,
        shifts: shiftMap[p.id] ?? {},
      }))

      // Map packages
      weekPackages.value = (packagesRes.data ?? []).map((p: any) => ({
        id:             p.id,
        name:           p.name,
        tour_name:      (p.tours as any)?.title_th ?? '',
        departure_date: p.departure_date,
        return_date:    p.return_date,
        status:         p.status,
      }))

      // Build assignment set
      const set = new Set<string>()
      for (const a of (assignmentsRes.data ?? [])) {
        set.add(`${a.package_id}:${a.staff_id}`)
      }
      assignmentSet.value = set

    } catch (e: any) {
      error.value = e.message
    } finally {
      loading.value = false
    }
  }

  // ── Upsert shift ──────────────────────────────────────────────
  async function upsertShift(payload: UpsertShiftPayload): Promise<void> {
    saving.value = true
    error.value  = null
    try {
      const { data, error: err } = await supabase
        .from('staff_shifts')
        .upsert(
          {
            staff_id:   payload.staff_id,
            shift_date: payload.shift_date,
            shift_type: payload.shift_type,
            start_time: payload.start_time ?? null,
            end_time:   payload.end_time   ?? null,
            notes:      payload.notes      ?? null,
          },
          { onConflict: 'staff_id,shift_date' }
        )
        .select()
        .single()

      if (err) throw err

      const staff = staffList.value.find(s => s.id === payload.staff_id)
      if (staff && data) {
        staff.shifts[payload.shift_date] = data
      }
    } catch (e: any) {
      error.value = e.message
      throw e
    } finally {
      saving.value = false
    }
  }

  // ── Delete shift ──────────────────────────────────────────────
  async function deleteShift(staffId: string, shiftDate: string): Promise<void> {
    saving.value = true
    try {
      const { error: err } = await supabase
        .from('staff_shifts')
        .delete()
        .eq('staff_id', staffId)
        .eq('shift_date', shiftDate)

      if (err) throw err

      const staff = staffList.value.find(s => s.id === staffId)
      if (staff) delete staff.shifts[shiftDate]
    } catch (e: any) {
      error.value = e.message
      throw e
    } finally {
      saving.value = false
    }
  }

  // ── Assign staff to package ───────────────────────────────────
  async function assignPackage(packageId: string, staffId: string, assignedBy: string): Promise<void> {
    saving.value = true
    try {
      const { error: err } = await supabase
        .from('package_staff')
        .insert({ package_id: packageId, staff_id: staffId, assigned_by: assignedBy })

      if (err) throw err
      assignmentSet.value = new Set([...assignmentSet.value, `${packageId}:${staffId}`])
    } catch (e: any) {
      error.value = e.message
      throw e
    } finally {
      saving.value = false
    }
  }

  // ── Unassign staff from package ───────────────────────────────
  async function unassignPackage(packageId: string, staffId: string): Promise<void> {
    saving.value = true
    try {
      const { error: err } = await supabase
        .from('package_staff')
        .delete()
        .eq('package_id', packageId)
        .eq('staff_id', staffId)

      if (err) throw err
      const next = new Set(assignmentSet.value)
      next.delete(`${packageId}:${staffId}`)
      assignmentSet.value = next
    } catch (e: any) {
      error.value = e.message
      throw e
    } finally {
      saving.value = false
    }
  }

  return {
    staffList, weekPackages, assignmentSet,
    loading, saving, error,
    packagesOnDate, staffPackagesOnDate, isAssigned,
    fetchSchedule, upsertShift, deleteShift,
    assignPackage, unassignPackage,
  }
})
