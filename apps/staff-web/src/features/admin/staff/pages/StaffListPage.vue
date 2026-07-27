<script setup lang="ts">
// ============================================================
// StaffListPage.vue — หน้าหลัก Staff Management
// Phase C-3 | Admin Module — Tour Booking System
//
// Route: /admin/staff  (name: 'admin-staff')
// ============================================================

import { onMounted } from 'vue'
import StaffStatusBadge from '../components/StaffStatusBadge.vue'
import { useStaff } from '../composables/useStaff'

const {
  loading,
  filteredStaff,
  allRoles,
  departments,
  searchQuery,
  filterRoleId,
  filterDept,
  filterStatus,
  storeError,
  toast,
  suspendTarget,
  suspendReason,
  suspendLoading,
  requestSuspend,
  cancelSuspend,
  confirmSuspend,
  activateStaff,
  goToCreate,
  goToEdit,
  init,
} = useStaff()

onMounted(() => init())

function fullName(s: { first_name_th: string | null; last_name_th: string | null }) {
  return [s.first_name_th, s.last_name_th].filter(Boolean).join(' ') || '(ไม่มีชื่อ)'
}
</script>

<template>
  <div class="p-4 md:p-6 max-w-6xl mx-auto space-y-5">

    <!-- Page header -->
    <div class="flex items-center justify-between gap-4">
      <div>
        <h1 class="text-xl font-bold">จัดการ Staff</h1>
        <p class="text-sm text-base-content/50 mt-0.5">เพิ่ม แก้ไข และจัดการสิทธิ์การเข้าถึงของพนักงาน</p>
      </div>
      <button class="btn btn-primary btn-sm gap-1" @click="goToCreate">
        <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 4v16m8-8H4"/>
        </svg>
        เพิ่ม Staff
      </button>
    </div>

    <!-- Search + Filters -->
    <div class="flex flex-wrap gap-2">
      <label class="input input-bordered input-sm flex items-center gap-2 flex-1 min-w-48">
        <svg class="w-4 h-4 text-base-content/40 shrink-0" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
            d="M21 21l-4.35-4.35M17 11A6 6 0 115 11a6 6 0 0112 0z"/>
        </svg>
        <input v-model="searchQuery" type="text" placeholder="ค้นหาชื่อ, อีเมล, รหัส..." class="grow" />
      </label>

      <select v-model="filterRoleId" class="select select-bordered select-sm">
        <option value="">ทุก Role</option>
        <option v-for="role in allRoles" :key="role.id" :value="role.id">{{ role.name }}</option>
      </select>

      <select v-model="filterDept" class="select select-bordered select-sm">
        <option value="">ทุกแผนก</option>
        <option v-for="dept in departments" :key="dept" :value="dept">{{ dept }}</option>
      </select>

      <select v-model="filterStatus" class="select select-bordered select-sm">
        <option value="all">ทุกสถานะ</option>
        <option value="active">ใช้งาน</option>
        <option value="suspended">ระงับ</option>
      </select>
    </div>

    <!-- Error -->
    <div v-if="storeError" class="alert alert-error text-sm">
      <svg class="w-4 h-4 shrink-0" fill="none" stroke="currentColor" viewBox="0 0 24 24">
        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 8v4m0 4h.01M21 12a9 9 0 11-18 0 9 9 0 0118 0z"/>
      </svg>
      <span>{{ storeError }}</span>
    </div>

    <!-- Loading skeleton -->
    <div v-if="loading" class="rounded-2xl border border-base-200 shadow-sm overflow-hidden">
      <div class="bg-base-300 px-4 py-3 flex gap-6">
        <div class="skeleton h-3 w-24 rounded" />
        <div class="skeleton h-3 w-32 rounded" />
        <div class="skeleton h-3 w-28 rounded" />
        <div class="skeleton h-3 w-16 rounded" />
      </div>
      <div class="divide-y divide-base-200 bg-base-100">
        <div v-for="i in 5" :key="i" class="flex items-center gap-4 px-4 py-3">
          <div class="skeleton w-9 h-9 rounded-full shrink-0" />
          <div class="space-y-1.5 flex-1">
            <div class="skeleton h-3 w-36 rounded" />
            <div class="skeleton h-2.5 w-20 rounded" />
          </div>
          <div class="skeleton h-3 w-44 rounded hidden sm:block" />
          <div class="skeleton h-3 w-24 rounded hidden md:block" />
          <div class="skeleton h-5 w-16 rounded-full hidden lg:block" />
          <div class="skeleton h-6 w-20 rounded ml-auto" />
        </div>
      </div>
    </div>

    <!-- Staff Table -->
    <div v-else-if="filteredStaff.length" class="rounded-2xl border border-base-200 shadow-sm overflow-x-auto">
      <table class="w-full text-sm">
        <thead>
          <tr class="bg-base-300 text-base-content/70 text-xs font-semibold uppercase tracking-wide">
            <th class="px-4 py-3 text-left">ชื่อ Staff</th>
            <th class="px-4 py-3 text-left">อีเมล / เบอร์</th>
            <th class="px-4 py-3 text-left hidden md:table-cell">แผนก / ตำแหน่ง</th>
            <th class="px-4 py-3 text-left hidden lg:table-cell">Role</th>
            <th class="px-4 py-3 text-left">สถานะ</th>
            <th class="px-4 py-3 text-right">จัดการ</th>
          </tr>
        </thead>
        <tbody class="divide-y divide-base-200 bg-base-100">
          <tr
            v-for="staff in filteredStaff"
            :key="staff.id"
            class="hover:bg-base-200/40 transition-colors"
            :class="{ 'opacity-50': !staff.is_active }"
          >
            <!-- ชื่อ + รหัสพนักงาน -->
            <td class="px-4 py-3">
              <div class="flex items-center gap-3">
                <div class="w-9 h-9 rounded-full shrink-0 overflow-hidden bg-base-300 flex items-center justify-center">
                  <img
                    v-if="staff.avatar_url"
                    :src="staff.avatar_url"
                    class="w-full h-full object-cover"
                  />
                  <span v-else class="text-sm font-semibold text-base-content/50">
                    {{ staff.first_name_th?.charAt(0) ?? '?' }}
                  </span>
                </div>
                <div>
                  <div class="font-medium leading-tight">{{ fullName(staff) }}</div>
                  <div v-if="staff.employee_code" class="text-xs text-base-content/40 font-mono mt-0.5">
                    {{ staff.employee_code }}
                  </div>
                </div>
              </div>
            </td>

            <!-- อีเมล / เบอร์ -->
            <td class="px-4 py-3">
              <div class="text-sm leading-tight">{{ staff.email }}</div>
              <div v-if="staff.phone" class="text-xs text-base-content/50 mt-0.5">{{ staff.phone }}</div>
            </td>

            <!-- แผนก / ตำแหน่ง -->
            <td class="px-4 py-3 hidden md:table-cell">
              <div class="leading-tight">{{ staff.department || '—' }}</div>
              <div v-if="staff.position" class="text-xs text-base-content/50 mt-0.5">{{ staff.position }}</div>
            </td>

            <!-- Roles -->
            <td class="px-4 py-3 hidden lg:table-cell">
              <div class="flex flex-wrap gap-1">
                <span
                  v-for="role in staff.roles"
                  :key="role.role_id"
                  class="inline-flex items-center px-2 py-0.5 rounded-full text-xs font-medium border"
                  :style="{
                    backgroundColor: role.role_color + '20',
                    color:           role.role_color,
                    borderColor:     role.role_color + '40',
                  }"
                >
                  {{ role.role_name }}
                </span>
                <span v-if="!staff.roles.length" class="text-xs text-base-content/30">—</span>
              </div>
            </td>

            <!-- สถานะ -->
            <td class="px-4 py-3">
              <span
                class="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full text-xs font-medium"
                :class="staff.is_active
                  ? 'bg-success/10 text-success'
                  : 'bg-error/10 text-error'"
              >
                <span
                  class="w-1.5 h-1.5 rounded-full"
                  :class="staff.is_active ? 'bg-success' : 'bg-error'"
                />
                {{ staff.is_active ? 'ใช้งาน' : 'ระงับ' }}
              </span>
            </td>

            <!-- Actions -->
            <td class="px-4 py-3 text-right">
              <div class="flex justify-end gap-1">
                <button
                  class="btn btn-ghost btn-xs"
                  @click="goToEdit(staff.id)"
                >
                  แก้ไข
                </button>
                <button
                  v-if="staff.is_active"
                  class="btn btn-ghost btn-xs text-error"
                  @click="requestSuspend(staff.id, fullName(staff))"
                >
                  ระงับ
                </button>
                <button
                  v-else
                  class="btn btn-ghost btn-xs text-success"
                  @click="activateStaff(staff.id, fullName(staff))"
                >
                  เปิดใช้
                </button>
              </div>
            </td>
          </tr>
        </tbody>
      </table>
    </div>

    <!-- Empty state -->
    <div
      v-else
      class="flex flex-col items-center justify-center py-16 text-base-content/40 rounded-2xl border border-base-200"
    >
      <svg class="w-12 h-12 mb-3" fill="none" stroke="currentColor" viewBox="0 0 24 24">
        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="1.5"
          d="M16 7a4 4 0 11-8 0 4 4 0 018 0zM12 14a7 7 0 00-7 7h14a7 7 0 00-7-7z"/>
      </svg>
      <p class="text-sm">{{ searchQuery || filterRoleId || filterDept || filterStatus !== 'all' ? 'ไม่พบ Staff ที่ค้นหา' : 'ยังไม่มี Staff' }}</p>
      <button v-if="!searchQuery" class="btn btn-sm btn-ghost mt-3" @click="goToCreate">
        เพิ่ม Staff แรก
      </button>
    </div>

    <!-- ── Suspend Confirmation Modal ──────────────────────── -->
    <dialog :open="!!suspendTarget" class="modal modal-bottom sm:modal-middle">
      <div class="modal-box">
        <h3 class="font-bold text-lg">ระงับ Staff</h3>
        <p class="py-3">
          ต้องการระงับบัญชีของ <strong class="text-error">{{ suspendTarget?.name }}</strong> ใช่หรือไม่?<br/>
          <span class="text-sm text-base-content/60">Staff จะเข้าสู่ระบบไม่ได้ทันที</span>
        </p>
        <div class="form-control mb-4">
          <label class="label">
            <span class="label-text text-sm">เหตุผลการระงับ (ไม่บังคับ)</span>
          </label>
          <input
            v-model="suspendReason"
            type="text"
            placeholder="เช่น ลาออก, ฝ่าฝืนกฎ"
            class="input input-bordered input-sm w-full"
          />
        </div>
        <div class="modal-action">
          <button class="btn btn-ghost" :disabled="suspendLoading" @click="cancelSuspend">
            ยกเลิก
          </button>
          <button
            class="btn btn-error"
            :disabled="suspendLoading"
            @click="confirmSuspend"
          >
            <span v-if="suspendLoading" class="loading loading-spinner loading-sm" />
            <span>{{ suspendLoading ? 'กำลังระงับ...' : 'ระงับบัญชี' }}</span>
          </button>
        </div>
      </div>
      <form method="dialog" class="modal-backdrop" @click="cancelSuspend">
        <button>close</button>
      </form>
    </dialog>

    <!-- ── Toast ──────────────────────────────────────────── -->
    <div v-if="toast" class="toast toast-top toast-end z-50">
      <div
        class="alert shadow-lg"
        :class="toast.type === 'success' ? 'alert-success' : 'alert-error'"
      >
        <span>{{ toast.message }}</span>
      </div>
    </div>

  </div>
</template>
