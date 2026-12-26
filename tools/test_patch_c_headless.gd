extends SceneTree

## Headless E2E QA for Patch C:
## 1. 10 face bases / 20 hair bases -> 5-part gacha spawn (1 guaranteed A, no tattoo, preserves base face/hair)
## 2. Idle Combat config (10 waves, 8 enemies, 4 stage bosses 30s, Wave 9 rival handicap + nameplate)
## 3. current_stage scales O(1) Idle Offline rewards
## 4. 3 Combat Move slots (Tier 1/2/3) + 6 upgradeable moves (base 500, x1.45)
## 5. ShareManager (Facebook sharer URL + Telegram + Daily Quest dq_share)
## 6. Scene loading integrity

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
	print("=== PATCH C HEADLESS QA START ===")
	var cfg: Node = root.get_node_or_null("ConfigManager")
	var save: Node = root.get_node_or_null("SaveManager")
	var share: Node = root.get_node_or_null("ShareManager")
	_assert(cfg != null and save != null and share != null, "Autoloads ConfigManager, SaveManager, ShareManager loaded")
	if cfg == null or save == null or share == null:
		quit(1)
		return

	save.call("reset_save")
	save.call("add_cash", 100000)

	# 1. Config checks
	var faces: Array = cfg.call("get_face_bases")
	var hairs: Array = cfg.call("get_hair_bases")
	_assert(faces.size() == 10, "Config has 10 face_bases (got %d)" % faces.size())
	_assert(hairs.size() == 20, "Config has 20 hair_bases (got %d)" % hairs.size())

	var enemies: Array = cfg.call("get_idle_enemies")
	var bosses: Array = cfg.call("get_stage_bosses")
	var moves: Array = cfg.call("get_combat_moves")
	_assert(enemies.size() >= 14, "Config has >= 14 idle combat enemies (11 animals + 3 thugs, got %d)" % enemies.size())
	_assert(bosses.size() == 4, "Config has 4 stage bosses")
	_assert(int((bosses[0] as Dictionary).get("timer_sec", 0)) == 30, "Stage boss timer_sec == 30")
	_assert(moves.size() == 6, "Config has 6 starter combat moves")

	# 2. Appearance + Gacha spawn preserves base_face_id and base_hair_id
	save.call("set_appearance_bases", "face_base_07", "hair_base_19")
	var gacha: Dictionary = save.call("roll_spawn_gacha_parts", "female")
	var parts: Dictionary = gacha.get("parts", {})
	var a_count: int = 0
	for s in ["arm", "hand", "leg", "face", "hair"]:
		if str((parts.get(s, {}) as Dictionary).get("rarity", "")) == "A":
			a_count += 1
	_assert(a_count == 1, "Spawn gacha guarantees exactly 1 Grade A part")
	_assert(parts.get("tattoo", "NOT_NULL") == null, "Spawn gacha keeps tattoo == null")
	_assert(str(save.get("state").get("base_face_id", "")) == "face_base_07", "Gacha does NOT overwrite base_face_id")
	_assert(str(save.get("state").get("base_hair_id", "")) == "hair_base_19", "Gacha does NOT overwrite base_hair_id")

	# 3. current_stage scales Idle Offline rewards
	var r1: Dictionary = save.call("calculate_idle_offline_reward", 3600.0)
	save.call("advance_stage")
	save.call("advance_stage")
	_assert(int(save.call("get_current_stage")) == 3, "Stage advanced to 3")
	var r3: Dictionary = save.call("calculate_idle_offline_reward", 3600.0)
	_assert(int(r3.get("cash", 0)) > int(r1.get("cash", 0)), "Stage 3 idle cash > Stage 1 idle cash")
	_assert(int(r3.get("exp", 0)) > int(r1.get("exp", 0)), "Stage 3 idle exp > Stage 1 idle exp")

	# 4. Wave 9 rival snapshot + handicap formula + nameplate
	var rival_norm: Dictionary = save.call("pick_wave9_rival_snapshot", 1, false)
	var nameplate: String = str(rival_norm.get("nameplate", ""))
	_assert(nameplate.contains("[") and nameplate.contains("/") and nameplate.contains("Lv."), "Wave 9 rival nameplate formatted: %s" % nameplate)
	var rstats_norm: Dictionary = rival_norm.get("computed_rival_stats", {})
	_assert(is_equal_approx(float(rstats_norm.get("cap_mult", 0.0)), 0.95), "Wave 9 normal cap_mult == 0.95")
	var rival_retry: Dictionary = save.call("pick_wave9_rival_snapshot", 1, true)
	var rstats_retry: Dictionary = rival_retry.get("computed_rival_stats", {})
	_assert(is_equal_approx(float(rstats_retry.get("cap_mult", 0.0)), 0.85), "Wave 9 retry cap_mult == 0.85")

	# 5. Combat moves (3 slots unlocked at Tier 1/2/3 + upgrade cost 500 -> 725)
	_assert(int(save.call("get_unlocked_move_slot_count")) == 1, "Tier 1 unlocks 1 combat move slot")
	_assert(int(save.call("get_combat_move_upgrade_cost", "kunio_rapid_fist")) == 500, "Combat move Lv.1 upgrade cost == 500")
	var up_res: Dictionary = save.call("upgrade_combat_move", "kunio_rapid_fist")
	_assert(bool(up_res.get("ok", false)) and int(up_res.get("new_level", 0)) == 2, "Upgraded kunio_rapid_fist to Lv.2")
	_assert(int(save.call("get_combat_move_upgrade_cost", "kunio_rapid_fist")) == 725, "Combat move Lv.2 upgrade cost == 725 (x1.45)")

	# 6. ShareManager (Facebook + Telegram + dq_share)
	var fb_res: Dictionary = share.call("share_to_facebook", "ทดสอบแชร์ 2499", "test_c")
	var fb_url: String = str(fb_res.get("url", ""))
	_assert(fb_url.begins_with("https://www.facebook.com/sharer/sharer.php?u=") and fb_url.contains("&quote="), "ShareManager generates valid Facebook sharer URL")
	var tg_res: Dictionary = share.call("share_to_telegram", "ทดสอบแชร์ TG 2499", "test_c")
	_assert(bool(tg_res.get("ok", false)), "ShareManager Telegram share succeeds")
	var dq_st: Dictionary = save.call("get_daily_quests_status")
	var dq_share_done: bool = false
	for q_var in dq_st.get("quests", []):
		if str((q_var as Dictionary).get("id", "")) == "dq_share" and bool((q_var as Dictionary).get("done", false)):
			dq_share_done = true
	_assert(dq_share_done, "Sharing marks Daily Quest dq_share as completed")

	# 7. Scene loads
	var scenes_to_check: Array[String] = [
		"res://scenes/onboarding/character_creator.tscn",
		"res://scenes/avatar/kunio_avatar.tscn",
		"res://scenes/soi_patrol/combat_moves_bar.tscn",
		"res://scenes/soi_patrol/soi_patrol_tab.tscn",
		"res://scenes/main/welcome_back_modal.tscn",
		"res://scenes/battle_replay/battle_replay_tab.tscn",
		"res://scenes/arena/boxing_arena_panel.tscn",
	]
	for spath in scenes_to_check:
		var packed: PackedScene = load(spath) as PackedScene
		_assert(packed != null, "Loaded scene: %s" % spath)

	if _errors.is_empty():
		print("=== ALL PATCH C HEADLESS TESTS PASSED (%d/%d PASS, 0 ERRORS) ===" % [_passed, _passed])
		quit(0)
	else:
		print("=== PATCH C HEADLESS TESTS FAILED (%d errors) ===" % _errors.size())
		quit(1)
