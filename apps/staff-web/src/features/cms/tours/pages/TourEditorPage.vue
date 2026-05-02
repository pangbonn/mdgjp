<script setup lang="ts">
import { ref, computed, onMounted, onUnmounted } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { useTourStore } from '@/stores/tourStore'
import { useCloudinaryUpload } from '@/composables/useCloudinaryUpload'
import type { TourInsert } from '@/stores/tourStore'
import ImageCropperModal from '@/components/ImageCropperModal.vue'

const route     = useRoute()
const router    = useRouter()
const tourStore = useTourStore()
const { uploadFile, uploadMany, validateFile } = useCloudinaryUpload()

const isEdit    = computed(() => !!route.params.id)
const saving    = ref(false)
const uploading = ref(false)
const error     = ref<string | null>(null)

// ── Form state ───────────────────────────────────────────────
const form = ref<TourInsert>({
  title_th:          '',
  title_en:          null,
  description_th:    null,
  description_en:    null,
  highlights:        null,
  location:          '',
  duration_days:     1,
  duration_nights:   0,
  category:          'other',
  cover_image_url:   null,
  profile_image_url: null,
  gallery_urls:      [],
  min_age:           null,
  max_age:           null,
  conditions:        {},
  is_active:         true,
})

// ── Image state ──────────────────────────────────────────────
// preview = URL แสดงผล (blob: สำหรับไฟล์ใหม่, https: สำหรับของเดิม)
const coverPreview   = ref<string | null>(null)
const profilePreview = ref<string | null>(null)
const pendingCover   = ref<File | null>(null)
const pendingProfile = ref<File | null>(null)

// ── Cropper state ────────────────────────────────────────────
const cropperOpen    = ref(false)
const cropperSrc     = ref<string | null>(null)
const cropperRatio   = ref<'16:9' | '1:1' | '4:3' | 'free'>('free')
const cropperFileName = ref('image.jpg')
type CropTarget = 'cover' | 'profile' | 'gallery'
const cropTarget     = ref<CropTarget>('cover')

function openCropper(src: string, target: CropTarget, fileName: string) {
  cropperSrc.value      = src
  cropTarget.value      = target
  cropperFileName.value = fileName
  cropperRatio.value    = target === 'profile' ? '1:1'
                        : target === 'cover'   ? '16:9'
                        : 'free'
  cropperOpen.value     = true
}

function onCropConfirm(file: File, previewUrl: string) {
  // revoke temp src blob ก่อนเปลี่ยน
  const oldSrc = cropperSrc.value
  if (oldSrc?.startsWith('blob:')) URL.revokeObjectURL(oldSrc)
  cropperSrc.value = null

  if (cropTarget.value === 'cover') {
    if (coverPreview.value?.startsWith('blob:')) URL.revokeObjectURL(coverPreview.value)
    pendingCover.value = file
    coverPreview.value = previewUrl
  } else if (cropTarget.value === 'profile') {
    if (profilePreview.value?.startsWith('blob:')) URL.revokeObjectURL(profilePreview.value)
    pendingProfile.value  = file
    profilePreview.value  = previewUrl
  } else {
    galleryItems.value.push({ url: previewUrl, file, isNew: true })
  }
}

interface GalleryItem {
  url:   string    // blob: (new) หรือ https: (existing)
  file?: File      // มีเฉพาะ item ใหม่
  isNew: boolean
}
const galleryItems = ref<GalleryItem[]>([])
const GALLERY_MAX  = 5

// ── Init ─────────────────────────────────────────────────────
onMounted(async () => {
  if (isEdit.value) {
    await tourStore.fetchTour(route.params.id as string)
    if (tourStore.currentTour) {
      const t = tourStore.currentTour
      form.value = {
        title_th:          t.title_th,
        title_en:          t.title_en,
        description_th:    t.description_th,
        description_en:    t.description_en,
        highlights:        t.highlights,
        location:          t.location,
        duration_days:     t.duration_days,
        duration_nights:   t.duration_nights,
        category:          t.category,
        cover_image_url:   t.cover_image_url,
        profile_image_url: t.profile_image_url,
        gallery_urls:      [...(t.gallery_urls ?? [])],
        min_age:           t.min_age,
        max_age:           t.max_age,
        conditions:        t.conditions,
        is_active:         t.is_active,
      }
      coverPreview.value   = t.cover_image_url
      profilePreview.value = t.profile_image_url
      galleryItems.value   = (t.gallery_urls ?? []).map(url => ({ url, isNew: false }))
    }
  }
})

