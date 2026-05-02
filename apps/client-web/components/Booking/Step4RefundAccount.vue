<template>
  <div class="max-w-2xl mx-auto px-4 py-6 space-y-6">

    <!-- ─── Header ────────────────────────────────────────────────────────── -->
    <div>
      <h2 class="text-xl font-bold text-forest">บัญชีสำหรับคืนเงิน</h2>
      <p class="text-sm text-slate-500 mt-1 leading-relaxed">
        ใช้เฉพาะกรณียกเลิก หรือปรับเปลี่ยนการจอง — ข้อมูลนี้จะไม่ถูกนำไปเรียกเก็บเงิน
      </p>
    </div>

    <!-- ─── Method selector ───────────────────────────────────────────────── -->
    <div class="grid grid-cols-2 gap-3">
      <button
        class="border-2 rounded-2xl p-4 flex flex-col items-center gap-2 transition-all duration-200"
        :class="form.type === 'bank'
          ? 'border-primary bg-green-50 shadow-sm'
          : 'border-slate-200 bg-white hover:border-primary/50'"
        @click="form.type = 'bank'"
      >
        <div
          class="w-10 h-10 rounded-full flex items-center justify-center"
          :class="form.type === 'bank' ? 'bg-primary/10' : 'bg-slate-100'"
        >
          <Building2 :size="20" :class="form.type === 'bank' ? 'text-primary' : 'text-slate-400'" />
        </div>
        <span class="text-sm font-bold" :class="form.type === 'bank' ? 'text-forest' : 'text-slate-500'">
          โอนผ่านธนาคาร
        </span>
      </button>

      <button
        class="border-2 rounded-2xl p-4 flex flex-col items-center gap-2 transition-all duration-200"
        :class="form.type === 'promptpay'
          ? 'border-primary bg-green-50 shadow-sm'
          : 'border-slate-200 bg-white hover:border-primary/50'"
        @click="form.type = 'promptpay'"
      >
        <div
          class="w-10 h-10 rounded-full flex items-center justify-center"
          :class="form.type === 'promptpay' ? 'bg-primary/10' : 'bg-slate-100'"
        >
          <Smartphone :size="20" :class="form.type === 'promptpay' ? 'text-primary' : 'text-slate-400'" />
        </div>
        <span class="text-sm font-bold" :class="form.type === 'promptpay' ? 'text-forest' : 'text-slate-500'">
          พร้อมเพย์
        </span>
      </button>
    </div>

    <!-- ─── Bank Transfer Form ────────────────────────────────────────────── -->
    <Transition name="fade-slide">
      <div v-if="form.type === 'bank'" class="space-y-5">

        <!-- Bank grid -->
        <div>
          <label class="text-sm font-bold text-forest mb-3 block">เลือกธนาคาร <span class="text-red-500">*</span></label>
          <div class="grid grid-cols-4 gap-2">
            <button
              v-for="bank in banks"
              :key="bank.code"
              class="flex flex-col items-center gap-1.5 p-2.5 rounded-xl border-2 transition-all duration-150"
              :class="form.bankCode === bank.code
                ? 'border-primary shadow-sm'
                : 'border-slate-200 hover:border-primary/50'"
              @click="selectBank(bank)"
            >
              <div
                class="w-8 h-8 rounded-full flex items-center justify-center text-xs font-extrabold"
                :style="{ backgroundColor: bank.color, color: bank.textColor }"
              >
                {{ bank.abbr }}
              </div>
              <span class="text-[10px] text-slate-500 text-center leading-tight">{{ bank.shortName }}</span>
            </button>
          </div>
          <p v-if="errors.bankCode" class="text-red-500 text-xs mt-1.5">{{ errors.bankCode }}</p>
        </div>

        <!-- Account number -->
        <div>
          <label class="text-sm font-bold text-forest mb-1.5 block">
            เลขที่บัญชี <span class="text-red-500">*</span>
          </label>
          <input
            v-model="form.accountNumber"
            type="text"
            inputmode="numeric"
            placeholder="xxx-x-xxxxx-x"
            maxlength="20"
            class="w-full border rounded-xl px-4 py-3 text-sm font-mono text-forest focus:ring-2 focus:ring-primary focus:border-primary outline-none transition"
            :class="errors.accountNumber ? 'border-red-400' : 'border-slate-300'"
          />
          <p v-if="errors.accountNumber" class="text-red-500 text-xs mt-1">{{ errors.accountNumber }}</p>
        </div>

        <!-- Account name -->
        <div>
          <label class="text-sm font-bold text-forest mb-1.5 block">
            ชื่อบัญชี <span class="text-red-500">*</span>
          </label>
          <input
            v-model="form.accountName"
            type="text"
            placeholder="ชื่อ-นามสกุล ตามสมุดบัญชี"
            class="w-full border rounded-xl px-4 py-3 text-sm text-forest focus:ring-2 focus:ring-primary focus:border-primary outline-none transition"
            :class="errors.accountName ? 'border-red-400' : 'border-slate-300'"
          />
          <p v-if="errors.accountName" class="text-red-500 text-xs mt-1">{{ errors.accountName }}</p>
        </div>

        <!-- Preview card -->
        <div v-if="form.bankCode && form.accountNumber && form.accountName" class="bg-slate-50 rounded-2xl p-4 flex items-center gap-3">
          <div
            class="w-10 h-10 rounded-full flex items-center justify-center text-xs font-extrabold shrink-0"
            :style="{ backgroundColor: selectedBankColor, color: selectedBankTextColor }"
          >
            {{ selectedBankAbbr }}
          </div>
          <div class="min-w-0">
            <p class="text-sm font-bold text-forest truncate">{{ form.accountName }}</p>
            <p class="text-xs text-slate-500">{{ form.bankName }} · {{ form.accountNumber }}</p>
          </div>
          <CheckCircle2 :size="18" class="text-emerald-500 shrink-0 ml-auto" />
        </div>

      </div>
    </Transition>

    <!-- ─── PromptPay Form ─────────────────────────────────────────────────── -->
    <Transition name="fade-slide">
      <div v-if="form.type === 'promptpay'" class="space-y-5">

        <!-- PromptPay ID -->
        <div>
          <label class="text-sm font-bold text-forest mb-1.5 block">
            หมายเลขพร้อมเพย์ <span class="text-red-500">*</span>
          </label>
          <p class="text-xs text-slate-400 mb-2">เบอร์โทรศัพท์ (10 หลัก) หรือเลขบัตรประชาชน (13 หลัก)</p>
          <input
            v-model="form.promptpayId"
            type="text"
            inputmode="numeric"
            placeholder="0812345678 หรือ 1-2345-67890-12-3"
            maxlength="17"
            class="w-full border rounded-xl px-4 py-3 text-sm font-mono text-forest focus:ring-2 focus:ring-primary focus:border-primary outline-none transition"
            :class="errors.promptpayId ? 'border-red-400' : 'border-slate-300'"
          />
          <p v-if="errors.promptpayId" class="text-red-500 text-xs mt-1">{{ errors.promptpayId }}</p>
        </div>

        <!-- Account name -->
        <div>
          <label class="text-sm font-bold text-forest mb-1.5 block">
            ชื่อบัญชีพร้อมเพย์ <span class="text-red-500">*</span>
          </label>
          <input
            v-model="form.accountName"
            type="text"
            placeholder="ชื่อ-นามสกุล ที่ผูกกับพร้อมเพย์"
            class="w-full border rounded-xl px-4 py-3 text-sm text-forest focus:ring-2 focus:ring-primary focus:border-primary outline-none transition"
            :class="errors.accountName ? 'border-red-400' : 'border-slate-300'"
          />
          <p v-if="errors.accountName" class="text-red-500 text-xs mt-1">{{ errors.accountName }}</p>
        </div>

        <!-- Preview -->
        <div v-if="form.promptpayId && form.accountName" class="bg-slate-50 rounded-2xl p-4 flex items-center gap-3">
          <div class="w-10 h-10 rounded-full bg-[#1a1f71] flex items-center justify-center shrink-0">
            <Smartphone :size="18" class="text-white" />
          </div>
          <div class="min-w-0">
            <p class="text-sm font-bold text-forest truncate">{{ form.accountName }}</p>
            <p class="text-xs text-slate-500">พร้อมเพย์ · {{ form.promptpayId }}</p>
          </div>
          <CheckCircle2 :size="18" class="text-emerald-500 shrink-0 ml-auto" />
        </div>

      </div>
    </Transition>

    <!-- ─── Info notice ────────────────────────────────────────────────────── -->
    <div class="bg-blue-50 border border-blue-100 rounded-2xl px-4 py-3 flex items-start gap-2.5 text-xs text-blue-700">
      <Info :size="15" class="shrink-0 mt-0.5" />
      <p class="leading-relaxed">
        ข้อมูลบัญชีนี้จะถูกเก็บไว้สำหรับกรณียกเลิกทริปเท่านั้น
        ไม่มีการหักเงินอัตโนมัติใดๆ ทั้งสิ้น
      </p>
    </div>

    <!-- ─── Error ──────────────────────────────────────────────────────────── -->
    <p v-if="submitError" class="text-red-500 text-sm text-center font-medium">
      {{ submitError }}
    </p>

    <!-- ─── Buttons ───────────────────────────────────────────────────────── -->
    <div class="flex gap-3">
      <button
        class="flex-1 border-2 border-slate-300 text-slate-600 font-semibold py-3.5 rounded-2xl text-sm hover:border-primary hover:text-primary transition"
        @click="emit('back')"
      >← ย้อนกลับ</button>

      <button
        class="flex-1 bg-primary text-white font-bold py-3.5 rounded-2xl text-sm hover:bg-leaf transition-colors shadow-sm"
        @click="handleNext"
      >
        ถัดไป: สรุปการจอง →
      </button>
    </div>

  </div>
