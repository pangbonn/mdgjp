<script setup lang="ts">
import { ref, onMounted } from 'vue'
import { useCouponStore } from '@/stores/couponStore'
import type { CouponInsert } from '@/stores/couponStore'

const couponStore = useCouponStore()

const showForm = ref(false)
const saving   = ref(false)
const error    = ref<string | null>(null)

function blankForm(): CouponInsert {
  return {
    code:              '',
    discount_type:     'percent',
    discount_value:    10,
    min_order_amount:  0,
    max_uses:          null,
    valid_from:        new Date().toISOString().split('T')[0]!,
    valid_until:       null,
    is_active:         true,
  }
}

const form = ref<CouponInsert>(blankForm())

onMounted(() => couponStore.fetchCoupons())

async function saveCoupon() {
  error.value  = null
  saving.value = true
  try {
    // force code uppercase
    form.value.code = form.value.code.toUpperCase()
    await couponStore.createCoupon(form.value)
    showForm.value = false
    form.value = blankForm()
  } catch (e: any) {
    error.value = e.message ?? 'เกิดข้อผิดพลาด'
  } finally {
    saving.value = false
  }
}

function cancelForm() {
  showForm.value = false
  form.value = blankForm()
  error.value = null
}

async function toggleActive(id: string) {
  await couponStore.toggleActive(id)
}

function formatDiscount(c: typeof couponStore.coupons[0]) {
  return c.discount_type === 'percent'
    ? `${c.discount_value}%`
    : `฿${c.discount_value.toLocaleString()}`
}

function formatDate(d: string | null) {
  if (!d) return '∞'
  return new Date(d).toLocaleDateString('th-TH', { day: 'numeric', month: 'short', year: '2-digit' })
}
</script>

<template>
  <div class="p-6 max-w-5xl mx-auto space-y-6">

    <!-- Header -->
    <div class="flex items-center justify-between">
      <div>
        <h1 class="text-2xl font-bold">คูปองส่วนลด</h1>
        <p class="text-sm text-base-content/50 mt-1">ทั้งหมด {{ couponStore.coupons.length }} คูปอง</p>
      </div>
      <button class="btn btn-primary" @click="showForm = true">+ เพิ่มคูปอง</button>
    </div>

    <!-- Add Form -->
    <div v-if="showForm" class="card bg-base-100 shadow-lg border border-base-200">
      <div class="card-body gap-4">
        <div class="flex justify-between items-center">
          <h2 class="card-title text-base">เพิ่มคูปองใหม่</h2>
          <button class="btn btn-ghost btn-sm btn-circle" @click="cancelForm">✕</button>
        </div>

        <div v-if="error" class="alert alert-error text-sm">{{ error }}</div>

        <form class="space-y-4" @submit.prevent="saveCoupon">
          <div class="grid grid-cols-2 gap-4">
            <div class="form-control">
              <label class="label"><span class="label-text">รหัสคูปอง *</span></label>
              <input
                v-model="form.code"
                type="text"
                class="input input-bordered font-mono"
                placeholder="SUMMER20"
                required
                style="text-transform: uppercase"
              />
            </div>
            <div class="form-control">
              <label class="label"><span class="label-text">ประเภทส่วนลด *</span></label>
              <select v-model="form.discount_type" class="select select-bordered">
                <option value="percent">เปอร์เซ็นต์ (%)</option>
                <option value="fixed">จำนวนเงิน (บาท)</option>
              </select>
            </div>
          </div>

          <div class="grid grid-cols-3 gap-4">
            <div class="form-control">
              <label class="label">
                <span class="label-text">ส่วนลด {{ form.discount_type === 'percent' ? '(%)' : '(บาท)' }} *</span>
              </label>
              <input v-model.number="form.discount_value" type="number" min="0.01" step="0.01" class="input input-bordered" required />
            </div>
            <div class="form-control">
              <label class="label"><span class="label-text">ยอดขั้นต่ำ (บาท)</span></label>
              <input v-model.number="form.min_order_amount" type="number" min="0" class="input input-bordered" />
            </div>
            <div class="form-control">
              <label class="label"><span class="label-text">ใช้ได้สูงสุด (ครั้ง)</span></label>
              <input v-model.number="form.max_uses" type="number" min="1" class="input input-bordered" placeholder="ไม่จำกัด" />
            </div>
          </div>

          <div class="grid grid-cols-2 gap-4">
            <div class="form-control">
              <label class="label"><span class="label-text">ใช้ได้ตั้งแต่ *</span></label>
              <input v-model="form.valid_from" type="date" class="input input-bordered" required />
            </div>
            <div class="form-control">
              <label class="label"><span class="label-text">ใช้ได้ถึง (ว่าง = ไม่จำกัด)</span></label>
              <input v-model="form.valid_until" type="date" class="input input-bordered" />
            </div>
          </div>

          <div class="flex gap-3 justify-end">
            <button type="button" class="btn btn-ghost" @click="cancelForm">ยกเลิก</button>
            <button
              type="submit"
              class="btn btn-primary"
              :class="{ loading: saving }"
              :disabled="saving"
            >บันทึก</button>
          </div>
        </form>
      </div>
    </div>

    <!-- Loading -->
    <div v-if="couponStore.loading" class="flex justify-center py-12">
      <span class="loading loading-spinner loading-lg"></span>
    </div>

    <!-- Empty -->
    <div v-else-if="couponStore.coupons.length === 0 && !showForm" class="text-center py-12 text-base-content/40">
      ยังไม่มีคูปอง
    </div>

    <!-- Table -->
    <div v-else-if="couponStore.coupons.length > 0" class="overflow-x-auto rounded-xl border border-base-200">
      <table class="table table-zebra w-full">
        <thead>
          <tr>
            <th>รหัสคูปอง</th>
            <th>ส่วนลด</th>
            <th>ยอดขั้นต่ำ</th>
            <th>การใช้งาน</th>
            <th>ระยะเวลา</th>
            <th>สถานะ</th>
            <th class="text-right">จัดการ</th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="coupon in couponStore.coupons" :key="coupon.id">
            <td class="font-mono font-bold text-primary">{{ coupon.code }}</td>
            <td>{{ formatDiscount(coupon) }}</td>
            <td>{{ coupon.min_order_amount > 0 ? `฿${coupon.min_order_amount.toLocaleString()}` : '-' }}</td>
            <td>
              {{ coupon.current_uses }}{{ coupon.max_uses ? ` / ${coupon.max_uses}` : '' }} ครั้ง
            </td>
            <td>
              <div class="text-sm">{{ formatDate(coupon.valid_from) }}</div>
              <div class="text-xs text-base-content/50">ถึง {{ formatDate(coupon.valid_until) }}</div>
            </td>
            <td>
              <span :class="coupon.is_active ? 'badge badge-success badge-sm' : 'badge badge-ghost badge-sm'">
                {{ coupon.is_active ? 'ใช้งานได้' : 'ปิดใช้' }}
              </span>
            </td>
            <td class="text-right">
              <button
                class="btn btn-ghost btn-xs"
                :class="coupon.is_active ? 'text-error' : 'text-success'"
                @click="toggleActive(coupon.id)"
              >{{ coupon.is_active ? 'ปิด' : 'เปิด' }}</button>
            </td>
          </tr>
        </tbody>
      </table>
    </div>

  </div>
</template>
