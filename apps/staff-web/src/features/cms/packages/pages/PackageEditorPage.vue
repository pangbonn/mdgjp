<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { usePackageStore } from '@/stores/packageStore'
import { useTourStore } from '@/stores/tourStore'
import type { PackageInsert } from '@/stores/packageStore'

const route        = useRoute()
const router       = useRouter()
const packageStore = usePackageStore()
const tourStore    = useTourStore()

const isEdit = computed(() => !!route.params.id)
const saving = ref(false)
const error  = ref<string | null>(null)

const form = ref<PackageInsert>({
  tour_id:              (route.query.tourId as string) ?? '',
  name:                 '',
  departure_date:       '',
  return_date:          '',
  price_adult:          0,
  price_child:          0,
  price_infant:         0,
  total_seats:          20,
  available_seats:      20,
  min_participants:     0,
  inclusions:           [],
  exclusions:           [],
  itinerary:            [],
  hotel_info:           null,
  early_bird_discount:  null,
  early_bird_deadline:  null,
  status:               'open',
})

const newInclusion = ref('')
const newExclusion = ref('')

onMounted(async () => {
  await tourStore.fetchTours(false) // active only
  if (isEdit.value) {
    await packageStore.fetchPackage(route.params.id as string)
    if (packageStore.currentPackage) {
      const p = packageStore.currentPackage
      form.value = {
        tour_id:             p.tour_id,
        name:                p.name,
        departure_date:      p.departure_date,
        return_date:         p.return_date,
        price_adult:         p.price_adult,
        price_child:         p.price_child,
        price_infant:        p.price_infant,
        total_seats:         p.total_seats,
        available_seats:     p.available_seats,
        min_participants:    p.min_participants ?? 0,
        inclusions:          [...p.inclusions],
        exclusions:          [...p.exclusions],
        itinerary:           [...p.itinerary],
        hotel_info:          p.hotel_info,
        early_bird_discount: p.early_bird_discount,
        early_bird_deadline: p.early_bird_deadline,
        status:              p.status,
      }
    }
  }
})

function addInclusion() {
  const v = newInclusion.value.trim()
  if (v) { form.value.inclusions.push(v); newInclusion.value = '' }
}

function removeInclusion(i: number) {
  form.value.inclusions.splice(i, 1)
}

function addExclusion() {
  const v = newExclusion.value.trim()
  if (v) { form.value.exclusions.push(v); newExclusion.value = '' }
}

function removeExclusion(i: number) {
  form.value.exclusions.splice(i, 1)
}

async function save() {
  error.value  = null
  saving.value = true
  try {
    if (isEdit.value) {
      await packageStore.updatePackage(route.params.id as string, form.value)
    } else {
      await packageStore.createPackage(form.value)
    }
    router.push({ name: 'cms-package-list' })
  } catch (e: any) {
    error.value = e.message ?? 'เกิดข้อผิดพลาด'
  } finally {
    saving.value = false
  }
}
</script>

