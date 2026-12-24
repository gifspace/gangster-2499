/**
 * 2499 อันธพาลครองเมือง — Lightweight Telegram Bot Webhook & Alert Dispatcher (Node.js 18+)
 * Zero external dependencies. Dispatches Telegram Mini App push notifications for 4 core events:
 *   1. steal_pending_counter : โดนล้วง (จับคาหนังคาเขาภายใน 3–5 นาที)
 *   2. bidding_offer         : มีคนบิดดิ้งซื้อตัว (นับถอยหลัง 60 นาทีสู้ราคา)
 *   3. flash_hot_time        : Flash Hot-Time (ไฟดับหน้าซอย / สายตรวจพักเที่ยง / รถขายของหลุดโค้ง)
 *   4. mythic_or_tier4       : ประกาศคนได้ MYTHIC หรือขึ้น Tier 4 เจ้าพ่อระดับตำนาน
 *
 * Usage:
 *   TELEGRAM_BOT_TOKEN="123:abc" MINI_APP_URL="https://app.example.com" PORT=8787 node backend/telegram_webhook_example.js
 */

'use strict';

const http = require('node:http');

const PORT = Number(process.env.PORT || 8787);
const TELEGRAM_BOT_TOKEN = process.env.TELEGRAM_BOT_TOKEN || '';
const MINI_APP_URL = process.env.MINI_APP_URL || 'https://gangster2499.example/app';
const DRY_RUN = !TELEGRAM_BOT_TOKEN || process.env.DRY_RUN === '1';

/**
 * Build Thai alert text + Mini App deep-link button for each of the 4 core events.
 */
function buildTelegramPayload(eventType, data) {
  switch (eventType) {
    case 'steal_pending_counter': {
      const windowMin = Math.max(3, Math.min(5, Math.round((Number(data.window_sec || 300)) / 60)));
      return {
        text: [
          '🚨 *จับคาหนังคาเขา!*',
          `ไอ้ *${data.thief_name || 'หัวขโมย'}* แอบล้วงเงินคุณไป *${data.stolen_cash || 0} Cash*!`,
          `รีบเข้าซอยภายใน *${windowMin} นาที* เพื่อจับคาหนังคาเขาและยึดเงินคืนพร้อมค่าปรับ!`,
        ].join('\n'),
        buttonText: '🚓 เข้าซอยจับคาหนังคาเขาเลย!',
        startParam: `counter_${data.record_id || 'latest'}`,
      };
    }

    case 'bidding_offer': {
      const windowMin = Number(data.bidding_window_min || 60);
      return {
        text: [
          '💰 *มีคนยื่นบิดดิ้งซื้อตัวข้ามซอย!*',
          `*${data.bidder_name || 'หัวหน้าซอยคู่แข่ง'}* (${data.bidder_soi || 'ซอยอื่น'}) ยื่น *${data.bid_cash || 0} Cash + ${data.bid_gems || 0} Gems* ขอซื้อตัว *${data.target_name || 'ลูกพี่ของคุณ'}*!`,
          `ซอยเดิมเหลือเวลา *${windowMin} นาที* ในการกดสู้ราคาเพื่อรั้งตัว!`,
        ].join('\n'),
        buttonText: '🔥 เปิดตลาดประมูลสู้ราคา!',
        startParam: `bid_${data.auction_id || 'latest'}`,
      };
    }

    case 'flash_hot_time': {
      return {
        text: [
          `⚡ *FLASH HOT-TIME: ${data.event_name || 'ไฟดับหน้าซอย'}!*`,
          `${data.effect_summary || 'โบนัสพิเศษเริ่มแล้ว 15 นาที รีบเข้าซอยด่วน!'}`,
        ].join('\n'),
        buttonText: '⚡ ลุยซอยช่วง Hot-Time!',
        startParam: `hottime_${data.event_id || 'now'}`,
      };
    }

    case 'mythic_or_tier4': {
      const isTier4 = data.milestone === 'tier4';
      return {
        text: isTier4
          ? [
              '👑 *ประกาศทั้งพระนคร: กำเนิดเจ้าพ่อ Tier 4!*',
              `*${data.player_name || 'นักเลง'}* (${data.soi_id || 'ซอย 1'}) ก้าวขึ้น *ขั้น 4 เจ้าพ่อระดับตำนาน* เปิดออร่าทองคำทั่วซอย!`,
            ].join('\n')
          : [
              '✨ *ประกาศดรอปตำนานลับ MYTHIC!*',
              `*${data.player_name || 'นักเลง'}* (${data.soi_id || 'ซอย 1'}) ล้วงติดไอเทม *[MYTHIC] ${data.item_name || 'ของตำนานพระนคร'}*!`,
            ].join('\n'),
        buttonText: '👀 เข้าไปดูในแชตซอย!',
        startParam: 'tab_social_chat',
      };
    }

    default:
      return null;
  }
}

