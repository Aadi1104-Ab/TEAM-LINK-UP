// @ts-nocheck
import { serve } from 'https://deno.land/std@0.224.0/http/server.ts'

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
}

type EmailRequest = {
  email?: string
  otp?: string
}

serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  if (req.method !== 'POST') {
    return new Response(JSON.stringify({ error: 'Method not allowed' }), {
      status: 405,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    })
  }

  try {
    const { email, otp } = (await req.json()) as EmailRequest

    if (!email || !otp) {
      return new Response(JSON.stringify({ error: 'Missing email or otp' }), {
        status: 400,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      })
    }

    if (!email.toLowerCase().endsWith('@geu.ac.in')) {
      return new Response(JSON.stringify({ error: 'Only @geu.ac.in emails are allowed' }), {
        status: 400,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      })
    }

    const resendApiKey = Deno.env.get('RESEND_API_KEY')
    const fromEmail = Deno.env.get('FROM_EMAIL')

    if (!resendApiKey || !fromEmail) {
      return new Response(
        JSON.stringify({
          error: 'Missing RESEND_API_KEY or FROM_EMAIL secret',
          code: 'MISSING_EMAIL_CONFIG',
        }),
        {
          status: 500,
          headers: { ...corsHeaders, 'Content-Type': 'application/json' },
        }
      )
    }

    const html = `
      <div style="font-family: Arial, sans-serif; line-height: 1.5; color: #111;">
        <h2 style="margin-bottom: 8px;">GEU Email Verification</h2>
        <p>Your Linkup verification code is:</p>
        <div style="font-size: 28px; font-weight: 700; letter-spacing: 4px; margin: 12px 0;">${otp}</div>
        <p>This code expires in 10 minutes.</p>
        <p style="font-size: 12px; color: #666;">If you did not request this code, you can ignore this email.</p>
      </div>
    `

    const resendResponse = await fetch('https://api.resend.com/emails', {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${resendApiKey}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        from: fromEmail,
        to: [email],
        subject: 'Your GEU Verification Code',
        html,
      }),
    })

    const resendPayload = await resendResponse.json()

    if (!resendResponse.ok) {
      const message =
        resendPayload?.message || resendPayload?.error || 'Failed to send email via Resend'

      return new Response(
        JSON.stringify({
          error: message,
          code: 'RESEND_SEND_FAILED',
          details: resendPayload,
        }),
        {
          status: 502,
          headers: { ...corsHeaders, 'Content-Type': 'application/json' },
        }
      )
    }

    return new Response(JSON.stringify({ ok: true, id: resendPayload?.id ?? null }), {
      status: 200,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    })
  } catch (error) {
    return new Response(
      JSON.stringify({ error: error instanceof Error ? error.message : 'Unexpected error' }),
      {
        status: 500,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      }
    )
  }
})
