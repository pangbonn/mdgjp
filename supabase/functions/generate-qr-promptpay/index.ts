// ============================================================
// generate-qr-promptpay/index.ts — สร้าง QR PromptPay
// Sales Module | Supabase Edge Function
//
// POST /functions/v1/generate-qr-promptpay
// Body: { payment_id: string }
//
// Env vars needed:
//   PROMPTPAY_ID        — เลข PromptPay (เบอร์โทร / เลขบัตรประชาชน)
//   SLIP2GO_API_KEY     — API Key จาก Slip2Go (สำหรับ QR generation)
//   SUPABASE_URL        — (auto-injected by Supabase)
//   SUPABASE_SERVICE_ROLE_KEY — (auto-injected)
//
// Returns:
//   { qr_payload: string, qr_image_url: string, expires_at: string }
// ============================================================

import { serve }        from 'https://deno.land/std@0.168.0/http/server.ts'
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

const CORS = {
  'Access-Control-Allow-Origin':  '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
}

serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: CORS })

  try {
    // ── Auth: verify JWT + get calling user ───────────────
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

    // ── Permission check ──────────────────────────────────
    const { data: hasPerm } = await supabaseAdmin.rpc('has_permission', {
      p_user_id:  user.id,
      p_resource: 'sales',
      p_action:   'create',
    })
    if (!hasPerm) return json({ error: 'Forbidden: sales.create required' }, 403)

    // ── Parse body ────────────────────────────────────────
    const { payment_id } = await req.json()
    if (!payment_id) return json({ error: 'payment_id required' }, 400)

    // ── Fetch payment ─────────────────────────────────────
    const { data: payment, error: payErr } = await supabaseAdmin
      .from('payments')
      .select('id, amount, status, booking_id')
      .eq('id', payment_id)
      .single()

    if (payErr || !payment) return json({ error: 'Payment not found' }, 404)
    if (payment.status !== 'pending') return json({ error: 'Payment is not in pending status' }, 400)

    // ── Generate PromptPay QR payload (EMV QR standard) ──
    const promptPayId = Deno.env.get('PROMPTPAY_ID') ?? ''
    const amount      = payment.amount

    // Format: use Slip2Go API or generate EMV QR directly
    // Option A: Slip2Go QR generation API
    const slip2goKey = Deno.env.get('SLIP2GO_API_KEY')

    let qrPayload:  string
    let qrImageUrl: string

    if (slip2goKey) {
      // Call Slip2Go QR generation endpoint
      const slip2goRes = await fetch('https://api.slip2go.com/v2/qr/generate', {
        method: 'POST',
        headers: {
          'Content-Type':  'application/json',
          'Authorization': `Bearer ${slip2goKey}`,
        },
        body: JSON.stringify({
          promptpay_id: promptPayId,
          amount:       amount,
          ref:          payment_id.slice(-8).toUpperCase(),
        }),
      })

      if (!slip2goRes.ok) {
        const errBody = await slip2goRes.text()
        throw new Error(`Slip2Go QR error: ${errBody}`)
      }

      const slip2goData = await slip2goRes.json()
      qrPayload  = slip2goData.qr_string
      qrImageUrl = slip2goData.qr_image   // base64 data URL or hosted URL
    } else {
      // Option B: Generate EMV PromptPay QR locally (without Slip2Go)
      qrPayload  = buildPromptPayPayload(promptPayId, amount)
      qrImageUrl = `https://promptpay.io/${promptPayId}/${amount}.png`  // public QR service
    }

    // ── Set expiry (2 hours from now) ─────────────────────
    const expiresAt = new Date(Date.now() + 2 * 60 * 60 * 1000).toISOString()

    // ── Persist QR payload to payment record ─────────────
    await supabaseAdmin
      .from('payments')
      .update({
        qr_payload:   qrPayload,
        qr_expires_at: expiresAt,
      })
      .eq('id', payment_id)

    return json({ qr_payload: qrPayload, qr_image_url: qrImageUrl, expires_at: expiresAt })

  } catch (e: any) {
    console.error('[generate-qr-promptpay]', e)
    return json({ error: e.message ?? 'Internal server error' }, 500)
  }
})

// ── EMV PromptPay QR builder (simplified) ─────────────────
// Full spec: https://www.bot.or.th/Thai/PaymentSystems/StandardPS/Documents/EMVCo_QR_Spec_v1.0.pdf
function buildPromptPayPayload(promptPayId: string, amount: number): string {
  const id = promptPayId.replace(/[^0-9]/g, '')

  // Determine ID type: 10 digits = phone, 13 = citizen ID
  const idType = id.length === 10
    ? '0001'   // Phone number
    : id.length === 13
      ? '0002'  // Citizen ID / Tax ID
      : '0001'

  // Normalize phone: 066xxxxxxx → 0066xxxxxxx
  const normalizedId = id.length === 10 ? `0066${id.slice(1)}` : id

  const aid  = tlv('00', 'A000000677010111')          // PromptPay AID
  const idTLV = tlv(idType, normalizedId)
  const merchant = tlv('29', aid + idTLV)

  const amountStr = amount.toFixed(2)
  const amountTLV = tlv('54', amountStr)

  const payload = [
    tlv('00', '01'),        // Payload format indicator
    tlv('01', '12'),        // Point of initiation: static=11, dynamic=12
    merchant,
    tlv('52', '0000'),      // Merchant category code
    tlv('53', '764'),       // Currency: THB = 764
    amountTLV,
    tlv('58', 'TH'),        // Country code
    tlv('59', 'NA'),        // Merchant name
    tlv('60', 'Bangkok'),   // Merchant city
  ].join('')

  // CRC16 checksum
  const withCRC = payload + '6304'
  const crc = crc16(withCRC).toString(16).toUpperCase().padStart(4, '0')
  return withCRC + crc
}

function tlv(tag: string, value: string): string {
  const len = value.length.toString().padStart(2, '0')
  return `${tag}${len}${value}`
}

function crc16(data: string): number {
  let crc = 0xFFFF
  for (let i = 0; i < data.length; i++) {
    crc ^= data.charCodeAt(i) << 8
    for (let j = 0; j < 8; j++) {
      if (crc & 0x8000) crc = (crc << 1) ^ 0x1021
      else crc <<= 1
    }
  }
  return crc & 0xFFFF
}

// ── Helpers ────────────────────────────────────────────────
function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...CORS, 'Content-Type': 'application/json' },
  })
}
