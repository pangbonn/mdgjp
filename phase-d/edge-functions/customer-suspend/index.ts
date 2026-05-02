// ============================================================
// Edge Function: customer-suspend
// Phase D-3 | Admin Module — Tour Booking System
//
// Suspend หรือ Activate Customer Account:
//   POST { customer_id, action?: 'suspend'|'activate', reason? }
//
// Authorization: ผู้เรียกต้องมี permission 'admin.manage_customers'
// Deploy: supabase functions deploy customer-suspend
// ============================================================

import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

interface SuspendRequest {
  customer_id: string
  action?:     'suspend' | 'activate'
  reason?:     string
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
      .rpc('has_permission', { perm_code: 'admin.manage_customers' })

    if (!hasPerm) return errorResponse('Forbidden: admin.manage_customers required', 403)

    // ── 2. Admin client ───────────────────────────────────
    const supabaseAdmin = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!
    )

    const { data: { user: callerUser } } = await callerClient.auth.getUser()
    const body: SuspendRequest = await req.json()
    const action = body.action ?? 'suspend'

    if (action === 'suspend') {
      // Ban in Auth (revokes sessions immediately)
      const { error: banErr } = await supabaseAdmin.auth.admin.updateUserById(
        body.customer_id,
        { ban_duration: '876600h' }
      )
      if (banErr) return errorResponse(`Auth ban error: ${banErr.message}`, 500)

      // Update profile
      const { error: profileErr } = await supabaseAdmin
        .from('profiles')
        .update({
          is_active:      false,
          deactivated_at: new Date().toISOString(),
          deactivated_by: callerUser?.id ?? null,
        })
        .eq('id', body.customer_id)

      if (profileErr) return errorResponse(`Profile error: ${profileErr.message}`, 500)

      return successResponse({ message: `Customer ${body.customer_id} suspended` })

    } else {
      // Unban in Auth
      const { error: unbanErr } = await supabaseAdmin.auth.admin.updateUserById(
        body.customer_id,
        { ban_duration: 'none' }
      )
      if (unbanErr) return errorResponse(`Auth unban error: ${unbanErr.message}`, 500)

      // Update profile
      const { error: profileErr } = await supabaseAdmin
        .from('profiles')
        .update({
          is_active:      true,
          deactivated_at: null,
          deactivated_by: null,
        })
        .eq('id', body.customer_id)

      if (profileErr) return errorResponse(`Profile error: ${profileErr.message}`, 500)

      return successResponse({ message: `Customer ${body.customer_id} activated` })
    }

  } catch (err) {
    console.error('customer-suspend error:', err)
    return errorResponse('Internal server error', 500)
  }
})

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