// cleanup blob URLs
onUnmounted(() => {
  if (pendingCover.value)   URL.revokeObjectURL(coverPreview.value   ?? '')
  if (pendingProfile.value) URL.revokeObjectURL(profilePreview.value ?? '')
  galleryItems.value.filter(i => i.isNew).forEach(i => URL.revokeObjectURL(i.url))
})

// ── Cover image ───────────────────────────────────────────────
function onCoverSelect(e: Event) {
  const file = (e.target as HTMLInputElement).files?.[0]
  if (!file) return
  const err = validateFile(file)
  if (err) { error.value = err; return }
  openCropper(URL.createObjectURL(file), 'cover', file.name)
  ;(e.target as HTMLInputElement).value = ''
}

function removeCover() {
  if (coverPreview.value?.startsWith('blob:')) URL.revokeObjectURL(coverPreview.value)
  pendingCover.value         = null
  coverPreview.value         = null
  form.value.cover_image_url = null
}

// ── Profile image ─────────────────────────────────────────────
function onProfileSelect(e: Event) {
  const file = (e.target as HTMLInputElement).files?.[0]
  if (!file) return
  const err = validateFile(file)
  if (err) { error.value = err; return }
  openCropper(URL.createObjectURL(file), 'profile', file.name)
  ;(e.target as HTMLInputElement).value = ''
}

function removeProfile() {
  if (profilePreview.value?.startsWith('blob:')) URL.revokeObjectURL(profilePreview.value)
  pendingProfile.value           = null
  profilePreview.value           = null
  form.value.profile_image_url   = null
}

// ── Gallery ───────────────────────────────────────────────────
// gallery crop ทีละรูป — เก็บ queue ไว้ crop ต่อเนื่อง
const galleryQueue = ref<{ file: File; src: string }[]>([])

function onGallerySelect(e: Event) {
  const files = Array.from((e.target as HTMLInputElement).files ?? [])
  const slots = GALLERY_MAX - galleryItems.value.length
  const toAdd = files.slice(0, slots)
  const errors: string[] = []

  const valid: { file: File; src: string }[] = []
  for (const file of toAdd) {
    const err = validateFile(file)
    if (err) { errors.push(`${file.name}: ${err}`); continue }
    valid.push({ file, src: URL.createObjectURL(file) })
  }
  if (errors.length) error.value = errors.join('\n')
  if (!valid.length) return

  // crop ทีละรูป
  galleryQueue.value = valid.slice(1)   // เก็บ queue ส่วนที่เหลือ
  openCropper(valid[0]!.src, 'gallery', valid[0]!.file.name)
  ;(e.target as HTMLInputElement).value = ''
}

// หลัง crop gallery แต่ละรูปเสร็จ ให้เปิด crop รูปถัดไปใน queue
function onGalleryCropConfirm(file: File, previewUrl: string) {
  onCropConfirm(file, previewUrl)
  if (galleryQueue.value.length > 0 && galleryItems.value.length < GALLERY_MAX) {
    const next = galleryQueue.value.shift()!
    openCropper(next.src, 'gallery', next.file.name)
  } else {
    // revoke ที่เหลือใน queue ที่ไม่ได้ใช้
    galleryQueue.value.forEach(q => URL.revokeObjectURL(q.src))
    galleryQueue.value = []
  }
}

function removeGalleryItem(index: number) {
  const item = galleryItems.value[index]
  if (item?.isNew) URL.revokeObjectURL(item.url)
  galleryItems.value.splice(index, 1)
}

const galleryFull    = computed(() => galleryItems.value.length >= GALLERY_MAX)
const galleryCount   = computed(() => `${galleryItems.value.length} / ${GALLERY_MAX}`)

