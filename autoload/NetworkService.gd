extends Node

## NetworkService — Centralized Phase 3 Supabase / API abstraction (Patch D).
## All equipment changes, shard crafts, anti-steal checks, collection unlocks,
## and rare amulet Soi Central Chat broadcasts route through this autoload.
## Set USE_MOCK = false when connecting to the live Phase 3 Supabase backend.

signal network_response(action: String, ok: bool, payload: Dictionary)

var USE_MOCK: bool = true


func set_use_mock(enabled: bool) -> void:
	USE_MOCK = enabled


# --- 1. Equipment Loadout (4 Categories, 3 Active Slots, Max 1 Per Category) ---


func equip_item(item_uid: String, replace_category: String = "", callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var res: Dictionary = SaveManager.equip_item(item_uid, replace_category)
		_finish("equipment/equip", bool(res.get("ok", false)), res, callback)
		return res

	# Phase 3 Supabase/REST hook
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "item_uid": item_uid, "replace_category": replace_category}
	_finish("equipment/equip", false, pending, callback)
	return pending


func unequip_category(category_id: String, callback: Callable = Callable()) -> Dictionary:
	var norm_cat: String = ConfigManager.normalize_equipment_category(category_id)
	if norm_cat.is_empty():
		var err: Dictionary = {"ok": false, "reason": "invalid_category"}
		_finish("equipment/unequip", false, err, callback)
		return err

	if USE_MOCK:
		SaveManager.unequip_slot(norm_cat)
		var res: Dictionary = {"ok": true, "category": norm_cat, "equipment": SaveManager.state.get("equipment", {})}
		_finish("equipment/unequip", true, res, callback)
		return res

	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "category": norm_cat}
	_finish("equipment/unequip", false, pending, callback)
	return pending


func swap_equipment(item_uid: String, replace_category: String, callback: Callable = Callable()) -> Dictionary:
	return equip_item(item_uid, replace_category, callback)


# --- 2. Shard Crafting (All 4 Categories: weapon, amulet, drip, flex) ---


func craft_shard_item(target_rarity: String, category_id: String = "", callback: Callable = Callable()) -> Dictionary:
	var norm_cat: String = ConfigManager.normalize_equipment_category(category_id)
	if USE_MOCK:
		var res: Dictionary = SaveManager.craft_item_from_shards(target_rarity, norm_cat)
		_finish("shards/craft", bool(res.get("ok", false)), res, callback)
		return res

	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "rarity": target_rarity, "category": norm_cat}
	_finish("shards/craft", false, pending, callback)
	return pending


func craft_item_from_item_shards(item_id: String, callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var res: Dictionary = SaveManager.craft_specific_item_from_shards(item_id)
		_finish("shards/craft_item", bool(res.get("ok", false)), res, callback)
		return res

	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "item_id": item_id}
	_finish("shards/craft_item", false, pending, callback)
	return pending


func salvage_item(item_uid: String, require_duplicate: bool = false, callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var res: Dictionary = SaveManager.salvage_item(item_uid, require_duplicate)
		_finish("shards/salvage", bool(res.get("ok", false)), res, callback)
		return res

	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "item_uid": item_uid}
	_finish("shards/salvage", false, pending, callback)
	return pending


