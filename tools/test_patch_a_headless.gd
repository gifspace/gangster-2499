extends SceneTree

## Headless verification test for Patch A (Core Upgrade v2.0.0-full-spec).
## Run with:
##   godot_console --headless --path C:\Work\12-gemini\Game --script res://tools/test_patch_a_headless.gd

var _failures: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append("FAIL: " + msg)
		printerr("FAIL: " + msg)
	else:
		print("PASS: " + msg)


func _init() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	await process_frame
	var config_mgr: Node = root.get_node_or_null("ConfigManager")
	var save_mgr: Node = root.get_node_or_null("SaveManager")
	var event_bus: Node = root.get_node_or_null("EventBus")
	_assert(config_mgr != null and save_mgr != null and event_bus != null, "Autoloads ConfigManager, SaveManager, EventBus loaded")
	if config_mgr == null or save_mgr == null:
		quit(1)
		return

	# 0. Verify game_config.json v2.0.0-full-spec loaded 100%
	var meta: Dictionary = config_mgr.call("get_meta_info")
	_assert(str(meta.get("version", "")) == "2.0.0-full-spec", "game_config.json v2.0.0-full-spec loaded")
	_assert((config_mgr.call("get_all_tiers") as Array).size() == 6, "Config has 6 tiers")
	_assert((config_mgr.call("get_genders") as Array).size() == 4, "Config has 4 genders")
	_assert((config_mgr.call("get_all_occupations") as Array).size() == 10, "Config has 10 main occupations")
	_assert((config_mgr.call("get_all_secret_occupations") as Array).size() == 4, "Config has 4 gender-specific secret occupations")

	# Reset save to clean state
	save_mgr.call("reset_save")

	# 1. EXP formula & 6-Tier Advancement + Grade S Only Guarantees
	for lv in [1, 10, 25, 45, 70]:
		var expected_exp: int = int(round(150.0 * pow(float(lv), 1.35)))
		var actual_exp: int = int(save_mgr.call("get_exp_to_next_level", lv))
		_assert(actual_exp == expected_exp, "EXP formula Lv.%d == %d (got %d)" % [lv, expected_exp, actual_exp])

	# Onboarding with Grade C parts (5 slots only, NO tattoo) + Tutorial Guarantee 1 Grade A
	var starter_parts: Dictionary = {
		"arm": config_mgr.call("get_starter_grade_c_parts", "arm", "female")[0],
		"hand": config_mgr.call("get_starter_grade_c_parts", "hand", "female")[0],
		"leg": config_mgr.call("get_starter_grade_c_parts", "leg", "female")[0],
		"face": config_mgr.call("get_starter_grade_c_parts", "face", "female")[0],
		"hair": config_mgr.call("get_starter_grade_c_parts", "hair", "female")[0],
	}
	save_mgr.call("complete_onboarding", "เจ๊ทดสอบ", "female", "พระนคร", starter_parts)
	var st: Dictionary = save_mgr.get("state")
	_assert(st.get("body_parts", {}).get("tattoo", null) == null, "Tier 1 onboarding excludes tattoo")
	var inv_after_tut: Array = st.get("inventory", [])
	var tut_a_count: int = 0
	for it in inv_after_tut:
		if it is Dictionary and str((it as Dictionary).get("rarity", "")) == "A":
			tut_a_count += 1
	_assert(tut_a_count == 1, "Tutorial completion guarantees 1 Grade A item")

	# Verify 6-Tier thresholds & Grade S only guarantees (1S, 2S, 3S, 4S, 5S)
	var tier_checks: Array[Dictionary] = [
		{"tier": 2, "lv": 10, "cash": 15000, "paid": false, "s_count": 1},
		{"tier": 3, "lv": 25, "cash": 180000, "paid": false, "s_count": 2},
		{"tier": 4, "lv": 45, "cash": 1200000, "paid": false, "s_count": 3},
		{"tier": 5, "lv": 70, "cash": 6500000, "paid": false, "s_count": 4},
		{"tier": 6, "lv": 70, "cash": 10000000, "paid": true, "s_count": 5},
	]
	for tc in tier_checks:
		var target_t: int = int(tc["tier"])
		var req_lv: int = int(tc["lv"])
		var req_cash: int = int(tc["cash"])
		var is_paid: bool = bool(tc["paid"])
		var expected_s: int = int(tc["s_count"])

		var evo_before: Dictionary = save_mgr.call("get_evolution_status")
		_assert(int(evo_before.get("level_req", 0)) == req_lv and int(evo_before.get("cash_req", 0)) == req_cash,
			"Tier %d requires Lv.%d + %d Cash" % [target_t, req_lv, req_cash])

		st["level"] = req_lv
		st["cash"] = req_cash
		if is_paid:
			var blocked: Dictionary = save_mgr.call("evolve_next_tier", false)
			_assert(not bool(blocked.get("ok", true)) and str(blocked.get("reason", "")) == "requires_paid_card",
				"Tier 6 requires Boss Card paid_only modal")

		var res: Dictionary = save_mgr.call("evolve_next_tier", is_paid)
		_assert(bool(res.get("ok", false)) and int(res.get("new_tier", 0)) == target_t,
			"Evolved to Tier %d successfully" % target_t)
		var g_items: Array = res.get("guaranteed_items", [])
		var all_s: bool = g_items.size() == expected_s
		for gi in g_items:
			if not (gi is Dictionary) or str((gi as Dictionary).get("rarity", "")) != "S":
				all_s = false
		_assert(all_s, "Tier %d first-time promo guarantees exactly %d Grade S items (no Legend/Mythic)" % [target_t, expected_s])
		if target_t == 2:
			_assert((save_mgr.call("get_unlocked_body_slot_ids") as Array).has("tattoo"), "Tier 2 unlocks tattoo slot")

	# 2. 4 Genders + Gender Change Ticket (150 Gems) preserving stats & locked parts
	save_mgr.call("toggle_body_part_lock", "arm")
	var arm_before: Dictionary = (st["body_parts"]["arm"] as Dictionary).duplicate(true)
	var wins_before: int = int(st.get("battle_wins", 0))
	st["gems"] = 200
	var gc_res: Dictionary = save_mgr.call("buy_and_use_gender_change_ticket", "queen")
	_assert(bool(gc_res.get("ok", false)) and str(st.get("gender", "")) == "queen" and int(st.get("gems", 0)) == 50,
		"Gender Change Ticket costs 150 Gems and switches to queen")
	_assert(bool(st["body_parts"]["arm"].get("locked", false)) and str(st["body_parts"]["arm"].get("rarity", "")) == str(arm_before.get("rarity", "")),
		"Gender Change Ticket preserves locked body part")
	_assert(int(st.get("battle_wins", 0)) == wins_before, "Gender Change Ticket preserves stats")

	# 3. 10 Occupations evolving by Tier + allowed_genders + 4 Gender-Specific Secret Occupations
	st["gender"] = "female"
	st["occupation_id"] = "medical_line"
	st["tier"] = 2
	var occ_t2: Dictionary = save_mgr.call("get_current_occupation_info")
	_assert(str(occ_t2.get("name", "")) == "นางฟ้าห้องพยาบาล", "medical_line Tier 2 == นางฟ้าห้องพยาบาล")
	st["tier"] = 3
	var occ_t3: Dictionary = save_mgr.call("get_current_occupation_info")
	_assert(str(occ_t3.get("name", "")) == "หมอใหญ่ซอย", "medical_line Tier 3 == หมอใหญ่ซอย")
	st["tier"] = 4
	var occ_t4: Dictionary = save_mgr.call("get_current_occupation_info")
	_assert(str(occ_t4.get("name", "")) == "ศัลยแพทย์มือทอง", "medical_line Tier 4 == ศัลยแพทย์มือทอง")
	st["tier"] = 6
	var occ_t6: Dictionary = save_mgr.call("get_current_occupation_info")
	_assert(str(occ_t6.get("name", "")) == "หมอแปลกจอมเวทย์พระนคร", "medical_line Tier 6 == หมอแปลกจอมเวทย์พระนคร")

	# Secret occupation gender gate
	st["gender"] = "male"
	st["user_activity_stats"] = {"gamble_loss": 15, "flirt_success": 10, "flirt_caught": 10}
	var sec_male: Dictionary = config_mgr.call("get_secret_occupation_data", "secret_male_gambler")
	var sec_female: Dictionary = config_mgr.call("get_secret_occupation_data", "secret_female_heartbreaker")
	_assert(bool(save_mgr.call("is_secret_occupation_eligible", sec_male)), "Male eligible for secret_male_gambler when stats met")
	_assert(not bool(save_mgr.call("is_secret_occupation_eligible", sec_female)), "Male blocked from female-only secret_female_heartbreaker")

	# Battle Replay Tier 6 Occupation 1s zoom spotlight
	var battle_scene: PackedScene = load("res://scenes/battle_replay/battle_replay_tab.tscn") as PackedScene
	var battle_inst: Control = battle_scene.instantiate() as Control
	root.add_child(battle_inst)
	await process_frame
	st["gender"] = "female"
	st["tier"] = 6
	st["occupation_id"] = "medical_line"
	st["equipment"] = {"weapon": {}, "charm": {}, "flex": {}}
	var t6_fighter: Dictionary = {
		"name": "เจ๊ทดสอบ",
		"tier": 6,
		"occupation_name": str(save_mgr.call("get_current_occupation_info").get("name", "")),
		"avatar_state": {"tier": 6, "equipment": {}},
	}
	var sp_info: Dictionary = battle_inst.call("get_fighter_spotlight_info", t6_fighter)
	_assert(bool(sp_info.get("eligible", false)) and bool(sp_info.get("tier6_occupation", false)),
		"Battle Replay triggers 1s zoom spotlight for Tier 6 occupation")
	_assert(absf(float(config_mgr.call("get_spotlight_freeze_sec")) - 1.0) < 0.01, "Spotlight freeze duration is 1.0s")
	battle_inst.queue_free()

	# 4. O(1) Idle/Offline calculation & Welcome Back Modal
	st["has_battle_pass"] = false
	var idle_free: Dictionary = save_mgr.call("calculate_idle_offline_reward", 999999.0)
	_assert(absf(float(idle_free.get("elapsed_sec", 0.0)) - 28800.0) < 1.0, "Free idle capped at 8h (28800s)")
	st["has_battle_pass"] = true
	var idle_pass: Dictionary = save_mgr.call("calculate_idle_offline_reward", 999999.0)
	_assert(absf(float(idle_pass.get("elapsed_sec", 0.0)) - 43200.0) < 1.0, "Battle Pass idle capped at 12h (43200s)")

	var idle_ok_cap_and_no_lm: bool = true
	for _trial in range(60):
		var sim: Dictionary = save_mgr.call("calculate_idle_offline_reward", 43200.0)
		var sim_items: Array = sim.get("items", [])
		if sim_items.size() > 3:
			idle_ok_cap_and_no_lm = false
		for it in sim_items:
			var r_str: String = str((it as Dictionary).get("rarity", ""))
			if r_str == "LEGEND" or r_str == "MYTHIC":
				idle_ok_cap_and_no_lm = false
	_assert(idle_ok_cap_and_no_lm, "Idle drops never exceed 3 items and NEVER drop Legend/Mythic (60 trials)")

	# Claim x2 with 20 Gems via welcome_back_modal
	save_mgr.call("trigger_idle_welcome_back_preview", 14400.0)
	st["gems"] = 100
	var wb_scene: PackedScene = load("res://scenes/main/welcome_back_modal.tscn") as PackedScene
	var wb_inst: Control = wb_scene.instantiate() as Control
	root.add_child(wb_inst)
	await process_frame
	var claim_res: Dictionary = save_mgr.call("claim_idle_offline_reward", "double_gems")
	_assert(bool(claim_res.get("ok", false)) and bool(claim_res.get("doubled", false)) and int(st.get("gems", 0)) == 80,
		"Welcome Back x2 claim with 20 Gems succeeds")
	wb_inst.queue_free()

	# 5. Item Shards (3 levels) & Duplicate Salvage + Forge
	st["shards"] = {"S": 0, "LEGEND": 0, "MYTHIC": 0}
	st["cash"] = 0
	var test_rarities: Array[String] = ["C", "B", "A", "S", "LEGEND"]
	var test_uids: Dictionary = {}
	for r_str in test_rarities:
		var item: Dictionary = config_mgr.call("generate_random_equipment_item", "weapon", r_str)
		save_mgr.call("add_item_to_inventory", item)
		test_uids[r_str] = str(item.get("uid", ""))

	save_mgr.call("salvage_item", test_uids["C"])
	save_mgr.call("salvage_item", test_uids["B"])
	save_mgr.call("salvage_item", test_uids["A"])
	save_mgr.call("salvage_item", test_uids["S"])
	save_mgr.call("salvage_item", test_uids["LEGEND"])
	var sh: Dictionary = save_mgr.call("get_shards")
	_assert(int(st.get("cash", 0)) == 2500, "Salvage C (500) + B (2000) == 2500 Cash")
	_assert(int(sh.get("S", 0)) == 2 and int(sh.get("LEGEND", 0)) == 5 and int(sh.get("MYTHIC", 0)) == 10,
		"Salvage A->2 S, S->5 LEGEND, LEGEND->10 MYTHIC Shards")

	# Forge S, LEGEND, MYTHIC
	st["shards"] = {"S": 30, "LEGEND": 50, "MYTHIC": 100}
	st["cash"] = 2000000
	var f_s: Dictionary = save_mgr.call("craft_item_from_shards", "S", "weapon")
	var f_l: Dictionary = save_mgr.call("craft_item_from_shards", "LEGEND", "charm")
	var f_m: Dictionary = save_mgr.call("craft_item_from_shards", "MYTHIC", "flex")
	_assert(bool(f_s.get("ok", false)) and str(f_s["item"].get("rarity", "")) == "S" and str(f_s["item"].get("slot_id", "")) == "weapon",
		"Forge 30 S Shards + 50k Cash -> chosen slot S item")
	_assert(bool(f_l.get("ok", false)) and str(f_l["item"].get("rarity", "")) == "LEGEND",
		"Forge 50 LEGEND Shards + 250k Cash -> LEGEND item")
	_assert(bool(f_m.get("ok", false)) and str(f_m["item"].get("rarity", "")) == "MYTHIC" and str(f_m["item"].get("slot_id", "")) == "flex",
		"Forge 100 MYTHIC Shards + 1M Cash -> chosen slot MYTHIC item")

	# 6. Scene smoke tests (main, character_creator, character_tab, kunio_avatar)
	for scene_path in [
		"res://scenes/avatar/kunio_avatar.tscn",
		"res://scenes/onboarding/character_creator.tscn",
		"res://scenes/avatar/character_tab.tscn",
		"res://scenes/main/main.tscn",
	]:
		var ps: PackedScene = load(scene_path) as PackedScene
		_assert(ps != null, "Loaded scene: " + scene_path)
		if ps != null:
			var inst: Node = ps.instantiate()
			root.add_child(inst)
			await process_frame
			inst.queue_free()

	await process_frame
	if _failures.is_empty():
		print("=== ALL PATCH A HEADLESS TESTS PASSED (0 ERRORS) ===")
		quit(0)
	else:
		printerr("=== PATCH A HEADLESS TESTS FAILED: %d failures ===" % _failures.size())
		quit(1)
