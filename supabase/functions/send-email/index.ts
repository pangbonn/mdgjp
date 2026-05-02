// ============================================================
// send-email/index.ts — ส่งอีเมลแจ้งเตือน (Resend API)
// Marda Tour Booking System | Supabase Edge Function
//
// POST /functions/v1/send-email
// Body: {
//   template: 'booking_confirmed' | 'slip_received' | 'payment_approved' | 'payment_rejected'
//            | 'ticket_confirmed' | 'booking_cancelled' | 'slip_invalid'
//            | 'review_invitation' | 'review_approved'
//   booking_id?: string
//   payment_id?: string
//   review_id?:  string
//   user_id?:    string
// }
//
// Env vars:
//   RESEND_API_KEY     — API Key จาก resend.com
//   EMAIL_FROM         — ที่อยู่ผู้ส่ง เช่น "Marda Tour <noreply@mardatour.com>"
//   APP_URL            — URL หน้า client เช่น "https://mardatour.com"
//   SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY, SUPABASE_ANON_KEY (auto-injected)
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
    const supabaseAdmin = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
    )

    // ── Auth: accept service_role key OR user JWT with sufficient perm ──
    const authHeader = req.headers.get('Authorization') ?? ''
    const token      = authHeader.replace('Bearer ', '')
    const isServiceRole = token === Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')

    if (!isServiceRole) {
      const supabaseAnon = createClient(
        Deno.env.get('SUPABASE_URL')!,
        Deno.env.get('SUPABASE_ANON_KEY')!,
        { global: { headers: { Authorization: authHeader } } },
      )
      const { data: { user } } = await supabaseAnon.auth.getUser()
      if (!user) return json({ error: 'Unauthorized' }, 401)
    }

    // ── Parse body ────────────────────────────────────────────
    const body = await req.json()
    const { template, booking_id, payment_id, review_id, user_id } = body as {
      template:    string
      booking_id?: string
      payment_id?: string
      review_id?:  string
      user_id?:    string
    }

    if (!template) return json({ error: 'template required' }, 400)

    // ── Build email data ──────────────────────────────────────
    let to:      string
    let subject: string
    let html:    string

    if (template === 'booking_confirmed') {
      if (!booking_id) return json({ error: 'booking_id required' }, 400)

      const { data: b } = await supabaseAdmin
        .from('bookings')
        .select(`
          id, booking_code, status, total_price, num_adults, num_children, num_infants,
          packages(name, departure_date, return_date, tours(title_th, location)),
          travelers(first_name_th, last_name_th, age_type)
        `)
        .eq('id', booking_id)
        .single()

      if (!b) return json({ error: 'Booking not found' }, 404)

      // Get user email from auth.users
      const { data: bUser } = await supabaseAdmin
        .from('bookings')
        .select('user_id')
        .eq('id', booking_id)
        .single()

      if (!bUser?.user_id) return json({ error: 'User not found' }, 404)
      const { data: { user: userRecord } } = await supabaseAdmin.auth.admin.getUserById(bUser.user_id)
      if (!userRecord?.email) return json({ error: 'User email not found' }, 404)

      to      = userRecord.email
      subject = `ยืนยันการจอง #${b.booking_code} — Marda Tour 🎉`
      html    = buildBookingConfirmedEmail(b)

    } else if (template === 'slip_received') {
      if (!payment_id) return json({ error: 'payment_id required' }, 400)

      const { data: p, error: pErr } = await supabaseAdmin
        .from('payments')
        .select('id, amount, booking_id, bookings(booking_code, user_id, packages(tours(title_th)))')
        .eq('id', payment_id)
        .single()

      if (pErr || !p) return json({ error: 'Payment not found' }, 404)

      const userId = (p.bookings as any)?.user_id
      if (!userId) return json({ error: 'User not found' }, 404)
      const { data: { user: userRecord } } = await supabaseAdmin.auth.admin.getUserById(userId)
      if (!userRecord?.email) return json({ error: 'User email not found' }, 404)

      to      = userRecord.email
      subject = `ได้รับสลิปแล้ว กำลังตรวจสอบ — #${(p.bookings as any)?.booking_code}`
      html    = buildSlipReceivedEmail(p)

    } else if (template === 'payment_approved') {
      if (!payment_id) return json({ error: 'payment_id required' }, 400)

      const { data: p, error: pErr } = await supabaseAdmin
        .from('payments')
        .select(`
          id, amount,
          bookings(id, booking_code, user_id, packages(name, departure_date, return_date, tours(title_th)))
        `)
        .eq('id', payment_id)
        .single()

      if (pErr || !p) return json({ error: 'Payment not found' }, 404)

      const booking = (p.bookings as any)
      const { data: { user: userRecord } } = await supabaseAdmin.auth.admin.getUserById(booking?.user_id)
      if (!userRecord?.email) return json({ error: 'User email not found' }, 404)

      to      = userRecord.email
      subject = `การชำระเงินสำเร็จ! ยืนยันที่นั่งเรียบร้อย ✅ — #${booking?.booking_code}`
      html    = buildPaymentApprovedEmail(p)

    } else if (template === 'payment_rejected') {
      if (!payment_id) return json({ error: 'payment_id required' }, 400)

      const { data: p, error: pErr } = await supabaseAdmin
        .from('payments')
        .select(`
          id, amount, rejection_reason,
          bookings(id, booking_code, user_id, packages(tours(title_th)))
        `)
        .eq('id', payment_id)
        .single()

      if (pErr || !p) return json({ error: 'Payment not found' }, 404)

      const booking = (p.bookings as any)
      const { data: { user: userRecord } } = await supabaseAdmin.auth.admin.getUserById(booking?.user_id)
      if (!userRecord?.email) return json({ error: 'User email not found' }, 404)

      to      = userRecord.email
      subject = `แจ้งเตือน: ไม่สามารถยืนยันการชำระเงินได้ — #${booking?.booking_code}`
      html    = buildPaymentRejectedEmail(p)

    } else if (template === 'ticket_confirmed') {
      // ออกตั๋ว — เมื่อ booking.status → confirmed
      if (!booking_id) return json({ error: 'booking_id required' }, 400)

      const { data: b, error: bErr } = await supabaseAdmin
        .from('bookings')
        .select(`
          id, booking_code, total_price, num_adults, num_children, num_infants, user_id,
          packages(name, departure_date, return_date, tours(title_th, location)),
          travelers(first_name_th, last_name_th, nickname, age_type)
        `)
        .eq('id', booking_id)
        .single()

      if (bErr || !b) return json({ error: 'Booking not found' }, 404)

      const { data: { user: userRecord } } = await supabaseAdmin.auth.admin.getUserById((b as any).user_id)
      if (!userRecord?.email) return json({ error: 'User email not found' }, 404)

      const bk = b as any
      to      = userRecord.email
      subject = `🎟️ ตั๋วออกแล้ว! ยืนยันการเดินทาง #${bk.booking_code} — Marda Tour`
      html    = buildTicketConfirmedEmail(bk)

    } else if (template === 'booking_cancelled') {
      // ยกเลิกการจอง — เมื่อ booking.status → cancelled
      if (!booking_id) return json({ error: 'booking_id required' }, 400)

      const { data: b, error: bErr } = await supabaseAdmin
        .from('bookings')
        .select(`
          id, booking_code, total_price, user_id, notes,
          packages(name, departure_date, tours(title_th))
        `)
        .eq('id', booking_id)
        .single()

      if (bErr || !b) return json({ error: 'Booking not found' }, 404)

      const { data: { user: userRecord } } = await supabaseAdmin.auth.admin.getUserById((b as any).user_id)
      if (!userRecord?.email) return json({ error: 'User email not found' }, 404)

      const bk = b as any
      to      = userRecord.email
      subject = `แจ้งยกเลิกการจอง #${bk.booking_code} — Marda Tour`
      html    = buildBookingCancelledEmail(bk)

    } else if (template === 'slip_invalid') {
      // สลิปผิด — staff ปฏิเสธเพราะสลิปไม่ถูกต้อง
      if (!payment_id) return json({ error: 'payment_id required' }, 400)

      const { data: p, error: pErr } = await supabaseAdmin
        .from('payments')
        .select(`
          id, amount, rejection_reason,
          bookings(id, booking_code, user_id, packages(tours(title_th)))
        `)
        .eq('id', payment_id)
        .single()

      if (pErr || !p) return json({ error: 'Payment not found' }, 404)

      const booking = (p.bookings as any)
      const { data: { user: userRecord } } = await supabaseAdmin.auth.admin.getUserById(booking?.user_id)
      if (!userRecord?.email) return json({ error: 'User email not found' }, 404)

      to      = userRecord.email
      subject = `⚠️ สลิปไม่ถูกต้อง กรุณาอัปโหลดใหม่ — #${booking?.booking_code}`
      html    = buildSlipInvalidEmail(p)

    } else if (template === 'review_invitation') {
      // เชิญรีวิวหลังทริปจบ — ส่ง link ที่มี review_token
      if (!booking_id) return json({ error: 'booking_id required' }, 400)

      const { data: b, error: bErr } = await supabaseAdmin
        .from('bookings')
        .select(`
          id, booking_code, user_id,
          packages(name, departure_date, tours(title_th))
        `)
        .eq('id', booking_id)
        .single()

      if (bErr || !b) return json({ error: 'Booking not found' }, 404)

      const { data: { user: userRecord } } = await supabaseAdmin.auth.admin.getUserById((b as any).user_id)
      if (!userRecord?.email) return json({ error: 'User email not found' }, 404)

      // ดึง review_token
      const { data: review } = await supabaseAdmin
        .from('reviews')
        .select('review_token')
        .eq('booking_id', booking_id)
        .single()

      if (!review?.review_token) return json({ error: 'Review token not found' }, 404)

      const bk = b as any
      to      = userRecord.email
      subject = `⭐ แบ่งปันประสบการณ์ทริป "${bk.packages?.tours?.title_th ?? bk.packages?.name}" — Marda Tour`
      html    = buildReviewInvitationEmail(bk, review.review_token)

    } else if (template === 'review_approved') {
      // แจ้งลูกค้าว่ารีวิวผ่านการอนุมัติและแสดงบนเว็บแล้ว
      if (!review_id) return json({ error: 'review_id required' }, 400)
      if (!user_id)   return json({ error: 'user_id required' }, 400)

      const { data: rv, error: rvErr } = await supabaseAdmin
        .from('reviews')
        .select('id, name, trip_name, body, rating, tour_id')
        .eq('id', review_id)
        .single()

      if (rvErr || !rv) return json({ error: 'Review not found' }, 404)

      const { data: { user: userRecord } } = await supabaseAdmin.auth.admin.getUserById(user_id)
      if (!userRecord?.email) return json({ error: 'User email not found' }, 404)

      to      = userRecord.email
      subject = `⭐ รีวิวของคุณได้รับการเผยแพร่แล้ว — Marda Tour`
      html    = buildReviewApprovedEmail(rv as any)

    } else {
      return json({ error: `Unknown template: ${template}` }, 400)
    }

    // ── Send via Resend ───────────────────────────────────────
    const resendKey = Deno.env.get('RESEND_API_KEY')
    if (!resendKey) {
      console.warn('[send-email] RESEND_API_KEY not set — skipping send (dev mode)')
      console.log('[send-email] Would send to:', to, 'subject:', subject)
      return json({ sent: false, dev: true, to, subject })
    }

    const fromAddress = Deno.env.get('EMAIL_FROM') ?? 'Marda Tour <noreply@mardatour.com>'

    const sendRes = await fetch('https://api.resend.com/emails', {
      method:  'POST',
      headers: {
        'Authorization': `Bearer ${resendKey}`,
        'Content-Type':  'application/json',
      },
      body: JSON.stringify({ from: fromAddress, to: [to], subject, html }),
    })

    if (!sendRes.ok) {
      const errBody = await sendRes.text()
      throw new Error(`Resend error ${sendRes.status}: ${errBody}`)
    }

    const sendData = await sendRes.json()
    console.log('[send-email] Sent', template, 'to', to, '→', sendData.id)
    return json({ sent: true, id: sendData.id, to, subject })

  } catch (e: any) {
    console.error('[send-email]', e)
    return json({ error: e.message ?? 'Internal server error' }, 500)
  }
})

