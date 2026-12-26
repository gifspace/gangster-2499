# แผนการแก้ไขบั๊กและปรับปรุงระบบ (Patch A–F + Fix-Pack)

- **วันที่:** 2026-12-26
- **Baseline Commit:** `820818e` (`origin/main`)
- **ที่มา:** ผล Code Review แบบ Read-only ของ Patch A–F และทั้งโปรเจกต์ `gifspace/gangster-2499`
- **สถานะ:** รออนุมัติก่อนเริ่มแก้ไขโค้ด (ยังไม่มีการแก้ไฟล์เกม)

---

## 1. เป้าหมาย ข้อจำกัด และขอบเขต

### เป้าหมาย
- ปิดบั๊ก High Priority ทั้งหมดที่กระทบ Combat Loop, การบันทึกเซฟ, Signal lifecycle และช่องโหว่เศรษฐกิจ (Exploit)
- ปรับสมดุลและ UX ของ Steal Timing Bar, Activity Bonus และ Debug Helper
- ทำให้ข้อความ Stat เป็นรูปแบบ Integer `+1` สอดคล้องกันทั้งเกม และเติม Asset สัตว์ถนนที่ขาด
- รวมจุดแก้ไข state/economy ให้ผ่าน `NetworkService.gd` เพื่อเตรียมพร้อมสำหรับ Backend จริง
- เก็บกวาดไฟล์ขยะ, `.uid`, และเอกสาร `godot_rules.md` ให้ตรงกับโค้ดจริง

### ข้อจำกัด (Constraints)
- Godot **4.8 GDScript** เท่านั้น (ห้าม API Godot 3 หรือ `Thread` / `OS.execute`)
- หน้าจอ **540×960 portrait**, **Compatibility renderer**, **Single-threaded Web Export** safe
- คงระบบและผลเทสเดิมของ Patch A–F + Fix-Pack ให้ผ่านครบทั้ง **11 headless suites (0 Errors)**
- ทุกข้อมูลคอนฟิกที่เปลี่ยนได้ยังคงขับเคลื่อนผ่าน `data/game_config.json`

### Non-Goals
- ไม่สร้าง Backend จริงในแผนนี้ (เพียงเตรียม routing ผ่าน `NetworkService.gd` ที่โหมด `USE_MOCK` ยังทำงานเหมือนเดิม)
- ไม่รื้อ UI หลักหรือระบบ Combat 2-Lane ที่ทำงานผ่าน QA อยู่แล้ว
- ไม่แตะ `_on_add_cash_pressed()` ใน `scenes/main/main.gd:502` เนื่องจากเป็นปุ่ม Debug เท่านั้น

---

## 2. แนวทางที่พิจารณา (Approaches)

| แนวทาง | ข้อดี | ข้อเสีย | สรุป |
| --- | --- | --- | --- |
| **A. แบ่งแก้ 5 เฟสตามความเสี่ยงและ Dependency** | Review/rollback ง่าย ตรวจจับ regression จาก headless suite ได้ทุกเฟส | ต้อง commit/verify หลายรอบ | **เลือกแนวทางนี้** |
| B. แก้ทั้งหมดใน PR เดียว | เสร็จไวในครั้งเดียว | Diff ใหญ่มาก ยากต่อการแยกสาเหตุถ้า test พัง | ไม่เลือก |
| C. แก้เฉพาะ High 5 ข้อ | ความเสี่ยงต่ำสุด เร็วที่สุด | เหลือ Medium/Low ค้าง ไม่ครบตามคำขอ "แผนแก้ทั้งหมด" | ไม่เลือก |

```mermaid
flowchart LR
    P1["Phase 1: Critical Bugs & Exploits (P0)"] --> P2["Phase 2: Balance & Timing UX (P1)"]
    P2 --> P3["Phase 3: UI Consistency & Assets (P1)"]
    P3 --> P4["Phase 4: NetworkService Routing (P2)"]
    P4 --> P5["Phase 5: Hygiene, Docs & Full QA (P2)"]
```

---

## 3. เฟสที่ 1 — Critical Combat, State & Anti-Exploit (P0 / High)

**เป้าหมาย:** แก้บั๊กที่ทำให้เกมทำงานผิดพลาด ข้อมูลหาย หรือฟาร์มรางวัลซ้ำได้ทันที

