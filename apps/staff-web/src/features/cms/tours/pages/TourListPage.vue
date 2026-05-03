<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { useTourStore } from '@/stores/tourStore'
import type { TourCategory, Tour } from '@/stores/tourStore'

const router    = useRouter()
const tourStore = useTourStore()

const search         = ref('')
const filterCategory = ref<TourCategory | ''>('')
const filterStatus   = ref<'' | 'active' | 'inactive'>('')

const tourToDelete  = ref<Tour | null>(null)
const deleting      = ref(false)

onMounted(() => tourStore.fetchTours())

const categoryLabels: Record<string, string> = {
  nature:    'ธรรมชาติ',
  culture:   'วัฒนธรรม',
  adventure: 'ผจญภัย',
  family:    'ครอบครัว',
  luxury:    'ลักซ์ชูรี่',
  cruise:    'ล่องเรือ',
  other:     'อื่น ๆ',
}

const categoryColors: Record<string, string> = {
  nature:    'badge-success',
  culture:   'badge-warning',
  adventure: 'badge-error',
  family:    'badge-info',
  luxury:    'badge-secondary',
  cruise:    'badge-primary',
  other:     'badge-ghost',
}

const filtered = computed(() =>
  tourStore.tours.filter(t => {
    const q = search.value.toLowerCase()
    const matchSearch = !q ||
      t.title_th.toLowerCase().includes(q) ||
      (t.title_en ?? '').toLowerCase().includes(q) ||
      t.location.toLowerCase().includes(q)
    const matchCat    = !filterCategory.value || t.category === filterCategory.value
    const matchStatus = !filterStatus.value ||
      (filterStatus.value === 'active' ? t.is_active : !t.is_active)
    return matchSearch && matchCat && matchStatus
  })
)

async function toggleActive(id: string) {
  await tourStore.toggleActive(id)
}

function confirmDelete(tour: Tour) {
  tourToDelete.value = tour
}

async function doDelete() {
  if (!tourToDelete.value) return
  deleting.value = true
  try {
    await tourStore.deleteTour(tourToDelete.value.id)
    tourToDelete.value = null
  } finally {
    deleting.value = false
  }
}
</script>

