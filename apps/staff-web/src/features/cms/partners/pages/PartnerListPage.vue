<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { supabase } from '@/lib/supabase'

interface Partner {
  id: string
  name: string
  abbr: string
  color: string
  tag: string
  url: string
  logo_url: string | null
  sort_order: number
  is_active: boolean
}

const partners  = ref<Partner[]>([])
const loading   = ref(false)
const saving    = ref(false)
const error     = ref<string | null>(null)
const showForm  = ref(false)
const editTarget = ref<Partner | null>(null)

const toast = ref<{ type: 'success' | 'error'; message: string } | null>(null)
function showToast(type: 'success' | 'error', message: string) {
  toast.value = { type, message }
  setTimeout(() => { toast.value = null }, 3000)
}

function blankForm() {
  return { name: '', abbr: '', color: '#1B4332', tag: '', url: '', logo_url: '', sort_order: 0, is_active: true }
}
const form = ref(blankForm())

async function fetchPartners() {
  loading.value = true
  const { data, error: err } = await supabase
    .from('partners')
    .select('*')
    .order('sort_order', { ascending: true })
  if (err) { error.value = err.message } else { partners.value = data ?? [] }
  loading.value = false
}

function openCreate() {
  editTarget.value = null
  form.value = blankForm()
  showForm.value = true
}

function openEdit(p: Partner) {
  editTarget.value = p
  form.value = { ...p, logo_url: p.logo_url ?? '' }
  showForm.value = true
}

function closeForm() {
  showForm.value = false
  editTarget.value = null
  form.value = blankForm()
  error.value = null
}

async function save() {
  if (!form.value.name.trim() || !form.value.abbr.trim()) {
    error.value = 'กรุณากรอกชื่อและตัวย่อ'
    return
  }
  saving.value = true
  error.value  = null
  try {
    const payload = {
      ...form.value,
      logo_url: form.value.logo_url?.trim() || null,
      abbr:     form.value.abbr.toUpperCase().slice(0, 4),
    }

    if (editTarget.value) {
      const { error: err } = await supabase.from('partners').update(payload).eq('id', editTarget.value.id)
      if (err) throw err
      showToast('success', 'อัปเดตพันธมิตรแล้ว')
    } else {
      const { error: err } = await supabase.from('partners').insert(payload)
      if (err) throw err
      showToast('success', 'เพิ่มพันธมิตรแล้ว')
    }
    closeForm()
    await fetchPartners()
  } catch (e: any) {
    error.value = e.message ?? 'เกิดข้อผิดพลาด'
  } finally {
    saving.value = false
  }
}

async function toggleActive(p: Partner) {
  await supabase.from('partners').update({ is_active: !p.is_active }).eq('id', p.id)
  await fetchPartners()
}

async function deletePartner(p: Partner) {
  if (!confirm(`ลบ "${p.name}" ออกจากรายการพันธมิตร?`)) return
  await supabase.from('partners').delete().eq('id', p.id)
  showToast('success', 'ลบพันธมิตรแล้ว')
  await fetchPartners()
}

async function moveOrder(p: Partner, dir: 'up' | 'down') {
  const idx  = partners.value.findIndex(x => x.id === p.id)
  const swap = partners.value[dir === 'up' ? idx - 1 : idx + 1]
  if (!swap) return
  await supabase.from('partners').update({ sort_order: swap.sort_order }).eq('id', p.id)
  await supabase.from('partners').update({ sort_order: p.sort_order  }).eq('id', swap.id)
  await fetchPartners()
}

onMounted(fetchPartners)
</script>

