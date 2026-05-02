<template>
  <div class="max-w-2xl mx-auto px-4 py-6 space-y-6">

    <!-- ─── Urgency Banner ────────────────────────────────────────────────── -->
    <div class="bg-amber-50 border border-amber-200 rounded-xl px-4 py-3 flex items-center justify-between gap-3">
      <div class="flex items-center gap-2">
        <Lock :size="16" class="text-amber-600 shrink-0" />
        <span class="text-amber-800 font-medium text-sm">ที่นั่งถูกสำรองไว้ให้คุณชั่วคราว</span>
      </div>
      <div class="flex-shrink-0 font-mono font-bold text-amber-700 text-sm bg-amber-100 px-2.5 py-1 rounded-lg">
        {{ seatCountdown }}
      </div>
    </div>

    <!-- ─── Profile pre-filled banner ──────────────────────────────────── -->
    <div
      v-if="isLoggedIn && userProfile && currentIndex === 0 && modelValue?.length > 0 && modelValue[0]?.firstNameTh && !profileBannerDismissed"
      class="bg-blue-50 border border-blue-200 rounded-xl px-4 py-3 flex items-start justify-between gap-3"
    >
      <div class="flex items-start gap-2">
        <span class="text-blue-500 text-base mt-0.5">👤</span>
        <div>
          <p class="text-blue-800 font-medium text-sm">กรอกข้อมูลจากโปรไฟล์ของคุณแล้ว</p>
          <p class="text-blue-600 text-xs mt-0.5">{{ modelValue[0]?.firstNameTh }} {{ modelValue[0]?.lastNameTh }} — ตรวจสอบและแก้ไขได้ตามต้องการ</p>
        </div>
      </div>
      <button class="text-slate-400 hover:text-slate-600 text-lg leading-none mt-0.5" @click="profileBannerDismissed = true">×</button>
    </div>

    <!-- ─── Autofill from Google (ถ้า login แต่ไม่มี profile) ───────────── -->
    <div
      v-else-if="isLoggedIn && googleName && !userProfile && currentIndex === 0 && modelValue?.length > 0 && !modelValue[0]?.firstNameTh"
      class="bg-green-50 border border-green-200 rounded-xl px-4 py-3"
    >
      <p class="text-green-800 font-medium text-sm mb-2">✨ ใช้ข้อมูล Google ของคุณ?</p>
      <p class="text-green-700 text-sm mb-3">{{ googleName }}</p>
      <div class="flex gap-2">
        <button
          class="text-sm bg-white border border-green-300 text-green-700 font-medium px-3 py-1.5 rounded-lg hover:bg-green-50 transition"
          @click="autofillFromGoogle"
        >ใช้เป็นผู้โดยสาร 1</button>
        <button class="text-sm text-slate-400 px-3 py-1.5" @click="autofillDismissed = true">กรอกเอง</button>
      </div>
    </div>

    <!-- ─── Traveler Progress ─────────────────────────────────────────────── -->
    <div class="flex items-center gap-2">
      <span
        v-for="i in totalTravelers"
        :key="i"
        class="flex-1 h-1.5 rounded-full transition-all duration-300"
        :class="i - 1 < currentIndex ? 'bg-primary' : i - 1 === currentIndex ? 'bg-primary/60' : 'bg-slate-200'"
      />
    </div>

    <!-- ─── Saved Transition ──────────────────────────────────────────────── -->
    <Transition name="slide-up">
      <div
        v-if="savedMessage"
        class="bg-green-50 border border-green-200 rounded-xl px-4 py-3 text-green-800 font-medium text-sm text-center"
      >
        {{ savedMessage }}
      </div>
    </Transition>

    <!-- ─── Traveler Form ─────────────────────────────────────────────────── -->
    <div class="bg-white rounded-2xl border border-slate-200 shadow-sm overflow-hidden">
      <!-- Header -->
      <div class="px-4 py-3 border-b border-slate-100 bg-slate-50 flex items-center justify-between">
        <h3 class="font-bold text-forest text-base">
          ผู้โดยสาร {{ currentIndex + 1 }} จาก {{ totalTravelers }}
          <span class="text-slate-400 text-sm font-normal ml-1">({{ ageTypeLabel }})</span>
        </h3>
        <span class="text-xs text-slate-400">💾 {{ autoSaveText }}</span>
      </div>

      <div class="p-4 space-y-4">

        <!-- คำนำหน้า -->
        <div>
          <label class="text-sm font-medium text-forest mb-1.5 block">คำนำหน้า <span class="text-red-500">*</span></label>
          <div class="flex flex-wrap gap-2">
            <button
              v-for="t in availableTitles"
              :key="t"
              class="px-3 py-1.5 rounded-full border text-sm transition-all duration-150"
              :class="current.title === t
                ? 'bg-primary text-white border-primary'
                : 'bg-white border-slate-300 text-slate-600 hover:border-primary'"
              @click="setCurrent('title', t)"
            >{{ t }}</button>
          </div>
          <p v-if="errors.title" class="text-red-500 text-xs mt-1">{{ errors.title }}</p>
        </div>

        <!-- ชื่อ TH -->
        <div class="grid grid-cols-2 gap-3">
          <div>
            <label class="text-sm font-medium text-forest mb-1 block">ชื่อ (ภาษาไทย) <span class="text-red-500">*</span></label>
            <input
              :value="current.firstNameTh"
              type="text"
              placeholder="สมชาย"
              class="w-full border rounded-xl px-3 py-2.5 text-sm text-forest focus:ring-2 focus:ring-primary focus:border-primary outline-none transition"
              :class="errors.firstNameTh ? 'border-red-400' : 'border-slate-300'"
              @input="setCurrent('firstNameTh', ($event.target as HTMLInputElement).value)"
            />
            <p v-if="errors.firstNameTh" class="text-red-500 text-xs mt-1">{{ errors.firstNameTh }}</p>
          </div>
          <div>
            <label class="text-sm font-medium text-forest mb-1 block">นามสกุล (ภาษาไทย) <span class="text-red-500">*</span></label>
            <input
              :value="current.lastNameTh"
              type="text"
              placeholder="ใจดี"
              class="w-full border rounded-xl px-3 py-2.5 text-sm text-forest focus:ring-2 focus:ring-primary focus:border-primary outline-none transition"
              :class="errors.lastNameTh ? 'border-red-400' : 'border-slate-300'"
              @input="setCurrent('lastNameTh', ($event.target as HTMLInputElement).value)"
            />
            <p v-if="errors.lastNameTh" class="text-red-500 text-xs mt-1">{{ errors.lastNameTh }}</p>
          </div>
        </div>

        <!-- ชื่อ EN -->
        <div class="grid grid-cols-2 gap-3">
          <div>
            <label class="text-sm font-medium text-slate-500 mb-1 block">ชื่อ (English) <span class="text-slate-400 text-xs">ไม่บังคับ</span></label>
            <input
              :value="current.firstNameEn"
              type="text"
              placeholder="SOMCHAI"
              class="w-full border border-slate-300 rounded-xl px-3 py-2.5 text-sm text-forest focus:ring-2 focus:ring-primary focus:border-primary outline-none transition"
              @input="setCurrent('firstNameEn', ($event.target as HTMLInputElement).value)"
            />
          </div>
          <div>
            <label class="text-sm font-medium text-slate-500 mb-1 block">นามสกุล (English) <span class="text-slate-400 text-xs">ไม่บังคับ</span></label>
            <input
              :value="current.lastNameEn"
              type="text"
              placeholder="JAIDEE"
              class="w-full border border-slate-300 rounded-xl px-3 py-2.5 text-sm text-forest focus:ring-2 focus:ring-primary focus:border-primary outline-none transition"
              @input="setCurrent('lastNameEn', ($event.target as HTMLInputElement).value)"
            />
          </div>
        </div>

        <!-- ชื่อเล่น -->
        <div>
          <label class="text-sm font-medium text-slate-500 mb-1 block">ชื่อเล่น <span class="text-slate-400 text-xs">ไม่บังคับ</span></label>
          <input
            :value="current.nickname"
            type="text"
            placeholder="เช่น ต้น, แมว, บิ๊ก"
            class="w-full border border-slate-300 rounded-xl px-3 py-2.5 text-sm text-forest focus:ring-2 focus:ring-primary focus:border-primary outline-none transition"
            @input="setCurrent('nickname', ($event.target as HTMLInputElement).value)"
          />
        </div>

        <!-- เพศ + วันเกิด -->
        <div class="flex flex-col sm:flex-row gap-4">
          <div class="flex-1">
            <label class="text-sm font-medium text-forest mb-1.5 block">เพศ <span class="text-red-500">*</span></label>
            <div class="flex gap-2">
              <button
                v-for="[val, label] in [['male','ชาย'], ['female','หญิง'], ['other','อื่นๆ']]"
                :key="val"
                class="flex-1 py-2 rounded-xl border text-sm transition-all"
                :class="current.gender === val
                  ? 'bg-primary text-white border-primary'
                  : 'bg-white border-slate-300 text-slate-600 hover:border-primary'"
                @click="setCurrent('gender', val)"
              >{{ label }}</button>
            </div>
            <p v-if="errors.gender" class="text-red-500 text-xs mt-1">{{ errors.gender }}</p>
          </div>
          <div class="flex-1">
            <label class="text-sm font-medium text-slate-500 mb-1 block">วันเกิด <span class="text-slate-400 text-xs">ไม่บังคับ</span></label>
            <input
              :value="current.dateOfBirth"
              type="date"
              class="w-full border border-slate-300 rounded-xl px-3 py-2.5 text-sm text-forest focus:ring-2 focus:ring-primary focus:border-primary outline-none"
              @input="setCurrent('dateOfBirth', ($event.target as HTMLInputElement).value)"
            />
          </div>
        </div>

        <!-- เอกสาร -->
        <div>
          <label class="text-sm font-medium text-forest mb-1.5 block">เอกสารระบุตัวตน <span class="text-red-500">*</span></label>
          <div class="flex gap-2 mb-2">
            <button
              class="flex-1 py-2 rounded-xl border text-sm transition-all"
              :class="current.docType === 'id_card' ? 'bg-primary text-white border-primary' : 'bg-white border-slate-300 text-slate-600 hover:border-primary'"
              @click="setCurrent('docType', 'id_card')"
            >บัตรประชาชน</button>
            <button
              class="flex-1 py-2 rounded-xl border text-sm transition-all"
              :class="current.docType === 'passport' ? 'bg-primary text-white border-primary' : 'bg-white border-slate-300 text-slate-600 hover:border-primary'"
              @click="setCurrent('docType', 'passport')"
            >Passport</button>
          </div>
          <input
            v-if="current.docType === 'id_card'"
            :value="current.idCardNumber"
            type="text"
            placeholder="1-xxxx-xxxxx-xx-x"
            maxlength="17"
            class="w-full border rounded-xl px-3 py-2.5 text-sm text-forest font-mono focus:ring-2 focus:ring-primary focus:border-primary outline-none transition"
            :class="errors.doc ? 'border-red-400' : 'border-slate-300'"
            @input="setCurrent('idCardNumber', ($event.target as HTMLInputElement).value)"
          />
          <input
            v-else
            :value="current.passportNumber"
            type="text"
            placeholder="AB1234567"
            class="w-full border rounded-xl px-3 py-2.5 text-sm text-forest font-mono focus:ring-2 focus:ring-primary focus:border-primary outline-none transition"
            :class="errors.doc ? 'border-red-400' : 'border-slate-300'"
            @input="setCurrent('passportNumber', ($event.target as HTMLInputElement).value)"
          />
          <p v-if="errors.doc" class="text-red-500 text-xs mt-1">{{ errors.doc }}</p>
        </div>

        <!-- อาหาร -->
        <div>
          <label class="text-sm font-medium text-forest mb-1.5 block">อาหารพิเศษ <span class="text-red-500">*</span></label>
          <div class="grid grid-cols-3 gap-2">
            <button
              v-for="[code, icon, label] in foodOptions"
              :key="code"
              class="flex flex-col items-center gap-1 py-2.5 px-2 rounded-xl border text-xs transition-all"
              :class="current.food === code
                ? 'bg-primary text-white border-primary'
                : 'bg-white border-slate-200 text-slate-600 hover:border-primary'"
              @click="setCurrent('food', code)"
            >
              <span class="text-lg">{{ icon }}</span>
              <span class="leading-tight text-center">{{ label }}</span>
            </button>
          </div>

          <!-- Allergy detail -->
          <Transition name="slide-down">
            <div v-if="current.food === 'allergy'" class="mt-2">
              <input
                :value="current.foodAllergyDetail"
                type="text"
                placeholder="เช่น: แพ้กุ้ง, ถั่ว, นม..."
                class="w-full border border-amber-300 rounded-xl px-3 py-2.5 text-sm text-forest focus:ring-2 focus:ring-amber-400 outline-none"
                @input="setCurrent('foodAllergyDetail', ($event.target as HTMLInputElement).value)"
              />
            </div>
          </Transition>
        </div>

        <!-- Emergency contact (collapse) -->
        <details class="group">
          <summary class="cursor-pointer flex items-center gap-2 text-sm text-slate-500 hover:text-forest select-none list-none">
            <ChevronRight :size="15" class="transition-transform group-open:rotate-90 shrink-0" />
            ผู้ติดต่อฉุกเฉิน <span class="text-slate-400">(ไม่บังคับ แต่แนะนำ)</span>
          </summary>
          <div class="grid grid-cols-1 sm:grid-cols-3 gap-3 mt-3">
            <input
              :value="current.emergencyName"
              type="text"
              placeholder="ชื่อ"
              class="border border-slate-300 rounded-xl px-3 py-2.5 text-sm text-forest focus:ring-2 focus:ring-primary outline-none"
              @input="setCurrent('emergencyName', ($event.target as HTMLInputElement).value)"
            />
            <input
              :value="current.emergencyPhone"
              type="tel"
              placeholder="เบอร์โทร"
              class="border border-slate-300 rounded-xl px-3 py-2.5 text-sm text-forest focus:ring-2 focus:ring-primary outline-none"
              @input="setCurrent('emergencyPhone', ($event.target as HTMLInputElement).value)"
            />
            <input
              :value="current.emergencyRelation"
              type="text"
              placeholder="ความสัมพันธ์"
              class="border border-slate-300 rounded-xl px-3 py-2.5 text-sm text-forest focus:ring-2 focus:ring-primary outline-none"
              @input="setCurrent('emergencyRelation', ($event.target as HTMLInputElement).value)"
            />
          </div>
        </details>

      </div>
    </div>

    <!-- ─── Buttons ───────────────────────────────────────────────────────── -->
    <div class="flex gap-3">
      <button
        class="flex-1 border-2 border-slate-300 text-slate-600 font-semibold py-3.5 rounded-2xl text-sm hover:border-primary hover:text-primary transition flex items-center justify-center gap-1.5"
        @click="handleBack"
      ><ArrowLeft :size="16" /> ย้อนกลับ</button>

      <button
        class="flex-[2] bg-primary text-white font-bold py-3.5 rounded-2xl text-sm hover:bg-leaf transition-colors shadow-sm"
        @click="handleSave"
      >
        {{ isLastTraveler ? 'ถัดไป: สรุปการจอง →' : `บันทึก + ผู้โดยสาร ${currentIndex + 2} →` }}
      </button>
    </div>

  </div>