<template>
  <div class="p-6 max-w-3xl mx-auto space-y-6">

    <!-- Header -->
    <div class="flex items-center gap-3">
      <button class="btn btn-ghost btn-sm" @click="router.back()">← กลับ</button>
      <h1 class="text-xl font-bold">{{ isEdit ? 'แก้ไขแพ็กเกจ' : 'เพิ่มแพ็กเกจใหม่' }}</h1>
    </div>

    <div v-if="error" class="alert alert-error text-sm">{{ error }}</div>

    <form class="space-y-6" @submit.prevent="save">

      <!-- Basic -->
      <div class="card bg-base-100 shadow-sm">
        <div class="card-body gap-4">
          <h2 class="card-title text-base">ข้อมูลพื้นฐาน</h2>

          <div class="form-control">
            <label class="label"><span class="label-text">ทัวร์ *</span></label>
            <select v-model="form.tour_id" class="select select-bordered" required>
              <option value="" disabled>เลือกทัวร์</option>
              <option v-for="t in tourStore.activeTours" :key="t.id" :value="t.id">
                {{ t.title_th }} — {{ t.location }}
              </option>
            </select>
          </div>

          <div class="form-control">
            <label class="label"><span class="label-text">ชื่อแพ็กเกจ *</span></label>
            <input
              v-model="form.name"
              type="text"
              class="input input-bordered"
              placeholder="เช่น Standard, Premium, VIP"
              required
            />
          </div>

          <div class="grid grid-cols-2 gap-4">
            <div class="form-control">
              <label class="label"><span class="label-text">วันเดินทาง *</span></label>
              <input v-model="form.departure_date" type="date" class="input input-bordered" required />
            </div>
            <div class="form-control">
              <label class="label"><span class="label-text">วันกลับ *</span></label>
              <input v-model="form.return_date" type="date" class="input input-bordered" required />
            </div>
          </div>
        </div>
      </div>

      <!-- Pricing -->
      <div class="card bg-base-100 shadow-sm">
        <div class="card-body gap-4">
          <h2 class="card-title text-base">ราคา (บาท)</h2>

          <div class="grid grid-cols-3 gap-4">
            <div class="form-control">
              <label class="label"><span class="label-text">ผู้ใหญ่ *</span></label>
              <input v-model.number="form.price_adult" type="number" min="0" class="input input-bordered" required />
            </div>
            <div class="form-control">
              <label class="label"><span class="label-text">เด็ก</span></label>
              <input v-model.number="form.price_child" type="number" min="0" class="input input-bordered" />
            </div>
            <div class="form-control">
              <label class="label"><span class="label-text">ทารก</span></label>
              <input v-model.number="form.price_infant" type="number" min="0" class="input input-bordered" />
            </div>
          </div>

          <div class="grid grid-cols-2 gap-4">
            <div class="form-control">
              <label class="label"><span class="label-text">Early Bird (%)</span></label>
              <input v-model.number="form.early_bird_discount" type="number" min="0" max="100" class="input input-bordered" placeholder="-" />
            </div>
            <div class="form-control">
              <label class="label"><span class="label-text">Early Bird ถึงวันที่</span></label>
              <input v-model="form.early_bird_deadline" type="date" class="input input-bordered" />
            </div>
          </div>
        </div>
      </div>

      <!-- Seats & Status -->
      <div class="card bg-base-100 shadow-sm">
        <div class="card-body gap-4">
          <h2 class="card-title text-base">ที่นั่ง & สถานะ</h2>

          <div class="grid grid-cols-2 gap-4">
            <div class="form-control">
              <label class="label"><span class="label-text">ที่นั่งทั้งหมด *</span></label>
              <input v-model.number="form.total_seats" type="number" min="1" class="input input-bordered" required />
            </div>
            <div class="form-control">
              <label class="label"><span class="label-text">ที่นั่งว่าง *</span></label>
              <input v-model.number="form.available_seats" type="number" min="0" class="input input-bordered" required />
            </div>
          </div>

          <div class="grid grid-cols-2 gap-4">
            <div class="form-control">
              <label class="label"><span class="label-text">สถานะ</span></label>
              <select v-model="form.status" class="select select-bordered">
                <option value="tentative">รอเปิด (รับแจ้งความสนใจ)</option>
                <option value="open">เปิดจอง</option>
                <option value="full">เต็ม</option>
                <option value="closed">ปิดจอง</option>
                <option value="cancelled">ยกเลิก</option>
              </select>
            </div>
            <div class="form-control">
              <label class="label"><span class="label-text">ข้อมูลโรงแรม</span></label>
              <input v-model="form.hotel_info" type="text" class="input input-bordered" placeholder="ชื่อโรงแรม / ระดับ" />
            </div>
          </div>

          <!-- tentative: จำนวนขั้นต่ำ -->
          <div v-if="form.status === 'tentative'" class="form-control">
            <label class="label">
              <span class="label-text">จำนวนขั้นต่ำเพื่อเปิดอัตโนมัติ</span>
              <span class="label-text-alt text-base-content/50">0 = ไม่กำหนด (ต้องกดเปิดเอง)</span>
            </label>
            <input
              v-model.number="form.min_participants"
              type="number"
              min="0"
              class="input input-bordered"
              placeholder="เช่น 10"
            />
            <div class="label">
              <span class="label-text-alt text-warning">
                เมื่อมีผู้แจ้งความสนใจครบ {{ form.min_participants || '?' }} คน → ระบบจะเปิดรอบนี้อัตโนมัติ
              </span>
            </div>
          </div>
        </div>
      </div>

      <!-- Inclusions / Exclusions -->
      <div class="card bg-base-100 shadow-sm">
        <div class="card-body gap-5">
          <h2 class="card-title text-base">รวม / ไม่รวม</h2>

          <!-- Inclusions -->
          <div>
            <div class="label"><span class="label-text font-medium text-success">✅ รวมในราคา</span></div>
            <div class="flex gap-2 mb-2">
              <input
                v-model="newInclusion"
                type="text"
                class="input input-bordered input-sm flex-1"
                placeholder="เช่น ตั๋วเครื่องบิน, ที่พัก..."
                @keydown.enter.prevent="addInclusion"
              />
              <button type="button" class="btn btn-success btn-sm" @click="addInclusion">+</button>
            </div>
            <div class="flex flex-wrap gap-2">
              <div v-for="(item, i) in form.inclusions" :key="i" class="badge badge-success gap-1">
                {{ item }}
                <button type="button" @click="removeInclusion(i)">×</button>
              </div>
              <div v-if="form.inclusions.length === 0" class="text-xs text-base-content/40">ยังไม่มีรายการ</div>
            </div>
          </div>

          <!-- Exclusions -->
          <div>
            <div class="label"><span class="label-text font-medium text-error">❌ ไม่รวมในราคา</span></div>
            <div class="flex gap-2 mb-2">
              <input
                v-model="newExclusion"
                type="text"
                class="input input-bordered input-sm flex-1"
                placeholder="เช่น ค่าใช้จ่ายส่วนตัว..."
                @keydown.enter.prevent="addExclusion"
              />
              <button type="button" class="btn btn-error btn-sm" @click="addExclusion">+</button>
            </div>
            <div class="flex flex-wrap gap-2">
              <div v-for="(item, i) in form.exclusions" :key="i" class="badge badge-error gap-1">
                {{ item }}
                <button type="button" @click="removeExclusion(i)">×</button>
              </div>
              <div v-if="form.exclusions.length === 0" class="text-xs text-base-content/40">ยังไม่มีรายการ</div>
            </div>
          </div>
        </div>
      </div>

      <!-- Actions -->
      <div class="flex gap-3 justify-end">
        <button type="button" class="btn btn-ghost" @click="router.back()">ยกเลิก</button>
        <button
          type="submit"
          class="btn btn-primary"
          :class="{ loading: saving }"
          :disabled="saving"
        >
          {{ isEdit ? 'บันทึกการแก้ไข' : 'เพิ่มแพ็กเกจ' }}
        </button>
      </div>

    </form>
  </div>
</template>
