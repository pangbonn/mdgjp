import { createClient, type SupabaseClient } from '@supabase/supabase-js'

let _client: SupabaseClient | null = null

export function useSupabase(): SupabaseClient {
  if (_client) return _client
  const config = useRuntimeConfig()
  _client = createClient(config.public.supabaseUrl, config.public.supabaseAnonKey)
  return _client
}

// ─── Types from v_tour_cards view ─────────────────────────────────────────────

export interface TourCardRow {
  id: string
  title_th: string
  title_en: string | null
  location: string
  duration_days: number
  duration_nights: number
  category: string
  cover_image_url: string | null
  is_featured: boolean
  sort_order: number
  min_price: number | null
  early_bird_discount: number | null
  early_bird_deadline: string | null
  total_available_seats: number | null
  total_seats: number | null
  has_open_package: boolean
  has_tentative_package: boolean
  all_full: boolean
  booking_count: number
  unique_travelers: number
  review_count: number
  avg_rating: number | null
}

export interface UpcomingPackageRow {
  id: string
  name: string
  departure_date: string
  return_date: string
  status: string
  available_seats: number
  total_seats: number
  tours: {
    id: string
    title_th: string
    location: string
    category: string
  } | null
}
