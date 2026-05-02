<template>
  <div>
    <!-- Loading -->
    <div v-if="loading" class="flex justify-center items-center py-48">
      <span class="loading loading-spinner loading-lg text-primary"></span>
    </div>

    <!-- Not found / Error -->
    <div v-else-if="!tour" class="max-w-7xl mx-auto px-6 py-24 text-center text-slate-400">
      <span class="material-symbols-outlined text-6xl mb-4 block">travel_explore</span>
      <p class="font-bold text-lg">{{ error ?? 'ไม่พบทัวร์นี้' }}</p>
      <NuxtLink to="/tours" class="mt-4 inline-block text-primary font-bold hover:underline">
        กลับหน้าทัวร์ทั้งหมด
      </NuxtLink>
    </div>

    <!-- Content -->
    <div v-else>
      <div class="max-w-7xl mx-auto px-4 sm:px-6 py-6">
        <!-- Breadcrumb -->
        <nav class="flex items-center gap-1.5 text-xs text-slate-400 mb-6 flex-wrap">
          <NuxtLink to="/" class="hover:text-primary">{{ $t('tour_detail.breadcrumb_home') }}</NuxtLink>
          <ChevronRight :size="12" class="text-slate-400" />
          <NuxtLink to="/tours" class="hover:text-primary">{{ $t('tour_detail.breadcrumb_tours') }}</NuxtLink>
          <ChevronRight :size="12" class="text-slate-400" />
          <span class="text-slate-600">{{ tour.location }}</span>
          <ChevronRight :size="12" class="text-slate-400" />
          <span class="text-forest font-bold">{{ tour.title }}</span>
        </nav>

        <!-- Hero image -->
        <ToursDetailHeroImage
          :image="tour.image"
          :gallery="tour.gallery"
          :title="tour.title"
          :rating="tour.rating"
          :review-count="tour.reviewCount"
          :seats-left="tour.seatsLeft"
          :is-popular="tour.isPopular"
          :photo-count="tour.photoCount"
        />

        <!-- Quick info bar -->
        <ToursDetailQuickInfoBar
          :location="tour.location"
          :duration-days="tour.durationDays"
          :duration-nights="tour.durationNights"
          :category="tour.category"
          :min-age="tour.minAge"
          :review-count="tour.reviewCount"
          :booking-count="tour.bookingCount"
        />

        <!-- Main 2-column layout -->
        <div class="flex flex-col lg:flex-row gap-10 xl:gap-12">

          <!-- ─── Left: Main content ─── -->
          <div class="flex-1 min-w-0">

            <!-- Trust strip -->
            <ToursDetailTrustStrip />

            <!-- Tab navigation -->
            <div class="mb-8">
              <div class="flex gap-6 sm:gap-10 border-b border-slate-200 mb-8 overflow-x-auto hide-scrollbar">
                <button
                  v-for="tab in tabs"
                  :key="tab.key"
                  :class="activeTab === tab.key
                    ? 'border-b-2 border-primary text-primary font-bold'
                    : 'text-slate-400 hover:text-primary font-medium transition-colors'"
                  class="pb-4 px-1 sm:px-2 text-base sm:text-lg whitespace-nowrap"
                  @click="activeTab = tab.key"
                >
                  {{ tab.label }}
                </button>
              </div>

              <!-- Tab: Packages & Price -->
              <div v-if="activeTab === 'packages'">
                <ToursDetailDatePills
                  v-model="selectedDate"
                  :dates="tour.dates"
                />
                <ToursDetailPackageTable
                  v-if="selectedPackages.length"
                  :packages="selectedPackages"
                />
                <ToursDetailTentativeForm
                  v-if="tour.tentative"
                  :month="tour.tentative.month"
                  :interested-count="tour.tentative.interestedCount"
                  :needed-count="tour.tentative.neededCount"
                />
              </div>

              <!-- Tab: Tour Info -->
              <div v-else-if="activeTab === 'info'">
                <div v-if="tour.description" class="prose max-w-none text-slate-600 leading-relaxed whitespace-pre-line mb-6">
                  {{ tour.description }}
                </div>
                <div v-if="tour.highlights" class="bg-green-50 border border-green-100 rounded-2xl p-6">
                  <h3 class="font-bold text-forest mb-3 flex items-center gap-2">
                    <span class="material-symbols-outlined text-primary">stars</span>
                    จุดเด่น
                  </h3>
                  <p class="text-slate-600 whitespace-pre-line text-sm leading-relaxed">{{ tour.highlights }}</p>
                </div>
                <div v-if="!tour.description && !tour.highlights" class="text-slate-500 py-8 text-center">
                  <Footprints :size="48" class="text-slate-300 mx-auto mb-3" />
                  <p>ข้อมูลทัวร์กำลังเตรียม...</p>
                </div>
              </div>

              <!-- Tab: Reviews -->
              <div v-else-if="activeTab === 'reviews'">
                <div v-if="reviewsLoading" class="flex justify-center py-12">
                  <span class="loading loading-spinner loading-md text-primary"></span>
                </div>
                <div v-else-if="!tourReviews.length" class="text-slate-500 py-8 text-center">
                  <Star :size="48" class="text-slate-300 mx-auto mb-3" />
                  <p>ยังไม่มีรีวิวสำหรับทัวร์นี้</p>
                </div>
                <div v-else class="space-y-6">
                  <div
                    v-for="rv in tourReviews"
                    :key="rv.id"
                    class="bg-white border border-slate-100 rounded-2xl p-6 shadow-sm"
                  >
                    <div class="flex items-center gap-3 mb-3">
                      <img v-if="rv.avatar_url" :src="rv.avatar_url" referrerpolicy="no-referrer" class="w-10 h-10 rounded-full object-cover border border-slate-200" :alt="rv.name" />
                      <div v-else class="w-10 h-10 rounded-full bg-primary/10 flex items-center justify-center">
                        <span class="text-primary font-bold text-sm">{{ rv.name?.charAt(0) ?? '?' }}</span>
                      </div>
                      <div>
                        <p class="font-bold text-forest text-sm">{{ rv.name }}</p>
                        <div class="flex gap-0.5 mt-0.5">
                          <span
                            v-for="i in 5" :key="i"
                            class="text-sm leading-none"
                            :class="i <= rv.rating ? 'text-amber-400' : 'text-slate-200'"
                          >★</span>
                        </div>
                      </div>
                    </div>
                    <p class="text-slate-600 text-sm leading-relaxed">"{{ rv.body }}"</p>
                    <div v-if="rv.photo_urls?.length" class="grid grid-cols-3 gap-2 mt-4 rounded-xl overflow-hidden">
                      <img
                        v-for="(photo, i) in rv.photo_urls.slice(0, 3)"
                        :key="i"
                        :src="photo"
                        alt="trip photo"
                        class="h-20 w-full object-cover"
                      />
                    </div>
                  </div>
                </div>
              </div>
            </div>

            <!-- Related tours -->
            <ToursDetailRelatedTours :tours="tour.related" />
          </div>

          <!-- ─── Right: Booking sidebar ─── -->
          <aside class="w-full lg:w-[380px] xl:w-[400px] shrink-0">
            <div class="lg:sticky" style="top: 110px">
              <ToursDetailBookingSidebar
                :packages="selectedPackages.length ? selectedPackages : tour.allPackages"
                :rating="tour.rating"
                :review-count="tour.reviewCount"
                @book="handleBook"
              />
            </div>
          </aside>

        </div>
      </div>

      <!-- FAQ + Cancel Policy -->
      <ToursDetailFaqSection
        :faqs="tour.faqs"
        :cancel-policy="tour.cancelPolicy"
      />
    </div>
  </div>