// ════════════════════════════════════════════════════════════
// Email template builders
// ════════════════════════════════════════════════════════════

const APP_URL = () => Deno.env.get('APP_URL') ?? 'https://mardatour.com'

function header(title: string) {
  return `
    <div style="background:linear-gradient(135deg,#1B4332,#2D6A4F);border-radius:16px 16px 0 0;padding:32px 24px;text-align:center;">
      <p style="color:rgba(255,255,255,.6);margin:0 0 4px;font-size:12px;letter-spacing:2px;text-transform:uppercase;">Marda Tour</p>
      <h1 style="color:white;margin:0;font-size:22px;font-weight:800;">${title}</h1>
    </div>`
}

function footer() {
  return `
    <div style="text-align:center;padding:24px;color:#94a3b8;font-size:12px;">
      <p style="margin:0;">Marda Tour — บริษัท มาดา ทัวร์ จำกัด</p>
      <p style="margin:4px 0 0;">หากมีข้อสงสัย ติดต่อเราได้ที่ <a href="mailto:info@mardatour.com" style="color:#2D6A4F;">info@mardatour.com</a></p>
    </div>`
}

function wrap(headerHtml: string, bodyHtml: string) {
  return `<!DOCTYPE html><html><head><meta charset="utf-8">
    <meta name="viewport" content="width=device-width,initial-scale=1">
  </head>
  <body style="font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',sans-serif;background:#f1f5f9;margin:0;padding:20px 0;">
    <div style="max-width:600px;margin:0 auto;padding:0 16px;">
      ${headerHtml}
      <div style="background:white;padding:32px 24px;border-radius:0 0 16px 16px;box-shadow:0 4px 24px rgba(0,0,0,.06);">
        ${bodyHtml}
      </div>
      ${footer()}
    </div>
  </body></html>`
}