// ── Save ──────────────────────────────────────────────────────
async function save() {
  error.value   = null
  saving.value  = true

  try {
    // 1. Upload รูปที่รอ (ทำก่อน save)
    uploading.value = true

    if (pendingCover.value) {
      form.value.cover_image_url = await uploadFile(pendingCover.value)
      pendingCover.value = null
    }

    if (pendingProfile.value) {
      form.value.profile_image_url = await uploadFile(pendingProfile.value)
      pendingProfile.value = null
    }

    const newGalleryFiles = galleryItems.value.filter(i => i.isNew && i.file).map(i => i.file!)
    if (newGalleryFiles.length > 0) {
      const newUrls = await uploadMany(newGalleryFiles)
      const existingUrls = galleryItems.value.filter(i => !i.isNew).map(i => i.url)
      form.value.gallery_urls = [...existingUrls, ...newUrls]
    } else {
      form.value.gallery_urls = galleryItems.value.map(i => i.url)
    }

    uploading.value = false

    // 2. Save to DB
    if (isEdit.value) {
      await tourStore.updateTour(route.params.id as string, form.value)
    } else {
      await tourStore.createTour(form.value)
    }

    router.push({ name: 'cms-tour-list' })

  } catch (e: any) {
    error.value = e.message ?? 'เกิดข้อผิดพลาด'
    uploading.value = false
  } finally {
    saving.value = false
  }
}
</script>

