# Backend API & Telegram Bot Spec — 2499 อันธพาลครองเมือง

เอกสารย่อสำหรับเชื่อม `autoload/ApiClient.gd` (`MOCK_MODE = false`) เข้ากับเซิร์ฟเวอร์จริงและ Telegram Bot Webhook

## 1. Standard REST Endpoints (`autoload/ApiClient.gd`)

| Method | Endpoint | หน้าที่หลัก | ตัวอย่าง Request Body / Query |
| :--- | :--- | :--- | :--- |
| `POST` | `/auth/telegram` | ตรวจสอบ `initData` จาก Telegram Mini App และออก JWT | `{ "init_data": "...", "platform": "web" }` |
| `GET` | `/soi/snapshot` | ดึงร่างจำลองสมาชิกซอย 100 คน + Top 3 ค่าหัวคนรวย | `?soi_id=ซอย%201` |
| `POST` | `/steal/attempt` | บันทึกการล้วงเงิน/ไอเทม (สร้าง `pending_counter` 3–5 นาที) | `{ "target_id": "...", "soi_id": "ซอย 1" }` |
| `POST` | `/steal/counter` | กดจับคาหนังคาเขาภายใน `counter_steal_window_sec` | `{ "record_id": "rev_01" }` |
| `POST` | `/activity/claim` | ยืนยันคูลดาวน์และรับรางวัล 10 กิจกรรม Wave 1–3 | `{ "activity_id": "sell_herbs" }` |
| `POST` | `/bidding/offer` | ยื่นประมูลซื้อตัวด้วย Cash + Gems หรือกดสู้ราคา (หน้าต่าง 60 นาที) | `{ "target_name": "...", "bid_cash": 5000, "bid_gems": 25 }` |
| `GET/POST` | `/chat/messages` | ดึง/ส่งข้อความแชตกลางซอย 100 คน + Auto-Log สด (ไม่ใช้ AI) | `{ "soi_id": "ซอย 1", "sender": "...", "text": "..." }` |
| `POST` | `/avatar/upload-face` | อัปโหลดรูปหน้าจริงครอปวงกลมโทน 2499 (Base64 PNG) + ตรวจ `hide_custom_face` | `{ "image_base64": "...", "crop": {...}, "filter": "sepia_halftone_2499" }` |

## 2. Telegram Bot Webhook (`backend/telegram_webhook_example.js`)

รองรับ 4 เหตุการณ์แจ้งเตือนพร้อมปุ่มเปิด Mini App (`web_app` URL):
1. `steal_pending_counter` — โดนล้วงกระเป๋า แจ้งเตือนให้รีบกดจับคาหนังคาเขาภายใน 3–5 นาที
2. `bidding_offer` — มีซอยอื่นยื่นบิดดิ้งซื้อตัว นับถอยหลัง 60 นาทีให้ซอยเดิมสู้ราคา
3. `flash_hot_time` — ประกาศ Flash Hot-Time 15 นาที (ไฟดับหน้าซอย / สายตรวจพักเที่ยง / รถขายของหลุดโค้ง)
4. `mythic_or_tier4` — ประกาศทั้งพระนครเมื่อมีคนได้ไอเทม `MYTHIC` หรือขึ้น `Tier 4` เจ้าพ่อระดับตำนาน

### วิธีรันทดสอบ (Dry Run ไม่ต้องใช้ Token)
```bash
node backend/telegram_webhook_example.js
```
จากนั้นยิง `POST http://localhost:8787/webhook/notify` ด้วย `{ "chat_id": 123456, "event_type": "bidding_offer", "data": { ... } }`
