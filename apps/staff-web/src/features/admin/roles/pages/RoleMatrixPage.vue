<script setup lang="ts">
// RoleMatrixPage.vue — ตาราง Role × Permission ทั้งหมด
// Route: /admin/roles/matrix  (name: 'admin-role-matrix')
// อ่านอย่างเดียว — เห็นภาพรวมว่าแต่ละ Role มีสิทธิ์อะไรบ้าง

import { computed, onMounted, ref } from 'vue'
import { useRouter } from 'vue-router'
import { useRoleStore } from '@/stores/roleStore'

const router    = useRouter()
const roleStore = useRoleStore()

onMounted(async () => {
  await Promise.all([
    roleStore.fetchRoles(),
    roleStore.fetchAllPermissions(),
  ])
})

// ── Filter by module ─────────────────────────────────────────
const selectedModule = ref<string>('all')

const MODULE_LABELS: Record<string, string> = {
  tours:     'ทัวร์ & แพ็คเกจ',
  packages:  'ทัวร์ & แพ็คเกจ',
  bookings:  'การจอง',
  payments:  'การชำระเงิน',
  equipment: 'อุปกรณ์',
  trips:     'ทริป & ไกด์',
  seats:     'ที่นั่ง',
  chat:      'แชท & Ticket',
  tickets:   'แชท & Ticket',
  finance:   'การเงิน',
  content:   'คอนเทนต์ (CMS)',
  reports:   'รายงาน',
  admin:     'Admin',
}

const MODULE_ORDER = [
  'tours', 'bookings', 'payments', 'equipment',
  'trips', 'seats', 'chat', 'finance', 'content', 'reports', 'admin',
]

// normalize module (merge packages→tours, tickets→chat)
function normalizeModule(mod: string) {
  if (mod === 'packages') return 'tours'
  if (mod === 'tickets')  return 'chat'
  return mod
}

// permissions จัดกลุ่มตาม module
const groupedPermissions = computed(() => {
  const map: Record<string, typeof roleStore.allPermissions> = {}

  for (const p of roleStore.allPermissions) {
    const mod = normalizeModule(p.module)
    if (!map[mod]) map[mod] = []
    map[mod].push(p)
  }

  for (const mod in map) {
    map[mod]!.sort((a, b) => a.sort_order - b.sort_order)
  }

  return MODULE_ORDER
    .filter(mod => (map[mod]?.length ?? 0) > 0)
    .map(mod => ({
      key:         mod,
      label:       MODULE_LABELS[mod] ?? mod,
      permissions: map[mod] ?? [],
    }))
})

// กรองตาม selectedModule
const visibleGroups = computed(() =>
  selectedModule.value === 'all'
    ? groupedPermissions.value
    : groupedPermissions.value.filter(g => g.key === selectedModule.value)
)

// roles ที่ active
const activeRoles = computed(() =>
  roleStore.roles.filter(r => r.is_active)
)

// permission IDs ของแต่ละ role เป็น Set สำหรับ O(1) lookup
const rolePermissionSets = computed(() => {
  const map = new Map<string, Set<string>>()
  for (const role of activeRoles.value) {
    map.set(role.id, new Set(role.permissions))
  }
  return map
})

function hasPermission(roleId: string, permId: string): boolean {
  return rolePermissionSets.value.get(roleId)?.has(permId) ?? false
}

// นับ permission ต่อ role
function countForRole(roleId: string): number {
  return rolePermissionSets.value.get(roleId)?.size ?? 0
}

// นับ role ที่มี permission นี้
function countForPermission(permId: string): number {
  return activeRoles.value.filter(r => hasPermission(r.id, permId)).length
}
</script>

