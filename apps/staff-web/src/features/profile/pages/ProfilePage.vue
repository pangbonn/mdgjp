<script setup lang="ts">
// ============================================================
// ProfilePage.vue — โปรไฟล์ของฉัน
// Profile Module | Staff Web — Tour Booking System
//
// Route: /profile  (name: 'my-profile')
// Permission: ทุก staff ที่ login แล้วเข้าได้
// ============================================================

import { ref, computed, onMounted } from 'vue'
import { useAuthStore } from '@/stores/authStore'
import { supabase } from '@/lib/supabase'
import { useCloudinaryUpload, compressImage } from '@/composables/useCloudinaryUpload'

const auth   = useAuthStore()
const { uploadFile, validateFile } = useCloudinaryUpload()

// ── Form state ─────────────────────────────────────────────
const saving     = ref(false)
const toast      = ref<{ type: 'success' | 'error'; message: string } | null>(null)
const avatarFile = ref<File | null>(null)
const avatarPreview = ref<string | null>(null)
const avatarInput   = ref<HTMLInputElement | null>(null)

const form = ref({
  first_name_th: '',
  last_name_th:  '',
  first_name_en: '',
  last_name_en:  '',
  phone:         '',
})

const formError = ref('')

// ── Password change ────────────────────────────────────────
const showPasswordForm = ref(false)
const pwForm = ref({ newPassword: '', confirmPassword: '' })
const pwError   = ref('')
const pwSaving  = ref(false)

// ── Permissions grouped ────────────────────────────────────
const permissionGroups = computed(() => {
  const groups: Record<string, string[]> = {}
  for (const p of auth.permissions) {
    const prefix = p.split('.')[0] ?? 'other'
    ;(groups[prefix] ??= []).push(p)
  }
  return groups
})

const groupLabel: Record<string, string> = {
  admin:     'Admin',
  bookings:  'การจอง',
  payments:  'การชำระเงิน',
  finance:   'การเงิน',
  content:   'คอนเทนต์ (CMS)',
  seats:     'ที่นั่ง',
  trips:     'ทริป & ไกด์',
  equipment: 'อุปกรณ์',
  chat:      'CS / แชท',
  tickets:   'CS / แชท',
  packages:  'แพ็กเกจ',
  reports:   'รายงาน',
  tours:     'ทัวร์',
}

const groupColor: Record<string, string> = {
  admin:     '#EF4444',
  bookings:  '#F97316',
  payments:  '#3B82F6',
  finance:   '#06B6D4',
  content:   '#EC4899',
  seats:     '#8B5CF6',
  trips:     '#EAB308',
  equipment: '#22C55E',
  chat:      '#6366F1',
  tickets:   '#6366F1',
  packages:  '#F97316',
  reports:   '#14B8A6',
  tours:     '#F97316',
}

const groupIcon: Record<string, string> = {
  admin:     '⚙️',
  bookings:  '📋',
  payments:  '💳',
  finance:   '💰',
  content:   '✏️',
  seats:     '🪑',
  trips:     '🗺️',
  equipment: '🎒',
  chat:      '🎧',
  tickets:   '🎧',
  packages:  '📦',
  reports:   '📊',
  tours:     '🏔️',
}

