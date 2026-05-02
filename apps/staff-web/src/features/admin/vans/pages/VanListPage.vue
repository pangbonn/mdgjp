<script setup lang="ts">
// ============================================================
// VanListPage.vue — จัดการรถตู้ (CRUD)
// Admin Module | Staff Web — Tour Booking System
//
// Route: /admin/vans  (name: 'admin-vans')
// Permission: admin.system_settings
// ============================================================

import { ref, computed, onMounted } from 'vue'
import { supabase } from '@/lib/supabase'

// ── Types ────────────────────────────────────────────────────
interface Van {
  id:           string
  name:         string
  license_plate: string
  total_seats:  number
  driver_name:  string | null
  driver_phone: string | null
  is_active:    boolean
  created_at:   string
}

const emptyForm = (): Omit<Van, 'id' | 'created_at'> => ({
  name:          '',
  license_plate: '',
  total_seats:   12,
  driver_name:   '',
  driver_phone:  '',
  is_active:     true,
})

// ── State ────────────────────────────────────────────────────
const vans      = ref<Van[]>([])
const loading   = ref(false)
const saving    = ref(false)
const search    = ref('')
const showModal = ref(false)
const editId    = ref<string | null>(null)
const form      = ref(emptyForm())
const formError = ref('')
const toast     = ref<{ type: 'success' | 'error'; message: string } | null>(null)
const deleteTarget = ref<Van | null>(null)

// ── Computed ─────────────────────────────────────────────────
const filtered = computed(() => {
  if (!search.value.trim()) return vans.value
  const q = search.value.toLowerCase()
  return vans.value.filter(v =>
    v.name.toLowerCase().includes(q) ||
    v.license_plate.toLowerCase().includes(q) ||
    (v.driver_name ?? '').toLowerCase().includes(q)
  )
})

const activeCount   = computed(() => vans.value.filter(v => v.is_active).length)
const inactiveCount = computed(() => vans.value.filter(v => !v.is_active).length)

// ── Fetch ────────────────────────────────────────────────────
async function fetchVans() {
  loading.value = true
  try {
    const { data, error } = await supabase
      .from('vans')
      .select('id, name, license_plate, total_seats, driver_name, driver_phone, is_active, created_at')
      .order('name')
    if (error) throw error
    vans.value = data ?? []
  } catch (e: any) {
    showToast('error', e.message)
  } finally {
    loading.value = false
  }
}

// ── Modal ────────────────────────────────────────────────────
function openCreate() {
  editId.value    = null
  form.value      = emptyForm()
  formError.value = ''
  showModal.value = true
}

function openEdit(van: Van) {
  editId.value = van.id
  form.value   = {
    name:          van.name,
    license_plate: van.license_plate,
    total_seats:   van.total_seats,
    driver_name:   van.driver_name ?? '',
    driver_phone:  van.driver_phone ?? '',
    is_active:     van.is_active,
  }
  formError.value = ''
  showModal.value = true
}

function closeModal() {
  showModal.value = false
  formError.value = ''
}

// ── Save ─────────────────────────────────────────────────────
async function save() {
  formError.value = ''
  if (!form.value.name.trim())          { formError.value = 'กรุณาระบุชื่อรถ';          return }
  if (!form.value.license_plate.trim()) { formError.value = 'กรุณาระบุทะเบียนรถ';       return }
  if (form.value.total_seats < 1)       { formError.value = 'จำนวนที่นั่งต้องมากกว่า 0'; return }

  saving.value = true
  try {
    const payload = {
      name:          form.value.name.trim(),
      license_plate: form.value.license_plate.trim(),
      total_seats:   form.value.total_seats,
      driver_name:   form.value.driver_name?.trim() || null,
      driver_phone:  form.value.driver_phone?.trim() || null,
      is_active:     form.value.is_active,
    }

    if (editId.value) {
      const { error } = await supabase.from('vans').update(payload).eq('id', editId.value)
      if (error) throw error
      const idx = vans.value.findIndex(v => v.id === editId.value)
      if (idx >= 0) Object.assign(vans.value[idx]!, payload)
      showToast('success', 'แก้ไขข้อมูลรถสำเร็จ')
    } else {
      const { data, error } = await supabase.from('vans').insert(payload).select().single()
      if (error) throw error
      vans.value.push(data)
      showToast('success', 'เพิ่มรถใหม่สำเร็จ')
    }
    closeModal()
  } catch (e: any) {
    formError.value = e.message
  } finally {
    saving.value = false
  }
}

