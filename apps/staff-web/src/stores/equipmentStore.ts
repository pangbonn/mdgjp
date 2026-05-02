// ============================================================
// equipmentStore.ts — Pinia Store สำหรับ Equipment Module
// Equipment Module | Staff Web — Tour Booking System
//
// Schema ref: 014_equipment_module.sql
// ============================================================

import { defineStore } from 'pinia'
import { ref, computed } from 'vue'
import { supabase } from '@/lib/supabase'

// ── Types ────────────────────────────────────────────────────────

export type EquipmentCategory =
  | 'snorkel' | 'dive' | 'outdoor' | 'safety'
  | 'camping' | 'photo' | 'transport' | 'other'

export type RentalStatus =
  | 'pending' | 'handed_over' | 'returned' | 'damaged' | 'lost'

export type ReturnCondition = 'good' | 'damaged' | 'lost'
export type MaintenanceStatus = 'pending' | 'in_progress' | 'resolved'

export interface Equipment {
  id:              string
  name_th:         string
  description:     string | null
  category:        EquipmentCategory
  sku:             string | null
  image_url:       string | null
  stock_total:     number
  stock_available: number
  deposit_amount:  number
  daily_rate:      number | null
  is_active:       boolean
  created_at:      string
  updated_at:      string
}

export interface EquipmentRental {
  id:               string
  booking_id:       string
  equipment_id:     string
  quantity:         number
  deposit_amount:   number
  status:           RentalStatus
  handed_over_at:   string | null
  handed_over_by:   string | null
  handover_photos:  string[]
  handover_notes:   string | null
  returned_at:      string | null
  returned_by:      string | null
  return_condition: ReturnCondition | null
  return_photos:    string[]
  return_notes:     string | null
  deduct_amount:    number
  created_at:       string
  updated_at:       string
  // joined
  booking_code:     string
  customer_name:    string
  equipment_name:   string
  handover_by_name: string | null
  return_by_name:   string | null
}

export interface MaintenanceRequest {
  id:           string
  equipment_id: string
  title:        string
  description:  string | null
  status:       MaintenanceStatus
  photo_urls:   string[]
  reported_by:  string
  reporter_name: string
  resolved_by:  string | null
  resolved_at:  string | null
  resolution:   string | null
  created_at:   string
  // joined
  equipment_name: string
}

