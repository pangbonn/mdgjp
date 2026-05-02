// ============================================================
// guideStore.ts — Pinia Store สำหรับ Guide Module
// Guide Module | Staff Web — Tour Booking System
//
// Schema ref: 013_guide_module.sql
//   + packages (007), bookings/travelers (008)
// ============================================================

import { defineStore } from 'pinia'
import { ref } from 'vue'
import { supabase } from '@/lib/supabase'

// ── Types ───────────────────────────────────────────────────────

export type TripRunStatus = 'scheduled' | 'departed' | 'completed' | 'cancelled'
export type IncidentSeverity = 'low' | 'medium' | 'high' | 'critical'
export type IncidentStatus = 'open' | 'in_progress' | 'resolved'

export interface TripSummary {
  package_id:      string
  package_name:    string
  tour_title_th:   string
  departure_date:  string
  return_date:     string
  trip_status:     TripRunStatus
  departed_at:     string | null
  completed_at:    string | null
  guide_name:      string | null
  van_name:        string | null
  total_travelers: number
  checkin_count:   number
}

export interface Traveler {
  id:             string
  booking_id:     string
  booking_code:   string
  title:          string
  first_name_th:  string
  last_name_th:   string
  first_name_en:  string | null
  last_name_en:   string | null
  age_type:       'adult' | 'child' | 'infant'
  phone:          string | null
  special_food:   string
  special_needs:  string | null
  checked_in:     boolean
  checkin_id:     string | null
  checked_in_at:  string | null
}

export interface TripIncident {
  id:           string
  package_id:   string
  title:        string
  description:  string
  severity:     IncidentSeverity
  status:       IncidentStatus
  photo_urls:   string[]
  reported_by:  string
  reporter_name: string
  resolved_at:  string | null
  resolution:   string | null
  created_at:   string
}

export interface GalleryPhoto {
  id:           string
  package_id:   string
  photo_url:    string
  caption:      string | null
  uploaded_by:  string
  uploader_name: string
  created_at:   string
}

export interface TripStatus {
  package_id:  string
  status:      TripRunStatus
  departed_at: string | null
  completed_at: string | null
  notes:       string | null
}