func salvage_all_duplicates(callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var res: Dictionary = SaveManager.salvage_all_duplicates()
		_finish("shards/salvage_all", bool(res.get("ok", false)), res, callback)
		return res

	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured"}
	_finish("shards/salvage_all", false, pending, callback)
	return pending


# --- 3. Anti-Steal Check & Steal Resolution ---


func get_target_anti_steal_pct(target_data: Dictionary) -> float:
	if target_data.is_empty():
		return 0.0
	var direct_anti: float = float(target_data.get("anti_steal", 0.0))
	var equip_anti: float = 0.0
	var eq_var: Variant = target_data.get("equipment", {})
	if eq_var is Dictionary:
		for slot_k in (eq_var as Dictionary).keys():
			var item_v: Variant = (eq_var as Dictionary)[slot_k]
			if item_v is Dictionary and not (item_v as Dictionary).is_empty():
				equip_anti += _extract_item_anti_steal(item_v as Dictionary)
	var amulet_id: String = str(target_data.get("equipped_amulet_id", "")).strip_edges()
	if not amulet_id.is_empty() and equip_anti <= 0.0:
		var def: Dictionary = ConfigManager.get_equipment_catalog_item(amulet_id)
		if not def.is_empty():
			equip_anti += _extract_item_anti_steal(def)
	return clampf(maxf(direct_anti, equip_anti), 0.0, 0.75)


func _extract_item_anti_steal(item_dict: Dictionary) -> float:
	var val: float = 0.0
	if str(item_dict.get("passive_type", "")) == "anti_steal":
		val += float(item_dict.get("passive_value", 0.0))
	var extra_var: Variant = item_dict.get("extra_passives", {})
	if extra_var is Dictionary and (extra_var as Dictionary).has("anti_steal"):
		val += float((extra_var as Dictionary).get("anti_steal", 0.0))
	return val


func calculate_steal_chance(base_success_chance: float, target_data: Dictionary) -> Dictionary:
	var anti_steal_pct: float = get_target_anti_steal_pct(target_data)
	var effective_chance: float = clampf(base_success_chance - anti_steal_pct, 0.05, 0.92)
	var res: Dictionary = {
		"ok": true,
		"base_chance": base_success_chance,
		"anti_steal_pct": anti_steal_pct,
		"effective_chance": effective_chance,
		"protected": anti_steal_pct > 0.0,
	}
	return res


func attempt_steal(target_data: Dictionary, callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var res: Dictionary = SaveManager.attempt_steal(target_data)
		_finish("steal/attempt", bool(res.get("ok", false)), res, callback)
		return res

	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "target": target_data}
	_finish("steal/attempt", false, pending, callback)
	return pending


# --- 4. Collection / Codex & Amulet Altar Unlocks ---


func unlock_collection_entry(bucket: String, entry_id: String, callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var newly_unlocked: bool = SaveManager.register_codex_unlock(bucket, entry_id)
		var res: Dictionary = {
			"ok": true,
			"bucket": bucket,
			"entry_id": entry_id,
			"newly_unlocked": newly_unlocked,
			"amulet_altar_bonus_pct": SaveManager.get_amulet_altar_bonus_pct(),
		}
		_finish("codex/unlock", true, res, callback)
		return res

	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "bucket": bucket, "entry_id": entry_id}
	_finish("codex/unlock", false, pending, callback)
	return pending


func grant_item_to_player(item_data: Dictionary, source: String = "loot", callback: Callable = Callable()) -> Dictionary:
	if item_data.is_empty():
		return {"ok": false, "reason": "empty_item"}
	if USE_MOCK:
		SaveManager.add_item_to_inventory(item_data)
		var res: Dictionary = {"ok": true, "source": source, "item": item_data}
		_finish("inventory/grant", true, res, callback)
		return res

	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "source": source}
	_finish("inventory/grant", false, pending, callback)
	return pending


# --- 5. Soi Central Chat Auto-Broadcast for Rare Amulets ---


func post_amulet_reveal_chat(item_data: Dictionary, callback: Callable = Callable()) -> Dictionary:
	var player_name: String = str(SaveManager.state.get("player_name", "ไอ้หนุ่มซอย 1"))
	var amulet_name: String = str(item_data.get("name_th", item_data.get("name", "พระเครื่อง 2499")))
	var rarity: String = str(item_data.get("rarity", "S")).strip_edges().to_upper()
	var msg: String = "%s ส่องได้ %s (%s) พิมพ์นิยม!" % [player_name, amulet_name, rarity]

	if USE_MOCK:
		EventBus.post_auto_log(msg, "amulet_reveal")
		var res: Dictionary = {"ok": true, "message": msg, "rarity": rarity, "amulet_name": amulet_name}
		_finish("chat/amulet_reveal", true, res, callback)
		return res

	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "message": msg}
	_finish("chat/amulet_reveal", false, pending, callback)
	return pending


# --- 6. Patch E: Integer Stat Training, Mastery EXP & Stage Sync ---


