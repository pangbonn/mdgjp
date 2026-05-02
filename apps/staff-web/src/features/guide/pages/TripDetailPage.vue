<script setup lang="ts">
import { ref, computed, onMounted, onUnmounted } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { useGuideStore, type TripRunStatus, type IncidentSeverity } from '@/stores/guideStore'
import { useAuthStore } from '@/stores/authStore'
import { useMasterDataStore } from '@/stores/masterDataStore'
import { useCloudinaryUpload } from '@/composables/useCloudinaryUpload'

const { uploadFile } = useCloudinaryUpload()

const route      = useRoute()
const router     = useRouter()
const store      = useGuideStore()
const auth       = useAuthStore()
const masterData = useMasterDataStore()

const packageId = route.params.packageId as string

// ── Permissions ──────────────────────────────────────────────
const canCheckin       = computed(() => auth.permissions.includes('trips.checkin'))
const canUpdateStatus  = computed(() => auth.permissions.includes('trips.update_status'))
const canReportIncident = computed(() => auth.permissions.includes('trips.incident'))
const canUploadGallery = computed(() => auth.permissions.includes('trips.gallery'))

// ── Trip info (from list) ────────────────────────────────────
const trip = computed(() => store.trips.find(t => t.package_id === packageId))

// ── Tabs ─────────────────────────────────────────────────────
type Tab = 'travelers' | 'status' | 'incidents' | 'gallery'
const activeTab = ref<Tab>('travelers')

// ── Lifecycle ────────────────────────────────────────────────
onMounted(async () => {
  masterData.ensureLoaded()
  // ถ้า trips ยังไม่มี (เข้า direct URL) ดึงก่อน
  if (store.trips.length === 0) await store.fetchTrips()
  await Promise.all([
    store.fetchTravelers(packageId),
    store.fetchTripStatus(packageId),
    store.fetchIncidents(packageId),
    store.fetchGallery(packageId),
  ])
})

onUnmounted(() => store.resetDetail())

// ── Status Section ────────────────────────────────────────────
const statusFlow: { from: TripRunStatus; to: TripRunStatus; label: string; btnClass: string }[] = [
  { from: 'scheduled', to: 'departed',  label: 'ออกเดินทาง',      btnClass: 'btn-warning' },
  { from: 'departed',  to: 'completed', label: 'สิ้นสุดทริป',     btnClass: 'btn-success' },
]

const nextAction = computed(() =>
  statusFlow.find(s => s.from === store.tripStatus?.status)
)

const statusNotes = ref('')

async function doUpdateStatus(to: TripRunStatus) {
  await store.updateTripStatus(packageId, to, statusNotes.value || undefined)
  statusNotes.value = ''
}

// ── Traveler / Check-in ──────────────────────────────────────
const checkinSearch = ref('')
const checkinNotes  = ref<Record<string, string>>({})

const filteredTravelers = computed(() => {
  const q = checkinSearch.value.toLowerCase()
  if (!q) return store.travelers
  return store.travelers.filter(t =>
    `${t.first_name_th} ${t.last_name_th}`.toLowerCase().includes(q)
    || t.booking_code.toLowerCase().includes(q)
  )
})

const checkedInCount = computed(() => store.travelers.filter(t => t.checked_in).length)

async function doCheckIn(travelerId: string, bookingId: string) {
  const notes = checkinNotes.value[travelerId]
  await store.checkIn(packageId, travelerId, bookingId, notes)
}

// ── Incident Section ─────────────────────────────────────────
const showIncidentModal  = ref(false)
const incidentPendingPhotos = ref<File[]>([])
const incidentForm = ref({
  title:       '',
  description: '',
  severity:    'low' as IncidentSeverity,
})
const incidentError = ref('')

function openIncidentModal() {
  incidentForm.value  = { title: '', description: '', severity: 'low' }
  incidentPendingPhotos.value = []
  incidentError.value = ''
  showIncidentModal.value = true
}