function infoRow(label: string, value: string) {
  return `<tr>
    <td style="color:#64748b;padding:7px 0;font-size:13px;width:42%;vertical-align:top;">${label}</td>
    <td style="color:#1e293b;font-weight:600;padding:7px 0;font-size:13px;">${value}</td>
  </tr>`
}

function infoTable(rows: string) {
  return `<table style="width:100%;border-collapse:collapse;background:#f8fafc;border-radius:12px;padding:16px;display:table;margin-bottom:24px;">
    <tbody>${rows}</tbody>
  </table>`
}

function ctaButton(text: string, url: string) {
  return `<div style="text-align:center;margin:24px 0;">
    <a href="${url}" style="background:#1B4332;color:white;padding:14px 32px;text-decoration:none;border-radius:10px;font-weight:700;font-size:15px;display:inline-block;">${text}</a>
  </div>`
}

function thaiDate(d: string) {
  if (!d) return '—'
  const months = ['ม.ค.','ก.พ.','มี.ค.','เม.ย.','พ.ค.','มิ.ย.','ก.ค.','ส.ค.','ก.ย.','ต.ค.','พ.ย.','ธ.ค.']
  const dt = new Date(d)
  return `${dt.getDate()} ${months[dt.getMonth()]} ${dt.getFullYear() + 543}`
}

