extends SceneTree

## Runtime Audit Headless QA Test Suite
## Verifies all 6 bug fixes from implementation_plan.md plus main.tscn instantiation.

func _init() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	var errors: Array[String] = []
	print("=== RUNTIME AUDIT HEADLESS QA START ===")

	var cfg_mgr: Node = root.get_node_or_null("ConfigManager")
	var save_mgr: Node = root.get_node_or_null("SaveManager")
	if cfg_mgr == null or save_mgr == null:
		_fail("Missing required Autoloads (ConfigManager/SaveManager)")
		return

	# Clean state before audit
	save_mgr.call("reset_save")

	# ---------------------------------------------------------
	# Bug #1: complete_onboarding() preserves Grade A/B rarity
	# ---------------------------------------------------------
	var selected_parts: Dictionary = {
		"hair": {
			"id": "audit_hair_a",
			"name": "ทรงผมเกรด A ทดสอบ",
			"style": "test_a",
			"rarity": "A",
			"bonus_pct": 12.0,
		},
		"face": {
			"id": "audit_face_b",
			"name": "ใบหน้าเกรด B ทดสอบ",
			"style": "test_b",
			"rarity": "B",
			"bonus_pct": 7.0,
		},
	}
	save_mgr.call("complete_onboarding", "male", "นักเลงทดสอบ", "พระนคร", selected_parts)
	var st1: Dictionary = save_mgr.get("state") as Dictionary
	var bp: Dictionary = st1.get("body_parts", {}) as Dictionary
	var hair_rarity: String = str((bp.get("hair", {}) as Dictionary).get("rarity", ""))
	var face_rarity: String = str((bp.get("face", {}) as Dictionary).get("rarity", ""))
	var starter_slots: Array = cfg_mgr.call("get_starter_body_slot_ids") as Array
	var default_slot: String = ""
	for s in starter_slots:
		var sid: String = str(s)
		if sid != "hair" and sid != "face" and sid != "tattoo":
			default_slot = sid
			break
	var default_rarity: String = str((bp.get(default_slot, {}) as Dictionary).get("rarity", "")) if not default_slot.is_empty() else ""
	if hair_rarity != "A":
		errors.append("Bug #1: expected hair rarity 'A', got '%s'" % hair_rarity)
	if face_rarity != "B":
		errors.append("Bug #1: expected face rarity 'B', got '%s'" % face_rarity)
	if default_slot.is_empty() or default_rarity != "C":
		errors.append("Bug #1: expected default %s rarity 'C', got '%s'" % [default_slot, default_rarity])
	if hair_rarity == "A" and face_rarity == "B" and not default_slot.is_empty() and default_rarity == "C":
		print("[PASS] Bug #1: complete_onboarding() preserved A/B rarities and defaulted %s to C" % default_slot)

	# ---------------------------------------------------------
	# Bug #2: Salvage duplicate keys match CharacterTab reads
	# ---------------------------------------------------------
	var dup_a: Dictionary = {
		"uid": "audit_dup_1",
		"catalog_id": "audit_weapon_s",
		"slot_id": "weapon",
		"name": "อาวุธทดสอบ S",
		"rarity": "S",
	}
	var dup_b: Dictionary = {
		"uid": "audit_dup_2",
		"catalog_id": "audit_weapon_s",
		"slot_id": "weapon",
		"name": "อาวุธทดสอบ S",
		"rarity": "S",
	}
	var single_c: Dictionary = {
		"uid": "audit_single_c",
		"catalog_id": "audit_weapon_c",
		"slot_id": "weapon",
		"name": "อาวุธทดสอบ C",
		"rarity": "C",
	}
	var inv: Array = (save_mgr.get("state") as Dictionary).get("inventory", []) as Array
	inv.append(dup_a)
	inv.append(dup_b)
	inv.append(single_c)
	(save_mgr.get("state") as Dictionary)["inventory"] = inv

	var sal_all: Dictionary = save_mgr.call("salvage_all_duplicates") as Dictionary
	for req_key in ["salvaged_count", "total_cash", "total_shards"]:
		if not sal_all.has(req_key):
			errors.append("Bug #2: salvage_all_duplicates() missing key '%s'" % req_key)
	if int(sal_all.get("salvaged_count", 0)) < 1:
		errors.append("Bug #2: salvage_all_duplicates() expected salvaged_count >= 1, got %s" % str(sal_all))
	if not (sal_all.get("total_shards", null) is Dictionary):
		errors.append("Bug #2: salvage_all_duplicates() total_shards is not a Dictionary")

	var sal_one: Dictionary = save_mgr.call("salvage_item", "audit_single_c") as Dictionary
	if not bool(sal_one.get("ok", false)) or not sal_one.has("shard_type"):
		errors.append("Bug #2: salvage_item() failed or missing key 'shard_type': %s" % str(sal_one))

	var char_tab_src: String = FileAccess.get_file_as_string("res://scenes/avatar/character_tab.gd")
	for expected_token in ["\"salvaged_count\"", "\"total_cash\"", "\"total_shards\"", "\"shard_type\""]:
		if char_tab_src.find(expected_token) == -1:
			errors.append("Bug #2: character_tab.gd does not read %s" % expected_token)
	if not errors.any(func(e: String) -> bool: return e.begins_with("Bug #2:")):
		print("[PASS] Bug #2: Salvage keys (salvaged_count, total_cash, total_shards, shard_type) verified")

	# ---------------------------------------------------------
	# Bug #3: soi_patrol_tab.tscn Wave 9 -> Wave 10 keeps buttons visible
	# ---------------------------------------------------------
	var soi_packed: PackedScene = load("res://scenes/soi_patrol/soi_patrol_tab.tscn")
	if soi_packed == null:
		errors.append("Bug #3: Failed to load res://scenes/soi_patrol/soi_patrol_tab.tscn")
	else:
		var soi_node: Node = soi_packed.instantiate()
		root.add_child(soi_node)
		await process_frame

		soi_node.set("_current_wave", 9)
		soi_node.call("_handle_enemy_defeated")
		await process_frame

		var cur_wave: int = int(soi_node.get("_current_wave"))
		var w9_def: bool = bool(soi_node.get("_wave9_defeated"))
		var btn_steal: CanvasItem = soi_node.get("_btn_steal_rival") as CanvasItem
		var btn_bid: CanvasItem = soi_node.get("_btn_bid_rival") as CanvasItem
		var btn_fb: CanvasItem = soi_node.get("_btn_wave9_share_fb") as CanvasItem
		var btn_tg: CanvasItem = soi_node.get("_btn_wave9_share_tg") as CanvasItem

		if cur_wave != 10:
			errors.append("Bug #3: Expected _current_wave == 10 after defeating Wave 9, got %d" % cur_wave)
		if not w9_def:
			errors.append("Bug #3: _wave9_defeated was reset to false on Wave 9 -> Wave 10 transition")
		if btn_steal == null or not btn_steal.visible:
			errors.append("Bug #3: _btn_steal_rival not visible on Wave 10 after defeating Wave 9")
		if btn_bid == null or not btn_bid.visible:
			errors.append("Bug #3: _btn_bid_rival not visible on Wave 10 after defeating Wave 9")
		if btn_fb == null or not btn_fb.visible:
			errors.append("Bug #3: _btn_wave9_share_fb not visible on Wave 10 after defeating Wave 9")
		if btn_tg == null or not btn_tg.visible:
			errors.append("Bug #3: _btn_wave9_share_tg not visible on Wave 10 after defeating Wave 9")

		# Verify starting a fresh stage / Wave 1 hides them again
		soi_node.call("_spawn_wave", 1)
		await process_frame
		if bool(soi_node.get("_wave9_defeated")):
			errors.append("Bug #3: _wave9_defeated did not reset when spawning Wave 1")
		if (btn_steal != null and btn_steal.visible) or (btn_bid != null and btn_bid.visible) or (btn_fb != null and btn_fb.visible) or (btn_tg != null and btn_tg.visible):
			errors.append("Bug #3: Wave 9 reward buttons remained visible after spawning Wave 1")

		soi_node.queue_free()
		await process_frame
		if not errors.any(func(e: String) -> bool: return e.begins_with("Bug #3:")):
			print("[PASS] Bug #3: soi_patrol_tab.tscn Wave 9 -> 10 keeps all 4 reward buttons visible, Wave 1 hides them")

	# ---------------------------------------------------------
	# Bug #4: secret_male_gambler unlocks when gamble_loss == 15
	# ---------------------------------------------------------
	var st4: Dictionary = save_mgr.get("state") as Dictionary
	st4["gender"] = "male"
	var act_stats: Dictionary = st4.get("user_activity_stats", {}) as Dictionary
	act_stats["gamble_loss"] = 15
	st4["user_activity_stats"] = act_stats
	var eligible: Array = save_mgr.call("get_eligible_secret_occupations") as Array
	var found_gambler: bool = false
	for entry in eligible:
		if entry is Dictionary and str((entry as Dictionary).get("id", "")) == "secret_male_gambler":
			found_gambler = true
			break
	if not found_gambler:
		errors.append("Bug #4: secret_male_gambler did not unlock when gamble_loss == 15 (eligible=%s)" % str(eligible))
	else:
		print("[PASS] Bug #4: secret_male_gambler unlocks when gamble_loss == 15")

	# ---------------------------------------------------------
	# Bug #5: claim_idle_offline_reward("double_share_fb" / "double_share_tg")
	# ---------------------------------------------------------
	var st5: Dictionary = save_mgr.get("state") as Dictionary
	for share_mode in ["double_share_fb", "double_share_tg"]:
		st5["pending_idle_reward"] = {
			"ready": true,
			"cash": 100,
			"exp": 50,
			"items": [],
			"double_claim_gems_cost": 20,
			"double_claim_allow_share": true,
		}
		var claim_res: Dictionary = save_mgr.call("claim_idle_offline_reward", share_mode) as Dictionary
		if not bool(claim_res.get("ok", false)):
			errors.append("Bug #5: claim_idle_offline_reward('%s') failed: %s" % [share_mode, str(claim_res)])
		elif not bool(claim_res.get("doubled", false)) or int(claim_res.get("cash", 0)) != 200 or int(claim_res.get("exp", 0)) != 100:
			errors.append("Bug #5: claim_idle_offline_reward('%s') did not double rewards: %s" % [share_mode, str(claim_res)])
	if not errors.any(func(e: String) -> bool: return e.begins_with("Bug #5:")):
		print("[PASS] Bug #5: claim_idle_offline_reward('double_share_fb' & 'double_share_tg') succeeded with x2 rewards")

	# ---------------------------------------------------------
	# Bug #6: character_creator.tscn AvatarAnchor offset_top & KunioAvatar scale
	# ---------------------------------------------------------
	var cc_packed: PackedScene = load("res://scenes/onboarding/character_creator.tscn")
	if cc_packed == null:
		errors.append("Bug #6: Failed to load res://scenes/onboarding/character_creator.tscn")
	else:
		var cc_node: Node = cc_packed.instantiate()
		root.add_child(cc_node)
		await process_frame

		var avatar_anchor: Control = cc_node.get_node_or_null("%AvatarAnchor") as Control
		var kunio_avatar: Node2D = cc_node.get_node_or_null("%KunioAvatar") as Node2D
		if avatar_anchor == null:
			errors.append("Bug #6: AvatarAnchor node not found in character_creator.tscn")
		elif not is_equal_approx(avatar_anchor.offset_top, 6.0):
			errors.append("Bug #6: Expected AvatarAnchor offset_top == 6.0, got %.2f" % avatar_anchor.offset_top)
		if kunio_avatar == null:
			errors.append("Bug #6: KunioAvatar node not found in character_creator.tscn")
		elif kunio_avatar.scale.x > 1.2001 or kunio_avatar.scale.y > 1.2001:
			errors.append("Bug #6: Expected KunioAvatar scale <= (1.2, 1.2), got %s" % str(kunio_avatar.scale))

		cc_node.queue_free()
		await process_frame
		if not errors.any(func(e: String) -> bool: return e.begins_with("Bug #6:")):
			print("[PASS] Bug #6: character_creator.tscn AvatarAnchor offset_top==6.0 & KunioAvatar scale<=1.2 verified")

	# ---------------------------------------------------------
	# Main scene instantiation check
	# ---------------------------------------------------------
	var main_packed: PackedScene = load("res://scenes/main/main.tscn")
	if main_packed == null:
		errors.append("Main: Failed to load res://scenes/main/main.tscn")
	else:
		var main_node: Node = main_packed.instantiate()
		root.add_child(main_node)
		await process_frame
		await process_frame
		main_node.queue_free()
		await process_frame
		print("[PASS] Main: res://scenes/main/main.tscn instantiated cleanly")

	# Clean up test save
	save_mgr.call("reset_save")

	if not errors.is_empty():
		print("=== RUNTIME AUDIT HEADLESS QA FAILED (%d errors) ===" % errors.size())
		for e in errors:
			print("  [ERROR] %s" % e)
		quit(1)
		return

	print("=== RUNTIME AUDIT HEADLESS QA PASSED (0 ERRORS) ===")
	quit(0)


func _fail(msg: String) -> void:
	print("[FATAL] %s" % msg)
	quit(1)
