// ─── Booking Flow Types ───────────────────────────────────────────────────────

export type BookingStep = 1 | 2 | 3 | 4 | 5 | 6
export type AgeType = 'adult' | 'child' | 'infant'
export type FoodType = 'none' | 'vegetarian' | 'vegan' | 'halal' | 'allergy' | 'other'
export type DateStatus = 'available' | 'almost' | 'full'
export type DocType = 'id_card' | 'passport'
export type GenderType = 'male' | 'female' | 'other'
export type TitleType = 'นาย' | 'นาง' | 'นางสาว' | 'เด็กชาย' | 'เด็กหญิง'

// ─── Pickup Point ─────────────────────────────────────────────────────────────

export interface PickupPoint {
  id: string
  name: string              // "เชียงใหม่", "กรุงเทพฯ"
  address: string           // "ลานจอดรถ ม.เชียงใหม่"
  mapUrl?: string
  pickupTime: string        // "05:30"
  priceDeltaAdult: number   // บวกเพิ่มต่อผู้ใหญ่
  priceDeltaChild: number
  priceDeltaInfant: number
  notes?: string            // "ลงจาก BTS ทางออก 3"
  sortOrder: number
}

// ─── Equipment Rental ─────────────────────────────────────────────────────────

export interface RentalItem {
  id: string
  nameTh: string
  nameEn: string
  icon: string
  pricePerDay: number  // ราคาต่อวัน
  days: number         // จำนวนวัน (ดึงจาก tour duration)
  quantity: number     // จำนวนที่เลือก (0 = ไม่เช่า)
  maxQuantity: number  // จำกัดสูงสุด
}

// ─── Mock Package Data ────────────────────────────────────────────────────────

export interface PackageDate {
  label: string        // "12–14 ม.ค. 2569"
  isoDate: string      // "2026-01-12"
  status: DateStatus
  seatsLeft: number
  viewersCount: number // mock: คนดูอยู่ตอนนี้
  hasEarlyBird: boolean
  earlyBirdDeadline?: string // iso date
  earlyBirdPercent?: number
}

export interface PackageOption {
  id: string           // 'standard' | 'premium'
  name: string         // 'Standard' | 'Premium'
  priceAdult: number
  priceChild: number
  priceInfant: number
  inclusions: string[]
  recommended: boolean
}

export interface TourPackageMock {
  packageId: string    // route param (e.g. '1-premium')
  tourId: string
  tourTitle: string
  tourLocation: string
  tourImage: string
  tourDurationDays: number
  tourDurationNights: number
  tourRating: number
  tourBookingCount: string  // "2,400+"
  tourCategory: string
  tourMinAge: number
  depositPercent: number    // 30
  cancelFreeDays: number    // 15
  packages: PackageOption[]
  dates: PackageDate[]
  pickupPoints: PickupPoint[]   // จุดรับผู้โดยสาร (FK → package_pickup_points)
  allowWalkIn: boolean          // อนุญาตจ่ายหน้างานได้ไหม
  walkInFeeAdult: number        // ค่าเพิ่มถ้า walk-in (ต่อผู้ใหญ่)
  walkInFeeChild: number        // ค่าเพิ่มถ้า walk-in (ต่อเด็ก)
}

// ─── Draft State ──────────────────────────────────────────────────────────────

export interface TravelerDraft {
  title: TitleType | ''
  firstNameTh: string
  lastNameTh: string
  firstNameEn: string
  lastNameEn: string
  nickname: string
  gender: GenderType | ''
  dateOfBirth: string
  docType: DocType
  idCardNumber: string
  passportNumber: string
  food: FoodType
  foodAllergyDetail: string
  emergencyName: string
  emergencyPhone: string
  emergencyRelation: string
  ageType: AgeType
}

export interface RefundBankInfo {
  type: 'bank' | 'promptpay'
  bankName: string
  bankCode: string
  accountNumber: string
  accountName: string
  promptpayId: string
}

export interface Step1Data {
  selectedPackageId: string
  selectedDate: string       // "12–14 ม.ค. 2569"
  selectedIsoDate: string
  numAdults: number
  numChildren: number
  numInfants: number
  pickupPointId: string      // '' = ยังไม่เลือก | 'walk_in' = หน้างาน | UUID = จุดรับ
}

export interface BookingDraft {
  packageId: string
  tourTitle: string
  packageName: string
  selectedDate: string
  selectedIsoDate: string
  numAdults: number
  numChildren: number
  numInfants: number
  pricePerAdult: number
  pricePerChild: number
  pricePerInfant: number
  pickupPointId: string      // '' | 'walk_in' | UUID
  pickupPointName: string    // "เชียงใหม่" | "หน้างาน" | ""
  pickupPointTime: string    // "05:00" | ""
  pickupPriceDelta: number   // ราคาเพิ่มรวมทุกคน (คำนวณแล้ว)
  travelers: TravelerDraft[]
  rentalItems: RentalItem[]
  rentalTotal: number
  couponCode: string
  discountAmount: number
  totalPrice: number
  refundBankInfo: RefundBankInfo | null
  createdAt: string
}

// ─── Mock Bank Account (for payment page) ────────────────────────────────────

export interface MockBankAccount {
  id: string
  bankCode: string
  bankName: string
  accountNumber: string
  accountName: string
  promptpayId: string | null
  qrImageUrl: string | null
  isPrimary: boolean
}

// ─── Coupon ───────────────────────────────────────────────────────────────────

export interface CouponResult {
  code: string
  discountType: 'percent' | 'fixed'
  discountValue: number
  discountAmount: number  // calculated
  label: string           // "ส่วนลด 10%" or "ลด ฿100"
}

// ─── Helpers ─────────────────────────────────────────────────────────────────

export function createEmptyTraveler(ageType: AgeType): TravelerDraft {
  return {
    title: '',
    firstNameTh: '',
    lastNameTh: '',
    firstNameEn: '',
    lastNameEn: '',
    nickname: '',
    gender: '',
    dateOfBirth: '',
    docType: 'id_card',
    idCardNumber: '',
    passportNumber: '',
    food: 'none',
    foodAllergyDetail: '',
    emergencyName: '',
    emergencyPhone: '',
    emergencyRelation: '',
    ageType,
  }
}
