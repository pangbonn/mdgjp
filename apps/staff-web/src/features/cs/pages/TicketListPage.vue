<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { useCsStore, type TicketStatus, type TicketPriority, type TicketChannel } from '@/stores/csStore'
import { useAuthStore } from '@/stores/authStore'

const router = useRouter()
const cs     = useCsStore()
const auth   = useAuthStore()

const canManage = computed(() => auth.permissions.includes('tickets.manage'))

// ── Tabs ─────────────────────────────────────────────────────
type Tab = 'open' | 'in_progress' | 'resolved' | 'closed' | 'all'
const activeTab = ref<Tab>('open')

const tabTickets = computed(() => {
  if (activeTab.value === 'all') return cs.tickets
  return cs.tickets.filter(t => t.status === activeTab.value)
})

// ── Search ────────────────────────────────────────────────────
const search = ref('')
const filtered = computed(() => {
  if (!search.value.trim()) return tabTickets.value
  const q = search.value.toLowerCase()
  return tabTickets.value.filter(t =>
    t.subject.toLowerCase().includes(q) ||
    t.customer_name.toLowerCase().includes(q) ||
    (t.booking_code ?? '').toLowerCase().includes(q)
  )
})

onMounted(() => cs.fetchTickets())

// ── Create Modal ──────────────────────────────────────────────
const showModal      = ref(false)
const formCustomer   = ref('')
const formChannel    = ref<TicketChannel>('direct')
const formPriority   = ref<TicketPriority>('medium')
const formSubject    = ref('')
const formBody       = ref('')
const formError      = ref('')

function openModal() {
  formCustomer.value  = ''
  formChannel.value   = 'direct'
  formPriority.value  = 'medium'
  formSubject.value   = ''
  formBody.value      = ''
  formError.value     = ''
  showModal.value     = true
}

async function submitCreate() {
  if (!formCustomer.value || !formSubject.value.trim() || !formBody.value.trim()) {
    formError.value = 'กรุณาระบุ customer, หัวข้อ และเนื้อหา'
    return
  }
  formError.value = ''
  try {
    await cs.createTicket({
      customer_id: formCustomer.value,
      channel:     formChannel.value,
      subject:     formSubject.value.trim(),
      priority:    formPriority.value,
      body:        formBody.value.trim(),
    })
    showModal.value = false
  } catch (e: any) {
    formError.value = e.message ?? 'เกิดข้อผิดพลาด'
  }
}

// ── Display helpers ──────────────────────────────────────────
const priorityLabel: Record<TicketPriority, string> = {
  low: 'ต่ำ', medium: 'ปานกลาง', high: 'สูง', urgent: 'เร่งด่วน',
}
const priorityClass: Record<TicketPriority, string> = {
  low: 'badge-ghost', medium: 'badge-info', high: 'badge-warning', urgent: 'badge-error',
}
const statusLabel: Record<TicketStatus, string> = {
  open: 'เปิด', in_progress: 'กำลังดำเนินการ', resolved: 'แก้ไขแล้ว', closed: 'ปิด',
}
const statusClass: Record<TicketStatus, string> = {
  open: 'badge-error', in_progress: 'badge-warning', resolved: 'badge-success', closed: 'badge-ghost',
}
const channelLabel: Record<TicketChannel, string> = {
  direct: 'Direct', line: 'LINE', facebook: 'Facebook', phone: 'โทรศัพท์', email: 'Email', walk_in: 'Walk-in',
}
const channelIcon: Record<TicketChannel, string> = {
  direct: '💬', line: '🟢', facebook: '🔵', phone: '📞', email: '✉️', walk_in: '🚶',
}

function fmtDate(s: string) {
  return new Date(s).toLocaleDateString('th-TH', { month: 'short', day: 'numeric', hour: '2-digit', minute: '2-digit' })
}
</script>

