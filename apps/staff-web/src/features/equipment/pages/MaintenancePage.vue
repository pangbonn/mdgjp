<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { useEquipmentStore, type MaintenanceStatus } from '@/stores/equipmentStore'
import { useAuthStore } from '@/stores/authStore'
import { useCloudinaryUpload } from '@/composables/useCloudinaryUpload'

const store  = useEquipmentStore()
const auth   = useAuthStore()
const { uploadFile } = useCloudinaryUpload()

const canManage = computed(() => auth.permissions.includes('equipment.manage'))

// ── Filter ───────────────────────────────────────────────────
const filterStatus = ref<MaintenanceStatus | ''>('')

const filtered = computed(() => {
  if (!filterStatus.value) return store.maintenance
  return store.maintenance.filter(m => m.status === filterStatus.value)
})

onMounted(async () => {
  await Promise.all([store.fetchEquipments(), store.fetchMaintenance()])
})

// ── Create Modal ─────────────────────────────────────────────
const showModal      = ref(false)
const formEquipment  = ref('')
const formTitle      = ref('')
const formDesc       = ref('')
const formPhotos     = ref<File[]>([])
const formError      = ref('')
const uploading      = ref(false)

function openModal() {
  formEquipment.value = ''
  formTitle.value     = ''
  formDesc.value      = ''
  formPhotos.value    = []
  formError.value     = ''
  showModal.value     = true
}

function onPhotos(e: Event) {
  const files = (e.target as HTMLInputElement).files
  if (files) formPhotos.value = [...formPhotos.value, ...Array.from(files)]
}

async function submitMaintenance() {
  if (!formEquipment.value || !formTitle.value.trim()) {
    formError.value = 'กรุณาเลือกอุปกรณ์และระบุหัวข้อ'
    return
  }
  formError.value = ''
  uploading.value = true
  try {
    const photo_urls = formPhotos.value.length > 0
      ? await Promise.all(formPhotos.value.map(f => uploadFile(f)))
      : []
    await store.createMaintenance({
      equipment_id: formEquipment.value,
      title:        formTitle.value.trim(),
      description:  formDesc.value.trim() || undefined,
      photo_urls,
    })
    showModal.value = false
  } catch (e: any) {
    formError.value = e.message ?? 'เกิดข้อผิดพลาด'
  } finally {
    uploading.value = false
  }
}

// ── Resolve Modal ────────────────────────────────────────────
const resolveTarget     = ref<string | null>(null)
const resolveText       = ref('')
const resolveError      = ref('')

function openResolve(id: string) {
  resolveTarget.value = id
  resolveText.value   = ''
  resolveError.value  = ''
}

async function submitResolve() {
  if (!resolveText.value.trim()) { resolveError.value = 'กรุณาระบุวิธีแก้ไข'; return }
  await store.resolveMaintenance(resolveTarget.value!, resolveText.value.trim())
  resolveTarget.value = null
}

// ── Display helpers ──────────────────────────────────────────
const statusLabel: Record<MaintenanceStatus, string> = {
  pending:     'รอดำเนินการ',
  in_progress: 'กำลังซ่อม',
  resolved:    'ซ่อมเสร็จ',
}
const statusClass: Record<MaintenanceStatus, string> = {
  pending:     'badge-error',
  in_progress: 'badge-warning',
  resolved:    'badge-success',
}

function fmtDate(s: string) {
  return new Date(s).toLocaleDateString('th-TH', { year: 'numeric', month: 'short', day: 'numeric' })
}
</script>

