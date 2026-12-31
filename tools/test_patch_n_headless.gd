extends SceneTree

## Patch N — Great Combat & Economy Balance Overhaul Headless Verification Suite
## Verifies all 9 checklist items:
## 1. 6 Combat Stats (PWR / DEF / DEX / AGI / LCK / AURA), zero CHA labels, RO-Lite cost curve 1/2/3/4/6/8/10, legacy CHA save migration + refund + free reset token, Cash train 2500 * 1.35^n
## 2. Stage 20-30 scaling (1.24^(s-1) HP, 1.17^(s-1) ATK, 1.27^(s-1) Cash), Wave Recovery +15% HP, First-Clear Boss Milestone (+20 Gems + 3 Zone Enhance Stones)
## 3. Enhance (+22%/Lv both Primary & Secondary, +5 Crit DMG / +10 Boss DMG perks, -55% Cash cost) & Star Merge (1x -> 1.45x -> 2.10x -> 3.00x -> 4.50x + 5-star x2 passive) + Before -> After UI previews
## 4. Crew curve pow(1.26, lv-1) & Crew Respec (80% Cash refund for 20 Gems)
## 5. All 5 Crew members scale core % every level + Oliang heals % Max HP
## 6. Grade S Enhance Stones (15G x1, 65G x5) purchasable in ShopModal
## 7. Bidding Mercenaries: 6-hour (21600s) contract, live HH:MM:SS countdown, Lv.95 scaled price (150K-500K+) & Stage 20-40 DPS
## 8. Combat verification: DEF DR & Thorns, DEX Armor Pen & Min DMG, LCK Cash & Crit DMG, AURA Skill DMG / CDR / Crew+Merc buff

var _pass_count: int = 0
var _fail_count: int = 0


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_pass_count += 1
		print("[PASS] %s" % msg)
	else:
		_fail_count += 1
		printerr("[FAIL] %s" % msg)


