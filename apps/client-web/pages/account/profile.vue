<template>
  <div class="min-h-screen bg-background-light">

    <!-- ─── Page header ──────────────────────────────────────────────────── -->
    <div class="bg-forest text-white py-8 px-4">
      <div class="max-w-5xl mx-auto">
        <h1 class="text-2xl font-bold">บัญชีของฉัน</h1>
        <p class="text-white/60 text-sm mt-0.5">จัดการข้อมูลส่วนตัวและการจอง</p>
      </div>
    </div>

    <!-- ─── Content ─────────────────────────────────────────────────────── -->
    <div class="max-w-5xl mx-auto px-4 py-8 flex gap-6 items-start">

      <!-- ══ Sidebar ══════════════════════════════════════════════════════ -->
      <aside class="w-64 shrink-0 hidden md:block">

        <!-- User card -->
        <div class="bg-white rounded-2xl border border-slate-100 shadow-sm p-5 text-center mb-4">
          <!-- Avatar -->
          <div class="relative inline-block mb-3">
            <div
              v-if="profile.avatarUrl"
              class="w-20 h-20 rounded-full overflow-hidden mx-auto ring-4 ring-primary/20"
            >
              <img :src="profile.avatarUrl" :alt="profile.firstNameTh" class="w-full h-full object-cover" />
            </div>
            <div
              v-else
              class="w-20 h-20 rounded-full bg-primary/10 flex items-center justify-center mx-auto ring-4 ring-primary/20"
            >
              <User class="w-9 h-9 text-primary/60" />
            </div>
          </div>

          <p class="font-bold text-forest text-base">
            {{ profile.firstNameTh }} {{ profile.lastNameTh }}
          </p>
          <p class="text-slate-400 text-xs mt-0.5 truncate">{{ profile.email }}</p>

          <!-- Completion bar -->
          <div class="mt-4">
            <div class="flex items-center justify-between text-xs mb-1">
              <span class="text-slate-500">ข้อมูลครบ</span>
              <span class="font-bold" :class="completion >= 80 ? 'text-leaf' : 'text-earth'">{{ completion }}%</span>
            </div>
            <div class="h-2 bg-slate-100 rounded-full overflow-hidden">
              <div
                class="h-full rounded-full transition-all duration-500"
                :class="completion >= 80 ? 'bg-leaf' : 'bg-earth'"
                :style="{ width: completion + '%' }"
              />
            </div>
            <p class="text-xs text-slate-400 mt-1">{{ completionLabel }}</p>
          </div>
        </div>

        <!-- Nav -->
        <nav class="bg-white rounded-2xl border border-slate-100 shadow-sm overflow-hidden">
          <NuxtLink
            to="/account/profile"
            class="flex items-center gap-3 px-4 py-3.5 text-sm font-medium border-b border-slate-50 transition"
            :class="$route.path === '/account/profile' ? 'text-primary bg-primary/5 border-l-2 border-l-primary' : 'text-slate-600 hover:bg-mist'"
          >
            <UserCircle class="w-4 h-4" /> ข้อมูลส่วนตัว
          </NuxtLink>
          <NuxtLink
            to="/account/bookings"
            class="flex items-center gap-3 px-4 py-3.5 text-sm font-medium border-b border-slate-50 transition"
            :class="$route.path.startsWith('/account/bookings') ? 'text-primary bg-primary/5 border-l-2 border-l-primary' : 'text-slate-600 hover:bg-mist'"
          >
            <CalendarDays class="w-4 h-4" /> ประวัติการจอง
          </NuxtLink>
          <button
            class="w-full flex items-center gap-3 px-4 py-3.5 text-sm font-medium text-red-500 hover:bg-red-50 transition"
            @click="signOut"
          >
            <LogOut class="w-4 h-4" /> ออกจากระบบ
          </button>
        </nav>
      </aside>

      <!-- ══ Main form ═════════════════════════════════════════════════════ -->
      <div class="flex-1 min-w-0 space-y-5">

        <!-- Trust bar -->
        <div class="flex items-center gap-4 text-xs text-slate-400 bg-white rounded-xl border border-slate-100 px-4 py-2.5">
          <span class="flex items-center gap-1.5"><ShieldCheck class="w-3.5 h-3.5 text-leaf" /> ข้อมูลปลอดภัย</span>
          <span class="flex items-center gap-1.5"><Lock class="w-3.5 h-3.5 text-leaf" /> เข้ารหัส SSL</span>
          <span class="flex items-center gap-1.5"><Eye class="w-3.5 h-3.5 text-leaf" /> ไม่แชร์ข้อมูลกับบุคคลที่สาม</span>
        </div>

        <!-- ── Section: Personal Info ───────────────────────────────────── -->
        <div class="bg-white rounded-2xl border border-slate-100 shadow-sm overflow-hidden">
          <div class="px-5 py-4 border-b border-slate-50 flex items-center gap-2">
            <UserCircle class="w-4 h-4 text-primary" />
            <h2 class="font-bold text-forest text-sm">ข้อมูลส่วนตัว</h2>
          </div>
          <div class="p-5 grid grid-cols-1 sm:grid-cols-2 gap-4">

            <!-- Email (readonly) -->
            <div class="sm:col-span-2">
              <label class="block text-xs font-medium text-slate-500 mb-1">อีเมล (Google)</label>
              <div class="flex items-center gap-2 bg-mist rounded-xl px-4 py-2.5 text-sm text-slate-500 border border-slate-100">
                <Mail class="w-4 h-4 shrink-0 text-slate-400" />
                {{ profile.email }}
                <span class="ml-auto text-xs bg-green-100 text-green-700 px-2 py-0.5 rounded-full font-medium">ยืนยันแล้ว</span>
              </div>
            </div>

            <!-- Thai name -->
            <div>
              <label class="block text-xs font-medium text-slate-500 mb-1">ชื่อ (ภาษาไทย) <span class="text-red-400">*</span></label>
              <input
                v-model="profile.firstNameTh"
                type="text"
                placeholder="สมศักดิ์"
                class="w-full rounded-xl border border-slate-200 px-4 py-2.5 text-sm focus:outline-none focus:ring-2 focus:ring-primary/30 focus:border-primary"
              />
            </div>
            <div>
              <label class="block text-xs font-medium text-slate-500 mb-1">นามสกุล (ภาษาไทย) <span class="text-red-400">*</span></label>
              <input
                v-model="profile.lastNameTh"
                type="text"
                placeholder="มาร์ดา"
                class="w-full rounded-xl border border-slate-200 px-4 py-2.5 text-sm focus:outline-none focus:ring-2 focus:ring-primary/30 focus:border-primary"
              />
            </div>

            <!-- English name -->
            <div>
              <label class="block text-xs font-medium text-slate-500 mb-1">First Name (English) <span class="text-red-400">*</span></label>
              <input
                v-model="profile.firstNameEn"
                type="text"
                placeholder="Somsak"
                class="w-full rounded-xl border border-slate-200 px-4 py-2.5 text-sm focus:outline-none focus:ring-2 focus:ring-primary/30 focus:border-primary"
              />
            </div>
            <div>
              <label class="block text-xs font-medium text-slate-500 mb-1">Last Name (English) <span class="text-red-400">*</span></label>
              <input
                v-model="profile.lastNameEn"
                type="text"
                placeholder="Marda"
                class="w-full rounded-xl border border-slate-200 px-4 py-2.5 text-sm focus:outline-none focus:ring-2 focus:ring-primary/30 focus:border-primary"
              />
            </div>

            <!-- Phone -->
            <div>
              <label class="block text-xs font-medium text-slate-500 mb-1">เบอร์โทรศัพท์ <span class="text-red-400">*</span></label>
              <input
                v-model="profile.phone"
                type="tel"
                placeholder="08X-XXX-XXXX"
                class="w-full rounded-xl border border-slate-200 px-4 py-2.5 text-sm focus:outline-none focus:ring-2 focus:ring-primary/30 focus:border-primary"
              />
            </div>

            <!-- Date of birth -->
            <div>
              <label class="block text-xs font-medium text-slate-500 mb-1">วันเกิด</label>
              <input
                v-model="profile.dateOfBirth"
                type="date"
                class="w-full rounded-xl border border-slate-200 px-4 py-2.5 text-sm focus:outline-none focus:ring-2 focus:ring-primary/30 focus:border-primary"
              />
            </div>

            <!-- Gender -->
            <div>
              <label class="block text-xs font-medium text-slate-500 mb-1">เพศ</label>
              <select
                v-model="profile.gender"
                class="w-full rounded-xl border border-slate-200 px-4 py-2.5 text-sm focus:outline-none focus:ring-2 focus:ring-primary/30 focus:border-primary"
              >
                <option value="">-- เลือกเพศ --</option>
                <option value="male">ชาย</option>
                <option value="female">หญิง</option>
                <option value="other">อื่นๆ</option>
              </select>
            </div>

            <!-- Nationality -->
            <div>
              <label class="block text-xs font-medium text-slate-500 mb-1">สัญชาติ</label>
              <input
                v-model="profile.nationality"
                type="text"
                placeholder="ไทย"
                class="w-full rounded-xl border border-slate-200 px-4 py-2.5 text-sm focus:outline-none focus:ring-2 focus:ring-primary/30 focus:border-primary"
              />
            </div>

          </div>
        </div>

        <!-- ── Section: Document ────────────────────────────────────────── -->
        <div class="bg-white rounded-2xl border border-slate-100 shadow-sm overflow-hidden">
          <div class="px-5 py-4 border-b border-slate-50 flex items-center gap-2">
            <FileText class="w-4 h-4 text-primary" />
            <h2 class="font-bold text-forest text-sm">เอกสารยืนยันตัวตน</h2>
          </div>
          <div class="p-5 space-y-4">

            <!-- Doc type toggle -->
            <div class="flex gap-3">
              <button
                v-for="opt in docTypeOptions" :key="opt.value"
                class="flex-1 py-2.5 rounded-xl border text-sm font-medium transition"
                :class="profile.docType === opt.value
                  ? 'border-primary bg-primary text-white shadow-sm'
                  : 'border-slate-200 text-slate-600 hover:border-primary/40'"
                @click="profile.docType = opt.value"
              >
                {{ opt.label }}
              </button>
            </div>

            <!-- ID Card -->
            <div v-if="profile.docType === 'id_card'">
              <label class="block text-xs font-medium text-slate-500 mb-1">เลขบัตรประชาชน (13 หลัก)</label>
              <input
                v-model="profile.idCardNumber"
                type="text"
                maxlength="13"
                placeholder="X XXXX XXXXX XX X"
                class="w-full rounded-xl border border-slate-200 px-4 py-2.5 text-sm font-mono tracking-widest focus:outline-none focus:ring-2 focus:ring-primary/30 focus:border-primary"
              />
            </div>

            <!-- Passport -->
            <template v-else>
              <div>
                <label class="block text-xs font-medium text-slate-500 mb-1">หมายเลขหนังสือเดินทาง</label>
                <input
                  v-model="profile.passportNumber"
                  type="text"
                  placeholder="AA123456"
                  class="w-full rounded-xl border border-slate-200 px-4 py-2.5 text-sm font-mono tracking-widest focus:outline-none focus:ring-2 focus:ring-primary/30 focus:border-primary"
                />
              </div>
              <div>
                <label class="block text-xs font-medium text-slate-500 mb-1">วันหมดอายุ</label>
                <input
                  v-model="profile.passportExpiry"
                  type="date"
                  class="w-full rounded-xl border border-slate-200 px-4 py-2.5 text-sm focus:outline-none focus:ring-2 focus:ring-primary/30 focus:border-primary"
                />
              </div>
            </template>
          </div>
        </div>

        <!-- ── Section: Emergency Contact ───────────────────────────────── -->
        <div class="bg-white rounded-2xl border border-slate-100 shadow-sm overflow-hidden">
          <div class="px-5 py-4 border-b border-slate-50 flex items-center gap-2">
            <Phone class="w-4 h-4 text-primary" />
            <h2 class="font-bold text-forest text-sm">ผู้ติดต่อฉุกเฉิน</h2>
            <span class="ml-auto text-xs text-slate-400">จำเป็นสำหรับการจองทัวร์</span>
          </div>
          <div class="p-5 grid grid-cols-1 sm:grid-cols-3 gap-4">
            <div class="sm:col-span-1">
              <label class="block text-xs font-medium text-slate-500 mb-1">ชื่อ-นามสกุล</label>
              <input
                v-model="profile.emergencyName"
                type="text"
                placeholder="ผู้ติดต่อฉุกเฉิน"
                class="w-full rounded-xl border border-slate-200 px-4 py-2.5 text-sm focus:outline-none focus:ring-2 focus:ring-primary/30 focus:border-primary"
              />
            </div>
            <div>
              <label class="block text-xs font-medium text-slate-500 mb-1">เบอร์โทร</label>
              <input
                v-model="profile.emergencyPhone"
                type="tel"
                placeholder="08X-XXX-XXXX"
                class="w-full rounded-xl border border-slate-200 px-4 py-2.5 text-sm focus:outline-none focus:ring-2 focus:ring-primary/30 focus:border-primary"
              />
            </div>
            <div>
              <label class="block text-xs font-medium text-slate-500 mb-1">ความสัมพันธ์</label>
              <input
                v-model="profile.emergencyRelation"
                type="text"
                placeholder="คู่สมรส / พ่อแม่ / เพื่อน"
                class="w-full rounded-xl border border-slate-200 px-4 py-2.5 text-sm focus:outline-none focus:ring-2 focus:ring-primary/30 focus:border-primary"
              />
            </div>
          </div>
        </div>

        <!-- ── Section: Food Preference ─────────────────────────────────── -->
        <div class="bg-white rounded-2xl border border-slate-100 shadow-sm overflow-hidden">
          <div class="px-5 py-4 border-b border-slate-50 flex items-center gap-2">
            <UtensilsCrossed class="w-4 h-4 text-primary" />
            <h2 class="font-bold text-forest text-sm">ประเภทอาหาร</h2>
          </div>
          <div class="p-5">
            <div class="grid grid-cols-2 sm:grid-cols-3 gap-2.5">
              <button
                v-for="opt in foodOptions" :key="opt.value"
                class="flex items-center gap-2 px-4 py-2.5 rounded-xl border text-sm transition"
                :class="profile.foodPreference === opt.value
                  ? 'border-primary bg-primary/5 text-primary font-medium'
                  : 'border-slate-200 text-slate-600 hover:border-slate-300'"
                @click="profile.foodPreference = opt.value"
              >
                <span>{{ opt.icon }}</span>
                <span>{{ opt.label }}</span>
              </button>
            </div>
            <!-- Allergy detail -->
            <div v-if="profile.foodPreference === 'allergy' || profile.foodPreference === 'other'" class="mt-3">
              <label class="block text-xs font-medium text-slate-500 mb-1">โปรดระบุรายละเอียด</label>
              <textarea
                v-model="profile.foodAllergyDetail"
                rows="2"
                placeholder="เช่น แพ้ถั่วลิสง, ไม่กินหมู..."
                class="w-full rounded-xl border border-slate-200 px-4 py-2.5 text-sm focus:outline-none focus:ring-2 focus:ring-primary/30 focus:border-primary resize-none"
              />
            </div>
          </div>
        </div>

        <!-- ── Section: My Bookings ─────────────────────────────────────── -->
        <div class="bg-white rounded-2xl border border-slate-100 shadow-sm overflow-hidden">
          <div class="px-5 py-4 border-b border-slate-50 flex items-center gap-2">
            <CalendarDays class="w-4 h-4 text-primary" />
            <h2 class="font-bold text-forest text-sm">การจองของฉัน</h2>
            <span class="ml-auto text-xs text-slate-400">{{ bookings.length }} รายการ</span>
          </div>

          <!-- Loading -->
          <div v-if="bookingLoading" class="flex justify-center py-10">
            <span class="loading loading-spinner loading-md text-primary" />
          </div>

          <!-- Empty -->
          <div v-else-if="bookings.length === 0" class="py-12 text-center text-slate-400">
            <CalendarDays class="w-10 h-10 mx-auto mb-3 opacity-30" />
            <p class="text-sm">ยังไม่มีการจอง</p>
            <NuxtLink to="/tours" class="mt-3 inline-block text-primary text-sm font-bold hover:underline">ดูทัวร์ทั้งหมด →</NuxtLink>
          </div>

          <!-- List -->
          <ul v-else class="divide-y divide-slate-50">
            <li
              v-for="b in bookings"
              :key="b.id"
              class="flex gap-3 p-4 hover:bg-slate-50 transition"
            >
              <!-- Tour image -->
              <img
                :src="b.packages?.tours?.cover_image_url || 'https://placehold.co/80x80/e2e8f0/94a3b8?text=Tour'"
                class="w-16 h-16 rounded-xl object-cover shrink-0"
              />

              <!-- Info -->
              <div class="flex-1 min-w-0">
                <div class="flex items-start justify-between gap-2 flex-wrap">
                  <p class="font-bold text-forest text-sm leading-snug line-clamp-1">
                    {{ b.packages?.tours?.title_th ?? '—' }}
                  </p>
                  <span
                    class="text-[11px] font-bold px-2 py-0.5 rounded-full shrink-0"
                    :class="STATUS_MAP[b.status]?.cls ?? 'bg-slate-100 text-slate-500'"
                  >
                    {{ STATUS_MAP[b.status]?.label ?? b.status }}
                  </span>
                </div>

                <p class="text-xs text-slate-500 mt-0.5 flex items-center gap-1">
                  <MapPin class="w-3 h-3 shrink-0" />
                  {{ b.packages?.tours?.location ?? '—' }}
                  · {{ b.packages?.name }}
                </p>

                <p class="text-xs text-slate-400 mt-0.5 flex items-center gap-1">
                  <Clock class="w-3 h-3 shrink-0" />
                  {{ b.packages ? `${thaiDate(b.packages.departure_date)} – ${thaiDate(b.packages.return_date)}` : '—' }}
                </p>

                <div class="flex items-center justify-between mt-1.5 flex-wrap gap-2">
                  <p class="text-xs text-slate-400">
                    #{{ b.booking_code }}
                    · {{ b.num_adults + b.num_children + b.num_infants }} คน
                  </p>
                  <p class="text-sm font-bold text-forest">
                    ฿{{ Number(b.total_price).toLocaleString() }}
                  </p>
                </div>
              </div>
            </li>
          </ul>
        </div>

        <!-- ── Save Button ───────────────────────────────────────────────── -->
        <div class="flex items-center gap-4 pb-8">
          <button
            class="flex items-center justify-center gap-2 bg-primary text-white font-bold px-8 py-3 rounded-2xl text-sm shadow-sm hover:bg-forest active:scale-95 transition disabled:opacity-50"
            :disabled="isSaving"
            @click="saveProfile"
          >
            <Loader2 v-if="isSaving" class="w-4 h-4 animate-spin" />
            <Save v-else class="w-4 h-4" />
            {{ isSaving ? 'กำลังบันทึก...' : 'บันทึกข้อมูล' }}
          </button>

          <!-- Success toast -->
          <Transition name="fade">
            <div
              v-if="savedOk"
              class="flex items-center gap-2 text-leaf text-sm font-medium bg-green-50 border border-green-200 px-4 py-2.5 rounded-xl"
            >
              <CheckCircle class="w-4 h-4" />
              บันทึกเรียบร้อย!
            </div>
          </Transition>

          <!-- Error -->
          <p v-if="saveError" class="text-sm text-red-500">{{ saveError }}</p>
        </div>

      </div>
    </div>

    <!-- ─── Mobile bottom nav ────────────────────────────────────────────── -->
    <div class="md:hidden fixed bottom-0 inset-x-0 bg-white border-t border-slate-100 flex text-xs">
      <NuxtLink to="/account/profile" class="flex-1 flex flex-col items-center py-2.5 gap-0.5" :class="$route.path === '/account/profile' ? 'text-primary' : 'text-slate-400'">
        <UserCircle class="w-5 h-5" />
        <span>โปรไฟล์</span>
      </NuxtLink>
      <NuxtLink to="/account/bookings" class="flex-1 flex flex-col items-center py-2.5 gap-0.5" :class="$route.path.startsWith('/account/bookings') ? 'text-primary' : 'text-slate-400'">
        <CalendarDays class="w-5 h-5" />
        <span>การจอง</span>
      </NuxtLink>
      <button class="flex-1 flex flex-col items-center py-2.5 gap-0.5 text-red-400" @click="signOut">
        <LogOut class="w-5 h-5" />
        <span>ออกจากระบบ</span>
      </button>
    </div>

  </div>
