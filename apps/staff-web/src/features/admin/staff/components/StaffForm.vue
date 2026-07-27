<script setup lang="ts">
// ============================================================
// StaffForm.vue — Form กรอกข้อมูล Staff
// Phase C-4 | Admin Module — Tour Booking System
//
// รองรับ 2 mode:
//   mode="create" → แสดง email + password fields
//   mode="edit"   → ซ่อน email + password (แก้ผ่าน Auth Dashboard)
//
// ใช้ใน StaffCreatePage, StaffEditPage:
//   <StaffForm mode="create" @submit="onSubmit">
//     <template #actions="{ submit }" />
//   </StaffForm>
// ============================================================

import { useForm, useField } from 'vee-validate'
import * as yup from 'yup'
import { useStaffStore } from '@/stores/staffStore'

function debounceAsync<T>(fn: (...args: any[]) => Promise<T>, delay: number) {
  let timer: ReturnType<typeof setTimeout>
  return (...args: any[]): Promise<T> =>
    new Promise((resolve) => {
      clearTimeout(timer)
      timer = setTimeout(() => resolve(fn(...args)), delay)
    })
}

type Mode = 'create' | 'edit'

interface InitialValues {
  email?:          string
  first_name_th?:  string
  last_name_th?:   string
  first_name_en?:  string
  last_name_en?:   string
  phone?:          string
  employee_code?:  string
  department?:     string
  position?:       string
  phone_internal?: string
  start_date?:     string
  notes?:          string
}

interface Props {
  mode:           Mode
  initialValues?: InitialValues
  excludeId?:     string    // กรณี edit — exclude self จาก email unique check
  disabled?:      boolean
}

const props = withDefaults(defineProps<Props>(), {
  disabled: false,
})

const emit = defineEmits<{
  submit: [values: {
    email?:          string
    password?:       string
    first_name_th:   string
    last_name_th:    string
    first_name_en?:  string
    last_name_en?:   string
    phone?:          string
    employee_code?:  string
    department?:     string
    position?:       string
    phone_internal?: string
    start_date?:     string
    notes?:          string
  }]
}>()

const staffStore = useStaffStore()

const checkEmailUnique = debounceAsync(
  (val: string, excludeId?: string) => staffStore.isEmailUnique(val, excludeId),
  500,
)

// ── Validation Schema ─────────────────────────────────────
const createSchema = yup.object({
  email: yup.string()
    .required('กรุณากรอกอีเมล')
    .email('รูปแบบอีเมลไม่ถูกต้อง')
    .test('unique', 'อีเมลนี้มีในระบบแล้ว', async (val) => {
      if (!val) return true
      return await checkEmailUnique(val, props.excludeId)
    }),
  password: yup.string()
    .required('กรุณากรอกรหัสผ่าน')
    .min(8, 'รหัสผ่านต้องมีอย่างน้อย 8 ตัวอักษร'),
  first_name_th: yup.string().required('กรุณากรอกชื่อ').max(100),
  last_name_th:  yup.string().required('กรุณากรอกนามสกุล').max(100),
  first_name_en: yup.string().max(100),
  last_name_en:  yup.string().max(100),
  phone:         yup.string().matches(/^[0-9\-+() ]*$/, 'รูปแบบเบอร์โทรไม่ถูกต้อง').max(20),
  employee_code: yup.string().max(20),
  department:    yup.string().max(100),
  position:      yup.string().max(100),
  phone_internal: yup.string().max(20),
  start_date:    yup.string(),
  notes:         yup.string().max(500),
})

const editSchema = createSchema.omit(['email', 'password'])

const { handleSubmit, resetForm } = useForm({
  validationSchema: props.mode === 'create' ? createSchema : editSchema,
  initialValues: {
    email:          props.initialValues?.email          ?? '',
    password:       '',
    first_name_th:  props.initialValues?.first_name_th  ?? '',
    last_name_th:   props.initialValues?.last_name_th   ?? '',
    first_name_en:  props.initialValues?.first_name_en  ?? '',
    last_name_en:   props.initialValues?.last_name_en   ?? '',
    phone:          props.initialValues?.phone          ?? '',
    employee_code:  props.initialValues?.employee_code  ?? '',
    department:     props.initialValues?.department     ?? '',
    position:       props.initialValues?.position       ?? '',
    phone_internal: props.initialValues?.phone_internal ?? '',
    start_date:     props.initialValues?.start_date     ?? '',
    notes:          props.initialValues?.notes          ?? '',
  },
})

