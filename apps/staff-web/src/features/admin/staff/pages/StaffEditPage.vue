<script setup lang="ts">
// ============================================================
// StaffEditPage.vue — หน้าแก้ไข Staff + Suspend + Reset PW
// Phase C-6, C-7 | Admin Module — Tour Booking System
//
// Route: /admin/staff/:id/edit  (name: 'admin-staff-edit')
// ============================================================

import { ref, computed, onMounted, onUnmounted } from 'vue'
import { useRoute } from 'vue-router'
import StaffForm from '../components/StaffForm.vue'
import StaffRoleAssigner from '../components/StaffRoleAssigner.vue'
import StaffStatusBadge from '../components/StaffStatusBadge.vue'
import ImageCropperModal from '@/components/ImageCropperModal.vue'
import { useStaff } from '../composables/useStaff'
import { useCloudinaryUpload } from '@/composables/useCloudinaryUpload'

const route   = useRoute()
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

const { uploadFile, validateFile } = useCloudinaryUpload()

const staffFormRef    = ref<InstanceType<typeof StaffForm> | null>(null)
const selectedRoleIds = ref<string[]>([])
const isSaving        = ref(false)
const uploading       = ref(false)

const staff = computed(() => getStaffById(staffId.value))

// ── Avatar state ───────────────────────────────────────────
const avatarPreview  = ref<string | null>(null)
const pendingAvatar  = ref<File | null>(null)

// Cropper
const cropperOpen     = ref(false)
const cropperSrc      = ref<string | null>(null)
const cropperFileName = ref('avatar.jpg')

onMounted(async () => {
  await init()
  if (staff.value) {
    selectedRoleIds.value = staff.value.roles.map(r => r.role_id)
    avatarPreview.value   = staff.value.avatar_url ?? null
  }
})

onUnmounted(() => {
  if (avatarPreview.value?.startsWith('blob:')) URL.revokeObjectURL(avatarPreview.value)
  if (cropperSrc.value?.startsWith('blob:'))    URL.revokeObjectURL(cropperSrc.value)
})

function onAvatarSelect(e: Event) {
  const file = (e.target as HTMLInputElement).files?.[0]
  if (!file) return
  const err = validateFile(file)
  if (err) { showToast('error', err); return }
  cropperSrc.value      = URL.createObjectURL(file)
  cropperFileName.value = file.name
  cropperOpen.value     = true
  ;(e.target as HTMLInputElement).value = ''
}

function onCropConfirm(file: File, previewUrl: string) {
  if (cropperSrc.value?.startsWith('blob:')) URL.revokeObjectURL(cropperSrc.value)
  cropperSrc.value = null
  if (avatarPreview.value?.startsWith('blob:')) URL.revokeObjectURL(avatarPreview.value)
  pendingAvatar.value = file
  avatarPreview.value = previewUrl
}

function removeAvatar() {
  if (avatarPreview.value?.startsWith('blob:')) URL.revokeObjectURL(avatarPreview.value)
  pendingAvatar.value = null
  avatarPreview.value = null
}

// ── Toast ──────────────────────────────────────────────────
function showToast(type: 'success' | 'error', msg: string) {
  // reuse store toast via updateStaff's error surfacing — fallback local
  console.warn(`[toast] ${type}: ${msg}`)
}

// ── Submit ─────────────────────────────────────────────────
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
  let avatarUrl: string | null | undefined = undefined // undefined = ไม่เปลี่ยน

  try {
    // 1. Upload avatar ถ้ามีรูปใหม่
    if (pendingAvatar.value) {
      uploading.value = true
      avatarUrl = await uploadFile(pendingAvatar.value, 'marda/staff')
      uploading.value = false
    } else if (avatarPreview.value === null && staff.value?.avatar_url) {
      // ลบรูป
      avatarUrl = null
    }

    // 2. Update profile
    const payload: any = { id: staffId.value, ...values }
    if (avatarUrl !== undefined) payload.avatar_url = avatarUrl

    await updateStaff(payload)

    // 3. Sync roles
    await updateStaffRoles(staffId.value, selectedRoleIds.value)

    pendingAvatar.value = null
    setTimeout(goToList, 1200)
  } catch {
    uploading.value = false
  } finally {
    isSaving.value  = false
    uploading.value = false
  }
}