function formatTHB(n: number) {
  return `฿${Number(n).toLocaleString('th-TH', { minimumFractionDigits: 0 })}`
}

// ── Template 1: Booking Confirmed ────────────────────────────
function buildBookingConfirmedEmail(b: any) {
  const pkg  = b.packages
  const tour = pkg?.tours
  const numPax = (b.num_adults ?? 0) + (b.num_children ?? 0) + (b.num_infants ?? 0)

  const travelersHtml = (b.travelers ?? []).slice(0, 5).map((t: any, i: number) =>
    `<li style="padding:4px 0;font-size:13px;color:#334155;">${i+1}. ${t.first_name_th} ${t.last_name_th} (${t.age_type === 'adult' ? 'ผู้ใหญ่' : t.age_type === 'child' ? 'เด็ก' : 'ทารก'})</li>`
  ).join('')

  const body = `
    <h2 style="color:#1B4332;margin:0 0 6px;font-size:20px;">ยืนยันการจองสำเร็จ! 🎉</h2>
    <p style="color:#64748b;margin:0 0 24px;font-size:14px;line-height:1.6;">ขอบคุณที่เลือกเดินทางกับ Marda Tour<br>เราได้รับการจองของคุณแล้ว กรุณาชำระเงินเพื่อยืนยันที่นั่ง</p>

    ${infoTable(`
      ${infoRow('รหัสการจอง', `<span style="font-family:monospace;font-size:16px;color:#1B4332;">#${b.booking_code}</span>`)}
      ${infoRow('ทัวร์', tour?.title_th ?? '—')}
      ${infoRow('แพ็คเกจ', pkg?.name ?? '—')}
      ${infoRow('วันออกเดินทาง', thaiDate(pkg?.departure_date))}
      ${infoRow('วันกลับ', thaiDate(pkg?.return_date))}
      ${infoRow('จำนวนผู้เดินทาง', `${numPax} คน`)}
      ${infoRow('ยอดรวมทั้งหมด', `<span style="font-size:16px;color:#1B4332;font-weight:800;">${formatTHB(b.total_price)}</span>`)}
    `)}

    ${travelersHtml ? `
      <p style="font-size:13px;font-weight:700;color:#64748b;margin:0 0 8px;text-transform:uppercase;letter-spacing:.5px;">รายชื่อผู้เดินทาง</p>
      <ul style="margin:0 0 24px;padding-left:0;list-style:none;">${travelersHtml}</ul>
    ` : ''}

    <div style="background:#fef3c7;border:1px solid #fde68a;border-radius:10px;padding:14px 16px;margin-bottom:24px;">
      <p style="margin:0;font-size:13px;color:#92400e;font-weight:600;">⏰ กรุณาชำระมัดจำภายในเวลาที่กำหนด เพื่อรักษาสิทธิ์การจองของคุณ</p>
    </div>

    ${ctaButton('ชำระเงินเพื่อยืนยันที่นั่ง →', `${APP_URL()}/payment/${b.id}`)}

    <p style="color:#94a3b8;font-size:12px;text-align:center;margin:0;">สามารถดูรายละเอียดการจองได้ที่ <a href="${APP_URL()}/account/bookings" style="color:#2D6A4F;">ประวัติการจอง</a></p>
  `
  return wrap(header('ยืนยันการจอง'), body)
}