</template>

<script setup lang="ts">
import { Lock, ChevronRight, ArrowLeft } from 'lucide-vue-next'
import type { TravelerDraft, AgeType } from '~/types/booking'
import { createEmptyTraveler } from '~/types/booking'

const props = defineProps<{
  totalTravelers: number
  modelValue: TravelerDraft[]
  isLoggedIn: boolean
  googleName?: string
  userProfile?: Record<string, any> | null
  ageTypes: AgeType[]
}>()

const emit = defineEmits<{
  'update:modelValue': [val: TravelerDraft[]]
  'next': []
  'back': []
}>()

const currentIndex        = ref(0)
const savedMessage        = ref('')
const autofillDismissed   = ref(false)
const profileBannerDismissed = ref(false)
const autoSaveText        = ref('บันทึกอัตโนมัติ ✓')

const current = computed<TravelerDraft>(() => props.modelValue[currentIndex.value] ?? createEmptyTraveler(props.ageTypes[currentIndex.value] ?? 'adult'))
const isLastTraveler = computed(() => currentIndex.value === props.totalTravelers - 1)

const ageTypeLabel = computed(() => {
  const t = props.ageTypes[currentIndex.value]
  return t === 'adult' ? 'ผู้ใหญ่' : t === 'child' ? 'เด็ก' : 'เด็กอ่อน'
})

