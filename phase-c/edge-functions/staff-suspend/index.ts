// ============================================================
// Edge Function: staff-suspend
// Phase C-7 | Admin Module — Tour Booking System
//
// Suspend หรือ Activate Staff Account:
//   POST { staff_id, action?: 'suspend'|'activate', reason? }
//
// action = 'suspend' (default): ban user + set is_active = false + deactivated_at
// action = 'activate'         : unban user + set is_active = true
//
// Deploy: supabase functions deploy staff-suspend
//
// Authorization: ผู้เรียกต้องมี permission 'admin.manage_staff'
// ============================================================

import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

interface SuspendRequest {
  staff_id: string
  action?:  'suspend' | 'activate'
  reason?:  string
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

    const { data: { user: callerUser } } = await callerClient.auth.getUser()
    const body: SuspendRequest = await req.json()
    const action = body.action ?? 'suspend'

    if (action === 'suspend') {
      // ── Ban user in Auth (revokes all sessions immediately) ──
      const { error: banErr } = await supabaseAdmin.auth.admin.updateUserById(
        body.staff_id,
        { ban_duration: '876600h' }  // ~100 years = effectively permanent
      )
      if (banErr) return errorResponse(`Auth ban error: ${banErr.message}`, 500)

      // ── Update profiles ───────────────────────────────────
      const { error: profileErr } = await supabaseAdmin
        .from('profiles')
        .update({
          is_active:      false,
          deactivated_at: new Date().toISOString(),
          deactivated_by: callerUser?.id ?? null,
        })
        .eq('id', body.staff_id)

      if (profileErr) return errorResponse(`Profile error: ${profileErr.message}`, 500)

      return successResponse({
        message: `Staff ${body.staff_id} suspended`,
        reason:  body.reason ?? null,
      })

    } else {
      // action === 'activate'
      // ── Unban user in Auth ────────────────────────────────
      const { error: unbanErr } = await supabaseAdmin.auth.admin.updateUserById(
        body.staff_id,
        { ban_duration: 'none' }
      )
      if (unbanErr) return errorResponse(`Auth unban error: ${unbanErr.message}`, 500)

      // ── Update profiles ───────────────────────────────────
      const { error: profileErr } = await supabaseAdmin
        .from('profiles')
        .update({
          is_active:      true,
          deactivated_at: null,
          deactivated_by: null,
        })
        .eq('id', body.staff_id)

      if (profileErr) return errorResponse(`Profile error: ${profileErr.message}`, 500)

      return successResponse({ message: `Staff ${body.staff_id} activated` })
    }

  } catch (err) {
    console.error('staff-suspend error:', err)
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