### Task 1.1: Snapshot Iteration ใน Idle Combat Loop
- **ปัญหา:** `_tick_patch_c_idle_combat()` วน `for ent in _active_enemies:` โดยตรง แต่ข้างในเรียก `_apply_damage_to_entity()` (Bleed DoT) และ `_enemy_perform_attack()` → `reflect_dmg` ซึ่งอาจฆ่าศัตรูและเรียก `_active_enemies.erase(ent)` กลางลูป ทำให้ข้ามศัตรูตัวถัดไปในเฟรมเดียวกัน
- **ไฟล์ที่แก้:**
  - `scenes/soi_patrol/soi_patrol_tab.gd` (บรรทัด `1846–1878`, อ้างอิงรูปแบบเดียวกับ `_apply_aoe_damage` บรรทัด `2259–2264`)
- **แนวทางแก้:**
  - เปลี่ยนเป็น `var snapshot: Array = _active_enemies.duplicate()` แล้ววน `for ent in snapshot:`
  - เช็ก `if bool(ent.get("dying", false)) or not _active_enemies.has(ent): continue` ก่อนเคลื่อนที่, คิด Bleed DoT และโจมตี
- **การตรวจรับ (Verification):**
  - เพิ่มเคสทดสอบใน `tools/test_patch_e_headless.gd` หรือ test แยก: ศัตรู 3 ตัวที่มีตัวที่ 1 ตายจาก Bleed/Reflect ในเฟรมเดียว ต้องไม่ข้ามการอัปเดตตัวที่ 2 และ 3

### Task 1.2: ปิดช่องโหว่ Passing Bonus Cart "แชร์รับ x2"
- **ปัญหา:**
  - `_on_passing_cart_share_x2()` ไม่ตรวจว่าแชร์สำเร็จจริงหรือไม่ และส่ง `doubled = false` ไปให้ `NetworkService.claim_passing_cart_reward()`
  - `SaveManager.claim_passing_cart_reward()` ไม่มี claim token / cooldown จึงเรียกซ้ำและปั๊ม `dq_activity` ซ้ำได้ไม่จำกัด
- **ไฟล์ที่แก้:**
  - `scenes/soi_patrol/soi_patrol_tab.gd` (บรรทัด `2926–2963`)
  - `autoload/NetworkService.gd` (บรรทัด `280–287`)
  - `autoload/SaveManager.gd` (บรรทัด `5969–6026`)
- **แนวทางแก้:**
  - เมื่อเกิดรถซาเล้ง/นกพิราบ ให้สร้าง `_active_cart_token` (unique string/timestamp) และบันทึกใน SaveManager เป็น `last_cart_claims` (เก็บ state: `base_claimed`, `share_bonus_claimed`) พร้อม cooldown ขั้นต่ำกัน spam
  - ใน `_on_passing_cart_share_x2()` ตรวจผลจาก `ShareManager.share_to_telegram(...)` (หรือรองรับ callback) ก่อนจึงเรียก `NetworkService.claim_passing_cart_reward(..., true)` พร้อมส่ง `claim_token`
  - ถ้าเป็นโบนัสแชร์ x2 ให้แจกเฉพาะส่วนต่าง x1 เพิ่มเติม (รวมทั้งสิ้นเป็น x2 ของรอบนั้น) และ **ไม่นับ `dq_activity` ซ้ำ**
- **การตรวจรับ (Verification):**
  - กดเคลม base ซ้ำด้วย token เดิม → `ok: false`
  - กดเคลม share bonus ครั้งแรกหลังแชร์สำเร็จ → ได้ส่วนต่างครบและ `dq_activity` นับแค่ 1
  - กดเคลม share bonus ซ้ำรอบ 2 → `ok: false`
  - ถ้าแชร์ไม่สำเร็จ → ไม่แจกโบนัส x2

### Task 1.3: กันผู้เล่นล่าค่าหัวจาก Wanted Poster ของตัวเอง
- **ปัญหา:** เมื่อล้วงติด 3 ครั้ง `SaveManager` สร้างใบประกาศจับชื่อผู้เล่นเองใส่ `state["wanted_posters"]` แล้วพอชนะ Wave 9 เกมจะเคลมรางวัลนำจับ (`bounty_cash` + `2 S Shards`) จากใบจับของตัวเองทันที
- **ไฟล์ที่แก้:**
  - `autoload/SaveManager.gd` (บรรทัด `1722–1736`, `5862–5964`)
  - `scenes/soi_patrol/soi_patrol_tab.gd` (บรรทัด `2380–2385`)
