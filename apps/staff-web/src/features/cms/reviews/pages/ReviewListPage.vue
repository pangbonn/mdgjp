<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { supabase } from '@/lib/supabase'

interface Review {
  id: string
  name: string
  avatar_url: string | null
  trip_name: string | null
  body: string
  photo_urls: string[]
  rating: number | null
  sort_order: number
  is_active: boolean
  status: 'pending' | 'approved' | 'rejected'
  source: 'cms' | 'customer'
  booking_id: string | null
  created_at: string
  bookings?: {
    booking_code: string
    packages?: { name: string; tours?: { title_th: string }[] }[]
  }[] | null
}

const reviews  = ref<Review[]>([])
const loading  = ref(false)
const saving   = ref(false)
const activeTab = ref<'pending' | 'approved' | 'rejected' | 'cms'>('pending')
const showForm = ref(false)
const editTarget = ref<Review | null>(null)
const toast = ref<{ type: 'success' | 'error'; message: string } | null>(null)

function showToast(type: 'success' | 'error', message: string) {
  toast.value = { type, message }
  setTimeout(() => { toast.value = null }, 3000)
}

const blankForm = () => ({
  name: '', trip_name: '', body: '', avatar_url: '',
  sort_order: 0, is_active: true, photo_urls: [] as string[],
})
const form = ref(blankForm())
const photoUrlInput = ref('')

async function fetchReviews() {
  loading.value = true
  const { data } = await supabase
    .from('reviews')
    .select(`
      id, name, avatar_url, trip_name, body, photo_urls, rating,
      sort_order, is_active, status, source, booking_id, created_at,
      bookings(booking_code, packages(name, tours(title_th)))
    `)
    .order('created_at', { ascending: false })
  reviews.value = (data ?? []) as Review[]
  loading.value = false
}

const filtered = computed(() => {
  if (activeTab.value === 'cms')      return reviews.value.filter(r => r.source === 'cms')
  if (activeTab.value === 'pending')  return reviews.value.filter(r => r.status === 'pending')
  if (activeTab.value === 'approved') return reviews.value.filter(r => r.status === 'approved')
  if (activeTab.value === 'rejected') return reviews.value.filter(r => r.status === 'rejected')
  return reviews.value
})

const pendingCount = computed(() => reviews.value.filter(r => r.status === 'pending').length)

async function approve(r: Review) {
  await supabase.from('reviews').update({ status: 'approved', is_active: true }).eq('id', r.id)
  showToast('success', 'อนุมัติแล้ว — รีวิวแสดงบนหน้าเว็บแล้ว')
  await fetchReviews()
}

async function reject(r: Review) {
  await supabase.from('reviews').update({ status: 'rejected', is_active: false }).eq('id', r.id)
  showToast('success', 'ปฏิเสธแล้ว')
  await fetchReviews()
}

async function toggleActive(r: Review) {
  await supabase.from('reviews').update({ is_active: !r.is_active }).eq('id', r.id)
  await fetchReviews()
}

async function deleteReview(r: Review) {
  if (!confirm(`ลบรีวิวจาก "${r.name}" ออก?`)) return
  await supabase.from('reviews').delete().eq('id', r.id)
  showToast('success', 'ลบแล้ว')
  await fetchReviews()
}

function openCreate() {
  editTarget.value = null
  form.value = blankForm()
  showForm.value = true
}

function openEdit(r: Review) {
  editTarget.value = r
  form.value = {
    name:       r.name,
    trip_name:  r.trip_name ?? '',
    body:       r.body,
    avatar_url: r.avatar_url ?? '',
    sort_order: r.sort_order,
    is_active:  r.is_active,
    photo_urls: [...r.photo_urls],
  }
  showForm.value = true
}

function closeForm() {
  showForm.value = false
  editTarget.value = null
  form.value = blankForm()
  photoUrlInput.value = ''
}

function addPhoto() {
  const url = photoUrlInput.value.trim()
  if (url && !form.value.photo_urls.includes(url)) {
    form.value.photo_urls.push(url)
    photoUrlInput.value = ''
  }
}

function removePhoto(i: number) {
  form.value.photo_urls.splice(i, 1)
}

async function save() {
  if (!form.value.name.trim() || !form.value.body.trim()) return
  saving.value = true
  try {
    const payload = {
      name:       form.value.name.trim(),
      trip_name:  form.value.trip_name.trim() || null,
      body:       form.value.body.trim(),
      avatar_url: form.value.avatar_url.trim() || null,
      sort_order: form.value.sort_order,
      is_active:  form.value.is_active,
      photo_urls: form.value.photo_urls,
      source:     'cms',
      status:     'approved',
    }
    if (editTarget.value) {
      await supabase.from('reviews').update(payload).eq('id', editTarget.value.id)
      showToast('success', 'อัปเดตแล้ว')
    } else {
      await supabase.from('reviews').insert(payload)
      showToast('success', 'เพิ่มรีวิวแล้ว')
    }
    closeForm()
    await fetchReviews()
  } finally {
    saving.value = false
  }
}

