<script setup lang="ts">
// ============================================================
// RoleForm.vue — Form กรอกข้อมูล Role (ชื่อ, สี, คำอธิบาย)
// Phase B-5 | Admin Module — Tour Booking System
//
// ใช้ใน RoleEditorPage เป็น Section แรก ก่อน PermissionMatrix
// ============================================================

import { useForm, useField } from 'vee-validate'
import * as yup from 'yup'
import { useRoleStore } from '@/stores/roleStore'

interface Props {
  initialValues?: {
    name?:        string
    color?:       string
    description?: string
  }
  excludeId?: string   // กรณี edit — exclude ตัวเองจาก unique check
  disabled?:  boolean
}

const props = withDefaults(defineProps<Props>(), {
  disabled: false,
})

const emit = defineEmits<{
  submit: [values: { name: string; color: string; description: string }]
}>()

const roleStore = useRoleStore()

// ── Color Palette (10 สีให้เลือก) ───────────────────────────
const COLOR_OPTIONS = [
  { hex: '#EF4444', label: 'แดง'     },
  { hex: '#F97316', label: 'ส้ม'     },
  { hex: '#EAB308', label: 'เหลือง'  },
  { hex: '#22C55E', label: 'เขียว'   },
  { hex: '#14B8A6', label: 'เขียวน้ำ'},
  { hex: '#3B82F6', label: 'น้ำเงิน' },
  { hex: '#8B5CF6', label: 'ม่วง'    },
  { hex: '#EC4899', label: 'ชมพู'    },
  { hex: '#6B7280', label: 'เทา'     },
  { hex: '#92400E', label: 'น้ำตาล'  },
]

// ── Validation Schema ─────────────────────────────────────────
const schema = yup.object({
  name: yup.string()
    .required('กรุณากรอกชื่อ Role')
    .min(2, 'ชื่อต้องมีอย่างน้อย 2 ตัวอักษร')
    .max(50, 'ชื่อต้องไม่เกิน 50 ตัวอักษร')
    .test('unique', 'ชื่อ Role นี้มีอยู่แล้ว', async (val) => {
      if (!val) return true
      return await roleStore.isNameUnique(val, props.excludeId)
    }),
  color: yup.string()
    .required('กรุณาเลือกสี')
    .matches(/^#[0-9A-Fa-f]{6}$/, 'รูปแบบสีไม่ถูกต้อง'),
  description: yup.string().max(200, 'คำอธิบายต้องไม่เกิน 200 ตัวอักษร'),
})

const { handleSubmit, resetForm } = useForm({
  validationSchema: schema,
  initialValues: {
    name:        props.initialValues?.name        ?? '',
    color:       props.initialValues?.color       ?? '#3B82F6',
    description: props.initialValues?.description ?? '',
  },
})

const { value: name,        errorMessage: nameError        } = useField<string>('name')
const { value: color,       errorMessage: colorError       } = useField<string>('color')
const { value: description, errorMessage: descriptionError } = useField<string>('description')

const onSubmit = handleSubmit((values) => {
  emit('submit', {
    name:        values.name,
    color:       values.color,
    description: values.description ?? '',
  })
})

defineExpose({ resetForm })
</script>

<template>
  <form class="space-y-4" @submit.prevent="onSubmit">

    <!-- ชื่อ Role -->
    <div class="form-control">
      <label class="label">
        <span class="label-text font-medium">
          ชื่อ Role <span class="text-error">*</span>
        </span>
      </label>
      <input
        v-model="name"
        type="text"
        placeholder="เช่น ฝ่ายการตลาด, ผู้ตรวจสอบ"
        class="input input-bordered w-full"
        :class="{ 'input-error': nameError }"
        :disabled="disabled"
        maxlength="50"
      />
      <label v-if="nameError" class="label">
        <span class="label-text-alt text-error">{{ nameError }}</span>
      </label>
    </div>

    <!-- สี -->
    <div class="form-control">
      <label class="label">
        <span class="label-text font-medium">
          สี <span class="text-error">*</span>
        </span>
      </label>
      <div class="flex flex-wrap gap-2">
        <button
          v-for="opt in COLOR_OPTIONS"
          :key="opt.hex"
          type="button"
          class="w-8 h-8 rounded-full border-2 transition-all hover:scale-110"
          :class="color === opt.hex
            ? 'border-base-content scale-110 shadow-md'
            : 'border-transparent'"
          :style="{ backgroundColor: opt.hex }"
          :title="opt.label"
          :disabled="disabled"
          @click="color = opt.hex"
        />
        <!-- Custom hex input -->
        <div class="flex items-center gap-1">
          <span class="text-xs text-base-content/50">หรือ</span>
          <input
            v-model="color"
            type="color"
            class="w-8 h-8 rounded cursor-pointer border border-base-300"
            :disabled="disabled"
            title="เลือกสีเอง"
          />
        </div>
      </div>
      <!-- Preview -->
      <div class="mt-2 flex items-center gap-2">
        <span class="text-xs text-base-content/50">Preview:</span>
        <span
          class="inline-flex items-center gap-1 rounded-full px-3 py-1 text-xs font-medium border"
          :style="{
            backgroundColor: color + '26',
            color:           color,
            borderColor:     color + '4D',
          }"
        >
          <span class="w-2 h-2 rounded-full" :style="{ backgroundColor: color }" />
          {{ name || 'ชื่อ Role' }}
        </span>
      </div>
      <label v-if="colorError" class="label">
        <span class="label-text-alt text-error">{{ colorError }}</span>
      </label>
    </div>

    <!-- คำอธิบาย -->
    <div class="form-control">
      <label class="label">
        <span class="label-text font-medium">คำอธิบาย</span>
        <span class="label-text-alt text-base-content/40">{{ description?.length ?? 0 }}/200</span>
      </label>
      <textarea
        v-model="description"
        class="textarea textarea-bordered w-full"
        :class="{ 'textarea-error': descriptionError }"
        placeholder="อธิบายหน้าที่ของ Role นี้ เช่น ดูแลโซเชียลมีเดียและบทความ"
        rows="2"
        maxlength="200"
        :disabled="disabled"
      />
      <label v-if="descriptionError" class="label">
        <span class="label-text-alt text-error">{{ descriptionError }}</span>
      </label>
    </div>

    <!-- Submit (optional slot — RoleEditorPage จัดการปุ่มเอง) -->
    <slot name="actions" :submit="onSubmit" />
  </form>
</template>
