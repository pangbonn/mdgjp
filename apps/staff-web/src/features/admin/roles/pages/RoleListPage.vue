<script setup lang="ts">
// ============================================================
// RoleListPage.vue — หน้าหลัก Role Management
// Phase B-4 | Admin Module — Tour Booking System
//
// แสดง Role cards ทั้งหมด + Search + ปุ่มสร้างใหม่
// Route: /admin/roles  (name: 'admin-roles')
// ============================================================

import { onMounted } from 'vue'
import { useRouter } from 'vue-router'
import RoleCard from '../components/RoleCard.vue'
import { useRoles } from '../composables/useRoles'

const router = useRouter()

const {
  loading,
  filteredRoles,
  searchQuery,
  toast,
  deleteTarget,
  deleteLoading,
  requestDelete,
  cancelDelete,
  confirmDelete,
  goToCreate,
  goToEdit,
  init,
} = useRoles()

onMounted(() => init())
</script>

<template>
  <div class="p-4 md:p-6 max-w-5xl mx-auto space-y-6">

    <!-- Page header -->
    <div class="flex items-center justify-between gap-4">
      <div>
        <h1 class="text-xl font-bold">จัดการ Role</h1>
        <p class="text-sm text-base-content/50 mt-0.5">
          กำหนดสิทธิ์การเข้าถึงระบบสำหรับแต่ละ Role
        </p>
      </div>
      <div class="flex gap-2">
        <button
          class="btn btn-ghost btn-sm gap-1"
          @click="router.push({ name: 'admin-role-matrix' })"
        >
          <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
              d="M3 10h18M3 6h18M3 14h18M3 18h18"/>
          </svg>
          Permission Matrix
        </button>
        <button class="btn btn-primary btn-sm gap-1" @click="goToCreate">
          <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 4v16m8-8H4"/>
          </svg>
          สร้าง Role ใหม่
        </button>
      </div>
    </div>

    <!-- Search bar -->
    <label class="input input-bordered flex items-center gap-2 max-w-sm">
      <svg class="w-4 h-4 text-base-content/40" fill="none" stroke="currentColor" viewBox="0 0 24 24">
        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
          d="M21 21l-4.35-4.35M17 11A6 6 0 115 11a6 6 0 0112 0z"/>
      </svg>
      <input
        v-model="searchQuery"
        type="text"
        placeholder="ค้นหา Role..."
        class="grow"
      />
      <button
        v-if="searchQuery"
        class="btn btn-ghost btn-xs"
        @click="searchQuery = ''"
      >
        ✕
      </button>
    </label>

    <!-- Loading skeleton -->
    <div v-if="loading" class="grid gap-4 sm:grid-cols-2">
      <div v-for="i in 4" :key="i" class="card bg-base-100 border border-base-200 p-4">
        <div class="skeleton h-5 w-32 mb-3" />
        <div class="skeleton h-3 w-full mb-1" />
        <div class="skeleton h-3 w-24" />
      </div>
    </div>

    <!-- Role cards grid -->
    <div v-else-if="filteredRoles.length" class="grid gap-4 sm:grid-cols-2">
      <RoleCard
        v-for="role in filteredRoles"
        :key="role.id"
        :role="role"
        @edit="goToEdit"
        @delete="(id) => requestDelete(id, role.name)"
      />
    </div>

    <!-- Empty state -->
    <div
      v-else
      class="flex flex-col items-center justify-center py-16 text-base-content/40"
    >
      <svg class="w-12 h-12 mb-3" fill="none" stroke="currentColor" viewBox="0 0 24 24">
        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="1.5"
          d="M17 20h5v-2a3 3 0 00-5.356-1.857M17 20H7m10 0v-2c0-.656-.126-1.283-.356-1.857
             M7 20H2v-2a3 3 0 015.356-1.857M7 20v-2c0-.656.126-1.283.356-1.857
             m0 0a5.002 5.002 0 019.288 0M15 7a3 3 0 11-6 0 3 3 0 016 0z"/>
      </svg>
      <p class="text-sm">
        {{ searchQuery ? 'ไม่พบ Role ที่ค้นหา' : 'ยังไม่มี Role' }}
      </p>
      <button v-if="!searchQuery" class="btn btn-sm btn-ghost mt-3" @click="goToCreate">
        สร้าง Role แรก
      </button>
    </div>

    <!-- ── Delete Confirmation Modal ─────────────────────── -->
    <dialog :open="!!deleteTarget" class="modal modal-bottom sm:modal-middle">
      <div class="modal-box">
        <h3 class="font-bold text-lg">ยืนยันการลบ</h3>
        <p class="py-4">
          ต้องการลบ Role
          <strong class="text-error">{{ deleteTarget?.name }}</strong>
          ใช่หรือไม่?<br/>
          <span class="text-sm text-base-content/60">การลบจะไม่สามารถกู้คืนได้</span>
        </p>
        <div class="modal-action">
          <button class="btn btn-ghost" :disabled="deleteLoading" @click="cancelDelete">
            ยกเลิก
          </button>
          <button
            class="btn btn-error"
            :class="{ loading: deleteLoading }"
            :disabled="deleteLoading"
            @click="confirmDelete"
          >
            ลบ Role
          </button>
        </div>
      </div>
      <form method="dialog" class="modal-backdrop" @click="cancelDelete">
        <button>close</button>
      </form>
    </dialog>

    <!-- ── Toast ──────────────────────────────────────────── -->
    <div
      v-if="toast"
      class="toast toast-top toast-end z-50"
    >
      <div
        class="alert shadow-lg"
        :class="toast.type === 'success' ? 'alert-success' : 'alert-error'"
      >
        <span>{{ toast.message }}</span>
      </div>
    </div>

  </div>
</template>