// ── Toggle active ────────────────────────────────────────────
async function toggleActive(van: Van) {
  try {
    const { error } = await supabase
      .from('vans').update({ is_active: !van.is_active }).eq('id', van.id)
    if (error) throw error
    van.is_active = !van.is_active
    showToast('success', van.is_active ? 'เปิดใช้งานแล้ว' : 'ปิดใช้งานแล้ว')
  } catch (e: any) {
    showToast('error', e.message)
  }
}

// ── Delete ───────────────────────────────────────────────────
async function confirmDelete() {
  if (!deleteTarget.value) return
  try {
    const { error } = await supabase.from('vans').delete().eq('id', deleteTarget.value.id)
    if (error) throw error
    vans.value = vans.value.filter(v => v.id !== deleteTarget.value!.id)
    showToast('success', 'ลบรถแล้ว')
  } catch (e: any) {
    showToast('error', e.message)
  } finally {
    deleteTarget.value = null
  }
}

// ── Toast ────────────────────────────────────────────────────
function showToast(type: 'success' | 'error', message: string) {
  toast.value = { type, message }
  setTimeout(() => { toast.value = null }, 3000)
}

onMounted(() => fetchVans())
</script>

<template>
  <div class="p-4 md:p-6 max-w-5xl mx-auto space-y-5">

    <!-- Header -->
    <div class="flex items-center justify-between gap-3 flex-wrap">
      <div>
        <h1 class="text-xl font-bold">จัดการรถตู้</h1>
        <p class="text-sm text-base-content/50 mt-0.5">
          ทั้งหมด {{ vans.length }} คัน · ใช้งาน {{ activeCount }} · ปิด {{ inactiveCount }}
        </p>
      </div>
      <button class="btn btn-primary btn-sm" @click="openCreate">+ เพิ่มรถใหม่</button>
    </div>

    <!-- Search -->
    <input
      v-model="search"
      type="text"
      class="input input-bordered input-sm w-full max-w-xs"
      placeholder="ค้นหาชื่อ / ทะเบียน / คนขับ..."
    />

    <!-- Loading -->
    <div v-if="loading" class="space-y-2">
      <div v-for="i in 4" :key="i" class="skeleton h-16 w-full rounded-xl" />
    </div>

    <!-- List -->
    <div v-else-if="filtered.length" class="space-y-3">
      <div
        v-for="van in filtered"
        :key="van.id"
        class="card bg-base-100 border border-base-200 hover:border-primary/30 transition-colors"
        :class="{ 'opacity-60': !van.is_active }"
      >
        <div class="card-body p-4">
          <div class="flex items-center gap-4">

            <!-- Icon -->
            <div class="text-3xl shrink-0">🚐</div>

            <!-- Info -->
            <div class="flex-1 min-w-0">
              <div class="flex items-center gap-2 flex-wrap">
                <span class="font-semibold text-sm">{{ van.name }}</span>
                <span class="badge badge-xs font-mono">{{ van.license_plate }}</span>
                <span
                  class="badge badge-xs"
                  :class="van.is_active ? 'badge-success' : 'badge-ghost'"
                >{{ van.is_active ? 'ใช้งาน' : 'ปิดใช้งาน' }}</span>
              </div>
              <div class="flex items-center gap-4 mt-1 text-sm text-base-content/60 flex-wrap">
                <span>🪑 {{ van.total_seats }} ที่นั่ง</span>
                <span v-if="van.driver_name">👤 {{ van.driver_name }}</span>
                <span v-if="van.driver_phone">📞 {{ van.driver_phone }}</span>
              </div>
            </div>

            <!-- Actions -->
            <div class="flex items-center gap-2 shrink-0">
              <button
                class="btn btn-xs btn-ghost"
                :title="van.is_active ? 'ปิดใช้งาน' : 'เปิดใช้งาน'"
                @click="toggleActive(van)"
              >
                {{ van.is_active ? '🔕' : '🔔' }}
              </button>
              <button class="btn btn-xs btn-ghost" @click="openEdit(van)">แก้ไข</button>
              <button
                class="btn btn-xs btn-ghost text-error"
                @click="deleteTarget = van"
              >ลบ</button>
            </div>
          </div>
        </div>
      </div>
    </div>

    <!-- Empty -->
    <div v-else class="text-center py-16 text-base-content/40">
      <div class="text-4xl mb-2">🚐</div>
      <p class="text-sm">ยังไม่มีข้อมูลรถตู้</p>
      <button class="btn btn-sm btn-primary mt-3" @click="openCreate">เพิ่มรถคันแรก</button>
    </div>

    <!-- ── Add / Edit Modal ──────────────────────────────────── -->
    <dialog class="modal" :class="{ 'modal-open': showModal }">
      <div class="modal-box space-y-4 max-w-md">
        <h3 class="font-bold text-base">{{ editId ? 'แก้ไขรถตู้' : 'เพิ่มรถตู้ใหม่' }}</h3>

        <!-- Name -->
        <div class="form-control">
          <label class="label py-0"><span class="label-text text-xs">ชื่อรถ <span class="text-error">*</span></span></label>
          <input
            v-model="form.name"
            type="text"
            class="input input-bordered input-sm"
            placeholder="เช่น รถตู้ VIP คันที่ 1"
          />
        </div>

        <!-- License plate -->
        <div class="form-control">
          <label class="label py-0"><span class="label-text text-xs">ทะเบียนรถ <span class="text-error">*</span></span></label>
          <input
            v-model="form.license_plate"
            type="text"
            class="input input-bordered input-sm font-mono"
            placeholder="เช่น กข-1234 เชียงใหม่"
          />
        </div>

        <!-- Seats -->
        <div class="form-control">
          <label class="label py-0"><span class="label-text text-xs">จำนวนที่นั่ง <span class="text-error">*</span></span></label>
          <input
            v-model.number="form.total_seats"
            type="number"
            min="1"
            max="50"
            class="input input-bordered input-sm w-28"
          />
        </div>

        <!-- Driver name -->
        <div class="form-control">
          <label class="label py-0"><span class="label-text text-xs">ชื่อคนขับ</span></label>
          <input
            v-model="form.driver_name"
            type="text"
            class="input input-bordered input-sm"
            placeholder="ชื่อ-นามสกุล"
          />
        </div>

        <!-- Driver phone -->
        <div class="form-control">
          <label class="label py-0"><span class="label-text text-xs">เบอร์โทรคนขับ</span></label>
          <input
            v-model="form.driver_phone"
            type="tel"
            class="input input-bordered input-sm"
            placeholder="08x-xxx-xxxx"
          />
        </div>

        <!-- Is active -->
        <div class="form-control">
          <label class="label cursor-pointer justify-start gap-3">
            <input v-model="form.is_active" type="checkbox" class="checkbox checkbox-sm checkbox-primary" />
            <span class="label-text">เปิดใช้งาน</span>
          </label>
        </div>

        <!-- Error -->
        <p v-if="formError" class="text-error text-sm">{{ formError }}</p>

        <div class="modal-action mt-2">
          <button class="btn btn-ghost btn-sm" :disabled="saving" @click="closeModal">ยกเลิก</button>
          <button class="btn btn-primary btn-sm" :disabled="saving" @click="save">
            <span v-if="saving" class="loading loading-spinner loading-xs"></span>
            {{ editId ? 'บันทึก' : 'เพิ่มรถ' }}
          </button>
        </div>
      </div>
      <div class="modal-backdrop" @click="closeModal" />
    </dialog>

    <!-- ── Delete Confirm ────────────────────────────────────── -->
    <dialog class="modal" :class="{ 'modal-open': !!deleteTarget }">
      <div class="modal-box max-w-sm">
        <h3 class="font-bold">ยืนยันลบรถ</h3>
        <p class="text-sm text-base-content/70 mt-2">
          ลบ <span class="font-semibold">{{ deleteTarget?.name }}</span>
          ({{ deleteTarget?.license_plate }}) ?<br/>
          <span class="text-warning text-xs">หากรถถูก assign ให้ทริปอยู่ จะลบไม่ได้</span>
        </p>
        <div class="modal-action">
          <button class="btn btn-ghost btn-sm" @click="deleteTarget = null">ยกเลิก</button>
          <button class="btn btn-error btn-sm" @click="confirmDelete">ลบ</button>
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
