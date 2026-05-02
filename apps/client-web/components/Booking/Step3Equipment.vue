<template>
  <div class="max-w-2xl mx-auto px-4 py-6 space-y-6">

    <!-- ─── Urgency mini-bar ──────────────────────────────────────────────── -->
    <div class="bg-amber-50 border border-amber-200 rounded-2xl px-4 py-2.5 flex items-center gap-2">
      <Lock :size="15" class="text-amber-600 shrink-0" />
      <span class="text-amber-700 text-sm font-medium">ที่นั่งสำรองไว้ให้คุณ — {{ countdown }}</span>
    </div>

    <!-- ─── Checklist ─────────────────────────────────────────────────────── -->
    <div class="bg-white rounded-2xl border border-slate-200 shadow-sm overflow-hidden">
      <div class="px-4 py-3 bg-slate-50 border-b border-slate-100">
        <h3 class="font-bold text-forest text-sm flex items-center gap-1.5"><Package :size="15" class="text-forest" /> อุปกรณ์ที่ต้องเตรียมมาเอง</h3>
        <p class="text-xs text-slate-500 mt-0.5">ทำเครื่องหมายเพื่อ track การเตรียมของคุณ</p>
      </div>

      <div class="p-4 space-y-4">
        <div v-for="cat in CHECKLIST_CATEGORIES" :key="cat.title">
          <p class="text-xs font-bold text-slate-500 uppercase tracking-wide mb-2">{{ cat.title }}</p>
          <div class="grid grid-cols-2 gap-2">
            <label
              v-for="item in cat.items"
              :key="item"
              class="flex items-center gap-2 text-sm text-forest cursor-pointer group"
            >
              <input
                type="checkbox"
                v-model="checked"
                :value="item"
                class="w-4 h-4 rounded border-slate-300 text-primary focus:ring-primary"
              />
              <span :class="checked.includes(item) ? 'line-through text-slate-400' : ''">{{ item }}</span>
            </label>
          </div>
        </div>

        <!-- Progress bar -->
        <div class="pt-2">
          <div class="flex justify-between text-xs text-slate-400 mb-1">
            <span>ความพร้อม</span>
            <span>{{ checked.length }}/{{ totalItems }} รายการ</span>
          </div>
          <div class="w-full bg-slate-100 rounded-full h-1.5">
            <div
              class="h-full bg-primary rounded-full transition-all duration-300"
              :style="{ width: (checked.length / totalItems * 100) + '%' }"
            />
          </div>
          <p v-if="checked.length === totalItems" class="text-xs text-green-600 font-bold mt-1 flex items-center gap-1">
            <CheckCircle2 :size="13" /> เตรียมพร้อมครบแล้ว!
          </p>
        </div>
      </div>
    </div>

    <!-- ─── Equipment Rental ───────────────────────────────────────────────── -->
    <div class="bg-white rounded-2xl border border-slate-200 shadow-sm overflow-hidden">
      <div class="px-4 py-3 bg-green-50 border-b border-green-100">
        <div class="flex items-center justify-between">
          <div>
            <h3 class="font-bold text-forest text-sm flex items-center gap-1.5"><ShoppingBag :size="15" class="text-forest" /> เช่าอุปกรณ์เพิ่มเติม</h3>
            <p class="text-xs text-slate-500 mt-0.5">ไม่ต้องแบกจากบ้าน — รับที่จุดนัดพบ</p>
          </div>
          <span class="text-xs bg-green-100 text-green-700 font-bold px-2 py-1 rounded-full">ราคาพิเศษ</span>
        </div>
      </div>

      <!-- Loading -->
      <div v-if="equipLoading" class="flex justify-center py-8">
        <span class="loading loading-spinner loading-md text-primary"></span>
      </div>

      <div v-else class="divide-y divide-slate-100">
        <div
          v-for="item in rentalItems"
          :key="item.id"
          class="px-4 py-3 flex items-center gap-3"
        >
          <!-- Icon -->
          <div class="text-2xl w-10 text-center flex-shrink-0">{{ item.icon }}</div>

          <!-- Info -->
          <div class="flex-1 min-w-0">
            <p class="font-bold text-forest text-sm">{{ item.nameTh }}</p>
            <p class="text-xs text-slate-500">
              ฿{{ item.pricePerDay.toLocaleString('th-TH') }} / วัน × {{ item.days }} วัน
              <span v-if="item.quantity > 0" class="text-primary font-bold ml-1">
                = ฿{{ (item.pricePerDay * item.days * item.quantity).toLocaleString('th-TH') }}
              </span>
            </p>
          </div>

          <!-- Quantity control -->
          <div class="flex items-center gap-1.5 flex-shrink-0">
            <button
              class="w-7 h-7 rounded-full border border-slate-300 text-slate-600 hover:border-primary hover:text-primary transition font-bold text-sm disabled:opacity-30"
              :disabled="item.quantity === 0"
              @click="decrement(item)"
            >−</button>
            <span class="w-6 text-center font-bold text-forest text-sm">{{ item.quantity }}</span>
            <button
              class="w-7 h-7 rounded-full border border-slate-300 text-slate-600 hover:border-primary hover:text-primary transition font-bold text-sm disabled:opacity-30"
              :disabled="item.quantity >= item.maxQuantity"
              @click="increment(item)"
            >+</button>
          </div>
        </div>
      </div><!-- end v-else -->

      <!-- Rental total -->
      <div v-if="!equipLoading && rentalTotal > 0" class="px-4 py-3 bg-green-50 border-t border-green-100 flex justify-between items-center">
        <span class="text-sm font-bold text-forest">รวมค่าเช่าอุปกรณ์</span>
        <span class="text-primary font-bold text-base">+฿{{ rentalTotal.toLocaleString('th-TH') }}</span>
      </div>
      <div v-else-if="!equipLoading" class="px-4 py-2 border-t border-slate-100 text-xs text-slate-400 text-center">
        ไม่เลือกเช่าอุปกรณ์ (ข้ามได้เลย)
      </div>
    </div>

    <!-- ─── Price summary preview ──────────────────────────────────────────── -->
    <div class="bg-white rounded-2xl border border-slate-200 shadow-sm p-4 space-y-2 text-sm">
      <div class="flex justify-between text-slate-600">
        <span>ค่าทัวร์</span>
        <span>{{ formatCurrency(tourTotal) }}</span>
      </div>
      <div v-if="rentalTotal > 0" class="flex justify-between text-green-600">
        <span>ค่าเช่าอุปกรณ์</span>
        <span>+{{ formatCurrency(rentalTotal) }}</span>
      </div>
      <div class="border-t border-slate-100 pt-2 flex justify-between font-bold text-forest text-base">
        <span>ยอดรวม</span>
        <span>{{ formatCurrency(tourTotal + rentalTotal) }}</span>
      </div>
    </div>

    <!-- ─── Actions ───────────────────────────────────────────────────────── -->
    <div class="flex gap-3">
      <button
        class="flex-none border-2 border-slate-300 text-slate-600 font-semibold px-4 py-3.5 rounded-2xl text-sm hover:border-primary hover:text-primary transition flex items-center gap-1.5"
        @click="emit('back')"
      >
        <ArrowLeft :size="16" /> ย้อนกลับ
      </button>
      <button
        class="flex-1 bg-primary text-white font-bold py-3.5 rounded-2xl text-sm hover:bg-leaf transition-colors shadow-sm flex items-center justify-center gap-2"
        @click="handleNext"
      >
        <CheckCircle2 v-if="rentalTotal > 0" :size="16" />
        {{ rentalTotal > 0 ? 'ยืนยันอุปกรณ์และดำเนินการต่อ' : 'ข้ามขั้นตอนนี้ →' }}
      </button>
    </div>

  </div>