<template>
  <div class="p-6 space-y-5 max-w-6xl mx-auto">

    <!-- Header -->
    <div class="flex flex-wrap items-center justify-between gap-4">
      <div>
        <h1 class="text-2xl font-bold">Customer Service</h1>
        <p class="text-base-content/50 text-sm mt-0.5">Support Tickets</p>
      </div>
      <button v-if="canManage" class="btn btn-primary btn-sm gap-2" @click="openModal">
        <svg xmlns="http://www.w3.org/2000/svg" class="h-4 w-4" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2">
          <path stroke-linecap="round" stroke-linejoin="round" d="M12 4v16m8-8H4"/>
        </svg>
        สร้าง Ticket
      </button>
    </div>

    <!-- Stats row -->
    <div class="grid grid-cols-2 sm:grid-cols-4 gap-3">
      <div class="stat bg-base-100 border border-base-200 rounded-xl p-4">
        <div class="stat-title text-xs">เปิดอยู่</div>
        <div class="stat-value text-2xl text-error">{{ cs.openTickets.length }}</div>
      </div>
      <div class="stat bg-base-100 border border-base-200 rounded-xl p-4">
        <div class="stat-title text-xs">กำลังดำเนินการ</div>
        <div class="stat-value text-2xl text-warning">{{ cs.inProgressTickets.length }}</div>
      </div>
      <div class="stat bg-base-100 border border-base-200 rounded-xl p-4">
        <div class="stat-title text-xs">เร่งด่วน</div>
        <div class="stat-value text-2xl text-error">{{ cs.urgentTickets.length }}</div>
      </div>
      <div class="stat bg-base-100 border border-base-200 rounded-xl p-4">
        <div class="stat-title text-xs">ทั้งหมด</div>
        <div class="stat-value text-2xl">{{ cs.tickets.length }}</div>
      </div>
    </div>

    <!-- Tabs + Search -->
    <div class="flex flex-wrap gap-3 items-center">
      <div class="tabs tabs-boxed bg-base-200">
        <button class="tab" :class="{ 'tab-active': activeTab === 'open' }" @click="activeTab = 'open'">
          เปิด
          <span v-if="cs.openTickets.length" class="ml-1 badge badge-xs badge-error">{{ cs.openTickets.length }}</span>
        </button>
        <button class="tab" :class="{ 'tab-active': activeTab === 'in_progress' }" @click="activeTab = 'in_progress'">
          ดำเนินการ
          <span v-if="cs.inProgressTickets.length" class="ml-1 badge badge-xs badge-warning">{{ cs.inProgressTickets.length }}</span>
        </button>
        <button class="tab" :class="{ 'tab-active': activeTab === 'resolved' }" @click="activeTab = 'resolved'">แก้ไขแล้ว</button>
        <button class="tab" :class="{ 'tab-active': activeTab === 'closed' }" @click="activeTab = 'closed'">ปิด</button>
        <button class="tab" :class="{ 'tab-active': activeTab === 'all' }" @click="activeTab = 'all'">ทั้งหมด</button>
      </div>
      <input v-model="search" type="text" class="input input-bordered input-sm w-56" placeholder="ค้นหา ticket..." />
    </div>

    <!-- Loading -->
    <div v-if="cs.loading" class="flex justify-center py-12">
      <span class="loading loading-spinner loading-lg text-primary"></span>
    </div>

    <!-- Empty -->
    <div v-else-if="filtered.length === 0" class="text-center py-16 text-base-content/40">
      ไม่พบรายการ
    </div>

    <!-- Table -->
    <div v-else class="card bg-base-100 border border-base-200 overflow-x-auto">
      <table class="table table-sm">
        <thead>
          <tr class="text-base-content/60">
            <th>หัวข้อ</th>
            <th>ลูกค้า</th>
            <th>ช่องทาง</th>
            <th>ความสำคัญ</th>
            <th>สถานะ</th>
            <th>มอบหมาย</th>
            <th>เวลา</th>
            <th></th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="t in filtered" :key="t.id" class="hover cursor-pointer" @click="router.push({ name: 'cs-ticket', params: { id: t.id } })">
            <td class="max-w-xs">
              <div class="font-medium truncate text-sm">{{ t.subject }}</div>
              <div v-if="t.booking_code" class="text-xs text-base-content/40 font-mono">{{ t.booking_code }}</div>
            </td>
            <td class="text-sm whitespace-nowrap">{{ t.customer_name }}</td>
            <td class="text-sm whitespace-nowrap">{{ channelIcon[t.channel] }} {{ channelLabel[t.channel] }}</td>
            <td>
              <span class="badge badge-sm" :class="priorityClass[t.priority]">{{ priorityLabel[t.priority] }}</span>
            </td>
            <td>
              <span class="badge badge-sm" :class="statusClass[t.status]">{{ statusLabel[t.status] }}</span>
            </td>
            <td class="text-sm text-base-content/60 whitespace-nowrap">{{ t.assigned_name ?? '—' }}</td>
            <td class="text-xs text-base-content/40 whitespace-nowrap">{{ fmtDate(t.created_at) }}</td>
            <td>
              <svg xmlns="http://www.w3.org/2000/svg" class="h-4 w-4 text-base-content/30" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2">
                <path stroke-linecap="round" stroke-linejoin="round" d="M9 5l7 7-7 7"/>
              </svg>
            </td>
          </tr>
        </tbody>
      </table>
    </div>

    <!-- Create Modal -->
    <dialog class="modal" :class="{ 'modal-open': showModal }">
      <div class="modal-box max-w-lg">
        <h3 class="font-bold text-lg mb-4">สร้าง Support Ticket</h3>
        <div class="space-y-3">
          <label class="form-control">
            <div class="label pb-1"><span class="label-text">Customer ID <span class="text-error">*</span></span></div>
            <input v-model="formCustomer" type="text" class="input input-bordered input-sm" placeholder="UUID ของลูกค้า..." />
            <div class="label"><span class="label-text-alt text-base-content/50">ใส่ customer_id จาก profiles table</span></div>
          </label>
          <div class="grid grid-cols-2 gap-3">
            <label class="form-control">
              <div class="label pb-1"><span class="label-text">ช่องทาง</span></div>
              <select v-model="formChannel" class="select select-bordered select-sm">
                <option v-for="(label, val) in channelLabel" :key="val" :value="val">{{ label }}</option>
              </select>
            </label>
            <label class="form-control">
              <div class="label pb-1"><span class="label-text">ความสำคัญ</span></div>
              <select v-model="formPriority" class="select select-bordered select-sm">
                <option v-for="(label, val) in priorityLabel" :key="val" :value="val">{{ label }}</option>
              </select>
            </label>
          </div>
          <label class="form-control">
            <div class="label pb-1"><span class="label-text">หัวข้อ <span class="text-error">*</span></span></div>
            <input v-model="formSubject" type="text" class="input input-bordered input-sm" placeholder="สรุปปัญหา..." />
          </label>
          <label class="form-control">
            <div class="label pb-1"><span class="label-text">เนื้อหา <span class="text-error">*</span></span></div>
            <textarea v-model="formBody" class="textarea textarea-bordered textarea-sm" rows="3" placeholder="รายละเอียดปัญหา..."></textarea>
          </label>
          <div v-if="formError" class="alert alert-error py-2 text-sm">{{ formError }}</div>
        </div>
        <div class="modal-action">
          <button class="btn btn-ghost" @click="showModal = false">ยกเลิก</button>
          <button class="btn btn-primary" :disabled="cs.saving" @click="submitCreate">
            <span v-if="cs.saving" class="loading loading-spinner loading-xs"></span>
            สร้าง Ticket
          </button>
        </div>
      </div>
      <div class="modal-backdrop" @click="showModal = false"></div>
    </dialog>

  </div>
</template>
