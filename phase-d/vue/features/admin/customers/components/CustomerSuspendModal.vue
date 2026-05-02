<script setup lang="ts">
// ============================================================
// CustomerSuspendModal.vue — Modal ยืนยันระงับ/เปิดบัญชีลูกค้า
// Phase D-3 | Admin Module — Tour Booking System
//
// ใช้ใน CustomerListPage, CustomerDetailPage:
//   <CustomerSuspendModal
//     :target="suspendTarget"
//     v-model:reason="suspendReason"
//     :loading="suspendLoading"
//     @confirm="confirmSuspend"
//     @cancel="cancelSuspend"
//   />
// ============================================================

interface Props {
  target:  { id: string; name: string } | null
  reason:  string
  loading: boolean
}

const props = defineProps<Props>()

const emit = defineEmits<{
  'update:reason': [value: string]
  confirm:         []
  cancel:          []
}>()
</script>

<template>
  <dialog :open="!!target" class="modal modal-bottom sm:modal-middle">
    <div class="modal-box">
      <h3 class="font-bold text-lg">ระงับบัญชีลูกค้า</h3>
      <p class="py-3">
        ต้องการระงับบัญชีของ
        <strong class="text-error">{{ target?.name }}</strong>
        ใช่หรือไม่?<br/>
        <span class="text-sm text-base-content/60">
          ลูกค้าจะเข้าสู่ระบบไม่ได้ทันที และไม่สามารถทำการจองใหม่ได้
        </span>
      </p>
      <div class="form-control mb-4">
        <label class="label">
          <span class="label-text text-sm">เหตุผลการระงับ (ไม่บังคับ)</span>
        </label>
        <input
          :value="reason"
          type="text"
          placeholder="เช่น พฤติกรรมไม่เหมาะสม, ร้องขอเอง"
          class="input input-bordered input-sm w-full"
          :disabled="loading"
          @input="emit('update:reason', ($event.target as HTMLInputElement).value)"
        />
      </div>
      <div class="modal-action">
        <button class="btn btn-ghost" :disabled="loading" @click="emit('cancel')">
          ยกเลิก
        </button>
        <button
          class="btn btn-error"
          :class="{ loading }"
          :disabled="loading"
          @click="emit('confirm')"
        >
          ระงับบัญชี
        </button>
      </div>
    </div>
    <form method="dialog" class="modal-backdrop" @click="emit('cancel')">
      <button>close</button>
    </form>
  </dialog>
</template>
