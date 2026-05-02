<template>
  <div class="relative mb-8">

    <!-- ══════════════════════════════════════════════════════
         MOBILE: single hero + "ดูรูปทั้งหมด" button
         ═════════════════════════════════════════════════════ -->
    <div class="relative lg:hidden h-[320px] sm:h-[420px] w-full rounded-3xl overflow-hidden shadow-2xl">
      <img :alt="title" :src="image || DEFAULT_IMG" class="w-full h-full object-cover" @error="onImgError" />

      <!-- Badges -->
      <div class="absolute top-4 left-4 flex flex-wrap gap-2">
        <div v-if="isPopular" class="glass-dark text-white px-3 py-1.5 rounded-full text-xs font-bold">
          {{ $t('tour_detail.badge_popular') }}
        </div>
        <div class="glass-dark text-white px-3 py-1.5 rounded-full text-xs font-bold">
          <Star :size="12" class="text-amber-400 fill-amber-400 inline align-middle mr-0.5" />
          <span class="text-amber-400">{{ rating }}</span>
          <span class="ml-1">({{ reviewCount }})</span>
        </div>
        <div v-if="seatsLeft !== undefined && seatsLeft <= 10" class="bg-orange-500 text-white px-3 py-1.5 rounded-full text-xs font-bold animate-pulse">
          {{ $t('tour_detail.badge_seats_left', { n: seatsLeft }) }}
        </div>
      </div>

      <!-- Actions -->
      <div class="absolute top-4 right-4 flex gap-2">
        <button class="bg-white/90 hover:bg-white text-slate-800 p-2.5 rounded-full shadow-lg transition-all">
          <Heart :size="18" />
        </button>
        <button class="bg-white/90 hover:bg-white text-slate-800 p-2.5 rounded-full shadow-lg transition-all">
          <Share2 :size="18" />
        </button>
      </div>

      <!-- View all -->
      <div class="absolute bottom-4 right-4">
        <button
          class="bg-white/95 text-slate-800 px-4 py-2 rounded-xl font-bold flex items-center gap-2 shadow-xl hover:bg-white transition-all text-sm"
          @click="openGallery(0)"
        >
          <Images :size="18" />
          {{ $t('tour_detail.view_photos', { n: photoCount }) }}
        </button>
      </div>
    </div>

    <!-- ══════════════════════════════════════════════════════
         DESKTOP: Airbnb-style photo grid
         ═════════════════════════════════════════════════════ -->
    <div class="hidden lg:block relative">
      <div class="grid grid-cols-4 grid-rows-2 gap-2 h-[500px] rounded-3xl overflow-hidden">

        <!-- Main large image (spans 2 cols × 2 rows) -->
        <div class="col-span-2 row-span-2 relative cursor-zoom-in group" @click="openGallery(0)">
          <img
            :src="allImages[0]"
            :alt="title"
            class="w-full h-full object-cover group-hover:brightness-90 transition"
            @error="onImgError"
          />
        </div>

        <!-- Grid images 1-4 -->
        <template v-for="(img, idx) in gridImages" :key="idx">
          <div
            class="relative overflow-hidden cursor-zoom-in group"
            @click="openGallery(idx + 1)"
          >
            <img
              :src="img"
              :alt="`${title} รูปที่ ${idx + 2}`"
              class="w-full h-full object-cover group-hover:brightness-90 transition"
              @error="(e) => (e.target as HTMLImageElement).src = DEFAULT_IMG"
            />
            <!-- "+N more" overlay on last cell if more photos exist -->
            <div
              v-if="idx === 3 && allImages.length > 5"
              class="absolute inset-0 bg-black/50 flex items-center justify-center"
            >
              <span class="text-white text-2xl font-bold">+{{ allImages.length - 5 }}</span>
            </div>
          </div>
        </template>

        <!-- Fill empty cells if fewer than 4 grid images -->
        <template v-for="n in Math.max(0, 4 - gridImages.length)" :key="`empty-${n}`">
          <div class="bg-slate-100" />
        </template>
      </div>

      <!-- Badges (top-left overlay) -->
      <div class="absolute top-4 left-4 flex flex-wrap gap-2 pointer-events-none">
        <div v-if="isPopular" class="glass-dark text-white px-4 py-2 rounded-full text-sm font-bold">
          {{ $t('tour_detail.badge_popular') }}
        </div>
        <div class="glass-dark text-white px-4 py-2 rounded-full text-sm font-bold">
          <Star :size="14" class="text-amber-400 fill-amber-400 inline align-middle mr-0.5" />
          <span class="text-amber-400">{{ rating }}</span>
          <span class="ml-1">({{ reviewCount }} {{ $t('tour_detail.reviews_suffix') }})</span>
        </div>
        <div v-if="seatsLeft !== undefined && seatsLeft <= 10" class="bg-orange-500 text-white px-4 py-2 rounded-full text-sm font-bold animate-pulse">
          {{ $t('tour_detail.badge_seats_left', { n: seatsLeft }) }}
        </div>
      </div>

      <!-- Action buttons (top-right) -->
      <div class="absolute top-4 right-4 flex gap-2">
        <button class="bg-white/90 hover:bg-white text-slate-800 p-3 rounded-full shadow-lg transition-all">
          <Heart :size="20" />
        </button>
        <button class="bg-white/90 hover:bg-white text-slate-800 p-3 rounded-full shadow-lg transition-all">
          <Share2 :size="20" />
        </button>
      </div>

      <!-- View all photos button (bottom-right) -->
      <div class="absolute bottom-4 right-4">
        <button
          class="bg-white/95 text-slate-800 px-5 py-2.5 rounded-xl font-bold flex items-center gap-2 shadow-xl hover:bg-white transition-all text-sm"
          @click="openGallery(0)"
        >
          <Images :size="18" />
          ดูรูปทั้งหมด ({{ allImages.length }})
        </button>
      </div>
    </div>

    <!-- Gallery Lightbox -->
    <Teleport to="body">
      <Transition name="fade">
        <div
          v-if="showGallery"
          class="fixed inset-0 z-[200] bg-black/90 flex items-center justify-center"
          @keydown.esc="showGallery = false"
          tabindex="0"
          ref="lightboxEl"
        >
          <!-- Close -->
          <button
            class="absolute top-4 right-4 text-white/80 hover:text-white bg-white/10 hover:bg-white/20 rounded-full p-2 transition"
            @click="showGallery = false"
          >
            <X :size="24" />
          </button>

          <!-- Counter -->
          <div class="absolute top-4 left-1/2 -translate-x-1/2 text-white/70 text-sm font-medium">
            {{ galleryIndex + 1 }} / {{ allImages.length }}
          </div>

          <!-- Prev -->
          <button
            v-if="allImages.length > 1"
            class="absolute left-4 text-white/80 hover:text-white bg-white/10 hover:bg-white/20 rounded-full p-3 transition"
            @click="prevImage"
          >
            <ChevronLeft :size="28" />
          </button>

          <!-- Image -->
          <img
            :src="allImages[galleryIndex] || DEFAULT_IMG"
            :alt="`${title} - รูปที่ ${galleryIndex + 1}`"
            class="max-h-[85vh] max-w-[90vw] object-contain rounded-xl shadow-2xl select-none"
            @error="(e) => (e.target as HTMLImageElement).src = DEFAULT_IMG"
          />

          <!-- Next -->
          <button
            v-if="allImages.length > 1"
            class="absolute right-4 text-white/80 hover:text-white bg-white/10 hover:bg-white/20 rounded-full p-3 transition"
            @click="nextImage"
          >
            <ChevronRight :size="28" />
          </button>

          <!-- Thumbnails -->
          <div v-if="allImages.length > 1" class="absolute bottom-4 left-1/2 -translate-x-1/2 flex gap-2 overflow-x-auto max-w-[90vw] pb-1">
            <button
              v-for="(img, idx) in allImages"
              :key="idx"
              class="shrink-0 w-14 h-10 rounded-lg overflow-hidden border-2 transition"
              :class="idx === galleryIndex ? 'border-white' : 'border-transparent opacity-60 hover:opacity-100'"
              @click="galleryIndex = idx"
            >
              <img :src="img || DEFAULT_IMG" class="w-full h-full object-cover" />
            </button>
          </div>
        </div>
      </Transition>
    </Teleport>
  </div>
