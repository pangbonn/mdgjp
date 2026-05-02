<script setup lang="ts">
// ============================================================
// MasterDataPage.vue — จัดการ Master Data
// Admin Module | Staff Web — Tour Booking System
//
// Route: /admin/master-data  (name: 'admin-master-data')
// Permission: admin.system_settings
// ============================================================

import { ref, onMounted } from 'vue'
import { supabase } from '@/lib/supabase'
import { useMasterDataStore } from '@/stores/masterDataStore'
import type { FoodOption } from '@/stores/masterDataStore'
import { useCloudinaryUpload } from '@/composables/useCloudinaryUpload'

const { uploadFile } = useCloudinaryUpload()
const qrUploading = ref(false)

const masterData = useMasterDataStore()

// ── State ─────────────────────────────────────────────────
const saving      = ref(false)
const toast       = ref<{ type: 'success' | 'error'; message: string } | null>(null)
const showModal   = ref(false)
const editId      = ref<string | null>(null)
const deleteTarget = ref<FoodOption | null>(null)

// ── Bank Accounts ──────────────────────────────────────────
interface BankAccount {
  id:              string
  bank_name:       string
  bank_code:       string
  account_number:  string
  account_name:    string
  promptpay_id:    string | null
  promptpay_type:  'phone' | 'tax_id' | null
  qr_code_url:     string | null
  is_primary:      boolean
  is_active:       boolean
}

const bankAccounts     = ref<BankAccount[]>([])
const bankLoading      = ref(false)
const showBankModal    = ref(false)
const editBankId       = ref<string | null>(null)
const deleteBankTarget = ref<BankAccount | null>(null)
const bankFormError    = ref('')

const emptyBankForm = () => ({
  bank_name:      '',
  bank_code:      '',
  account_number: '',
  account_name:   '',
  promptpay_id:   '',
  promptpay_type: '' as 'phone' | 'tax_id' | '',
  qr_code_url:    '' as string,
  is_primary:     false,
  is_active:      true,
})
const bankForm = ref(emptyBankForm())

async function fetchBankAccounts() {
  bankLoading.value = true
  try {
    const { data, error } = await supabase
      .from('bank_accounts')
      .select('*')
      .order('is_primary', { ascending: false })
      .order('bank_name')
    if (error) throw error
    bankAccounts.value = data ?? []
  } catch (e: any) {
    showToast('error', e.message)
  } finally {
    bankLoading.value = false
  }
}

function openBankCreate() {
  editBankId.value   = null
  bankForm.value     = emptyBankForm()
  bankFormError.value = ''
  showBankModal.value = true
}

function openBankEdit(b: BankAccount) {
  editBankId.value = b.id
  bankForm.value   = {
    bank_name:      b.bank_name,
    bank_code:      b.bank_code,
    account_number: b.account_number,
    account_name:   b.account_name,
    promptpay_id:   b.promptpay_id ?? '',
    promptpay_type: b.promptpay_type ?? '',
    qr_code_url:    b.qr_code_url ?? '',
    is_primary:     b.is_primary,
    is_active:      b.is_active,
  }
  bankFormError.value = ''
  showBankModal.value = true
}

function closeBankModal() {
  showBankModal.value = false
  bankFormError.value = ''
}

async function handleQrUpload(e: Event) {
  const file = (e.target as HTMLInputElement).files?.[0]
  if (!file) return
  if (!file.type.startsWith('image/')) {
    bankFormError.value = 'รองรับเฉพาะไฟล์รูปภาพ'
    return
  }
  qrUploading.value = true
  bankFormError.value = ''
  try {
    const url = await uploadFile(file, 'marda/bank-qr')
    bankForm.value.qr_code_url = url
  } catch (err: any) {
    bankFormError.value = 'อัปโหลด QR Code ไม่สำเร็จ: ' + err.message
  } finally {
    qrUploading.value = false
  }
}

