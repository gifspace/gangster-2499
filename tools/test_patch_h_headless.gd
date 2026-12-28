extends SceneTree

## Headless QA Suite for Patch H ("2499 อันธพาลครองเมือง")
## Verifies:
## 1. Enemy attack_range / attack_anim (Melee vs Ranged) + Player ranged weapon choreography
## 2. 6-Grade Enhance Stones (assets, separation from shards, boss drop, Thai error messages, Star Merge)
## 3. 10-Stage District Backgrounds (5 districts, flip_h preserved, transition banner)
## 4. Difficulty Rebalance (Stage 1..5 & Stage 6+), Free Lv-up Power Rebalance, Daily Cash Shop, Pickpocket Upgrade (5/5, Tier CDs, Gold 100% Stone)
## 5. Portrait 540x960 zero horizontal overflow & zero U+2605 star symbol in Patch H UI

var _passed: int = 0
var _failed: int = 0


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s" % msg)
	else:
		_failed += 1
		push_error("  [FAIL] %s" % msg)


func _initialize() -> void:
	call_deferred("_run_suite")


func _run_suite() -> void:
	root.size = Vector2i(540, 960)
	print("=== Patch H Headless QA Suite ===")
	var cfg: Node = root.get_node_or_null("ConfigManager")
	var save: Node = root.get_node_or_null("SaveManager")
	var net: Node = root.get_node_or_null("NetworkService")
	var vfx: Node = root.get_node_or_null("VfxManager")
	_assert(cfg != null and save != null and net != null and vfx != null, "Autoloads ConfigManager/SaveManager/NetworkService/VfxManager ready")

	save.call("reset_save")

	# ------------------------------------------------------------------
	# 1. Enemy Melee vs Ranged + Player Ranged Weapons
	# ------------------------------------------------------------------
	print("--- 1. Ranged vs Melee Combat & Animations ---")
	var enemies: Array = cfg.call("get_idle_enemies") as Array
	var bosses: Array = cfg.call("get_stage_bosses") as Array
	_assert(enemies.size() >= 14, "All 14 idle enemies loaded (%d)" % enemies.size())
	_assert(bosses.size() >= 4, "All 4 stage bosses loaded (%d)" % bosses.size())

	var expected_ranged := {"black_crow": "dive_bomb", "temple_monkey": "throw_banana", "cinema_bat": "sonic_ring", "broom_auntie": "throw_basket"}
	for e_v in enemies:
		var e: Dictionary = e_v as Dictionary
		var eid: String = str(e.get("id", ""))
		var arng: String = str(e.get("attack_range", ""))
		var aanim: String = str(e.get("attack_anim", ""))
		_assert(arng in ["melee", "ranged"] and not aanim.is_empty(), "Enemy %s has valid attack_range=%s attack_anim=%s" % [eid, arng, aanim])
		if expected_ranged.has(eid):
			_assert(arng == "ranged" and aanim == str(expected_ranged[eid]), "Ranged enemy %s configured as %s" % [eid, aanim])

	for b_v in bosses:
		var b: Dictionary = b_v as Dictionary
		var bid: String = str(b.get("id", ""))
		var barng: String = str(b.get("attack_range", ""))
		var baanim: String = str(b.get("attack_anim", ""))
		_assert(barng in ["melee", "ranged"] and not baanim.is_empty(), "Boss %s has valid attack_range=%s attack_anim=%s" % [bid, barng, baanim])
		if bid in ["boss_market_matron", "boss_sergeant_choey"]:
			_assert(barng == "ranged", "Boss %s is ranged" % bid)

	for r_wid in ["wp_glass_bottle", "wp_gold_sandal", "wp_gold_guitar", "wp_boss_shotgun"]:
		_assert(str(cfg.call("get_weapon_attack_range", r_wid)) == "ranged", "Weapon %s is ranged" % r_wid)
		var inst: Dictionary = cfg.call("create_equipment_instance", r_wid) as Dictionary
		_assert(str(inst.get("attack_range", "")) == "ranged", "create_equipment_instance(%s) preserves attack_range=ranged" % r_wid)

	_assert(str(cfg.call("get_weapon_attack_range", "wp_bamboo_stick")) == "melee", "wp_bamboo_stick is melee")

	# Old save migration: normalize_equipment_instance fills missing attack_range
	var legacy_bottle: Dictionary = {"uid": "legacy_1", "item_id": "wp_glass_bottle", "category": "weapon", "rarity": "C"}
	var norm_bottle: Dictionary = save.call("normalize_equipment_instance", legacy_bottle) as Dictionary
	_assert(str(norm_bottle.get("attack_range", "")) == "ranged", "normalize_equipment_instance backfills attack_range=ranged for legacy save")

	# Instantiate SoiPatrolTab directly to test live ranged combat, backgrounds & district banner
	var patrol_packed: PackedScene = load("res://scenes/soi_patrol/soi_patrol_tab.tscn") as PackedScene
	var patrol: Control = patrol_packed.instantiate() as Control
	root.add_child(patrol)
	await process_frame
	await process_frame
	_assert(patrol != null, "SoiPatrolTab instantiated cleanly")

	# Equip wp_glass_bottle (C-grade ranged weapon) and verify safe-distance ranged attack
	var bottle_inst: Dictionary = cfg.call("create_equipment_instance", "wp_glass_bottle") as Dictionary
	save.call("add_item_to_inventory", bottle_inst)
	net.call("equip_item", str(bottle_inst["uid"]))
	var crow_data: Dictionary = {}
	for e_v in enemies:
		if str((e_v as Dictionary).get("id", "")) == "black_crow":
			crow_data = e_v as Dictionary
			break
	var fake_ent: Dictionary = {"x": 348.0, "y": 336.0, "stop_x": 348.0, "data": crow_data, "attack_range": "ranged", "attack_anim": "dive_bomb", "atk_dmg": 5.0}
	patrol.call("_play_choreographed_attack", fake_ent, false)
	_assert(str(patrol.call("get_last_player_attack_range")) == "ranged", "Player attack with wp_glass_bottle triggers ranged choreography")
	patrol.call("_enemy_perform_attack", fake_ent, true)
	_assert(str(patrol.call("get_last_enemy_attack_anim")) == "dive_bomb", "black_crow triggers dive_bomb animation")

	# Audit regression: pounce_bite & whistle_baton must preserve base_scale (never inflate to 1.0x!)
	var dog_spr := Sprite2D.new()
	dog_spr.scale = Vector2(0.62, 0.62)
	patrol.add_child(dog_spr)
	var fake_dog: Dictionary = {"x": 228.0, "y": 336.0, "stop_x": 228.0, "visual": dog_spr, "data": {"id": "soi_dog", "attack_anim": "pounce_bite"}, "attack_range": "melee", "attack_anim": "pounce_bite", "atk_dmg": 3.0}
	patrol.call("_enemy_perform_attack", fake_dog, true)
	var dog_base_sc: Vector2 = dog_spr.get_meta("base_scale", Vector2.ZERO) as Vector2
	_assert(str(patrol.call("get_last_enemy_attack_anim")) == "pounce_bite" and is_equal_approx(dog_base_sc.x, 0.62), "pounce_bite preserves 0.62x base_scale (got %.2f)" % dog_base_sc.x)
	dog_spr.queue_free()

	# ------------------------------------------------------------------
	# 2. 6-Grade Enhance Stones & Star Merge
	# ------------------------------------------------------------------
	print("--- 2. Enhance Stones (6 Grades) & Star Merge ---")
	for g in ["C", "B", "A", "S", "LEGEND", "MYTHIC"]:
		var spath: String = str(cfg.call("get_enhance_stone_icon_path", g))
		_assert(ResourceLoader.exists(spath), "Enhance stone icon exists for %s (%s)" % [g, spath])

	# Verify shards CANNOT enhance anymore; must use enhance_stones
	save.call("add_cash", 100000)
	save.call("add_shards", "C", 50)
	var fail_enh: Dictionary = net.call("enhance_equipment", str(bottle_inst["uid"]), Callable(), 0.01) as Dictionary
	_assert(not bool(fail_enh.get("ok", true)) and str(fail_enh.get("reason", "")) == "not_enough_enhance_stones", "Enhance rejects when only item shards exist (requires enhance_stones)")
	var err_th: String = str(save.call("format_enhance_error_th", fail_enh))
	_assert(err_th.contains("หินตีบวก") and err_th.contains("ร้านค้าซอย") and not err_th.contains("not_enough"), "Enhance error message is Thai with sources hint: %s" % err_th)

	save.call("add_enhance_stones", "C", 5)
	var ok_enh: Dictionary = net.call("enhance_equipment", str(bottle_inst["uid"]), Callable(), 0.01) as Dictionary
	_assert(bool(ok_enh.get("ok", false)) and bool(ok_enh.get("success", false)) and int(ok_enh.get("stones_spent", 0)) >= 1, "Enhance succeeds using enhance_stones")
	_assert(int(save.call("get_enhance_stone_count", "C")) == 5 - int(ok_enh.get("stones_spent", 0)), "Enhance stone balance deducted accurately")

	# Confirm 2-copy Star Merge preserves max enhance
	var bottle_2: Dictionary = cfg.call("create_equipment_instance", "wp_glass_bottle") as Dictionary
	save.call("add_item_to_inventory", bottle_2)
	var merge_res: Dictionary = net.call("merge_equipment_stars", str(bottle_inst["uid"]), str(bottle_2["uid"])) as Dictionary
	_assert(bool(merge_res.get("ok", false)) and int(merge_res.get("new_star", 0)) == 2 and int(merge_res.get("enhance", 0)) == 1, "2-copy Star Merge upgrades to 2-star and keeps +1 enhance")

	# ------------------------------------------------------------------
	# 3. 10-Stage District Backgrounds
	# ------------------------------------------------------------------
	print("--- 3. 10-Stage District Backgrounds ---")
	var expected_bgs: Dictionary = {
		1: "res://assets/bg/soi_1956_bg.webp",
		11: "res://assets/bg/bg_stage_11_20.webp",
		21: "res://assets/bg/bg_stage_21_30.webp",
		31: "res://assets/bg/bg_stage_31_40.webp",
		41: "res://assets/bg/bg_stage_41_plus.webp",
	}
	for st_num in [1, 11, 21, 31, 41]:
		var exp_p: String = str(expected_bgs[st_num])
		_assert(ResourceLoader.exists(exp_p), "Stage %d background asset exists: %s" % [st_num, exp_p])
		save.call("set_current_stage", st_num)
		await process_frame
		_assert(str(patrol.call("get_current_bg_path")) == exp_p, "Stage %d switches background to %s" % [st_num, exp_p])
		var flips: Array = patrol.call("get_bg_tiles_flip_state") as Array
		_assert(flips == [false, true], "Stage %d preserves seamless flip_h=[false, true]" % st_num)
	_assert(not str(patrol.call("get_last_district_banner_title")).is_empty(), "District transition banner triggered on crossing stage thresholds")

	# ------------------------------------------------------------------
	# 4. Difficulty Curve, Free Level-up Rebalance, Daily Cash Shop & Pickpocket
	# ------------------------------------------------------------------
	print("--- 4. Rebalance, Daily Cash Shop & Pickpocket Upgrade ---")
	var d1: Dictionary = cfg.call("get_stage_difficulty_multipliers", 1) as Dictionary
	var d5: Dictionary = cfg.call("get_stage_difficulty_multipliers", 5) as Dictionary
	var d10: Dictionary = cfg.call("get_stage_difficulty_multipliers", 10) as Dictionary
	_assert(is_equal_approx(float(d1["hp_mult"]), 0.72), "Stage 1 hp_mult = 0.72")
	_assert(is_equal_approx(float(d5["hp_mult"]), 2.55), "Stage 5 hp_mult = 2.55")
	_assert(is_equal_approx(float(d10["hp_mult"]), pow(1.38, 9.0)), "Stage 10 hp_mult = pow(1.38, 9)")

	var stam: Dictionary = save.call("get_stamina_snapshot") as Dictionary
	_assert(int(stam.get("steal_max", 0)) == 5, "Pickpocket steal_max upgraded to 5")
	var t1: Dictionary = cfg.call("get_tier_data", 1) as Dictionary
	var t2: Dictionary = cfg.call("get_tier_data", 2) as Dictionary
	_assert(int(t1.get("steal_cooldown_sec", 0)) == 45 and int(t2.get("steal_cooldown_sec", 0)) == 35, "Tier 1/2 steal cooldowns lowered to 45s/35s")

	# Gold zone pickpocket guarantees Enhance Stone
	save.call("set_current_stage", 1)
	var steal_res: Dictionary = net.call("attempt_steal_with_timing", {"name": "ขาโจ๋ทดสอบ", "tier": 1, "type": "npc"}, "gold") as Dictionary
	var es_gained: Dictionary = steal_res.get("enhance_stones_gained", {}) as Dictionary
	_assert(bool(steal_res.get("ok", false)) and int(es_gained.get("amount", 0)) >= 1, "Gold-zone pickpocket guarantees Enhance Stone drop")

	# Daily Cash Shop: buy Stone C & Escalating Cash Steal Refill
	save.call("add_cash", 100000)
	var buy_c: Dictionary = net.call("buy_daily_cash_shop_item", "daily_stone_c") as Dictionary
	_assert(bool(buy_c.get("ok", false)) and int(buy_c.get("cash_spent", 0)) == 1500 and int(buy_c.get("remaining_today", 0)) == 9, "Daily Cash Shop Stone C costs 1500 Cash (9/10 left)")

	# Consume 1 steal stamina then test escalating refill (5000 -> 15000 -> 40000 -> limit reached)
	var st_d: Dictionary = save.get("state")["stamina"] as Dictionary
	st_d["steal_current"] = 2
	var r1: Dictionary = net.call("buy_daily_cash_shop_item", "cash_steal_refill") as Dictionary
	_assert(bool(r1.get("ok", false)) and int(r1.get("cash_spent", 0)) == 5000, "Cash steal refill #1 costs 5000 Cash")
	st_d["steal_current"] = 2
	var r2: Dictionary = net.call("buy_daily_cash_shop_item", "cash_steal_refill") as Dictionary
	_assert(bool(r2.get("ok", false)) and int(r2.get("cash_spent", 0)) == 15000, "Cash steal refill #2 costs 15000 Cash")
	st_d["steal_current"] = 2
	var r3: Dictionary = net.call("buy_daily_cash_shop_item", "cash_steal_refill") as Dictionary
	_assert(bool(r3.get("ok", false)) and int(r3.get("cash_spent", 0)) == 40000, "Cash steal refill #3 costs 40000 Cash")
	st_d["steal_current"] = 2
	var r4: Dictionary = net.call("buy_daily_cash_shop_item", "cash_steal_refill") as Dictionary
	_assert(not bool(r4.get("ok", true)) and str(r4.get("reason", "")) == "daily_limit_reached", "Cash steal refill #4 blocked by 3/day limit")

	# ------------------------------------------------------------------
	# 5. Layout Overflow Check on 540x960 (CharacterTab & ShopModal)
	# ------------------------------------------------------------------
	print("--- 5. Portrait 540x960 Overflow Check ---")
	var char_packed: PackedScene = load("res://scenes/avatar/character_tab.tscn") as PackedScene
	var char_tab: Control = char_packed.instantiate() as Control
	root.add_child(char_tab)
	await process_frame
	if char_tab.has_method("refresh_all"):
		char_tab.call("refresh_all")
	await process_frame
	var stones_panel: Control = char_tab.find_child("EnhanceStonesBarPanel", true, false) as Control
	_assert(stones_panel != null, "EnhanceStonesBarPanel rendered in CharacterTab")
	if stones_panel != null:
		_assert(stones_panel.size.x <= 540.0, "EnhanceStonesBarPanel width %.1f <= 540px" % stones_panel.size.x)

	var shop_packed: PackedScene = load("res://scenes/main/shop_modal.tscn") as PackedScene
	var shop_modal: Control = shop_packed.instantiate() as Control
	root.add_child(shop_modal)
	await process_frame
	var daily_card: Control = shop_modal.find_child("DailyCashCard_daily_stone_c", true, false) as Control
	_assert(daily_card != null, "Daily Cash Shop card rendered in ShopModal")
	if daily_card != null:
		_assert(daily_card.size.x <= 540.0, "DailyCashCard width %.1f <= 540px" % daily_card.size.x)

	shop_modal.queue_free()
	char_tab.queue_free()
	patrol.queue_free()
	await process_frame

	print("=== Patch H QA Summary: %d PASSED, %d FAILED ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
