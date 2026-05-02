<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { useInterestStore } from '@/stores/interestStore'
import { usePackageStore } from '@/stores/packageStore'
import type { InterestInsert } from '@/stores/interestStore'

const route         = useRoute()
const router        = useRouter()
const interestStore = useInterestStore()
const packageStore  = usePackageStore()

const packageId = route.params.id as string

const showForm   = ref(false)
const saving     = ref(false)
const opening    = ref(false)
const error      = ref<string | null>(null)

const form = ref<Omit<InterestInsert, 'package_id'>>({
  name:  '',
  phone: '',
  email: '',
  notes: '',
})

onMounted(async () => {
  await Promise.all([
    interestStore.fetchInterests(packageId),
    packageStore.fetchPackage(packageId),
  ])
})

const pkg = computed(() => packageStore.currentPackage)

const progress = computed(() => {
  if (!pkg.value || pkg.value.min_participants === 0) return 100
  return Math.min(100, (interestStore.total / pkg.value.min_participants) * 100)
})

const canOpen = computed(() =>
  pkg.value?.status === 'tentative'
)

function resetForm() {
  form.value = { name: '', phone: '', email: '', notes: '' }
  error.value = null
}

async function addInterest() {
  if (!form.value.name.trim()) return
  error.value  = null
  saving.value = true
  try {
    await interestStore.addInterest({
      package_id: packageId,
      name:  form.value.name.trim(),
      phone: form.value.phone?.trim() || null,
      email: form.value.email?.trim() || null,
      notes: form.value.notes?.trim() || null,
    })
    showForm.value = false
    resetForm()
    // reload package (status อาจเปลี่ยน)
    await packageStore.fetchPackage(packageId)
  } catch (e: any) {
    error.value = e.message ?? 'เกิดข้อผิดพลาด'
  } finally {
    saving.value = false
  }
}

async function removeInterest(id: string) {
  await interestStore.removeInterest(id, packageId)
}

async function openPackage() {
  opening.value = true
  try {
    await packageStore.updatePackage(packageId, { status: 'open' })
    await packageStore.fetchPackage(packageId)
  } finally {
    opening.value = false
  }
}

function formatDate(d: string) {
  return new Date(d).toLocaleDateString('th-TH', {
    day: 'numeric', month: 'short', year: '2-digit',
    hour: '2-digit', minute: '2-digit',
  })
}
</script>