async function saveBank() {
  bankFormError.value = ''
  if (!bankForm.value.bank_name.trim())      { bankFormError.value = 'กรุณาระบุชื่อธนาคาร'; return }
  if (!bankForm.value.bank_code.trim())      { bankFormError.value = 'กรุณาระบุ Bank Code'; return }
  if (!bankForm.value.account_number.trim()) { bankFormError.value = 'กรุณาระบุเลขบัญชี'; return }
  if (!bankForm.value.account_name.trim())   { bankFormError.value = 'กรุณาระบุชื่อบัญชี'; return }

  const promptpayId   = bankForm.value.promptpay_id?.trim() || null
  const promptpayType = (bankForm.value.promptpay_type || null) as 'phone' | 'tax_id' | null
  if (promptpayId && !promptpayType) { bankFormError.value = 'กรุณาระบุประเภท PromptPay'; return }
  if (!promptpayId && promptpayType) { bankFormError.value = 'กรุณาระบุ PromptPay ID'; return }

  saving.value = true
  try {
    const payload = {
      bank_name:      bankForm.value.bank_name.trim(),
      bank_code:      bankForm.value.bank_code.trim().toUpperCase(),
      account_number: bankForm.value.account_number.trim(),
      account_name:   bankForm.value.account_name.trim(),
      promptpay_id:   promptpayId,
      promptpay_type: promptpayType,
      qr_code_url:    bankForm.value.qr_code_url.trim() || null,
      is_primary:     bankForm.value.is_primary,
      is_active:      bankForm.value.is_active,
    }
    if (editBankId.value) {
      const { error } = await supabase.from('bank_accounts').update(payload).eq('id', editBankId.value)
      if (error) throw error
      showToast('success', 'แก้ไขบัญชีธนาคารสำเร็จ')
    } else {
      const { error } = await supabase.from('bank_accounts').insert(payload)
      if (error) throw error
      showToast('success', 'เพิ่มบัญชีธนาคารสำเร็จ')
    }
    closeBankModal()
    await fetchBankAccounts()
  } catch (e: any) {
    bankFormError.value = e.message
  } finally {
    saving.value = false
  }
}

async function confirmDeleteBank() {
  if (!deleteBankTarget.value) return
  saving.value = true
  try {
    const { error } = await supabase.from('bank_accounts').delete().eq('id', deleteBankTarget.value.id)
    if (error) throw error
    deleteBankTarget.value = null
    showToast('success', 'ลบบัญชีธนาคารแล้ว')
    await fetchBankAccounts()
  } catch (e: any) {
    showToast('error', e.message)
  } finally {
    saving.value = false
  }
}

const emptyForm = (): Omit<FoodOption, 'id' | 'sort_order'> & { sort_order: number } => ({
  code:           '',
  label_th:       '',
  label_en:       '',
  description_th: null,
  icon:           '',
  sort_order:     masterData.foodOptions.length,
})

const form      = ref(emptyForm())
const formError = ref('')

onMounted(() => {
  masterData.fetchFoodOptions()
  fetchBankAccounts()
})

// ── Modal ─────────────────────────────────────────────────
function openCreate() {
  editId.value    = null
  form.value      = emptyForm()
  formError.value = ''
  showModal.value = true
}

function openEdit(opt: FoodOption) {
  editId.value = opt.id
  form.value   = {
    code:           opt.code,
    label_th:       opt.label_th,
    label_en:       opt.label_en,
    description_th: opt.description_th,
    icon:           opt.icon,
    sort_order:     opt.sort_order,
  }
  formError.value = ''
  showModal.value = true
}

function closeModal() {
  showModal.value = false
  formError.value = ''
}

