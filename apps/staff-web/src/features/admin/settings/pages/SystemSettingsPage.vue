<script setup lang="ts">
// ============================================================
// SystemSettingsPage.vue — หน้าตั้งค่าระบบ (4 Tabs)
// Phase D-9 | Admin Module — Tour Booking System
//
// Route: /admin/settings  (name: 'admin-settings')
// Tabs: บริษัท | การเงิน | การจอง | การแจ้งเตือน
// ============================================================

import { ref, reactive, watch, onMounted } from 'vue'
import { useSettings }    from '../composables/useSettings'
import { useCloudinary }  from '@/composables/useCloudinary'

const { settings, saving, loading, toast, saveSection, init } = useSettings()
const { uploading: logoUploading, error: logoError, uploadImage } = useCloudinary()

onMounted(() => init())

// ── Active Tab ────────────────────────────────────────────
type Tab = 'company' | 'finance' | 'booking' | 'notify' | 'social'
const activeTab = ref<Tab>('company')

// ── Local form state (edit locally → save on button click) ──
const company = reactive({
  company_name:     '',
  company_name_en:  '',
  company_tax_id:   '',
  company_address:  '',
  company_phone:    '',
  company_email:    '',
  company_website:  '',
  company_logo_url: '',
})

// Logo upload state
const logoFile    = ref<File | null>(null)
const logoPreview = ref<string>('')   // Object URL สำหรับแสดง preview

const finance = reactive({
  vat_percent: 7,
  wht_percent: 3,
  currency:    'THB',
})

const booking = reactive({
  timezone:             'Asia/Bangkok',
  booking_expire_hours: 24,
  slip_expire_hours:    2,
  seat_deadline_hours:  24,
  auto_assign_seats:    true,
})

const notify = reactive({
  notify_before_days:  3,
  payment_remind_days_str: '7,3',  // แปลง array → string สำหรับ input
})

const social = reactive({
  social_line:      '',
  social_facebook:  '',
  social_tiktok:    '',
  social_instagram: '',
})

// Sync local state เมื่อ settings โหลดเสร็จ
watch(settings, (s) => {
  if (!s) return
  Object.assign(company, {
    company_name:     s.company_name     ?? '',
    company_name_en:  s.company_name_en  ?? '',
    company_tax_id:   s.company_tax_id   ?? '',
    company_address:  s.company_address  ?? '',
    company_phone:    s.company_phone    ?? '',
    company_email:    s.company_email    ?? '',
    company_website:  s.company_website  ?? '',
    company_logo_url: s.company_logo_url ?? '',
  })
  // ถ้ามี logo อยู่แล้วให้ใช้เป็น preview
  if (s.company_logo_url) logoPreview.value = s.company_logo_url
  Object.assign(finance, {
    vat_percent: s.vat_percent ?? 7,
    wht_percent: s.wht_percent ?? 3,
    currency:    s.currency    ?? 'THB',
  })
  Object.assign(booking, {
    timezone:             s.timezone             ?? 'Asia/Bangkok',
    booking_expire_hours: s.booking_expire_hours ?? 24,
    slip_expire_hours:    s.slip_expire_hours    ?? 2,
    seat_deadline_hours:  s.seat_deadline_hours  ?? 24,
    auto_assign_seats:    s.auto_assign_seats    ?? true,
  })
  notify.notify_before_days       = s.notify_before_days  ?? 3
  notify.payment_remind_days_str  = (s.payment_remind_days ?? [7, 3]).join(',')
  Object.assign(social, {
    social_line:      s.social_line      ?? '',
    social_facebook:  s.social_facebook  ?? '',
    social_tiktok:    s.social_tiktok    ?? '',
    social_instagram: s.social_instagram ?? '',
  })
}, { immediate: true })

// ── Logo handlers ─────────────────────────────────────────
function onLogoSelect(e: Event) {
  const file = (e.target as HTMLInputElement).files?.[0]
  if (!file) return
  // ล้าง Object URL เก่า
  if (logoPreview.value && logoPreview.value.startsWith('blob:'))
    URL.revokeObjectURL(logoPreview.value)
  logoFile.value    = file
  logoPreview.value = URL.createObjectURL(file)
}