func _initialize() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	root.size = Vector2i(540, 960)
	await process_frame
	await process_frame

	var cfg_mgr: Node = root.get_node_or_null("ConfigManager")
	var save_mgr: Node = root.get_node_or_null("SaveManager")
	var net_svc: Node = root.get_node_or_null("NetworkService")
	_assert(cfg_mgr != null and save_mgr != null and net_svc != null, "Autoloads ConfigManager, SaveManager, NetworkService present")

	save_mgr.call("reset_save")
	save_mgr.state["onboarding_completed"] = true

	# ====================================================================
	# 1. RO-LITE STAT COST CURVE (1/2/3/4/6/8/10) + LEGACY CHA->DEF MIGRATION
	# ====================================================================
	_assert(int(cfg_mgr.call("get_stat_point_cost_for_base", 1)) == 1, "RO cost Base 1 = 1 pt")
	_assert(int(cfg_mgr.call("get_stat_point_cost_for_base", 15)) == 1, "RO cost Base 15 = 1 pt")
	_assert(int(cfg_mgr.call("get_stat_point_cost_for_base", 16)) == 2, "RO cost Base 16 = 2 pts")
	_assert(int(cfg_mgr.call("get_stat_point_cost_for_base", 30)) == 2, "RO cost Base 30 = 2 pts")
	_assert(int(cfg_mgr.call("get_stat_point_cost_for_base", 31)) == 3, "RO cost Base 31 = 3 pts")
	_assert(int(cfg_mgr.call("get_stat_point_cost_for_base", 45)) == 3, "RO cost Base 45 = 3 pts")
	_assert(int(cfg_mgr.call("get_stat_point_cost_for_base", 46)) == 4, "RO cost Base 46 = 4 pts")
	_assert(int(cfg_mgr.call("get_stat_point_cost_for_base", 60)) == 4, "RO cost Base 60 = 4 pts")
	_assert(int(cfg_mgr.call("get_stat_point_cost_for_base", 61)) == 6, "RO cost Base 61 = 6 pts")
	_assert(int(cfg_mgr.call("get_stat_point_cost_for_base", 75)) == 6, "RO cost Base 75 = 6 pts")
	_assert(int(cfg_mgr.call("get_stat_point_cost_for_base", 76)) == 8, "RO cost Base 76 = 8 pts")
	_assert(int(cfg_mgr.call("get_stat_point_cost_for_base", 90)) == 8, "RO cost Base 90 = 8 pts")
	_assert(int(cfg_mgr.call("get_stat_point_cost_for_base", 91)) == 10, "RO cost Base 91 = 10 pts")
	_assert(int(cfg_mgr.call("get_stat_point_cost_for_base", 98)) == 10, "RO cost Base 98 (98->99) = 10 pts")
	_assert(int(cfg_mgr.call("get_stat_point_cost_for_base", 99)) == 0, "RO cost Base 99 (MAX) = 0 pts")

	# Verify 6 BASE_STAT_KEYS = PWR, DEF, DEX, AGI, LCK, AURA (no CHA)
	var keys_arr: Array = save_mgr.get("BASE_STAT_KEYS")
	_assert(keys_arr == ["PWR", "DEF", "DEX", "AGI", "LCK", "AURA"], "BASE_STAT_KEYS exact match PWR/DEF/DEX/AGI/LCK/AURA")

	# Verify legacy CHA save migration + RO cost refund + free 1-time reset token
	save_mgr.state["patch_n_migrated"] = false
	save_mgr.state["free_stat_reset_tokens"] = 0
	save_mgr.state["stat_points"] = 5
	save_mgr.state["stat_mastery"] = {
		"PWR": {"level": 41, "exp": 0},
		"CHA": {"level": 21, "exp": 0},
		"DEX": {"level": 1, "exp": 0},
		"AGI": {"level": 1, "exp": 0},
		"LCK": {"level": 1, "exp": 0},
		"AURA": {"level": 1, "exp": 0},
	}
	save_mgr.state["allocated_stat_points"] = {"PWR": 40, "CHA": 20, "DEX": 0, "AGI": 0, "LCK": 0, "AURA": 0}
	save_mgr.state["allocated_stat_points_spent"] = {"PWR": 400, "CHA": 120, "DEX": 0, "AGI": 0, "LCK": 0, "AURA": 0}
	save_mgr.call("_migrate_patch_n_state")
	var sm_after: Dictionary = save_mgr.state["stat_mastery"]
	_assert(not sm_after.has("CHA") and int(sm_after["DEF"]["level"]) == 21, "Legacy CHA mastery migrated cleanly to DEF Lv.21")
	_assert(int(save_mgr.call("get_free_stat_reset_tokens")) == 1, "Existing save granted 1 free Stat Reset token")
	# New cost for PWR 1->41 (15*1 + 15*2 + 10*3 = 75) + DEF 1->21 (15*1 + 5*2 = 25) = 100 pts; old spent = 520 -> refund = 420 pts -> total 425 pts
	_assert(int(save_mgr.state["stat_points"]) == 425, "Overpaid RO stat points refunded cleanly (got %d, expected 425)" % int(save_mgr.state["stat_points"]))

	# Verify Free Stat Reset works with 0 Gems
	save_mgr.state["gems"] = 0
	var reset_res: Dictionary = net_svc.call("reset_stat_points")
	_assert(bool(reset_res.get("ok", false)) and bool(reset_res.get("used_free_token", false)) and int(reset_res.get("gems_spent", -1)) == 0, "Free 1-time Stat Reset succeeds with 0 Gems")
	_assert(int(save_mgr.call("get_free_stat_reset_tokens")) == 0, "Free Stat Reset token consumed after use")

	# Verify Cash [ฝึก] training cost = 2500 * pow(1.35, train_count)
	save_mgr.call("reset_save")
	save_mgr.state["onboarding_completed"] = true
	var tcost0: int = int(save_mgr.call("get_stat_training_cost", "PWR"))
	_assert(tcost0 == 2500, "Cash train cost at count 0 = 2500 (got %d)" % tcost0)
	save_mgr.state["stat_training_levels"]["PWR"] = 3
	var tcost3: int = int(save_mgr.call("get_stat_training_cost", "PWR"))
	_assert(tcost3 == int(round(2500.0 * pow(1.35, 3.0))), "Cash train cost at count 3 = round(2500*1.35^3)=%d (got %d)" % [int(round(2500.0 * pow(1.35, 3.0))), tcost3])

	# ====================================================================
	# 2. 6 COMBAT STATS FORMULAS (PWR / DEF / DEX / AGI / LCK / AURA)
	# ====================================================================
	save_mgr.call("reset_save")
	save_mgr.state["onboarding_completed"] = true
	save_mgr.state["level"] = 50
	save_mgr.state["stat_mastery"] = {
		"PWR": {"level": 50, "exp": 0},
		"DEF": {"level": 60, "exp": 0},
		"DEX": {"level": 40, "exp": 0},
		"AGI": {"level": 50, "exp": 0},
		"LCK": {"level": 40, "exp": 0},
		"AURA": {"level": 50, "exp": 0},
	}
	save_mgr.call("recalculate_stats")
	var st: Dictionary = save_mgr.get("computed_stats")
	var tot_pwr: int = int(st["PWR"])
	var tot_def: int = int(st["DEF"])
	var tot_dex: int = int(st["DEX"])
	var tot_agi: int = int(st["AGI"])
	var tot_lck: int = int(st["LCK"])
	var tot_aura: int = int(st["AURA"])
	_assert(int(st["base_dmg"]) == 12 + tot_pwr * 8, "PWR gives +8 ATK/DMG per point (base_dmg=%d, PWR=%d)" % [int(st["base_dmg"]), tot_pwr])
	_assert(is_equal_approx(float(st["def_value"]), float(tot_def) * 4.0), "DEF gives +4 Flat DEF per point (def_value=%.1f)" % float(st["def_value"]))
	var exp_dr: float = minf(0.65, float(tot_def) / (float(tot_def) + 180.0))
	_assert(absf(float(st["def_damage_reduction_pct"]) - exp_dr) < 0.001, "DEF DR%% matches min(0.65, DEF/(DEF+180)) = %.3f" % float(st["def_damage_reduction_pct"]))
	var exp_thorns: float = minf(0.18, float(tot_def) * 0.0015)
	_assert(absf(float(st["thorns_reflect_pct"]) - exp_thorns) < 0.001, "DEF Thorns Reflect = %.4f (cap 18%%)" % float(st["thorns_reflect_pct"]))
	_assert(int(st["min_dmg_bonus"]) == tot_dex * 3, "DEX gives +3 Min DMG per point (%d)" % int(st["min_dmg_bonus"]))
	_assert(absf(float(st["armor_pen_pct"]) - float(tot_dex) * 0.005) < 0.001, "DEX gives +0.5%% Armor Penetration per point (%.3f)" % float(st["armor_pen_pct"]))
	_assert(absf(float(st["accuracy_bonus"]) - float(tot_dex) * 0.01) < 0.001, "DEX gives +1.0%% Accuracy per point (%.3f)" % float(st["accuracy_bonus"]))
	var exp_aps: float = minf(3.5, 0.95 + float(tot_agi) * 0.04)
	_assert(absf(float(st["effective_aps"]) - exp_aps) < 0.001, "AGI gives +0.04 ASPD (cap 3.5/s): %.2f" % float(st["effective_aps"]))
	var exp_evade: float = minf(0.50, float(tot_agi) * 0.007)
	_assert(absf(float(st["evade_pct"]) - exp_evade) < 0.001, "AGI gives +0.7%% Evade (cap 50%%): %.3f" % float(st["evade_pct"]))
	_assert(absf(float(st["crit_chance_stat"]) - float(tot_lck) * 0.007) < 0.001, "LCK gives +0.7%% Crit Rate per point (%.3f)" % float(st["crit_chance_stat"]))
	_assert(absf(float(st["crit_dmg_bonus_pct"]) - float(tot_lck) * 0.015) < 0.001, "LCK gives +1.5%% Crit DMG per point (%.3f)" % float(st["crit_dmg_bonus_pct"]))
	_assert(absf(float(st["cash_bonus_pct"]) - float(tot_lck) * 0.03) < 0.001, "LCK absorbs Cash Drop +3.0%%/pt (%.3f)" % float(st["cash_bonus_pct"]))
	var exp_skill_dmg: float = float(tot_pwr) * 0.005 + float(tot_aura) * 0.025
	_assert(absf(float(st["skill_dmg_bonus_pct"]) - exp_skill_dmg) < 0.001, "PWR (+0.5%%) + AURA (+2.5%%) Skill DMG = %.3f" % float(st["skill_dmg_bonus_pct"]))
	var exp_cdr: float = minf(0.45, float(tot_aura) * 0.005)
	_assert(absf(float(st["skill_cdr_pct"]) - exp_cdr) < 0.001, "AURA Skill CDR -0.5%%/pt (cap 45%%) = %.3f" % float(st["skill_cdr_pct"]))
	_assert(absf(float(st["crew_merc_dmg_bonus_pct"]) - float(tot_aura) * 0.008) < 0.001, "AURA +0.8%% All-Crew & Mercenary DMG = %.3f" % float(st["crew_merc_dmg_bonus_pct"]))

	# ====================================================================
	# 3. FAIRER STAGE DIFFICULTY CURVE (HP 1.24, ATK 1.17, CASH 1.27)
	# ====================================================================
	var d21: Dictionary = cfg_mgr.call("get_stage_difficulty_multipliers", 21)
	var d22: Dictionary = cfg_mgr.call("get_stage_difficulty_multipliers", 22)
	var hp_ratio_21_22: float = float(d22["hp_mult"]) / maxf(float(d21["hp_mult"]), 0.001)
	var atk_ratio_21_22: float = float(d22["atk_mult"]) / maxf(float(d21["atk_mult"]), 0.001)
	_assert(absf(hp_ratio_21_22 - 1.24) < 0.01, "Stage 21->22 HP ratio softened to 1.24 (got %.3f)" % hp_ratio_21_22)
	_assert(absf(atk_ratio_21_22 - 1.17) < 0.01, "Stage 21->22 ATK ratio softened to 1.17 (got %.3f)" % atk_ratio_21_22)
	var stage21_mob_hp: float = round(72.0 * float(d21["hp_mult"]))
	_assert(stage21_mob_hp < 8000.0, "Stage 21 regular mob HP is fair & beatable (%.0f HP vs old 36,000+)" % stage21_mob_hp)
	var cash_s1: int = int(cfg_mgr.call("compute_enemy_cash_reward", 1, 1))
	var cash_s20: int = int(cfg_mgr.call("compute_enemy_cash_reward", 20, 1))
	var cash_s21: int = int(cfg_mgr.call("compute_enemy_cash_reward", 21, 1))
	var cash_ratio: float = float(cash_s21) / maxf(float(cash_s20), 1.0)
	_assert(absf(cash_ratio - 1.27) < 0.02 and cash_s20 > cash_s1 * 50, "Stage Cash drop scales at 1.27x/stage (S1=%d, S20=%d, S21=%d, ratio=%.3f)" % [cash_s1, cash_s20, cash_s21, cash_ratio])

	# ====================================================================
	# 4. ENHANCE (+22%/LV, +5/+10 PERKS, -55% CASH) & STAR MERGE (1/1.45/2.1/3/4.5 + 5★ x2 PASSIVE)
	# ====================================================================
	var sample_item: Dictionary = (cfg_mgr.call("get_equipment_catalog_item", "wp_billiard_cue_1956") as Dictionary).duplicate(true)
	if sample_item.is_empty():
		sample_item = {"id": "test_wp", "rarity": "A", "category": "weapon", "stats": {"PWR": 10, "DEX": 5}, "passive_type": "crit_chance_bonus", "passive_val": 0.10}
	sample_item["star"] = 1
	sample_item["enhance"] = 0
	var s_base: Dictionary = cfg_mgr.call("compute_equipment_effective_stats", sample_item)
	sample_item["enhance"] = 5
	var s_e5: Dictionary = cfg_mgr.call("compute_equipment_effective_stats", sample_item)
	sample_item["enhance"] = 10
	var s_e10: Dictionary = cfg_mgr.call("compute_equipment_effective_stats", sample_item)
	for k in s_base.keys():
		var bv: float = float(s_base[k])
		_assert(absf(float(s_e5[k]) - round(bv * 2.10)) <= 1.0, "Enhance +5 boosts %s by +110%% (base=%.0f -> +5=%.0f)" % [str(k), bv, float(s_e5[k])])
		_assert(absf(float(s_e10[k]) - round(bv * 3.20)) <= 1.0, "Enhance +10 boosts %s by +220%% (base=%.0f -> +10=%.0f)" % [str(k), bv, float(s_e10[k])])

	_assert(absf(float(cfg_mgr.call("compute_equipment_stat_multiplier", 1, 0)) - 1.00) < 0.001, "1-star mult = 1.00")
	_assert(absf(float(cfg_mgr.call("compute_equipment_stat_multiplier", 2, 0)) - 1.45) < 0.001, "2-star mult = 1.45")
	_assert(absf(float(cfg_mgr.call("compute_equipment_stat_multiplier", 3, 0)) - 2.10) < 0.001, "3-star mult = 2.10")
	_assert(absf(float(cfg_mgr.call("compute_equipment_stat_multiplier", 4, 0)) - 3.00) < 0.001, "4-star mult = 3.00")
	_assert(absf(float(cfg_mgr.call("compute_equipment_stat_multiplier", 5, 0)) - 4.50) < 0.001, "5-star mult = 4.50")

	var ecost_c1: Dictionary = cfg_mgr.call("get_enhance_cost", "C", 1)
	var ecost_c10: Dictionary = cfg_mgr.call("get_enhance_cost", "C", 10)
	_assert(int(ecost_c1["cash_cost"]) == 135 and int(ecost_c10["cash_cost"]) == 67500, "Enhance Cash costs reduced by -55%% (+1=%d, +10=%d)" % [int(ecost_c1["cash_cost"]), int(ecost_c10["cash_cost"])])

	# Verify +5 Crit DMG, +10 Boss DMG, and 5-star doubled passive in SaveManager.get_equipped_passives()
	var test_eq_5s: Dictionary = {
		"uid": "uid_test_5s_e10",
		"id": "test_5s_item",
		"item_id": "test_5s_item",
		"category": "weapon",
		"rarity": "S",
		"star": 5,
		"enhance": 10,
		"stats": {"PWR": 12, "DEX": 8},
		"passive_type": "crit_chance_bonus",
		"passive_value": 0.12,
	}
	save_mgr.state["equipment"]["weapon"] = test_eq_5s
	var eq_pass: Dictionary = save_mgr.call("get_equipped_passives")
	_assert(absf(float(eq_pass["crit_chance_bonus"]) - 0.24) < 0.001, "5-star item doubles special passive effect (0.12 -> %.2f)" % float(eq_pass["crit_chance_bonus"]))
	_assert(absf(float(eq_pass["enhance_crit_dmg_bonus"]) - 0.15) < 0.001, "+5 milestone unlocks +15%% Crit DMG (%.2f)" % float(eq_pass["enhance_crit_dmg_bonus"]))
	_assert(absf(float(eq_pass["enhance_boss_dmg_bonus"]) - 0.25) < 0.001, "+10 milestone unlocks +25%% Boss DMG (%.2f)" % float(eq_pass["enhance_boss_dmg_bonus"]))

	# ====================================================================
	# 5. CREW CURVE (1.26^(lv-1)), PER-LEVEL ELEMENTAL % SCALING, % MAX HP HEAL & RESPEC
	# ====================================================================
	save_mgr.call("reset_save")
	save_mgr.state["onboarding_completed"] = true
	save_mgr.state["level"] = 20
	save_mgr.state["cash"] = 500000
	save_mgr.state["gems"] = 100
	var c1: int = int(save_mgr.call("get_crew_upgrade_cost", "crew_oliang_kid"))
	net_svc.call("upgrade_crew_member", "crew_oliang_kid") # Lv 1
	var c2: int = int(save_mgr.call("get_crew_upgrade_cost", "crew_oliang_kid"))
	net_svc.call("upgrade_crew_member", "crew_oliang_kid") # Lv 2
	var c3: int = int(save_mgr.call("get_crew_upgrade_cost", "crew_oliang_kid"))
	_assert(absf(float(c3) / maxf(float(c2), 1.0) - 1.26) < 0.03, "Crew Cash cost follows softened pow(1.26, lv-1) (Lv1=%d, Lv2=%d, Lv3=%d)" % [c1, c2, c3])

	# Verify all 5 crew core % metrics scale from Lv.1 -> Lv.5
	var crew_ids: Array[String] = ["crew_somtum_auntie", "crew_tech_student", "crew_oliang_kid", "crew_win_moto", "crew_fortune_teller"]
	for cid in crew_ids:
		save_mgr.state["gang_crew"][cid] = {"level": 1, "spent_cash": 1500}
		var p1: Dictionary = save_mgr.call("get_crew_power", cid)
		save_mgr.state["gang_crew"][cid] = {"level": 5, "spent_cash": 10000}
		var p5: Dictionary = save_mgr.call("get_crew_power", cid)
		match cid:
			"crew_somtum_auntie":
				_assert(absf(float(p1["poison_pct"]) - 0.02) < 0.0005 and absf(float(p5["poison_pct"]) - 0.03) < 0.0005, "Somtum poison %% scales every lv (Lv1=%.2f%% -> Lv5=%.2f%%)" % [float(p1["poison_pct"]) * 100.0, float(p5["poison_pct"]) * 100.0])
			"crew_tech_student":
				_assert(absf(float(p1["armor_break_pct"]) - 0.20) < 0.001 and absf(float(p5["armor_break_pct"]) - 0.28) < 0.001 and float(p5["burn_dps"]) > float(p1["burn_dps"]), "Tech Student Burn & Armor Melt scale every lv (%.0f%% -> %.0f%%)" % [float(p1["armor_break_pct"]) * 100.0, float(p5["armor_break_pct"]) * 100.0])
			"crew_oliang_kid":
				_assert(absf(float(p1["heal_max_hp_pct"]) - 0.06) < 0.001 and absf(float(p5["heal_max_hp_pct"]) - 0.08) < 0.001 and float(p5["freeze_chance"]) > float(p1["freeze_chance"]) and float(p5["slow_pct"]) > float(p1["slow_pct"]), "Oliang heals %% Max HP (%.1f%% -> %.1f%%) + Freeze & Slow scale" % [float(p1["heal_max_hp_pct"]) * 100.0, float(p5["heal_max_hp_pct"]) * 100.0])
			"crew_win_moto":
				_assert(float(p5["stun_chance"]) > float(p1["stun_chance"]) and float(p5["cash_bonus_pct"]) > float(p1["cash_bonus_pct"]) and float(p5["effective_value"]) > float(p1["effective_value"]), "Win Moto AoE, Stun (%.0f%%->%.0f%%), Cash (+%.0f%%->+%.0f%%) scale every lv" % [float(p1["stun_chance"]) * 100.0, float(p5["stun_chance"]) * 100.0, float(p1["cash_bonus_pct"]) * 100.0, float(p5["cash_bonus_pct"]) * 100.0])
			"crew_fortune_teller":
				_assert(float(p5["hex_miss_chance"]) > float(p1["hex_miss_chance"]) and float(p5["hex_crit_dmg_bonus"]) > float(p1["hex_crit_dmg_bonus"]) and float(p5["secondary_value"]) > float(p1["secondary_value"]), "Fortune Teller Miss, Crit DMG & Drop scale every lv")

	# Verify Crew Respec refunds 80% Cash for 20 Gems
	for cid in crew_ids:
		save_mgr.state["gang_crew"][cid] = {"level": 0, "spent_cash": 0}
	save_mgr.state["cash"] = 100000
	save_mgr.state["gems"] = 50
	var cash_before_crew: int = int(save_mgr.state["cash"])
	net_svc.call("upgrade_crew_member", "crew_somtum_auntie")
	net_svc.call("upgrade_crew_member", "crew_somtum_auntie")
	net_svc.call("upgrade_crew_member", "crew_oliang_kid")
	var spent_total: int = cash_before_crew - int(save_mgr.state["cash"])
	var respec_res: Dictionary = net_svc.call("respec_all_gang_crew")
	_assert(bool(respec_res.get("ok", false)), "Crew Respec succeeded")
	_assert(int(respec_res.get("gems_spent", 0)) == 20, "Crew Respec costs 20 Gems")
	_assert(int(respec_res.get("refund_cash", 0)) == int(round(float(spent_total) * 0.80)), "Crew Respec refunded exact 80%% Cash (%d of %d)" % [int(respec_res.get("refund_cash", 0)), spent_total])
	_assert(int(save_mgr.call("get_crew_level", "crew_somtum_auntie")) == 0, "Crew levels reset to 0 after respec")

	# ====================================================================
	# 6. GRADE S ENHANCE STONES FOR GEMS IN SHOP (15G x1, 65G x5)
	# ====================================================================
	save_mgr.state["gems"] = 100
	var s_before: int = int(save_mgr.call("get_enhance_stone_count", "S"))
	var buy_s1: Dictionary = net_svc.call("buy_daily_cash_shop_item", "gem_stone_s_1")
	_assert(bool(buy_s1.get("ok", false)) and int(buy_s1.get("gems_spent", 0)) == 15, "Bought Grade S Stone x1 for 15 Gems")
	var buy_s5: Dictionary = net_svc.call("buy_daily_cash_shop_item", "gem_stone_s_5")
	_assert(bool(buy_s5.get("ok", false)) and int(buy_s5.get("gems_spent", 0)) == 65, "Bought Grade S Stone x5 pack for 65 Gems")
	_assert(int(save_mgr.call("get_enhance_stone_count", "S")) == s_before + 6 and int(save_mgr.state["gems"]) == 20, "Stone S count +6 and Gems deducted 80 (left=%d)" % int(save_mgr.state["gems"]))

	# ====================================================================
	# 7. BIDDING MERCENARIES: 6-HOUR CONTRACT + LV.95 SCALED PRICE & DPS
	# ====================================================================
	save_mgr.state["level"] = 95
	save_mgr.state["current_stage"] = 25
	save_mgr.state["cash"] = 5000000
	var pool95: Array = net_svc.call("get_soi_mercenary_pool")
	var top_merc: Dictionary = {}
	for m in pool95:
		if int(m.get("tier", 0)) >= 5:
			top_merc = m
			break
	_assert(not top_merc.is_empty(), "Tier 5 mercenary exists in bidding pool")
	var top_bid95: int = int(top_merc.get("current_bid", 0))
	var top_dps95: int = int(top_merc.get("dps", 0))
	_assert(top_bid95 >= 150000 and top_bid95 <= 1500000, "Lv.95 Tier 5 mercenary bid scales into 150K-500K+ Cash range (got %d$)" % top_bid95)
	_assert(top_dps95 >= 250, "Lv.95 Tier 5 mercenary DPS scales meaningfully for Stage 20-40 (got %d DPS)" % top_dps95)
	var bid_res: Dictionary = net_svc.call("bid_hire_mercenary", str(top_merc.get("id", "")))
	_assert(bool(bid_res.get("ok", false)), "Successfully bid-hired Lv.95 mercenary")
	var hired_after: Array = net_svc.call("get_hired_mercenaries")
	_assert(hired_after.size() == 1 and int(hired_after[0].get("remaining_sec", 0)) >= 21580, "Mercenary contract duration is 6 hours (remaining=%ds)" % int(hired_after[0].get("remaining_sec", 0)))

	# ====================================================================
	# 8. FIRST-CLEAR BOSS MILESTONE (+20 GEMS + 3 ZONE STONES) & FULL SCENE UI CHECK
	# ====================================================================
	save_mgr.state["gems"] = 10
	save_mgr.state["claimed_boss_milestones"] = []
	var fc_non: Dictionary = save_mgr.call("claim_first_clear_boss_milestone", 4)
	_assert(not bool(fc_non.get("claimed", false)), "Non-milestone Stage 4 does not grant First-Clear bonus")
	var c_stones_before: int = int(save_mgr.call("get_enhance_stone_count", "C"))
	var fc5: Dictionary = save_mgr.call("claim_first_clear_boss_milestone", 5)
	_assert(bool(fc5.get("claimed", false)) and int(save_mgr.state["gems"]) == 30 and int(save_mgr.call("get_enhance_stone_count", "C")) == c_stones_before + 3, "First-Clear Stage 5 grants +20 Gems + 3 Zone C Stones")
	var fc5_dup: Dictionary = save_mgr.call("claim_first_clear_boss_milestone", 5)
	_assert(not bool(fc5_dup.get("claimed", false)) and int(save_mgr.state["gems"]) == 30, "Stage 5 First-Clear milestone cannot be claimed twice")
	var a_stones_before: int = int(save_mgr.call("get_enhance_stone_count", "A"))
	var fc25: Dictionary = save_mgr.call("claim_first_clear_boss_milestone", 25)
	_assert(bool(fc25.get("claimed", false)) and int(save_mgr.state["gems"]) == 50 and int(save_mgr.call("get_enhance_stone_count", "A")) == a_stones_before + 3, "First-Clear Stage 25 grants +20 Gems + 3 Zone A Stones")

	# Instantiate full Main scene to verify UI nodes, Wave Recovery +15% HP, DEF Thorns, ShopModal Grade S, ItemDetail Before->After
	var main_sc: PackedScene = load("res://scenes/main/main.tscn") as PackedScene
	var main_inst: Control = main_sc.instantiate() as Control
	root.add_child(main_inst)
	for _i in range(6):
		await process_frame

	var patrol: Control = main_inst.get("_active_sub_scene") as Control
	_assert(patrol != null, "Main scene booted SoiPatrolTab cleanly")
	# Test +15% Wave Recovery heal
	var max_hp_p: float = float(patrol.get("_player_max_hp"))
	patrol.set("_player_hp", round(max_hp_p * 0.50))
	patrol.call("_heal_player_wave_clear")
	var healed_hp: float = float(patrol.get("_player_hp"))
	_assert(absf(healed_hp - (round(max_hp_p * 0.50) + round(max_hp_p * 0.15))) <= 1.5, "Wave Recovery heals +15%% Max HP (%.0f -> %.0f / %.0f)" % [round(max_hp_p * 0.50), healed_hp, max_hp_p])

	# Test DEF DR + Thorns Reflect in apply_incoming_damage
	save_mgr.state["stat_mastery"]["DEF"] = {"level": 60, "exp": 0}
	save_mgr.state["stat_mastery"]["AGI"] = {"level": 1, "exp": 0}
	save_mgr.state["equipment"] = {}
	save_mgr.call("recalculate_stats")
	patrol.call("_spawn_wave", 1)
	await process_frame
	patrol.set("_player_hp", float(patrol.get("_player_max_hp")))
	var hit_res: Dictionary = patrol.call("apply_incoming_damage", 500.0, false, false)
	_assert(not bool(hit_res.get("evaded", false)), "Low-AGI hit landed for DEF test")
	_assert(float(hit_res.get("def_reduced", 0.0)) > 100.0 and float(hit_res.get("thorns_dmg", 0.0)) > 0.0, "DEF reduces incoming damage (reduced=%.0f) & reflects Thorns (thorns=%.0f)" % [float(hit_res.get("def_reduced", 0.0)), float(hit_res.get("thorns_dmg", 0.0))])

	# Test ShopModal renders Grade S Enhance Stone cards
	var shop_sc: PackedScene = load("res://scenes/main/shop_modal.tscn") as PackedScene
	var shop_inst: Control = shop_sc.instantiate() as Control
	root.add_child(shop_inst)
	await process_frame
	var s1_btn: Node = shop_inst.find_child("BtnBuyDaily_gem_stone_s_1", true, false)
	var s5_btn: Node = shop_inst.find_child("BtnBuyDaily_gem_stone_s_5", true, false)
	_assert(s1_btn != null and s5_btn != null, "ShopModal renders both Grade S Stone x1 (15G) & x5 Pack (65G) buttons")
	shop_inst.queue_free()

	# Test ItemDetailModal renders Before -> After previews
	var det_scr: GDScript = load("res://scenes/common/item_detail_modal.gd") as GDScript
	var det_inst: Control = det_scr.new() as Control
	root.add_child(det_inst)
	var all_cat: Array = cfg_mgr.call("get_equipment_catalog") as Array
	var grant_item: Dictionary = (all_cat[0] as Dictionary).duplicate(true) if not all_cat.is_empty() else {}
	save_mgr.call("add_item_to_inventory", grant_item)
	var inv_list: Array = save_mgr.state.get("inventory", []) as Array
	var granted: Dictionary = inv_list[inv_list.size() - 1] as Dictionary if not inv_list.is_empty() else grant_item
	await process_frame
	det_inst.call("open_for_payload", {"item": granted})
	await process_frame
	var enh_prev: Label = det_inst.find_child("EnhanceJumpPreview", true, false) as Label
	var star_prev: Label = det_inst.find_child("StarMergeJumpPreview", true, false) as Label
	_assert(enh_prev != null and enh_prev.text.contains("→"), "ItemDetailModal shows exact Enhance Before -> After preview: %s" % (enh_prev.text if enh_prev != null else "null"))
	_assert(star_prev != null and star_prev.text.contains("→"), "ItemDetailModal shows exact Star Merge Before -> After preview: %s" % (star_prev.text if star_prev != null else "null"))
	det_inst.queue_free()

	# Test CharacterTab renders 6 stats without CHA, Crew Respec button, and 6h Mercenary timer label
	main_inst.call("_select_tab", "avatar")
	for _j in range(4):
		await process_frame
	var char_tab: Control = main_inst.get("_active_sub_scene") as Control
	_assert(char_tab != null, "CharacterTab mounted cleanly")
	var btn_def: Node = char_tab.find_child("BtnAlloc1_DEF", true, false)
	var btn_cha: Node = char_tab.find_child("BtnAlloc1_CHA", true, false)
	_assert(btn_def != null and btn_cha == null, "CharacterTab displays DEF stat allocation button and zero CHA buttons")
	char_tab.call("select_sub_tab", "crew")
	await process_frame
	var btn_respec: Node = char_tab.find_child("BtnRespecCrew", true, false)
	_assert(btn_respec != null, "Crew tab renders [คืนเงินลูกน้อง 80% (20 Gems)] Respec button")
	char_tab.call("select_crew_sub_mode", "mercenary")
	await process_frame
	var merc_timer_lbl: Label = char_tab.find_child("MercTimerLabel_%s" % str(top_merc.get("id", "")), true, false) as Label
	_assert(merc_timer_lbl != null and merc_timer_lbl.text.contains("เหลือ 05:5"), "Mercenary tab displays live 6-hour HH:MM:SS countdown (%s)" % (merc_timer_lbl.text if merc_timer_lbl != null else "null"))

	print("\n=== PATCH N SUMMARY: %d PASSED, %d FAILED ===" % [_pass_count, _fail_count])
	quit(0 if _fail_count == 0 else 1)