// ── Reset Password confirm ─────────────────────────────────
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
  <div class="p-4 md:p-6 max-w-5xl mx-auto space-y-5">

    <!-- Crop Modal -->
    <ImageCropperModal
      v-model="cropperOpen"
      :image-src="cropperSrc"
      aspect-ratio="1:1"
      :file-name="cropperFileName"
      @confirm="(file, url) => onCropConfirm(file, url)"
    />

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

    <!-- Upload progress -->
    <div v-if="uploading" class="alert alert-info text-sm gap-2">
      <span class="loading loading-spinner loading-sm"></span>
      กำลังอัปโหลดรูปโปรไฟล์...
    </div>

    <!-- Loading skeleton -->
    <div v-if="loading" class="space-y-4">
      <div class="card bg-base-100 border border-base-200 p-6 space-y-3">
        <div v-for="i in 6" :key="i" class="skeleton h-10 w-full" />
      </div>
    </div>

    <!-- Not found -->
    <div v-else-if="!staff" class="text-center py-16 text-base-content/40">
      ไม่พบข้อมูล Staff
    </div>

    <template v-else>

      <!-- ── Main Layout: Avatar | Form ───────────────────── -->
      <div class="grid grid-cols-1 lg:grid-cols-[220px_1fr] gap-5 items-start">

        <!-- ── Left: Avatar ────────────────────────────────── -->
        <div class="card bg-base-100 border border-base-200 lg:sticky lg:top-6">
          <div class="card-body p-5 items-center gap-4">
            <p class="text-sm font-medium self-start">รูปโปรไฟล์</p>

            <!-- Avatar preview -->
            <div class="relative group">
              <div class="w-40 h-40 rounded-full overflow-hidden border-4 border-base-200 bg-base-200 flex items-center justify-center text-4xl shadow-sm">
                <img
                  v-if="avatarPreview"
                  :src="avatarPreview"
                  class="w-full h-full object-cover"
                />
                <span v-else class="text-3xl font-semibold text-base-content/30 select-none">
                  {{ staff.first_name_th.charAt(0) }}
                </span>
              </div>

              <!-- Overlay -->
              <label class="absolute inset-0 rounded-full flex items-center justify-center bg-black/40 opacity-0 group-hover:opacity-100 transition-opacity cursor-pointer">
                <input type="file" accept="image/*" class="hidden" :disabled="isSaving" @change="onAvatarSelect" />
                <div class="text-white text-center">
                  <svg class="w-7 h-7 mx-auto" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                    <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
                      d="M3 9a2 2 0 012-2h.93a2 2 0 001.664-.89l.812-1.22A2 2 0 0110.07 4h3.86a2 2 0 011.664.89l.812 1.22A2 2 0 0018.07 7H19a2 2 0 012 2v9a2 2 0 01-2 2H5a2 2 0 01-2-2V9z"/>
                    <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M15 13a3 3 0 11-6 0 3 3 0 016 0z"/>
                  </svg>
                  <span class="text-xs mt-1">เปลี่ยนรูป</span>
                </div>
              </label>
            </div>

            <!-- Buttons -->
            <div class="flex flex-col gap-2 w-full">
              <label class="btn btn-outline btn-sm w-full gap-2 cursor-pointer" :class="{ 'btn-disabled': isSaving }">
                <input type="file" accept="image/*" class="hidden" :disabled="isSaving" @change="onAvatarSelect" />
                <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                  <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
                    d="M4 16v1a3 3 0 003 3h10a3 3 0 003-3v-1m-4-8l-4-4m0 0L8 8m4-4v12"/>
                </svg>
                เลือกรูป
              </label>
              <button
                v-if="avatarPreview"
                type="button"
                class="btn btn-ghost btn-sm w-full text-error gap-2"
                :disabled="isSaving"
                @click="removeAvatar"
              >
                <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                  <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M6 18L18 6M6 6l12 12"/>
                </svg>
                ลบรูป
              </button>
            </div>

            <p class="text-xs text-base-content/40 text-center leading-relaxed">
              JPG, PNG, WebP<br>ขนาดสูงสุด 10MB<br>จะ crop เป็น 1:1
            </p>
          </div>
        </div>

        <!-- ── Right: Form sections ──────────────────────── -->
        <div class="space-y-5">

          <!-- Staff Info -->
          <div class="card bg-base-100 border border-base-200">
            <div class="card-body gap-1 p-5">
              <div class="flex items-center justify-between mb-3">
                <h2 class="font-semibold text-base">ข้อมูลส่วนตัว</h2>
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

          <!-- Role Assignment -->
          <div class="card bg-base-100 border border-base-200">
            <div class="card-body p-5 gap-3">
              <div>
                <h2 class="font-semibold text-base">กำหนด Role</h2>
                <p class="text-sm text-base-content/50 mt-0.5">Staff 1 คนสามารถมีได้หลาย Role</p>
              </div>
              <StaffRoleAssigner
                v-model="selectedRoleIds"
                :available-roles="allRoles"
                :disabled="isSaving"
              />
            </div>
          </div>

        </div>
      </div>

      <!-- ── Action Bar ─────────────────────────────────────── -->
      <div class="flex items-center justify-end gap-3 pt-2 border-t border-base-200">
        <button class="btn btn-ghost" :disabled="isSaving" @click="goToList">
          ยกเลิก
        </button>
        <button
          class="btn btn-primary gap-2"
          :class="{ loading: isSaving }"
          :disabled="isSaving"
          @click="(staffFormRef?.$el as HTMLFormElement)?.requestSubmit()"
        >
          <svg v-if="!isSaving" class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
              d="M5 13l4 4L19 7"/>
          </svg>
          {{ isSaving ? (uploading ? 'กำลังอัปโหลด...' : 'กำลังบันทึก...') : 'บันทึกการเปลี่ยนแปลง' }}
        </button>
      </div>

      <!-- ── Danger Zone ─────────────────────────────────────── -->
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
              <button class="btn btn-outline btn-sm btn-warning shrink-0" @click="showResetConfirm = true">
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
          <button class="btn btn-ghost" :disabled="suspendLoading" @click="cancelSuspend">ยกเลิก</button>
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
      <form method="dialog" class="modal-backdrop" @click="cancelSuspend"><button>close</button></form>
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
          <button class="btn btn-ghost" :disabled="resetting" @click="showResetConfirm = false">ยกเลิก</button>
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
      <form method="dialog" class="modal-backdrop" @click="showResetConfirm = false"><button>close</button></form>
    </dialog>

    <!-- ── Toast ──────────────────────────────────────────── -->
    <div v-if="toast" class="toast toast-top toast-end z-50">
      <div class="alert shadow-lg" :class="toast.type === 'success' ? 'alert-success' : 'alert-error'">
        <span>{{ toast.message }}</span>
      </div>
    </div>

  </div>
</template>
