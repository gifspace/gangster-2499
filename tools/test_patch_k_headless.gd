extends SceneTree

## Comprehensive Headless QA Suite for PATCH K:
## 1. Steal System: 10 charges, 180s live refill timer, ~1.0s fast needle, 42% Green, 10% Gold, Black (#18181B) pure-miss zero-drop zone, 3 round-trip sweeps
## 2. RO-Style Stats: Base + Bonus display, hard cap 99, escalating point cost every 10 base (1/2/4/8/16/24/32/40/50), tiered level SP (5/8/12) + Tier Evo (+10/+15/+20), AURA DEF (+1.5/pt, DR cap 55%) + Skill CDR (-0.8%/pt, cap -40%) + HP (+6/pt)
## 3. Numeric HP on ALL HP bars (Player, Swarm Enemies, Rival, Boss, Combat Card) + RO Assassin Crit Starburst VFX (`ro_crit_burst.webp`) with diagonal staircase cascade
## 4. Crew & Hired Mercenary element-colored damage numbers directly above each character's head
## 5. Manual active skills default + AUTO toggle, dedicated "สกิล" sub-tab (upgrade & equip 3 slots), 64x64 icon-first combat skill buttons (no long Thai names), icon-first top HUD (Cash/Gems/Steal/Fight WebP icons)

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	_run.call_deferred()


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] ", msg)
	else:
		_failed += 1
		printerr("  [FAIL] ", msg)