- **แนวทางแก้ (ข้อเสนอ — รอยืนยันในหัวข้อ 8):**
  - เก็บ `target_player_id` / `is_self_poster` ใน poster
  - `get_active_wanted_poster()` และ `claim_wanted_bounty()` ข้าม/ปฏิเสธการเคลมใบจับที่ `target_player_id == my_player_id` (คืน `{"ok": false, "reason": "cannot_claim_own_bounty"}`)
  - ใบจับของตัวเองยังคงแสดงในแชตซอยเพื่อให้ผู้เล่นอื่น/คู่แข่งล่าได้เมื่อเชื่อม Backend จริง
- **การตรวจรับ (Verification):**
  - อัปเดตเคส Wanted Poster ใน `tools/test_patch_f_headless.gd` ให้ทดสอบแยกชัดเจน:
    1. ล้วง 3 ครั้งสร้างใบจับตัวเองได้และโชว์ในแชต
    2. เคลมใบจับของตัวเองผ่าน Wave 9 → ถูกปฏิเสธ (ไม่ได้เงิน/Shard ฟรี)
    3. เคลมใบจับของเป้าหมายอื่น → รับเงิน + S Shards ปกติและ mark `claimed = true`

### Task 1.4: แก้ `RevealCutsceneModal` emit `reveal_finished` ซ้ำ + `pivot_offset` + Tween Leak
- **ปัญหา:**
  - `reveal_finished` ถูก emit 2 ครั้งต่อการเปิด (`_reveal_final_result` บรรทัด `321` และ `_on_continue_pressed` บรรทัด `345`)
  - `result_card.pivot_offset = result_card.size * 0.5` ตั้งในเฟรมเดียวกับที่ `result_card.visible = true` (เปิดครั้งแรก `size` อาจเป็น `Vector2.ZERO`)
  - `_shatter_to_legend_climax()` สร้าง anonymous tween ที่ไม่ได้เก็บใน `_active_tween` ทำให้ `fast_forward_reveal()` kill ไม่ครบ
- **ไฟล์ที่แก้:**
  - `scenes/common/reveal_cutscene_modal.gd` (บรรทัด `201–217`, `314–346`)
  - *(ตรวจแล้ว: ปัจจุบันยังไม่มีไฟล์อื่นต่อ signal `reveal_finished` จึงแก้ได้อย่างปลอดภัย)*
- **แนวทางแก้:**
  - ลบ `reveal_finished.emit(_payload)` ออกจาก `_reveal_final_result()` เหลือ emit เฉพาะใน `_on_continue_pressed()` (ถ้าต้องการแจ้งจังหวะการ์ดขึ้นจอ ให้เพิ่ม signal ใหม่ชื่อ `result_revealed` แทน)
  - ตั้ง `pivot_offset` หลัง `call_deferred` หรือใช้ `result_card.custom_minimum_size * 0.5` เป็น fallback เมื่อ `result_card.size == Vector2.ZERO`
  - เก็บ tween ใน `_shatter_to_legend_climax()` ลงตัวแปรสมาชิก (`_flash_tween`) และ kill ใน `fast_forward_reveal()` ด้วย
- **การตรวจรับ (Verification):**
  - เปิด Reveal Modal → `fast_forward_reveal()` → กด Continue: นับจำนวนครั้งที่ `reveal_finished` ถูก emit ต้องเท่ากับ **1** พอดี

### Task 1.5: บันทึกเซฟเมื่อ Auto-Level Stat ใน `add_stat_exp()`
- **ปัญหา:** `SaveManager.add_stat_exp()` อัปเลเวล Stat +1 และเรียก `recalculate_stats()` แต่ไม่เรียก `save_game()` ทำให้ผู้เล่นบน Web อาจเสีย Stat Level หากปิดหน้าก่อนมีการเซฟรอบถัดไป
- **ไฟล์ที่แก้:**
  - `autoload/SaveManager.gd` (บรรทัด `4444–4451`)
