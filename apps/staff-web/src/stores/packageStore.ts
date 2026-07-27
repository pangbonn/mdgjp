import { defineStore } from 'pinia'
import { ref } from 'vue'
import { supabase } from '@/lib/supabase'

export type PackageStatus = 'tentative' | 'open' | 'full' | 'closed' | 'cancelled'

export interface ItineraryDay {
  day: number
  title: string
  description: string
}

export interface TourPackage {
  id: string
  tour_id: string
  name: string
  departure_date: string
  return_date: string
  price_adult: number
  price_child: number
  price_infant: number
  total_seats: number
  available_seats: number
  inclusions: string[]
  exclusions: string[]
  itinerary: ItineraryDay[]
  hotel_info: string | null
  early_bird_discount: number | null
  early_bird_deadline: string | null
  min_participants: number
  status: PackageStatus
  deleted_at: string | null
  created_at: string
  updated_at: string
  // joined
  tour?: { title_th: string; location: string }
}

export type PackageInsert = Omit<TourPackage, 'id' | 'created_at' | 'updated_at' | 'deleted_at' | 'tour'>
export type PackageUpdate = Partial<PackageInsert>

export const usePackageStore = defineStore('packages', () => {
  const packages       = ref<TourPackage[]>([])
  const currentPackage = ref<TourPackage | null>(null)
  const loading        = ref(false)

  async function fetchPackages(tourId?: string) {
    loading.value = true
    try {
      let query = supabase
        .from('packages')
        .select('*, tour:tours(title_th, location)')
        .is('deleted_at', null)
        .order('departure_date', { ascending: true })
      if (tourId) query = query.eq('tour_id', tourId)
      const { data, error } = await query
      if (error) throw error
      packages.value = data ?? []
    } finally {
      loading.value = false
    }
  }

  async function fetchPackage(id: string) {
    loading.value = true
    try {
      const { data, error } = await supabase
        .from('packages')
        .select('*, tour:tours(title_th, location)')
        .eq('id', id).single()
      if (error) throw error
      currentPackage.value = data
    } finally {
      loading.value = false
    }
  }

  async function createPackage(payload: PackageInsert) {
    const { data, error } = await supabase
      .from('packages').insert(payload).select().single()
    if (error) throw error
    return data
  }

  async function updatePackage(id: string, payload: PackageUpdate) {
    const { data, error } = await supabase
      .from('packages').update(payload).eq('id', id).select().single()
    if (error) throw error
    if (data) {
      const idx = packages.value.findIndex(p => p.id === id)
      if (idx !== -1) packages.value[idx] = { ...packages.value[idx], ...data }
      if (currentPackage.value?.id === id) currentPackage.value = { ...currentPackage.value, ...data }
    }
    return data
  }

  async function closePackage(id: string) {
    return updatePackage(id, { status: 'closed' })
  }

  async function deletePackage(id: string) {
    const { error } = await supabase
      .from('packages')
      .update({ deleted_at: new Date().toISOString() })
      .eq('id', id)
    if (error) throw error
    packages.value = packages.value.filter(p => p.id !== id)
  }

  return {
    packages, currentPackage, loading,
    fetchPackages, fetchPackage, createPackage, updatePackage, closePackage, deletePackage,
  }
})
