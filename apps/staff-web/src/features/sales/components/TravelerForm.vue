<script setup lang="ts">
// ============================================================
// TravelerForm.vue — ฟอร์มกรอกข้อมูลผู้เดินทาง (1 คน)
// Sales Module | Staff Web — Tour Booking System
//
// Usage:
//   <TravelerForm v-model="traveler" :index="0" @remove="..." />
// ============================================================

import { computed, onMounted } from 'vue'
import type { Traveler } from '@/stores/bookingStore'
import { useMasterDataStore } from '@/stores/masterDataStore'

const masterData = useMasterDataStore()
onMounted(() => masterData.ensureLoaded())

const props = defineProps<{
  modelValue: Omit<Traveler, 'id' | 'booking_id'>
  index:      number
  canRemove?: boolean
  disabled?:  boolean
}>()

const emit = defineEmits<{
  (e: 'update:modelValue', v: Omit<Traveler, 'id' | 'booking_id'>): void
  (e: 'remove'): void
}>()

const traveler = computed({
  get: () => props.modelValue,
  set: (v) => emit('update:modelValue', v),
})

function patch(field: keyof Omit<Traveler, 'id' | 'booking_id'>, value: any) {
  emit('update:modelValue', { ...props.modelValue, [field]: value })
}

const typeLabel = computed(() => {
  const t = props.modelValue.age_type
  if (t === 'adult')  return 'ผู้ใหญ่'
  if (t === 'child')  return 'เด็ก'
  if (t === 'infant') return 'ทารก'
  return t
})

const TITLES = ['นาย', 'นาง', 'นางสาว', 'Mr.', 'Mrs.', 'Ms.', 'Master', 'Miss']
</script>