function onIncidentPhotos(e: Event) {
  const files = (e.target as HTMLInputElement).files
  if (!files) return
  incidentPendingPhotos.value = [...incidentPendingPhotos.value, ...Array.from(files)]
}

async function submitIncident() {
  const { title, description, severity } = incidentForm.value
  if (!title.trim() || !description.trim()) {
    incidentError.value = 'กรุณากรอกหัวข้อและรายละเอียด'
    return
  }
  incidentError.value = ''
  try {
    let photo_urls: string[] = []
    if (incidentPendingPhotos.value.length > 0) {
      photo_urls = await Promise.all(
        incidentPendingPhotos.value.map(f => uploadFile(f))
      )
    }
    await store.createIncident({ package_id: packageId, title, description, severity, photo_urls })
    showIncidentModal.value = false
  } catch (e: any) {
    incidentError.value = e.message ?? 'เกิดข้อผิดพลาด'
  }
}

const severityLabel: Record<IncidentSeverity, string> = {
  low:      'ต่ำ',
  medium:   'ปานกลาง',
  high:     'สูง',
  critical: 'วิกฤต',
}
const severityClass: Record<IncidentSeverity, string> = {
  low:      'badge-info',
  medium:   'badge-warning',
  high:     'badge-error',
  critical: 'badge-error',
}

// ── Gallery Section ───────────────────────────────────────────
const galleryUploading = ref(false)

async function onGallerySelect(e: Event) {
  const files = (e.target as HTMLInputElement).files
  if (!files || files.length === 0) return
  galleryUploading.value = true
  try {
    for (const file of Array.from(files)) {
      const url = await uploadFile(file)
      await store.addGalleryPhoto(packageId, url)
    }
  } finally {
    galleryUploading.value = false
    // reset input
    ;(e.target as HTMLInputElement).value = ''
  }
}

// ── Display helpers ──────────────────────────────────────────
const tripStatusLabel: Record<TripRunStatus, string> = {
  scheduled: 'รอออกเดินทาง',
  departed:  'กำลังเดินทาง',
  completed: 'เสร็จสิ้น',
  cancelled: 'ยกเลิก',
}
const tripStatusClass: Record<TripRunStatus, string> = {
  scheduled: 'badge-info',
  departed:  'badge-warning',
  completed: 'badge-success',
  cancelled: 'badge-error',
}

function fmtDate(s: string) {
  return new Date(s + 'T00:00:00').toLocaleDateString('th-TH', {
    year: 'numeric', month: 'long', day: 'numeric',
  })
}
function fmtDateTime(s: string) {
  return new Date(s).toLocaleString('th-TH', {
    year: 'numeric', month: 'short', day: 'numeric',
    hour: '2-digit', minute: '2-digit',
  })
}
</script>

