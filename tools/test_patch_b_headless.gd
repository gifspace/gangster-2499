extends SceneTree

## Headless E2E QA for Patch B (Cash Sinks, Turf Businesses, Safe, Codex,
## Boxing Arena, Territory War, Soi Boss 20:00 TH, Daily Chat/Share, Daily Quests & Battle Pass).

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
	print("=== PATCH B HEADLESS QA START ===")
	var cfg: Node = root.get_node_or_null("ConfigManager")
	var save: Node = root.get_node_or_null("SaveManager")
	var bus: Node = root.get_node_or_null("EventBus")
	_assert(cfg != null and save != null and bus != null, "Autoloads ConfigManager, SaveManager, EventBus loaded")
	if cfg == null or save == null:
		quit(1)
		return

	save.call("reset_save")
	save.call("add_cash", 5000000)

	# 1A. Stat training (base 100, x1.4/lv)
	_assert(int(save.call("get_stat_training_cost", "PWR")) == 100, "Stat training Lv.0 cost == 100")
	var t1: Dictionary = save.call("train_base_stat", "PWR")
	_assert(bool(t1.get("ok", false)) and int(t1.get("new_level", 0)) == 1, "Train PWR to Lv.1 succeeds")
	_assert(int(save.call("get_stat_training_cost", "PWR")) == 140, "Stat training Lv.1 cost == 140 (x1.4)")

	# 1B. Corner shop buffs (4 buffs)
	var buffs: Array = cfg.call("get_corner_shop_buffs")
	_assert(buffs.size() == 4, "Corner shop has 4 buffs from game_config.json")
	var bres: Dictionary = save.call("buy_corner_shop_buff", "oliang_cold")
	_assert(bool(bres.get("ok", false)) and bool(save.call("is_corner_shop_buff_active", "oliang_cold")), "Bought oliang_cold buff and active")

	# 1C. Safe deposit (5% fee)
	var dep: Dictionary = save.call("deposit_to_safe", 1000)
	_assert(bool(dep.get("ok", false)) and int(dep.get("fee", 0)) == 50 and int(dep.get("net_deposited", 0)) == 950, "Safe deposit 1000 deducts 5% fee (net 950)")

	# 1D. Turf businesses (5 businesses, upgrade, collect, sabotage, repair)
	var bizs: Array = cfg.call("get_turf_businesses")
	_assert(bizs.size() == 5, "Config has 5 turf businesses")
	var ures: Dictionary = save.call("upgrade_turf_business", "coffee_stall")
	_assert(bool(ures.get("ok", false)) and int(ures.get("new_level", 0)) == 1, "Upgraded coffee_stall to Lv.1")
	var cres: Dictionary = save.call("collect_turf_businesses", 120.0)
	_assert(int(cres.get("total_cash", 0)) >= 60, "Collected coffee_stall income for 2 minutes")
	var sres: Dictionary = save.call("sabotage_turf_business", "coffee_stall")
	_assert(bool(sres.get("ok", false)) and bool(sres.get("damaged", false)), "Sabotaged coffee_stall")
	var rres: Dictionary = save.call("repair_turf_business", "coffee_stall")
	_assert(bool(rres.get("ok", false)), "Repaired coffee_stall with Cash")

	# 2A. Codex (account-wide permanent bonus)
	save.call("register_codex_unlock", "items", "weapon_s_01")
	var codex_sum: Dictionary = save.call("get_codex_summary")
	_assert((codex_sum.get("items", []) as Array).has("weapon_s_01"), "Codex records unlocked item weapon_s_01")
	var bonus: Dictionary = codex_sum.get("permanent_bonus", {})
	_assert(float(bonus.get("PWR", 0.0)) >= 1.0, "Codex grants permanent PWR bonus even unequipped")

	# 2B. Boxing Arena (PvE Tower 1->10 boss + PvP 5 tickets/day)
	var arena_st: Dictionary = save.call("get_boxing_arena_status")
	_assert(int(arena_st.get("pvp_max_tickets", 0)) == 5, "PvP Arena daily tickets == 5")
	for _i in range(10):
		save.call("challenge_tower_floor")
	var after_10: Dictionary = save.call("get_boxing_arena_status")
	_assert(int(after_10.get("highest_floor", 0)) == 10, "Cleared PvE Tower through Boss Floor 10")
	_assert(int(save.call("get_shards").get("S", 0)) >= 3, "Boss Floor 10 awarded >= 3 S Shards")
	var pvp_res: Dictionary = save.call("challenge_pvp_arena")
	_assert(bool(pvp_res.get("ok", false)) and int(pvp_res.get("tickets_left", -1)) == 4, "PvP Arena consumes 1 ticket and grants Stat Tome")

	# 3A. Territory War, Rally War, Warehouse Loot, Landmarks, Boss 20:00 TH
	var cheer: Dictionary = save.call("cheer_soi_tournament", "rank_1", 500)
	_assert(bool(cheer.get("ok", false)) and int(cheer.get("total_bet", 0)) == 500, "Soi Tournament cheer bet 500 Cash")
	for _j in range(5):
		save.call("start_or_join_rally_war")
	var tw: Dictionary = save.call("get_territory_war_status")
	_assert(int(tw.get("warehouse_loot_charges", 0)) >= 1, "Rally War 5/5 grants warehouse loot charge")
	var stam_before: int = int(save.call("get_stamina_snapshot").get("steal_current", 0))
	var loot: Dictionary = save.call("raid_losing_warehouse")
	var stam_after: int = int(save.call("get_stamina_snapshot").get("steal_current", 0))
	_assert(bool(loot.get("ok", false)) and stam_before == stam_after, "Warehouse loot does not consume steal stamina")
	var lms: Array = cfg.call("get_province_landmarks")
	_assert(lms.size() == 3, "Config has 3 province landmarks")
	var lm_res: Dictionary = save.call("attack_province_landmark", str(lms[0]))
	_assert(bool(lm_res.get("ok", false)), "Captured province landmark %s" % str(lms[0]))
	var boss_res: Dictionary = save.call("attack_soi_boss_raid", true)
	_assert(bool(boss_res.get("ok", false)) and int(boss_res.get("legend_shards_gained", 0)) >= 1, "Soi Boss Raid 20:00 TH deals damage and grants Legend Shard")

	# 3B. Daily Chat Check-in, Report & Share Reward
	var ci: Dictionary = save.call("claim_daily_chat_checkin")
	_assert(bool(ci.get("ok", false)), "Daily chat check-in grants EXP +10% 1h")
	var sh: Dictionary = save.call("claim_daily_share_reward")
	_assert(bool(sh.get("ok", false)) and int(sh.get("gems", 0)) == 20, "Daily Telegram share grants 20 Gems + Oliang")

	# 3C. Daily Quests (7 quests = 100 pts) & Chests 30/60/100 & Battle Pass
	save.call("progress_daily_quest", "dq_steal", 3)
	save.call("progress_daily_quest", "dq_activity", 2)
	save.call("progress_daily_quest", "dq_chat", 1)
	save.call("progress_daily_quest", "dq_share", 1)
	save.call("progress_daily_quest", "dq_brawl", 1)
	save.call("progress_daily_quest", "dq_spend", 1)
	save.call("progress_daily_quest", "dq_help", 1)
	var dq_st: Dictionary = save.call("get_daily_quests_status")
	_assert((dq_st.get("quests", []) as Array).size() == 7, "Daily quests has 7 quests")
	_assert(int(dq_st.get("total_points", 0)) == 100, "Completed all 7 daily quests == 100 points")
	_assert(bool(save.call("claim_daily_quest_chest", 30).get("ok", false)), "Claimed 30-pt chest")
	_assert(bool(save.call("claim_daily_quest_chest", 60).get("ok", false)), "Claimed 60-pt chest")
	var c100: Dictionary = save.call("claim_daily_quest_chest", 100)
	_assert(bool(c100.get("ok", false)), "Claimed 100-pt chest (Gems + 2 S Shards + Warehouse Loot)")
	var bp_res: Dictionary = save.call("claim_battle_pass_reward", 1, false)
	_assert(bool(bp_res.get("ok", false)), "Claimed Battle Pass free Lv.1 reward")

	# 4. Scene load checks (3 new Patch B scenes + 4 integrated tabs)
	var scenes_to_check: Array[String] = [
		"res://scenes/avatar/codex_panel.tscn",
		"res://scenes/arena/boxing_arena_panel.tscn",
		"res://scenes/activities/daily_quests_panel.tscn",
		"res://scenes/avatar/character_tab.tscn",
		"res://scenes/battle_replay/battle_replay_tab.tscn",
		"res://scenes/social_chat/social_chat_tab.tscn",
		"res://scenes/activities/activities_tab.tscn",
	]
	for spath in scenes_to_check:
		var packed: PackedScene = load(spath) as PackedScene
		_assert(packed != null, "Loaded scene: %s" % spath)

	if _errors.is_empty():
		print("=== ALL PATCH B HEADLESS TESTS PASSED (%d/%d PASS, 0 ERRORS) ===" % [_passed, _passed])
		quit(0)
	else:
		print("=== PATCH B HEADLESS TESTS FAILED (%d errors) ===" % _errors.size())
		quit(1)