// ── Store ────────────────────────────────────────────────────────
export const useGuideStore = defineStore('guide', () => {

  // ── State ──────────────────────────────────────────────────
  const trips     = ref<TripSummary[]>([])
  const travelers = ref<Traveler[]>([])
  const incidents = ref<TripIncident[]>([])
  const gallery   = ref<GalleryPhoto[]>([])
  const tripStatus = ref<TripStatus | null>(null)
  const loading   = ref(false)
  const saving    = ref(false)
  const error     = ref<string | null>(null)

  // ── Fetch Trips (สำหรับ Guide ที่ assigned) ────────────────
  // trips.read → ดูทั้งหมด, trips.read_own → ดูเฉพาะตัวเอง
  async function fetchTrips(statusFilter?: TripRunStatus | 'all') {
    loading.value = true
    error.value   = null
    try {
      // ดึง packages ที่ guide_id = me (RLS จะกรองให้อัตโนมัติ)
      const { data, error: err } = await supabase
        .from('trip_vans')
        .select(`
          package_id,
          van:vans!trip_vans_van_id_fkey(name),
          guide:profiles!trip_vans_guide_id_fkey(first_name_th, last_name_th),
          package:packages!trip_vans_package_id_fkey(
            id, name, departure_date, return_date,
            tour:tours!packages_tour_id_fkey(title_th)
          )
        `)
        .order('package_id')

      if (err) throw err

      // ดึง trip_statuses ทั้งหมดสำหรับ packages เหล่านี้
      const packageIds = [...new Set((data ?? []).map((d: any) => d.package_id))]

      const [statusRes, bookingRes, checkinRes] = await Promise.all([
        packageIds.length > 0
          ? supabase.from('trip_statuses').select('*').in('package_id', packageIds)
          : Promise.resolve({ data: [], error: null }),
        packageIds.length > 0
          ? supabase
              .from('bookings')
              .select('package_id, num_adults, num_children, num_infants')
              .in('package_id', packageIds)
              .not('status', 'eq', 'cancelled')
          : Promise.resolve({ data: [], error: null }),
        packageIds.length > 0
          ? supabase
              .from('trip_checkins')
              .select('package_id')
              .in('package_id', packageIds)
          : Promise.resolve({ data: [], error: null }),
      ])

      // Map status per package
      const statusMap: Record<string, TripStatus> = {}
      for (const s of statusRes.data ?? []) {
        statusMap[s.package_id] = s
      }

      // Sum travelers per package
      const travelerMap: Record<string, number> = {}
      for (const b of bookingRes.data ?? []) {
        travelerMap[b.package_id] = (travelerMap[b.package_id] ?? 0)
          + b.num_adults + b.num_children + b.num_infants
      }

      // Count checkins per package
      const checkinMap: Record<string, number> = {}
      for (const c of checkinRes.data ?? []) {
        checkinMap[c.package_id] = (checkinMap[c.package_id] ?? 0) + 1
      }

      // De-dup by package_id (a package may have multiple vans)
      const seen = new Set<string>()
      const result: TripSummary[] = []
      for (const d of data ?? []) {
        if (seen.has(d.package_id)) continue
        seen.add(d.package_id)

        const pkg = d.package as any
        const ts  = statusMap[d.package_id]

        const summary: TripSummary = {
          package_id:      d.package_id,
          package_name:    pkg?.name ?? '',
          tour_title_th:   pkg?.tour?.title_th ?? '',
          departure_date:  pkg?.departure_date ?? '',
          return_date:     pkg?.return_date ?? '',
          trip_status:     ts?.status ?? 'scheduled',
          departed_at:     ts?.departed_at ?? null,
          completed_at:    ts?.completed_at ?? null,
          guide_name:      d.guide
            ? `${(d.guide as any).first_name_th} ${(d.guide as any).last_name_th}`
            : null,
          van_name:        (d.van as any)?.name ?? null,
          total_travelers: travelerMap[d.package_id] ?? 0,
          checkin_count:   checkinMap[d.package_id]  ?? 0,
        }
        result.push(summary)
      }

      // Filter by status if requested
      trips.value = statusFilter && statusFilter !== 'all'
        ? result.filter(t => t.trip_status === statusFilter)
        : result
    } catch (e: any) {
      error.value = e.message
    } finally {
      loading.value = false
    }
  }

  // ── Fetch Travelers for a Package ──────────────────────────
  async function fetchTravelers(packageId: string) {
    loading.value = true
    error.value   = null
    try {
      // ดึง bookings → travelers ของ package นี้
      const { data: bookingData, error: bErr } = await supabase
        .from('bookings')
        .select(`
          id,
          booking_code,
          travelers(
            id, title, first_name_th, last_name_th,
            first_name_en, last_name_en, age_type,
            phone, special_food, special_needs
          )
        `)
        .eq('package_id', packageId)
        .not('status', 'eq', 'cancelled')

      if (bErr) throw bErr

      // ดึง checkins ของ package นี้
      const { data: checkinData, error: cErr } = await supabase
        .from('trip_checkins')
        .select('id, traveler_id, checked_in_at')
        .eq('package_id', packageId)

      if (cErr) throw cErr

      const checkinMap: Record<string, { id: string; at: string }> = {}
      for (const c of checkinData ?? []) {
        checkinMap[c.traveler_id] = { id: c.id, at: c.checked_in_at }
      }

      const result: Traveler[] = []
      for (const b of bookingData ?? []) {
        for (const t of b.travelers as any[]) {
          const ci = checkinMap[t.id]
          result.push({
            ...t,
            booking_id:    b.id,
            booking_code:  b.booking_code,
            checked_in:    !!ci,
            checkin_id:    ci?.id ?? null,
            checked_in_at: ci?.at ?? null,
          })
        }
      }
      travelers.value = result
    } catch (e: any) {
      error.value = e.message
    } finally {
      loading.value = false
    }
  }

  // ── Check In Traveler ──────────────────────────────────────
  async function checkIn(packageId: string, travelerId: string, bookingId: string, notes?: string) {
    saving.value = true
    error.value  = null
    try {
      const { data: { session } } = await supabase.auth.getSession()

      const { data, error: err } = await supabase
        .from('trip_checkins')
        .insert({
          package_id:    packageId,
          booking_id:    bookingId,
          traveler_id:   travelerId,
          checked_in_by: session!.user.id,
          notes:         notes ?? null,
        })
        .select('id, checked_in_at')
        .single()

      if (err) throw err

      // Update local state
      const t = travelers.value.find(t => t.id === travelerId)
      if (t) {
        t.checked_in    = true
        t.checkin_id    = data.id
        t.checked_in_at = data.checked_in_at
      }
    } catch (e: any) {
      error.value = e.message
      throw e
    } finally {
      saving.value = false
    }
  }

  // ── Fetch + Update Trip Status ─────────────────────────────
  async function fetchTripStatus(packageId: string) {
    const { data, error: err } = await supabase
      .from('trip_statuses')
      .select('*')
      .eq('package_id', packageId)
      .maybeSingle()

    if (err) throw err
    tripStatus.value = data ?? {
      package_id:   packageId,
      status:       'scheduled',
      departed_at:  null,
      completed_at: null,
      notes:        null,
    }
  }

  async function updateTripStatus(packageId: string, status: TripRunStatus, notes?: string) {
    saving.value = true
    error.value  = null
    try {
      const { data: { session } } = await supabase.auth.getSession()
      const now = new Date().toISOString()

      const payload: Record<string, unknown> = {
        package_id: packageId,
        status,
        updated_by: session?.user.id,
        updated_at: now,
        notes:      notes ?? null,
      }
      if (status === 'departed')  payload.departed_at  = now
      if (status === 'completed') payload.completed_at = now

      const { error: err } = await supabase
        .from('trip_statuses')
        .upsert(payload, { onConflict: 'package_id' })

      if (err) throw err

      if (tripStatus.value) {
        tripStatus.value.status       = status
        tripStatus.value.notes        = notes ?? null
        if (status === 'departed')  tripStatus.value.departed_at  = now
        if (status === 'completed') tripStatus.value.completed_at = now
      }

      // Update summary list too
      const t = trips.value.find(t => t.package_id === packageId)
      if (t) t.trip_status = status
    } catch (e: any) {
      error.value = e.message
      throw e
    } finally {
      saving.value = false
    }
  }

  // ── Incidents ──────────────────────────────────────────────
  async function fetchIncidents(packageId: string) {
    const { data, error: err } = await supabase
      .from('trip_incidents')
      .select(`
        *,
        reporter:profiles!trip_incidents_reported_by_fkey(first_name_th, last_name_th)
      `)
      .eq('package_id', packageId)
      .order('created_at', { ascending: false })

    if (err) throw err
    incidents.value = (data ?? []).map((i: any) => ({
      ...i,
      photo_urls:    i.photo_urls ?? [],
      reporter_name: i.reporter
        ? `${i.reporter.first_name_th} ${i.reporter.last_name_th}`
        : '—',
    }))
  }

  async function createIncident(payload: {
    package_id:  string
    title:       string
    description: string
    severity:    IncidentSeverity
    photo_urls?: string[]
  }) {
    saving.value = true
    error.value  = null
    try {
      const { data: { session } } = await supabase.auth.getSession()

      const { data, error: err } = await supabase
        .from('trip_incidents')
        .insert({
          ...payload,
          photo_urls:  payload.photo_urls ?? [],
          reported_by: session!.user.id,
          status:      'open',
        })
        .select(`
          *,
          reporter:profiles!trip_incidents_reported_by_fkey(first_name_th, last_name_th)
        `)
        .single()

      if (err) throw err

      incidents.value.unshift({
        ...data,
        photo_urls:    data.photo_urls ?? [],
        reporter_name: data.reporter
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

  // ── Gallery ────────────────────────────────────────────────
  async function fetchGallery(packageId: string) {
    const { data, error: err } = await supabase
      .from('trip_gallery')
      .select(`
        *,
        uploader:profiles!trip_gallery_uploaded_by_fkey(first_name_th, last_name_th)
      `)
      .eq('package_id', packageId)
      .order('created_at', { ascending: false })

    if (err) throw err
    gallery.value = (data ?? []).map((g: any) => ({
      ...g,
      uploader_name: g.uploader
        ? `${g.uploader.first_name_th} ${g.uploader.last_name_th}`
        : '—',
    }))
  }

  async function addGalleryPhoto(packageId: string, photoUrl: string, caption?: string) {
    saving.value = true
    error.value  = null
    try {
      const { data: { session } } = await supabase.auth.getSession()

      const { data, error: err } = await supabase
        .from('trip_gallery')
        .insert({
          package_id:  packageId,
          photo_url:   photoUrl,
          caption:     caption ?? null,
          uploaded_by: session!.user.id,
        })
        .select(`
          *,
          uploader:profiles!trip_gallery_uploaded_by_fkey(first_name_th, last_name_th)
        `)
        .single()

      if (err) throw err

      gallery.value.unshift({
        ...data,
        uploader_name: data.uploader
          ? `${data.uploader.first_name_th} ${data.uploader.last_name_th}`
          : '—',
      })
    } catch (e: any) {
      error.value = e.message
      throw e
    } finally {
      saving.value = false
    }
  }

  async function deleteGalleryPhoto(photoId: string) {
    saving.value = true
    try {
      const { error: err } = await supabase
        .from('trip_gallery')
        .delete()
        .eq('id', photoId)

      if (err) throw err
      gallery.value = gallery.value.filter(g => g.id !== photoId)
    } catch (e: any) {
      error.value = e.message
      throw e
    } finally {
      saving.value = false
    }
  }

  // ── Reset detail state (เมื่อออกจาก TripDetailPage) ───────
  function resetDetail() {
    travelers.value  = []
    incidents.value  = []
    gallery.value    = []
    tripStatus.value = null
  }

  return {
    // State
    trips, travelers, incidents, gallery, tripStatus,
    loading, saving, error,
    // Actions
    fetchTrips,
    fetchTravelers, checkIn,
    fetchTripStatus, updateTripStatus,
    fetchIncidents, createIncident,
    fetchGallery, addGalleryPhoto, deleteGalleryPhoto,
    resetDetail,
  }
})