- **แนวทางแก้:**
  - เพิ่ม `save_game()` ภายในบล็อก `if levels_up > 0:` (ไม่เซฟทุกฮิตเพื่อไม่เปลือง I/O บน Web `localStorage`/IndexedDB)
- **การตรวจรับ (Verification):**
  - เทสเรียก `add_stat_exp("PWR", <exp จนอัปเลเวล>)` แล้ว reload save ต้องคงเลเวลใหม่ไว้ครบ

**Gate ผ่านเฟส 1:** รัน `test_patch_a` ถึง `test_fix_pack` + `test_runtime_audit` ต้องผ่าน 0 Errors ก่อนขึ้นเฟส 2

---

## 4. เฟสที่ 2 — Gameplay Balance, Timing Bar & Debug Safety (P1 / Medium)

**เป้าหมาย:** แก้ปัญหาตรรกะ/UX ในมินิเกมและ Debug Helper ให้เล่นได้จริงและไม่เสียสมดุล

### Task 2.1: ปรับปรุง Steal Timing Bar & Anti-Steal Interaction
- **ปัญหา:**
  - ใน `SaveManager.attempt_steal()` บรรทัด `1698–1701` โซน `"green"` และ `"gold"` บังคับ `did_succeed = true` 100% (ทำให้ `anti_steal` และ `success_chance` มีผลแค่เร่งเข็ม ไม่เคยสุ่มพลาด)
  - ใน `steal_timing_modal.gd` บรรทัด `58–68` โค้ดเด้งกลับของเข็มแทบไม่เคยทำงานเพราะ `_elapsed >= _sweep_duration` ตัดเป็น `"red"` ทันทีตอนเข็มถึง `1.0` (เหลือเวลาเพียง 0.65s ต่อเป้าหมายที่มีพระกันล้วงสูง)
  - ใน `_finish_with_zone()` บรรทัด `156–178` ตั้ง `result_label.text` แล้วซ่อน modal (`visible = false`) ในเฟรมเดียวกัน ทำให้ผู้เล่นไม่เห็นผลลัพธ์ใน modal
- **ไฟล์ที่แก้:**
  - `scenes/soi_patrol/steal_timing_modal.gd` (บรรทัด `53–69`, `156–179`)
  - `autoload/SaveManager.gd` (บรรทัด `1694–1704`)
- **แนวทางแก้:**
  - ให้เข็มวิ่ง **ไป–กลับ 1 รอบเต็ม** (`_max_elapsed = _sweep_duration * 2.0`) หรือปรับฐานเวลาให้อ่านทันบนมือถือ โดย `anti_steal` ยังเร่งความเร็วเข็มเหมือนเดิม
  - แสดงผลลัพธ์ใน `result_label` ค้างไว้สั้นๆ (`0.45s` ด้วย `SceneTreeTimer`, แต่ให้กดปิดทันทีได้และข้ามหน่วงเวลาเมื่ออยู่ใน headless mode) ก่อน emit `timing_completed` และปิด modal
  - ใน `attempt_steal()`:
    - `"gold"` = การันตีสำเร็จ + โบนัส x1.5 (ยกเว้นโดน anti-steal พิเศษในอนาคต)
    - `"green"` = โอกาสสำเร็จสูงขึ้นตาม `success_chance` (เช่น `clampf(success_chance + 0.30, 0.35, 0.98)`) เพื่อไม่ให้ `anti_steal` และ `DEX` ไร้ความหมายในฝั่ง server
    - `"red"` = พลาดแน่นอนตามเดิม
- **การตรวจรับ (Verification):**
  - ตรวจใน `test_patch_f_headless.gd` ว่า: timing bounce ทำงานได้จริง, `"red"` พลาด 100%, `"gold"` ได้โบนัส x1.5, `"green"` ให้โอกาสสำเร็จสอดคล้องกับ `anti_steal`

### Task 2.2: Clamp `bonus_mult` ใน `execute_activity()` และทบทวน `hilo_market`
- **ปัญหา:**
  - `SaveManager.execute_activity()` บรรทัด `2100` ใช้ `maxf(bonus_mult, 1.0)` ไม่มีเพดานบน
  - ใน `activities_tab.gd` บรรทัด `563–565` มินิเกม `hilo_market` แพ้แล้วไม่ได้รับผลเสียใดๆ (zero downside)