// ── Template 2: Slip Received ─────────────────────────────────
function buildSlipReceivedEmail(p: any) {
  const booking = p.bookings as any
  const tour    = booking?.packages?.tours

  const body = `
    <h2 style="color:#1e40af;margin:0 0 6px;font-size:20px;">ได้รับสลิปของคุณแล้ว 📄</h2>
    <p style="color:#64748b;margin:0 0 24px;font-size:14px;line-height:1.6;">เราได้รับหลักฐานการชำระเงินของคุณแล้ว และกำลังดำเนินการตรวจสอบ<br>จะแจ้งผลให้ทราบโดยเร็วที่สุด</p>

    ${infoTable(`
      ${infoRow('รหัสการจอง', `<span style="font-family:monospace;color:#1B4332;">#${booking?.booking_code ?? '—'}</span>`)}
      ${infoRow('ทัวร์', tour?.title_th ?? '—')}
      ${infoRow('ยอดที่แจ้งโอน', `<span style="font-weight:800;color:#1e40af;">${formatTHB(p.amount)}</span>`)}
      ${infoRow('สถานะ', '<span style="background:#dbeafe;color:#1e40af;padding:2px 10px;border-radius:20px;font-size:12px;font-weight:700;">กำลังตรวจสอบ</span>')}
    `)}

    <div style="background:#eff6ff;border:1px solid #bfdbfe;border-radius:10px;padding:14px 16px;margin-bottom:24px;">
      <p style="margin:0;font-size:13px;color:#1e40af;line-height:1.6;">ทีมงานจะตรวจสอบสลิปและยืนยันการชำระเงินภายใน <strong>1-2 ชั่วโมง</strong><br>หากมีปัญหาหรือข้อสงสัย สามารถติดต่อเราได้ทันที</p>
    </div>

    ${ctaButton('ดูสถานะการจอง', `${APP_URL()}/account/bookings`)}
  `
  return wrap(header('รับสลิปเรียบร้อย'), body)
}

// ── Template 3: Payment Approved ─────────────────────────────
function buildPaymentApprovedEmail(p: any) {
  const booking = p.bookings as any
  const pkg     = booking?.packages
  const tour    = pkg?.tours

  const body = `
    <h2 style="color:#166534;margin:0 0 6px;font-size:20px;">การชำระเงินสำเร็จ! ✅</h2>
    <p style="color:#64748b;margin:0 0 24px;font-size:14px;line-height:1.6;">ยืนยันการชำระเงินเรียบร้อยแล้ว ที่นั่งของคุณได้รับการยืนยัน<br>พร้อมออกเดินทางแล้ว! 🎒</p>

    ${infoTable(`
      ${infoRow('รหัสการจอง', `<span style="font-family:monospace;font-size:16px;color:#1B4332;">#${booking?.booking_code ?? '—'}</span>`)}
      ${infoRow('ทัวร์', tour?.title_th ?? '—')}
      ${infoRow('วันออกเดินทาง', thaiDate(pkg?.departure_date))}
      ${infoRow('วันกลับ', thaiDate(pkg?.return_date))}
      ${infoRow('ยอดที่ชำระ', `<span style="font-weight:800;color:#166534;">${formatTHB(p.amount)}</span>`)}
      ${infoRow('สถานะ', '<span style="background:#dcfce7;color:#166534;padding:2px 10px;border-radius:20px;font-size:12px;font-weight:700;">ยืนยันแล้ว</span>')}
    `)}

    <div style="background:#f0fdf4;border:1px solid #bbf7d0;border-radius:10px;padding:14px 16px;margin-bottom:24px;">
      <p style="margin:0;font-size:13px;color:#166534;line-height:1.6;">สามารถดูตั๋วและข้อมูลการเดินทางได้ที่แอปของเรา ในหัวข้อ <strong>ประวัติการจอง</strong></p>
    </div>

    ${ctaButton('ดูตั๋วและรายละเอียดการเดินทาง →', `${APP_URL()}/account/bookings`)}
  `
  return wrap(header('การชำระเงินสำเร็จ ✅'), body)
}