</template>

<script setup lang="ts">
import {
  User, UserCircle, CalendarDays, LogOut,
  ShieldCheck, Lock, Eye, Mail,
  FileText, Phone, UtensilsCrossed,
  Save, Loader2, CheckCircle, MapPin, Clock,
} from 'lucide-vue-next'
import type { DocType, FoodType } from '~/types/booking'
import { useProfile } from '~/composables/useProfile'
import { useSupabase } from '~/composables/useSupabase'

definePageMeta({ middleware: 'auth' })

useSeoMeta({ title: 'ข้อมูลส่วนตัว — Marda Tour' })

const { profile, completion, completionLabel, isSaving, savedOk, saveError, loadProfile, saveProfile, signOut } = useProfile()

// ─── Bookings ─────────────────────────────────────────────────────────────────
interface BookingRow {
  id: string
  booking_code: string
  status: string
  total_price: number
  num_adults: number
  num_children: number
  num_infants: number
  created_at: string
  packages: {
    name: string
    departure_date: string
    return_date: string
    tours: { title_th: string; location: string; cover_image_url: string | null } | null
  } | null
}

const bookings      = ref<BookingRow[]>([])
const bookingLoading = ref(true)

const STATUS_MAP: Record<string, { label: string; cls: string }> = {
  pending:        { label: 'รอชำระมัดจำ',   cls: 'bg-amber-100 text-amber-700' },
  confirmed:      { label: 'ยืนยันแล้ว',     cls: 'bg-blue-100 text-blue-700' },
  partially_paid: { label: 'ชำระบางส่วน',   cls: 'bg-indigo-100 text-indigo-700' },
  fully_paid:     { label: 'ชำระครบแล้ว',   cls: 'bg-green-100 text-green-700' },
  cancelled:      { label: 'ยกเลิกแล้ว',    cls: 'bg-red-100 text-red-700' },
  completed:      { label: 'เสร็จสิ้น',      cls: 'bg-slate-100 text-slate-600' },
}

