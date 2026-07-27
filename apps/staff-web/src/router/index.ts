import { createRouter, createWebHistory } from 'vue-router'
import { setupGuards } from './guards'

// ── Lazy-loaded pages ─────────────────────────────────────────
// Admin: Roles
const RoleListPage   = () => import('@/features/admin/roles/pages/RoleListPage.vue')
const RoleEditorPage = () => import('@/features/admin/roles/pages/RoleEditorPage.vue')
const RoleMatrixPage = () => import('@/features/admin/roles/pages/RoleMatrixPage.vue')

// Admin: Staff
const StaffListPage     = () => import('@/features/admin/staff/pages/StaffListPage.vue')
const StaffCreatePage   = () => import('@/features/admin/staff/pages/StaffCreatePage.vue')
const StaffEditPage     = () => import('@/features/admin/staff/pages/StaffEditPage.vue')
const StaffSchedulePage = () => import('@/features/admin/staff/pages/StaffSchedulePage.vue')

// Admin: Customers
const CustomerListPage   = () => import('@/features/admin/customers/pages/CustomerListPage.vue')
const CustomerDetailPage = () => import('@/features/admin/customers/pages/CustomerDetailPage.vue')

// Admin: Audit + Settings + Vans + Master Data
const AuditLogPage        = () => import('@/features/admin/audit/pages/AuditLogPage.vue')
const SystemSettingsPage  = () => import('@/features/admin/settings/pages/SystemSettingsPage.vue')
const VanListPage         = () => import('@/features/admin/vans/pages/VanListPage.vue')
const MasterDataPage      = () => import('@/features/admin/masterdata/pages/MasterDataPage.vue')

// Sales
const SalesDashboardPage   = () => import('@/features/sales/pages/SalesDashboardPage.vue')
const BookingListPage      = () => import('@/features/sales/pages/BookingListPage.vue')
const BookingDetailPage    = () => import('@/features/sales/pages/BookingDetailPage.vue')
const WalkInBookingPage    = () => import('@/features/sales/pages/WalkInBookingPage.vue')
const SlipVerificationPage = () => import('@/features/sales/pages/SlipVerificationPage.vue')

// Guide
const TripListPage   = () => import('@/features/guide/pages/TripListPage.vue')
const TripDetailPage = () => import('@/features/guide/pages/TripDetailPage.vue')

// Voucher (print — no layout)
const VoucherPage = () => import('@/features/sales/pages/VoucherPage.vue')

// CS
const TicketListPage   = () => import('@/features/cs/pages/TicketListPage.vue')
const TicketDetailPage = () => import('@/features/cs/pages/TicketDetailPage.vue')

// Equipment
const EquipmentListPage = () => import('@/features/equipment/pages/EquipmentListPage.vue')
const RentalListPage    = () => import('@/features/equipment/pages/RentalListPage.vue')
const MaintenancePage   = () => import('@/features/equipment/pages/MaintenancePage.vue')

// Finance
const FinanceDashboardPage = () => import('@/features/finance/pages/FinanceDashboardPage.vue')
const RefundListPage       = () => import('@/features/finance/pages/RefundListPage.vue')
const ExpenseListPage      = () => import('@/features/finance/pages/ExpenseListPage.vue')
const FinanceReportPage    = () => import('@/features/finance/pages/FinanceReportPage.vue')

// CMS
const TourListPage      = () => import('@/features/cms/tours/pages/TourListPage.vue')
const TourEditorPage    = () => import('@/features/cms/tours/pages/TourEditorPage.vue')
const PackageListPage   = () => import('@/features/cms/packages/pages/PackageListPage.vue')
const PackageEditorPage    = () => import('@/features/cms/packages/pages/PackageEditorPage.vue')
const PackageInterestsPage = () => import('@/features/cms/packages/pages/PackageInterestsPage.vue')
const CouponListPage    = () => import('@/features/cms/coupons/pages/CouponListPage.vue')
const PartnerListPage   = () => import('@/features/cms/partners/pages/PartnerListPage.vue')
const ReviewListPage    = () => import('@/features/cms/reviews/pages/ReviewListPage.vue')

// Ops
const SchedulePage        = () => import('@/features/ops/pages/SchedulePage.vue')
const SeatAssignmentPage  = () => import('@/features/ops/pages/SeatAssignmentPage.vue')
const ManifestPage        = () => import('@/features/ops/pages/ManifestPage.vue')

// Profile
const ProfilePage = () => import('@/features/profile/pages/ProfilePage.vue')

// Auth
const LoginPage        = () => import('@/features/auth/pages/LoginPage.vue')
const AuthCallbackPage = () => import('@/features/auth/pages/AuthCallbackPage.vue')
const UnauthorizedPage = () => import('@/features/auth/pages/UnauthorizedPage.vue')

