<script setup lang="ts">
// ============================================================
// RoleEditorPage.vue — หน้า Create / Edit Role
// Phase B-6 | Admin Module — Tour Booking System
//
// Routes:
//   /admin/roles/new          → create mode  (name: 'admin-role-create')
//   /admin/roles/:id/edit     → edit mode    (name: 'admin-role-edit')
// ============================================================

import { ref, computed, onMounted } from 'vue'
import { useRoute } from 'vue-router'
import RoleForm from '../components/RoleForm.vue'
import PermissionMatrix from '../components/PermissionMatrix.vue'
import { useRoles } from '../composables/useRoles'

const route = useRoute()

// ── Mode detection ────────────────────────────────────────
const roleId   = computed(() => route.params.id as string | undefined)
const isEdit   = computed(() => !!roleId.value)
const pageTitle = computed(() => isEdit.value ? 'แก้ไข Role' : 'สร้าง Role ใหม่')

// ── Composable ────────────────────────────────────────────
const {
  loading,
  saving,
  allPermissions,
  getRoleById,
  createRole,
  updateRole,
  goToList,
  init,
  toast,
} = useRoles()

// ── Edit target ───────────────────────────────────────────
const editRole = computed(() =>
  isEdit.value ? getRoleById(roleId.value!) : undefined
)

// Permission selection (v-model PermissionMatrix)
const selectedPermissionIds = ref<string[]>([])

// RoleForm ref (for resetForm)
const roleFormRef = ref<InstanceType<typeof RoleForm> | null>(null)

// ── Init ──────────────────────────────────────────────────
onMounted(async () => {
  await init()

  // pre-fill permissions จาก existing role
  if (isEdit.value && editRole.value) {
    selectedPermissionIds.value = [...editRole.value.permissions]
  }
})

// ── Submit ────────────────────────────────────────────────
async function onFormSubmit(values: {
  name: string
  color: string
  description: string
}) {
  if (isEdit.value && editRole.value) {
    // Update
    const ok = await updateRole({
      id:             editRole.value.id,
      name:           values.name,
      color:          values.color,
      description:    values.description,
      permission_ids: selectedPermissionIds.value,
    })
    if (ok) {
      setTimeout(goToList, 1200)
    }
  } else {
    // Create
    const newId = await createRole({
      name:           values.name,
      color:          values.color,
      description:    values.description,
      permission_ids: selectedPermissionIds.value,
    })
    if (newId) {
      roleFormRef.value?.resetForm()
      selectedPermissionIds.value = []
      setTimeout(goToList, 1200)
    }
  }
}

// ── System role guard ─────────────────────────────────────
const isSystemRole = computed(() => isEdit.value && editRole.value?.is_system)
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
        <h1 class="text-xl font-bold">{{ pageTitle }}</h1>
        <p v-if="isSystemRole" class="text-sm text-warning mt-0.5">
          ⚠ System Role — แก้ไขได้เฉพาะ Permissions เท่านั้น
        </p>
      </div>
    </div>

    <!-- Loading state -->
    <div v-if="loading" class="space-y-4">
      <div class="card bg-base-100 border border-base-200 p-6 space-y-3">
        <div class="skeleton h-5 w-24" />
        <div class="skeleton h-10 w-full" />
        <div class="skeleton h-5 w-24 mt-2" />
        <div class="flex gap-2">
          <div v-for="i in 10" :key="i" class="skeleton w-8 h-8 rounded-full" />
        </div>
      </div>
    </div>

    <template v-else>
      <!-- ── Section 1: Role Info Form ────────────────────── -->
      <div class="card bg-base-100 border border-base-200">
        <div class="card-body gap-4">
          <h2 class="card-title text-base">ข้อมูล Role</h2>

          <RoleForm
            ref="roleFormRef"
            :initial-values="editRole
              ? {
                  name:        editRole.name,
                  color:       editRole.color,
                  description: editRole.description ?? '',
                }
              : undefined
            "
            :exclude-id="roleId"
            :disabled="saving"
            @submit="onFormSubmit"
          >
            <!-- actions slot ว่าง — ปุ่ม submit อยู่ด้านล่างสุดหลัง PermissionMatrix -->
            <template #actions />
          </RoleForm>
        </div>
      </div>

      <!-- ── Section 2: Permission Matrix ─────────────────── -->
      <div class="card bg-base-100 border border-base-200">
        <div class="card-body gap-4">
          <h2 class="card-title text-base">สิทธิ์การเข้าถึง (Permissions)</h2>

          <PermissionMatrix
            v-model="selectedPermissionIds"
            :all-permissions="allPermissions"
          />
        </div>
      </div>

      <!-- ── Action Buttons ─────────────────────────────────── -->
      <div class="flex items-center justify-end gap-3">
        <button class="btn btn-ghost" :disabled="saving" @click="goToList">
          ยกเลิก
        </button>
        <button
          class="btn btn-primary"
          :class="{ loading: saving }"
          :disabled="saving"
          @click="roleFormRef?.$el.querySelector('form').requestSubmit()"
        >
          {{ isEdit ? 'บันทึกการเปลี่ยนแปลง' : 'สร้าง Role' }}
        </button>
      </div>
    </template>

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