</template>

<script setup lang="ts">
import { Building2, Smartphone, CheckCircle2, Info } from 'lucide-vue-next'
import type { RefundBankInfo } from '~/types/booking'

const props = defineProps<{
  modelValue: RefundBankInfo | null
}>()

const emit = defineEmits<{
  'update:modelValue': [val: RefundBankInfo]
  'next': []
  'back': []
}>()

// ─── Bank list ────────────────────────────────────────────────────────────────
const banks = [
  { code: 'KBANK', name: 'ธนาคารกสิกรไทย',         shortName: 'กสิกรไทย',    abbr: 'KBA', color: '#138f2d', textColor: '#fff' },
  { code: 'SCB',   name: 'ธนาคารไทยพาณิชย์',       shortName: 'ไทยพาณิชย์',  abbr: 'SCB', color: '#4e2d8c', textColor: '#fff' },
  { code: 'KTB',   name: 'ธนาคารกรุงไทย',           shortName: 'กรุงไทย',     abbr: 'KTB', color: '#1ba5e1', textColor: '#fff' },
  { code: 'BBL',   name: 'ธนาคารกรุงเทพ',           shortName: 'กรุงเทพ',     abbr: 'BBL', color: '#1e4598', textColor: '#fff' },
  { code: 'TTB',   name: 'ธนาคารทหารไทยธนชาต',     shortName: 'ทหารไทยธนชาต', abbr: 'TTB', color: '#fc4f1f', textColor: '#fff' },
  { code: 'BAY',   name: 'ธนาคารกรุงศรีอยุธยา',    shortName: 'กรุงศรี',     abbr: 'BAY', color: '#fec43b', textColor: '#333' },
  { code: 'GSB',   name: 'ธนาคารออมสิน',            shortName: 'ออมสิน',      abbr: 'GSB', color: '#eb198d', textColor: '#fff' },
  { code: 'BAAC',  name: 'ธนาคารเพื่อการเกษตรฯ',   shortName: 'ธ.ก.ส.',     abbr: 'BAAC', color: '#4b9b1f', textColor: '#fff' },
]