- **ไฟล์ที่แก้:**
  - `autoload/SaveManager.gd` (บรรทัด `2100`)
  - `scenes/activities/activities_tab.gd` (บรรทัด `550–567`) *(ขึ้นกับคำตอบในหัวข้อ 8)*
- **แนวทางแก้:**
  - เปลี่ยนบรรทัด `2100` เป็น `var clamped_bonus: float = clampf(bonus_mult, 1.0, 1.3)` (หรือดึงเพดานจาก config)
  - ทางเลือกสำหรับ `hilo_market`: คงรางวัลปกติไว้ตามเดิม (เน้นความสนุก casual) **หรือ** ลดเหลือ `0.85x` ตอนแทงผิดเพื่อให้มี risk/reward จริง (รอยืนยันจากผู้ใช้)
- **การตรวจรับ (Verification):**
  - เรียก `execute_activity("sell_herbs", true, 99.0)` ต้องถูก clamp เหลือ `1.3x`

### Task 2.3: รีเซ็ต KO UI ใน `debug_jump_to_boss_and_hit()`
- **ปัญหา:** `debug_jump_to_boss_and_hit()` ตั้ง `_is_knocked_out = false` แต่ไม่ซ่อน `_ko_overlay`, `_dizzy_label` และไม่รีเซ็ต `player_avatar.rotation_degrees`
- **ไฟล์ที่แก้:**
  - `scenes/soi_patrol/soi_patrol_tab.gd` (บรรทัด `2085–2088`)
- **แนวทางแก้:**
  - แยก helper `_reset_knockout_visuals()` แล้วเรียกทั้งใน `_complete_respawn()` และ `debug_jump_to_boss_and_hit()`
- **การตรวจรับ (Verification):**
  - ทดสอบ KO → เรียก `debug_jump_to_boss_and_hit()`: `_ko_overlay.visible == false`, `_dizzy_label.visible == false`, `rotation_degrees == 0.0`

**Gate ผ่านเฟส 2:** รัน `test_patch_e_headless.gd` + `test_patch_f_headless.gd` + `test_day6_5_headless.gd` ผ่าน 0 Errors

---

## 5. เฟสที่ 3 — UI Consistency (Flat Integer Stats) & Missing Assets (P1 / Medium)

**เป้าหมาย:** ให้การแสดงผล Stat ทุกหน้าตรงกับกติกา Patch E และครบทั้ง 11 สัตว์ถนน 1956

### Task 3.1: ล้างข้อความ `%` และทศนิยม `.1f` ที่ค้างใน UI เก่า
- **ไฟล์ที่แก้:**
  - `scenes/avatar/character_tab.gd`
    - บรรทัด `529, 531`: เปลี่ยนข้อความชิ้นส่วนร่างกายให้ตรงรูปแบบ flat integer หรือแยกให้ชัดเจนว่าเป็นโบนัสตัวคูณ % ของอวัยวะ
    - บรรทัด `837–841` (`_format_mod_summary`): แก้สาขา `else` จาก `parts.append("%s +%.0f%%" % [key_str, val])` เป็น `parts.append("%s +%.0f" % [key_str, val])` (ใส่ `%` เฉพาะ key ที่ลงท้าย `_pct`)
    - บรรทัด `911`: ตรวจการแสดงผล `rolled` body part ให้สอดคล้องกับหน้า `character_tab.gd:529`
  - `scenes/avatar/codex_panel.gd`
    - บรรทัด `99–110`: เปลี่ยน `%.1f` เป็น integer `%d` (หรือ `roundi(...)`) และปรับคำอธิบายให้ตรงค่าที่ `SaveManager.recalculate_stats()` ปัดเป็นจำนวนเต็มจริง
- **การตรวจรับ (Verification):**
  - grep ตรวจใน `scenes/avatar/` ไม่พบ `+%.*f%%` บน base stats (`PWR`, `DEX`, `AGI`, `CHA`, `LCK`, `AURA`)
  - รัน `test_patch_e_headless.gd` และ `test_fix_pack_headless.gd` ผ่านครบ

