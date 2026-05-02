<template>
  <Teleport to="body">
    <Transition name="dialog">
      <div
        v-if="modelValue"
        class="fixed inset-0 z-[100] flex items-center justify-center p-4"
        @mousedown.self="closeDialog"
      >
        <!-- Backdrop -->
        <div class="absolute inset-0 bg-black/40 backdrop-blur-sm" />

        <!-- Dialog -->
        <div class="relative bg-white rounded-3xl shadow-2xl w-full max-w-sm p-8">

          <!-- Close button -->
          <button
            class="absolute top-4 right-4 w-8 h-8 rounded-full bg-slate-100 hover:bg-slate-200 flex items-center justify-center transition"
            @click="closeDialog"
          >
            <X class="w-4 h-4 text-slate-500" />
          </button>

          <!-- Logo -->
          <div class="text-center mb-6">
            <p class="text-2xl font-bold text-forest">🌿 Marda Tour</p>
            <p class="text-slate-400 text-sm mt-1">{{ subtitle }}</p>
          </div>

          <!-- ══════════════════════════════════════════════ -->
          <!-- Step 1: เลือกวิธี                             -->
          <!-- ══════════════════════════════════════════════ -->
          <div v-if="step === 'method'" class="space-y-4">
            <!-- Benefits -->
            <div class="bg-green-50 rounded-2xl p-4 space-y-2">
              <p class="text-xs font-bold text-forest">ทำไมต้องเข้าสู่ระบบ?</p>
              <div v-for="b in benefits" :key="b" class="flex items-center gap-2 text-sm text-green-800">
                <span class="text-green-500">✓</span> {{ b }}
              </div>
            </div>

            <!-- Error -->
            <p v-if="errMsg" class="text-red-500 text-sm text-center font-medium">{{ errMsg }}</p>

            <!-- Google -->
            <button
              :disabled="loading"
              class="w-full flex items-center justify-center gap-3 bg-white border-2 border-slate-300 rounded-2xl px-4 py-3.5 font-bold text-forest hover:border-primary hover:shadow-sm transition disabled:opacity-60 disabled:cursor-not-allowed"
              @click="signInWithGoogle"
            >
              <span v-if="loading" class="loading loading-spinner loading-sm text-primary" />
              <template v-else>
                <svg class="w-5 h-5 shrink-0" viewBox="0 0 24 24">
                  <path fill="#4285F4" d="M22.56 12.25c0-.78-.07-1.53-.2-2.25H12v4.26h5.92c-.26 1.37-1.04 2.53-2.21 3.31v2.77h3.57c2.08-1.92 3.28-4.74 3.28-8.09z"/>
                  <path fill="#34A853" d="M12 23c2.97 0 5.46-.98 7.28-2.66l-3.57-2.77c-.98.66-2.23 1.06-3.71 1.06-2.86 0-5.29-1.93-6.16-4.53H2.18v2.84C3.99 20.53 7.7 23 12 23z"/>
                  <path fill="#FBBC05" d="M5.84 14.09c-.22-.66-.35-1.36-.35-2.09s.13-1.43.35-2.09V7.07H2.18C1.43 8.55 1 10.22 1 12s.43 3.45 1.18 4.93l3.66-2.84z"/>
                  <path fill="#EA4335" d="M12 5.38c1.62 0 3.06.56 4.21 1.64l3.15-3.15C17.45 2.09 14.97 1 12 1 7.7 1 3.99 3.47 2.18 7.07l3.66 2.84c.87-2.6 3.3-4.53 6.16-4.53z"/>
                </svg>
              </template>
              ยืนยันด้วย Google — ฟรี
            </button>

            <!-- Divider -->
            <div class="flex items-center gap-3">
              <div class="flex-1 h-px bg-slate-200" />
              <span class="text-xs text-slate-400 font-medium">หรือ</span>
              <div class="flex-1 h-px bg-slate-200" />
            </div>

            <!-- Email option -->
            <button
              class="w-full flex items-center justify-center gap-2 border-2 border-slate-200 rounded-2xl px-4 py-3.5 font-bold text-forest hover:border-primary hover:shadow-sm transition"
              @click="step = 'email-form'; errMsg = ''"
            >
              <Mail class="w-5 h-5 text-slate-500" />
              เข้าสู่ระบบด้วย Email
            </button>

            <p class="text-xs text-slate-400 text-center">🔒 ปลอดภัย · ไม่มีค่าใช้จ่าย</p>
          </div>

          <!-- ══════════════════════════════════════════════ -->
          <!-- Step 2: ฟอร์ม Email + Password                -->
          <!-- ══════════════════════════════════════════════ -->
          <div v-else-if="step === 'email-form'" class="space-y-4">

            <!-- Mode toggle -->
            <div class="flex bg-slate-100 rounded-xl p-1">
              <button
                :class="mode === 'login' ? 'bg-white shadow text-forest font-bold' : 'text-slate-500'"
                class="flex-1 py-2 text-sm rounded-lg transition"
                @click="mode = 'login'; errMsg = ''"
              >
                เข้าสู่ระบบ
              </button>
              <button
                :class="mode === 'register' ? 'bg-white shadow text-forest font-bold' : 'text-slate-500'"
                class="flex-1 py-2 text-sm rounded-lg transition"
                @click="mode = 'register'; errMsg = ''"
              >
                สมัครสมาชิก
              </button>
            </div>

            <!-- Error -->
            <p v-if="errMsg" class="text-red-500 text-sm text-center font-medium bg-red-50 rounded-xl py-2 px-3">{{ errMsg }}</p>

            <!-- Email -->
            <div>
              <label class="block text-xs font-bold text-slate-500 mb-1.5">อีเมล *</label>
              <input
                v-model="email"
                type="email"
                placeholder="you@example.com"
                autocomplete="email"
                class="w-full border border-slate-200 rounded-xl px-4 py-3 text-sm focus:outline-none focus:border-primary focus:ring-2 focus:ring-primary/20 transition"
                @keyup.enter="focusPassword"
              />
            </div>

            <!-- Password -->
            <div>
              <label class="block text-xs font-bold text-slate-500 mb-1.5">รหัสผ่าน *</label>
              <div class="relative">
                <input
                  ref="passwordRef"
                  v-model="password"
                  :type="showPassword ? 'text' : 'password'"
                  placeholder="อย่างน้อย 6 ตัวอักษร"
                  autocomplete="current-password"
                  class="w-full border border-slate-200 rounded-xl px-4 py-3 pr-11 text-sm focus:outline-none focus:border-primary focus:ring-2 focus:ring-primary/20 transition"
                  @keyup.enter="mode === 'login' ? submitEmail() : null"
                />
                <button
                  type="button"
                  class="absolute right-3 top-1/2 -translate-y-1/2 text-slate-400 hover:text-slate-600"
                  @click="showPassword = !showPassword"
                >
                  <Eye v-if="!showPassword" class="w-4 h-4" />
                  <EyeOff v-else class="w-4 h-4" />
                </button>
              </div>
            </div>

            <!-- Confirm Password (register only) -->
            <div v-if="mode === 'register'">
              <label class="block text-xs font-bold text-slate-500 mb-1.5">ยืนยันรหัสผ่าน *</label>
              <input
                v-model="confirmPassword"
                :type="showPassword ? 'text' : 'password'"
                placeholder="กรอกรหัสผ่านอีกครั้ง"
                autocomplete="new-password"
                class="w-full border border-slate-200 rounded-xl px-4 py-3 text-sm focus:outline-none focus:border-primary focus:ring-2 focus:ring-primary/20 transition"
                @keyup.enter="submitEmail"
              />
            </div>

            <!-- Submit -->
            <button
              :disabled="loading"
              class="w-full bg-primary text-white rounded-xl py-3 font-bold hover:bg-forest transition disabled:opacity-60 disabled:cursor-not-allowed flex items-center justify-center gap-2"
              @click="submitEmail"
            >
              <span v-if="loading" class="loading loading-spinner loading-sm" />
              <span v-else>{{ mode === 'login' ? 'เข้าสู่ระบบ' : 'สมัครสมาชิก' }}</span>
            </button>

            <!-- Back + Google hint -->
            <div class="flex items-center justify-between pt-1">
              <button class="text-xs text-slate-400 hover:text-slate-600 flex items-center gap-1" @click="step = 'method'; errMsg = ''">
                <ChevronLeft class="w-3 h-3" /> กลับ
              </button>
              <button v-if="mode === 'login'" class="text-xs text-primary hover:underline" @click="sendForgotPassword">
                ลืมรหัสผ่าน?
              </button>
            </div>
          </div>

          <!-- ══════════════════════════════════════════════ -->
          <!-- Step 3: OTP Verification                       -->
          <!-- ══════════════════════════════════════════════ -->
          <div v-else-if="step === 'otp'" class="space-y-5">
            <!-- Info -->
            <div class="text-center">
              <div class="w-14 h-14 rounded-full bg-primary/10 flex items-center justify-center mx-auto mb-3">
                <Mail class="w-6 h-6 text-primary" />
              </div>
              <p class="font-bold text-forest">ตรวจสอบอีเมลของคุณ</p>
              <p class="text-sm text-slate-500 mt-1">เราส่งรหัส 6 หลักไปที่<br><span class="font-bold text-forest">{{ email }}</span></p>
            </div>

            <!-- Error -->
            <p v-if="errMsg" class="text-red-500 text-sm text-center font-medium bg-red-50 rounded-xl py-2 px-3">{{ errMsg }}</p>

            <!-- OTP inputs -->
            <div class="flex gap-2 justify-center">
              <input
                v-for="(_, i) in otpDigits"
                :key="i"
                :ref="el => otpRefs[i] = el as HTMLInputElement"
                v-model="otpDigits[i]"
                type="text"
                inputmode="numeric"
                maxlength="1"
                class="w-11 h-12 text-center text-lg font-bold border-2 rounded-xl transition focus:outline-none focus:border-primary focus:ring-2 focus:ring-primary/20"
                :class="otpDigits[i] ? 'border-primary bg-primary/5' : 'border-slate-200'"
                @input="onOtpInput(i, $event)"
                @keydown="onOtpKeydown(i, $event)"
                @paste="onOtpPaste($event)"
              />
            </div>

            <!-- Countdown + Resend -->
            <p class="text-center text-sm text-slate-500">
              <template v-if="countdown > 0">
                ส่งอีกครั้งได้ใน <span class="font-bold text-forest">{{ countdown }}s</span>
              </template>
              <button v-else class="text-primary font-bold hover:underline" @click="resendOtp">
                ส่งรหัสใหม่
              </button>
            </p>

            <!-- Verify button -->
            <button
              :disabled="loading || otpValue.length < 6"
              class="w-full bg-primary text-white rounded-xl py-3 font-bold hover:bg-forest transition disabled:opacity-60 disabled:cursor-not-allowed flex items-center justify-center gap-2"
              @click="verifyOtp"
            >
              <span v-if="loading" class="loading loading-spinner loading-sm" />
              <span v-else>ยืนยัน OTP</span>
            </button>

            <button class="w-full text-xs text-slate-400 hover:text-slate-600 flex items-center justify-center gap-1" @click="step = 'email-form'; errMsg = ''">
              <ChevronLeft class="w-3 h-3" /> แก้ไขอีเมล
            </button>
          </div>

          <!-- ══════════════════════════════════════════════ -->
          <!-- Step 4: สำเร็จ                                -->
          <!-- ══════════════════════════════════════════════ -->
          <div v-else-if="step === 'success'" class="text-center space-y-4 py-2">
            <div class="w-16 h-16 rounded-full bg-green-100 flex items-center justify-center mx-auto">
              <CheckCircle class="w-8 h-8 text-green-500" />
            </div>
            <p class="font-bold text-forest text-lg">เข้าสู่ระบบสำเร็จ!</p>
            <p class="text-sm text-slate-500">ยินดีต้อนรับสู่ Marda Tour 🌿</p>
          </div>

        </div>
      </div>
    </Transition>
  </Teleport>
