// ============================================================
// useCloudinary.ts — อัปโหลดรูปภาพขึ้น Cloudinary (Unsigned Upload)
//
// ต้องการ env:
//   VITE_CLOUDINARY_CLOUD_NAME   — Cloud Name จาก Dashboard
//   VITE_CLOUDINARY_UPLOAD_PRESET — Upload Preset แบบ "Unsigned"
// ============================================================

import { ref } from 'vue'

export interface CloudinaryUploadResult {
  secure_url: string
  public_id:  string
  width:      number
  height:     number
  format:     string
  bytes:      number
}

export function useCloudinary() {
  const uploading = ref(false)
  const error     = ref<string | null>(null)

  const CLOUD_NAME    = import.meta.env.VITE_CLOUDINARY_CLOUD_NAME    as string
  const UPLOAD_PRESET = import.meta.env.VITE_CLOUDINARY_UPLOAD_PRESET as string

  /**
   * อัปโหลดไฟล์รูปขึ้น Cloudinary
   * @param file — File object จาก input[type=file]
   * @param folder — optional subfolder บน Cloudinary เช่น "marda/logos"
   * @returns CloudinaryUploadResult หรือ null ถ้า error
   */
  async function uploadImage(file: File, folder = 'marda'): Promise<CloudinaryUploadResult | null> {
    if (!CLOUD_NAME || !UPLOAD_PRESET) {
      error.value = 'Cloudinary config ยังไม่ได้ตั้งค่า — ตรวจสอบ VITE_CLOUDINARY_CLOUD_NAME และ VITE_CLOUDINARY_UPLOAD_PRESET ใน .env'
      return null
    }

    uploading.value = true
    error.value     = null

    try {
      const formData = new FormData()
      formData.append('file',           file)
      formData.append('upload_preset',  UPLOAD_PRESET)
      formData.append('folder',         folder)

      const res = await fetch(
        `https://api.cloudinary.com/v1_1/${CLOUD_NAME}/image/upload`,
        { method: 'POST', body: formData },
      )

      if (!res.ok) {
        const body = await res.json().catch(() => ({}))
        throw new Error(body?.error?.message ?? `HTTP ${res.status}`)
      }

      return (await res.json()) as CloudinaryUploadResult
    } catch (e: any) {
      error.value = e.message ?? 'อัปโหลดไม่สำเร็จ'
      return null
    } finally {
      uploading.value = false
    }
  }

  return { uploading, error, uploadImage }
}