function onLogoDrop(e: DragEvent) {
  e.preventDefault()
  const file = e.dataTransfer?.files?.[0]
  if (!file || !file.type.startsWith('image/')) return
  if (logoPreview.value && logoPreview.value.startsWith('blob:'))
    URL.revokeObjectURL(logoPreview.value)
  logoFile.value    = file
  logoPreview.value = URL.createObjectURL(file)
}

function clearLogo() {
  if (logoPreview.value && logoPreview.value.startsWith('blob:'))
    URL.revokeObjectURL(logoPreview.value)
  logoFile.value            = null
  logoPreview.value         = ''
  company.company_logo_url  = ''
}

// ── Save handlers ─────────────────────────────────────────
async function saveCompany() {
  // ถ้ามีไฟล์ใหม่ → อัปโหลด Cloudinary ก่อน แล้วเอา URL มาเซฟ
  if (logoFile.value) {
    const result = await uploadImage(logoFile.value, 'marda/logos')
    if (!result) return   // logoError จะมีข้อความแล้ว
    company.company_logo_url = result.secure_url
    logoFile.value = null  // reset ไฟล์หลัง upload
  }
  await saveSection({ ...company })
}

async function saveFinance() {
  await saveSection({
    vat_percent: Number(finance.vat_percent),
    wht_percent: Number(finance.wht_percent),
    currency:    finance.currency,
  })
}

async function saveBooking() {
  await saveSection({
    timezone:             booking.timezone,
    booking_expire_hours: Number(booking.booking_expire_hours),
    slip_expire_hours:    Number(booking.slip_expire_hours),
    seat_deadline_hours:  Number(booking.seat_deadline_hours),
    auto_assign_seats:    booking.auto_assign_seats,
  })
}

async function saveNotify() {
  // แปลง "7,3" → [7, 3]
  const days = notify.payment_remind_days_str
    .split(',')
    .map(s => parseInt(s.trim()))
    .filter(n => !isNaN(n) && n > 0)

  await saveSection({
    notify_before_days:  Number(notify.notify_before_days),
    payment_remind_days: days,
  })
}

async function saveSocial() {
  await saveSection({ ...social })
}

const CURRENCY_OPTIONS = ['THB', 'USD', 'EUR', 'JPY', 'SGD']
const TIMEZONE_OPTIONS = [
  'Asia/Bangkok',
  'Asia/Singapore',
  'Asia/Tokyo',
  'Asia/Seoul',
  'UTC',
]
</script>

