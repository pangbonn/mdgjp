// ============================================================
// Edge Function: staff-create
// Phase A (Supabase Edge Function) | Admin Module
//
// สร้าง Staff Account:
//   1. สร้าง Supabase Auth user (ต้องใช้ service_role key)
//   2. อัปเดต profiles (is_staff, employee_code, department ฯลฯ)
//   3. INSERT user_roles records
//
// Deploy: supabase functions deploy staff-create
// URL:    POST /functions/v1/staff-create
//
// Authorization: ผู้เรียกต้องมี permission 'admin.manage_staff'
//   → ตรวจจาก JWT token ของ caller
// ============================================================

import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

// ── Types ─────────────────────────────────────────────────────
interface CreateStaffRequest {
  email:          string
  password:       string
  first_name_th:  string
  last_name_th:   string
  first_name_en?: string
  last_name_en?:  string
  phone:          string
  employee_code?: string
  department?:    string
  position?:      string
  phone_internal?: string
  start_date?:    string  // ISO date string
  notes?:         string
  avatar_url?:    string  // Cloudinary URL หลัง upload
  role_ids:       string[]  // UUID[] ของ roles ที่จะ assign
  send_invite?:   boolean   // ส่ง welcome email หรือไม่
}

// ── Handler ───────────────────────────────────────────────────
Deno.serve(async (req: Request) => {
  // CORS headers
  if (req.method === 'OPTIONS') {
    return new Response(null, {
      headers: {
        'Access-Control-Allow-Origin':  '*',
        'Access-Control-Allow-Methods': 'POST, OPTIONS',
        'Access-Control-Allow-Headers': 'Authorization, Content-Type, x-client-info, apikey',
      }
    })
  }

  if (req.method !== 'POST') {
    return errorResponse('Method not allowed', 405)
  }

  try {
    // ── 1. ตรวจสอบ caller permission ─────────────────────────
    // ใช้ user JWT token ตรวจ permission (ไม่ใช่ service_role)
    const authHeader = req.headers.get('Authorization')
    if (!authHeader) return errorResponse('Unauthorized', 401)

    const callerClient = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_ANON_KEY')!,
      { global: { headers: { Authorization: authHeader } } }
    )

    // ตรวจ permission ด้วย RPC
    const { data: hasPerm } = await callerClient
      .rpc('has_permission', { perm_code: 'admin.manage_staff' })

    if (!hasPerm) return errorResponse('Forbidden: admin.manage_staff required', 403)

    // ── 2. สร้าง Supabase Auth user ──────────────────────────
    // ใช้ service_role key สำหรับ Admin API
    const supabaseAdmin = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!
    )

    const body: CreateStaffRequest = await req.json()

    const { data: authData, error: authError } = await supabaseAdmin.auth.admin.createUser({
      email:          body.email,
      password:       body.password,
      email_confirm:  true,  // ยืนยัน email ทันที ไม่รอ click link
      user_metadata:  {
        first_name_th: body.first_name_th,
        last_name_th:  body.last_name_th,
      }
    })

    if (authError) {
      return errorResponse(`Auth error: ${authError.message}`, 400)
    }

    const newUserId = authData.user!.id

    // ── 3. อัปเดต profiles (trigger สร้าง profile row อัตโนมัติ) ──
    const { error: profileError } = await supabaseAdmin
      .from('profiles')
      .update({
        first_name_th:  body.first_name_th,
        last_name_th:   body.last_name_th,
        first_name_en:  body.first_name_en,
        last_name_en:   body.last_name_en,
        phone:          body.phone,
        employee_code:  body.employee_code,
        department:     body.department,
        position:       body.position,
        phone_internal: body.phone_internal,
        start_date:     body.start_date,
        notes:          body.notes,
        avatar_url:     body.avatar_url ?? null,
        is_staff:       true,
        is_active:      true,
      })
      .eq('id', newUserId)

    if (profileError) {
      // cleanup: ลบ auth user ถ้า profile update ล้มเหลว
      await supabaseAdmin.auth.admin.deleteUser(newUserId)
      return errorResponse(`Profile error: ${profileError.message}`, 500)
    }

    // ── 4. Assign roles ──────────────────────────────────────
    // ดึง caller id จาก JWT เพื่อใส่ assigned_by
    const { data: { user: callerUser } } = await callerClient.auth.getUser()

    if (body.role_ids.length > 0) {
      const userRoles = body.role_ids.map(roleId => ({
        user_id:     newUserId,
        role_id:     roleId,
        assigned_by: callerUser?.id ?? null,
      }))

      const { error: roleError } = await supabaseAdmin
        .from('user_roles')
        .insert(userRoles)

      if (roleError) {
        return errorResponse(`Role assignment error: ${roleError.message}`, 500)
      }
    }

    // ── 5. ส่ง Welcome Email (optional) ─────────────────────
    if (body.send_invite) {
      // Supabase ส่ง magic link / invitation email ได้ผ่าน Admin API
      await supabaseAdmin.auth.admin.inviteUserByEmail(body.email)
    }

    return new Response(
      JSON.stringify({
        success: true,
        user_id: newUserId,
        message: `Staff account created: ${body.email}`
      }),
      {
        headers: {
          'Content-Type': 'application/json',
          'Access-Control-Allow-Origin': '*',
        }
      }
    )

  } catch (err) {
    console.error('staff-create error:', err)
    return errorResponse('Internal server error', 500)
  }
})

// ── Helper ────────────────────────────────────────────────────
function errorResponse(message: string, status: number): Response {
  return new Response(
    JSON.stringify({ success: false, error: message }),
    {
      status,
      headers: {
        'Content-Type': 'application/json',
        'Access-Control-Allow-Origin': '*',
      }
    }
  )
}
