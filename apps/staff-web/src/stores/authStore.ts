// ============================================================
// authStore.ts — Pinia Store สำหรับ Authentication
// Phase A-7 | Admin Module — Tour Booking System
//
// Responsibilities:
//   - เก็บ user session + profile
//   - เก็บ permissions[] และ roles[] ของ user ปัจจุบัน
//   - เรียก get_my_permissions() จาก Supabase ตอน login
//   - expose getters สำหรับ component ใช้ตรวจสิทธิ์
//
// ใช้ร่วมกับ: useAuth composable (composables/useAuth.ts)
// ============================================================

import { defineStore } from 'pinia'
import { ref, computed }  from 'vue'
import type { User, Session } from '@supabase/supabase-js'
import { supabase } from '@/lib/supabase'  // ปรับ path ตาม project structure

// ── Types ────────────────────────────────────────────────────
interface Profile {
  id:               string
  email:            string
  phone:            string | null
  first_name_th:    string
  last_name_th:     string
  first_name_en:    string | null
  last_name_en:     string | null
  avatar_url:       string | null
  employee_code:    string | null
  department:       string | null
  is_staff:         boolean
  is_active:        boolean
  is_profile_complete: boolean
}

interface RoleInfo {
  role_id:    string
  role_name:  string
  role_color: string
}

// ── Store ─────────────────────────────────────────────────────
export const useAuthStore = defineStore('auth', () => {

  // ── State ──────────────────────────────────────────────────
  const user        = ref<User | null>(null)
  const session     = ref<Session | null>(null)
  const profile     = ref<Profile | null>(null)
  const permissions = ref<string[]>([])   // ['bookings.read', 'tours.read', ...]
  const roles       = ref<RoleInfo[]>([]) // [{ role_name: 'Sales', role_color: '#...' }]
  const loading     = ref(false)
  const initialized = ref(false)          // ป้องกัน race condition ตอน app start

  // ── Getters ────────────────────────────────────────────────
  const isLoggedIn  = computed(() => !!user.value)
  const isStaff     = computed(() => profile.value?.is_staff === true)
  const displayName = computed(() =>
    profile.value
      ? `${profile.value.first_name_th} ${profile.value.last_name_th}`
      : user.value?.email ?? ''
  )

  // ── Actions ────────────────────────────────────────────────

  /**
   * initialize() — เรียกครั้งเดียวตอน app เริ่มต้น (main.ts หรือ App.vue)
   * ดึง session ที่มีอยู่ และ subscribe auth state changes
   */
  async function initialize() {
    loading.value = true
    try {
      const { data: { session: s } } = await supabase.auth.getSession()
      if (s) {
        await _onSignIn(s)
      }

      // Subscribe to auth changes (login, logout, token refresh)
      supabase.auth.onAuthStateChange(async (event, s) => {
        if (event === 'SIGNED_IN' && s) {
          await _onSignIn(s)
        } else if (event === 'TOKEN_REFRESHED' && s) {
          // อัปเดต session/user เท่านั้น ไม่ต้อง refetch permissions
          session.value = s
          user.value    = s.user
        } else if (event === 'SIGNED_OUT') {
          _onSignOut()
        }
      })
    } finally {
      loading.value   = false
      initialized.value = true
    }
  }

  /**
   * _onSignIn() — internal: ดึง profile + permissions หลัง login สำเร็จ
   */
  async function _onSignIn(s: Session) {
    session.value = s
    user.value    = s.user

    // ดึง profile + permissions + roles พร้อมกัน (parallel)
    await Promise.all([
      _fetchProfile(),
      _fetchPermissions(),
      _fetchRoles(),
    ])
  }

  /**
   * _onSignOut() — internal: clear state ทั้งหมด
   */
  function _onSignOut() {
    user.value        = null
    session.value     = null
    profile.value     = null
    permissions.value = []
    roles.value       = []
  }

  /**
   * _fetchProfile() — ดึงข้อมูล profile จาก profiles table
   */
  async function _fetchProfile() {
    if (!user.value) return
    const { data } = await supabase
      .from('profiles')
      .select('id, email, phone, first_name_th, last_name_th, first_name_en, last_name_en, avatar_url, employee_code, department, is_staff, is_active, is_profile_complete')
      .eq('id', user.value.id)
      .single()
    profile.value = data
  }

  /**
   * _fetchPermissions() — เรียก get_my_permissions() RPC
   * คืน string[] ของ permission codes ทั้งหมดของ user
   */
  async function _fetchPermissions() {
    if (!user.value) return
    const { data } = await supabase.rpc('get_my_permissions')
    permissions.value = data ?? []
  }

  /**
   * _fetchRoles() — เรียก get_my_roles() RPC
   * คืน role info สำหรับแสดง Badge ใน UI
   */
  async function _fetchRoles() {
    if (!user.value) return
    const { data } = await supabase.rpc('get_my_roles')
    roles.value = data ?? []
  }

  /**
   * signInWithEmail() — login ด้วย email + password
   */
  async function signInWithEmail(email: string, password: string) {
    const { data, error } = await supabase.auth.signInWithPassword({ email, password })
    if (error) throw error
    // รอโหลด profile + permissions ก่อน — ไม่งั้น guard เห็น isLoggedIn = false
    if (data.session) {
      await _onSignIn(data.session)
    }
    return data
  }

  /**
   * signInWithGoogle() — login ผ่าน Google OAuth (Web redirect flow)
   */
  async function signInWithGoogle() {
    const { error } = await supabase.auth.signInWithOAuth({
      provider: 'google',
      options: { redirectTo: `${window.location.origin}/auth/callback` }
    })
    if (error) throw error
  }

  /**
   * signOut() — logout
   */
  async function signOut() {
    _onSignOut()               // clear state ทันที ก่อน navigate
    await supabase.auth.signOut()
  }

  /**
   * refreshPermissions() — เรียกหลัง Admin แก้ไข roles ของตัวเอง
   */
  async function refreshPermissions() {
    await Promise.all([_fetchPermissions(), _fetchRoles()])
  }

  /**
   * refreshProfile() — เรียกหลังแก้ไข profile ของตัวเอง (ProfilePage)
   */
  async function refreshProfile() {
    await _fetchProfile()
  }

  return {
    // State
    user, session, profile, permissions, roles, loading, initialized,
    // Getters
    isLoggedIn, isStaff, displayName,
    // Actions
    initialize, signInWithEmail, signInWithGoogle, signOut,
    refreshPermissions, refreshProfile,
  }
})
