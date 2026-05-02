// ============================================================
// useCloudinaryUpload.ts — อัปโหลดรูปภาพไปยัง Cloudinary
//
// Features:
//   - Compress ก่อน upload (default max 500 KB)
//   - ลดขนาด pixel ถ้า quality ต่ำแล้วยังเกิน
//   - Unsigned Upload Preset (ไม่ต้องใช้ API Secret ใน client)
//
// ENV ที่ต้องกำหนด:
//   VITE_CLOUDINARY_CLOUD_NAME    = your-cloud-name
//   VITE_CLOUDINARY_UPLOAD_PRESET = your-unsigned-preset
// ============================================================

const CLOUD_NAME    = import.meta.env.VITE_CLOUDINARY_CLOUD_NAME as string
const UPLOAD_PRESET = import.meta.env.VITE_CLOUDINARY_UPLOAD_PRESET as string

// ── Image Compression ─────────────────────────────────────────

/**
 * ลดขนาดรูปภาพให้ไม่เกิน maxKB (default 500 KB)
 * ใช้ Canvas API: ลด JPEG quality ก่อน ถ้าไม่พอลด dimension ด้วย
 */
export async function compressImage(file: File, maxKB = 500): Promise<File> {
  const maxBytes = maxKB * 1024

  // ไม่ต้อง compress ถ้าเล็กพออยู่แล้ว
  if (file.size <= maxBytes) return file

  return new Promise((resolve, reject) => {
    const img = new Image()
    const blobUrl = URL.createObjectURL(file)

    img.onload = () => {
      URL.revokeObjectURL(blobUrl)

      // ── Step 1: ลด dimension ถ้าใหญ่เกิน 1920px ──────────
      const MAX_DIM = 1920
      let w = img.naturalWidth
      let h = img.naturalHeight

      if (w > MAX_DIM || h > MAX_DIM) {
        if (w >= h) { h = Math.round(h * MAX_DIM / w); w = MAX_DIM }
        else        { w = Math.round(w * MAX_DIM / h); h = MAX_DIM }
      }

      const canvas = document.createElement('canvas')
      canvas.width  = w
      canvas.height = h
      const ctx = canvas.getContext('2d')!
      ctx.drawImage(img, 0, 0, w, h)

      // ── Step 2: ลด quality แบบ loop จนถึง maxBytes ────────
      const tryQuality = (quality: number) => {
        canvas.toBlob(
          (blob) => {
            if (!blob) { reject(new Error('Compress ล้มเหลว')); return }

            if (blob.size <= maxBytes || quality <= 0.2) {
              // ถ้า quality ต่ำแต่ยังใหญ่อยู่ → ลด dimension อีกรอบ
              if (blob.size > maxBytes) {
                const scale = Math.sqrt(maxBytes / blob.size) * 0.95
                canvas.width  = Math.max(100, Math.round(w * scale))
                canvas.height = Math.max(100, Math.round(h * scale))
                ctx.drawImage(img, 0, 0, canvas.width, canvas.height)
                canvas.toBlob(
                  (b2) => {
                    if (!b2) { reject(new Error('Compress ล้มเหลว')); return }
                    resolve(new File([b2], file.name.replace(/\.\w+$/, '.jpg'), { type: 'image/jpeg' }))
                  },
                  'image/jpeg',
                  0.5,
                )
              } else {
                resolve(new File([blob], file.name.replace(/\.\w+$/, '.jpg'), { type: 'image/jpeg' }))
              }
            } else {
              // ลด quality ลง 0.1 แล้วลองใหม่
              tryQuality(Math.round((quality - 0.1) * 10) / 10)
            }
          },
          'image/jpeg',
          quality,
        )
      }

      tryQuality(0.9)
    }

    img.onerror = () => {
      URL.revokeObjectURL(blobUrl)
      reject(new Error('โหลดรูปภาพไม่ได้'))
    }
    img.src = blobUrl
  })
}

// ── Upload ────────────────────────────────────────────────────

export function useCloudinaryUpload() {

  /**
   * Compress แล้วอัปโหลดไฟล์เดียว → คืน secure_url
   */
  async function uploadFile(file: File, folder = 'marda/tours'): Promise<string> {
    if (!CLOUD_NAME || !UPLOAD_PRESET) {
      throw new Error(
        'ยังไม่ได้ตั้งค่า Cloudinary\n' +
        'กรุณาเพิ่ม VITE_CLOUDINARY_CLOUD_NAME และ VITE_CLOUDINARY_UPLOAD_PRESET ใน .env'
      )
    }

    const compressed = await compressImage(file)

    const fd = new FormData()
    fd.append('file',          compressed)
    fd.append('upload_preset', UPLOAD_PRESET)
    fd.append('folder',        folder)

    const res  = await fetch(
      `https://api.cloudinary.com/v1_1/${CLOUD_NAME}/image/upload`,
      { method: 'POST', body: fd }
    )
    const json = await res.json()
    if (!res.ok) throw new Error(json.error?.message ?? 'Upload ล้มเหลว')
    return json.secure_url as string
  }

  /**
   * Compress + อัปโหลดหลายไฟล์พร้อมกัน → คืน string[]
   */
  async function uploadMany(files: File[], folder = 'marda/tours'): Promise<string[]> {
    return Promise.all(files.map(f => uploadFile(f, folder)))
  }

  /**
   * ตรวจไฟล์ก่อนเลือก (type + size ดิบ max 10MB)
   */
  function validateFile(file: File, maxRawMB = 10): string | null {
    if (!file.type.startsWith('image/')) return 'รองรับเฉพาะไฟล์รูปภาพ (jpg, png, webp)'
    if (file.size > maxRawMB * 1024 * 1024) return `ไฟล์ต้องไม่เกิน ${maxRawMB}MB`
    return null
  }

  return { uploadFile, uploadMany, validateFile }
}
