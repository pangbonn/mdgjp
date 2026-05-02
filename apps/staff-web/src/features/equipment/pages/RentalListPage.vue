<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { useEquipmentStore, type ReturnCondition } from '@/stores/equipmentStore'
import { useAuthStore } from '@/stores/authStore'
import { useCloudinaryUpload } from '@/composables/useCloudinaryUpload'

const store  = useEquipmentStore()
const auth   = useAuthStore()
const { uploadFile } = useCloudinaryUpload()

const canHandover = computed(() => auth.permissions.includes('equipment.handover'))
const canInspect  = computed(() => auth.permissions.includes('equipment.inspect'))

// ── Tabs ─────────────────────────────────────────────────────
type Tab = 'pending' | 'handed_over' | 'done'
const activeTab = ref<Tab>('pending')

const tabRentals = computed(() => {
  if (activeTab.value === 'pending')     return store.rentals.filter(r => r.status === 'pending')
  if (activeTab.value === 'handed_over') return store.rentals.filter(r => r.status === 'handed_over')
  return store.rentals.filter(r => ['returned','damaged','lost'].includes(r.status))
})

// ── Search ────────────────────────────────────────────────────
const search = ref('')
const filtered = computed(() => {
  if (!search.value.trim()) return tabRentals.value
  const q = search.value.toLowerCase()
  return tabRentals.value.filter(r =>
    r.booking_code.toLowerCase().includes(q) ||
    r.equipment_name.toLowerCase().includes(q) ||
    r.customer_name.toLowerCase().includes(q)
  )
})

onMounted(() => store.fetchRentals())

// ── Handover Modal ────────────────────────────────────────────
const handoverTarget   = ref<string | null>(null)
const handoverPhotos   = ref<File[]>([])
const handoverNotes    = ref('')
const handoverError    = ref('')
const handoverUploading = ref(false)

function openHandover(id: string) {
  handoverTarget.value = id
  handoverPhotos.value = []
  handoverNotes.value  = ''
  handoverError.value  = ''
}

function onHandoverPhotos(e: Event) {
  const files = (e.target as HTMLInputElement).files
  if (files) handoverPhotos.value = [...handoverPhotos.value, ...Array.from(files)]
}

async function submitHandover() {
  if (handoverPhotos.value.length === 0) {
    handoverError.value = 'กรุณาถ่ายรูปอุปกรณ์ที่ส่งมอบ'
    return
  }
  handoverError.value  = ''
  handoverUploading.value = true
  try {
    const urls = await Promise.all(handoverPhotos.value.map(f => uploadFile(f)))
    await store.handoverRental(handoverTarget.value!, urls, handoverNotes.value || undefined)
    handoverTarget.value = null
  } catch (e: any) {
    handoverError.value = e.message ?? 'เกิดข้อผิดพลาด'
  } finally {
    handoverUploading.value = false
  }
}

// ── Return Modal ──────────────────────────────────────────────
const returnTarget    = ref<string | null>(null)
const returnCondition = ref<ReturnCondition>('good')
const returnPhotos    = ref<File[]>([])
const returnNotes     = ref('')
const returnDeduct    = ref(0)
const returnError     = ref('')
const returnUploading = ref(false)

function openReturn(id: string) {
  const rental = store.rentals.find(r => r.id === id)
  returnTarget.value    = id
  returnCondition.value = 'good'
  returnPhotos.value    = []
  returnNotes.value     = ''
  returnDeduct.value    = 0
  returnError.value     = ''
  // auto-fill deduct = full deposit if lost
  void rental
}

function onReturnPhotos(e: Event) {
  const files = (e.target as HTMLInputElement).files
  if (files) returnPhotos.value = [...returnPhotos.value, ...Array.from(files)]
}

async function submitReturn() {
  if (returnPhotos.value.length === 0) {
    returnError.value = 'กรุณาถ่ายรูปอุปกรณ์ที่รับคืน'
    return
  }
  returnError.value  = ''
  returnUploading.value = true
  try {
    const urls = await Promise.all(returnPhotos.value.map(f => uploadFile(f)))
    await store.returnRental(
      returnTarget.value!,
      returnCondition.value,
      urls,
      { notes: returnNotes.value || undefined, deductAmount: returnDeduct.value },
    )
    returnTarget.value = null
  } catch (e: any) {
    returnError.value = e.message ?? 'เกิดข้อผิดพลาด'
  } finally {
    returnUploading.value = false
  }
}

// ── Display helpers ──────────────────────────────────────────
const statusLabel: Record<string, string> = {
  pending:     'รอส่งมอบ',
  handed_over: 'รอรับคืน',
  returned:    'คืนแล้ว (ดี)',
  damaged:     'คืนแล้ว (เสียหาย)',
  lost:        'สูญหาย',
}
const statusClass: Record<string, string> = {
  pending:     'badge-warning',
  handed_over: 'badge-info',
  returned:    'badge-success',
  damaged:     'badge-error',
  lost:        'badge-error',
}
const conditionLabel: Record<ReturnCondition, string> = {
  good:    'สภาพดี',
  damaged: 'เสียหาย',
  lost:    'สูญหาย',
}

