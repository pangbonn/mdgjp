<script setup lang="ts">
import { useSupabase } from '~/composables/useSupabase'

definePageMeta({ layout: false })

const route   = useRoute()
const token   = route.params.token as string
const supabase = useSupabase()

// ── Load review by token ────────────────────────────────────
const { data: reviewRow, error: loadError } = await useAsyncData(`review-${token}`, async () => {
  const { data } = await supabase
    .from('reviews')
    .select(`
      id, review_token, status, source,
      booking_id,
      bookings(
        booking_code,
        packages(name, departure_date, tours(title_th))
      )
    `)
    .eq('review_token', token)
    .single()
  return data
})

const isValid    = computed(() => !!reviewRow.value && reviewRow.value.source === 'customer')
const isSubmitted = computed(() => reviewRow.value?.status === 'pending' ? false : reviewRow.value?.status !== undefined)
const alreadyDone = computed(() => reviewRow.value?.status === 'approved' || reviewRow.value?.status === 'rejected')

// ── Form ────────────────────────────────────────────────────
const rating  = ref(0)
const name    = ref('')
const body    = ref('')
const saving  = ref(false)
const done    = ref(false)
const errMsg  = ref<string | null>(null)

// check ถ้า submit ไปแล้ว (name ไม่ว่าง = เคย submit)
const alreadySubmitted = computed(() =>
  reviewRow.value?.status !== 'pending' ||
  (reviewRow.value as any)?.name?.trim?.() !== '' && (reviewRow.value as any)?.name !== undefined
    ? false  // logic ซับซ้อน - ดูจาก done flag
    : false
)

async function submitReview() {
  if (!name.value.trim()) { errMsg.value = 'กรุณากรอกชื่อของคุณ'; return }
  if (!body.value.trim()) { errMsg.value = 'กรุณาเขียนรีวิว'; return }
  if (rating.value === 0)  { errMsg.value = 'กรุณาให้คะแนน'; return }
  errMsg.value = null
  saving.value = true

  try {
    const { error } = await supabase
      .from('reviews')
      .update({
        name:   name.value.trim(),
        body:   body.value.trim(),
        rating: rating.value,
        status: 'pending',  // รอ staff อนุมัติ
      })
      .eq('review_token', token)

    if (error) throw error
    done.value = true
  } catch (e: any) {
    errMsg.value = e.message ?? 'เกิดข้อผิดพลาด กรุณาลองใหม่'
  } finally {
    saving.value = false
  }
}

const pkg = computed(() => (reviewRow.value?.bookings as any)?.packages)
const tour = computed(() => pkg.value?.tours)
</script>