<template>
  <div class="p-4 md:p-6 max-w-3xl mx-auto space-y-5">

    <!-- Header -->
    <div>
      <h1 class="text-xl font-bold">ตั้งค่าระบบ</h1>
      <p class="text-sm text-base-content/50 mt-0.5">กำหนดค่าพื้นฐานของระบบทัวร์</p>
    </div>

    <!-- Loading -->
    <div v-if="loading" class="card bg-base-100 border border-base-200 p-6 space-y-3">
      <div v-for="i in 6" :key="i" class="skeleton h-10 w-full" />
    </div>

    <template v-else>
      <!-- Tabs -->
      <div class="tabs tabs-boxed">
        <button class="tab" :class="{ 'tab-active': activeTab === 'company'  }" @click="activeTab = 'company'">บริษัท</button>
        <button class="tab" :class="{ 'tab-active': activeTab === 'finance'  }" @click="activeTab = 'finance'">การเงิน</button>
        <button class="tab" :class="{ 'tab-active': activeTab === 'booking'  }" @click="activeTab = 'booking'">การจอง</button>
        <button class="tab" :class="{ 'tab-active': activeTab === 'notify'   }" @click="activeTab = 'notify'">การแจ้งเตือน</button>
        <button class="tab" :class="{ 'tab-active': activeTab === 'social'   }" @click="activeTab = 'social'">Social Media</button>
      </div>

      <!-- ── Tab: บริษัท ────────────────────────────────── -->
      <div v-if="activeTab === 'company'" class="card bg-base-100 border border-base-200">
        <div class="card-body gap-4">
          <h2 class="card-title text-base">ข้อมูลบริษัท</h2>

          <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
            <div class="form-control sm:col-span-2">
              <label class="label"><span class="label-text font-medium">ชื่อบริษัท (ภาษาไทย)</span></label>
              <input v-model="company.company_name" type="text" class="input input-bordered" placeholder="Marda Tour" />
            </div>
            <div class="form-control sm:col-span-2">
              <label class="label"><span class="label-text font-medium">ชื่อบริษัท (ภาษาอังกฤษ)</span></label>
              <input v-model="company.company_name_en" type="text" class="input input-bordered" placeholder="Marda Tour Co., Ltd." />
            </div>
            <div class="form-control">
              <label class="label"><span class="label-text font-medium">เลขผู้เสียภาษี (13 หลัก)</span></label>
              <input v-model="company.company_tax_id" type="text" class="input input-bordered" maxlength="13" placeholder="0000000000000" />
            </div>
            <div class="form-control">
              <label class="label"><span class="label-text font-medium">เบอร์โทรบริษัท</span></label>
              <input v-model="company.company_phone" type="tel" class="input input-bordered" placeholder="02-000-0000" />
            </div>
            <div class="form-control">
              <label class="label"><span class="label-text font-medium">Email</span></label>
              <input v-model="company.company_email" type="email" class="input input-bordered" placeholder="info@mardatour.com" />
            </div>
            <div class="form-control">
              <label class="label"><span class="label-text font-medium">เว็บไซต์</span></label>
              <input v-model="company.company_website" type="url" class="input input-bordered" placeholder="https://mardatour.com" />
            </div>
            <div class="form-control sm:col-span-2">
              <label class="label"><span class="label-text font-medium">ที่อยู่บริษัท</span></label>
              <textarea v-model="company.company_address" class="textarea textarea-bordered" rows="2" placeholder="ที่อยู่บริษัท" />
            </div>
          </div>

          <!-- ── Logo Upload ─────────────────────────────────── -->
          <div class="divider text-xs text-base-content/30">โลโก้บริษัท</div>

          <div class="flex flex-col sm:flex-row gap-5 items-start">

            <!-- Preview -->
            <div class="shrink-0">
              <div
                class="w-28 h-28 rounded-2xl border-2 border-dashed border-base-300 flex items-center justify-center overflow-hidden bg-base-200 relative"
                :class="{ 'border-primary': logoPreview }"
              >
                <img v-if="logoPreview" :src="logoPreview" alt="logo preview" class="w-full h-full object-contain p-2" />
                <span v-else class="text-base-content/30 text-3xl">🖼</span>

                <!-- remove button -->
                <button
                  v-if="logoPreview"
                  type="button"
                  class="absolute top-1 right-1 btn btn-circle btn-xs btn-error opacity-80"
                  @click="clearLogo"
                >✕</button>
              </div>
              <p v-if="company.company_logo_url && !logoFile" class="text-xs text-base-content/40 mt-1 text-center">โลโก้ปัจจุบัน</p>
              <p v-if="logoFile" class="text-xs text-primary mt-1 text-center">รอบันทึก...</p>
            </div>

            <!-- Drop Zone -->
            <div class="grow">
              <label
                class="block w-full border-2 border-dashed border-base-300 rounded-2xl p-5 cursor-pointer text-center hover:border-primary hover:bg-primary/5 transition"
                @dragover.prevent
                @drop="onLogoDrop"
              >
                <input type="file" accept="image/*" class="hidden" @change="onLogoSelect" />
                <div class="text-3xl mb-1">📁</div>
                <p class="text-sm font-medium text-base-content/70">คลิกเพื่อเลือกไฟล์ หรือลาก & วาง</p>
                <p class="text-xs text-base-content/40 mt-0.5">PNG, JPG, SVG, WEBP — แนะนำ 512×512 px ขึ้นไป</p>
              </label>

              <!-- Cloudinary error -->
              <div v-if="logoError" class="alert alert-error mt-2 py-2 text-sm">
                <span>{{ logoError }}</span>
              </div>

              <!-- current URL field (editable) -->
              <div v-if="company.company_logo_url" class="mt-3">
                <label class="label py-0"><span class="label-text-alt text-base-content/40">URL โลโก้ปัจจุบัน</span></label>
                <input v-model="company.company_logo_url" type="url" class="input input-bordered input-sm w-full font-mono text-xs" readonly />
              </div>
            </div>
          </div>

          <div class="flex justify-end mt-2">
            <button
              class="btn btn-primary"
              :class="{ loading: saving || logoUploading }"
              :disabled="saving || logoUploading"
              @click="saveCompany"
            >
              <span v-if="logoUploading">กำลังอัปโหลดโลโก้...</span>
              <span v-else-if="saving">กำลังบันทึก...</span>
              <span v-else>บันทึกข้อมูลบริษัท</span>
            </button>
          </div>
        </div>
      </div>

      <!-- ── Tab: การเงิน ──────────────────────────────── -->
      <div v-if="activeTab === 'finance'" class="card bg-base-100 border border-base-200">
        <div class="card-body gap-4">
          <h2 class="card-title text-base">การเงิน</h2>

          <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
            <div class="form-control">
              <label class="label">
                <span class="label-text font-medium">VAT (%)</span>
                <span class="label-text-alt text-base-content/40">ภาษีมูลค่าเพิ่ม</span>
              </label>
              <input v-model.number="finance.vat_percent" type="number" min="0" max="30" step="0.5" class="input input-bordered" />
            </div>
            <div class="form-control">
              <label class="label">
                <span class="label-text font-medium">WHT (%)</span>
                <span class="label-text-alt text-base-content/40">ภาษีหัก ณ ที่จ่าย</span>
              </label>
              <input v-model.number="finance.wht_percent" type="number" min="0" max="30" step="0.5" class="input input-bordered" />
            </div>
            <div class="form-control">
              <label class="label"><span class="label-text font-medium">สกุลเงินหลัก</span></label>
              <select v-model="finance.currency" class="select select-bordered">
                <option v-for="c in CURRENCY_OPTIONS" :key="c" :value="c">{{ c }}</option>
              </select>
            </div>
          </div>

          <div class="flex justify-end mt-2">
            <button class="btn btn-primary" :class="{ loading: saving }" :disabled="saving" @click="saveFinance">
              บันทึกการเงิน
            </button>
          </div>
        </div>
      </div>

      <!-- ── Tab: การจอง ───────────────────────────────── -->
      <div v-if="activeTab === 'booking'" class="card bg-base-100 border border-base-200">
        <div class="card-body gap-4">
          <h2 class="card-title text-base">การจองและระบบ</h2>

          <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
            <div class="form-control sm:col-span-2">
              <label class="label"><span class="label-text font-medium">Timezone</span></label>
              <select v-model="booking.timezone" class="select select-bordered">
                <option v-for="tz in TIMEZONE_OPTIONS" :key="tz" :value="tz">{{ tz }}</option>
              </select>
            </div>
            <div class="form-control">
              <label class="label">
                <span class="label-text font-medium">Pending booking หมดอายุ (ชั่วโมง)</span>
              </label>
              <input v-model.number="booking.booking_expire_hours" type="number" min="1" max="168" class="input input-bordered" />
            </div>
            <div class="form-control">
              <label class="label">
                <span class="label-text font-medium">สลิปรอตรวจ หมดอายุ (ชั่วโมง)</span>
              </label>
              <input v-model.number="booking.slip_expire_hours" type="number" min="1" max="72" class="input input-bordered" />
            </div>
            <div class="form-control">
              <label class="label">
                <span class="label-text font-medium">ปิดเลือกที่นั่ง ก่อนเดินทาง (ชั่วโมง)</span>
              </label>
              <input v-model.number="booking.seat_deadline_hours" type="number" min="1" max="168" class="input input-bordered" />
            </div>
            <div class="form-control">
              <label class="label cursor-pointer justify-start gap-3">
                <input v-model="booking.auto_assign_seats" type="checkbox" class="toggle toggle-primary toggle-sm" />
                <span class="label-text font-medium">Auto-assign seats เมื่อเกิน deadline</span>
              </label>
            </div>
          </div>

          <div class="flex justify-end mt-2">
            <button class="btn btn-primary" :class="{ loading: saving }" :disabled="saving" @click="saveBooking">
              บันทึกการจอง
            </button>
          </div>
        </div>
      </div>

      <!-- ── Tab: การแจ้งเตือน ─────────────────────────── -->
      <div v-if="activeTab === 'notify'" class="card bg-base-100 border border-base-200">
        <div class="card-body gap-4">
          <h2 class="card-title text-base">การแจ้งเตือน</h2>

          <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
            <div class="form-control">
              <label class="label">
                <span class="label-text font-medium">แจ้งเตือนลูกค้าก่อนเดินทาง (วัน)</span>
              </label>
              <input v-model.number="notify.notify_before_days" type="number" min="0" max="30" class="input input-bordered" />
            </div>
            <div class="form-control">
              <label class="label">
                <span class="label-text font-medium">เตือน payment deadline ล่วงหน้า</span>
                <span class="label-text-alt text-base-content/40">คั่นด้วย comma เช่น 7,3</span>
              </label>
              <input
                v-model="notify.payment_remind_days_str"
                type="text"
                class="input input-bordered"
                placeholder="7,3"
              />
              <label class="label">
                <span class="label-text-alt text-base-content/40">แจ้งเตือน {{ notify.payment_remind_days_str }} วันก่อนหมดเขต</span>
              </label>
            </div>
          </div>

          <div class="flex justify-end mt-2">
            <button class="btn btn-primary" :class="{ loading: saving }" :disabled="saving" @click="saveNotify">
              บันทึกการแจ้งเตือน
            </button>
          </div>
        </div>
      </div>
    </template>

      <!-- ── Tab: Social Media ─────────────────────────── -->
      <div v-if="activeTab === 'social'" class="card bg-base-100 border border-base-200">
        <div class="card-body gap-4">
          <h2 class="card-title text-base">ช่องทาง Social Media</h2>
          <p class="text-sm text-base-content/50 -mt-2">ลิงก์ที่ใช้แสดงบนเว็บไซต์และเอกสารต่างๆ</p>

          <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">

            <!-- LINE -->
            <div class="form-control">
              <label class="label">
                <span class="label-text font-medium flex items-center gap-2">
                  <svg class="w-4 h-4 fill-[#06C755]" viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg">
                    <path d="M12 2C6.477 2 2 6.09 2 11.139c0 2.534 1.137 4.81 2.965 6.457L4.2 21.08a.5.5 0 0 0 .683.575l4.066-1.896A11.03 11.03 0 0 0 12 20.278c5.523 0 10-4.09 10-9.139C22 6.09 17.523 2 12 2zm-3.5 12.5h-1a.5.5 0 0 1-.5-.5V9.5a.5.5 0 0 1 .5-.5h1a.5.5 0 0 1 .5.5V14a.5.5 0 0 1-.5.5zm7.5 0h-1.25l-2.5-3.25V14a.5.5 0 0 1-.5.5h-1a.5.5 0 0 1-.5-.5V9.5a.5.5 0 0 1 .5-.5h1.25L14.5 12.3V9.5a.5.5 0 0 1 .5-.5h1a.5.5 0 0 1 .5.5V14a.5.5 0 0 1-.5.5z"/>
                  </svg>
                  LINE Official Account
                </span>
                <span class="label-text-alt text-base-content/40">เช่น @mardatour</span>
              </label>
              <div class="input input-bordered flex items-center gap-2 pr-0">
                <span class="text-base-content/40 text-sm shrink-0">@</span>
                <input
                  v-model="social.social_line"
                  type="text"
                  class="grow border-none outline-none bg-transparent"
                  placeholder="mardatour"
                  @input="social.social_line = social.social_line.replace(/^@/, '')"
                />
              </div>
            </div>

            <!-- Facebook -->
            <div class="form-control">
              <label class="label">
                <span class="label-text font-medium flex items-center gap-2">
                  <svg class="w-4 h-4 fill-[#1877F2]" viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg">
                    <path d="M24 12.073C24 5.404 18.627 0 12 0S0 5.404 0 12.073c0 6.027 4.388 11.023 10.125 11.927v-8.437H7.078v-3.49h3.047V9.41c0-3.025 1.792-4.697 4.532-4.697 1.313 0 2.686.235 2.686.235v2.97h-1.513c-1.491 0-1.956.93-1.956 1.884v2.25h3.328l-.532 3.49h-2.796v8.437C19.612 23.096 24 18.1 24 12.073z"/>
                  </svg>
                  Facebook
                </span>
                <span class="label-text-alt text-base-content/40">username หรือ Page name</span>
              </label>
              <div class="input input-bordered flex items-center gap-2 pr-0">
                <span class="text-base-content/40 text-sm shrink-0 whitespace-nowrap">fb.com/</span>
                <input
                  v-model="social.social_facebook"
                  type="text"
                  class="grow border-none outline-none bg-transparent"
                  placeholder="mardatour"
                />
              </div>
            </div>

            <!-- TikTok -->
            <div class="form-control">
              <label class="label">
                <span class="label-text font-medium flex items-center gap-2">
                  <svg class="w-4 h-4" viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg">
                    <path d="M19.59 6.69a4.83 4.83 0 0 1-3.77-4.25V2h-3.45v13.67a2.89 2.89 0 0 1-2.88 2.5 2.89 2.89 0 0 1-2.89-2.89 2.89 2.89 0 0 1 2.89-2.89c.28 0 .54.04.79.1V9.01a6.35 6.35 0 0 0-.79-.05 6.34 6.34 0 0 0-6.34 6.34 6.34 6.34 0 0 0 6.34 6.34 6.34 6.34 0 0 0 6.33-6.34V8.73a8.18 8.18 0 0 0 4.78 1.52V6.79a4.85 4.85 0 0 1-1.01-.1z"/>
                  </svg>
                  TikTok
                </span>
                <span class="label-text-alt text-base-content/40">เช่น @mardatour</span>
              </label>
              <div class="input input-bordered flex items-center gap-2 pr-0">
                <span class="text-base-content/40 text-sm shrink-0">@</span>
                <input
                  v-model="social.social_tiktok"
                  type="text"
                  class="grow border-none outline-none bg-transparent"
                  placeholder="mardatour"
                  @input="social.social_tiktok = social.social_tiktok.replace(/^@/, '')"
                />
              </div>
            </div>

            <!-- Instagram -->
            <div class="form-control">
              <label class="label">
                <span class="label-text font-medium flex items-center gap-2">
                  <svg class="w-4 h-4" viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg">
                    <defs>
                      <linearGradient id="ig-grad" x1="0%" y1="100%" x2="100%" y2="0%">
                        <stop offset="0%" style="stop-color:#f09433"/>
                        <stop offset="25%" style="stop-color:#e6683c"/>
                        <stop offset="50%" style="stop-color:#dc2743"/>
                        <stop offset="75%" style="stop-color:#cc2366"/>
                        <stop offset="100%" style="stop-color:#bc1888"/>
                      </linearGradient>
                    </defs>
                    <path fill="url(#ig-grad)" d="M12 2.163c3.204 0 3.584.012 4.85.07 3.252.148 4.771 1.691 4.919 4.919.058 1.265.069 1.645.069 4.849 0 3.205-.012 3.584-.069 4.849-.149 3.225-1.664 4.771-4.919 4.919-1.266.058-1.644.07-4.85.07-3.204 0-3.584-.012-4.849-.07-3.26-.149-4.771-1.699-4.919-4.92-.058-1.265-.07-1.644-.07-4.849 0-3.204.013-3.583.07-4.849.149-3.227 1.664-4.771 4.919-4.919 1.266-.057 1.645-.069 4.849-.069zm0-2.163c-3.259 0-3.667.014-4.947.072-4.358.2-6.78 2.618-6.98 6.98-.059 1.281-.073 1.689-.073 4.948 0 3.259.014 3.668.072 4.948.2 4.358 2.618 6.78 6.98 6.98 1.281.058 1.689.072 4.948.072 3.259 0 3.668-.014 4.948-.072 4.354-.2 6.782-2.618 6.979-6.98.059-1.28.073-1.689.073-4.948 0-3.259-.014-3.667-.072-4.947-.196-4.354-2.617-6.78-6.979-6.98-1.281-.059-1.69-.073-4.949-.073zm0 5.838a6.162 6.162 0 1 0 0 12.324 6.162 6.162 0 0 0 0-12.324zM12 16a4 4 0 1 1 0-8 4 4 0 0 1 0 8zm6.406-11.845a1.44 1.44 0 1 0 0 2.881 1.44 1.44 0 0 0 0-2.881z"/>
                  </svg>
                  Instagram
                </span>
                <span class="label-text-alt text-base-content/40">เช่น @mardatour</span>
              </label>
              <div class="input input-bordered flex items-center gap-2 pr-0">
                <span class="text-base-content/40 text-sm shrink-0">@</span>
                <input
                  v-model="social.social_instagram"
                  type="text"
                  class="grow border-none outline-none bg-transparent"
                  placeholder="mardatour"
                  @input="social.social_instagram = social.social_instagram.replace(/^@/, '')"
                />
              </div>
            </div>

          </div>

          <!-- Preview links -->
          <div class="bg-base-200/50 rounded-xl p-4 text-sm space-y-1.5">
            <p class="font-medium text-base-content/60 text-xs uppercase tracking-wide mb-2">ตัวอย่าง URL</p>
            <p v-if="social.social_line">
              <span class="text-base-content/40 w-24 inline-block">LINE:</span>
              <a :href="`https://line.me/R/ti/p/%40${social.social_line}`" target="_blank" class="link link-primary">
                line.me/R/ti/p/@{{ social.social_line }}
              </a>
            </p>
            <p v-if="social.social_facebook">
              <span class="text-base-content/40 w-24 inline-block">Facebook:</span>
              <a :href="`https://facebook.com/${social.social_facebook}`" target="_blank" class="link link-primary">
                facebook.com/{{ social.social_facebook }}
              </a>
            </p>
            <p v-if="social.social_tiktok">
              <span class="text-base-content/40 w-24 inline-block">TikTok:</span>
              <a :href="`https://tiktok.com/@${social.social_tiktok}`" target="_blank" class="link link-primary">
                tiktok.com/@{{ social.social_tiktok }}
              </a>
            </p>
            <p v-if="social.social_instagram">
              <span class="text-base-content/40 w-24 inline-block">Instagram:</span>
              <a :href="`https://instagram.com/${social.social_instagram}`" target="_blank" class="link link-primary">
                instagram.com/{{ social.social_instagram }}
              </a>
            </p>
            <p v-if="!social.social_line && !social.social_facebook && !social.social_tiktok && !social.social_instagram"
               class="text-base-content/30 italic">กรอกข้อมูลด้านบนเพื่อดูตัวอย่าง URL</p>
          </div>

          <div class="flex justify-end mt-2">
            <button class="btn btn-primary" :class="{ loading: saving }" :disabled="saving" @click="saveSocial">
              บันทึก Social Media
            </button>
          </div>
        </div>
      </div>

    <!-- Toast -->
    <div v-if="toast" class="toast toast-top toast-end z-50">
      <div class="alert shadow-lg" :class="toast.type === 'success' ? 'alert-success' : 'alert-error'">
        <span>{{ toast.message }}</span>
      </div>
    </div>

  </div>
</template>
