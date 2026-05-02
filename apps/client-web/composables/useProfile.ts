import { useSupabase } from '~/composables/useSupabase'
import type { FoodType, DocType, GenderType } from '~/types/booking'

// ─── Profile Type (matches DB profiles table) ─────────────────────────────────
export interface UserProfile {
  id: string
  email: string
  avatarUrl: string
  firstNameTh: string
  lastNameTh: string
  firstNameEn: string
  lastNameEn: string
  phone: string
  dateOfBirth: string
  gender: GenderType | ''
  nationality: string
  docType: DocType
  idCardNumber: string
  passportNumber: string
  passportExpiry: string
  foodPreference: FoodType
  foodAllergyDetail: string
  emergencyName: string
  emergencyPhone: string
  emergencyRelation: string
  updatedAt: string
}

function emptyProfile(): UserProfile {
  return {
    id: '', email: '', avatarUrl: '',
    firstNameTh: '', lastNameTh: '', firstNameEn: '', lastNameEn: '',
    phone: '', dateOfBirth: '', gender: '', nationality: 'ไทย',
    docType: 'id_card', idCardNumber: '', passportNumber: '', passportExpiry: '',
    foodPreference: 'none', foodAllergyDetail: '',
    emergencyName: '', emergencyPhone: '', emergencyRelation: '',
    updatedAt: '',
  }
}

function calcCompletion(p: UserProfile): number {
  const fields: (keyof UserProfile)[] = [
    'firstNameTh', 'lastNameTh', 'firstNameEn', 'lastNameEn',
    'phone', 'dateOfBirth', 'gender', 'nationality',
    'idCardNumber', 'foodPreference',
    'emergencyName', 'emergencyPhone',
  ]
  const filled = fields.filter(f => {
    const v = p[f]
    return v !== '' && v !== null && v !== undefined
  }).length
  return Math.round((filled / fields.length) * 100)
}

export function useProfile() {
  const supabase  = useSupabase()
  const profile   = ref<UserProfile>(emptyProfile())
  const isSaving  = ref(false)
  const savedOk   = ref(false)
  const saveError = ref('')

  const completion = computed(() => calcCompletion(profile.value))
  const completionLabel = computed(() => {
    const pct = completion.value
    if (pct === 100) return 'ข้อมูลครบถ้วน 🎉'
    if (pct >= 80)   return 'เกือบครบแล้ว!'
    if (pct >= 50)   return 'กรอกให้ครบเพื่อ autofill'
    return 'กรุณากรอกข้อมูลเพื่อความสะดวก'
  })

  // ─── Load profile จาก Supabase ───────────────────────────────────────────────
  async function loadProfile() {
    const { data: { session } } = await supabase.auth.getSession()
    if (!session) return

    const { data, error } = await supabase
      .from('profiles')
      .select(`
        id, email, avatar_url, updated_at,
        first_name_th, last_name_th, first_name_en, last_name_en,
        phone, date_of_birth, gender, nationality,
        doc_type, id_card_number, passport_number, passport_expiry,
        food_preference, food_allergy_detail,
        emergency_name, emergency_phone, emergency_relation
      `)
      .eq('id', session.user.id)
      .single()

    if (error || !data) return

    const row = data as any
    profile.value = {
      ...emptyProfile(),
      id:                 row.id,
      email:              row.email              ?? session.user.email ?? '',
      avatarUrl:          row.avatar_url          ?? session.user.user_metadata?.avatar_url ?? '',
      firstNameTh:        row.first_name_th       ?? '',
      lastNameTh:         row.last_name_th        ?? '',
      firstNameEn:        row.first_name_en       ?? session.user.user_metadata?.full_name?.split(' ')[0] ?? '',
      lastNameEn:         row.last_name_en        ?? session.user.user_metadata?.full_name?.split(' ').slice(1).join(' ') ?? '',
      phone:              row.phone               ?? '',
      dateOfBirth:        row.date_of_birth       ?? '',
      gender:             row.gender              ?? '',
      nationality:        row.nationality         ?? 'ไทย',
      docType:            row.doc_type            ?? 'id_card',
      idCardNumber:       row.id_card_number      ?? '',
      passportNumber:     row.passport_number     ?? '',
      passportExpiry:     row.passport_expiry     ?? '',
      foodPreference:     row.food_preference     ?? 'none',
      foodAllergyDetail:  row.food_allergy_detail ?? '',
      emergencyName:      row.emergency_name      ?? '',
      emergencyPhone:     row.emergency_phone     ?? '',
      emergencyRelation:  row.emergency_relation  ?? '',
      updatedAt:          row.updated_at          ?? '',
    }
  }

  // ─── Save profile ────────────────────────────────────────────────────────────
  async function saveProfile() {
    isSaving.value  = true
    savedOk.value   = false
    saveError.value = ''

    const { data: { session } } = await supabase.auth.getSession()
    if (!session) {
      saveError.value = 'กรุณาเข้าสู่ระบบก่อน'
      isSaving.value  = false
      return
    }

    const { error } = await supabase
      .from('profiles')
      .update({
        first_name_th:        profile.value.firstNameTh       || null,
        last_name_th:         profile.value.lastNameTh        || null,
        first_name_en:        profile.value.firstNameEn       || null,
        last_name_en:         profile.value.lastNameEn        || null,
        phone:                profile.value.phone             || null,
        date_of_birth:        profile.value.dateOfBirth       || null,
        gender:               profile.value.gender            || null,
        nationality:          profile.value.nationality       || null,
        doc_type:             profile.value.docType,
        id_card_number:       profile.value.idCardNumber      || null,
        passport_number:      profile.value.passportNumber    || null,
        passport_expiry:      profile.value.passportExpiry    || null,
        food_preference:      profile.value.foodPreference,
        food_allergy_detail:  profile.value.foodAllergyDetail || null,
        emergency_name:       profile.value.emergencyName     || null,
        emergency_phone:      profile.value.emergencyPhone    || null,
        emergency_relation:   profile.value.emergencyRelation || null,
      })
      .eq('id', session.user.id)

    if (error) {
      saveError.value = 'บันทึกไม่สำเร็จ: ' + error.message
    } else {
      profile.value.updatedAt = new Date().toISOString()
      savedOk.value = true
      setTimeout(() => { savedOk.value = false }, 3000)
    }

    isSaving.value = false
  }

  // ─── Sign out ────────────────────────────────────────────────────────────────
  async function signOut() {
    await supabase.auth.signOut()
    navigateTo('/auth/login')
  }

  return {
    profile,
    completion,
    completionLabel,
    isSaving,
    savedOk,
    saveError,
    loadProfile,
    saveProfile,
    signOut,
  }
}
