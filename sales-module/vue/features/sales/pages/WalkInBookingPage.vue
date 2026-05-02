<script setup lang="ts">
// ============================================================
// WalkInBookingPage.vue — จองทัวร์ Walk-in (Staff ทำแทน)
// Sales Module | Staff Web — Tour Booking System
//
// Route: /sales/bookings/walk-in  (name: 'booking-walkin')
// Flow : Step 1 Tour/Package → Step 2 Customer → Step 3 Travelers → Step 4 Confirm
// ============================================================

import { onMounted } from 'vue'
import PackagePicker from '../components/PackagePicker.vue'
import TravelerForm  from '../components/TravelerForm.vue'
import { useWalkInBooking } from '../composables/useWalkInBooking'

const {
  currentStep,
  selectedTourId, selectedPackageId, selectedPackage, packagesLoading,
  customerEmail, customerPhone, customerNameTh, existingCustomer, searchingCustomer,
  travelers, notes, priceBreakdown,
  step1Valid, step2Valid, step3Valid,
  tours, packages, loading, submitting,
  toast,
  onTourChange, lookupCustomer, addTraveler, removeTraveler,
  nextStep, prevStep, submit, init,
} = useWalkInBooking()

onMounted(() => init())

function formatPrice(n: number) {
  return n.toLocaleString('th-TH', { minimumFractionDigits: 0 })
}
</script>

