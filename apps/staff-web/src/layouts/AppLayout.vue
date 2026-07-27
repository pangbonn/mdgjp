<script setup lang="ts">
import { ref, computed, onMounted, onUnmounted } from 'vue'
import { useRouter } from 'vue-router'
import { useAuthStore } from '@/stores/authStore'
import { useNotifications } from '@/composables/useNotifications'
import { supabase } from '@/lib/supabase'
import NotificationBell from '@/components/NotificationBell.vue'
import GlobalSearch from '@/components/GlobalSearch.vue'

const router    = useRouter()
const authStore = useAuthStore()
const notif     = useNotifications()

// ── Session check เมื่อ user กลับมาใช้งาน ───────────────────
// ครอบคลุม: สลับ tab, minimize/restore, เปิดจากสลีป, คลิกหน้าต่าง
let sessionCheckTimer: ReturnType<typeof setTimeout> | null = null

async function checkSession() {
  // timeout 8 วิ — ถ้า Supabase refresh lock ค้าง จะได้ไม่ hang ตลอดไป
  try {
    const result = await Promise.race([
      supabase.auth.getSession(),
      new Promise<never>((_, reject) =>
        setTimeout(() => reject(new Error('timeout')), 8000),
      ),
    ])
    if (!result.data.session) {
      await authStore.signOut()
      router.push({ name: 'login' })
    }
  } catch {
    // timeout หรือ error → force sign out
    await authStore.signOut()
    router.push({ name: 'login' })
  }
}

function scheduleSessionCheck() {
  // debounce 500ms — ป้องกัน visibilitychange + focus fire พร้อมกัน
  if (sessionCheckTimer) clearTimeout(sessionCheckTimer)
  sessionCheckTimer = setTimeout(checkSession, 500)
}

function onVisibilityChange() {
  if (document.visibilityState === 'visible') scheduleSessionCheck()
}

onMounted(async () => {
  await notif.fetchCounts()
  notif.subscribe()
  document.addEventListener('visibilitychange', onVisibilityChange)
  window.addEventListener('focus', scheduleSessionCheck)
})

// ── Mobile drawer ───────────────────────────────────────────
const drawerOpen = ref(false)
function closeDrawer() { drawerOpen.value = false }

// ── Global search ────────────────────────────────────────────
const searchOpen = ref(false)

function onGlobalKey(e: KeyboardEvent) {
  if ((e.ctrlKey || e.metaKey) && e.key === 'k') {
    e.preventDefault()
    searchOpen.value = true
  }
}

onMounted(() => window.addEventListener('keydown', onGlobalKey))
onUnmounted(() => {
  window.removeEventListener('keydown', onGlobalKey)
  window.removeEventListener('focus', scheduleSessionCheck)
  document.removeEventListener('visibilitychange', onVisibilityChange)
  if (sessionCheckTimer) clearTimeout(sessionCheckTimer)
  notif.unsubscribe()
})

// ── User info ───────────────────────────────────────────────
const displayName = computed(() => authStore.displayName)
const avatarUrl   = computed(() => authStore.profile?.avatar_url ?? null)
const initials    = computed(() => {
  const p = authStore.profile
  if (!p) return '?'
  return `${p.first_name_th?.[0] ?? ''}${p.last_name_th?.[0] ?? ''}`.toUpperCase() || '?'
})

async function logout() {
  await authStore.signOut()
  router.push('/login')
}

// ── Navigation ──────────────────────────────────────────────
interface NavChild {
  label:       string
  name:        string
  permission?: string
}
interface NavGroup {
  label:    string
  icon:     string
  children: NavChild[]
}

