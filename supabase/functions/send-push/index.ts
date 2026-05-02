// ============================================================
// send-push/index.ts — ส่ง FCM Push Notification
// Marda Tour Booking System | Supabase Edge Function
//
// POST /functions/v1/send-push
// Body: {
//   template: 'review_approved' | 'booking_confirmed' | 'payment_approved' | 'trip_upcoming' | 'trip_completed'
//   user_id:   string
//   // template-specific fields:
//   trip_name?: string
//   tour_id?:   string
//   booking_id?: string
// }
//
// Env vars:
//   FCM_SERVER_KEY         — Firebase Cloud Messaging Server Key (Legacy HTTP API)
//                            หรือ FCM_SERVICE_ACCOUNT_JSON สำหรับ FCM v1 HTTP API
//   SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY (auto-injected)
// ============================================================

import { serve }        from 'https://deno.land/std@0.168.0/http/server.ts'
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

const CORS = {
  'Access-Control-Allow-Origin':  '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
}

interface PushPayload {
  template:    string
  user_id:     string
  trip_name?:  string
  tour_id?:    string
  booking_id?: string
}

interface FcmMessage {
  title: string
  body:  string
  data:  Record<string, string>
}

// ── Template builders ─────────────────────────────────────────
function buildMessage(p: PushPayload): FcmMessage {
  switch (p.template) {

    case 'review_approved':
      return {
        title: '⭐ รีวิวของคุณได้รับการเผยแพร่แล้ว!',
        body:  p.trip_name
          ? `รีวิวทริป "${p.trip_name}" ปรากฏบนเว็บไซต์ Marda Tour แล้ว ขอบคุณนะครับ 🌿`
          : 'รีวิวของคุณได้รับการอนุมัติและเผยแพร่บน Marda Tour แล้ว 🌿',
        data: {
          type:    'review_approved',
          tour_id: p.tour_id ?? '',
          screen:  '/tours/' + (p.tour_id ?? ''),
        },
      }

    case 'booking_confirmed':
      return {
        title: '🎉 การจองได้รับการยืนยันแล้ว!',
        body:  p.trip_name
          ? `ทริป "${p.trip_name}" ยืนยันเรียบร้อย เตรียมตัวให้พร้อม!`
          : 'การจองของคุณได้รับการยืนยันเรียบร้อยแล้ว',
        data: {
          type:       'booking_confirmed',
          booking_id: p.booking_id ?? '',
          screen:     '/bookings/' + (p.booking_id ?? ''),
        },
      }

    case 'payment_approved':
      return {
        title: '✅ ชำระเงินสำเร็จ! ที่นั่งยืนยันแล้ว',
        body:  p.trip_name
          ? `ยืนยันการชำระเงินทริป "${p.trip_name}" เรียบร้อย`
          : 'ที่นั่งของคุณได้รับการยืนยันแล้ว',
        data: {
          type:       'payment_approved',
          booking_id: p.booking_id ?? '',
          screen:     '/bookings/' + (p.booking_id ?? ''),
        },
      }

    case 'trip_upcoming':
      return {
        title: '🎒 พรุ่งนี้ออกเดินทางแล้ว!',
        body:  p.trip_name
          ? `ทริป "${p.trip_name}" เริ่มพรุ่งนี้ เตรียมตัวให้พร้อมนะครับ`
          : 'เตรียมตัวให้พร้อม ทริปของคุณเริ่มพรุ่งนี้แล้ว!',
        data: {
          type:       'trip_upcoming',
          booking_id: p.booking_id ?? '',
          screen:     '/bookings/' + (p.booking_id ?? ''),
        },
      }

    case 'trip_completed':
      return {
        title: '🌿 ทริปจบแล้ว ขอบคุณที่มากับเรา!',
        body:  p.trip_name
          ? `หวังว่าทริป "${p.trip_name}" จะประทับใจ เขียนรีวิวให้เราด้วยนะ ⭐`
          : 'ทริปของคุณเสร็จสิ้นแล้ว แบ่งปันประสบการณ์ให้เพื่อนๆ ด้วยนะครับ ⭐',
        data: {
          type:       'trip_completed',
          booking_id: p.booking_id ?? '',
          screen:     '/bookings/' + (p.booking_id ?? ''),
        },
      }

    default:
      return {
        title: '📣 แจ้งเตือนจาก Marda Tour',
        body:  'มีข้อมูลใหม่สำหรับคุณ',
        data:  { type: p.template },
      }
  }
}

serve(async (req) => {
  if (req.method === 'OPTIONS') return json('ok', 200)

  try {
    const supabaseAdmin = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
    )

    // ── Auth check ─────────────────────────────────────────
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

    // ── Parse body ─────────────────────────────────────────
    const payload = await req.json() as PushPayload
    const { template, user_id } = payload

    if (!template) return json({ error: 'template required' }, 400)
    if (!user_id)  return json({ error: 'user_id required' }, 400)

    // ── Get FCM token from profiles ─────────────────────────
    const { data: profile } = await supabaseAdmin
      .from('profiles')
      .select('fcm_token')
      .eq('id', user_id)
      .maybeSingle()

    if (!profile?.fcm_token) {
      console.log('[send-push] No FCM token for user', user_id, '— skipping')
      return json({ sent: false, reason: 'no_fcm_token' })
    }

    const fcmKey = Deno.env.get('FCM_SERVER_KEY')
    if (!fcmKey) {
      console.warn('[send-push] FCM_SERVER_KEY not set — skipping (dev mode)')
      const msg = buildMessage(payload)
      console.log('[send-push] Would send:', msg.title)
      return json({ sent: false, dev: true, ...msg })
    }

    // ── Build FCM message ───────────────────────────────────
    const msg = buildMessage(payload)

    const fcmBody = {
      to: profile.fcm_token,
      notification: {
        title: msg.title,
        body:  msg.body,
        sound: 'default',
      },
      data: {
        ...msg.data,
        click_action: 'FLUTTER_NOTIFICATION_CLICK',
      },
      android: {
        priority: 'high',
        notification: {
          channel_id:    'marda_default',
          click_action:  'FLUTTER_NOTIFICATION_CLICK',
          color:         '#2D7D46',
          icon:          'ic_notification',
        },
      },
      apns: {
        payload: {
          aps: {
            badge: 1,
            sound: 'default',
          },
        },
      },
    }

    const fcmRes = await fetch('https://fcm.googleapis.com/fcm/send', {
      method:  'POST',
      headers: {
        'Authorization': `key=${fcmKey}`,
        'Content-Type':  'application/json',
      },
      body: JSON.stringify(fcmBody),
    })

    if (!fcmRes.ok) {
      const errBody = await fcmRes.text()
      throw new Error(`FCM error ${fcmRes.status}: ${errBody}`)
    }

    const fcmData = await fcmRes.json()

    if (fcmData.failure > 0) {
      // Token หมดอายุ → ลบออกจาก profiles
      const result = fcmData.results?.[0]
      if (result?.error === 'NotRegistered' || result?.error === 'InvalidRegistration') {
        await supabaseAdmin
          .from('profiles')
          .update({ fcm_token: null })
          .eq('id', user_id)
        console.log('[send-push] Removed stale FCM token for user', user_id)
      }
      return json({ sent: false, fcm_error: result?.error })
    }

    console.log('[send-push] Sent', template, 'to user', user_id)
    return json({ sent: true, template, message_id: fcmData.results?.[0]?.message_id })

  } catch (e: any) {
    console.error('[send-push]', e)
    return json({ error: e.message ?? 'Internal server error' }, 500)
  }
})

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...CORS, 'Content-Type': 'application/json' },
  })
}