### Task 3.2: เติม Sprite `.webp` ของสัตว์ถนนใหม่ 6 ตัว
- **ไฟล์ที่ขาดใน `assets/enemies/`** (อ้างอิง `data/game_config.json` บรรทัด `2202–2310`):
  1. `canal_monitor.webp` (ตัวเงินตัวทองคลองแสนแสบ)
  2. `guard_goose.webp` (ห่านเฝ้าบ้านเจ๊ใหญ่)
  3. `temple_monkey.webp` (ลิงแสมวัดใกล้ซอย)
  4. `mosquito_swarm.webp` (ฝูงยุงลายปากซอย)
  5. `cinema_bat.webp` (ค้างคาวโรงหนังเก่า)
  6. `runaway_buffalo.webp` (ควายหลุดท้ายตลาด)
- **แนวทางแก้:**
  - สร้างภาพสไตล์เดียวกับสัตว์ถนนเดิม 6 ตัว (ขนาด/โทน/พื้นหลังโปร่งใส `.webp`) วางใน `assets/enemies/`
  - รัน `godot --headless --path . --import` เพื่อให้เกิด `.import` และ `.ctex`
- **การตรวจรับ (Verification):**
  - Script ตรวจ `res://` reference ต้องได้ **0 missing enemy sprites**
  - รัน `test_patch_e_headless.gd` ตรวจโหลด texture ของสัตว์ครบทั้ง 11 ตัว

---

## 6. เฟสที่ 4 — Architecture Cleanup: Route through `NetworkService` (P2 / Medium)

**เป้าหมาย:** ไม่ให้ Scene เรียก mutating methods ของ `SaveManager` ตรงๆ เพื่อรองรับการสลับ `USE_MOCK = false` ในอนาคต

### Task 4.1: เพิ่ม Wrapper Methods ใน `autoload/NetworkService.gd`
- **เพิ่มฟังก์ชันกลุ่มที่ยังขาด:**
  - Combat & Stage: `grant_combat_reward(cash, exp, shards, source)`, `deduct_stolen_cash(amount, source)`, `set_boss_farm_mode(enabled)`, `advance_stage()`
  - Progression: `upgrade_combat_move(move_id)`
  - Social Chat & Bounty: `execute_revenge_attack(...)`, `execute_counter_catch(...)`, `counter_bid_offer(...)`, `execute_gang_rally(...)`, `create_bidding_offer(...)`, `post_player_chat_message(...)`, `claim_daily_chat_checkin()`, `help_repair_friend_shop(...)`, `claim_daily_share_reward()`

### Task 4.2: ย้ายจุดเรียกตรงใน Scenes ให้ผ่าน `NetworkService`
- **ไฟล์ที่แก้:**
  - `scenes/soi_patrol/soi_patrol_tab.gd` (บรรทัด `1943`, `2363–2364`, `2370`, `2391`, `2410`, `2416`, `2765`, `2774`)
  - `scenes/soi_patrol/combat_moves_bar.gd` (บรรทัด `178`)
  - `scenes/social_chat/social_chat_tab.gd` (บรรทัด `412–937` เฉพาะจุด mutate state)
- **หมายเหตุ:** ยกเว้น `scenes/main/main.gd:502` (`_on_add_cash_pressed`) เพราะเป็นปุ่ม Debug
- **การตรวจรับ (Verification):**
  - grep ตรวจ `scenes/` ไม่มี mutating call ไป `SaveManager.(add_cash|add_exp|add_shards|advance_stage|set_boss_farm_mode|upgrade_combat_move)` ยกเว้น debug handler
  - รันครบทั้ง 11 headless suites ผ่าน 0 Errors

---

## 7. เฟสที่ 5 — Repo Hygiene, Docs & Web Export Readiness (P2 / Low)

**เป้าหมาย:** ลดขนาด Web `.pck`, ลดความสับสนของทีม, และทำเอกสาร/CI ให้ตรงกับโค้ดปัจจุบัน

### Task 5.1: ลบไฟล์สำเนา `data/game_config - Copy.json`
- **ปัญหา:** ไฟล์ขนาด 25 KB ถูกแพ็กเข้า Web Build เพราะ `export_presets.cfg:9` ตั้ง `include_filter="data/*.json"`
- **แนวทางแก้:** ลบ `data/game_config - Copy.json` ออกจาก repo (ตรวจ `git diff` ว่าไม่มีโค้ดอ้างอิงชื่อนี้)