</template>

<script setup lang="ts">
import { X, Mail, Eye, EyeOff, ChevronLeft, CheckCircle } from 'lucide-vue-next'
import { useSupabase } from '~/composables/useSupabase'

defineProps<{ modelValue: boolean }>()
const emit = defineEmits<{ 'update:modelValue': [boolean] }>()

const supabase = useSupabase()

// ── State ──────────────────────────────────────────────────────
type Step = 'method' | 'email-form' | 'otp' | 'success'
type Mode = 'login' | 'register'

const step            = ref<Step>('method')
const mode            = ref<Mode>('login')
const loading         = ref(false)
const errMsg          = ref('')
const email           = ref('')
const password        = ref('')
const confirmPassword = ref('')
const showPassword    = ref(false)
const otpDigits       = ref<string[]>(Array(6).fill(''))
const otpRefs         = ref<HTMLInputElement[]>([])
const countdown       = ref(0)
let   countdownTimer: ReturnType<typeof setInterval> | null = null

const passwordRef = ref<HTMLInputElement | null>(null)

// ── Computed ───────────────────────────────────────────────────
const otpValue = computed(() => otpDigits.value.join(''))

const subtitle = computed(() => {
  if (step.value === 'otp')     return 'กรอกรหัส OTP จากอีเมล'
  if (step.value === 'success') return 'ยินดีต้อนรับ!'
  return 'ยืนยันตัวตนเพื่อรับที่นั่งของคุณ'
})