<template>
  <div class="p-4 md:p-6 max-w-3xl mx-auto space-y-5">

    <!-- Header -->
    <div>
      <h1 class="text-xl font-bold">จองทัวร์ (Walk-in)</h1>
      <p class="text-sm text-base-content/50 mt-0.5">สร้างการจองแทนลูกค้าที่มาติดต่อหน้าร้าน</p>
    </div>

    <!-- Step indicator -->
    <ul class="steps steps-horizontal w-full text-xs">
      <li class="step" :class="currentStep >= 1 ? 'step-primary' : ''">ทัวร์/Package</li>
      <li class="step" :class="currentStep >= 2 ? 'step-primary' : ''">ลูกค้า</li>
      <li class="step" :class="currentStep >= 3 ? 'step-primary' : ''">ผู้เดินทาง</li>
      <li class="step" :class="currentStep >= 4 ? 'step-primary' : ''">ยืนยัน</li>
    </ul>

    <!-- ── Step 1: Tour + Package ──────────────────────────── -->
    <div v-if="currentStep === 1" class="card bg-base-100 border border-base-200">
      <div class="card-body gap-4">
        <h2 class="card-title text-base">เลือกทัวร์และ Package</h2>

        <div v-if="loading" class="space-y-2">
          <div v-for="i in 3" :key="i" class="skeleton h-12 w-full rounded-lg" />
        </div>

        <PackagePicker
          v-else
          v-model:tour-id="selectedTourId"
          v-model:package-id="selectedPackageId"
          :tours="tours"
          :packages="packages"
          :loading="packagesLoading"
          @tour-change="onTourChange"
        />

        <div class="flex justify-end mt-2">
          <button
            class="btn btn-primary"
            :disabled="!step1Valid"
            @click="nextStep"
          >
            ถัดไป →
          </button>
        </div>
      </div>
    </div>

    <!-- ── Step 2: Customer info ──────────────────────────── -->
    <div v-if="currentStep === 2" class="card bg-base-100 border border-base-200">
      <div class="card-body gap-4">
        <h2 class="card-title text-base">ข้อมูลลูกค้า</h2>

        <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
          <!-- Email + lookup -->
          <div class="form-control sm:col-span-2">
            <label class="label"><span class="label-text font-medium">Email <span class="text-error">*</span></span></label>
            <div class="join">
              <input
                v-model="customerEmail"
                type="email"
                class="input input-bordered join-item flex-1"
                placeholder="customer@email.com"
                @keyup.enter="lookupCustomer"
              />
              <button
                type="button"
                class="btn join-item"
                :class="{ loading: searchingCustomer }"
                :disabled="!customerEmail || searchingCustomer"
                @click="lookupCustomer"
              >
                ค้นหา
              </button>
            </div>
            <!-- Found customer badge -->
            <div v-if="existingCustomer" class="label">
              <span class="label-text-alt text-success">
                ✓ พบลูกค้าในระบบ: {{ existingCustomer.name }}
              </span>
            </div>
            <div v-else-if="customerEmail && !searchingCustomer" class="label">
              <span class="label-text-alt text-base-content/50">ไม่พบในระบบ — จะสร้างลูกค้าใหม่</span>
            </div>
          </div>

          <!-- ชื่อ -->
          <div class="form-control sm:col-span-2">
            <label class="label"><span class="label-text font-medium">ชื่อ-นามสกุล (ภาษาไทย) <span class="text-error">*</span></span></label>
            <input
              v-model="customerNameTh"
              type="text"
              class="input input-bordered"
              placeholder="ชื่อ นามสกุล"
              :disabled="!!existingCustomer"
            />
          </div>

          <!-- เบอร์โทร -->
          <div class="form-control">
            <label class="label"><span class="label-text font-medium">เบอร์โทร</span></label>
            <input
              v-model="customerPhone"
              type="tel"
              class="input input-bordered"
              placeholder="08x-xxx-xxxx"
            />
          </div>
        </div>

        <div class="flex justify-between mt-2">
          <button class="btn btn-ghost" @click="prevStep">← ย้อนกลับ</button>
          <button
            class="btn btn-primary"
            :disabled="!step2Valid"
            @click="nextStep"
          >
            ถัดไป →
          </button>
        </div>
      </div>
    </div>

    <!-- ── Step 3: Travelers ──────────────────────────────── -->
    <div v-if="currentStep === 3" class="space-y-4">

      <div class="flex items-center justify-between">
        <h2 class="font-semibold">ผู้เดินทาง ({{ travelers.length }} คน)</h2>
        <div class="flex gap-2">
          <button class="btn btn-ghost btn-sm" @click="addTraveler('adult')">+ ผู้ใหญ่</button>
          <button class="btn btn-ghost btn-sm" @click="addTraveler('child')">+ เด็ก</button>
          <button class="btn btn-ghost btn-sm" @click="addTraveler('infant')">+ ทารก</button>
        </div>
      </div>

      <TravelerForm
        v-for="(t, idx) in travelers"
        :key="idx"
        :model-value="t"
        :index="idx"
        :can-remove="travelers.length > 1"
        @update:model-value="travelers[idx] = $event"
        @remove="removeTraveler(idx)"
      />

      <!-- Notes -->
      <div class="form-control">
        <label class="label"><span class="label-text font-medium">หมายเหตุการจอง</span></label>
        <textarea
          v-model="notes"
          class="textarea textarea-bordered"
          rows="2"
          placeholder="เช่น ต้องการห้องพิเศษ, ข้อมูลเพิ่มเติม"
        />
      </div>

      <div class="flex justify-between">
        <button class="btn btn-ghost" @click="prevStep">← ย้อนกลับ</button>
        <button
          class="btn btn-primary"
          :disabled="!step3Valid"
          @click="nextStep"
        >
          ถัดไป →
        </button>
      </div>
    </div>

    <!-- ── Step 4: Confirm ────────────────────────────────── -->
    <div v-if="currentStep === 4" class="space-y-4">

      <div class="card bg-base-100 border border-base-200">
        <div class="card-body gap-4">
          <h2 class="card-title text-base">สรุปการจอง</h2>

          <!-- Tour/Package -->
          <div class="space-y-1">
            <div class="text-sm font-medium">{{ selectedPackage?.tour_title_th }}</div>
            <div class="text-xs text-base-content/60">{{ selectedPackage?.name }}</div>
          </div>

          <div class="divider my-0" />

          <!-- Customer -->
          <div>
            <div class="text-xs text-base-content/50 mb-1">ลูกค้า</div>
            <div class="text-sm font-medium">{{ customerNameTh }}</div>
            <div class="text-xs text-base-content/50">{{ customerEmail }}</div>
          </div>

          <!-- Travelers -->
          <div>
            <div class="text-xs text-base-content/50 mb-2">ผู้เดินทาง ({{ travelers.length }} คน)</div>
            <div class="space-y-1">
              <div
                v-for="(t, i) in travelers"
                :key="i"
                class="flex items-center gap-2 text-sm"
              >
                <span class="badge badge-xs badge-outline">
                  {{ t.traveler_type === 'adult' ? 'ผู้ใหญ่' : t.traveler_type === 'child' ? 'เด็ก' : 'ทารก' }}
                </span>
                <span>{{ t.title }} {{ t.first_name_th }} {{ t.last_name_th }}</span>
              </div>
            </div>
          </div>

          <div class="divider my-0" />

          <!-- Price breakdown -->
          <div class="space-y-1 text-sm">
            <div v-if="priceBreakdown.adults" class="flex justify-between">
              <span>ผู้ใหญ่ × {{ travelers.filter(t => t.traveler_type === 'adult').length }}</span>
              <span>฿{{ formatPrice(priceBreakdown.adults) }}</span>
            </div>
            <div v-if="priceBreakdown.children" class="flex justify-between">
              <span>เด็ก × {{ travelers.filter(t => t.traveler_type === 'child').length }}</span>
              <span>฿{{ formatPrice(priceBreakdown.children) }}</span>
            </div>
            <div v-if="priceBreakdown.infants" class="flex justify-between">
              <span>ทารก × {{ travelers.filter(t => t.traveler_type === 'infant').length }}</span>
              <span>฿{{ formatPrice(priceBreakdown.infants) }}</span>
            </div>
            <div class="flex justify-between font-bold text-primary border-t pt-2 mt-1">
              <span>รวมทั้งหมด</span>
              <span>฿{{ formatPrice(priceBreakdown.total) }}</span>
            </div>
          </div>

        </div>
      </div>

      <!-- Walk-in note -->
      <div class="alert alert-info text-sm">
        <svg class="w-4 h-4 shrink-0" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
            d="M13 16h-1v-4h-1m1-4h.01M21 12a9 9 0 11-18 0 9 9 0 0118 0z"/>
        </svg>
        <span>การจองนี้จะถูกบันทึกเป็น <strong>Walk-in</strong> โดยเจ้าหน้าที่</span>
      </div>

      <div class="flex justify-between">
        <button class="btn btn-ghost" @click="prevStep">← ย้อนกลับ</button>
        <button
          class="btn btn-primary"
          :class="{ loading: submitting }"
          :disabled="submitting"
          @click="submit"
        >
          ยืนยันสร้างการจอง
        </button>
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