<template>
  <div class="card bg-base-100 border border-base-200">
    <div class="card-body p-4 gap-4">

      <!-- Header -->
      <div class="flex items-center justify-between">
        <div class="font-medium text-sm">
          ผู้เดินทางที่ {{ index + 1 }}
          <span class="ml-2 badge badge-sm badge-outline">{{ typeLabel }}</span>
        </div>
        <button
          v-if="canRemove"
          type="button"
          class="btn btn-ghost btn-xs text-error"
          :disabled="disabled"
          @click="$emit('remove')"
        >
          ลบ
        </button>
      </div>

      <div class="grid grid-cols-1 sm:grid-cols-2 gap-3">

        <!-- Traveler type -->
        <div class="form-control">
          <label class="label py-0"><span class="label-text text-xs">ประเภท</span></label>
          <select
            :value="modelValue.age_type"
            :disabled="disabled"
            class="select select-bordered select-sm"
            @change="patch('age_type', ($event.target as HTMLSelectElement).value)"
          >
            <option value="adult">ผู้ใหญ่</option>
            <option value="child">เด็ก</option>
            <option value="infant">ทารก</option>
          </select>
        </div>

        <!-- คำนำหน้า -->
        <div class="form-control">
          <label class="label py-0"><span class="label-text text-xs">คำนำหน้า</span></label>
          <select
            :value="modelValue.title"
            :disabled="disabled"
            class="select select-bordered select-sm"
            @change="patch('title', ($event.target as HTMLSelectElement).value)"
          >
            <option v-for="t in TITLES" :key="t" :value="t">{{ t }}</option>
          </select>
        </div>

        <!-- ชื่อภาษาไทย -->
        <div class="form-control">
          <label class="label py-0"><span class="label-text text-xs">ชื่อ (ภาษาไทย)</span></label>
          <input
            :value="modelValue.first_name_th"
            :disabled="disabled"
            type="text"
            class="input input-bordered input-sm"
            placeholder="ชื่อ"
            @input="patch('first_name_th', ($event.target as HTMLInputElement).value)"
          />
        </div>

        <div class="form-control">
          <label class="label py-0"><span class="label-text text-xs">นามสกุล (ภาษาไทย)</span></label>
          <input
            :value="modelValue.last_name_th"
            :disabled="disabled"
            type="text"
            class="input input-bordered input-sm"
            placeholder="นามสกุล"
            @input="patch('last_name_th', ($event.target as HTMLInputElement).value)"
          />
        </div>

        <!-- ชื่อภาษาอังกฤษ -->
        <div class="form-control">
          <label class="label py-0"><span class="label-text text-xs">First Name (EN)</span></label>
          <input
            :value="modelValue.first_name_en"
            :disabled="disabled"
            type="text"
            class="input input-bordered input-sm"
            placeholder="FIRSTNAME"
            @input="patch('first_name_en', ($event.target as HTMLInputElement).value.toUpperCase())"
          />
        </div>

        <div class="form-control">
          <label class="label py-0"><span class="label-text text-xs">Last Name (EN)</span></label>
          <input
            :value="modelValue.last_name_en"
            :disabled="disabled"
            type="text"
            class="input input-bordered input-sm"
            placeholder="LASTNAME"
            @input="patch('last_name_en', ($event.target as HTMLInputElement).value.toUpperCase())"
          />
        </div>

        <!-- Gender -->
        <div class="form-control">
          <label class="label py-0"><span class="label-text text-xs">เพศ</span></label>
          <select
            :value="modelValue.gender"
            :disabled="disabled"
            class="select select-bordered select-sm"
            @change="patch('gender', ($event.target as HTMLSelectElement).value)"
          >
            <option value="male">ชาย</option>
            <option value="female">หญิง</option>
            <option value="other">อื่น ๆ</option>
          </select>
        </div>

        <!-- วันเกิด -->
        <div class="form-control">
          <label class="label py-0"><span class="label-text text-xs">วันเกิด</span></label>
          <input
            :value="modelValue.date_of_birth ?? ''"
            :disabled="disabled"
            type="date"
            class="input input-bordered input-sm"
            @input="patch('date_of_birth', ($event.target as HTMLInputElement).value || null)"
          />
        </div>

        <!-- เลขพาสปอร์ต -->
        <div class="form-control">
          <label class="label py-0"><span class="label-text text-xs">เลขพาสปอร์ต</span></label>
          <input
            :value="modelValue.passport_number ?? ''"
            :disabled="disabled"
            type="text"
            class="input input-bordered input-sm"
            placeholder="AA1234567"
            @input="patch('passport_number', ($event.target as HTMLInputElement).value || null)"
          />
        </div>

        <!-- เบอร์โทร -->
        <div class="form-control">
          <label class="label py-0"><span class="label-text text-xs">เบอร์โทร</span></label>
          <input
            :value="modelValue.phone ?? ''"
            :disabled="disabled"
            type="tel"
            class="input input-bordered input-sm"
            placeholder="08x-xxx-xxxx"
            @input="patch('phone', ($event.target as HTMLInputElement).value || null)"
          />
        </div>

        <!-- อาหารพิเศษ -->
        <div class="form-control">
          <label class="label py-0"><span class="label-text text-xs">อาหารพิเศษ</span></label>
          <select
            :value="modelValue.special_food ?? 'none'"
            :disabled="disabled || masterData.loading"
            class="select select-bordered select-sm"
            @change="patch('special_food', ($event.target as HTMLSelectElement).value)"
          >
            <option
              v-for="opt in masterData.foodOptions"
              :key="opt.code"
              :value="opt.code"
            >
              {{ opt.icon }} {{ opt.label_th }}
            </option>
          </select>
        </div>

        <!-- รายละเอียดถ้าแพ้อาหาร / ความต้องการอื่น -->
        <div
          v-if="['allergy','other'].includes(modelValue.special_food ?? '')"
          class="form-control"
        >
          <label class="label py-0">
            <span class="label-text text-xs">
              {{ modelValue.special_food === 'allergy' ? 'รายละเอียดสิ่งที่แพ้ *' : 'รายละเอียดเพิ่มเติม' }}
            </span>
          </label>
          <input
            :value="(modelValue as any).food_allergy_detail ?? ''"
            :disabled="disabled"
            type="text"
            class="input input-bordered input-sm"
            placeholder="เช่น แพ้กุ้ง, แพ้ถั่ว"
            @input="patch('food_allergy_detail' as any, ($event.target as HTMLInputElement).value || null)"
          />
        </div>

      </div>
    </div>
  </div>
</template>