// ── Template 4: Payment Rejected ─────────────────────────────
function buildPaymentRejectedEmail(p: any) {
  const booking = p.bookings as any
  const tour    = booking?.packages?.tours

  const reasonText = (p as any).rejection_reason
    ? `<p style="margin:8px 0 0;font-size:13px;color:#991b1b;"><strong>เหตุผล:</strong> ${(p as any).rejection_reason}</p>`
    : ''

  const body = `
    <h2 style="color:#991b1b;margin:0 0 6px;font-size:20px;">ไม่สามารถยืนยันการชำระเงินได้ ❌</h2>
    <p style="color:#64748b;margin:0 0 24px;font-size:14px;line-height:1.6;">ขออภัย ทีมงานไม่สามารถยืนยันสลิปการโอนเงินของคุณได้<br>กรุณาตรวจสอบและอัปโหลดสลิปใหม่อีกครั้ง</p>

    ${infoTable(`
      ${infoRow('รหัสการจอง', `<span style="font-family:monospace;color:#1B4332;">#${booking?.booking_code ?? '—'}</span>`)}
      ${infoRow('ทัวร์', tour?.title_th ?? '—')}
      ${infoRow('ยอดที่แจ้ง', formatTHB((p as any).amount))}
      ${infoRow('สถานะ', '<span style="background:#fee2e2;color:#991b1b;padding:2px 10px;border-radius:20px;font-size:12px;font-weight:700;">ปฏิเสธ</span>')}
    `)}

    <div style="background:#fef2f2;border:1px solid #fecaca;border-radius:10px;padding:14px 16px;margin-bottom:24px;">
      <p style="margin:0;font-size:13px;color:#991b1b;font-weight:600;">สาเหตุที่พบบ่อย:</p>
      <ul style="margin:8px 0 0;padding-left:20px;font-size:13px;color:#7f1d1d;line-height:1.8;">
        <li>ยอดเงินที่โอนไม่ตรงกับยอดที่แจ้ง</li>
        <li>สลิปหมดอายุ หรือใช้สลิปซ้ำ</li>
        <li>ภาพสลิปไม่ชัดเจน / ถ่ายไม่ครบถ้วน</li>
      </ul>
      ${reasonText}
    </div>

    ${ctaButton('อัปโหลดสลิปใหม่ →', `${APP_URL()}/payment/${booking?.id ?? ''}`)}

    <p style="color:#94a3b8;font-size:12px;text-align:center;margin:0;">หากโอนเงินถูกต้องแต่ถูกปฏิเสธ กรุณาติดต่อเราที่ <a href="mailto:info@mardatour.com" style="color:#2D6A4F;">info@mardatour.com</a></p>
  `
  return wrap(header('แจ้งเตือนการชำระเงิน'), body)
}

// ── Template 5: Ticket Confirmed ─────────────────────────────
function buildTicketConfirmedEmail(b: any) {
  const pkg  = b.packages
  const tour = pkg?.tours
  const numPax = (b.num_adults ?? 0) + (b.num_children ?? 0) + (b.num_infants ?? 0)

  const travelersHtml = (b.travelers ?? []).slice(0, 8).map((t: any, i: number) => {
    const name = t.nickname ? `${t.first_name_th} (${t.nickname})` : t.first_name_th
    return `<li style="padding:4px 0;font-size:13px;color:#334155;">
      ${i+1}. ${name} ${t.last_name_th}
      <span style="color:#64748b;font-size:12px;">(${t.age_type === 'adult' ? 'ผู้ใหญ่' : t.age_type === 'child' ? 'เด็ก' : 'ทารก'})</span>
    </li>`
  }).join('')

  const body = `
    <h2 style="color:#166534;margin:0 0 6px;font-size:20px;">ตั๋วออกแล้ว! พร้อมเดินทาง 🎟️</h2>
    <p style="color:#64748b;margin:0 0 24px;font-size:14px;line-height:1.6;">การจองของคุณได้รับการยืนยันและออกตั๋วเรียบร้อยแล้ว<br>เตรียมตัวให้พร้อม แล้วพบกันในวันเดินทาง!</p>

    ${infoTable(`
      ${infoRow('รหัสการจอง', `<span style="font-family:monospace;font-size:16px;color:#1B4332;font-weight:800;">#${b.booking_code}</span>`)}
      ${infoRow('ทัวร์', tour?.title_th ?? '—')}
      ${infoRow('แพ็คเกจ', pkg?.name ?? '—')}
      ${infoRow('วันออกเดินทาง', `<span style="font-weight:800;color:#1B4332;">${thaiDate(pkg?.departure_date)}</span>`)}
      ${infoRow('วันกลับ', thaiDate(pkg?.return_date))}
      ${infoRow('จำนวนผู้เดินทาง', `${numPax} คน`)}
      ${infoRow('ยอดรวม', `<span style="font-size:15px;font-weight:800;color:#1B4332;">${formatTHB(b.total_price)}</span>`)}
    `)}

    ${travelersHtml ? `
      <p style="font-size:13px;font-weight:700;color:#64748b;margin:0 0 8px;text-transform:uppercase;letter-spacing:.5px;">รายชื่อผู้เดินทาง</p>
      <ul style="margin:0 0 24px;padding-left:0;list-style:none;">${travelersHtml}</ul>
    ` : ''}

    <div style="background:#f0fdf4;border:1px solid #bbf7d0;border-radius:10px;padding:14px 16px;margin-bottom:24px;">
      <p style="margin:0;font-size:13px;color:#166534;line-height:1.6;">
        📋 <strong>กรุณาเตรียมเอกสารให้พร้อมในวันเดินทาง</strong><br>
        บัตรประชาชน / Passport ตามที่แจ้งไว้ในการจอง
      </p>
    </div>

    ${ctaButton('ดูรายละเอียดการเดินทาง →', `${APP_URL()}/account/bookings`)}
  `
  return wrap(header('ตั๋วออกแล้ว 🎟️'), body)
}