function fmt(n: number) { return n.toLocaleString('th-TH', { minimumFractionDigits: 2 }) }
function fmtDate(s: string) {
  return new Date(s).toLocaleString('th-TH', { year: 'numeric', month: 'short', day: 'numeric', hour: '2-digit', minute: '2-digit' })
}
</script>

<template>
  <div class="p-6 space-y-5 max-w-6xl mx-auto">

    <!-- Header -->
    <div>
      <h1 class="text-2xl font-bold">ส่งมอบ / รับคืนอุปกรณ์</h1>
      <p class="text-base-content/50 text-sm mt-0.5">Equipment Handover & Return</p>
    </div>

    <!-- Tabs + Search -->
    <div class="flex flex-wrap gap-3 items-center">
      <div class="tabs tabs-boxed bg-base-200">
        <button class="tab" :class="{ 'tab-active': activeTab === 'pending' }" @click="activeTab = 'pending'">
          รอส่งมอบ
          <span v-if="store.pendingRentals.length" class="ml-1 badge badge-xs badge-warning">{{ store.pendingRentals.length }}</span>
        </button>
        <button class="tab" :class="{ 'tab-active': activeTab === 'handed_over' }" @click="activeTab = 'handed_over'">
          รอรับคืน
          <span v-if="store.handedOverRentals.length" class="ml-1 badge badge-xs badge-info">{{ store.handedOverRentals.length }}</span>
        </button>
        <button class="tab" :class="{ 'tab-active': activeTab === 'done' }" @click="activeTab = 'done'">เสร็จสิ้น</button>
      </div>
      <input v-model="search" type="text" class="input input-bordered input-sm w-56" placeholder="ค้นหาจอง/อุปกรณ์..." />
    </div>

    <!-- Loading -->
    <div v-if="store.loading" class="flex justify-center py-12">
      <span class="loading loading-spinner loading-lg text-primary"></span>
    </div>

    <!-- Empty -->
    <div v-else-if="filtered.length === 0" class="text-center py-16 text-base-content/40">
      ไม่พบรายการ
    </div>

    <!-- Table -->
    <div v-else class="card bg-base-100 border border-base-200 overflow-x-auto">
      <table class="table table-sm">
        <thead>
          <tr class="text-base-content/60">
            <th>รหัสจอง</th>
            <th>ลูกค้า</th>
            <th>อุปกรณ์</th>
            <th>จำนวน</th>
            <th>มัดจำ</th>
            <th>สถานะ</th>
            <th>เวลา</th>
            <th>ดำเนินการ</th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="r in filtered" :key="r.id" class="hover">
            <td class="font-mono text-xs">{{ r.booking_code }}</td>
            <td class="text-sm">{{ r.customer_name }}</td>
            <td class="text-sm font-medium">{{ r.equipment_name }}</td>
            <td class="text-center">{{ r.quantity }}</td>
            <td class="whitespace-nowrap text-sm">฿{{ fmt(r.deposit_amount) }}</td>
            <td>
              <span class="badge badge-sm" :class="statusClass[r.status]">
                {{ statusLabel[r.status] ?? r.status }}
              </span>
              <div v-if="r.deduct_amount > 0" class="text-xs text-error mt-0.5">
                หัก ฿{{ fmt(r.deduct_amount) }}
              </div>
            </td>
            <td class="text-xs text-base-content/50 whitespace-nowrap">
              <div v-if="r.handed_over_at">ส่ง: {{ fmtDate(r.handed_over_at) }}</div>
              <div v-if="r.returned_at">รับ: {{ fmtDate(r.returned_at) }}</div>
            </td>
            <td>
              <!-- Handover -->
              <button
                v-if="r.status === 'pending' && canHandover"
                class="btn btn-warning btn-xs gap-1"
                :disabled="store.saving"
                @click="openHandover(r.id)"
              >ส่งมอบ</button>

              <!-- Photos preview for handed_over -->
              <div v-else-if="r.status === 'handed_over'" class="flex flex-col gap-1">
                <button
                  v-if="canInspect"
                  class="btn btn-info btn-xs gap-1"
                  :disabled="store.saving"
                  @click="openReturn(r.id)"
                >รับคืน</button>
                <div v-if="r.handover_photos.length" class="flex gap-1">
                  <a v-for="(url, i) in r.handover_photos.slice(0,2)" :key="i" :href="url" target="_blank">
                    <img :src="url" alt="handover" class="h-8 w-8 object-cover rounded border border-base-200" />
                  </a>
                </div>
              </div>

              <!-- Done: show return photos -->
              <div v-else-if="r.return_photos?.length" class="flex gap-1">
                <a v-for="(url, i) in r.return_photos.slice(0,2)" :key="i" :href="url" target="_blank">
                  <img :src="url" alt="return" class="h-8 w-8 object-cover rounded border border-base-200" />
                </a>
              </div>
              <span v-else class="text-base-content/30 text-xs">—</span>
            </td>
          </tr>
        </tbody>
      </table>
    </div>

    <!-- Handover Modal -->
    <dialog class="modal" :class="{ 'modal-open': handoverTarget !== null }">
      <div class="modal-box max-w-md">
        <h3 class="font-bold text-lg mb-4">ส่งมอบอุปกรณ์</h3>
        <div class="space-y-3">
          <label class="form-control">
            <div class="label pb-1">
              <span class="label-text">รูปถ่ายอุปกรณ์ <span class="text-error">*</span></span>
            </div>
            <input type="file" accept="image/*" multiple class="file-input file-input-bordered file-input-sm w-full" @change="onHandoverPhotos" />
            <div v-if="handoverPhotos.length" class="label">
              <span class="label-text-alt text-base-content/60">{{ handoverPhotos.length }} ไฟล์เลือกแล้ว</span>
            </div>
          </label>
          <label class="form-control">
            <div class="label pb-1"><span class="label-text">หมายเหตุ</span></div>
            <textarea v-model="handoverNotes" class="textarea textarea-bordered textarea-sm" rows="2" placeholder="บันทึกเพิ่มเติม..."></textarea>
          </label>
          <div v-if="handoverError" class="alert alert-error py-2 text-sm">{{ handoverError }}</div>
        </div>
        <div class="modal-action">
          <button class="btn btn-ghost" @click="handoverTarget = null">ยกเลิก</button>
          <button class="btn btn-warning" :disabled="store.saving || handoverUploading" @click="submitHandover">
            <span v-if="store.saving || handoverUploading" class="loading loading-spinner loading-xs"></span>
            ยืนยันส่งมอบ
          </button>
        </div>
      </div>
      <div class="modal-backdrop" @click="handoverTarget = null"></div>
    </dialog>

    <!-- Return Modal -->
    <dialog class="modal" :class="{ 'modal-open': returnTarget !== null }">
      <div class="modal-box max-w-md">
        <h3 class="font-bold text-lg mb-4">รับคืนอุปกรณ์ + ตรวจสภาพ</h3>
        <div class="space-y-3">
          <!-- Condition -->
          <div class="form-control">
            <div class="label pb-1"><span class="label-text">สภาพอุปกรณ์ <span class="text-error">*</span></span></div>
            <div class="flex gap-2">
              <button
                v-for="(label, val) in conditionLabel"
                :key="val"
                class="btn btn-sm flex-1"
                :class="{
                  'btn-success': val === 'good' && returnCondition === val,
                  'btn-error':   (val === 'damaged' || val === 'lost') && returnCondition === val,
                  'btn-ghost':   returnCondition !== val,
                }"
                @click="returnCondition = val as ReturnCondition"
              >{{ label }}</button>
            </div>
          </div>

          <!-- Deduct (if damaged/lost) -->
          <label v-if="returnCondition !== 'good'" class="form-control">
            <div class="label pb-1"><span class="label-text">หักมัดจำ (฿)</span></div>
            <input v-model.number="returnDeduct" type="number" min="0" step="0.01" class="input input-bordered input-sm" />
          </label>

          <!-- Photos -->
          <label class="form-control">
            <div class="label pb-1">
              <span class="label-text">รูปถ่าย <span class="text-error">*</span></span>
            </div>
            <input type="file" accept="image/*" multiple class="file-input file-input-bordered file-input-sm w-full" @change="onReturnPhotos" />
            <div v-if="returnPhotos.length" class="label">
              <span class="label-text-alt text-base-content/60">{{ returnPhotos.length }} ไฟล์เลือกแล้ว</span>
            </div>
          </label>

          <label class="form-control">
            <div class="label pb-1"><span class="label-text">หมายเหตุ</span></div>
            <textarea v-model="returnNotes" class="textarea textarea-bordered textarea-sm" rows="2" placeholder="รายละเอียดความเสียหาย..."></textarea>
          </label>

          <div v-if="returnError" class="alert alert-error py-2 text-sm">{{ returnError }}</div>
        </div>
        <div class="modal-action">
          <button class="btn btn-ghost" @click="returnTarget = null">ยกเลิก</button>
          <button class="btn btn-info" :disabled="store.saving || returnUploading" @click="submitReturn">
            <span v-if="store.saving || returnUploading" class="loading loading-spinner loading-xs"></span>
            บันทึกรับคืน
          </button>
        </div>
      </div>
      <div class="modal-backdrop" @click="returnTarget = null"></div>
    </dialog>

  </div>
</template>