const { value: email,          errorMessage: emailError         } = useField<string>('email')
const { value: password,       errorMessage: passwordError      } = useField<string>('password')
const { value: first_name_th,  errorMessage: firstNameThError   } = useField<string>('first_name_th')
const { value: last_name_th,   errorMessage: lastNameThError    } = useField<string>('last_name_th')
const { value: first_name_en  } = useField<string>('first_name_en')
const { value: last_name_en   } = useField<string>('last_name_en')
const { value: phone,          errorMessage: phoneError         } = useField<string>('phone')
const { value: employee_code,  errorMessage: empCodeError       } = useField<string>('employee_code')
const { value: department     } = useField<string>('department')
const { value: position       } = useField<string>('position')
const { value: phone_internal } = useField<string>('phone_internal')
const { value: start_date     } = useField<string>('start_date')
const { value: notes,          errorMessage: notesError         } = useField<string>('notes')

const onSubmit = handleSubmit((values) => {
  emit('submit', {
    ...(props.mode === 'create' ? { email: values.email, password: values.password } : {}),
    first_name_th:  values.first_name_th,
    last_name_th:   values.last_name_th,
    first_name_en:  values.first_name_en  || undefined,
    last_name_en:   values.last_name_en   || undefined,
    phone:          values.phone          || undefined,
    employee_code:  values.employee_code  || undefined,
    department:     values.department     || undefined,
    position:       values.position       || undefined,
    phone_internal: values.phone_internal || undefined,
    start_date:     values.start_date     || undefined,
    notes:          values.notes          || undefined,
  })
})

defineExpose({ resetForm })
</script>