<template>
  <div class="p-6 max-w-3xl mx-auto space-y-6">

    <!-- Header -->
    <div class="flex items-center gap-3">
      <button class="btn btn-ghost btn-sm" @click="router.back()">← กลับ</button>
      <div>
        <h1 class="text-xl font-bold">รายชื่อผู้สนใจ</h1>
        <p v-if="pkg" class="text-sm text-base-content/50">
          {{ pkg.tour?.title_th }} — {{ pkg.name }}
          ({{ pkg.departure_date }})
        </p>
      </div>
    </div>

    <!-- Status Card -->
    <div v-if="pkg" class="card bg-base-100 shadow-sm">
      <div class="card-body">
        <div class="flex items-center justify-between flex-wrap gap-4">

          <!-- Progress -->
          <div class="flex-1 min-w-48">
            <div class="flex justify-between text-sm mb-1">
              <span class="font-medium">
                {{ interestStore.total }} คน
              </span>
              <span class="text-base-content/50">
                เป้าหมาย {{ pkg.min_participants > 0 ? pkg.min_participants : '-' }} คน
              </span>
            </div>
            <progress
              class="progress w-full"
              :class="pkg.status === 'open' ? 'progress-success' : 'progress-warning'"
              :value="progress"
              max="100"
            />
            <div class="text-xs text-base-content/50 mt-1">
              <template v-if="pkg.status === 'tentative'">
                <span v-if="pkg.min_participants > 0 && interestStore.total < pkg.min_participants">
                  ต้องการอีก {{ pkg.min_participants - interestStore.total }} คนเพื่อเปิดอัตโนมัติ
                </span>
                <span v-else-if="pkg.min_participants > 0">
                  ครบแล้ว — รอระบบเปิดอัตโนมัติ หรือกด "เปิดรอบนี้"
                </span>
              </template>
              <span v-else-if="pkg.status === 'open'" class="text-success font-medium">
                รอบนี้เปิดแล้ว ✓
              </span>
            </div>
          </div>

          <!-- Status + Actions -->
          <div class="flex items-center gap-2">
            <span :class="{
              'badge badge-warning': pkg.status === 'tentative',
              'badge badge-success': pkg.status === 'open',
              'badge badge-ghost':   pkg.status === 'closed' || pkg.status === 'cancelled',
              'badge badge-error':   pkg.status === 'cancelled',
            }">
              {{ {tentative:'รอเปิด', open:'เปิดแล้ว', full:'เต็ม', closed:'ปิด', cancelled:'ยกเลิก'}[pkg.status] }}
            </span>

            <button
              v-if="canOpen"
              class="btn btn-success btn-sm"
              :class="{ loading: opening }"
              :disabled="opening"
              @click="openPackage"
            >
              เปิดรอบนี้
            </button>
          </div>
        </div>
      </div>
    </div>

    <!-- Add Interest -->
    <div class="flex justify-between items-center">
      <h2 class="font-semibold">รายชื่อ ({{ interestStore.total }})</h2>
      <button
        v-if="canOpen"
        class="btn btn-primary btn-sm"
        @click="showForm = !showForm"
      >
        + เพิ่มรายชื่อ
      </button>
    </div>

    <!-- Add Form -->
    <div v-if="showForm" class="card bg-base-100 shadow-sm border border-base-200">
      <div class="card-body gap-4">
        <div v-if="error" class="alert alert-error text-sm">{{ error }}</div>

        <form class="space-y-4" @submit.prevent="addInterest">
          <div class="grid grid-cols-2 gap-4">
            <div class="form-control">
              <label class="label"><span class="label-text">ชื่อ-สกุล *</span></label>
              <input v-model="form.name" type="text" class="input input-bordered" required />
            </div>
            <div class="form-control">
              <label class="label"><span class="label-text">เบอร์โทร</span></label>
              <input v-model="form.phone" type="tel" class="input input-bordered" />
            </div>
          </div>
          <div class="form-control">
            <label class="label"><span class="label-text">Email</span></label>
            <input v-model="form.email" type="email" class="input input-bordered" />
          </div>
          <div class="form-control">
            <label class="label"><span class="label-text">หมายเหตุ</span></label>
            <input v-model="form.notes" type="text" class="input input-bordered" placeholder="เช่น 2 ท่าน, ต้องการอาหารฮาลาล" />
          </div>
          <div class="flex gap-2 justify-end">
            <button type="button" class="btn btn-ghost btn-sm" @click="showForm = false; resetForm()">ยกเลิก</button>
            <button
              type="submit"
              class="btn btn-primary btn-sm"
              :class="{ loading: saving }"
              :disabled="saving"
            >บันทึก</button>
          </div>
        </form>
      </div>
    </div>

    <!-- Loading -->
    <div v-if="interestStore.loading" class="flex justify-center py-8">
      <span class="loading loading-spinner"></span>
    </div>

    <!-- Empty -->
    <div v-else-if="interestStore.interests.length === 0" class="text-center py-10 text-base-content/40">
      ยังไม่มีผู้แจ้งความสนใจ
    </div>

    <!-- List -->
    <div v-else class="space-y-2">
      <div
        v-for="(interest, i) in interestStore.interests"
        :key="interest.id"
        class="card bg-base-100 shadow-sm"
      >
        <div class="card-body py-3 px-4 flex-row items-center justify-between gap-4">
          <div class="flex items-center gap-3">
            <div class="w-8 h-8 rounded-full bg-primary/10 text-primary flex items-center justify-center text-sm font-bold shrink-0">
              {{ i + 1 }}
            </div>
            <div>
              <div class="font-medium">{{ interest.name }}</div>
              <div class="text-xs text-base-content/50 flex gap-3">
                <span v-if="interest.phone">📞 {{ interest.phone }}</span>
                <span v-if="interest.email">✉️ {{ interest.email }}</span>
                <span>{{ formatDate(interest.created_at) }}</span>
              </div>
              <div v-if="interest.notes" class="text-xs text-base-content/60 mt-0.5">
                {{ interest.notes }}
              </div>
            </div>
          </div>
          <button
            class="btn btn-ghost btn-xs text-error shrink-0"
            @click="removeInterest(interest.id)"
          >ลบ</button>
        </div>
      </div>
    </div>

  </div>
</template>
