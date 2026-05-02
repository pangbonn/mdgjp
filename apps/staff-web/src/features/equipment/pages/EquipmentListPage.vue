<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { useEquipmentStore, type Equipment, type EquipmentCategory } from '@/stores/equipmentStore'
import { useAuthStore } from '@/stores/authStore'
import { useCloudinaryUpload } from '@/composables/useCloudinaryUpload'

const store     = useEquipmentStore()
const auth      = useAuthStore()
const { uploadFile } = useCloudinaryUpload()

const canManage = computed(() => auth.permissions.includes('equipment.manage'))

// ── Filter ──────────────────────────────────────────────────
const filterCategory = ref<EquipmentCategory | ''>('')
const filterActive   = ref<'active' | 'all'>('active')

const filtered = computed(() => store.equipments.filter(e => {
  if (filterActive.value === 'active' && !e.is_active) return false
  if (filterCategory.value && e.category !== filterCategory.value) return false
  return true
}))

onMounted(() => store.fetchEquipments())

// ── Create / Edit modal ─────────────────────────────────────
const modalMode   = ref<'create' | 'edit'>('create')
const showModal   = ref(false)
const modalError  = ref('')
const pendingImage = ref<File | null>(null)
const imagePreview = ref<string | null>(null)

const emptyForm = (): Omit<Equipment, 'id' | 'created_at' | 'updated_at'> => ({
  name_th: '', description: null, category: 'other', sku: null,
  image_url: null, stock_total: 0, stock_available: 0,
  deposit_amount: 0, daily_rate: null, is_active: true,
})

const form = ref(emptyForm())
const editingId = ref<string | null>(null)

function openCreate() {
  modalMode.value  = 'create'
  form.value       = emptyForm()
  editingId.value  = null
  pendingImage.value = null
  imagePreview.value = null
  modalError.value = ''
  showModal.value  = true
}

function openEdit(eq: Equipment) {
  modalMode.value  = 'edit'
  form.value       = { ...eq }
  editingId.value  = eq.id
  pendingImage.value = null
  imagePreview.value = eq.image_url
  modalError.value = ''
  showModal.value  = true
}

function onImageSelect(e: Event) {
  const file = (e.target as HTMLInputElement).files?.[0]
  if (!file) return
  if (imagePreview.value?.startsWith('blob:')) URL.revokeObjectURL(imagePreview.value)
  pendingImage.value = file
  imagePreview.value = URL.createObjectURL(file)
}

async function submitForm() {
  if (!form.value.name_th.trim()) { modalError.value = 'กรุณาระบุชื่ออุปกรณ์'; return }
  modalError.value = ''
  try {
    if (pendingImage.value) {
      form.value.image_url = await uploadFile(pendingImage.value)
    }
    if (modalMode.value === 'create') {
      await store.createEquipment(form.value)
    } else {
      await store.updateEquipment(editingId.value!, form.value)
    }
    showModal.value = false
  } catch (e: any) {
    modalError.value = e.message ?? 'เกิดข้อผิดพลาด'
  }
}

async function toggleActive(eq: Equipment) {
  await store.updateEquipment(eq.id, { is_active: !eq.is_active })
}

// ── Display helpers ──────────────────────────────────────────
const categoryLabel: Record<string, string> = {
  snorkel: 'ดำน้ำตื้น', dive: 'ดำน้ำลึก', outdoor: 'กลางแจ้ง',
  safety: 'ความปลอดภัย', camping: 'แค้มปิ้ง', photo: 'ถ่ายภาพ',
  transport: 'ขนส่ง', other: 'อื่นๆ',
}
const categoryBadge: Record<string, string> = {
  snorkel: 'badge-info', dive: 'badge-primary', outdoor: 'badge-success',
  safety: 'badge-error', camping: 'badge-warning', photo: 'badge-accent',
  transport: 'badge-secondary', other: 'badge-ghost',
}

function fmt(n: number) { return n.toLocaleString('th-TH', { minimumFractionDigits: 2 }) }

function stockClass(eq: Equipment) {
  const pct = eq.stock_total > 0 ? eq.stock_available / eq.stock_total : 0
  if (pct === 0) return 'text-error font-semibold'
  if (pct < 0.3) return 'text-warning font-semibold'
  return 'text-success'
}
</script>