async function sendTelegramAlert(chatId, eventType, data) {
  const built = buildTelegramPayload(eventType, data || {});
  if (!built) {
    return { ok: false, error: `unsupported_event: ${eventType}` };
  }

  const body = {
    chat_id: chatId,
    text: built.text,
    parse_mode: 'Markdown',
    reply_markup: {
      inline_keyboard: [
        [
          {
            text: built.buttonText,
            web_app: { url: `${MINI_APP_URL}?startapp=${encodeURIComponent(built.startParam)}` },
          },
        ],
      ],
    },
  };

  if (DRY_RUN) {
    console.log('[DRY_RUN] Telegram sendMessage payload:', JSON.stringify(body, null, 2));
    return { ok: true, dry_run: true, payload: body };
  }

  const res = await fetch(`https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}/sendMessage`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(body),
  });
  const json = await res.json();
  return { ok: res.ok && Boolean(json.ok), telegram: json };
}

function readJsonBody(req) {
  return new Promise((resolve, reject) => {
    let raw = '';
    req.on('data', (chunk) => {
      raw += chunk;
      if (raw.length > 1024 * 1024) {
        reject(new Error('payload_too_large'));
      }
    });
    req.on('end', () => {
      try {
        resolve(raw ? JSON.parse(raw) : {});
      } catch (err) {
        reject(err);
      }
    });
    req.on('error', reject);
  });
}

const server = http.createServer(async (req, res) => {
  res.setHeader('Content-Type', 'application/json; charset=utf-8');
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Methods', 'GET, POST, OPTIONS');
  res.setHeader('Access-Control-Allow-Headers', 'Content-Type, Authorization');

  if (req.method === 'OPTIONS') {
    res.writeHead(204);
    res.end();
    return;
  }

  if (req.method === 'GET' && req.url === '/health') {
    res.writeHead(200);
    res.end(JSON.stringify({ ok: true, service: 'gangster2499-telegram-webhook', dry_run: DRY_RUN }));
    return;
  }

  if (req.method === 'POST' && req.url === '/webhook/notify') {
    try {
      const payload = await readJsonBody(req);
      const result = await sendTelegramAlert(payload.chat_id, payload.event_type, payload.data);
      res.writeHead(result.ok ? 200 : 400);
      res.end(JSON.stringify(result));
    } catch (err) {
      res.writeHead(400);
      res.end(JSON.stringify({ ok: false, error: err.message }));
    }
    return;
  }

  // Day 7 Shop Endpoints: Telegram Stars Invoice & PromptPay Checkout + Receipt Verification
  if (req.method === 'POST' && req.url === '/shop/create-invoice') {
    try {
      const payload = await readJsonBody(req);
      const nowTs = Math.floor(Date.now() / 1000);
      const productId = String(payload.product_id || 'unknown');
      const paymentMethod = String(payload.payment_method || 'telegram_stars');
      const invoiceId = `inv_${productId}_${nowTs}_${Math.floor(Math.random() * 900 + 100)}`;
      const isStars = paymentMethod === 'telegram_stars';
      res.writeHead(200);
      res.end(JSON.stringify({
        ok: true,
        dry_run: DRY_RUN,
        invoice_id: invoiceId,
        product_id: productId,
        payment_method: paymentMethod,
        invoice_url: `${MINI_APP_URL}/shop/stars-invoice/${invoiceId}`,
        checkout_url: `${MINI_APP_URL}/shop/checkout/promptpay?invoice=${invoiceId}`,
        amount: isStars ? Number(payload.stars_price || 0) : Number(payload.thb_price || 0),
        currency: isStars ? 'XTR' : 'THB',
        server_ts: nowTs,
      }));
    } catch (err) {
      res.writeHead(400);
      res.end(JSON.stringify({ ok: false, error: err.message }));
    }
    return;
  }

  if (req.method === 'POST' && req.url === '/shop/verify-receipt') {
    try {
      const payload = await readJsonBody(req);
      const nowTs = Math.floor(Date.now() / 1000);
      const status = String(payload.invoice_status || 'paid').toLowerCase();
      const verified = status === 'paid' || status === 'completed';
      res.writeHead(verified ? 200 : 400);
      res.end(JSON.stringify({
        ok: verified,
        verified,
        receipt_id: String(payload.receipt_id || `rcpt_${nowTs}`),
        product_id: String(payload.product_id || ''),
        payment_method: String(payload.payment_method || 'telegram_stars'),
        server_ts: nowTs,
      }));
    } catch (err) {
      res.writeHead(400);
      res.end(JSON.stringify({ ok: false, error: err.message }));
    }
    return;
  }

  res.writeHead(404);
  res.end(JSON.stringify({ ok: false, error: 'not_found' }));
});

if (require.main === module) {
  server.listen(PORT, () => {
    console.log(`[2499 Bot Webhook] Listening on :${PORT} (DRY_RUN=${DRY_RUN})`);
  });
}

module.exports = { buildTelegramPayload, sendTelegramAlert };