const THAI_MONTHS = ['ม.ค.','ก.พ.','มี.ค.','เม.ย.','พ.ค.','มิ.ย.','ก.ค.','ส.ค.','ก.ย.','ต.ค.','พ.ย.','ธ.ค.']
function thaiDate(d: string) {
  const dt = new Date(d)
  return `${dt.getDate()} ${THAI_MONTHS[dt.getMonth()]} ${dt.getFullYear() + 543 - 2500}`
}

onMounted(async () => {
  loadProfile()

  const supabase = useSupabase()
  const { data: { session } } = await supabase.auth.getSession()
  if (!session) { bookingLoading.value = false; return }

  const { data } = await supabase
    .from('bookings')
    .select(`
      id, booking_code, status, total_price,
      num_adults, num_children, num_infants, created_at,
      packages (
        name, departure_date, return_date,
        tours ( title_th, location, cover_image_url )
      )
    `)
    .eq('user_id', session.user.id)
    .order('created_at', { ascending: false })
    .limit(10)

  bookings.value      = (data as BookingRow[]) ?? []
  bookingLoading.value = false
})

// ─── Options ──────────────────────────────────────────────────────────────────

const docTypeOptions: { value: DocType; label: string }[] = [
  { value: 'id_card',   label: '🪪 บัตรประชาชน' },
  { value: 'passport',  label: '🛂 หนังสือเดินทาง' },
]

const foodOptions: { value: FoodType; label: string; icon: string }[] = [
  { value: 'none',        label: 'ทั่วไป',       icon: '🍽️' },
  { value: 'vegetarian',  label: 'มังสวิรัติ',   icon: '🥦' },
  { value: 'vegan',       label: 'วีแกน',        icon: '🌱' },
  { value: 'halal',       label: 'ฮาลาล',        icon: '☪️' },
  { value: 'allergy',     label: 'แพ้อาหาร',     icon: '⚠️' },
  { value: 'other',       label: 'อื่นๆ',        icon: '✏️' },
]
</script>

<style scoped>
.fade-enter-active,
.fade-leave-active {
  transition: opacity 0.3s, transform 0.3s;
}
.fade-enter-from,
.fade-leave-to {
  opacity: 0;
  transform: translateY(4px);
}
</style>
