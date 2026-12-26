extends SceneTree

## Headless E2E QA for Patch F:
## 1. VfxManager & RevealCutsceneModal load cleanly (C/B/A/S/LEGEND/MYTHIC, tap-to-skip, hitstop, shockwaves, HUD orbs)
## 2. StealTimingModal zone math scales accurately with integer DEX & target anti_steal
## 3. All 5 Gang Crew members & Lv.10 / 25 / 50 x2 Milestones compute accurately (stats & crew + visible mini sprites)
## 4. Leave Boss / Fight Boss toggle ("ฟาร์มซอยหาทุน" looping Waves 1-8 + [ท้าชนบอส Stage X]) + Perfect Counter QTE + Passing Bonus Cart + 3s Activity Bonus
## 5. Wanted Poster triggers on 3 consecutive steals via NetworkService & claims bounty on Wave 9 / Raid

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
	print("=== PATCH F HEADLESS QA START ===")
	var cfg: Node = root.get_node_or_null("ConfigManager")
	var save: Node = root.get_node_or_null("SaveManager")
	var net: Node = root.get_node_or_null("NetworkService")
	var bus: Node = root.get_node_or_null("EventBus")
	var vfx: Node = root.get_node_or_null("VfxManager")
	_assert(cfg != null and save != null and net != null and bus != null and vfx != null, "All autoloads including VfxManager loaded cleanly")
	if cfg == null or save == null or net == null or bus == null or vfx == null:
		quit(1)
		return

	save.call("reset_save")
	save.call("add_cash", 500000)

	# --- 1. VfxManager & RevealCutsceneModal ---
	var reveal_modal: Control = vfx.call("get_or_create_reveal_modal") as Control
	_assert(reveal_modal != null, "RevealCutsceneModal instantiates cleanly via VfxManager")
	for rar in ["C", "B", "A", "S", "LEGEND", "MYTHIC"]:
		var open_res: Dictionary = vfx.call("open_reveal_cutscene", {
			"source": "shard_craft",
			"rarity": rar,
			"title": "ทดสอบระดับ %s" % rar,
			"detail": "ตรวจสอบอนิเมชัน %s" % rar,
		}) as Dictionary
		_assert(bool(open_res.get("ok", false)) and str(open_res.get("rarity", "")) == rar, "RevealCutsceneModal opens cleanly for rarity %s" % rar)
		reveal_modal.call("fast_forward_reveal")
		_assert(bool(reveal_modal.call("is_revealed")), "RevealCutsceneModal tap/fast-forward reveals %s cleanly" % rar)
	reveal_modal.visible = false

	var hitstop_before: int = int(vfx.call("get_hitstop_count"))
	vfx.call("trigger_hitstop", 0.04)
	_assert(int(vfx.call("get_hitstop_count")) == hitstop_before + 1, "VfxManager.trigger_hitstop(0.04) registers cleanly")

	var vfx_before: int = int(vfx.call("get_vfx_spawn_count"))
	var scratch_node := Node2D.new()
	root.add_child(scratch_node)
	vfx.call("spawn_impact_starburst", scratch_node, Vector2(100, 100), Color("#fde047"), true)
	vfx.call("spawn_shockwave_ring", scratch_node, Vector2(100, 100), Color("#f97316"), 110.0)
	vfx.call("spawn_hud_magnet_orbs", Vector2(220, 320), true, 3)
	vfx.call("spawn_punchy_damage_text", scratch_node, "999", Vector2(120, 120), Color("#fde047"), 22, true, 0.5)
	_assert(int(vfx.call("get_vfx_spawn_count")) >= vfx_before + 4, "VfxManager spawns starburst, shockwave, HUD orbs, and punchy damage text")
	scratch_node.queue_free()

	# --- 2. StealTimingModal Zone Math (DEX widens Green/Gold, anti_steal speeds needle) ---
	var steal_scene: PackedScene = load("res://scenes/soi_patrol/steal_timing_modal.tscn") as PackedScene
	_assert(steal_scene != null, "steal_timing_modal.tscn loads cleanly")
	var steal_modal: Control = steal_scene.instantiate() as Control
	root.add_child(steal_modal)
	await process_frame

	var low_dex_layout: Dictionary = steal_modal.call("compute_zone_layout", 1, 0.0) as Dictionary
	var high_dex_layout: Dictionary = steal_modal.call("compute_zone_layout", 25, 0.0) as Dictionary
	var anti_steal_layout: Dictionary = steal_modal.call("compute_zone_layout", 10, 0.40) as Dictionary
	var no_anti_layout: Dictionary = steal_modal.call("compute_zone_layout", 10, 0.0) as Dictionary

	_assert(float(high_dex_layout["green_width"]) > float(low_dex_layout["green_width"]), "Higher DEX widens Green steal zone (%.3f > %.3f)" % [float(high_dex_layout["green_width"]), float(low_dex_layout["green_width"])])
	_assert(float(high_dex_layout["gold_width"]) > float(low_dex_layout["gold_width"]), "Higher DEX widens Gold sweet spot (%.3f > %.3f)" % [float(high_dex_layout["gold_width"]), float(low_dex_layout["gold_width"])])
	_assert(float(anti_steal_layout["sweep_duration_sec"]) < float(no_anti_layout["sweep_duration_sec"]), "Target anti_steal amulet speeds up timing needle (%.2fs < %.2fs)" % [float(anti_steal_layout["sweep_duration_sec"]), float(no_anti_layout["sweep_duration_sec"])])
	_assert(str(steal_modal.call("evaluate_needle", 0.02, low_dex_layout)) == "red", "Blind edge spam (pos=0.02) lands in Red (Caught)")
	_assert(str(steal_modal.call("evaluate_needle", 0.50, low_dex_layout)) == "gold", "Center sweet spot (pos=0.50) lands in Gold (x1.5 drop)")
	var mid_green_pos: float = float(low_dex_layout["green_start"]) + 0.02
	_assert(str(steal_modal.call("evaluate_needle", mid_green_pos, low_dex_layout)) == "green", "Outer green band lands in Green (Success)")
	steal_modal.queue_free()

	# --- 3. All 5 Gang Crew Members & Lv.10 / 25 / 50 x2 Milestones ---
	var crew_members: Array = cfg.call("get_gang_crew_members") as Array
	var expected_crew_ids: Array[String] = [
		"crew_oliang_kid", "crew_somtum_auntie", "crew_tech_student", "crew_win_moto", "crew_fortune_teller",
	]
	var loaded_crew_ids: Array[String] = []
	for cm in crew_members:
		loaded_crew_ids.append(str((cm as Dictionary).get("id", "")))
	_assert(crew_members.size() == 5, "game_config.json defines all 5 gang_crew members (got %d)" % crew_members.size())
	var missing_crew: Array[String] = []
	for cid in expected_crew_ids:
		if not loaded_crew_ids.has(cid):
			missing_crew.append(cid)
	_assert(missing_crew.is_empty(), "All 5 gang_crew IDs present (missing: %s)" % ", ".join(missing_crew))

	# Verify exact milestone multiplier math: Lv.9 -> x1, Lv.10 -> x2, Lv.25 -> x4, Lv.50 -> x8
	_assert(int(cfg.call("compute_milestone_multiplier", 9)) == 1, "Milestone mult Lv.9 == x1")
	_assert(int(cfg.call("compute_milestone_multiplier", 10)) == 2, "Milestone mult Lv.10 == x2")
	_assert(int(cfg.call("compute_milestone_multiplier", 25)) == 4, "Milestone mult Lv.25 == x4")
	_assert(int(cfg.call("compute_milestone_multiplier", 50)) == 8, "Milestone mult Lv.50 == x8")

	# Verify stat Lv.10/25/50 x2 milestone power spike
	var pwr_lv9: int = int(save.call("set_stat_level_for_test", "PWR", 9))
	var pwr_lv10: int = int(save.call("set_stat_level_for_test", "PWR", 10))
	var pwr_lv25: int = int(save.call("set_stat_level_for_test", "PWR", 25))
	var pwr_lv50: int = int(save.call("set_stat_level_for_test", "PWR", 50))
	_assert(pwr_lv10 >= pwr_lv9 * 2, "Stat PWR Lv.10 triggers permanent x2 milestone (%d -> %d)" % [pwr_lv9, pwr_lv10])
	_assert(pwr_lv25 >= pwr_lv10 * 2, "Stat PWR Lv.25 triggers second x2 milestone (x4 total: %d -> %d)" % [pwr_lv10, pwr_lv25])
	_assert(pwr_lv50 >= pwr_lv25 * 2, "Stat PWR Lv.50 triggers third x2 milestone (x8 total: %d -> %d)" % [pwr_lv25, pwr_lv50])

	# Hire all 5 crew via NetworkService and test crew Lv.10/25/50 spikes
	for cid in expected_crew_ids:
		var hire_res: Dictionary = net.call("upgrade_crew_member", cid) as Dictionary
		_assert(bool(hire_res.get("ok", false)) and int(hire_res.get("new_level", 0)) == 1, "Hired %s via NetworkService -> Lv.1" % cid)
	var somtum_lv9: Dictionary = save.call("set_crew_level_for_test", "crew_somtum_auntie", 9) as Dictionary
	var somtum_lv10: Dictionary = save.call("set_crew_level_for_test", "crew_somtum_auntie", 10) as Dictionary
	var somtum_lv25: Dictionary = save.call("set_crew_level_for_test", "crew_somtum_auntie", 25) as Dictionary
	var somtum_lv50: Dictionary = save.call("set_crew_level_for_test", "crew_somtum_auntie", 50) as Dictionary
	_assert(int(somtum_lv10["milestone_mult"]) == 2 and float(somtum_lv10["effective_value"]) > float(somtum_lv9["effective_value"]) * 1.9, "Crew Lv.10 x2 spike computed accurately")
	_assert(int(somtum_lv25["milestone_mult"]) == 4 and int(somtum_lv50["milestone_mult"]) == 8, "Crew Lv.25 (x4) & Lv.50 (x8) milestones computed accurately")

	# Verify CharacterTab renders Crew Drawer cleanly
	var char_packed: PackedScene = load("res://scenes/avatar/character_tab.tscn") as PackedScene
	var char_inst: Node = char_packed.instantiate()
	root.add_child(char_inst)
	await process_frame
	var crew_box: Node = char_inst.get("_crew_list_box") as Node
	_assert(crew_box != null and crew_box.get_child_count() == 5, "CharacterTab renders all 5 Gang Crew cards cleanly")
	char_inst.queue_free()

	# --- 4. Farm/Boss Toggle, Visible Crew Sprites, Perfect Counter QTE, Passing Cart & 3s Activity Bonus ---
	var patrol_packed: PackedScene = load("res://scenes/soi_patrol/soi_patrol_tab.tscn") as PackedScene
	var patrol_inst: Node = patrol_packed.instantiate()
	root.add_child(patrol_inst)
	await process_frame

	_assert(int(patrol_inst.call("get_visible_crew_sprite_count")) == 5, "All 5 hired Gang Crew mini-sprites visible behind player in SoiPatrolTab")

	# Boss Farm Mode toggle: fail Wave 10 Boss (timeout) -> enters Farm Mode looping Waves 1-8 + glowing challenge button
	patrol_inst.call("challenge_stage_boss")
	_assert(not bool(patrol_inst.call("is_boss_farm_mode")) and int(patrol_inst.get("_current_wave")) == 10, "challenge_stage_boss() enters Wave 10 Boss directly")
	patrol_inst.call("tick_combat_for_test", 31.0)
	_assert(bool(patrol_inst.call("is_boss_farm_mode")) and int(patrol_inst.get("_current_wave")) == 1, "Boss 30s timeout switches cleanly into Boss Farm Mode (Wave 1)")
	var stage_boss_btn: Button = patrol_inst.get("_btn_stage_challenge_boss") as Button
	_assert(stage_boss_btn != null and stage_boss_btn.visible, "Glowing golden [ท้าชนบอส Stage X] button visible on combat viewport in Farm Mode")

	# Verify Waves 1-8 safe loop in Farm Mode (Wave 8 clear wraps back to Wave 1, skipping Wave 9/10)
	patrol_inst.set("_current_wave", 8)
	patrol_inst.set("_wave_quota", 1)
	patrol_inst.set("_wave_killed_count", 0)
	patrol_inst.call("_handle_enemy_defeated")
	_assert(int(patrol_inst.get("_current_wave")) == 1 and bool(patrol_inst.call("is_boss_farm_mode")), "Farm Mode loops Waves 1-8 safely without auto-entering Boss")

	# Toggle back to Boss and test Perfect Counter QTE ([!] สวนเลย!)
	patrol_inst.call("challenge_stage_boss")
	_assert(int(patrol_inst.get("_current_wave")) == 10 and not bool(patrol_inst.call("is_boss_farm_mode")), "Tapping [ท้าชนบอส Stage X] returns to Wave 10 Boss")
	var qte_started: bool = bool(patrol_inst.call("trigger_perfect_counter_window_for_test"))
	var qte_res: Dictionary = patrol_inst.call("trigger_perfect_counter") as Dictionary
	_assert(qte_started and bool(qte_res.get("ok", false)) and float(qte_res.get("damage", 0.0)) > 0.0, "Perfect Counter QTE ([!] สวนเลย!) triggers 3x Crit Counter cleanly")

	# Test Passing Bonus Cart rewards via NetworkService
	var cash_before_cart: int = int((save.get("state") as Dictionary).get("cash", 0))
	var cart_res: Dictionary = net.call("claim_passing_cart_reward", "cash_x5_wave", false) as Dictionary
	_assert(bool(cart_res.get("ok", false)) and int((save.get("state") as Dictionary).get("cash", 0)) > cash_before_cart, "Passing Bonus Cart cash_x5_wave grants Cash cleanly")
	var cart_ff: Dictionary = net.call("claim_passing_cart_reward", "fire_fist_buff", false) as Dictionary
	_assert(bool(cart_ff.get("ok", false)) and is_equal_approx(float(cart_ff.get("fire_fist_sec", 0.0)), 20.0), "Passing Bonus Cart fire_fist_buff grants 20s Fire-Fist Buff")
	patrol_inst.queue_free()

	# Test Optional 3s Activity Bonus (+30%)
	save.call("reset_all_activity_cooldowns")
	var act_res: Dictionary = net.call("claim_activity_with_bonus", "rob_shop", true) as Dictionary
	_assert(bool(act_res.get("ok", false)) and is_equal_approx(float(act_res.get("bonus_mult", 1.0)), 1.3), "Optional 3s Activity Bonus applies +30% multiplier via NetworkService")

	# --- 5. Wanted Poster Triggers on 3 Consecutive Steals + Bounty Claim ---
	save.call("reset_save")
	save.call("add_cash", 5000)
	var mock_target: Dictionary = {"id": "npc_01", "name": "ไอ้จืด (กุ๊ยท้ายซอย)", "type": "npc", "tier": 1, "role": "กุ๊ยท้ายซอย"}
	var wanted_events: Array = []
	bus.connect("wanted_poster_posted", func(p: Dictionary) -> void: wanted_events.append(p))

	var s1: Dictionary = {}
	var s2: Dictionary = {}
	var s3: Dictionary = {}
	for i in range(3):
		(save.get("state") as Dictionary)["steal_cooldown_end_ts"] = 0.0
		var st_res: Dictionary = net.call("attempt_steal_with_timing", mock_target, "green" if i < 2 else "gold") as Dictionary
		if i == 0:
			s1 = st_res
		elif i == 1:
			s2 = st_res
		else:
			s3 = st_res
	_assert(bool(s1.get("success", false)) and not bool(s1.get("wanted_triggered", false)), "Steal #1 succeeds without triggering Wanted Poster yet")
	_assert(bool(s2.get("success", false)) and not bool(s2.get("wanted_triggered", false)), "Steal #2 succeeds without triggering Wanted Poster yet")
	_assert(bool(s3.get("success", false)) and bool(s3.get("gold_bonus_applied", false)) and bool(s3.get("wanted_triggered", false)), "3rd consecutive steal triggers Wanted Poster & Gold x1.5 bonus")
	_assert(wanted_events.size() == 1 and not (save.call("get_active_wanted_poster") as Dictionary).is_empty(), "Wanted Poster posted to Soi Central Chat via NetworkService")

	# Claim Wanted Poster bounty
	var active_poster: Dictionary = save.call("get_active_wanted_poster") as Dictionary
	var shards_before_bounty: int = int((save.call("get_shards") as Dictionary).get("S", 0))
	var claim_res: Dictionary = net.call("claim_wanted_bounty", str(active_poster.get("id", "")), "wave9") as Dictionary
	var shards_after_bounty: int = int((save.call("get_shards") as Dictionary).get("S", 0))
	_assert(bool(claim_res.get("ok", false)) and int(claim_res.get("cash_gained", 0)) > 0 and shards_after_bounty > shards_before_bounty, "Defeating Wanted target claims Cash + S Shard bounty cleanly")
	_assert((save.call("get_active_wanted_poster") as Dictionary).is_empty(), "Claimed Wanted Poster is marked resolved")

	# Verify Red timing zone triggers counter-slap & fails without dropping item
	(save.get("state") as Dictionary)["steal_cooldown_end_ts"] = 0.0
	((save.get("state") as Dictionary)["stamina"] as Dictionary)["steal_current"] = 3
	var red_res: Dictionary = net.call("attempt_steal_with_timing", mock_target, "red") as Dictionary
	_assert(bool(red_res.get("ok", false)) and not bool(red_res.get("success", true)) and bool(red_res.get("counter_slapped", false)) and (red_res.get("dropped_item", {}) as Dictionary).is_empty(), "Red zone guarantees Caught + counter-slap + zero item drop")

	if _errors.is_empty():
		print("=== ALL PATCH F HEADLESS TESTS PASSED (%d/%d PASS, 0 ERRORS) ===" % [_passed, _passed])
		quit(0)
	else:
		print("=== PATCH F HEADLESS TESTS FAILED (%d errors) ===" % _errors.size())
		quit(1)