func train_stat(stat_key: String, callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var res: Dictionary = SaveManager.train_base_stat(stat_key)
		_finish("stats/train", bool(res.get("ok", false)), res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "stat_key": stat_key}
	_finish("stats/train", false, pending, callback)
	return pending


func grant_stat_exp(stat_key: String, amount: int, callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var res: Dictionary = SaveManager.add_stat_exp(stat_key, amount)
		_finish("stats/mastery_exp", bool(res.get("ok", false)), res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "stat_key": stat_key, "amount": amount}
	_finish("stats/mastery_exp", false, pending, callback)
	return pending


func allocate_stat_points(stat_key: String, amount: int = 1, callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var res: Dictionary = SaveManager.allocate_stat_points(stat_key, amount)
		_finish("stats/allocate_points", bool(res.get("ok", false)), res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "stat_key": stat_key, "amount": amount}
	_finish("stats/allocate_points", false, pending, callback)
	return pending


func reset_stat_points(callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var res: Dictionary = SaveManager.reset_stat_points()
		_finish("stats/reset_points", bool(res.get("ok", false)), res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured"}
	_finish("stats/reset_points", false, pending, callback)
	return pending


func sync_stage(stage_num: int, callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var new_st: int = SaveManager.set_current_stage(stage_num)
		var res: Dictionary = {"ok": true, "stage": new_st}
		_finish("stage/sync", true, res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "stage": stage_num}
	_finish("stage/sync", false, pending, callback)
	return pending


# --- 7. Patch F: Steal Timing Bar, Gang Crew, Wanted Posters, Passing Cart & Activity Bonus ---


func attempt_steal_with_timing(target_data: Dictionary, timing_zone: String, callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var res: Dictionary = SaveManager.attempt_steal(target_data, timing_zone)
		_finish("steal/timing_attempt", bool(res.get("ok", false)), res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "target": target_data, "timing_zone": timing_zone}
	_finish("steal/timing_attempt", false, pending, callback)
	return pending


func upgrade_crew_member(crew_id: String, callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var res: Dictionary = SaveManager.upgrade_crew_member(crew_id)
		_finish("crew/upgrade", bool(res.get("ok", false)), res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "crew_id": crew_id}
	_finish("crew/upgrade", false, pending, callback)
	return pending


func toggle_crew_deploy(crew_id: String, callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var res: Dictionary = SaveManager.toggle_crew_deploy(crew_id)
		_finish("crew/toggle_deploy", bool(res.get("ok", false)), res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "crew_id": crew_id}
	_finish("crew/toggle_deploy", false, pending, callback)
	return pending


func get_soi_mercenary_pool() -> Array[Dictionary]:
	if USE_MOCK:
		return SaveManager.get_soi_mercenary_pool()
	return SaveManager.get_soi_mercenary_pool()


func get_hired_mercenaries() -> Array[Dictionary]:
	if USE_MOCK:
		return SaveManager.get_hired_mercenaries()
	return SaveManager.get_hired_mercenaries()


func bid_hire_mercenary(merc_id: String, callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var res: Dictionary = SaveManager.bid_hire_mercenary(merc_id)
		_finish("mercenary/bid", bool(res.get("ok", false)), res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "merc_id": merc_id}
	_finish("mercenary/bid", false, pending, callback)
	return pending


func release_mercenary(merc_id: String, callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var res: Dictionary = SaveManager.release_mercenary(merc_id)
		_finish("mercenary/release", bool(res.get("ok", false)), res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "merc_id": merc_id}
	_finish("mercenary/release", false, pending, callback)
	return pending


func simulate_rival_mercenary_outbid(force_merc_id: String = "", callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var res: Dictionary = SaveManager.simulate_rival_mercenary_outbid(force_merc_id)
		_finish("mercenary/rival_outbid", bool(res.get("ok", false)), res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "merc_id": force_merc_id}
	_finish("mercenary/rival_outbid", false, pending, callback)
	return pending


func post_wanted_poster(poster_data: Dictionary = {}, callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var poster: Dictionary = SaveManager.create_wanted_poster(poster_data)
		var res: Dictionary = {"ok": not poster.is_empty(), "poster": poster}
		_finish("social/wanted_poster", bool(res["ok"]), res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "poster_data": poster_data}
	_finish("social/wanted_poster", false, pending, callback)
	return pending


func claim_wanted_bounty(poster_id: String = "", source: String = "wave9", callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var res: Dictionary = SaveManager.claim_wanted_bounty(poster_id, source)
		_finish("social/wanted_claim", bool(res.get("ok", false)), res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "poster_id": poster_id, "source": source}
	_finish("social/wanted_claim", false, pending, callback)
	return pending


func claim_passing_cart_reward(reward_type: String = "", doubled: bool = false, callback: Callable = Callable(), claim_token: String = "", is_share_bonus: bool = false) -> Dictionary:
	if USE_MOCK:
		var res: Dictionary = SaveManager.claim_passing_cart_reward(reward_type, -1, doubled, claim_token, is_share_bonus)
		_finish("patrol/passing_cart", bool(res.get("ok", false)), res, callback)
		return res
	var pending: Dictionary = {
		"ok": false,
		"reason": "remote_not_configured",
		"reward_type": reward_type,
		"doubled": doubled,
		"claim_token": claim_token,
		"is_share_bonus": is_share_bonus,
	}
	_finish("patrol/passing_cart", false, pending, callback)
	return pending


func claim_activity_with_bonus(activity_id: String, bonus_won: bool, callback: Callable = Callable()) -> Dictionary:
	var mult: float = 1.3 if bonus_won else 1.0
	if USE_MOCK:
		var res: Dictionary = SaveManager.execute_activity(activity_id, false, mult)
		res["bonus_won"] = bonus_won
		res["bonus_mult"] = mult
		_finish("activity/claim_bonus", bool(res.get("ok", false)), res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "activity_id": activity_id, "bonus_won": bonus_won}
	_finish("activity/claim_bonus", false, pending, callback)
	return pending


# --- Phase 4: Combat & Stage Routing ---

func grant_combat_reward(cash: int = 0, exp_amt: int = 0, shards: Dictionary = {}, source: String = "combat", callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		if cash > 0:
			SaveManager.add_cash(cash)
		if exp_amt > 0:
			SaveManager.add_exp(exp_amt, false)
		for shard_key in shards.keys():
			var amt: int = int(shards[shard_key])
			if amt > 0:
				SaveManager.add_shards(str(shard_key), amt)
		var res: Dictionary = {
			"ok": true,
			"cash": maxi(cash, 0),
			"exp": maxi(exp_amt, 0),
			"shards": shards.duplicate(true),
			"source": source,
		}
		_finish("combat/reward", true, res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "source": source}
	_finish("combat/reward", false, pending, callback)
	return pending


func deduct_stolen_cash(amount: int, source: String = "cash_thief", callback: Callable = Callable()) -> Dictionary:
	var clean_amt: int = maxi(amount, 0)
	if USE_MOCK:
		var cur_cash: int = int(SaveManager.state.get("cash", 0))
		var deducted: int = mini(clean_amt, cur_cash)
		if deducted > 0:
			SaveManager.add_cash(-deducted)
		var res: Dictionary = {"ok": true, "deducted": deducted, "source": source}
		_finish("combat/deduct_cash", true, res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "amount": clean_amt, "source": source}
	_finish("combat/deduct_cash", false, pending, callback)
	return pending


func set_boss_farm_mode(enabled: bool, callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		SaveManager.set_boss_farm_mode(enabled)
		var res: Dictionary = {"ok": true, "boss_farm_mode": enabled}
		_finish("combat/boss_farm_mode", true, res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "boss_farm_mode": enabled}
	_finish("combat/boss_farm_mode", false, pending, callback)
	return pending


func advance_stage(callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var new_stage: int = SaveManager.advance_stage()
		var res: Dictionary = {"ok": true, "stage": new_stage}
		_finish("combat/advance_stage", true, res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured"}
	_finish("combat/advance_stage", false, pending, callback)
	return pending


# --- Phase 4: Progression Routing ---

func upgrade_combat_move(move_id: String, callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var res: Dictionary = SaveManager.upgrade_combat_move(move_id)
		_finish("progression/upgrade_move", bool(res.get("ok", false)), res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "move_id": move_id}
	_finish("progression/upgrade_move", false, pending, callback)
	return pending


# --- Phase 4: Social Chat & Bounty Routing ---

func execute_revenge_attack(entry_id: String, target_name: String = "", callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var res: Dictionary = SaveManager.execute_revenge_attack(entry_id, target_name)
		_finish("social/revenge_attack", bool(res.get("ok", false)), res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "entry_id": entry_id, "target_name": target_name}
	_finish("social/revenge_attack", false, pending, callback)
	return pending


func execute_counter_catch(entry_id: String, callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var res: Dictionary = SaveManager.execute_counter_catch(entry_id)
		_finish("social/counter_catch", bool(res.get("ok", false)), res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "entry_id": entry_id}
	_finish("social/counter_catch", false, pending, callback)
	return pending


func counter_bid_offer(auction_id: String, add_cash: int = 2000, add_gems: int = 10, callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var res: Dictionary = SaveManager.counter_bid_offer(auction_id, add_cash, add_gems)
		_finish("social/counter_bid", bool(res.get("ok", false)), res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "auction_id": auction_id}
	_finish("social/counter_bid", false, pending, callback)
	return pending


func execute_gang_rally(target_name: String, callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var res: Dictionary = SaveManager.execute_gang_rally(target_name)
		_finish("social/gang_rally", bool(res.get("ok", false)), res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "target_name": target_name}
	_finish("social/gang_rally", false, pending, callback)
	return pending


func create_bidding_offer(target_player: Dictionary, offer_cash: int, offer_gems: int, callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var res: Dictionary = SaveManager.create_bidding_offer(target_player, offer_cash, offer_gems)
		_finish("social/create_bid", bool(res.get("ok", false)), res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured"}
	_finish("social/create_bid", false, pending, callback)
	return pending


func post_player_chat_message(text: String, callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var res: Dictionary = SaveManager.post_player_chat_message(text)
		_finish("social/chat_post", bool(res.get("ok", false)), res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "text": text}
	_finish("social/chat_post", false, pending, callback)
	return pending


func claim_daily_chat_checkin(callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var res: Dictionary = SaveManager.claim_daily_chat_checkin()
		_finish("social/daily_checkin", bool(res.get("ok", false)), res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured"}
	_finish("social/daily_checkin", false, pending, callback)
	return pending


func help_repair_friend_shop(friend_name: String = "เพื่อนซอย 1", callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var res: Dictionary = SaveManager.help_repair_friend_shop(friend_name)
		_finish("social/help_repair", bool(res.get("ok", false)), res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "friend_name": friend_name}
	_finish("social/help_repair", false, pending, callback)
	return pending


func claim_daily_share_reward(callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var res: Dictionary = SaveManager.claim_daily_share_reward()
		_finish("social/daily_share", bool(res.get("ok", false)), res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured"}
	_finish("social/daily_share", false, pending, callback)
	return pending


# --- Patch G: Deep Item Economy (Star Merge, Enhance, Repair, Single-Part Reroll, Quests, Black Market) ---


func merge_equipment_stars(uid_a: String, uid_b: String, callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var res: Dictionary = SaveManager.merge_equipment_stars(uid_a, uid_b)
		_finish("equipment/star_merge", bool(res.get("ok", false)), res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "uid_a": uid_a, "uid_b": uid_b}
	_finish("equipment/star_merge", false, pending, callback)
	return pending


func enhance_equipment(item_uid: String, callback: Callable = Callable(), override_roll: float = -1.0) -> Dictionary:
	if USE_MOCK:
		var res: Dictionary = SaveManager.enhance_equipment(item_uid, override_roll)
		_finish("equipment/enhance", bool(res.get("ok", false)), res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "item_uid": item_uid}
	_finish("equipment/enhance", false, pending, callback)
	return pending


func repair_equipment(item_uid: String, callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var res: Dictionary = SaveManager.repair_equipment_with_gems(item_uid)
		_finish("equipment/repair", bool(res.get("ok", false)), res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "item_uid": item_uid}
	_finish("equipment/repair", false, pending, callback)
	return pending


func reroll_single_body_part(slot_id: String, currency: String = "cash", callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var res: Dictionary = SaveManager.reroll_single_body_part(slot_id, currency)
		_finish("avatar/single_part_reroll", bool(res.get("ok", false)), res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "slot_id": slot_id, "currency": currency}
	_finish("avatar/single_part_reroll", false, pending, callback)
	return pending


func claim_daily_quest_chest(chest_points: int, callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var res: Dictionary = SaveManager.claim_daily_quest_chest(chest_points)
		_finish("quests/claim_chest", bool(res.get("ok", false)), res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "chest_points": chest_points}
	_finish("quests/claim_chest", false, pending, callback)
	return pending


func claim_daily_quest(quest_id: String, callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var res: Dictionary = SaveManager.claim_daily_quest(quest_id)
		_finish("quests/claim_quest", bool(res.get("ok", false)), res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "quest_id": quest_id}
	_finish("quests/claim_quest", false, pending, callback)
	return pending


func claim_all_daily_quests_and_chests(callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var res: Dictionary = SaveManager.claim_all_daily_quests_and_chests()
		_finish("quests/claim_all", bool(res.get("ok", false)), res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured"}
	_finish("quests/claim_all", false, pending, callback)
	return pending


func market_list(callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var res: Dictionary = SaveManager.get_black_market_listings_payload()
		_finish("market/list", bool(res.get("ok", false)), res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured"}
	_finish("market/list", false, pending, callback)
	return pending


func market_buy(listing_id: String, callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var res: Dictionary = SaveManager.buy_black_market_listing(listing_id)
		_finish("market/buy", bool(res.get("ok", false)), res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "listing_id": listing_id}
	_finish("market/buy", false, pending, callback)
	return pending


func market_sell(item_uid: String, price_gems: int, callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var res: Dictionary = SaveManager.sell_item_on_black_market(item_uid, price_gems)
		_finish("market/sell", bool(res.get("ok", false)), res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "item_uid": item_uid, "price_gems": price_gems}
	_finish("market/sell", false, pending, callback)
	return pending


func evolve_next_tier(paid_card_confirmed: bool = false, callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var res: Dictionary = SaveManager.evolve_next_tier(paid_card_confirmed)
		_finish("progression/evolve_tier", bool(res.get("ok", false)), res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "paid_card_confirmed": paid_card_confirmed}
	_finish("progression/evolve_tier", false, pending, callback)
	return pending


func buy_daily_cash_shop_item(item_id: String, callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var res: Dictionary = SaveManager.buy_daily_cash_shop_item(item_id)
		_finish("shop/daily_cash_buy", bool(res.get("ok", false)), res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "item_id": item_id}
	_finish("shop/daily_cash_buy", false, pending, callback)
	return pending


func grant_enhance_stones(grade: String, amount: int, source: String = "boss", callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var total: int = SaveManager.add_enhance_stones(grade, amount)
		var res: Dictionary = {"ok": true, "grade": grade, "amount": amount, "total": total, "source": source}
		_finish("inventory/enhance_stones", true, res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "grade": grade, "amount": amount}
	_finish("inventory/enhance_stones", false, pending, callback)
	return pending


func select_stage_for_farming(stage_num: int, callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var res: Dictionary = SaveManager.select_stage_for_farming(stage_num)
		_finish("stage/select_farm", bool(res.get("ok", false)), res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured", "stage": stage_num}
	_finish("stage/select_farm", false, pending, callback)
	return pending


func return_to_highest_stage(callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var res: Dictionary = SaveManager.return_to_highest_stage()
		_finish("stage/return_highest", bool(res.get("ok", false)), res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured"}
	_finish("stage/return_highest", false, pending, callback)
	return pending


func respec_all_gang_crew(callback: Callable = Callable()) -> Dictionary:
	if USE_MOCK:
		var res: Dictionary = SaveManager.respec_all_gang_crew()
		_finish("crew/respec", bool(res.get("ok", false)), res, callback)
		return res
	var pending: Dictionary = {"ok": false, "reason": "remote_not_configured"}
	_finish("crew/respec", false, pending, callback)
	return pending


func _finish(action: String, ok: bool, payload: Dictionary, callback: Callable) -> void:
	network_response.emit(action, ok, payload)
	if callback.is_valid():
		callback.call(ok, payload)
