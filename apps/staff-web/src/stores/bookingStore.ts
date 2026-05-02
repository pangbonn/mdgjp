// ============================================================
// bookingStore.ts — Pinia Store สำหรับ Booking Management
// Sales Module | Staff Web — Tour Booking System
// ============================================================

import { defineStore } from 'pinia'
import { ref, computed } from 'vue'
import { supabase } from '@/lib/supabase'

// ── Types ─────────────────────────────────────────────────────
export interface Tour {
  id:          string
  title_th:    string
  title_en:    string | null
  cover_image_url: string | null
  location:    string
  duration_days: number
  duration_nights: number
  category:    string
  is_active:   boolean
}

export interface Package {
  id:             string
  tour_id:        string
  name:           string
  departure_date: string
  return_date:    string
  price_adult:    number
  price_child:    number
  price_infant:   number
  total_seats:    number
  available_seats: number
  status:         string
  inclusions:     string[] | null
  exclusions:     string[] | null
  // joined
  tour_title_th:  string
  tour_cover_url: string | null
}

export interface Traveler {
  id?:                      string
  booking_id?:              string
  title:                    string
  first_name_th:            string
  last_name_th:             string
  first_name_en:            string
  last_name_en:             string
  gender:                   string
  date_of_birth:            string
  age_type:                 'adult' | 'child' | 'infant'
  id_card_number:           string
  passport_number:          string
  phone:                    string
  email:                    string
  special_food:             string
  food_allergy_detail:      string
  emergency_contact_name:   string
  emergency_contact_phone:  string
}

export interface Booking {
  id:                    string
  booking_code:          string
  user_id:               string
  package_id:            string
  coupon_id:             string | null
  created_by:            string | null
  num_adults:            number
  num_children:          number
  num_infants:           number
  package_price:         number
  equipment_rental_price: number
  equipment_deposit:     number
  addon_price:           number
  discount_amount:       number
  total_price:           number
  status:                string
  notes:                 string | null
  internal_notes:        string | null
  cancelled_at:          string | null
  cancel_reason:         string | null
  created_at:            string
  updated_at:            string
  // joined
  package_name:          string
  tour_title_th:         string
  departure_date:        string
  return_date:           string
  customer_name:         string
  customer_email:        string
  customer_phone:        string | null
  travelers:             Traveler[]
}

export interface CreateBookingPayload {
  // ลูกค้า
  user_id:      string   // ID ของลูกค้า (มีอยู่แล้ว หรือ walk-in สร้างให้)
  // Package
  package_id:   string
  coupon_id?:   string
  // จำนวน
  num_adults:   number
  num_children: number
  num_infants:  number
  // ราคา (คำนวณจาก client ก่อน insert)
  package_price:          number
  equipment_rental_price: number
  equipment_deposit:      number
  addon_price:            number
  discount_amount:        number
  total_price:            number
  // หมายเหตุ
  notes?:          string
  internal_notes?: string
  // ผู้เดินทาง
  travelers: Omit<Traveler, 'id' | 'booking_id'>[]
}

export interface BookingFilters {
  status?:      string
  date_from?:   string
  date_to?:     string
  search?:      string   // booking_code หรือ ชื่อลูกค้า
  created_by?:  string   // 'me' = เฉพาะของตัวเอง
}

