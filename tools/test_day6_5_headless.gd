extends SceneTree

func _init() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	var errors: Array[String] = []
	print("=== PATCH DAY 6.5 HEADLESS E2E TEST START ===")

	var cfg_mgr: Node = root.get_node("ConfigManager")
	var save_mgr: Node = root.get_node("SaveManager")

	# 0. Verify ConfigManager data-driven additions
	var genders: Array = cfg_mgr.call("get_genders")
	if not genders.has("male") or not genders.has("female"):
		errors.append("ConfigManager.get_genders() missing male/female")

	var starter_slots: Array = cfg_mgr.call("get_starter_body_slot_ids")
	if starter_slots.size() != 5 or starter_slots.has("tattoo"):
		errors.append("starter_slots must have exactly 5 slots and never include tattoo, got: %s" % str(starter_slots))

	for slot_id in ["hair", "face", "arm", "hand", "leg"]:
		for g in ["male", "female"]:
			var parts: Array = cfg_mgr.call("get_starter_grade_c_parts", slot_id, g)
			if parts.size() < 3:
				errors.append("Expected >= 3 Grade C parts for %s (%s), got %d" % [slot_id, g, parts.size()])
	var tattoo_parts: Array = cfg_mgr.call("get_starter_grade_c_parts", "tattoo", "female")
	if not tattoo_parts.is_empty():
		errors.append("tattoo must never have starter Grade C parts")

	# 0.5 Verify legacy save backward compatibility (missing gender / onboarding_completed)
	var legacy_save := {
		"player_name": "นักเลงเก่า 2499",
		"province": "พระนคร",
		"tier": 1,
		"cash": 500,
		"body_parts": {
			"arm": {"id": "arm_c_1", "rarity": "C", "bonus_pct": 3.0, "locked": false},
		},
	}
	var save_path: String = "user://save_2499.json"
	var f_out := FileAccess.open(save_path, FileAccess.WRITE)
	if f_out != null:
		f_out.store_string(JSON.stringify(legacy_save, "\t"))
		f_out.close()
	var loaded_ok: bool = bool(save_mgr.call("load_game"))
	if not loaded_ok:
		errors.append("Legacy save failed to load")
	else:
		var st_legacy: Dictionary = save_mgr.get("state") as Dictionary
		if str(st_legacy.get("gender", "")) != "male":
			errors.append("Legacy save did not default gender to 'male'")
		if not st_legacy.has("onboarding_completed"):
			errors.append("Legacy save missing onboarding_completed default")
		if (st_legacy.get("body_parts", {}) as Dictionary).get("tattoo", "NOT_NULL") != null:
			errors.append("Legacy save should default empty tattoo to null")

	# Instantiate Main scene
	var main_packed: PackedScene = load("res://scenes/main/main.tscn")
	if main_packed == null:
		_fail("Failed to load main.tscn")
		return
	var main_node: Node = main_packed.instantiate()
	root.add_child(main_node)
	await process_frame

	# CASE 1: Press Reset Save in Debug Bar -> opens Character Creator automatically
	main_node.call("_on_reset_save_pressed")
	await process_frame

	var st_reset: Dictionary = save_mgr.get("state") as Dictionary
	if bool(st_reset.get("onboarding_completed", true)):
		errors.append("Case 1 FAIL: onboarding_completed should be false after Reset Save")
	if not bool(main_node.call("is_onboarding_visible")):
		errors.append("Case 1 FAIL: Character Creator did not open after Reset Save")
	if (st_reset.get("body_parts", {}) as Dictionary).get("tattoo", "NOT_NULL") != null:
		errors.append("Case 1 FAIL: tattoo should be null after Reset Save")

	# CASE 2: Select Female + 5 Grade C parts (no tattoo) -> Click [เข้าซอยลุยเลย!] -> enters game
	var creator: Control = main_node.call("get_onboarding_overlay") as Control
	if creator == null:
		errors.append("Case 2 FAIL: onboarding overlay is null")
	else:
		var creator_starter_slots: Array = creator.get("_starter_slots") as Array
		if creator_starter_slots.size() != 5 or creator_starter_slots.has("tattoo"):
			errors.append("Case 2 FAIL: Character Creator must manage exactly 5 starter slots and NO tattoo slot")

		# Click Female
		creator.call("_on_gender_button_pressed", "female")
		await process_frame

		var name_edit: LineEdit = creator.get_node("%NameLineEdit") as LineEdit
		name_edit.text = "เจ๊ฝ้าย บางลำพู"
		var prov_opt: OptionButton = creator.get_node("%ProvinceOption") as OptionButton
		if prov_opt.item_count > 1:
			prov_opt.select(1)

		# Cycle each of the 5 slots
		for slot_id in ["hair", "face", "arm", "hand", "leg"]:
			creator.call("_select_slot_tab", slot_id)
			creator.call("_on_step_part", 1)
		await process_frame

		# Verify preview avatar is female and tattoo is hidden
		var preview_av: Node2D = creator.get_node("%KunioAvatar") as Node2D
		if str(preview_av.call("get_gender")) != "female":
			errors.append("Case 2 FAIL: Preview avatar did not switch to female")
		if bool(preview_av.call("is_tattoo_visible")):
			errors.append("Case 2 FAIL: Preview avatar tattoo layer should be hidden")

		# Click [เข้าซอยลุยเลย!]
		creator.call("_on_confirm_start_pressed")
		await process_frame

		var st_after: Dictionary = save_mgr.get("state") as Dictionary
		if not bool(st_after.get("onboarding_completed", false)):
			errors.append("Case 2 FAIL: onboarding_completed was not set to true")
		if str(st_after.get("gender", "")) != "female":
			errors.append("Case 2 FAIL: gender was not saved as female")
		if str(st_after.get("player_name", "")) != "เจ๊ฝ้าย บางลำพู":
			errors.append("Case 2 FAIL: player_name did not save properly")

		var bp_after: Dictionary = st_after.get("body_parts", {}) as Dictionary
		if bp_after.get("tattoo", "NOT_NULL") != null:
			errors.append("Case 2 FAIL: body_parts['tattoo'] must remain null after onboarding")
		for slot_id in ["hair", "face", "arm", "hand", "leg"]:
			var p: Variant = bp_after.get(slot_id, null)
			if not (p is Dictionary) or str((p as Dictionary).get("rarity", "")) != "C":
				errors.append("Case 2 FAIL: Starter slot '%s' must be Grade C" % slot_id)

		if bool(main_node.call("is_onboarding_visible")):
			errors.append("Case 2 FAIL: Character Creator did not close after confirm")
		if str(main_node.get("_active_tab_id")) != "soi_patrol":
			errors.append("Case 2 FAIL: Expected active tab to be soi_patrol after onboarding")

	# CASE 3: Verify Female Avatar renders correctly in Soi Patrol, Character Tab, and Battle Replay
	# 3A. Soi Patrol
	var patrol_tab: Node = main_node.get("_active_sub_scene")
	if patrol_tab == null:
		errors.append("Case 3A FAIL: soi_patrol tab missing")
	else:
		var patrol_avatar: Node2D = patrol_tab.get_node("%PlayerAvatar") as Node2D
		if str(patrol_avatar.call("get_gender")) != "female":
			errors.append("Case 3A FAIL: Soi Patrol PlayerAvatar gender is not female")
		if bool(patrol_avatar.call("is_tattoo_visible")):
			errors.append("Case 3A FAIL: Soi Patrol PlayerAvatar tattoo should be hidden")

		var soi_pool: Array = patrol_tab.get("_soi_pool") as Array
		var has_male_npc: bool = false
		var has_female_npc: bool = false
		for entry in soi_pool:
			if entry is Dictionary:
				var g_str: String = str((entry as Dictionary).get("gender", ""))
				if g_str == "male":
					has_male_npc = true
				elif g_str == "female":
					has_female_npc = true
		if not has_male_npc or not has_female_npc:
			errors.append("Case 3A FAIL: Soi Patrol pool should mix both male and female NPCs/players")

	# 3B. Character Tab
	main_node.call("_select_tab", "avatar")
	await process_frame
	var char_tab: Node = main_node.get("_active_sub_scene")
	if char_tab == null:
		errors.append("Case 3B FAIL: avatar tab missing")
	else:
		var char_avatar: Node2D = char_tab.get_node("%KunioAvatar") as Node2D
		if str(char_avatar.call("get_gender")) != "female":
			errors.append("Case 3B FAIL: Character Tab KunioAvatar gender is not female")
		if bool(char_avatar.call("is_tattoo_visible")):
			errors.append("Case 3B FAIL: Character Tab KunioAvatar tattoo should be hidden")

	# 3C. Battle Replay Tab
	main_node.call("_select_tab", "battle_replay")
	await process_frame
	var battle_tab: Node = main_node.get("_active_sub_scene")
	if battle_tab == null:
		errors.append("Case 3C FAIL: battle_replay tab missing")
	else:
		battle_tab.call("_on_start_brawl_pressed")
		await process_frame
		var fighter_nodes: Dictionary = battle_tab.get("_fighter_nodes") as Dictionary
		if not fighter_nodes.has("A_0"):
			errors.append("Case 3C FAIL: Player fighter A_0 not spawned in Battle Replay")
		else:
			var f_entry: Dictionary = fighter_nodes["A_0"] as Dictionary
			var battle_player_av: Node2D = f_entry.get("avatar") as Node2D
			if str(battle_player_av.call("get_gender")) != "female":
				errors.append("Case 3C FAIL: Battle Replay player avatar A_0 gender is not female")
			if bool(battle_player_av.call("is_tattoo_visible")):
				errors.append("Case 3C FAIL: Battle Replay player avatar A_0 tattoo should be hidden")

	# Clean up
	save_mgr.call("reset_save")
	main_node.queue_free()
	await process_frame

	if errors.is_empty():
		print("=== PATCH DAY 6.5 HEADLESS E2E TEST: ALL PASSED (0 ERRORS) ===")
		quit(0)
	else:
		for e in errors:
			push_error("TEST FAIL: " + e)
		quit(1)


func _fail(msg: String) -> void:
	push_error("TEST FAIL: " + msg)
	quit(1)