const availableTitles = computed(() => {
  const t = props.ageTypes[currentIndex.value]
  if (t === 'child') return ['เด็กชาย', 'เด็กหญิง']
  return ['นาย', 'นาง', 'นางสาว']
})

const foodOptions = [
  ['none',        '🍽️', 'ปกติ'],
  ['vegetarian',  '🥗', 'มังสวิรัติ'],
  ['vegan',       '🌱', 'วีแกน'],
  ['halal',       '☪️',  'ฮาลาล'],
  ['allergy',     '⚠️', 'แพ้อาหาร'],
  ['other',       '📝', 'อื่นๆ'],
]

const errors = reactive<Record<string, string>>({})

// ─── Countdown ────────────────────────────────────────────────────────────────
const seatSeconds = ref(900) // 15 min
let seatTimer: ReturnType<typeof setInterval> | null = null
const seatCountdown = computed(() => {
  const m = Math.floor(seatSeconds.value / 60)
  const s = seatSeconds.value % 60
  return `${String(m).padStart(2,'0')}:${String(s).padStart(2,'0')}`
})
onMounted(() => {
  seatTimer = setInterval(() => { if (seatSeconds.value > 0) seatSeconds.value-- }, 1000)
})
onUnmounted(() => { if (seatTimer) clearInterval(seatTimer) })