func _run() -> void:
	print("=== PATCH K HEADLESS QA SUITE ===")
	var save_mgr: Node = root.get_node_or_null("/root/SaveManager")
	var cfg_mgr: Node = root.get_node_or_null("/root/ConfigManager")
	var vfx_mgr: Node = root.get_node_or_null("/root/VfxManager")
	_assert(save_mgr != null and cfg_mgr != null and vfx_mgr != null, "Autoloads loaded cleanly")
	if save_mgr == null or cfg_mgr == null or vfx_mgr == null:
		quit(1)
		return

	save_mgr.call("reset_save")
	save_mgr.state["onboarding_completed"] = true
	save_mgr.state["tutorial_first_steal_done"] = true
	save_mgr.call("recalculate_stats")

	await _test_1_steal_system(save_mgr, cfg_mgr)
	await _test_2_ro_stats_and_aura(save_mgr, cfg_mgr)
	await _test_3_numeric_hp_and_ro_crit(save_mgr, vfx_mgr)
	await _test_4_crew_and_merc_overhead_damage(save_mgr)
	await _test_5_manual_skills_tab_and_icon_hud(save_mgr)

	# Restore clean state
	save_mgr.call("reset_save")
	print("=== Patch K QA Summary: %d PASSED, %d FAILED ===" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func _test_1_steal_system(save_mgr: Node, cfg_mgr: Node) -> void:
	print("--- 1. Steal System (10 Charges, 180s Timer, Fast 3-Sweep, Black Miss Zone) ---")
	var stam_cfg: Dictionary = cfg_mgr.call("get_stamina_config") as Dictionary
	_assert(int(stam_cfg.get("steal_max", 0)) == 10, "Config steal_max == 10")
	_assert(int(stam_cfg.get("steal_refill_sec", 0)) == 180, "Config steal_refill_sec == 180s (3 min)")

	var stam0: Dictionary = save_mgr.call("get_stamina_snapshot") as Dictionary
	_assert(int(stam0.get("steal_current", 0)) == 10 and int(stam0.get("steal_max", 0)) == 10, "Fresh save starts with 10/10 steal charges")

	# Instantiate StealTimingModal and verify layout & 3 sweeps
	var modal_scene: PackedScene = load("res://scenes/soi_patrol/steal_timing_modal.tscn") as PackedScene
	var modal: Control = modal_scene.instantiate() as Control
	root.add_child(modal)
	await process_frame

	var layout0: Dictionary = modal.call("compute_zone_layout", 0, 0.0) as Dictionary
	var layout_hi: Dictionary = modal.call("compute_zone_layout", 50, 0.0) as Dictionary
	_assert(absf(float(layout0.get("green_width", 0.0)) - 0.42) < 0.005, "Green zone base width == 42%% (got %.3f)" % float(layout0.get("green_width", 0.0)))
	_assert(float(layout_hi.get("green_width", 0.0)) > float(layout0.get("green_width", 0.0)), "Higher DEX widens Green zone (%.3f > %.3f)" % [float(layout_hi.get("green_width", 0.0)), float(layout0.get("green_width", 0.0))])
	_assert(absf(float(layout0.get("gold_width", 0.0)) - 0.10) < 0.005, "Gold zone base width == 10%% (got %.3f)" % float(layout0.get("gold_width", 0.0)))
	var sweep_s: float = float(layout0.get("sweep_duration_sec", 0.0))
	_assert(sweep_s >= 0.95 and sweep_s <= 1.10, "Fast needle sweep duration in [0.95s, 1.10s] (got %.2fs)" % sweep_s)
	_assert(int(layout0.get("max_round_trips", 0)) == 3, "Max round-trips == 3 full back-and-forth sweeps")
	_assert(absf(float(layout0.get("max_elapsed_sec", 0.0)) - sweep_s * 6.0) < 0.01, "Total timeout == 3 full round-trips (6x single sweep)")

	_assert(str(modal.call("evaluate_needle", 0.02, layout0)) == "black", "Left edge evaluates to 'black' pure-miss")
	_assert(str(modal.call("evaluate_needle", 0.98, layout0)) == "black", "Right edge evaluates to 'black' pure-miss")
	_assert(str(modal.call("evaluate_needle", 0.35, layout0)) == "green", "Green band evaluates to 'green'")
	_assert(str(modal.call("evaluate_needle", 0.50, layout0)) == "gold", "Center sweet spot evaluates to 'gold'")

	var opened_layout: Dictionary = modal.call("open_for_target", {"name": "กุ๊ยทดสอบ", "tier": 1, "type": "npc"}) as Dictionary
	_assert(not opened_layout.is_empty(), "StealTimingModal opens cleanly")
	var red_fill: ColorRect = modal.get_node_or_null("%RedFill") as ColorRect
	_assert(red_fill != null and red_fill.color.is_equal_approx(Color("#18181B")), "Miss zone rendered in crisp charcoal/black (#18181B)")
	var sweep_lbl: Label = modal.find_child("SweepCounterLabel", true, false) as Label
	_assert(sweep_lbl != null and sweep_lbl.text == "รอบที่ 1/3", "Sweep counter displays 'รอบที่ 1/3' on open")
	var charge_lbl: Label = modal.find_child("ChargeTimerLabel", true, false) as Label
	_assert(charge_lbl != null and charge_lbl.text.contains("10/10"), "Charge status displays 10/10 before steal")

	# Advance into round 2 and round 3 without closing early
	var single_round_sec: float = sweep_s * 2.0
	modal._process(single_round_sec + 0.05)
	_assert(modal.visible and int(modal.call("get_current_sweep_round")) == 2 and sweep_lbl.text == "รอบที่ 2/3", "Round 2/3 active without premature close")
	modal._process(single_round_sec)
	_assert(modal.visible and int(modal.call("get_current_sweep_round")) == 3 and sweep_lbl.text == "รอบที่ 3/3", "Round 3/3 active before final timeout")
	modal._process(single_round_sec + 0.1)
	_assert(not modal.visible, "Modal auto-closes cleanly after 3 full round-trip sweeps")

	# Black zone pure miss drops ZERO items/shards/stones/cash and consumes 1 steal charge
	var before_shards: Dictionary = (save_mgr.state.get("item_shards", {}) as Dictionary).duplicate(true)
	var before_inv: int = (save_mgr.state.get("inventory", []) as Array).size()
	var black_res: Dictionary = save_mgr.call("attempt_steal", {"name": "กุ๊ยทดสอบ", "tier": 1, "type": "npc"}, "black") as Dictionary
	_assert(bool(black_res.get("ok", false)) and not bool(black_res.get("success", true)), "Black zone steal resolves as miss")
	_assert(bool(black_res.get("pure_miss", false)) and str(black_res.get("miss_text", "")) == "วืด! ไม่ได้ของเลย", "Black zone returns pure_miss + 'วืด! ไม่ได้ของเลย'")
	_assert((black_res.get("shards_gained", {}) as Dictionary).is_empty() and (black_res.get("dropped_item", {}) as Dictionary).is_empty() and (black_res.get("enhance_stones_gained", {}) as Dictionary).is_empty(), "Black zone drops ZERO shards, stones, and items")
	_assert((save_mgr.state.get("item_shards", {}) as Dictionary) == before_shards and (save_mgr.state.get("inventory", []) as Array).size() == before_inv, "Black zone adds zero inventory/shards")
	var stam1: Dictionary = save_mgr.call("get_stamina_snapshot") as Dictionary
	_assert(int(stam1.get("steal_current", -1)) == 9, "Black miss consumes 1 steal charge (10 -> 9)")
	var rem_s: int = int(save_mgr.call("get_steal_stamina_refill_remaining"))
	_assert(rem_s > 0 and rem_s <= 180, "Live refill countdown active in (0, 180s] (got %ds)" % rem_s)

	# Simulate 180s elapsed -> +1 charge automatically regenerates back to 10/10
	save_mgr.state["stamina"]["steal_last_ts"] = int(Time.get_unix_time_from_system()) - 181
	save_mgr.call("_refill_stamina", int(Time.get_unix_time_from_system()))
	var stam2: Dictionary = save_mgr.call("get_stamina_snapshot") as Dictionary
	_assert(int(stam2.get("steal_current", -1)) == 10, "After 180s elapsed, steal charge regenerates +1 back to 10/10")

	modal.queue_free()


func _test_2_ro_stats_and_aura(save_mgr: Node, cfg_mgr: Node) -> void:
	print("--- 2. RO-Style Stats (Cap 99, Escalating Cost, Tiered SP, AURA = DEF & Skill CDR) ---")
	save_mgr.call("reset_save")
	save_mgr.state["onboarding_completed"] = true
	save_mgr.call("recalculate_stats")

	# Verify exact escalating cost curve every 10 base stats
	var expected_costs: Dictionary = {
		1: 1, 10: 1,
		11: 2, 20: 2,
		21: 4, 30: 4,
		31: 8, 40: 8,
		41: 16, 50: 16,
		51: 24, 60: 24,
		61: 32, 70: 32,
		71: 40, 80: 40,
		81: 50, 98: 50,
		99: 0,
	}
	for b_lv in expected_costs.keys():
		var got_c: int = int(cfg_mgr.call("get_stat_point_cost_for_base", int(b_lv)))
		_assert(got_c == int(expected_costs[b_lv]), "Cost at Base %d == %d pts (got %d)" % [int(b_lv), int(expected_costs[b_lv]), got_c])

	# Verify level-up SP scaling: Lv.1-20 = +5, Lv.21-50 = +8, Lv.51+ = +12
	_assert(int(cfg_mgr.call("get_stat_points_per_level", 2)) == 5, "Lv.1-20 grants +5 SP/Lv")
	_assert(int(cfg_mgr.call("get_stat_points_per_level", 20)) == 5, "Lv.20 grants +5 SP/Lv")
	_assert(int(cfg_mgr.call("get_stat_points_per_level", 21)) == 8, "Lv.21 grants +8 SP/Lv")
	_assert(int(cfg_mgr.call("get_stat_points_per_level", 50)) == 8, "Lv.50 grants +8 SP/Lv")
	_assert(int(cfg_mgr.call("get_stat_points_per_level", 51)) == 12, "Lv.51+ grants +12 SP/Lv")
	_assert(int(cfg_mgr.call("get_tier_evo_stat_points_bonus", 2)) == 10 and int(cfg_mgr.call("get_tier_evo_stat_points_bonus", 4)) == 15 and int(cfg_mgr.call("get_tier_evo_stat_points_bonus", 6)) == 20, "Tier Evo SP bonuses are +10 / +15 / +20")

	# Test allocating across bracket boundary (Base 1 -> 11 costs 10*1 = 10; 11 -> 12 costs 2!)
	save_mgr.call("add_stat_points", 5000)
	var sp_before: int = int(save_mgr.call("get_stat_points"))
	var res_10: Dictionary = save_mgr.call("allocate_stat_points", "PWR", 10) as Dictionary
	_assert(bool(res_10.get("ok", false)) and int(res_10.get("base_value", 0)) == 11 and int(res_10.get("spent", 0)) == 10, "PWR Base 1->11 costs 10 SP (1 pt each)")
	var res_11: Dictionary = save_mgr.call("allocate_stat_points", "PWR", 1) as Dictionary
	_assert(bool(res_11.get("ok", false)) and int(res_11.get("base_value", 0)) == 12 and int(res_11.get("spent", 0)) == 2, "PWR Base 11->12 costs 2 SP (escalated!)")

	# Test hard cap at Base 99
	var res_cap: Dictionary = save_mgr.call("allocate_stat_points", "PWR", 150) as Dictionary
	_assert(bool(res_cap.get("ok", false)) and int(res_cap.get("base_value", 0)) == 99, "PWR Base caps strictly at 99")
	var res_over: Dictionary = save_mgr.call("allocate_stat_points", "PWR", 1) as Dictionary
	_assert(not bool(res_over.get("ok", true)) and str(res_over.get("reason", "")) == "stat_maxed", "Cannot allocate past Base 99 (reason=stat_maxed)")

	# Reset refunds exact escalating spent points!
	save_mgr.call("add_gems", 50)
	var spent_total: int = sp_before - int(save_mgr.call("get_stat_points"))
	var reset_res: Dictionary = save_mgr.call("reset_stat_points") as Dictionary
	_assert(bool(reset_res.get("ok", false)) and int(reset_res.get("refunded_points", 0)) == spent_total, "Reset refunds exact escalating SP (%d == %d)" % [int(reset_res.get("refunded_points", 0)), spent_total])
	_assert(int(save_mgr.call("get_base_stat", "PWR")) == 1, "PWR Base resets cleanly to 1")

	# Test AURA = DEF (+1.5/pt, DR cap 55%), Skill CDR (-0.8%/pt, cap -40%), +6 Max HP/pt
	var hp_low_aura: int = int(save_mgr.computed_stats.get("max_hp", 0))
	var def_low: float = float(save_mgr.computed_stats.get("def_value", 0.0))
	var cdr_low: float = float(save_mgr.computed_stats.get("skill_cdr_pct", 0.0))

	save_mgr.call("add_stat_points", 3000)
	save_mgr.call("allocate_stat_points", "AURA", 30) # Base 1 -> 31 (plus x4 milestone bonus!)
	var total_aura: int = int(save_mgr.computed_stats.get("AURA", 0))
	var def_hi: float = float(save_mgr.computed_stats.get("def_value", 0.0))
	var dr_hi: float = float(save_mgr.computed_stats.get("def_damage_reduction_pct", 0.0))
	var cdr_hi: float = float(save_mgr.computed_stats.get("skill_cdr_pct", 0.0))
	var hp_hi: int = int(save_mgr.computed_stats.get("max_hp", 0))
	_assert(absf(def_hi - snappedf(float(total_aura) * 1.5, 0.1)) < 0.2 and def_hi > def_low, "AURA grants DEF +1.5/pt (AURA=%d -> DEF=%.1f)" % [total_aura, def_hi])
	_assert(dr_hi > 0.0 and dr_hi <= 0.5501, "AURA grants %% Damage Reduction capped at 55%% (DR=%.1f%%)" % (dr_hi * 100.0))
	_assert(cdr_hi > cdr_low and cdr_hi <= 0.4001, "AURA grants Skill CDR capped at -40%% (CDR=-%.1f%%)" % (cdr_hi * 100.0))
	_assert(hp_hi > hp_low_aura, "AURA increases Max HP (+6/pt: %d -> %d)" % [hp_low_aura, hp_hi])

	# Verify CharacterTab displays RO Base + Bonus, exact cost on [+], MAX 99 disabled, and DEF/%DR summary
	var char_scene: PackedScene = load("res://scenes/avatar/character_tab.tscn") as PackedScene
	var char_tab: Control = char_scene.instantiate() as Control
	root.add_child(char_tab)
	await process_frame
	var derived_lbl: Label = char_tab.get_node_or_null("%DerivedStatsLabel") as Label
	_assert(derived_lbl != null and derived_lbl.text.contains("DEF:") and derived_lbl.text.contains("ลดดาเมจ"), "CharacterTab displays DEF & % ลดดาเมจ summary")
	var btn_aura_1: Button = char_tab.find_child("BtnAlloc1_AURA", true, false) as Button
	var exp_aura_cost: int = int(save_mgr.call("get_next_stat_point_cost", "AURA"))
	_assert(btn_aura_1 != null and btn_aura_1.text.contains("ใช้ %d" % exp_aura_cost), "Stat [+] button shows exact escalating cost ('%s')" % (btn_aura_1.text if btn_aura_1 else "null"))
	char_tab.queue_free()


func _test_3_numeric_hp_and_ro_crit(save_mgr: Node, vfx_mgr: Node) -> void:
	print("--- 3. Numeric HP on ALL HP Bars + RO Assassin Crit Starburst VFX ---")
	var patrol_scene: PackedScene = load("res://scenes/soi_patrol/soi_patrol_tab.tscn") as PackedScene
	var patrol: Control = patrol_scene.instantiate() as Control
	root.add_child(patrol)
	await process_frame

	# Check formatting helpers
	_assert(str(patrol.call("format_hp_number", 1639.0)) == "1,639", "HP formats 1639 -> '1,639'")
	_assert(str(patrol.call("format_hp_number", 12400.0)) == "12.4K", "HP >= 10,000 formats compact '12.4K'")

	# Check Player overhead HP bar has white outlined HpTextLabel
	var p_bar: ProgressBar = patrol._player_hp_bar
	var p_lbl: Label = p_bar.get_node_or_null("HpTextLabel") as Label if p_bar != null else null
	_assert(p_lbl != null and p_lbl.text.contains("/") and p_lbl.get_theme_constant("outline_size") == 2, "Player overhead HP bar shows numeric HP with outline_size=2 ('%s')" % (p_lbl.text if p_lbl else "null"))

	# Check Swarm enemy overhead HP bar has numeric HP
	var front_e: Dictionary = patrol.call("_get_front_enemy") as Dictionary
	var e_bar: ProgressBar = front_e.get("hp_bar", null) as ProgressBar
	var e_lbl: Label = e_bar.get_node_or_null("HpTextLabel") as Label if e_bar != null else null
	_assert(e_lbl != null and e_lbl.text.contains("/"), "Swarm enemy overhead HP bar shows numeric HP ('%s')" % (e_lbl.text if e_lbl else "null"))

	# Check Boss HP bar has numeric HP
	patrol.call("_spawn_wave", 10)
	await process_frame
	var boss_e: Dictionary = patrol.call("_get_front_enemy") as Dictionary
	var b_bar: ProgressBar = boss_e.get("hp_bar", null) as ProgressBar
	var b_lbl: Label = b_bar.get_node_or_null("HpTextLabel") as Label if b_bar != null else null
	_assert(bool(boss_e.get("is_boss", false)) and b_lbl != null and b_lbl.text.contains("/"), "Stage Boss overhead HP bar shows numeric HP ('%s')" % (b_lbl.text if b_lbl else "null"))

	# Check AURA DEF actually reduces incoming combat damage
	var dmg_with_aura: Dictionary = patrol.call("apply_incoming_damage", 200.0, false, false) as Dictionary
	_assert(float(dmg_with_aura.get("def_reduced", 0.0)) > 0.0 and float(dmg_with_aura.get("damage_taken", 200.0)) < 200.0, "AURA DEF visibly reduces incoming damage (200 -> %.1f, reduced %.1f)" % [float(dmg_with_aura.get("damage_taken", 200.0)), float(dmg_with_aura.get("def_reduced", 0.0))])

	# Check RO Assassin Crit Starburst asset & staircase cascade
	_assert(ResourceLoader.exists("res://assets/sprites/vfx/ro_crit_burst.webp"), "ro_crit_burst.webp asset exists and loads")
	var crit_parent := Control.new()
	root.add_child(crit_parent)
	vfx_mgr.call("reset_crit_cascade")
	var c1: Control = vfx_mgr.call("spawn_ro_crit_damage", crit_parent, "1,250", Vector2(200, 300)) as Control
	var c2: Control = vfx_mgr.call("spawn_ro_crit_damage", crit_parent, "1,310", Vector2(200, 300)) as Control
	var c3: Control = vfx_mgr.call("spawn_ro_crit_damage", crit_parent, "1,490", Vector2(200, 300)) as Control
	_assert(c1 != null and c1.get_node_or_null("CritBurstSprite") != null and c1.get_node_or_null("CritTagLabel") != null and c1.get_node_or_null("CritDmgLabel") != null, "RO Crit popup spawns starburst sprite + CRIT! tag + oversized number")
	_assert(c2.position.y < c1.position.y and c3.position.y < c2.position.y and c2.position.x > c1.position.x, "Consecutive crits cascade diagonally upward in RO Katar staircase")

	crit_parent.queue_free()
	patrol.queue_free()


func _test_4_crew_and_merc_overhead_damage(save_mgr: Node) -> void:
	print("--- 4. Crew & Hired Mercenary Elemental Overhead Damage Numbers ---")
	save_mgr.call("add_cash", 1000000)
	for cid in ["crew_oliang_kid", "crew_somtum_auntie", "crew_tech_student", "crew_win_moto", "crew_fortune_teller"]:
		save_mgr.call("upgrade_crew_member", cid)

	var patrol_scene: PackedScene = load("res://scenes/soi_patrol/soi_patrol_tab.tscn") as PackedScene
	var patrol: Control = patrol_scene.instantiate() as Control
	root.add_child(patrol)
	await process_frame

	var front: Dictionary = patrol.call("_get_front_enemy") as Dictionary
	if not front.is_empty():
		front["max_hp"] = 50000.0
		front["hp"] = 50000.0

	var batch_1: Array[Dictionary] = [
		{"id": "crew_somtum_auntie", "tag": "พิษ", "col": Color("#4ADE80")},
		{"id": "crew_tech_student", "tag": "ไฟ", "col": Color("#FB923C")},
		{"id": "crew_oliang_kid", "tag": "เย็น", "col": Color("#38BDF8")},
	]
	for chk in batch_1:
		var cid: String = str(chk["id"])
		var res: Dictionary = patrol.call("trigger_crew_attack_for_test", cid, true) as Dictionary
		var fl: Label = patrol.floating_text_layer.get_node_or_null("CrewDmgFloat_%s" % cid) as Label
		var crew_n: Node2D = patrol.call("_find_crew_sprite_node", cid) as Node2D
		var ok_pos: bool = fl != null and crew_n != null and absf((fl.position.x + 30.0) - crew_n.position.x) <= 12.0 and fl.position.y < crew_n.position.y
		_assert(bool(res.get("ok", false)) and fl != null and fl.text.contains(str(chk["tag"])) and ok_pos, "Crew %s spawns '%s' damage directly above its head" % [cid, fl.text if fl != null else "null"])

	# Swap in crew_win_moto & crew_fortune_teller into active 3-NPC formation (Patch J 3+2 rule)
	var net_svc: Node = root.get_node_or_null("/root/NetworkService")
	if net_svc != null:
		net_svc.call("toggle_crew_deploy", "crew_oliang_kid")
		net_svc.call("toggle_crew_deploy", "crew_somtum_auntie")
		net_svc.call("toggle_crew_deploy", "crew_win_moto")
		net_svc.call("toggle_crew_deploy", "crew_fortune_teller")
	else:
		save_mgr.call("toggle_crew_deploy", "crew_oliang_kid")
		save_mgr.call("toggle_crew_deploy", "crew_somtum_auntie")
		save_mgr.call("toggle_crew_deploy", "crew_win_moto")
		save_mgr.call("toggle_crew_deploy", "crew_fortune_teller")
	await process_frame

	var batch_2: Array[Dictionary] = [
		{"id": "crew_win_moto", "tag": "ชน!", "col": Color("#FACC15")},
		{"id": "crew_fortune_teller", "tag": "สาป", "col": Color("#C084FC")},
	]
	for chk in batch_2:
		var cid: String = str(chk["id"])
		var res: Dictionary = patrol.call("trigger_crew_attack_for_test", cid, true) as Dictionary
		var fl: Label = patrol.floating_text_layer.get_node_or_null("CrewDmgFloat_%s" % cid) as Label
		var crew_n: Node2D = patrol.call("_find_crew_sprite_node", cid) as Node2D
		var ok_pos: bool = fl != null and crew_n != null and absf((fl.position.x + 30.0) - crew_n.position.x) <= 12.0 and fl.position.y < crew_n.position.y
		_assert(bool(res.get("ok", false)) and fl != null and fl.text.contains(str(chk["tag"])) and ok_pos, "Crew %s spawns '%s' damage directly above its head" % [cid, fl.text if fl != null else "null"])

	# Test real Hired Soi Mercenary overhead Gold damage popup (Patch J + Patch K integration)
	if net_svc != null:
		net_svc.call("bid_hire_mercenary", "merc_daeng_bireley")
		await process_frame
		var merc_atk: Dictionary = patrol.call("trigger_mercenary_attack_for_test", "merc_daeng_bireley") as Dictionary
		var merc_fl: Label = patrol.floating_text_layer.get_node_or_null("CrewDmgFloat_merc_daeng_bireley") as Label
		var merc_node: Node2D = patrol.call("_find_crew_sprite_node", "merc_daeng_bireley") as Node2D
		var merc_ok: bool = bool(merc_atk.get("ok", false)) and merc_fl != null and merc_node != null and (merc_fl.get_meta("crew_dmg_color") as Color).is_equal_approx(Color("#FDE047")) and merc_fl.position.y < merc_node.position.y
		_assert(merc_ok, "Hired Soi Mercenary spawns Gold '%s' overhead damage above its head" % (merc_fl.text if merc_fl != null else "null"))
	else:
		var merc_lbl: Label = patrol.call("_spawn_crew_overhead_damage", "hired_merc", 420.0, "", Color("#FDE047")) as Label
		_assert(merc_lbl != null and merc_lbl.text == "-420" and (merc_lbl.get_meta("crew_dmg_color") as Color).is_equal_approx(Color("#FDE047")), "Hired Mercenary spawns Gold '-420' overhead damage popup")

	patrol.queue_free()


func _test_5_manual_skills_tab_and_icon_hud(save_mgr: Node) -> void:
	print("--- 5. Manual Skills Default + AUTO Toggle + Dedicated 'สกิล' Tab + Icon-First HUD ---")
	save_mgr.call("reset_save")
	save_mgr.state["onboarding_completed"] = true
	save_mgr.state["level"] = 25
	save_mgr.state["tier"] = 3
	save_mgr.call("add_cash", 430905)
	save_mgr.call("add_gems", 36)
	save_mgr.call("recalculate_stats")

	# 5a. CombatMovesBar manual default, AUTO toggle, 64x64 icon-first buttons, AURA CDR
	var bar_scene: PackedScene = load("res://scenes/soi_patrol/combat_moves_bar.tscn") as PackedScene
	var bar: Control = bar_scene.instantiate() as Control
	root.add_child(bar)
	await process_frame

	_assert(not bool(bar.call("is_auto_cast_enabled")), "Active skills default to MANUAL casting (AUTO OFF)")
	var trig_state: Dictionary = {"count": 0}
	bar.connect("move_triggered", func(_m: Dictionary, _lv: int) -> void: trig_state["count"] = int(trig_state["count"]) + 1)
	bar.call("tick_auto_cast")
	_assert(int(trig_state["count"]) == 0, "tick_auto_cast() does NOT cast when AUTO is OFF")

	var auto_btn: Button = bar.find_child("BtnToggleAutoCast", true, false) as Button
	_assert(auto_btn != null and auto_btn.text.contains("ปิด"), "AUTO toggle pill displays 'AUTO: ปิด' by default")

	var slot0: Button = bar.find_child("SkillSlotBtn_0", true, false) as Button
	_assert(slot0 != null and slot0.custom_minimum_size == Vector2(64, 64) and slot0.text == "", "Combat skill button is 64x64 icon-first with NO crammed text")
	_assert(slot0.get_node_or_null("SkillIcon") != null and slot0.get_node_or_null("LvBadge") != null and slot0.get_node_or_null("CooldownOverlay") != null and slot0.get_node_or_null("CooldownSecondsLabel") != null, "Skill icon button has WebP icon, Lv badge, dark CD overlay, and CD seconds label")

	# Manual tap fires skill and shows cooldown overlay + seconds
	var trig_res: Dictionary = bar.call("trigger_slot", 0) as Dictionary
	_assert(bool(trig_res.get("ok", false)) and int(trig_state["count"]) == 1, "Manual tap triggers active skill immediately")
	var cd_lbl: Label = slot0.get_node_or_null("CooldownSecondsLabel") as Label
	_assert(cd_lbl != null and cd_lbl.visible and cd_lbl.text.ends_with("s"), "Cooldown seconds display visibly after casting ('%s')" % (cd_lbl.text if cd_lbl else "null"))

	# Toggle AUTO ON and verify auto-cast fires another slot
	bar.call("set_auto_cast_enabled", true)
	_assert(bool(bar.call("is_auto_cast_enabled")) and auto_btn.text.contains("เปิด"), "AUTO toggle switches cleanly to 'AUTO: เปิด'")
	bar._aura_gauge = 100.0
	bar.call("tick_auto_cast")
	_assert(int(trig_state["count"]) == 2, "tick_auto_cast() casts active skill when AUTO is ON")

	# Verify AURA CDR visibly reduces skill cooldown
	var cd_no_aura: float = float(bar.call("get_effective_move_cooldown", {"cd_sec": 10.0}))
	save_mgr.call("add_stat_points", 500)
	save_mgr.call("allocate_stat_points", "AURA", 20)
	var cd_with_aura: float = float(bar.call("get_effective_move_cooldown", {"cd_sec": 10.0}))
	_assert(cd_with_aura < cd_no_aura, "AURA visibly reduces skill cooldown (%.1fs -> %.1fs)" % [cd_no_aura, cd_with_aura])

	# 5b. Dedicated "สกิล" tab inside CharacterTab (upgrade & equip into 3 slots)
	var char_scene: PackedScene = load("res://scenes/avatar/character_tab.tscn") as PackedScene
	var char_tab: Control = char_scene.instantiate() as Control
	root.add_child(char_tab)
	await process_frame

	var btn_skills_tab: Button = char_tab.find_child("BtnSubTab_skills", true, false) as Button
	_assert(btn_skills_tab != null and btn_skills_tab.text == "สกิล", "Dedicated 'สกิล' sub-tab exists in CharacterTab")
	char_tab.call("select_sub_tab", "skills")
	await process_frame
	_assert(str(char_tab.call("get_active_sub_tab")) == "skills", "Switching to 'skills' sub-tab works cleanly")
	var skills_card: Control = char_tab.find_child("ActiveSkillsTabCard", true, false) as Control
	_assert(skills_card != null and skills_card.visible, "ActiveSkillsTabCard is visible on 'สกิล' sub-tab")
	var btn_up_move: Button = char_tab.find_child("BtnUpgradeMove_hot_oliang_splash", true, false) as Button
	var btn_eq_move: Button = char_tab.find_child("BtnEquipMove_hot_oliang_splash_Slot2", true, false) as Button
	_assert(btn_up_move != null and btn_eq_move != null, "Skills tab renders upgrade and 3-slot equip buttons for skills")
	btn_up_move.pressed.emit()
	_assert(int(save_mgr.call("get_combat_move_level", "hot_oliang_splash")) == 2, "Upgrading skill from 'สกิล' tab levels it up (Lv.1 -> Lv.2)")
	btn_eq_move.pressed.emit()
	var eq_moves: Array = save_mgr.call("get_equipped_moves") as Array
	_assert(str(eq_moves[2]) == "hot_oliang_splash", "Equipping skill from 'สกิล' tab swaps it into Slot 3")

	# 5c. Top HUD Icon-First Resource Bar (Cash / Gems / Steal / Fight WebP icons, no "Cash:" / "Gems:" text)
	var main_scene: PackedScene = load("res://scenes/main/main.tscn") as PackedScene
	var main_ui: Control = main_scene.instantiate() as Control
	root.add_child(main_ui)
	await process_frame

	var cash_lbl: Label = main_ui.get_node_or_null("%CashLabel") as Label
	var gems_lbl: Label = main_ui.get_node_or_null("%GemsLabel") as Label
	var stam_lbl: Label = main_ui.get_node_or_null("%StaminaLabel") as Label
	_assert(cash_lbl != null and not cash_lbl.text.contains("Cash") and cash_lbl.text.contains("K"), "Top HUD Cash uses compact format without 'Cash:' label ('%s')" % (cash_lbl.text if cash_lbl else "null"))
	_assert(gems_lbl != null and not gems_lbl.text.contains("Gems") and gems_lbl.text == "36", "Top HUD Gems uses icon-first number without 'Gems:' label ('%s')" % (gems_lbl.text if gems_lbl else "null"))
	_assert(main_ui.find_child("IconCash", true, false) != null and main_ui.find_child("IconGem", true, false) != null and main_ui.find_child("IconSteal", true, false) != null and main_ui.find_child("IconFight", true, false) != null, "Top HUD mounts Cash, Gem, Steal, and Fight WebP TextureRect icons")
	_assert(stam_lbl != null and stam_lbl.text.contains("10/10"), "Top HUD Steal shows 10/10 charges ('%s')" % (stam_lbl.text if stam_lbl else "null"))

	main_ui.queue_free()
	char_tab.queue_free()
	bar.queue_free()