const navGroups: NavGroup[] = [
  {
    label: 'Sales',
    icon:  '🛍️',
    children: [
      { label: 'Dashboard',   name: 'sales-dashboard'                                              },
      { label: 'รายการจอง',   name: 'booking-list',      permission: 'bookings.read_own'           },
      { label: 'Walk-in',     name: 'booking-walkin',    permission: 'bookings.create'             },
      { label: 'ตรวจสลิป',   name: 'slip-verification', permission: 'payments.approve'            },
    ],
  },
  {
    label: 'Ops',
    icon:  '📅',
    children: [
      { label: 'ตารางทัวร์', name: 'ops-schedule' },
    ],
  },
  {
    label: 'CS',
    icon:  '🎧',
    children: [
      { label: 'Support Tickets', name: 'cs-tickets', permission: 'chat.read' },
    ],
  },
  {
    label: 'Equipment',
    icon:  '🎒',
    children: [
      { label: 'อุปกรณ์',        name: 'equipment-list',        permission: 'equipment.read'        },
      { label: 'ส่งมอบ/รับคืน', name: 'equipment-rentals',     permission: 'equipment.handover'    },
      { label: 'แจ้งซ่อม',      name: 'equipment-maintenance', permission: 'equipment.maintenance' },
    ],
  },
  {
    label: 'Guide',
    icon:  '🗺️',
    children: [
      { label: 'ทริปของฉัน', name: 'guide-trips', permission: 'trips.read_own' },
    ],
  },
  {
    label: 'Finance',
    icon:  '💰',
    children: [
      { label: 'ภาพรวม',         name: 'finance-dashboard', permission: 'payments.read'         },
      { label: 'Refund',          name: 'finance-refunds',   permission: 'payments.refund'        },
      { label: 'รายจ่าย',        name: 'finance-expenses'                                         },
      { label: 'รายงานการเงิน',  name: 'finance-report',    permission: 'finance.read_reports'   },
    ],
  },
  {
    label: 'CMS',
    icon:  '📋',
    children: [
      { label: 'ทัวร์',    name: 'cms-tour-list',    permission: 'content.manage_tours'    },
      { label: 'แพ็กเกจ', name: 'cms-package-list', permission: 'content.manage_packages' },
      { label: 'คูปอง',      name: 'cms-coupons',   permission: 'content.manage_coupons' },
      { label: 'พันธมิตร', name: 'cms-partners',  permission: 'content.manage_tours'   },
      { label: 'รีวิว',    name: 'cms-reviews',   permission: 'content.manage_tours'   },
    ],
  },
  {
    label: 'Admin',
    icon:  '⚙️',
    children: [
      { label: 'Roles',         name: 'admin-roles',          permission: 'admin.manage_roles'     },
      { label: 'Permission Matrix', name: 'admin-role-matrix', permission: 'admin.manage_roles'  },
      { label: 'Staff',        name: 'admin-staff',          permission: 'admin.manage_staff'     },
      { label: 'ตารางงาน',    name: 'admin-staff-schedule', permission: 'admin.manage_staff'     },
      { label: 'ลูกค้า',       name: 'admin-customers',      permission: 'admin.manage_customers' },
      { label: 'รถตู้',       name: 'admin-vans',       permission: 'admin.system_settings'   },
      { label: 'Audit Log',   name: 'admin-audit',        permission: 'admin.view_audit_log'  },
      { label: 'Master Data', name: 'admin-master-data',  permission: 'admin.system_settings' },
      { label: 'ตั้งค่าระบบ', name: 'admin-settings',    permission: 'admin.system_settings' },
    ],
  },
]

// ซ่อน group ที่ user ไม่มี permission ดู item ไหนเลย
const visibleGroups = computed(() =>
  navGroups
    .map(g => ({
      ...g,
      children: g.children.filter(
        c => !c.permission || authStore.permissions.includes(c.permission)
      ),
    }))
    .filter(g => g.children.length > 0)
)
</script>