// ── Store ──────────────────────────────────────────────────────────
export const useEquipmentStore = defineStore('equipment', () => {

  // ── State ────────────────────────────────────────────────
  const equipments   = ref<Equipment[]>([])
  const rentals      = ref<EquipmentRental[]>([])
  const maintenance  = ref<MaintenanceRequest[]>([])
  const loading      = ref(false)
  const saving       = ref(false)
  const error        = ref<string | null>(null)

  // ── Getters ──────────────────────────────────────────────
  const activeEquipments = computed(() => equipments.value.filter(e => e.is_active))
  const pendingRentals   = computed(() => rentals.value.filter(r => r.status === 'pending'))
  const handedOverRentals = computed(() => rentals.value.filter(r => r.status === 'handed_over'))

  // ── Equipments CRUD ──────────────────────────────────────
  async function fetchEquipments() {
    loading.value = true
    error.value   = null
    try {
      const { data, error: err } = await supabase
        .from('equipments')
        .select('*')
        .order('category')
        .order('name_th')

      if (err) throw err
      equipments.value = data ?? []
    } catch (e: any) {
      error.value = e.message
    } finally {
      loading.value = false
    }
  }

  async function createEquipment(payload: Omit<Equipment, 'id' | 'created_at' | 'updated_at'>): Promise<Equipment> {
    saving.value = true
    error.value  = null
    try {
      const { data, error: err } = await supabase
        .from('equipments')
        .insert(payload)
        .select()
        .single()

      if (err) throw err
      equipments.value.push(data)
      return data
    } catch (e: any) {
      error.value = e.message
      throw e
    } finally {
      saving.value = false
    }
  }

  async function updateEquipment(id: string, patch: Partial<Equipment>) {
    saving.value = true
    error.value  = null
    try {
      const { error: err } = await supabase
        .from('equipments')
        .update(patch)
        .eq('id', id)

      if (err) throw err
      const idx = equipments.value.findIndex(e => e.id === id)
      if (idx >= 0) Object.assign(equipments.value[idx]!, patch)
    } catch (e: any) {
      error.value = e.message
      throw e
    } finally {
      saving.value = false
    }
  }

  // ── Rentals ──────────────────────────────────────────────
  async function fetchRentals(statusFilter?: RentalStatus | RentalStatus[]) {
    loading.value = true
    error.value   = null
    try {
      let q = supabase
        .from('equipment_rentals')
        .select(`
          *,
          booking:bookings!equipment_rentals_booking_id_fkey(
            booking_code,
            customer:profiles!bookings_user_id_fkey(first_name_th, last_name_th)
          ),
          equipment:equipments!equipment_rentals_equipment_id_fkey(name_th),
          handover_staff:profiles!equipment_rentals_handed_over_by_fkey(first_name_th, last_name_th),
          return_staff:profiles!equipment_rentals_returned_by_fkey(first_name_th, last_name_th)
        `)
        .order('created_at', { ascending: false })

      if (statusFilter) {
        if (Array.isArray(statusFilter)) q = q.in('status', statusFilter)
        else q = q.eq('status', statusFilter)
      }

      const { data, error: err } = await q
      if (err) throw err

      rentals.value = (data ?? []).map((r: any) => ({
        ...r,
        handover_photos: r.handover_photos ?? [],
        return_photos:   r.return_photos   ?? [],
        booking_code:    r.booking?.booking_code ?? '—',
        customer_name:   r.booking?.customer
          ? `${r.booking.customer.first_name_th} ${r.booking.customer.last_name_th}`
          : '—',
        equipment_name:  r.equipment?.name_th ?? '—',
        handover_by_name: r.handover_staff
          ? `${r.handover_staff.first_name_th} ${r.handover_staff.last_name_th}`
          : null,
        return_by_name: r.return_staff
          ? `${r.return_staff.first_name_th} ${r.return_staff.last_name_th}`
          : null,
      }))
    } catch (e: any) {
      error.value = e.message
    } finally {
      loading.value = false
    }
  }

  async function createRental(payload: {
    booking_id:     string
    equipment_id:   string
    quantity:       number
    deposit_amount: number
  }): Promise<EquipmentRental> {
    saving.value = true
    error.value  = null
    try {
      const { data, error: err } = await supabase
        .from('equipment_rentals')
        .insert({ ...payload, status: 'pending' })
        .select(`
          *,
          booking:bookings!equipment_rentals_booking_id_fkey(
            booking_code,
            customer:profiles!bookings_user_id_fkey(first_name_th, last_name_th)
          ),
          equipment:equipments!equipment_rentals_equipment_id_fkey(name_th)
        `)
        .single()

      if (err) throw err

      const rental: EquipmentRental = {
        ...data,
        handover_photos: [],
        return_photos:   [],
        booking_code:   data.booking?.booking_code ?? '—',
        customer_name:  data.booking?.customer
          ? `${data.booking.customer.first_name_th} ${data.booking.customer.last_name_th}`
          : '—',
        equipment_name: data.equipment?.name_th ?? '—',
        handover_by_name: null,
        return_by_name:   null,
      }
      rentals.value.unshift(rental)
      return rental
    } catch (e: any) {
      error.value = e.message
      throw e
    } finally {
      saving.value = false
    }
  }

  // ── Handover ─────────────────────────────────────────────
  async function handoverRental(
    rentalId: string,
    photoUrls: string[],
    notes?: string,
  ) {
    saving.value = true
    error.value  = null
    try {
      const { data: { session } } = await supabase.auth.getSession()
      const now = new Date().toISOString()

      const { error: err } = await supabase
        .from('equipment_rentals')
        .update({
          status:          'handed_over',
          handed_over_at:  now,
          handed_over_by:  session!.user.id,
          handover_photos: photoUrls,
          handover_notes:  notes ?? null,
        })
        .eq('id', rentalId)

      if (err) throw err

      const idx = rentals.value.findIndex(r => r.id === rentalId)
      if (idx >= 0) {
        const r = rentals.value[idx]!
        r.status          = 'handed_over'
        r.handed_over_at  = now
        r.handover_photos = photoUrls
        r.handover_notes  = notes ?? null
      }
    } catch (e: any) {
      error.value = e.message
      throw e
    } finally {
      saving.value = false
    }
  }

  // ── Return + Inspect ─────────────────────────────────────
  async function returnRental(
    rentalId: string,
    condition: ReturnCondition,
    photoUrls: string[],
    opts?: { notes?: string; deductAmount?: number },
  ) {
    saving.value = true
    error.value  = null
    try {
      const { data: { session } } = await supabase.auth.getSession()
      const now = new Date().toISOString()

      const newStatus: RentalStatus =
        condition === 'good' ? 'returned'
        : condition === 'damaged' ? 'damaged'
        : 'lost'

      const { error: err } = await supabase
        .from('equipment_rentals')
        .update({
          status:           newStatus,
          returned_at:      now,
          returned_by:      session!.user.id,
          return_condition: condition,
          return_photos:    photoUrls,
          return_notes:     opts?.notes ?? null,
          deduct_amount:    opts?.deductAmount ?? 0,
        })
        .eq('id', rentalId)

      if (err) throw err

      const idx = rentals.value.findIndex(r => r.id === rentalId)
      if (idx >= 0) {
        const r = rentals.value[idx]!
        r.status           = newStatus
        r.returned_at      = now
        r.return_condition = condition
        r.return_photos    = photoUrls
        r.return_notes     = opts?.notes ?? null
        r.deduct_amount    = opts?.deductAmount ?? 0
      }
    } catch (e: any) {
      error.value = e.message
      throw e
    } finally {
      saving.value = false
    }
  }

  // ── Maintenance ──────────────────────────────────────────
  async function fetchMaintenance(statusFilter?: MaintenanceStatus) {
    loading.value = true
    error.value   = null
    try {
      let q = supabase
        .from('equipment_maintenance')
        .select(`
          *,
          equipment:equipments!equipment_maintenance_equipment_id_fkey(name_th),
          reporter:profiles!equipment_maintenance_reported_by_fkey(first_name_th, last_name_th)
        `)
        .order('created_at', { ascending: false })

      if (statusFilter) q = q.eq('status', statusFilter)

      const { data, error: err } = await q
      if (err) throw err

      maintenance.value = (data ?? []).map((m: any) => ({
        ...m,
        photo_urls:     m.photo_urls ?? [],
        equipment_name: m.equipment?.name_th ?? '—',
        reporter_name:  m.reporter
          ? `${m.reporter.first_name_th} ${m.reporter.last_name_th}`
          : '—',
      }))
    } catch (e: any) {
      error.value = e.message
    } finally {
      loading.value = false
    }
  }

  async function createMaintenance(payload: {
    equipment_id: string
    title:        string
    description?: string
    photo_urls?:  string[]
  }) {
    saving.value = true
    error.value  = null
    try {
      const { data: { session } } = await supabase.auth.getSession()

      const { data, error: err } = await supabase
        .from('equipment_maintenance')
        .insert({
          ...payload,
          photo_urls:  payload.photo_urls ?? [],
          reported_by: session!.user.id,
          status:      'pending',
        })
        .select(`
          *,
          equipment:equipments!equipment_maintenance_equipment_id_fkey(name_th),
          reporter:profiles!equipment_maintenance_reported_by_fkey(first_name_th, last_name_th)
        `)
        .single()

      if (err) throw err

      maintenance.value.unshift({
        ...data,
        photo_urls:     data.photo_urls ?? [],
        equipment_name: data.equipment?.name_th ?? '—',
        reporter_name:  data.reporter
          ? `${data.reporter.first_name_th} ${data.reporter.last_name_th}`
          : '—',
      })
    } catch (e: any) {
      error.value = e.message
      throw e
    } finally {
      saving.value = false
    }
  }

  async function resolveMaintenance(maintenanceId: string, resolution: string) {
    saving.value = true
    error.value  = null
    try {
      const { data: { session } } = await supabase.auth.getSession()
      const now = new Date().toISOString()

      const { error: err } = await supabase
        .from('equipment_maintenance')
        .update({
          status:      'resolved',
          resolved_by: session!.user.id,
          resolved_at: now,
          resolution,
        })
        .eq('id', maintenanceId)

      if (err) throw err

      const idx = maintenance.value.findIndex(m => m.id === maintenanceId)
      if (idx >= 0) {
        const m = maintenance.value[idx]!
        m.status      = 'resolved'
        m.resolved_at = now
        m.resolution  = resolution
      }
    } catch (e: any) {
      error.value = e.message
      throw e
    } finally {
      saving.value = false
    }
  }

  return {
    // State
    equipments, rentals, maintenance, loading, saving, error,
    // Getters
    activeEquipments, pendingRentals, handedOverRentals,
    // Equipment
    fetchEquipments, createEquipment, updateEquipment,
    // Rental
    fetchRentals, createRental, handoverRental, returnRental,
    // Maintenance
    fetchMaintenance, createMaintenance, resolveMaintenance,
  }
})