<template>
  <div class="min-h-screen bg-gradient-to-br from-forest/5 to-leaf/5 flex items-start justify-center py-16 px-4">
    <div class="w-full max-w-lg">

      <!-- Logo -->
      <div class="text-center mb-8">
        <NuxtLink to="/" class="inline-block">
          <span class="text-2xl font-extrabold text-forest tracking-tight">Marda Tour</span>
        </NuxtLink>
      </div>

      <!-- ไม่พบ token -->
      <div v-if="!isValid" class="bg-white rounded-3xl shadow-lg p-10 text-center">
        <div class="text-5xl mb-4">🔍</div>
        <h1 class="text-xl font-bold text-slate-700 mb-2">ไม่พบลิงก์รีวิว</h1>
        <p class="text-slate-500 text-sm">ลิงก์นี้อาจหมดอายุหรือไม่ถูกต้อง</p>
        <NuxtLink to="/" class="mt-6 inline-block btn btn-primary btn-sm">กลับหน้าหลัก</NuxtLink>
      </div>

      <!-- รีวิวไปแล้ว -->
      <div v-else-if="alreadyDone" class="bg-white rounded-3xl shadow-lg p-10 text-center">
        <div class="text-5xl mb-4">✅</div>
        <h1 class="text-xl font-bold text-forest mb-2">ส่งรีวิวแล้ว</h1>
        <p class="text-slate-500 text-sm">ขอบคุณที่แบ่งปันประสบการณ์ของคุณ ทีมงานกำลังตรวจสอบและจะนำขึ้นเว็บไซต์เร็วๆ นี้</p>
        <NuxtLink to="/" class="mt-6 inline-block btn btn-primary btn-sm">กลับหน้าหลัก</NuxtLink>
      </div>

      <!-- ส่งสำเร็จแล้ว (just now) -->
      <div v-else-if="done" class="bg-white rounded-3xl shadow-lg p-10 text-center">
        <div class="text-5xl mb-4">🌿</div>
        <h1 class="text-xl font-bold text-forest mb-2">ขอบคุณสำหรับรีวิว!</h1>
        <p class="text-slate-500 text-sm leading-relaxed">รีวิวของคุณส่งเรียบร้อยแล้ว<br>ทีมงานจะตรวจสอบและนำขึ้นหน้าเว็บเร็วๆ นี้ค่ะ</p>
        <NuxtLink to="/" class="mt-6 inline-block btn btn-primary btn-sm">กลับหน้าหลัก</NuxtLink>
      </div>

      <!-- ฟอร์มรีวิว -->
      <div v-else class="bg-white rounded-3xl shadow-lg overflow-hidden">

        <!-- Header -->
        <div class="bg-gradient-to-r from-forest to-leaf px-8 py-6 text-white">
          <p class="text-xs font-bold uppercase tracking-widest opacity-70 mb-1">แบ่งปันประสบการณ์</p>
          <h1 class="text-xl font-extrabold">{{ tour?.title_th ?? pkg?.name ?? 'รีวิวทริป' }}</h1>
          <p v-if="pkg?.name" class="text-sm opacity-80 mt-1">{{ pkg.name }}</p>
        </div>

        <div class="p-8 space-y-6">

          <!-- Rating stars -->
          <div>
            <label class="block text-sm font-bold text-slate-700 mb-3">คะแนนความพึงพอใจ *</label>
            <div class="flex gap-2">
              <button
                v-for="i in 5"
                :key="i"
                type="button"
                class="text-3xl transition-transform hover:scale-110"
                @click="rating = i"
              >
                <span :class="i <= rating ? 'text-amber-400' : 'text-slate-200'">★</span>
              </button>
            </div>
            <p v-if="rating" class="text-xs text-slate-500 mt-1">
              {{ ['','แย่มาก','พอใช้','ดี','ดีมาก','ยอดเยี่ยม!'][rating] }}
            </p>
          </div>

          <!-- Name -->
          <div>
            <label class="block text-sm font-bold text-slate-700 mb-2">ชื่อของคุณ *</label>
            <input
              v-model="name"
              type="text"
              class="w-full border border-slate-200 rounded-xl px-4 py-3 text-sm focus:outline-none focus:ring-2 focus:ring-forest/30"
              placeholder="เช่น สมใจ ว. หรือ มีน จากกรุงเทพ"
            />
          </div>

          <!-- Review body -->
          <div>
            <label class="block text-sm font-bold text-slate-700 mb-2">เล่าประสบการณ์ของคุณ *</label>
            <textarea
              v-model="body"
              rows="5"
              class="w-full border border-slate-200 rounded-xl px-4 py-3 text-sm focus:outline-none focus:ring-2 focus:ring-forest/30 resize-none"
              placeholder="สิ่งที่ประทับใจ, ไกด์, อาหาร, วิว, สิ่งที่อยากแนะนำ..."
            />
            <p class="text-xs text-slate-400 mt-1 text-right">{{ body.length }} / 1,000</p>
          </div>

          <!-- Error -->
          <p v-if="errMsg" class="text-red-500 text-sm bg-red-50 rounded-xl px-4 py-3">{{ errMsg }}</p>

          <!-- Submit -->
          <button
            class="w-full py-3 rounded-xl font-bold text-white text-sm transition-all"
            :class="saving ? 'bg-slate-300 cursor-not-allowed' : 'bg-forest hover:bg-forest/90 active:scale-95'"
            :disabled="saving"
            @click="submitReview"
          >
            <span v-if="saving">กำลังส่ง...</span>
            <span v-else>ส่งรีวิว →</span>
          </button>

          <p class="text-xs text-slate-400 text-center">
            รีวิวจะถูกตรวจสอบก่อนแสดงบนเว็บไซต์
          </p>
        </div>
      </div>

    </div>
  </div>
</template>