<template>
  <div class="p-6 space-y-5 max-w-6xl mx-auto">

    <!-- Header -->
    <div class="flex flex-wrap items-center justify-between gap-4">
      <div>
        <h1 class="text-2xl font-bold">อุปกรณ์</h1>
        <p class="text-base-content/50 text-sm mt-0.5">Equipment Catalog & Stock</p>
      </div>
      <button v-if="canManage" class="btn btn-primary btn-sm gap-2" @click="openCreate">
        <svg xmlns="http://www.w3.org/2000/svg" class="h-4 w-4" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2">
          <path stroke-linecap="round" stroke-linejoin="round" d="M12 4v16m8-8H4"/>
        </svg>
        เพิ่มอุปกรณ์
      </button>
    </div>

    <!-- Filters -->
    <div class="flex flex-wrap gap-3">
      <select v-model="filterCategory" class="select select-bordered select-sm">
        <option value="">ประเภท: ทั้งหมด</option>
        <option v-for="(label, val) in categoryLabel" :key="val" :value="val">{{ label }}</option>
      </select>
      <div class="flex gap-1">
        <button class="btn btn-sm" :class="filterActive === 'active' ? 'btn-primary' : 'btn-ghost'" @click="filterActive = 'active'">ใช้งานอยู่</button>
        <button class="btn btn-sm" :class="filterActive === 'all' ? 'btn-primary' : 'btn-ghost'" @click="filterActive = 'all'">ทั้งหมด</button>
      </div>
    </div>

    <!-- Loading -->
    <div v-if="store.loading" class="flex justify-center py-12">
      <span class="loading loading-spinner loading-lg text-primary"></span>
    </div>

    <!-- Empty -->
    <div v-else-if="filtered.length === 0" class="text-center py-16 text-base-content/40">
      ไม่พบอุปกรณ์
    </div>

    <!-- Grid -->
    <div v-else class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4">
      <div
        v-for="eq in filtered"
        :key="eq.id"
        class="card bg-base-100 border border-base-200"
        :class="{ 'opacity-60': !eq.is_active }"
      >
        <!-- Image -->
        <figure class="h-36 bg-base-200 overflow-hidden">
          <img v-if="eq.image_url" :src="eq.image_url" :alt="eq.name_th" class="w-full h-full object-cover" />
          <div v-else class="w-full h-full flex items-center justify-center text-4xl text-base-content/20">🎒</div>
        </figure>

        <div class="card-body p-4 gap-2">
          <div class="flex items-start justify-between gap-2">
            <div>
              <h3 class="font-semibold leading-snug">{{ eq.name_th }}</h3>
              <span class="badge badge-sm mt-0.5" :class="categoryBadge[eq.category]">
                {{ categoryLabel[eq.category] ?? eq.category }}
              </span>
            </div>
            <div v-if="!eq.is_active" class="badge badge-error badge-sm shrink-0">ปิดใช้</div>
          </div>

          <!-- Stock -->
          <div class="space-y-1">
            <div class="flex justify-between text-sm">
              <span class="text-base-content/60">สต็อกคงเหลือ</span>
              <span :class="stockClass(eq)">{{ eq.stock_available }}/{{ eq.stock_total }}</span>
            </div>
            <progress
              class="progress w-full"
              :class="eq.stock_available === 0 ? 'progress-error' : eq.stock_available / eq.stock_total < 0.3 ? 'progress-warning' : 'progress-success'"
              :value="eq.stock_available"
              :max="eq.stock_total || 1"
            ></progress>
          </div>

          <!-- Price info -->
          <div class="flex gap-4 text-sm text-base-content/60">
            <span>มัดจำ ฿{{ fmt(eq.deposit_amount) }}</span>
            <span v-if="eq.daily_rate">ค่าเช่า ฿{{ fmt(eq.daily_rate) }}/วัน</span>
          </div>

          <!-- Actions -->
          <div v-if="canManage" class="flex gap-2 mt-1">
            <button class="btn btn-ghost btn-xs flex-1" @click="openEdit(eq)">แก้ไข</button>
            <button
              class="btn btn-ghost btn-xs"
              :class="eq.is_active ? 'text-error' : 'text-success'"
              @click="toggleActive(eq)"
            >{{ eq.is_active ? 'ปิดใช้' : 'เปิดใช้' }}</button>
          </div>
        </div>
      </div>
    </div>

    <!-- Create/Edit Modal -->
    <dialog class="modal" :class="{ 'modal-open': showModal }">
      <div class="modal-box max-w-lg">
        <h3 class="font-bold text-lg mb-4">{{ modalMode === 'create' ? 'เพิ่มอุปกรณ์ใหม่' : 'แก้ไขอุปกรณ์' }}</h3>

        <div class="space-y-3">
          <div class="grid grid-cols-2 gap-3">
            <label class="form-control col-span-2">
              <div class="label pb-1"><span class="label-text">ชื่ออุปกรณ์ <span class="text-error">*</span></span></div>
              <input v-model="form.name_th" type="text" class="input input-bordered input-sm" placeholder="ชื่ออุปกรณ์..." />
            </label>
            <label class="form-control">
              <div class="label pb-1"><span class="label-text">ประเภท</span></div>
              <select v-model="form.category" class="select select-bordered select-sm">
                <option v-for="(label, val) in categoryLabel" :key="val" :value="val">{{ label }}</option>
              </select>
            </label>
            <label class="form-control">
              <div class="label pb-1"><span class="label-text">SKU / รหัส</span></div>
              <input v-model="form.sku" type="text" class="input input-bordered input-sm" placeholder="EQ-001" />
            </label>
            <label class="form-control">
              <div class="label pb-1"><span class="label-text">สต็อกทั้งหมด</span></div>
              <input v-model.number="form.stock_total" type="number" min="0" class="input input-bordered input-sm" />
            </label>
            <label class="form-control">
              <div class="label pb-1"><span class="label-text">สต็อกคงเหลือ</span></div>
              <input v-model.number="form.stock_available" type="number" min="0" class="input input-bordered input-sm" />
            </label>
            <label class="form-control">
              <div class="label pb-1"><span class="label-text">มัดจำ (฿/ชิ้น)</span></div>
              <input v-model.number="form.deposit_amount" type="number" min="0" step="0.01" class="input input-bordered input-sm" />
            </label>
            <label class="form-control">
              <div class="label pb-1"><span class="label-text">ค่าเช่า (฿/วัน)</span></div>
              <input v-model.number="form.daily_rate" type="number" min="0" step="0.01" class="input input-bordered input-sm" placeholder="0" />
            </label>
            <label class="form-control col-span-2">
              <div class="label pb-1"><span class="label-text">รายละเอียด</span></div>
              <textarea v-model="form.description" class="textarea textarea-bordered textarea-sm" rows="2" placeholder="คำอธิบายอุปกรณ์..."></textarea>
            </label>
            <label class="form-control col-span-2">
              <div class="label pb-1"><span class="label-text">รูปภาพ</span></div>
              <input type="file" accept="image/*" class="file-input file-input-bordered file-input-sm w-full" @change="onImageSelect" />
              <div v-if="imagePreview" class="mt-2">
                <img :src="imagePreview" alt="preview" class="h-24 object-contain rounded border border-base-200" />
              </div>
            </label>
          </div>

          <div class="form-control">
            <label class="label cursor-pointer justify-start gap-3">
              <input v-model="form.is_active" type="checkbox" class="checkbox checkbox-sm checkbox-primary" />
              <span class="label-text">เปิดใช้งาน</span>
            </label>
          </div>

          <div v-if="modalError" class="alert alert-error py-2 text-sm">{{ modalError }}</div>
        </div>

        <div class="modal-action">
          <button class="btn btn-ghost" @click="showModal = false">ยกเลิก</button>
          <button class="btn btn-primary" :disabled="store.saving" @click="submitForm">
            <span v-if="store.saving" class="loading loading-spinner loading-xs"></span>
            {{ modalMode === 'create' ? 'เพิ่ม' : 'บันทึก' }}
          </button>
        </div>
      </div>
      <div class="modal-backdrop" @click="showModal = false"></div>
    </dialog>

  </div>
</template>