function actionLabel(code: string): string {
  const action = code.split('.')[1] ?? code
  const map: Record<string, string> = {
    read:            'ดู',
    read_own:        'ดู (ของตัวเอง)',
    create:          'สร้าง',
    update:          'แก้ไข',
    delete:          'ลบ',
    manage:          'จัดการทั้งหมด',
    approve:         'อนุมัติ',
    reject:          'ปฏิเสธ',
    refund:          'คืนเงิน',
    refund_deposit:  'คืนมัดจำ',
    handover:        'ส่งมอบ',
    inspect:         'ตรวจสภาพ',
    maintenance:     'แจ้งซ่อม',
    checkin:         'เช็คอิน',
    update_status:   'อัปเดตสถานะ',
    incident:        'รายงานปัญหา',
    gallery:         'อัปโหลดรูป',
    announce:        'ส่งข้อความ',
    assign_admin:    'จัดที่นั่ง',
    respond:         'ตอบแชท',
    assign:          'มอบหมาย Ticket',
    export:          'Export',
    read_reports:    'ดูรายงาน',
    manage_expense:  'อนุมัติรายจ่าย',
    manage_staff:    'จัดการ Staff',
    manage_customers:'จัดการลูกค้า',
    assign_roles:    'Assign Role',
    manage_roles:    'จัดการ Role',
    view_audit_log:  'ดู Audit Log',
    system_settings: 'ตั้งค่าระบบ',
    manage_tours:    'จัดการทัวร์',
    manage_packages: 'จัดการแพ็กเกจ',
    manage_equip:    'จัดการอุปกรณ์',
    manage_banners:  'จัดการแบนเนอร์',
    manage_coupons:  'จัดการคูปอง',
    manage_blog:     'จัดการบทความ',
    manage_faq:      'จัดการ FAQ',
    manage_reviews:  'จัดการรีวิว',
    manage_media:    'Media Library',
    manage_vans:     'จัดการรถตู้',
    manage_policies: 'Cancellation Policy',
  }
  return map[action] ?? action
}

// ── Init ──────────────────────────────────────────────────
onMounted(() => {
  const p = auth.profile
  if (!p) return
  form.value = {
    first_name_th: p.first_name_th  ?? '',
    last_name_th:  p.last_name_th   ?? '',
    first_name_en: p.first_name_en  ?? '',
    last_name_en:  p.last_name_en   ?? '',
    phone:         p.phone          ?? '',
  }
})

// ── Avatar pick ───────────────────────────────────────────
function pickAvatar() {
  avatarInput.value?.click()
}

function onAvatarChange(e: Event) {
  const file = (e.target as HTMLInputElement).files?.[0]
  if (!file) return
  const err = validateFile(file, 5)
  if (err) { showToast('error', err); return }
  avatarFile.value    = file
  avatarPreview.value = URL.createObjectURL(file)
}

// ── Save profile ──────────────────────────────────────────
async function save() {
  formError.value = ''
  if (!form.value.first_name_th.trim()) { formError.value = 'กรุณาระบุชื่อภาษาไทย'; return }
  if (!form.value.last_name_th.trim())  { formError.value = 'กรุณาระบุนามสกุลภาษาไทย'; return }

  saving.value = true
  try {
    let avatarUrl = auth.profile?.avatar_url ?? null

    // Upload avatar ถ้ามีไฟล์ใหม่
    if (avatarFile.value) {
      avatarUrl = await uploadFile(avatarFile.value, 'marda/avatars')
      avatarFile.value    = null
      avatarPreview.value = null
    }

    const payload = {
      first_name_th: form.value.first_name_th.trim(),
      last_name_th:  form.value.last_name_th.trim(),
      first_name_en: form.value.first_name_en.trim() || null,
      last_name_en:  form.value.last_name_en.trim()  || null,
      phone:         form.value.phone.trim()          || null,
      avatar_url:    avatarUrl,
    }

    const { error } = await supabase
      .from('profiles')
      .update(payload)
      .eq('id', auth.user!.id)
    if (error) throw error

    await auth.refreshProfile()
    showToast('success', 'บันทึกโปรไฟล์สำเร็จ')
  } catch (e: any) {
    formError.value = e.message
  } finally {
    saving.value = false
  }
}

// ── Change password ───────────────────────────────────────
async function changePassword() {
  pwError.value = ''
  if (pwForm.value.newPassword.length < 8)               { pwError.value = 'รหัสผ่านต้องมีอย่างน้อย 8 ตัวอักษร'; return }
  if (pwForm.value.newPassword !== pwForm.value.confirmPassword) { pwError.value = 'รหัสผ่านไม่ตรงกัน'; return }

  pwSaving.value = true
  try {
    const { error } = await supabase.auth.updateUser({ password: pwForm.value.newPassword })
    if (error) throw error
    pwForm.value       = { newPassword: '', confirmPassword: '' }
    showPasswordForm.value = false
    showToast('success', 'เปลี่ยนรหัสผ่านสำเร็จ')
  } catch (e: any) {
    pwError.value = e.message
  } finally {
    pwSaving.value = false
  }
}