</template>

<script setup lang="ts">
import { ChevronRight, Footprints, Star } from 'lucide-vue-next'
import type { TourDate } from '~/components/Tours/Detail/DatePills.vue'
import type { TourPackage } from '~/components/Tours/Detail/PackageTable.vue'
import type { FaqItem, CancelPolicyItem } from '~/components/Tours/Detail/FaqSection.vue'
import type { RelatedTour } from '~/components/Tours/Detail/RelatedTours.vue'
import { useSupabase, type TourCardRow } from '~/composables/useSupabase'

const { t } = useI18n()
const route  = useRoute()
const tourId = route.params.id as string

// ─── Data ────────────────────────────────────────────
const loading = ref(true)
const error   = ref<string | null>(null)

interface TourDetail {
  id: string
  title: string
  location: string
  category: string
  durationDays: number
  durationNights: number
  minAge: number | null
  image: string
  gallery: string[]
  rating: number
  reviewCount: number
  bookingCount: string
  isPopular: boolean
  seatsLeft: number | null
  photoCount: number
  description: string | null
  highlights: string | null
  dates: TourDate[]
  allPackages: TourPackage[]
  packagesByDate: Record<string, TourPackage[]>
  tentative: { month: string; interestedCount: number; neededCount: number } | null
  faqs: FaqItem[]
  cancelPolicy: CancelPolicyItem[]
  related: RelatedTour[]
}

const tour = ref<TourDetail | null>(null)

