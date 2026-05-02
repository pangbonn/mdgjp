<script setup lang="ts">
import { ref, computed, onMounted, onUnmounted, nextTick } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { useCsStore, type TicketStatus } from '@/stores/csStore'
import { useAuthStore } from '@/stores/authStore'

const route  = useRoute()
const router = useRouter()
const cs     = useCsStore()
const auth   = useAuthStore()

const ticketId  = route.params.id as string
const canManage = computed(() => auth.permissions.includes('tickets.manage'))
const canRespond = computed(() =>
  auth.permissions.includes('chat.respond') || auth.permissions.includes('tickets.manage')
)
const canAssign = computed(() =>
  auth.permissions.includes('chat.assign') || auth.permissions.includes('tickets.manage')
)

onMounted(async () => {
  await Promise.all([
    cs.fetchTicketDetail(ticketId),
    cs.fetchStaffList(),
  ])
  scrollBottom()
})

onUnmounted(() => cs.clearActiveTicket())

// ── Message thread ────────────────────────────────────────
const threadEl = ref<HTMLElement | null>(null)

function scrollBottom() {
  nextTick(() => {
    if (threadEl.value) threadEl.value.scrollTop = threadEl.value.scrollHeight
  })
}

// ── Reply ─────────────────────────────────────────────────
const replyText     = ref('')
const replyInternal = ref(false)
const replyError    = ref('')

async function sendReply() {
  if (!replyText.value.trim()) { replyError.value = 'กรุณาพิมพ์ข้อความ'; return }
  replyError.value = ''
  try {
    await cs.addMessage(ticketId, replyText.value.trim(), replyInternal.value)
    replyText.value = ''
    scrollBottom()
  } catch (e: any) {
    replyError.value = e.message ?? 'เกิดข้อผิดพลาด'
  }
}

// ── Status actions ─────────────────────────────────────────
async function setStatus(status: TicketStatus) {
  await cs.updateStatus(ticketId, status)
}

// ── Assign ─────────────────────────────────────────────────
const assignTo = ref<string>('')
async function doAssign() {
  await cs.assignTicket(ticketId, assignTo.value || null)
}

// ── Display helpers ───────────────────────────────────────
const statusLabel: Record<TicketStatus, string> = {
  open: 'เปิด', in_progress: 'กำลังดำเนินการ', resolved: 'แก้ไขแล้ว', closed: 'ปิด',
}
const statusClass: Record<TicketStatus, string> = {
  open: 'badge-error', in_progress: 'badge-warning', resolved: 'badge-success', closed: 'badge-ghost',
}
const priorityClass = computed(() => {
  const p = cs.activeTicket?.priority
  if (!p) return ''
  return { low: 'badge-ghost', medium: 'badge-info', high: 'badge-warning', urgent: 'badge-error' }[p]
})
const priorityLabel = computed(() => {
  const p = cs.activeTicket?.priority
  if (!p) return ''
  return { low: 'ต่ำ', medium: 'ปานกลาง', high: 'สูง', urgent: 'เร่งด่วน' }[p]
})

function fmtDate(s: string) {
  return new Date(s).toLocaleString('th-TH', { month: 'short', day: 'numeric', hour: '2-digit', minute: '2-digit' })
}
</script>

