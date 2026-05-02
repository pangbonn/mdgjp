// ============================================================
// verify-slip/index.ts — ตรวจสอบสลิปโอนเงิน ด้วย Slip2Go AI
// Sales Module | Supabase Edge Function
//
// POST /functions/v1/verify-slip
// Body: { payment_id: string }
//
// Env vars needed:
//   SLIP2GO_API_KEY           — API Key จาก Slip2Go
//   SUPABASE_URL              — (auto-injected)
//   SUPABASE_SERVICE_ROLE_KEY — (auto-injected)
//   SUPABASE_ANON_KEY         — (auto-injected)
//
// Returns:
//   {
//     matched:        boolean
//     amount:         number | null
//     sender_name:    string | null
//     receiver_name:  string | null
//     ref_number:     string | null
//     transferred_at: string | null
//     confidence:     number          // 0-1
//   }
//
// Side-effect:
//   - ถ้า confidence >= 0.8 + matched → UPDATE payment status = 'auto_approved' + booking = 'confirmed'
//   - ถ้า confidence < 0.5            → UPDATE payment status = 'auto_rejected'
//   - ถ้า 0.5 <= confidence < 0.8     → UPDATE payment status = 'pending_review'
// ============================================================

import { serve }        from 'https://deno.land/std@0.168.0/http/server.ts'
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

const CORS = {
  'Access-Control-Allow-Origin':  '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
}

const AUTO_APPROVE_THRESHOLD  = 0.85  // confidence >= this → auto approve
const PENDING_REVIEW_THRESHOLD = 0.50 // confidence >= this → pending_review; below → auto_reject

serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: CORS })

  try {
    // ── Auth ──────────────────────────────────────────────
    const authHeader = req.headers.get('Authorization')
    if (!authHeader) return json({ error: 'Missing authorization' }, 401)

    const supabaseAdmin = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
    )

    const supabaseAnon = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_ANON_KEY')!,
      { global: { headers: { Authorization: authHeader } } },
    )

    const { data: { user }, error: authErr } = await supabaseAnon.auth.getUser()
    if (authErr || !user) return json({ error: 'Unauthorized' }, 401)

    // ── Permission ────────────────────────────────────────
    const { data: hasPerm } = await supabaseAdmin.rpc('has_permission', {
      p_user_id:  user.id,
      p_resource: 'sales',
      p_action:   'update',
    })
    if (!hasPerm) return json({ error: 'Forbidden: sales.update required' }, 403)

    // ── Parse body ────────────────────────────────────────
    const { payment_id } = await req.json()
    if (!payment_id) return json({ error: 'payment_id required' }, 400)

    // ── Fetch payment + booking ───────────────────────────
    const { data: payment, error: payErr } = await supabaseAdmin
      .from('payments')
      .select('id, amount, slip_url, status, booking_id, qr_payload')
      .eq('id', payment_id)
      .single()

    if (payErr || !payment) return json({ error: 'Payment not found' }, 404)
    if (!payment.slip_url)   return json({ error: 'No slip uploaded for this payment' }, 400)
    if (!['verifying', 'pending_review'].includes(payment.status)) {
      return json({ error: `Payment status is '${payment.status}', cannot verify` }, 400)
    }

    // ── Call Slip2Go Verify API ───────────────────────────
    const slip2goKey = Deno.env.get('SLIP2GO_API_KEY')
    if (!slip2goKey) {
      // Dev mode: simulate verification
      console.warn('[verify-slip] SLIP2GO_API_KEY not set — using mock response')
      const mockResult = {
        matched:        true,
        amount:         payment.amount,
        sender_name:    'ทดสอบ ระบบ',
        receiver_name:  'บริษัท มาดา ทัวร์',
        ref_number:     `DEV-${Date.now()}`,
        transferred_at: new Date().toISOString(),
        confidence:     0.95,
      }
      await applyVerificationResult(supabaseAdmin, payment, mockResult, user.id)
      return json(mockResult)
    }

    // Real Slip2Go API call
    // Reference: https://slip2go.com/docs/verify
    const verifyRes = await fetch('https://api.slip2go.com/v2/slip/verify', {
      method: 'POST',
      headers: {
        'Content-Type':  'application/json',
        'Authorization': `Bearer ${slip2goKey}`,
      },
      body: JSON.stringify({
        slip_url:        payment.slip_url,
        expected_amount: payment.amount,
        qr_data:         payment.qr_payload ?? undefined,
      }),
    })

    if (!verifyRes.ok) {
      const errBody = await verifyRes.text()
      throw new Error(`Slip2Go verify error ${verifyRes.status}: ${errBody}`)
    }

    const slip2goData = await verifyRes.json()

    // Map Slip2Go response to our format
    const result = {
      matched:        slip2goData.amount_matched === true && slip2goData.is_valid === true,
      amount:         slip2goData.amount         ?? null,
      sender_name:    slip2goData.sender?.name   ?? null,
      receiver_name:  slip2goData.receiver?.name ?? null,
      ref_number:     slip2goData.ref_number      ?? slip2goData.transaction_id ?? null,
      transferred_at: slip2goData.transferred_at ?? slip2goData.timestamp ?? null,
      confidence:     slip2goData.confidence      ?? (slip2goData.is_valid ? 0.9 : 0.2),
    }

    // ── Apply result → update DB ──────────────────────────
    await applyVerificationResult(supabaseAdmin, payment, result, user.id)

    return json(result)

  } catch (e: any) {
    console.error('[verify-slip]', e)
    return json({ error: e.message ?? 'Internal server error' }, 500)
  }
})

// ── Update payment + booking based on confidence ───────────
async function applyVerificationResult(
  admin: ReturnType<typeof createClient>,
  payment: { id: string; booking_id: string; amount: number },
  result: {
    matched:        boolean
    confidence:     number
    ref_number?:    string | null
    transferred_at?: string | null
  },
  verifierId: string,
) {
  const now = new Date().toISOString()
  let newPaymentStatus: string
  let newBookingStatus: string | null = null

  if (result.matched && result.confidence >= AUTO_APPROVE_THRESHOLD) {
    newPaymentStatus = 'auto_approved'
    newBookingStatus = 'confirmed'
  } else if (result.confidence >= PENDING_REVIEW_THRESHOLD) {
    newPaymentStatus = 'pending_review'  // needs manual review
  } else {
    newPaymentStatus = 'auto_rejected'
  }

  // Update payment
  const paymentUpdate: Record<string, any> = {
    status:      newPaymentStatus,
    verified_by: verifierId,
    verified_at: now,
  }

  if (newPaymentStatus === 'auto_approved') {
    paymentUpdate.paid_at = result.transferred_at ?? now
    paymentUpdate.notes   = result.ref_number
      ? `Auto-approved. Ref: ${result.ref_number}`
      : 'Auto-approved by Slip2Go'
  } else if (newPaymentStatus === 'auto_rejected') {
    paymentUpdate.reject_reason = `Auto-rejected: confidence ${Math.round(result.confidence * 100)}%`
  }

  await admin
    .from('payments')
    .update(paymentUpdate)
    .eq('id', payment.id)

  // Update booking if payment approved
  if (newBookingStatus) {
    await admin
      .from('bookings')
      .update({ status: newBookingStatus })
      .eq('id', payment.booking_id)
      .eq('status', 'pending')  // only if booking is still pending
  }
}

// ── Helper ────────────────────────────────────────────────
function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...CORS, 'Content-Type': 'application/json' },
  })
}
