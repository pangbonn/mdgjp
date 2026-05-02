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

function fullName(s: { first_name_th: string; last_name_th: string }) {
  return `${s.first_name_th} ${s.last_name_th}`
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
      <!-- Search -->
      <label class="input input-bordered input-sm flex items-center gap-2 flex-1 min-w-48">
        <svg class="w-4 h-4 text-base-content/40 shrink-0" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
            d="M21 21l-4.35-4.35M17 11A6 6 0 115 11a6 6 0 0112 0z"/>
        </svg>
        <input v-model="searchQuery" type="text" placeholder="ค้นหาชื่อ, อีเมล, รหัส..." class="grow" />
      </label>

      <!-- Filter Role -->
      <select v-model="filterRoleId" class="select select-bordered select-sm">
        <option value="">ทุก Role</option>
        <option v-for="role in allRoles" :key="role.id" :value="role.id">
          {{ role.name }}
        </option>
      </select>

      <!-- Filter Department -->
      <select v-model="filterDept" class="select select-bordered select-sm">
        <option value="">ทุกแผนก</option>
        <option v-for="dept in departments" :key="dept" :value="dept">{{ dept }}</option>
      </select>

      <!-- Filter Status -->
      <select v-model="filterStatus" class="select select-bordered select-sm">
        <option value="all">ทุกสถานะ</option>
        <option value="active">ใช้งาน</option>
        <option value="suspended">ระงับ</option>
      </select>
    </div>

    <!-- Loading skeleton -->
    <div v-if="loading" class="overflow-x-auto">
      <table class="table table-sm">
        <tbody>
          <tr v-for="i in 5" :key="i">
            <td><div class="skeleton h-4 w-32" /></td>
            <td><div class="skeleton h-4 w-48" /></td>
            <td><div class="skeleton h-4 w-24" /></td>
            <td><div class="skeleton h-4 w-20" /></td>
            <td><div class="skeleton h-4 w-16" /></td>
          </tr>
        </tbody>
      </table>
    </div>

    <!-- Staff Table -->
    <div v-else-if="filteredStaff.length" class="overflow-x-auto rounded-xl border border-base-200">
      <table class="table table-sm">
        <thead class="bg-base-200/50">
          <tr>
            <th>ชื่อ Staff</th>
            <th>อีเมล / เบอร์</th>
            <th>แผนก / ตำแหน่ง</th>
            <th>Role</th>
            <th>สถานะ</th>
            <th class="text-right">จัดการ</th>
          </tr>
        </thead>
        <tbody>
          <tr
            v-for="staff in filteredStaff"
            :key="staff.id"
            class="hover"
            :class="{ 'opacity-60': !staff.is_active }"
          >
            <!-- ชื่อ + รหัสพนักงาน -->
            <td>
              <div class="flex items-center gap-2">
                <div class="avatar placeholder shrink-0">
                  <div class="bg-neutral text-neutral-content rounded-full w-8">
                    <span class="text-xs">{{ staff.first_name_th.charAt(0) }}</span>
                  </div>
                </div>
                <div>
                  <div class="font-medium text-sm">{{ fullName(staff) }}</div>
                  <div v-if="staff.employee_code" class="text-xs text-base-content/40 font-mono">
                    {{ staff.employee_code }}
                  </div>
                </div>
              </div>
            </td>

            <!-- อีเมล / เบอร์ -->
            <td>
              <div class="text-sm">{{ staff.email }}</div>
              <div v-if="staff.phone" class="text-xs text-base-content/50">{{ staff.phone }}</div>
            </td>

            <!-- แผนก / ตำแหน่ง -->
            <td>
              <div class="text-sm">{{ staff.department || '—' }}</div>
              <div v-if="staff.position" class="text-xs text-base-content/50">{{ staff.position }}</div>
            </td>

            <!-- Roles -->
            <td>
              <div class="flex flex-wrap gap-1">
                <span
                  v-for="role in staff.roles"
                  :key="role.role_id"
                  class="badge badge-xs font-medium border"
                  :style="{
                    backgroundColor: role.role_color + '26',
                    color:           role.role_color,
                    borderColor:     role.role_color + '4D',
                  }"
                >
                  {{ role.role_name }}
                </span>
                <span v-if="!staff.roles.length" class="text-xs text-base-content/30">ไม่มี Role</span>
              </div>
            </td>

            <!-- สถานะ -->
            <td>
              <StaffStatusBadge :is-active="staff.is_active" />
            </td>

            <!-- Actions -->
            <td class="text-right">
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
      class="flex flex-col items-center justify-center py-16 text-base-content/40"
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
            :class="{ loading: suspendLoading }"
            :disabled="suspendLoading"
            @click="confirmSuspend"
          >
            ระงับบัญชี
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