// ── Save ─────────────────────────────────────────────────
async function save() {
  formError.value = ''
  if (!form.value.code.trim())     { formError.value = 'กรุณาระบุ Code'; return }
  if (!form.value.label_th.trim()) { formError.value = 'กรุณาระบุชื่อภาษาไทย'; return }
  if (!form.value.label_en.trim()) { formError.value = 'กรุณาระบุชื่อภาษาอังกฤษ'; return }

  saving.value = true
  try {
    const payload = {
      code:           form.value.code.trim().toLowerCase().replace(/\s+/g, '_'),
      label_th:       form.value.label_th.trim(),
      label_en:       form.value.label_en.trim(),
      description_th: form.value.description_th?.trim() || null,
      icon:           form.value.icon.trim(),
      sort_order:     form.value.sort_order,
    }

    if (editId.value) {
      const { error } = await supabase
        .from('special_food_options')
        .update(payload)
        .eq('id', editId.value)
      if (error) throw error
      showToast('success', 'แก้ไขตัวเลือกสำเร็จ')
    } else {
      const { error } = await supabase
        .from('special_food_options')
        .insert(payload)
      if (error) throw error
      showToast('success', 'เพิ่มตัวเลือกใหม่สำเร็จ')
    }

    closeModal()
    await masterData.fetchFoodOptions()
  } catch (e: any) {
    formError.value = e.message
  } finally {
    saving.value = false
  }
}

// ── Delete ────────────────────────────────────────────────
async function confirmDelete() {
  if (!deleteTarget.value) return
  saving.value = true
  try {
    const { error } = await supabase
      .from('special_food_options')
      .delete()
      .eq('id', deleteTarget.value.id)
    if (error) throw error
    deleteTarget.value = null
    showToast('success', 'ลบตัวเลือกแล้ว')
    await masterData.fetchFoodOptions()
  } catch (e: any) {
    showToast('error', e.message)
  } finally {
    saving.value = false
  }
}

// ── Sort (drag-free: move up/down) ────────────────────────
async function moveOrder(opt: FoodOption, dir: -1 | 1) {
  const list   = [...masterData.foodOptions].sort((a, b) => a.sort_order - b.sort_order)
  const idx    = list.findIndex(o => o.id === opt.id)
  const target = list[idx + dir]
  if (!target) return

  saving.value = true
  try {
    await Promise.all([
      supabase.from('special_food_options').update({ sort_order: target.sort_order }).eq('id', opt.id),
      supabase.from('special_food_options').update({ sort_order: opt.sort_order    }).eq('id', target.id),
    ])
    await masterData.fetchFoodOptions()
  } catch (e: any) {
    showToast('error', e.message)
  } finally {
    saving.value = false
  }
}

// ── Toast ─────────────────────────────────────────────────
function showToast(type: 'success' | 'error', message: string) {
  toast.value = { type, message }
  setTimeout(() => { toast.value = null }, 3000)
}
</script>