// ─── Default FAQ + Cancel Policy ─────────────────────
const DEFAULT_FAQS: FaqItem[] = [
  {
    q: 'ต้องเตรียมตัวอย่างไรสำหรับการเดินป่าครั้งแรก?',
    a: 'ควรออกกำลังกายคาร์ดิโออย่างน้อย 2 สัปดาห์ก่อนเดินทาง และเตรียมอุปกรณ์ตามเช็คลิสต์ที่เราส่งให้ทางอีเมลหลังจอง',
  },
  {
    q: 'มีห้องน้ำและที่อาบน้ำระหว่างทัวร์ไหม?',
    a: 'ขึ้นอยู่กับเส้นทาง สำหรับทัวร์เดินป่าส่วนใหญ่จะใช้ส้วมหลุมชั่วคราว แนะนำเตรียมทิชชู่เปียกเพื่อสุขอนามัย',
  },
]

const DEFAULT_CANCEL_POLICY: CancelPolicyItem[] = [
  { color: 'green',  text: 'ยกเลิกก่อนเดินทาง 15 วันขึ้นไป: คืนเงินเต็มจำนวน 100%' },
  { color: 'orange', text: 'ยกเลิกก่อนเดินทาง 7-14 วัน: คืนเงิน 50% หรือเก็บเครดิตไว้ใช้รอบหน้า' },
  { color: 'red',    text: 'ยกเลิกน้อยกว่า 7 วันก่อนเดินทาง: ขอสงวนสิทธิ์ไม่คืนเงินทุกกรณี' },
]

// ─── Helpers ─────────────────────────────────────────
const THAI_MONTHS = ['ม.ค.','ก.พ.','มี.ค.','เม.ย.','พ.ค.','มิ.ย.','ก.ค.','ส.ค.','ก.ย.','ต.ค.','พ.ย.','ธ.ค.']

function formatThaiDate(dateStr: string): string {
  const d = new Date(dateStr)
  return `${d.getDate()} ${THAI_MONTHS[d.getMonth()]} ${d.getFullYear() + 543 - 2500}`
}

function pkgDateStatus(pkg: { status: string; available_seats: number }): TourDate['status'] {
  if (pkg.status === 'full') return 'full'
  if (pkg.available_seats <= 3) return 'almost'
  return 'available'
}

function buildPackages(rawPkgs: any[]): TourPackage[] {
  // Collect all unique feature labels across all packages
  const allLabels = new Set<string>()
  for (const p of rawPkgs) {
    for (const label of (p.inclusions as string[] ?? [])) allLabels.add(label)
    for (const label of (p.exclusions as string[] ?? [])) allLabels.add(label)
  }
  const labels = [...allLabels]

  return rawPkgs.map((p, idx) => {
    const inclSet = new Set<string>(p.inclusions as string[] ?? [])
    return {
      id:          p.id,
      name:        p.name,
      price:       Number(p.price_adult),
      recommended: idx === 1, // แนะนำ package ที่ 2 (มักเป็น Premium)
      features:    labels.map(label => ({ label, included: inclSet.has(label) })),
    }
  })
}