</template>

<script setup lang="ts">
import { Heart, Share2, Images, Star, X, ChevronLeft, ChevronRight } from 'lucide-vue-next'

const DEFAULT_IMG = 'https://placehold.co/1200x550/e2e8f0/94a3b8?text=No+Image'
function onImgError(e: Event) {
  (e.target as HTMLImageElement).src = DEFAULT_IMG
}

const props = defineProps<{
  image: string
  title: string
  rating: number
  reviewCount: number
  seatsLeft?: number
  isPopular?: boolean
  photoCount: number
  gallery?: string[]
}>()

// All images = cover + gallery
const allImages = computed(() => {
  const imgs: string[] = []
  if (props.image) imgs.push(props.image)
  for (const g of (props.gallery ?? [])) {
    if (g && g !== props.image) imgs.push(g)
  }
  return imgs.length ? imgs : [DEFAULT_IMG]
})

// Slots 2-5 in the desktop grid (indices 1-4)
const gridImages = computed(() => {
  const slots: string[] = []
  for (let i = 1; i <= 4; i++) {
    slots.push(allImages.value[i] ?? DEFAULT_IMG)
  }
  return slots
})

const showGallery  = ref(false)
const galleryIndex = ref(0)
const lightboxEl   = ref<HTMLElement | null>(null)

function openGallery(idx: number) {
  galleryIndex.value = idx
  showGallery.value  = true
  nextTick(() => lightboxEl.value?.focus())
}

function prevImage() {
  galleryIndex.value = (galleryIndex.value - 1 + allImages.value.length) % allImages.value.length
}
function nextImage() {
  galleryIndex.value = (galleryIndex.value + 1) % allImages.value.length
}
</script>

<style scoped>
.glass-dark {
  background: rgba(0, 0, 0, 0.4);
  backdrop-filter: blur(10px);
}
.fade-enter-active, .fade-leave-active { transition: opacity 0.2s ease; }
.fade-enter-from, .fade-leave-to { opacity: 0; }
</style>
