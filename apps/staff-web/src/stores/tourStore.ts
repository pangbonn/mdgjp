import { defineStore } from 'pinia'
import { ref, computed } from 'vue'
import { supabase } from '@/lib/supabase'

export type TourCategory = 'nature' | 'culture' | 'adventure' | 'family' | 'luxury' | 'cruise' | 'other'

export interface Tour {
  id: string
  title_th: string
  title_en: string | null
  description_th: string | null
  description_en: string | null
  highlights: string | null
  location: string
  duration_days: number
  duration_nights: number
  category: TourCategory
  cover_image_url:   string | null
  profile_image_url: string | null
  gallery_urls:      string[]
  min_age: number | null
  max_age: number | null
  conditions: Record<string, boolean>
  is_active: boolean
  deleted_at: string | null
  created_at: string
  updated_at: string
}

export type TourInsert = Omit<Tour, 'id' | 'created_at' | 'updated_at' | 'deleted_at'>
export type TourUpdate = Partial<TourInsert>

export const useTourStore = defineStore('tours', () => {
  const tours       = ref<Tour[]>([])
  const currentTour = ref<Tour | null>(null)
  const loading     = ref(false)

  const activeTours = computed(() => tours.value.filter(t => t.is_active))
  const totalTours  = computed(() => tours.value.length)

  async function fetchTours(showAll = true) {
    loading.value = true
    try {
      let query = supabase.from('tours').select('*').is('deleted_at', null).order('created_at', { ascending: false })
      if (!showAll) query = query.eq('is_active', true)
      const { data, error } = await query
      if (error) throw error
      tours.value = data ?? []
    } finally {
      loading.value = false
    }
  }

  async function fetchTour(id: string) {
    loading.value = true
    try {
      const { data, error } = await supabase
        .from('tours').select('*').eq('id', id).single()
      if (error) throw error
      currentTour.value = data
    } finally {
      loading.value = false
    }
  }

  async function createTour(payload: TourInsert) {
    const { data, error } = await supabase.from('tours').insert(payload).select().single()
    if (error) throw error
    if (data) tours.value.unshift(data)
    return data
  }

  async function updateTour(id: string, payload: TourUpdate) {
    const { data, error } = await supabase
      .from('tours').update(payload).eq('id', id).select().single()
    if (error) throw error
    if (data) {
      const idx = tours.value.findIndex(t => t.id === id)
      if (idx !== -1) tours.value[idx] = data
      if (currentTour.value?.id === id) currentTour.value = data
    }
    return data
  }

  async function toggleActive(id: string) {
    const tour = tours.value.find(t => t.id === id)
    if (!tour) return
    return updateTour(id, { is_active: !tour.is_active })
  }

  async function deleteTour(id: string) {
    const { error } = await supabase
      .from('tours')
      .update({ deleted_at: new Date().toISOString() })
      .eq('id', id)
    if (error) throw error
    tours.value = tours.value.filter(t => t.id !== id)
    if (currentTour.value?.id === id) currentTour.value = null
  }

  return {
    tours, currentTour, loading,
    activeTours, totalTours,
    fetchTours, fetchTour, createTour, updateTour, toggleActive, deleteTour,
  }
})
