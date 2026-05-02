<template>
  <div class="space-y-3">
    <h3 class="font-bold text-forest text-sm">วิธีชำระเงิน</h3>

    <div class="grid grid-cols-2 gap-3">
      <!-- QR (default) -->
      <button
        class="border-2 rounded-2xl p-4 text-center transition-all duration-200"
        :class="modelValue === 'qr'
          ? 'border-primary bg-green-50 shadow-sm'
          : 'border-slate-200 bg-white hover:border-primary/50'"
        @click="emit('update:modelValue', 'qr')"
      >
        <div class="text-2xl mb-2">📱</div>
        <p class="font-bold text-forest text-sm">PromptPay QR</p>
        <p class="text-xs text-slate-500 mt-1">สแกนจ่ายได้เลย</p>
        <div
          class="w-4 h-4 rounded-full border-2 mx-auto mt-2 flex items-center justify-center"
          :class="modelValue === 'qr' ? 'border-primary bg-primary' : 'border-slate-300'"
        >
          <div v-if="modelValue === 'qr'" class="w-2 h-2 rounded-full bg-white" />
        </div>
      </button>

      <!-- Bank transfer -->
      <button
        class="border-2 rounded-2xl p-4 text-center transition-all duration-200"
        :class="modelValue === 'bank'
          ? 'border-primary bg-green-50 shadow-sm'
          : 'border-slate-200 bg-white hover:border-primary/50'"
        @click="emit('update:modelValue', 'bank')"
      >
        <div class="text-2xl mb-2">🏦</div>
        <p class="font-bold text-forest text-sm">โอนธนาคาร</p>
        <p class="text-xs text-slate-500 mt-1">KBANK / SCB / KTB</p>
        <div
          class="w-4 h-4 rounded-full border-2 mx-auto mt-2 flex items-center justify-center"
          :class="modelValue === 'bank' ? 'border-primary bg-primary' : 'border-slate-300'"
        >
          <div v-if="modelValue === 'bank'" class="w-2 h-2 rounded-full bg-white" />
        </div>
      </button>
    </div>
  </div>
</template>

<script setup lang="ts">
defineProps<{ modelValue: 'qr' | 'bank' }>()
const emit = defineEmits<{ 'update:modelValue': [val: 'qr' | 'bank'] }>()
</script>