<template>
  <!--
    DaisyUI Drawer:
    - lg+ → drawer-open (sidebar ปรากฏตลอด, ไม่มี overlay)
    - < lg  → sidebar ซ่อน, hamburger เปิดเป็น overlay
  -->
  <div class="drawer lg:drawer-open min-h-screen">
    <input
      id="sidebar-drawer"
      type="checkbox"
      class="drawer-toggle"
      v-model="drawerOpen"
    />

    <!-- ── Main content ──────────────────────────────────── -->
    <div class="drawer-content flex flex-col min-h-screen">

      <!-- Mobile top bar (hidden on lg+) -->
      <header class="lg:hidden navbar bg-base-100 border-b border-base-200 px-3 gap-2 min-h-14">
        <label
          for="sidebar-drawer"
          class="btn btn-square btn-ghost btn-sm"
          aria-label="เปิดเมนู"
        >
          <svg xmlns="http://www.w3.org/2000/svg" class="h-5 w-5" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2">
            <path stroke-linecap="round" stroke-linejoin="round" d="M4 6h16M4 12h16M4 18h16" />
          </svg>
        </label>
        <span class="font-bold text-base flex-1">Marda Tour</span>
        <!-- Search (mobile) -->
        <button class="btn btn-ghost btn-sm btn-square" aria-label="ค้นหา" @click="searchOpen = true">
          <svg xmlns="http://www.w3.org/2000/svg" class="h-5 w-5" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2">
            <path stroke-linecap="round" stroke-linejoin="round" d="M21 21l-6-6m2-5a7 7 0 11-14 0 7 7 0 0114 0z" />
          </svg>
        </button>

        <!-- Notification bell (mobile) -->
        <NotificationBell />

        <!-- Avatar (mobile) -->
        <div class="avatar placeholder">
          <div class="w-8 rounded-full bg-primary text-primary-content text-xs font-medium">
            <img v-if="avatarUrl" :src="avatarUrl" alt="avatar" class="object-cover" />
            <span v-else>{{ initials }}</span>
          </div>
        </div>
      </header>

      <!-- Page content -->
      <main class="flex-1 overflow-y-auto bg-base-200">
        <slot />
      </main>
    </div>

    <!-- ── Sidebar ────────────────────────────────────────── -->
    <div class="drawer-side z-40">
      <label for="sidebar-drawer" class="drawer-overlay" aria-label="ปิดเมนู"></label>

      <aside class="w-60 min-h-screen bg-base-100 border-r border-base-200 flex flex-col">

        <!-- Logo -->
        <div class="px-5 py-4 border-b border-base-200 shrink-0 flex items-center justify-between gap-2">
          <div>
            <div class="font-bold text-lg tracking-tight">Marda Tour</div>
            <div class="text-xs text-base-content/40 mt-0.5">Staff Portal</div>
          </div>
          <NotificationBell />
        </div>

        <!-- Search bar (desktop) -->
        <button
          class="mx-3 mt-2 mb-1 flex items-center gap-2 px-3 py-2 rounded-lg bg-base-200 hover:bg-base-300 text-base-content/40 hover:text-base-content/70 text-sm transition-colors text-left"
          @click="searchOpen = true"
        >
          <svg xmlns="http://www.w3.org/2000/svg" class="h-4 w-4 shrink-0" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2">
            <path stroke-linecap="round" stroke-linejoin="round" d="M21 21l-6-6m2-5a7 7 0 11-14 0 7 7 0 0114 0z" />
          </svg>
          <span class="flex-1">ค้นหา...</span>
          <kbd class="kbd kbd-xs font-sans">Ctrl K</kbd>
        </button>

        <!-- Navigation -->
        <nav class="flex-1 overflow-y-auto py-3 px-2">
          <template v-for="group in visibleGroups" :key="group.label">
            <!-- Group header -->
            <div class="px-3 pt-4 pb-1">
              <span class="text-[10px] font-semibold text-base-content/40 uppercase tracking-widest select-none">
                {{ group.icon }}&ensp;{{ group.label }}
              </span>
            </div>

            <!-- Nav items -->
            <router-link
              v-for="item in group.children"
              :key="item.name"
              :to="{ name: item.name }"
              class="flex items-center gap-2 px-3 py-2 rounded-lg text-sm transition-colors duration-100 text-base-content/65 hover:bg-base-200 hover:text-base-content"
              active-class="bg-primary/10 text-primary font-medium hover:bg-primary/15"
              @click="closeDrawer"
            >
              {{ item.label }}
            </router-link>
          </template>
        </nav>

        <!-- User section -->
        <div class="shrink-0 border-t border-base-200 p-3 space-y-2">

          <!-- Role badges -->
          <div v-if="authStore.roles.length" class="flex flex-wrap gap-1 px-1">
            <span
              v-for="r in authStore.roles"
              :key="r.role_id"
              class="badge badge-sm font-medium text-white"
              :style="{ backgroundColor: r.role_color }"
            >{{ r.role_name }}</span>
          </div>

          <!-- Profile link -->
          <router-link
            :to="{ name: 'my-profile' }"
            class="flex items-center gap-2 px-3 py-1.5 rounded-lg text-xs text-base-content/50 hover:bg-base-200 hover:text-base-content transition-colors"
            @click="closeDrawer"
          >
            <svg xmlns="http://www.w3.org/2000/svg" class="h-3.5 w-3.5" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2">
              <path stroke-linecap="round" stroke-linejoin="round" d="M16 7a4 4 0 11-8 0 4 4 0 018 0zM12 14a7 7 0 00-7 7h14a7 7 0 00-7-7z" />
            </svg>
            แก้ไขโปรไฟล์
          </router-link>

          <!-- Avatar + name -->
          <div class="flex items-center gap-2.5 px-1">
            <div class="avatar placeholder shrink-0">
              <div class="w-9 rounded-full bg-primary text-primary-content text-sm font-medium">
                <img v-if="avatarUrl" :src="avatarUrl" alt="avatar" class="object-cover" />
                <span v-else>{{ initials }}</span>
              </div>
            </div>
            <div class="min-w-0 flex-1">
              <div class="text-sm font-semibold truncate leading-snug">{{ displayName }}</div>
              <div class="text-[11px] text-base-content/45 truncate">{{ authStore.user?.email }}</div>
            </div>
          </div>

          <!-- Logout -->
          <button
            class="btn btn-ghost btn-xs w-full justify-start gap-2 text-base-content/50 hover:text-error hover:bg-error/10"
            @click="logout"
          >
            <svg xmlns="http://www.w3.org/2000/svg" class="h-3.5 w-3.5" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2">
              <path stroke-linecap="round" stroke-linejoin="round" d="M17 16l4-4m0 0l-4-4m4 4H7m6 4v1a3 3 0 01-3 3H6a3 3 0 01-3-3V7a3 3 0 013-3h4a3 3 0 013 3v1" />
            </svg>
            ออกจากระบบ
          </button>
        </div>

      </aside>
    </div>
  </div>

  <!-- Global Search Modal -->
  <GlobalSearch v-if="searchOpen" @close="searchOpen = false" />
</template>