<template>
  <div class="p-4 md:p-6 max-w-5xl mx-auto space-y-5">

    <!-- Header -->
    <div class="flex items-center justify-between">
      <div>
        <h1 class="text-xl font-bold">พันธมิตรร่วมทาง</h1>
        <p class="text-sm text-base-content/50 mt-0.5">จัดการรายชื่อและ logo สปอนเซอร์/พันธมิตร</p>
      </div>
      <button class="btn btn-primary btn-sm gap-2" @click="openCreate">
        <span class="text-lg leading-none">+</span> เพิ่มพันธมิตร
      </button>
    </div>

    <!-- Loading -->
    <div v-if="loading" class="space-y-2">
      <div v-for="i in 4" :key="i" class="skeleton h-16 w-full rounded-xl" />
    </div>

    <!-- Table -->
    <div v-else-if="partners.length" class="card bg-base-100 border border-base-200 overflow-hidden">
      <table class="table table-sm">
        <thead class="bg-base-200/50 text-xs uppercase">
          <tr>
            <th>ลำดับ</th>
            <th>พันธมิตร</th>
            <th>Tag</th>
            <th>URL / Logo</th>
            <th>สถานะ</th>
            <th class="text-right">จัดการ</th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="(p, idx) in partners" :key="p.id" class="hover">
            <!-- Order -->
            <td>
              <div class="flex flex-col gap-0.5">
                <button class="btn btn-ghost btn-xs py-0 h-5 min-h-0" :disabled="idx === 0" @click="moveOrder(p, 'up')">▲</button>
                <button class="btn btn-ghost btn-xs py-0 h-5 min-h-0" :disabled="idx === partners.length - 1" @click="moveOrder(p, 'down')">▼</button>
              </div>
            </td>

            <!-- Name + icon -->
            <td>
              <div class="flex items-center gap-3">
                <div v-if="p.logo_url" class="w-10 h-10 rounded-lg border bg-white flex items-center justify-center overflow-hidden shrink-0">
                  <img :src="p.logo_url" :alt="p.name" class="h-8 w-auto object-contain" @error="(e) => (e.target as HTMLImageElement).style.display='none'" />
                </div>
                <div v-else class="w-10 h-10 rounded-lg flex items-center justify-center text-sm font-black text-white shrink-0" :style="{ backgroundColor: p.color }">
                  {{ p.abbr }}
                </div>
                <div>
                  <p class="font-semibold text-sm">{{ p.name }}</p>
                  <p class="text-xs text-base-content/40 font-mono">{{ p.abbr }}</p>
                </div>
              </div>
            </td>

            <!-- Tag -->
            <td class="text-sm text-base-content/60">{{ p.tag }}</td>

            <!-- URL + logo indicator -->
            <td>
              <div class="space-y-0.5">
                <a v-if="p.url && p.url !== '#'" :href="p.url" target="_blank" class="text-xs text-primary hover:underline truncate max-w-[160px] block">{{ p.url }}</a>
                <span v-else class="text-xs text-base-content/30">—</span>
                <span v-if="p.logo_url" class="badge badge-xs badge-success">มี logo</span>
              </div>
            </td>

            <!-- Status -->
            <td>
              <input type="checkbox" class="toggle toggle-success toggle-sm" :checked="p.is_active" @change="toggleActive(p)" />
            </td>

            <!-- Actions -->
            <td class="text-right">
              <div class="flex gap-1 justify-end">
                <button class="btn btn-ghost btn-xs" @click="openEdit(p)">แก้ไข</button>
                <button class="btn btn-ghost btn-xs text-error" @click="deletePartner(p)">ลบ</button>
              </div>
            </td>
          </tr>
        </tbody>
      </table>
    </div>

    <!-- Empty -->
    <div v-else class="text-center py-16 text-base-content/40">
      <p class="text-lg">ยังไม่มีพันธมิตร</p>
      <button class="btn btn-primary btn-sm mt-4" @click="openCreate">+ เพิ่มพันธมิตรแรก</button>
    </div>

    <!-- ── Form Modal ───────────────────────────────────────── -->
    <dialog class="modal" :open="showForm">
      <div class="modal-box space-y-4 max-w-lg">
        <h3 class="font-bold text-lg">{{ editTarget ? 'แก้ไขพันธมิตร' : 'เพิ่มพันธมิตร' }}</h3>

        <div class="grid grid-cols-2 gap-3">
          <!-- Name -->
          <div class="col-span-2 form-control">
            <label class="label py-0"><span class="label-text text-xs font-bold">ชื่อพันธมิตร *</span></label>
            <input v-model="form.name" type="text" class="input input-bordered input-sm" placeholder="เช่น การท่องเที่ยวแห่งประเทศไทย" />
          </div>

          <!-- Abbr + Color -->
          <div class="form-control">
            <label class="label py-0"><span class="label-text text-xs font-bold">ตัวย่อ (≤4 ตัว) *</span></label>
            <input v-model="form.abbr" type="text" maxlength="4" class="input input-bordered input-sm font-mono uppercase" placeholder="TAT" />
          </div>
          <div class="form-control">
            <label class="label py-0"><span class="label-text text-xs font-bold">สีไอคอน</span></label>
            <div class="flex gap-2 items-center">
              <input v-model="form.color" type="color" class="w-10 h-9 rounded cursor-pointer border border-base-300" />
              <input v-model="form.color" type="text" class="input input-bordered input-sm flex-1 font-mono" placeholder="#1B4332" />
            </div>
          </div>

          <!-- Tag -->
          <div class="col-span-2 form-control">
            <label class="label py-0"><span class="label-text text-xs font-bold">คำอธิบายสั้น (tag)</span></label>
            <input v-model="form.tag" type="text" class="input input-bordered input-sm" placeholder="เช่น สายการบิน, ธนาคาร" />
          </div>

          <!-- URL -->
          <div class="col-span-2 form-control">
            <label class="label py-0"><span class="label-text text-xs font-bold">Website URL</span></label>
            <input v-model="form.url" type="url" class="input input-bordered input-sm" placeholder="https://example.com" />
          </div>

          <!-- Logo URL -->
          <div class="col-span-2 form-control">
            <label class="label py-0"><span class="label-text text-xs font-bold">Logo URL <span class="font-normal text-base-content/40">(ไม่บังคับ)</span></span></label>
            <input v-model="form.logo_url" type="url" class="input input-bordered input-sm" placeholder="https://..." />
            <!-- Preview -->
            <div v-if="form.logo_url" class="mt-2 p-3 bg-base-200 rounded-lg flex items-center gap-3">
              <img :src="form.logo_url" alt="preview" class="h-10 object-contain" @error="(e) => (e.target as HTMLImageElement).alt = 'โหลดไม่ได้'" />
              <span class="text-xs text-base-content/50">preview</span>
            </div>
          </div>

          <!-- Sort order + Active -->
          <div class="form-control">
            <label class="label py-0"><span class="label-text text-xs font-bold">ลำดับ</span></label>
            <input v-model.number="form.sort_order" type="number" min="0" class="input input-bordered input-sm" />
          </div>
          <div class="form-control justify-end">
            <label class="label cursor-pointer justify-start gap-3">
              <input v-model="form.is_active" type="checkbox" class="toggle toggle-success toggle-sm" />
              <span class="label-text text-sm">เปิดใช้งาน</span>
            </label>
          </div>
        </div>

        <p v-if="error" class="text-error text-sm">{{ error }}</p>

        <div class="flex gap-2 justify-end pt-2">
          <button class="btn btn-ghost btn-sm" @click="closeForm">ยกเลิก</button>
          <button class="btn btn-primary btn-sm" :class="{ loading: saving }" :disabled="saving" @click="save">
            {{ editTarget ? 'บันทึก' : 'เพิ่มพันธมิตร' }}
          </button>
        </div>
      </div>
      <div class="modal-backdrop" @click="closeForm" />
    </dialog>

    <!-- Toast -->
    <div v-if="toast" class="toast toast-top toast-end z-50">
      <div class="alert shadow-lg" :class="toast.type === 'success' ? 'alert-success' : 'alert-error'">
        <span>{{ toast.message }}</span>
      </div>
    </div>

  </div>
</template>
