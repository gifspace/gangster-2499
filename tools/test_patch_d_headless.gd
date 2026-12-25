extends SceneTree

## Headless E2E QA for Patch D:
## 1. game_config.json 4 categories, 3 max equipped slots, exact weights, unique IDs, all 25 signature items, amulet_frames
## 2. NetworkService (USE_MOCK = true) equip 3-of-4, same-cat replace, 4th-cat slots_full + swap, shard craft 4 categories, anti-steal (-30% / -50%)
## 3. Miracle Passives in soi_patrol_tab.tscn: am_benjapakee_soiluek triggers "แคล้วคลาด!" at 25% HP, invulnerable_block triggers "เหนียว!"/"ไม่เข้า!", sidekick sprite spawns
## 4. Obtaining an S+ amulet triggers AmuletInspectModal + Soi Central Chat auto-log without errors
## 5. Amulet Altar ("หิ้งพระ 2499") codex grants +1% all-stat per unique amulet (capped at +25%) and loads cleanly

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
	print("=== PATCH D HEADLESS QA START ===")
	var cfg: Node = root.get_node_or_null("ConfigManager")
	var save: Node = root.get_node_or_null("SaveManager")
	var net: Node = root.get_node_or_null("NetworkService")
	var bus: Node = root.get_node_or_null("EventBus")
	_assert(cfg != null and save != null and net != null and bus != null, "Autoloads ConfigManager, SaveManager, NetworkService, EventBus loaded")
	if cfg == null or save == null or net == null or bus == null:
		quit(1)
		return

	_assert(bool(net.get("USE_MOCK")) == true, "NetworkService.USE_MOCK == true by default")
	save.call("reset_save")
	save.call("add_cash", 5000000)
	save.call("add_shards", "S", 200)
	save.call("add_shards", "LEGEND", 200)
	save.call("add_shards", "MYTHIC", 200)

	# 1. Config checks
	var cats: Array = cfg.call("get_equipment_categories")
	_assert(cats.size() == 4, "Equipment has 4 categories (got %d)" % cats.size())
	_assert(int(cfg.call("get_max_equipped_slots")) == 3, "max_equipped_slots == 3")

	var weights: Dictionary = cfg.call("get_equipment_rarity_weights")
	var w_sum: float = 0.0
	for k in weights.keys():
		w_sum += float(weights[k])
	_assert(is_equal_approx(w_sum, 1.0), "Equipment rarity weights sum to 1.0 (got %.4f)" % w_sum)
	_assert(is_equal_approx(float(weights.get("MYTHIC", 0.0)), 0.005), "MYTHIC weight == 0.005")
	_assert(is_equal_approx(float(cfg.call("get_equipment_stat_scale", "S")), 2.0), "S stat scale == 2.0 (+100%)")
	_assert(is_equal_approx(float(cfg.call("get_equipment_stat_scale", "LEGEND")), 2.35), "LEGEND stat scale == 2.35 (+135%)")
	_assert(is_equal_approx(float(cfg.call("get_equipment_stat_scale", "MYTHIC")), 2.7), "MYTHIC stat scale == 2.70 (+170%)")

	var catalog: Array = cfg.call("get_equipment_catalog")
	var seen_ids: Dictionary = {}
	var dupes: int = 0
	for entry in catalog:
		var cid: String = str((entry as Dictionary).get("id", ""))
		if seen_ids.has(cid):
			dupes += 1
		seen_ids[cid] = true
	_assert(dupes == 0 and catalog.size() >= 25, "All %d equipment catalog IDs are unique" % catalog.size())

	var required_ids: Array[String] = [
		"wp_gold_sandal", "wp_barbed_bat", "wp_gold_guitar", "wp_port_katana", "wp_boss_shotgun", "wp_lek_lai_knuckles",
		"am_tiger_takrut", "am_lucky_charm", "am_luangpho_wai", "am_khunphaen_thonglor", "am_saber_tiger", "am_benjapakee_soiluek", "am_leklai_2499",
		"dr_rayban_2499", "dr_street_sneakers", "dr_leather_jacket", "dr_boss_loafers", "dr_white_silk_suit", "dr_emperor_sandals",
		"fx_vespa_1956", "fx_transistor_radio", "fx_army_jeep", "fx_righthand_gunner", "fx_convertible_2499", "fx_parade_band",
	]
	var missing_sigs: Array[String] = []
	for rid in required_ids:
		if not seen_ids.has(rid):
			missing_sigs.append(rid)
	_assert(missing_sigs.is_empty(), "All 25 signature S/LEGEND/MYTHIC items exist in catalog (missing: %s)" % ", ".join(missing_sigs))

	var am_frames: Dictionary = cfg.call("get_amulet_frames_map")
	_assert(str((am_frames.get("MYTHIC", {}) as Dictionary).get("style", "")) == "ancient_gold_aura", "amulet_frames MYTHIC == ancient_gold_aura")
	_assert(str((am_frames.get("LEGEND", {}) as Dictionary).get("style", "")) == "diamond_gold_5baht", "amulet_frames LEGEND == diamond_gold_5baht")

	# 2. Equipping 3 of 4 categories via NetworkService
	var wp1: Dictionary = cfg.call("create_equipment_instance", "wp_gold_guitar")
	var wp2: Dictionary = cfg.call("create_equipment_instance", "wp_port_katana")
	var am1: Dictionary = cfg.call("create_equipment_instance", "am_benjapakee_soiluek")
	var dr1: Dictionary = cfg.call("create_equipment_instance", "dr_white_silk_suit")
	var fx1: Dictionary = cfg.call("create_equipment_instance", "fx_righthand_gunner")

	net.call("grant_item_to_player", wp1, "test")
	net.call("grant_item_to_player", wp2, "test")
	net.call("grant_item_to_player", am1, "test")
	net.call("grant_item_to_player", dr1, "test")
	net.call("grant_item_to_player", fx1, "test")

	var eq_w1: Dictionary = net.call("equip_item", str(wp1["uid"]))
	var eq_a1: Dictionary = net.call("equip_item", str(am1["uid"]))
	var eq_d1: Dictionary = net.call("equip_item", str(dr1["uid"]))
	_assert(bool(eq_w1.get("ok", false)) and bool(eq_a1.get("ok", false)) and bool(eq_d1.get("ok", false)), "Equipped 3 categories (weapon, amulet, drip) via NetworkService")
	_assert((save.call("get_equipped_categories") as Array).size() == 3, "Exactly 3 active slots occupied")

	# Replace same category (weapon -> wp2)
	var eq_w2: Dictionary = net.call("equip_item", str(wp2["uid"]))
	_assert(bool(eq_w2.get("ok", false)) and (save.call("get_equipped_categories") as Array).size() == 3, "Equipping 2nd weapon replaces weapon slot seamlessly")

	# Attempt 4th category (flex) when 3 slots full -> slots_full
	var eq_f1_blocked: Dictionary = net.call("equip_item", str(fx1["uid"]))
	_assert(not bool(eq_f1_blocked.get("ok", false)) and str(eq_f1_blocked.get("reason", "")) == "slots_full", "Equipping 4th category when 3/3 full returns reason == slots_full")

	# 1-tap swap (replace drip with flex)
	var eq_f1_swap: Dictionary = net.call("swap_equipment", str(fx1["uid"]), "drip")
	_assert(bool(eq_f1_swap.get("ok", false)) and (save.call("get_equipped_categories") as Array).size() == 3, "1-tap swap replaced drip with flex (still 3/3 slots)")
	_assert(not (save.call("get_equipped_categories") as Array).has("drip") and (save.call("get_equipped_categories") as Array).has("flex"), "Equipped categories now include weapon, amulet, flex")

	# 3. Anti-steal check via NetworkService (-30% and -50%)
	var steal_wai: Dictionary = net.call("calculate_steal_chance", 0.70, {"equipped_amulet_id": "am_luangpho_wai"})
	_assert(is_equal_approx(float(steal_wai.get("anti_steal_pct", 0.0)), 0.30) and is_equal_approx(float(steal_wai.get("effective_chance", 0.0)), 0.40), "Anti-steal am_luangpho_wai reduces steal chance by -30%")
	var steal_benja: Dictionary = net.call("calculate_steal_chance", 0.70, {"equipped_amulet_id": "am_benjapakee_soiluek"})
	_assert(is_equal_approx(float(steal_benja.get("anti_steal_pct", 0.0)), 0.50) and is_equal_approx(float(steal_benja.get("effective_chance", 0.0)), 0.20), "Anti-steal am_benjapakee_soiluek reduces steal chance by -50%")

	# 4. Shard Craft all 4 categories via NetworkService
	for cat_target in ["weapon", "amulet", "drip", "flex"]:
		var cres: Dictionary = net.call("craft_shard_item", "S", cat_target)
		var citem: Dictionary = cres.get("item", {}) as Dictionary
		_assert(bool(cres.get("ok", false)) and str(citem.get("category", "")) == cat_target and str(citem.get("rarity", "")) == "S", "Shard craft S for category '%s' succeeded" % cat_target)

	# 5. Combat Miracle Passives in soi_patrol_tab.tscn
	var patrol_packed: PackedScene = load("res://scenes/soi_patrol/soi_patrol_tab.tscn") as PackedScene
	_assert(patrol_packed != null, "Loaded soi_patrol_tab.tscn")
	var patrol_inst: Node = patrol_packed.instantiate()
	root.add_child(patrol_inst)
	await process_frame

	# Check sidekick sprite spawned for fx_righthand_gunner
	var sidekick_node: Variant = patrol_inst.get("_sidekick_node")
	_assert(sidekick_node != null and is_instance_valid(sidekick_node), "fx_righthand_gunner spawns mini Kunio sidekick sprite in Idle Combat")

	# Check invulnerable_block ("เหนียว!" / "ไม่เข้า!")
	var blk_res: Dictionary = patrol_inst.call("apply_incoming_damage", 100.0, true, true)
	var blk_txt: String = str(blk_res.get("floating_text", ""))
	_assert(bool(blk_res.get("blocked", false)) and (blk_txt == "เหนียว!" or blk_txt == "ไม่เข้า!"), "S+ amulet invulnerable_block blocks 100%% dmg with '%s'" % blk_txt)

	# Check am_benjapakee_soiluek cheat_death_once ("แคล้วคลาด!" at 25% HP)
	patrol_inst.set("_cheat_death_used_this_match", false)
	patrol_inst.set("_player_max_hp", 400.0)
	patrol_inst.set("_player_hp", 50.0)
	var cd_res: Dictionary = patrol_inst.call("apply_incoming_damage", 9999.0, true, false)
	# Note: random invulnerable_block might trigger first; retry deterministic check if blocked
	var attempts: int = 0
	while bool(cd_res.get("blocked", false)) and attempts < 20:
		attempts += 1
		patrol_inst.set("_player_hp", 50.0)
		cd_res = patrol_inst.call("apply_incoming_damage", 9999.0, true, false)
	_assert(bool(cd_res.get("cheated_death", false)) and str(cd_res.get("floating_text", "")) == "แคล้วคลาด!" and is_equal_approx(float(cd_res.get("remaining_hp", 0.0)), 100.0), "am_benjapakee_soiluek triggers 'แคล้วคลาด!' and survives lethal hit at 25% HP (100/400)")
	patrol_inst.queue_free()

	# 6. Obtaining an S+ amulet triggers AmuletInspectModal + Soi Central Chat auto-log
	var captured_logs: Array[String] = []
	bus.connect("auto_log_posted", func(msg: String, _cat: String) -> void:
		captured_logs.append(msg)
	)
	var main_packed: PackedScene = load("res://scenes/main/main.tscn") as PackedScene
	_assert(main_packed != null, "Loaded main.tscn")
	var main_inst: Node = main_packed.instantiate()
	root.add_child(main_inst)
	await process_frame

	var rare_am: Dictionary = cfg.call("create_equipment_instance", "am_khunphaen_thonglor")
	net.call("grant_item_to_player", rare_am, "steal")
	await process_frame

	var inspect_modal: Control = main_inst.call("get_amulet_inspect_modal") as Control
	_assert(inspect_modal != null and inspect_modal.visible, "Obtaining S+ amulet opens AmuletInspectModal")
	var found_reveal_chat: bool = false
	for l in captured_logs:
		if l.contains("ส่องได้") and l.contains("ขุนแผนพรายซอยทองหล่อ") and l.contains("LEGEND") and l.contains("พิมพ์นิยม!"):
			found_reveal_chat = true
			break
	_assert(found_reveal_chat, "AmuletInspectModal auto-posted '[PlayerName] ส่องได้ [AmuletName (RARITY)] พิมพ์นิยม!' to Soi Chat")
	main_inst.queue_free()

	# 7. Amulet Altar (+1% per unique amulet, capped at +25%) & CodexUI scene check
	save.call("reset_save")
	net.call("unlock_collection_entry", "amulets", "am_tiger_takrut")
	net.call("unlock_collection_entry", "amulets", "am_lucky_charm")
	net.call("unlock_collection_entry", "amulets", "am_benjapakee_soiluek")
	_assert(is_equal_approx(float(save.call("get_amulet_altar_bonus_pct")), 0.03), "3 unique amulets grant +3% all-stat bonus")
	for i in range(30):
		net.call("unlock_collection_entry", "amulets", "am_mock_%02d" % i)
	_assert(is_equal_approx(float(save.call("get_amulet_altar_bonus_pct")), 0.25), "Amulet Altar collection bonus caps cleanly at +25%")

	var codex_packed: PackedScene = load("res://scenes/avatar/codex_panel.tscn") as PackedScene
	var char_packed: PackedScene = load("res://scenes/avatar/character_tab.tscn") as PackedScene
	_assert(codex_packed != null and char_packed != null, "Loaded codex_panel.tscn and character_tab.tscn")
	var codex_inst: Control = codex_packed.instantiate() as Control
	root.add_child(codex_inst)
	await process_frame
	codex_inst.call("open_panel", "altar")
	_assert(codex_inst.visible, "CodexPanel opens Amulet Altar ('หิ้งพระ 2499') tab cleanly")
	codex_inst.queue_free()

	if _errors.is_empty():
		print("=== ALL PATCH D HEADLESS TESTS PASSED (%d/%d PASS, 0 ERRORS) ===" % [_passed, _passed])
		quit(0)
	else:
		print("=== PATCH D HEADLESS TESTS FAILED (%d errors) ===" % _errors.size())
		quit(1)
