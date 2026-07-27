<script setup lang="ts">
import { ref, computed, onMounted, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { usePackageStore } from '@/stores/packageStore'
import type { TourPackage } from '@/stores/packageStore'
import { useTourStore } from '@/stores/tourStore'
import { useInterestStore } from '@/stores/interestStore'

const route         = useRoute()
const router        = useRouter()
const packageStore  = usePackageStore()
const tourStore     = useTourStore()
const interestStore = useInterestStore()

const filterTourId = ref<string>((route.query.tourId as string) ?? '')
const filterStatus = ref('')

onMounted(async () => {
  await Promise.all([
    packageStore.fetchPackages(filterTourId.value || undefined),
    tourStore.fetchTours(),
  ])
  const tentativeIds = packageStore.packages
    .filter(p => p.status === 'tentative')
    .map(p => p.id)
  if (tentativeIds.length > 0) {
    await interestStore.fetchCountByPackages(tentativeIds)
  }
})

watch(filterTourId, (val) => {
  packageStore.fetchPackages(val || undefined)
})

const filtered = computed(() =>
  packageStore.packages.filter(p => !filterStatus.value || p.status === filterStatus.value)
)

const statusBadge: Record<string, string> = {
  tentative: 'badge-warning',
  open:      'badge-success',
  full:      'badge-info',
  closed:    'badge-ghost',
  cancelled: 'badge-error',
}

const statusLabel: Record<string, string> = {
  tentative: 'รอเปิด',
  open:      'เปิด',
  full:      'เต็ม',
  closed:    'ปิด',
  cancelled: 'ยกเลิก',
}

function formatDate(d: string) {
  return new Date(d).toLocaleDateString('th-TH', { day: 'numeric', month: 'short', year: '2-digit' })
}

async function closePackage(id: string) {
  await packageStore.closePackage(id)
}

// ── Delete ────────────────────────────────────────────────────
const deleteTarget = ref<TourPackage | null>(null)
const deleting     = ref(false)
const deleteToast  = ref<{ type: 'success' | 'error'; message: string } | null>(null)

function openDelete(pkg: TourPackage) { deleteTarget.value = pkg }
function closeDelete() { deleteTarget.value = null }

async function confirmDelete() {
  if (!deleteTarget.value) return
  deleting.value = true
  try {
    await packageStore.deletePackage(deleteTarget.value.id)
    closeDelete()
    deleteToast.value = { type: 'success', message: 'ลบแพ็กเกจแล้ว' }
    setTimeout(() => { deleteToast.value = null }, 3000)
  } catch (e: any) {
    deleteToast.value = { type: 'error', message: e.message ?? 'ลบไม่สำเร็จ' }
    setTimeout(() => { deleteToast.value = null }, 3000)
  } finally {
    deleting.value = false
  }
}

// ── Clone ─────────────────────────────────────────────────────
const cloneTarget = ref<TourPackage | null>(null)
const cloneForm   = ref({ departure_date: '', return_date: '', status: 'tentative' as string })
const cloning     = ref(false)
const cloneError  = ref('')
const cloneToast  = ref<{ type: 'success' | 'error'; message: string } | null>(null)

function addMonths(dateStr: string, n: number): string {
  const d = new Date(dateStr)
  d.setMonth(d.getMonth() + n)
  return d.toISOString().slice(0, 10)
}

function openClone(pkg: TourPackage) {
  cloneTarget.value = pkg
  cloneForm.value = {
    departure_date: addMonths(pkg.departure_date, 1),
    return_date:    addMonths(pkg.return_date,    1),
    status:         'tentative',
  }
  cloneError.value = ''
}

function closeClone() {
  cloneTarget.value = null
  cloneError.value  = ''
}

async function confirmClone() {
  if (!cloneTarget.value) return
  if (!cloneForm.value.departure_date) { cloneError.value = 'กรุณาระบุวันเดินทาง'; return }
  if (!cloneForm.value.return_date)    { cloneError.value = 'กรุณาระบุวันกลับ';    return }
  if (cloneForm.value.return_date < cloneForm.value.departure_date) {
    cloneError.value = 'วันกลับต้องไม่ก่อนวันเดินทาง'
    return
  }

  cloning.value = true
  cloneError.value = ''
  try {
    const src = cloneTarget.value
    await packageStore.createPackage({
      tour_id:              src.tour_id,
      name:                 src.name,
      departure_date:       cloneForm.value.departure_date,
      return_date:          cloneForm.value.return_date,
      price_adult:          src.price_adult,
      price_child:          src.price_child,
      price_infant:         src.price_infant,
      total_seats:          src.total_seats,
      available_seats:      src.total_seats,
      min_participants:     src.min_participants,
      inclusions:           src.inclusions,
      exclusions:           src.exclusions,
      itinerary:            src.itinerary,
      hotel_info:           src.hotel_info,
      early_bird_discount:  src.early_bird_discount,
      early_bird_deadline:  src.early_bird_deadline,
      status:               cloneForm.value.status as any,
    })
    closeClone()
    showCloneToast('success', 'Clone แพ็กเกจสำเร็จ')
    await packageStore.fetchPackages(filterTourId.value || undefined)
  } catch (e: any) {
    cloneError.value = e.message
  } finally {
    cloning.value = false
  }
}

function showCloneToast(type: 'success' | 'error', message: string) {
  cloneToast.value = { type, message }
  setTimeout(() => { cloneToast.value = null }, 3000)
}
</script>

<template>
  <div class="p-6 max-w-6xl mx-auto space-y-6">

    <!-- Header -->
    <div class="flex items-center justify-between">
      <div>
        <h1 class="text-2xl font-bold">จัดการแพ็กเกจ</h1>
        <p class="text-sm text-base-content/50 mt-1">ทั้งหมด {{ packageStore.packages.length }} แพ็กเกจ</p>
      </div>
      <button class="btn btn-primary" @click="router.push({ name: 'cms-package-create' })">
        + เพิ่มแพ็กเกจ
      </button>
    </div>

    <!-- Filters -->
    <div class="flex flex-wrap gap-3">
      <select v-model="filterTourId" class="select select-bordered select-sm w-60">
        <option value="">ทุกทัวร์</option>
        <option v-for="t in tourStore.tours" :key="t.id" :value="t.id">{{ t.title_th }}</option>
      </select>
      <select v-model="filterStatus" class="select select-bordered select-sm">
        <option value="">ทุกสถานะ</option>
        <option value="tentative">รอเปิด</option>
        <option value="open">เปิด</option>
        <option value="full">เต็ม</option>
        <option value="closed">ปิด</option>
        <option value="cancelled">ยกเลิก</option>
      </select>
    </div>

    <!-- Loading -->
    <div v-if="packageStore.loading" class="flex justify-center py-12">
      <span class="loading loading-spinner loading-lg"></span>
    </div>

    <!-- Empty -->
    <div v-else-if="filtered.length === 0" class="text-center py-12 text-base-content/40">
      ไม่พบแพ็กเกจ
    </div>

    <!-- Table -->
    <div v-else class="overflow-x-auto rounded-xl border border-base-200">
      <table class="table table-zebra w-full">
        <thead>
          <tr>
            <th>ทัวร์ / แพ็กเกจ</th>
            <th>วันเดินทาง</th>
            <th>ราคาผู้ใหญ่</th>
            <th>ที่นั่ง</th>
            <th>สถานะ</th>
            <th class="text-right">จัดการ</th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="pkg in filtered" :key="pkg.id">
            <td>
              <div class="font-medium">{{ pkg.tour?.title_th ?? '-' }}</div>
              <div class="text-sm text-base-content/60">{{ pkg.name }}</div>
            </td>
            <td>
              <div>{{ formatDate(pkg.departure_date) }}</div>
              <div class="text-xs text-base-content/50">ถึง {{ formatDate(pkg.return_date) }}</div>
            </td>
            <td>฿{{ pkg.price_adult.toLocaleString() }}</td>
            <td>
              <div class="text-sm mb-1">{{ pkg.available_seats }} / {{ pkg.total_seats }} ที่นั่ง</div>
              <progress
                class="progress progress-primary w-20"
                :value="pkg.total_seats - pkg.available_seats"
                :max="pkg.total_seats"
              />
            </td>
            <td>
              <span :class="['badge badge-sm', statusBadge[pkg.status] ?? 'badge-ghost']">
                {{ statusLabel[pkg.status] ?? pkg.status }}
              </span>
            </td>
            <td class="text-right">
              <div class="flex gap-1 justify-end">
                <!-- tentative: แสดงจำนวนคนสนใจ + ปุ่มดูรายชื่อ -->
                <template v-if="pkg.status === 'tentative'">
                  <span class="badge badge-warning badge-sm mr-1">
                    {{ interestStore.countByPackage[pkg.id] ?? 0 }}
                    <template v-if="pkg.min_participants > 0"> / {{ pkg.min_participants }}</template>
                    คน
                  </span>
                  <button
                    class="btn btn-ghost btn-xs"
                    @click="router.push({ name: 'cms-package-interests', params: { id: pkg.id } })"
                  >รายชื่อ</button>
                </template>
                <button
                  class="btn btn-ghost btn-xs"
                  @click="router.push({ name: 'cms-package-edit', params: { id: pkg.id } })"
                >แก้ไข</button>
                <button
                  class="btn btn-ghost btn-xs text-info"
                  @click="openClone(pkg)"
                >Clone</button>
                <button
                  v-if="pkg.status === 'open' || pkg.status === 'full'"
                  class="btn btn-ghost btn-xs text-error"
                  @click="closePackage(pkg.id)"
                >ปิด</button>
                <button
                  class="btn btn-ghost btn-xs text-error"
                  @click="openDelete(pkg)"
                >ลบ</button>
              </div>
            </td>
          </tr>
        </tbody>
      </table>
    </div>

  </div>

  <!-- ── Clone Modal ───────────────────────────────────────── -->
  <dialog class="modal" :class="{ 'modal-open': !!cloneTarget }">
    <div class="modal-box space-y-4 max-w-md">
      <h3 class="font-bold text-base">Clone แพ็กเกจ</h3>

      <div v-if="cloneTarget" class="bg-base-200 rounded-lg px-4 py-3 text-sm space-y-0.5">
        <div class="font-semibold">{{ cloneTarget.tour?.title_th ?? '-' }}</div>
        <div class="text-base-content/60">{{ cloneTarget.name }}</div>
        <div class="text-xs text-base-content/40 mt-1">
          วันเดิม: {{ formatDate(cloneTarget.departure_date) }} – {{ formatDate(cloneTarget.return_date) }}
        </div>
      </div>

      <p class="text-xs text-base-content/50">
        ระบบจะคัดลอกราคา ที่นั่ง เส้นทาง และรายละเอียดทั้งหมด — เปลี่ยนเฉพาะวันเดินทาง
      </p>

      <!-- Departure date -->
      <div class="form-control">
        <label class="label py-0">
          <span class="label-text text-xs">วันเดินทาง <span class="text-error">*</span></span>
        </label>
        <input
          v-model="cloneForm.departure_date"
          type="date"
          class="input input-bordered input-sm"
        />
      </div>

      <!-- Return date -->
      <div class="form-control">
        <label class="label py-0">
          <span class="label-text text-xs">วันกลับ <span class="text-error">*</span></span>
        </label>
        <input
          v-model="cloneForm.return_date"
          type="date"
          class="input input-bordered input-sm"
        />
      </div>

      <!-- Status -->
      <div class="form-control">
        <label class="label py-0">
          <span class="label-text text-xs">สถานะเริ่มต้น</span>
        </label>
        <select v-model="cloneForm.status" class="select select-bordered select-sm">
          <option value="tentative">รอเปิด (tentative)</option>
          <option value="open">เปิดจอง (open)</option>
        </select>
      </div>

      <p v-if="cloneError" class="text-error text-sm">{{ cloneError }}</p>

      <div class="modal-action mt-2">
        <button class="btn btn-ghost btn-sm" :disabled="cloning" @click="closeClone">ยกเลิก</button>
        <button class="btn btn-primary btn-sm" :disabled="cloning" @click="confirmClone">
          <span v-if="cloning" class="loading loading-spinner loading-xs"></span>
          Clone
        </button>
      </div>
    </div>
    <div class="modal-backdrop" @click="closeClone" />
  </dialog>

  <!-- Toast (clone) -->
  <div v-if="cloneToast" class="toast toast-top toast-end z-50">
    <div
      class="alert shadow-lg"
      :class="cloneToast.type === 'success' ? 'alert-success' : 'alert-error'"
    >
      <span>{{ cloneToast.message }}</span>
    </div>
  </div>

  <!-- ── Delete Confirm Modal ──────────────────────────────── -->
  <dialog class="modal" :class="{ 'modal-open': !!deleteTarget }">
    <div class="modal-box max-w-sm space-y-3">
      <h3 class="font-bold text-base">ยืนยันการลบแพ็กเกจ</h3>
      <div v-if="deleteTarget" class="bg-base-200 rounded-lg px-4 py-3 text-sm space-y-0.5">
        <div class="font-semibold">{{ deleteTarget.tour?.title_th ?? '-' }}</div>
        <div class="text-base-content/60">{{ deleteTarget.name }}</div>
        <div class="text-xs text-base-content/40 mt-1">
          {{ formatDate(deleteTarget.departure_date) }} – {{ formatDate(deleteTarget.return_date) }}
        </div>
      </div>
      <p class="text-sm text-base-content/60">แพ็กเกจจะถูกซ่อนจากระบบ (สามารถกู้คืนได้จาก DB)</p>
      <div class="modal-action mt-2">
        <button class="btn btn-ghost btn-sm" :disabled="deleting" @click="closeDelete">ยกเลิก</button>
        <button class="btn btn-error btn-sm" :disabled="deleting" @click="confirmDelete">
          <span v-if="deleting" class="loading loading-spinner loading-xs"></span>
          ลบ
        </button>
      </div>
    </div>
    <div class="modal-backdrop" @click="closeDelete" />
  </dialog>

  <!-- Toast (delete) -->
  <div v-if="deleteToast" class="toast toast-top toast-end z-50">
    <div
      class="alert shadow-lg"
      :class="deleteToast.type === 'success' ? 'alert-success' : 'alert-error'"
    >
      <span>{{ deleteToast.message }}</span>
    </div>
  </div>
</template>
