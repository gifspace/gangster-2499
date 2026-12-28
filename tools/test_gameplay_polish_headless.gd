extends SceneTree

## Headless E2E QA for the 4 Commercial Gameplay & Polish Systems:
## 1. 100% Manual Stat Points (+3/Level, +5/+10 Tier Evo, [+1]/[+5], 30-Gem Reset, NO auto-leveling)
## 2. Wall -> Upgrade -> Breakthrough difficulty curve + Level/Tier Feature Unlocks + FeatureUnlockModal
## 3. Choreographed Combat Animations + 3-Hit Unique Rare Weapon Combos (S/LEGEND/MYTHIC) + Ultimate Move Zoom
## 4. Sidewalk Grounding (SIDEWALK_GROUND_Y ~32px above FRONT_LANE_Y), GroundShadow on all actors, walk bob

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
	print("=== GAMEPLAY POLISH (4 SYSTEMS) HEADLESS QA START ===")
	var cfg: Node = root.get_node_or_null("ConfigManager")
	var save: Node = root.get_node_or_null("SaveManager")
	var net: Node = root.get_node_or_null("NetworkService")
	var bus: Node = root.get_node_or_null("EventBus")
	var vfx: Node = root.get_node_or_null("VfxManager")
	_assert(cfg != null and save != null and net != null and bus != null and vfx != null, "All autoloads loaded cleanly")
	if cfg == null or save == null or net == null or bus == null or vfx == null:
		quit(1)
		return

	# =========================================================================
	# 1. Manual 100% Stat Points (+3/Level, +5/+10 Evo, 30-Gem Reset, Zero Auto-Level)
	# =========================================================================
	save.call("reset_save")
	var st: Dictionary = save.get("state") as Dictionary
	st["onboarding_completed"] = true
	save.call("add_cash", 100000)
	save.call("add_gems", 100)

	# Verify steal & patrol passive rewards do NOT auto-level any stat!
	var dex_before: int = int(save.call("get_stat_mastery_level", "DEX"))
	var cha_before: int = int(save.call("get_stat_mastery_level", "CHA"))
	var steal_target: Dictionary = {"id": "npc_no_auto", "name": "จิ๊กโก๋", "tier": 1, "cash": 2000, "anti_steal_pct": 0.0}
	for _i in range(5):
		save.call("attempt_steal", steal_target, "gold")
		save.call("claim_patrol_passive_reward")
	var dex_after_steal: int = int(save.call("get_stat_mastery_level", "DEX"))
	var cha_after_steal: int = int(save.call("get_stat_mastery_level", "CHA"))
	_assert(dex_after_steal == dex_before and cha_after_steal == cha_before, "Zero auto-leveling of DEX/CHA during steals & patrol rewards")

	# Level up 2 levels -> +6 Stat Points (+3 per level)
	var unlocked_events: Array[Dictionary] = []
	bus.connect("feature_unlocked", func(u: Dictionary) -> void: unlocked_events.append(u))

	var sp_start: int = int(save.call("get_stat_points"))
	save.call("add_level", 2) # Lv.1 -> Lv.3
	var sp_after_lv3: int = int(save.call("get_stat_points"))
	_assert(sp_after_lv3 == sp_start + 6, "Leveling up 2 levels grants exact +6 Stat Points (%d -> %d)" % [sp_start, sp_after_lv3])
	_assert(bool(save.call("has_character_attention_badge")), "Character tab red dot lights up when unspent Stat Points > 0")

	# Allocate +1 PWR and +5 AGI manually
	var pwr_before: int = int(save.call("get_stat_mastery_level", "PWR"))
	var agi_before: int = int(save.call("get_stat_mastery_level", "AGI"))
	var a1: Dictionary = net.call("allocate_stat_points", "PWR", 1) as Dictionary
	var a5: Dictionary = net.call("allocate_stat_points", "AGI", 5) as Dictionary
	_assert(bool(a1.get("ok", false)) and int(save.call("get_stat_mastery_level", "PWR")) == pwr_before + 1, "Manual [+1] PWR allocation works cleanly")
	_assert(bool(a5.get("ok", false)) and int(save.call("get_stat_mastery_level", "AGI")) == agi_before + 5 and int(save.call("get_stat_points")) == 0, "Manual [+5] AGI allocation works and spends remaining points cleanly")

	# Reset Stat Points (30 Gems) -> refunds exact 6 points & deducts 30 Gems
	var gems_before_reset: int = int(st.get("gems", 0))
	var r_res: Dictionary = net.call("reset_stat_points") as Dictionary
	_assert(
		bool(r_res.get("ok", false))
		and int(r_res.get("refunded_points", 0)) == 6
		and int(save.call("get_stat_points")) == 6
		and int(st.get("gems", 0)) == gems_before_reset - 30
		and int(save.call("get_stat_mastery_level", "PWR")) == pwr_before
		and int(save.call("get_stat_mastery_level", "AGI")) == agi_before,
		"30-Gem Stat Points Reset refunds all 6 allocated points and restores base stat levels cleanly"
	)

	# Verify CharacterTab renders manual Stat Points controls ([+1], [+5], Reset)
	var char_scene: PackedScene = load("res://scenes/avatar/character_tab.tscn") as PackedScene
	var char_tab: Control = char_scene.instantiate() as Control
	root.add_child(char_tab)
	await process_frame
	var sp_lbl: Label = char_tab.find_child("StatPointsRemainingLabel", true, false) as Label
	var btn_p1: Button = char_tab.find_child("BtnAlloc1_PWR", true, false) as Button
	var btn_p5: Button = char_tab.find_child("BtnAlloc5_PWR", true, false) as Button
	var btn_rst: Button = char_tab.find_child("BtnResetStatPoints", true, false) as Button
	_assert(sp_lbl != null and sp_lbl.text.contains("6 แต้ม"), "CharacterTab displays 'แต้มอัปคงเหลือ: 6 แต้ม'")
	_assert(btn_p1 != null and not btn_p1.disabled and btn_p5 != null and btn_rst != null, "CharacterTab renders [+1], [+5], and Reset (30 Gems) controls cleanly")
	char_tab.queue_free()
	await process_frame

	# =========================================================================
	# 2. Difficulty Curve & Level/Tier Feature Unlocks + Celebration Modal
	# =========================================================================
	var d1: Dictionary = cfg.call("get_stage_difficulty_multipliers", 1) as Dictionary
	var d3: Dictionary = cfg.call("get_stage_difficulty_multipliers", 3) as Dictionary
	var d4: Dictionary = cfg.call("get_stage_difficulty_multipliers", 4) as Dictionary
	var d5: Dictionary = cfg.call("get_stage_difficulty_multipliers", 5) as Dictionary
	var d6: Dictionary = cfg.call("get_stage_difficulty_multipliers", 6) as Dictionary
	_assert(
		float(d1["hp_mult"]) < float(d3["hp_mult"])
		and float(d4["hp_mult"]) > float(d3["hp_mult"]) * 1.4
		and float(d5["boss_hp_mult"]) > float(d3["boss_hp_mult"]) * 1.4
		and float(d6["hp_mult"]) > float(d5["hp_mult"]) * 1.3,
		"Difficulty curve shapes Stage 1-3 intro -> Stage 4-5 Wall #1 -> Stage 6+ Wall #2+ cleanly"
	)

	# Check Level Unlock Milestones step-by-step (currently Lv.3 from add_level(2) above)
	_assert(bool(save.call("is_feature_unlocked", "gang_crew")), "Lv.3 unlocks gang_crew (มินิแก๊งลูกน้อง 5 สาย)")
	_assert(not bool(save.call("is_feature_unlocked", "enhance_merge")), "enhance_merge locked before Lv.5")
	_assert(not bool(save.call("is_feature_unlocked", "activities_jobs")), "activities_jobs locked before Lv.7")
	_assert(not bool(save.call("is_feature_unlocked", "tier2_suite")), "tier2_suite locked before Lv.10 / Tier 2")
	_assert(int(save.call("get_unlocked_move_slot_count")) == 1, "Only 1 combat move slot unlocked at Lv.3 Tier 1")

	save.call("add_level", 2) # Lv.5
	_assert(bool(save.call("is_feature_unlocked", "enhance_merge")), "Lv.5 unlocks enhance_merge (ตีบวก & ผสมดาว)")
	save.call("add_level", 2) # Lv.7
	_assert(bool(save.call("is_feature_unlocked", "activities_jobs")), "Lv.7 unlocks activities_jobs (กิจกรรมซอย 10 อย่าง & อาชีพ)")
	save.call("add_level", 3) # Lv.10
	_assert(bool(save.call("is_feature_unlocked", "tier2_suite")) and int(save.call("get_unlocked_move_slot_count")) == 2, "Lv.10 unlocks tier2_suite & Combat Move Slot 2")
	_assert(not bool(save.call("is_feature_unlocked", "tier3_suite")), "tier3_suite locked before Lv.25 / Tier 3")

	# Tier 1 -> Tier 2 Evolution grants +5 bonus Stat Points!
	var sp_before_evo: int = int(save.call("get_stat_points"))
	var evo_res: Dictionary = net.call("evolve_next_tier", false) as Dictionary
	_assert(
		bool(evo_res.get("ok", false))
		and int(evo_res.get("stat_points_gained", 0)) == 5
		and int(save.call("get_stat_points")) == sp_before_evo + 5,
		"Tier 2 Evolution grants bonus +5 Stat Points (%d -> %d)" % [sp_before_evo, int(save.call("get_stat_points"))]
	)

	save.call("add_level", 15) # Lv.25
	_assert(bool(save.call("is_feature_unlocked", "tier3_suite")) and int(save.call("get_unlocked_move_slot_count")) == 3, "Lv.25 unlocks tier3_suite (Boxing Arena & Combat Move Slot 3)")
	_assert(unlocked_events.size() == 5, "All 5 feature unlock milestones emitted celebration events (got %d)" % unlocked_events.size())

	# Verify FeatureUnlockModal opens cleanly
	var unlock_scene: PackedScene = load("res://scenes/common/feature_unlock_modal.tscn") as PackedScene
	var unlock_modal: Control = unlock_scene.instantiate() as Control
	root.add_child(unlock_modal)
	await process_frame
	unlock_modal.call("enqueue_unlock", unlocked_events[0])
	await process_frame
	var btn_try: Button = unlock_modal.find_child("BtnUnlockTryNow", true, false) as Button
	_assert(unlock_modal.visible and btn_try != null, "FeatureUnlockModal opens celebration popup with [ไปลองเล่นเลย!] CTA")
	unlock_modal.queue_free()
	await process_frame

	# =========================================================================
	# 3. Choreographed Combat, 3-Hit Rare Weapon Combos & Sidewalk Grounding / Shadows
	# =========================================================================
	# Hire 1 crew member to verify crew GroundShadow too
	net.call("upgrade_crew_member", "crew_oliang_kid")
	var patrol_scene: PackedScene = load("res://scenes/soi_patrol/soi_patrol_tab.tscn") as PackedScene
	var patrol: Control = patrol_scene.instantiate() as Control
	root.add_child(patrol)
	await process_frame
	await process_frame

	# Verify SIDEWALK_GROUND_Y is grounded ~25-35px above FRONT_LANE_Y (NEVER floating at 166!)
	var front_y: float = float(patrol.get("FRONT_LANE_Y"))
	var sidewalk_y: float = float(patrol.get("SIDEWALK_GROUND_Y"))
	var lane_diff: float = front_y - sidewalk_y
	_assert(lane_diff >= 25.0 and lane_diff <= 35.0, "SIDEWALK_GROUND_Y (%.1f) sits %.1fpx above FRONT_LANE_Y (%.1f) — grounded on sidewalk!" % [sidewalk_y, lane_diff, front_y])

	# Verify GroundShadow attached to Player, Passerby, Enemies, and Crew
	patrol.call("_spawn_next_passerby")
	await process_frame
	var player_av: Node2D = patrol.get("player_avatar") as Node2D
	_assert(player_av != null and player_av.get_node_or_null("GroundShadow") != null, "Player avatar has GroundShadow under feet")
	var pb_av: Node2D = patrol.get("_current_passerby_avatar") as Node2D
	_assert(patrol.get("_passerby_shadow") != null and pb_av != null and absf(pb_av.position.y - sidewalk_y) <= 6.0, "Passing pickpocket target stands on SIDEWALK_GROUND_Y (%.1f) with GroundShadow" % (pb_av.position.y if pb_av != null else -1.0))
	var active_en: Array = patrol.get("_active_enemies") as Array
	var first_en_root: Node2D = (active_en[0] as Dictionary).get("node", null) as Node2D if not active_en.is_empty() else null
	_assert(first_en_root != null and first_en_root.get_node_or_null("GroundShadow") != null, "Front-lane enemies have GroundShadow under feet")
	var crew_nodes: Array = patrol.get("_crew_sprite_nodes") as Array
	_assert(not crew_nodes.is_empty() and (crew_nodes[0] as Node2D).get_node_or_null("GroundShadow") != null, "Hired Gang Crew sprites have GroundShadow under feet")

	# Verify Melee Rare Weapon (wp_port_katana) 3-Hit Unique Combo Choreography + zero auto-level
	var katana: Dictionary = cfg.call("create_equipment_instance", "wp_port_katana") as Dictionary
	save.call("add_item_to_inventory", katana)
	net.call("equip_item", str(katana["uid"]))
	var pwr_lv_pre: int = int(save.call("get_stat_mastery_level", "PWR"))
	var melee_tags: Array[String] = []
	var saw_air_pop: bool = false
	var saw_finisher_aoe: bool = false
	for _h in range(3):
		var c_res: Dictionary = patrol.call("_play_choreographed_attack", active_en[0] if not active_en.is_empty() else {}, false) as Dictionary
		melee_tags.append(str(patrol.call("get_last_choreography_tag")))
		if bool(c_res.get("air_pop", false)):
			saw_air_pop = true
		if bool(c_res.get("combo_aoe", false)):
			saw_finisher_aoe = true
	_assert(
		melee_tags.size() == 3 and melee_tags[0] != melee_tags[1] and melee_tags[1] != melee_tags[2] and saw_air_pop and saw_finisher_aoe,
		"Melee Rare Weapon (Katana) cycles 3 distinct combo moves with Air Pop & Finisher AoE (%s)" % [str(melee_tags)]
	)

	# Verify Ranged Rare Weapon (wp_gold_guitar) 3-Hit Unique Combo Choreography
	var guitar: Dictionary = cfg.call("create_equipment_instance", "wp_gold_guitar") as Dictionary
	save.call("add_item_to_inventory", guitar)
	net.call("equip_item", str(guitar["uid"]))
	var ranged_tags: Array[String] = []
	for _h in range(3):
		patrol.call("_play_choreographed_attack", active_en[0] if not active_en.is_empty() else {}, false)
		ranged_tags.append(str(patrol.call("get_last_choreography_tag")))
	_assert(
		ranged_tags.size() == 3 and ranged_tags[0] != ranged_tags[1] and ranged_tags[1] != ranged_tags[2],
		"Ranged Rare Weapon (Gold Guitar) cycles 3 distinct combo moves (%s)" % [str(ranged_tags)]
	)

	# Verify Combat Move trigger executes camera zoom + VFX cleanly and does NOT auto-level AURA/PWR
	var aura_lv_pre: int = int(save.call("get_stat_mastery_level", "AURA"))
	var vfx_before: int = int(vfx.call("get_vfx_spawn_count"))
	var sample_move: Dictionary = cfg.call("get_combat_move_data", "guitar_soundwave") as Dictionary
	patrol.call("_on_combat_move_triggered", sample_move, 1)
	var vfx_after: int = int(vfx.call("get_vfx_spawn_count"))
	_assert(vfx_after > vfx_before, "Ultimate Combat Move triggers dramatic VFX burst (+%d VFX nodes)" % (vfx_after - vfx_before))
	_assert(
		int(save.call("get_stat_mastery_level", "PWR")) == pwr_lv_pre
		and int(save.call("get_stat_mastery_level", "AURA")) == aura_lv_pre,
		"Combat attacks & ultimate moves cause ZERO automatic stat leveling"
	)

	patrol.queue_free()
	await process_frame

	print("=== GAMEPLAY POLISH HEADLESS QA SUMMARY: %d passed, %d failed ===" % [_passed, _errors.size()])
	if _errors.is_empty():
		print("=== ALL GAMEPLAY POLISH HEADLESS TESTS PASSED (%d/%d PASS, 0 ERRORS) ===" % [_passed, _passed])
		quit(0)
	else:
		for e in _errors:
			print("ERROR SUMMARY: %s" % e)
		quit(1)