function stars(n: number | null) {
  if (!n) return '—'
  return '★'.repeat(n) + '☆'.repeat(5 - n)
}

function tripLabel(r: Review) {
  if (r.trip_name) return r.trip_name
  const booking = r.bookings?.[0]
  const pkg = booking?.packages?.[0]
  return pkg?.tours?.[0]?.title_th ?? pkg?.name ?? '—'
}

onMounted(fetchReviews)
</script>

<template>
  <div class="p-4 md:p-6 max-w-6xl mx-auto space-y-5">

    <!-- Header -->
    <div class="flex items-center justify-between">
      <div>
        <h1 class="text-xl font-bold">รีวิวจากลูกค้า</h1>
        <p class="text-sm text-base-content/50 mt-0.5">อนุมัติรีวิวเพื่อแสดงบนหน้าเว็บ หรือเพิ่มรีวิวเองได้</p>
      </div>
      <button class="btn btn-primary btn-sm gap-2" @click="openCreate">
        <span class="text-lg leading-none">+</span> เพิ่มรีวิว (CMS)
      </button>
    </div>

    <!-- Tabs -->
    <div class="tabs tabs-boxed w-fit">
      <button
        v-for="tab in [
          { key: 'pending',  label: 'รอตรวจสอบ' },
          { key: 'approved', label: 'อนุมัติแล้ว' },
          { key: 'rejected', label: 'ปฏิเสธ' },
          { key: 'cms',      label: 'CMS' },
        ]"
        :key="tab.key"
        class="tab gap-1"
        :class="{ 'tab-active': activeTab === tab.key }"
        @click="activeTab = tab.key as any"
      >
        {{ tab.label }}
        <span v-if="tab.key === 'pending' && pendingCount" class="badge badge-error badge-xs">{{ pendingCount }}</span>
      </button>
    </div>

    <!-- Loading -->
    <div v-if="loading" class="space-y-3">
      <div v-for="i in 3" :key="i" class="skeleton h-28 w-full rounded-xl" />
    </div>

    <!-- List -->
    <div v-else-if="filtered.length" class="space-y-3">
      <div
        v-for="r in filtered"
        :key="r.id"
        class="card bg-base-100 border border-base-200 shadow-sm"
      >
        <div class="card-body p-4">
          <div class="flex gap-4">

            <!-- Avatar -->
            <div class="shrink-0">
              <div v-if="r.avatar_url" class="w-12 h-12 rounded-full overflow-hidden border">
                <img :src="r.avatar_url" :alt="r.name" class="w-full h-full object-cover" />
              </div>
              <div v-else class="w-12 h-12 rounded-full bg-primary/10 flex items-center justify-center text-lg font-bold text-primary">
                {{ r.name[0]?.toUpperCase() ?? '?' }}
              </div>
            </div>

            <!-- Content -->
            <div class="flex-1 min-w-0">
              <div class="flex items-start justify-between gap-2 flex-wrap">
                <div>
                  <span class="font-semibold text-sm">{{ r.name }}</span>
                  <span class="text-xs text-base-content/40 ml-2">{{ tripLabel(r) }}</span>
                  <div v-if="r.rating" class="text-amber-400 text-sm mt-0.5">{{ stars(r.rating) }}</div>
                </div>
                <div class="flex items-center gap-1 shrink-0">
                  <!-- Status badge -->
                  <span
                    class="badge badge-sm"
                    :class="{
                      'badge-warning': r.status === 'pending',
                      'badge-success': r.status === 'approved',
                      'badge-error':   r.status === 'rejected',
                    }"
                  >{{ { pending: 'รอตรวจสอบ', approved: 'อนุมัติ', rejected: 'ปฏิเสธ' }[r.status] }}</span>
                  <span class="badge badge-ghost badge-sm">{{ r.source === 'cms' ? 'CMS' : 'ลูกค้า' }}</span>
                </div>
              </div>

              <p class="text-sm text-base-content/70 mt-1 line-clamp-2">{{ r.body }}</p>

              <!-- Photos preview -->
              <div v-if="r.photo_urls?.length" class="flex gap-1.5 mt-2">
                <img
                  v-for="(url, i) in r.photo_urls.slice(0, 3)"
                  :key="i"
                  :src="url"
                  alt="photo"
                  class="h-12 w-16 rounded-lg object-cover border"
                />
              </div>

              <!-- Actions -->
              <div class="flex gap-1 mt-3 flex-wrap">
                <template v-if="r.status === 'pending'">
                  <button class="btn btn-success btn-xs gap-1" @click="approve(r)">✓ อนุมัติ + แสดงบนเว็บ</button>
                  <button class="btn btn-error btn-xs gap-1" @click="reject(r)">✕ ปฏิเสธ</button>
                </template>
                <template v-else>
                  <label class="flex items-center gap-1.5 text-xs cursor-pointer">
                    <input type="checkbox" class="toggle toggle-success toggle-xs" :checked="r.is_active" @change="toggleActive(r)" />
                    <span class="text-base-content/60">แสดงบนเว็บ</span>
                  </label>
                </template>
                <button class="btn btn-ghost btn-xs" @click="openEdit(r)">แก้ไข</button>
                <button class="btn btn-ghost btn-xs text-error" @click="deleteReview(r)">ลบ</button>
              </div>
            </div>
          </div>
        </div>
      </div>
    </div>

    <!-- Empty -->
    <div v-else class="text-center py-16 text-base-content/40">
      <p class="text-lg">ไม่มีรีวิวในหมวดนี้</p>
    </div>

    <!-- ── Form Modal ───────────────────────────────────────── -->
    <dialog class="modal" :open="showForm">
      <div class="modal-box space-y-4 max-w-lg">
        <h3 class="font-bold text-lg">{{ editTarget ? 'แก้ไขรีวิว' : 'เพิ่มรีวิว (CMS)' }}</h3>

        <div class="space-y-3">
          <div class="form-control">
            <label class="label py-0"><span class="label-text text-xs font-bold">ชื่อผู้รีวิว *</span></label>
            <input v-model="form.name" type="text" class="input input-bordered input-sm" />
          </div>
          <div class="form-control">
            <label class="label py-0"><span class="label-text text-xs font-bold">ทริปที่ไป</span></label>
            <input v-model="form.trip_name" type="text" class="input input-bordered input-sm" placeholder="เช่น ดอยอินทนนท์ 3 วัน 2 คืน" />
          </div>
          <div class="form-control">
            <label class="label py-0"><span class="label-text text-xs font-bold">URL รูปโปรไฟล์</span></label>
            <input v-model="form.avatar_url" type="url" class="input input-bordered input-sm" />
          </div>
          <div class="form-control">
            <label class="label py-0"><span class="label-text text-xs font-bold">รีวิว *</span></label>
            <textarea v-model="form.body" rows="4" class="textarea textarea-bordered textarea-sm resize-none" />
          </div>

          <!-- Photos -->
          <div class="form-control">
            <label class="label py-0"><span class="label-text text-xs font-bold">รูปภาพทริป (URL)</span></label>
            <div class="flex gap-2">
              <input v-model="photoUrlInput" type="url" class="input input-bordered input-sm flex-1" placeholder="https://..." @keyup.enter="addPhoto" />
              <button class="btn btn-sm btn-outline" type="button" @click="addPhoto">เพิ่ม</button>
            </div>
            <div v-if="form.photo_urls.length" class="flex flex-wrap gap-2 mt-2">
              <div v-for="(url, i) in form.photo_urls" :key="i" class="relative group">
                <img :src="url" alt="photo" class="h-16 w-20 rounded-lg object-cover border" />
                <button
                  class="absolute -top-1 -right-1 btn btn-circle btn-xs btn-error opacity-0 group-hover:opacity-100"
                  type="button"
                  @click="removePhoto(i)"
                >✕</button>
              </div>
            </div>
          </div>

          <div class="grid grid-cols-2 gap-3">
            <div class="form-control">
              <label class="label py-0"><span class="label-text text-xs font-bold">ลำดับ</span></label>
              <input v-model.number="form.sort_order" type="number" min="0" class="input input-bordered input-sm" />
            </div>
            <div class="form-control justify-end">
              <label class="label cursor-pointer justify-start gap-3">
                <input v-model="form.is_active" type="checkbox" class="toggle toggle-success toggle-sm" />
                <span class="label-text text-sm">แสดงบนเว็บ</span>
              </label>
            </div>
          </div>
        </div>

        <div class="flex gap-2 justify-end pt-2">
          <button class="btn btn-ghost btn-sm" @click="closeForm">ยกเลิก</button>
          <button class="btn btn-primary btn-sm" :class="{ loading: saving }" :disabled="saving" @click="save">
            {{ editTarget ? 'บันทึก' : 'เพิ่มรีวิว' }}
          </button>
        </div>
      </div>
      <div class="modal-backdrop" @click="closeForm" />
    </dialog>

    <!-- Toast -->
    <div v-if="toast" class="toast toast-top toast-end z-50">
      <div class="alert shadow-lg" :class="toast.type === 'success' ? 'alert-success' : 'alert-error'">
        <span>{{ toast.message }}</span>
      </div>
    </div>

  </div>
</template>