<template>
  <div class="p-6 max-w-4xl mx-auto space-y-5">

    <!-- Back -->
    <button class="btn btn-ghost btn-sm gap-1" @click="router.back()">
      <svg xmlns="http://www.w3.org/2000/svg" class="h-4 w-4" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2">
        <path stroke-linecap="round" stroke-linejoin="round" d="M15 19l-7-7 7-7"/>
      </svg>
      กลับ
    </button>

    <!-- Loading -->
    <div v-if="cs.loading && !cs.activeTicket" class="flex justify-center py-16">
      <span class="loading loading-spinner loading-lg text-primary"></span>
    </div>

    <template v-else-if="cs.activeTicket">

      <!-- Header card -->
      <div class="card bg-base-100 border border-base-200">
        <div class="card-body p-5">
          <div class="flex flex-wrap items-start justify-between gap-3">
            <div class="flex-1 min-w-0">
              <h1 class="text-xl font-bold leading-snug">{{ cs.activeTicket.subject }}</h1>
              <div class="flex flex-wrap gap-2 mt-2">
                <span class="badge badge-sm" :class="statusClass[cs.activeTicket.status]">
                  {{ statusLabel[cs.activeTicket.status] }}
                </span>
                <span class="badge badge-sm" :class="priorityClass">{{ priorityLabel }}</span>
              </div>
              <div class="text-sm text-base-content/55 mt-2 space-x-3">
                <span>ลูกค้า: <strong>{{ cs.activeTicket.customer_name }}</strong></span>
                <span v-if="cs.activeTicket.booking_code">
                  · จอง: <span class="font-mono">{{ cs.activeTicket.booking_code }}</span>
                </span>
                <span>· {{ fmtDate(cs.activeTicket.created_at) }}</span>
              </div>
            </div>

            <!-- Status controls -->
            <div v-if="canManage" class="flex flex-wrap gap-1.5 shrink-0">
              <button
                v-if="cs.activeTicket.status === 'open'"
                class="btn btn-warning btn-xs"
                :disabled="cs.saving"
                @click="setStatus('in_progress')"
              >รับเรื่อง</button>
              <button
                v-if="['open','in_progress'].includes(cs.activeTicket.status)"
                class="btn btn-success btn-xs"
                :disabled="cs.saving"
                @click="setStatus('resolved')"
              >แก้ไขแล้ว</button>
              <button
                v-if="cs.activeTicket.status === 'resolved'"
                class="btn btn-ghost btn-xs"
                :disabled="cs.saving"
                @click="setStatus('closed')"
              >ปิด Ticket</button>
              <button
                v-if="cs.activeTicket.status === 'closed'"
                class="btn btn-ghost btn-xs"
                :disabled="cs.saving"
                @click="setStatus('open')"
              >เปิดใหม่</button>
            </div>
          </div>

          <!-- Assign -->
          <div v-if="canAssign" class="flex items-center gap-2 mt-3 pt-3 border-t border-base-200">
            <span class="text-sm text-base-content/60 shrink-0">มอบหมายให้:</span>
            <select
              v-model="assignTo"
              class="select select-bordered select-xs flex-1 max-w-xs"
              @change="doAssign"
            >
              <option value="">— ไม่ระบุ —</option>
              <option v-for="s in cs.staffList" :key="s.id" :value="s.id">{{ s.name }}</option>
            </select>
            <span class="text-sm text-base-content/50">
              {{ cs.activeTicket.assigned_name ? `ปัจจุบัน: ${cs.activeTicket.assigned_name}` : 'ยังไม่มอบหมาย' }}
            </span>
          </div>
        </div>
      </div>

      <!-- Message thread -->
      <div class="card bg-base-100 border border-base-200">
        <div class="card-body p-0">
          <div class="px-5 py-3 border-b border-base-200 font-semibold text-sm">
            บทสนทนา ({{ cs.messages.length }} ข้อความ)
          </div>

          <!-- Messages -->
          <div ref="threadEl" class="overflow-y-auto max-h-[28rem] p-4 space-y-3">
            <div v-if="cs.messages.length === 0" class="text-center py-8 text-base-content/40 text-sm">
              ยังไม่มีข้อความ
            </div>

            <div
              v-for="msg in cs.messages"
              :key="msg.id"
              class="flex gap-3"
              :class="msg.sender_is_staff ? 'flex-row-reverse' : ''"
            >
              <!-- Avatar -->
              <div class="avatar placeholder shrink-0 self-end">
                <div class="w-7 rounded-full text-xs font-bold"
                  :class="msg.sender_is_staff ? 'bg-primary text-primary-content' : 'bg-base-300 text-base-content'"
                >
                  <span>{{ msg.sender_name[0] ?? '?' }}</span>
                </div>
              </div>

              <!-- Bubble -->
              <div class="max-w-[70%] space-y-0.5">
                <div class="text-[11px] text-base-content/45 px-1" :class="msg.sender_is_staff ? 'text-right' : ''">
                  {{ msg.sender_name }} · {{ fmtDate(msg.created_at) }}
                  <span v-if="msg.is_internal" class="ml-1 badge badge-xs badge-warning">Note</span>
                </div>
                <div
                  class="rounded-2xl px-3.5 py-2.5 text-sm leading-relaxed"
                  :class="{
                    'bg-primary text-primary-content rounded-br-sm':          msg.sender_is_staff && !msg.is_internal,
                    'bg-warning/20 text-warning-content border border-warning/40 rounded-br-sm': msg.is_internal,
                    'bg-base-200 rounded-bl-sm':                               !msg.sender_is_staff,
                  }"
                >
                  {{ msg.body }}
                </div>
              </div>
            </div>
          </div>

          <!-- Reply box -->
          <div v-if="canRespond && !['resolved','closed'].includes(cs.activeTicket.status)" class="p-4 border-t border-base-200 space-y-2">
            <!-- Internal note toggle -->
            <label class="label cursor-pointer justify-start gap-2 py-0">
              <input v-model="replyInternal" type="checkbox" class="checkbox checkbox-xs checkbox-warning" />
              <span class="label-text text-sm">Internal Note (เห็นเฉพาะ staff)</span>
            </label>

            <div class="flex gap-2">
              <textarea
                v-model="replyText"
                class="textarea textarea-bordered textarea-sm flex-1 resize-none"
                :class="{ 'textarea-warning': replyInternal }"
                rows="2"
                :placeholder="replyInternal ? 'บันทึกภายใน...' : 'พิมพ์ข้อความตอบกลับ...'"
                @keydown.ctrl.enter="sendReply"
              ></textarea>
              <button
                class="btn btn-sm self-end"
                :class="replyInternal ? 'btn-warning' : 'btn-primary'"
                :disabled="cs.saving"
                @click="sendReply"
              >
                <span v-if="cs.saving" class="loading loading-spinner loading-xs"></span>
                <template v-else>
                  <svg xmlns="http://www.w3.org/2000/svg" class="h-4 w-4" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2">
                    <path stroke-linecap="round" stroke-linejoin="round" d="M12 19l9 2-9-18-9 18 9-2zm0 0v-8"/>
                  </svg>
                </template>
              </button>
            </div>
            <div v-if="replyError" class="text-error text-xs">{{ replyError }}</div>
            <div class="text-xs text-base-content/40">Ctrl+Enter เพื่อส่ง</div>
          </div>

          <!-- Resolved/Closed notice -->
          <div v-else-if="['resolved','closed'].includes(cs.activeTicket.status)" class="p-4 border-t border-base-200 text-center text-sm text-base-content/40">
            Ticket {{ statusLabel[cs.activeTicket.status] }} แล้ว
            <button v-if="canManage && cs.activeTicket.status === 'resolved'" class="btn btn-ghost btn-xs ml-2" @click="setStatus('open')">เปิดใหม่</button>
          </div>
        </div>
      </div>

    </template>

  </div>
</template>