// ── Template 6: Booking Cancelled ────────────────────────────
function buildBookingCancelledEmail(b: any) {
  const pkg  = b.packages
  const tour = pkg?.tours

  const body = `
    <h2 style="color:#991b1b;margin:0 0 6px;font-size:20px;">แจ้งยกเลิกการจอง</h2>
    <p style="color:#64748b;margin:0 0 24px;font-size:14px;line-height:1.6;">การจองของคุณได้รับการยกเลิกเรียบร้อยแล้ว<br>หากมีการชำระเงินแล้ว ทีมงานจะดำเนินการคืนเงินตามเงื่อนไข</p>

    ${infoTable(`
      ${infoRow('รหัสการจอง', `<span style="font-family:monospace;color:#1B4332;">#${b.booking_code}</span>`)}
      ${infoRow('ทัวร์', tour?.title_th ?? '—')}
      ${infoRow('แพ็คเกจ', pkg?.name ?? '—')}
      ${infoRow('วันเดินทาง', thaiDate(pkg?.departure_date))}
      ${infoRow('สถานะ', '<span style="background:#fee2e2;color:#991b1b;padding:2px 10px;border-radius:20px;font-size:12px;font-weight:700;">ยกเลิกแล้ว</span>')}
    `)}

    ${b.notes ? `
    <div style="background:#fef2f2;border:1px solid #fecaca;border-radius:10px;padding:14px 16px;margin-bottom:24px;">
      <p style="margin:0;font-size:13px;color:#991b1b;font-weight:600;">เหตุผลการยกเลิก:</p>
      <p style="margin:6px 0 0;font-size:13px;color:#7f1d1d;">${b.notes}</p>
    </div>
    ` : ''}

    <div style="background:#fafafa;border:1px solid #e2e8f0;border-radius:10px;padding:14px 16px;margin-bottom:24px;">
      <p style="margin:0;font-size:13px;color:#475569;line-height:1.6;">
        หากมีข้อสงสัยเรื่องการคืนเงิน หรือต้องการจองใหม่ ติดต่อเราได้ที่<br>
        <a href="mailto:info@mardatour.com" style="color:#1B4332;font-weight:700;">info@mardatour.com</a>
      </p>
    </div>

    ${ctaButton('จองทัวร์ใหม่ →', `${APP_URL()}/tours`)}
  `
  return wrap(header('ยกเลิกการจอง'), body)
}

// ── Template 7: Slip Invalid ──────────────────────────────────
function buildSlipInvalidEmail(p: any) {
  const booking = p.bookings as any
  const tour    = booking?.packages?.tours

  const reasonText = p.rejection_reason
    ? `<p style="margin:8px 0 0;font-size:13px;color:#92400e;"><strong>เหตุผล:</strong> ${p.rejection_reason}</p>`
    : ''

  const body = `
    <h2 style="color:#92400e;margin:0 0 6px;font-size:20px;">สลิปไม่ถูกต้อง ⚠️</h2>
    <p style="color:#64748b;margin:0 0 24px;font-size:14px;line-height:1.6;">ทีมงานตรวจสอบสลิปแล้วพบว่าไม่ถูกต้อง<br>กรุณาตรวจสอบและอัปโหลดสลิปใหม่อีกครั้ง</p>

    ${infoTable(`
      ${infoRow('รหัสการจอง', `<span style="font-family:monospace;color:#1B4332;">#${booking?.booking_code ?? '—'}</span>`)}
      ${infoRow('ทัวร์', tour?.title_th ?? '—')}
      ${infoRow('ยอดที่แจ้งโอน', formatTHB(p.amount))}
      ${infoRow('สถานะ', '<span style="background:#fef3c7;color:#92400e;padding:2px 10px;border-radius:20px;font-size:12px;font-weight:700;">สลิปไม่ถูกต้อง</span>')}
    `)}

    <div style="background:#fffbeb;border:1px solid #fde68a;border-radius:10px;padding:14px 16px;margin-bottom:24px;">
      <p style="margin:0;font-size:13px;color:#92400e;font-weight:600;">สาเหตุที่พบบ่อย:</p>
      <ul style="margin:8px 0 0;padding-left:20px;font-size:13px;color:#78350f;line-height:1.8;">
        <li>ยอดเงินที่โอนไม่ตรงกับที่แจ้ง</li>
        <li>โอนไปยังบัญชีที่ไม่ใช่ของ Marda Tour</li>
        <li>สลิปไม่ใช่ของการโอนนี้ หรือเป็นสลิปซ้ำ</li>
        <li>ภาพสลิปไม่ชัด / มองไม่เห็นข้อมูลสำคัญ</li>
      </ul>
      ${reasonText}
    </div>

    ${ctaButton('อัปโหลดสลิปใหม่ →', `${APP_URL()}/payment/${booking?.id ?? ''}`)}

    <p style="color:#94a3b8;font-size:12px;text-align:center;margin:0;">โอนถูกต้องแต่ถูกแจ้งสลิปผิด? ติดต่อ <a href="mailto:info@mardatour.com" style="color:#2D6A4F;">info@mardatour.com</a></p>
  `
  return wrap(header('แจ้งสลิปไม่ถูกต้อง ⚠️'), body)
}

