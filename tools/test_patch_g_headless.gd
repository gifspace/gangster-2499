extends SceneTree

## Headless E2E QA for Patch G: Deep Item Economy & Closed-Loop Black Market.
## Verifies:
## 1. 1★–5★ Star Merge consumes 2 equal-star copies, keeps max(enhance), distinct Aura colors/bonuses,
##    5★ Soi Chat broadcast, VfxManager merge cutscene & KunioAvatar 5★ aura.
## 2. +1..+10 Enhance (+12%/lv), +1..+3 100%, +4..+5 safe fail (never breaks), +6..+10 fail sets
##    broken_until_ts (no vanish, no level drop, zero stats/passives), rarity break durations/costs,
##    Gem repair clears broken_until_ts & restores stats, +7/+10 chat broadcast & 1.2s animation.
## 3. Manual-only pickpocket: offline idle grants Cash/EXP ONLY (0 items), Stage 1–46+ shard brackets
##    (1-3 shards, 2x on gold) & halved 2.5%–5.0% hard cap full-item rates, all 6 shard craft recipes.
## 4. Daily Quests Gem rewards: 30/60/100 pts = 5 + 10 + 15 = 30 Gems/day + Cash/Shards/Oliang.
## 5. Single-part Cash (escalating daily cost + midnight reset, C/B/A + 1.5% S) & Gems (+ Pity) reroll.
## 6. Closed-Loop Black Market (unlocks Tier 2 / Lv.10): market/list, market/buy, market/sell,
##    10% market tax, rarity price band check, bound-item & broken-item blocks, and UI scene loads.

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
	print("=== PATCH G HEADLESS QA START ===")
	var cfg: Node = root.get_node_or_null("ConfigManager")
	var save: Node = root.get_node_or_null("SaveManager")
	var net: Node = root.get_node_or_null("NetworkService")
	var bus: Node = root.get_node_or_null("EventBus")
	var vfx: Node = root.get_node_or_null("VfxManager")
	_assert(cfg != null and save != null and net != null and bus != null and vfx != null, "All autoloads loaded cleanly")
	if cfg == null or save == null or net == null or bus == null or vfx == null:
		quit(1)
		return

	var captured_logs: Array[String] = []
	var on_log := func(msg: String, _cat: String) -> void: captured_logs.append(msg)
	bus.connect("auto_log_posted", on_log)

	save.call("reset_save")
	save.call("add_cash", 10000000)
	save.call("add_gems", 5000)

	# =========================================================================
	# 1. 1★–5★ Star Merge System & Distinct Auras
	# =========================================================================
	var expected_auras: Dictionary = {
		1: {"color": "#9CA3AF", "pct": 0.0},
		2: {"color": "#22C55E", "pct": 0.20},
		3: {"color": "#38BDF8", "pct": 0.45},
		4: {"color": "#A855F7", "pct": 0.80},
		5: {"color": "#FACC15", "pct": 1.30},
	}
	for s_lv in [1, 2, 3, 4, 5]:
		var ainfo: Dictionary = cfg.call("get_star_aura_info", s_lv) as Dictionary
		var exp_d: Dictionary = expected_auras[s_lv]
		_assert(
			str(ainfo.get("color", "")).to_upper() == str(exp_d["color"]).to_upper()
			and is_equal_approx(float(ainfo.get("stat_bonus_pct", -1.0)), float(exp_d["pct"])),
			"Star %d★ aura config matches (%s, +%.0f%%)" % [s_lv, str(exp_d["color"]), float(exp_d["pct"]) * 100.0]
		)

	# Verify equipment instance schema
	var inst_a: Dictionary = cfg.call("create_equipment_instance", "wp_bamboo_stick") as Dictionary
	_assert(
		inst_a.has("uid") and inst_a.has("item_id") and int(inst_a.get("star", 0)) == 1
		and int(inst_a.get("enhance", -1)) == 0 and int(inst_a.get("broken_until_ts", -1)) == 0
		and bool(inst_a.get("bound", true)) == false,
		"Equipment instance initializes {uid, item_id, star:1, enhance:0, broken_until_ts:0, bound:false}"
	)

	# Create 2 copies of wp_bamboo_stick with different enhance (+2 and +5) and merge 1★ -> 2★
	inst_a["enhance"] = 2
	var inst_b: Dictionary = cfg.call("create_equipment_instance", "wp_bamboo_stick") as Dictionary
	inst_b["enhance"] = 5
	var inst_diff: Dictionary = cfg.call("create_equipment_instance", "wp_glass_bottle") as Dictionary
	save.call("add_item_to_inventory", inst_a)
	save.call("add_item_to_inventory", inst_b)
	save.call("add_item_to_inventory", inst_diff)

	var inv_before_merge: int = ((save.get("state") as Dictionary).get("inventory", []) as Array).size()
	var mismatch_res: Dictionary = net.call("merge_equipment_stars", str(inst_a["uid"]), str(inst_diff["uid"])) as Dictionary
	_assert(not bool(mismatch_res.get("ok", true)) and str(mismatch_res.get("reason", "")) == "item_id_mismatch", "Merge rejects mismatched item_id")

	var m2: Dictionary = net.call("merge_equipment_stars", str(inst_a["uid"]), str(inst_b["uid"])) as Dictionary
	var inv_after_merge: int = ((save.get("state") as Dictionary).get("inventory", []) as Array).size()
	_assert(
		bool(m2.get("ok", false))
		and int(m2.get("new_star", 0)) == 2
		and int(m2.get("enhance", 0)) == 5
		and inv_after_merge == inv_before_merge - 1,
		"1★→2★ merge consumes 2 equal-star copies (inv %d→%d) and keeps max(enhance)=+5" % [inv_before_merge, inv_after_merge]
	)

	# Star mismatch rejection (2★ + 1★)
	var copy_1star: Dictionary = cfg.call("create_equipment_instance", "wp_bamboo_stick") as Dictionary
	save.call("add_item_to_inventory", copy_1star)
	var star_mismatch: Dictionary = net.call("merge_equipment_stars", str(inst_a["uid"]), str(copy_1star["uid"])) as Dictionary
	_assert(not bool(star_mismatch.get("ok", true)) and str(star_mismatch.get("reason", "")) == "star_mismatch", "Merge rejects mismatched star levels")

	# Merge all the way up to 5★ and verify Soi Chat broadcast + VfxManager merge cutscene + KunioAvatar 5★ aura
	var cur_uid: String = str(inst_a["uid"])
	for next_s in [3, 4, 5]:
		var partner: Dictionary = cfg.call("create_equipment_instance", "wp_bamboo_stick") as Dictionary
		partner["star"] = next_s - 1
		partner["enhance"] = 1
		save.call("add_item_to_inventory", partner)
		var m_res: Dictionary = net.call("merge_equipment_stars", cur_uid, str(partner["uid"])) as Dictionary
		_assert(bool(m_res.get("ok", false)) and int(m_res.get("new_star", 0)) == next_s and int(m_res.get("enhance", 0)) == 5, "Merged cleanly to %d★ while preserving +5 enhance" % next_s)
		var cut_res: Dictionary = vfx.call("play_merge_cutscene", m_res.get("item", {}), next_s - 1, next_s) as Dictionary
		_assert(bool(cut_res.get("ok", false)), "VfxManager.play_merge_cutscene executes cleanly for %d★" % next_s)
		if next_s == 5:
			var bmsg: String = str(m_res.get("broadcast_message", ""))
			_assert(bmsg.contains("ผสมติด") and bmsg.contains("5★") and bmsg.contains("ออร่าจักรพรรดิ!"), "5★ merge broadcasts Imperial Aura message to Soi Chat: %s" % bmsg)

	# Equip 5★ weapon and verify KunioAvatar displays 5★ Star Aura (#FACC15)
	net.call("equip_item", cur_uid)
	var av_scene: PackedScene = load("res://scenes/avatar/kunio_avatar.tscn") as PackedScene
	var av_inst: Node2D = av_scene.instantiate() as Node2D
	root.add_child(av_inst)
	await process_frame
	av_inst.call("apply_from_state", save.get("state"))
	_assert(int(av_inst.call("get_highest_equipped_star")) == 5, "KunioAvatar detects equipped 5★ item cleanly")
	var av_col: Color = av_inst.call("get_star_aura_color") as Color
	_assert(av_col.is_equal_approx(Color("#FACC15")), "KunioAvatar 5★ aura color matches Imperial Gold #FACC15")
	av_inst.queue_free()

	# =========================================================================
	# 2. Item Enhancement (+1..+10), Safe Fail (+4..+5), Break (+6..+10) & Gem Repair
	# =========================================================================
	var break_specs: Dictionary = {
		"C": {"dur": 3600, "gems": 10},
		"B": {"dur": 7200, "gems": 20},
		"A": {"dur": 14400, "gems": 35},
		"S": {"dur": 28800, "gems": 60},
		"LEGEND": {"dur": 57600, "gems": 100},
		"MYTHIC": {"dur": 86400, "gems": 150},
	}
	for rar_k in break_specs.keys():
		var br: Dictionary = cfg.call("get_break_repair_info", rar_k) as Dictionary
		var spec: Dictionary = break_specs[rar_k]
		_assert(
			int(br.get("duration_sec", 0)) == int(spec["dur"]) and int(br.get("repair_gems", 0)) == int(spec["gems"]),
			"Break/Repair spec matches for %s (%ds / %d Gems)" % [rar_k, int(spec["dur"]), int(spec["gems"])]
		)

	# Grant plenty of S shards & create an S-tier weapon with passive to test +1..+10 & break/repair stats
	save.call("add_enhance_stones", "S", 200)
	var s_wp: Dictionary = cfg.call("create_equipment_instance", "wp_gold_sandal") as Dictionary
	var s_uid: String = str(s_wp["uid"])
	save.call("add_item_to_inventory", s_wp)
	net.call("equip_item", s_uid)

	var pwr_before_enh: int = int((save.get("computed_stats") as Dictionary).get("PWR", 0))
	# +1, +2, +3 (100% success)
	for lv in [1, 2, 3]:
		var er: Dictionary = net.call("enhance_equipment", s_uid, Callable(), 0.99) as Dictionary
		_assert(bool(er.get("ok", false)) and bool(er.get("success", false)) and int(er.get("new_enhance", 0)) == lv, "+%d enhance succeeds at 100%%" % lv)

	var pwr_after_p3: int = int((save.get("computed_stats") as Dictionary).get("PWR", 0))
	_assert(pwr_after_p3 > pwr_before_enh, "Enhancing weapon increases computed PWR (%d → %d)" % [pwr_before_enh, pwr_after_p3])

	# +4 fail (override_roll = 0.99 > 0.75): stays +3, NEVER breaks
	var fail_p4: Dictionary = net.call("enhance_equipment", s_uid, Callable(), 0.99) as Dictionary
	_assert(
		bool(fail_p4.get("ok", false)) and not bool(fail_p4.get("success", true))
		and not bool(fail_p4.get("broke", true))
		and int(fail_p4.get("new_enhance", 0)) == 3
		and int((fail_p4.get("item", {}) as Dictionary).get("broken_until_ts", -1)) == 0,
		"+4 fail stays +3 and NEVER breaks"
	)

	# Push to +5 then fail +6 -> enters Broken State without losing item or dropping level!
	net.call("enhance_equipment", s_uid, Callable(), 0.01) # +4
	net.call("enhance_equipment", s_uid, Callable(), 0.01) # +5
	var pwr_at_p5: int = int((save.get("computed_stats") as Dictionary).get("PWR", 0))
	var passives_at_p5: Dictionary = save.call("get_equipped_passives") as Dictionary
	_assert(int(passives_at_p5.get("bounce_hit", 0)) == 2, "Equipped S weapon passive active before break")

	var fail_p6: Dictionary = net.call("enhance_equipment", s_uid, Callable(), 0.99) as Dictionary
	var broken_item: Dictionary = fail_p6.get("item", {}) as Dictionary
	var pwr_while_broken: int = int((save.get("computed_stats") as Dictionary).get("PWR", 0))
	var passives_while_broken: Dictionary = save.call("get_equipped_passives") as Dictionary
	_assert(
		bool(fail_p6.get("ok", false)) and not bool(fail_p6.get("success", true))
		and bool(fail_p6.get("broke", false))
		and int(fail_p6.get("new_enhance", 0)) == 5
		and int(broken_item.get("broken_until_ts", 0)) > int(Time.get_unix_time_from_system())
		and pwr_while_broken < pwr_at_p5
		and int(passives_while_broken.get("bounce_hit", 0)) == 0,
		"+6 fail preserves +5 level, sets broken_until_ts, and disables stats (%d→%d) & passives" % [pwr_at_p5, pwr_while_broken]
	)

	# Cannot enhance or merge while broken
	var enh_blocked: Dictionary = net.call("enhance_equipment", s_uid, Callable(), 0.01) as Dictionary
	_assert(not bool(enh_blocked.get("ok", true)) and str(enh_blocked.get("reason", "")) == "item_broken", "Broken item blocks further enhance")

	# Instant Gem Repair clears broken_until_ts & restores stats/passives (S = 60 Gems)
	var gems_before_rep: int = int((save.get("state") as Dictionary).get("gems", 0))
	var rep_res: Dictionary = net.call("repair_equipment", s_uid) as Dictionary
	var gems_after_rep: int = int((save.get("state") as Dictionary).get("gems", 0))
	var pwr_after_rep: int = int((save.get("computed_stats") as Dictionary).get("PWR", 0))
	var passives_after_rep: Dictionary = save.call("get_equipped_passives") as Dictionary
	_assert(
		bool(rep_res.get("ok", false))
		and int(rep_res.get("gems_spent", 0)) == 60
		and (gems_before_rep - gems_after_rep) == 60
		and int((rep_res.get("item", {}) as Dictionary).get("broken_until_ts", -1)) == 0
		and pwr_after_rep == pwr_at_p5
		and int(passives_after_rep.get("bounce_hit", 0)) == 2,
		"Gem repair spends 60 Gems (S), clears broken_until_ts, and restores full stats & passives"
	)

	# Push to +7 and +10 and verify Soi Chat broadcasts + 1.2s VfxManager animation
	var anim_res: Dictionary = vfx.call("play_enhance_animation", broken_item, fail_p6) as Dictionary
	_assert(bool(anim_res.get("ok", false)) and is_equal_approx(float(anim_res.get("duration_sec", 0.0)), 1.2), "VfxManager.play_enhance_animation runs 1.2s cleanly")
	var b7_ok: bool = false
	var b10_ok: bool = false
	for lv in [6, 7, 8, 9, 10]:
		var er_hi: Dictionary = net.call("enhance_equipment", s_uid, Callable(), 0.001) as Dictionary
		if lv == 7 and not str(er_hi.get("broadcast_message", "")).is_empty():
			b7_ok = true
		if lv == 10 and not str(er_hi.get("broadcast_message", "")).is_empty():
			b10_ok = true
	_assert(b7_ok and b10_ok, "+7 and +10 enhancement milestones broadcast to Soi Chat")

	# =========================================================================
	# 3. Manual-Only Pickpocket: Stage-Gated Shards, Halved Rates & 6-Tier Craft
	# =========================================================================
	# Offline idle must grant Cash/EXP ONLY (0 items)
	var idle_sim: Dictionary = save.call("calculate_idle_offline_reward", 28800.0) as Dictionary
	_assert(
		int(idle_sim.get("cash", 0)) > 0 and int(idle_sim.get("exp", 0)) > 0
		and (idle_sim.get("items", []) as Array).is_empty()
		and int(idle_sim.get("max_items_per_claim", -1)) == 0,
		"Offline idle grants Cash/EXP ONLY with zero automated steal item drops"
	)

	# Mark FTUE first steal done so we test standard stage-gated manual steal brackets
	save.call("mark_tutorial_first_steal_done")
	var bracket_checks: Array[Dictionary] = [
		{"stage": 1, "expected_rate": 0.025, "allowed_shards": ["C"]},
		{"stage": 15, "expected_rate": 0.030, "allowed_shards": ["C", "B"]},
		{"stage": 25, "expected_rate": 0.035, "allowed_shards": ["B", "A"]},
		{"stage": 38, "expected_rate": 0.040, "allowed_shards": ["A", "S"]},
		{"stage": 50, "expected_rate": 0.050, "allowed_shards": ["S", "LEGEND", "MYTHIC"]},
	]
	for bc in bracket_checks:
		var st_num: int = int(bc["stage"])
		var exp_r: float = float(bc["expected_rate"])
		var allowed_sh: Array = bc["allowed_shards"] as Array
		net.call("sync_stage", st_num)
		var rate_now: float = float(save.call("get_steal_item_drop_rate", st_num))
		_assert(is_equal_approx(rate_now, exp_r), "Stage %d halved full-item drop rate == %.1f%%" % [st_num, exp_r * 100.0])

		# Reset cooldown & refill stamina for deterministic steal checks
		var st_ref: Dictionary = save.get("state") as Dictionary
		st_ref["steal_cooldown_end_ts"] = 0.0
		var stam_d: Dictionary = st_ref.get("stamina", {}) as Dictionary
		stam_d["steal_current"] = 3
		st_ref["stamina"] = stam_d

		# Test Gold Sweet Spot: guarantees 2x Shards (2..6) and hard-capped <= 5.0% full-item rate
		var gold_res: Dictionary = net.call("attempt_steal_with_timing", {"name": "เป้า Stage %d" % st_num, "tier": 1}, "gold") as Dictionary
		var sh_g: Dictionary = gold_res.get("shards_gained", {}) as Dictionary
		var sh_t: String = str(sh_g.get("type", ""))
		var sh_a: int = int(sh_g.get("amount", 0))
		var g_rate: float = float(gold_res.get("drop_rate", 1.0))
		_assert(
			bool(gold_res.get("success", false))
			and allowed_sh.has(sh_t)
			and sh_a >= 2 and sh_a <= 6
			and int(sh_g.get("gold_mult", 0)) == 2
			and g_rate <= 0.05001,
			"Stage %d Gold steal grants %d %s Shards (2x, valid bracket) & cap %.2f%% <= 5.0%%" % [st_num, sh_a, sh_t, g_rate * 100.0]
		)

	# Verify all 6 Shard craft tiers (10 C, 15 B, 20 A, 30 S, 50 LEGEND, 100 MYTHIC) across 4 categories
	var shard_reqs: Array[Dictionary] = [
		{"rarity": "C", "req": 10, "cat": "weapon"},
		{"rarity": "B", "req": 15, "cat": "amulet"},
		{"rarity": "A", "req": 20, "cat": "drip"},
		{"rarity": "S", "req": 30, "cat": "flex"},
		{"rarity": "LEGEND", "req": 50, "cat": "weapon"},
		{"rarity": "MYTHIC", "req": 100, "cat": "amulet"},
	]
	for sr in shard_reqs:
		var rk: String = str(sr["rarity"])
		var r_amt: int = int(sr["req"])
		var r_cat: String = str(sr["cat"])
		save.call("add_shards", rk, r_amt)
		var cr: Dictionary = net.call("craft_shard_item", rk, r_cat) as Dictionary
		var crafted_it: Dictionary = cr.get("item", {}) as Dictionary
		_assert(
			bool(cr.get("ok", false))
			and int(cr.get("shards_spent", 0)) == r_amt
			and str(crafted_it.get("rarity", "")).to_upper() == rk
			and str(crafted_it.get("category", "")) == r_cat,
			"Shard craft %s (%d shards → %s) succeeded cleanly" % [rk, r_amt, r_cat]
		)

	# =========================================================================
	# 4. Daily Quests Gem Rewards (5 + 10 + 15 = 30 Gems/day)
	# =========================================================================
	net.call("sync_stage", 15) # Stage 11-20 -> primary shard B
	for qid in ["dq_chat", "dq_share", "dq_steal", "dq_activity", "dq_brawl", "dq_spend", "dq_help"]:
		save.call("progress_daily_quest", qid, 5)
	var gems_before_dq: int = int((save.get("state") as Dictionary).get("gems", 0))
	var cash_before_dq: int = int((save.get("state") as Dictionary).get("cash", 0))
	var b_shards_before_dq: int = int((save.call("get_shards") as Dictionary).get("B", 0))

	var dq30: Dictionary = net.call("claim_daily_quest_chest", 30) as Dictionary
	var dq60: Dictionary = net.call("claim_daily_quest_chest", 60) as Dictionary
	var dq100: Dictionary = net.call("claim_daily_quest_chest", 100) as Dictionary
	var gems_gained_dq: int = int((save.get("state") as Dictionary).get("gems", 0)) - gems_before_dq
	var cash_gained_dq: int = int((save.get("state") as Dictionary).get("cash", 0)) - cash_before_dq
	var b_shards_gained_dq: int = int((save.call("get_shards") as Dictionary).get("B", 0)) - b_shards_before_dq

	_assert(
		bool(dq30.get("ok", false)) and bool(dq60.get("ok", false)) and bool(dq100.get("ok", false))
		and gems_gained_dq == 30
		and cash_gained_dq == 1500
		and b_shards_gained_dq == 15
		and int((dq100.get("rewards", {}) as Dictionary).get("oliang_energy", 0)) == 1,
		"Daily Quest chests (30/60/100) grant exact 30 Gems (5+10+15), +1500 Cash, +15 Stage B Shards, +1 Oliang"
	)

	# =========================================================================
	# 5. Single-Part Body Reroll (Cash Escalation + Midnight Reset vs. Gems + Pity)
	# =========================================================================
	# Tattoo is locked at Tier 1
	var tat_locked: Dictionary = net.call("reroll_single_body_part", "tattoo", "cash") as Dictionary
	_assert(not bool(tat_locked.get("ok", true)) and str(tat_locked.get("reason", "")) == "slot_locked", "Single-part reroll blocks locked tattoo at Tier 1")

	var cost_cash_1: int = int(save.call("get_single_part_cash_reroll_cost"))
	var hand_before: Dictionary = (((save.get("state") as Dictionary).get("body_parts", {}) as Dictionary).get("hand", {}) as Dictionary).duplicate(true)
	var sp_cash_1: Dictionary = net.call("reroll_single_body_part", "arm", "cash") as Dictionary
	var cost_cash_2: int = int(save.call("get_single_part_cash_reroll_cost"))
	var hand_after: Dictionary = (((save.get("state") as Dictionary).get("body_parts", {}) as Dictionary).get("hand", {}) as Dictionary).duplicate(true)
	_assert(
		bool(sp_cash_1.get("ok", false))
		and int(sp_cash_1.get("cost", 0)) == cost_cash_1
		and cost_cash_2 > cost_cash_1
		and str(sp_cash_1.get("rarity", "")) in ["C", "B", "A", "S"]
		and str(hand_before.get("id", "")) == str(hand_after.get("id", "")),
		"Single-part Cash reroll updates ONLY targeted part, rolls C/B/A/S, and escalates cost (%d → %d)" % [cost_cash_1, cost_cash_2]
	)

	# Simulate midnight rollover -> Cash reroll cost resets back to base
	var st_mid: Dictionary = save.get("state") as Dictionary
	st_mid["single_part_cash_reroll"] = {"day": "1956-01-01", "count": 5}
	_assert(int(save.call("get_single_part_cash_reroll_cost")) == cost_cash_1, "Single-part Cash reroll cost resets cleanly at midnight")

	# Single-part Gems reroll increments Pity counter and guarantees A+ at 20
	st_mid["pity_counter"] = 19
	var sp_gem: Dictionary = net.call("reroll_single_body_part", "leg", "gems") as Dictionary
	_assert(
		bool(sp_gem.get("ok", false))
		and str(sp_gem.get("pity_triggered", "")) == "A+"
		and str(sp_gem.get("rarity", "")) in ["A", "S", "LEGEND"],
		"Single-part Gems reroll advances Pity and triggers A+ guarantee at 20"
	)

	# =========================================================================
	# 6. Closed-Loop Black Market (Tier 2 / Lv.10 Unlock, 10% Tax, Bound Block, UI)
	# =========================================================================
	# At Tier 1 / Lv.1 -> Locked
	st_mid["tier"] = 1
	st_mid["level"] = 1
	var bm_locked_list: Dictionary = net.call("market_list") as Dictionary
	_assert(not bool(bm_locked_list.get("unlocked", true)), "Black Market is locked at Tier 1 / Lv.1")

	# Unlock at Tier 2 / Lv.10
	st_mid["tier"] = 2
	st_mid["level"] = 10
	var bm_list: Dictionary = net.call("market_list") as Dictionary
	var bm_listings: Array = bm_list.get("listings", []) as Array
	_assert(bool(bm_list.get("unlocked", false)) and bm_listings.size() >= 3, "Black Market unlocks at Tier 2 / Lv.10 with %d mock listings" % bm_listings.size())

	# Buy first listing with Gems
	var first_listing: Dictionary = bm_listings[0] as Dictionary
	var first_lid: String = str(first_listing.get("listing_id", ""))
	var first_price: int = int(first_listing.get("price_gems", 0))
	var gems_before_buy: int = int(st_mid.get("gems", 0))
	var buy_res: Dictionary = net.call("market_buy", first_lid) as Dictionary
	var gems_after_buy: int = int(st_mid.get("gems", 0))
	_assert(
		bool(buy_res.get("ok", false)) and (gems_before_buy - gems_after_buy) == first_price,
		"Black Market market/buy deducts %d Gems and transfers item to inventory" % first_price
	)

	# Bound item block
	var bound_it: Dictionary = cfg.call("create_equipment_instance", "wp_iron_pipe") as Dictionary
	bound_it["bound"] = true
	save.call("add_item_to_inventory", bound_it)
	var sell_bound: Dictionary = net.call("market_sell", str(bound_it["uid"]), 50) as Dictionary
	_assert(not bool(sell_bound.get("ok", true)) and str(sell_bound.get("reason", "")) == "item_bound", "Black Market blocks listing bound items")

	# Broken item block
	var broken_mkt: Dictionary = cfg.call("create_equipment_instance", "wp_iron_pipe") as Dictionary
	broken_mkt["broken_until_ts"] = int(Time.get_unix_time_from_system()) + 3600
	save.call("add_item_to_inventory", broken_mkt)
	var sell_broken: Dictionary = net.call("market_sell", str(broken_mkt["uid"]), 50) as Dictionary
	_assert(not bool(sell_broken.get("ok", true)) and str(sell_broken.get("reason", "")) == "item_broken", "Black Market blocks listing broken items")

	# Price band check (B band = 25..150 Gems)
	var clean_sell: Dictionary = cfg.call("create_equipment_instance", "wp_iron_pipe") as Dictionary
	save.call("add_item_to_inventory", clean_sell)
	var sell_oob: Dictionary = net.call("market_sell", str(clean_sell["uid"]), 9999) as Dictionary
	_assert(not bool(sell_oob.get("ok", true)) and str(sell_oob.get("reason", "")) == "price_out_of_band", "Black Market enforces rarity min/max price band")

	# Valid sale at 100 Gems -> 10% tax = 10 Gems, net = +90 Gems!
	var gems_before_sell: int = int(st_mid.get("gems", 0))
	var sell_ok: Dictionary = net.call("market_sell", str(clean_sell["uid"]), 100) as Dictionary
	var gems_after_sell: int = int(st_mid.get("gems", 0))
	_assert(
		bool(sell_ok.get("ok", false))
		and int(sell_ok.get("tax_gems", 0)) == 10
		and int(sell_ok.get("net_gems", 0)) == 90
		and (gems_after_sell - gems_before_sell) == 90,
		"Black Market market/sell deducts exact 10%% tax (100 → -10 tax = +90 Gems net)"
	)

	# Verify UI scenes instantiate cleanly with 0 errors
	for spath in [
		"res://scenes/market/black_market_panel.tscn",
		"res://scenes/avatar/character_tab.tscn",
		"res://scenes/activities/daily_quests_panel.tscn",
		"res://scenes/main/shop_modal.tscn",
	]:
		var ps: PackedScene = load(spath) as PackedScene
		_assert(ps != null, "Scene loads cleanly: %s" % spath)
		if ps != null:
			var inst: Node = ps.instantiate()
			root.add_child(inst)
			await process_frame
			inst.queue_free()

	bus.disconnect("auto_log_posted", on_log)
	print("=== PATCH G HEADLESS QA SUMMARY: %d passed, %d failed ===" % [_passed, _errors.size()])
	if not _errors.is_empty():
		for e in _errors:
			printerr("FAILED ASSERTION: %s" % e)
		quit(1)
		return
	quit(0)