</template>

<script setup lang="ts">
import { Lock, Package, ShoppingBag, CheckCircle2, ArrowLeft, Check } from 'lucide-vue-next'
import type { RentalItem } from '~/types/booking'
import { formatCurrency } from '~/utils/formatters'

const props = defineProps<{
  tourTotal: number
  durationDays: number
  tourId?: string
}>()

const emit = defineEmits<{
  'next': [items: RentalItem[], total: number]
  'back': []
}>()

// ─── Load equipment from Supabase ─────────────────────────────────────────────
import { useSupabase } from '~/composables/useSupabase'

const equipLoading = ref(false)

// ─── Checklist ────────────────────────────────────────────────────────────────
const CHECKLIST_CATEGORIES = [
  {
    title: 'เสื้อผ้า & รองเท้า',
    items: ['รองเท้าเดินป่า', 'ถุงเท้าหนา 2-3 คู่', 'เสื้อแขนยาว', 'เสื้อกันหนาว', 'กางเกงขายาว'],
  },
  {
    title: 'อุปกรณ์ส่วนตัว',
    items: ['ครีมกันแดด SPF50+', 'ยาส่วนตัว', 'น้ำดื่ม 1-2 ลิตร', 'ของว่างระหว่างทาง', 'กล้องถ่ายรูป'],
  },
  {
    title: 'เอกสาร',
    items: ['บัตรประชาชน / Passport', 'สำเนาใบจอง'],
  },
]

