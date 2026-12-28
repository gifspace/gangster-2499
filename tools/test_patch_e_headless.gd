extends SceneTree

## Headless E2E QA for Patch E:
## 1. 11 Thai street animals present in game_config.json + stage filtering (cinema_bat St3+, runaway_buffalo St4+)
## 2. Integer +1 stat system with Stat Level & Stat EXP (no % stat values), auto-level signal, Cash training
## 3. Player Max HP formula, Knockout 3s respawn (zero loss), double Wave 1 KO safe stage drop
## 4. Max-4 swarm cap & 2-lane PatrolStagePanel height (~42% screen height)
## 5. Scaling Enemy EXP & Cash formulas across Stage 1 / 5 / 10 (Wave 9 x2.5/x2.0, Wave 10 x5.0/x4.0)
## 6. Debug panel (DBG) hidden by default, short Thai bottom nav labels, HTML loader Sarabun font check

var _passed: int = 0
var _errors: Array[String] = []


func _init() -> void:
	call_deferred("_run_tests")


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("PASS: %s" % msg)
	else:
		_errors.append(msg)
		print("FAIL: %s" % msg)


func _run_tests() -> void:
	print("=== PATCH E HEADLESS QA START ===")
	var cfg: Node = root.get_node_or_null("ConfigManager")
	var save: Node = root.get_node_or_null("SaveManager")
	var net: Node = root.get_node_or_null("NetworkService")
	var bus: Node = root.get_node_or_null("EventBus")
	_assert(cfg != null and save != null and net != null and bus != null, "Autoloads loaded cleanly")
	if cfg == null or save == null or net == null or bus == null:
		quit(1)
		return

	save.call("reset_save")
	save.call("add_cash", 100000)

	# 1. 11 Thai street animals & stage filtering
	var animals: Array = cfg.call("get_idle_animal_enemies")
	var animal_ids: Array[String] = []
	for a in animals:
		animal_ids.append(str((a as Dictionary).get("id", "")))
	_assert(animals.size() == 11, "game_config.json has exactly 11 street animals (got %d)" % animals.size())
	var required_new: Array[String] = [
		"soi_dog", "stray_cat", "black_crow", "fighting_cock", "sewer_rat",
		"canal_monitor", "guard_goose", "temple_monkey", "mosquito_swarm", "cinema_bat", "runaway_buffalo",
	]
	var missing_a: Array[String] = []
	for aid in required_new:
		if not animal_ids.has(aid):
			missing_a.append(aid)
	_assert(missing_a.is_empty(), "All 11 Thai animal IDs present (missing: %s)" % ", ".join(missing_a))

	# Task 3.2: Verify all 11 street animal .webp sprites exist & load as valid Texture2D
	var missing_tex: Array[String] = []
	for a in animals:
		var ad: Dictionary = a as Dictionary
		var sp: String = str(ad.get("sprite_path", ""))
		if sp.is_empty() or not ResourceLoader.exists(sp):
			missing_tex.append(str(ad.get("id", "?")))
			continue
		var tex: Texture2D = load(sp) as Texture2D
		if tex == null or tex.get_width() <= 0 or tex.get_height() <= 0:
			missing_tex.append(str(ad.get("id", "?")))
	_assert(missing_tex.is_empty(), "Task 3.2: All 11 street animal sprites load cleanly as Texture2D (missing: %s)" % ", ".join(missing_tex))

	var st1_ids: Array[String] = []
	for e in (cfg.call("get_idle_enemies_for_stage", 1) as Array):
		st1_ids.append(str((e as Dictionary).get("id", "")))
	_assert(not st1_ids.has("cinema_bat") and not st1_ids.has("runaway_buffalo"), "cinema_bat & runaway_buffalo locked out on Stage 1")
	var st3_ids: Array[String] = []
	for e in (cfg.call("get_idle_enemies_for_stage", 3) as Array):
		st3_ids.append(str((e as Dictionary).get("id", "")))
	_assert(st3_ids.has("cinema_bat") and not st3_ids.has("runaway_buffalo"), "cinema_bat unlocks Stage 3+, runaway_buffalo still locked")
	var st4_ids: Array[String] = []
	for e in (cfg.call("get_idle_enemies_for_stage", 4) as Array):
		st4_ids.append(str((e as Dictionary).get("id", "")))
	_assert(st4_ids.has("runaway_buffalo"), "runaway_buffalo unlocks Stage 4+")

	# 2. Integer +1 Stat Level & Stat EXP system
	var mastery_pwr_0: Dictionary = save.call("get_stat_mastery", "PWR")
	_assert(int(mastery_pwr_0.get("level", 0)) == 1 and int(mastery_pwr_0.get("exp", -1)) == 0, "PWR mastery starts at {level: 1, exp: 0}")
	_assert(int(mastery_pwr_0.get("exp_to_next", 0)) == 60, "stat_exp_to_next(1) == round(60 * 1^1.25) == 60")
	_assert(int(cfg.call("get_stat_exp_to_next", 2)) == int(round(60.0 * pow(2.0, 1.25))), "stat_exp_to_next(2) matches formula")

	var leveled_events: Array[String] = []
	bus.connect("stat_mastery_leveled_up", func(sk: String, _lv: int, _val: int) -> void:
		leveled_events.append(sk)
	)
	var pwr_before: int = int((save.get("computed_stats") as Dictionary).get("PWR", 0))
	var typeof_pwr: int = typeof((save.get("computed_stats") as Dictionary).get("PWR"))
	_assert(typeof_pwr == TYPE_INT, "computed_stats.PWR is strictly TYPE_INT (no float %)")
	var exp_res: Dictionary = net.call("grant_stat_exp", "PWR", 65)
	_assert(bool(exp_res.get("ok", false)) and int(exp_res.get("levels_up", 0)) == 1 and int(exp_res.get("level", 0)) == 2, "Granting 65 PWR EXP auto-levels PWR Lv.1 -> Lv.2 with 5 overflow EXP")
	var pwr_after_exp: int = int((save.get("computed_stats") as Dictionary).get("PWR", 0))
	_assert(pwr_after_exp == pwr_before + 1 and leveled_events.has("PWR"), "PWR flat integer increased by +1 and emitted stat_mastery_leveled_up")

	var tr_res: Dictionary = net.call("train_stat", "PWR")
	_assert(bool(tr_res.get("ok", false)) and int(tr_res.get("stat_level", 0)) == 3 and int(tr_res.get("total_value", 0)) == pwr_after_exp + 1, "Cash training grants instant +1 PWR Stat Level")

	# Check CharacterTab stat labels contain no '%'
	var char_packed: PackedScene = load("res://scenes/avatar/character_tab.tscn") as PackedScene
	var char_inst: Node = char_packed.instantiate()
	root.add_child(char_inst)
	await process_frame
	var val_labels: Dictionary = char_inst.get("_stat_value_labels") as Dictionary
	var any_pct: bool = false
	for sk in val_labels.keys():
		var txt: String = (val_labels[sk] as Label).text
		if txt.contains("%"):
			any_pct = true
	_assert(val_labels.size() == 6 and not any_pct, "All 6 stat value labels in CharacterTab display flat integers (zero '%' symbols)")
	char_inst.queue_free()

	# 3. Scaling Enemy EXP & Cash across Stage 1, 5, 10
	var s1w1_exp: int = int(cfg.call("compute_enemy_exp_reward", 1, 1))
	var s5w1_exp: int = int(cfg.call("compute_enemy_exp_reward", 5, 1))
	var s10w1_exp: int = int(cfg.call("compute_enemy_exp_reward", 10, 1))
	var s1w1_cash: int = int(cfg.call("compute_enemy_cash_reward", 1, 1))
	var s5w1_cash: int = int(cfg.call("compute_enemy_cash_reward", 5, 1))
	var s10w1_cash: int = int(cfg.call("compute_enemy_cash_reward", 10, 1))
	_assert(s1w1_exp == 18 and s5w1_exp == int(round(18.0 * pow(1.22, 4.0))) and s10w1_exp == int(round(18.0 * pow(1.22, 9.0))), "Enemy EXP scales smoothly Stage 1(%d) -> 5(%d) -> 10(%d)" % [s1w1_exp, s5w1_exp, s10w1_exp])
	_assert(s1w1_cash == 25 and s5w1_cash == int(round(25.0 * pow(1.25, 4.0))) and s10w1_cash == int(round(25.0 * pow(1.25, 9.0))), "Enemy Cash scales smoothly Stage 1(%d) -> 5(%d) -> 10(%d)" % [s1w1_cash, s5w1_cash, s10w1_cash])

	var s5w9_exp: int = int(cfg.call("compute_enemy_exp_reward", 5, 9))
	var s5w9_expected: int = int(round(18.0 * pow(1.22, 4.0) * (1.0 + 0.08 * 8.0) * 2.5))
	var s5w10_exp: int = int(cfg.call("compute_enemy_exp_reward", 5, 10))
	var s5w10_expected: int = int(round(18.0 * pow(1.22, 4.0) * (1.0 + 0.08 * 9.0) * 5.0))
	_assert(s5w9_exp == s5w9_expected and s5w10_exp == s5w10_expected, "Wave 9 Rival (x2.5 EXP) & Wave 10 Boss (x5.0 EXP) match formulas")

	# 4. Player HP Formula, Swarm Max-4 Cap, Death & 3s Respawn + Double Wave 1 KO stage drop
	save.call("reset_save")
	var st_stats: Dictionary = save.get("computed_stats") as Dictionary
	var expected_hp: int = 100 + (1 * 18) + (int(st_stats.get("PWR", 1)) * 6) + (int(st_stats.get("AURA", 1)) * 4)
	_assert(int(save.call("get_player_max_hp")) == expected_hp, "Player max_hp formula exact: 100 + lv*18 + PWR*6 + AURA*4 == %d" % expected_hp)

	net.call("sync_stage", 3)
	save.call("add_cash", 777)
	var patrol_packed: PackedScene = load("res://scenes/soi_patrol/soi_patrol_tab.tscn") as PackedScene
	var patrol_inst: Node = patrol_packed.instantiate()
	root.add_child(patrol_inst)
	await process_frame

	var stage_panel: Control = patrol_inst.get_node_or_null("%PatrolStagePanel") as Control
	_assert(stage_panel != null and stage_panel.custom_minimum_size.y >= 390.0, "PatrolStagePanel taller for 2-lane combat (min height %.0fpx)" % (stage_panel.custom_minimum_size.y if stage_panel != null else 0.0))

	# Test max-4 swarm cap
	for _i in range(8):
		patrol_inst.call("force_spawn_swarm_enemy")
	_assert(int(patrol_inst.call("get_active_enemy_count")) <= 4 and int(patrol_inst.call("get_max_active_enemies")) == 4, "Swarm cap strictly limits active enemies to <= 4 (got %d)" % int(patrol_inst.call("get_active_enemy_count")))

	# Knockout #1 on Wave 1 -> zero Cash loss, 3s respawn at 100% HP
	var cash_before_ko: int = int((save.get("state") as Dictionary).get("cash", 0))
	var ko1: Dictionary = patrol_inst.call("apply_incoming_damage", 99999.0, false, false)
	_assert(bool(ko1.get("knocked_out", false)) and bool(patrol_inst.call("is_knocked_out")), "Lethal hit triggers Knockout State")
	_assert(absf(float(patrol_inst.call("get_knockout_remaining")) - 3.0) < 0.1, "Knockout countdown starts at 3.0s")
	patrol_inst.call("tick_combat_for_test", 3.1)
	_assert(not bool(patrol_inst.call("is_knocked_out")) and is_equal_approx(float(patrol_inst.call("get_player_hp")), float(patrol_inst.call("get_player_max_hp"))), "After 3s respawn, player recovers to 100% HP")
	_assert(int((save.get("state") as Dictionary).get("cash", 0)) == cash_before_ko, "Knockout causes zero loss of Cash")
	_assert(int(save.call("get_current_stage")) == 3, "First KO on Wave 1 keeps Stage 3")

	# Knockout #2 on Wave 1 -> drops 1 safe stage down (Stage 3 -> Stage 2)
	patrol_inst.call("apply_incoming_damage", 99999.0, false, false)
	patrol_inst.call("tick_combat_for_test", 3.1)
	_assert(int(save.call("get_current_stage")) == 2, "Double KO on Wave 1 safely drops Stage 3 -> Stage 2")

	# Task 1.1 regression: Snapshot iteration — Enemy #1 dies from Bleed DoT mid-loop without skipping #2 & #3
	patrol_inst.call("_clear_active_enemies")
	for _s in range(3):
		patrol_inst.call("force_spawn_swarm_enemy")
	var active_arr: Array = patrol_inst.get("_active_enemies") as Array
	if active_arr.size() >= 3:
		var e0: Dictionary = active_arr[0] as Dictionary
		var e1: Dictionary = active_arr[1] as Dictionary
		var e2: Dictionary = active_arr[2] as Dictionary
		e0["hp"] = 1.0
		e0["bleed_sec"] = 2.0
		e0["bleed_dps"] = 100.0
		e1["x"] = 420.0
		e1["stop_x"] = 228.0
		e2["x"] = 440.0
		e2["stop_x"] = 248.0
		var e1_x_before: float = float(e1["x"])
		var e2_x_before: float = float(e2["x"])
		patrol_inst.call("tick_combat_for_test", 0.1)
		_assert(
			float(e1["x"]) < e1_x_before and float(e2["x"]) < e2_x_before,
			"Task 1.1: Enemy #1 dying from Bleed DoT mid-loop does not skip updating Enemy #2 & #3"
		)
	else:
		_assert(false, "Task 1.1: Expected 3 spawned enemies for snapshot iteration test")

	# Task 2.3 regression: KO -> debug_jump_to_boss_and_hit() must hide KO visuals & reset avatar rotation
	var am_item: Dictionary = cfg.call("create_equipment_instance", "am_benjapakee_soiluek") as Dictionary
	if not am_item.is_empty():
		save.call("add_item_to_inventory", am_item)
		save.call("equip_item", str(am_item.get("uid", "")))
	patrol_inst.call("apply_incoming_damage", 99999.0, false, false)
	patrol_inst.call("apply_incoming_damage", 99999.0, false, false)
	var p_av_ko: Node2D = patrol_inst.get_node_or_null("%PlayerAvatar") as Node2D
	if p_av_ko != null:
		p_av_ko.rotation_degrees = -82.0
	patrol_inst.call("debug_jump_to_boss_and_hit", "cheat_death")
	var ko_ov: Control = patrol_inst.get("_ko_overlay") as Control
	var dizzy_l: Label = patrol_inst.get("_dizzy_label") as Label
	_assert(
		not bool(patrol_inst.call("is_knocked_out"))
		and (ko_ov == null or not ko_ov.visible)
		and (dizzy_l == null or not dizzy_l.visible)
		and (p_av_ko == null or is_equal_approx(p_av_ko.rotation_degrees, 0.0)),
		"Task 2.3: debug_jump_to_boss_and_hit() resets KO overlay, dizzy label & avatar rotation"
	)
	patrol_inst.queue_free()

	# Task 1.5 regression: add_stat_exp() auto-level persists across load_game() reload
	save.call("reset_save")
	var agi_before_lvl: int = int((save.call("get_stat_mastery", "AGI") as Dictionary).get("level", 1))
	var agi_req: int = int(save.call("get_stat_exp_to_next", agi_before_lvl))
	save.call("add_stat_exp", "AGI", agi_req + 5)
	var reloaded_ok: bool = bool(save.call("load_game"))
	var agi_after_reload: int = int((save.call("get_stat_mastery", "AGI") as Dictionary).get("level", 1))
	_assert(reloaded_ok and agi_after_reload == agi_before_lvl + 1, "Task 1.5: add_stat_exp() auto-level persists to disk and survives load_game() reload")

	# Task 3.1 regression: CharacterTab._format_mod_summary & CodexPanel use flat integers (no '%' or '.1f' on base stats)
	var ct_packed: PackedScene = load("res://scenes/avatar/character_tab.tscn") as PackedScene
	var ct_inst: Node = ct_packed.instantiate()
	root.add_child(ct_inst)
	await process_frame
	var mod_txt: String = str(ct_inst.call("_format_mod_summary", {"PWR": 8, "DEX": 3, "crit_pct": 0.15}))
	_assert(mod_txt.contains("PWR +8") and not mod_txt.contains("PWR +8%") and mod_txt.contains("crit_pct +15%"), "Task 3.1: CharacterTab._format_mod_summary uses flat integers for base stats and '%%' only for _pct (%s)" % mod_txt)
	ct_inst.queue_free()

	var codex_packed: PackedScene = load("res://scenes/avatar/codex_panel.tscn") as PackedScene
	var codex_inst: Node = codex_packed.instantiate()
	root.add_child(codex_inst)
	await process_frame
	codex_inst.call("refresh")
	var codex_lbl: Label = codex_inst.get_node_or_null("%BonusLabel") as Label
	var codex_txt: String = codex_lbl.text if codex_lbl != null else ""
	_assert(not codex_txt.is_empty() and not codex_txt.contains(".0") and not codex_txt.contains(".5"), "Task 3.1: CodexPanel permanent stat bonuses render as flat integers without decimals")
	codex_inst.queue_free()

	# 5. Main shell: DBG hidden by default + short Thai nav labels
	var main_packed: PackedScene = load("res://scenes/main/main.tscn") as PackedScene
	var main_inst: Node = main_packed.instantiate()
	root.add_child(main_inst)
	await process_frame
	var dbg_panel: Control = main_inst.get_node_or_null("%DebugBarPanel") as Control
	_assert(dbg_panel != null and not dbg_panel.visible, "DebugBarPanel (DBG) is hidden by default")
	var nav_bar: HBoxContainer = main_inst.get_node_or_null("%NavBar") as HBoxContainer
	var nav_labels: Array[String] = []
	if nav_bar != null:
		for ch in nav_bar.get_children():
			if ch is Button:
				nav_labels.append((ch as Button).text)
	_assert(nav_labels == ["ซอย", "ตัวละคร", "งาน", "ตีกัน", "แชต"], "Bottom nav labels match short Thai set: %s" % str(nav_labels))
	main_inst.queue_free()

	# 6. HTML Loader Thai font check (custom_shell.html)
	var html_file := FileAccess.open("res://custom_shell.html", FileAccess.READ)
	var html_text: String = html_file.get_as_text() if html_file != null else ""
	_assert(html_text.contains("fonts.googleapis.com/css2?family=Sarabun") and html_text.contains("font-family: 'Sarabun'"), "custom_shell.html loads Google Fonts Sarabun and applies to loader overlay")

	if _errors.is_empty():
		print("=== ALL PATCH E HEADLESS TESTS PASSED (%d/%d PASS, 0 ERRORS) ===" % [_passed, _passed])
		quit(0)
	else:
		print("=== PATCH E HEADLESS TESTS FAILED (%d errors) ===" % _errors.size())
		quit(1)
