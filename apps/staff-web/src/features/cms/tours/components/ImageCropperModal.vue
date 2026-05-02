<script setup lang="ts">
// ImageCropperModal.vue — Modal สำหรับ crop รูปภาพก่อน upload
// รองรับ aspect ratio: 'free' | '16:9' | '1:1' | '4:3'

import { ref, computed, watch } from 'vue'
import { Cropper } from 'vue-advanced-cropper'
import 'vue-advanced-cropper/dist/style.css'

interface Props {
  modelValue: boolean         // v-model: เปิด/ปิด modal
  imageSrc:   string | null   // URL หรือ blob: ของรูปต้นฉบับ
  aspectRatio?: '16:9' | '1:1' | '4:3' | 'free'
  fileName?:  string          // ชื่อไฟล์เดิม (สำหรับ output File)
}

const props = withDefaults(defineProps<Props>(), {
  aspectRatio: 'free',
  fileName:    'cropped.jpg',
})

const emit = defineEmits<{
  'update:modelValue': [val: boolean]
  'confirm': [file: File, previewUrl: string]
}>()

const cropperRef = ref<InstanceType<typeof Cropper> | null>(null)
const cropping   = ref(false)

const ratioValue = computed(() => {
  switch (props.aspectRatio) {
    case '16:9': return 16 / 9
    case '1:1':  return 1
    case '4:3':  return 4 / 3
    default:     return undefined   // free
  }
})

const ratioLabel: Record<string, string> = {
  'free': 'อิสระ',
  '16:9': '16:9 (Cover)',
  '1:1':  '1:1 (Square)',
  '4:3':  '4:3',
}

function close() {
  emit('update:modelValue', false)
}

async function confirm() {
  if (!cropperRef.value) return
  cropping.value = true

  try {
    const { canvas } = cropperRef.value.getResult()
    if (!canvas) return

    await new Promise<void>((resolve) => {
      canvas.toBlob((blob) => {
        if (!blob) { resolve(); return }

        const ext      = props.fileName?.split('.').pop() ?? 'jpg'
        const baseName = props.fileName?.replace(/\.[^/.]+$/, '') ?? 'cropped'
        const file     = new File([blob], `${baseName}_cropped.${ext}`, {
          type: blob.type || 'image/jpeg',
        })
        const previewUrl = URL.createObjectURL(blob)

        emit('confirm', file, previewUrl)
        emit('update:modelValue', false)
        resolve()
      }, 'image/jpeg', 0.92)
    })
  } finally {
    cropping.value = false
  }
}

// Reset cropper เมื่อ imageSrc เปลี่ยน
watch(() => props.imageSrc, () => {
  // cropper จะ re-render อัตโนมัติเมื่อ src เปลี่ยน
})
</script>

<template>
  <Teleport to="body">
    <Transition name="modal">
      <div
        v-if="modelValue"
        class="fixed inset-0 z-50 flex items-center justify-center p-4"
        @click.self="close"
      >
        <!-- Backdrop -->
        <div class="absolute inset-0 bg-black/60 backdrop-blur-sm" @click="close" />

        <!-- Modal -->
        <div class="relative z-10 w-full max-w-2xl bg-base-100 rounded-2xl shadow-2xl flex flex-col overflow-hidden">

          <!-- Header -->
          <div class="flex items-center justify-between px-5 py-4 border-b border-base-200">
            <div>
              <h3 class="font-semibold text-base">ครอปรูปภาพ</h3>
              <p class="text-xs text-base-content/50 mt-0.5">ลากเพื่อปรับตำแหน่ง · scroll เพื่อซูม</p>
            </div>
            <div class="flex items-center gap-3">
              <!-- Aspect ratio label -->
              <span class="badge badge-ghost badge-sm">{{ ratioLabel[aspectRatio] }}</span>
              <button class="btn btn-ghost btn-sm btn-circle" @click="close">
                <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                  <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M6 18L18 6M6 6l12 12"/>
                </svg>
              </button>
            </div>
          </div>

          <!-- Cropper area -->
          <div class="bg-base-300 w-full" style="height: 420px;">
            <Cropper
              v-if="imageSrc"
              ref="cropperRef"
              class="w-full h-full"
              :src="imageSrc"
              :stencil-props="ratioValue ? { aspectRatio: ratioValue } : {}"
              :resize-image="{ wheel: true }"
              background-class="bg-base-300"
            />
          </div>

          <!-- Footer -->
          <div class="flex items-center justify-between px-5 py-4 border-t border-base-200 bg-base-100">
            <p class="text-xs text-base-content/40">รูปที่ crop แล้วจะถูกอัปโหลดเมื่อกด "บันทึก" เท่านั้น</p>
            <div class="flex gap-2">
              <button class="btn btn-ghost btn-sm" :disabled="cropping" @click="close">
                ยกเลิก
              </button>
              <button
                class="btn btn-primary btn-sm gap-2"
                :class="{ loading: cropping }"
                :disabled="cropping"
                @click="confirm"
              >
                <svg v-if="!cropping" class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                  <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
                    d="M5 13l4 4L19 7"/>
                </svg>
                ยืนยัน
              </button>
            </div>
          </div>

        </div>
      </div>
    </Transition>
  </Teleport>
</template>

<style scoped>
.modal-enter-active,
.modal-leave-active {
  transition: opacity 0.2s ease;
}
.modal-enter-from,
.modal-leave-to {
  opacity: 0;
}
.modal-enter-active .relative,
.modal-leave-active .relative {
  transition: transform 0.2s ease;
}
.modal-enter-from .relative,
.modal-leave-to .relative {
  transform: scale(0.95);
}
</style>