// ── Store ─────────────────────────────────────────────────────
export const useBookingStore = defineStore('booking', () => {

  // ── State ──────────────────────────────────────────────────
  const bookings        = ref<Booking[]>([])
  const selectedBooking = ref<Booking | null>(null)
  const tours           = ref<Tour[]>([])
  const packages        = ref<Package[]>([])
  const loading         = ref(false)
  const saving          = ref(false)
  const error           = ref<string | null>(null)

  // ── Getters ────────────────────────────────────────────────
  const pendingBookings   = computed(() => bookings.value.filter(b => b.status === 'pending'))
  const confirmedBookings = computed(() => bookings.value.filter(b =>
    ['confirmed', 'partially_paid', 'fully_paid'].includes(b.status)
  ))

  function getBookingById(id: string) {
    return bookings.value.find(b => b.id === id)
  }

  // ── Actions ────────────────────────────────────────────────

  /** โหลด bookings พร้อม filters */
  async function fetchBookings(filters: BookingFilters = {}) {
    loading.value = true
    error.value   = null
    try {
      let query = supabase
        .from('bookings')
        .select(`
          id, booking_code, user_id, package_id, coupon_id, created_by,
          num_adults, num_children, num_infants,
          package_price, equipment_rental_price, equipment_deposit,
          addon_price, discount_amount, total_price,
          status, notes, internal_notes,
          cancelled_at, cancel_reason, created_at, updated_at,
          packages(name, departure_date, return_date, tours(title_th)),
          profiles!bookings_user_id_fkey(first_name_th, last_name_th, email, phone)
        `)
        .order('created_at', { ascending: false })
        .limit(100)

      if (filters.status)    query = query.eq('status', filters.status)
      if (filters.date_from) query = query.gte('created_at', filters.date_from + 'T00:00:00')
      if (filters.date_to)   query = query.lte('created_at', filters.date_to   + 'T23:59:59')

      const { data, error: err } = await query
      if (err) throw err

      let mapped: Booking[] = (data ?? []).map((b: any) => ({
        id:                    b.id,
        booking_code:          b.booking_code,
        user_id:               b.user_id,
        package_id:            b.package_id,
        coupon_id:             b.coupon_id,
        created_by:            b.created_by,
        num_adults:            b.num_adults,
        num_children:          b.num_children,
        num_infants:           b.num_infants,
        package_price:         b.package_price,
        equipment_rental_price: b.equipment_rental_price,
        equipment_deposit:     b.equipment_deposit,
        addon_price:           b.addon_price,
        discount_amount:       b.discount_amount,
        total_price:           b.total_price,
        status:                b.status,
        notes:                 b.notes,
        internal_notes:        b.internal_notes,
        cancelled_at:          b.cancelled_at,
        cancel_reason:         b.cancel_reason,
        created_at:            b.created_at,
        updated_at:            b.updated_at,
        package_name:          b.packages?.name ?? '—',
        tour_title_th:         b.packages?.tours?.title_th ?? '—',
        departure_date:        b.packages?.departure_date ?? '—',
        return_date:           b.packages?.return_date ?? '—',
        customer_name:         b.profiles
          ? `${b.profiles.first_name_th} ${b.profiles.last_name_th}`
          : '—',
        customer_email:        b.profiles?.email ?? '—',
        customer_phone:        b.profiles?.phone ?? null,
        travelers:             [],
      }))

      // Filter search (client-side)
      if (filters.search) {
        const q = filters.search.toLowerCase()
        mapped = mapped.filter(b =>
          b.booking_code.toLowerCase().includes(q) ||
          b.customer_name.toLowerCase().includes(q) ||
          b.customer_email.toLowerCase().includes(q)
        )
      }

      bookings.value = mapped
    } catch (e: any) {
      error.value = e.message
    } finally {
      loading.value = false
    }
  }

  /** โหลด booking detail + travelers + payments */
  async function fetchBookingById(id: string) {
    loading.value = true
    error.value   = null
    try {
      const { data, error: err } = await supabase
        .from('bookings')
        .select(`
          id, booking_code, user_id, package_id, coupon_id, created_by,
          num_adults, num_children, num_infants,
          package_price, equipment_rental_price, equipment_deposit,
          addon_price, discount_amount, total_price,
          status, notes, internal_notes,
          cancelled_at, cancel_reason, created_at, updated_at,
          packages(name, departure_date, return_date, tours(title_th, cover_image_url)),
          profiles!bookings_user_id_fkey(first_name_th, last_name_th, email, phone),
          travelers(
            id, title, first_name_th, last_name_th, first_name_en, last_name_en,
            gender, date_of_birth, age_type,
            id_card_number, passport_number, phone, email,
            special_food, food_allergy_detail,
            emergency_contact_name, emergency_contact_phone
          )
        `)
        .eq('id', id)
        .single()

      if (err) throw err

      selectedBooking.value = {
        id:                    data.id,
        booking_code:          data.booking_code,
        user_id:               data.user_id,
        package_id:            data.package_id,
        coupon_id:             data.coupon_id,
        created_by:            data.created_by,
        num_adults:            data.num_adults,
        num_children:          data.num_children,
        num_infants:           data.num_infants,
        package_price:         data.package_price,
        equipment_rental_price: data.equipment_rental_price,
        equipment_deposit:     data.equipment_deposit,
        addon_price:           data.addon_price,
        discount_amount:       data.discount_amount,
        total_price:           data.total_price,
        status:                data.status,
        notes:                 data.notes,
        internal_notes:        data.internal_notes,
        cancelled_at:          data.cancelled_at,
        cancel_reason:         data.cancel_reason,
        created_at:            data.created_at,
        updated_at:            data.updated_at,
        package_name:          (data as any).packages?.name ?? '—',
        tour_title_th:         (data as any).packages?.tours?.title_th ?? '—',
        departure_date:        (data as any).packages?.departure_date ?? '—',
        return_date:           (data as any).packages?.return_date ?? '—',
        customer_name:         (data as any).profiles
          ? `${(data as any).profiles.first_name_th} ${(data as any).profiles.last_name_th}`
          : '—',
        customer_email:        (data as any).profiles?.email ?? '—',
        customer_phone:        (data as any).profiles?.phone ?? null,
        travelers:             (data as any).travelers ?? [],
      }
    } catch (e: any) {
      error.value = e.message
    } finally {
      loading.value = false
    }
  }

  /** สร้าง Walk-in Booking */
  async function createBooking(
    payload: CreateBookingPayload,
    staffId: string,
  ): Promise<string> {
    saving.value = true
    error.value  = null
    try {
      // 1. INSERT booking
      const { data: newBooking, error: bookingErr } = await supabase
        .from('bookings')
        .insert({
          user_id:               payload.user_id,
          package_id:            payload.package_id,
          coupon_id:             payload.coupon_id ?? null,
          created_by:            staffId,
          num_adults:            payload.num_adults,
          num_children:          payload.num_children,
          num_infants:           payload.num_infants,
          package_price:         payload.package_price,
          equipment_rental_price: payload.equipment_rental_price,
          equipment_deposit:     payload.equipment_deposit,
          addon_price:           payload.addon_price,
          discount_amount:       payload.discount_amount,
          total_price:           payload.total_price,
          notes:                 payload.notes ?? null,
          internal_notes:        payload.internal_notes ?? null,
        })
        .select('id, booking_code')
        .single()

      if (bookingErr) throw bookingErr

      // 2. INSERT travelers
      if (payload.travelers.length > 0) {
        const { error: travelerErr } = await supabase
          .from('travelers')
          .insert(
            payload.travelers.map(t => ({
              booking_id:              newBooking.id,
              title:                   t.title,
              first_name_th:           t.first_name_th,
              last_name_th:            t.last_name_th,
              first_name_en:           t.first_name_en || null,
              last_name_en:            t.last_name_en  || null,
              gender:                  t.gender,
              date_of_birth:           t.date_of_birth || null,
              age_type:                t.age_type,
              id_card_number:          t.id_card_number  || null,
              passport_number:         t.passport_number || null,
              phone:                   t.phone || null,
              email:                   t.email || null,
              special_food:            t.special_food || 'none',
              food_allergy_detail:     t.food_allergy_detail || null,
              emergency_contact_name:  t.emergency_contact_name  || null,
              emergency_contact_phone: t.emergency_contact_phone || null,
            }))
          )
        if (travelerErr) throw travelerErr
      }

      await fetchBookings()
      return newBooking.id
    } catch (e: any) {
      error.value = e.message
      throw e
    } finally {
      saving.value = false
    }
  }

  /** อัปเดต status การจอง (admin only) */
  async function updateBookingStatus(id: string, status: string) {
    saving.value = true
    error.value  = null
    try {
      const { error: err } = await supabase
        .from('bookings')
        .update({ status })
        .eq('id', id)
      if (err) throw err
      if (selectedBooking.value?.id === id) selectedBooking.value.status = status
      const idx = bookings.value.findIndex(b => b.id === id)
      if (idx >= 0) bookings.value[idx]!.status = status
    } catch (e: any) {
      error.value = e.message
      throw e
    } finally {
      saving.value = false
    }
  }

  /** บันทึก internal notes */
  async function updateInternalNotes(id: string, notes: string) {
    saving.value = true
    error.value  = null
    try {
      const { error: err } = await supabase
        .from('bookings')
        .update({ internal_notes: notes || null })
        .eq('id', id)
      if (err) throw err
      if (selectedBooking.value?.id === id) selectedBooking.value.internal_notes = notes || null
    } catch (e: any) {
      error.value = e.message
      throw e
    } finally {
      saving.value = false
    }
  }

  /** เพิ่มผู้เดินทางใหม่ใน booking */
  async function addTraveler(bookingId: string, traveler: Omit<Traveler, 'id' | 'booking_id'>) {
    saving.value = true
    error.value  = null
    try {
      const { data, error: err } = await supabase
        .from('travelers')
        .insert({
          booking_id:              bookingId,
          title:                   traveler.title,
          first_name_th:           traveler.first_name_th,
          last_name_th:            traveler.last_name_th,
          first_name_en:           traveler.first_name_en  || null,
          last_name_en:            traveler.last_name_en   || null,
          gender:                  traveler.gender,
          date_of_birth:           traveler.date_of_birth  || null,
          age_type:                traveler.age_type,
          id_card_number:          traveler.id_card_number  || null,
          passport_number:         traveler.passport_number || null,
          phone:                   traveler.phone           || null,
          email:                   traveler.email           || null,
          special_food:            traveler.special_food    || 'none',
          food_allergy_detail:     traveler.food_allergy_detail     || null,
          emergency_contact_name:  traveler.emergency_contact_name  || null,
          emergency_contact_phone: traveler.emergency_contact_phone || null,
        })
        .select()
        .single()
      if (err) throw err
      if (selectedBooking.value) {
        selectedBooking.value.travelers.push(data)
      }
    } catch (e: any) {
      error.value = e.message
      throw e
    } finally {
      saving.value = false
    }
  }

  /** แก้ไขข้อมูลผู้เดินทาง */
  async function updateTraveler(travelerId: string, patch: Partial<Omit<Traveler, 'id' | 'booking_id'>>) {
    saving.value = true
    error.value  = null
    try {
      const { error: err } = await supabase
        .from('travelers')
        .update(patch)
        .eq('id', travelerId)
      if (err) throw err
      if (selectedBooking.value) {
        const idx = selectedBooking.value.travelers.findIndex(t => t.id === travelerId)
        if (idx >= 0) Object.assign(selectedBooking.value.travelers[idx]!, patch)
      }
    } catch (e: any) {
      error.value = e.message
      throw e
    } finally {
      saving.value = false
    }
  }

  /** ลบผู้เดินทาง */
  async function deleteTraveler(travelerId: string) {
    saving.value = true
    error.value  = null
    try {
      const { error: err } = await supabase
        .from('travelers')
        .delete()
        .eq('id', travelerId)
      if (err) throw err
      if (selectedBooking.value) {
        selectedBooking.value.travelers = selectedBooking.value.travelers.filter(t => t.id !== travelerId)
      }
    } catch (e: any) {
      error.value = e.message
      throw e
    } finally {
      saving.value = false
    }
  }

  /** ยกเลิก Booking */
  async function cancelBooking(id: string, reason: string, cancelledBy?: string | null): Promise<void> {
    saving.value = true
    error.value  = null
    try {
      const { error: err } = await supabase
        .from('bookings')
        .update({
          status:       'cancelled',
          cancel_reason: reason,
          cancelled_by:  cancelledBy,
          cancelled_at:  new Date().toISOString(),
        })
        .eq('id', id)
        .not('status', 'eq', 'completed')  // ห้ามยกเลิก booking ที่เสร็จแล้ว

      if (err) throw err
      await fetchBookings()
    } catch (e: any) {
      error.value = e.message
      throw e
    } finally {
      saving.value = false
    }
  }

  /** โหลด Active Tours (สำหรับ PackagePicker) */
  async function fetchTours() {
    if (tours.value.length > 0) return  // cached
    const { data, error: err } = await supabase
      .from('tours')
      .select('id, title_th, title_en, cover_image_url, location, duration_days, duration_nights, category, is_active')
      .eq('is_active', true)
      .order('title_th')

    if (err) throw err
    tours.value = data ?? []
  }

  /** โหลด Packages ของ Tour นั้น (เฉพาะที่ยัง open) */
  async function fetchPackagesByTour(tourId: string) {
    const { data, error: err } = await supabase
      .from('packages')
      .select(`
        id, tour_id, name, departure_date, return_date,
        price_adult, price_child, price_infant,
        total_seats, available_seats, status,
        inclusions, exclusions,
        tours(title_th, cover_image_url)
      `)
      .eq('tour_id', tourId)
      .in('status', ['open'])
      .gte('departure_date', new Date().toISOString().slice(0, 10))
      .order('departure_date')

    if (err) throw err

    packages.value = (data ?? []).map((p: any) => ({
      id:             p.id,
      tour_id:        p.tour_id,
      name:           p.name,
      departure_date: p.departure_date,
      return_date:    p.return_date,
      price_adult:    p.price_adult,
      price_child:    p.price_child,
      price_infant:   p.price_infant,
      total_seats:    p.total_seats,
      available_seats: p.available_seats,
      status:         p.status,
      inclusions:     p.inclusions,
      exclusions:     p.exclusions,
      tour_title_th:  p.tours?.title_th ?? '—',
      tour_cover_url: p.tours?.cover_image_url ?? null,
    }))
  }

  /** หา Customer ด้วย email (walk-in: ค้นหา existing customer) */
  async function findCustomerByEmail(email: string) {
    const { data } = await supabase
      .from('profiles')
      .select('id, email, first_name_th, last_name_th, phone')
      .ilike('email', email)
      .eq('is_staff', false)
      .limit(1)
      .single()
    return data
  }

  return {
    // State
    bookings, selectedBooking, tours, packages,
    loading, saving, error,
    // Getters
    pendingBookings, confirmedBookings, getBookingById,
    // Actions
    fetchBookings, fetchBookingById,
    createBooking, cancelBooking,
    updateBookingStatus, updateInternalNotes,
    addTraveler, updateTraveler, deleteTraveler,
    fetchTours, fetchPackagesByTour,
    findCustomerByEmail,
  }
})