const benefits = [
  'autofill ชื่อ-นามสกุลอัตโนมัติ',
  'บันทึกข้อมูลผู้โดยสารสำหรับทริปหน้า',
  'รับการแจ้งเตือนสถานะการจองทันที',
]

// ── Helpers ────────────────────────────────────────────────────
function closeDialog() {
  emit('update:modelValue', false)
  // reset หลังปิด
  setTimeout(resetState, 300)
}

function resetState() {
  step.value    = 'method'
  mode.value    = 'login'
  errMsg.value  = ''
  email.value   = ''
  password.value = ''
  confirmPassword.value = ''
  showPassword.value = false
  otpDigits.value = Array(6).fill('')
  stopCountdown()
}

function focusPassword() {
  passwordRef.value?.focus()
}

function startCountdown(seconds = 60) {
  countdown.value = seconds
  stopCountdown()
  countdownTimer = setInterval(() => {
    countdown.value--
    if (countdown.value <= 0) stopCountdown()
  }, 1000)
}

function stopCountdown() {
  if (countdownTimer) { clearInterval(countdownTimer); countdownTimer = null }
}

onUnmounted(stopCountdown)

// ── Google Login ───────────────────────────────────────────────
async function signInWithGoogle() {
  loading.value = true
  errMsg.value  = ''
  const redirectTo = `${window.location.origin}/auth/callback`
  const { error }  = await supabase.auth.signInWithOAuth({
    provider: 'google',
    options:  { redirectTo },
  })
  if (error) {
    errMsg.value  = error.message
    loading.value = false
  }
}