<template>
  <div class="p-6 max-w-3xl mx-auto space-y-6">

  <!-- Crop Modal -->
  <ImageCropperModal
    v-model="cropperOpen"
    :image-src="cropperSrc"
    :aspect-ratio="cropperRatio"
    :file-name="cropperFileName"
    @confirm="(file, url) => cropTarget === 'gallery' ? onGalleryCropConfirm(file, url) : onCropConfirm(file, url)"
  />

    <!-- Header -->
    <div class="flex items-center gap-3">
      <button class="btn btn-ghost btn-sm" @click="router.back()">← กลับ</button>
      <h1 class="text-xl font-bold">{{ isEdit ? 'แก้ไขทัวร์' : 'เพิ่มทัวร์ใหม่' }}</h1>
    </div>

    <div v-if="error" class="alert alert-error text-sm whitespace-pre-line">{{ error }}</div>

    <!-- Upload progress -->
    <div v-if="uploading" class="alert alert-info text-sm">
      <span class="loading loading-spinner loading-sm"></span>
      กำลังอัปโหลดรูปภาพไปยัง Cloudinary...
    </div>

    <form class="space-y-6" @submit.prevent="save">

      <!-- ══ Basic Info ══════════════════════════════════════ -->
      <div class="card bg-base-100 shadow-sm">
        <div class="card-body gap-4">
          <h2 class="card-title text-base">ข้อมูลพื้นฐาน</h2>

          <div class="form-control">
            <label class="label"><span class="label-text">ชื่อทัวร์ (ภาษาไทย) *</span></label>
            <input v-model="form.title_th" type="text" class="input input-bordered" required />
          </div>

          <div class="form-control">
            <label class="label"><span class="label-text">ชื่อทัวร์ (ภาษาอังกฤษ)</span></label>
            <input v-model="form.title_en" type="text" class="input input-bordered" />
          </div>

          <div class="grid grid-cols-2 gap-4">
            <div class="form-control">
              <label class="label"><span class="label-text">สถานที่ *</span></label>
              <input v-model="form.location" type="text" class="input input-bordered" placeholder="เช่น ภูเก็ต, ญี่ปุ่น" required />
            </div>
            <div class="form-control">
              <label class="label"><span class="label-text">ประเภท *</span></label>
              <select v-model="form.category" class="select select-bordered">
                <option value="nature">ธรรมชาติ</option>
                <option value="culture">วัฒนธรรม</option>
                <option value="adventure">ผจญภัย</option>
                <option value="family">ครอบครัว</option>
                <option value="luxury">ลักซ์ชูรี่</option>
                <option value="cruise">ล่องเรือ</option>
                <option value="other">อื่น ๆ</option>
              </select>
            </div>
          </div>

          <div class="grid grid-cols-2 gap-4">
            <div class="form-control">
              <label class="label"><span class="label-text">จำนวนวัน *</span></label>
              <input v-model.number="form.duration_days" type="number" min="1" class="input input-bordered" required />
            </div>
            <div class="form-control">
              <label class="label"><span class="label-text">จำนวนคืน</span></label>
              <input v-model.number="form.duration_nights" type="number" min="0" class="input input-bordered" />
            </div>
          </div>
        </div>
      </div>

      <!-- ══ Images ══════════════════════════════════════════ -->
      <div class="card bg-base-100 shadow-sm">
        <div class="card-body gap-5">
          <h2 class="card-title text-base">รูปภาพ</h2>
          <p class="text-xs text-base-content/50 -mt-3">รูปจะถูกอัปโหลดไปยัง Cloudinary เมื่อกดบันทึกเท่านั้น</p>

          <!-- Cover + Profile -->
          <div class="grid grid-cols-2 gap-4">

            <!-- Cover Image -->
            <div>
              <div class="label pb-1"><span class="label-text font-medium">รูป Cover</span><span class="label-text-alt text-base-content/40">ขนาดแนะนำ 1200×630</span></div>
              <div class="relative">
                <label class="cursor-pointer block">
                  <input type="file" accept="image/*" class="hidden" @change="onCoverSelect" />
                  <img
                    v-if="coverPreview"
                    :src="coverPreview"
                    class="w-full h-36 object-cover rounded-lg border border-base-300"
                  />
                  <div
                    v-else
                    class="w-full h-36 rounded-lg border-2 border-dashed border-base-300 flex flex-col items-center justify-center gap-1 hover:border-primary transition-colors"
                  >
                    <span class="text-2xl opacity-30">🖼</span>
                    <span class="text-xs text-base-content/40">คลิกเพื่อเลือกรูป</span>
                  </div>
                </label>
                <button
                  v-if="coverPreview"
                  type="button"
                  class="absolute top-1.5 right-1.5 btn btn-circle btn-xs btn-error opacity-80"
                  @click="removeCover"
                >✕</button>
                <div
                  v-if="pendingCover"
                  class="absolute bottom-1.5 left-1.5 badge badge-warning badge-sm"
                >รอบันทึก</div>
              </div>
            </div>

            <!-- Profile Image -->
            <div>
              <div class="label pb-1"><span class="label-text font-medium">รูป Profile</span><span class="label-text-alt text-base-content/40">ขนาดแนะนำ 400×400</span></div>
              <div class="relative">
                <label class="cursor-pointer block">
                  <input type="file" accept="image/*" class="hidden" @change="onProfileSelect" />
                  <img
                    v-if="profilePreview"
                    :src="profilePreview"
                    class="w-full h-36 object-cover rounded-lg border border-base-300"
                  />
                  <div
                    v-else
                    class="w-full h-36 rounded-lg border-2 border-dashed border-base-300 flex flex-col items-center justify-center gap-1 hover:border-primary transition-colors"
                  >
                    <span class="text-2xl opacity-30">👤</span>
                    <span class="text-xs text-base-content/40">คลิกเพื่อเลือกรูป</span>
                  </div>
                </label>
                <button
                  v-if="profilePreview"
                  type="button"
                  class="absolute top-1.5 right-1.5 btn btn-circle btn-xs btn-error opacity-80"
                  @click="removeProfile"
                >✕</button>
                <div
                  v-if="pendingProfile"
                  class="absolute bottom-1.5 left-1.5 badge badge-warning badge-sm"
                >รอบันทึก</div>
              </div>
            </div>
          </div>

          <!-- Gallery -->
          <div>
            <div class="label pb-1">
              <span class="label-text font-medium">Gallery</span>
              <span class="label-text-alt" :class="galleryFull ? 'text-error' : 'text-base-content/40'">
                {{ galleryCount }}
              </span>
            </div>

            <div class="grid grid-cols-5 gap-2">
              <!-- Gallery items -->
              <div
                v-for="(item, i) in galleryItems"
                :key="i"
                class="relative aspect-square"
              >
                <img
                  :src="item.url"
                  class="w-full h-full object-cover rounded-lg border border-base-300"
                />
                <button
                  type="button"
                  class="absolute top-0.5 right-0.5 btn btn-circle btn-xs btn-error opacity-80"
                  @click="removeGalleryItem(i)"
                >✕</button>
                <div
                  v-if="item.isNew"
                  class="absolute bottom-0 inset-x-0 bg-warning/80 text-warning-content text-xs text-center py-0.5 rounded-b-lg"
                >ใหม่</div>
              </div>

              <!-- Add button -->
              <label
                v-if="!galleryFull"
                class="aspect-square cursor-pointer"
              >
                <input
                  type="file"
                  accept="image/*"
                  multiple
                  class="hidden"
                  @change="onGallerySelect"
                />
                <div class="w-full h-full rounded-lg border-2 border-dashed border-base-300 flex flex-col items-center justify-center gap-1 hover:border-primary transition-colors">
                  <span class="text-xl text-base-content/30">+</span>
                  <span class="text-xs text-base-content/30">เพิ่มรูป</span>
                </div>
              </label>
            </div>

            <p v-if="galleryFull" class="text-xs text-error mt-1">
              ครบ 5 รูปแล้ว — ลบรูปเก่าก่อนเพิ่มใหม่
            </p>
          </div>
        </div>
      </div>

      <!-- ══ Description ═════════════════════════════════════ -->
      <div class="card bg-base-100 shadow-sm">
        <div class="card-body gap-4">
          <h2 class="card-title text-base">รายละเอียด</h2>

          <div class="form-control">
            <label class="label"><span class="label-text">คำอธิบาย (ภาษาไทย)</span></label>
            <textarea v-model="form.description_th" class="textarea textarea-bordered" rows="4" />
          </div>

          <div class="form-control">
            <label class="label">
              <span class="label-text">Description (English)</span>
              <span class="label-text-alt text-base-content/40">สำหรับ customer web ภาษาอังกฤษ</span>
            </label>
            <textarea
              v-model="form.description_en"
              class="textarea textarea-bordered"
              rows="4"
              placeholder="Tour description in English..."
            />
          </div>

          <div class="form-control">
            <label class="label"><span class="label-text">Highlights</span></label>
            <textarea
              v-model="form.highlights"
              class="textarea textarea-bordered"
              rows="3"
              placeholder="จุดเด่นของทัวร์..."
            />
          </div>
        </div>
      </div>

      <!-- ══ Conditions ══════════════════════════════════════ -->
      <div class="card bg-base-100 shadow-sm">
        <div class="card-body gap-4">
          <h2 class="card-title text-base">เงื่อนไข & สถานะ</h2>

          <div class="grid grid-cols-2 gap-4">
            <div class="form-control">
              <label class="label"><span class="label-text">อายุขั้นต่ำ (ปี)</span></label>
              <input v-model.number="form.min_age" type="number" min="0" class="input input-bordered" placeholder="-" />
            </div>
            <div class="form-control">
              <label class="label"><span class="label-text">อายุสูงสุด (ปี)</span></label>
              <input v-model.number="form.max_age" type="number" min="0" class="input input-bordered" placeholder="-" />
            </div>
          </div>

          <div class="form-control">
            <label class="label cursor-pointer justify-start gap-3">
              <input v-model="form.is_active" type="checkbox" class="toggle toggle-success" />
              <span class="label-text">เปิดใช้งาน</span>
            </label>
          </div>
        </div>
      </div>

      <!-- ══ Actions ═════════════════════════════════════════ -->
      <div class="flex gap-3 justify-end">
        <button type="button" class="btn btn-ghost" @click="router.back()">ยกเลิก</button>
        <button
          type="submit"
          class="btn btn-primary"
          :class="{ loading: saving }"
          :disabled="saving"
        >
          {{ saving ? (uploading ? 'กำลังอัปโหลด...' : 'กำลังบันทึก...') : (isEdit ? 'บันทึกการแก้ไข' : 'เพิ่มทัวร์') }}
        </button>
      </div>

    </form>
  </div>
</template>
