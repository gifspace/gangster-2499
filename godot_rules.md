# GODOT_RULES.md — 2499 อันธพาลครองเมือง (Antigravity Build Guide)

> วางไฟล์นี้ไว้ที่ Root ของโปรเจกต์ Godot 4 เพื่อประหยัด Token ให้ Antigravity อ่านเป็นกฎกลางทุก Thread

## 1. Tech Stack & Export Rules
- **Engine:** Godot 4.x (GDScript เท่านั้น, ห้ามใช้ Godot 3 API เช่น `yield`, `onready var`, `export var`, `KinematicBody2D`)
- **Renderer:** `Compatibility` (WebGL 2.0) เท่านั้น เพื่อให้ Export ลง **Web PWA & Telegram Mini App** ได้เสถียร
- **Web Export:** `Thread Support = OFF` (Single-threaded) เพื่อให้โหลดง่ายบนมือถือโดยไม่ต้องตั้ง `SharedArrayBuffer`
- **Viewport:** แนวตั้งมือถือ `540 x 960` (`canvas_items`, `keep_width`) บีบอัด Sprite เป็น `WebP` / Atlas
- **No AI in Game:** ห้ามเรียก LLM/AI API ในระบบเกม แชตกลางใช้ **Auto-Log Event Broadcast** + ข้อความผู้เล่นจริงเท่านั้น
- **Art Style:** Retro **Kunio-kun-inspired** หัวโต 2 หัว (Chibi Oversized Head), เส้นขอบดำคม, สีหน้าโอเวอร์, ฉาก 2499 ซีเปีย/แดงเลือดหมู/ทอง

## 2. Installed Skills & MCP (Save Tokens)
- Copy (ห้าม Symlink) โฟลเดอร์จาก `htdt/godogen` และ `ziva-sh/godot-skills` เข้า `.agents/skills/`
- หากใช้ `luanmcosta/godot-mcp` ให้ตั้งค่า `GODOT_MCP_LITE=1` เพื่อโหลดเฉพาะ 81 Core Tools

## 3. Data-Driven Architecture (ห้าม Hardcode!)
- **ห้ามเขียนสคริปต์แยกทีละไอเทม / อาชีพ / สกิล / กิจกรรม**
- ทุกตัวเลขและรายการต้องอ่านจาก `res://data/game_config.json` ผ่าน Autoload `ConfigManager.gd`
- State ผู้เล่นเก็บใน `SaveManager.gd` (Local JSON สำหรับเทส Day 1–5 → Sync Backend API ใน Day 6)
- ใช้ **Generic Activity Card Scene (`activity_card.tscn`)** อันเดียวเรนเดอร์ทั้ง 10 กิจกรรม

## 4. Core Gameplay Locks (ห้ามแก้เงื่อนไขนี้โดยไม่ถาม)
- **Hierarchy:** `ซอย (max 100 คน)` → `จังหวัด` → `ภาค` → `ประเทศ`
- **Async Soi Patrol:** เดินด้านข้าง 2D เจอ **NPC + Snapshot ผู้เล่นจริง (ไม่เรียลไทม์)** เพื่อให้ซอยไม่เงียบวันแรก
- **Steal-Only Item Drop:** ไอเทมสวมใส่ 52 ชิ้นดรอปจาก **การกดขโมยเท่านั้น** (`ITEM_DROP_RATE` เริ่ม `1%`, เพดานสูงสุด `10%`, และโบนัส x1.5 จากจังหวะทองของ Steal Timing Bar)
- **6-Tier Evolution:** ต้องครบทั้ง **Level / Active EXP + Cash**
  - `Tier 1 → 5`: อัปเกรดฟรีตามเกณฑ์ Level + Cash (การันตี Grade S ตามขั้น, ปลดล็อกรอยสักที่ Tier 2)
  - `Tier 5 → 6`: Lv.70 + Cash + **บัตรเจ้าพ่อ (Paid Only)**
- **6 Body Parts (สุ่ม/รีโรล/แม่กุญแจล็อค):** แขน(`PWR`), มือ(`DEX`), ขา(`AGI`), หน้า(`CHA`), ผม(`LCK`), **รอยสัก(`AURA`)**
- **4 Equipment Categories / 3 Active Slots:** หมวด `Weapon` (อาวุธ), `Amulet` (พระเครื่อง/พุทธคุณ), `Drip` (ชุด/แว่น), `Flex` (พาหนะ/สมุนอวดเบ่ง) — เลือกสวมใส่พร้อมกันได้สูงสุด **3 ช่อง** พร้อมระบบสลับ 1-Tap
- **Patch E–F Systems:** 2-Lane Idle Combat (Back Lane เดินผ่าน + Front Lane ปะทะระยะประชิด + สัตว์ถนน 11 ชนิด), Stat Mastery แบบ Flat Integer `+1` (+ Milestone x2 ที่ Lv.10/25/50), มินิแก๊งลูกน้อง 5 คน (Gang Crew), VfxManager Reveal Theater, Steal Timing Bar, Boss Farm Mode และ Passing Bonus Cart
- **Pity System:** รีโรลครบ `20` การันตี `A+`, ครบ `50` การันตี `S+`
- **Custom Face Upload:** ซื้อบัตรสลักหน้าเจ้าพ่อ → Client Crop วงหน้า + ฟิลเตอร์ซีเปีย/ฮาล์ฟโทน 2499 แปะทับ Layer หัว (ต้องมีปุ่ม `Report` / Flag ซ่อนรูป)

## 5. Folder Structure
```text
res://
├── data/
│   └── game_config.json        # Single source of truth
├── autoload/
│   ├── ConfigManager.gd        # Load JSON
│   ├── SaveManager.gd          # Player state + user_activity_stats
│   └── EventBus.gd             # Signals & Auto-Log broadcast
├── scenes/
│   ├── main/                   # Root shell + bottom tabs
│   ├── soi_patrol/             # Async 2D scrolling street + steal popup
│   ├── avatar/                 # 6+1 Layer Kunio Paper-Doll + Face Crop
│   ├── battle_replay/          # 10–15s auto-battle + 1s rare weapon zoom
│   ├── activities/             # Generic activity card list (Wave 1–3)
│   └── social_chat/            # Central Soi chat, revenge, bounty, bidding
└── assets/                     # WebP sprites, atlases, SFX
```

## 6. Workflow Rule for Antigravity
- **1 Day = 1 Chat Thread** (เปิด Thread ใหม่ทุกวันเพื่อไม่ให้ Context บวมและกิน Token)
- เมื่อจบแต่ละ Day ให้รันทดสอบแบบ Headless หรือ Export ตรวจ Error ใน Output ก่อนเริ่ม Day ถัดไป