// ── Email Submit ───────────────────────────────────────────────
async function submitEmail() {
  errMsg.value = ''

  if (!email.value.trim())    { errMsg.value = 'กรุณากรอกอีเมล'; return }
  if (password.value.length < 6) { errMsg.value = 'รหัสผ่านต้องมีอย่างน้อย 6 ตัวอักษร'; return }
  if (mode.value === 'register' && password.value !== confirmPassword.value) {
    errMsg.value = 'รหัสผ่านไม่ตรงกัน'
    return
  }

  loading.value = true
  try {
    if (mode.value === 'login') {
      const { error } = await supabase.auth.signInWithPassword({
        email: email.value.trim(),
        password: password.value,
      })
      if (error) {
        if (error.message.includes('Email not confirmed')) {
          // ส่ง OTP ใหม่ แล้วไป OTP step
          await supabase.auth.resend({ type: 'signup', email: email.value.trim() })
          step.value = 'otp'
          startCountdown()
        } else if (error.message.includes('Invalid login credentials')) {
          errMsg.value = 'อีเมลหรือรหัสผ่านไม่ถูกต้อง'
        } else {
          errMsg.value = error.message
        }
        return
      }
      // Login สำเร็จ
      step.value = 'success'
      setTimeout(closeDialog, 1500)

    } else {
      // Register
      const { error } = await supabase.auth.signUp({
        email:    email.value.trim(),
        password: password.value,
        options: {
          emailRedirectTo: `${window.location.origin}/auth/callback`,
        },
      })
      if (error) {
        if (error.message.includes('already registered') || error.message.includes('User already registered')) {
          errMsg.value = 'อีเมลนี้ลงทะเบียนแล้ว กรุณาเข้าสู่ระบบ'
          mode.value = 'login'
        } else {
          errMsg.value = error.message
        }
        return
      }
      // ส่ง OTP แล้ว → ไปหน้า OTP
      step.value = 'otp'
      otpDigits.value = Array(6).fill('')
      startCountdown()
    }
  } finally {
    loading.value = false
  }
}

