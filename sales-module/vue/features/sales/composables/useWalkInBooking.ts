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
    traveler_type:  type,
    title:          type === 'adult' ? 'นาย' : 'Master',
    first_name_th:  '',
    last_name_th:   '',
    first_name_en:  '',
    last_name_en:   '',
    gender:         'male',
    date_of_birth:  null,
    passport_no:    null,
    passport_expiry: null,
    phone:          null,
    special_meal:   null,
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
  const selectedTourId    = ref<string | null>(null)
  const selectedPackageId = ref<string | null>(null)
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
    const adults  = travelers.value.filter(t => t.traveler_type === 'adult').length
    const children = travelers.value.filter(t => t.traveler_type === 'child').length
    const infants = travelers.value.filter(t => t.traveler_type === 'infant').length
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
  const step1Valid = computed(() => !!selectedTourId.value && !!selectedPackageId.value)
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
    if (!selectedPackageId.value || !step3Valid.value) return

    submitting.value = true
    try {
      const staffId = authStore.user?.id ?? null

      const booking = await bookingStore.createBooking(
        {
          package_id:        selectedPackageId.value,
          customer_email:    customerEmail.value.trim(),
          customer_phone:    customerPhone.value.trim() || null,
          customer_name_th:  customerNameTh.value.trim(),
          existing_customer_id: existingCustomer.value?.id ?? null,
          travelers:         travelers.value,
          notes:             notes.value.trim() || null,
        },
        staffId,
      )

      showToast('success', `สร้างการจอง ${booking.booking_ref} สำเร็จ`)

      // Navigate to booking detail after short delay
      setTimeout(() => {
        router.push({ name: 'booking-detail', params: { id: booking.id } })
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