// ─── Edit current traveler ────────────────────────────────────────────────────
function setCurrent(field: keyof TravelerDraft, value: unknown) {
  const updated = [...props.modelValue]
  if (!updated[currentIndex.value]) {
    updated[currentIndex.value] = createEmptyTraveler(props.ageTypes[currentIndex.value] ?? 'adult')
  }
  updated[currentIndex.value] = { ...updated[currentIndex.value], [field]: value }
  emit('update:modelValue', updated)
  autoSaveText.value = 'บันทึกอัตโนมัติ ✓'
}

// ─── Autofill ────────────────────────────────────────────────────────────────
function autofillFromGoogle() {
  const nameParts = (props.googleName ?? '').split(' ')
  setCurrent('firstNameTh', nameParts[0] ?? '')
  setCurrent('lastNameTh', nameParts.slice(1).join(' '))
  autofillDismissed.value = true
}

// ─── Validate ────────────────────────────────────────────────────────────────
function validate(): boolean {
  Object.keys(errors).forEach(k => delete errors[k])
  const t = current.value
  if (!t.title)        errors.title = 'กรุณาเลือกคำนำหน้า'
  if (!t.firstNameTh)  errors.firstNameTh = 'กรุณากรอกชื่อ'
  if (!t.lastNameTh)   errors.lastNameTh = 'กรุณากรอกนามสกุล'
  if (!t.gender)       errors.gender = 'กรุณาเลือกเพศ'
  const docNum = t.docType === 'id_card' ? t.idCardNumber : t.passportNumber
  if (!docNum) errors.doc = t.docType === 'id_card' ? 'กรุณากรอกเลขบัตรประชาชน' : 'กรุณากรอกเลข Passport'
  return Object.keys(errors).length === 0
}

