<script setup lang="ts">
// ============================================================
// StaffCreatePage.vue — หน้าสร้าง Staff ใหม่
// Phase C-5 | Admin Module — Tour Booking System
//
// Route: /admin/staff/new  (name: 'admin-staff-create')
// ============================================================

import { ref, onMounted } from 'vue'
import StaffForm from '../components/StaffForm.vue'
import StaffRoleAssigner from '../components/StaffRoleAssigner.vue'
import { useStaff } from '../composables/useStaff'
import { supabase } from '@/lib/supabase'

const {
  allRoles,
  saving,
  toast,
  goToList,
  init,
} = useStaff()

const staffFormRef        = ref<InstanceType<typeof StaffForm> | null>(null)
const selectedRoleIds     = ref<string[]>([])
const isSubmitting        = ref(false)

onMounted(() => init())

async function onFormSubmit(values: {
  email:          string
  password:       string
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
  isSubmitting.value = true
  try {
    const { data: { session } } = await supabase.auth.getSession()
    if (!session) throw new Error('Not authenticated')

    const res = await fetch(
      `${import.meta.env.VITE_SUPABASE_URL}/functions/v1/staff-create`,
      {
        method:  'POST',
        headers: {
          'Content-Type':  'application/json',
          'Authorization': `Bearer ${session.access_token}`,
        },
        body: JSON.stringify({
          email:          values.email,
          password:       values.password,
          first_name_th:  values.first_name_th,
          last_name_th:   values.last_name_th,
          first_name_en:  values.first_name_en,
          last_name_en:   values.last_name_en,
          phone:          values.phone,
          employee_code:  values.employee_code,
          department:     values.department,
          position:       values.position,
          phone_internal: values.phone_internal,
          start_date:     values.start_date,
          notes:          values.notes,
          role_ids:       selectedRoleIds.value,
          send_invite:    false,
        }),
      }
    )

    const result = await res.json()
    if (!result.success) throw new Error(result.error ?? 'สร้าง Staff ไม่สำเร็จ')

    // Reset form
    staffFormRef.value?.resetForm()
    selectedRoleIds.value = []

    // Redirect after short delay
    setTimeout(goToList, 1200)
  } catch (e: any) {
    // toast จาก useStaff ไม่มีที่ตรง — ใช้ local toast แทน
    localToastMsg.value = e.message ?? 'สร้าง Staff ไม่สำเร็จ'
    localToastType.value = 'error'
    setTimeout(() => { localToastMsg.value = '' }, 3500)
  } finally {
    isSubmitting.value = false
  }
}

// Local toast สำหรับ page นี้ (Edge Function call ไม่ผ่าน store)
const localToastMsg  = ref('')
const localToastType = ref<'success' | 'error'>('success')

function onSubmitSuccess() {
  localToastMsg.value  = 'สร้าง Staff สำเร็จแล้ว'
  localToastType.value = 'success'
  setTimeout(() => { localToastMsg.value = '' }, 1200)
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
      <div>
        <h1 class="text-xl font-bold">เพิ่ม Staff ใหม่</h1>
        <p class="text-sm text-base-content/50 mt-0.5">สร้างบัญชีและกำหนด Role</p>
      </div>
    </div>

    <!-- ── Section 1: Staff Info ──────────────────────────── -->
    <div class="card bg-base-100 border border-base-200">
      <div class="card-body gap-4">
        <h2 class="card-title text-base">ข้อมูล Staff</h2>
        <StaffForm
          ref="staffFormRef"
          mode="create"
          :disabled="isSubmitting"
          @submit="onFormSubmit"
        >
          <template #actions />
        </StaffForm>
      </div>
    </div>

    <!-- ── Section 2: Role Assignment ────────────────────── -->
    <div class="card bg-base-100 border border-base-200">
      <div class="card-body gap-4">
        <h2 class="card-title text-base">กำหนด Role</h2>
        <p class="text-sm text-base-content/50">
          Staff 1 คนสามารถมีได้หลาย Role
        </p>
        <StaffRoleAssigner
          v-model="selectedRoleIds"
          :available-roles="allRoles"
          :disabled="isSubmitting"
        />
      </div>
    </div>

    <!-- ── Action Buttons ─────────────────────────────────── -->
    <div class="flex items-center justify-end gap-3">
      <button class="btn btn-ghost" :disabled="isSubmitting" @click="goToList">
        ยกเลิก
      </button>
      <button
        class="btn btn-primary"
        :class="{ loading: isSubmitting }"
        :disabled="isSubmitting"
        @click="staffFormRef?.$el?.querySelector('form')?.requestSubmit()"
      >
        สร้าง Staff
      </button>
    </div>

    <!-- ── Toast ──────────────────────────────────────────── -->
    <div v-if="localToastMsg" class="toast toast-top toast-end z-50">
      <div
        class="alert shadow-lg"
        :class="localToastType === 'success' ? 'alert-success' : 'alert-error'"
      >
        <span>{{ localToastMsg }}</span>
      </div>
    </div>

  </div>
</template>