const totalItems = CHECKLIST_CATEGORIES.reduce((s, c) => s + c.items.length, 0)
const checked = ref<string[]>([])

// ─── Rental Items ─────────────────────────────────────────────────────────────
const CATEGORY_ICON: Record<string, string> = {
  snorkel:   '🤿',
  dive:      '🌊',
  outdoor:   '🏕️',
  safety:    '🦺',
  camping:   '⛺',
  photo:     '📷',
  transport: '🎒',
  other:     '📦',
}

const rentalItems = ref<RentalItem[]>([])

onMounted(async () => {
  const supabase = useSupabase()
  equipLoading.value = true

  let query = supabase
    .from('equipments')
    .select('id,name_th,category,daily_rate,stock_available')
    .eq('is_active', true)
    .gt('daily_rate', 0)
    .gt('stock_available', 0)

  // ถ้ามี tourId ให้โหลดเฉพาะ equipment ที่ผูกกับทัวร์นั้น
  if (props.tourId) {
    const { data: linked } = await supabase
      .from('tour_equipments')
      .select('equipment_id')
      .eq('tour_id', props.tourId)

    if (linked?.length) {
      const ids = linked.map((r: any) => r.equipment_id)
      query = query.in('id', ids)
    }
  }

  query = query.order('category').order('name_th')

  const { data } = await query
  equipLoading.value = false

  if (data?.length) {
    rentalItems.value = (data as any[]).map(r => ({
      id:          r.id,
      nameTh:      r.name_th,
      nameEn:      '',
      icon:        CATEGORY_ICON[r.category] ?? '📦',
      pricePerDay: Number(r.daily_rate),
      days:        props.durationDays,
      quantity:    0,
      maxQuantity: Math.min(Number(r.stock_available), 8),
    }))
  } else {
    // fallback ถ้าไม่มีข้อมูลใน DB
    rentalItems.value = [
      { id: 'tent',     nameTh: 'เต็นท์ 2 คน',       nameEn: 'Tent',           icon: '⛺', pricePerDay: 200, days: props.durationDays, quantity: 0, maxQuantity: 5 },
      { id: 'sleeping', nameTh: 'ถุงนอน',             nameEn: 'Sleeping Bag',   icon: '🛌', pricePerDay: 100, days: props.durationDays, quantity: 0, maxQuantity: 8 },
      { id: 'poles',    nameTh: 'ไม้เท้าเดินป่า',     nameEn: 'Trekking Poles', icon: '🥾', pricePerDay:  50, days: props.durationDays, quantity: 0, maxQuantity: 8 },
      { id: 'pack',     nameTh: 'เป้สะพายหลัง 40L',  nameEn: 'Backpack 40L',   icon: '🎒', pricePerDay:  80, days: props.durationDays, quantity: 0, maxQuantity: 8 },
      { id: 'rain',     nameTh: 'เสื้อกันฝน',         nameEn: 'Rain Jacket',    icon: '🧥', pricePerDay:  60, days: props.durationDays, quantity: 0, maxQuantity: 8 },
      { id: 'lamp',     nameTh: 'ไฟฉายคาดหัว',        nameEn: 'Headlamp',       icon: '🔦', pricePerDay:  30, days: props.durationDays, quantity: 0, maxQuantity: 8 },
    ]
  }
})

const rentalTotal = computed(() =>
  rentalItems.value.reduce((s, i) => s + i.pricePerDay * i.days * i.quantity, 0)
)

function increment(item: RentalItem) { if (item.quantity < item.maxQuantity) item.quantity++ }
function decrement(item: RentalItem) { if (item.quantity > 0) item.quantity-- }

// ─── Countdown (shared urgency — ref ด้วยตัวเอง เพราะ Step 2 countdown อาจรีเซ็ต) ───
const secs = ref(15 * 60)
const countdown = computed(() => {
  const m = Math.floor(secs.value / 60)
  const s = secs.value % 60
  return `${String(m).padStart(2,'0')}:${String(s).padStart(2,'0')}`
})
let timer: ReturnType<typeof setInterval> | null = null
onMounted(() => { timer = setInterval(() => { if (secs.value > 0) secs.value-- }, 1000) })
onUnmounted(() => { if (timer) clearInterval(timer) })

// ─── Next ─────────────────────────────────────────────────────────────────────
function handleNext() {
  const selected = rentalItems.value.filter(i => i.quantity > 0)
  emit('next', selected, rentalTotal.value)
}
</script>