<template>
  <div class="p-4 md:p-6 space-y-5">

    <!-- Header -->
    <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
      <div>
        <h1 class="text-xl font-bold">Permission Matrix</h1>
        <p class="text-sm text-base-content/50 mt-0.5">
          ภาพรวมสิทธิ์ของทุก Role — คลิกชื่อ Role เพื่อแก้ไข
        </p>
      </div>
      <button
        class="btn btn-sm btn-ghost gap-1.5"
        @click="router.push({ name: 'admin-roles' })"
      >
        <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M15 19l-7-7 7-7"/>
        </svg>
        กลับหน้า Roles
      </button>
    </div>

    <!-- Loading -->
    <div v-if="roleStore.loading" class="flex items-center justify-center py-20">
      <span class="loading loading-spinner loading-lg text-primary" />
    </div>

    <template v-else>
      <!-- Module filter tabs -->
      <div class="flex flex-wrap gap-1.5">
        <button
          class="btn btn-xs"
          :class="selectedModule === 'all' ? 'btn-primary' : 'btn-ghost'"
          @click="selectedModule = 'all'"
        >
          ทั้งหมด
        </button>
        <button
          v-for="g in groupedPermissions"
          :key="g.key"
          class="btn btn-xs"
          :class="selectedModule === g.key ? 'btn-primary' : 'btn-ghost'"
          @click="selectedModule = g.key"
        >
          {{ g.label }}
        </button>
      </div>

      <!-- Matrix table -->
      <div class="overflow-x-auto rounded-xl border border-base-200">
        <table class="table table-pin-rows table-pin-cols text-sm">

          <!-- Column headers = Roles -->
          <thead>
            <tr class="bg-base-100">
              <!-- permission column -->
              <th class="bg-base-100 border-r border-base-200 min-w-52 text-base-content/60 font-normal text-xs uppercase tracking-wide">
                Permission
              </th>

              <!-- role columns -->
              <th
                v-for="role in activeRoles"
                :key="role.id"
                class="text-center min-w-28 bg-base-100"
              >
                <div class="flex flex-col items-center gap-1 py-0.5">
                  <!-- role color dot + name -->
                  <button
                    class="flex items-center gap-1.5 font-semibold text-sm hover:underline"
                    :style="{ color: role.color }"
                    @click="router.push({ name: 'admin-role-edit', params: { id: role.id } })"
                  >
                    <span
                      class="w-2 h-2 rounded-full shrink-0"
                      :style="{ backgroundColor: role.color }"
                    />
                    {{ role.name }}
                  </button>
                  <!-- permission count -->
                  <span class="badge badge-sm font-mono" :style="{ backgroundColor: role.color + '22', color: role.color }">
                    {{ countForRole(role.id) }} สิทธิ์
                  </span>
                </div>
              </th>
            </tr>
          </thead>

          <!-- Body = permissions grouped by module -->
          <tbody>
            <template v-for="group in visibleGroups" :key="group.key">

              <!-- Module header row -->
              <tr class="bg-base-200/60">
                <td
                  :colspan="activeRoles.length + 1"
                  class="py-2 px-4 text-xs font-semibold uppercase tracking-widest text-base-content/50"
                >
                  {{ group.label }}
                </td>
              </tr>

              <!-- Permission rows -->
              <tr
                v-for="perm in group.permissions"
                :key="perm.id"
                class="hover:bg-base-50 border-b border-base-200/50 last:border-0"
              >
                <!-- Permission label -->
                <td class="border-r border-base-200 py-2 px-4">
                  <div class="flex items-center justify-between gap-3">
                    <span class="text-sm">{{ perm.name_th }}</span>
                    <div class="flex items-center gap-1.5 shrink-0">
                      <span class="text-[10px] text-base-content/30 font-mono hidden sm:inline">
                        {{ perm.code }}
                      </span>
                      <!-- กี่ role ที่มี permission นี้ -->
                      <span
                        v-if="countForPermission(perm.id) > 0"
                        class="badge badge-xs badge-ghost font-mono"
                      >
                        {{ countForPermission(perm.id) }}
                      </span>
                    </div>
                  </div>
                </td>

                <!-- ✓ / — per role -->
                <td
                  v-for="role in activeRoles"
                  :key="role.id"
                  class="text-center py-2 px-2"
                >
                  <span
                    v-if="hasPermission(role.id, perm.id)"
                    class="inline-flex items-center justify-center w-6 h-6 rounded-full text-white text-xs font-bold"
                    :style="{ backgroundColor: role.color }"
                    :title="`${role.name} มีสิทธิ์ ${perm.code}`"
                  >
                    ✓
                  </span>
                  <span
                    v-else
                    class="inline-block w-4 h-px bg-base-300 rounded"
                    :title="`${role.name} ไม่มีสิทธิ์ ${perm.code}`"
                  />
                </td>
              </tr>

            </template>
          </tbody>

          <!-- Footer: total per role -->
          <tfoot>
            <tr class="bg-base-200/40 font-semibold">
              <td class="border-r border-base-200 px-4 py-2 text-xs text-base-content/50 uppercase tracking-wide">
                รวมสิทธิ์ทั้งหมด
              </td>
              <td
                v-for="role in activeRoles"
                :key="role.id"
                class="text-center py-2 text-sm font-bold"
                :style="{ color: role.color }"
              >
                {{ countForRole(role.id) }}
              </td>
            </tr>
          </tfoot>

        </table>
      </div>

      <!-- Legend -->
      <div class="flex items-center gap-4 text-xs text-base-content/50">
        <div class="flex items-center gap-1.5">
          <span class="inline-flex items-center justify-center w-5 h-5 rounded-full bg-primary text-white text-[10px] font-bold">✓</span>
          มีสิทธิ์
        </div>
        <div class="flex items-center gap-1.5">
          <span class="inline-block w-4 h-px bg-base-300 rounded" />
          ไม่มีสิทธิ์
        </div>
        <div class="flex items-center gap-1.5">
          <span class="badge badge-xs badge-ghost font-mono">3</span>
          จำนวน Role ที่มีสิทธิ์นี้
        </div>
      </div>

    </template>
  </div>
</template>
