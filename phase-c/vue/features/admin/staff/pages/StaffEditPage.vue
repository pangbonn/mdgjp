<script setup lang="ts">
// ============================================================
// StaffEditPage.vue — หน้าแก้ไข Staff + Suspend + Reset PW
// Phase C-6, C-7 | Admin Module — Tour Booking System
//
// Route: /admin/staff/:id/edit  (name: 'admin-staff-edit')
// ============================================================

import { ref, computed, onMounted } from 'vue'
import { useRoute } from 'vue-router'
import StaffForm from '../components/StaffForm.vue'
import StaffRoleAssigner from '../components/StaffRoleAssigner.vue'
import StaffStatusBadge from '../components/StaffStatusBadge.vue'
import { useStaff } from '../composables/useStaff'

const route = useRoute()
const staffId = computed(() => route.params.id as string)

const {
  loading,
  saving,
  allRoles,
  getStaffById,
  toast,
  suspendTarget,
  suspendReason,
  suspendLoading,
  requestSuspend,
  cancelSuspend,
  confirmSuspend,
  activateStaff,
  updateStaff,
  updateStaffRoles,
  resetPassword,
  goToList,
  init,
} = useStaff()

const staffFormRef        = ref<InstanceType<typeof StaffForm> | null>(null)
const selectedRoleIds     = ref<string[]>([])
const isSaving            = ref(false)

const staff = computed(() => getStaffById(staffId.value))

onMounted(async () => {
  await init()
  if (staff.value) {
    selectedRoleIds.value = staff.value.roles.map(r => r.role_id)
  }
})

async function onFormSubmit(values: {
  first_name_th:  string
  last_name_th:   string
  first_name_en?: string
  last_name_en?:  string
  phone?:         string
  employee_code?: string
  department?:    string
  position?:      string
  phone_internal?: string
  start_date?:    string
  notes?:         string
}) {
  isSaving.value = true
  try {
    // 1. Update profile info
    const ok = await updateStaff({
      id: staffId.value,
      ...values,
    })

    // 2. Sync roles
    if (ok) {
      await updateStaffRoles(staffId.value, selectedRoleIds.value)
      setTimeout(goToList, 1200)
    }
  } finally {
    isSaving.value = false
  }
}

// ── Reset Password confirm ────────────────────────────────
const showResetConfirm = ref(false)
const resetting        = ref(false)

async function onResetPassword() {
  if (!staff.value) return
  resetting.value = true
  try {
    await resetPassword(staffId.value, `${staff.value.first_name_th} ${staff.value.last_name_th}`)
    showResetConfirm.value = false
  } finally {
    resetting.value = false
  }
}
</script>

