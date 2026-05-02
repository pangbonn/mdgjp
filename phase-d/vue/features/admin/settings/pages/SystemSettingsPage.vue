<script setup lang="ts">
// ============================================================
// SystemSettingsPage.vue — หน้าตั้งค่าระบบ (4 Tabs)
// Phase D-9 | Admin Module — Tour Booking System
//
// Route: /admin/settings  (name: 'admin-settings')
// Tabs: บริษัท | การเงิน | การจอง | การแจ้งเตือน
// ============================================================

import { ref, reactive, watch, onMounted } from 'vue'
import { useSettings } from '../composables/useSettings'

const { settings, saving, loading, toast, saveSection, init } = useSettings()

onMounted(() => init())

// ── Active Tab ────────────────────────────────────────────
type Tab = 'company' | 'finance' | 'booking' | 'notify'
const activeTab = ref<Tab>('company')

// ── Local form state (edit locally → save on button click) ──
const company = reactive({
  company_name:    '',
  company_name_en: '',
  company_tax_id:  '',
  company_address: '',
  company_phone:   '',
  company_email:   '',
  company_website: '',
})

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

// Sync local state เมื่อ settings โหลดเสร็จ
watch(settings, (s) => {
  if (!s) return
  Object.assign(company, {
    company_name:    s.company_name    ?? '',
    company_name_en: s.company_name_en ?? '',
    company_tax_id:  s.company_tax_id  ?? '',
    company_address: s.company_address ?? '',
    company_phone:   s.company_phone   ?? '',
    company_email:   s.company_email   ?? '',
    company_website: s.company_website ?? '',
  })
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
}, { immediate: true })

// ── Save handlers ─────────────────────────────────────────
async function saveCompany() {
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

          <div class="flex justify-end mt-2">
            <button class="btn btn-primary" :class="{ loading: saving }" :disabled="saving" @click="saveCompany">
              บันทึกข้อมูลบริษัท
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

    <!-- Toast -->
    <div v-if="toast" class="toast toast-top toast-end z-50">
      <div class="alert shadow-lg" :class="toast.type === 'success' ? 'alert-success' : 'alert-error'">
        <span>{{ toast.message }}</span>
      </div>
    </div>

  </div>
</template>