<template>
  <div class="p-4 md:p-6 max-w-3xl mx-auto space-y-6">

    <!-- Header -->
    <div class="flex items-center justify-between gap-3 flex-wrap">
      <div>
        <h1 class="text-xl font-bold">Master Data</h1>
        <p class="text-sm text-base-content/50 mt-0.5">ข้อมูลอ้างอิงที่ใช้ร่วมกันทั้งระบบ</p>
      </div>
    </div>

    <!-- ── Section: อาหารพิเศษ ──────────────────────────── -->
    <div class="card bg-base-100 border border-base-200">
      <div class="card-body p-5 gap-4">

        <div class="flex items-center justify-between gap-2">
          <div>
            <h2 class="font-semibold">ตัวเลือกอาหารพิเศษ</h2>
            <p class="text-xs text-base-content/50 mt-0.5">
              ใช้ในฟอร์มจองทั้ง Staff Web และ Customer Web
            </p>
          </div>
          <button class="btn btn-primary btn-sm" @click="openCreate">+ เพิ่ม</button>
        </div>

        <!-- Loading -->
        <div v-if="masterData.loading" class="flex justify-center py-8">
          <span class="loading loading-spinner loading-md text-primary"></span>
        </div>

        <!-- Table -->
        <div v-else class="overflow-x-auto">
          <table class="table table-sm">
            <thead>
              <tr class="text-base-content/50">
                <th class="w-16 text-center">ลำดับ</th>
                <th>Code</th>
                <th>ภาษาไทย</th>
                <th>English</th>
                <th>คำอธิบาย</th>
                <th></th>
              </tr>
            </thead>
            <tbody>
              <tr
                v-for="(opt, idx) in [...masterData.foodOptions].sort((a,b) => a.sort_order - b.sort_order)"
                :key="opt.id"
              >
                <!-- Order controls -->
                <td>
                  <div class="flex items-center justify-center gap-0.5">
                    <button
                      class="btn btn-ghost btn-xs px-1"
                      :disabled="idx === 0 || saving"
                      @click="moveOrder(opt, -1)"
                    >▲</button>
                    <span class="text-xs text-base-content/40 w-4 text-center">{{ opt.sort_order }}</span>
                    <button
                      class="btn btn-ghost btn-xs px-1"
                      :disabled="idx === masterData.foodOptions.length - 1 || saving"
                      @click="moveOrder(opt, 1)"
                    >▼</button>
                  </div>
                </td>

                <!-- Code + icon -->
                <td>
                  <div class="flex items-center gap-1.5">
                    <span class="text-base">{{ opt.icon }}</span>
                    <span class="font-mono text-xs badge badge-ghost">{{ opt.code }}</span>
                  </div>
                </td>

                <!-- Labels -->
                <td class="font-medium text-sm">{{ opt.label_th }}</td>
                <td class="text-sm text-base-content/60">{{ opt.label_en }}</td>
                <td class="text-xs text-base-content/50 max-w-[180px] truncate">
                  {{ opt.description_th ?? '—' }}
                </td>

                <!-- Actions -->
                <td class="whitespace-nowrap">
                  <button class="btn btn-ghost btn-xs" @click="openEdit(opt)">แก้ไข</button>
                  <button
                    class="btn btn-ghost btn-xs text-error"
                    @click="deleteTarget = opt"
                  >ลบ</button>
                </td>
              </tr>
            </tbody>
          </table>
        </div>

        <p class="text-xs text-base-content/30">
          Customer web ดึงข้อมูลจากตารางนี้โดยตรง — ไม่ต้อง deploy code ใหม่เมื่อแก้ไข
        </p>

      </div>
    </div>

    <!-- ── Section: บัญชีธนาคาร ─────────────────────────── -->
    <div class="card bg-base-100 border border-base-200">
      <div class="card-body p-5 gap-4">

        <div class="flex items-center justify-between gap-2">
          <div>
            <h2 class="font-semibold">บัญชีธนาคารบริษัท</h2>
            <p class="text-xs text-base-content/50 mt-0.5">
              แสดงในหน้าชำระเงินของลูกค้า — เพิ่ม/แก้ไขโดยไม่ต้อง deploy ใหม่
            </p>
          </div>
          <button class="btn btn-primary btn-sm" @click="openBankCreate">+ เพิ่ม</button>
        </div>

        <!-- Loading -->
        <div v-if="bankLoading" class="flex justify-center py-8">
          <span class="loading loading-spinner loading-md text-primary"></span>
        </div>

        <!-- Table -->
        <div v-else class="overflow-x-auto">
          <table class="table table-sm">
            <thead>
              <tr class="text-base-content/50">
                <th>ธนาคาร</th>
                <th>เลขบัญชี</th>
                <th>ชื่อบัญชี</th>
                <th>PromptPay</th>
                <th class="text-center">QR Code</th>
                <th>สถานะ</th>
                <th></th>
              </tr>
            </thead>
            <tbody>
              <tr v-if="bankAccounts.length === 0">
                <td colspan="7" class="text-center text-base-content/40 py-6 text-sm">ยังไม่มีบัญชีธนาคาร</td>
              </tr>
              <tr v-for="b in bankAccounts" :key="b.id">
                <td>
                  <div class="flex items-center gap-2">
                    <span class="font-mono text-xs badge badge-ghost">{{ b.bank_code }}</span>
                    <span class="text-sm font-medium">{{ b.bank_name }}</span>
                    <span v-if="b.is_primary" class="badge badge-warning badge-xs">หลัก</span>
                  </div>
                </td>
                <td class="font-mono text-sm">{{ b.account_number }}</td>
                <td class="text-sm">{{ b.account_name }}</td>
                <td class="text-xs text-base-content/60">
                  <template v-if="b.promptpay_id">
                    {{ b.promptpay_type === 'phone' ? '📱' : '🏢' }} {{ b.promptpay_id }}
                  </template>
                  <span v-else class="text-base-content/30">—</span>
                </td>
                <td class="text-center">
                  <a v-if="b.qr_code_url" :href="b.qr_code_url" target="_blank" rel="noopener">
                    <img
                      :src="b.qr_code_url"
                      alt="QR Code"
                      class="w-10 h-10 object-contain rounded border border-base-200 mx-auto hover:scale-150 transition-transform cursor-zoom-in"
                    />
                  </a>
                  <span v-else class="text-base-content/30 text-xs">—</span>
                </td>
                <td>
                  <span :class="['badge badge-xs', b.is_active ? 'badge-success' : 'badge-ghost']">
                    {{ b.is_active ? 'ใช้งาน' : 'ปิด' }}
                  </span>
                </td>
                <td class="whitespace-nowrap">
                  <button class="btn btn-ghost btn-xs" @click="openBankEdit(b)">แก้ไข</button>
                  <button class="btn btn-ghost btn-xs text-error" @click="deleteBankTarget = b">ลบ</button>
                </td>
              </tr>
            </tbody>
          </table>
        </div>

      </div>
    </div>

    <!-- ── Bank Add/Edit Modal ────────────────────────────── -->
    <dialog class="modal" :class="{ 'modal-open': showBankModal }">
      <div class="modal-box space-y-4 max-w-md">
        <h3 class="font-bold text-base">{{ editBankId ? 'แก้ไขบัญชีธนาคาร' : 'เพิ่มบัญชีธนาคาร' }}</h3>

        <div class="grid grid-cols-2 gap-3">
          <div class="form-control">
            <label class="label py-0"><span class="label-text text-xs">ชื่อธนาคาร <span class="text-error">*</span></span></label>
            <input v-model="bankForm.bank_name" type="text" class="input input-bordered input-sm" placeholder="กสิกรไทย" />
          </div>
          <div class="form-control">
            <label class="label py-0">
              <span class="label-text text-xs">Bank Code <span class="text-error">*</span></span>
              <span class="label-text-alt text-xs text-base-content/40">KBANK, SCB…</span>
            </label>
            <input v-model="bankForm.bank_code" type="text" class="input input-bordered input-sm font-mono uppercase" placeholder="KBANK" />
          </div>
        </div>

        <div class="form-control">
          <label class="label py-0"><span class="label-text text-xs">เลขบัญชี <span class="text-error">*</span></span></label>
          <input v-model="bankForm.account_number" type="text" class="input input-bordered input-sm font-mono" placeholder="xxx-x-xxxxx-x" />
        </div>

        <div class="form-control">
          <label class="label py-0"><span class="label-text text-xs">ชื่อบัญชี <span class="text-error">*</span></span></label>
          <input v-model="bankForm.account_name" type="text" class="input input-bordered input-sm" placeholder="บริษัท มาร์ดา ทัวร์ จำกัด" />
        </div>

        <!-- PromptPay -->
        <div class="grid grid-cols-2 gap-3">
          <div class="form-control">
            <label class="label py-0"><span class="label-text text-xs">PromptPay ID</span></label>
            <input v-model="bankForm.promptpay_id" type="text" class="input input-bordered input-sm font-mono" placeholder="0812345678" />
          </div>
          <div class="form-control">
            <label class="label py-0"><span class="label-text text-xs">ประเภท PromptPay</span></label>
            <select v-model="bankForm.promptpay_type" class="select select-bordered select-sm">
              <option value="">— ไม่มี —</option>
              <option value="phone">เบอร์โทรศัพท์</option>
              <option value="tax_id">เลขประจำตัวผู้เสียภาษี</option>
            </select>
          </div>
        </div>

        <!-- QR Code upload -->
        <div class="form-control">
          <label class="label py-0">
            <span class="label-text text-xs">รูป QR Code (PromptPay / พร้อมเพย์)</span>
          </label>
          <div class="flex items-start gap-3">
            <!-- Thumbnail preview -->
            <div class="shrink-0">
              <div
                v-if="bankForm.qr_code_url"
                class="w-20 h-20 border border-base-300 rounded-lg overflow-hidden bg-white flex items-center justify-center"
              >
                <img :src="bankForm.qr_code_url" alt="QR" class="object-contain w-full h-full" />
              </div>
              <div
                v-else
                class="w-20 h-20 border-2 border-dashed border-base-300 rounded-lg flex items-center justify-center text-base-content/30 text-2xl"
              >
                📷
              </div>
            </div>
            <!-- Upload controls -->
            <div class="flex-1 space-y-2">
              <input
                type="file"
                accept="image/*"
                class="file-input file-input-bordered file-input-sm w-full"
                :disabled="qrUploading"
                @change="handleQrUpload"
              />
              <div v-if="qrUploading" class="text-xs text-base-content/50 flex items-center gap-1">
                <span class="loading loading-spinner loading-xs"></span> กำลังอัปโหลด...
              </div>
              <div v-if="bankForm.qr_code_url && !qrUploading" class="flex items-center gap-2">
                <span class="text-xs text-success">✓ อัปโหลดแล้ว</span>
                <button
                  type="button"
                  class="btn btn-ghost btn-xs text-error"
                  @click="bankForm.qr_code_url = ''"
                >ลบรูป</button>
              </div>
              <p class="text-xs text-base-content/40">รองรับ JPG, PNG, WebP — ระบบ compress อัตโนมัติ</p>
            </div>
          </div>
        </div>

        <!-- Flags -->
        <div class="flex gap-4">
          <label class="flex items-center gap-2 cursor-pointer">
            <input v-model="bankForm.is_primary" type="checkbox" class="checkbox checkbox-sm checkbox-warning" />
            <span class="text-sm">บัญชีหลัก</span>
          </label>
          <label class="flex items-center gap-2 cursor-pointer">
            <input v-model="bankForm.is_active" type="checkbox" class="checkbox checkbox-sm checkbox-success" />
            <span class="text-sm">ใช้งาน</span>
          </label>
        </div>

        <p v-if="bankFormError" class="text-error text-sm">{{ bankFormError }}</p>

        <div class="modal-action mt-2">
          <button class="btn btn-ghost btn-sm" :disabled="saving || qrUploading" @click="closeBankModal">ยกเลิก</button>
          <button class="btn btn-primary btn-sm" :disabled="saving || qrUploading" @click="saveBank">
            <span v-if="saving" class="loading loading-spinner loading-xs"></span>
            {{ editBankId ? 'บันทึก' : 'เพิ่ม' }}
          </button>
        </div>
      </div>
      <div class="modal-backdrop" @click="closeBankModal" />
    </dialog>

    <!-- ── Delete Bank Confirm ────────────────────────────── -->
    <dialog class="modal" :class="{ 'modal-open': !!deleteBankTarget }">
      <div class="modal-box max-w-sm">
        <h3 class="font-bold">ยืนยันลบบัญชีธนาคาร</h3>
        <p class="text-sm text-base-content/70 mt-2">
          ลบ <span class="font-semibold">{{ deleteBankTarget?.bank_name }} {{ deleteBankTarget?.account_number }}</span> ?
        </p>
        <div class="modal-action">
          <button class="btn btn-ghost btn-sm" @click="deleteBankTarget = null">ยกเลิก</button>
          <button class="btn btn-error btn-sm" :disabled="saving" @click="confirmDeleteBank">ลบ</button>
        </div>
      </div>
      <div class="modal-backdrop" @click="deleteBankTarget = null" />
    </dialog>

    <!-- ── Add / Edit Modal ──────────────────────────────── -->
    <dialog class="modal" :class="{ 'modal-open': showModal }">
      <div class="modal-box space-y-4 max-w-md">
        <h3 class="font-bold text-base">
          {{ editId ? 'แก้ไขตัวเลือก' : 'เพิ่มตัวเลือกใหม่' }}
        </h3>

        <!-- Code -->
        <div class="form-control">
          <label class="label py-0">
            <span class="label-text text-xs">Code <span class="text-error">*</span></span>
            <span class="label-text-alt text-xs text-base-content/40">เช่น vegetarian, halal</span>
          </label>
          <input
            v-model="form.code"
            type="text"
            class="input input-bordered input-sm font-mono"
            placeholder="snake_case"
            :disabled="!!editId"
          />
          <label v-if="editId" class="label py-0">
            <span class="label-text-alt text-xs text-warning">Code ไม่สามารถเปลี่ยนได้หลังสร้างแล้ว</span>
          </label>
        </div>

        <!-- Icon + Sort -->
        <div class="grid grid-cols-2 gap-3">
          <div class="form-control">
            <label class="label py-0"><span class="label-text text-xs">Icon (emoji)</span></label>
            <input v-model="form.icon" type="text" class="input input-bordered input-sm text-xl" placeholder="🥦" maxlength="4" />
          </div>
          <div class="form-control">
            <label class="label py-0"><span class="label-text text-xs">ลำดับ</span></label>
            <input v-model.number="form.sort_order" type="number" min="0" class="input input-bordered input-sm" />
          </div>
        </div>

        <!-- Label TH -->
        <div class="form-control">
          <label class="label py-0"><span class="label-text text-xs">ชื่อภาษาไทย <span class="text-error">*</span></span></label>
          <input v-model="form.label_th" type="text" class="input input-bordered input-sm" placeholder="มังสวิรัติ" />
        </div>

        <!-- Label EN -->
        <div class="form-control">
          <label class="label py-0"><span class="label-text text-xs">ชื่อภาษาอังกฤษ <span class="text-error">*</span></span></label>
          <input v-model="form.label_en" type="text" class="input input-bordered input-sm" placeholder="Vegetarian" />
        </div>

        <!-- Description TH -->
        <div class="form-control">
          <label class="label py-0">
            <span class="label-text text-xs">คำอธิบาย (แสดงในฟอร์มลูกค้า)</span>
          </label>
          <textarea
            v-model="form.description_th"
            class="textarea textarea-bordered textarea-sm resize-none"
            rows="2"
            placeholder="ไม่ทานเนื้อสัตว์ ทานได้นม/ไข่"
          ></textarea>
        </div>

        <!-- Error -->
        <p v-if="formError" class="text-error text-sm">{{ formError }}</p>

        <div class="modal-action mt-2">
          <button class="btn btn-ghost btn-sm" :disabled="saving" @click="closeModal">ยกเลิก</button>
          <button class="btn btn-primary btn-sm" :disabled="saving" @click="save">
            <span v-if="saving" class="loading loading-spinner loading-xs"></span>
            {{ editId ? 'บันทึก' : 'เพิ่ม' }}
          </button>
        </div>
      </div>
      <div class="modal-backdrop" @click="closeModal" />
    </dialog>

    <!-- ── Delete Confirm ────────────────────────────────── -->
    <dialog class="modal" :class="{ 'modal-open': !!deleteTarget }">
      <div class="modal-box max-w-sm">
        <h3 class="font-bold">ยืนยันลบตัวเลือก</h3>
        <p class="text-sm text-base-content/70 mt-2">
          ลบ <span class="font-semibold">{{ deleteTarget?.icon }} {{ deleteTarget?.label_th }}</span> ?
        </p>
        <p class="text-xs text-warning mt-1">
          ⚠️ ข้อมูลผู้โดยสารที่เลือกค่านี้ไว้จะยังคงอยู่ แต่จะไม่แสดง label ที่ถูกต้อง
        </p>
        <div class="modal-action">
          <button class="btn btn-ghost btn-sm" @click="deleteTarget = null">ยกเลิก</button>
          <button class="btn btn-error btn-sm" :disabled="saving" @click="confirmDelete">ลบ</button>
        </div>
      </div>
      <div class="modal-backdrop" @click="deleteTarget = null" />
    </dialog>

    <!-- Toast -->
    <div v-if="toast" class="toast toast-top toast-end z-50">
      <div class="alert shadow-lg" :class="toast.type === 'success' ? 'alert-success' : 'alert-error'">
        <span>{{ toast.message }}</span>
      </div>
    </div>

  </div>
</template>