<template>
  <div class="p-4 md:p-6 max-w-4xl mx-auto space-y-6">

    <!-- Page header -->
    <div class="flex items-center gap-3">
      <button class="btn btn-ghost btn-sm" @click="goToList">
        <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M15 19l-7-7 7-7"/>
        </svg>
        กลับ
      </button>
      <div class="flex items-center gap-2">
        <h1 class="text-xl font-bold">
          {{ staff ? `${staff.first_name_th} ${staff.last_name_th}` : 'แก้ไข Staff' }}
        </h1>
        <StaffStatusBadge v-if="staff" :is-active="staff.is_active" />
      </div>
    </div>

    <!-- Loading -->
    <div v-if="loading" class="space-y-4">
      <div class="card bg-base-100 border border-base-200 p-6 space-y-3">
        <div v-for="i in 6" :key="i" class="skeleton h-10 w-full" />
      </div>
    </div>

    <!-- Not found -->
    <div
      v-else-if="!staff"
      class="text-center py-16 text-base-content/40"
    >
      ไม่พบข้อมูล Staff
    </div>

    <template v-else>
      <!-- ── Section 1: Staff Info ────────────────────────── -->
      <div class="card bg-base-100 border border-base-200">
        <div class="card-body gap-4">
          <div class="flex items-center justify-between">
            <h2 class="card-title text-base">ข้อมูลส่วนตัว</h2>
            <span class="text-xs text-base-content/40">อีเมล: {{ staff.email }}</span>
          </div>

          <StaffForm
            ref="staffFormRef"
            mode="edit"
            :initial-values="{
              first_name_th:  staff.first_name_th,
              last_name_th:   staff.last_name_th,
              first_name_en:  staff.first_name_en  ?? '',
              last_name_en:   staff.last_name_en   ?? '',
              phone:          staff.phone          ?? '',
              employee_code:  staff.employee_code  ?? '',
              department:     staff.department     ?? '',
              position:       staff.position       ?? '',
              phone_internal: staff.phone_internal ?? '',
              start_date:     staff.start_date     ?? '',
              notes:          staff.notes          ?? '',
            }"
            :exclude-id="staffId"
            :disabled="isSaving"
            @submit="onFormSubmit"
          >
            <template #actions />
          </StaffForm>
        </div>
      </div>

      <!-- ── Section 2: Role Assignment ──────────────────── -->
      <div class="card bg-base-100 border border-base-200">
        <div class="card-body gap-4">
          <h2 class="card-title text-base">กำหนด Role</h2>
          <StaffRoleAssigner
            v-model="selectedRoleIds"
            :available-roles="allRoles"
            :disabled="isSaving"
          />
        </div>
      </div>

      <!-- ── Action Buttons ─────────────────────────────────── -->
      <div class="flex items-center justify-end gap-3">
        <button class="btn btn-ghost" :disabled="isSaving" @click="goToList">
          ยกเลิก
        </button>
        <button
          class="btn btn-primary"
          :class="{ loading: isSaving }"
          :disabled="isSaving"
          @click="staffFormRef?.$el?.querySelector('form')?.requestSubmit()"
        >
          บันทึกการเปลี่ยนแปลง
        </button>
      </div>

      <!-- ── Danger Zone ─────────────────────────────────── -->
      <div class="card bg-base-100 border border-error/30">
        <div class="card-body gap-4">
          <h2 class="card-title text-base text-error">Danger Zone</h2>

          <div class="flex flex-col sm:flex-row gap-3">
            <!-- Reset Password -->
            <div class="flex-1 flex items-center justify-between gap-3 p-3 rounded-lg border border-base-200">
              <div>
                <p class="font-medium text-sm">Reset Password</p>
                <p class="text-xs text-base-content/50">ส่งลิงก์ Reset Password ไปยังอีเมล Staff</p>
              </div>
              <button
                class="btn btn-outline btn-sm btn-warning shrink-0"
                @click="showResetConfirm = true"
              >
                Reset Password
              </button>
            </div>

            <!-- Suspend / Activate -->
            <div class="flex-1 flex items-center justify-between gap-3 p-3 rounded-lg border border-base-200">
              <div>
                <p class="font-medium text-sm">{{ staff.is_active ? 'ระงับบัญชี' : 'เปิดใช้บัญชี' }}</p>
                <p class="text-xs text-base-content/50">
                  {{ staff.is_active
                    ? 'Staff จะเข้าสู่ระบบไม่ได้ทันที'
                    : 'เปิดให้ Staff กลับมาใช้งานได้อีกครั้ง'
                  }}
                </p>
              </div>
              <button
                v-if="staff.is_active"
                class="btn btn-outline btn-sm btn-error shrink-0"
                @click="requestSuspend(staff.id, `${staff.first_name_th} ${staff.last_name_th}`)"
              >
                ระงับบัญชี
              </button>
              <button
                v-else
                class="btn btn-outline btn-sm btn-success shrink-0"
                @click="activateStaff(staff.id, `${staff.first_name_th} ${staff.last_name_th}`)"
              >
                เปิดใช้บัญชี
              </button>
            </div>
          </div>
        </div>
      </div>
    </template>

    <!-- ── Suspend Confirmation Modal ──────────────────────── -->
    <dialog :open="!!suspendTarget" class="modal modal-bottom sm:modal-middle">
      <div class="modal-box">
        <h3 class="font-bold text-lg">ระงับ Staff</h3>
        <p class="py-3">
          ต้องการระงับบัญชีของ <strong class="text-error">{{ suspendTarget?.name }}</strong>?<br/>
          <span class="text-sm text-base-content/60">Session ปัจจุบันจะถูก revoke ทันที</span>
        </p>
        <div class="form-control mb-4">
          <label class="label">
            <span class="label-text text-sm">เหตุผล (ไม่บังคับ)</span>
          </label>
          <input
            v-model="suspendReason"
            type="text"
            placeholder="เช่น ลาออก, ฝ่าฝืนระเบียบ"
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
            ระงับทันที
          </button>
        </div>
      </div>
      <form method="dialog" class="modal-backdrop" @click="cancelSuspend">
        <button>close</button>
      </form>
    </dialog>

    <!-- ── Reset Password Confirm Modal ────────────────────── -->
    <dialog :open="showResetConfirm" class="modal modal-bottom sm:modal-middle">
      <div class="modal-box">
        <h3 class="font-bold text-lg">ยืนยัน Reset Password</h3>
        <p class="py-3">
          ระบบจะส่งลิงก์ Reset Password ไปยัง<br/>
          <strong>{{ staff?.email }}</strong>
        </p>
        <div class="modal-action">
          <button class="btn btn-ghost" :disabled="resetting" @click="showResetConfirm = false">
            ยกเลิก
          </button>
          <button
            class="btn btn-warning"
            :class="{ loading: resetting }"
            :disabled="resetting"
            @click="onResetPassword"
          >
            ส่งลิงก์ Reset
          </button>
        </div>
      </div>
      <form method="dialog" class="modal-backdrop" @click="showResetConfirm = false">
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
