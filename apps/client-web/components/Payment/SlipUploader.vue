<template>
  <div class="space-y-3">
    <h3 class="font-bold text-forest text-sm">โอนแล้ว? อัปโหลดสลิปเพื่อยืนยัน</h3>

    <!-- Drop zone (no file yet) -->
    <div
      v-if="!preview"
      class="border-2 border-dashed rounded-2xl p-8 text-center cursor-pointer transition-all duration-200"
      :class="isDragging ? 'border-primary bg-green-50' : 'border-slate-300 bg-slate-50 hover:border-primary hover:bg-green-50'"
      @click="openPicker"
      @dragover.prevent="isDragging = true"
      @dragleave.prevent="isDragging = false"
      @drop.prevent="onDrop"
    >
      <div class="text-4xl mb-2">📎</div>
      <p class="font-bold text-forest text-sm">ลากไฟล์มาวาง หรือ กดเพื่อเลือก</p>
      <p class="text-slate-400 text-xs mt-1">JPG · PNG · PDF · ไม่เกิน 5MB</p>
    </div>

    <!-- Preview -->
    <div v-else class="relative rounded-2xl overflow-hidden border border-slate-200">
      <!-- Image preview -->
      <img
        v-if="previewType === 'image'"
        :src="preview"
        class="w-full max-h-64 object-contain bg-slate-100"
        alt="slip preview"
      />
      <!-- PDF preview -->
      <div v-else class="bg-slate-100 rounded-2xl p-6 flex items-center gap-3">
        <span class="text-4xl">📄</span>
        <div>
          <p class="font-bold text-forest text-sm">{{ fileName }}</p>
          <p class="text-slate-400 text-xs">{{ fileSizeText }}</p>
        </div>
      </div>

      <!-- Overlay buttons -->
      <div class="absolute top-2 right-2 flex gap-1">
        <button
          class="bg-white/90 border border-slate-200 rounded-lg px-2 py-1 text-xs text-slate-600 hover:text-primary shadow-sm"
          @click="openPicker"
        >เปลี่ยน</button>
        <button
          class="bg-white/90 border border-slate-200 rounded-lg px-2 py-1 text-xs text-red-500 hover:text-red-600 shadow-sm"
          @click="removeFile"
        >✕ ลบ</button>
      </div>
    </div>

    <!-- Error -->
    <p v-if="error" class="text-red-500 text-xs">❌ {{ error }}</p>

    <!-- Hidden input -->
    <input
      ref="inputRef"
      type="file"
      class="hidden"
      accept="image/jpeg,image/png,application/pdf"
      @change="onInputChange"
    />
  </div>
</template>

<script setup lang="ts">
const emit = defineEmits<{ 'file-selected': [file: File | null] }>()

const inputRef   = ref<HTMLInputElement | null>(null)
const preview    = ref<string | null>(null)
const previewType = ref<'image' | 'pdf'>('image')
const fileName   = ref('')
const fileSizeText = ref('')
const isDragging = ref(false)
const error      = ref('')

const MAX_SIZE = 5 * 1024 * 1024 // 5MB
const ALLOWED  = ['image/jpeg', 'image/png', 'application/pdf']

function openPicker() {
  inputRef.value?.click()
}

function processFile(file: File) {
  error.value = ''

  if (!ALLOWED.includes(file.type)) {
    error.value = 'รองรับเฉพาะ JPG, PNG หรือ PDF เท่านั้น'
    return
  }
  if (file.size > MAX_SIZE) {
    error.value = 'ไฟล์ขนาดใหญ่เกิน 5MB กรุณาเลือกไฟล์ใหม่'
    return
  }

  fileName.value    = file.name
  fileSizeText.value = `${(file.size / 1024).toFixed(0)} KB`

  if (file.type === 'application/pdf') {
    previewType.value = 'pdf'
    preview.value     = 'pdf'
  } else {
    previewType.value = 'image'
    const reader = new FileReader()
    reader.onload = (e) => { preview.value = e.target?.result as string }
    reader.readAsDataURL(file)
  }

  emit('file-selected', file)
}

function onInputChange(e: Event) {
  const file = (e.target as HTMLInputElement).files?.[0]
  if (file) processFile(file)
}

function onDrop(e: DragEvent) {
  isDragging.value = false
  const file = e.dataTransfer?.files?.[0]
  if (file) processFile(file)
}

function removeFile() {
  preview.value    = null
  fileName.value   = ''
  error.value      = ''
  if (inputRef.value) inputRef.value.value = ''
  emit('file-selected', null)
}
</script>