// ─── Form state ───────────────────────────────────────────────────────────────
const form = reactive<RefundBankInfo>({
  type: props.modelValue?.type ?? 'bank',
  bankName: props.modelValue?.bankName ?? '',
  bankCode: props.modelValue?.bankCode ?? '',
  accountNumber: props.modelValue?.accountNumber ?? '',
  accountName: props.modelValue?.accountName ?? '',
  promptpayId: props.modelValue?.promptpayId ?? '',
})

const errors = reactive<Record<string, string>>({})
const submitError = ref('')

// ─── Bank helpers ─────────────────────────────────────────────────────────────
function selectBank(bank: typeof banks[0]) {
  form.bankCode = bank.code
  form.bankName = bank.name
}

const selectedBank = computed(() => banks.find(b => b.code === form.bankCode))
const selectedBankColor     = computed(() => selectedBank.value?.color     ?? '#ccc')
const selectedBankTextColor = computed(() => selectedBank.value?.textColor ?? '#333')
const selectedBankAbbr      = computed(() => selectedBank.value?.abbr      ?? '?')

// ─── Validation ───────────────────────────────────────────────────────────────
function validate(): boolean {
  Object.keys(errors).forEach(k => delete errors[k])
  submitError.value = ''

  if (form.type === 'bank') {
    if (!form.bankCode)      errors.bankCode = 'กรุณาเลือกธนาคาร'
    if (!form.accountNumber) errors.accountNumber = 'กรุณากรอกเลขที่บัญชี'
    else if (!/^\d[\d-]{7,18}\d$/.test(form.accountNumber.replace(/\s/g, '')))
      errors.accountNumber = 'รูปแบบเลขที่บัญชีไม่ถูกต้อง'
    if (!form.accountName)   errors.accountName = 'กรุณากรอกชื่อบัญชี'
  } else {
    const pid = form.promptpayId.replace(/[-\s]/g, '')
    if (!form.promptpayId)
      errors.promptpayId = 'กรุณากรอกหมายเลขพร้อมเพย์'
    else if (pid.length !== 10 && pid.length !== 13)
      errors.promptpayId = 'ต้องเป็นเบอร์โทร 10 หลัก หรือเลขบัตรประชาชน 13 หลัก'
    if (!form.accountName)
      errors.accountName = 'กรุณากรอกชื่อบัญชี'
  }

  return Object.keys(errors).length === 0
}

// ─── Submit ───────────────────────────────────────────────────────────────────
function handleNext() {
  if (!validate()) return
  emit('update:modelValue', { ...form })
  emit('next')
}
</script>

<style scoped>
.fade-slide-enter-active,
.fade-slide-leave-active { transition: all 0.2s ease; }
.fade-slide-enter-from   { opacity: 0; transform: translateY(6px); }
.fade-slide-leave-to     { opacity: 0; transform: translateY(-4px); }
</style>
