<script setup lang="ts">
// ============================================================
// StaffCreatePage.vue — หน้าสร้าง Staff ใหม่
// Route: /admin/staff/new  (name: 'admin-staff-create')
// ============================================================

import { ref, computed, onMounted, onUnmounted } from 'vue'
import StaffForm from '../components/StaffForm.vue'
import StaffRoleAssigner from '../components/StaffRoleAssigner.vue'
import ImageCropperModal from '@/components/ImageCropperModal.vue'
import { useStaff } from '../composables/useStaff'
import { useCloudinaryUpload } from '@/composables/useCloudinaryUpload'
import { supabase } from '@/lib/supabase'

const { allRoles, goToList, init } = useStaff()
const { uploadFile, validateFile }  = useCloudinaryUpload()

const staffFormRef    = ref<InstanceType<typeof StaffForm> | null>(null)
const selectedRoleIds = ref<string[]>([])
const isSubmitting    = ref(false)
const uploading       = ref(false)

// ── Avatar state ──────────────────────────────────────────
const avatarPreview  = ref<string | null>(null)
const pendingAvatar  = ref<File | null>(null)

// Cropper
const cropperOpen     = ref(false)
const cropperSrc      = ref<string | null>(null)
const cropperFileName = ref('avatar.jpg')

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

onUnmounted(() => {
  if (avatarPreview.value?.startsWith('blob:')) URL.revokeObjectURL(avatarPreview.value)
  if (cropperSrc.value?.startsWith('blob:')) URL.revokeObjectURL(cropperSrc.value)
})

// ── Initials fallback ─────────────────────────────────────
const initials = computed(() => {
  if (avatarPreview.value) return ''
  // ดึงจาก form ไม่ได้โดยตรง ใช้ placeholder แทน
  return '👤'
})

// ── Toast ─────────────────────────────────────────────────
const toastMsg  = ref('')
const toastType = ref<'success' | 'error'>('success')
let toastTimer: ReturnType<typeof setTimeout> | null = null

function showToast(type: 'success' | 'error', msg: string) {
  if (toastTimer) clearTimeout(toastTimer)
  toastType.value = type
  toastMsg.value  = msg
  toastTimer = setTimeout(() => { toastMsg.value = '' }, 3500)
}

// ── Submit ────────────────────────────────────────────────
async function onFormSubmit(values: {
  email?:          string
  password?:       string
  first_name_th:   string
  last_name_th:    string
  first_name_en?:  string
  last_name_en?:   string
  phone?:          string
  employee_code?:  string
  department?:     string
  position?:       string
  phone_internal?: string
  start_date?:     string
  notes?:          string
}) {
  isSubmitting.value = true
  let avatarUrl: string | null = null

  try {
    // 1. Upload avatar ก่อน (ถ้ามี)
    if (pendingAvatar.value) {
      uploading.value = true
      avatarUrl = await uploadFile(pendingAvatar.value, 'marda/staff')
      uploading.value = false
    }

    // 2. เรียก Edge Function (supabase.functions.invoke จัดการ auth header อัตโนมัติ)
    const { data: result, error: fnError } = await supabase.functions.invoke('staff-create', {
      body: {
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
        avatar_url:     avatarUrl,
        role_ids:       selectedRoleIds.value,
        send_invite:    false,
      },
    })

    if (fnError) throw new Error(fnError.message ?? 'สร้าง Staff ไม่สำเร็จ')
    if (!result?.success) throw new Error(result?.error ?? 'สร้าง Staff ไม่สำเร็จ')

    showToast('success', 'สร้าง Staff สำเร็จแล้ว')
    staffFormRef.value?.resetForm()
    selectedRoleIds.value = []
    removeAvatar()

    setTimeout(goToList, 1200)

  } catch (e: any) {
    uploading.value = false
    showToast('error', e.message ?? 'สร้าง Staff ไม่สำเร็จ')
  } finally {
    isSubmitting.value = false
    uploading.value    = false
  }
}

onMounted(() => init())
</script>