<template>
  <div class="p-6 space-y-5 max-w-5xl mx-auto">

    <!-- Header -->
    <div class="flex flex-wrap items-center justify-between gap-4">
      <div>
        <h1 class="text-2xl font-bold">แจ้งซ่อมบำรุง</h1>
        <p class="text-base-content/50 text-sm mt-0.5">Equipment Maintenance</p>
      </div>
      <button class="btn btn-error btn-sm gap-2" @click="openModal">
        <svg xmlns="http://www.w3.org/2000/svg" class="h-4 w-4" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2">
          <path stroke-linecap="round" stroke-linejoin="round" d="M12 9v2m0 4h.01m-6.938 4h13.856c1.54 0 2.502-1.667 1.732-3L13.732 4c-.77-1.333-2.694-1.333-3.464 0L3.34 16c-.77 1.333.192 3 1.732 3z"/>
        </svg>
        แจ้งซ่อม
      </button>
    </div>

    <!-- Filters -->
    <div class="flex gap-2 flex-wrap">
      <button
        v-for="(label, val) in { '': 'ทั้งหมด', pending: 'รอดำเนินการ', in_progress: 'กำลังซ่อม', resolved: 'ซ่อมเสร็จ' }"
        :key="val"
        class="btn btn-sm"
        :class="filterStatus === val ? 'btn-primary' : 'btn-ghost'"
        @click="filterStatus = val as any"
      >{{ label }}</button>
    </div>

    <!-- Loading -->
    <div v-if="store.loading" class="flex justify-center py-12">
      <span class="loading loading-spinner loading-lg text-primary"></span>
    </div>

    <!-- Empty -->
    <div v-else-if="filtered.length === 0" class="text-center py-16 text-base-content/40">
      ไม่พบรายการ
    </div>

    <!-- List -->
    <div v-else class="space-y-3">
      <div
        v-for="m in filtered"
        :key="m.id"
        class="card bg-base-100 border border-base-200"
      >
        <div class="card-body p-4">
          <div class="flex items-start gap-3">
            <div class="flex-1 min-w-0">
              <!-- Equipment + status -->
              <div class="flex flex-wrap items-center gap-2">
                <span class="font-semibold text-sm">{{ m.equipment_name }}</span>
                <span class="badge badge-sm" :class="statusClass[m.status]">
                  {{ statusLabel[m.status] }}
                </span>
              </div>
              <!-- Title -->
              <div class="font-medium mt-1">{{ m.title }}</div>
              <!-- Desc -->
              <p v-if="m.description" class="text-sm text-base-content/60 mt-0.5">{{ m.description }}</p>
              <!-- Meta -->
              <div class="text-xs text-base-content/40 mt-1 space-x-2">
                <span>แจ้งโดย {{ m.reporter_name }}</span>
                <span>·</span>
                <span>{{ fmtDate(m.created_at) }}</span>
              </div>
              <!-- Photos -->
              <div v-if="m.photo_urls.length > 0" class="flex gap-2 mt-2 flex-wrap">
                <a v-for="(url, i) in m.photo_urls" :key="i" :href="url" target="_blank">
                  <img :src="url" alt="maintenance photo" class="h-16 w-16 object-cover rounded border border-base-200" />
                </a>
              </div>
              <!-- Resolution -->
              <div v-if="m.resolution" class="mt-2 text-sm text-success bg-success/10 rounded-lg px-3 py-1.5">
                ✓ {{ m.resolution }}
                <span v-if="m.resolved_at" class="text-success/70 text-xs ml-1">({{ fmtDate(m.resolved_at) }})</span>
              </div>
            </div>

            <!-- Actions -->
            <div class="shrink-0 flex flex-col gap-1">
              <button
                v-if="canManage && m.status !== 'resolved'"
                class="btn btn-success btn-xs"
                @click="openResolve(m.id)"
              >บันทึกซ่อมเสร็จ</button>
              <button
                v-if="canManage && m.status === 'pending'"
                class="btn btn-ghost btn-xs"
                @click="store.resolveMaintenance(m.id, 'อยู่ระหว่างดำเนินการ')"
              >กำลังซ่อม</button>
            </div>
          </div>
        </div>
      </div>
    </div>

    <!-- Create Modal -->
    <dialog class="modal" :class="{ 'modal-open': showModal }">
      <div class="modal-box max-w-lg">
        <h3 class="font-bold text-lg mb-4">แจ้งซ่อมบำรุง</h3>
        <div class="space-y-3">
          <label class="form-control">
            <div class="label pb-1"><span class="label-text">อุปกรณ์ <span class="text-error">*</span></span></div>
            <select v-model="formEquipment" class="select select-bordered select-sm">
              <option value="">เลือกอุปกรณ์...</option>
              <option v-for="eq in store.equipments" :key="eq.id" :value="eq.id">
                {{ eq.name_th }} {{ eq.sku ? `(${eq.sku})` : '' }}
              </option>
            </select>
          </label>
          <label class="form-control">
            <div class="label pb-1"><span class="label-text">หัวข้อปัญหา <span class="text-error">*</span></span></div>
            <input v-model="formTitle" type="text" class="input input-bordered input-sm" placeholder="สรุปปัญหาสั้นๆ..." />
          </label>
          <label class="form-control">
            <div class="label pb-1"><span class="label-text">รายละเอียด</span></div>
            <textarea v-model="formDesc" class="textarea textarea-bordered textarea-sm" rows="3" placeholder="อธิบายรายละเอียดปัญหา..."></textarea>
          </label>
          <label class="form-control">
            <div class="label pb-1"><span class="label-text">รูปถ่าย (ถ้ามี)</span></div>
            <input type="file" accept="image/*" multiple class="file-input file-input-bordered file-input-sm w-full" @change="onPhotos" />
            <div v-if="formPhotos.length" class="label">
              <span class="label-text-alt text-base-content/60">{{ formPhotos.length }} ไฟล์เลือกแล้ว</span>
            </div>
          </label>
          <div v-if="formError" class="alert alert-error py-2 text-sm">{{ formError }}</div>
        </div>
        <div class="modal-action">
          <button class="btn btn-ghost" @click="showModal = false">ยกเลิก</button>
          <button class="btn btn-error" :disabled="store.saving || uploading" @click="submitMaintenance">
            <span v-if="store.saving || uploading" class="loading loading-spinner loading-xs"></span>
            ส่งแจ้งซ่อม
          </button>
        </div>
      </div>
      <div class="modal-backdrop" @click="showModal = false"></div>
    </dialog>

    <!-- Resolve Modal -->
    <dialog class="modal" :class="{ 'modal-open': resolveTarget !== null }">
      <div class="modal-box">
        <h3 class="font-bold text-lg mb-4">บันทึกการซ่อมเสร็จ</h3>
        <label class="form-control">
          <div class="label pb-1"><span class="label-text">วิธีแก้ไข / ผลลัพธ์ <span class="text-error">*</span></span></div>
          <textarea
            v-model="resolveText"
            class="textarea textarea-bordered"
            :class="{ 'textarea-error': resolveError }"
            rows="3"
            placeholder="อธิบายสิ่งที่ทำไป..."
          ></textarea>
          <div v-if="resolveError" class="label"><span class="label-text-alt text-error">{{ resolveError }}</span></div>
        </label>
        <div class="modal-action">
          <button class="btn btn-ghost" @click="resolveTarget = null">ยกเลิก</button>
          <button class="btn btn-success" :disabled="store.saving" @click="submitResolve">
            <span v-if="store.saving" class="loading loading-spinner loading-xs"></span>
            บันทึก
          </button>
        </div>
      </div>
      <div class="modal-backdrop" @click="resolveTarget = null"></div>
    </dialog>

  </div>
</template>