<template>
  <div class="p-6 space-y-5 max-w-5xl mx-auto">

    <!-- Back -->
    <button class="btn btn-ghost btn-sm gap-1 -ml-2" @click="router.back()">
      <svg xmlns="http://www.w3.org/2000/svg" class="h-4 w-4" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2">
        <path stroke-linecap="round" stroke-linejoin="round" d="M15 19l-7-7 7-7" />
      </svg>
      ย้อนกลับ
    </button>

    <!-- Header -->
    <div v-if="trip" class="space-y-1">
      <div class="flex items-start gap-3 flex-wrap">
        <div class="flex-1">
          <h1 class="text-2xl font-bold">{{ trip.tour_title_th }}</h1>
          <p class="text-base-content/60 text-sm">{{ trip.package_name }}</p>
        </div>
        <span
          v-if="store.tripStatus"
          class="badge badge-md"
          :class="tripStatusClass[store.tripStatus.status]"
        >{{ tripStatusLabel[store.tripStatus.status] }}</span>
      </div>
      <div class="flex flex-wrap gap-x-4 gap-y-1 text-sm text-base-content/60">
        <span>📅 {{ fmtDate(trip.departure_date) }} → {{ fmtDate(trip.return_date) }}</span>
        <span v-if="trip.van_name">🚐 {{ trip.van_name }}</span>
        <span>👥 {{ checkedInCount }}/{{ store.travelers.length }} เช็คอินแล้ว</span>
      </div>
    </div>

    <!-- Loading initial -->
    <div v-if="store.loading && store.travelers.length === 0" class="flex justify-center py-12">
      <span class="loading loading-spinner loading-lg text-primary"></span>
    </div>

    <template v-else>
      <!-- Tabs -->
      <div class="tabs tabs-boxed bg-base-200 w-fit flex-wrap">
        <button class="tab" :class="{ 'tab-active': activeTab === 'travelers' }" @click="activeTab = 'travelers'">
          ผู้เดินทาง
          <span class="ml-1 badge badge-xs" :class="checkedInCount === store.travelers.length && store.travelers.length > 0 ? 'badge-success' : 'badge-ghost'">
            {{ checkedInCount }}/{{ store.travelers.length }}
          </span>
        </button>
        <button class="tab" :class="{ 'tab-active': activeTab === 'status' }" @click="activeTab = 'status'">
          สถานะทริป
        </button>
        <button class="tab" :class="{ 'tab-active': activeTab === 'incidents' }" @click="activeTab = 'incidents'">
          รายงาน
          <span v-if="store.incidents.filter(i => i.status === 'open').length > 0" class="ml-1 badge badge-xs badge-error">
            {{ store.incidents.filter(i => i.status === 'open').length }}
          </span>
        </button>
        <button class="tab" :class="{ 'tab-active': activeTab === 'gallery' }" @click="activeTab = 'gallery'">
          รูปภาพ ({{ store.gallery.length }})
        </button>
      </div>

      <!-- ═══ TAB: Travelers ═══════════════════════════════════ -->
      <div v-show="activeTab === 'travelers'" class="space-y-4">
        <!-- Search -->
        <input
          v-model="checkinSearch"
          type="text"
          class="input input-bordered input-sm w-full max-w-xs"
          placeholder="ค้นหาชื่อ หรือรหัสจอง..."
        />

        <!-- Empty -->
        <div v-if="filteredTravelers.length === 0" class="text-center py-8 text-base-content/40">
          ไม่พบผู้เดินทาง
        </div>

        <!-- Traveler list -->
        <div v-else class="space-y-2">
          <div
            v-for="t in filteredTravelers"
            :key="t.id"
            class="card bg-base-100 border transition-colors"
            :class="t.checked_in ? 'border-success/40 bg-success/5' : 'border-base-200'"
          >
            <div class="card-body p-4 flex-row items-start gap-4">
              <!-- Check-in indicator -->
              <div class="shrink-0 mt-0.5">
                <div
                  v-if="t.checked_in"
                  class="w-8 h-8 rounded-full bg-success/20 flex items-center justify-center"
                >
                  <svg xmlns="http://www.w3.org/2000/svg" class="h-5 w-5 text-success" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2.5">
                    <path stroke-linecap="round" stroke-linejoin="round" d="M5 13l4 4L19 7" />
                  </svg>
                </div>
                <div
                  v-else
                  class="w-8 h-8 rounded-full bg-base-200 flex items-center justify-center"
                >
                  <svg xmlns="http://www.w3.org/2000/svg" class="h-4 w-4 text-base-content/30" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2">
                    <path stroke-linecap="round" stroke-linejoin="round" d="M16 7a4 4 0 11-8 0 4 4 0 018 0zM12 14a7 7 0 00-7 7h14a7 7 0 00-7-7z" />
                  </svg>
                </div>
              </div>

              <!-- Info -->
              <div class="flex-1 min-w-0">
                <div class="flex items-baseline gap-2 flex-wrap">
                  <span class="font-semibold">
                    {{ t.title }} {{ t.first_name_th }} {{ t.last_name_th }}
                  </span>
                  <span class="badge badge-ghost badge-xs">{{ t.age_type === 'adult' ? 'ผู้ใหญ่' : t.age_type === 'child' ? 'เด็ก' : 'ทารก' }}</span>
                </div>
                <div class="text-xs text-base-content/50 mt-0.5 space-x-2">
                  <span>จอง: {{ t.booking_code }}</span>
                  <span v-if="t.phone">📞 {{ t.phone }}</span>
                  <span v-if="t.special_food !== 'none'" class="text-warning">
                    🍽 {{ masterData.foodLabel(t.special_food) || t.special_food }}
                  </span>
                </div>
                <div v-if="t.special_needs" class="text-xs text-warning mt-0.5">
                  ⚠️ {{ t.special_needs }}
                </div>
                <div v-if="t.checked_in && t.checked_in_at" class="text-xs text-success mt-0.5">
                  ✓ เช็คอินเมื่อ {{ fmtDateTime(t.checked_in_at) }}
                </div>
              </div>

              <!-- Check-in button -->
              <div v-if="canCheckin && !t.checked_in" class="shrink-0">
                <button
                  class="btn btn-primary btn-sm"
                  :disabled="store.saving"
                  @click="doCheckIn(t.id, t.booking_id)"
                >เช็คอิน</button>
              </div>
            </div>
          </div>
        </div>
      </div>

      <!-- ═══ TAB: Status ══════════════════════════════════════ -->
      <div v-show="activeTab === 'status'" class="space-y-4 max-w-lg">
        <div v-if="!store.tripStatus" class="text-base-content/40 text-sm">กำลังโหลด...</div>

        <template v-else>
          <!-- Current status -->
          <div class="card bg-base-100 border border-base-200">
            <div class="card-body p-5">
              <div class="text-sm text-base-content/60">สถานะปัจจุบัน</div>
              <div class="flex items-center gap-3 mt-1">
                <span class="badge badge-lg" :class="tripStatusClass[store.tripStatus.status]">
                  {{ tripStatusLabel[store.tripStatus.status] }}
                </span>
              </div>
              <div v-if="store.tripStatus.departed_at" class="text-xs text-base-content/50 mt-1">
                ออกเดินทาง: {{ fmtDateTime(store.tripStatus.departed_at) }}
              </div>
              <div v-if="store.tripStatus.completed_at" class="text-xs text-base-content/50">
                เสร็จสิ้น: {{ fmtDateTime(store.tripStatus.completed_at) }}
              </div>
              <div v-if="store.tripStatus.notes" class="text-sm text-base-content/70 mt-2 bg-base-200 rounded-lg px-3 py-2">
                {{ store.tripStatus.notes }}
              </div>
            </div>
          </div>

          <!-- Update status -->
          <div v-if="canUpdateStatus && nextAction && store.tripStatus.status !== 'completed'" class="card bg-base-100 border border-base-200">
            <div class="card-body p-5 space-y-3">
              <div class="font-medium">อัปเดตสถานะ</div>
              <label class="form-control">
                <div class="label pb-1"><span class="label-text text-xs">หมายเหตุ (ถ้ามี)</span></div>
                <textarea
                  v-model="statusNotes"
                  class="textarea textarea-bordered textarea-sm"
                  rows="2"
                  placeholder="บันทึกเพิ่มเติม..."
                ></textarea>
              </label>
              <button
                class="btn btn-sm gap-2"
                :class="nextAction.btnClass"
                :disabled="store.saving"
                @click="doUpdateStatus(nextAction!.to)"
              >
                <span v-if="store.saving" class="loading loading-spinner loading-xs"></span>
                {{ nextAction.label }}
              </button>
            </div>
          </div>

          <div v-else-if="store.tripStatus.status === 'completed'" class="alert alert-success py-3 text-sm">
            ทริปนี้เสร็จสิ้นแล้ว
          </div>
        </template>
      </div>

      <!-- ═══ TAB: Incidents ═══════════════════════════════════ -->
      <div v-show="activeTab === 'incidents'" class="space-y-4">
        <div class="flex justify-between items-center">
          <span class="text-sm text-base-content/60">{{ store.incidents.length }} รายการ</span>
          <button
            v-if="canReportIncident"
            class="btn btn-error btn-sm gap-2"
            @click="openIncidentModal"
          >
            <svg xmlns="http://www.w3.org/2000/svg" class="h-4 w-4" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2">
              <path stroke-linecap="round" stroke-linejoin="round" d="M12 9v2m0 4h.01m-6.938 4h13.856c1.54 0 2.502-1.667 1.732-3L13.732 4c-.77-1.333-2.694-1.333-3.464 0L3.34 16c-.77 1.333.192 3 1.732 3z" />
            </svg>
            รายงานปัญหา
          </button>
        </div>

        <div v-if="store.incidents.length === 0" class="text-center py-10 text-base-content/40">
          ยังไม่มีรายงานปัญหา
        </div>

        <div v-else class="space-y-3">
          <div
            v-for="inc in store.incidents"
            :key="inc.id"
            class="card bg-base-100 border border-base-200"
          >
            <div class="card-body p-4">
              <div class="flex items-start gap-3">
                <span class="badge badge-sm mt-0.5" :class="severityClass[inc.severity]">
                  {{ severityLabel[inc.severity] }}
                </span>
                <div class="flex-1">
                  <div class="font-semibold">{{ inc.title }}</div>
                  <p class="text-sm text-base-content/70 mt-1">{{ inc.description }}</p>
                  <div class="text-xs text-base-content/40 mt-1">
                    รายงานโดย {{ inc.reporter_name }} · {{ fmtDateTime(inc.created_at) }}
                  </div>
                  <!-- Photos -->
                  <div v-if="inc.photo_urls.length > 0" class="flex gap-2 mt-2 flex-wrap">
                    <a
                      v-for="(url, i) in inc.photo_urls"
                      :key="i"
                      :href="url"
                      target="_blank"
                    >
                      <img :src="url" alt="incident photo" class="h-16 w-16 object-cover rounded border border-base-200" />
                    </a>
                  </div>
                  <!-- Resolution -->
                  <div v-if="inc.resolution" class="mt-2 text-sm text-success bg-success/10 rounded-lg px-3 py-1.5">
                    ✓ {{ inc.resolution }}
                  </div>
                </div>
                <span
                  class="badge badge-sm shrink-0"
                  :class="{
                    'badge-warning': inc.status === 'open',
                    'badge-info':    inc.status === 'in_progress',
                    'badge-success': inc.status === 'resolved',
                  }"
                >{{ inc.status === 'open' ? 'เปิด' : inc.status === 'in_progress' ? 'กำลังแก้ไข' : 'แก้ไขแล้ว' }}</span>
              </div>
            </div>
          </div>
        </div>
      </div>

      <!-- ═══ TAB: Gallery ═════════════════════════════════════ -->
      <div v-show="activeTab === 'gallery'" class="space-y-4">
        <div class="flex justify-between items-center">
          <span class="text-sm text-base-content/60">{{ store.gallery.length }} รูปภาพ</span>
          <label v-if="canUploadGallery" class="btn btn-primary btn-sm gap-2 cursor-pointer">
            <span v-if="galleryUploading" class="loading loading-spinner loading-xs"></span>
            <svg v-else xmlns="http://www.w3.org/2000/svg" class="h-4 w-4" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2">
              <path stroke-linecap="round" stroke-linejoin="round" d="M4 16l4.586-4.586a2 2 0 012.828 0L16 16m-2-2l1.586-1.586a2 2 0 012.828 0L20 14m-6-6h.01M6 20h12a2 2 0 002-2V6a2 2 0 00-2-2H6a2 2 0 00-2 2v12a2 2 0 002 2z" />
            </svg>
            อัปโหลดรูป
            <input
              type="file"
              accept="image/*"
              multiple
              class="hidden"
              :disabled="galleryUploading"
              @change="onGallerySelect"
            />
          </label>
        </div>

        <div v-if="store.gallery.length === 0" class="text-center py-10 text-base-content/40">
          ยังไม่มีรูปภาพ
        </div>

        <div v-else class="grid grid-cols-2 sm:grid-cols-3 md:grid-cols-4 gap-3">
          <div
            v-for="photo in store.gallery"
            :key="photo.id"
            class="group relative aspect-square rounded-lg overflow-hidden bg-base-200"
          >
            <a :href="photo.photo_url" target="_blank">
              <img
                :src="photo.photo_url"
                :alt="photo.caption ?? 'trip photo'"
                class="w-full h-full object-cover hover:scale-105 transition-transform duration-200"
              />
            </a>
            <!-- Caption overlay -->
            <div v-if="photo.caption" class="absolute bottom-0 left-0 right-0 bg-black/50 text-white text-xs px-2 py-1 truncate">
              {{ photo.caption }}
            </div>
            <!-- Delete button -->
            <button
              v-if="photo.uploaded_by === auth.user?.id || auth.permissions.includes('trips.read')"
              class="absolute top-1.5 right-1.5 btn btn-error btn-xs opacity-0 group-hover:opacity-100 transition-opacity"
              :disabled="store.saving"
              @click.prevent="store.deleteGalleryPhoto(photo.id)"
            >✕</button>
          </div>
        </div>
      </div>
    </template>

    <!-- ── Incident Modal ──────────────────────────────────── -->
    <dialog class="modal" :class="{ 'modal-open': showIncidentModal }">
      <div class="modal-box max-w-lg">
        <h3 class="font-bold text-lg mb-4">รายงานปัญหา</h3>
        <div class="space-y-3">
          <label class="form-control">
            <div class="label pb-1"><span class="label-text">หัวข้อ <span class="text-error">*</span></span></div>
            <input v-model="incidentForm.title" type="text" class="input input-bordered input-sm" placeholder="ระบุปัญหาสั้นๆ..." />
          </label>
          <label class="form-control">
            <div class="label pb-1"><span class="label-text">รายละเอียด <span class="text-error">*</span></span></div>
            <textarea v-model="incidentForm.description" class="textarea textarea-bordered textarea-sm" rows="3" placeholder="อธิบายปัญหาที่เกิดขึ้น..."></textarea>
          </label>
          <label class="form-control">
            <div class="label pb-1"><span class="label-text">ระดับความรุนแรง</span></div>
            <select v-model="incidentForm.severity" class="select select-bordered select-sm">
              <option value="low">ต่ำ — ไม่กระทบทริป</option>
              <option value="medium">ปานกลาง — กระทบบางส่วน</option>
              <option value="high">สูง — กระทบทริปมาก</option>
              <option value="critical">วิกฤต — ต้องหยุดทริป</option>
            </select>
          </label>
          <label class="form-control">
            <div class="label pb-1"><span class="label-text">รูปภาพประกอบ (ถ้ามี)</span></div>
            <input type="file" accept="image/*" multiple class="file-input file-input-bordered file-input-sm w-full" @change="onIncidentPhotos" />
            <div v-if="incidentPendingPhotos.length > 0" class="label">
              <span class="label-text-alt text-base-content/60">{{ incidentPendingPhotos.length }} ไฟล์เลือกแล้ว</span>
            </div>
          </label>
          <div v-if="incidentError" class="alert alert-error py-2 text-sm">{{ incidentError }}</div>
        </div>
        <div class="modal-action">
          <button class="btn btn-ghost" @click="showIncidentModal = false">ยกเลิก</button>
          <button class="btn btn-error" :disabled="store.saving" @click="submitIncident">
            <span v-if="store.saving" class="loading loading-spinner loading-xs"></span>
            ส่งรายงาน
          </button>
        </div>
      </div>
      <div class="modal-backdrop" @click="showIncidentModal = false"></div>
    </dialog>

  </div>
</template>