<template>
  <form class="space-y-5" @submit.prevent="onSubmit">

    <!-- ── Account (Create only) ──────────────────────────── -->
    <template v-if="mode === 'create'">
      <div class="divider text-sm text-base-content/40 my-0">ข้อมูลบัญชี</div>

      <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
        <!-- Email -->
        <div class="form-control sm:col-span-2">
          <label class="label">
            <span class="label-text font-medium">อีเมล <span class="text-error">*</span></span>
          </label>
          <input
            v-model="email"
            type="email"
            placeholder="staff@example.com"
            class="input input-bordered w-full"
            :class="{ 'input-error': emailError }"
            :disabled="disabled"
          />
          <label v-if="emailError" class="label">
            <span class="label-text-alt text-error">{{ emailError }}</span>
          </label>
        </div>

        <!-- Password -->
        <div class="form-control sm:col-span-2">
          <label class="label">
            <span class="label-text font-medium">รหัสผ่าน <span class="text-error">*</span></span>
          </label>
          <input
            v-model="password"
            type="password"
            placeholder="อย่างน้อย 8 ตัวอักษร"
            class="input input-bordered w-full"
            :class="{ 'input-error': passwordError }"
            :disabled="disabled"
          />
          <label v-if="passwordError" class="label">
            <span class="label-text-alt text-error">{{ passwordError }}</span>
          </label>
        </div>
      </div>
    </template>

    <!-- ── ชื่อ-นามสกุล ────────────────────────────────────── -->
    <div class="divider text-sm text-base-content/40 my-0">ข้อมูลส่วนตัว</div>

    <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
      <!-- ชื่อ TH -->
      <div class="form-control">
        <label class="label">
          <span class="label-text font-medium">ชื่อ (ภาษาไทย) <span class="text-error">*</span></span>
        </label>
        <input
          v-model="first_name_th"
          type="text"
          placeholder="เช่น สมชาย"
          class="input input-bordered w-full"
          :class="{ 'input-error': firstNameThError }"
          :disabled="disabled"
        />
        <label v-if="firstNameThError" class="label">
          <span class="label-text-alt text-error">{{ firstNameThError }}</span>
        </label>
      </div>

      <!-- นามสกุล TH -->
      <div class="form-control">
        <label class="label">
          <span class="label-text font-medium">นามสกุล (ภาษาไทย) <span class="text-error">*</span></span>
        </label>
        <input
          v-model="last_name_th"
          type="text"
          placeholder="เช่น ใจดี"
          class="input input-bordered w-full"
          :class="{ 'input-error': lastNameThError }"
          :disabled="disabled"
        />
        <label v-if="lastNameThError" class="label">
          <span class="label-text-alt text-error">{{ lastNameThError }}</span>
        </label>
      </div>

      <!-- ชื่อ EN -->
      <div class="form-control">
        <label class="label">
          <span class="label-text font-medium">First Name (English)</span>
        </label>
        <input
          v-model="first_name_en"
          type="text"
          placeholder="Somchai"
          class="input input-bordered w-full"
          :disabled="disabled"
        />
      </div>

      <!-- นามสกุล EN -->
      <div class="form-control">
        <label class="label">
          <span class="label-text font-medium">Last Name (English)</span>
        </label>
        <input
          v-model="last_name_en"
          type="text"
          placeholder="Jaidee"
          class="input input-bordered w-full"
          :disabled="disabled"
        />
      </div>

      <!-- เบอร์โทรส่วนตัว -->
      <div class="form-control">
        <label class="label">
          <span class="label-text font-medium">เบอร์โทรศัพท์</span>
        </label>
        <input
          v-model="phone"
          type="tel"
          placeholder="08x-xxx-xxxx"
          class="input input-bordered w-full"
          :class="{ 'input-error': phoneError }"
          :disabled="disabled"
        />
        <label v-if="phoneError" class="label">
          <span class="label-text-alt text-error">{{ phoneError }}</span>
        </label>
      </div>
    </div>

    <!-- ── ข้อมูลงาน ──────────────────────────────────────── -->
    <div class="divider text-sm text-base-content/40 my-0">ข้อมูลการทำงาน</div>

    <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
      <!-- รหัสพนักงาน -->
      <div class="form-control">
        <label class="label">
          <span class="label-text font-medium">รหัสพนักงาน</span>
        </label>
        <input
          v-model="employee_code"
          type="text"
          placeholder="EMP-001"
          class="input input-bordered w-full"
          :class="{ 'input-error': empCodeError }"
          :disabled="disabled"
          maxlength="20"
        />
        <label v-if="empCodeError" class="label">
          <span class="label-text-alt text-error">{{ empCodeError }}</span>
        </label>
      </div>

      <!-- วันที่เริ่มงาน -->
      <div class="form-control">
        <label class="label">
          <span class="label-text font-medium">วันที่เริ่มงาน</span>
        </label>
        <input
          v-model="start_date"
          type="date"
          class="input input-bordered w-full"
          :disabled="disabled"
        />
      </div>

      <!-- แผนก -->
      <div class="form-control">
        <label class="label">
          <span class="label-text font-medium">แผนก</span>
        </label>
        <input
          v-model="department"
          type="text"
          placeholder="เช่น ฝ่ายขาย, ไกด์"
          class="input input-bordered w-full"
          :disabled="disabled"
          maxlength="100"
        />
      </div>

      <!-- ตำแหน่ง -->
      <div class="form-control">
        <label class="label">
          <span class="label-text font-medium">ตำแหน่ง</span>
        </label>
        <input
          v-model="position"
          type="text"
          placeholder="เช่น หัวหน้าฝ่ายขาย"
          class="input input-bordered w-full"
          :disabled="disabled"
          maxlength="100"
        />
      </div>

      <!-- เบอร์ภายใน -->
      <div class="form-control">
        <label class="label">
          <span class="label-text font-medium">เบอร์โทรภายใน</span>
        </label>
        <input
          v-model="phone_internal"
          type="text"
          placeholder="101"
          class="input input-bordered w-full"
          :disabled="disabled"
          maxlength="20"
        />
      </div>
    </div>

    <!-- หมายเหตุ -->
    <div class="form-control">
      <label class="label">
        <span class="label-text font-medium">หมายเหตุ (Admin เท่านั้น)</span>
        <span class="label-text-alt text-base-content/40">{{ notes?.length ?? 0 }}/500</span>
      </label>
      <textarea
        v-model="notes"
        class="textarea textarea-bordered w-full"
        :class="{ 'textarea-error': notesError }"
        placeholder="บันทึกภายใน เช่น ทักษะพิเศษ, เงื่อนไขพิเศษ"
        rows="2"
        maxlength="500"
        :disabled="disabled"
      />
      <label v-if="notesError" class="label">
        <span class="label-text-alt text-error">{{ notesError }}</span>
      </label>
    </div>

    <!-- Actions Slot -->
    <slot name="actions" :submit="onSubmit" />
  </form>
</template>
