// ============================================================
// useWalkInBooking.ts — Composable สำหรับ Walk-in Booking
// Sales Module | Staff Web — Tour Booking System
//
// Flow: เลือก Tour → เลือก Package → กรอก Customer → กรอก Travelers
//       → คำนวณราคา → Submit
// ============================================================

import { ref, computed, watch } from 'vue'
import { useRouter } from 'vue-router'
import { useBookingStore } from '@/stores/bookingStore'
import { useAuthStore } from '@/stores/authStore'
import type { Traveler, Package } from '@/stores/bookingStore'

// Traveler template factory
function newTraveler(type: 'adult' | 'child' | 'infant' = 'adult'): Omit<Traveler, 'id' | 'booking_id'> {
  return {
    age_type:               type,
    title:                  type === 'adult' ? 'นาย' : 'Master',
    first_name_th:          '',
    last_name_th:           '',
    first_name_en:          '',
    last_name_en:           '',
    gender:                 'male',
    date_of_birth:          '',
    id_card_number:         '',
    passport_number:        '',
    phone:                  '',
    email:                  '',
    special_food:           'none',
    food_allergy_detail:    '',
    emergency_contact_name:  '',
    emergency_contact_phone: '',
  }
}

export function useWalkInBooking() {
  const router       = useRouter()
  const bookingStore = useBookingStore()
  const authStore    = useAuthStore()

  // ── Step state ────────────────────────────────────────────
  const currentStep = ref<1 | 2 | 3 | 4>(1)
  // Step 1: Tour + Package
  // Step 2: Customer info
  // Step 3: Travelers
  // Step 4: Confirm + submit

  // ── Step 1: Tour / Package selection ─────────────────────
  const selectedTourId    = ref<string>('')
  const selectedPackageId = ref<string>('')
  const packagesLoading   = ref(false)

  async function onTourChange(tourId: string) {
    packagesLoading.value = true
    try {
      await bookingStore.fetchPackagesByTour(tourId)
    } finally {
      packagesLoading.value = false
    }
  }

  const selectedPackage = computed<Package | undefined>(() =>
    bookingStore.packages.find(p => p.id === selectedPackageId.value)
  )

  // ── Step 2: Customer info ─────────────────────────────────
  const customerEmail    = ref('')
  const customerPhone    = ref('')
  const customerNameTh   = ref('')
  const existingCustomer = ref<{ id: string; name: string } | null>(null)
  const searchingCustomer = ref(false)

  async function lookupCustomer() {
    if (!customerEmail.value.trim()) return
    searchingCustomer.value = true
    try {
      const found = await bookingStore.findCustomerByEmail(customerEmail.value.trim())
      if (found) {
        existingCustomer.value = {
          id:   found.id,
          name: `${found.first_name_th} ${found.last_name_th}`,
        }
        customerNameTh.value = existingCustomer.value.name
        customerPhone.value  = found.phone ?? ''
      } else {
        existingCustomer.value = null
      }
    } finally {
      searchingCustomer.value = false
    }
  }

  // Reset customer lookup when email changes
  watch(customerEmail, () => { existingCustomer.value = null })

  // ── Step 3: Travelers ─────────────────────────────────────
  const travelers = ref<Omit<Traveler, 'id' | 'booking_id'>[]>([newTraveler('adult')])

  function addTraveler(type: 'adult' | 'child' | 'infant' = 'adult') {
    travelers.value.push(newTraveler(type))
  }

  function removeTraveler(index: number) {
    if (travelers.value.length > 1) {
      travelers.value.splice(index, 1)
    }
  }

  // ── Price calculation ─────────────────────────────────────
  const priceBreakdown = computed(() => {
    if (!selectedPackage.value) return { adults: 0, children: 0, infants: 0, total: 0 }
    const pkg     = selectedPackage.value
    const adults  = travelers.value.filter(t => t.age_type === 'adult').length
    const children = travelers.value.filter(t => t.age_type === 'child').length
    const infants = travelers.value.filter(t => t.age_type === 'infant').length
    return {
      adults:   adults  * pkg.price_adult,
      children: children * pkg.price_child,
      infants:  infants  * pkg.price_infant,
      total:    adults * pkg.price_adult + children * pkg.price_child + infants * pkg.price_infant,
    }
  })

  // ── Notes ─────────────────────────────────────────────────
  const notes = ref('')

  // ── Validation per step ───────────────────────────────────
  const step1Valid = computed(() => !!selectedTourId.value.trim() && !!selectedPackageId.value.trim())
  const step2Valid = computed(() => !!customerEmail.value.trim() && !!customerNameTh.value.trim())
  const step3Valid = computed(() =>
    travelers.value.length > 0 &&
    travelers.value.every(t =>
      t.first_name_th.trim() && t.last_name_th.trim() &&
      t.first_name_en.trim() && t.last_name_en.trim()
    )
  )

  function nextStep() {
    if (currentStep.value < 4) currentStep.value = (currentStep.value + 1) as any
  }

  function prevStep() {
    if (currentStep.value > 1) currentStep.value = (currentStep.value - 1) as any
  }

  // ── Toast ─────────────────────────────────────────────────
  const toast = ref<{ type: 'success' | 'error'; message: string } | null>(null)

  function showToast(type: 'success' | 'error', message: string) {
    toast.value = { type, message }
    setTimeout(() => { toast.value = null }, 3500)
  }

  // ── Submit ────────────────────────────────────────────────
  const submitting = ref(false)

  async function submit() {
    if (!selectedPackageId.value.trim() || !step3Valid.value) return

    submitting.value = true
    try {
      const staffId = authStore.user?.id ?? ''
      const pkg = selectedPackage.value
      if (!pkg) throw new Error('ไม่พบ package ที่เลือก')

      const numAdults   = travelers.value.filter(t => t.age_type === 'adult').length
      const numChildren = travelers.value.filter(t => t.age_type === 'child').length
      const numInfants  = travelers.value.filter(t => t.age_type === 'infant').length

      const packagePrice = numAdults * pkg.price_adult
                         + numChildren * pkg.price_child
                         + numInfants * pkg.price_infant

      // Resolve or use placeholder user_id (walk-in: use existing or empty string)
      const userId = existingCustomer.value?.id ?? staffId

      const bookingId = await bookingStore.createBooking(
        {
          user_id:               userId,
          package_id:            selectedPackageId.value,
          num_adults:            numAdults,
          num_children:          numChildren,
          num_infants:           numInfants,
          package_price:         packagePrice,
          equipment_rental_price: 0,
          equipment_deposit:     0,
          addon_price:           0,
          discount_amount:       0,
          total_price:           packagePrice,
          notes:                 notes.value.trim() || undefined,
          travelers:             travelers.value,
        },
        staffId,
      )

      showToast('success', 'สร้างการจองสำเร็จ')

      // Navigate to booking detail after short delay
      setTimeout(() => {
        router.push({ name: 'booking-detail', params: { id: bookingId } })
      }, 1200)
    } catch (e: any) {
      showToast('error', e.message ?? 'สร้างการจองไม่สำเร็จ')
    } finally {
      submitting.value = false
    }
  }

  // ── Init ──────────────────────────────────────────────────
  async function init() {
    await bookingStore.fetchTours()
  }

  return {
    // State
    currentStep,
    selectedTourId,
    selectedPackageId,
    selectedPackage,
    packagesLoading,

    customerEmail,
    customerPhone,
    customerNameTh,
    existingCustomer,
    searchingCustomer,

    travelers,
    notes,
    priceBreakdown,

    // Validation
    step1Valid,
    step2Valid,
    step3Valid,

    // Store data
    tours:    bookingStore.tours,
    packages: bookingStore.packages,
    loading:  bookingStore.loading,
    submitting,

    // Toast
    toast,

    // Actions
    onTourChange,
    lookupCustomer,
    addTraveler,
    removeTraveler,
    nextStep,
    prevStep,
    submit,
    init,
  }
}