// ── Helpers ───────────────────────────────────────────────
function showToast(type: 'success' | 'error', message: string) {
  toast.value = { type, message }
  setTimeout(() => { toast.value = null }, 3500)
}

function fmtDate(s: string | null | undefined) {
  if (!s) return '—'
  return new Date(s).toLocaleDateString('th-TH', { year: 'numeric', month: 'long', day: 'numeric' })
}

const currentAvatar = computed(() =>
  avatarPreview.value ?? auth.profile?.avatar_url ?? null
)

const initials = computed(() => {
  const p = auth.profile
  if (!p) return '?'
  return `${p.first_name_th?.[0] ?? ''}${p.last_name_th?.[0] ?? ''}`.toUpperCase() || '?'
})
</script>

<template>
  <div class="p-4 md:p-6 max-w-3xl mx-auto space-y-6">

    <!-- Header -->
    <div>
      <h1 class="text-xl font-bold">โปรไฟล์ของฉัน</h1>
      <p class="text-sm text-base-content/50 mt-0.5">My Profile</p>
    </div>

    <!-- ── Section 1: Avatar + Basic Info ─────────────────── -->
    <div class="card bg-base-100 border border-base-200">
      <div class="card-body p-5 gap-5">
        <h2 class="font-semibold text-sm text-base-content/60 uppercase tracking-wide">ข้อมูลส่วนตัว</h2>

        <!-- Avatar -->
        <div class="flex items-center gap-5">
          <div class="relative group cursor-pointer" @click="pickAvatar">
            <div class="avatar placeholder">
              <div class="w-20 rounded-full bg-primary text-primary-content text-2xl font-bold ring-2 ring-base-200">
                <img v-if="currentAvatar" :src="currentAvatar" alt="avatar" class="object-cover w-full h-full rounded-full" />
                <span v-else>{{ initials }}</span>
              </div>
            </div>
            <!-- Overlay -->
            <div class="absolute inset-0 rounded-full bg-black/40 opacity-0 group-hover:opacity-100 transition-opacity flex items-center justify-center">
              <svg xmlns="http://www.w3.org/2000/svg" class="h-6 w-6 text-white" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2">
                <path stroke-linecap="round" stroke-linejoin="round" d="M3 9a2 2 0 012-2h.93a2 2 0 001.664-.89l.812-1.22A2 2 0 0110.07 4h3.86a2 2 0 011.664.89l.812 1.22A2 2 0 0018.07 7H19a2 2 0 012 2v9a2 2 0 01-2 2H5a2 2 0 01-2-2V9z" />
                <path stroke-linecap="round" stroke-linejoin="round" d="M15 13a3 3 0 11-6 0 3 3 0 016 0z" />
              </svg>
            </div>
          </div>
          <div>
            <button class="btn btn-outline btn-sm" @click="pickAvatar">เปลี่ยนรูปโปรไฟล์</button>
            <p class="text-xs text-base-content/40 mt-1">JPG, PNG, WebP · สูงสุด 5 MB</p>
            <p v-if="avatarFile" class="text-xs text-success mt-0.5">✓ เลือกไฟล์แล้ว: {{ avatarFile.name }}</p>
          </div>
          <input
            ref="avatarInput"
            type="file"
            accept="image/*"
            class="hidden"
            @change="onAvatarChange"
          />
        </div>

        <!-- Name fields -->
        <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
          <div class="form-control">
            <label class="label py-0"><span class="label-text text-xs">ชื่อ (ภาษาไทย) <span class="text-error">*</span></span></label>
            <input v-model="form.first_name_th" type="text" class="input input-bordered input-sm" placeholder="ชื่อจริง" />
          </div>
          <div class="form-control">
            <label class="label py-0"><span class="label-text text-xs">นามสกุล (ภาษาไทย) <span class="text-error">*</span></span></label>
            <input v-model="form.last_name_th" type="text" class="input input-bordered input-sm" placeholder="นามสกุล" />
          </div>
          <div class="form-control">
            <label class="label py-0"><span class="label-text text-xs">First Name (EN)</span></label>
            <input v-model="form.first_name_en" type="text" class="input input-bordered input-sm" placeholder="First name" />
          </div>
          <div class="form-control">
            <label class="label py-0"><span class="label-text text-xs">Last Name (EN)</span></label>
            <input v-model="form.last_name_en" type="text" class="input input-bordered input-sm" placeholder="Last name" />
          </div>
          <div class="form-control sm:col-span-2">
            <label class="label py-0"><span class="label-text text-xs">เบอร์โทรศัพท์</span></label>
            <input v-model="form.phone" type="tel" class="input input-bordered input-sm max-w-xs" placeholder="08x-xxx-xxxx" />
          </div>
        </div>

        <!-- Error -->
        <p v-if="formError" class="text-error text-sm">{{ formError }}</p>

        <div class="flex justify-end pt-1">
          <button class="btn btn-primary btn-sm" :disabled="saving" @click="save">
            <span v-if="saving" class="loading loading-spinner loading-xs"></span>
            บันทึก
          </button>
        </div>
      </div>
    </div>

    <!-- ── Section 2: Staff Info (read-only) ───────────────── -->
    <div class="card bg-base-100 border border-base-200">
      <div class="card-body p-5 gap-4">
        <h2 class="font-semibold text-sm text-base-content/60 uppercase tracking-wide">ข้อมูลพนักงาน</h2>
        <div class="grid grid-cols-1 sm:grid-cols-2 gap-3 text-sm">
          <div>
            <div class="text-xs text-base-content/40 mb-0.5">อีเมล</div>
            <div class="font-medium">{{ auth.user?.email }}</div>
          </div>
          <div>
            <div class="text-xs text-base-content/40 mb-0.5">รหัสพนักงาน</div>
            <div class="font-mono">{{ auth.profile?.employee_code ?? '—' }}</div>
          </div>
          <div>
            <div class="text-xs text-base-content/40 mb-0.5">แผนก</div>
            <div>{{ auth.profile?.department ?? '—' }}</div>
          </div>
          <div>
            <div class="text-xs text-base-content/40 mb-0.5">สถานะ</div>
            <span class="badge badge-sm" :class="auth.profile?.is_active ? 'badge-success' : 'badge-error'">
              {{ auth.profile?.is_active ? 'ใช้งาน' : 'ระงับ' }}
            </span>
          </div>
        </div>
        <p class="text-xs text-base-content/30">ข้อมูลนี้แก้ไขได้โดย Admin เท่านั้น</p>
      </div>
    </div>

    <!-- ── Section 3: Roles & Permissions ─────────────────── -->
    <div class="card bg-base-100 border border-base-200">
      <div class="card-body p-5 gap-4">
        <h2 class="font-semibold text-sm text-base-content/60 uppercase tracking-wide">บทบาทและสิทธิ์</h2>

        <!-- Roles -->
        <div>
          <div class="text-xs text-base-content/40 mb-2">Roles</div>
          <div v-if="auth.roles.length" class="flex flex-wrap gap-1.5">
            <span
              v-for="r in auth.roles"
              :key="r.role_id"
              class="badge badge-md font-medium text-white"
              :style="{ backgroundColor: r.role_color }"
            >{{ r.role_name }}</span>
          </div>
          <p v-else class="text-sm text-base-content/40">ยังไม่มี role</p>
        </div>

        <!-- Permissions grouped -->
        <div v-if="Object.keys(permissionGroups).length">
          <div class="flex items-center justify-between mb-3">
            <span class="text-xs text-base-content/40">สิทธิ์การเข้าถึง</span>
            <span class="badge badge-sm badge-ghost font-mono">{{ auth.permissions.length }} สิทธิ์</span>
          </div>
          <div class="grid grid-cols-1 sm:grid-cols-2 gap-2">
            <div
              v-for="(perms, prefix) in permissionGroups"
              :key="prefix"
              class="rounded-xl border p-3 space-y-2"
              :style="{ borderColor: (groupColor[prefix] ?? '#94a3b8') + '30', backgroundColor: (groupColor[prefix] ?? '#94a3b8') + '08' }"
            >
              <!-- Module header -->
              <div class="flex items-center justify-between">
                <div class="flex items-center gap-1.5">
                  <span class="text-sm">{{ groupIcon[prefix] ?? '🔧' }}</span>
                  <span
                    class="text-xs font-semibold"
                    :style="{ color: groupColor[prefix] ?? '#64748b' }"
                  >{{ groupLabel[prefix] ?? prefix }}</span>
                </div>
                <span
                  class="text-[10px] font-mono px-1.5 py-0.5 rounded-full"
                  :style="{ backgroundColor: (groupColor[prefix] ?? '#94a3b8') + '20', color: groupColor[prefix] ?? '#64748b' }"
                >{{ perms.length }}</span>
              </div>
              <!-- Actions -->
              <div class="flex flex-wrap gap-1">
                <span
                  v-for="p in perms"
                  :key="p"
                  class="inline-flex items-center text-[11px] px-2 py-0.5 rounded-md font-medium"
                  :style="{ backgroundColor: (groupColor[prefix] ?? '#94a3b8') + '15', color: (groupColor[prefix] ?? '#64748b') }"
                  :title="p"
                >{{ actionLabel(p) }}</span>
              </div>
            </div>
          </div>
        </div>
        <p v-else class="text-sm text-base-content/40">ยังไม่มี permission</p>
      </div>
    </div>

    <!-- ── Section 4: Change Password ─────────────────────── -->
    <div class="card bg-base-100 border border-base-200">
      <div class="card-body p-5 gap-4">
        <div class="flex items-center justify-between">
          <h2 class="font-semibold text-sm text-base-content/60 uppercase tracking-wide">เปลี่ยนรหัสผ่าน</h2>
          <button
            class="btn btn-ghost btn-xs"
            @click="showPasswordForm = !showPasswordForm; pwError = ''; pwForm = { newPassword: '', confirmPassword: '' }"
          >{{ showPasswordForm ? 'ยกเลิก' : 'เปลี่ยน' }}</button>
        </div>

        <template v-if="showPasswordForm">
          <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
            <div class="form-control">
              <label class="label py-0"><span class="label-text text-xs">รหัสผ่านใหม่ <span class="text-error">*</span></span></label>
              <input
                v-model="pwForm.newPassword"
                type="password"
                class="input input-bordered input-sm"
                placeholder="อย่างน้อย 8 ตัวอักษร"
                autocomplete="new-password"
              />
            </div>
            <div class="form-control">
              <label class="label py-0"><span class="label-text text-xs">ยืนยันรหัสผ่าน <span class="text-error">*</span></span></label>
              <input
                v-model="pwForm.confirmPassword"
                type="password"
                class="input input-bordered input-sm"
                placeholder="กรอกซ้ำอีกครั้ง"
                autocomplete="new-password"
              />
            </div>
          </div>

          <p v-if="pwError" class="text-error text-sm">{{ pwError }}</p>

          <div class="flex justify-end">
            <button class="btn btn-warning btn-sm" :disabled="pwSaving" @click="changePassword">
              <span v-if="pwSaving" class="loading loading-spinner loading-xs"></span>
              บันทึกรหัสผ่านใหม่
            </button>
          </div>
        </template>

        <p v-else class="text-xs text-base-content/40">
          ใช้สำหรับ login ด้วย email/password
          <span v-if="auth.profile && (auth.user?.app_metadata?.provider === 'google')" class="ml-1 text-info">
            · บัญชีนี้ใช้ Google Sign-in
          </span>
        </p>
      </div>
    </div>

  </div>

  <!-- Toast -->
  <div v-if="toast" class="toast toast-top toast-end z-50">
    <div class="alert shadow-lg" :class="toast.type === 'success' ? 'alert-success' : 'alert-error'">
      <span>{{ toast.message }}</span>
    </div>
  </div>
</template>