// ── OTP ────────────────────────────────────────────────────────
function onOtpInput(index: number, event: Event) {
  const val = (event.target as HTMLInputElement).value.replace(/\D/g, '')
  otpDigits.value[index] = val.slice(-1)
  if (val && index < 5) {
    nextTick(() => otpRefs.value[index + 1]?.focus())
  }
  if (otpValue.value.length === 6) verifyOtp()
}

function onOtpKeydown(index: number, event: KeyboardEvent) {
  if (event.key === 'Backspace' && !otpDigits.value[index] && index > 0) {
    otpRefs.value[index - 1]?.focus()
  }
}

function onOtpPaste(event: ClipboardEvent) {
  event.preventDefault()
  const text = event.clipboardData?.getData('text').replace(/\D/g, '').slice(0, 6) ?? ''
  otpDigits.value = text.padEnd(6, '').split('')
  nextTick(() => {
    const focusIdx = Math.min(text.length, 5)
    otpRefs.value[focusIdx]?.focus()
  })
  if (text.length === 6) verifyOtp()
}

async function verifyOtp() {
  if (otpValue.value.length < 6) return
  loading.value = true
  errMsg.value  = ''
  try {
    const { error } = await supabase.auth.verifyOtp({
      email: email.value.trim(),
      token: otpValue.value,
      type:  mode.value === 'register' ? 'signup' : 'email',
    })
    if (error) {
      errMsg.value = error.message.includes('Token has expired')
        ? 'รหัส OTP หมดอายุ กรุณาขอรหัสใหม่'
        : error.message.includes('Invalid') || error.message.includes('invalid')
          ? 'รหัส OTP ไม่ถูกต้อง'
          : error.message
      otpDigits.value = Array(6).fill('')
      nextTick(() => otpRefs.value[0]?.focus())
      return
    }
    stopCountdown()
    step.value = 'success'
    setTimeout(closeDialog, 1500)
  } finally {
    loading.value = false
  }
}

async function resendOtp() {
  errMsg.value = ''
  loading.value = true
  try {
    await supabase.auth.resend({ type: 'signup', email: email.value.trim() })
    otpDigits.value = Array(6).fill('')
    nextTick(() => otpRefs.value[0]?.focus())
    startCountdown()
  } finally {
    loading.value = false
  }
}

// ── Forgot Password ────────────────────────────────────────────
async function sendForgotPassword() {
  if (!email.value.trim()) {
    errMsg.value = 'กรุณากรอกอีเมลก่อน'
    return
  }
  loading.value = true
  errMsg.value  = ''
  try {
    const { error } = await supabase.auth.resetPasswordForEmail(email.value.trim(), {
      redirectTo: `${window.location.origin}/auth/callback`,
    })
    if (error) { errMsg.value = error.message; return }
    errMsg.value = ''
    // แสดง toast แบบง่าย ๆ ผ่าน errMsg สีเขียว
    step.value = 'otp'
    otpDigits.value = Array(6).fill('')
    startCountdown()
  } finally {
    loading.value = false
  }
}
</script>

<style scoped>
.dialog-enter-active,
.dialog-leave-active { transition: opacity 0.2s ease; }
.dialog-enter-active .relative,
.dialog-leave-active .relative { transition: transform 0.2s ease, opacity 0.2s ease; }
.dialog-enter-from,
.dialog-leave-to { opacity: 0; }
.dialog-enter-from .relative,
.dialog-leave-to .relative { transform: scale(0.95) translateY(8px); opacity: 0; }
</style>
