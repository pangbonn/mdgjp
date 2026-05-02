// ============================================================
// Edge Function: staff-reset-password
// Phase C-7 | Admin Module — Tour Booking System
//
// ส่ง Reset Password email ให้ Staff:
//   POST { staff_id }
//
// ใช้ generateLink() เพื่อสร้าง recovery link แล้วส่ง email
// (หรือ inviteUserByEmail ซึ่งส่ง magic link)
//
// Deploy: supabase functions deploy staff-reset-password
//
// Authorization: ผู้เรียกต้องมี permission 'admin.manage_staff'
// ============================================================

import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

interface ResetPasswordRequest {
  staff_id: string
}

Deno.serve(async (req: Request) => {
  if (req.method === 'OPTIONS') {
    return new Response(null, {
      headers: {
        'Access-Control-Allow-Origin':  '*',
        'Access-Control-Allow-Methods': 'POST',
        'Access-Control-Allow-Headers': 'Authorization, Content-Type',
      }
    })
  }

  if (req.method !== 'POST') return errorResponse('Method not allowed', 405)

  try {
    // ── 1. ตรวจสอบ permission ──────────────────────────────
    const authHeader = req.headers.get('Authorization')
    if (!authHeader) return errorResponse('Unauthorized', 401)

    const callerClient = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_ANON_KEY')!,
      { global: { headers: { Authorization: authHeader } } }
    )

    const { data: hasPerm } = await callerClient
      .rpc('has_permission', { perm_code: 'admin.manage_staff' })

    if (!hasPerm) return errorResponse('Forbidden: admin.manage_staff required', 403)

    // ── 2. Admin client ───────────────────────────────────
    const supabaseAdmin = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!
    )

    const body: ResetPasswordRequest = await req.json()

    // ── 3. ดึง email ของ staff ────────────────────────────
    const { data: userData, error: userErr } = await supabaseAdmin.auth.admin.getUserById(
      body.staff_id
    )

    if (userErr || !userData.user) {
      return errorResponse(`User not found: ${userErr?.message ?? 'unknown'}`, 404)
    }

    const email = userData.user.email
    if (!email) return errorResponse('Staff has no email', 400)

    // ── 4. Generate recovery link ─────────────────────────
    // ส่ง link ไปยัง email โดยตรง
    const { data: linkData, error: linkErr } = await supabaseAdmin.auth.admin.generateLink({
      type:       'recovery',
      email:      email,
      options: {
        redirectTo: `${Deno.env.get('SITE_URL') ?? 'http://localhost:5173'}/auth/reset-password`,
      }
    })

    if (linkErr) return errorResponse(`Generate link error: ${linkErr.message}`, 500)

    // Supabase จะส่ง email อัตโนมัติเมื่อ generateLink ประเภท recovery
    // ไม่ต้องส่ง email แยก

    return successResponse({
      message: `Reset password link sent to ${email}`,
      // ใน dev mode คืน link กลับมาด้วย (production ให้ลบบรรทัดนี้)
      ...(Deno.env.get('ENVIRONMENT') === 'development'
        ? { dev_link: linkData?.properties?.action_link }
        : {}
      ),
    })

  } catch (err) {
    console.error('staff-reset-password error:', err)
    return errorResponse('Internal server error', 500)
  }
})

// ── Helpers ───────────────────────────────────────────────
function successResponse(data: object): Response {
  return new Response(
    JSON.stringify({ success: true, ...data }),
    { headers: { 'Content-Type': 'application/json', 'Access-Control-Allow-Origin': '*' } }
  )
}

function errorResponse(message: string, status: number): Response {
  return new Response(
    JSON.stringify({ success: false, error: message }),
    { status, headers: { 'Content-Type': 'application/json', 'Access-Control-Allow-Origin': '*' } }
  )
}