<template>
  <div class="p-4 md:p-6 max-w-5xl mx-auto space-y-5">

    <!-- Crop Modal (1:1 for avatar) -->
    <ImageCropperModal
      v-model="cropperOpen"
      :image-src="cropperSrc"
      aspect-ratio="1:1"
      :file-name="cropperFileName"
      @confirm="(file, url) => onCropConfirm(file, url)"
    />

    <!-- ── Page Header ─────────────────────────────────────── -->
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

    <!-- ── Upload progress ────────────────────────────────── -->
    <div v-if="uploading" class="alert alert-info text-sm gap-2">
      <span class="loading loading-spinner loading-sm"></span>
      กำลังอัปโหลดรูปโปรไฟล์...
    </div>

    <!-- ── Main Layout: Avatar | Form ─────────────────────── -->
    <div class="grid grid-cols-1 lg:grid-cols-[220px_1fr] gap-5 items-start">

      <!-- ── Left: Avatar Upload ──────────────────────────── -->
      <div class="card bg-base-100 border border-base-200 lg:sticky lg:top-6">
        <div class="card-body p-5 items-center gap-4">
          <p class="text-sm font-medium self-start">รูปโปรไฟล์</p>

          <!-- Avatar preview -->
          <div class="relative group">
            <div
              class="w-40 h-40 rounded-full overflow-hidden border-4 border-base-200 bg-base-200 flex items-center justify-center text-5xl shadow-sm"
            >
              <img
                v-if="avatarPreview"
                :src="avatarPreview"
                class="w-full h-full object-cover"
              />
              <span v-else class="text-base-content/30 select-none">{{ initials }}</span>
            </div>

            <!-- Overlay button -->
            <label
              class="absolute inset-0 rounded-full flex items-center justify-center bg-black/40 opacity-0 group-hover:opacity-100 transition-opacity cursor-pointer"
            >
              <input type="file" accept="image/*" class="hidden" :disabled="isSubmitting" @change="onAvatarSelect" />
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

          <!-- Action buttons -->
          <div class="flex flex-col gap-2 w-full">
            <label class="btn btn-outline btn-sm w-full gap-2 cursor-pointer" :class="{ 'btn-disabled': isSubmitting }">
              <input type="file" accept="image/*" class="hidden" :disabled="isSubmitting" @change="onAvatarSelect" />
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
              :disabled="isSubmitting"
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

      <!-- ── Right: Form sections ─────────────────────────── -->
      <div class="space-y-5">

        <!-- Account + Personal Info -->
        <div class="card bg-base-100 border border-base-200">
          <div class="card-body gap-1 p-5">
            <h2 class="font-semibold text-base mb-3">ข้อมูล Staff</h2>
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
              :disabled="isSubmitting"
            />
          </div>
        </div>

      </div>
    </div>

    <!-- ── Action Bar ──────────────────────────────────────── -->
    <div class="flex items-center justify-end gap-3 pt-2 border-t border-base-200">
      <button class="btn btn-ghost" :disabled="isSubmitting" @click="goToList">
        ยกเลิก
      </button>
      <button
        class="btn btn-primary gap-2"
        :class="{ loading: isSubmitting }"
        :disabled="isSubmitting"
        @click="(staffFormRef?.$el as HTMLFormElement)?.requestSubmit()"
      >
        <svg v-if="!isSubmitting" class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
            d="M18 9v3m0 0v3m0-3h3m-3 0h-3m-2-5a4 4 0 11-8 0 4 4 0 018 0zM3 20a6 6 0 0112 0v1H3v-1z"/>
        </svg>
        {{ isSubmitting ? (uploading ? 'กำลังอัปโหลด...' : 'กำลังสร้าง...') : 'สร้าง Staff' }}
      </button>
    </div>

    <!-- ── Toast ──────────────────────────────────────────── -->
    <div v-if="toastMsg" class="toast toast-top toast-end z-50">
      <div class="alert shadow-lg" :class="toastType === 'success' ? 'alert-success' : 'alert-error'">
        <span>{{ toastMsg }}</span>
      </div>
    </div>

  </div>
</template>