// ─── Fetch ───────────────────────────────────────────
onMounted(async () => {
  const supabase = useSupabase()

  // 1. tour + packages + stats ดึงพร้อมกัน
  const [tourRes, pkgRes, statsRes] = await Promise.all([
    supabase
      .from('tours')
      .select('id,title_th,location,category,duration_days,duration_nights,min_age,cover_image_url,gallery_urls,description_th,highlights,is_active')
      .eq('id', tourId)
      .eq('is_active', true)
      .single(),

    supabase
      .from('packages')
      .select('id,name,departure_date,return_date,price_adult,price_child,available_seats,total_seats,inclusions,exclusions,status')
      .eq('tour_id', tourId)
      .in('status', ['open', 'full'])
      .order('departure_date', { ascending: true }),

    supabase
      .from('v_tour_cards')
      .select('avg_rating,review_count,booking_count,total_available_seats,is_featured')
      .eq('id', tourId)
      .single(),
  ])

  if (tourRes.error || !tourRes.data) {
    error.value = tourRes.error?.message ?? 'ไม่พบทัวร์นี้'
    loading.value = false
    return
  }

  const t0    = tourRes.data as any
  const pkgs  = (pkgRes.data as any[]) ?? []
  const stats = (statsRes.data as any) ?? {}

  // 2. Related tours (same category, exclude current)
  const relRes = await supabase
    .from('v_tour_cards')
    .select('id,title_th,location,cover_image_url,min_price')
    .eq('category', t0.category)
    .neq('id', tourId)
    .limit(4)

  const related: RelatedTour[] = ((relRes.data as any[]) ?? []).map(r => ({
    id:       r.id,
    location: r.location,
    title:    r.title_th,
    price:    Number(r.min_price ?? 0),
    image:    r.cover_image_url ?? '',
  }))

  // 3. Map packages → dates (unique by departure_date)
  const dateMap: Record<string, any[]> = {}
  for (const p of pkgs) {
    if (!dateMap[p.departure_date]) dateMap[p.departure_date] = []
    dateMap[p.departure_date].push(p)
  }

  const dates: TourDate[] = Object.entries(dateMap).map(([dep, depPkgs]) => {
    const ret = depPkgs[0].return_date
    const worstStatus = depPkgs.some(p => p.status === 'full' && depPkgs.length === 1)
      ? 'full'
      : depPkgs.some(p => p.available_seats <= 3)
        ? 'almost'
        : 'available'
    return {
      label:  `${formatThaiDate(dep)} - ${formatThaiDate(ret)}`,
      status: worstStatus as TourDate['status'],
      _dep:   dep,
    } as TourDate & { _dep: string }
  })

  // 4. packagesByDate
  const packagesByDate: Record<string, TourPackage[]> = {}
  for (const [dep, depPkgs] of Object.entries(dateMap)) {
    packagesByDate[`${formatThaiDate(dep)} - ${formatThaiDate(depPkgs[0].return_date)}`] = buildPackages(depPkgs)
  }

  const allPackages = buildPackages(pkgs)

  tour.value = {
    id:            t0.id,
    title:         t0.title_th,
    location:      t0.location,
    category:      t0.category,
    durationDays:  t0.duration_days,
    durationNights: t0.duration_nights,
    minAge:        t0.min_age,
    image:         t0.cover_image_url ?? '',
    gallery:       (t0.gallery_urls as string[]) ?? [],
    rating:        Number(stats.avg_rating ?? 0),
    reviewCount:   Number(stats.review_count ?? 0),
    bookingCount:  Number(stats.booking_count ?? 0).toLocaleString(),
    isPopular:     Boolean(stats.is_featured),
    seatsLeft:     stats.total_available_seats ?? null,
    photoCount:    (t0.gallery_urls as string[])?.length ?? 0,
    description:   t0.description_th,
    highlights:    t0.highlights,
    dates,
    allPackages,
    packagesByDate,
    tentative:     null,
    faqs:          DEFAULT_FAQS,
    cancelPolicy:  DEFAULT_CANCEL_POLICY,
    related,
  }

  loading.value = false
})

// ─── UI State ────────────────────────────────────────
const activeTab    = ref<'packages' | 'info' | 'reviews'>('packages')
const selectedDate = ref('')

// ─── Reviews ─────────────────────────────────────────
interface TourReview {
  id: string
  name: string
  avatar_url: string | null
  body: string
  rating: number
  photo_urls: string[]
}
const tourReviews   = ref<TourReview[]>([])
const reviewsLoading = ref(false)
const reviewsLoaded  = ref(false)

watch(activeTab, async (tab) => {
  if (tab !== 'reviews' || reviewsLoaded.value) return
  reviewsLoading.value = true
  const supabase = useSupabase()
  const { data } = await supabase
    .from('reviews')
    .select('id, name, avatar_url, body, rating, photo_urls')
    .eq('tour_id', tourId)
    .eq('is_active', true)
    .order('sort_order', { ascending: true })
  tourReviews.value  = (data as TourReview[]) ?? []
  reviewsLoaded.value = true
  reviewsLoading.value = false
})

watch(tour, (val) => {
  if (val?.dates.length) selectedDate.value = val.dates[0].label
}, { immediate: true })

const selectedPackages = computed<TourPackage[]>(() => {
  if (!tour.value || !selectedDate.value) return []
  return tour.value.packagesByDate[selectedDate.value] ?? []
})

const tabs = computed(() => [
  { key: 'packages', label: t('tour_detail.tab_packages') },
  { key: 'info',     label: t('tour_detail.tab_info') },
  { key: 'reviews',  label: t('tour_detail.tab_reviews', { n: tour.value?.reviewCount ?? 0 }) },
])

// ─── SEO ─────────────────────────────────────────────
useSeoMeta({
  title:       () => tour.value ? t('tour_detail.seo_title', { name: tour.value.title }) : 'ทัวร์',
  description: () => tour.value ? t('tour_detail.seo_description', { name: tour.value.title }) : '',
})

// ─── Handlers ────────────────────────────────────────
function handleBook(payload: { packageId: string; adults: number; children: number; total: number }) {
  navigateTo(`/booking/${payload.packageId}`)
}
</script>

<style scoped>
.hide-scrollbar::-webkit-scrollbar { display: none; }
.hide-scrollbar { -ms-overflow-style: none; scrollbar-width: none; }
</style>