// ── Routes ─────────────────────────────────────────────────────
const router = createRouter({
  history: createWebHistory(import.meta.env.BASE_URL),
  routes: [

    // ── Auth ──────────────────────────────────────────────────
    {
      path:      '/login',
      name:      'login',
      component: LoginPage,
      meta:      { public: true },
      beforeEnter: (_to, _from, next) => {
        import('@/stores/authStore').then(({ useAuthStore }) => {
          const auth = useAuthStore()
          if (auth.isLoggedIn) next({ name: 'sales-dashboard' })
          else next()
        })
      },
    },
    {
      path:      '/auth/callback',
      name:      'auth-callback',
      component: AuthCallbackPage,
      meta:      { public: true, noLayout: true },
    },
    {
      path:      '/unauthorized',
      name:      'unauthorized',
      component: UnauthorizedPage,
    },

    // ── Redirect root ─────────────────────────────────────────
    {
      path:     '/',
      redirect: '/sales',
    },

    // ── Sales Module ──────────────────────────────────────────
    {
      path:      '/sales',
      name:      'sales-dashboard',
      component: SalesDashboardPage,
      // ไม่ต้อง requiresPermission — เป็น home page ของ all logged-in staff
      // หน้าอื่น ๆ ค่อย guard ด้วย permission แต่ละอัน
    },
    {
      path:      '/sales/bookings',
      name:      'booking-list',
      component: BookingListPage,
      meta:      { requiresAnyOf: ['bookings.read', 'bookings.read_own'] },
    },
    {
      path:      '/sales/bookings/walk-in',
      name:      'booking-walkin',
      component: WalkInBookingPage,
      meta:      { requiresPermission: 'bookings.create' },
    },
    {
      path:      '/sales/bookings/:id',
      name:      'booking-detail',
      component: BookingDetailPage,
      meta:      { requiresAnyOf: ['bookings.read', 'bookings.read_own'] },
    },
    {
      path:      '/sales/bookings/:id/vouchers',
      name:      'booking-vouchers',
      component: VoucherPage,
      meta:      { noLayout: true },
    },
    {
      path:      '/sales/slip-verify',
      name:      'slip-verification',
      component: SlipVerificationPage,
      meta:      { requiresPermission: 'payments.approve' },
    },

    // ── Admin Module ──────────────────────────────────────────
    {
      path:      '/admin/roles',
      name:      'admin-roles',
      component: RoleListPage,
      meta:      { requiresPermission: 'admin.manage_roles' },
    },
    {
      path:      '/admin/roles/matrix',
      name:      'admin-role-matrix',
      component: RoleMatrixPage,
      meta:      { requiresPermission: 'admin.manage_roles' },
    },
    {
      path:      '/admin/roles/new',
      name:      'admin-role-create',
      component: RoleEditorPage,
      meta:      { requiresPermission: 'admin.manage_roles' },
    },
    {
      path:      '/admin/roles/:id/edit',
      name:      'admin-role-edit',
      component: RoleEditorPage,
      meta:      { requiresPermission: 'admin.manage_roles' },
    },
    {
      path:      '/admin/staff',
      name:      'admin-staff',
      component: StaffListPage,
      meta:      { requiresPermission: 'admin.manage_staff' },
    },
    {
      path:      '/admin/staff/new',
      name:      'admin-staff-create',
      component: StaffCreatePage,
      meta:      { requiresPermission: 'admin.manage_staff' },
    },
    {
      path:      '/admin/staff/schedule',
      name:      'admin-staff-schedule',
      component: StaffSchedulePage,
      meta:      { requiresPermission: 'admin.manage_staff' },
    },
    {
      path:      '/admin/staff/:id/edit',
      name:      'admin-staff-edit',
      component: StaffEditPage,
      meta:      { requiresPermission: 'admin.manage_staff' },
    },
    {
      path:      '/admin/customers',
      name:      'admin-customers',
      component: CustomerListPage,
      meta:      { requiresPermission: 'admin.manage_customers' },
    },
    {
      path:      '/admin/customers/:id',
      name:      'admin-customer-detail',
      component: CustomerDetailPage,
      meta:      { requiresPermission: 'admin.manage_customers' },
    },
    {
      path:      '/admin/audit',
      name:      'admin-audit',
      component: AuditLogPage,
      meta:      { requiresPermission: 'admin.view_audit_log' },
    },
    {
      path:      '/admin/settings',
      name:      'admin-settings',
      component: SystemSettingsPage,
      meta:      { requiresPermission: 'admin.system_settings' },
    },
    {
      path:      '/admin/vans',
      name:      'admin-vans',
      component: VanListPage,
      meta:      { requiresPermission: 'admin.system_settings' },
    },
    {
      path:      '/admin/master-data',
      name:      'admin-master-data',
      component: MasterDataPage,
      meta:      { requiresPermission: 'admin.system_settings' },
    },

    // ── Ops Module ────────────────────────────────────────────
    {
      path:      '/ops/schedule',
      name:      'ops-schedule',
      component: SchedulePage,
      // ทุก staff ที่ login แล้วดูได้ — ไม่บังคับ permission เฉพาะ
    },
    {
      path:      '/ops/seats/:packageId',
      name:      'ops-seats',
      component: SeatAssignmentPage,
      meta:      { requiresAnyOf: ['seats.read', 'seats.assign_admin'] },
    },
    {
      path:      '/ops/manifest/:packageId',
      name:      'ops-manifest',
      component: ManifestPage,
      meta:      { requiresAnyOf: ['seats.read', 'seats.assign_admin'] },
    },

    // ── CS Module ─────────────────────────────────────────────
    {
      path:      '/cs',
      name:      'cs-tickets',
      component: TicketListPage,
      meta:      { requiresPermission: 'chat.read' },
    },
    {
      path:      '/cs/:id',
      name:      'cs-ticket',
      component: TicketDetailPage,
      meta:      { requiresPermission: 'chat.read' },
    },

    // ── Equipment Module ──────────────────────────────────────
    {
      path:      '/equipment',
      name:      'equipment-list',
      component: EquipmentListPage,
      meta:      { requiresPermission: 'equipment.read' },
    },
    {
      path:      '/equipment/rentals',
      name:      'equipment-rentals',
      component: RentalListPage,
      meta:      { requiresPermission: 'equipment.handover' },
    },
    {
      path:      '/equipment/maintenance',
      name:      'equipment-maintenance',
      component: MaintenancePage,
      meta:      { requiresPermission: 'equipment.maintenance' },
    },

    // ── Guide Module ──────────────────────────────────────────
    {
      path:      '/guide/trips',
      name:      'guide-trips',
      component: TripListPage,
      meta:      { requiresPermission: 'trips.read_own' },
    },
    {
      path:      '/guide/trips/:packageId',
      name:      'guide-trip-detail',
      component: TripDetailPage,
      meta:      { requiresPermission: 'trips.read_own' },
    },

    // ── Finance Module ────────────────────────────────────────
    {
      path:      '/finance',
      name:      'finance-dashboard',
      component: FinanceDashboardPage,
      meta:      { requiresPermission: 'payments.read' },
    },
    {
      path:      '/finance/refunds',
      name:      'finance-refunds',
      component: RefundListPage,
      meta:      { requiresPermission: 'payments.refund' },
    },
    {
      path:      '/finance/expenses',
      name:      'finance-expenses',
      component: ExpenseListPage,
      // ทุก staff บันทึกได้ แต่ Finance ถึงจะอนุมัติได้ — ไม่บังคับ permission ที่ route
    },
    {
      path:      '/finance/report',
      name:      'finance-report',
      component: FinanceReportPage,
      meta:      { requiresPermission: 'finance.read_reports' },
    },

    // ── CMS Module ────────────────────────────────────────────
    {
      path:      '/cms/tours',
      name:      'cms-tour-list',
      component: TourListPage,
      meta:      { requiresPermission: 'content.manage_tours' },
    },
    {
      path:      '/cms/tours/new',
      name:      'cms-tour-create',
      component: TourEditorPage,
      meta:      { requiresPermission: 'content.manage_tours' },
    },
    {
      path:      '/cms/tours/:id/edit',
      name:      'cms-tour-edit',
      component: TourEditorPage,
      meta:      { requiresPermission: 'content.manage_tours' },
    },
    {
      path:      '/cms/packages',
      name:      'cms-package-list',
      component: PackageListPage,
      meta:      { requiresPermission: 'content.manage_packages' },
    },
    {
      path:      '/cms/packages/new',
      name:      'cms-package-create',
      component: PackageEditorPage,
      meta:      { requiresPermission: 'content.manage_packages' },
    },
    {
      path:      '/cms/packages/:id/edit',
      name:      'cms-package-edit',
      component: PackageEditorPage,
      meta:      { requiresPermission: 'content.manage_packages' },
    },
    {
      path:      '/cms/packages/:id/interests',
      name:      'cms-package-interests',
      component: PackageInterestsPage,
      meta:      { requiresPermission: 'content.manage_packages' },
    },
    {
      path:      '/cms/coupons',
      name:      'cms-coupons',
      component: CouponListPage,
      meta:      { requiresPermission: 'content.manage_coupons' },
    },
    {
      path:      '/cms/partners',
      name:      'cms-partners',
      component: PartnerListPage,
      meta:      { requiresPermission: 'content.manage_tours' },
    },
    {
      path:      '/cms/reviews',
      name:      'cms-reviews',
      component: ReviewListPage,
      meta:      { requiresPermission: 'content.manage_tours' },
    },

    // ── Profile ───────────────────────────────────────────────
    {
      path:      '/profile',
      name:      'my-profile',
      component: ProfilePage,
      // ทุก staff ที่ login แล้วเข้าได้ — ไม่บังคับ permission เฉพาะ
    },

    // ── 404 ───────────────────────────────────────────────────
    {
      path:      '/:pathMatch(.*)*',
      redirect:  '/',
    },
  ],
})

setupGuards(router)

export default router