// ─── Save & advance ──────────────────────────────────────────────────────────
function handleSave() {
  if (!validate()) return

  if (isLastTraveler.value) {
    emit('next')
  } else {
    const name = current.value.firstNameTh || `ผู้โดยสาร ${currentIndex.value + 1}`
    savedMessage.value = `✅ บันทึกข้อมูล ${name} แล้ว! ดีมาก เหลืออีก ${props.totalTravelers - currentIndex.value - 1} คน`
    setTimeout(() => { savedMessage.value = '' }, 3000)
    currentIndex.value++
    window.scrollTo({ top: 0, behavior: 'smooth' })
  }
}

function handleBack() {
  if (currentIndex.value > 0) {
    currentIndex.value--
  } else {
    emit('back')
  }
}
</script>

<style scoped>
.slide-up-enter-active, .slide-up-leave-active { transition: all 0.3s; }
.slide-up-enter-from { opacity: 0; transform: translateY(8px); }
.slide-up-leave-to   { opacity: 0; transform: translateY(-8px); }

.slide-down-enter-active, .slide-down-leave-active { transition: all 0.25s; }
.slide-down-enter-from { opacity: 0; max-height: 0; }
.slide-down-enter-to   { opacity: 1; max-height: 80px; }
.slide-down-leave-to   { opacity: 0; max-height: 0; }
</style>