<template>
  <div class="p-4 md:p-6 max-w-6xl mx-auto space-y-5">

    <!-- Header -->
    <div class="flex items-center justify-between">
      <div>
        <h1 class="text-2xl font-bold">จัดการทัวร์</h1>
        <p class="text-sm text-base-content/50 mt-0.5">ทั้งหมด {{ tourStore.totalTours }} ทัวร์</p>
      </div>
      <button class="btn btn-primary gap-2" @click="router.push({ name: 'cms-tour-create' })">
        <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 4v16m8-8H4"/>
        </svg>
        เพิ่มทัวร์
      </button>
    </div>

    <!-- Filters -->
    <div class="flex flex-wrap gap-2">
      <label class="input input-bordered input-sm flex items-center gap-2 w-60">
        <svg class="w-4 h-4 text-base-content/40 shrink-0" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
            d="M21 21l-4.35-4.35M17 11A6 6 0 115 11a6 6 0 0112 0z"/>
        </svg>
        <input v-model="search" type="text" placeholder="ค้นหาชื่อ, สถานที่..." class="grow" />
      </label>
      <select v-model="filterCategory" class="select select-bordered select-sm">
        <option value="">ทุกประเภท</option>
        <option v-for="(label, val) in categoryLabels" :key="val" :value="val">{{ label }}</option>
      </select>
      <select v-model="filterStatus" class="select select-bordered select-sm">
        <option value="">ทุกสถานะ</option>
        <option value="active">เปิดใช้งาน</option>
        <option value="inactive">ปิดใช้งาน</option>
      </select>
      <span class="ml-auto self-center text-sm text-base-content/40">
        {{ filtered.length }} รายการ
      </span>
    </div>

    <!-- Loading -->
    <div v-if="tourStore.loading" class="flex justify-center py-16">
      <span class="loading loading-spinner loading-lg text-primary"></span>
    </div>

    <!-- Empty -->
    <div v-else-if="filtered.length === 0"
      class="rounded-2xl border border-base-200 bg-base-100 py-16 text-center text-base-content/40">
      <div class="text-4xl mb-3">🏝</div>
      <p>ไม่พบทัวร์</p>
    </div>

    <!-- Table -->
    <div v-else class="rounded-2xl border border-base-200 overflow-hidden shadow-sm">
      <table class="w-full text-sm">

        <!-- Head -->
        <thead>
          <tr class="bg-base-300 text-base-content/80 text-xs uppercase tracking-wide">
            <th class="px-4 py-3 text-left font-semibold w-[40%]">ชื่อทัวร์</th>
            <th class="px-4 py-3 text-left font-semibold">สถานที่</th>
            <th class="px-4 py-3 text-left font-semibold">ระยะเวลา</th>
            <th class="px-4 py-3 text-left font-semibold">ประเภท</th>
            <th class="px-4 py-3 text-left font-semibold">สถานะ</th>
            <th class="px-4 py-3 text-right font-semibold">จัดการ</th>
          </tr>
        </thead>

        <!-- Body -->
        <tbody class="divide-y divide-base-200 bg-base-100">
          <tr
            v-for="tour in filtered"
            :key="tour.id"
            class="hover:bg-base-50 transition-colors"
            :class="{ 'opacity-50': !tour.is_active }"
          >
            <!-- ชื่อ -->
            <td class="px-4 py-3">
              <div class="flex items-center gap-3">
                <img
                  v-if="tour.cover_image_url"
                  :src="tour.cover_image_url"
                  class="w-11 h-11 rounded-xl object-cover shrink-0 border border-base-200"
                />
                <div v-else
                  class="w-11 h-11 rounded-xl bg-base-200 flex items-center justify-center text-xl shrink-0">
                  🏝
                </div>
                <div class="min-w-0">
                  <p class="font-medium text-base-content truncate">{{ tour.title_th }}</p>
                  <p v-if="tour.title_en" class="text-xs text-base-content/40 truncate">{{ tour.title_en }}</p>
                </div>
              </div>
            </td>

            <!-- สถานที่ -->
            <td class="px-4 py-3 text-base-content/70">
              <span class="flex items-center gap-1">
                <svg class="w-3.5 h-3.5 shrink-0 text-base-content/40" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                  <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
                    d="M17.657 16.657L13.414 20.9a1.998 1.998 0 01-2.827 0l-4.244-4.243a8 8 0 1111.314 0z"/>
                </svg>
                {{ tour.location }}
              </span>
            </td>

            <!-- ระยะเวลา -->
            <td class="px-4 py-3 text-base-content/70 whitespace-nowrap">
              {{ tour.duration_days }}วัน {{ tour.duration_nights }}คืน
            </td>

            <!-- ประเภท -->
            <td class="px-4 py-3">
              <span class="badge badge-sm" :class="categoryColors[tour.category] ?? 'badge-ghost'">
                {{ categoryLabels[tour.category] ?? tour.category }}
              </span>
            </td>

            <!-- สถานะ -->
            <td class="px-4 py-3">
              <span
                class="inline-flex items-center gap-1.5 text-xs font-medium px-2.5 py-1 rounded-full"
                :class="tour.is_active
                  ? 'bg-success/10 text-success'
                  : 'bg-base-200 text-base-content/50'"
              >
                <span class="w-1.5 h-1.5 rounded-full"
                  :class="tour.is_active ? 'bg-success' : 'bg-base-content/30'">
                </span>
                {{ tour.is_active ? 'เปิดใช้งาน' : 'ปิดใช้งาน' }}
              </span>
            </td>

            <!-- จัดการ -->
            <td class="px-4 py-3">
              <div class="flex gap-1 justify-end">
                <button
                  class="btn btn-ghost btn-xs"
                  @click="router.push({ name: 'cms-tour-edit', params: { id: tour.id } })"
                >แก้ไข</button>
                <button
                  class="btn btn-ghost btn-xs"
                  @click="router.push({ name: 'cms-package-list', query: { tourId: tour.id } })"
                >แพ็กเกจ</button>
                <button
                  class="btn btn-ghost btn-xs"
                  :class="tour.is_active ? 'text-error' : 'text-success'"
                  @click="toggleActive(tour.id)"
                >{{ tour.is_active ? 'ปิด' : 'เปิด' }}</button>
                <button
                  class="btn btn-ghost btn-xs text-error"
                  @click="confirmDelete(tour)"
                >ลบ</button>
              </div>
            </td>
          </tr>
        </tbody>

      </table>
    </div>

  </div>

  <!-- Confirm Delete Modal -->
  <dialog class="modal" :class="{ 'modal-open': tourToDelete }">
    <div class="modal-box max-w-sm">
      <h3 class="font-bold text-lg text-error">ยืนยันการลบทัวร์</h3>
      <p class="py-4 text-base-content/70">
        คุณต้องการลบทัวร์
        <span class="font-semibold text-base-content">{{ tourToDelete?.title_th }}</span>
        ออกจากระบบ? การกระทำนี้ไม่สามารถยกเลิกได้
      </p>
      <div class="modal-action">
        <button class="btn btn-ghost" :disabled="deleting" @click="tourToDelete = null">ยกเลิก</button>
        <button class="btn btn-error" :class="{ loading: deleting }" :disabled="deleting" @click="doDelete">
          ลบทัวร์
        </button>
      </div>
    </div>
    <div class="modal-backdrop" @click="tourToDelete = null"></div>
  </dialog>

</template>
