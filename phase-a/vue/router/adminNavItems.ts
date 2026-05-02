// ============================================================
// adminNavItems.ts — Sidebar Navigation สำหรับ Admin Module
// Phase A-9 | Admin Module — Tour Booking System
//
// แต่ละ item มี permission ที่กำหนด
// ใช้ใน AdminSidebar.vue: v-for + v-if="hasPermission(item.permission)"
//
// ─── ตัวอย่าง AdminSidebar.vue ─────────────────────────────
//
//  <script setup lang="ts">
//  import { adminNavItems } from '@/router/adminNavItems'
//  import { useAuth } from '@/composables/useAuth'
//  const { hasPermission, hasAnyPermission } = useAuth()
//  </script>
//
//  <template>
//    <nav>
//      <template v-for="item in adminNavItems" :key="item.name">
//        <RouterLink
//          v-if="hasPermission(item.permission)"
//          :to="item.to"
//          class="flex items-center gap-3 px-4 py-2 rounded-lg hover:bg-base-200"
//          active-class="bg-primary/10 text-primary font-medium"
//        >
//          <component :is="item.icon" class="w-5 h-5" />
//          <span>{{ item.label }}</span>
//        </RouterLink>
//      </template>
//    </nav>
//  </template>
// ============================================================

export interface NavItem {
  name:       string   // unique key
  label:      string   // แสดงใน Sidebar
  to:         string   // route path
  permission: string   // permission code ที่ต้องมี
  icon:       string   // icon name (ปรับตาม icon library ที่ใช้)
  description?: string // tooltip text
}

export const adminNavItems: NavItem[] = [
  {
    name:        'admin-roles',
    label:       'จัดการ Role',
    to:          '/admin/roles',
    permission:  'admin.manage_roles',
    icon:        'shield-check',
    description: 'สร้าง/แก้ไข Role และกำหนด Permissions',
  },
  {
    name:        'admin-staff',
    label:       'จัดการ Staff',
    to:          '/admin/staff',
    permission:  'admin.manage_staff',
    icon:        'users',
    description: 'เพิ่ม/แก้ไข Staff Account และ Assign Role',
  },
  {
    name:        'admin-customers',
    label:       'จัดการลูกค้า',
    to:          '/admin/customers',
    permission:  'admin.manage_customers',
    icon:        'user-circle',
    description: 'ดู/แก้ไขข้อมูลลูกค้า และระงับ Account',
  },
  {
    name:        'admin-audit',
    label:       'Audit Log',
    to:          '/admin/audit',
    permission:  'admin.view_audit_log',
    icon:        'clipboard-document-list',
    description: 'ดูประวัติการกระทำในระบบทั้งหมด',
  },
  {
    name:        'admin-settings',
    label:       'ตั้งค่าระบบ',
    to:          '/admin/settings',
    permission:  'admin.system_settings',
    icon:        'cog-6-tooth',
    description: 'ตั้งค่าบริษัท, ภาษี, สกุลเงิน, การแจ้งเตือน',
  },
]

// ── สำหรับ Module อื่น (ตัวอย่างการ check permission ใน Sidebar หลัก) ──

export interface ModuleNavSection {
  title:      string
  items:      NavItem[]
  // ส่วนนี้จะแสดงก็ต่อเมื่อมี permission อย่างน้อย 1 อัน
}

// ตัวอย่าง: Full Staff Portal Sidebar (ทุก module รวม)
export const staffPortalNav: ModuleNavSection[] = [
  {
    title: 'Admin',
    items: adminNavItems,
  },
  {
    title: 'CMS',
    items: [
      {
        name:       'cms-tours',
        label:      'จัดการทัวร์',
        to:         '/cms/tours',
        permission: 'content.manage_tours',
        icon:       'map',
      },
      {
        name:       'cms-packages',
        label:      'จัดการแพ็คเกจ',
        to:         '/cms/packages',
        permission: 'content.manage_packages',
        icon:       'archive-box',
      },
      // ... (เพิ่มเติมใน cms.md)
    ],
  },
  {
    title: 'Sales',
    items: [
      {
        name:       'sales-bookings',
        label:      'จัดการจอง',
        to:         '/sales/bookings',
        permission: 'bookings.read',
        icon:       'calendar',
      },
      // ... (เพิ่มเติมใน sales module)
    ],
  },
  // Finance, Guide, Equipment, CS ... ตาม module ที่จะพัฒนาต่อ
]