### Task 5.2: จัดการ `.uid` ใหม่ 4 ไฟล์ + เอกสารขั้นตอน `--import`
- **ไฟล์:**
  - `autoload/VfxManager.gd.uid`
  - `scenes/common/info_popup_modal.gd.uid`
  - `scenes/common/reveal_cutscene_modal.gd.uid`
  - `scenes/soi_patrol/steal_timing_modal.gd.uid`
- **แนวทางแก้:** Commit ไฟล์ `.uid` ทั้ง 4 ไฟล์ตามมาตรฐาน Godot 4.8 และเพิ่มหมายเหตุใน `README.txt` / CI workflow ให้รัน `godot --headless --path . --import` ก่อนรัน test บน fresh clone

### Task 5.3: อัปเดต `godot_rules.md` ให้ตรงกับระบบจริง
- **ไฟล์ที่แก้:** `godot_rules.md` (บรรทัด `26–32`)
- **รายการแก้:** ปรับ `69 ชิ้น` → `52 ชิ้น` (หรือจำนวนจริงปัจจุบัน), `4-Tier Evolution` → `6-Tier Evolution`, `3 Equipment Slots` → `4 Categories / 3 Active Slots`, และสรุปขอบเขต Patch E–F (2-lane combat, integer `+1` stat mastery, gang crew)

### Task 5.4: ป้องกัน Test Helpers ใน Production Autoload
- **ไฟล์ที่แก้:** `autoload/SaveManager.gd` (บรรทัด `5824–5846`)
- **แนวทางแก้:** เพิ่ม guard `if not (OS.has_feature("debug") or DisplayServer.get_name() == "headless"): return ...` ใน `set_crew_level_for_test()` และ `set_stat_level_for_test()` เพื่อกันถูกเรียกใน release Web build

### Task 5.5: Full Regression & Web Export Sanity Check
- รัน `godot --headless --path . --import`
- รัน headless QA ครบทั้ง **11 suites**:
  - `tools/test_patch_a_headless.gd`
  - `tools/test_patch_b_headless.gd`
  - `tools/test_patch_c_headless.gd`
  - `tools/test_patch_d_headless.gd`
  - `tools/test_patch_e_headless.gd`
  - `tools/test_patch_f_headless.gd`
  - `tools/test_fix_pack_headless.gd`
  - `tools/test_day6_headless.gd`
  - `tools/test_day6_5_headless.gd`
  - `tools/test_day7_headless.gd`
  - `tools/test_runtime_audit_headless.gd`
- ตรวจ `res://` missing reference = 0 (ถ้าทำ Task 3.2 ครบ) และตรวจ `custom_shell.html` / `export_presets.cfg`

---

## 8. ประเด็นที่ต้องให้ผู้ใช้ยืนยันก่อนลงมือแก้

1. **Wanted Poster (Task 1.3):** ต้องการแค่กันผู้เล่นเคลมค่าหัวตัวเอง (แนะนำ) หรือต้องการสร้าง "คู่แข่ง NPC ค่าหัว" มาแทนเพื่อให้ยังได้ล่าค่าหัวตอนเล่นคนเดียว?
2. **`hilo_market` Bonus Minigame (Task 2.2):** ถ้าทายผิด ต้องการให้ **ได้รางวัลปกติ 1.0x** เหมือนเดิม (casual) หรือ **ลดเป็น 0.85x** (มี risk/reward)?
3. **Steal Timing Bar โซนเขียว (Task 2.1):** ต้องการให้โซนเขียว **การันตีสำเร็จ 100%** (ใช้แค่ความเร็วเข็มจาก `anti_steal`) หรือให้มี **โอกาสหลุดตาม `success_chance`** ตามแผนข้างต้น?
4. **Sprite สัตว์ 6 ตัว (Task 3.2):** ต้องการให้สร้างภาพ `.webp` ใหม่ใส่ `assets/enemies/` เลย หรือข้ามไปก่อนแล้วใช้ fallback badge ไปก่อน?
5. **ลำดับการเริ่มทำ:** ต้องการให้เริ่มลงมือที่ **เฟส 1 ก่อน** แล้วค่อยรีวิวทีละเฟส หรือทำต่อเนื่องเฟส 1 → 5 เลย?
