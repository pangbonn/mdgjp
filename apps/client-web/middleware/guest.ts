import { useSupabase } from '~/composables/useSupabase'

export default defineNuxtRouteMiddleware(async () => {
  if (!import.meta.client) return

  const supabase = useSupabase()
  const { data: { session } } = await supabase.auth.getSession()

  if (session) {
    return navigateTo('/account/profile')
  }
})