// ── Template 8: Review Invitation ────────────────────────────
function buildReviewInvitationEmail(b: any, token: string) {
  const pkg  = b.packages
  const tour = pkg?.tours
  const reviewUrl = `${APP_URL()}/review/${token}`

  const body = `
    <h2 style="color:#1B4332;margin:0 0 6px;font-size:20px;">ขอบคุณที่ร่วมเดินทางกับเรา! 🌿</h2>
    <p style="color:#64748b;margin:0 0 24px;font-size:14px;line-height:1.6;">ทริปของคุณเสร็จสิ้นแล้ว หวังว่าจะมีความทรงจำดีๆ ติดกลับไปนะครับ<br>ขอเชิญแบ่งปันประสบการณ์ให้เพื่อนๆ นักท่องเที่ยวคนอื่นๆ ได้รับรู้ด้วยค่ะ</p>

    ${infoTable(`
      ${infoRow('รหัสการจอง', `<span style="font-family:monospace;color:#1B4332;">#${b.booking_code}</span>`)}
      ${infoRow('ทัวร์', tour?.title_th ?? '—')}
      ${infoRow('แพ็คเกจ', pkg?.name ?? '—')}
      ${infoRow('วันเดินทาง', thaiDate(pkg?.departure_date))}
    `)}

    <div style="background:#f0fdf4;border:1px solid #bbf7d0;border-radius:12px;padding:20px 24px;margin-bottom:24px;text-align:center;">
      <p style="margin:0 0 8px;font-size:14px;color:#166534;font-weight:600;">แบ่งปันประสบการณ์ใน 2 นาที ⭐</p>
      <p style="margin:0;font-size:13px;color:#4b5563;line-height:1.6;">รีวิวของคุณจะช่วยให้นักท่องเที่ยวท่านอื่น<br>ตัดสินใจได้ง่ายขึ้น และช่วยให้ทีมงานพัฒนาต่อไป</p>
    </div>

    ${ctaButton('เขียนรีวิวเลย →', reviewUrl)}

    <p style="color:#94a3b8;font-size:12px;text-align:center;margin:0;">ลิงก์นี้ใช้สำหรับการจอง #${b.booking_code} เท่านั้น</p>
  `
  return wrap(header('แบ่งปันประสบการณ์ของคุณ 🌿'), body)
}

// ── Template 9: Review Approved ──────────────────────────────
function buildReviewApprovedEmail(rv: any) {
  const stars = '★'.repeat(rv.rating ?? 0) + '☆'.repeat(5 - (rv.rating ?? 0))
  const tourUrl = rv.tour_id ? `${APP_URL()}/tours/${rv.tour_id}` : `${APP_URL()}/tours`

  const body = `
    <h2 style="color:#1B4332;margin:0 0 6px;font-size:20px;">รีวิวของคุณได้รับการเผยแพร่แล้ว! ⭐</h2>
    <p style="color:#64748b;margin:0 0 24px;font-size:14px;line-height:1.6;">ขอบคุณที่แบ่งปันประสบการณ์ให้กับ Marda Tour<br>รีวิวของคุณจะช่วยให้นักท่องเที่ยวท่านอื่นตัดสินใจได้ง่ายขึ้น 🌿</p>

    <div style="background:#f0fdf4;border:1px solid #bbf7d0;border-radius:16px;padding:20px 24px;margin-bottom:24px;">
      <p style="margin:0 0 6px;font-size:13px;font-weight:700;color:#64748b;text-transform:uppercase;letter-spacing:.5px;">รีวิวของคุณ</p>
      ${rv.trip_name ? `<p style="margin:0 0 8px;font-size:13px;color:#166534;font-weight:600;">🗺️ ${rv.trip_name}</p>` : ''}
      <p style="margin:0 0 8px;font-size:18px;color:#f59e0b;letter-spacing:2px;">${stars}</p>
      <p style="margin:0;font-size:14px;color:#374151;line-height:1.7;font-style:italic;">"${rv.body}"</p>
    </div>

    ${ctaButton('ดูรีวิวของคุณบนเว็บไซต์ →', tourUrl)}

    <p style="color:#94a3b8;font-size:12px;text-align:center;margin:0;">
      หากต้องการแก้ไขรีวิว กรุณาติดต่อเราที่ <a href="mailto:info@mardatour.com" style="color:#2D6A4F;">info@mardatour.com</a>
    </p>
  `
  return wrap(header('รีวิวของคุณได้รับการเผยแพร่ ⭐'), body)
}

// ── Helper ────────────────────────────────────────────────────
function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...CORS, 'Content-Type': 'application/json' },
  })
}
