extends Node

## Manages persistent player state (JSON), stat calculation, stamina refill,
## and Active vs Offline Idle EXP progression.

const SAVE_PATH := "user://save_2499.json"
const AUTO_SAVE_INTERVAL_SEC := 30.0
const ACTIVE_TICK_INTERVAL_SEC := 1.0
const MAX_OFFLINE_SEC := 86400.0
const OFFLINE_EXP_RATE := 1.0
const OLIANG_DRINK_GEM_COST := 15
const OCCUPATION_REROLL_GEM_COST := 30
const FORTUNE_SLIP_GEM_COST := 15
const SECRET_OCCUPATION_SPECIAL_WEIGHT := 3.0
const RARE_DROP_RARITIES: Array[String] = ["S", "LEGEND", "MYTHIC"]
const MAX_EQUIPPED_SKILLS := 3
const CUSTOM_FACE_SAVE_PATH := "user://custom_face_2499.png"
const FACE_ENGRAVING_GEM_COST := 50
const REVENGE_BUFF_PCT := 0.15
const MAX_CHAT_MESSAGES := 60

var state: Dictionary = {}
var computed_stats: Dictionary = {}

var _auto_save_timer: Timer
var _active_tick_accumulator: float = 0.0


func _ready() -> void:
	if not ConfigManager.is_loaded:
		ConfigManager.load_config()

	var loaded: bool = load_game()
	if not loaded:
		state = _create_default_state()
		recalculate_stats()
		save_game()

	_ensure_day6_social_data()
	if not EventBus.auto_log_entry_posted.is_connected(_on_auto_log_entry_posted):
		EventBus.auto_log_entry_posted.connect(_on_auto_log_entry_posted)

	_setup_auto_save_timer()
	_emit_full_sync()


func _process(delta: float) -> void:
	_active_tick_accumulator += delta
	if _active_tick_accumulator >= ACTIVE_TICK_INTERVAL_SEC:
		var elapsed: float = _active_tick_accumulator
		_active_tick_accumulator = 0.0
		_process_active_tick(elapsed)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST \
			or what == NOTIFICATION_APPLICATION_PAUSED \
			or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		save_game()


func _setup_auto_save_timer() -> void:
	_auto_save_timer = Timer.new()
	_auto_save_timer.wait_time = AUTO_SAVE_INTERVAL_SEC
	_auto_save_timer.autostart = true
	_auto_save_timer.one_shot = false
	_auto_save_timer.timeout.connect(save_game)
	add_child(_auto_save_timer)


func _create_default_state() -> Dictionary:
	var now_ts: int = int(Time.get_unix_time_from_system())
	var stamina_cfg: Dictionary = ConfigManager.get_stamina_config()
	var steal_max: int = int(stamina_cfg.get("steal_max", 10))
	var brawl_max: int = int(stamina_cfg.get("brawl_max", 5))

	var default_gender: String = "male"
	var default_preset: Dictionary = ConfigManager.get_starter_preset(default_gender)
	var default_part_ids: Dictionary = default_preset.get("default_parts", {})

	var default_parts: Dictionary = {}
	var body_slots: Array = ConfigManager.get_body_part_slots()
	for entry in body_slots:
		if entry is Dictionary:
			var slot_dict: Dictionary = entry
			var slot_id: String = str(slot_dict.get("id", ""))
			if slot_id == "tattoo":
				# Iron rule: tattoo starts null/empty until unlocked & rolled later
				default_parts["tattoo"] = null
			elif not slot_id.is_empty():
				var pid: String = str(default_part_ids.get(slot_id, ""))
				var starter_cfg: Dictionary = ConfigManager.get_starter_part_by_id(slot_id, pid)
				default_parts[slot_id] = {
					"id": str(starter_cfg.get("id", pid)),
					"name": str(starter_cfg.get("name", "")),
					"style": str(starter_cfg.get("style", "")),
					"rarity": "C",
					"bonus_pct": float(starter_cfg.get("bonus_pct", 0.0)),
					"locked": false,
				}

	var default_equip: Dictionary = {}
	var default_unlocked_equip: Dictionary = {}
	var equip_cats: Array[Dictionary] = ConfigManager.get_equipment_categories()
	for entry in equip_cats:
		var cat_id: String = str(entry.get("id", ""))
		if not cat_id.is_empty():
			default_equip[cat_id] = {}
			default_unlocked_equip[cat_id] = true

	return {
		"onboarding_completed": false,
		"gender": default_gender,
		"base_character_id": str(default_preset.get("id", "male_2499_starter")),
		"player_name": str(default_preset.get("default_name", "ไอ้หนุ่มซอย 1")),
		"province": "พระนคร",
		"soi_id": "ซอย 1",
		"tier": 1,
		"level": 1,
		"exp": 0,
		"stat_points": 0,
		"free_stat_reset_tokens": 0,
		"patch_n_migrated": true,
		"allocated_stat_points": {"PWR": 0, "DEF": 0, "DEX": 0, "AGI": 0, "LCK": 0, "AURA": 0},
		"allocated_stat_points_spent": {"PWR": 0, "DEF": 0, "DEX": 0, "AGI": 0, "LCK": 0, "AURA": 0},
		"auto_cast_skills": false,
		"announced_feature_unlocks": [],
		"claimed_boss_milestones": [],
		"has_boss_card": false,
		"has_battle_pass": false,
		"tutorial_guarantee_claimed": false,
		"tutorial_first_steal_done": false,
		"tier_guarantees_claimed": [],
		"shards": {"C": 0, "B": 0, "A": 0, "S": 0, "LEGEND": 0, "MYTHIC": 0},
		"enhance_stones": {"C": 0, "B": 0, "A": 0, "S": 0, "LEGEND": 0, "MYTHIC": 0},
		"daily_cash_shop": {"day": "", "counts": {}},
		"item_shards": {},
		"single_part_cash_reroll": {"day": "", "count": 0},
		"black_market_listings": [],
		"black_market_sales_history": [],
		"black_market_seeded": false,
		"last_claim_ts": now_ts,
		"pending_idle_reward": {},
		"active_exp": 0.0,
		"active_seconds_played": 0.0,
		"cash": 0,
		"gems": 0,
		"stamina": {
			"steal_current": steal_max,
			"steal_last_ts": now_ts,
			"brawl_current": brawl_max,
			"brawl_last_ts": now_ts,
		},
		"body_parts": default_parts,
		"equipment": default_equip,
		"unlocked_equipment_slots": default_unlocked_equip,
		"inventory": [],
		"occupation_id": "",
		"skills": [],
		"skill_locks": [],
		"pending_skill_drafts": 0,
		"active_combos": [],
		"pity_counter": 0,
		"last_battle_replay": {},
		"battle_wins": 0,
		"battle_losses": 0,
		"soi_rank": 7,
		"user_activity_stats": {},
		"activity_cooldowns": {},
		"active_activity_wave": 1,
		"free_envelope_last_ts": 0,
		"soi_roll_call_last_day": "",
		"soi_roll_call_streak": 0,
		"soi_roll_call_count": 0,
		"unlocked_secret_occupations": [],
		"reroll_ticket_shards": 0,
		"active_buffs": {},
		"titles": [],
		"last_fortune_hint": "",
		"steal_cooldown_end_ts": 0.0,
		"pending_counters": [],
		"flash_hot_time": {
			"active_id": "",
			"end_ts": 0,
		},
		"has_face_engraving_card": false,
		"custom_face_enabled": false,
		"custom_face_path": "",
		"custom_face_crop": {"zoom": 1.0, "offset_x": 0.0, "offset_y": 0.0},
		"hide_custom_face": false,
		"soi_chat_messages": [],
		"revenge_ledger": [],
		"bounty_rich_list": [],
		"active_biddings": [],
		"reported_profiles": {},
		"safe_shield_until_ts": 0,
		"megaphone_count": 0,
		"purchased_receipts": [],
		"stat_training_levels": {
			"PWR": 0,
			"DEF": 0,
			"DEX": 0,
			"AGI": 0,
			"LCK": 0,
			"AURA": 0,
		},
		"stat_mastery": {
			"PWR": {"level": 1, "exp": 0},
			"DEF": {"level": 1, "exp": 0},
			"DEX": {"level": 1, "exp": 0},
			"AGI": {"level": 1, "exp": 0},
			"LCK": {"level": 1, "exp": 0},
			"AURA": {"level": 1, "exp": 0},
		},
		"corner_shop_buffs": {},
		"safe_cash": 0,
		"turf_businesses": {},
		"codex_unlocked": {
			"items": [],
			"amulets": [],
			"body_parts": [],
			"occupations": [],
		},
		"boxing_arena": {
			"tower_floor": 1,
			"highest_floor": 0,
			"pvp_tickets": ConfigManager.get_arena_daily_tickets(),
			"pvp_last_day": "",
			"pvp_wins": 0,
			"stat_tomes": 0,
		},
		"territory_war": {
			"tournament_cheered_id": "",
			"tournament_bet_cash": 0,
			"tournament_round": 1,
			"rally_active_end_ts": 0,
			"rally_participants": 0,
			"rally_joined": false,
			"warehouse_loot_charges": 0,
			"landmarks": {},
		},
		"soi_boss_raid": {
			"hp": 50000,
			"max_hp": 50000,
			"damage_by_me": 0,
			"hits_today": 0,
			"last_day": "",
			"defeated": false,
			"reward_claimed": false,
		},
		"daily_social": {
			"last_chat_day": "",
			"chat_exp_buff_end_ts": 0,
			"last_share_day": "",
			"shares_today": 0,
		},
		"daily_quests": {
			"day": "",
			"progress": {},
			"claimed_chests": [],
		},
		"battle_pass_xp": 0,
		"battle_pass_level": 1,
		"battle_pass_claimed_free": [],
		"battle_pass_claimed_paid": [],
		"base_face_id": "face_base_01",
		"base_hair_id": "hair_base_01",
		"current_stage": 1,
		"current_wave": 1,
		"equipped_moves": ["kunio_rapid_fist", "changdao_boomerang", "kick_2499"],
		"move_levels": {
			"kunio_rapid_fist": 1,
			"changdao_boomerang": 1,
			"kick_2499": 1,
			"hot_oliang_splash": 1,
			"guitar_soundwave": 1,
			"whistle_gang_rush": 1,
		},
		"wave9_last_lost": false,
		"wave9_reroll_ready_ts": 0,
		"mock_level_snapshots": [],
		"gang_crew": {},
		"deployed_crew_ids": [],
		"soi_mercenary_pool": [],
		"hired_mercenary_ids": [],
		"steal_consecutive_count": 0,
		"wanted_posters": [],
		"boss_farm_mode": false,
		"last_cart_claims": {},
		"last_cart_claim_ts": 0,
		"last_save_ts": now_ts,
	}


func _merge_defaults(target: Dictionary, defaults: Dictionary) -> Dictionary:
	var merged: Dictionary = defaults.duplicate(true)
	for key in target.keys():
		if merged.has(key) and merged[key] is Dictionary and target[key] is Dictionary:
			var target_sub: Dictionary = target[key]
			var default_sub: Dictionary = merged[key]
			merged[key] = _merge_defaults(target_sub, default_sub)
		else:
			merged[key] = target[key]
	return merged


func save_game() -> bool:
	if state.is_empty():
		return false
	state["last_save_ts"] = int(Time.get_unix_time_from_system())
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("SaveManager: Cannot write %s (%s)" % [SAVE_PATH, error_string(FileAccess.get_open_error())])
		return false
	file.store_string(JSON.stringify(state, "\t"))
	return true


func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false

	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		push_error("SaveManager: Cannot read %s (%s)" % [SAVE_PATH, error_string(FileAccess.get_open_error())])
		return false

	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("SaveManager: Corrupted save file, resetting to defaults.")
		return false

	var loaded_dict: Dictionary = parsed
	var already_patch_n: bool = loaded_dict.has("patch_n_migrated") and bool(loaded_dict.get("patch_n_migrated", false))
	state = _merge_defaults(loaded_dict, _create_default_state())
	state["patch_n_migrated"] = already_patch_n
	_normalize_onboarding_and_gender_fields()
	_migrate_patch_n_state()
	recalculate_stats()
	_apply_offline_progress()
	return true


func _normalize_onboarding_and_gender_fields() -> void:
	var valid_genders: Array[String] = ConfigManager.get_genders()
	var g: String = str(state.get("gender", "male")).strip_edges().to_lower()
	if not valid_genders.has(g):
		g = "male"
	state["gender"] = g

	var preset: Dictionary = ConfigManager.get_starter_preset(g)
	if str(state.get("base_character_id", "")).strip_edges().is_empty():
		state["base_character_id"] = str(preset.get("id", "%s_2499_starter" % g))

	state["onboarding_completed"] = bool(state.get("onboarding_completed", false))

	var bp: Variant = state.get("body_parts", {})
	if not (bp is Dictionary):
		bp = {}
	var bp_dict: Dictionary = bp as Dictionary
	if not bp_dict.has("tattoo"):
		bp_dict["tattoo"] = null
	elif bp_dict["tattoo"] is Dictionary and str((bp_dict["tattoo"] as Dictionary).get("id", "")).is_empty() and float((bp_dict["tattoo"] as Dictionary).get("bonus_pct", 0.0)) <= 0.0:
		bp_dict["tattoo"] = null
	state["body_parts"] = bp_dict

	# Patch H migration: ensure enhance_stones (6 grades) and daily_cash_shop exist
	var es_raw: Variant = state.get("enhance_stones", {})
	var es_dict: Dictionary = es_raw as Dictionary if es_raw is Dictionary else {}
	for g_key in ["C", "B", "A", "S", "LEGEND", "MYTHIC"]:
		es_dict[g_key] = maxi(int(es_dict.get(g_key, 0)), 0)
	state["enhance_stones"] = es_dict

	var dcs_raw: Variant = state.get("daily_cash_shop", {})
	var dcs_dict: Dictionary = dcs_raw as Dictionary if dcs_raw is Dictionary else {}
	if not (dcs_dict.get("counts", null) is Dictionary):
		dcs_dict["counts"] = {}
	if not dcs_dict.has("day"):
		dcs_dict["day"] = ""
	state["daily_cash_shop"] = dcs_dict

	# Patch H/N migration: ensure inventory & equipped items are normalized (including CHA -> DEF)
	var inv_raw: Variant = state.get("inventory", [])
	if inv_raw is Array:
		var inv_arr: Array = inv_raw as Array
		for i in range(inv_arr.size()):
			if inv_arr[i] is Dictionary:
				inv_arr[i] = normalize_equipment_instance(inv_arr[i] as Dictionary)
		state["inventory"] = inv_arr
	var eq_raw: Variant = state.get("equipment", {})
	if eq_raw is Dictionary:
		var eq_dict: Dictionary = eq_raw as Dictionary
		for cat_k in eq_dict.keys():
			if eq_dict[cat_k] is Dictionary and not (eq_dict[cat_k] as Dictionary).is_empty():
				eq_dict[cat_k] = normalize_equipment_instance(eq_dict[cat_k] as Dictionary)
		state["equipment"] = eq_dict


func _migrate_patch_n_state() -> void:
	# 1. Always migrate any leftover CHA keys in stat dictionaries -> DEF
	var sm_v: Variant = state.get("stat_mastery", {})
	if sm_v is Dictionary:
		var sm: Dictionary = sm_v as Dictionary
		if sm.has("CHA"):
			var cha_entry: Variant = sm.get("CHA", {})
			var def_entry: Dictionary = sm.get("DEF", {"level": 1, "exp": 0}) as Dictionary
			if cha_entry is Dictionary:
				var cha_lv: int = maxi(int((cha_entry as Dictionary).get("level", 1)), 1)
				var def_lv: int = maxi(int(def_entry.get("level", 1)), 1)
				def_entry["level"] = maxi(def_lv, cha_lv)
				def_entry["exp"] = maxi(int(def_entry.get("exp", 0)), int((cha_entry as Dictionary).get("exp", 0)))
				sm["DEF"] = def_entry
			sm.erase("CHA")
			state["stat_mastery"] = sm

	var st_v: Variant = state.get("stat_training_levels", {})
	if st_v is Dictionary:
		var st_d: Dictionary = st_v as Dictionary
		if st_d.has("CHA"):
			st_d["DEF"] = maxi(int(st_d.get("DEF", 0)), int(st_d.get("CHA", 0)))
			st_d.erase("CHA")
			state["stat_training_levels"] = st_d

	var alloc_v: Variant = state.get("allocated_stat_points", {})
	if alloc_v is Dictionary:
		var alloc_d: Dictionary = alloc_v as Dictionary
		if alloc_d.has("CHA"):
			alloc_d["DEF"] = maxi(int(alloc_d.get("DEF", 0)), 0) + maxi(int(alloc_d.get("CHA", 0)), 0)
			alloc_d.erase("CHA")
			state["allocated_stat_points"] = alloc_d

	var spent_v: Variant = state.get("allocated_stat_points_spent", {})
	if spent_v is Dictionary:
		var spent_d: Dictionary = spent_v as Dictionary
		if spent_d.has("CHA"):
			spent_d["DEF"] = maxi(int(spent_d.get("DEF", 0)), 0) + maxi(int(spent_d.get("CHA", 0)), 0)
			spent_d.erase("CHA")
			state["allocated_stat_points_spent"] = spent_d

	if not (state.get("claimed_boss_milestones", null) is Array):
		state["claimed_boss_milestones"] = []

	# 2. One-time Patch N RO stat cost refund & free 1-time reset token for existing saves
	if not bool(state.get("patch_n_migrated", false)):
		state["patch_n_migrated"] = true
		_ensure_stat_mastery_initialized()
		_ensure_allocated_stat_points_initialized()
		var alloc: Dictionary = state.get("allocated_stat_points", {}) as Dictionary
		var spent_map: Dictionary = state.get("allocated_stat_points_spent", {}) as Dictionary
		var mastery: Dictionary = state.get("stat_mastery", {}) as Dictionary
		var total_refunded: int = 0
		var had_any_alloc: bool = false
		for skey in BASE_STAT_KEYS:
			var steps: int = maxi(int(alloc.get(skey, 0)), 0)
			var old_spent: int = maxi(int(spent_map.get(skey, 0)), 0)
			if steps > 0 or old_spent > 0:
				had_any_alloc = true
				var cur_lv: int = maxi(int((mastery.get(skey, {"level": 1}) as Dictionary).get("level", 1)), 1)
				var start_base: int = maxi(cur_lv - steps, 1)
				var new_cost_info: Dictionary = ConfigManager.get_stat_points_cost_for_steps(start_base, steps)
				var new_spent: int = int(new_cost_info.get("total_cost", steps))
				if old_spent > new_spent:
					total_refunded += (old_spent - new_spent)
				spent_map[skey] = new_spent
		state["allocated_stat_points_spent"] = spent_map
		if total_refunded > 0:
			state["stat_points"] = get_stat_points() + total_refunded
		if had_any_alloc:
			state["free_stat_reset_tokens"] = maxi(int(state.get("free_stat_reset_tokens", 0)), 1)
		save_game()


func complete_onboarding(gender: String, player_name: String, province: String, selected_parts: Dictionary) -> Dictionary:
	var valid_genders: Array[String] = ConfigManager.get_genders()
	var clean_gender: String = gender.strip_edges().to_lower()
	if not valid_genders.has(clean_gender):
		clean_gender = "male"

	var preset: Dictionary = ConfigManager.get_starter_preset(clean_gender)
	var clean_name: String = player_name.strip_edges()
	if clean_name.is_empty():
		clean_name = str(preset.get("default_name", "ไอ้หนุ่มซอย 1"))

	var clean_province: String = province.strip_edges()
	if clean_province.is_empty():
		clean_province = "พระนคร"

	state["gender"] = clean_gender
	state["base_character_id"] = str(preset.get("id", "%s_2499_starter" % clean_gender))
	state["player_name"] = clean_name
	state["province"] = clean_province

	var body_parts_dict: Dictionary = state.get("body_parts", {})
	if not (body_parts_dict is Dictionary):
		body_parts_dict = {}

	var starter_slots: Array[String] = ConfigManager.get_starter_body_slot_ids()
	for slot_id in starter_slots:
		if slot_id == "tattoo":
			continue
		var chosen: Variant = selected_parts.get(slot_id, {})
		var part_cfg: Dictionary = {}
		if chosen is Dictionary and not (chosen as Dictionary).is_empty():
			part_cfg = (chosen as Dictionary).duplicate(true)
		elif chosen is String and not str(chosen).is_empty():
			part_cfg = ConfigManager.get_starter_part_by_id(slot_id, str(chosen))
		if part_cfg.is_empty():
			var pool: Array[Dictionary] = ConfigManager.get_starter_grade_c_parts(slot_id, clean_gender)
			if not pool.is_empty():
				part_cfg = pool[0]
		var rolled_rarity: String = str(part_cfg.get("rarity", "C")).strip_edges().to_upper()
		if rolled_rarity.is_empty():
			rolled_rarity = "C"
		var vis_init: Dictionary = ConfigManager.get_body_part_visual_info(slot_id, rolled_rarity)
		var part_name_init: String = str(part_cfg.get("name", "")).strip_edges()
		if part_name_init.is_empty():
			part_name_init = str(vis_init.get("flavor_name", ""))
		body_parts_dict[slot_id] = {
			"id": str(part_cfg.get("id", "%s_c_01" % slot_id)),
			"name": part_name_init,
			"style": str(part_cfg.get("style", "")),
			"rarity": rolled_rarity,
			"bonus_pct": float(part_cfg.get("bonus_pct", 3.0)),
			"icon_path": str(vis_init.get("icon_path", "")),
			"overlay_path": str(vis_init.get("overlay_path", "")),
			"aura_color": str(vis_init.get("aura_color", "#94A3B8")),
			"locked": false,
		}

	# Iron rule: tattoo MUST be null/empty at character creation
	body_parts_dict["tattoo"] = null
	state["body_parts"] = body_parts_dict
	state["onboarding_completed"] = true
	state["last_claim_ts"] = int(Time.get_unix_time_from_system())

	# Tutorial guarantee: 1 Grade A item (once per account)
	var guaranteed_items: Array[Dictionary] = []
	if not bool(state.get("tutorial_guarantee_claimed", false)):
		var onboarding_cfg: Dictionary = ConfigManager.get_onboarding_config()
		var tut_g: Dictionary = onboarding_cfg.get("tutorial_guarantee", {"rarity": "A", "count": 1})
		var g_rarity: String = str(tut_g.get("rarity", "A")).to_upper()
		if g_rarity != "A":
			g_rarity = "A"
		var g_count: int = maxi(int(tut_g.get("count", 1)), 1)
		for _i in range(g_count):
			var item_a: Dictionary = ConfigManager.generate_random_equipment_item("", g_rarity)
			if not item_a.is_empty():
				add_item_to_inventory(item_a)
				guaranteed_items.append(item_a)
		state["tutorial_guarantee_claimed"] = true

	recalculate_stats()
	save_game()
	_emit_full_sync()
	EventBus.body_parts_changed.emit(body_parts_dict)
	var gender_data: Dictionary = ConfigManager.get_gender_data(clean_gender)
	var gender_label: String = str(gender_data.get("label", gender_data.get("name", "ไอ้หนุ่ม")))
	EventBus.post_auto_log("%s %s แห่ง%s ก้าวเข้าซอยวันแรกแล้ว! (รับการันตีจบ Tutorial เกรด A x%d ชิ้น)" % [gender_label, clean_name, clean_province, guaranteed_items.size()], "system")
	return {"ok": true, "gender": clean_gender, "player_name": clean_name, "province": clean_province, "guaranteed_items": guaranteed_items}


func reset_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var abs_path: String = ProjectSettings.globalize_path(SAVE_PATH)
		DirAccess.remove_absolute(abs_path)
	if FileAccess.file_exists(CUSTOM_FACE_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CUSTOM_FACE_SAVE_PATH))
	if OS.has_feature("web"):
		JavaScriptBridge.eval("try { if (window.localStorage) window.localStorage.clear(); if (window.sessionStorage) window.sessionStorage.clear(); } catch (e) {}")
	state = _create_default_state()
	_ensure_day6_social_data()
	recalculate_stats()
	save_game()
	_emit_full_sync()
	EventBus.post_auto_log("รีเซ็ตเซฟเรียบร้อย กลับไปเริ่มต้นชีวิตเด็กเดินซอยใหม่", "system")


func _emit_full_sync() -> void:
	EventBus.currency_changed.emit(int(state.get("cash", 0)), int(state.get("gems", 0)))
	EventBus.exp_changed.emit(float(state.get("active_exp", 0.0)), int(state.get("tier", 1)))
	var lv: int = maxi(int(state.get("level", 1)), 1)
	EventBus.level_changed.emit(lv, int(state.get("exp", 0)), get_exp_to_next_level(lv))
	EventBus.shards_changed.emit(get_shards())
	EventBus.stats_recalculated.emit(computed_stats)
	_emit_stamina_sync()
	var hot_info: Dictionary = get_active_hot_time()
	EventBus.flash_hot_time_changed.emit(hot_info.get("event", {}), float(hot_info.get("remaining_sec", 0.0)))


func _apply_offline_progress() -> void:
	var now_ts: int = int(Time.get_unix_time_from_system())
	_refill_stamina(now_ts)
	if not bool(state.get("onboarding_completed", false)):
		return
	var idle_cfg: Dictionary = ConfigManager.get_idle_offline_config()
	var min_sec: float = float(idle_cfg.get("welcome_back_min_sec", 1800))
	var last_claim: int = int(state.get("last_claim_ts", int(state.get("last_save_ts", now_ts))))
	var raw_elapsed: float = maxf(float(now_ts - last_claim), 0.0)
	if raw_elapsed < min_sec:
		return
	var summary: Dictionary = calculate_idle_offline_reward(raw_elapsed)
	if bool(summary.get("ready", false)):
		state["pending_idle_reward"] = summary
		EventBus.idle_reward_ready.emit(summary)


func _process_active_tick(delta_sec: float) -> void:
	var now_ts: int = int(Time.get_unix_time_from_system())
	var stamina_changed_now: bool = _refill_stamina(now_ts)
	if stamina_changed_now:
		_emit_stamina_sync()
	_tick_flash_hot_time(now_ts)
	_prune_pending_counters(now_ts)
	_check_expired_broken_equipment(now_ts)

	var active_mult: float = float(computed_stats.get("active_exp_mult", _get_base_active_exp_multiplier()))
	state["active_seconds_played"] = float(state.get("active_seconds_played", 0.0)) + delta_sec
	state["active_exp"] = float(state.get("active_exp", 0.0)) + (delta_sec * active_mult)
	var gained_exp: int = maxi(int(round(delta_sec * active_mult)), 1)
	add_exp(gained_exp, false)


func _refill_stamina(now_ts: int) -> bool:
	var changed: bool = false
	var stamina_cfg: Dictionary = ConfigManager.get_stamina_config()
	var steal_max: int = int(stamina_cfg.get("steal_max", 10))
	var steal_refill_sec: int = maxi(int(stamina_cfg.get("steal_refill_sec", 180)), 1)
	var brawl_max: int = int(stamina_cfg.get("brawl_max", 5))
	var brawl_refill_sec: int = maxi(int(stamina_cfg.get("brawl_refill_sec", 1200)), 1)

	var stamina_dict: Dictionary = state.get("stamina", {})
	var steal_cur: int = int(stamina_dict.get("steal_current", steal_max))
	var steal_ts: int = int(stamina_dict.get("steal_last_ts", now_ts))
	if steal_cur < steal_max:
		var steal_elapsed: int = maxi(now_ts - steal_ts, 0)
		var steal_gained: int = int(floor(float(steal_elapsed) / float(steal_refill_sec)))
		if steal_gained > 0:
			steal_cur = mini(steal_cur + steal_gained, steal_max)
			stamina_dict["steal_current"] = steal_cur
			stamina_dict["steal_last_ts"] = now_ts if steal_cur >= steal_max else (steal_ts + steal_gained * steal_refill_sec)
			changed = true
	else:
		stamina_dict["steal_last_ts"] = now_ts

	var brawl_cur: int = int(stamina_dict.get("brawl_current", brawl_max))
	var brawl_ts: int = int(stamina_dict.get("brawl_last_ts", now_ts))
	if brawl_cur < brawl_max:
		var brawl_elapsed: int = maxi(now_ts - brawl_ts, 0)
		var brawl_gained: int = int(floor(float(brawl_elapsed) / float(brawl_refill_sec)))
		if brawl_gained > 0:
			brawl_cur = mini(brawl_cur + brawl_gained, brawl_max)
			stamina_dict["brawl_current"] = brawl_cur
			stamina_dict["brawl_last_ts"] = now_ts if brawl_cur >= brawl_max else (brawl_ts + brawl_gained * brawl_refill_sec)
			changed = true
	else:
		stamina_dict["brawl_last_ts"] = now_ts

	state["stamina"] = stamina_dict
	return changed


func _emit_stamina_sync() -> void:
	var stam: Dictionary = get_stamina_snapshot()
	EventBus.stamina_changed.emit(
		int(stam["steal_current"]),
		int(stam["steal_max"]),
		int(stam["brawl_current"]),
		int(stam["brawl_max"])
	)


func _get_base_active_exp_multiplier() -> float:
	var mult_range: Variant = ConfigManager.get_constant("active_exp_multiplier_range", [1.5, 2.0])
	if mult_range is Array and not (mult_range as Array).is_empty():
		return float((mult_range as Array)[0])
	return 1.5


func _get_max_active_exp_multiplier() -> float:
	var mult_range: Variant = ConfigManager.get_constant("active_exp_multiplier_range", [1.5, 2.0])
	if mult_range is Array and (mult_range as Array).size() >= 2:
		return float((mult_range as Array)[1])
	return 2.0


func recalculate_stats() -> Dictionary:
	var tier_num: int = int(state.get("tier", 1))
	var tier_data: Dictionary = ConfigManager.get_tier_data(tier_num)
	var cur_stage: int = maxi(int(state.get("current_stage", 1)), 1)
	var stage_bracket: Dictionary = ConfigManager.get_steal_stage_bracket(cur_stage)
	var min_drop: float = float(ConfigManager.get_constant("steal_item_drop_rate_min", 0.025))
	var max_drop: float = float(ConfigManager.get_constant("steal_item_drop_rate_max", 0.05))
	var base_drop: float = clampf(float(stage_bracket.get("full_item_rate", min_drop)), min_drop, max_drop)

	var stats: Dictionary = {
		"PWR": 0.0,
		"DEF": 0.0,
		"DEX": 0.0,
		"AGI": 0.0,
		"LCK": 0.0,
		"AURA": 0.0,
		"soi_atk_pct": 0.0,
		"bid_value_pct": 0.0,
		"steal_success_pct": 0.0,
		"escape_pct": 0.0,
		"steal_pierce_pct": 0.0,
		"revenge_atk_pct": 0.0,
		"brawl_hp_pct": 0.0,
		"popup_freq_pct": 0.0,
		"idle_cash_pct": 0.0,
		"transfer_dividend_pct": 0.0,
		"counter_window_bonus_sec": 0.0,
		"counter_loot_pct": 0.0,
		"brawl_fine_reduce_pct": 0.0,
		"stealth_steal_pct": 0.0,
		"popup_cash_mult": 1.0,
		"revenge_loot_mult": 1.0,
		"caught_fine_reduce_pct": 0.0,
		"counter_reclaim_pct": 0.0,
		"cooldown_reduce_pct": 0.0,
		"duel_loot_pct": 0.0,
		"recover_reduce_pct": 0.0,
		"popup_cash_pct": 0.0,
		"active_exp_pct": 0.0,
		"item_drop_rate": base_drop,
		"steal_cooldown_sec": float(tier_data.get("steal_cooldown_sec", 60.0)),
		"active_exp_mult": _get_base_active_exp_multiplier(),
		"active_combo_count": 0,
	}

	# 1. Body parts bonuses (only slots unlocked by current tier; null-safe for tattoo)
	var unlocked_ids: Array[String] = get_unlocked_body_slot_ids()
	var body_parts_dict: Dictionary = state.get("body_parts", {})
	for slot_id in unlocked_ids:
		var part_entry: Variant = body_parts_dict.get(slot_id, null)
		if part_entry != null and part_entry is Dictionary:
			var part_dict: Dictionary = part_entry
			var raw_stat_key: String = ConfigManager.get_body_part_stat_key(slot_id)
			var stat_key: String = "DEF" if raw_stat_key == "CHA" else raw_stat_key
			var bonus_pct: float = float(part_dict.get("bonus_pct", 0.0))
			if not stat_key.is_empty() and stats.has(stat_key):
				stats[stat_key] = float(stats[stat_key]) + bonus_pct

	# 2. Equipment bonuses (4 categories: weapon, amulet, drip, flex; max 3 active slots)
	# Patch G/N: Apply 1★–5★ Star Aura (5★ doubles special passive!) & +1..+10 Enhance (+22%/Lv); broken items grant ZERO stats/passives!
	var equip_all_stats_pct: float = 0.0
	var equip_anti_steal_pct: float = 0.0
	var equip_dict: Dictionary = state.get("equipment", {})
	var now_stat_ts: int = int(Time.get_unix_time_from_system())
	for slot_id in equip_dict.keys():
		var item_entry: Variant = equip_dict[slot_id]
		if item_entry is Dictionary and not (item_entry as Dictionary).is_empty():
			var item_dict: Dictionary = item_entry
			if is_item_broken(item_dict, now_stat_ts):
				continue
			var eff_mods: Dictionary = ConfigManager.compute_equipment_effective_stats(item_dict)
			if not eff_mods.is_empty():
				_apply_mod_dict(stats, eff_mods)
			var star_lv_it: int = clampi(int(item_dict.get("star", 1)), 1, 5)
			var ptype: String = str(item_dict.get("passive_type", "none"))
			var pval: float = float(ConfigManager.get_effective_passive_value(ptype, float(item_dict.get("passive_value", 0.0)), star_lv_it))
			match ptype:
				"steal_cd_reduce":
					stats["cooldown_reduce_pct"] = float(stats["cooldown_reduce_pct"]) + pval
				"turf_income_pct":
					stats["idle_cash_pct"] = float(stats["idle_cash_pct"]) + pval
				"cash_mult":
					stats["popup_cash_pct"] = float(stats["popup_cash_pct"]) + pval
				"auction_mult":
					stats["bid_value_pct"] = float(stats["bid_value_pct"]) + pval
				"anti_steal":
					equip_anti_steal_pct += pval
				"all_stats_pct":
					equip_all_stats_pct += pval
			var extra_p: Variant = item_dict.get("extra_passives", {})
			if extra_p is Dictionary:
				if (extra_p as Dictionary).has("anti_steal"):
					var ex_as: float = float(ConfigManager.get_effective_passive_value("anti_steal", float((extra_p as Dictionary).get("anti_steal", 0.0)), star_lv_it))
					equip_anti_steal_pct += ex_as
				if (extra_p as Dictionary).has("turf_income_pct"):
					var ex_ti: float = float(ConfigManager.get_effective_passive_value("turf_income_pct", float((extra_p as Dictionary).get("turf_income_pct", 0.0)), star_lv_it))
					stats["idle_cash_pct"] = float(stats["idle_cash_pct"]) + ex_ti
	stats["anti_steal_pct"] = clampf(equip_anti_steal_pct, 0.0, 0.75)

	# 3. Occupation bonuses (regular 10 lines evolved by tier + 4 gender-specific secret jobs)
	var occ_id: String = str(state.get("occupation_id", ""))
	if not occ_id.is_empty():
		var occ_data: Dictionary = ConfigManager.get_occupation_data(occ_id)
		var is_secret_occ: bool = false
		if occ_data.is_empty():
			occ_data = ConfigManager.get_secret_occupation_data(occ_id)
			is_secret_occ = not occ_data.is_empty()
		var occ_mod: Variant = occ_data.get("mod", {})
		if occ_mod is Dictionary:
			_apply_mod_dict(stats, occ_mod as Dictionary)
		var occ_stage: int = ConfigManager.get_occupation_evolution_stage(tier_num, is_secret_occ)
		var stage_mult: float = 1.0
		match occ_stage:
			2:
				stage_mult = 1.15
			3:
				stage_mult = 1.35
			4:
				stage_mult = 1.65
		if is_secret_occ:
			match occ_id:
				"secret_male_gambler":
					stats["LCK"] = float(stats["LCK"]) + (6.0 * stage_mult)
					stats["duel_loot_pct"] = float(stats["duel_loot_pct"]) + (0.25 * stage_mult)
				"secret_female_heartbreaker":
					stats["DEF"] = float(stats["DEF"]) + (6.0 * stage_mult)
					stats["bid_value_pct"] = float(stats["bid_value_pct"]) + 0.45
					stats["counter_reclaim_pct"] = float(stats["counter_reclaim_pct"]) + 0.60
				"secret_queen_empress":
					stats["AURA"] = float(stats["AURA"]) + (8.0 * stage_mult)
					stats["soi_atk_pct"] = float(stats["soi_atk_pct"]) + 0.08
				"secret_tomdee_roadking":
					stats["AGI"] = float(stats["AGI"]) + (6.0 * stage_mult)
					stats["cooldown_reduce_pct"] = float(stats["cooldown_reduce_pct"]) + 0.15
					stats["escape_pct"] = float(stats["escape_pct"]) + 0.25
				"soi_casanova":
					stats["bid_value_pct"] = float(stats["bid_value_pct"]) + 0.40
				"legend_crasher":
					stats["cooldown_reduce_pct"] = float(stats["cooldown_reduce_pct"]) + 0.10
				"golden_herbalist":
					stats["popup_cash_pct"] = float(stats["popup_cash_pct"]) + 0.25
				"true_sugar_daddy":
					stats["soi_atk_pct"] = float(stats["soi_atk_pct"]) + 0.05
		else:
			match occ_id:
				"medical_line":
					stats["recover_reduce_pct"] = float(stats["recover_reduce_pct"]) + (0.15 * stage_mult)
					stats["brawl_hp_pct"] = float(stats["brawl_hp_pct"]) + (0.08 * stage_mult)
				"boxer_line":
					stats["PWR"] = float(stats["PWR"]) + (4.0 * stage_mult)
					stats["duel_loot_pct"] = float(stats["duel_loot_pct"]) + (0.10 * stage_mult)
				"diva_line":
					stats["DEF"] = float(stats["DEF"]) + (4.0 * stage_mult)
					stats["bid_value_pct"] = float(stats["bid_value_pct"]) + (0.12 * stage_mult)
				"vespa_line":
					stats["AGI"] = float(stats["AGI"]) + (4.0 * stage_mult)
					stats["cooldown_reduce_pct"] = float(stats["cooldown_reduce_pct"]) + (0.06 * stage_mult)
				"bar_boss_line":
					stats["idle_cash_pct"] = float(stats["idle_cash_pct"]) + (0.12 * stage_mult)
					stats["popup_cash_pct"] = float(stats["popup_cash_pct"]) + (0.10 * stage_mult)
				"stylist_line":
					stats["LCK"] = float(stats["LCK"]) + (3.5 * stage_mult)
					stats["active_exp_pct"] = float(stats["active_exp_pct"]) + (0.10 * stage_mult)
				"thief_line":
					stats["DEX"] = float(stats["DEX"]) + (4.0 * stage_mult)
					stats["steal_success_pct"] = float(stats["steal_success_pct"]) + (0.06 * stage_mult)
				"herbalist_line":
					stats["soi_atk_pct"] = float(stats["soi_atk_pct"]) + (0.06 * stage_mult)
					stats["AURA"] = float(stats["AURA"]) + (3.5 * stage_mult)
				"gambler_line":
					stats["LCK"] = float(stats["LCK"]) + (4.0 * stage_mult)
					stats["popup_cash_pct"] = float(stats["popup_cash_pct"]) + (0.10 * stage_mult)
				"spy_line":
					stats["counter_window_bonus_sec"] = float(stats["counter_window_bonus_sec"]) + (45.0 * stage_mult)
					stats["counter_reclaim_pct"] = float(stats["counter_reclaim_pct"]) + (0.12 * stage_mult)

	# 4. Skills bonuses (15 skills from game_config.json)
	var player_skills: Array = state.get("skills", [])
	for entry in player_skills:
		var skill_id: String = str(entry)
		var skill_data: Dictionary = ConfigManager.get_skill_data(skill_id)
		if not skill_data.is_empty():
			var skill_mod: Variant = skill_data.get("mod", {})
			if skill_mod is Dictionary and not (skill_mod as Dictionary).is_empty():
				_apply_mod_dict(stats, skill_mod as Dictionary)
			_apply_skill_bonus(stats, skill_id)

	# 5. Combos evaluation & bonuses (6 combos via check_active_combos)
	var resolved_combos: Array = check_active_combos(false)
	for combo_id_var in resolved_combos:
		var combo_id: String = str(combo_id_var)
		var combo_dict: Dictionary = ConfigManager.get_combo_data(combo_id)
		var combo_mod: Variant = combo_dict.get("mod", {})
		if combo_mod is Dictionary and not (combo_mod as Dictionary).is_empty():
			_apply_mod_dict(stats, combo_mod as Dictionary)
		_apply_combo_bonus(stats, combo_id)

	stats["active_combo_count"] = resolved_combos.size()

	# 5b. Patch K/N: RO-style Base Stat (1..99) vs Gear/Body/Crew Bonus separation
	_ensure_stat_mastery_initialized()
	var mastery_dict: Dictionary = state.get("stat_mastery", {}) as Dictionary
	var stat_base_max: int = ConfigManager.get_stat_base_max()
	var base_stats_map: Dictionary = {}
	for skey in BASE_STAT_KEYS:
		var entry: Dictionary = mastery_dict.get(skey, {"level": 1, "exp": 0}) as Dictionary
		var mlv: int = clampi(int(entry.get("level", 1)), 1, stat_base_max)
		base_stats_map[skey] = mlv
		stats[skey] = float(stats[skey]) + float(mlv)

	# 5c. Patch B: Turf Businesses permanent stat every 10 levels
	var biz_state_all: Variant = state.get("turf_businesses", {})
	if biz_state_all is Dictionary:
		for biz_def in ConfigManager.get_turf_businesses():
			var bid: String = str(biz_def.get("id", ""))
			var bentry: Variant = (biz_state_all as Dictionary).get(bid, {})
			if bentry is Dictionary:
				var blv: int = maxi(int((bentry as Dictionary).get("level", 0)), 0)
				var milestones: int = int(floor(float(blv) / 10.0))
				if milestones > 0:
					var bonus_map: Variant = biz_def.get("stat_every_10_lv", {})
					if bonus_map is Dictionary:
						for stat_k in (bonus_map as Dictionary).keys():
							var raw_ks: String = str(stat_k)
							var ks: String = "DEF" if raw_ks == "CHA" else raw_ks
							var per_10: float = float((bonus_map as Dictionary)[stat_k]) * 100.0
							if stats.has(ks):
								stats[ks] = float(stats[ks]) + (float(milestones) * per_10)

	# 5d. Patch B/L/N: Codex permanent account-wide stat bonuses
	var codex_var: Variant = state.get("codex_unlocked", {})
	if codex_var is Dictionary:
		var c_items: int = ((codex_var as Dictionary).get("items", []) as Array).size()
		var c_parts: int = ((codex_var as Dictionary).get("body_parts", []) as Array).size()
		var c_occs: int = ((codex_var as Dictionary).get("occupations", []) as Array).size()
		if c_items > 0:
			stats["PWR"] = float(stats["PWR"]) + minf(float(c_items) * 0.25, 10.0)
			stats["DEX"] = float(stats["DEX"]) + minf(float(c_items) * 0.15, 6.0)
		if c_parts > 0:
			stats["DEF"] = float(stats["DEF"]) + minf(float(c_parts) * 0.25, 8.0)
			stats["AGI"] = float(stats["AGI"]) + minf(float(c_parts) * 0.15, 6.0)
		if c_occs > 0:
			stats["AURA"] = float(stats["AURA"]) + minf(float(c_occs) * 0.5, 8.0)
			stats["LCK"] = float(stats["LCK"]) + minf(float(c_occs) * 0.35, 6.0)

	# 5e. Patch B: Corner Shop active buffs & Daily Chat EXP buff
	var now_sec_stat: int = int(Time.get_unix_time_from_system())
	var shop_buffs: Variant = state.get("corner_shop_buffs", {})
	if shop_buffs is Dictionary:
		if int((shop_buffs as Dictionary).get("oliang_cold", 0)) > now_sec_stat:
			stats["cooldown_reduce_pct"] = float(stats["cooldown_reduce_pct"]) + 0.15
		if int((shop_buffs as Dictionary).get("american_fried_rice", 0)) > now_sec_stat:
			stats["active_exp_pct"] = float(stats["active_exp_pct"]) + 0.20
		if int((shop_buffs as Dictionary).get("milk_toast", 0)) > now_sec_stat:
			stats["popup_freq_pct"] = float(stats["popup_freq_pct"]) + 0.25
	var daily_social_var: Variant = state.get("daily_social", {})
	if daily_social_var is Dictionary and int((daily_social_var as Dictionary).get("chat_exp_buff_end_ts", 0)) > now_sec_stat:
		var chat_cfg: Dictionary = ConfigManager.get_daily_chat_reward_config()
		stats["active_exp_pct"] = float(stats["active_exp_pct"]) + float(chat_cfg.get("exp_buff_pct", 0.10))

	# 5f. Patch L/N: Base (1..99) + Gear/Body/Milestone Bonus cleanly separated
	var altar_bonus_pct: float = get_amulet_altar_bonus_pct()
	stats["amulet_altar_bonus_pct"] = altar_bonus_pct
	var total_all_stat_mult: float = 1.0 + (altar_bonus_pct * 0.5) + (equip_all_stats_pct * 0.5)
	var stat_milestone_mults: Dictionary = {}
	var stat_milestone_bonus_pcts: Dictionary = {}
	var bonus_stats_map: Dictionary = {}
	for base_k in BASE_STAT_KEYS:
		var base_v: int = int(base_stats_map.get(base_k, 1))
		var flat_gear_bonus: float = maxf(float(stats[base_k]) - float(base_v), 0.0)
		var m_bonus_pct: float = ConfigManager.compute_stat_milestone_bonus_pct(base_v)
		stat_milestone_bonus_pcts[base_k] = m_bonus_pct
		stat_milestone_mults[base_k] = ConfigManager.compute_milestone_multiplier(base_v)
		var milestone_add: float = float(base_v) * m_bonus_pct
		var bonus_val: float = (flat_gear_bonus + milestone_add) * total_all_stat_mult
		var bonus_int: int = maxi(int(round(bonus_val)), 0)
		var final_int: int = base_v + bonus_int
		stats[base_k] = final_int
		bonus_stats_map[base_k] = bonus_int
	stats["base_stats"] = base_stats_map
	stats["bonus_stats"] = bonus_stats_map
	stats["stat_milestone_mults"] = stat_milestone_mults
	stats["stat_milestone_bonus_pcts"] = stat_milestone_bonus_pcts

	# 5f-2. Patch F/J/N: Gang Crew passive contributions (only from actively deployed 3/5 NPC crew)
	var win_power: Dictionary = get_crew_power("crew_win_moto")
	var fortune_power: Dictionary = get_crew_power("crew_fortune_teller")
	var win_active: bool = bool(win_power.get("deployed", false))
	var fortune_active: bool = bool(fortune_power.get("deployed", false))
	stats["crew_cash_mult"] = float(win_power.get("cash_bonus_pct", win_power.get("secondary_value", 0.0))) if win_active else 0.0
	stats["crew_crit_bonus"] = float(fortune_power.get("effective_value", 0.0)) if fortune_active else 0.0
	stats["crew_shard_bonus"] = float(fortune_power.get("secondary_value", 0.0)) if fortune_active else 0.0

	# 5g. Patch N: 6 Combat-Focused Stat Conversions (PWR / DEF / DEX / AGI / LCK / AURA)
	var player_lv: int = maxi(int(state.get("level", 1)), 1)
	var total_pwr: int = int(stats["PWR"])
	var total_def: int = int(stats["DEF"])
	var total_dex: int = int(stats["DEX"])
	var total_agi: int = int(stats["AGI"])
	var total_lck: int = int(stats["LCK"])
	var total_aura: int = int(stats["AURA"])

	var pwr_atk_per: float = float(ConfigManager.get_constant("pwr_atk_per_point", 8.0))
	var pwr_hp_per: float = float(ConfigManager.get_constant("pwr_hp_per_point", 18.0))
	var pwr_skill_per: float = float(ConfigManager.get_constant("pwr_skill_dmg_per_point", 0.005))

	var def_cfg: Dictionary = ConfigManager.get_def_tank_config()
	var def_flat_per: float = float(def_cfg.get("def_per_point", 4.0))
	var def_hp_per: float = float(def_cfg.get("hp_per_point", 28.0))
	var def_dr_cap: float = float(def_cfg.get("def_dr_cap", 0.65))
	var def_dr_denom: float = maxf(float(def_cfg.get("dr_denom", 180.0)), 1.0)
	var def_thorns_per: float = float(def_cfg.get("thorns_per_point", 0.0015))
	var def_thorns_cap: float = float(def_cfg.get("thorns_cap", 0.18))

	var dex_acc_per: float = float(ConfigManager.get_constant("dex_acc_per_point", 0.01))
	var dex_min_dmg_per: float = float(ConfigManager.get_constant("dex_min_dmg_per_point", 3.0))
	var dex_armor_pen_per: float = float(ConfigManager.get_constant("dex_armor_pen_per_point", 0.005))

	var aspd_cfg: Dictionary = ConfigManager.get_aspd_config()
	var aspd_base: float = float(aspd_cfg.get("base_aps", 0.95))
	var aspd_per_agi: float = float(aspd_cfg.get("per_agi", 0.04))
	var aspd_cap: float = float(aspd_cfg.get("aspd_cap", 3.5))
	var evade_per_agi: float = float(aspd_cfg.get("evade_per_agi", 0.007))
	var evade_cap: float = float(aspd_cfg.get("evade_cap", 0.50))

	var lck_crit_rate_per: float = float(ConfigManager.get_constant("lck_crit_rate_per_point", 0.007))
	var lck_crit_dmg_per: float = float(ConfigManager.get_constant("lck_crit_dmg_per_point", 0.015))
	var lck_cash_per: float = float(ConfigManager.get_constant("lck_cash_drop_per_point", 0.03))

	var aura_cfg: Dictionary = ConfigManager.get_aura_tank_config()
	var aura_skill_dmg_per: float = float(aura_cfg.get("skill_dmg_per_point", 0.025))
	var aura_cdr_per_pt: float = float(aura_cfg.get("skill_cdr_per_point", 0.005))
	var aura_cdr_cap: float = float(aura_cfg.get("skill_cdr_cap", 0.45))
	var aura_gauge_per: float = float(aura_cfg.get("gauge_per_point", 0.02))
	var aura_crew_merc_per: float = float(aura_cfg.get("crew_merc_dmg_per_point", 0.008))

	# DEF: +4 Flat DEF, +28 Max HP, DR% = min(0.65, total_def / (total_def + 180)), +0.15% Thorns (cap 18%)
	var def_flat: float = snappedf(float(total_def) * def_flat_per, 0.1)
	var def_dr_pct: float = clampf(float(total_def) / (float(total_def) + def_dr_denom), 0.0, def_dr_cap)
	var thorns_reflect_pct: float = clampf(float(total_def) * def_thorns_per, 0.0, def_thorns_cap)

	# AGI: +0.04 ASPD (cap 3.5/s), +0.7% Evade % (cap 50%)
	var agi_for_cap: float = (aspd_cap - aspd_base) / maxf(aspd_per_agi, 0.001)
	var raw_aps: float = aspd_base + float(total_agi) * aspd_per_agi
	var effective_aps: float = minf(raw_aps, aspd_cap)
	var excess_agi: float = maxf(float(total_agi) - agi_for_cap, 0.0)
	var agi_evade_pct: float = clampf(float(total_agi) * evade_per_agi, 0.0, evade_cap)

	# AURA: +2.5% Skill DMG, -0.5% Skill CD (cap -45%), +2.0% Aura Gauge, +0.8% All-Crew & Mercenary DMG
	var skill_cdr_pct: float = clampf(float(total_aura) * aura_cdr_per_pt, 0.0, aura_cdr_cap)
	var pwr_skill_dmg_pct: float = float(total_pwr) * pwr_skill_per
	var aura_skill_dmg_pct: float = float(total_aura) * aura_skill_dmg_per
	var crew_merc_dmg_bonus_pct: float = float(total_aura) * aura_crew_merc_per

	var base_max_hp: float = 120.0 + float(maxi(player_lv - 1, 0) * 16) + float(total_pwr) * pwr_hp_per + float(total_def) * def_hp_per
	var hp_mult: float = 1.0 + float(stats["brawl_hp_pct"]) + altar_bonus_pct
	stats["max_hp"] = maxi(int(round(base_max_hp * hp_mult)), 120)
	stats["base_dmg"] = 12 + int(round(float(total_pwr) * pwr_atk_per))
	stats["min_dmg_bonus"] = int(round(float(total_dex) * dex_min_dmg_per))
	stats["armor_pen_pct"] = clampf(float(total_dex) * dex_armor_pen_per, 0.0, 1.0)
	stats["effective_aps"] = effective_aps
	stats["aspd_cap"] = aspd_cap
	stats["atk_speed_bonus"] = maxf(effective_aps - aspd_base, 0.0)
	stats["agi_excess"] = excess_agi
	stats["evade_pct"] = agi_evade_pct
	stats["accuracy_bonus"] = float(total_dex) * dex_acc_per
	stats["crit_chance_stat"] = float(total_lck) * lck_crit_rate_per + float(stats["crew_crit_bonus"])
	stats["crit_dmg_bonus_pct"] = float(total_lck) * lck_crit_dmg_per
	stats["cash_bonus_pct"] = float(total_lck) * lck_cash_per + float(stats["crew_cash_mult"])
	stats["drop_luck_bonus_pct"] = clampf(float(total_lck) * 0.003, 0.0, 0.45)
	stats["pwr_skill_dmg_pct"] = pwr_skill_dmg_pct
	stats["aura_skill_dmg_pct"] = aura_skill_dmg_pct
	stats["skill_dmg_bonus_pct"] = pwr_skill_dmg_pct + aura_skill_dmg_pct
	stats["move_gauge_bonus_pct"] = float(total_aura) * aura_gauge_per
	stats["crew_merc_dmg_bonus_pct"] = crew_merc_dmg_bonus_pct
	stats["def_value"] = def_flat
	stats["flat_def"] = def_flat
	stats["def_damage_reduction_pct"] = def_dr_pct
	stats["thorns_reflect_pct"] = thorns_reflect_pct
	stats["skill_cdr_pct"] = skill_cdr_pct

	# 6. Patch G: Stage-gated halved full-item drop rate (2.5%-5.0% hard cap to protect Black Market value)
	stats["item_drop_rate"] = clampf(base_drop, min_drop, max_drop)

	# 7. Derive effective steal_cooldown_sec (AGI + cooldown_reduce_pct)
	var base_steal_cd: float = float(tier_data.get("steal_cooldown_sec", 60.0))
	var agi_cd_reduce: float = clampf(float(total_agi) * 0.004, 0.0, 0.40)
	var total_cd_reduce: float = clampf(agi_cd_reduce + float(stats["cooldown_reduce_pct"]), 0.0, 0.60)
	stats["steal_cooldown_sec"] = maxf(5.0, snappedf(base_steal_cd * (1.0 - total_cd_reduce), 0.1))

	# 8. Derive Active EXP multiplier within configured range [1.5, 2.0]
	var base_mult: float = _get_base_active_exp_multiplier()
	var max_mult: float = _get_max_active_exp_multiplier()
	var lck_mult_bonus: float = (float(total_lck) / 100.0) * 0.5
	var occ_exp_bonus: float = float(stats["active_exp_pct"])
	stats["active_exp_mult"] = clampf(base_mult + lck_mult_bonus + occ_exp_bonus, base_mult, max_mult)

	computed_stats = stats
	EventBus.stats_recalculated.emit(computed_stats)
	return computed_stats


func _apply_mod_dict(stats: Dictionary, mods: Dictionary) -> void:
	for mod_key in mods.keys():
		var raw_k: String = str(mod_key)
		var k: String = "DEF" if raw_k == "CHA" else raw_k
		var val: float = float(mods[mod_key])
		if stats.has(k):
			stats[k] = float(stats[k]) + val
		else:
			stats[k] = val


func _has_all_skills(owned: Array, required: Array) -> bool:
	if required.is_empty():
		return false
	for req in required:
		if not owned.has(req):
			return false
	return true


func add_cash(amount: int) -> void:
	state["cash"] = maxi(int(state.get("cash", 0)) + amount, 0)
	EventBus.currency_changed.emit(int(state["cash"]), int(state.get("gems", 0)))


func add_gems(amount: int) -> void:
	state["gems"] = maxi(int(state.get("gems", 0)) + amount, 0)
	EventBus.currency_changed.emit(int(state.get("cash", 0)), int(state["gems"]))


func get_exp_to_next_level(lv: int = -1) -> int:
	var target_lv: int = lv if lv > 0 else maxi(int(state.get("level", 1)), 1)
	return ConfigManager.get_exp_to_next_level(target_lv)


func add_exp(amount: int, log_level_up: bool = true) -> Dictionary:
	if amount <= 0:
		return {"gained": 0, "levels_up": 0, "level": maxi(int(state.get("level", 1)), 1), "stat_points_gained": 0}
	var cur_level: int = maxi(int(state.get("level", 1)), 1)
	var cur_exp: int = maxi(int(state.get("exp", 0)), 0) + amount
	var levels_up: int = 0
	var sp_gained: int = 0
	var req_exp: int = get_exp_to_next_level(cur_level)
	while cur_exp >= req_exp:
		cur_exp -= req_exp
		cur_level += 1
		levels_up += 1
		sp_gained += ConfigManager.get_stat_points_per_level(cur_level)
		req_exp = get_exp_to_next_level(cur_level)
	state["level"] = cur_level
	state["exp"] = cur_exp
	if sp_gained > 0:
		state["stat_points"] = maxi(int(state.get("stat_points", 0)), 0) + sp_gained
		EventBus.stat_points_changed.emit(int(state["stat_points"]))
		EventBus.badges_refresh_requested.emit()
	EventBus.level_changed.emit(cur_level, cur_exp, req_exp)
	EventBus.exp_changed.emit(float(cur_exp), int(state.get("tier", 1)))
	if levels_up > 0:
		check_and_emit_new_feature_unlocks()
	if levels_up > 0 and log_level_up:
		EventBus.post_auto_log("อัปเลเวลเป็น Lv.%d! รับ +%d แต้ม Stat (เลือกอัปเองได้เลย!)" % [cur_level, sp_gained], "level")
	return {
		"gained": amount,
		"levels_up": levels_up,
		"level": cur_level,
		"exp": cur_exp,
		"exp_to_next": req_exp,
		"stat_points_gained": sp_gained,
	}


func add_level(levels: int) -> void:
	if levels <= 0:
		return
	var start_level: int = maxi(int(state.get("level", 1)), 1)
	var sp_gained: int = 0
	for i in range(1, levels + 1):
		sp_gained += ConfigManager.get_stat_points_per_level(start_level + i)
	var cur_level: int = start_level + levels
	state["level"] = cur_level
	state["stat_points"] = maxi(int(state.get("stat_points", 0)), 0) + sp_gained
	var req_exp: int = get_exp_to_next_level(cur_level)
	EventBus.stat_points_changed.emit(int(state["stat_points"]))
	EventBus.badges_refresh_requested.emit()
	EventBus.level_changed.emit(cur_level, int(state.get("exp", 0)), req_exp)
	EventBus.exp_changed.emit(float(state.get("exp", 0)), int(state.get("tier", 1)))
	check_and_emit_new_feature_unlocks()
	save_game()


func add_active_exp_hours(hours: float) -> void:
	var active_mult: float = float(computed_stats.get("active_exp_mult", _get_base_active_exp_multiplier()))
	var added_seconds: float = hours * 3600.0
	state["active_seconds_played"] = float(state.get("active_seconds_played", 0.0)) + added_seconds
	state["active_exp"] = float(state.get("active_exp", 0.0)) + (added_seconds * active_mult)
	var exp_gain: int = maxi(int(round(hours * 15000.0)), 150)
	var lv_res: Dictionary = add_exp(exp_gain, false)
	EventBus.post_auto_log(
		"ทดสอบเติม EXP +%d (Lv.%d)" % [exp_gain, int(lv_res.get("level", 1))],
		"debug"
	)


func get_next_tier_data() -> Dictionary:
	var cur_tier: int = int(state.get("tier", 1))
	var next_tier: int = cur_tier + 1
	if next_tier > ConfigManager.get_max_tier():
		return {}
	return ConfigManager.get_tier_data(next_tier)


func get_next_tier_exp_req() -> float:
	var cur_lv: int = maxi(int(state.get("level", 1)), 1)
	return float(get_exp_to_next_level(cur_lv))


func get_stamina_snapshot() -> Dictionary:
	var stamina_cfg: Dictionary = ConfigManager.get_stamina_config()
	var stamina_dict: Dictionary = state.get("stamina", {})
	var steal_max: int = int(stamina_cfg.get("steal_max", 10))
	var steal_refill_sec: int = maxi(int(stamina_cfg.get("steal_refill_sec", 180)), 1)
	return {
		"steal_current": int(stamina_dict.get("steal_current", 0)),
		"steal_max": steal_max,
		"steal_refill_sec": steal_refill_sec,
		"steal_refill_remaining_sec": get_steal_stamina_refill_remaining(),
		"brawl_current": int(stamina_dict.get("brawl_current", 0)),
		"brawl_max": int(stamina_cfg.get("brawl_max", 5)),
	}


func get_evolution_status() -> Dictionary:
	var cur_tier: int = int(state.get("tier", 1))
	var next_data: Dictionary = get_next_tier_data()
	if next_data.is_empty():
		return {"is_max": true, "cur_tier": cur_tier}

	var req_level: int = maxi(int(next_data.get("level_req", 1)), 1)
	var cur_level: int = maxi(int(state.get("level", 1)), 1)
	var req_cash: int = int(next_data.get("cash_req", 0))
	var cur_cash: int = int(state.get("cash", 0))
	var unlock_type: String = str(next_data.get("unlock_type", "free"))
	var has_level: bool = cur_level >= req_level
	var has_cash: bool = cur_cash >= req_cash
	var first_guarantee: Dictionary = next_data.get("first_promo_guarantee", {}) if next_data.get("first_promo_guarantee", {}) is Dictionary else {}
	return {
		"is_max": false,
		"cur_tier": cur_tier,
		"next_tier": int(next_data.get("tier", cur_tier + 1)),
		"next_name": str(next_data.get("name", "")),
		"level_cur": cur_level,
		"level_req": req_level,
		"cash_cur": cur_cash,
		"cash_req": req_cash,
		"unlock_type": unlock_type,
		"has_level": has_level,
		"has_exp": has_level,
		"has_cash": has_cash,
		"tattoo_unlocked": bool(next_data.get("tattoo_unlocked", false)),
		"first_promo_guarantee": first_guarantee,
		"can_evolve_free": has_level and has_cash and unlock_type != "paid_only",
		"ready_for_paid_modal": has_level and has_cash and unlock_type == "paid_only",
	}


func evolve_next_tier(paid_card_confirmed: bool = false) -> Dictionary:
	var evo: Dictionary = get_evolution_status()
	if bool(evo.get("is_max", false)):
		return {"ok": false, "reason": "max_tier"}
	if not bool(evo.get("has_level", false)):
		return {"ok": false, "reason": "not_enough_level"}
	if not bool(evo.get("has_cash", false)):
		return {"ok": false, "reason": "not_enough_cash"}

	var unlock_type: String = str(evo.get("unlock_type", "free"))
	if unlock_type == "paid_only" and not paid_card_confirmed and not bool(state.get("has_boss_card", false)):
		return {"ok": false, "reason": "requires_paid_card"}

	var cash_req: int = int(evo.get("cash_req", 0))
	var new_tier: int = int(evo.get("next_tier", int(state.get("tier", 1)) + 1))
	var next_name: String = str(evo.get("next_name", "Tier %d" % new_tier))
	state["cash"] = maxi(int(state.get("cash", 0)) - cash_req, 0)
	state["tier"] = new_tier
	if unlock_type == "paid_only":
		state["has_boss_card"] = true
	if new_tier >= 2 and new_tier <= 6:
		state["pending_skill_drafts"] = int(state.get("pending_skill_drafts", 0)) + 1

	# First-time promotion guarantee: strictly Grade S (NEVER Legend/Mythic)
	# Grants both guaranteed Grade S equipment AND upgrades a body part slot to guaranteed Grade S!
	var guaranteed_items: Array[Dictionary] = []
	var guaranteed_slots: Array[String] = []
	var claimed_tiers: Array = state.get("tier_guarantees_claimed", [])
	if not claimed_tiers.has(new_tier):
		var tier_cfg: Dictionary = ConfigManager.get_tier_data(new_tier)
		var g_cfg_var: Variant = tier_cfg.get("first_promo_guarantee", {})
		if g_cfg_var is Dictionary and not (g_cfg_var as Dictionary).is_empty():
			var g_cfg: Dictionary = g_cfg_var as Dictionary
			var g_rarity: String = str(g_cfg.get("rarity", "S")).to_upper()
			# Hard policy lock: promotion guarantees NEVER grant LEGEND or MYTHIC
			if g_rarity == "LEGEND" or g_rarity == "MYTHIC":
				g_rarity = "S"
			var g_count: int = maxi(int(g_cfg.get("total_guaranteed_count", 0)), 0)
			for _i in range(g_count):
				var g_item: Dictionary = ConfigManager.generate_random_equipment_item("", g_rarity)
				if not g_item.is_empty():
					add_item_to_inventory(g_item)
					guaranteed_items.append(g_item)

			# Upgrade 1 unlocked body part to guaranteed Grade S (preferring newly unlocked tattoo on Tier 2)
			var bp_dict: Dictionary = state.get("body_parts", {}) as Dictionary
			var unlocked_now: Array[String] = get_unlocked_body_slot_ids()
			var target_slot: String = ""
			if new_tier == 2 and unlocked_now.has("tattoo") and (bp_dict.get("tattoo", null) == null):
				target_slot = "tattoo"
			else:
				var rar_rank: Dictionary = {"": 0, "C": 1, "B": 2, "A": 3, "S": 4, "LEGEND": 5}
				var worst_rank: int = 99
				for sid in unlocked_now:
					var entry_v: Variant = bp_dict.get(sid, null)
					if entry_v == null or not (entry_v is Dictionary) or (entry_v as Dictionary).is_empty():
						target_slot = sid
						break
					var r_str: String = str((entry_v as Dictionary).get("rarity", "C")).to_upper()
					var rk: int = int(rar_rank.get(r_str, 1))
					if rk < worst_rank:
						worst_rank = rk
						target_slot = sid
			if not target_slot.is_empty():
				var s_range: Array = ConfigManager.get_body_part_stat_bonus_range(g_rarity)
				var s_bonus: float = float(randi_range(int(s_range[0]), int(s_range[1])))
				var slot_cfg: Dictionary = ConfigManager.get_body_part_slot_data(target_slot)
				var slot_label: String = str(slot_cfg.get("name", target_slot))
				var prev_locked: bool = false
				if bp_dict.get(target_slot, null) is Dictionary:
					prev_locked = bool((bp_dict[target_slot] as Dictionary).get("locked", false))
				var vis_promo: Dictionary = ConfigManager.get_body_part_visual_info(target_slot, g_rarity)
				bp_dict[target_slot] = {
					"id": "%s_promo_s_t%d" % [target_slot, new_tier],
					"name": str(vis_promo.get("flavor_name", "%sเกรด %s ตำนาน 2499" % [slot_label, g_rarity])),
					"style": "promo_s",
					"rarity": g_rarity,
					"bonus_pct": s_bonus,
					"icon_path": str(vis_promo.get("icon_path", "")),
					"overlay_path": str(vis_promo.get("overlay_path", "")),
					"aura_color": str(vis_promo.get("aura_color", "#F59E0B")),
					"locked": prev_locked,
				}
				state["body_parts"] = bp_dict
				guaranteed_slots.append(slot_label)
				register_codex_unlock("body_parts", str(bp_dict[target_slot]["id"]))

		claimed_tiers.append(new_tier)
		state["tier_guarantees_claimed"] = claimed_tiers

	var tier_sp_bonus: int = ConfigManager.get_tier_evo_stat_points_bonus(new_tier)
	if tier_sp_bonus > 0:
		state["stat_points"] = maxi(int(state.get("stat_points", 0)), 0) + tier_sp_bonus

	recalculate_stats()
	save_game()
	EventBus.currency_changed.emit(int(state["cash"]), int(state.get("gems", 0)))
	EventBus.exp_changed.emit(float(state.get("exp", 0)), new_tier)
	if tier_sp_bonus > 0:
		EventBus.stat_points_changed.emit(int(state.get("stat_points", 0)))
		EventBus.badges_refresh_requested.emit()
	if not guaranteed_slots.is_empty():
		EventBus.body_parts_changed.emit(state.get("body_parts", {}) as Dictionary)
	EventBus.tier_upgraded.emit(new_tier)
	check_and_emit_new_feature_unlocks()
	var g_note: String = " + การันตีเกรด S x%d ชิ้น" % guaranteed_items.size() if not guaranteed_items.is_empty() else ""
	var p_note: String = " + อวัยวะ S (%s)" % ", ".join(guaranteed_slots) if not guaranteed_slots.is_empty() else ""
	var sp_note: String = " + โบนัส +%d แต้ม Stat!" % tier_sp_bonus if tier_sp_bonus > 0 else ""
	var tat_note: String = " + ปลดล็อกช่องรอยสัก (AURA)!" if new_tier == 2 else ""
	EventBus.post_auto_log("เลื่อนขั้นสำเร็จ! ก้าวสู่ Tier %d: %s%s%s%s%s" % [new_tier, next_name, tat_note, p_note, g_note, sp_note], "evolution")
	if new_tier >= 2 and new_tier <= 6:
		EventBus.skill_draft_requested.emit("tier_upgrade", new_tier)
	return {
		"ok": true,
		"new_tier": new_tier,
		"tier_name": next_name,
		"cash_spent": cash_req,
		"stat_points_gained": tier_sp_bonus,
		"skill_draft_granted": new_tier >= 2,
		"guaranteed_items": guaranteed_items,
		"promo_guarantee": {
			"guaranteed_slots": guaranteed_slots,
			"guaranteed_items": guaranteed_items,
		},
	}


func get_unlocked_body_slot_ids() -> Array[String]:
	var tier_num: int = int(state.get("tier", 1))
	var tier_data: Dictionary = ConfigManager.get_tier_data(tier_num)
	var unlocked_count: int = int(tier_data.get("unlocked_body_slots", 3))
	var all_slots: Array = ConfigManager.get_body_part_slots()
	var result: Array[String] = []
	for i in range(mini(unlocked_count, all_slots.size())):
		var entry: Variant = all_slots[i]
		if entry is Dictionary:
			var slot_id: String = str((entry as Dictionary).get("id", ""))
			if not slot_id.is_empty():
				result.append(slot_id)
	return result


func is_body_slot_unlocked(slot_id: String) -> bool:
	return get_unlocked_body_slot_ids().has(slot_id)


func toggle_body_part_lock(slot_id: String) -> bool:
	if not is_body_slot_unlocked(slot_id):
		return false
	var body_parts_dict: Dictionary = state.get("body_parts", {})
	if not body_parts_dict.has(slot_id) or not (body_parts_dict[slot_id] is Dictionary):
		return false
	var part_dict: Dictionary = body_parts_dict[slot_id]
	part_dict["locked"] = not bool(part_dict.get("locked", false))
	body_parts_dict[slot_id] = part_dict
	state["body_parts"] = body_parts_dict
	save_game()
	EventBus.body_parts_changed.emit(body_parts_dict)
	return bool(part_dict["locked"])


func get_locked_body_part_count() -> int:
	var count: int = 0
	var body_parts_dict: Dictionary = state.get("body_parts", {})
	for slot_id in get_unlocked_body_slot_ids():
		var entry: Variant = body_parts_dict.get(slot_id, null)
		if entry != null and entry is Dictionary and bool((entry as Dictionary).get("locked", false)):
			count += 1
	return count


func get_current_reroll_cost() -> int:
	return ConfigManager.get_reroll_cost(get_locked_body_part_count())


func roll_body_parts() -> Dictionary:
	var unlocked_ids: Array[String] = get_unlocked_body_slot_ids()
	var body_parts_dict: Dictionary = state.get("body_parts", {})
	var rollable_ids: Array[String] = []
	var before_parts: Dictionary = {}
	for slot_id in unlocked_ids:
		var entry: Variant = body_parts_dict.get(slot_id, null)
		if entry == null or (entry is Dictionary and not bool((entry as Dictionary).get("locked", false))):
			rollable_ids.append(slot_id)
			if entry is Dictionary:
				before_parts[slot_id] = (entry as Dictionary).duplicate(true)
			else:
				before_parts[slot_id] = {}

	if rollable_ids.is_empty():
		return {"ok": false, "reason": "all_locked"}

	var cost: int = get_current_reroll_cost()
	var cur_gems: int = int(state.get("gems", 0))
	if cur_gems < cost:
		return {"ok": false, "reason": "not_enough_gems", "cost": cost}

	add_gems(-cost)

	var pity_cfg: Dictionary = ConfigManager.get_pity_config()
	var pity_a_req: int = int(pity_cfg.get("guarantee_A_plus", 20))
	var pity_s_req: int = int(pity_cfg.get("guarantee_S_plus", 50))
	var pity_cur: int = int(state.get("pity_counter", 0)) + 1
	var pity_triggered: String = ""
	if pity_s_req > 0 and pity_cur >= pity_s_req:
		pity_triggered = "S+"
		pity_cur = 0
	elif pity_a_req > 0 and (pity_cur % pity_a_req) == 0:
		pity_triggered = "A+"
	state["pity_counter"] = pity_cur

	var cur_tier: int = maxi(int(state.get("tier", 1)), 1)
	var cap_info: Dictionary = ConfigManager.get_body_part_tier_cap_info(cur_tier)
	var tier_max_grade: String = str(cap_info.get("max_grade", "B"))
	var weights: Dictionary = (cap_info.get("weights", {"C": 0.82, "B": 0.18}) as Dictionary).duplicate(true)
	var rolled_rarities: Dictionary = {}
	var has_a_plus: bool = false
	var has_s_plus: bool = false
	for slot_id in rollable_ids:
		var rarity: String = ConfigManager.roll_weighted(weights)
		if rarity.is_empty():
			rarity = "C"
		rarity = ConfigManager.clamp_body_part_rarity_to_tier(rarity, cur_tier)
		rolled_rarities[slot_id] = rarity
		if rarity in ["A", "S", "LEGEND", "MYTHIC"]:
			has_a_plus = true
		if rarity in ["S", "LEGEND", "MYTHIC"]:
			has_s_plus = true

	var allow_legend_pity: bool = bool(pity_cfg.get("guarantee_legend_or_mythic", false))
	if pity_triggered == "S+" and not has_s_plus:
		var target_slot: String = rollable_ids[randi() % rollable_ids.size()]
		var pity_r: String = "S"
		if allow_legend_pity and weights.has("LEGEND"):
			var s_weights: Dictionary = {
				"S": maxf(float(weights.get("S", 0.04)), 0.01),
				"LEGEND": float(weights.get("LEGEND", 0.015)),
			}
			pity_r = ConfigManager.roll_weighted(s_weights)
		rolled_rarities[target_slot] = ConfigManager.clamp_body_part_rarity_to_tier(pity_r, cur_tier)
	elif pity_triggered == "A+" and not has_a_plus:
		var target_slot: String = rollable_ids[randi() % rollable_ids.size()]
		var a_weights: Dictionary = {}
		if weights.has("A"):
			a_weights["A"] = float(weights.get("A", 0.10))
		if weights.has("S"):
			a_weights["S"] = float(weights.get("S", 0.04))
		if allow_legend_pity and weights.has("LEGEND"):
			a_weights["LEGEND"] = float(weights.get("LEGEND", 0.015))
		var pity_a_r: String = ConfigManager.roll_weighted(a_weights) if not a_weights.is_empty() else tier_max_grade
		rolled_rarities[target_slot] = ConfigManager.clamp_body_part_rarity_to_tier(pity_a_r, cur_tier)

	var rolled_summary: Dictionary = {}
	var highest_tier_hit: String = ""
	for slot_id in rollable_ids:
		var rarity: String = ConfigManager.clamp_body_part_rarity_to_tier(str(rolled_rarities.get(slot_id, "C")), cur_tier)
		var bonus_range: Array = ConfigManager.get_body_part_stat_bonus_range(rarity)
		var min_b: int = int(bonus_range[0])
		var max_b: int = int(bonus_range[1])
		var rolled_bonus: float = float(randi_range(min_b, max_b))
		var vis: Dictionary = ConfigManager.get_body_part_visual_info(slot_id, rarity)
		var new_part: Dictionary = {
			"id": "%s_%s_%d" % [slot_id, rarity.to_lower(), randi_range(1, 3)],
			"name": str(vis.get("flavor_name", "")),
			"rarity": rarity,
			"bonus_pct": rolled_bonus,
			"icon_path": str(vis.get("icon_path", "")),
			"overlay_path": str(vis.get("overlay_path", "")),
			"aura_color": str(vis.get("aura_color", "#94A3B8")),
			"locked": false,
		}
		body_parts_dict[slot_id] = new_part
		rolled_summary[slot_id] = new_part.duplicate(true)
		if rarity == "LEGEND" or rarity == "MYTHIC":
			highest_tier_hit = rarity
		elif rarity == "S" and highest_tier_hit != "LEGEND" and highest_tier_hit != "MYTHIC":
			highest_tier_hit = "S"

	state["body_parts"] = body_parts_dict
	recalculate_stats()
	save_game()
	EventBus.body_parts_changed.emit(body_parts_dict)

	if not pity_triggered.is_empty():
		EventBus.post_auto_log("สุ่มตรวจติดการันตี Pity %s! (ใช้ %d Gems)" % [pity_triggered, cost], "reroll")
	elif not highest_tier_hit.is_empty():
		EventBus.post_auto_log("สุ่มตรวจร่างกายได้ระดับ %s! (ใช้ %d Gems)" % [highest_tier_hit, cost], "reroll")

	return {
		"ok": true,
		"rolled": rolled_summary,
		"before_parts": before_parts,
		"pity_triggered": pity_triggered,
		"pity_counter": pity_cur,
		"cost": cost,
		"tier_max_grade": tier_max_grade,
	}


func get_equipment_slot_unlock_cost(slot_id: String) -> Dictionary:
	var slot_data: Dictionary = ConfigManager.get_equipment_slot_data(slot_id)
	var currency: String = str(slot_data.get("unlock_currency", "gems"))
	var amount: int = 50
	match slot_id:
		"weapon":
			amount = 5000
		"charm":
			amount = 50
		"flex":
			amount = 120
	return {"currency": currency, "amount": amount}


func is_equipment_slot_unlocked(slot_id: String) -> bool:
	var unlocked_dict: Dictionary = state.get("unlocked_equipment_slots", {})
	return bool(unlocked_dict.get(slot_id, false))


func unlock_equipment_slot(slot_id: String) -> Dictionary:
	if is_equipment_slot_unlocked(slot_id):
		return {"ok": false, "reason": "already_unlocked"}
	var cost_info: Dictionary = get_equipment_slot_unlock_cost(slot_id)
	var currency: String = str(cost_info["currency"])
	var amount: int = int(cost_info["amount"])
	if currency == "cash":
		if int(state.get("cash", 0)) < amount:
			return {"ok": false, "reason": "not_enough_cash", "amount": amount}
		add_cash(-amount)
	else:
		if int(state.get("gems", 0)) < amount:
			return {"ok": false, "reason": "not_enough_gems", "amount": amount}
		add_gems(-amount)

	var unlocked_dict: Dictionary = state.get("unlocked_equipment_slots", {})
	unlocked_dict[slot_id] = true
	state["unlocked_equipment_slots"] = unlocked_dict
	save_game()
	EventBus.equipment_changed.emit(state.get("equipment", {}))
	var slot_data: Dictionary = ConfigManager.get_equipment_slot_data(slot_id)
	EventBus.post_auto_log("ปลดล็อกช่องอุปกรณ์: %s สำเร็จ!" % str(slot_data.get("name", slot_id)), "equipment")
	return {"ok": true, "slot_id": slot_id}


func add_item_to_inventory(item_data: Dictionary) -> void:
	if item_data.is_empty():
		return
	var item_copy: Dictionary = normalize_equipment_instance(item_data)
	var cat_id: String = ConfigManager.normalize_equipment_category(str(item_copy.get("category", item_copy.get("slot_id", ""))))
	if not cat_id.is_empty():
		item_copy["category"] = cat_id
		item_copy["slot_id"] = cat_id
	var inv: Array = state.get("inventory", [])
	inv.append(item_copy)
	state["inventory"] = inv

	var cid: String = str(item_copy.get("item_id", item_copy.get("id", item_copy.get("catalog_id", item_copy.get("name", "")))))
	if not cid.is_empty():
		register_codex_unlock("items", cid)
		if cat_id == "amulet":
			register_codex_unlock("amulets", cid)

	save_game()
	EventBus.item_dropped.emit(item_copy)
	EventBus.inventory_changed.emit(inv)

	var rarity_str: String = str(item_copy.get("rarity", "C")).strip_edges().to_upper()
	if cat_id == "amulet" and RARE_DROP_RARITIES.has(rarity_str):
		EventBus.amulet_obtained_rare.emit(item_copy)


func get_equipped_categories() -> Array[String]:
	var result: Array[String] = []
	var equip_dict: Dictionary = state.get("equipment", {})
	for cat_id in ["weapon", "amulet", "drip", "flex"]:
		var entry: Variant = equip_dict.get(cat_id, {})
		if entry is Dictionary and not (entry as Dictionary).is_empty():
			result.append(cat_id)
	return result


func get_equipped_items_list() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var equip_dict: Dictionary = state.get("equipment", {})
	for cat_id in ["weapon", "amulet", "drip", "flex"]:
		var entry: Variant = equip_dict.get(cat_id, {})
		if entry is Dictionary and not (entry as Dictionary).is_empty():
			var d: Dictionary = normalize_equipment_instance(entry as Dictionary)
			d["category"] = cat_id
			d["slot_id"] = cat_id
			result.append(d)
	return result


func get_equipped_passives() -> Dictionary:
	var passives: Dictionary = {
		"invulnerable_block_chance": 0.0,
		"cheat_death_once": false,
		"boss_dmg_reduce": 0.0,
		"reflect_dmg": 0.0,
		"move_gauge_mult": 1.0,
		"wave_start_stun": 0.0,
		"aoe_every_n_hits": 0,
		"bounce_hit": 0,
		"bleed_dot": 0.0,
		"crit_dmg_mult": 1.75,
		"crit_chance_bonus": 0.0,
		"enhance_crit_dmg_bonus": 0.0,
		"enhance_boss_dmg_bonus": 0.0,
		"piercing_wave": 0.0,
		"rapid_barrage_zoom": 0,
		"accuracy_vs_fast": 0.0,
		"steal_cd_reduce": 0.0,
		"evade": 0.0,
		"wave_walk_speed": 0.0,
		"all_stats_pct": 0.0,
		"double_sandal_max_spd": false,
		"stage_clear_vespa": false,
		"team_aura_buff": 0.0,
		"wave_entry_ram": 0.0,
		"sidekick_assist": 0.0,
		"turf_income_pct": 0.0,
		"bodyguards": 0,
		"province_broadcast": false,
		"soi_war_drummer_buff": 0.0,
		"anti_steal": 0.0,
		"cash_mult": 0.0,
		"auction_mult": 0.0,
		"flirt_mult": 1.0,
		"golden_aura": false,
	}
	var now_ts: int = int(Time.get_unix_time_from_system())
	for item in get_equipped_items_list():
		if is_item_broken(item, now_ts):
			continue
		var cat_id: String = str(item.get("category", ""))
		var rarity: String = str(item.get("rarity", "C")).to_upper()
		var star_lv: int = clampi(int(item.get("star", 1)), 1, 5)
		var enh_lv: int = clampi(int(item.get("enhance", 0)), 0, 10)

		# Patch N: Enhance milestone perks (+5 -> +15% Crit DMG, +10 -> +25% Boss DMG)
		var enh_perks: Dictionary = ConfigManager.get_enhance_milestone_perks(enh_lv)
		passives["enhance_crit_dmg_bonus"] = float(passives["enhance_crit_dmg_bonus"]) + float(enh_perks.get("crit_dmg_bonus", 0.0))
		passives["enhance_boss_dmg_bonus"] = float(passives["enhance_boss_dmg_bonus"]) + float(enh_perks.get("boss_dmg_bonus", 0.0))

		if cat_id == "amulet" and rarity in ["S", "LEGEND", "MYTHIC"]:
			var base_blk: float = 0.15 if rarity == "S" else (0.22 if rarity == "LEGEND" else 0.30)
			if star_lv >= 5:
				base_blk = minf(base_blk * 2.0, 0.60)
			passives["invulnerable_block_chance"] = maxf(float(passives["invulnerable_block_chance"]), base_blk)

		var ptype: String = str(item.get("passive_type", "none"))
		var pval_eff: Variant = ConfigManager.get_effective_passive_value(ptype, item.get("passive_value", 0.0), star_lv)
		_accumulate_passive(passives, ptype, pval_eff)

		var extra_var: Variant = item.get("extra_passives", {})
		if extra_var is Dictionary:
			for ek in (extra_var as Dictionary).keys():
				var ek_s: String = str(ek)
				var ev_eff: Variant = ConfigManager.get_effective_passive_value(ek_s, (extra_var as Dictionary)[ek], star_lv)
				_accumulate_passive(passives, ek_s, ev_eff)
	return passives


func _accumulate_passive(passives: Dictionary, ptype: String, raw_val: Variant) -> void:
	match ptype:
		"cheat_death_once":
			if bool(raw_val) or float(raw_val) > 0.0:
				passives["cheat_death_once"] = true
		"boss_dmg_reduce":
			passives["boss_dmg_reduce"] = clampf(float(passives["boss_dmg_reduce"]) + float(raw_val), 0.0, 0.75)
		"reflect_dmg":
			passives["reflect_dmg"] = float(passives["reflect_dmg"]) + float(raw_val)
		"move_gauge_mult":
			passives["move_gauge_mult"] = maxf(float(passives["move_gauge_mult"]), float(raw_val))
		"wave_start_stun":
			passives["wave_start_stun"] = maxf(float(passives["wave_start_stun"]), float(raw_val))
		"aoe_every_n_hits":
			var n_hits: int = maxi(int(raw_val), 1)
			var cur_n: int = int(passives["aoe_every_n_hits"])
			passives["aoe_every_n_hits"] = n_hits if cur_n <= 0 else mini(cur_n, n_hits)
		"bounce_hit":
			passives["bounce_hit"] = maxi(int(passives["bounce_hit"]), int(raw_val))
		"bleed_dot":
			passives["bleed_dot"] = float(passives["bleed_dot"]) + float(raw_val)
		"crit_dmg_mult":
			passives["crit_dmg_mult"] = maxf(float(passives["crit_dmg_mult"]), float(raw_val))
		"crit_chance_bonus":
			passives["crit_chance_bonus"] = float(passives["crit_chance_bonus"]) + float(raw_val)
		"piercing_wave":
			passives["piercing_wave"] = maxf(float(passives["piercing_wave"]), float(raw_val))
		"rapid_barrage_zoom":
			passives["rapid_barrage_zoom"] = maxi(int(passives["rapid_barrage_zoom"]), int(raw_val))
		"accuracy_vs_fast":
			passives["accuracy_vs_fast"] = float(passives["accuracy_vs_fast"]) + float(raw_val)
		"steal_cd_reduce":
			passives["steal_cd_reduce"] = float(passives["steal_cd_reduce"]) + float(raw_val)
		"evade":
			passives["evade"] = clampf(float(passives["evade"]) + float(raw_val), 0.0, 0.65)
		"wave_walk_speed":
			passives["wave_walk_speed"] = float(passives["wave_walk_speed"]) + float(raw_val)
		"all_stats_pct":
			passives["all_stats_pct"] = float(passives["all_stats_pct"]) + float(raw_val)
		"double_sandal_max_spd":
			if bool(raw_val) or float(raw_val) > 0.0:
				passives["double_sandal_max_spd"] = true
		"stage_clear_vespa":
			if bool(raw_val) or float(raw_val) > 0.0:
				passives["stage_clear_vespa"] = true
		"team_aura_buff":
			passives["team_aura_buff"] = float(passives["team_aura_buff"]) + float(raw_val)
		"wave_entry_ram":
			passives["wave_entry_ram"] = maxf(float(passives["wave_entry_ram"]), float(raw_val))
		"sidekick_assist":
			passives["sidekick_assist"] = maxf(float(passives["sidekick_assist"]), float(raw_val))
		"turf_income_pct":
			passives["turf_income_pct"] = float(passives["turf_income_pct"]) + float(raw_val)
		"bodyguards":
			passives["bodyguards"] = maxi(int(passives["bodyguards"]), int(raw_val))
		"province_broadcast":
			if bool(raw_val):
				passives["province_broadcast"] = true
		"soi_war_drummer_buff":
			passives["soi_war_drummer_buff"] = float(passives["soi_war_drummer_buff"]) + float(raw_val)
		"anti_steal":
			passives["anti_steal"] = clampf(float(passives["anti_steal"]) + float(raw_val), 0.0, 0.75)
		"cash_mult":
			passives["cash_mult"] = float(passives["cash_mult"]) + float(raw_val)
		"auction_mult":
			passives["auction_mult"] = float(passives["auction_mult"]) + float(raw_val)
		"flirt_mult":
			passives["flirt_mult"] = maxf(float(passives["flirt_mult"]), float(raw_val))
		"golden_aura":
			if bool(raw_val):
				passives["golden_aura"] = true


func get_amulet_altar_bonus_pct() -> float:
	var codex_var: Variant = state.get("codex_unlocked", {})
	if not (codex_var is Dictionary):
		return 0.0
	var am_var: Variant = (codex_var as Dictionary).get("amulets", [])
	var count: int = (am_var as Array).size() if am_var is Array else 0
	return minf(float(count) * 0.01, 0.25)


func equip_item(item_uid: String, replace_category: String = "") -> Dictionary:
	var inv: Array = state.get("inventory", [])
	var found_item: Dictionary = {}
	for entry in inv:
		if entry is Dictionary and str((entry as Dictionary).get("uid", "")) == item_uid:
			found_item = (entry as Dictionary).duplicate(true)
			break

	if found_item.is_empty():
		return {"ok": false, "reason": "not_found"}

	var cat_id: String = ConfigManager.normalize_equipment_category(str(found_item.get("category", found_item.get("slot_id", ""))))
	if cat_id.is_empty():
		return {"ok": false, "reason": "invalid_category"}
	found_item["category"] = cat_id
	found_item["slot_id"] = cat_id

	var equip_dict: Dictionary = state.get("equipment", {})
	if equip_dict.has("charm"):
		if not (equip_dict.get("amulet", {}) is Dictionary) or (equip_dict.get("amulet", {}) as Dictionary).is_empty():
			equip_dict["amulet"] = equip_dict["charm"]
		equip_dict.erase("charm")

	var equipped_cats: Array[String] = get_equipped_categories()
	var max_slots: int = ConfigManager.get_max_equipped_slots()
	var already_in_cat: bool = equipped_cats.has(cat_id)

	if not already_in_cat and equipped_cats.size() >= max_slots:
		var norm_replace: String = ConfigManager.normalize_equipment_category(replace_category)
		if norm_replace.is_empty() or not equipped_cats.has(norm_replace):
			return {
				"ok": false,
				"reason": "slots_full",
				"max_slots": max_slots,
				"equipped_categories": equipped_cats,
				"item": found_item,
			}
		equip_dict[norm_replace] = {}

	equip_dict[cat_id] = found_item
	state["equipment"] = equip_dict
	recalculate_stats()
	save_game()
	EventBus.equipment_changed.emit(equip_dict)
	EventBus.post_auto_log("สวมใส่ [%s] %s (%s)" % [
		str(found_item.get("rarity", "C")),
		str(found_item.get("name_th", found_item.get("name", ""))),
		ConfigManager.get_equipment_category_name(cat_id),
	], "equipment")
	return {"ok": true, "slot_id": cat_id, "category": cat_id, "item": found_item}


func unequip_slot(slot_id: String) -> void:
	var norm_cat: String = ConfigManager.normalize_equipment_category(slot_id)
	var equip_dict: Dictionary = state.get("equipment", {})
	if not norm_cat.is_empty() and equip_dict.has(norm_cat):
		equip_dict[norm_cat] = {}
	elif equip_dict.has(slot_id):
		equip_dict[slot_id] = {}
	else:
		return
	state["equipment"] = equip_dict
	recalculate_stats()
	save_game()
	EventBus.equipment_changed.emit(equip_dict)


# --- Day 3: Soi Patrol, Steal-Only Drop (1%-10%), Cooldown, Stamina & Flash Hot-Time ---


func has_skill(skill_id: String) -> bool:
	var owned: Array = state.get("skills", [])
	return owned.has(skill_id)


func has_combo(combo_id: String) -> bool:
	var combos: Array = state.get("active_combos", [])
	return combos.has(combo_id)


func get_steal_stamina_refill_remaining() -> int:
	var stamina_cfg: Dictionary = ConfigManager.get_stamina_config()
	var steal_max: int = int(stamina_cfg.get("steal_max", 10))
	var refill_sec: int = maxi(int(stamina_cfg.get("steal_refill_sec", 180)), 1)
	var stamina_dict: Dictionary = state.get("stamina", {})
	var steal_cur: int = int(stamina_dict.get("steal_current", steal_max))
	if steal_cur >= steal_max:
		return 0
	var now_ts: int = int(Time.get_unix_time_from_system())
	var last_ts: int = int(stamina_dict.get("steal_last_ts", now_ts))
	var elapsed: int = maxi(now_ts - last_ts, 0)
	return maxi(refill_sec - (elapsed % refill_sec), 1)


func get_effective_steal_cooldown_sec() -> float:
	var base_effective: float = float(computed_stats.get("steal_cooldown_sec", 60.0))
	var hot_info: Dictionary = get_active_hot_time()
	if bool(hot_info.get("active", false)):
		var ev: Dictionary = hot_info.get("event", {})
		if ev.has("steal_cd_mult"):
			base_effective *= float(ev.get("steal_cd_mult", 1.0))
	return maxf(3.0, snappedf(base_effective, 0.1))


func get_steal_cooldown_remaining() -> float:
	var now_sec: float = Time.get_unix_time_from_system()
	var end_ts: float = float(state.get("steal_cooldown_end_ts", 0.0))
	return maxf(0.0, end_ts - now_sec)


func get_steal_item_drop_rate(stage_override: int = -1) -> float:
	var st: int = maxi(stage_override if stage_override > 0 else int(state.get("current_stage", 1)), 1)
	var bracket: Dictionary = ConfigManager.get_steal_stage_bracket(st)
	var min_drop: float = float(ConfigManager.get_constant("steal_item_drop_rate_min", 0.025))
	var max_drop: float = float(ConfigManager.get_constant("steal_item_drop_rate_max", 0.05))
	var raw_rate: float = float(bracket.get("full_item_rate", min_drop))
	return clampf(raw_rate, min_drop, max_drop)


func get_steal_success_chance(target_tier: int = 1) -> float:
	var base_rate: float = 0.56
	var dex_bonus: float = clampf(float(computed_stats.get("DEX", 0.0)) * 0.004, 0.0, 0.24)
	var stat_bonus: float = float(computed_stats.get("steal_success_pct", 0.0))
	var skill_bonus: float = 0.0
	if has_skill("sticky_finger"):
		skill_bonus += 0.10
	if has_skill("safe_breaker"):
		skill_bonus += 0.08
	var hot_bonus: float = 0.0
	var hot_info: Dictionary = get_active_hot_time()
	if bool(hot_info.get("active", false)):
		var ev: Dictionary = hot_info.get("event", {})
		hot_bonus += float(ev.get("steal_rate_bonus", 0.0))
	var player_tier: int = int(state.get("tier", 1))
	var tier_diff_penalty: float = maxf(0.0, float(target_tier - player_tier) * 0.06)
	return clampf(base_rate + dex_bonus + stat_bonus + skill_bonus + hot_bonus - tier_diff_penalty, 0.15, 0.92)


func buy_oliang_energy_drink() -> Dictionary:
	var cur_gems: int = int(state.get("gems", 0))
	if cur_gems < OLIANG_DRINK_GEM_COST:
		return {"ok": false, "reason": "not_enough_gems", "cost": OLIANG_DRINK_GEM_COST}

	add_gems(-OLIANG_DRINK_GEM_COST)
	var now_ts: int = int(Time.get_unix_time_from_system())
	var stamina_cfg: Dictionary = ConfigManager.get_stamina_config()
	var steal_max: int = int(stamina_cfg.get("steal_max", 10))
	var stamina_dict: Dictionary = state.get("stamina", {})
	stamina_dict["steal_current"] = steal_max
	stamina_dict["steal_last_ts"] = now_ts
	state["stamina"] = stamina_dict
	state["steal_cooldown_end_ts"] = 0.0
	save_game()
	_emit_stamina_sync()
	EventBus.post_auto_log(
		"ซดโอเลี้ยงชูกำลัง (-%d Gems)! รีเซ็ตคูลดาวน์ขโมย + เติมแต้มล้วงเต็ม %d/%d" % [OLIANG_DRINK_GEM_COST, steal_max, steal_max],
		"patrol"
	)
	return {"ok": true, "cost": OLIANG_DRINK_GEM_COST, "steal_current": steal_max}


func is_tutorial_first_steal_done() -> bool:
	return bool(state.get("tutorial_first_steal_done", false))


func mark_tutorial_first_steal_done() -> void:
	state["tutorial_first_steal_done"] = true
	save_game()


func create_first_steal_tutorial_weapon() -> Dictionary:
	var uid: String = "eq_weapon_ftue_%d_%d" % [Time.get_ticks_usec(), randi_range(100, 999)]
	var stats_dict: Dictionary = {"PWR": 8, "DEX": 3}
	return {
		"uid": uid,
		"item_id": "wp_taped_bat_2499",
		"id": "wp_taped_bat_2499",
		"catalog_id": "wp_taped_bat_2499",
		"category": "weapon",
		"slot_id": "weapon",
		"name": "ไม้เบสบอลพันเทป 2499",
		"name_th": "ไม้เบสบอลพันเทป 2499",
		"rarity": "B",
		"star": 1,
		"enhance": 0,
		"broken_until_ts": 0,
		"bound": false,
		"frame_style": "bronze_trim",
		"stats": stats_dict.duplicate(true),
		"mod": stats_dict,
		"passive_type": "none",
		"passive_value": 0.0,
		"passive_desc_th": "อาวุธเกรด B ตีหนักสะใจ +8 PWR",
		"extra_passives": {},
		"vfx_tag": "hit_wood",
		"icon_path": "res://assets/items/weapon/wp_barbed_bat.webp",
	}


func attempt_steal(target_data: Dictionary, timing_zone: String = "") -> Dictionary:
	var now_ts: int = int(Time.get_unix_time_from_system())
	_refill_stamina(now_ts)

	var is_first_steal_ftue: bool = not bool(state.get("tutorial_first_steal_done", false))

	var cd_rem: float = get_steal_cooldown_remaining()
	if not is_first_steal_ftue and cd_rem > 0.0:
		return {"ok": false, "reason": "on_cooldown", "cooldown_remaining": cd_rem}

	var stamina_dict: Dictionary = state.get("stamina", {})
	var steal_cur: int = int(stamina_dict.get("steal_current", 0))
	if not is_first_steal_ftue and steal_cur <= 0:
		return {"ok": false, "reason": "no_stamina", "refill_remaining": get_steal_stamina_refill_remaining()}

	var stamina_cfg: Dictionary = ConfigManager.get_stamina_config()
	var steal_max: int = int(stamina_cfg.get("steal_max", 10))
	if steal_cur >= steal_max:
		stamina_dict["steal_last_ts"] = now_ts
	if not is_first_steal_ftue:
		stamina_dict["steal_current"] = maxi(steal_cur - 1, 0)
	state["stamina"] = stamina_dict

	var eff_cd: float = get_effective_steal_cooldown_sec()
	if not is_first_steal_ftue:
		state["steal_cooldown_end_ts"] = Time.get_unix_time_from_system() + eff_cd

	var cur_stage: int = maxi(int(state.get("current_stage", 1)), 1)
	var stage_bracket: Dictionary = ConfigManager.get_steal_stage_bracket(cur_stage)
	var target_name: String = str(target_data.get("name", "ขาจรในซอย"))
	var target_type: String = str(target_data.get("type", "npc"))
	var target_tier: int = maxi(int(target_data.get("tier", 1)), 1)
	var target_role: String = str(target_data.get("role", ""))
	var base_success_chance: float = get_steal_success_chance(target_tier)
	var anti_steal_info: Dictionary = NetworkService.calculate_steal_chance(base_success_chance, target_data)
	var success_chance: float = 1.0 if is_first_steal_ftue else float(anti_steal_info.get("effective_chance", base_success_chance))
	var target_anti_steal_pct: float = float(anti_steal_info.get("anti_steal_pct", 0.0))
	var base_drop_rate: float = get_steal_item_drop_rate(cur_stage)
	var max_hard_cap: float = float(ConfigManager.get_constant("steal_item_drop_rate_max", 0.05))
	var clean_zone: String = timing_zone.strip_edges().to_lower()
	var drop_mult: float = 1.5 if clean_zone == "gold" else 1.0
	var drop_rate: float = 1.0 if is_first_steal_ftue else clampf(base_drop_rate * drop_mult, 0.025, max_hard_cap)
	var stats_dict: Dictionary = state.get("user_activity_stats", {})
	var player_name: String = str(state.get("player_name", "ไอ้หนุ่มซอย 1"))

	var result: Dictionary = {
		"ok": true,
		"success": false,
		"pure_miss": false,
		"miss_text": "",
		"manual_only": true,
		"stage": cur_stage,
		"stage_bracket": str(stage_bracket.get("label", "Stage 1-10")),
		"timing_zone": clean_zone,
		"counter_slapped": false,
		"gold_bonus_applied": clean_zone == "gold",
		"is_first_steal_tutorial": is_first_steal_ftue,
		"target_name": target_name,
		"target_type": target_type,
		"target_tier": target_tier,
		"success_chance": success_chance,
		"target_anti_steal_pct": target_anti_steal_pct,
		"base_drop_rate": base_drop_rate,
		"drop_rate": drop_rate,
		"cash_gained": 0,
		"fine_paid": 0,
		"shards_gained": {},
		"enhance_stones_gained": {},
		"dropped_item": {},
		"is_rare_celebration": false,
		"pending_counter": {},
		"steal_caught_total": int(stats_dict.get("steal_caught", 0)),
		"steal_consecutive": int(state.get("steal_consecutive_count", 0)),
		"wanted_triggered": false,
		"wanted_poster": {},
		"cooldown_sec": eff_cd,
	}

	# Stage 1: Check steal success (100% guaranteed on first-steal FTUE; Black/Red = Pure MISS zero drops)
	var effective_green_chance: float = clampf(success_chance + 0.30, 0.35, 0.98)
	result["effective_green_chance"] = effective_green_chance
	var did_succeed: bool = false
	if is_first_steal_ftue:
		did_succeed = true
	elif clean_zone == "black" or clean_zone == "red":
		did_succeed = false
	elif clean_zone == "gold":
		did_succeed = true
	elif clean_zone == "green":
		did_succeed = randf() < effective_green_chance
	else:
		did_succeed = randf() < success_chance

	if did_succeed:
		result["success"] = true
		var base_cash: int = randi_range(120, 260) * target_tier
		var dex_cash_mult: float = 1.0 + clampf(float(computed_stats.get("DEX", 0.0)) * 0.005, 0.0, 0.35)
		var zone_cash_mult: float = 1.5 if clean_zone == "gold" else 1.0
		var cash_loot: int = int(round(float(base_cash) * dex_cash_mult * zone_cash_mult))
		add_cash(cash_loot)
		result["cash_gained"] = cash_loot
		stats_dict["steal_success"] = int(stats_dict.get("steal_success", 0)) + 1
		state["user_activity_stats"] = stats_dict

		# Commercial Update: 100% Guaranteed Stage-Gated Item-Specific Shard Drop (1-3 Shards; Gold Sweet Spot = 2x Shards!)
		var shard_range_var: Variant = ConfigManager.get_constant("steal_shard_drop_range", [1, 3])
		var sh_min: int = int((shard_range_var as Array)[0]) if (shard_range_var is Array and (shard_range_var as Array).size() >= 1) else 1
		var sh_max: int = int((shard_range_var as Array)[1]) if (shard_range_var is Array and (shard_range_var as Array).size() >= 2) else 3
		var lck_drop_luck: float = clampf(float(computed_stats.get("drop_luck_bonus_pct", 0.0)), 0.0, 0.45)
		var base_shard_cnt: int = randi_range(maxi(sh_min, 1), maxi(sh_max, sh_min))
		if lck_drop_luck > 0.0 and randf() < lck_drop_luck:
			base_shard_cnt += 1
		var gold_shard_mult: int = maxi(int(ConfigManager.get_constant("steal_gold_shard_mult", 2)), 1) if clean_zone == "gold" else 1
		var shard_amt: int = base_shard_cnt * gold_shard_mult
		var shard_weights: Dictionary = stage_bracket.get("shard_weights", {"C": 1.0}) as Dictionary
		var shard_rarity: String = ConfigManager.roll_weighted(shard_weights)
		if shard_rarity.is_empty():
			shard_rarity = str(stage_bracket.get("primary_shard", "C"))
		var picked_shard_item: Dictionary = ConfigManager.pick_random_catalog_item_for_rarity(shard_rarity)
		var picked_item_id: String = str(picked_shard_item.get("id", ""))
		var picked_item_name: String = str(picked_shard_item.get("name_th", picked_item_id))
		var picked_item_icon: String = str(picked_shard_item.get("icon_path", ""))
		var picked_item_cat: String = str(picked_shard_item.get("category", "weapon"))
		var item_sh_total: int = 0
		var item_sh_req: int = ConfigManager.get_item_shard_required_count(shard_rarity)
		if not picked_item_id.is_empty():
			item_sh_total = add_item_shards(picked_item_id, shard_amt)
		add_shards(shard_rarity, shard_amt)
		result["shards_gained"] = {
			"type": shard_rarity,
			"amount": shard_amt,
			"base_amount": base_shard_cnt,
			"gold_mult": gold_shard_mult,
			"stage_bracket": str(stage_bracket.get("label", "Stage 1-10")),
			"item_id": picked_item_id,
			"item_name_th": picked_item_name,
			"item_icon_path": picked_item_icon,
			"item_category": picked_item_cat,
			"item_shards_total": item_sh_total,
			"item_shards_req": item_sh_req,
		}

		# Patch H/N: Pickpocket drops Enhance Stones (100% on Gold sweet spot, 50% + LCK luck on normal/green)
		var stone_drop_chance: float = clampf(0.50 + lck_drop_luck, 0.50, 0.95)
		var drop_stone_ok: bool = (clean_zone == "gold") or (randf() < stone_drop_chance)
		if drop_stone_ok:
			var stone_grade: String = shard_rarity
			var stone_amt: int = randi_range(1, 2) if clean_zone == "gold" else (2 if (lck_drop_luck > 0.0 and randf() < lck_drop_luck * 0.5) else 1)
			var stone_total: int = add_enhance_stones(stone_grade, stone_amt)
			result["enhance_stones_gained"] = {
				"grade": stone_grade,
				"amount": stone_amt,
				"total": stone_total,
				"icon_path": ConfigManager.get_enhance_stone_icon_path(stone_grade),
			}

		# Track consecutive steals -> 3 in a row posts a Wanted Poster via NetworkService!
		var streak: int = int(state.get("steal_consecutive_count", 0)) + 1
		state["steal_consecutive_count"] = streak
		result["steal_consecutive"] = streak
		if streak >= 3:
			state["steal_consecutive_count"] = 0
			var poster_payload: Dictionary = {
				"target_player_id": get_self_player_id(),
				"is_self_poster": true,
				"player_name": player_name,
				"soi_id": str(state.get("soi_id", "ซอย 1")),
				"tier": int(state.get("tier", 1)),
				"level": int(state.get("level", 1)),
				"gender": str(state.get("gender", "male")),
				"victim_name": target_name,
				"steal_streak": streak,
			}
			var wanted_res: Dictionary = NetworkService.post_wanted_poster(poster_payload)
			if bool(wanted_res.get("ok", false)):
				result["wanted_triggered"] = true
				result["wanted_poster"] = wanted_res.get("poster", {})

		# Stage 2: Manual Steal-Only Full-Item Drop roll (Stage-gated 2.5% - 5.0% hard cap; Gold boosts roll up to 5.0% cap)
		var dropped_item: Dictionary = {}
		if is_first_steal_ftue:
			state["tutorial_first_steal_done"] = true
			dropped_item = create_first_steal_tutorial_weapon()
			add_item_to_inventory(dropped_item)
			result["dropped_item"] = dropped_item
			EventBus.post_auto_log(
				"ล้วงครั้งแรกปังมาก! %s ฉก [%s] %s (+8 PWR) + %d เศษ %s Shard จาก %s!" % [
					player_name,
					str(dropped_item.get("rarity", "B")),
					str(dropped_item.get("name", "")),
					shard_amt,
					shard_rarity,
					target_name,
				],
				"steal"
			)
		elif randf() < drop_rate:
			var pref_slot: String = "amulet" if (clean_zone == "gold" and randf() < 0.45) else ""
			var item_weights: Dictionary = stage_bracket.get("full_item_weights", {"C": 0.7, "B": 0.3}) as Dictionary
			var rolled_item_rarity: String = ConfigManager.roll_weighted(item_weights)
			dropped_item = ConfigManager.generate_random_equipment_item(pref_slot, rolled_item_rarity)
			if not dropped_item.is_empty():
				add_item_to_inventory(dropped_item)
				result["dropped_item"] = dropped_item
				var rarity_str: String = str(dropped_item.get("rarity", "C")).to_upper()
				if RARE_DROP_RARITIES.has(rarity_str):
					result["is_rare_celebration"] = true
					EventBus.post_auto_log(
						"แตกแตนทั้งซอย! %s ล้วงได้ [%s] %s + %d %s Shards จาก %s!"% [
							player_name,
							rarity_str,
							str(dropped_item.get("name", "")),
							shard_amt,
							shard_rarity,
							target_name,
						],
						"rare_drop"
					)
				else:
					EventBus.post_auto_log(
						"%s ล้วงกระเป๋า %s ได้ +%d Cash + %d %s Shards และหยิบ [%s] %s"% [
							player_name,
							target_name,
							cash_loot,
							shard_amt,
							shard_rarity,
							rarity_str,
							str(dropped_item.get("name", "")),
						],
						"steal"
					)

		# NPC = instant resolution, Real Player = pending_counter 3-5 minutes
		if target_type == "player":
			var max_window: int = ConfigManager.get_counter_steal_window_sec()
			var window_sec: int = randi_range(180, maxi(max_window, 180))
			var rec_id: String = "pc_%d_%d" % [now_ts, randi_range(100, 999)]
			var counter_record: Dictionary = {
				"id": rec_id,
				"status": "pending_counter",
				"target_name": target_name,
				"target_tier": target_tier,
				"cash_stolen": cash_loot,
				"created_ts": now_ts,
				"expires_ts": now_ts + window_sec,
				"window_sec": window_sec,
			}
			var counters: Array = state.get("pending_counters", [])
			counters.push_front(counter_record)
			if counters.size() > 10:
				counters.resize(10)
			state["pending_counters"] = counters
			result["pending_counter"] = counter_record
			EventBus.pending_counter_created.emit(counter_record)
			if dropped_item.is_empty():
				var hide_name: bool = has_combo("silent_thief") and randf() < 0.35
				var actor_txt: String = "มือดีนิรนาม" if hide_name else player_name
				EventBus.post_auto_log(
					"%s แอบล้วง %s (ผู้เล่น T%d) ได้ +%d Cash + %d %s Shards — รอลุ้นจับคาหนังคาเขา %d นาที!"% [
						actor_txt,
						target_name,
						target_tier,
						cash_loot,
						shard_amt,
						shard_rarity,
						int(round(float(window_sec) / 60.0)),
					],
					"steal"
				)
		else:
			if dropped_item.is_empty():
				var role_suffix: String = " (%s)" % target_role if not target_role.is_empty() else ""
				var gold_suffix: String = " [จังหวะทอง Shards x2!]" if clean_zone == "gold" else ""
				EventBus.post_auto_log(
					"%s ล้วง %s%s สำเร็จ! รับ +%d Cash + %d %s Shards%s"% [player_name, target_name, role_suffix, cash_loot, shard_amt, shard_rarity, gold_suffix],
					"steal"
				)
	else:
		# Failed steal -> NEVER drops item, shards, or enhance stones; resets consecutive streak
		state["steal_consecutive_count"] = 0
		result["steal_consecutive"] = 0
		if clean_zone == "black":
			result["pure_miss"] = true
			result["miss_text"] = "วืด! ไม่ได้ของเลย"
			result["fine_paid"] = 0
			EventBus.post_auto_log(
				"วืด! ไม่ได้ของเลย — %s ล้วงพลาดโซนดำใส่ %s (เสีย 1 แต้มล้วง)" % [player_name, target_name],
				"steal"
			)
		else:
			result["counter_slapped"] = (clean_zone == "red")
			var caught_count: int = int(stats_dict.get("steal_caught", 0)) + 1
			stats_dict["steal_caught"] = caught_count
			state["user_activity_stats"] = stats_dict
			result["steal_caught_total"] = caught_count

			var fine: int = 50 * target_tier
			var hot_info: Dictionary = get_active_hot_time()
			if bool(hot_info.get("active", false)) and bool((hot_info.get("event", {}) as Dictionary).get("no_loss_penalty", false)):
				fine = 0
			elif str(state.get("occupation_id", "")) == "unlucky_thief" or has_combo("shadow_thief"):
				fine = int(round(float(fine) * 0.5))
			if fine > 0:
				add_cash(-fine)
			result["fine_paid"] = fine

			var slap_txt: String = " โดนตบสวนหน้าหัน!" if clean_zone == "red" else ""
			EventBus.post_auto_log(
				"ประจานกลางซอย! %s แอบล้วงกระเป๋า %s แต่พลาดโดนจับคาหนังคาเขา!%s เสียค่าปรับ %d Cash (โดนจับสะสม %d ครั้ง)" % [
					player_name,
					target_name,
					slap_txt,
					fine,
					caught_count,
				],
				"shame"
			)

	progress_daily_quest("dq_steal", 1)
	save_game()
	_emit_stamina_sync()
	EventBus.steal_completed.emit(result)
	return result


func get_active_pending_counters() -> Array:
	var now_ts: int = int(Time.get_unix_time_from_system())
	_prune_pending_counters(now_ts)
	var counters: Array = state.get("pending_counters", [])
	return counters.duplicate(true)


func _prune_pending_counters(now_ts: int) -> void:
	var counters: Array = state.get("pending_counters", [])
	if counters.is_empty():
		return
	var active_only: Array = []
	var changed: bool = false
	for entry in counters:
		if entry is Dictionary:
			var rec: Dictionary = entry
			if str(rec.get("status", "")) == "pending_counter" and int(rec.get("expires_ts", 0)) > now_ts:
				active_only.append(rec)
			else:
				changed = true
	if changed:
		state["pending_counters"] = active_only


func simulate_counter_caught_alert(record_id: String = "") -> Dictionary:
	var counters: Array = get_active_pending_counters()
	if counters.is_empty():
		return {"ok": false, "reason": "no_pending_counter"}

	var chosen: Dictionary = counters[0]
	if not record_id.is_empty():
		for entry in counters:
			if entry is Dictionary and str((entry as Dictionary).get("id", "")) == record_id:
				chosen = entry as Dictionary
				break

	var target_name: String = str(chosen.get("target_name", "นักเลงร่วมซอย"))
	var cash_stolen: int = int(chosen.get("cash_stolen", 150))
	var msg: String = "จับคาหนังคาเขา! %s รู้ตัวแล้วว่าโดนล้วงไป %d Cash — กำลังวิ่งไล่กวดเอาคืน!"% [target_name, cash_stolen]
	EventBus.post_auto_log(msg, "counter_alert")
	return {"ok": true, "message": msg, "record": chosen}


func get_active_hot_time() -> Dictionary:
	var now_ts: int = int(Time.get_unix_time_from_system())
	var hot_state: Dictionary = state.get("flash_hot_time", {})
	var active_id: String = str(hot_state.get("active_id", ""))
	var end_ts: int = int(hot_state.get("end_ts", 0))
	if active_id.is_empty() or end_ts <= now_ts:
		return {"active": false, "event": {}, "remaining_sec": 0.0}

	var events: Array = ConfigManager.get_flash_hot_time_events()
	for entry in events:
		if entry is Dictionary and str((entry as Dictionary).get("id", "")) == active_id:
			return {
				"active": true,
				"event": (entry as Dictionary).duplicate(true),
				"remaining_sec": float(end_ts - now_ts),
			}
	return {"active": false, "event": {}, "remaining_sec": 0.0}


func _tick_flash_hot_time(now_ts: int) -> void:
	var hot_state: Dictionary = state.get("flash_hot_time", {})
	var active_id: String = str(hot_state.get("active_id", ""))
	var end_ts: int = int(hot_state.get("end_ts", 0))
	if not active_id.is_empty() and end_ts <= now_ts:
		state["flash_hot_time"] = {"active_id": "", "end_ts": 0}
		EventBus.flash_hot_time_changed.emit({}, 0.0)
		EventBus.post_auto_log("หมดเวลา Flash Hot-Time แล้ว ซอยกลับสู่ความสงบชั่วคราว", "hot_time")


func activate_hot_time(event_id: String = "") -> Dictionary:
	var events: Array = ConfigManager.get_flash_hot_time_events()
	if event_id == "off" or event_id == "none" or events.is_empty():
		state["flash_hot_time"] = {"active_id": "", "end_ts": 0}
		save_game()
		EventBus.flash_hot_time_changed.emit({}, 0.0)
		return {"active": false, "event": {}, "remaining_sec": 0.0}

	var chosen_ev: Dictionary = {}
	if event_id.is_empty():
		var rand_entry: Variant = events[randi() % events.size()]
		if rand_entry is Dictionary:
			chosen_ev = rand_entry as Dictionary
	else:
		for entry in events:
			if entry is Dictionary and str((entry as Dictionary).get("id", "")) == event_id:
				chosen_ev = entry as Dictionary
				break
	if chosen_ev.is_empty():
		return {"active": false, "event": {}, "remaining_sec": 0.0}

	var hot_cfg: Dictionary = ConfigManager.get_flash_hot_time_config()
	var duration_sec: int = maxi(int(hot_cfg.get("duration_sec", 900)), 60)
	var now_ts: int = int(Time.get_unix_time_from_system())
	state["flash_hot_time"] = {
		"active_id": str(chosen_ev.get("id", "")),
		"end_ts": now_ts + duration_sec,
	}
	save_game()
	EventBus.flash_hot_time_changed.emit(chosen_ev, float(duration_sec))
	EventBus.post_auto_log(
		"Flash Hot-Time (15 นาที): %s เริ่มแล้ว!"% str(chosen_ev.get("name", "")),
		"hot_time"
	)
	return {"active": true, "event": chosen_ev, "remaining_sec": float(duration_sec)}


func cycle_debug_hot_time() -> Dictionary:
	var events: Array = ConfigManager.get_flash_hot_time_events()
	if events.is_empty():
		return activate_hot_time("off")
	var cur: Dictionary = get_active_hot_time()
	if not bool(cur.get("active", false)):
		var first_ev: Dictionary = events[0]
		return activate_hot_time(str(first_ev.get("id", "")))
	var cur_id: String = str((cur.get("event", {}) as Dictionary).get("id", ""))
	for i in range(events.size()):
		if events[i] is Dictionary and str((events[i] as Dictionary).get("id", "")) == cur_id:
			if i + 1 < events.size():
				var next_ev: Dictionary = events[i + 1]
				return activate_hot_time(str(next_ev.get("id", "")))
			return activate_hot_time("off")
	return activate_hot_time("off")


func claim_patrol_passive_reward() -> Dictionary:
	var tier_num: int = maxi(int(state.get("tier", 1)), 1)
	var base_cash: int = 12 + (tier_num * 8)
	var idle_bonus: float = 1.12 if has_skill("tribute_pro") else 1.0
	var final_cash: int = int(round(float(base_cash) * idle_bonus))
	add_cash(final_cash)
	return {"cash": final_cash, "active_exp_mult": float(computed_stats.get("active_exp_mult", 1.5))}


func claim_active_cash_popup(event_title: String) -> Dictionary:
	var tier_num: int = maxi(int(state.get("tier", 1)), 1)
	var base_cash: int = randi_range(180, 340) * tier_num
	var mult: float = 1.0 + float(computed_stats.get("popup_cash_pct", 0.0))
	if has_skill("sweet_talk"):
		mult += 0.18
	if has_combo("soi_tycoon"):
		mult *= 1.5
	var hot_info: Dictionary = get_active_hot_time()
	if bool(hot_info.get("active", false)):
		var ev: Dictionary = hot_info.get("event", {})
		if ev.has("popup_cash_mult"):
			mult *= float(ev.get("popup_cash_mult", 1.0))

	var final_cash: int = int(round(float(base_cash) * mult))
	var bonus_exp: float = 45.0 * float(computed_stats.get("active_exp_mult", 1.5))
	add_cash(final_cash)
	state["active_exp"] = float(state.get("active_exp", 0.0)) + bonus_exp
	EventBus.exp_changed.emit(float(state["active_exp"]), tier_num)
	EventBus.post_auto_log(
		"เก็บเงินด่วน [%s] รับ +%d Cash และ +%.0f Active EXP!"% [event_title, final_cash, bonus_exp],
		"cash_popup"
	)
	return {"cash": final_cash, "exp": bonus_exp, "title": event_title}


# --- Day 4: 10 Cooldown Activities (Wave 1-3), Free Envelope, Soi Roll Call, Occupations & Secret Jobs ---


func get_active_activity_wave() -> int:
	return clampi(int(state.get("active_activity_wave", 1)), 1, 3)


func set_active_activity_wave(wave: int) -> void:
	state["active_activity_wave"] = clampi(wave, 1, 3)
	save_game()


func get_activity_stat(stat_key: String) -> int:
	var stats_dict: Dictionary = state.get("user_activity_stats", {})
	return int(stats_dict.get(stat_key, 0))


func increment_activity_stat(stat_key: String, delta: int = 1) -> int:
	if stat_key.is_empty():
		return 0
	var stats_dict: Dictionary = state.get("user_activity_stats", {})
	var next_val: int = maxi(int(stats_dict.get(stat_key, 0)) + delta, 0)
	stats_dict[stat_key] = next_val
	state["user_activity_stats"] = stats_dict
	_check_newly_eligible_secret_occupations()
	return next_val


func get_effective_activity_cooldown_sec(activity_data: Dictionary) -> float:
	var base_cd: float = maxf(float(activity_data.get("cooldown_sec", 600.0)), 10.0)
	if str(state.get("occupation_id", "")) == "legend_crasher":
		base_cd *= 0.90
	return maxf(10.0, snappedf(base_cd, 1.0))


func get_activity_cooldown_remaining(activity_id: String) -> float:
	var cd_map: Dictionary = state.get("activity_cooldowns", {})
	var end_ts: float = float(cd_map.get(activity_id, 0.0))
	return maxf(0.0, end_ts - Time.get_unix_time_from_system())


func is_activity_ready(activity_id: String) -> bool:
	return get_activity_cooldown_remaining(activity_id) <= 0.0


func reset_all_activity_cooldowns() -> void:
	state["activity_cooldowns"] = {}
	state["free_envelope_last_ts"] = 0
	save_game()


func execute_activity(activity_id: String, ignore_cooldown: bool = false, bonus_mult: float = 1.0) -> Dictionary:
	var act_data: Dictionary = ConfigManager.get_activity_data(activity_id)
	if act_data.is_empty():
		return {"ok": false, "reason": "unknown_activity", "activity_id": activity_id}

	if not ignore_cooldown:
		var rem_cd: float = get_activity_cooldown_remaining(activity_id)
		if rem_cd > 0.0:
			return {"ok": false, "reason": "on_cooldown", "cooldown_remaining": rem_cd, "activity_id": activity_id}

	var now_sec: float = Time.get_unix_time_from_system()
	var eff_cd: float = get_effective_activity_cooldown_sec(act_data)
	var cd_map: Dictionary = state.get("activity_cooldowns", {})
	cd_map[activity_id] = now_sec + eff_cd
	state["activity_cooldowns"] = cd_map

	var act_name: String = str(act_data.get("name", activity_id))
	var stat_key: String = str(act_data.get("stat_key", ""))
	var tier_num: int = maxi(int(state.get("tier", 1)), 1)
	var player_name: String = str(state.get("player_name", "ไอ้หนุ่มซอย 1"))
	var clamped_bonus: float = clampf(bonus_mult, 1.0, 1.3)
	var reward_mult: float = (1.25 if str(state.get("occupation_id", "")) == "golden_herbalist" else 1.0) * clamped_bonus

	var outcome_success: bool = true
	var cash_delta: int = 0
	var gems_delta: int = 0
	var exp_delta: float = 0.0
	var shards_delta: int = 0
	var stat_updated_key: String = ""
	var stat_updated_val: int = 0
	var log_category: String = "activity"
	var summary_text: String = ""

	match activity_id:
		"sell_herbs":
			stat_updated_key = stat_key
			stat_updated_val = increment_activity_stat(stat_key, 1)
			if randf() < 0.80:
				cash_delta = int(round(float(randi_range(160, 320) * tier_num) * reward_mult))
				exp_delta = round(90.0 * reward_mult)
				summary_text = "%s เร่ขายสมุนไพรผีบอกขายดีเทน้ำเทท่า! รับ +%d Cash, +%.0f EXP"% [player_name, cash_delta, exp_delta]
			else:
				outcome_success = false
				cash_delta = int(round(float(60 * tier_num) * reward_mult))
				exp_delta = 40.0
				summary_text = "%s ขายยาผีบอกแต่รสขมปี๋โดนลูกค้าบ่นยับ! ได้ค่าน้ำชามา +%d Cash"% [player_name, cash_delta]
		"flirt_soi":
			if randf() < 0.55:
				stat_updated_key = "flirt_success"
				stat_updated_val = increment_activity_stat("flirt_success", 1)
				cash_delta = int(round(float(randi_range(120, 240) * tier_num) * reward_mult))
				exp_delta = round(120.0 * reward_mult)
				_set_active_buff("def_buff", 1800, "DEF +15% & ค่าตัวบิดดิ้งพุ่ง")
				summary_text = "%s หยอดมุกจีบติดกลางซอย! ค่าตัวพุ่ง + ได้บัฟ DEF (%d ครั้ง)"% [player_name, stat_updated_val]
			else:
				outcome_success = false
				stat_updated_key = "flirt_caught"
				stat_updated_val = increment_activity_stat("flirt_caught", 1)
				log_category = "drama"
				summary_text = "ดราม่าลั่นซอย! %s โดนจับได้คาหนังคาเขาว่าจีบซ้อน โดนสาดน้ำไล่! (โดนจับ %d ครั้ง)"% [player_name, stat_updated_val]
		"hilo_market":
			var base_bet: int = maxi(150 * tier_num, mini(floori(float(state.get("cash", 0)) / 5.0), 1000 * tier_num))
			var win_chance: float = 0.42
			if str(state.get("occupation_id", "")) == "broke_gambler":
				win_chance += 0.20
			if randf() < win_chance:
				var mult: float = snappedf(randf_range(1.5, 3.0), 0.1)
				cash_delta = int(round(float(base_bet) * mult * reward_mult))
				exp_delta = round(100.0 * reward_mult)
				log_category = "gamble"
				summary_text = "%s แทงไฮโลหลังตลาดเข้าเต็มๆ x%.1f! กวาดกำไร +%d Cash"% [player_name, mult, cash_delta]
			else:
				outcome_success = false
				stat_updated_key = "gamble_loss"
				stat_updated_val = increment_activity_stat("gamble_loss", 1)
				var actual_loss: int = mini(int(state.get("cash", 0)), base_bet)
				if str(state.get("occupation_id", "")) == "broke_gambler":
					actual_loss = int(round(float(actual_loss) * 0.80))
				cash_delta = -actual_loss
				log_category = "drama"
				summary_text = "%s แทงไฮโลหลังตลาดกินเรียบ! เสีย %d Cash (แพ้สะสม %d ครั้ง)"% [player_name, actual_loss, stat_updated_val]
		"rob_shop":
			stat_updated_key = stat_key
			stat_updated_val = increment_activity_stat(stat_key, 1)
			if randf() < 0.65:
				cash_delta = int(round(float(randi_range(650, 1300) * tier_num) * reward_mult))
				shards_delta = randi_range(1, 2)
				exp_delta = round(260.0 * reward_mult)
				log_category = "heist"
				summary_text = "%s งัดตู้เซฟเจ๊ใหญ่สำเร็จ! กวาด +%d Cash + เศษตั๋วรีโรล +%d"% [player_name, cash_delta, shards_delta]
			else:
				outcome_success = false
				var fine: int = mini(int(state.get("cash", 0)), 180 * tier_num)
				cash_delta = -fine
				log_category = "drama"
				summary_text = "เจ๊ใหญ่ถืออีโต้วิ่งไล่! %s ปล้นพลาดเผ่นป่าราบ เสียค่าทำขวัญ %d Cash"% [player_name, fine]
		"ambush_soi":
			stat_updated_key = stat_key
			stat_updated_val = increment_activity_stat(stat_key, 1)
			if randf() < 0.70:
				cash_delta = int(round(float(randi_range(260, 480) * tier_num) * reward_mult))
				exp_delta = round(140.0 * reward_mult)
				_set_active_buff("aura_buff", 1800, "AURA +15% บารมีปากซอย")
				summary_text = "%s ดักเก็บส่วยหน้าปากซอยสำเร็จ! รับ +%d Cash + บัฟ AURA"% [player_name, cash_delta]
			else:
				outcome_success = false
				exp_delta = 50.0
				log_category = "drama"
				summary_text = "%s ดักผิดคนเจอขาใหญ่ซอยข้างๆ สวนกลับจนต้องวิ่งหนี!"% player_name
		"scout_soi":
			stat_updated_key = stat_key
			stat_updated_val = increment_activity_stat(stat_key, 1)
			if randf() < 0.75:
				exp_delta = round(220.0 * reward_mult)
				_set_active_buff("steal_and_drop_buff", 3600, "บัฟสอดแนม: ล้วงแม่นและดรอปดีขึ้น")
				summary_text = "%s แอบซุ่มดูลาดเลาซอยอื่นสำเร็จ! ได้บัฟล้วงกระเป๋า +%.0f EXP"% [player_name, exp_delta]
			else:
				outcome_success = false
				exp_delta = 60.0
				log_category = "drama"
				summary_text = "%s แอบซุ่มแต่หมาในซอยเห่าลั่น! เผ่นกลับแทบไม่ทัน"% player_name
		"vespa_ride":
			if randf() < 0.60:
				exp_delta = round(420.0 * reward_mult)
				cash_delta = int(round(float(randi_range(200, 360) * tier_num) * reward_mult))
				_set_active_buff("steal_cd_buff", 3600, "บัฟแว้นพระนคร: ลดคูลดาวน์ขโมย")
				summary_text = "%s บิดเวสป้าแว้นรอบพระนครเท่จัด! รับ +%.0f EXP, +%d Cash"% [player_name, exp_delta, cash_delta]
			else:
				outcome_success = false
				stat_updated_key = "vespa_crash"
				stat_updated_val = increment_activity_stat("vespa_crash", 1)
				var repair: int = mini(int(state.get("cash", 0)), 120 * tier_num)
				cash_delta = -repair
				exp_delta = 100.0
				log_category = "drama"
				summary_text = "แหกโค้ง! %s แว้นเวสป้ารถพังลงข้างทาง เสียค่าซ่อม %d Cash (แหกโค้ง %d ครั้ง)"% [player_name, repair, stat_updated_val]
		"secret_delivery":
			stat_updated_key = stat_key
			stat_updated_val = increment_activity_stat(stat_key, 1)
			if randf() < 0.75:
				if randf() < 0.55:
					gems_delta = randi_range(8, 18)
					summary_text = "%s ส่งของลับท้ายตลาดถึงมือเจ้าพ่อ! รับ +%d Gems"% [player_name, gems_delta]
				else:
					shards_delta = randi_range(2, 4)
					cash_delta = int(round(float(300 * tier_num) * reward_mult))
					summary_text = "%s ส่งของลับท้ายตลาดสำเร็จ! รับเศษตั๋วรีโรล +%d และ +%d Cash"% [player_name, shards_delta, cash_delta]
				exp_delta = round(240.0 * reward_mult)
			else:
				outcome_success = false
				cash_delta = int(round(float(100 * tier_num) * reward_mult))
				log_category = "drama"
				summary_text = "%s เกือบเจอด่านตรวจท้ายตลาด ต้องรีบโยนห่อหนี ได้ค่าเหนื่อย +%d Cash"% [player_name, cash_delta]
		"temple_boxing":
			stat_updated_key = stat_key
			stat_updated_val = increment_activity_stat(stat_key, 1)
			if randf() < 0.65:
				cash_delta = int(round(float(randi_range(1200, 2400) * tier_num) * reward_mult))
				exp_delta = round(500.0 * reward_mult)
				_grant_title("แชมป์เวทีงานวัด 2499")
				log_category = "boxing"
				summary_text = "น็อกเอาต์! %s ชนะมวยงานวัด รับเงินรางวัล +%d Cash + ฉายา [แชมป์เวทีงานวัด 2499]!"% [player_name, cash_delta]
			else:
				outcome_success = false
				cash_delta = int(round(float(250 * tier_num) * reward_mult))
				exp_delta = 180.0
				log_category = "drama"
				summary_text = "%s โดนหมัดฮุกหลับกลางเวทีมวยงานวัด! รับค่าตัวปลอบใจ +%d Cash"% [player_name, cash_delta]
		"treat_soi":
			stat_updated_key = stat_key
			stat_updated_val = increment_activity_stat(stat_key, 1)
			exp_delta = round(450.0 * reward_mult)
			gems_delta = 5
			_set_active_buff("soi_100_buff_1h", 3600, "บัฟเลี้ยงโต๊ะจีน: พลังซอย 100 คนพุ่ง 1 ชม.")
			log_category = "soi_feast"
			summary_text = "ใจป๋าตัวจริง! %s เลี้ยงโอเลี้ยงโต๊ะจีนหน้าซอยครบ 100 คน! เปิดบัฟซอย 1 ชม. (เลี้ยงสะสม %d ครั้ง)"% [player_name, stat_updated_val]
		_:
			cash_delta = int(round(float(150 * tier_num) * reward_mult))
			exp_delta = 100.0
			summary_text = "ทำกิจกรรม %s สำเร็จ! รับ +%d Cash" % [act_name, cash_delta]

	if cash_delta != 0:
		add_cash(cash_delta)
	if gems_delta != 0:
		add_gems(gems_delta)
	if exp_delta > 0.0:
		state["active_exp"] = float(state.get("active_exp", 0.0)) + exp_delta
		EventBus.exp_changed.emit(float(state["active_exp"]), tier_num)
	if shards_delta > 0:
		state["reroll_ticket_shards"] = int(state.get("reroll_ticket_shards", 0)) + shards_delta

	save_game()
	EventBus.post_auto_log(summary_text, log_category)

	var result: Dictionary = {
		"ok": true,
		"activity_id": activity_id,
		"activity_name": act_name,
		"success": outcome_success,
		"bonus_mult": clamped_bonus,
		"cash_delta": cash_delta,
		"gems_delta": gems_delta,
		"exp_delta": exp_delta,
		"shards_delta": shards_delta,
		"stat_key": stat_updated_key,
		"stat_value": stat_updated_val,
		"cooldown_sec": eff_cd,
		"summary": summary_text,
	}
	EventBus.activity_completed.emit(result)
	return result


func _set_active_buff(buff_id: String, duration_sec: int, label: String) -> void:
	var buffs: Dictionary = state.get("active_buffs", {})
	buffs[buff_id] = {
		"label": label,
		"expires_ts": int(Time.get_unix_time_from_system()) + duration_sec,
	}
	state["active_buffs"] = buffs


func _grant_title(title_name: String) -> void:
	var titles: Array = state.get("titles", [])
	if not titles.has(title_name):
		titles.append(title_name)
		state["titles"] = titles


func get_free_envelope_cooldown_remaining() -> float:
	var interval: float = float(ConfigManager.get_free_envelope_interval_sec())
	var last_ts: float = float(state.get("free_envelope_last_ts", 0))
	if last_ts <= 0.0:
		return 0.0
	var elapsed: float = Time.get_unix_time_from_system() - last_ts
	return maxf(0.0, interval - elapsed)


func is_free_envelope_ready() -> bool:
	return get_free_envelope_cooldown_remaining() <= 0.0


func claim_free_envelope() -> Dictionary:
	var rem: float = get_free_envelope_cooldown_remaining()
	if rem > 0.0:
		return {"ok": false, "reason": "on_cooldown", "cooldown_remaining": rem}

	var tier_num: int = maxi(int(state.get("tier", 1)), 1)
	var cash_gain: int = randi_range(300, 600) * tier_num
	var gems_gain: int = randi_range(5, 15)
	state["free_envelope_last_ts"] = int(Time.get_unix_time_from_system())
	add_cash(cash_gain)
	add_gems(gems_gain)
	save_game()

	var player_name: String = str(state.get("player_name", "ไอ้หนุ่มซอย 1"))
	var msg: String = "%s เปิดซองขาวฟรีทุก 4 ชม.! รับ +%d Cash และ +%d Gems"% [player_name, cash_gain, gems_gain]
	EventBus.post_auto_log(msg, "envelope")
	var reward: Dictionary = {"ok": true, "cash": cash_gain, "gems": gems_gain, "message": msg}
	EventBus.free_envelope_claimed.emit(reward)
	return reward


func can_claim_soi_roll_call() -> bool:
	var today: String = Time.get_date_string_from_system()
	return str(state.get("soi_roll_call_last_day", "")) != today


func claim_soi_roll_call() -> Dictionary:
	var today: String = Time.get_date_string_from_system()
	if str(state.get("soi_roll_call_last_day", "")) == today:
		return {"ok": false, "reason": "already_claimed_today"}

	var tier_num: int = maxi(int(state.get("tier", 1)), 1)
	var streak: int = int(state.get("soi_roll_call_streak", 0)) + 1
	var total_cnt: int = int(state.get("soi_roll_call_count", 0)) + 1
	var cash_gain: int = (250 + mini(streak, 7) * 50) * tier_num
	var gems_gain: int = 10
	var exp_gain: float = 180.0

	state["soi_roll_call_last_day"] = today
	state["soi_roll_call_streak"] = streak
	state["soi_roll_call_count"] = total_cnt
	add_cash(cash_gain)
	add_gems(gems_gain)
	state["active_exp"] = float(state.get("active_exp", 0.0)) + exp_gain
	EventBus.exp_changed.emit(float(state["active_exp"]), tier_num)
	save_game()

	var player_name: String = str(state.get("player_name", "ไอ้หนุ่มซอย 1"))
	var soi_name: String = str(state.get("soi_id", "ซอย 1"))
	var msg: String = "%s ลงชื่อคุม%sเรียบร้อย! (ต่อเนื่อง %d วัน) รับ +%d Cash, +%d Gems"% [
		player_name,
		soi_name,
		streak,
		cash_gain,
		gems_gain,
	]
	EventBus.post_auto_log(msg, "roll_call")
	var reward: Dictionary = {
		"ok": true,
		"cash": cash_gain,
		"gems": gems_gain,
		"exp": exp_gain,
		"streak": streak,
		"message": msg,
	}
	EventBus.soi_roll_call_claimed.emit(reward)
	return reward


func is_secret_occupation_eligible(secret_occ: Dictionary) -> bool:
	var cur_gender: String = str(state.get("gender", "male")).strip_edges().to_lower()
	if not ConfigManager.is_occupation_allowed_for_gender(secret_occ, cur_gender):
		return false
	var cond_var: Variant = secret_occ.get("condition", {})
	if not (cond_var is Dictionary) or (cond_var as Dictionary).is_empty():
		return false
	var cond_dict: Dictionary = cond_var
	var stats_dict: Dictionary = state.get("user_activity_stats", {})
	for req_key in cond_dict.keys():
		var cur_val: int = int(stats_dict.get(str(req_key), 0))
		var req_val: int = int(cond_dict[req_key])
		if cur_val < req_val:
			return false
	return true


func get_eligible_secret_occupations() -> Array:
	var eligible: Array = []
	for entry in ConfigManager.get_all_secret_occupations():
		if entry is Dictionary and is_secret_occupation_eligible(entry as Dictionary):
			eligible.append(entry as Dictionary)
	return eligible


func _check_newly_eligible_secret_occupations() -> Array:
	var newly_unlocked: Array = []
	var unlocked_ids: Array = state.get("unlocked_secret_occupations", [])
	var cur_tier: int = int(state.get("tier", 1))
	for entry in get_eligible_secret_occupations():
		var sec_dict: Dictionary = entry
		var sec_id: String = str(sec_dict.get("id", ""))
		if not sec_id.is_empty() and not unlocked_ids.has(sec_id):
			unlocked_ids.append(sec_id)
			newly_unlocked.append(sec_dict)
			var sec_name: String = ConfigManager.get_occupation_display_name(sec_dict, cur_tier, true)
			EventBus.post_auto_log(
				"ปลดล็อกเงื่อนไขอาชีพลับเข้าถังสุ่มแล้ว! รีบไปรีโรลอาชีพเพื่อลุ้น [%s]"% sec_name,
				"secret_hint"
			)
	state["unlocked_secret_occupations"] = unlocked_ids
	return newly_unlocked


func get_current_occupation_info() -> Dictionary:
	var occ_id: String = str(state.get("occupation_id", ""))
	var cur_tier: int = int(state.get("tier", 1))
	if occ_id.is_empty():
		return {"id": "", "name": "ยังไม่มีอาชีพ (เด็กเดินซอยอิสระ)", "buff": "สุ่มอาชีพเพื่อรับบัฟพิเศษประจำซอย", "is_secret": false, "evolution_stage": 1, "is_tier6_rare": false, "tier6_spotlight": false, "data": {}}
	var reg_data: Dictionary = ConfigManager.get_occupation_data(occ_id)
	if not reg_data.is_empty():
		var disp_name: String = ConfigManager.get_occupation_display_name(reg_data, cur_tier, false)
		var stage: int = ConfigManager.get_occupation_evolution_stage(cur_tier, false)
		return {
			"id": occ_id,
			"name": disp_name,
			"buff": str(reg_data.get("buff_summary", reg_data.get("buff", ""))),
			"is_secret": false,
			"evolution_stage": stage,
			"is_tier6_rare": cur_tier >= 6,
			"tier6_spotlight": bool(reg_data.get("tier6_spotlight", true)),
			"data": reg_data,
		}
	var sec_data: Dictionary = ConfigManager.get_secret_occupation_data(occ_id)
	if not sec_data.is_empty():
		var disp_name: String = ConfigManager.get_occupation_display_name(sec_data, cur_tier, true)
		var stage: int = ConfigManager.get_occupation_evolution_stage(cur_tier, true)
		return {
			"id": occ_id,
			"name": disp_name,
			"buff": str(sec_data.get("buff", sec_data.get("buff_summary", ""))),
			"is_secret": true,
			"evolution_stage": stage,
			"is_tier6_rare": cur_tier >= 6,
			"tier6_spotlight": true,
			"data": sec_data,
		}
	return {"id": occ_id, "name": occ_id, "buff": "", "is_secret": false, "evolution_stage": 1, "is_tier6_rare": false, "tier6_spotlight": false, "data": {}}


func get_occupation_reroll_cost() -> int:
	var occ_id: String = str(state.get("occupation_id", ""))
	if occ_id.is_empty():
		return 0
	return OCCUPATION_REROLL_GEM_COST


func roll_occupation(use_gems: bool = true) -> Dictionary:
	var cost: int = get_occupation_reroll_cost() if use_gems else 0
	if cost > 0:
		var cur_gems: int = int(state.get("gems", 0))
		if cur_gems < cost:
			return {"ok": false, "reason": "not_enough_gems", "cost": cost}
		add_gems(-cost)

	var cur_gender: String = str(state.get("gender", "male")).strip_edges().to_lower()
	var cur_tier: int = int(state.get("tier", 1))
	var regular_list: Array = ConfigManager.get_occupations_for_gender(cur_gender)
	var eligible_secrets: Array = get_eligible_secret_occupations()
	var cur_occ_id: String = str(state.get("occupation_id", ""))

	var pool_weights: Dictionary = {}
	var pool_entries: Dictionary = {}
	var secret_flags: Dictionary = {}

	for entry in regular_list:
		if entry is Dictionary:
			var occ: Dictionary = entry
			var oid: String = str(occ.get("id", ""))
			if not oid.is_empty():
				pool_weights[oid] = 1.0
				pool_entries[oid] = occ
				secret_flags[oid] = false

	for entry in eligible_secrets:
		if entry is Dictionary:
			var sec: Dictionary = entry
			var sid: String = str(sec.get("id", ""))
			if not sid.is_empty():
				pool_weights[sid] = SECRET_OCCUPATION_SPECIAL_WEIGHT
				pool_entries[sid] = sec
				secret_flags[sid] = true

	if pool_weights.is_empty():
		return {"ok": false, "reason": "empty_pool"}

	# Avoid rolling the exact same occupation when multiple choices exist
	if pool_weights.size() > 1 and pool_weights.has(cur_occ_id):
		pool_weights.erase(cur_occ_id)

	var chosen_id: String = ConfigManager.roll_weighted(pool_weights)
	if chosen_id.is_empty() or not pool_entries.has(chosen_id):
		return {"ok": false, "reason": "roll_failed"}

	var chosen_data: Dictionary = pool_entries[chosen_id]
	var is_secret: bool = bool(secret_flags.get(chosen_id, false))
	state["occupation_id"] = chosen_id
	if is_secret:
		var unlocked_ids: Array = state.get("unlocked_secret_occupations", [])
		if not unlocked_ids.has(chosen_id):
			unlocked_ids.append(chosen_id)
			state["unlocked_secret_occupations"] = unlocked_ids

	recalculate_stats()
	save_game()
	EventBus.occupation_changed.emit(chosen_data, is_secret)

	var player_name: String = str(state.get("player_name", "ไอ้หนุ่มซอย 1"))
	var occ_name: String = ConfigManager.get_occupation_display_name(chosen_data, cur_tier, is_secret)
	var occ_buff: String = str(chosen_data.get("buff_summary", chosen_data.get("buff", "")))
	if is_secret:
		EventBus.secret_occupation_unlocked.emit(chosen_data)
		EventBus.post_auto_log(
			"สะเทือนทั้งซอย! %s ปลดล็อกอาชีพลับ [%s] (%s)!"% [player_name, occ_name, occ_buff],
			"secret_job"
		)
	else:
		EventBus.post_auto_log(
			"%s เปลี่ยนอาชีพเป็น [%s] — %s"% [player_name, occ_name, occ_buff],
			"occupation"
		)

	return {
		"ok": true,
		"occupation_id": chosen_id,
		"occupation": chosen_data,
		"occupation_name": occ_name,
		"is_secret": is_secret,
		"eligible_secret_count": eligible_secrets.size(),
		"cost": cost,
	}


func get_closest_secret_occupation_hint() -> Dictionary:
	var cur_gender: String = str(state.get("gender", "male")).strip_edges().to_lower()
	var all_secrets: Array = ConfigManager.get_all_secret_occupations()
	var stats_dict: Dictionary = state.get("user_activity_stats", {})
	var best_sec: Dictionary = {}
	var best_ratio: float = -1.0
	var best_remaining_parts: Array[String] = []
	var eligible_count: int = 0

	for entry in all_secrets:
		if not (entry is Dictionary):
			continue
		var sec: Dictionary = entry
		if not ConfigManager.is_occupation_allowed_for_gender(sec, cur_gender):
			continue
		if is_secret_occupation_eligible(sec):
			eligible_count += 1
			continue
		var cond_var: Variant = sec.get("condition", {})
		if not (cond_var is Dictionary) or (cond_var as Dictionary).is_empty():
			continue
		var cond_dict: Dictionary = cond_var
		var ratio_sum: float = 0.0
		var cond_count: int = 0
		var rem_parts: Array[String] = []
		for req_key_var in cond_dict.keys():
			var req_key: String = str(req_key_var)
			var req_val: int = maxi(int(cond_dict[req_key_var]), 1)
			var cur_val: int = int(stats_dict.get(req_key, 0))
			var part_ratio: float = clampf(float(cur_val) / float(req_val), 0.0, 1.0)
			ratio_sum += part_ratio
			cond_count += 1
			var rem_n: int = maxi(req_val - cur_val, 0)
			if rem_n > 0:
				rem_parts.append(_format_secret_stat_hint(req_key, rem_n, cur_val, req_val))
		var avg_ratio: float = ratio_sum / float(maxi(cond_count, 1))
		if avg_ratio > best_ratio:
			best_ratio = avg_ratio
			best_sec = sec
			best_remaining_parts = rem_parts

	if best_sec.is_empty():
		return {
			"all_unlocked": true,
			"eligible_count": eligible_count,
			"hint": "ใบดูดวงลับ: ชะตาอาชีพลับประจำเพศเปิดครบแล้ว! รีบกดรีโรลอาชีพเพื่อรับโชคใหญ่!",
		}

	var joined_hint: String = " และ ".join(best_remaining_parts)
	var hint_text: String = "ใบดูดวงลับ: %s จะเห็นทางสว่าง! (คืบหน้า %.0f%%)"% [joined_hint, best_ratio * 100.0]
	return {
		"all_unlocked": false,
		"target_id": str(best_sec.get("id", "")),
		"progress_ratio": best_ratio,
		"eligible_count": eligible_count,
		"hint": hint_text,
	}


func _format_secret_stat_hint(stat_key: String, rem_n: int, cur_val: int, req_val: int) -> String:
	match stat_key:
		"gamble_loss":
			return "แพ้ไฮโลอีก %d ครั้ง (%d/%d)" % [rem_n, cur_val, req_val]
		"flirt_success":
			return "จีบติดอีก %d ครั้ง (%d/%d)" % [rem_n, cur_val, req_val]
		"flirt_caught":
			return "โดนจับจีบซ้อนอีก %d ครั้ง (%d/%d)" % [rem_n, cur_val, req_val]
		"steal_success":
			return "ขโมยสำเร็จอีก %d ครั้ง (%d/%d)" % [rem_n, cur_val, req_val]
		"steal_caught":
			return "โดนจับล้วงกระเป๋าอีก %d ครั้ง (%d/%d)" % [rem_n, cur_val, req_val]
		"chat_report_and_counter_steal":
			return "จับขโมยคาหนังคาเขา/ฟ้องแชตอีก %d ครั้ง (%d/%d)" % [rem_n, cur_val, req_val]
		"vespa_crash":
			return "แหกโค้งเวสป้าอีก %d ครั้ง (%d/%d)" % [rem_n, cur_val, req_val]
		"herb_and_delivery_total":
			return "ขายสมุนไพร/ส่งของลับอีก %d ครั้ง (%d/%d)" % [rem_n, cur_val, req_val]
		"treat_soi_count":
			return "เลี้ยงโอเลี้ยงทั้งซอยอีก %d ครั้ง (%d/%d)" % [rem_n, cur_val, req_val]
		_:
			return "สะสม %s อีก %d ครั้ง (%d/%d)" % [stat_key, rem_n, cur_val, req_val]


func buy_secret_fortune_hint() -> Dictionary:
	var cur_gems: int = int(state.get("gems", 0))
	if cur_gems < FORTUNE_SLIP_GEM_COST:
		return {"ok": false, "reason": "not_enough_gems", "cost": FORTUNE_SLIP_GEM_COST}

	add_gems(-FORTUNE_SLIP_GEM_COST)
	var info: Dictionary = get_closest_secret_occupation_hint()
	var hint_text: String = str(info.get("hint", ""))
	state["last_fortune_hint"] = hint_text
	save_game()

	var player_name: String = str(state.get("player_name", "ไอ้หนุ่มซอย 1"))
	EventBus.post_auto_log(
		"%s ซื้อใบดูดวงลับ (-%d Gems) แอบส่องชะตาอาชีพลับ!"% [player_name, FORTUNE_SLIP_GEM_COST],
		"fortune"
	)
	info["ok"] = true
	info["cost"] = FORTUNE_SLIP_GEM_COST
	return info


# --- Day 5: 15-Skill Draft, Lock + Reroll + Shared Pity, 6 Combos & Auto-Battle Replay ---


func _apply_skill_bonus(stats: Dictionary, skill_id: String) -> void:
	match skill_id:
		"sticky_finger":
			stats["steal_success_pct"] = float(stats.get("steal_success_pct", 0.0)) + 0.10
		"cat_step":
			stats["escape_pct"] = float(stats.get("escape_pct", 0.0)) + 0.12
			stats["AGI"] = float(stats.get("AGI", 0.0)) + 6.0
		"safe_breaker":
			stats["steal_pierce_pct"] = float(stats.get("steal_pierce_pct", 0.0)) + 0.15
			stats["DEX"] = float(stats.get("DEX", 0.0)) + 6.0
		"ordered_fist":
			stats["PWR"] = float(stats.get("PWR", 0.0)) + 12.0
		"revenge_rage":
			stats["revenge_atk_pct"] = float(stats.get("revenge_atk_pct", 0.0)) + 0.20
			stats["PWR"] = float(stats.get("PWR", 0.0)) + 6.0
		"stand_tall":
			stats["brawl_hp_pct"] = float(stats.get("brawl_hp_pct", 0.0)) + 0.18
			stats["AURA"] = float(stats.get("AURA", 0.0)) + 8.0
		"sharp_eye":
			stats["popup_freq_pct"] = float(stats.get("popup_freq_pct", 0.0)) + 0.20
			stats["LCK"] = float(stats.get("LCK", 0.0)) + 5.0
		"sweet_talk":
			stats["popup_cash_pct"] = float(stats.get("popup_cash_pct", 0.0)) + 0.18
			stats["DEF"] = float(stats.get("DEF", 0.0)) + 5.0
		"tribute_pro":
			stats["idle_cash_pct"] = float(stats.get("idle_cash_pct", 0.0)) + 0.12
		"scary_face":
			stats["DEF"] = float(stats.get("DEF", 0.0)) + 15.0
		"hard_to_get":
			stats["bid_value_pct"] = float(stats.get("bid_value_pct", 0.0)) + 0.20
		"top_star":
			stats["transfer_dividend_pct"] = float(stats.get("transfer_dividend_pct", 0.0)) + 0.15
			stats["DEF"] = float(stats.get("DEF", 0.0)) + 6.0
		"sharp_ears":
			stats["counter_window_bonus_sec"] = float(stats.get("counter_window_bonus_sec", 0.0)) + 120.0
		"tattletale":
			stats["counter_loot_pct"] = float(stats.get("counter_loot_pct", 0.0)) + 0.15
		"big_connection":
			stats["brawl_fine_reduce_pct"] = float(stats.get("brawl_fine_reduce_pct", 0.0)) + 0.25
			stats["AURA"] = float(stats.get("AURA", 0.0)) + 5.0


func _apply_combo_bonus(stats: Dictionary, combo_id: String) -> void:
	match combo_id:
		"silent_thief":
			stats["stealth_steal_pct"] = float(stats.get("stealth_steal_pct", 0.0)) + 0.35
			stats["steal_success_pct"] = float(stats.get("steal_success_pct", 0.0)) + 0.08
			stats["AGI"] = float(stats.get("AGI", 0.0)) + 8.0
		"soi_tycoon":
			stats["popup_cash_mult"] = float(stats.get("popup_cash_mult", 1.0)) * 1.5
			stats["popup_cash_pct"] = float(stats.get("popup_cash_pct", 0.0)) + 0.50
			stats["LCK"] = float(stats.get("LCK", 0.0)) + 8.0
		"soi_superstar":
			stats["bid_value_pct"] = float(stats.get("bid_value_pct", 0.0)) + 0.35
			stats["DEF"] = float(stats.get("DEF", 0.0)) + 12.0
			stats["AURA"] = float(stats.get("AURA", 0.0)) + 10.0
		"avenger":
			stats["revenge_loot_mult"] = float(stats.get("revenge_loot_mult", 1.0)) * 1.4
			stats["PWR"] = float(stats.get("PWR", 0.0)) + 15.0
			stats["soi_atk_pct"] = float(stats.get("soi_atk_pct", 0.0)) + 0.10
		"shadow_thief":
			stats["caught_fine_reduce_pct"] = float(stats.get("caught_fine_reduce_pct", 0.0)) + 0.50
			stats["DEX"] = float(stats.get("DEX", 0.0)) + 10.0
			stats["AGI"] = float(stats.get("AGI", 0.0)) + 8.0
		"soi_watcher":
			stats["counter_reclaim_pct"] = float(stats.get("counter_reclaim_pct", 0.0)) + 0.70
			stats["counter_window_bonus_sec"] = float(stats.get("counter_window_bonus_sec", 0.0)) + 60.0
			stats["AURA"] = float(stats.get("AURA", 0.0)) + 8.0


func check_active_combos(should_emit: bool = true) -> Array:
	var player_skills: Array = state.get("skills", [])
	var resolved_combos: Array = []
	var all_combos: Array = ConfigManager.get_all_combos()
	for entry in all_combos:
		if entry is Dictionary:
			var combo_dict: Dictionary = entry
			var req_skills: Array = combo_dict.get("skills", [])
			if _has_all_skills(player_skills, req_skills):
				var combo_id: String = str(combo_dict.get("id", ""))
				if not combo_id.is_empty():
					resolved_combos.append(combo_id)
	state["active_combos"] = resolved_combos
	if should_emit:
		EventBus.combos_updated.emit(resolved_combos)
	return resolved_combos


func get_owned_skills() -> Array:
	var raw: Variant = state.get("skills", [])
	if raw is Array:
		return (raw as Array).duplicate()
	return []


func get_skill_locks() -> Array:
	var raw: Variant = state.get("skill_locks", [])
	if raw is Array:
		return (raw as Array).duplicate()
	return []


func is_skill_locked(skill_id: String) -> bool:
	return get_skill_locks().has(skill_id)


func toggle_skill_lock(skill_id: String) -> bool:
	var owned: Array = get_owned_skills()
	if not owned.has(skill_id):
		return false
	var locks: Array = get_skill_locks()
	var now_locked: bool = false
	if locks.has(skill_id):
		locks.erase(skill_id)
		now_locked = false
	else:
		locks.append(skill_id)
		now_locked = true
	state["skill_locks"] = locks
	save_game()
	EventBus.skills_changed.emit(owned, state.get("active_combos", []))
	return now_locked


func get_locked_skill_count() -> int:
	var owned: Array = get_owned_skills()
	var locks: Array = get_skill_locks()
	var count: int = 0
	for sid in locks:
		if owned.has(sid):
			count += 1
	return count


func get_skill_reroll_cost() -> int:
	return ConfigManager.get_reroll_cost(get_locked_skill_count())


func get_pending_skill_drafts() -> int:
	return maxi(int(state.get("pending_skill_drafts", 0)), 0)


func get_active_combo_dicts() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var active_ids: Array = state.get("active_combos", [])
	for cid_var in active_ids:
		var combo_dict: Dictionary = ConfigManager.get_combo_data(str(cid_var))
		if not combo_dict.is_empty():
			result.append(combo_dict)
	return result


func get_potential_combo_for_skill(candidate_skill_id: String) -> Dictionary:
	var owned: Array = get_owned_skills()
	var all_combos: Array = ConfigManager.get_all_combos()
	for entry in all_combos:
		if not (entry is Dictionary):
			continue
		var combo: Dictionary = entry
		var req: Array = combo.get("skills", [])
		if not req.has(candidate_skill_id):
			continue
		var other_all_owned: bool = true
		for req_sid in req:
			if str(req_sid) == candidate_skill_id:
				continue
			if not owned.has(req_sid):
				other_all_owned = false
				break
		if other_all_owned:
			return combo
	return {}


func generate_skill_draft_choices(pity_boost: String = "") -> Array[Dictionary]:
	var all_skills: Array = ConfigManager.get_all_skills()
	var owned: Array = get_owned_skills()
	var pool: Array[Dictionary] = []
	var fallback_pool: Array[Dictionary] = []
	var combo_partners: Array[Dictionary] = []

	for entry in all_skills:
		if not (entry is Dictionary):
			continue
		var sk: Dictionary = entry
		var sid: String = str(sk.get("id", ""))
		if sid.is_empty():
			continue
		fallback_pool.append(sk)
		if not owned.has(sid):
			pool.append(sk)
			if not get_potential_combo_for_skill(sid).is_empty():
				combo_partners.append(sk)

	var source_pool: Array[Dictionary] = pool if pool.size() >= 3 else fallback_pool
	var picked: Array[Dictionary] = []
	var picked_ids: Dictionary = {}

	# When Pity A+ or S+ triggers, guarantee at least 1 combo-partner skill if available
	if not pity_boost.is_empty() and not combo_partners.is_empty():
		combo_partners.shuffle()
		var partner: Dictionary = combo_partners[0]
		picked.append(partner.duplicate(true))
		picked_ids[str(partner.get("id", ""))] = true

	var shuffled: Array[Dictionary] = source_pool.duplicate()
	shuffled.shuffle()
	for sk in shuffled:
		if picked.size() >= 3:
			break
		var sid: String = str(sk.get("id", ""))
		if picked_ids.has(sid):
			continue
		picked.append(sk.duplicate(true))
		picked_ids[sid] = true

	return picked


func reroll_skill_draft_with_gems() -> Dictionary:
	var owned: Array = get_owned_skills()
	var locked_count: int = get_locked_skill_count()
	if owned.size() >= MAX_EQUIPPED_SKILLS and locked_count >= MAX_EQUIPPED_SKILLS:
		return {"ok": false, "reason": "all_locked"}

	var cost: int = get_skill_reroll_cost()
	var cur_gems: int = int(state.get("gems", 0))
	if cur_gems < cost:
		return {"ok": false, "reason": "not_enough_gems", "cost": cost}

	add_gems(-cost)

	# Shared Pity system with Body Part Lock/Reroll
	var pity_cfg: Dictionary = ConfigManager.get_pity_config()
	var pity_a_req: int = int(pity_cfg.get("guarantee_A_plus", 20))
	var pity_s_req: int = int(pity_cfg.get("guarantee_S_plus", 50))
	var pity_cur: int = int(state.get("pity_counter", 0)) + 1
	var pity_triggered: String = ""
	if pity_s_req > 0 and pity_cur >= pity_s_req:
		pity_triggered = "S+"
		pity_cur = 0
	elif pity_a_req > 0 and (pity_cur % pity_a_req) == 0:
		pity_triggered = "A+"
	state["pity_counter"] = pity_cur

	# Keep locked skills, clear unlocked skills only if player already had a full 3-skill build and wants fresh roll?
	# Keeping owned skills intact until user picks 1 of the 3 cards (replacing an unlocked slot) is safer and clearer.
	var choices: Array[Dictionary] = generate_skill_draft_choices(pity_triggered)
	save_game()

	if not pity_triggered.is_empty():
		EventBus.post_auto_log(
			"รีโรลสกิลติดการันตี Pity %s! ดันสกิลคู่คอมโบขึ้นหน้าจอ (-%d Gems)" % [pity_triggered, cost],
			"skill"
		)
	else:
		EventBus.post_auto_log(
			"จ่าย %d Gems รีโรลเลือกสกิลใหม่ 3 ใบ (ล็อคไว้ %d ช่อง)" % [cost, locked_count],
			"skill"
		)

	return {
		"ok": true,
		"cost": cost,
		"locked_count": locked_count,
		"pity_triggered": pity_triggered,
		"pity_counter": pity_cur,
		"choices": choices,
	}


func equip_drafted_skill(skill_id: String, replace_index: int = -1, consume_free_draft: bool = false) -> Dictionary:
	var skill_data: Dictionary = ConfigManager.get_skill_data(skill_id)
	if skill_data.is_empty():
		return {"ok": false, "reason": "invalid_skill"}

	var owned: Array = get_owned_skills()
	var locks: Array = get_skill_locks()
	if owned.has(skill_id):
		return {"ok": false, "reason": "already_owned"}

	var prev_combos: Array = (state.get("active_combos", []) as Array).duplicate()

	if owned.size() < MAX_EQUIPPED_SKILLS:
		owned.append(skill_id)
	else:
		var target_idx: int = -1
		if replace_index >= 0 and replace_index < owned.size():
			var candidate_id: String = str(owned[replace_index])
			if not locks.has(candidate_id):
				target_idx = replace_index
		if target_idx == -1:
			for i in range(owned.size()):
				if not locks.has(str(owned[i])):
					target_idx = i
					break
		if target_idx == -1:
			return {"ok": false, "reason": "all_locked"}
		owned[target_idx] = skill_id

	state["skills"] = owned
	# Prune stale locks
	var valid_locks: Array = []
	for l_id in locks:
		if owned.has(l_id):
			valid_locks.append(l_id)
	state["skill_locks"] = valid_locks

	if consume_free_draft and int(state.get("pending_skill_drafts", 0)) > 0:
		state["pending_skill_drafts"] = maxi(int(state.get("pending_skill_drafts", 0)) - 1, 0)

	var new_combos: Array = check_active_combos(true)
	recalculate_stats()
	save_game()
	EventBus.skills_changed.emit(owned, new_combos)

	var newly_unlocked_combos: Array[Dictionary] = []
	for cid in new_combos:
		if not prev_combos.has(cid):
			var c_data: Dictionary = ConfigManager.get_combo_data(str(cid))
			if not c_data.is_empty():
				newly_unlocked_combos.append(c_data)
				EventBus.post_auto_log(
					"ปลดล็อกคอมโบ [%s]! %s"% [str(c_data.get("name", "")), str(c_data.get("effect", ""))],
					"combo"
				)

	EventBus.post_auto_log(
		"เลือกสกิลใหม่: [%s] — %s" % [str(skill_data.get("name", skill_id)), str(skill_data.get("effect", ""))],
		"skill"
	)

	return {
		"ok": true,
		"skill": skill_data,
		"skills": owned,
		"active_combos": new_combos,
		"newly_unlocked_combos": newly_unlocked_combos,
	}


func get_brawl_stamina_refill_remaining() -> int:
	var stamina_cfg: Dictionary = ConfigManager.get_stamina_config()
	var brawl_max: int = int(stamina_cfg.get("brawl_max", 5))
	var refill_sec: int = maxi(int(stamina_cfg.get("brawl_refill_sec", 1200)), 1)
	var stamina_dict: Dictionary = state.get("stamina", {})
	var brawl_cur: int = int(stamina_dict.get("brawl_current", brawl_max))
	if brawl_cur >= brawl_max:
		return 0
	var now_ts: int = int(Time.get_unix_time_from_system())
	var last_ts: int = int(stamina_dict.get("brawl_last_ts", now_ts))
	var elapsed: int = maxi(now_ts - last_ts, 0)
	return maxi(refill_sec - (elapsed % refill_sec), 1)


func consume_brawl_stamina(cost: int = 1) -> Dictionary:
	var now_ts: int = int(Time.get_unix_time_from_system())
	_refill_stamina(now_ts)
	var stamina_cfg: Dictionary = ConfigManager.get_stamina_config()
	var brawl_max: int = int(stamina_cfg.get("brawl_max", 5))
	var stamina_dict: Dictionary = state.get("stamina", {})
	var brawl_cur: int = int(stamina_dict.get("brawl_current", brawl_max))
	if brawl_cur < cost:
		return {
			"ok": false,
			"reason": "no_brawl_stamina",
			"refill_remaining": get_brawl_stamina_refill_remaining(),
		}

	if brawl_cur >= brawl_max:
		stamina_dict["brawl_last_ts"] = now_ts
	stamina_dict["brawl_current"] = maxi(brawl_cur - cost, 0)
	state["stamina"] = stamina_dict
	save_game()
	_emit_stamina_sync()
	return {"ok": true, "brawl_current": int(stamina_dict["brawl_current"]), "brawl_max": brawl_max}


func get_player_battle_power() -> int:
	var stats: Dictionary = computed_stats
	var tier_num: int = int(state.get("tier", 1))
	var base_pwr: float = 120.0 + float(tier_num - 1) * 85.0
	var stat_pwr: float = float(stats.get("PWR", 0.0)) * 3.8
	var aura_pwr: float = float(stats.get("AURA", 0.0)) * 3.2
	var agi_def_pwr: float = (float(stats.get("AGI", 0.0)) + float(stats.get("DEF", 0.0))) * 1.1
	var skill_bonus: float = float(get_owned_skills().size()) * 32.0
	var combo_bonus: float = float(int(stats.get("active_combo_count", 0))) * 75.0
	var equip_bonus: float = 0.0
	var equip_dict: Dictionary = state.get("equipment", {})
	for slot_id in ["weapon", "charm", "flex"]:
		var item: Variant = equip_dict.get(slot_id, {})
		if item is Dictionary and not (item as Dictionary).is_empty():
			var r: String = str((item as Dictionary).get("rarity", "C")).to_upper()
			match r:
				"B":
					equip_bonus += 35.0
				"A":
					equip_bonus += 70.0
				"S":
					equip_bonus += 130.0
				"LEGEND":
					equip_bonus += 220.0
				"MYTHIC":
					equip_bonus += 350.0
				_:
					equip_bonus += 15.0
	var soi_mult: float = 1.0 + float(stats.get("soi_atk_pct", 0.0)) + float(stats.get("brawl_hp_pct", 0.0)) * 0.5
	return int(round((base_pwr + stat_pwr + aura_pwr + agi_def_pwr + skill_bonus + combo_bonus + equip_bonus) * soi_mult))


func record_battle_replay_result(replay_data: Dictionary) -> Dictionary:
	state["last_battle_replay"] = replay_data.duplicate(true)
	var player_won: bool = bool(replay_data.get("player_won", false))
	var rival_name: String = str(replay_data.get("rival_soi_name", "ซอยคู่แข่ง"))
	var mode: String = str(replay_data.get("mode", "soi_vs_soi"))
	var cash_delta: int = 0
	var exp_gain: float = 0.0

	var hot_info: Dictionary = get_active_hot_time()
	var no_loss_penalty: bool = false
	if bool(hot_info.get("active", false)):
		var ev: Dictionary = hot_info.get("event", {})
		no_loss_penalty = bool(ev.get("no_loss_penalty", false))

	if player_won:
		state["battle_wins"] = int(state.get("battle_wins", 0)) + 1
		var base_reward: int = 1800 + int(state.get("tier", 1)) * 900
		var loot_mult: float = 1.0 + float(computed_stats.get("duel_loot_pct", 0.0))
		if has_combo("avenger"):
			loot_mult *= float(computed_stats.get("revenge_loot_mult", 1.4))
		cash_delta = int(round(float(base_reward) * loot_mult))
		exp_gain = 1800.0
		add_cash(cash_delta)
		state["active_exp"] = float(state.get("active_exp", 0.0)) + exp_gain
		if mode == "soi_boss":
			state["soi_rank"] = maxi(int(state.get("soi_rank", 7)) - 1, 1)
		EventBus.post_auto_log(
			"ยกพวกตีชนะ %s! ยึดเงิน +%d Cash และ +%.0f EXP (อันดับในซอย #%d)"% [
				rival_name, cash_delta, exp_gain, int(state.get("soi_rank", 7))
			],
			"brawl"
		)
	else:
		state["battle_losses"] = int(state.get("battle_losses", 0)) + 1
		var base_fine: int = 400 + int(state.get("tier", 1)) * 200
		var reduce_pct: float = clampf(float(computed_stats.get("brawl_fine_reduce_pct", 0.0)), 0.0, 0.75)
		var fine: int = 0 if no_loss_penalty else int(round(float(base_fine) * (1.0 - reduce_pct)))
		cash_delta = -mini(fine, int(state.get("cash", 0)))
		exp_gain = 600.0
		if cash_delta < 0:
			add_cash(cash_delta)
		state["active_exp"] = float(state.get("active_exp", 0.0)) + exp_gain
		EventBus.post_auto_log(
			"พ่ายศึกยกพวกตีให้ %s (%s) รับปลอบใจ +%.0f EXP"% [
				rival_name,
				"สายตรวจพักเที่ยงไม่เสียค่าปรับ!" if no_loss_penalty else ("เสียค่าปรับ %d Cash" % absi(cash_delta)),
				exp_gain,
			],
			"brawl"
		)

	replay_data["cash_delta"] = cash_delta
	replay_data["exp_gain"] = exp_gain
	replay_data["soi_rank_after"] = int(state.get("soi_rank", 7))
	state["last_battle_replay"] = replay_data.duplicate(true)
	save_game()
	EventBus.exp_changed.emit(float(state.get("active_exp", 0.0)), int(state.get("tier", 1)))
	EventBus.battle_replay_completed.emit(replay_data)
	return replay_data


func get_last_battle_replay() -> Dictionary:
	var raw: Variant = state.get("last_battle_replay", {})
	if raw is Dictionary:
		return (raw as Dictionary).duplicate(true)
	return {}


# =============================================================================
# DAY 6 — SOCIAL SOI (100 MEMBERS, NO AI), AUTO-LOG, REVENGE, BOUNTY, BIDDING,
# CUSTOM FACE UPLOAD & MODERATION FLAG
# =============================================================================

func _ensure_day6_social_data() -> void:
	var now_ts: int = int(Time.get_unix_time_from_system())
	var changed: bool = false

	var bounty_list: Variant = state.get("bounty_rich_list", [])
	if not (bounty_list is Array) or (bounty_list as Array).is_empty():
		state["bounty_rich_list"] = _create_default_bounty_rich_list()
		changed = true

	var revenge_list: Variant = state.get("revenge_ledger", [])
	if not (revenge_list is Array) or (revenge_list as Array).is_empty():
		state["revenge_ledger"] = _create_default_revenge_ledger(now_ts)
		changed = true

	var biddings: Variant = state.get("active_biddings", [])
	if not (biddings is Array) or (biddings as Array).is_empty():
		state["active_biddings"] = _create_default_biddings(now_ts)
		changed = true

	var chat_list: Variant = state.get("soi_chat_messages", [])
	if not (chat_list is Array) or (chat_list as Array).is_empty():
		state["soi_chat_messages"] = _create_default_chat_feed(now_ts)
		changed = true

	if changed:
		save_game()


func _create_default_bounty_rich_list() -> Array:
	return [
		{
			"player_id": "rich_01",
			"player_name": "เสี่ยเฮง โรงน้ำแข็ง",
			"soi_id": "ซอย 1",
			"province": "พระนคร",
			"tier": 3,
			"unbanked_cash": 86500,
			"bounty_reward": 12500,
			"featured_item": "กุญแจตู้เซฟทองคำ",
			"rarity": "LEGEND",
			"has_custom_face": true,
			"hide_custom_face": false,
			"reported": false,
		},
		{
			"player_id": "rich_02",
			"player_name": "เจ๊แดง ปากคลองตลาด",
			"soi_id": "ซอย 1",
			"province": "พระนคร",
			"tier": 3,
			"unbanked_cash": 64200,
			"bounty_reward": 9200,
			"featured_item": "เวสป้าแต่งซิ่ง",
			"rarity": "S",
			"has_custom_face": true,
			"hide_custom_face": false,
			"reported": false,
		},
		{
			"player_id": "rich_03",
			"player_name": "เปี๊ยก บางลำพู",
			"soi_id": "ซอย 1",
			"province": "พระนคร",
			"tier": 2,
			"unbanked_cash": 41800,
			"bounty_reward": 6100,
			"featured_item": "ไม้หน้าสาม",
			"rarity": "A",
			"has_custom_face": false,
			"hide_custom_face": false,
			"reported": false,
		},
	]


func _create_default_revenge_ledger(now_ts: int) -> Array:
	var counter_window: int = int(ConfigManager.get_constant("counter_steal_window_sec", 300))
	return [
		{
			"id": "rev_01",
			"player_id": "thief_01",
			"player_name": "ดำ เตาปูน",
			"soi_id": "ซอย 2 ตลาดเก่า",
			"tier": 2,
			"reason": "แอบล้วงกระเป๋าตอนเผลอหน้าปากซอย",
			"stolen_cash": 2400,
			"revenge_buff_pct": REVENGE_BUFF_PCT,
			"created_ts": now_ts - 45,
			"counter_expires_ts": now_ts + counter_window - 45,
			"status": "active",
			"has_custom_face": true,
			"hide_custom_face": false,
		},
		{
			"id": "rev_02",
			"player_id": "rival_02",
			"player_name": "พี่เสือ ตลาดเก่า",
			"soi_id": "ซอย 2 ตลาดเก่า",
			"tier": 3,
			"reason": "ดักตีเก็บส่วยกลางตลาด",
			"stolen_cash": 4800,
			"revenge_buff_pct": REVENGE_BUFF_PCT,
			"created_ts": now_ts - 900,
			"counter_expires_ts": 0,
			"status": "active",
			"has_custom_face": false,
			"hide_custom_face": false,
		},
	]


func _create_default_biddings(now_ts: int) -> Array:
	var window_sec: int = int(ConfigManager.get_constant("bidding_window_min", 60)) * 60
	return [
		{
			"id": "bid_init_01",
			"target_id": "star_01",
			"target_name": "แดง ไบเล่ย์น้อย",
			"origin_soi": "ซอย 1",
			"bidder_soi": "ซอย 4 คลองถม",
			"highest_bidder": "เฮียกวง คลองถม",
			"tier": 3,
			"bid_cash": 25000,
			"bid_gems": 80,
			"total_valuation": 41000,
			"featured_item": "กีตาร์โปร่งทองคำ",
			"rarity": "LEGEND",
			"started_ts": now_ts - 420,
			"expires_ts": now_ts + window_sec - 420,
			"counter_count": 2,
			"status": "open",
			"has_custom_face": true,
			"hide_custom_face": false,
		},
	]


func _create_default_chat_feed(now_ts: int) -> Array:
	return [
		{
			"id": "msg_seed_05",
			"type": "auto_log",
			"category": "counter_alert",
			"sender": "ประกาศซอย 2499",
			"text": "ดำ เตาปูน แอบล้วงเงินไป 2,400 Cash! รีบกดจับคาหนังคาเขาภายใน 5 นาที!",
			"timestamp": now_ts - 45,
			"action_type": "counter_catch",
			"action_label": "จับได้คาหนังคาเขา!",
			"target_data": {"entry_id": "rev_01", "player_id": "thief_01", "player_name": "ดำ เตาปูน", "soi_id": "ซอย 2 ตลาดเก่า", "tier": 2},
			"resolved": false,
		},
		{
			"id": "msg_seed_04",
			"type": "auto_log",
			"category": "bidding",
			"sender": "ประกาศซอย 2499",
			"text": "เฮียกวง คลองถม เปิดประมูลซื้อตัว แดง ไบเล่ย์น้อย (25,000 Cash + 80 Gems) ซอยเดิมมีเวลา 60 นาทีสู้ราคา!",
			"timestamp": now_ts - 180,
			"action_type": "counter_bid",
			"action_label": "สู้ราคา",
			"target_data": {"auction_id": "bid_init_01", "player_id": "star_01", "player_name": "แดง ไบเล่ย์น้อย", "soi_id": "ซอย 1", "tier": 3},
			"resolved": false,
		},
		{
			"id": "msg_seed_03",
			"type": "player",
			"category": "player",
			"sender": "เจ๊แดง ปากคลองตลาด",
			"text": "ใครอยู่หน้าซอยช่วยกันรุมหน่อย ซอย 2 ยกพวกมาป่วนตลาดแล้ว!",
			"timestamp": now_ts - 260,
			"action_type": "rally",
			"action_label": "ช่วยกันรุม",
			"target_data": {"player_id": "rich_02", "player_name": "เจ๊แดง ปากคลองตลาด", "soi_id": "ซอย 2 ตลาดเก่า", "tier": 3},
			"resolved": false,
		},
		{
			"id": "msg_seed_02",
			"type": "auto_log",
			"category": "rare_drop",
			"sender": "ประกาศซอย 2499",
			"text": "ป๋าช้าง เยาวราช ล้วงติดไอเทมตำนานลับ [MYTHIC] ปืนฉีดน้ำทองคำรุ่นปู่พระนคร! ทั้งพระนครแตกตื่น!",
			"timestamp": now_ts - 420,
			"action_type": "revenge",
			"action_label": "เอาคืน",
			"target_data": {"player_id": "mythic_01", "player_name": "ป๋าช้าง เยาวราช", "soi_id": "ซอย 3 เยาวราช", "tier": 4},
			"resolved": false,
		},
		{
			"id": "msg_seed_01",
			"type": "auto_log",
			"category": "tier_upgrade",
			"sender": "ประกาศซอย 2499",
			"text": "เสี่ยเฮง โรงน้ำแข็ง ก้าวขึ้นขั้น 4 เจ้าพ่อระดับตำนาน เปิดออร่าทองคำทั่วซอย 1!",
			"timestamp": now_ts - 600,
			"action_type": "rally",
			"action_label": "ช่วยกันรุม",
			"target_data": {"player_id": "rich_01", "player_name": "เสี่ยเฮง โรงน้ำแข็ง", "soi_id": "ซอย 1", "tier": 4},
			"resolved": false,
		},
	]


func _on_auto_log_entry_posted(entry: Dictionary) -> void:
	record_chat_entry(entry)


func record_chat_entry(raw_entry: Dictionary) -> Dictionary:
	var entry: Dictionary = raw_entry.duplicate(true)
	var cat: String = str(entry.get("category", "system"))
	if str(entry.get("action_type", "")).is_empty():
		var inferred: Dictionary = _infer_chat_action(cat, str(entry.get("text", "")))
		entry["action_type"] = str(inferred.get("action_type", ""))
		entry["action_label"] = str(inferred.get("action_label", ""))
		if not (entry.get("target_data", {}) is Dictionary) or (entry.get("target_data", {}) as Dictionary).is_empty():
			entry["target_data"] = inferred.get("target_data", {})

	var feed: Array = state.get("soi_chat_messages", [])
	feed.push_front(entry)
	if feed.size() > MAX_CHAT_MESSAGES:
		feed.resize(MAX_CHAT_MESSAGES)
	state["soi_chat_messages"] = feed
	EventBus.chat_feed_updated.emit()
	return entry


func _infer_chat_action(category: String, text: String) -> Dictionary:
	match category:
		"counter_alert":
			return {"action_type": "counter_catch", "action_label": "จับได้คาหนังคาเขา!", "target_data": {}}
		"steal":
			return {"action_type": "revenge", "action_label": "เอาคืน", "target_data": {}}
		"bidding":
			return {"action_type": "counter_bid", "action_label": "สู้ราคา", "target_data": {}}
		"brawl", "raid", "tier_upgrade", "hot_time":
			return {"action_type": "rally", "action_label": "ช่วยกันรุม", "target_data": {}}
		"rare_drop", "item_drop":
			return {"action_type": "revenge", "action_label": "เอาคืน", "target_data": {}}
		"reroll", "equipment", "stage", "quest", "system", "share", "unlock", "activity", "evolution", "shop", "crew", "boss_loot", "enhance":
			return {}
		_:
			if text.find("บิดดิ้ง") != -1 or text.find("ซื้อตัว") != -1 or text.find("ประมูล") != -1:
				return {"action_type": "counter_bid", "action_label": "สู้ราคา", "target_data": {}}
			if text.find("คาหนังคาเขา") != -1:
				return {"action_type": "counter_catch", "action_label": "จับได้คาหนังคาเขา!", "target_data": {}}
			if text.find("ล้วง") != -1 or text.find("ขโมย") != -1:
				return {"action_type": "revenge", "action_label": "เอาคืน", "target_data": {}}
			if text.find("ยกพวก") != -1 or text.find("ช่วยกัน") != -1 or text.find("บุกซอย") != -1 or text.find("Hot-Time") != -1:
				return {"action_type": "rally", "action_label": "ช่วยกันรุม", "target_data": {}}
			return {}


func get_social_chat_feed() -> Array:
	_ensure_day6_social_data()
	var feed: Variant = state.get("soi_chat_messages", [])
	if feed is Array:
		return (feed as Array).duplicate(true)
	return []


func post_player_chat_message(text: String) -> Dictionary:
	var clean_text: String = text.strip_edges()
	if clean_text.is_empty():
		return {"ok": false, "reason": "empty"}
	var now_ts: int = int(Time.get_unix_time_from_system())
	var entry: Dictionary = {
		"id": "pmsg_%d_%d" % [now_ts, randi() % 10000],
		"type": "player",
		"category": "player",
		"sender": str(state.get("player_name", "ไอ้หนุ่มซอย 1")),
		"text": clean_text,
		"timestamp": now_ts,
		"action_type": "rally",
		"action_label": "ช่วยกันรุม",
		"target_data": {
			"player_id": "self",
			"player_name": str(state.get("player_name", "ไอ้หนุ่มซอย 1")),
			"soi_id": str(state.get("soi_id", "ซอย 1")),
			"tier": int(state.get("tier", 1)),
		},
		"resolved": false,
	}
	record_chat_entry(entry)
	save_game()
	return {"ok": true, "entry": entry}


func get_top_bounty_targets() -> Array:
	_ensure_day6_social_data()
	var raw: Variant = state.get("bounty_rich_list", [])
	if not (raw is Array):
		return []
	var arr: Array = (raw as Array).duplicate(true)
	arr.sort_custom(func(a: Variant, b: Variant) -> bool:
		var ca: int = int((a as Dictionary).get("unbanked_cash", 0)) if a is Dictionary else 0
		var cb: int = int((b as Dictionary).get("unbanked_cash", 0)) if b is Dictionary else 0
		return ca > cb
	)
	if arr.size() > 3:
		arr.resize(3)
	return arr


func get_revenge_ledger() -> Array:
	_ensure_day6_social_data()
	var raw: Variant = state.get("revenge_ledger", [])
	if raw is Array:
		return (raw as Array).duplicate(true)
	return []


func execute_revenge_attack(entry_id: String = "", fallback_name: String = "") -> Dictionary:
	_ensure_day6_social_data()
	var ledger: Array = state.get("revenge_ledger", [])
	var chosen_idx: int = -1
	for i in range(ledger.size()):
		if ledger[i] is Dictionary:
			var rec: Dictionary = ledger[i]
			if not entry_id.is_empty() and str(rec.get("id", "")) == entry_id:
				chosen_idx = i
				break
			if entry_id.is_empty() and str(rec.get("status", "")) == "active":
				chosen_idx = i
				break

	var target_name: String = fallback_name if not fallback_name.is_empty() else "นักเลงคู่อริ"
	var base_loot: int = 1200 + int(state.get("tier", 1)) * 450
	if chosen_idx >= 0:
		var rec: Dictionary = ledger[chosen_idx]
		target_name = str(rec.get("player_name", target_name))
		base_loot = maxi(base_loot, int(rec.get("stolen_cash", 1500)))
		rec["status"] = "avenged"
		ledger[chosen_idx] = rec
		state["revenge_ledger"] = ledger

	var revenge_bonus: float = 1.0 + REVENGE_BUFF_PCT + float(computed_stats.get("revenge_atk_pct", 0.0))
	var total_loot: int = int(round(float(base_loot) * revenge_bonus))
	add_cash(total_loot)
	state["active_exp"] = float(state.get("active_exp", 0.0)) + 450.0
	save_game()
	EventBus.exp_changed.emit(float(state.get("active_exp", 0.0)), int(state.get("tier", 1)))
	EventBus.revenge_list_updated.emit()

	var msg: String = "%s กด [เอาคืน] ซัด %s ด้วยบัฟบัญชีแค้น +15%% ยึดเงินคืนได้ %d Cash!"% [
		str(state.get("player_name", "ไอ้หนุ่มซอย 1")),
		target_name,
		total_loot,
	]
	EventBus.post_auto_log(msg, "brawl", {
		"action_type": "rally",
		"action_label": "ช่วยกันรุม",
		"target_data": {"player_name": target_name},
	})
	return {"ok": true, "target_name": target_name, "loot_cash": total_loot, "buff_pct": REVENGE_BUFF_PCT}


func execute_counter_catch(entry_id: String = "") -> Dictionary:
	_ensure_day6_social_data()
	var now_ts: int = int(Time.get_unix_time_from_system())
	var ledger: Array = state.get("revenge_ledger", [])
	var target_name: String = "หัวขโมยซอยข้างๆ"
	var recovered: int = 1800
	var found_idx: int = -1

	for i in range(ledger.size()):
		if ledger[i] is Dictionary:
			var rec: Dictionary = ledger[i]
			if (not entry_id.is_empty() and str(rec.get("id", "")) == entry_id) or (entry_id.is_empty() and int(rec.get("counter_expires_ts", 0)) > now_ts and str(rec.get("status", "")) == "active"):
				found_idx = i
				break

	if found_idx >= 0:
		var rec: Dictionary = ledger[found_idx]
		target_name = str(rec.get("player_name", target_name))
		recovered = int(round(float(int(rec.get("stolen_cash", 1800))) * 1.5))
		rec["status"] = "caught"
		rec["counter_expires_ts"] = 0
		ledger[found_idx] = rec
		state["revenge_ledger"] = ledger

	add_cash(recovered)
	save_game()
	EventBus.revenge_list_updated.emit()

	var msg: String = "จับได้คาหนังคาเขา! %s ล็อกคอ %s ยึดเงินคืนพร้อมค่าปรับ %d Cash ประจานทั้งซอย!"% [
		str(state.get("player_name", "ไอ้หนุ่มซอย 1")),
		target_name,
		recovered,
	]
	EventBus.post_auto_log(msg, "steal", {
		"action_type": "rally",
		"action_label": "ช่วยกันรุม",
		"target_data": {"player_name": target_name},
	})
	return {"ok": true, "target_name": target_name, "recovered_cash": recovered}


func execute_gang_rally(target_name: String = "ซอยคู่แข่ง") -> Dictionary:
	var bonus_cash: int = 350 + int(state.get("tier", 1)) * 150
	add_cash(bonus_cash)
	state["active_exp"] = float(state.get("active_exp", 0.0)) + 250.0
	save_game()
	EventBus.exp_changed.emit(float(state.get("active_exp", 0.0)), int(state.get("tier", 1)))
	var msg: String = "%s กด [ช่วยกันรุม] ระดมลูกพี่ซอย 1 ล้อมกรอบ %s รับส่วนแบ่งปลอบใจ +%d Cash!"% [
		str(state.get("player_name", "ไอ้หนุ่มซอย 1")),
		target_name,
		bonus_cash,
	]
	EventBus.post_auto_log(msg, "brawl", {
		"action_type": "revenge",
		"action_label": "เอาคืน",
		"target_data": {"player_name": target_name},
	})
	return {"ok": true, "bonus_cash": bonus_cash, "target_name": target_name}


func get_active_biddings() -> Array:
	_ensure_day6_social_data()
	var raw: Variant = state.get("active_biddings", [])
	if not (raw is Array):
		return []
	var arr: Array = (raw as Array).duplicate(true)
	arr.sort_custom(func(a: Variant, b: Variant) -> bool:
		var va: int = int((a as Dictionary).get("total_valuation", 0)) if a is Dictionary else 0
		var vb: int = int((b as Dictionary).get("total_valuation", 0)) if b is Dictionary else 0
		return va > vb
	)
	return arr


func get_highest_value_bidding() -> Dictionary:
	var list: Array = get_active_biddings()
	if list.is_empty():
		return {}
	if list[0] is Dictionary:
		return (list[0] as Dictionary).duplicate(true)
	return {}


func create_bidding_offer(target_player: Dictionary, offer_cash: int, offer_gems: int) -> Dictionary:
	_ensure_day6_social_data()
	var cash_cost: int = maxi(0, offer_cash)
	var gems_cost: int = maxi(0, offer_gems)
	if cash_cost <= 0 and gems_cost <= 0:
		return {"ok": false, "reason": "invalid_offer"}
	if int(state.get("cash", 0)) < cash_cost:
		return {"ok": false, "reason": "insufficient_cash", "needed": cash_cost}
	if int(state.get("gems", 0)) < gems_cost:
		return {"ok": false, "reason": "insufficient_gems", "needed": gems_cost}

	add_cash(-cash_cost)
	add_gems(-gems_cost)

	var now_ts: int = int(Time.get_unix_time_from_system())
	var window_min: int = int(ConfigManager.get_constant("bidding_window_min", 60))
	var target_name: String = str(target_player.get("player_name", "พี่เสือ ตลาดเก่า"))
	var origin_soi: String = str(target_player.get("soi_id", "ซอย 2 ตลาดเก่า"))
	var my_soi: String = str(state.get("soi_id", "ซอย 1"))
	var valuation: int = cash_cost + gems_cost * 200
	var auction_id: String = "bid_%d_%d" % [now_ts, randi() % 10000]

	var auction: Dictionary = {
		"id": auction_id,
		"target_id": str(target_player.get("player_id", "target_%d" % (randi() % 9999))),
		"target_name": target_name,
		"origin_soi": origin_soi,
		"bidder_soi": my_soi,
		"highest_bidder": str(state.get("player_name", "ไอ้หนุ่มซอย 1")),
		"tier": int(target_player.get("tier", 3)),
		"bid_cash": cash_cost,
		"bid_gems": gems_cost,
		"total_valuation": valuation,
		"featured_item": str(target_player.get("featured_item", "ไม้หน้าสาม")),
		"rarity": str(target_player.get("rarity", "S")),
		"started_ts": now_ts,
		"expires_ts": now_ts + window_min * 60,
		"counter_count": 1,
		"status": "open",
		"has_custom_face": bool(target_player.get("has_custom_face", false)),
		"hide_custom_face": bool(target_player.get("hide_custom_face", false)),
	}

	var list: Array = state.get("active_biddings", [])
	list.push_front(auction)
	state["active_biddings"] = list
	save_game()
	EventBus.bidding_updated.emit()

	var msg: String = "เปิดศึกบิดดิ้งซื้อตัว! %s (%s) ยื่น %d Cash + %d Gems ดึงตัว %s จาก %s (นับถอยหลัง %d นาทีสู้ราคา!)"% [
		str(state.get("player_name", "ไอ้หนุ่มซอย 1")),
		my_soi,
		cash_cost,
		gems_cost,
		target_name,
		origin_soi,
		window_min,
	]
	EventBus.post_auto_log(msg, "bidding", {
		"action_type": "counter_bid",
		"action_label": "สู้ราคา",
		"target_data": {
			"auction_id": auction_id,
			"player_id": str(auction["target_id"]),
			"player_name": target_name,
			"soi_id": origin_soi,
			"tier": int(auction["tier"]),
		},
	})
	return {"ok": true, "auction": auction}


func counter_bid_offer(auction_id: String, extra_cash: int = 2000, extra_gems: int = 10) -> Dictionary:
	_ensure_day6_social_data()
	if int(state.get("cash", 0)) < extra_cash:
		return {"ok": false, "reason": "insufficient_cash", "needed": extra_cash}
	if int(state.get("gems", 0)) < extra_gems:
		return {"ok": false, "reason": "insufficient_gems", "needed": extra_gems}

	var list: Array = state.get("active_biddings", [])
	var found_idx: int = -1
	for i in range(list.size()):
		if list[i] is Dictionary and str((list[i] as Dictionary).get("id", "")) == auction_id:
			found_idx = i
			break
	if found_idx == -1 and not list.is_empty():
		found_idx = 0
	if found_idx == -1:
		return {"ok": false, "reason": "auction_not_found"}

	add_cash(-extra_cash)
	add_gems(-extra_gems)

	var auction: Dictionary = (list[found_idx] as Dictionary).duplicate(true)
	auction["bid_cash"] = int(auction.get("bid_cash", 0)) + extra_cash
	auction["bid_gems"] = int(auction.get("bid_gems", 0)) + extra_gems
	auction["total_valuation"] = int(auction["bid_cash"]) + int(auction["bid_gems"]) * 200
	auction["counter_count"] = int(auction.get("counter_count", 0)) + 1
	auction["highest_bidder"] = str(state.get("player_name", "ไอ้หนุ่มซอย 1"))
	auction["bidder_soi"] = str(state.get("soi_id", "ซอย 1"))
	list[found_idx] = auction
	state["active_biddings"] = list
	save_game()
	EventBus.bidding_updated.emit()

	var msg: String = "สู้ราคาเดือด! %s อัดเพิ่ม +%d Cash / +%d Gems รั้งตัว %s (ค่าตัวรวม %d)!"% [
		str(state.get("player_name", "ไอ้หนุ่มซอย 1")),
		extra_cash,
		extra_gems,
		str(auction.get("target_name", "")),
		int(auction.get("total_valuation", 0)),
	]
	EventBus.post_auto_log(msg, "bidding", {
		"action_type": "counter_bid",
		"action_label": "สู้ราคา",
		"target_data": {"auction_id": str(auction.get("id", "")), "player_name": str(auction.get("target_name", ""))},
	})
	return {"ok": true, "auction": auction}


func buy_face_engraving_card() -> Dictionary:
	if bool(state.get("has_face_engraving_card", false)):
		return {"ok": true, "already_owned": true}
	if int(state.get("gems", 0)) < FACE_ENGRAVING_GEM_COST:
		return {"ok": false, "reason": "insufficient_gems", "needed": FACE_ENGRAVING_GEM_COST}
	add_gems(-FACE_ENGRAVING_GEM_COST)
	state["has_face_engraving_card"] = true
	save_game()
	EventBus.post_auto_log(
		"%s เปิดใช้งาน บัตรสลักหน้าเจ้าพ่อ พร้อมอัปโหลดหน้าจริงโทน 2499!"% str(state.get("player_name", "ไอ้หนุ่มซอย 1")),
		"system"
	)
	return {"ok": true, "already_owned": false}


func save_custom_face_image(img: Image, crop_meta: Dictionary) -> Dictionary:
	if img == null or img.is_empty():
		return {"ok": false, "reason": "invalid_image"}
	var err: Error = img.save_png(CUSTOM_FACE_SAVE_PATH)
	if err != OK:
		return {"ok": false, "reason": "save_failed", "error_code": int(err)}
	state["has_face_engraving_card"] = true
	state["custom_face_enabled"] = true
	state["custom_face_path"] = CUSTOM_FACE_SAVE_PATH
	state["custom_face_crop"] = crop_meta.duplicate(true)
	state["hide_custom_face"] = false
	save_game()
	EventBus.custom_face_updated.emit(true, CUSTOM_FACE_SAVE_PATH, false)
	EventBus.post_auto_log(
		"%s สลักหน้าจริงโทนซีเปีย 2499 ลงอวาตาร์เรียบร้อย!"% str(state.get("player_name", "ไอ้หนุ่มซอย 1")),
		"system"
	)
	return {"ok": true, "path": CUSTOM_FACE_SAVE_PATH}


func set_hide_custom_face(hidden: bool, target_player_id: String = "") -> Dictionary:
	if target_player_id.is_empty() or target_player_id == "self":
		state["hide_custom_face"] = hidden
		save_game()
		EventBus.custom_face_updated.emit(
			bool(state.get("custom_face_enabled", false)),
			str(state.get("custom_face_path", "")),
			hidden
		)
		return {"ok": true, "target": "self", "hide_custom_face": hidden}

	var reports: Dictionary = state.get("reported_profiles", {})
	var rec: Dictionary = reports.get(target_player_id, {}) if reports.get(target_player_id, {}) is Dictionary else {}
	rec["hide_custom_face"] = hidden
	reports[target_player_id] = rec
	state["reported_profiles"] = reports

	for list_key in ["bounty_rich_list", "revenge_ledger", "active_biddings"]:
		var arr: Variant = state.get(list_key, [])
		if arr is Array:
			var items: Array = arr
			for i in range(items.size()):
				if items[i] is Dictionary:
					var item_d: Dictionary = items[i]
					var pid: String = str(item_d.get("player_id", item_d.get("target_id", "")))
					if pid == target_player_id:
						item_d["hide_custom_face"] = hidden
						items[i] = item_d
			state[list_key] = items

	save_game()
	EventBus.revenge_list_updated.emit()
	EventBus.bidding_updated.emit()
	return {"ok": true, "target": target_player_id, "hide_custom_face": hidden}


func report_player_custom_face(player_id: String, player_name: String, reason: String = "รูปไม่เหมาะสม") -> Dictionary:
	var reports: Dictionary = state.get("reported_profiles", {})
	var rec: Dictionary = reports.get(player_id, {}) if reports.get(player_id, {}) is Dictionary else {}
	rec["reported"] = true
	rec["reason"] = reason
	rec["reported_ts"] = int(Time.get_unix_time_from_system())
	reports[player_id] = rec
	state["reported_profiles"] = reports
	save_game()
	EventBus.post_auto_log(
		"ส่งรายงานรูปโปรไฟล์ของ %s ให้หัวหน้าซอย/แอดมินตรวจสอบแล้ว (%s)"% [player_name, reason],
		"system"
	)
	return {"ok": true, "player_id": player_id, "reason": reason}


func is_profile_face_hidden(player_id: String) -> bool:
	if player_id.is_empty() or player_id == "self":
		return bool(state.get("hide_custom_face", false))
	var reports: Dictionary = state.get("reported_profiles", {})
	if reports.has(player_id) and reports[player_id] is Dictionary:
		return bool((reports[player_id] as Dictionary).get("hide_custom_face", false))
	return false


# --- Day 7: Shop Fulfillment, Receipt Verification & Gem Utilities ---


func get_purchased_receipts() -> Array:
	var raw: Variant = state.get("purchased_receipts", [])
	return raw as Array if raw is Array else []


func has_receipt(receipt_id: String) -> bool:
	if receipt_id.is_empty():
		return false
	for entry in get_purchased_receipts():
		if entry is Dictionary and str((entry as Dictionary).get("receipt_id", "")) == receipt_id:
			return true
	return false


func apply_verified_shop_purchase(product_id: String, receipt_id: String, payment_method: String) -> Dictionary:
	var item_cfg: Dictionary = ConfigManager.get_shop_item_by_id(product_id)
	if item_cfg.is_empty():
		return {"ok": false, "reason": "unknown_product"}
	if has_receipt(receipt_id):
		return {"ok": false, "reason": "duplicate_receipt", "receipt_id": receipt_id}

	var grants: Dictionary = item_cfg.get("grants", {}) if item_cfg.get("grants", {}) is Dictionary else {}
	var granted_gems: int = int(grants.get("gems", 0))
	var unlocked_boss: bool = false
	var unlocked_face: bool = false

	if bool(grants.get("has_boss_card", false)):
		state["has_boss_card"] = true
		unlocked_boss = true
	if bool(grants.get("has_face_engraving_card", false)):
		state["has_face_engraving_card"] = true
		unlocked_face = true
	if granted_gems > 0:
		add_gems(granted_gems)

	var receipts: Array = get_purchased_receipts().duplicate(true)
	var receipt_record: Dictionary = {
		"receipt_id": receipt_id,
		"product_id": product_id,
		"product_name": str(item_cfg.get("name", product_id)),
		"payment_method": payment_method,
		"granted_gems": granted_gems,
		"unlocked_boss_card": unlocked_boss,
		"unlocked_face_card": unlocked_face,
		"timestamp": int(Time.get_unix_time_from_system()),
	}
	receipts.push_front(receipt_record)
	if receipts.size() > 50:
		receipts.resize(50)
	state["purchased_receipts"] = receipts
	recalculate_stats()
	save_game()

	var channel_label: String = "Telegram Stars" if payment_method == "telegram_stars" else "PromptPay"
	EventBus.shop_purchase_completed.emit(receipt_record)
	EventBus.post_auto_log(
		"%s ซื้อ [%s] สำเร็จผ่าน %s! (ใบเสร็จ #%s)"% [
			str(state.get("player_name", "ไอ้หนุ่มซอย 1")),
			str(item_cfg.get("name", product_id)),
			channel_label,
			receipt_id.right(8),
		],
		"shop"
	)
	return {"ok": true, "receipt": receipt_record}


func is_safe_shield_active() -> bool:
	return get_safe_shield_remaining_sec() > 0


func get_safe_shield_remaining_sec() -> int:
	var now_ts: int = int(Time.get_unix_time_from_system())
	var end_ts: int = int(state.get("safe_shield_until_ts", 0))
	return maxi(end_ts - now_ts, 0)


func buy_anti_steal_safe() -> Dictionary:
	var cfg: Dictionary = ConfigManager.get_shop_item_by_id("anti_steal_safe")
	var cost: int = int(cfg.get("gem_cost", 25))
	var duration_sec: int = int(cfg.get("duration_sec", 43200))
	if int(state.get("gems", 0)) < cost:
		return {"ok": false, "reason": "not_enough_gems", "cost": cost}
	add_gems(-cost)
	var now_ts: int = int(Time.get_unix_time_from_system())
	var base_ts: int = maxi(now_ts, int(state.get("safe_shield_until_ts", 0)))
	state["safe_shield_until_ts"] = base_ts + duration_sec
	save_game()
	EventBus.post_auto_log(
		"%s เปิดใช้งานตู้เซฟกันล้วง (-%d Gems)! ป้องกันหัวขโมยซอยอื่นนาน 12 ชม."% [
			str(state.get("player_name", "ไอ้หนุ่มซอย 1")),
			cost,
		],
		"shop"
	)
	return {"ok": true, "cost": cost, "shield_until_ts": int(state["safe_shield_until_ts"])}


func buy_soi_megaphone(custom_text: String = "") -> Dictionary:
	var cfg: Dictionary = ConfigManager.get_shop_item_by_id("soi_megaphone")
	var cost: int = int(cfg.get("gem_cost", 20))
	if int(state.get("gems", 0)) < cost:
		return {"ok": false, "reason": "not_enough_gems", "cost": cost}
	add_gems(-cost)
	state["megaphone_count"] = int(state.get("megaphone_count", 0)) + 1
	save_game()
	var msg: String = custom_text.strip_edges()
	if msg.is_empty():
		msg = "ใครเจ๋งจริงมาเจอกันปากซอย!"
	EventBus.post_auto_log(
		"[โทรโข่งทั้งจังหวัด] %s (%s): \"%s\""% [
			str(state.get("player_name", "ไอ้หนุ่มซอย 1")),
			str(state.get("province", "พระนคร")),
			msg,
		],
		"announcement"
	)
	return {"ok": true, "cost": cost, "megaphone_count": int(state["megaphone_count"]), "message": msg}


# --- Patch A: Gender Change Ticket, O(1) Idle/Offline, Item Shards & Duplicate Salvage ---


func buy_and_use_gender_change_ticket(new_gender: String) -> Dictionary:
	var valid_genders: Array[String] = ConfigManager.get_genders()
	var clean_gender: String = new_gender.strip_edges().to_lower()
	if not valid_genders.has(clean_gender):
		return {"ok": false, "reason": "invalid_gender"}
	var cur_gender: String = str(state.get("gender", "male")).strip_edges().to_lower()
	if clean_gender == cur_gender:
		return {"ok": false, "reason": "same_gender"}

	var cost: int = ConfigManager.get_gender_change_ticket_gems()
	if int(state.get("gems", 0)) < cost:
		return {"ok": false, "reason": "not_enough_gems", "cost": cost}

	add_gems(-cost)
	var preset: Dictionary = ConfigManager.get_starter_preset(clean_gender)
	state["gender"] = clean_gender
	state["base_character_id"] = str(preset.get("id", "%s_2499_starter" % clean_gender))
	# Stats and locked body parts are strictly preserved!
	recalculate_stats()
	save_game()
	EventBus.gender_changed.emit(clean_gender)
	EventBus.body_parts_changed.emit(state.get("body_parts", {}))
	var gdata: Dictionary = ConfigManager.get_gender_data(clean_gender)
	var g_name: String = str(gdata.get("name", clean_gender))
	EventBus.post_auto_log(
		"%s ใช้ [ตั๋วแปลงโฉม 2499] (-%d Gems) เปลี่ยนเพศเป็น [%s] (คงสถิติและชิ้นส่วนที่ล็อคไว้ครบ!)"% [
			str(state.get("player_name", "ไอ้หนุ่มซอย 1")),
			cost,
			g_name,
		],
		"system"
	)
	return {"ok": true, "gender": clean_gender, "gender_name": g_name, "cost": cost}


func calculate_idle_offline_reward(override_elapsed_sec: float = -1.0) -> Dictionary:
	var idle_cfg: Dictionary = ConfigManager.get_idle_offline_config()
	var now_ts: int = int(Time.get_unix_time_from_system())
	var has_pass: bool = bool(state.get("has_battle_pass", false))
	var max_offline_sec: float = float(idle_cfg.get("max_offline_sec_pass", 43200)) if has_pass else float(idle_cfg.get("max_offline_sec_free", 28800))
	var min_sec: float = float(idle_cfg.get("welcome_back_min_sec", 1800))
	var raw_elapsed: float = override_elapsed_sec
	if raw_elapsed < 0.0:
		var last_claim: int = int(state.get("last_claim_ts", int(state.get("last_save_ts", now_ts))))
		raw_elapsed = maxf(float(now_ts - last_claim), 0.0)
	var elapsed_sec: float = clampf(raw_elapsed, 0.0, max_offline_sec)
	if elapsed_sec <= 0.0:
		return {"ready": false, "elapsed_sec": 0.0}

	var tier_num: int = maxi(int(state.get("tier", 1)), 1)
	var stage_num: int = maxi(int(state.get("current_stage", 1)), 1)
	var stage_mult: float = 1.0 + float(stage_num - 1) * 0.25
	var idle_cash_pct: float = float(computed_stats.get("idle_cash_pct", 0.0))
	var cash_per_min: float = (40.0 * pow(float(tier_num), 1.45)) * stage_mult * (1.0 + idle_cash_pct)
	var exp_per_min: float = (18.0 * pow(float(tier_num), 1.25)) * stage_mult
	var elapsed_min: float = elapsed_sec / 60.0
	var cash_earned: int = maxi(int(round(cash_per_min * elapsed_min)), 1)
	var exp_earned: int = maxi(int(round(exp_per_min * elapsed_min)), 1)

	# Patch G: Offline idle grants Cash/EXP ONLY — zero automated pickpocket item/shard drops!
	var items: Array[Dictionary] = []

	return {
		"ready": elapsed_sec >= min_sec or override_elapsed_sec >= 0.0,
		"elapsed_sec": elapsed_sec,
		"max_offline_sec": max_offline_sec,
		"has_battle_pass": has_pass,
		"cash": cash_earned,
		"exp": exp_earned,
		"items": items,
		"automated_steal_disabled": true,
		"drop_rate_mult": 0.0,
		"cooldown_mult": float(idle_cfg.get("cooldown_mult", 5.0)),
		"max_items_per_claim": 0,
		"double_claim_gems_cost": int(idle_cfg.get("double_claim_gems_cost", 20)),
		"double_claim_allow_share": bool(idle_cfg.get("double_claim_allow_share", true)),
	}


func has_pending_idle_reward() -> bool:
	var pending: Variant = state.get("pending_idle_reward", {})
	return pending is Dictionary and bool((pending as Dictionary).get("ready", false))


func get_pending_idle_reward() -> Dictionary:
	var pending: Variant = state.get("pending_idle_reward", {})
	if pending is Dictionary:
		return (pending as Dictionary).duplicate(true)
	return {}


func trigger_idle_welcome_back_preview(elapsed_sec: float = 14400.0) -> Dictionary:
	var summary: Dictionary = calculate_idle_offline_reward(elapsed_sec)
	state["pending_idle_reward"] = summary
	EventBus.idle_reward_ready.emit(summary)
	return summary


func claim_idle_offline_reward(mode: String = "normal") -> Dictionary:
	var pending: Dictionary = get_pending_idle_reward()
	if not bool(pending.get("ready", false)):
		return {"ok": false, "reason": "no_pending_reward"}

	var doubled: bool = false
	var gems_spent: int = 0
	if mode == "double_gems":
		var cost: int = int(pending.get("double_claim_gems_cost", 20))
		if int(state.get("gems", 0)) < cost:
			return {"ok": false, "reason": "not_enough_gems", "cost": cost}
		add_gems(-cost)
		gems_spent = cost
		doubled = true
	elif mode == "double_share":
		var tg_bridge: Node = get_node_or_null("/root/TelegramBridge")
		if tg_bridge != null and tg_bridge.has_method("share_game_link"):
			tg_bridge.call("share_game_link", "ตื่นมาซอย 2499 รับทรัพย์ตอนหลับ x2!")
		doubled = true
	elif mode == "double_share_fb" or mode == "double_share_tg":
		doubled = true

	var mult: int = 2 if doubled else 1
	var final_cash: int = int(pending.get("cash", 0)) * mult
	var final_exp: int = int(pending.get("exp", 0)) * mult
	add_cash(final_cash)
	add_exp(final_exp, true)

	# Patch G: Offline idle grants Cash/EXP only (manual pickpocket required for items/shards)
	var granted_items: Array[Dictionary] = []

	state["last_claim_ts"] = int(Time.get_unix_time_from_system())
	state["pending_idle_reward"] = {}
	save_game()

	var result: Dictionary = {
		"ok": true,
		"mode": mode,
		"doubled": doubled,
		"gems_spent": gems_spent,
		"cash": final_cash,
		"exp": final_exp,
		"items": granted_items,
	}
	EventBus.idle_reward_claimed.emit(result, doubled)
	EventBus.post_auto_log(
		"ตื่นมาซอยเป็นไงบ้าง? รับ%s Cash +%d | EXP +%d (ไอเทม/Shard ดรอปจากการกดล้วงมือเท่านั้น)"% [
			" x2! " if doubled else " ",
			final_cash,
			final_exp,
		],
		"idle"
	)
	return result


func get_shards() -> Dictionary:
	var raw: Variant = state.get("shards", {})
	var d: Dictionary = raw as Dictionary if raw is Dictionary else {}
	return {
		"C": maxi(int(d.get("C", 0)), 0),
		"B": maxi(int(d.get("B", 0)), 0),
		"A": maxi(int(d.get("A", 0)), 0),
		"S": maxi(int(d.get("S", 0)), 0),
		"LEGEND": maxi(int(d.get("LEGEND", 0)), 0),
		"MYTHIC": maxi(int(d.get("MYTHIC", 0)), 0),
	}


func add_shards(shard_type: String, amount: int) -> void:
	var key: String = shard_type.strip_edges().to_upper()
	if not (key in ["C", "B", "A", "S", "LEGEND", "MYTHIC"]):
		return
	var shards: Dictionary = get_shards()
	shards[key] = maxi(int(shards.get(key, 0)) + amount, 0)
	state["shards"] = shards
	EventBus.shards_changed.emit(shards)


func get_enhance_stones() -> Dictionary:
	var raw: Variant = state.get("enhance_stones", {})
	var d: Dictionary = raw as Dictionary if raw is Dictionary else {}
	return {
		"C": maxi(int(d.get("C", 0)), 0),
		"B": maxi(int(d.get("B", 0)), 0),
		"A": maxi(int(d.get("A", 0)), 0),
		"S": maxi(int(d.get("S", 0)), 0),
		"LEGEND": maxi(int(d.get("LEGEND", 0)), 0),
		"MYTHIC": maxi(int(d.get("MYTHIC", 0)), 0),
	}


func get_enhance_stone_count(grade: String) -> int:
	var key: String = grade.strip_edges().to_upper()
	return int(get_enhance_stones().get(key, 0))


func add_enhance_stones(grade: String, amount: int) -> int:
	var key: String = grade.strip_edges().to_upper()
	if not (key in ["C", "B", "A", "S", "LEGEND", "MYTHIC"]):
		return 0
	var stones: Dictionary = get_enhance_stones()
	stones[key] = maxi(int(stones.get(key, 0)) + amount, 0)
	state["enhance_stones"] = stones
	EventBus.enhance_stones_changed.emit(stones)
	return int(stones[key])


func format_enhance_error_th(res: Dictionary) -> String:
	var msg: String = str(res.get("message_th", "")).strip_edges()
	if not msg.is_empty():
		return msg
	var reason: String = str(res.get("reason", ""))
	match reason:
		"not_enough_enhance_stones", "not_enough_shards":
			var sg: String = str(res.get("stone_grade", res.get("shard_type", "C")))
			var req: int = int(res.get("stones_cost", res.get("shards_cost", 1)))
			var have: int = int(res.get("stones_have", get_enhance_stone_count(sg)))
			return "หินตีบวกเกรด [%s] ไม่พอ (ต้องการ %d ก้อน • มี %d ก้อน • หาได้จากล้วงกระเป๋า / บอส / ร้านค้าซอย)" % [sg, req, have]
		"not_enough_cash":
			return "Cash ไม่พอ! ต้องการ %d Cash" % int(res.get("cash_cost", 0))
		"item_broken":
			return "อุปกรณ์ชำรุดอยู่ กรุณาซ่อมก่อนตีบวก"
		"max_enhance_reached":
			return "ตีบวกถึงระดับสูงสุดแล้ว!"
		"not_found":
			return "ไม่พบอุปกรณ์นี้ในกระเป๋า"
		_:
			return "ไม่สามารถตีบวกได้ในขณะนี้"


func format_merge_error_th(res: Dictionary) -> String:
	var msg: String = str(res.get("message_th", "")).strip_edges()
	if not msg.is_empty():
		return msg
	var reason: String = str(res.get("reason", ""))
	match reason:
		"not_enough_cash":
			return "Cash ไม่พอสำหรับผสมดาว! ต้องการ %d Cash" % int(res.get("cash_fee", 0))
		"item_broken":
			return "อุปกรณ์ชำรุดอยู่ ไม่สามารถผสมดาวได้"
		"max_star_reached":
			return "อุปกรณ์นี้ถึง 5 ดาวสูงสุดแล้ว!"
		"star_mismatch":
			return "ต้องใช้อุปกรณ์ชนิดเดียวกันและระดับดาวเท่ากัน 2 ชิ้น"
		"item_id_mismatch":
			return "ต้องใช้อุปกรณ์รุ่นเดียวกัน 2 ชิ้นในการผสมดาว"
		"not_found", "invalid_uids":
			return "ไม่พบชิ้นส่วนซ้ำที่พร้อมผสมดาวในกระเป๋า"
		_:
			return "ไม่สามารถผสมดาวได้ในขณะนี้"


func get_item_shards() -> Dictionary:
	var raw: Variant = state.get("item_shards", {})
	var out: Dictionary = {}
	if raw is Dictionary:
		for k in (raw as Dictionary).keys():
			var cnt: int = maxi(int((raw as Dictionary)[k]), 0)
			if cnt > 0:
				out[str(k)] = cnt
	return out


func get_item_shard_count(item_id: String) -> int:
	var clean_id: String = item_id.strip_edges()
	if clean_id.is_empty():
		return 0
	var raw: Variant = state.get("item_shards", {})
	if raw is Dictionary:
		return maxi(int((raw as Dictionary).get(clean_id, 0)), 0)
	return 0


func add_item_shards(item_id: String, amount: int) -> int:
	var clean_id: String = item_id.strip_edges()
	if clean_id.is_empty():
		return 0
	var raw: Variant = state.get("item_shards", {})
	var d: Dictionary = (raw as Dictionary).duplicate(true) if raw is Dictionary else {}
	var next_val: int = maxi(int(d.get(clean_id, 0)) + amount, 0)
	if next_val <= 0:
		d.erase(clean_id)
	else:
		d[clean_id] = next_val
	state["item_shards"] = d
	EventBus.item_shards_changed.emit(get_item_shards())
	EventBus.shards_changed.emit(get_shards())
	return next_val


func can_craft_item_from_item_shards(item_id: String) -> bool:
	var def: Dictionary = ConfigManager.get_equipment_catalog_item(item_id)
	if def.is_empty():
		return false
	var rar: String = str(def.get("rarity", "C")).to_upper()
	var req: int = ConfigManager.get_item_shard_required_count(rar)
	return get_item_shard_count(item_id) >= req


func craft_specific_item_from_shards(item_id: String) -> Dictionary:
	var clean_id: String = item_id.strip_edges()
	var def: Dictionary = ConfigManager.get_equipment_catalog_item(clean_id)
	if def.is_empty():
		return {"ok": false, "reason": "invalid_item_id"}
	var rar: String = str(def.get("rarity", "C")).to_upper()
	var req: int = ConfigManager.get_item_shard_required_count(rar)
	var cur: int = get_item_shard_count(clean_id)
	if cur < req:
		return {
			"ok": false,
			"reason": "not_enough_item_shards",
			"item_id": clean_id,
			"current": cur,
			"required": req,
		}
	add_item_shards(clean_id, -req)
	var crafted_item: Dictionary = ConfigManager.create_equipment_instance(clean_id)
	if crafted_item.is_empty():
		return {"ok": false, "reason": "craft_failed"}
	add_item_to_inventory(crafted_item)
	save_game()
	EventBus.badges_refresh_requested.emit()
	EventBus.post_auto_log(
		"หลอมเศษสำเร็จ! ได้ [%s] %s (ใช้เศษเฉพาะชิ้น %d/%d ชิ้น!)" % [
			rar,
			str(crafted_item.get("name_th", clean_id)),
			req,
			req,
		],
		"equipment"
	)
	return {
		"ok": true,
		"item_id": clean_id,
		"rarity": rar,
		"item": crafted_item,
		"shards_spent": req,
		"shards_remaining": get_item_shard_count(clean_id),
	}


func is_item_equipped(item_uid: String) -> bool:
	if item_uid.is_empty():
		return false
	var equip_dict: Dictionary = state.get("equipment", {})
	for slot_id in equip_dict.keys():
		var entry: Variant = equip_dict[slot_id]
		if entry is Dictionary and str((entry as Dictionary).get("uid", "")) == item_uid:
			return true
	return false


func _item_identity_key(item: Dictionary) -> String:
	var cid: String = str(item.get("catalog_id", "")).strip_edges()
	if not cid.is_empty():
		return cid
	return "%s_%s_%s" % [str(item.get("slot_id", "")), str(item.get("rarity", "C")), str(item.get("name", ""))]


func is_duplicate_inventory_item(item_uid: String) -> bool:
	if item_uid.is_empty() or is_item_equipped(item_uid):
		return false
	var inv: Array = state.get("inventory", [])
	var target_key: String = ""
	for entry in inv:
		if entry is Dictionary and str((entry as Dictionary).get("uid", "")) == item_uid:
			target_key = _item_identity_key(entry as Dictionary)
			break
	if target_key.is_empty():
		return false
	var count: int = 0
	for entry in inv:
		if entry is Dictionary and _item_identity_key(entry as Dictionary) == target_key:
			count += 1
	return count > 1


func salvage_item(item_uid: String, require_duplicate: bool = false) -> Dictionary:
	if is_item_equipped(item_uid):
		return {"ok": false, "reason": "item_equipped"}
	if require_duplicate and not is_duplicate_inventory_item(item_uid):
		return {"ok": false, "reason": "not_duplicate"}

	var inv: Array = state.get("inventory", [])
	var found_idx: int = -1
	var found_item: Dictionary = {}
	for i in range(inv.size()):
		if inv[i] is Dictionary and str((inv[i] as Dictionary).get("uid", "")) == item_uid:
			found_idx = i
			found_item = inv[i] as Dictionary
			break
	if found_idx < 0:
		return {"ok": false, "reason": "not_found"}

	var rarity: String = str(found_item.get("rarity", "C")).strip_edges().to_upper()
	var reward_cfg: Dictionary = ConfigManager.get_duplicate_salvage_reward(rarity)
	var cash_gained: int = int(reward_cfg.get("cash", 0))
	var shard_type: String = str(reward_cfg.get("shard_type", "")).strip_edges().to_upper()
	var shard_amt: int = int(reward_cfg.get("amount", 0))
	if cash_gained <= 0 and shard_amt <= 0:
		if rarity == "MYTHIC":
			shard_type = "MYTHIC"
			shard_amt = 25
		else:
			cash_gained = 500

	inv.remove_at(found_idx)
	state["inventory"] = inv
	if cash_gained > 0:
		add_cash(cash_gained)
	if shard_amt > 0 and not shard_type.is_empty():
		add_shards(shard_type, shard_amt)

	save_game()
	EventBus.inventory_changed.emit(inv)
	var reward_desc: String = "+%d Cash" % cash_gained if cash_gained > 0 else "+%d %s Shards" % [shard_amt, shard_type]
	EventBus.post_auto_log(
		"ย่อยไอเทม [%s] %s สำเร็จ (%s)"% [rarity, str(found_item.get("name", "")), reward_desc],
		"equipment"
	)
	return {
		"ok": true,
		"rarity": rarity,
		"cash_gained": cash_gained,
		"shard_type": shard_type,
		"shard_amount": shard_amt,
	}


func salvage_all_duplicates() -> Dictionary:
	var inv: Array = state.get("inventory", [])
	var seen_keys: Dictionary = {}
	var to_salvage_uids: Array[String] = []

	# Keep equipped items first so they always count as the kept copy
	for entry in inv:
		if entry is Dictionary:
			var uid: String = str((entry as Dictionary).get("uid", ""))
			if is_item_equipped(uid):
				seen_keys[_item_identity_key(entry as Dictionary)] = true

	for entry in inv:
		if not (entry is Dictionary):
			continue
		var item_d: Dictionary = entry as Dictionary
		var uid: String = str(item_d.get("uid", ""))
		if is_item_equipped(uid):
			continue
		var key: String = _item_identity_key(item_d)
		if seen_keys.has(key):
			to_salvage_uids.append(uid)
		else:
			seen_keys[key] = true

	var total_cash: int = 0
	var total_shards: Dictionary = {"S": 0, "LEGEND": 0, "MYTHIC": 0}
	var salvaged_count: int = 0
	for uid in to_salvage_uids:
		var res: Dictionary = salvage_item(uid, false)
		if bool(res.get("ok", false)):
			salvaged_count += 1
			total_cash += int(res.get("cash_gained", 0))
			var stype: String = str(res.get("shard_type", ""))
			var samt: int = int(res.get("shard_amount", 0))
			if samt > 0 and total_shards.has(stype):
				total_shards[stype] = int(total_shards[stype]) + samt

	return {
		"ok": salvaged_count > 0,
		"salvaged_count": salvaged_count,
		"total_cash": total_cash,
		"total_shards": total_shards,
	}


func craft_item_from_shards(target_rarity: String, chosen_slot_id: String = "") -> Dictionary:
	var rarity_key: String = target_rarity.strip_edges().to_upper()
	var recipe: Dictionary = ConfigManager.get_shard_craft_recipe(rarity_key)
	if recipe.is_empty():
		return {"ok": false, "reason": "invalid_recipe"}

	var shards_req: int = maxi(int(recipe.get("shards_req", 30)), 1)
	var cash_fee: int = maxi(int(recipe.get("cash_fee", 0)), 0)
	var can_choose_slot: bool = bool(recipe.get("choose_slot", false))

	var shards: Dictionary = get_shards()
	if int(shards.get(rarity_key, 0)) < shards_req:
		return {"ok": false, "reason": "not_enough_shards", "shards_req": shards_req, "message_th": "เศษเกรด [%s] ไม่พอหลอม! ต้องการ %d เศษ" % [rarity_key, shards_req]}
	if int(state.get("cash", 0)) < cash_fee:
		return {"ok": false, "reason": "not_enough_cash", "cash_fee": cash_fee, "message_th": "Cash ไม่พอสำหรับหลอมไอเทม! ต้องการ %d Cash" % cash_fee}

	var slot_to_craft: String = ""
	var norm_choice: String = ConfigManager.normalize_equipment_category(chosen_slot_id)
	if can_choose_slot and not norm_choice.is_empty():
		slot_to_craft = norm_choice

	add_shards(rarity_key, -shards_req)
	if cash_fee > 0:
		add_cash(-cash_fee)

	var crafted_item: Dictionary = ConfigManager.generate_random_equipment_item(slot_to_craft, rarity_key)
	if crafted_item.is_empty():
		return {"ok": false, "reason": "craft_failed"}

	add_item_to_inventory(crafted_item)
	save_game()
	EventBus.post_auto_log(
		"หลอม Shard สำเร็จ! ได้ [%s] %s (ใช้ %d %s Shards + %d Cash)"% [
			rarity_key,
			str(crafted_item.get("name", "")),
			shards_req,
			rarity_key,
			cash_fee,
		],
		"equipment"
	)
	return {
		"ok": true,
		"rarity": rarity_key,
		"item": crafted_item,
		"shards_spent": shards_req,
		"cash_spent": cash_fee,
	}


# ==============================================================================
# PATCH B: Cash Sinks, Safe, Turf Businesses, Codex, Arena, Territory War,
#          Soi Boss 20:00 TH, Daily Chat/Share, Daily Quests & Battle Pass
# ==============================================================================

func _get_today_key() -> String:
	var dt: Dictionary = Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(dt.get("year", 2026)), int(dt.get("month", 1)), int(dt.get("day", 1))]


# --- 1A. Stat Training & Passive Mastery (Patch E: Integer +1 Stat Level & Stat EXP) ---

const BASE_STAT_KEYS: Array[String] = ["PWR", "DEF", "DEX", "AGI", "LCK", "AURA"]


func _normalize_stat_key(stat_key: String) -> String:
	var k: String = stat_key.strip_edges().to_upper()
	if k == "CHA":
		return "DEF"
	return k


func _ensure_stat_mastery_initialized() -> void:
	var raw_var: Variant = state.get("stat_mastery", {})
	var mastery: Dictionary = raw_var as Dictionary if raw_var is Dictionary else {}
	var training_var: Variant = state.get("stat_training_levels", {})
	var training: Dictionary = training_var as Dictionary if training_var is Dictionary else {}
	var changed: bool = not (raw_var is Dictionary)
	for skey in BASE_STAT_KEYS:
		var entry_var: Variant = mastery.get(skey, null)
		if not (entry_var is Dictionary):
			var migrated_lv: int = 1 + maxi(int(training.get(skey, 0)), 0)
			mastery[skey] = {"level": migrated_lv, "exp": 0}
			changed = true
		else:
			var ed: Dictionary = entry_var as Dictionary
			if not ed.has("level"):
				ed["level"] = 1 + maxi(int(training.get(skey, 0)), 0)
				changed = true
			if not ed.has("exp"):
				ed["exp"] = 0
				changed = true
			mastery[skey] = ed
	if changed:
		state["stat_mastery"] = mastery


func get_stat_exp_to_next(stat_level: int) -> int:
	return ConfigManager.get_stat_exp_to_next(stat_level)


func get_stat_mastery(stat_key: String) -> Dictionary:
	var clean_key: String = _normalize_stat_key(stat_key)
	_ensure_stat_mastery_initialized()
	var mastery: Dictionary = state.get("stat_mastery", {}) as Dictionary
	var entry: Dictionary = mastery.get(clean_key, {"level": 1, "exp": 0}) as Dictionary
	var lv: int = maxi(int(entry.get("level", 1)), 1)
	var exp_val: int = maxi(int(entry.get("exp", 0)), 0)
	return {
		"stat_key": clean_key,
		"level": lv,
		"exp": exp_val,
		"exp_to_next": get_stat_exp_to_next(lv),
	}


func get_stat_mastery_level(stat_key: String) -> int:
	return int(get_stat_mastery(stat_key).get("level", 1))


func get_stat_training_level(stat_key: String) -> int:
	var clean_key: String = _normalize_stat_key(stat_key)
	var training_var: Variant = state.get("stat_training_levels", {})
	if training_var is Dictionary:
		return maxi(int((training_var as Dictionary).get(clean_key, 0)), 0)
	return 0


func get_stat_training_cost(stat_key: String) -> int:
	var cfg: Dictionary = ConfigManager.get_stat_training_config()
	var base_cost: float = float(cfg.get("base_cost", 2500.0))
	var mult: float = float(cfg.get("cost_multiplier", 1.35))
	var lv: int = get_stat_training_level(stat_key)
	return maxi(int(round(base_cost * pow(mult, float(lv)))), 100)


func add_stat_exp(stat_key: String, amount: int) -> Dictionary:
	var clean_key: String = _normalize_stat_key(stat_key)
	if not (clean_key in BASE_STAT_KEYS):
		return {"ok": false, "reason": "invalid_stat"}
	if amount <= 0:
		var snap: Dictionary = get_stat_mastery(clean_key)
		snap["ok"] = true
		snap["gained"] = 0
		snap["levels_up"] = 0
		return snap

	_ensure_stat_mastery_initialized()
	var mastery: Dictionary = state.get("stat_mastery", {}) as Dictionary
	var entry: Dictionary = mastery.get(clean_key, {"level": 1, "exp": 0}) as Dictionary
	var prev_lv: int = maxi(int(entry.get("level", 1)), 1)
	var lv: int = prev_lv
	var exp_val: int = maxi(int(entry.get("exp", 0)), 0) + amount
	var levels_up: int = 0
	var req: int = get_stat_exp_to_next(lv)
	while exp_val >= req:
		exp_val -= req
		lv += 1
		levels_up += 1
		req = get_stat_exp_to_next(lv)
	entry["level"] = lv
	entry["exp"] = exp_val
	mastery[clean_key] = entry
	state["stat_mastery"] = mastery

	var milestone_hit: int = _detect_milestone_crossed(prev_lv, lv)
	var milestone_mult: int = ConfigManager.compute_milestone_multiplier(lv)
	if levels_up > 0:
		recalculate_stats()
		save_game()
		var total_val: int = int(computed_stats.get(clean_key, lv))
		EventBus.stat_mastery_leveled_up.emit(clean_key, lv, total_val)
		if milestone_hit > 0:
			EventBus.milestone_x2_reached.emit("stat", clean_key, milestone_hit, milestone_mult)
			EventBus.post_auto_log("ปลดล็อกขั้นทอง! %s แตะ Lv.%d พลังพุ่งถาวร x%d!" % [clean_key, milestone_hit, milestone_mult], "milestone")
		EventBus.cash_sinks_updated.emit()

	return {
		"ok": true,
		"stat_key": clean_key,
		"gained": amount,
		"levels_up": levels_up,
		"level": lv,
		"exp": exp_val,
		"exp_to_next": req,
		"milestone_hit": milestone_hit,
		"milestone_mult": milestone_mult,
		"total_value": int(computed_stats.get(clean_key, lv)),
	}


func get_player_max_hp() -> int:
	if computed_stats.has("max_hp"):
		return maxi(int(computed_stats["max_hp"]), 120)
	var lv: int = maxi(int(state.get("level", 1)), 1)
	var pwr: int = int(computed_stats.get("PWR", 1))
	var def_v: int = int(computed_stats.get("DEF", 1))
	return maxi(120 + (maxi(lv - 1, 0) * 16) + (pwr * 18) + (def_v * 28), 120)


func get_stat_effect_summary(stat_key: String) -> String:
	var clean_key: String = _normalize_stat_key(stat_key)
	var val: int = int(computed_stats.get(clean_key, 0))
	match clean_key:
		"PWR":
			return "ATK +%d • HP +%d • สกิล +%.1f%%" % [val * 8, val * 18, float(val) * 0.5]
		"DEF":
			var flat_d: float = float(computed_stats.get("def_value", float(val) * 4.0))
			var dr_pct: float = float(computed_stats.get("def_damage_reduction_pct", 0.0)) * 100.0
			var thorns_pct: float = float(computed_stats.get("thorns_reflect_pct", 0.0)) * 100.0
			return "DEF +%.0f (ลด %.1f%%) • HP +%d • สะท้อน %.1f%%" % [flat_d, dr_pct, val * 28, thorns_pct]
		"DEX":
			var pen_pct: float = float(computed_stats.get("armor_pen_pct", float(val) * 0.005)) * 100.0
			return "แม่น +%.0f%% • Min +%d • เจาะเกราะ %.1f%%" % [float(val) * 1.0, val * 3, pen_pct]
		"AGI":
			var eff_aps: float = float(computed_stats.get("effective_aps", minf(0.95 + float(val) * 0.04, 3.5)))
			var aspd_cap_v: float = float(computed_stats.get("aspd_cap", 3.5))
			var evade_p: float = float(computed_stats.get("evade_pct", 0.0)) * 100.0
			return "ตีไว %.2f/%.1f/วิ • หลบ %.1f%% • ลด CD ล้วง" % [eff_aps, aspd_cap_v, evade_p]
		"LCK":
			var cash_p: float = float(val) * 3.0
			return "คริ +%.1f%% • คริแรง +%.1f%% • Cash +%.0f%%" % [float(val) * 0.7, float(val) * 1.5, cash_p]
		"AURA":
			var sk_pct: float = float(val) * 2.5
			var cdr_pct: float = float(computed_stats.get("skill_cdr_pct", 0.0)) * 100.0
			var crew_pct: float = float(computed_stats.get("crew_merc_dmg_bonus_pct", float(val) * 0.008)) * 100.0
			return "สกิล +%.1f%% • CD -%.1f%% • ลูกน้อง/รับจ้าง +%.1f%%" % [sk_pct, cdr_pct, crew_pct]
	return ""


func train_base_stat(stat_key: String) -> Dictionary:
	var clean_key: String = _normalize_stat_key(stat_key)
	if not (clean_key in BASE_STAT_KEYS):
		return {"ok": false, "reason": "invalid_stat"}

	_ensure_stat_mastery_initialized()
	var mastery_chk: Dictionary = state.get("stat_mastery", {}) as Dictionary
	var entry_chk: Dictionary = mastery_chk.get(clean_key, {"level": 1, "exp": 0}) as Dictionary
	var cur_base_lv: int = maxi(int(entry_chk.get("level", 1)), 1)
	var max_base: int = ConfigManager.get_stat_base_max()
	if cur_base_lv >= max_base:
		return {"ok": false, "reason": "stat_maxed", "max_base": max_base, "stat_level": cur_base_lv}

	var cost: int = get_stat_training_cost(clean_key)
	if int(state.get("cash", 0)) < cost:
		return {"ok": false, "reason": "not_enough_cash", "cost": cost}

	var training_var: Variant = state.get("stat_training_levels", {})
	var training_dict: Dictionary = training_var as Dictionary if training_var is Dictionary else {}
	var new_train_lv: int = maxi(int(training_dict.get(clean_key, 0)), 0) + 1
	training_dict[clean_key] = new_train_lv
	state["stat_training_levels"] = training_dict

	var mastery: Dictionary = state.get("stat_mastery", {}) as Dictionary
	var entry: Dictionary = mastery.get(clean_key, {"level": 1, "exp": 0}) as Dictionary
	var prev_lv: int = maxi(int(entry.get("level", 1)), 1)
	var new_stat_lv: int = mini(prev_lv + 1, max_base)
	entry["level"] = new_stat_lv
	mastery[clean_key] = entry
	state["stat_mastery"] = mastery

	add_cash(-cost)
	recalculate_stats()
	var total_val: int = int(computed_stats.get(clean_key, new_stat_lv))
	var milestone_hit: int = _detect_milestone_crossed(prev_lv, new_stat_lv)
	var milestone_mult: int = ConfigManager.compute_milestone_multiplier(new_stat_lv)
	progress_daily_quest("dq_spend", 1)
	save_game()
	EventBus.stat_mastery_leveled_up.emit(clean_key, new_stat_lv, total_val)
	if milestone_hit > 0:
		EventBus.milestone_x2_reached.emit("stat", clean_key, milestone_hit, milestone_mult)
		EventBus.post_auto_log("ปลดล็อกขั้นทอง! %s แตะ Lv.%d พลังพุ่งถาวร x%d!" % [clean_key, milestone_hit, milestone_mult], "milestone")
	EventBus.cash_sinks_updated.emit()
	return {
		"ok": true,
		"stat_key": clean_key,
		"new_level": new_train_lv,
		"stat_level": new_stat_lv,
		"milestone_hit": milestone_hit,
		"milestone_mult": milestone_mult,
		"total_value": total_val,
		"cost_paid": cost,
		"next_cost": get_stat_training_cost(clean_key),
	}


# --- 1B. Corner Shop Buffs (4 buffs from cash_sinks.corner_shop_buffs) ---

func get_corner_shop_buff_remaining(buff_id: String) -> float:
	var buffs_var: Variant = state.get("corner_shop_buffs", {})
	if not (buffs_var is Dictionary):
		return 0.0
	var end_ts: int = int((buffs_var as Dictionary).get(buff_id, 0))
	var now_ts: int = int(Time.get_unix_time_from_system())
	return maxf(float(end_ts - now_ts), 0.0)


func is_corner_shop_buff_active(buff_id: String) -> bool:
	return get_corner_shop_buff_remaining(buff_id) > 0.0


func buy_corner_shop_buff(buff_id: String) -> Dictionary:
	var buff_cfg: Dictionary = ConfigManager.get_corner_shop_buff_data(buff_id)
	if buff_cfg.is_empty():
		return {"ok": false, "reason": "invalid_buff"}

	var cash_cost: int = maxi(int(buff_cfg.get("cash_cost", 0)), 0)
	if int(state.get("cash", 0)) < cash_cost:
		return {"ok": false, "reason": "not_enough_cash", "cost": cash_cost}

	add_cash(-cash_cost)
	var dur: int = maxi(int(buff_cfg.get("duration_sec", 0)), 0)
	var now_ts: int = int(Time.get_unix_time_from_system())
	var effect_id: String = str(buff_cfg.get("effect", ""))

	if effect_id == "clear_injury_instant":
		state["steal_cooldown_end_ts"] = 0.0
		var active_b: Variant = state.get("active_buffs", {})
		if active_b is Dictionary:
			(active_b as Dictionary).erase("injured_until_ts")
	elif dur > 0:
		var buffs_var: Variant = state.get("corner_shop_buffs", {})
		var buffs_dict: Dictionary = buffs_var as Dictionary if buffs_var is Dictionary else {}
		var cur_end: int = maxi(int(buffs_dict.get(buff_id, now_ts)), now_ts)
		buffs_dict[buff_id] = cur_end + dur
		state["corner_shop_buffs"] = buffs_dict

	recalculate_stats()
	progress_daily_quest("dq_spend", 1)
	save_game()
	EventBus.cash_sinks_updated.emit()
	EventBus.post_auto_log("ซื้อ %s (-%d Cash)"% [str(buff_cfg.get("name", buff_id)), cash_cost], "cash_sink")
	return {"ok": true, "buff": buff_cfg, "cost_paid": cash_cost, "remaining_sec": get_corner_shop_buff_remaining(buff_id)}


# --- 1C. Safe Deposit (5% fee from constants.safe_deposit_fee_pct) ---

func get_safe_cash() -> int:
	return maxi(int(state.get("safe_cash", 0)), 0)


func deposit_to_safe(amount: int) -> Dictionary:
	var req_amt: int = maxi(amount, 0)
	if req_amt <= 0:
		return {"ok": false, "reason": "invalid_amount"}
	if int(state.get("cash", 0)) < req_amt:
		return {"ok": false, "reason": "not_enough_cash"}

	var fee_pct: float = ConfigManager.get_safe_deposit_fee_pct()
	var fee: int = maxi(int(round(float(req_amt) * fee_pct)), 0)
	var net_deposit: int = maxi(req_amt - fee, 0)
	add_cash(-req_amt)
	state["safe_cash"] = get_safe_cash() + net_deposit
	save_game()
	EventBus.safe_bank_changed.emit(get_safe_cash())
	EventBus.cash_sinks_updated.emit()
	return {"ok": true, "gross": req_amt, "fee": fee, "fee_pct": fee_pct, "net_deposited": net_deposit, "safe_cash": get_safe_cash()}


func withdraw_from_safe(amount: int) -> Dictionary:
	var req_amt: int = maxi(amount, 0)
	if req_amt <= 0:
		return {"ok": false, "reason": "invalid_amount"}
	if get_safe_cash() < req_amt:
		return {"ok": false, "reason": "not_enough_safe_cash"}

	state["safe_cash"] = get_safe_cash() - req_amt
	add_cash(req_amt)
	save_game()
	EventBus.safe_bank_changed.emit(get_safe_cash())
	EventBus.cash_sinks_updated.emit()
	return {"ok": true, "withdrawn": req_amt, "safe_cash": get_safe_cash()}


# --- 1D. Turf Businesses (5 businesses: Cash/min + stat every 10 lv + sabotage/repair) ---

func get_turf_business_state(biz_id: String) -> Dictionary:
	var all_var: Variant = state.get("turf_businesses", {})
	var all_dict: Dictionary = all_var as Dictionary if all_var is Dictionary else {}
	var now_ts: int = int(Time.get_unix_time_from_system())
	if not all_dict.has(biz_id) or not (all_dict[biz_id] is Dictionary):
		return {"level": 0, "damaged": false, "last_claim_ts": now_ts}
	return (all_dict[biz_id] as Dictionary).duplicate(true)


func get_turf_business_upgrade_cost(biz_id: String) -> int:
	var cfg: Dictionary = ConfigManager.get_turf_business_data(biz_id)
	if cfg.is_empty():
		return 0
	var base_cost: float = float(cfg.get("base_cost", 2000.0))
	var bstate: Dictionary = get_turf_business_state(biz_id)
	var lv: int = maxi(int(bstate.get("level", 0)), 0)
	return maxi(int(round(base_cost * pow(1.35, float(lv)))), 1)


func get_turf_business_repair_cost(biz_id: String) -> int:
	var cfg: Dictionary = ConfigManager.get_turf_business_data(biz_id)
	var bstate: Dictionary = get_turf_business_state(biz_id)
	var lv: int = maxi(int(bstate.get("level", 1)), 1)
	var base_cost: float = float(cfg.get("base_cost", 2000.0))
	return maxi(int(round(base_cost * 0.25 * (1.0 + float(lv) * 0.1))), 100)


func upgrade_turf_business(biz_id: String) -> Dictionary:
	var cfg: Dictionary = ConfigManager.get_turf_business_data(biz_id)
	if cfg.is_empty():
		return {"ok": false, "reason": "invalid_business"}
	var cost: int = get_turf_business_upgrade_cost(biz_id)
	if int(state.get("cash", 0)) < cost:
		return {"ok": false, "reason": "not_enough_cash", "cost": cost}

	var all_var: Variant = state.get("turf_businesses", {})
	var all_dict: Dictionary = all_var as Dictionary if all_var is Dictionary else {}
	var bstate: Dictionary = get_turf_business_state(biz_id)
	var new_lv: int = int(bstate.get("level", 0)) + 1
	bstate["level"] = new_lv
	if new_lv == 1:
		bstate["last_claim_ts"] = int(Time.get_unix_time_from_system())
	all_dict[biz_id] = bstate
	state["turf_businesses"] = all_dict

	add_cash(-cost)
	recalculate_stats()
	progress_daily_quest("dq_spend", 1)
	save_game()
	EventBus.cash_sinks_updated.emit()
	return {"ok": true, "biz_id": biz_id, "new_level": new_lv, "cost_paid": cost, "milestone_reached": (new_lv % 10 == 0)}


func collect_turf_businesses(extra_elapsed_sec: float = 0.0) -> Dictionary:
	var all_var: Variant = state.get("turf_businesses", {})
	var all_dict: Dictionary = all_var as Dictionary if all_var is Dictionary else {}
	var now_ts: int = int(Time.get_unix_time_from_system())
	var total_cash: int = 0
	var per_biz: Dictionary = {}

	for cfg in ConfigManager.get_turf_businesses():
		var bid: String = str(cfg.get("id", ""))
		var bstate: Dictionary = get_turf_business_state(bid)
		var lv: int = int(bstate.get("level", 0))
		if lv <= 0:
			continue
		var last_ts: int = int(bstate.get("last_claim_ts", now_ts))
		var elapsed_sec: float = maxf(float(now_ts - last_ts), 0.0) + maxf(extra_elapsed_sec, 0.0)
		var elapsed_min: float = minf(elapsed_sec / 60.0, 720.0)
		var base_cpm: float = float(cfg.get("cash_per_min", 30.0))
		var mult: float = 0.25 if bool(bstate.get("damaged", false)) else 1.0
		var earned: int = int(floor(base_cpm * float(lv) * elapsed_min * mult))
		if earned > 0:
			total_cash += earned
			per_biz[bid] = earned
			bstate["last_claim_ts"] = now_ts
			all_dict[bid] = bstate

	state["turf_businesses"] = all_dict
	if total_cash > 0:
		add_cash(total_cash)
		save_game()
		EventBus.cash_sinks_updated.emit()
	return {"ok": true, "total_cash": total_cash, "per_biz": per_biz}


func sabotage_turf_business(biz_id: String) -> Dictionary:
	var cfg: Dictionary = ConfigManager.get_turf_business_data(biz_id)
	if cfg.is_empty():
		return {"ok": false, "reason": "invalid_business"}
	var all_var: Variant = state.get("turf_businesses", {})
	var all_dict: Dictionary = all_var as Dictionary if all_var is Dictionary else {}
	var bstate: Dictionary = get_turf_business_state(biz_id)
	bstate["damaged"] = true
	all_dict[biz_id] = bstate
	state["turf_businesses"] = all_dict
	save_game()
	EventBus.cash_sinks_updated.emit()
	EventBus.post_auto_log("ร้าน %s โดนป่วน! รายได้ลดเหลือ 25%% รีบกดซ่อมด้วย Cash"% str(cfg.get("name", biz_id)), "cash_sink")
	return {"ok": true, "biz_id": biz_id, "damaged": true}


func repair_turf_business(biz_id: String) -> Dictionary:
	var cfg: Dictionary = ConfigManager.get_turf_business_data(biz_id)
	if cfg.is_empty():
		return {"ok": false, "reason": "invalid_business"}
	var bstate: Dictionary = get_turf_business_state(biz_id)
	if not bool(bstate.get("damaged", false)):
		return {"ok": false, "reason": "not_damaged"}
	var cost: int = get_turf_business_repair_cost(biz_id)
	if int(state.get("cash", 0)) < cost:
		return {"ok": false, "reason": "not_enough_cash", "cost": cost}
	add_cash(-cost)
	bstate["damaged"] = false
	var all_var: Variant = state.get("turf_businesses", {})
	var all_dict: Dictionary = all_var as Dictionary if all_var is Dictionary else {}
	all_dict[biz_id] = bstate
	state["turf_businesses"] = all_dict
	save_game()
	EventBus.cash_sinks_updated.emit()
	EventBus.post_auto_log("ซ่อมร้าน %s เรียบร้อย! (-%d Cash)"% [str(cfg.get("name", biz_id)), cost], "cash_sink")
	return {"ok": true, "biz_id": biz_id, "cost_paid": cost}


func help_repair_friend_shop(friend_name: String = "เพื่อนซอย 1") -> Dictionary:
	var reward_cash: int = 250
	add_cash(reward_cash)
	progress_daily_quest("dq_help", 1)
	save_game()
	EventBus.post_auto_log("%s ช่วยซ่อมร้านให้ %s รับน้ำใจ +%d Cash"% [str(state.get("player_name", "เรา")), friend_name, reward_cash], "social")
	return {"ok": true, "friend_name": friend_name, "reward_cash": reward_cash}


# --- 2A. Codex (Account-wide permanent stat bonus even when unequipped) ---

func register_codex_unlock(category: String, entry_id: String) -> bool:
	var cat: String = category.strip_edges().to_lower()
	var clean_id: String = entry_id.strip_edges()
	if clean_id.is_empty() or not (cat in ["items", "amulets", "body_parts", "occupations"]):
		return false
	var codex_var: Variant = state.get("codex_unlocked", {})
	var codex_dict: Dictionary = codex_var as Dictionary if codex_var is Dictionary else {"items": [], "amulets": [], "body_parts": [], "occupations": []}
	var list_var: Variant = codex_dict.get(cat, [])
	var arr: Array = list_var as Array if list_var is Array else []
	if arr.has(clean_id):
		return false
	arr.append(clean_id)
	codex_dict[cat] = arr
	state["codex_unlocked"] = codex_dict
	recalculate_stats()
	var total: int = get_codex_total_unlocked()
	EventBus.codex_updated.emit(total)
	return true


func sync_codex_from_current_state() -> int:
	var newly_added: int = 0
	var inv_var: Variant = state.get("inventory", [])
	if inv_var is Array:
		for item in (inv_var as Array):
			if item is Dictionary:
				var item_d: Dictionary = item as Dictionary
				var cid: String = str(item_d.get("id", item_d.get("catalog_id", item_d.get("name", ""))))
				if register_codex_unlock("items", cid):
					newly_added += 1
				var cat_id: String = ConfigManager.normalize_equipment_category(str(item_d.get("category", item_d.get("slot_id", ""))))
				if cat_id == "amulet" and register_codex_unlock("amulets", cid):
					newly_added += 1
	var eq_var: Variant = state.get("equipment", {})
	if eq_var is Dictionary:
		for s in (eq_var as Dictionary).keys():
			var item_v: Variant = (eq_var as Dictionary)[s]
			if item_v is Dictionary and not (item_v as Dictionary).is_empty():
				var item_d: Dictionary = item_v as Dictionary
				var cid: String = str(item_d.get("id", item_d.get("catalog_id", item_d.get("name", ""))))
				if register_codex_unlock("items", cid):
					newly_added += 1
				var cat_id: String = ConfigManager.normalize_equipment_category(str(item_d.get("category", item_d.get("slot_id", s))))
				if cat_id == "amulet" and register_codex_unlock("amulets", cid):
					newly_added += 1
	var bp_var: Variant = state.get("body_parts", {})
	if bp_var is Dictionary:
		for s in (bp_var as Dictionary).keys():
			var p_v: Variant = (bp_var as Dictionary)[s]
			if p_v is Dictionary and not (p_v as Dictionary).is_empty():
				var pid: String = str((p_v as Dictionary).get("id", ""))
				if register_codex_unlock("body_parts", pid):
					newly_added += 1
	var occ_id: String = str(state.get("occupation_id", ""))
	if not occ_id.is_empty():
		if register_codex_unlock("occupations", occ_id):
			newly_added += 1
	var sec_var: Variant = state.get("unlocked_secret_occupations", [])
	if sec_var is Array:
		for sid in (sec_var as Array):
			if register_codex_unlock("occupations", str(sid)):
				newly_added += 1
	return newly_added


func get_codex_total_unlocked() -> int:
	var codex_var: Variant = state.get("codex_unlocked", {})
	if not (codex_var is Dictionary):
		return 0
	var d: Dictionary = codex_var as Dictionary
	return (d.get("items", []) as Array).size() + (d.get("body_parts", []) as Array).size() + (d.get("occupations", []) as Array).size()


func get_codex_summary() -> Dictionary:
	sync_codex_from_current_state()
	var codex_var: Variant = state.get("codex_unlocked", {})
	var d: Dictionary = codex_var as Dictionary if codex_var is Dictionary else {}
	var items_arr: Array = (d.get("items", []) as Array).duplicate()
	var amulets_arr: Array = (d.get("amulets", []) as Array).duplicate()
	var parts_arr: Array = (d.get("body_parts", []) as Array).duplicate()
	var occs_arr: Array = (d.get("occupations", []) as Array).duplicate()
	return {
		"items": items_arr,
		"amulets": amulets_arr,
		"body_parts": parts_arr,
		"occupations": occs_arr,
		"items_total": ConfigManager.get_equipment_total_assets(),
		"amulets_total": ConfigManager.get_amulet_catalog().size(),
		"amulet_altar_bonus_pct": get_amulet_altar_bonus_pct(),
		"body_parts_total": int((ConfigManager._config.get("body_parts", {}) as Dictionary).get("total_assets", 66)),
		"occupations_total": ConfigManager.get_all_occupations().size() + ConfigManager.get_all_secret_occupations().size(),
		"permanent_bonus": {
			"PWR": float(items_arr.size()) * 1.0,
			"DEX": float(items_arr.size()) * 0.5,
			"DEF": float(parts_arr.size()) * 1.0,
			"AGI": float(parts_arr.size()) * 0.5,
			"AURA": float(occs_arr.size()) * 2.0,
			"LCK": float(occs_arr.size()) * 1.0,
		},
	}


# --- 2B. Boxing Arena (PvE Infinite Tower 1-100+ & PvP Arena 5 tickets/day) ---

func ensure_arena_daily_reset() -> void:
	var arena_var: Variant = state.get("boxing_arena", {})
	var arena: Dictionary = arena_var as Dictionary if arena_var is Dictionary else {}
	var today: String = _get_today_key()
	if str(arena.get("pvp_last_day", "")) != today:
		arena["pvp_tickets"] = ConfigManager.get_arena_daily_tickets()
		arena["pvp_last_day"] = today
		state["boxing_arena"] = arena


func get_boxing_arena_status() -> Dictionary:
	ensure_arena_daily_reset()
	var arena_var: Variant = state.get("boxing_arena", {})
	var arena: Dictionary = arena_var as Dictionary if arena_var is Dictionary else {}
	var floor_num: int = maxi(int(arena.get("tower_floor", 1)), 1)
	return {
		"tower_floor": floor_num,
		"highest_floor": int(arena.get("highest_floor", 0)),
		"next_is_boss": (floor_num % 10 == 0),
		"pvp_tickets": maxi(int(arena.get("pvp_tickets", ConfigManager.get_arena_daily_tickets())), 0),
		"pvp_max_tickets": ConfigManager.get_arena_daily_tickets(),
		"pvp_wins": int(arena.get("pvp_wins", 0)),
		"stat_tomes": int(arena.get("stat_tomes", 0)),
	}


func challenge_tower_floor() -> Dictionary:
	ensure_arena_daily_reset()
	var arena_var: Variant = state.get("boxing_arena", {})
	var arena: Dictionary = arena_var as Dictionary if arena_var is Dictionary else {}
	var cur_floor: int = maxi(int(arena.get("tower_floor", 1)), 1)
	var is_boss: bool = (cur_floor % 10 == 0)

	var reward_cash: int = 350 + cur_floor * 120 + (1500 if is_boss else 0)
	var reward_exp: int = 120 + cur_floor * 35
	var s_shards_gained: int = 0
	var stat_pts_gained: int = 0
	if is_boss:
		s_shards_gained = 3
		stat_pts_gained = 1
		add_shards("S", s_shards_gained)
		var training_var: Variant = state.get("stat_training_levels", {})
		var tdict: Dictionary = training_var as Dictionary if training_var is Dictionary else {}
		tdict["PWR"] = int(tdict.get("PWR", 0)) + stat_pts_gained
		state["stat_training_levels"] = tdict
		_ensure_stat_mastery_initialized()
		var mdict: Dictionary = state.get("stat_mastery", {}) as Dictionary
		var pentry: Dictionary = mdict.get("PWR", {"level": 1, "exp": 0}) as Dictionary
		pentry["level"] = maxi(int(pentry.get("level", 1)), 1) + stat_pts_gained
		mdict["PWR"] = pentry
		state["stat_mastery"] = mdict

	add_cash(reward_cash)
	add_exp(reward_exp, false)
	arena["highest_floor"] = maxi(int(arena.get("highest_floor", 0)), cur_floor)
	arena["tower_floor"] = cur_floor + 1
	state["boxing_arena"] = arena
	recalculate_stats()
	progress_daily_quest("dq_brawl", 1)
	save_game()
	EventBus.arena_updated.emit(int(arena["tower_floor"]), int(arena.get("pvp_tickets", 0)))
	EventBus.post_auto_log(
		"ชนะเวทีมวยชั้น %d%s! รับ %d Cash%s"% [
			cur_floor,
			" (บอส!)" if is_boss else "",
			reward_cash,
			(" + %d S Shard +1 PWR" % s_shards_gained) if is_boss else "",
		],
		"arena"
	)
	return {
		"ok": true,
		"cleared_floor": cur_floor,
		"next_floor": int(arena["tower_floor"]),
		"is_boss": is_boss,
		"reward_cash": reward_cash,
		"reward_exp": reward_exp,
		"s_shards_gained": s_shards_gained,
		"stat_pts_gained": stat_pts_gained,
	}


func challenge_pvp_arena() -> Dictionary:
	ensure_arena_daily_reset()
	var arena_var: Variant = state.get("boxing_arena", {})
	var arena: Dictionary = arena_var as Dictionary if arena_var is Dictionary else {}
	var tickets: int = maxi(int(arena.get("pvp_tickets", 0)), 0)
	if tickets <= 0:
		return {"ok": false, "reason": "no_tickets"}

	arena["pvp_tickets"] = tickets - 1
	arena["pvp_wins"] = int(arena.get("pvp_wins", 0)) + 1
	arena["stat_tomes"] = int(arena.get("stat_tomes", 0)) + 1
	state["boxing_arena"] = arena
	var reward_cash: int = 800 + int(state.get("tier", 1)) * 400
	add_cash(reward_cash)
	progress_daily_quest("dq_brawl", 1)
	save_game()
	EventBus.arena_updated.emit(int(arena.get("tower_floor", 1)), int(arena["pvp_tickets"]))
	return {
		"ok": true,
		"tickets_left": int(arena["pvp_tickets"]),
		"stat_tomes_total": int(arena["stat_tomes"]),
		"reward_cash": reward_cash,
	}


# --- 3A. Territory War, Tournament, Rally War (30m), Warehouse Loot, Boss 20:00 TH ---

func get_territory_war_status() -> Dictionary:
	var tw_var: Variant = state.get("territory_war", {})
	var tw: Dictionary = tw_var as Dictionary if tw_var is Dictionary else {}
	var landmarks_var: Variant = tw.get("landmarks", {})
	var landmarks: Dictionary = landmarks_var as Dictionary if landmarks_var is Dictionary else {}
	var configured_lms: Array[String] = ConfigManager.get_province_landmarks()
	var defaults_owners: Array[String] = ["ซอย 1", "ซอย 2", "ซอย 4"]
	for i in range(configured_lms.size()):
		var lm: String = configured_lms[i]
		if not landmarks.has(lm):
			landmarks[lm] = defaults_owners[i % defaults_owners.size()]
	tw["landmarks"] = landmarks
	state["territory_war"] = tw

	var now_ts: int = int(Time.get_unix_time_from_system())
	var rally_end: int = int(tw.get("rally_active_end_ts", 0))
	return {
		"tournament_cheered_id": str(tw.get("tournament_cheered_id", "")),
		"tournament_bet_cash": int(tw.get("tournament_bet_cash", 0)),
		"rally_remaining_sec": maxf(float(rally_end - now_ts), 0.0),
		"rally_participants": int(tw.get("rally_participants", 0)),
		"rally_joined": bool(tw.get("rally_joined", false)),
		"warehouse_loot_charges": maxi(int(tw.get("warehouse_loot_charges", 0)), 0),
		"landmarks": landmarks.duplicate(true),
	}


func cheer_soi_tournament(contender_id: String, bet_cash: int) -> Dictionary:
	var bet: int = maxi(bet_cash, 0)
	if bet > 0 and int(state.get("cash", 0)) < bet:
		return {"ok": false, "reason": "not_enough_cash"}
	if bet > 0:
		add_cash(-bet)
	var tw_var: Variant = state.get("territory_war", {})
	var tw: Dictionary = tw_var as Dictionary if tw_var is Dictionary else {}
	tw["tournament_cheered_id"] = contender_id
	tw["tournament_bet_cash"] = int(tw.get("tournament_bet_cash", 0)) + bet
	state["territory_war"] = tw
	save_game()
	EventBus.territory_war_updated.emit()
	return {"ok": true, "contender_id": contender_id, "total_bet": int(tw["tournament_bet_cash"])}


func start_or_join_rally_war() -> Dictionary:
	var se: Dictionary = ConfigManager.get_social_and_endgame_config()
	var window_min: int = maxi(int(se.get("rally_war_window_min", 30)), 1)
	var min_part: int = maxi(int(se.get("rally_war_min_participants", 5)), 1)
	var now_ts: int = int(Time.get_unix_time_from_system())

	var tw_var: Variant = state.get("territory_war", {})
	var tw: Dictionary = tw_var as Dictionary if tw_var is Dictionary else {}
	if int(tw.get("rally_active_end_ts", 0)) <= now_ts:
		tw["rally_active_end_ts"] = now_ts + (window_min * 60)
		tw["rally_participants"] = 0
		tw["rally_joined"] = false

	tw["rally_participants"] = int(tw.get("rally_participants", 0)) + 1
	tw["rally_joined"] = true
	var granted_loot: bool = false
	if int(tw["rally_participants"]) >= min_part:
		tw["warehouse_loot_charges"] = int(tw.get("warehouse_loot_charges", 0)) + 1
		granted_loot = true
	state["territory_war"] = tw
	progress_daily_quest("dq_help", 1)
	save_game()
	EventBus.territory_war_updated.emit()
	EventBus.post_auto_log("เป่านกหวีด Rally War! รวมพล %d/%d คน (เวลา %d นาที)"% [int(tw["rally_participants"]), min_part, window_min], "war")
	return {
		"ok": true,
		"participants": int(tw["rally_participants"]),
		"min_participants": min_part,
		"window_min": window_min,
		"warehouse_loot_granted": granted_loot,
		"warehouse_loot_charges": int(tw.get("warehouse_loot_charges", 0)),
	}


func raid_losing_warehouse() -> Dictionary:
	var tw_var: Variant = state.get("territory_war", {})
	var tw: Dictionary = tw_var as Dictionary if tw_var is Dictionary else {}
	var charges: int = maxi(int(tw.get("warehouse_loot_charges", 0)), 0)
	if charges <= 0:
		return {"ok": false, "reason": "no_charges"}

	# Does NOT consume steal stamina! Uses 1%-10% item_drop_rate cap.
	tw["warehouse_loot_charges"] = charges - 1
	state["territory_war"] = tw
	var drop_rate: float = clampf(
		float(computed_stats.get("item_drop_rate", 0.01)),
		float(ConfigManager.get_constant("steal_item_drop_rate_min", 0.01)),
		float(ConfigManager.get_constant("steal_item_drop_rate_max", 0.10))
	)
	var reward_cash: int = 1200 + int(state.get("tier", 1)) * 600
	add_cash(reward_cash)
	var dropped_item: Dictionary = {}
	if randf() <= drop_rate:
		dropped_item = ConfigManager.generate_random_equipment_item()
		if not dropped_item.is_empty():
			add_item_to_inventory(dropped_item)
	save_game()
	EventBus.territory_war_updated.emit()
	return {
		"ok": true,
		"charges_left": int(tw["warehouse_loot_charges"]),
		"reward_cash": reward_cash,
		"drop_rate": drop_rate,
		"dropped_item": dropped_item,
	}


func attack_province_landmark(landmark_name: String) -> Dictionary:
	var valid: Array[String] = ConfigManager.get_province_landmarks()
	if not valid.has(landmark_name):
		return {"ok": false, "reason": "invalid_landmark"}
	var my_soi: String = str(state.get("soi_id", "ซอย 1"))
	var tw_var: Variant = state.get("territory_war", {})
	var tw: Dictionary = tw_var as Dictionary if tw_var is Dictionary else {}
	var lm_var: Variant = tw.get("landmarks", {})
	var lms: Dictionary = lm_var as Dictionary if lm_var is Dictionary else {}
	lms[landmark_name] = my_soi
	tw["landmarks"] = lms
	state["territory_war"] = tw
	var bonus_cash: int = 1000
	add_cash(bonus_cash)
	progress_daily_quest("dq_brawl", 1)
	save_game()
	EventBus.territory_war_updated.emit()
	EventBus.post_auto_log("%s เข้ายึดจุดยุทธศาสตร์ '%s' สำเร็จ!"% [my_soi, landmark_name], "war")
	return {"ok": true, "landmark": landmark_name, "owner": my_soi, "reward_cash": bonus_cash}


func get_soi_boss_raid_status() -> Dictionary:
	var raid_var: Variant = state.get("soi_boss_raid", {})
	var raid: Dictionary = raid_var as Dictionary if raid_var is Dictionary else {}
	var today: String = _get_today_key()
	if str(raid.get("last_day", "")) != today:
		raid = {
			"hp": 50000,
			"max_hp": 50000,
			"damage_by_me": 0,
			"hits_today": 0,
			"last_day": today,
			"defeated": false,
			"reward_claimed": false,
		}
		state["soi_boss_raid"] = raid
	var se: Dictionary = ConfigManager.get_social_and_endgame_config()
	var d: Dictionary = raid.duplicate(true)
	d["raid_time_th"] = str(se.get("soi_boss_raid_time_th", "20:00"))
	return d


func attack_soi_boss_raid(force_raid_window: bool = true) -> Dictionary:
	var raid: Dictionary = get_soi_boss_raid_status()
	if not force_raid_window:
		var dt: Dictionary = Time.get_time_dict_from_system()
		if int(dt.get("hour", 0)) != 20:
			return {"ok": false, "reason": "not_raid_time"}
	if bool(raid.get("defeated", false)):
		return {"ok": false, "reason": "already_defeated"}

	var pwr: float = maxf(float(computed_stats.get("PWR", 10.0)), 10.0)
	var aura: float = maxf(float(computed_stats.get("AURA", 5.0)), 5.0)
	var dmg: int = maxi(int(round(2500.0 + pwr * 45.0 + aura * 30.0)), 1000)
	var new_hp: int = maxi(int(raid.get("hp", 50000)) - dmg, 0)
	raid["hp"] = new_hp
	raid["damage_by_me"] = int(raid.get("damage_by_me", 0)) + dmg
	raid["hits_today"] = int(raid.get("hits_today", 0)) + 1

	var legend_shards_gained: int = 1
	var wanted_bounty_res: Dictionary = {}
	if new_hp == 0:
		raid["defeated"] = true
		raid["reward_claimed"] = true
		legend_shards_gained = 5
		EventBus.post_auto_log("บอสซอย 20:00 น. ล้มลงแล้ว! ทั้งซอย 100 คนรับ Legend Shard!", "boss")
		var active_wanted: Dictionary = get_active_wanted_poster()
		if not active_wanted.is_empty():
			wanted_bounty_res = NetworkService.claim_wanted_bounty(str(active_wanted.get("id", "")), "raid")
	add_shards("LEGEND", legend_shards_gained)
	add_cash(1500)
	raid.erase("raid_time_th")
	state["soi_boss_raid"] = raid
	progress_daily_quest("dq_brawl", 1)
	save_game()
	EventBus.boss_raid_updated.emit(get_soi_boss_raid_status())
	return {
		"ok": true,
		"damage": dmg,
		"hp_left": new_hp,
		"defeated": bool(raid.get("defeated", false)),
		"legend_shards_gained": legend_shards_gained,
		"wanted_bounty": wanted_bounty_res,
	}


# --- 3B. Daily Chat Check-in & Telegram Share Reward ---

func claim_daily_chat_checkin() -> Dictionary:
	var today: String = _get_today_key()
	var ds_var: Variant = state.get("daily_social", {})
	var ds: Dictionary = ds_var as Dictionary if ds_var is Dictionary else {}
	if str(ds.get("last_chat_day", "")) == today:
		return {"ok": false, "reason": "already_claimed"}

	var cfg: Dictionary = ConfigManager.get_daily_chat_reward_config()
	var dur: int = maxi(int(cfg.get("duration_sec", 3600)), 60)
	var exp_pct: float = float(cfg.get("exp_buff_pct", 0.10))
	ds["last_chat_day"] = today
	ds["chat_exp_buff_end_ts"] = int(Time.get_unix_time_from_system()) + dur
	state["daily_social"] = ds
	recalculate_stats()
	progress_daily_quest("dq_chat", 1)
	save_game()
	EventBus.post_auto_log("เช็กชื่อแชตซอยรายวันสำเร็จ! รับบัฟ EXP +%d%% นาน %d นาที"% [int(round(exp_pct * 100.0)), int(dur / 60)], "social")
	return {"ok": true, "exp_buff_pct": exp_pct, "duration_sec": dur}


func can_claim_daily_chat_checkin() -> bool:
	var ds_var: Variant = state.get("daily_social", {})
	var ds: Dictionary = ds_var as Dictionary if ds_var is Dictionary else {}
	return str(ds.get("last_chat_day", "")) != _get_today_key()


func claim_daily_share_reward() -> Dictionary:
	var today: String = _get_today_key()
	var ds_var: Variant = state.get("daily_social", {})
	var ds: Dictionary = ds_var as Dictionary if ds_var is Dictionary else {}
	var cfg: Dictionary = ConfigManager.get_daily_share_reward_config()
	var limit: int = maxi(int(cfg.get("limit_per_day", 1)), 1)
	if str(ds.get("last_share_day", "")) != today:
		ds["last_share_day"] = today
		ds["shares_today"] = 0
	if int(ds.get("shares_today", 0)) >= limit:
		return {"ok": false, "reason": "limit_reached"}

	var gems_gain: int = maxi(int(cfg.get("gems", 20)), 0)
	var oliang_gain: int = maxi(int(cfg.get("oliang_refill", 1)), 0)
	ds["shares_today"] = int(ds.get("shares_today", 0)) + 1
	state["daily_social"] = ds
	add_gems(gems_gain)
	if oliang_gain > 0:
		var stam_cfg: Dictionary = ConfigManager.get_stamina_config()
		var stam_dict: Dictionary = state.get("stamina", {})
		stam_dict["steal_current"] = int(stam_cfg.get("steal_max", 10))
		state["stamina"] = stam_dict
		state["steal_cooldown_end_ts"] = 0.0
		_emit_stamina_sync()
	progress_daily_quest("dq_share", 1)
	save_game()
	var tg: Node = get_node_or_null("/root/TelegramBridge")
	if tg != null and tg.has_method("share_game_link"):
		tg.call("share_game_link", "มาลุยกันใน 2499 อันธพาลครองเมือง!")
	EventBus.post_auto_log("แชร์เกมลง Telegram รับ +%d Gems + %d โอเลี้ยง!"% [gems_gain, oliang_gain], "social")
	return {"ok": true, "gems": gems_gain, "oliang_refill": oliang_gain}


func can_claim_daily_share_reward() -> bool:
	var today: String = _get_today_key()
	var ds_var: Variant = state.get("daily_social", {})
	var ds: Dictionary = ds_var as Dictionary if ds_var is Dictionary else {}
	var cfg: Dictionary = ConfigManager.get_daily_share_reward_config()
	var limit: int = maxi(int(cfg.get("limit_per_day", 1)), 1)
	if str(ds.get("last_share_day", "")) != today:
		return true
	return int(ds.get("shares_today", 0)) < limit


func report_to_soi_chat(target_name: String, reason: String = "โดนล้วง/ป่วนร้านในซอย") -> Dictionary:
	var msg: String = "[ฟ้องแชตซอย] %s ฟ้อง %s: %s" % [str(state.get("player_name", "เรา")), target_name, reason]
	EventBus.post_auto_log(msg, "social")
	progress_daily_quest("dq_chat", 1)
	return {"ok": true, "message": msg}


# --- 3C. Daily Quests (7 quests = 100 pts, Chests 30/60/100) & Battle Pass (30 days) ---

func ensure_daily_quests_reset() -> void:
	var dq_var: Variant = state.get("daily_quests", {})
	var dq: Dictionary = dq_var as Dictionary if dq_var is Dictionary else {}
	var today: String = _get_today_key()
	if str(dq.get("day", "")) != today:
		dq = {"day": today, "progress": {}, "claimed_quests": [], "claimed_chests": []}
		state["daily_quests"] = dq
	else:
		if not dq.has("claimed_quests") or not (dq["claimed_quests"] is Array):
			dq["claimed_quests"] = []
		if not dq.has("claimed_chests") or not (dq["claimed_chests"] is Array):
			dq["claimed_chests"] = []
		state["daily_quests"] = dq


func _normalize_daily_quest_id(quest_id: String) -> String:
	match quest_id:
		"dq_brawl":
			return "dq_boss"
		"dq_spend":
			return "dq_upgrade_stat"
		"dq_chat", "dq_share", "dq_help":
			return "dq_social"
		_:
			return quest_id


func _get_daily_quest_cfg(quest_id: String) -> Dictionary:
	var norm_id: String = _normalize_daily_quest_id(quest_id)
	for q in ConfigManager.get_daily_quests_config():
		if str(q.get("id", "")) == norm_id:
			return q
	return {}


func progress_daily_quest(quest_id: String, delta: int = 1) -> Dictionary:
	ensure_daily_quests_reset()
	var norm_id: String = _normalize_daily_quest_id(quest_id)
	var dq: Dictionary = state.get("daily_quests", {}) as Dictionary
	var prog: Dictionary = dq.get("progress", {}) as Dictionary
	var target: int = _get_daily_quest_target(norm_id)
	var prev: int = int(prog.get(norm_id, 0))
	var next_val: int = prev + maxi(delta, 1)
	prog[norm_id] = next_val
	dq["progress"] = prog
	state["daily_quests"] = dq
	var status: Dictionary = get_daily_quests_status()
	EventBus.daily_quests_updated.emit(int(status.get("total_points", 0)))
	EventBus.badges_refresh_requested.emit()

	# Patch M.1: Emit live completion toast signal the EXACT moment a quest completes!
	if prev < target and next_val >= target:
		var q_cfg: Dictionary = _get_daily_quest_cfg(norm_id)
		if not q_cfg.is_empty():
			EventBus.daily_quest_completed.emit({
				"id": norm_id,
				"name": str(q_cfg.get("name", norm_id)),
				"current": target,
				"target": target,
				"points": int(q_cfg.get("points", 10)),
				"reward_cash": int(q_cfg.get("reward_cash", 0)),
				"reward_stone": int(q_cfg.get("reward_stone", 0)),
			})
	return status


func _get_daily_quest_target(quest_id: String) -> int:
	var norm_id: String = _normalize_daily_quest_id(quest_id)
	var q_cfg: Dictionary = _get_daily_quest_cfg(norm_id)
	if not q_cfg.is_empty() and int(q_cfg.get("target", 0)) > 0:
		return int(q_cfg.get("target", 1))
	match norm_id:
		"dq_steal":
			return 3
		"dq_activity":
			return 2
		_:
			return 1


func get_claimable_daily_quest_count() -> int:
	var st: Dictionary = get_daily_quests_status()
	return int(st.get("claimable_count", 0))


func get_daily_quests_status() -> Dictionary:
	ensure_daily_quests_reset()
	var dq: Dictionary = state.get("daily_quests", {}) as Dictionary
	var prog: Dictionary = dq.get("progress", {}) as Dictionary
	var claimed_quests: Array = dq.get("claimed_quests", []) as Array
	var claimed_chests: Array = dq.get("claimed_chests", []) as Array
	var quests_out: Array[Dictionary] = []
	var total_pts: int = 0
	var max_pts: int = 0
	var claimable_count: int = 0

	for q in ConfigManager.get_daily_quests_config():
		var qid: String = str(q.get("id", ""))
		var pts: int = int(q.get("points", 0))
		var target: int = _get_daily_quest_target(qid)
		var cur: int = int(prog.get(qid, 0))
		var done: bool = cur >= target
		var is_claimed: bool = claimed_quests.has(qid)
		max_pts += pts
		if done:
			total_pts += pts
			if not is_claimed:
				claimable_count += 1
		quests_out.append({
			"id": qid,
			"name": str(q.get("name", qid)),
			"points": pts,
			"current": mini(cur, target),
			"target": target,
			"done": done,
			"claimed": is_claimed,
			"reward_cash": int(q.get("reward_cash", 0)),
			"reward_stone": int(q.get("reward_stone", 0)),
			"nav_target": str(q.get("nav_target", "patrol")),
			"icon_path": str(q.get("icon_path", "res://assets/ui/icon_fight.webp")),
		})

	var chests_out: Array[Dictionary] = []
	for ch in ConfigManager.get_daily_quest_chests_config():
		var req_pts: int = int(ch.get("points", 0))
		var is_unlocked: bool = total_pts >= req_pts
		var is_ch_claimed: bool = claimed_chests.has(req_pts)
		if is_unlocked and not is_ch_claimed:
			claimable_count += 1
		chests_out.append({
			"points": req_pts,
			"gems": int(ch.get("gems", 0)),
			"cash": int(ch.get("cash", 0)),
			"stage_shards": int(ch.get("stage_shards", 0)),
			"oliang_energy": int(ch.get("oliang_energy", 0)),
			"reward": str(ch.get("reward", "")),
			"unlocked": is_unlocked,
			"claimed": is_ch_claimed,
		})

	return {
		"quests": quests_out,
		"chests": chests_out,
		"total_points": total_pts,
		"max_points": max_pts,
		"claimable_count": claimable_count,
		"battle_pass_level": maxi(int(state.get("battle_pass_level", 1)), 1),
		"battle_pass_xp": maxi(int(state.get("battle_pass_xp", 0)), 0),
		"has_battle_pass": bool(state.get("has_battle_pass", false)),
		"battle_pass_claimed_free": (state.get("battle_pass_claimed_free", []) as Array).duplicate(),
		"battle_pass_claimed_paid": (state.get("battle_pass_claimed_paid", []) as Array).duplicate(),
	}


func claim_daily_quest(quest_id: String) -> Dictionary:
	ensure_daily_quests_reset()
	var norm_id: String = _normalize_daily_quest_id(quest_id)
	var q_cfg: Dictionary = _get_daily_quest_cfg(norm_id)
	if q_cfg.is_empty():
		return {"ok": false, "reason": "invalid_quest"}
	var dq: Dictionary = state.get("daily_quests", {}) as Dictionary
	var prog: Dictionary = dq.get("progress", {}) as Dictionary
	var claimed_q: Array = dq.get("claimed_quests", []) as Array
	if claimed_q.has(norm_id):
		return {"ok": false, "reason": "already_claimed"}
	var target: int = _get_daily_quest_target(norm_id)
	if int(prog.get(norm_id, 0)) < target:
		return {"ok": false, "reason": "not_completed"}

	claimed_q.append(norm_id)
	dq["claimed_quests"] = claimed_q
	state["daily_quests"] = dq

	var cash_gain: int = maxi(int(q_cfg.get("reward_cash", 0)), 0)
	var stone_gain: int = maxi(int(q_cfg.get("reward_stone", 0)), 0)
	var dist: Dictionary = ConfigManager.get_stage_district_info(get_current_stage())
	var stone_grade: String = str(dist.get("enhance_stone_grade", "C")).to_upper()

	var rewards: Dictionary = {}
	if cash_gain > 0:
		add_cash(cash_gain)
		rewards["cash"] = cash_gain
	if stone_gain > 0:
		add_enhance_stones(stone_grade, stone_gain)
		rewards["stones"] = stone_gain
		rewards["stone_grade"] = stone_grade
	rewards["points"] = int(q_cfg.get("points", 0))

	save_game()
	var status: Dictionary = get_daily_quests_status()
	EventBus.daily_quests_updated.emit(int(status.get("total_points", 0)))
	EventBus.badges_refresh_requested.emit()
	return {"ok": true, "quest_id": norm_id, "rewards": rewards}


func claim_daily_quest_chest(chest_points: int) -> Dictionary:
	var status: Dictionary = get_daily_quests_status()
	var total_pts: int = int(status.get("total_points", 0))
	if total_pts < chest_points:
		return {"ok": false, "reason": "not_enough_points", "total_points": total_pts}

	var dq: Dictionary = state.get("daily_quests", {}) as Dictionary
	var claimed: Array = dq.get("claimed_chests", []) as Array
	if claimed.has(chest_points):
		return {"ok": false, "reason": "already_claimed"}

	var chest_cfg: Dictionary = {}
	for ch in ConfigManager.get_daily_quest_chests_config():
		if int(ch.get("points", 0)) == chest_points:
			chest_cfg = ch
			break
	if chest_cfg.is_empty():
		return {"ok": false, "reason": "invalid_chest"}

	claimed.append(chest_points)
	dq["claimed_chests"] = claimed
	state["daily_quests"] = dq

	var cur_stage: int = get_current_stage()
	var stage_bracket: Dictionary = ConfigManager.get_steal_stage_bracket(cur_stage)
	var stage_shard_type: String = str(stage_bracket.get("primary_shard", "C"))
	var gems_gain: int = maxi(int(chest_cfg.get("gems", 0)), 0)
	var cash_gain: int = maxi(int(chest_cfg.get("cash", 0)), 0)
	var shards_gain: int = maxi(int(chest_cfg.get("stage_shards", 0)), 0)
	var oliang_gain: int = maxi(int(chest_cfg.get("oliang_energy", 0)), 0)

	var reward_summary: Dictionary = {}
	if gems_gain > 0:
		add_gems(gems_gain)
		reward_summary["gems"] = gems_gain
	if cash_gain > 0:
		add_cash(cash_gain)
		reward_summary["cash"] = cash_gain
	if shards_gain > 0:
		add_shards(stage_shard_type, shards_gain)
		reward_summary["shard_type"] = stage_shard_type
		reward_summary["shards"] = shards_gain
	if oliang_gain > 0:
		var now_ts: int = int(Time.get_unix_time_from_system())
		var stam_cfg: Dictionary = ConfigManager.get_stamina_config()
		var steal_max: int = int(stam_cfg.get("steal_max", 10))
		var stam_dict: Dictionary = state.get("stamina", {})
		stam_dict["steal_current"] = steal_max
		stam_dict["steal_last_ts"] = now_ts
		state["stamina"] = stam_dict
		state["steal_cooldown_end_ts"] = 0.0
		_emit_stamina_sync()
		reward_summary["oliang_energy"] = oliang_gain

	state["battle_pass_xp"] = int(state.get("battle_pass_xp", 0)) + chest_points
	state["battle_pass_level"] = clampi(1 + int(floor(float(state["battle_pass_xp"]) / 100.0)), 1, 30)
	save_game()
	EventBus.daily_quests_updated.emit(total_pts)
	EventBus.badges_refresh_requested.emit()
	EventBus.post_auto_log("เปิดหีบภารกิจรายวัน %d แต้มสำเร็จ! (+%d Gems)" % [chest_points, gems_gain], "quest")
	return {"ok": true, "chest_points": chest_points, "rewards": reward_summary}


func claim_all_daily_quests_and_chests() -> Dictionary:
	var st: Dictionary = get_daily_quests_status()
	var total_rewards: Dictionary = {"gems": 0, "cash": 0, "stones": 0, "stone_grade": "C", "shards": 0, "shard_type": "C", "oliang_energy": 0}
	var claimed_count: int = 0

	for q_v in st.get("quests", []):
		if q_v is Dictionary:
			var q: Dictionary = q_v as Dictionary
			if bool(q.get("done", false)) and not bool(q.get("claimed", false)):
				var res: Dictionary = claim_daily_quest(str(q.get("id", "")))
				if bool(res.get("ok", false)):
					claimed_count += 1
					var rw: Dictionary = res.get("rewards", {}) as Dictionary
					total_rewards["cash"] = int(total_rewards["cash"]) + int(rw.get("cash", 0))
					if int(rw.get("stones", 0)) > 0:
						total_rewards["stones"] = int(total_rewards["stones"]) + int(rw.get("stones", 0))
						total_rewards["stone_grade"] = str(rw.get("stone_grade", "C"))

	for ch_v in st.get("chests", []):
		if ch_v is Dictionary:
			var ch: Dictionary = ch_v as Dictionary
			if bool(ch.get("unlocked", false)) and not bool(ch.get("claimed", false)):
				var cres: Dictionary = claim_daily_quest_chest(int(ch.get("points", 0)))
				if bool(cres.get("ok", false)):
					claimed_count += 1
					var crw: Dictionary = cres.get("rewards", {}) as Dictionary
					total_rewards["gems"] = int(total_rewards["gems"]) + int(crw.get("gems", 0))
					total_rewards["cash"] = int(total_rewards["cash"]) + int(crw.get("cash", 0))
					if int(crw.get("shards", 0)) > 0:
						total_rewards["shards"] = int(total_rewards["shards"]) + int(crw.get("shards", 0))
						total_rewards["shard_type"] = str(crw.get("shard_type", "C"))
					total_rewards["oliang_energy"] = int(total_rewards["oliang_energy"]) + int(crw.get("oliang_energy", 0))

	if claimed_count == 0:
		return {"ok": false, "reason": "nothing_to_claim"}
	return {"ok": true, "claimed_count": claimed_count, "rewards": total_rewards}


func claim_battle_pass_reward(day_level: int, is_paid: bool = false) -> Dictionary:
	var target_lv: int = clampi(day_level, 1, 30)
	var cur_lv: int = maxi(int(state.get("battle_pass_level", 1)), 1)
	if cur_lv < target_lv:
		return {"ok": false, "reason": "level_locked"}
	if is_paid and not bool(state.get("has_battle_pass", false)):
		return {"ok": false, "reason": "requires_battle_pass"}

	var key: String = "battle_pass_claimed_paid" if is_paid else "battle_pass_claimed_free"
	var arr_var: Variant = state.get(key, [])
	var arr: Array = arr_var as Array if arr_var is Array else []
	if arr.has(target_lv):
		return {"ok": false, "reason": "already_claimed"}
	arr.append(target_lv)
	state[key] = arr

	var cash_gain: int = 1000 * target_lv if is_paid else 400 * target_lv
	var gems_gain: int = 20 if is_paid else 5
	add_cash(cash_gain)
	add_gems(gems_gain)
	if is_paid and target_lv % 5 == 0:
		add_shards("S", 2)
	save_game()
	return {"ok": true, "day_level": target_lv, "is_paid": is_paid, "cash": cash_gain, "gems": gems_gain}


# ==============================================================================
# PATCH C: Appearance Bases, Spawn Gacha, Wave 9 Rival, Combat Moves & Stage
# ==============================================================================

func format_player_nameplate(player_name: String, province: String, soi_id: String, level: int) -> String:
	var clean_name: String = player_name.strip_edges()
	if clean_name.is_empty():
		clean_name = "นักเลงซอย"
	var clean_prov: String = province.strip_edges()
	if clean_prov.is_empty():
		clean_prov = "พระนคร"
	var clean_soi: String = soi_id.strip_edges()
	if clean_soi.is_empty():
		clean_soi = "ซอย 1"
	return "%s [%s/%s] Lv.%d" % [clean_name, clean_prov, clean_soi, maxi(level, 1)]


func set_appearance_bases(face_base_id: String, hair_base_id: String) -> void:
	var f_id: String = face_base_id.strip_edges()
	var h_id: String = hair_base_id.strip_edges()
	if not f_id.is_empty():
		state["base_face_id"] = f_id
	if not h_id.is_empty():
		state["base_hair_id"] = h_id
	save_game()


func roll_spawn_gacha_parts(gender: String = "") -> Dictionary:
	# Rolls 5 starter body parts (NO tattoo): 4 from C/B + 1 guaranteed Grade A.
	# Iron rule: NEVER overwrites base_face_id or base_hair_id.
	var g: String = gender.strip_edges().to_lower()
	if g.is_empty():
		g = str(state.get("gender", "male"))
	var saved_face: String = str(state.get("base_face_id", "face_base_01"))
	var saved_hair: String = str(state.get("base_hair_id", "hair_base_01"))

	var slots: Array[String] = ["arm", "hand", "leg", "face", "hair"]
	var guaranteed_idx: int = randi() % slots.size()
	var rolled: Dictionary = {}
	var order: Array[Dictionary] = []

	for i in range(slots.size()):
		var slot_id: String = slots[i]
		var rarity: String = "A" if i == guaranteed_idx else ("B" if randf() < 0.35 else "C")
		var bonus_range: Array = ConfigManager.get_body_part_stat_bonus_range(rarity)
		var b_min: float = float(bonus_range[0]) if bonus_range.size() >= 1 else 2.0
		var b_max: float = float(bonus_range[1]) if bonus_range.size() >= 2 else 5.0
		var bonus_pct: float = snappedf(randf_range(b_min, b_max), 1.0)
		var pool: Array[Dictionary] = ConfigManager.get_starter_grade_c_parts(slot_id, g)
		var base_part: Dictionary = pool[randi() % pool.size()] if not pool.is_empty() else {"id": "%s_%s_01" % [slot_id, rarity.to_lower()], "name": slot_id, "style": ""}
		var entry: Dictionary = {
			"id": str(base_part.get("id", "%s_%s_01" % [slot_id, rarity.to_lower()])),
			"name": str(base_part.get("name", slot_id)),
			"style": str(base_part.get("style", "")),
			"rarity": rarity,
			"bonus_pct": bonus_pct,
			"locked": false,
		}
		rolled[slot_id] = entry
		order.append({"slot_id": slot_id, "part": entry})

	rolled["tattoo"] = null
	# Guarantee appearance ids stay untouched
	state["base_face_id"] = saved_face
	state["base_hair_id"] = saved_hair
	return {
		"parts": rolled,
		"order": order,
		"guaranteed_slot": slots[guaranteed_idx],
		"base_face_id": saved_face,
		"base_hair_id": saved_hair,
	}


func get_current_stage() -> int:
	return maxi(int(state.get("current_stage", 1)), 1)


func get_highest_unlocked_stage() -> int:
	var cur: int = get_current_stage()
	var high: int = maxi(int(state.get("highest_stage", cur)), cur)
	if int(state.get("highest_stage", 0)) < high:
		state["highest_stage"] = high
	return high


func get_current_wave() -> int:
	return clampi(int(state.get("current_wave", 1)), 1, 10)


func set_current_wave(wave_num: int) -> int:
	var target: int = clampi(wave_num, 1, 10)
	state["current_wave"] = target
	return target


func advance_stage() -> int:
	var next_stage: int = get_current_stage() + 1
	state["current_stage"] = next_stage
	state["highest_stage"] = maxi(get_highest_unlocked_stage(), next_stage)
	state["current_wave"] = 1
	recalculate_stats()
	save_game()
	EventBus.stage_changed.emit(next_stage)
	EventBus.post_auto_log("ผ่านด่าน! เลื่อนขึ้นสู่ Stage %d (รายได้ Idle & เรต Shard เพิ่มขึ้น!)" % next_stage, "stage")
	return next_stage


func has_claimed_boss_milestone(stage_num: int) -> bool:
	var raw_v: Variant = state.get("claimed_boss_milestones", [])
	if not (raw_v is Array):
		return false
	for item in (raw_v as Array):
		if int(item) == stage_num:
			return true
	return false


func claim_first_clear_boss_milestone(stage_num: int) -> Dictionary:
	var st: int = maxi(stage_num, 1)
	if st < 5 or (st % 5 != 0):
		return {"ok": true, "claimed": false, "reason": "not_milestone_stage", "stage": st}
	if has_claimed_boss_milestone(st):
		return {"ok": true, "claimed": false, "reason": "already_claimed", "stage": st}

	var raw_v: Variant = state.get("claimed_boss_milestones", [])
	var arr: Array = (raw_v as Array).duplicate() if (raw_v is Array) else []
	arr.append(st)
	state["claimed_boss_milestones"] = arr

	var dist_info: Dictionary = ConfigManager.get_stage_district_info(st)
	var stone_grade: String = str(dist_info.get("enhance_stone_grade", "C")).strip_edges().to_upper()
	var bonus_gems: int = 20
	var bonus_stones: int = 3
	add_gems(bonus_gems)
	add_enhance_stones(stone_grade, bonus_stones)
	save_game()
	EventBus.post_auto_log(
		"โบนัสผ่านบอสครั้งแรก Stage %d! รับ +%d Gems + %d หินตีบวกเกรด %s!" % [st, bonus_gems, bonus_stones, stone_grade],
		"milestone"
	)
	return {
		"ok": true,
		"claimed": true,
		"stage": st,
		"gems": bonus_gems,
		"stone_grade": stone_grade,
		"stones": bonus_stones,
	}


func set_current_stage(stage_num: int) -> int:
	var target: int = maxi(stage_num, 1)
	state["current_stage"] = target
	state["highest_stage"] = maxi(get_highest_unlocked_stage(), target)
	state["current_wave"] = 1
	recalculate_stats()
	save_game()
	EventBus.stage_changed.emit(target)
	return target


func debug_refill_steal_stamina() -> Dictionary:
	var stamina_cfg: Dictionary = ConfigManager.get_stamina_config()
	var steal_max: int = maxi(int(stamina_cfg.get("steal_max", 10)), 10)
	var now_ts: int = int(Time.get_unix_time_from_system())
	var stamina_dict: Dictionary = state.get("stamina", {}) as Dictionary
	stamina_dict["steal_current"] = steal_max
	stamina_dict["steal_last_ts"] = now_ts
	state["stamina"] = stamina_dict
	state["steal_cooldown_end_ts"] = 0.0
	save_game()
	_emit_stamina_sync()
	EventBus.post_auto_log("[DBG] เติมแต้มล้วงเต็ม %d/%d และรีเซ็ตคูลดาวน์แล้ว!" % [steal_max, steal_max], "debug")
	return get_stamina_snapshot()


func debug_skip_stages(delta_stages: int = 5) -> int:
	var target: int = maxi(get_current_stage() + maxi(delta_stages, 1), 1)
	var st: int = set_current_stage(target)
	EventBus.post_auto_log("[DBG] ข้ามด่าน +%d -> Stage %d แล้ว!" % [delta_stages, st], "debug")
	return st


func debug_unlock_all_stages(max_stage: int = 50) -> int:
	var target_high: int = maxi(get_highest_unlocked_stage(), maxi(max_stage, 50))
	state["highest_stage"] = target_high
	save_game()
	EventBus.badges_refresh_requested.emit()
	EventBus.post_auto_log("[DBG] ปลดล็อกทุกด่าน (Stage 1–%d) พร้อมเลือกฟาร์มใน [เลือกด่าน]!" % target_high, "debug")
	return target_high


func select_stage_for_farming(stage_num: int) -> Dictionary:
	var high: int = get_highest_unlocked_stage()
	var target: int = maxi(stage_num, 1)
	if target > high:
		return {"ok": false, "reason": "stage_locked", "highest_stage": high, "requested": target}
	state["current_stage"] = target
	state["current_wave"] = 1
	recalculate_stats()
	save_game()
	EventBus.stage_changed.emit(target)
	var dist: Dictionary = ConfigManager.get_stage_district_info(target)
	EventBus.post_auto_log("ย้ายไปฟาร์มบอส Stage %d (%s)!" % [target, str(dist.get("name_th", ""))], "stage")
	return {"ok": true, "stage": target, "highest_stage": high, "is_old_stage": target < high}


func return_to_highest_stage() -> Dictionary:
	return select_stage_for_farming(get_highest_unlocked_stage())


func is_auto_boss_farm_enabled() -> bool:
	return bool(state.get("auto_boss_farm", false))


func set_auto_boss_farm_enabled(enabled: bool) -> void:
	state["auto_boss_farm"] = enabled
	save_game()


func get_unlocked_move_slot_count() -> int:
	var tier_num: int = maxi(int(state.get("tier", 1)), 1)
	var lv_num: int = maxi(int(state.get("level", 1)), 1)
	var count: int = 1
	if tier_num >= 2 or lv_num >= 10:
		count = 2
	if tier_num >= 3 or lv_num >= 25:
		count = 3
	return count


func get_combat_move_level(move_id: String) -> int:
	var lv_var: Variant = state.get("move_levels", {})
	if lv_var is Dictionary:
		return maxi(int((lv_var as Dictionary).get(move_id, 1)), 1)
	return 1


func get_combat_move_upgrade_cost(move_id: String) -> int:
	var cfg: Dictionary = ConfigManager.get_combat_moves_config()
	var uf: Dictionary = cfg.get("upgrade_formula", {"base_cost": 500, "mult": 1.45}) as Dictionary
	var base_cost: float = float(uf.get("base_cost", 500.0))
	var mult: float = float(uf.get("mult", 1.45))
	var lv: int = get_combat_move_level(move_id)
	return maxi(int(round(base_cost * pow(mult, float(lv - 1)))), 1)


func upgrade_combat_move(move_id: String) -> Dictionary:
	if ConfigManager.get_combat_move_data(move_id).is_empty():
		return {"ok": false, "reason": "invalid_move"}
	var cost: int = get_combat_move_upgrade_cost(move_id)
	if int(state.get("cash", 0)) < cost:
		return {"ok": false, "reason": "not_enough_cash", "cost": cost}
	add_cash(-cost)
	var lv_var: Variant = state.get("move_levels", {})
	var lv_dict: Dictionary = lv_var as Dictionary if lv_var is Dictionary else {}
	var new_lv: int = maxi(int(lv_dict.get(move_id, 1)), 1) + 1
	lv_dict[move_id] = new_lv
	state["move_levels"] = lv_dict
	progress_daily_quest("dq_spend", 1)
	save_game()
	EventBus.combat_moves_changed.emit()
	return {"ok": true, "move_id": move_id, "new_level": new_lv, "cost_paid": cost, "next_cost": get_combat_move_upgrade_cost(move_id)}


func get_equipped_moves() -> Array[String]:
	var eq_var: Variant = state.get("equipped_moves", ["kunio_rapid_fist", "changdao_boomerang", "kick_2499"])
	var out: Array[String] = []
	if eq_var is Array:
		for entry in (eq_var as Array):
			out.append(str(entry))
	while out.size() < 3:
		out.append("kunio_rapid_fist")
	return out


func equip_combat_move(slot_idx: int, move_id: String) -> Dictionary:
	if slot_idx < 0 or slot_idx >= 3:
		return {"ok": false, "reason": "invalid_slot"}
	if slot_idx >= get_unlocked_move_slot_count():
		return {"ok": false, "reason": "slot_locked"}
	if ConfigManager.get_combat_move_data(move_id).is_empty():
		return {"ok": false, "reason": "invalid_move"}
	var eq: Array[String] = get_equipped_moves()
	eq[slot_idx] = move_id
	state["equipped_moves"] = eq
	save_game()
	EventBus.combat_moves_changed.emit()
	return {"ok": true, "slot_idx": slot_idx, "move_id": move_id}


func ensure_mock_level_snapshots() -> Array:
	var cur_var: Variant = state.get("mock_level_snapshots", [])
	if cur_var is Array and not (cur_var as Array).is_empty():
		return cur_var as Array

	var samples: Array[Dictionary] = [
		{"user_id": "mock_p01", "name": "แดง ไบเล่ย์", "province": "พระนคร", "soi_id": "ซอย 1", "gender": "male", "level": 1, "tier": 1, "base_face_id": "face_base_01", "base_hair_id": "hair_base_01", "weapon_rarity": "C", "weapon_name": "ไม้หน้าสาม", "stats": {"PWR": 12.0, "DEF": 8.0, "AGI": 8.0, "DEX": 7.0, "LCK": 6.0, "AURA": 0.0}},
		{"user_id": "mock_p02", "name": "เจ๊หมวย คลองถม", "province": "พระนคร", "soi_id": "ซอย 2", "gender": "female", "level": 2, "tier": 1, "base_face_id": "face_base_05", "base_hair_id": "hair_base_04", "weapon_rarity": "B", "weapon_name": "สากกะเบือทองเหลือง", "stats": {"PWR": 18.0, "DEF": 14.0, "AGI": 14.0, "DEX": 12.0, "LCK": 10.0, "AURA": 4.0}},
		{"user_id": "mock_p03", "name": "ปุ๊ ระเบิดขวด", "province": "ธนบุรี", "soi_id": "ซอย 4", "gender": "male", "level": 5, "tier": 2, "base_face_id": "face_base_06", "base_hair_id": "hair_base_02", "weapon_rarity": "A", "weapon_name": "โซ่เหล็กชุบโครม", "stats": {"PWR": 30.0, "DEF": 16.0, "AGI": 22.0, "DEX": 18.0, "LCK": 15.0, "AURA": 12.0}},
		{"user_id": "mock_p04", "name": "เจ๊ตัวแม่ สะพานพุทธ", "province": "พระนคร", "soi_id": "ซอย 7", "gender": "queen", "level": 10, "tier": 3, "base_face_id": "face_base_08", "base_hair_id": "hair_base_10", "weapon_rarity": "S", "weapon_name": "พัดเหล็กทองคำ", "stats": {"PWR": 55.0, "DEF": 48.0, "AGI": 42.0, "DEX": 35.0, "LCK": 30.0, "AURA": 28.0}},
		{"user_id": "mock_p05", "name": "พี่เท่ เยาวราช", "province": "เชียงใหม่", "soi_id": "ซอย 9", "gender": "tomdee", "level": 25, "tier": 4, "base_face_id": "face_base_09", "base_hair_id": "hair_base_14", "weapon_rarity": "LEGEND", "weapon_name": "กีตาร์โปร่งทองคำ", "stats": {"PWR": 110.0, "DEF": 65.0, "AGI": 85.0, "DEX": 70.0, "LCK": 60.0, "AURA": 58.0}},
		{"user_id": "mock_p06", "name": "เจ้าพ่อมังกร ท่าเตียน", "province": "สงขลา", "soi_id": "ซอย 8", "gender": "male", "level": 45, "tier": 5, "base_face_id": "face_base_10", "base_hair_id": "hair_base_20", "weapon_rarity": "MYTHIC", "weapon_name": "ปืนฉีดน้ำทองคำรุ่นปู่พระนคร", "stats": {"PWR": 220.0, "DEF": 120.0, "AGI": 160.0, "DEX": 140.0, "LCK": 130.0, "AURA": 150.0}},
	]
	state["mock_level_snapshots"] = samples
	return samples


func pick_wave9_rival_snapshot(target_level: int = -1, is_retry: bool = false) -> Dictionary:
	var snaps: Array = ensure_mock_level_snapshots()
	var my_lv: int = target_level if target_level > 0 else maxi(int(state.get("level", 1)), 1)
	# Match exact level first; if none, pick nearest. Do NOT exclude previous user_id!
	var exact: Array[Dictionary] = []
	var best_near: Dictionary = {}
	var best_dist: int = 999999
	for s_var in snaps:
		if not (s_var is Dictionary):
			continue
		var s: Dictionary = s_var
		var slv: int = int(s.get("level", 1))
		if slv == my_lv:
			exact.append(s)
		var dist: int = absi(slv - my_lv)
		if dist < best_dist:
			best_dist = dist
			best_near = s

	var chosen: Dictionary = {}
	if not exact.is_empty():
		chosen = exact[randi() % exact.size()].duplicate(true)
	elif not best_near.is_empty():
		chosen = best_near.duplicate(true)
	else:
		chosen = {"user_id": "mock_p01", "name": "แดง ไบเล่ย์", "province": "พระนคร", "soi_id": "ซอย 1", "gender": "male", "level": my_lv, "tier": 1, "weapon_rarity": "C", "stats": {"PWR": 12.0, "DEF": 8.0, "AGI": 8.0, "DEX": 7.0, "LCK": 6.0, "AURA": 0.0}}

	chosen["level"] = my_lv
	chosen["computed_rival_stats"] = compute_wave9_rival_stats(chosen, is_retry)
	chosen["nameplate"] = format_player_nameplate(
		str(chosen.get("name", "คู่ปรับซอย")),
		str(chosen.get("province", "พระนคร")),
		str(chosen.get("soi_id", "ซอย 1")),
		my_lv
	)
	EventBus.wave9_rival_updated.emit(chosen)
	return chosen


func compute_wave9_rival_stats(snapshot: Dictionary, is_retry: bool = false) -> Dictionary:
	var cfg: Dictionary = ConfigManager.get_wave9_rival_config()
	var scale_arr: Variant = cfg.get("base_scale_range", [0.80, 0.90])
	var s_min: float = float((scale_arr as Array)[0]) if (scale_arr is Array and (scale_arr as Array).size() >= 1) else 0.80
	var s_max: float = float((scale_arr as Array)[1]) if (scale_arr is Array and (scale_arr as Array).size() >= 2) else 0.90
	var base_scale: float = randf_range(s_min, s_max)

	var handicap_map: Dictionary = cfg.get("gear_handicap", {}) as Dictionary
	var w_rarity: String = str(snapshot.get("weapon_rarity", "C")).to_upper()
	var gear_handicap: float = float(handicap_map.get(w_rarity, 1.0))

	var cap_mult: float = float(cfg.get("retry_cap_mult", 0.85)) if is_retry else float(cfg.get("hard_cap_mult", 0.95))
	var snap_stats: Dictionary = snapshot.get("stats", {}) as Dictionary
	var out: Dictionary = {}
	for skey in BASE_STAT_KEYS:
		var my_val: float = maxf(float(computed_stats.get(skey, 10.0)), 1.0)
		var snap_val: float = maxf(float(snap_stats.get(skey, my_val)), 1.0)
		var scaled: float = snap_val * base_scale * gear_handicap
		out[skey] = snappedf(minf(scaled, my_val * cap_mult), 0.1)
	out["cap_mult"] = cap_mult
	out["gear_handicap"] = gear_handicap
	out["base_scale"] = snappedf(base_scale, 0.01)
	return out


# ==============================================================================
# PATCH F: 5-Member Gang Crew, Lv.10/25/50 x2 Milestones, Wanted Poster,
# Passing Bonus Cart & Boss Farm Mode
# ==============================================================================

func _detect_milestone_crossed(prev_lv: int, new_lv: int) -> int:
	var hit: int = 0
	for threshold in ConfigManager.get_milestone_levels():
		if prev_lv < threshold and new_lv >= threshold:
			hit = threshold
	return hit


func get_milestone_multiplier(level: int) -> int:
	return ConfigManager.compute_milestone_multiplier(level)


func get_stat_milestone_multiplier(stat_key: String) -> int:
	var lv: int = get_stat_mastery_level(stat_key)
	return ConfigManager.compute_milestone_multiplier(lv)


const MAX_DEPLOYED_NPC_CREW := 3
const MAX_HIRED_MERCENARIES := 2
const MERCENARY_CONTRACT_SEC := 21600
const MERCENARY_BID_STEP_MULT := 1.20
const CREW_RESPEC_GEM_COST := 20
const CREW_RESPEC_REFUND_PCT := 0.80


func _ensure_gang_crew_initialized() -> void:
	var raw_var: Variant = state.get("gang_crew", {})
	var crew_dict: Dictionary = raw_var as Dictionary if raw_var is Dictionary else {}
	var changed: bool = not (raw_var is Dictionary)
	var hired_ids: Array[String] = []
	for member in ConfigManager.get_gang_crew_members():
		var cid: String = str(member.get("id", ""))
		if cid.is_empty():
			continue
		var entry_var: Variant = crew_dict.get(cid, null)
		if not (entry_var is Dictionary):
			crew_dict[cid] = {"level": 0}
			changed = true
		elif not (entry_var as Dictionary).has("level"):
			(entry_var as Dictionary)["level"] = 0
			crew_dict[cid] = entry_var
			changed = true
		if int((crew_dict[cid] as Dictionary).get("level", 0)) > 0:
			hired_ids.append(cid)
	if changed:
		state["gang_crew"] = crew_dict

	# Patch J: Ensure deployed_crew_ids holds valid hired crew capped at MAX_DEPLOYED_NPC_CREW (3)
	var raw_dep: Variant = state.get("deployed_crew_ids", null)
	var dep_clean: Array[String] = []
	var had_dep_key: bool = (raw_dep is Array)
	if had_dep_key:
		for item in (raw_dep as Array):
			var sid: String = str(item).strip_edges()
			if hired_ids.has(sid) and not dep_clean.has(sid) and dep_clean.size() < MAX_DEPLOYED_NPC_CREW:
				dep_clean.append(sid)
	# Auto-migrate legacy saves: if player has hired crew and never configured deployed list yet
	if not had_dep_key and not hired_ids.is_empty():
		for sid in hired_ids:
			if dep_clean.size() < MAX_DEPLOYED_NPC_CREW:
				dep_clean.append(sid)
	if not had_dep_key or (raw_dep as Array).size() != dep_clean.size():
		state["deployed_crew_ids"] = dep_clean


func get_deployed_crew_ids() -> Array[String]:
	_ensure_gang_crew_initialized()
	var out: Array[String] = []
	var raw: Variant = state.get("deployed_crew_ids", [])
	if raw is Array:
		for v in (raw as Array):
			var sid: String = str(v).strip_edges()
			if not sid.is_empty() and not out.has(sid) and out.size() < MAX_DEPLOYED_NPC_CREW:
				out.append(sid)
	return out


func is_crew_deployed(crew_id: String) -> bool:
	return get_deployed_crew_ids().has(crew_id) and get_crew_level(crew_id) > 0


func get_deployed_crew_members() -> Array[Dictionary]:
	var dep_ids: Array[String] = get_deployed_crew_ids()
	var out: Array[Dictionary] = []
	for cid in dep_ids:
		var info: Dictionary = get_crew_power(cid)
		if bool(info.get("hired", false)):
			out.append(info)
			if out.size() >= MAX_DEPLOYED_NPC_CREW:
				break
	return out


func set_crew_deployed(crew_id: String, should_deploy: bool) -> Dictionary:
	_ensure_gang_crew_initialized()
	var def: Dictionary = ConfigManager.get_gang_crew_member(crew_id)
	if def.is_empty():
		return {"ok": false, "reason": "unknown_crew"}
	if get_crew_level(crew_id) <= 0:
		return {"ok": false, "reason": "not_hired"}

	var dep_ids: Array[String] = get_deployed_crew_ids()
	var currently_dep: bool = dep_ids.has(crew_id)
	if should_deploy:
		if not currently_dep:
			if dep_ids.size() >= MAX_DEPLOYED_NPC_CREW:
				return {
					"ok": false,
					"reason": "slots_full",
					"max_slots": MAX_DEPLOYED_NPC_CREW,
					"deployed_ids": dep_ids,
					"message_th": "ช่องลงสนามลูกน้องเต็ม %d/%d แล้ว! กด [พักตัว] คนอื่นก่อนนะ" % [dep_ids.size(), MAX_DEPLOYED_NPC_CREW],
				}
			dep_ids.append(crew_id)
	else:
		if currently_dep:
			dep_ids.erase(crew_id)

	state["deployed_crew_ids"] = dep_ids
	recalculate_stats()
	save_game()
	EventBus.gang_crew_changed.emit((state.get("gang_crew", {}) as Dictionary).duplicate(true))
	var cname: String = str(def.get("name", crew_id))
	return {
		"ok": true,
		"crew_id": crew_id,
		"name": cname,
		"deployed": dep_ids.has(crew_id),
		"deployed_count": dep_ids.size(),
		"max_slots": MAX_DEPLOYED_NPC_CREW,
		"deployed_ids": dep_ids,
	}


func toggle_crew_deploy(crew_id: String) -> Dictionary:
	return set_crew_deployed(crew_id, not is_crew_deployed(crew_id))


func get_crew_level(crew_id: String) -> int:
	_ensure_gang_crew_initialized()
	var crew_dict: Dictionary = state.get("gang_crew", {}) as Dictionary
	var entry_var: Variant = crew_dict.get(crew_id, {})
	if entry_var is Dictionary:
		return maxi(int((entry_var as Dictionary).get("level", 0)), 0)
	return 0


func is_crew_level_breakthrough(target_level: int) -> bool:
	return ConfigManager.get_milestone_levels().has(target_level)


func is_crew_next_level_breakthrough(crew_id: String) -> bool:
	var next_lv: int = get_crew_level(crew_id) + 1
	return is_crew_level_breakthrough(next_lv)


func get_crew_upgrade_cost_for_level(crew_id: String, target_level: int) -> int:
	var def: Dictionary = ConfigManager.get_gang_crew_member(crew_id)
	if def.is_empty():
		return 0
	var base_cost: float = float(def.get("hire_cost", 1500))
	var cfg: Dictionary = ConfigManager.get_gang_crew_config()
	var up_cfg: Dictionary = cfg.get("upgrade_formula", {}) as Dictionary
	var cost_mult: float = float(up_cfg.get("cost_multiplier", 1.26))
	var bt_mult: float = float(up_cfg.get("breakthrough_cost_mult", 3.0))
	var lv_idx: int = maxi(target_level, 1)
	var normal_cost: float = round(base_cost * pow(cost_mult, float(lv_idx - 1)))
	if is_crew_level_breakthrough(lv_idx):
		normal_cost = round(normal_cost * bt_mult)
	return maxi(int(normal_cost), 1)


func get_crew_upgrade_cost(crew_id: String) -> int:
	var lv: int = get_crew_level(crew_id)
	return get_crew_upgrade_cost_for_level(crew_id, lv + 1)


func _compute_crew_metrics_at_level(def: Dictionary, lv: int) -> Dictionary:
	var m_mult: int = ConfigManager.compute_milestone_multiplier(lv)
	var bt_count: int = 0
	for threshold in ConfigManager.get_milestone_levels():
		if lv >= threshold:
			bt_count += 1
	var base_val: float = float(def.get("base_value", 0.0))
	var per_lv: float = float(def.get("per_level", 0.0))
	var eff_val: float = 0.0
	var sec_val: float = 0.0
	var poison_pct: float = 0.0
	var burn_dps: float = 0.0
	var armor_break_pct: float = 0.0
	var heal_max_hp_pct: float = 0.0
	var slow_pct: float = 0.0
	var freeze_chance: float = 0.0
	var stun_chance: float = 0.0
	var cash_bonus_pct: float = 0.0
	var hex_miss_chance: float = 0.0
	var hex_crit_dmg_bonus: float = 0.0
	var cid: String = str(def.get("id", ""))

	if lv > 0:
		var lv_steps: float = float(lv - 1)
		eff_val = (base_val + per_lv * lv_steps) * float(m_mult)
		match cid:
			"crew_somtum_auntie":
				# Patch N: Poison % Max HP/sec scales every level: 2.0% + 0.25% * (lv - 1), cap 8.0% per stack (up to 5 stacks)
				var p_base: float = float(def.get("poison_pct_base", 0.02))
				var p_per: float = float(def.get("poison_pct_per_level", 0.0025))
				var p_cap: float = float(def.get("poison_pct_cap", 0.08))
				poison_pct = minf(p_base + p_per * lv_steps, p_cap)
				sec_val = poison_pct
			"crew_tech_student":
				# Patch N: Burn DoT + Armor Melt (+20% + 2.0% * (lv - 1), cap +100%) scale every single level
				var b_base: float = float(def.get("burn_dps_base", 16.0))
				var b_per: float = float(def.get("burn_dps_per_level", 6.5))
				burn_dps = (b_base + b_per * lv_steps) * float(m_mult)
				var ab_base: float = float(def.get("armor_break_pct", 0.20))
				var ab_per: float = float(def.get("armor_break_per_level", 0.02))
				var ab_cap: float = float(def.get("armor_break_cap", 1.00))
				armor_break_pct = minf(ab_base + ab_per * lv_steps, ab_cap)
				sec_val = armor_break_pct
			"crew_oliang_kid":
				# Patch N: % of Player Max HP heal (6% + 0.5% * (lv - 1), cap 20%) + Freeze & Slow scale every level
				var h_base: float = float(def.get("heal_pct_base", 0.06))
				var h_per: float = float(def.get("heal_pct_per_level", 0.005))
				var h_cap: float = float(def.get("heal_pct_cap", 0.20))
				heal_max_hp_pct = minf(h_base + h_per * lv_steps, h_cap)
				var sl_base: float = float(def.get("slow_pct", 0.30))
				var sl_per: float = float(def.get("slow_pct_per_level", 0.01))
				var sl_cap: float = float(def.get("slow_pct_cap", 0.65))
				slow_pct = minf(sl_base + sl_per * lv_steps, sl_cap)
				var fr_base: float = float(def.get("freeze_chance", 0.18))
				var fr_per: float = float(def.get("freeze_chance_per_level", 0.01))
				var fr_cap: float = float(def.get("freeze_chance_cap", 0.50))
				freeze_chance = minf(fr_base + fr_per * lv_steps, fr_cap)
				sec_val = heal_max_hp_pct
			"crew_win_moto":
				# Patch N: AoE DMG, Stun (+1%/Lv up to 45%), Cash bonus (+3%/Lv) scale every level
				var c_base: float = float(def.get("cash_bonus_base", 0.12))
				var c_per: float = float(def.get("cash_bonus_per_level", 0.03))
				cash_bonus_pct = c_base + c_per * lv_steps
				var st_base: float = float(def.get("stun_chance", 0.15))
				var st_per: float = float(def.get("stun_chance_per_level", 0.01))
				var st_cap: float = float(def.get("stun_chance_cap", 0.45))
				stun_chance = minf(st_base + st_per * lv_steps, st_cap)
				sec_val = cash_bonus_pct
			"crew_fortune_teller":
				# Patch N: Enemy Miss (+1%/Lv up to 45%), Crit DMG (+3%/Lv), Shard/Stone drop luck scale every level
				var sh_base: float = float(def.get("shard_base", 0.04))
				var sh_per: float = float(def.get("shard_per_level", 0.01))
				sec_val = sh_base + sh_per * lv_steps
				var hm_base: float = float(def.get("hex_miss_chance", 0.18))
				var hm_per: float = float(def.get("hex_miss_per_level", 0.01))
				var hm_cap: float = float(def.get("hex_miss_cap", 0.45))
				hex_miss_chance = minf(hm_base + hm_per * lv_steps, hm_cap)
				var hc_base: float = float(def.get("hex_crit_dmg_bonus", 0.35))
				var hc_per: float = float(def.get("hex_crit_dmg_per_level", 0.03))
				hex_crit_dmg_bonus = hc_base + hc_per * lv_steps

	return {
		"milestone_mult": m_mult,
		"breakthrough_count": bt_count,
		"vfx_scale": 1.0 + 0.25 * float(bt_count),
		"effective_value": eff_val,
		"secondary_value": sec_val,
		"poison_pct": poison_pct,
		"burn_dps": burn_dps,
		"armor_break_pct": armor_break_pct,
		"heal_max_hp_pct": heal_max_hp_pct,
		"slow_pct": slow_pct,
		"freeze_chance": freeze_chance,
		"stun_chance": stun_chance,
		"cash_bonus_pct": cash_bonus_pct,
		"hex_miss_chance": hex_miss_chance,
		"hex_crit_dmg_bonus": hex_crit_dmg_bonus,
	}


func get_crew_power(crew_id: String) -> Dictionary:
	var def: Dictionary = ConfigManager.get_gang_crew_member(crew_id)
	if def.is_empty():
		return {"ok": false, "hired": false, "deployed": false, "level": 0, "milestone_mult": 1, "effective_value": 0.0, "secondary_value": 0.0}
	var lv: int = get_crew_level(crew_id)
	var cur_m: Dictionary = _compute_crew_metrics_at_level(def, lv)
	var next_m: Dictionary = _compute_crew_metrics_at_level(def, lv + 1)
	var next_lv: int = lv + 1
	return {
		"ok": true,
		"id": crew_id,
		"name": str(def.get("name", crew_id)),
		"skill_name": str(def.get("skill_name", "")),
		"element": str(def.get("element", "")),
		"element_tag": str(def.get("element_tag", "")),
		"status_icon": str(def.get("status_icon", "")),
		"portrait_path": str(def.get("portrait_path", "")),
		"role": str(def.get("role", "")),
		"desc": str(def.get("desc", "")),
		"tint": str(def.get("tint", "#f59e0b")),
		"short_tag": str(def.get("short_tag", "ลูกน้อง")),
		"interval_sec": float(def.get("interval_sec", 4.5)),
		"hired": lv > 0,
		"deployed": lv > 0 and get_deployed_crew_ids().has(crew_id),
		"level": lv,
		"milestone_mult": int(cur_m["milestone_mult"]),
		"breakthrough_count": int(cur_m["breakthrough_count"]),
		"vfx_scale": float(cur_m["vfx_scale"]),
		"next_milestone": ConfigManager.get_next_milestone_level(lv),
		"is_next_breakthrough": is_crew_level_breakthrough(next_lv),
		"effective_value": float(cur_m["effective_value"]),
		"secondary_value": float(cur_m["secondary_value"]),
		"poison_pct": float(cur_m["poison_pct"]),
		"poison_duration": float(def.get("poison_duration", 5.0)),
		"poison_max_stacks": int(def.get("poison_max_stacks", 5)),
		"burn_dps": float(cur_m["burn_dps"]),
		"burn_duration": float(def.get("burn_duration", 5.0)),
		"armor_break_pct": float(cur_m["armor_break_pct"]),
		"heal_max_hp_pct": float(cur_m["heal_max_hp_pct"]),
		"slow_pct": float(cur_m["slow_pct"]),
		"slow_duration": float(def.get("slow_duration", 4.0)),
		"freeze_chance": float(cur_m["freeze_chance"]),
		"freeze_duration": float(def.get("freeze_duration", 1.5)),
		"stun_chance": float(cur_m["stun_chance"]),
		"stun_duration": float(def.get("stun_duration", 1.2)),
		"shock_duration": float(def.get("shock_duration", 4.5)),
		"cash_bonus_pct": float(cur_m["cash_bonus_pct"]),
		"hex_miss_chance": float(cur_m["hex_miss_chance"]),
		"hex_crit_dmg_bonus": float(cur_m["hex_crit_dmg_bonus"]),
		"hex_duration": float(def.get("hex_duration", 5.0)),
		"next_metrics": next_m,
		"upgrade_cost": get_crew_upgrade_cost(crew_id),
	}


func get_all_crew_summary() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for def in ConfigManager.get_gang_crew_members():
		var cid: String = str(def.get("id", ""))
		if not cid.is_empty():
			result.append(get_crew_power(cid))
	return result


func get_hired_crew_members() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for info in get_all_crew_summary():
		if bool(info.get("hired", false)):
			result.append(info)
	return result


func _compute_crew_invested_cash(crew_id: String) -> int:
	_ensure_gang_crew_initialized()
	var crew_dict: Dictionary = state.get("gang_crew", {}) as Dictionary
	var entry_v: Variant = crew_dict.get(crew_id, {})
	if not (entry_v is Dictionary):
		return 0
	var entry: Dictionary = entry_v as Dictionary
	var lv: int = maxi(int(entry.get("level", 0)), 0)
	if lv <= 0:
		return 0
	var tracked: int = maxi(int(entry.get("spent_cash", 0)), 0)
	if tracked > 0:
		return tracked
	var calc_total: int = 0
	for lv_i in range(1, lv + 1):
		calc_total += get_crew_upgrade_cost_for_level(crew_id, lv_i)
	return calc_total


func get_crew_respec_preview() -> Dictionary:
	_ensure_gang_crew_initialized()
	var cfg: Dictionary = ConfigManager.get_gang_crew_config()
	var gem_cost: int = maxi(int(cfg.get("respec_gem_cost", CREW_RESPEC_GEM_COST)), 1)
	var refund_pct: float = clampf(float(cfg.get("respec_refund_pct", CREW_RESPEC_REFUND_PCT)), 0.1, 1.0)
	var total_invested: int = 0
	var hired_count: int = 0
	for member in ConfigManager.get_gang_crew_members():
		var cid: String = str(member.get("id", ""))
		if cid.is_empty():
			continue
		if get_crew_level(cid) > 0:
			hired_count += 1
			total_invested += _compute_crew_invested_cash(cid)
	var refund_cash: int = int(round(float(total_invested) * refund_pct))
	return {
		"hired_count": hired_count,
		"total_invested_cash": total_invested,
		"refund_cash": refund_cash,
		"refund_pct": refund_pct,
		"gem_cost": gem_cost,
		"can_respec": total_invested > 0 and int(state.get("gems", 0)) >= gem_cost,
	}


func respec_all_gang_crew() -> Dictionary:
	var preview: Dictionary = get_crew_respec_preview()
	var total_invested: int = int(preview["total_invested_cash"])
	var gem_cost: int = int(preview["gem_cost"])
	var refund_cash: int = int(preview["refund_cash"])
	if total_invested <= 0:
		return {"ok": false, "reason": "no_crew_invested", "message_th": "ยังไม่มีลูกน้องที่อัปเกรดไว้ให้คืนเงิน"}
	var cur_gems: int = int(state.get("gems", 0))
	if cur_gems < gem_cost:
		return {"ok": false, "reason": "not_enough_gems", "gem_cost": gem_cost, "gems": cur_gems, "message_th": "Gems ไม่พอ! ต้องใช้ %d Gems" % gem_cost}

	_ensure_gang_crew_initialized()
	var crew_dict: Dictionary = state.get("gang_crew", {}) as Dictionary
	for member in ConfigManager.get_gang_crew_members():
		var cid: String = str(member.get("id", ""))
		if not cid.is_empty():
			crew_dict[cid] = {"level": 0, "spent_cash": 0}
	state["gang_crew"] = crew_dict
	state["deployed_crew_ids"] = []

	add_gems(-gem_cost)
	add_cash(refund_cash)
	recalculate_stats()
	save_game()
	EventBus.gang_crew_changed.emit(crew_dict.duplicate(true))
	EventBus.cash_sinks_updated.emit()
	EventBus.post_auto_log("รีเซ็ตลูกน้องแก๊งสำเร็จ! คืนเงิน 80%% (+%d Cash • ใช้ %d Gems)" % [refund_cash, gem_cost], "crew")
	return {
		"ok": true,
		"total_invested_cash": total_invested,
		"refund_cash": refund_cash,
		"gems_spent": gem_cost,
	}


func upgrade_crew_member(crew_id: String) -> Dictionary:
	var def: Dictionary = ConfigManager.get_gang_crew_member(crew_id)
	if def.is_empty():
		return {"ok": false, "reason": "unknown_crew"}
	var cost: int = get_crew_upgrade_cost(crew_id)
	if int(state.get("cash", 0)) < cost:
		return {"ok": false, "reason": "not_enough_cash", "cost": cost}

	_ensure_gang_crew_initialized()
	var crew_dict: Dictionary = state.get("gang_crew", {}) as Dictionary
	var prev_lv: int = get_crew_level(crew_id)
	var prev_spent: int = _compute_crew_invested_cash(crew_id)
	var new_lv: int = prev_lv + 1
	crew_dict[crew_id] = {"level": new_lv, "spent_cash": prev_spent + cost}
	state["gang_crew"] = crew_dict

	# Auto-deploy newly hired crew if an active slot (< 3) is open
	if prev_lv == 0:
		var dep_ids: Array[String] = get_deployed_crew_ids()
		if not dep_ids.has(crew_id) and dep_ids.size() < MAX_DEPLOYED_NPC_CREW:
			dep_ids.append(crew_id)
			state["deployed_crew_ids"] = dep_ids

	add_cash(-cost)
	recalculate_stats()
	var power_info: Dictionary = get_crew_power(crew_id)
	var milestone_hit: int = _detect_milestone_crossed(prev_lv, new_lv)
	var milestone_mult: int = int(power_info.get("milestone_mult", 1))

	progress_daily_quest("dq_crew_bid", 1)
	save_game()
	EventBus.gang_crew_changed.emit(crew_dict.duplicate(true))
	EventBus.cash_sinks_updated.emit()

	var cname: String = str(def.get("name", crew_id))
	if prev_lv == 0:
		EventBus.post_auto_log("รับลูกน้องใหม่เข้ามินิแก๊ง! %s Lv.1 พร้อมลุยซอย!" % cname, "crew")
	if milestone_hit > 0:
		EventBus.milestone_x2_reached.emit("crew", crew_id, milestone_hit, milestone_mult)
		EventBus.post_auto_log("ปลดล็อกขั้นทองลูกน้อง! %s แตะ Lv.%d พลังพุ่งถาวร x%d!" % [cname, milestone_hit, milestone_mult], "milestone")

	return {
		"ok": true,
		"crew_id": crew_id,
		"name": cname,
		"prev_level": prev_lv,
		"new_level": new_lv,
		"deployed": bool(power_info.get("deployed", false)),
		"cost_paid": cost,
		"next_cost": get_crew_upgrade_cost(crew_id),
		"milestone_hit": milestone_hit,
		"milestone_mult": milestone_mult,
		"power": power_info,
	}


func set_crew_level_for_test(crew_id: String, target_level: int) -> Dictionary:
	if not (OS.has_feature("debug") or DisplayServer.get_name() == "headless"):
		return {"ok": false, "reason": "debug_only"}
	var def: Dictionary = ConfigManager.get_gang_crew_member(crew_id)
	if def.is_empty():
		return {"ok": false, "reason": "unknown_crew"}
	_ensure_gang_crew_initialized()
	var crew_dict: Dictionary = state.get("gang_crew", {}) as Dictionary
	var prev_lv: int = get_crew_level(crew_id)
	var clamped_lv: int = maxi(target_level, 0)
	var spent_sum: int = 0
	for lv_i in range(1, clamped_lv + 1):
		spent_sum += get_crew_upgrade_cost_for_level(crew_id, lv_i)
	crew_dict[crew_id] = {"level": clamped_lv, "spent_cash": spent_sum}
	state["gang_crew"] = crew_dict
	var dep_ids: Array[String] = get_deployed_crew_ids()
	if clamped_lv > 0 and prev_lv == 0 and not dep_ids.has(crew_id) and dep_ids.size() < MAX_DEPLOYED_NPC_CREW:
		dep_ids.append(crew_id)
		state["deployed_crew_ids"] = dep_ids
	elif clamped_lv == 0 and dep_ids.has(crew_id):
		dep_ids.erase(crew_id)
		state["deployed_crew_ids"] = dep_ids
	recalculate_stats()
	EventBus.gang_crew_changed.emit(crew_dict.duplicate(true))
	return get_crew_power(crew_id)


# --- Patch J: 2-Slot Bidding Hired Soi Mercenaries ("ประมูลเช่ามือปืนในซอย") ---

const RIVAL_BOSS_NAMES_2499: Array[String] = [
	"เฮียหมู ตรอกจันทน์",
	"เจ๊ติ๋ม บางลำพู",
	"เสี่ยเปี๊ยก เยาวราช",
	"โก๋จ๊อด วงเวียนใหญ่",
	"ป๋าแหลม ท่าเตียน",
]


func _ensure_soi_mercenaries_initialized() -> void:
	var raw_pool: Variant = state.get("soi_mercenary_pool", [])
	if raw_pool is Array and not (raw_pool as Array).is_empty():
		_prune_expired_mercenaries()
		return

	var soi_id: String = str(state.get("soi_id", "ซอย 1"))
	var default_pool: Array = [
		{
			"id": "merc_dao_saphanphut",
			"name": "ดาว สะพานพุทธ",
			"soi_id": soi_id,
			"tier": 3,
			"level": 14,
			"gender": "female",
			"base_face_id": "face_base_07",
			"base_hair_id": "hair_base_14",
			"weapon_id": "wp_gold_sandal",
			"drip_id": "dr_floral_shirt",
			"combat_style": "ranged",
			"power": 1240,
			"dps": 48,
			"interval_sec": 3.2,
			"current_bid": 1500,
			"employer_id": "npc_boss_1",
			"employer_name": "โก๋จ๊อด วงเวียนใหญ่",
			"contract_expires_ts": 0,
			"player_paid_cash": 0,
		},
		{
			"id": "merc_pu_bottlebomb",
			"name": "ปุ๊ ระเบิดขวด",
			"soi_id": soi_id,
			"tier": 3,
			"level": 18,
			"gender": "male",
			"base_face_id": "face_base_04",
			"base_hair_id": "hair_base_08",
			"weapon_id": "wp_glass_bottle",
			"drip_id": "dr_denim_vest",
			"combat_style": "ranged",
			"power": 1420,
			"dps": 56,
			"interval_sec": 3.4,
			"current_bid": 2000,
			"employer_id": "npc_boss_2",
			"employer_name": "เฮียหมู ตรอกจันทน์",
			"contract_expires_ts": 0,
			"player_paid_cash": 0,
		},
		{
			"id": "merc_dam_esso",
			"name": "ดำ เอสโซ่",
			"soi_id": soi_id,
			"tier": 3,
			"level": 21,
			"gender": "male",
			"base_face_id": "face_base_02",
			"base_hair_id": "hair_base_06",
			"weapon_id": "wp_brass_knuckles",
			"drip_id": "dr_leather_jacket",
			"combat_style": "melee",
			"power": 1680,
			"dps": 64,
			"interval_sec": 3.1,
			"current_bid": 2600,
			"employer_id": "npc_boss_3",
			"employer_name": "เสี่ยเปี๊ยก เยาวราช",
			"contract_expires_ts": 0,
			"player_paid_cash": 0,
		},
		{
			"id": "merc_daeng_bireley",
			"name": "แดง ไบเล่ย์",
			"soi_id": soi_id,
			"tier": 4,
			"level": 28,
			"gender": "male",
			"base_face_id": "face_base_01",
			"base_hair_id": "hair_base_03",
			"weapon_id": "wp_barbed_bat",
			"drip_id": "dr_rayban_2499",
			"combat_style": "melee",
			"power": 2150,
			"dps": 82,
			"interval_sec": 2.9,
			"current_bid": 3800,
			"employer_id": "npc_boss_4",
			"employer_name": "เจ๊ติ๋ม บางลำพู",
			"contract_expires_ts": 0,
			"player_paid_cash": 0,
		},
		{
			"id": "merc_je_muay",
			"name": "เจ๊หมวย เยาวราช",
			"soi_id": soi_id,
			"tier": 4,
			"level": 32,
			"gender": "female",
			"base_face_id": "face_base_09",
			"base_hair_id": "hair_base_17",
			"weapon_id": "wp_gold_guitar",
			"drip_id": "dr_aviator_shades",
			"combat_style": "ranged",
			"power": 2480,
			"dps": 94,
			"interval_sec": 3.0,
			"current_bid": 4800,
			"employer_id": "npc_boss_5",
			"employer_name": "ป๋าแหลม ท่าเตียน",
			"contract_expires_ts": 0,
			"player_paid_cash": 0,
		},
		{
			"id": "merc_suea_banglamphu",
			"name": "เสือ บางลำพู",
			"soi_id": soi_id,
			"tier": 5,
			"level": 42,
			"gender": "male",
			"base_face_id": "face_base_06",
			"base_hair_id": "hair_base_11",
			"weapon_id": "wp_port_katana",
			"drip_id": "dr_white_silk_suit",
			"combat_style": "melee",
			"power": 3250,
			"dps": 128,
			"interval_sec": 2.7,
			"current_bid": 6800,
			"employer_id": "npc_boss_1",
			"employer_name": "เสี่ยเปี๊ยก เยาวราช",
			"contract_expires_ts": 0,
			"player_paid_cash": 0,
		},
	]
	state["soi_mercenary_pool"] = default_pool
	if not (state.get("hired_mercenary_ids", null) is Array):
		state["hired_mercenary_ids"] = []


func _prune_expired_mercenaries() -> void:
	var now_ts: int = int(Time.get_unix_time_from_system())
	var raw_pool: Variant = state.get("soi_mercenary_pool", [])
	if not (raw_pool is Array):
		return
	var pool: Array = raw_pool as Array
	var raw_hired: Variant = state.get("hired_mercenary_ids", [])
	var hired: Array = (raw_hired as Array).duplicate() if (raw_hired is Array) else []
	var changed: bool = false

	for entry_v in pool:
		if not (entry_v is Dictionary):
			continue
		var entry: Dictionary = entry_v as Dictionary
		var mid: String = str(entry.get("id", ""))
		if str(entry.get("employer_id", "")) == "player":
			var exp_ts: int = int(entry.get("contract_expires_ts", 0))
			if exp_ts > 0 and now_ts >= exp_ts:
				entry["employer_id"] = "free_agent"
				entry["employer_name"] = "ว่างงานหน้าซอย"
				entry["contract_expires_ts"] = 0
				entry["player_paid_cash"] = 0
				if hired.has(mid):
					hired.erase(mid)
				changed = true

	var clean_hired: Array = []
	for hid in hired:
		var sid: String = str(hid)
		var is_valid: bool = false
		for entry_v in pool:
			if entry_v is Dictionary and str((entry_v as Dictionary).get("id", "")) == sid and str((entry_v as Dictionary).get("employer_id", "")) == "player":
				is_valid = true
				break
		if is_valid and not clean_hired.has(sid) and clean_hired.size() < MAX_HIRED_MERCENARIES:
			clean_hired.append(sid)
		else:
			changed = true

	if changed:
		state["soi_mercenary_pool"] = pool
		state["hired_mercenary_ids"] = clean_hired


func _get_mercenary_tier_mult(entry: Dictionary) -> float:
	var mid: String = str(entry.get("id", ""))
	match mid:
		"merc_dao_saphanphut":
			return 0.35
		"merc_pu_bottlebomb":
			return 0.45
		"merc_dam_esso":
			return 0.55
		"merc_daeng_bireley":
			return 0.72
		"merc_je_muay":
			return 0.85
		"merc_suea_banglamphu":
			return 1.05
	var tier_n: int = clampi(int(entry.get("tier", 3)), 1, 6)
	return 0.25 + float(tier_n - 1) * 0.20


func compute_mercenary_scaled_base_bid(entry: Dictionary) -> int:
	var player_lv: int = maxi(int(state.get("level", 1)), 1)
	var tier_mult: float = _get_mercenary_tier_mult(entry)
	var scaled: float = round(1200.0 * pow(1.065, float(player_lv)) * tier_mult)
	return maxi(int(scaled), 300)


func compute_mercenary_scaled_combat_stats(entry: Dictionary) -> Dictionary:
	var player_lv: int = maxi(int(state.get("level", 1)), 1)
	var cur_stage: int = maxi(get_current_stage(), 1)
	var tier_mult: float = _get_mercenary_tier_mult(entry)
	var base_dps: float = maxf(float(entry.get("dps", 50.0)), 25.0)
	var player_base_dmg: float = maxf(float(computed_stats.get("base_dmg", 20.0)), 12.0)
	var eff_aps: float = maxf(float(computed_stats.get("effective_aps", 1.0)), 0.95)
	var aura_mult: float = 1.0 + maxf(float(computed_stats.get("crew_merc_dmg_bonus_pct", 0.0)), 0.0)
	var stage_diff: Dictionary = ConfigManager.get_stage_difficulty_multipliers(cur_stage)
	var stage_hp_mult: float = maxf(float(stage_diff.get("hp_mult", 1.0)), 1.0)
	var stage_ref_dps: float = 28.0 * stage_hp_mult * tier_mult
	var player_ref_dps: float = (player_base_dmg * eff_aps) * (0.45 + 0.30 * tier_mult)
	var lv_ref_dps: float = base_dps * (1.0 + float(maxi(player_lv - 1, 0)) * 0.14) * tier_mult
	var eff_dps: int = maxi(int(round(maxf(maxf(stage_ref_dps, player_ref_dps), lv_ref_dps) * aura_mult)), 25)
	var player_max_hp: int = get_player_max_hp()
	var eff_hp: int = maxi(int(round(float(player_max_hp) * (0.85 + 0.45 * tier_mult))), 200)
	var eff_power: int = maxi(int(round(float(eff_dps) * 22.0 + float(eff_hp) * 0.25)), 500)
	return {
		"dps": eff_dps,
		"hp": eff_hp,
		"power": eff_power,
		"tier_mult": tier_mult,
	}


func _get_mercenary_effective_current_bid(entry: Dictionary) -> int:
	var scaled_base: int = compute_mercenary_scaled_base_bid(entry)
	var stored_bid: int = maxi(int(entry.get("current_bid", scaled_base)), 100)
	if str(entry.get("employer_id", "")) == "player":
		return maxi(stored_bid, 100)
	return maxi(stored_bid, scaled_base)


func get_mercenary_next_bid_cost(merc_id: String) -> int:
	_ensure_soi_mercenaries_initialized()
	var pool: Array = state.get("soi_mercenary_pool", []) as Array
	for entry_v in pool:
		if entry_v is Dictionary and str((entry_v as Dictionary).get("id", "")) == merc_id:
			var cur_bid: int = _get_mercenary_effective_current_bid(entry_v as Dictionary)
			return maxi(int(ceil(float(cur_bid) * MERCENARY_BID_STEP_MULT)), cur_bid + 100)
	return 0


func get_soi_mercenary_pool() -> Array[Dictionary]:
	_ensure_soi_mercenaries_initialized()
	var now_ts: int = int(Time.get_unix_time_from_system())
	var out: Array[Dictionary] = []
	var pool: Array = state.get("soi_mercenary_pool", []) as Array
	for entry_v in pool:
		if not (entry_v is Dictionary):
			continue
		var d: Dictionary = (entry_v as Dictionary).duplicate(true)
		var eff_cur_bid: int = _get_mercenary_effective_current_bid(d)
		var scaled_combat: Dictionary = compute_mercenary_scaled_combat_stats(d)
		d["current_bid"] = eff_cur_bid
		d["scaled_base_bid"] = compute_mercenary_scaled_base_bid(d)
		d["dps"] = int(scaled_combat["dps"])
		d["hp"] = int(scaled_combat["hp"])
		d["power"] = int(scaled_combat["power"])
		d["next_bid_cost"] = maxi(int(ceil(float(eff_cur_bid) * MERCENARY_BID_STEP_MULT)), eff_cur_bid + 100)
		d["is_hired_by_player"] = (str(d.get("employer_id", "")) == "player")
		var exp_ts: int = int(d.get("contract_expires_ts", 0))
		d["remaining_sec"] = maxi(exp_ts - now_ts, 0) if d["is_hired_by_player"] else 0
		out.append(d)
	return out


func get_hired_mercenaries() -> Array[Dictionary]:
	_ensure_soi_mercenaries_initialized()
	var hired_ids: Array = state.get("hired_mercenary_ids", []) as Array
	var pool_list: Array[Dictionary] = get_soi_mercenary_pool()
	var out: Array[Dictionary] = []
	for hid in hired_ids:
		var sid: String = str(hid)
		for entry in pool_list:
			if str(entry.get("id", "")) == sid and bool(entry.get("is_hired_by_player", false)):
				out.append(entry)
				break
		if out.size() >= MAX_HIRED_MERCENARIES:
			break
	return out


func bid_hire_mercenary(merc_id: String) -> Dictionary:
	_ensure_soi_mercenaries_initialized()
	var pool: Array = state.get("soi_mercenary_pool", []) as Array
	var target_idx: int = -1
	for i in range(pool.size()):
		if pool[i] is Dictionary and str((pool[i] as Dictionary).get("id", "")) == merc_id:
			target_idx = i
			break
	if target_idx < 0:
		return {"ok": false, "reason": "unknown_mercenary"}

	var entry: Dictionary = pool[target_idx] as Dictionary
	var hired_ids: Array = (state.get("hired_mercenary_ids", []) as Array).duplicate()
	var already_mine: bool = (str(entry.get("employer_id", "")) == "player") and hired_ids.has(merc_id)
	if not already_mine and hired_ids.size() >= MAX_HIRED_MERCENARIES:
		return {
			"ok": false,
			"reason": "slots_full",
			"max_slots": MAX_HIRED_MERCENARIES,
			"message_th": "ช่องมือปืนรับจ้างเต็ม %d/%d แล้ว! ปลดสัญญาคนเก่าก่อนประมูลใหม่" % [hired_ids.size(), MAX_HIRED_MERCENARIES],
		}

	var cur_bid: int = _get_mercenary_effective_current_bid(entry)
	var bid_cost: int = maxi(int(ceil(float(cur_bid) * MERCENARY_BID_STEP_MULT)), cur_bid + 100)
	var cur_cash: int = int(state.get("cash", 0))
	if cur_cash < bid_cost:
		return {
			"ok": false,
			"reason": "not_enough_cash",
			"cost": bid_cost,
			"message_th": "Cash ไม่พอบิดแย่งตัว! (ต้องใช้ %d Cash)" % bid_cost,
		}

	var prev_boss: String = str(entry.get("employer_name", "คู่แข่งในซอย"))
	var player_name: String = str(state.get("player_name", "พี่เท่ซอย 1"))
	var now_ts: int = int(Time.get_unix_time_from_system())

	add_cash(-bid_cost)
	entry["current_bid"] = bid_cost
	entry["employer_id"] = "player"
	entry["employer_name"] = player_name
	entry["contract_expires_ts"] = now_ts + MERCENARY_CONTRACT_SEC
	entry["player_paid_cash"] = bid_cost
	pool[target_idx] = entry
	state["soi_mercenary_pool"] = pool

	if not hired_ids.has(merc_id):
		hired_ids.append(merc_id)
	state["hired_mercenary_ids"] = hired_ids

	progress_daily_quest("dq_crew_bid", 1)
	save_game()

	var mname: String = str(entry.get("name", merc_id))
	var drama_msg: String = "🔥 %s ทุ่มเงิน %d Cash แย่งตัว [%s] มาช่วยตีซอย (สัญญา 6 ชม.)!" % [player_name, bid_cost, mname]
	EventBus.post_auto_log(drama_msg, "bidding")
	EventBus.mercenaries_changed.emit(get_hired_mercenaries())
	EventBus.gang_crew_changed.emit((state.get("gang_crew", {}) as Dictionary).duplicate(true))
	EventBus.bidding_updated.emit()

	return {
		"ok": true,
		"mercenary_id": merc_id,
		"name": mname,
		"bid_paid": bid_cost,
		"prev_employer": prev_boss,
		"contract_expires_ts": int(entry["contract_expires_ts"]),
		"contract_duration_sec": MERCENARY_CONTRACT_SEC,
		"hired_count": hired_ids.size(),
		"max_slots": MAX_HIRED_MERCENARIES,
		"drama_message": drama_msg,
	}


func release_mercenary(merc_id: String) -> Dictionary:
	_ensure_soi_mercenaries_initialized()
	var pool: Array = state.get("soi_mercenary_pool", []) as Array
	var hired_ids: Array = (state.get("hired_mercenary_ids", []) as Array).duplicate()
	if not hired_ids.has(merc_id):
		return {"ok": false, "reason": "not_hired"}
	hired_ids.erase(merc_id)
	state["hired_mercenary_ids"] = hired_ids
	for i in range(pool.size()):
		if pool[i] is Dictionary and str((pool[i] as Dictionary).get("id", "")) == merc_id:
			var e: Dictionary = pool[i] as Dictionary
			e["employer_id"] = "free_agent"
			e["employer_name"] = "ว่างงานหน้าซอย"
			e["contract_expires_ts"] = 0
			e["player_paid_cash"] = 0
			pool[i] = e
			break
	state["soi_mercenary_pool"] = pool
	save_game()
	EventBus.mercenaries_changed.emit(get_hired_mercenaries())
	EventBus.gang_crew_changed.emit((state.get("gang_crew", {}) as Dictionary).duplicate(true))
	EventBus.bidding_updated.emit()
	return {"ok": true, "mercenary_id": merc_id, "hired_count": hired_ids.size()}


func simulate_rival_mercenary_outbid(force_merc_id: String = "") -> Dictionary:
	_ensure_soi_mercenaries_initialized()
	var hired_ids: Array = (state.get("hired_mercenary_ids", []) as Array).duplicate()
	if hired_ids.is_empty():
		return {"ok": false, "reason": "no_hired_mercenaries"}

	var target_id: String = force_merc_id if (not force_merc_id.is_empty() and hired_ids.has(force_merc_id)) else str(hired_ids[randi() % hired_ids.size()])
	var pool: Array = state.get("soi_mercenary_pool", []) as Array
	var target_idx: int = -1
	for i in range(pool.size()):
		if pool[i] is Dictionary and str((pool[i] as Dictionary).get("id", "")) == target_id:
			target_idx = i
			break
	if target_idx < 0:
		return {"ok": false, "reason": "unknown_mercenary"}

	var entry: Dictionary = pool[target_idx] as Dictionary
	var prev_bid: int = _get_mercenary_effective_current_bid(entry)
	var refund_cash: int = maxi(int(entry.get("player_paid_cash", prev_bid)), prev_bid)
	var rival_bid: int = maxi(int(ceil(float(prev_bid) * MERCENARY_BID_STEP_MULT)), prev_bid + 100)
	var rival_boss: String = RIVAL_BOSS_NAMES_2499[randi() % RIVAL_BOSS_NAMES_2499.size()]

	entry["current_bid"] = rival_bid
	entry["employer_id"] = "rival_%d" % (randi() % 900 + 100)
	entry["employer_name"] = rival_boss
	entry["contract_expires_ts"] = 0
	entry["player_paid_cash"] = 0
	pool[target_idx] = entry
	state["soi_mercenary_pool"] = pool

	hired_ids.erase(target_id)
	state["hired_mercenary_ids"] = hired_ids

	# Refund player's Cash so they can immediately bid back!
	add_cash(refund_cash)
	save_game()

	var mname: String = str(entry.get("name", target_id))
	var drama_msg: String = "⚡ %s เกทับ %d Cash ฉกตัว [%s] ออกจากแก๊งคุณ! (คืนเงิน %d Cash ให้แล้ว)" % [rival_boss, rival_bid, mname, refund_cash]
	EventBus.post_auto_log(drama_msg, "bidding")
	EventBus.mercenaries_changed.emit(get_hired_mercenaries())
	EventBus.gang_crew_changed.emit((state.get("gang_crew", {}) as Dictionary).duplicate(true))
	EventBus.bidding_updated.emit()

	return {
		"ok": true,
		"mercenary_id": target_id,
		"name": mname,
		"rival_boss": rival_boss,
		"rival_bid": rival_bid,
		"refunded_cash": refund_cash,
		"drama_message": drama_msg,
	}


func set_stat_level_for_test(stat_key: String, target_level: int) -> int:
	var clean_key: String = _normalize_stat_key(stat_key)
	if not (OS.has_feature("debug") or DisplayServer.get_name() == "headless"):
		return int(computed_stats.get(clean_key, 0))
	if not (clean_key in BASE_STAT_KEYS):
		return 0
	_ensure_stat_mastery_initialized()
	var mastery: Dictionary = state.get("stat_mastery", {}) as Dictionary
	mastery[clean_key] = {"level": maxi(target_level, 1), "exp": 0}
	state["stat_mastery"] = mastery
	recalculate_stats()
	return int(computed_stats.get(clean_key, 0))


# --- Boss Farm Mode ("ฟาร์มซอยหาทุน") ---

func is_boss_farm_mode() -> bool:
	return bool(state.get("boss_farm_mode", false))


func set_boss_farm_mode(enabled: bool) -> void:
	state["boss_farm_mode"] = enabled
	save_game()


# --- Wanted Poster ("ใบประกาศจับค่าหัว 2499") ---

func get_self_player_id() -> String:
	var tg: Node = get_node_or_null("/root/TelegramBridge")
	if tg != null and tg.has_method("get_user_id"):
		var uid_str: String = str(tg.call("get_user_id")).strip_edges()
		if not uid_str.is_empty():
			return uid_str
	return "self"


func is_self_wanted_poster(poster: Dictionary) -> bool:
	if poster.is_empty():
		return false
	if bool(poster.get("is_self_poster", false)):
		return true
	var tpid: String = str(poster.get("target_player_id", "")).strip_edges()
	if tpid == "self" or (not tpid.is_empty() and tpid == get_self_player_id()):
		return true
	return false


func create_wanted_poster(target_info: Dictionary = {}) -> Dictionary:
	var now_ts: int = int(Time.get_unix_time_from_system())
	var stage_num: int = get_current_stage()
	var tier_num: int = maxi(int(target_info.get("tier", state.get("tier", 1))), 1)
	var my_name: String = str(state.get("player_name", "ไอ้หนุ่มซอย 1"))
	var my_id: String = get_self_player_id()
	var pname: String = str(target_info.get("player_name", my_name))
	var soi_id: String = str(target_info.get("soi_id", state.get("soi_id", "ซอย 1")))
	var bounty_cash: int = maxi(int(target_info.get("bounty_cash", (600 + stage_num * 250) * tier_num)), 500)
	var bounty_shards: int = maxi(int(target_info.get("bounty_shards", 2)), 1)
	var target_pid: String = str(target_info.get("target_player_id", target_info.get("player_id", ""))).strip_edges()
	var is_self: bool = bool(target_info.get("is_self_poster", false))
	if target_pid.is_empty():
		if is_self or pname == my_name:
			target_pid = my_id
			is_self = true
		else:
			target_pid = "wanted_target_%d" % randi_range(1000, 9999)
	elif target_pid == my_id or target_pid == "self":
		is_self = true

	var pid: String = "wanted_%d_%d" % [now_ts, randi_range(100, 999)]
	var poster: Dictionary = {
		"id": pid,
		"target_player_id": target_pid,
		"is_self_poster": is_self,
		"player_name": pname,
		"soi_id": soi_id,
		"tier": tier_num,
		"level": int(target_info.get("level", state.get("level", 1))),
		"gender": str(target_info.get("gender", state.get("gender", "male"))),
		"victim_name": str(target_info.get("victim_name", "ชาวซอย 2499")),
		"steal_streak": int(target_info.get("steal_streak", 3)),
		"bounty_cash": bounty_cash,
		"bounty_shards": bounty_shards,
		"claimed": false,
		"created_ts": now_ts,
	}
	var list_var: Variant = state.get("wanted_posters", [])
	var posters: Array = list_var as Array if list_var is Array else []
	posters.push_front(poster)
	if posters.size() > 10:
		posters.resize(10)
	state["wanted_posters"] = posters
	save_game()

	var msg: String = "ใบประกาศจับค่าหัว 2499! [%s] ล้วงติดกัน %d ครั้ง! ค่าหัว +%d Cash + %d S Shard (ล่าได้ในเวฟ 9 / บอสซอย)" % [
		pname,
		int(poster["steal_streak"]),
		bounty_cash,
		bounty_shards,
	]
	EventBus.post_auto_log(msg, "wanted_poster", {
		"action_type": "hunt_wanted",
		"action_label": "ล่าค่าหัว +%d$" % bounty_cash,
		"target_data": poster.duplicate(true),
	})
	EventBus.wanted_poster_posted.emit(poster.duplicate(true))
	return poster


func get_wanted_posters() -> Array:
	var list_var: Variant = state.get("wanted_posters", [])
	if list_var is Array:
		return (list_var as Array).duplicate(true)
	return []


func get_active_wanted_poster(include_self: bool = false) -> Dictionary:
	var list_var: Variant = state.get("wanted_posters", [])
	if not (list_var is Array):
		return {}
	for entry in (list_var as Array):
		if entry is Dictionary and not bool((entry as Dictionary).get("claimed", false)):
			var p_dict: Dictionary = entry as Dictionary
			if not include_self and is_self_wanted_poster(p_dict):
				continue
			return p_dict.duplicate(true)
	return {}


func claim_wanted_bounty(poster_id: String, source: String = "wave9") -> Dictionary:
	var list_var: Variant = state.get("wanted_posters", [])
	if not (list_var is Array):
		return {"ok": false, "reason": "no_posters"}
	var posters: Array = list_var as Array
	var saw_self_poster: bool = false
	for i in range(posters.size()):
		if posters[i] is Dictionary:
			var p: Dictionary = posters[i] as Dictionary
			if str(p.get("id", "")) == poster_id or (poster_id.is_empty() and not bool(p.get("claimed", false))):
				if is_self_wanted_poster(p):
					if not poster_id.is_empty():
						return {"ok": false, "reason": "cannot_claim_own_bounty"}
					saw_self_poster = true
					continue
				if bool(p.get("claimed", false)):
					return {"ok": false, "reason": "already_claimed"}
				p["claimed"] = true
				p["claimed_source"] = source
				posters[i] = p
				state["wanted_posters"] = posters
				var b_cash: int = int(p.get("bounty_cash", 600))
				var b_shards: int = int(p.get("bounty_shards", 2))
				add_cash(b_cash)
				add_shards("S", b_shards)
				save_game()
				var bounty_res: Dictionary = {
					"ok": true,
					"poster_id": str(p.get("id", "")),
					"player_name": str(p.get("player_name", "")),
					"source": source,
					"cash_gained": b_cash,
					"shards_gained": b_shards,
				}
				EventBus.post_auto_log(
					"ปิดบัญชีค่าหัว 2499! จัดการ %s (%s) รับรางวัลนำจับ +%d Cash + %d S Shard!" % [
						str(p.get("player_name", "")),
						source,
						b_cash,
						b_shards,
					],
					"wanted_bounty"
				)
				EventBus.wanted_bounty_claimed.emit(bounty_res)
				return bounty_res
	if saw_self_poster:
		return {"ok": false, "reason": "cannot_claim_own_bounty"}
	return {"ok": false, "reason": "poster_not_found"}


# --- Passing Bonus Cart ("รถซาเล้งของหลุด / นกพิราบ") ---

const PASSING_CART_MIN_COOLDOWN_SEC := 10


func claim_passing_cart_reward(reward_type: String, stage_num: int = -1, doubled: bool = false, claim_token: String = "", is_share_bonus: bool = false) -> Dictionary:
	var now_ts: int = int(Time.get_unix_time_from_system())
	var clean_token: String = claim_token.strip_edges()
	var claims_var: Variant = state.get("last_cart_claims", {})
	var claims: Dictionary = claims_var as Dictionary if claims_var is Dictionary else {}
	var share_delta_mode: bool = is_share_bonus

	if not clean_token.is_empty():
		var rec_var: Variant = claims.get(clean_token, {})
		var rec: Dictionary = rec_var as Dictionary if rec_var is Dictionary else {}
		if share_delta_mode:
			if not bool(rec.get("base_claimed", false)):
				return {"ok": false, "reason": "base_not_claimed", "claim_token": clean_token}
			if bool(rec.get("share_bonus_claimed", false)):
				return {"ok": false, "reason": "share_bonus_already_claimed", "claim_token": clean_token}
			if reward_type.strip_edges().is_empty() and not str(rec.get("reward_type", "")).is_empty():
				reward_type = str(rec.get("reward_type", ""))
		else:
			if bool(rec.get("base_claimed", false)):
				return {"ok": false, "reason": "already_claimed", "claim_token": clean_token}
			var last_ts: int = int(state.get("last_cart_claim_ts", 0))
			if last_ts > 0 and (now_ts - last_ts) < PASSING_CART_MIN_COOLDOWN_SEC:
				return {
					"ok": false,
					"reason": "on_cooldown",
					"cooldown_remaining": PASSING_CART_MIN_COOLDOWN_SEC - (now_ts - last_ts),
					"claim_token": clean_token,
				}

	var st: int = stage_num if stage_num > 0 else get_current_stage()
	# When claiming the share x2 bonus delta after base claim, only grant the remaining +1x (total 2x).
	var mult: int = 1 if share_delta_mode else (2 if doubled else 1)
	var clean_type: String = reward_type.strip_edges().to_lower()
	if clean_type.is_empty():
		var pool: Array[String] = ["cash_x5_wave", "reset_move_cds", "fire_fist_buff", "free_shards"]
		clean_type = pool[randi() % pool.size()]

	var res: Dictionary = {
		"ok": true,
		"reward_type": clean_type,
		"doubled": doubled or share_delta_mode,
		"is_share_bonus": share_delta_mode,
		"claim_token": clean_token,
		"cash_gained": 0,
		"shards_gained": 0,
		"reset_move_cds": false,
		"fire_fist_sec": 0.0,
		"title": "",
		"summary": "",
	}
	match clean_type:
		"cash_x5_wave":
			var base_wave_cash: int = ConfigManager.compute_enemy_cash_reward(st, 5)
			var gain: int = maxi(base_wave_cash * 5 * mult, 150 * mult)
			add_cash(gain)
			res["cash_gained"] = gain
			res["title"] = "รถซาเล้งของหลุด — เงินก้อนโต!"
			res["summary"] = "+%d Cash (x5 เวฟ%s)" % [gain, " • โบนัสแชร์ x2!" if (doubled or share_delta_mode) else ""]
		"reset_move_cds":
			res["reset_move_cds"] = true
			var bonus_cash: int = 120 * st * (1 if (doubled or share_delta_mode) else 0)
			if bonus_cash > 0:
				add_cash(bonus_cash)
				res["cash_gained"] = bonus_cash
			res["title"] = "นกพิราบส่งโอเลี้ยง — รีเซ็ตท่าไม้ตาย!"
			res["summary"] = "รีเซ็ตคูลดาวน์ท่าต่อสู้ทั้งหมดทันที!%s" % (" (+%d$ แชร์)" % bonus_cash if bonus_cash > 0 else "")
		"fire_fist_buff":
			var dur: float = 20.0 * float(mult)
			res["fire_fist_sec"] = dur
			res["title"] = "บัฟหมัดไฟ 2499!"
			res["summary"] = "พลังหมัดพุ่ง +60%% นาน %.0f วิ!" % dur
		"free_shards":
			var sh: int = 2 * mult
			add_shards("S", sh)
			res["shards_gained"] = sh
			res["title"] = "กล่องของหลุด — เศษ Shard ฟรี!"
			res["summary"] = "+%d เศษ S Shard!" % sh
		_:
			var fallback_cash: int = 250 * st * mult
			add_cash(fallback_cash)
			res["cash_gained"] = fallback_cash
			res["title"] = "ของหลุดกลางซอย!"
			res["summary"] = "+%d Cash!" % fallback_cash

	if not clean_token.is_empty():
		var rec_save: Dictionary = claims.get(clean_token, {}) as Dictionary
		if share_delta_mode:
			rec_save["share_bonus_claimed"] = true
			rec_save["share_ts"] = now_ts
		else:
			rec_save["base_claimed"] = true
			rec_save["share_bonus_claimed"] = false
			rec_save["reward_type"] = clean_type
			rec_save["base_ts"] = now_ts
			state["last_cart_claim_ts"] = now_ts
		claims[clean_token] = rec_save
		# Trim old claim tokens to keep save compact
		if claims.size() > 20:
			var keys_arr: Array = claims.keys()
			claims.erase(keys_arr[0])
		state["last_cart_claims"] = claims

	if not share_delta_mode:
		progress_daily_quest("dq_activity", 1)
	save_game()
	EventBus.passing_cart_claimed.emit(res)
	EventBus.post_auto_log("%s — %s" % [str(res["title"]), str(res["summary"])], "patrol")
	return res


# ==============================================================================
# PATCH G: Deep Item Economy (1★–5★ Star Merge, +1..+10 Enhance & Repair,
#          Single-Part Cash/Gem Reroll, Closed-Loop Black Market Mock)
# ==============================================================================


func normalize_equipment_instance(item_data: Dictionary) -> Dictionary:
	var d: Dictionary = item_data.duplicate(true)
	var iid: String = str(d.get("item_id", d.get("id", d.get("catalog_id", "")))).strip_edges()
	if not iid.is_empty():
		d["item_id"] = iid
		d["id"] = iid
		d["catalog_id"] = iid
	if str(d.get("uid", "")).strip_edges().is_empty():
		var cat_fallback: String = str(d.get("category", d.get("slot_id", "weapon")))
		d["uid"] = "eq_%s_%d_%d" % [cat_fallback, Time.get_ticks_usec(), randi_range(100, 999)]
	d["star"] = clampi(int(d.get("star", 1)), 1, 5)
	d["enhance"] = clampi(int(d.get("enhance", 0)), 0, 10)
	d["broken_until_ts"] = maxi(int(d.get("broken_until_ts", 0)), 0)
	d["bound"] = bool(d.get("bound", false))
	var cat_norm: String = str(d.get("category", d.get("slot_id", ""))).strip_edges().to_lower()
	if cat_norm == "weapon":
		var cur_rng: String = str(d.get("attack_range", "")).strip_edges().to_lower()
		if cur_rng != "ranged" and cur_rng != "melee":
			d["attack_range"] = ConfigManager.get_weapon_attack_range(iid)
	# Patch N migration: rename any legacy CHA stat key inside saved items -> DEF
	for st_field in ["stats", "mod"]:
		var st_v: Variant = d.get(st_field, null)
		if st_v is Dictionary and (st_v as Dictionary).has("CHA"):
			var st_d: Dictionary = (st_v as Dictionary).duplicate(true)
			var cha_val: Variant = st_d["CHA"]
			st_d.erase("CHA")
			st_d["DEF"] = float(st_d.get("DEF", 0.0)) + float(cha_val)
			d[st_field] = st_d
	return d


func is_item_broken(item_data: Dictionary, now_ts: int = -1) -> bool:
	var cur_ts: int = now_ts if now_ts >= 0 else int(Time.get_unix_time_from_system())
	return int(item_data.get("broken_until_ts", 0)) > cur_ts


func get_item_break_remaining_sec(item_data: Dictionary, now_ts: int = -1) -> int:
	var cur_ts: int = now_ts if now_ts >= 0 else int(Time.get_unix_time_from_system())
	return maxi(int(item_data.get("broken_until_ts", 0)) - cur_ts, 0)


func _check_expired_broken_equipment(now_ts: int) -> void:
	var changed_any: bool = false
	var inv: Array = state.get("inventory", [])
	for i in range(inv.size()):
		if inv[i] is Dictionary:
			var it: Dictionary = inv[i] as Dictionary
			var bts: int = int(it.get("broken_until_ts", 0))
			if bts > 0 and bts <= now_ts:
				it["broken_until_ts"] = 0
				inv[i] = it
				changed_any = true

	var equip_changed_flag: bool = false
	var equip_dict: Dictionary = state.get("equipment", {})
	for cat_id in equip_dict.keys():
		var eq_entry: Variant = equip_dict[cat_id]
		if eq_entry is Dictionary and not (eq_entry as Dictionary).is_empty():
			var eq_d: Dictionary = eq_entry as Dictionary
			var bts: int = int(eq_d.get("broken_until_ts", 0))
			if bts > 0 and bts <= now_ts:
				eq_d["broken_until_ts"] = 0
				equip_dict[cat_id] = eq_d
				equip_changed_flag = true
				changed_any = true

	if changed_any:
		state["inventory"] = inv
		state["equipment"] = equip_dict
		recalculate_stats()
		save_game()
		EventBus.inventory_changed.emit(inv)
		if equip_changed_flag:
			EventBus.equipment_changed.emit(equip_dict)


func _find_inventory_index_by_uid(item_uid: String) -> int:
	var inv: Array = state.get("inventory", [])
	for i in range(inv.size()):
		if inv[i] is Dictionary and str((inv[i] as Dictionary).get("uid", "")) == item_uid:
			return i
	return -1


func _sync_inventory_item_to_equipped(updated_item: Dictionary) -> void:
	var uid: String = str(updated_item.get("uid", ""))
	if uid.is_empty():
		return
	var equip_dict: Dictionary = state.get("equipment", {})
	var synced: bool = false
	for cat_id in equip_dict.keys():
		var entry: Variant = equip_dict[cat_id]
		if entry is Dictionary and str((entry as Dictionary).get("uid", "")) == uid:
			equip_dict[cat_id] = updated_item.duplicate(true)
			synced = true
	if synced:
		state["equipment"] = equip_dict
		EventBus.equipment_changed.emit(equip_dict)


# --- 1. 1★–5★ Star Merge System ---


func find_merge_candidates(item_uid: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var idx: int = _find_inventory_index_by_uid(item_uid)
	if idx < 0:
		return result
	var inv: Array = state.get("inventory", [])
	var base_item: Dictionary = normalize_equipment_instance(inv[idx] as Dictionary)
	var now_ts: int = int(Time.get_unix_time_from_system())
	if is_item_broken(base_item, now_ts):
		return result
	var base_id: String = str(base_item.get("item_id", ""))
	var base_star: int = int(base_item.get("star", 1))
	var max_star: int = int(ConfigManager.get_star_merge_config().get("max_star", 5))
	if base_id.is_empty() or base_star >= max_star:
		return result
	for i in range(inv.size()):
		if i == idx or not (inv[i] is Dictionary):
			continue
		var cand: Dictionary = normalize_equipment_instance(inv[i] as Dictionary)
		if is_item_broken(cand, now_ts):
			continue
		if str(cand.get("item_id", "")) == base_id and int(cand.get("star", 1)) == base_star:
			result.append(cand)
	return result


func merge_equipment_stars(uid_a: String, uid_b: String) -> Dictionary:
	if uid_a.is_empty() or uid_b.is_empty() or uid_a == uid_b:
		return {"ok": false, "reason": "invalid_uids", "message_th": "ไม่พบชิ้นส่วนซ้ำที่พร้อมผสมดาวในกระเป๋า"}
	var inv: Array = state.get("inventory", [])
	var idx_a: int = _find_inventory_index_by_uid(uid_a)
	var idx_b: int = _find_inventory_index_by_uid(uid_b)
	if idx_a < 0 or idx_b < 0:
		return {"ok": false, "reason": "not_found", "message_th": "ไม่พบชิ้นส่วนซ้ำที่พร้อมผสมดาวในกระเป๋า"}

	var item_a: Dictionary = normalize_equipment_instance(inv[idx_a] as Dictionary)
	var item_b: Dictionary = normalize_equipment_instance(inv[idx_b] as Dictionary)
	var now_ts: int = int(Time.get_unix_time_from_system())
	if is_item_broken(item_a, now_ts) or is_item_broken(item_b, now_ts):
		return {"ok": false, "reason": "item_broken", "message_th": "อุปกรณ์ชำรุดอยู่ ไม่สามารถผสมดาวได้"}

	var id_a: String = str(item_a.get("item_id", ""))
	var id_b: String = str(item_b.get("item_id", ""))
	if id_a.is_empty() or id_a != id_b:
		return {"ok": false, "reason": "item_id_mismatch", "message_th": "ต้องใช้อุปกรณ์รุ่นเดียวกัน 2 ชิ้นในการผสมดาว"}

	var star_a: int = int(item_a.get("star", 1))
	var star_b: int = int(item_b.get("star", 1))
	if star_a != star_b:
		return {"ok": false, "reason": "star_mismatch", "message_th": "ต้องใช้อุปกรณ์ระดับดาวเท่ากัน 2 ชิ้นในการผสมดาว"}

	var max_star: int = int(ConfigManager.get_star_merge_config().get("max_star", 5))
	if star_a >= max_star:
		return {"ok": false, "reason": "max_star_reached", "message_th": "อุปกรณ์นี้ถึง 5 ดาวสูงสุดแล้ว!"}

	var new_star: int = star_a + 1
	var rarity: String = str(item_a.get("rarity", "C")).strip_edges().to_upper()
	var cash_fee: int = ConfigManager.get_star_merge_cash_fee(new_star, rarity)
	if int(state.get("cash", 0)) < cash_fee:
		return {"ok": false, "reason": "not_enough_cash", "cash_fee": cash_fee, "message_th": "Cash ไม่พอสำหรับผสมดาว! ต้องการ %d Cash" % cash_fee}

	add_cash(-cash_fee)

	var was_b_equipped: bool = is_item_equipped(uid_b)
	var was_a_equipped: bool = is_item_equipped(uid_a)
	var kept_enhance: int = maxi(int(item_a.get("enhance", 0)), int(item_b.get("enhance", 0)))
	item_a["star"] = new_star
	item_a["enhance"] = kept_enhance
	item_a["bound"] = bool(item_a.get("bound", false)) or bool(item_b.get("bound", false))
	inv[idx_a] = item_a
	inv.remove_at(idx_b)
	state["inventory"] = inv

	if was_b_equipped and not was_a_equipped:
		var equip_dict: Dictionary = state.get("equipment", {})
		for cat_id in equip_dict.keys():
			var eq_entry: Variant = equip_dict[cat_id]
			if eq_entry is Dictionary and str((eq_entry as Dictionary).get("uid", "")) == uid_b:
				equip_dict[cat_id] = item_a.duplicate(true)
		state["equipment"] = equip_dict
		EventBus.equipment_changed.emit(equip_dict)
	else:
		_sync_inventory_item_to_equipped(item_a)

	recalculate_stats()
	save_game()
	EventBus.inventory_changed.emit(inv)
	EventBus.item_star_merged.emit(item_a, new_star)

	var player_name: String = str(state.get("player_name", "ไอ้หนุ่มซอย 1"))
	var item_name: String = str(item_a.get("name_th", item_a.get("name", id_a)))
	var aura_info: Dictionary = ConfigManager.get_star_aura_info(new_star)
	var broadcast_msg: String = ""
	if new_star == 5:
		broadcast_msg = "%s ผสมติด [%s 5★] ออร่าจักรพรรดิ!" % [player_name, item_name]
		EventBus.post_auto_log(broadcast_msg, "star_merge_5")
	else:
		EventBus.post_auto_log(
			"%s ผสมดาวสำเร็จ! %s → %d ดาว (%s • +%d%% Stat)" % [
				player_name,
				item_name,
				new_star,
				str(aura_info.get("name_th", "%d ดาว" % new_star)),
				int(round(float(aura_info.get("stat_bonus_pct", 0.0)) * 100.0)),
			],
			"equipment"
		)

	progress_daily_quest("dq_forge", 1)
	return {
		"ok": true,
		"item": item_a.duplicate(true),
		"old_star": star_a,
		"new_star": new_star,
		"enhance": kept_enhance,
		"cash_fee": cash_fee,
		"aura_info": aura_info,
		"broadcast_message": broadcast_msg,
	}


# --- 2. Item Enhancement (+1 to +10) with Temporary Break & Instant Gem Repair ---


func enhance_equipment(item_uid: String, override_roll: float = -1.0) -> Dictionary:
	var idx: int = _find_inventory_index_by_uid(item_uid)
	if idx < 0:
		return {"ok": false, "reason": "not_found", "message_th": "ไม่พบอุปกรณ์นี้ในกระเป๋า"}

	var inv: Array = state.get("inventory", [])
	var item: Dictionary = normalize_equipment_instance(inv[idx] as Dictionary)
	var now_ts: int = int(Time.get_unix_time_from_system())
	if is_item_broken(item, now_ts):
		return {
			"ok": false,
			"reason": "item_broken",
			"message_th": "อุปกรณ์กำลังชำรุด กรุณาซ่อมก่อนตีบวก",
			"broken_until_ts": int(item.get("broken_until_ts", 0)),
			"remaining_sec": get_item_break_remaining_sec(item, now_ts),
		}

	var enh_cfg: Dictionary = ConfigManager.get_enhancement_config()
	var max_enh: int = int(enh_cfg.get("max_enhance", 10))
	var cur_enh: int = int(item.get("enhance", 0))
	if cur_enh >= max_enh:
		return {"ok": false, "reason": "max_enhance_reached", "message_th": "ตีบวกถึงระดับสูงสุด (+%d) แล้ว!" % max_enh}

	var target_lv: int = cur_enh + 1
	var rarity: String = str(item.get("rarity", "C")).strip_edges().to_upper()
	var cost_info: Dictionary = ConfigManager.get_enhance_cost(rarity, target_lv)
	var cash_cost: int = int(cost_info["cash_cost"])
	var stone_grade: String = str(cost_info.get("stone_grade", cost_info.get("shard_type", rarity)))
	var stones_cost: int = int(cost_info.get("stones_cost", cost_info.get("shards_cost", 1)))
	var success_rate: float = float(cost_info["success_rate"])
	var can_break: bool = bool(cost_info["can_break"])

	if int(state.get("cash", 0)) < cash_cost:
		return {
			"ok": false,
			"reason": "not_enough_cash",
			"cash_cost": cash_cost,
			"message_th": "Cash ไม่พอ! ต้องการ %d Cash" % cash_cost,
		}
	var stones_have: int = get_enhance_stone_count(stone_grade)
	if stones_have < stones_cost:
		return {
			"ok": false,
			"reason": "not_enough_enhance_stones",
			"stone_grade": stone_grade,
			"stones_cost": stones_cost,
			"stones_have": stones_have,
			"shard_type": stone_grade,
			"shards_cost": stones_cost,
			"message_th": "หินตีบวกเกรด [%s] ไม่พอ (ต้องการ %d ก้อน • มี %d ก้อน • หาได้จากล้วงกระเป๋า / บอส / ร้านค้าซอย)" % [stone_grade, stones_cost, stones_have],
		}

	add_cash(-cash_cost)
	add_enhance_stones(stone_grade, -stones_cost)

	var roll_val: float = randf()
	if override_roll >= 0.0 and DisplayServer.get_name() == "headless":
		roll_val = override_roll

	var succeeded: bool = roll_val < success_rate
	var broke: bool = false
	var broken_until_ts: int = 0
	var repair_gems: int = 0
	var broadcast_msg: String = ""
	var player_name: String = str(state.get("player_name", "ไอ้หนุ่มซอย 1"))
	var item_name: String = str(item.get("name_th", item.get("name", "")))

	if succeeded:
		item["enhance"] = target_lv
		var b_levels_var: Variant = enh_cfg.get("broadcast_levels", [7, 10])
		var should_broadcast: bool = false
		if b_levels_var is Array:
			for blv in (b_levels_var as Array):
				if int(blv) == target_lv:
					should_broadcast = true
					break
		if should_broadcast:
			broadcast_msg = "เสียงค้อนสนั่นซอย! %s ตีบวก [%s +%d] สำเร็จ!" % [player_name, item_name, target_lv]
			EventBus.post_auto_log(broadcast_msg, "enhance_milestone")
		else:
			EventBus.post_auto_log("%s ตีบวก %s สำเร็จ! → +%d" % [player_name, item_name, target_lv], "equipment")
	else:
		# Never vanishes and never drops level!
		if can_break:
			broke = true
			var br_info: Dictionary = ConfigManager.get_break_repair_info(rarity)
			var dur_sec: int = maxi(int(br_info.get("duration_sec", 3600)), 60)
			repair_gems = maxi(int(br_info.get("repair_gems", 10)), 1)
			broken_until_ts = now_ts + dur_sec
			item["broken_until_ts"] = broken_until_ts
			EventBus.post_auto_log(
				"%s ตีบวก %s (+%d→+%d) พลาด! อาวุธชำรุดชั่วคราว (คงระดับ +%d • ซ่อมด่วน %d Gems)" % [
					player_name,
					item_name,
					cur_enh,
					target_lv,
					cur_enh,
					repair_gems,
				],
				"equipment"
			)
		else:
			EventBus.post_auto_log(
				"%s ตีบวก %s (+%d→+%d) พลาดแต่ปลอดภัย! (คงระดับ +%d ไม่ชำรุด)" % [
					player_name,
					item_name,
					cur_enh,
					target_lv,
					cur_enh,
				],
				"equipment"
			)

	inv[idx] = item
	state["inventory"] = inv
	_sync_inventory_item_to_equipped(item)
	recalculate_stats()
	progress_daily_quest("dq_forge", 1)
	save_game()
	EventBus.inventory_changed.emit(inv)

	var res: Dictionary = {
		"ok": true,
		"success": succeeded,
		"broke": broke,
		"old_enhance": cur_enh,
		"new_enhance": int(item["enhance"]),
		"target_level": target_lv,
		"success_rate": success_rate,
		"cash_spent": cash_cost,
		"stone_grade": stone_grade,
		"stones_spent": stones_cost,
		"shard_type": stone_grade,
		"shards_spent": stones_cost,
		"broken_until_ts": broken_until_ts,
		"repair_gems": repair_gems,
		"broadcast_message": broadcast_msg,
		"item": item.duplicate(true),
	}
	EventBus.item_enhanced.emit(item, res)
	return res


func repair_equipment_with_gems(item_uid: String) -> Dictionary:
	var idx: int = _find_inventory_index_by_uid(item_uid)
	if idx < 0:
		return {"ok": false, "reason": "not_found"}

	var inv: Array = state.get("inventory", [])
	var item: Dictionary = normalize_equipment_instance(inv[idx] as Dictionary)
	var now_ts: int = int(Time.get_unix_time_from_system())
	if not is_item_broken(item, now_ts):
		return {"ok": false, "reason": "not_broken"}

	var rarity: String = str(item.get("rarity", "C")).strip_edges().to_upper()
	var br_info: Dictionary = ConfigManager.get_break_repair_info(rarity)
	var repair_gems: int = maxi(int(br_info.get("repair_gems", 10)), 1)
	if int(state.get("gems", 0)) < repair_gems:
		return {"ok": false, "reason": "not_enough_gems", "repair_gems": repair_gems}

	add_gems(-repair_gems)
	item["broken_until_ts"] = 0
	inv[idx] = item
	state["inventory"] = inv
	_sync_inventory_item_to_equipped(item)
	recalculate_stats()
	save_game()
	EventBus.inventory_changed.emit(inv)
	EventBus.item_repaired.emit(item)
	EventBus.post_auto_log(
		"ซ่อมด่วนสำเร็จ! [%s] %s กลับมาใช้งานได้เต็ม 100%% (-%d Gems)" % [rarity, str(item.get("name_th", item.get("name", ""))), repair_gems],
		"equipment"
	)
	return {
		"ok": true,
		"gems_spent": repair_gems,
		"item": item.duplicate(true),
	}


# --- 3. Single-Part Body Reroll (Cash vs. Gems) ---


func _ensure_single_part_cash_reroll_today() -> Dictionary:
	var today: String = _get_today_key()
	var raw: Variant = state.get("single_part_cash_reroll", {})
	var rec: Dictionary = raw as Dictionary if raw is Dictionary else {}
	if str(rec.get("day", "")) != today:
		rec = {"day": today, "count": 0}
		state["single_part_cash_reroll"] = rec
	return rec


func get_single_part_cash_reroll_count_today() -> int:
	var rec: Dictionary = _ensure_single_part_cash_reroll_today()
	return maxi(int(rec.get("count", 0)), 0)


func get_single_part_cash_reroll_cost() -> int:
	var cfg: Dictionary = ConfigManager.get_single_part_reroll_config()
	var base_cost: float = float(cfg.get("cash_base_cost", 1000))
	var mult: float = float(cfg.get("cash_cost_mult", 1.6))
	var rolls_today: int = get_single_part_cash_reroll_count_today()
	return maxi(int(round(base_cost * pow(mult, float(rolls_today)))), 100)


func get_single_part_gem_reroll_cost() -> int:
	var cfg: Dictionary = ConfigManager.get_single_part_reroll_config()
	return maxi(int(cfg.get("gem_cost", 15)), 1)


func reroll_single_body_part(slot_id: String, currency: String = "cash") -> Dictionary:
	var clean_slot: String = slot_id.strip_edges().to_lower()
	var unlocked_ids: Array[String] = get_unlocked_body_slot_ids()
	if not unlocked_ids.has(clean_slot):
		return {"ok": false, "reason": "slot_locked", "slot_id": clean_slot}

	var clean_curr: String = currency.strip_edges().to_lower()
	var cur_tier: int = maxi(int(state.get("tier", 1)), 1)
	var cap_info: Dictionary = ConfigManager.get_body_part_tier_cap_info(cur_tier)
	var tier_max_grade: String = str(cap_info.get("max_grade", "B"))
	var tier_weights: Dictionary = (cap_info.get("weights", {"C": 0.82, "B": 0.18}) as Dictionary).duplicate(true)
	var cost: int = 0
	var rolled_rarity: String = "C"
	var pity_triggered: String = ""
	var pity_cur: int = int(state.get("pity_counter", 0))

	if clean_curr == "cash":
		cost = get_single_part_cash_reroll_cost()
		if int(state.get("cash", 0)) < cost:
			return {"ok": false, "reason": "not_enough_cash", "cost": cost}
		add_cash(-cost)
		var rec: Dictionary = _ensure_single_part_cash_reroll_today()
		rec["count"] = int(rec.get("count", 0)) + 1
		state["single_part_cash_reroll"] = rec
		rolled_rarity = ConfigManager.roll_weighted(tier_weights)
		if rolled_rarity.is_empty():
			rolled_rarity = "C"
		rolled_rarity = ConfigManager.clamp_body_part_rarity_to_tier(rolled_rarity, cur_tier)
	elif clean_curr == "gems":
		cost = get_single_part_gem_reroll_cost()
		if int(state.get("gems", 0)) < cost:
			return {"ok": false, "reason": "not_enough_gems", "cost": cost}
		add_gems(-cost)

		var pity_cfg: Dictionary = ConfigManager.get_pity_config()
		var pity_a_req: int = int(pity_cfg.get("guarantee_A_plus", 20))
		var pity_s_req: int = int(pity_cfg.get("guarantee_S_plus", 50))
		pity_cur += 1
		if pity_s_req > 0 and pity_cur >= pity_s_req:
			pity_triggered = "S+"
			pity_cur = 0
		elif pity_a_req > 0 and (pity_cur % pity_a_req) == 0:
			pity_triggered = "A+"
		state["pity_counter"] = pity_cur

		rolled_rarity = ConfigManager.roll_weighted(tier_weights)
		if rolled_rarity.is_empty():
			rolled_rarity = "C"
		rolled_rarity = ConfigManager.clamp_body_part_rarity_to_tier(rolled_rarity, cur_tier)
		var allow_legend_pity: bool = bool(pity_cfg.get("guarantee_legend_or_mythic", false))
		if pity_triggered == "S+" and not (rolled_rarity in ["S", "LEGEND", "MYTHIC"]):
			var s_pity: String = "S"
			if allow_legend_pity and tier_weights.has("LEGEND"):
				s_pity = ConfigManager.roll_weighted({"S": 0.85, "LEGEND": 0.15})
			rolled_rarity = ConfigManager.clamp_body_part_rarity_to_tier(s_pity, cur_tier)
		elif pity_triggered == "A+" and not (rolled_rarity in ["A", "S", "LEGEND", "MYTHIC"]):
			var a_pity: String = "A"
			if tier_weights.has("S"):
				a_pity = ConfigManager.roll_weighted({"A": 0.82, "S": 0.18})
			rolled_rarity = ConfigManager.clamp_body_part_rarity_to_tier(a_pity, cur_tier)
	else:
		return {"ok": false, "reason": "invalid_currency"}

	rolled_rarity = ConfigManager.clamp_body_part_rarity_to_tier(rolled_rarity, cur_tier)

	var bonus_range: Array = ConfigManager.get_body_part_stat_bonus_range(rolled_rarity)
	var rolled_bonus: float = float(randi_range(int(bonus_range[0]), int(bonus_range[1])))
	var body_parts_dict: Dictionary = state.get("body_parts", {})
	var prev_entry: Variant = body_parts_dict.get(clean_slot, null)
	var prev_part_copy: Dictionary = (prev_entry as Dictionary).duplicate(true) if (prev_entry is Dictionary) else {}
	var was_locked: bool = (prev_entry is Dictionary and bool((prev_entry as Dictionary).get("locked", false)))
	var vis_single: Dictionary = ConfigManager.get_body_part_visual_info(clean_slot, rolled_rarity)
	var new_part: Dictionary = {
		"id": "%s_%s_%d" % [clean_slot, rolled_rarity.to_lower(), randi_range(1, 3)],
		"name": str(vis_single.get("flavor_name", "")),
		"rarity": rolled_rarity,
		"bonus_pct": rolled_bonus,
		"icon_path": str(vis_single.get("icon_path", "")),
		"overlay_path": str(vis_single.get("overlay_path", "")),
		"aura_color": str(vis_single.get("aura_color", "#94A3B8")),
		"locked": was_locked,
	}
	body_parts_dict[clean_slot] = new_part
	state["body_parts"] = body_parts_dict
	recalculate_stats()
	save_game()
	EventBus.body_parts_changed.emit(body_parts_dict)

	var slot_cfg: Dictionary = ConfigManager.get_body_part_slot_data(clean_slot)
	var slot_name: String = str(slot_cfg.get("name", clean_slot))
	var curr_label: String = "Cash" if clean_curr == "cash" else "Gems"
	EventBus.post_auto_log(
		"รีโรลเฉพาะจุด [%s] ด้วย %d %s → ได้ระดับ [%s] (+%d %s)%s" % [
			slot_name,
			cost,
			curr_label,
			rolled_rarity,
			int(round(rolled_bonus)),
			str(slot_cfg.get("stat", "")),
			" (Pity %s!)" % pity_triggered if not pity_triggered.is_empty() else "",
		],
		"reroll"
	)

	return {
		"ok": true,
		"slot_id": clean_slot,
		"slot_name": slot_name,
		"currency": clean_curr,
		"cost": cost,
		"prev_part": prev_part_copy,
		"part": new_part.duplicate(true),
		"rarity": rolled_rarity,
		"tier_max_grade": tier_max_grade,
		"pity_triggered": pity_triggered,
		"pity_counter": pity_cur,
		"cash_rolls_today": get_single_part_cash_reroll_count_today(),
		"next_cash_cost": get_single_part_cash_reroll_cost(),
	}


# --- 4. Closed-Loop Black Market (ตลาดมืด 2499 — Gems Only, 10% Tax, Tier 2 / Lv.10) ---


func is_black_market_unlocked() -> bool:
	var cfg: Dictionary = ConfigManager.get_black_market_config()
	var req_tier: int = int(cfg.get("unlock_tier", 2))
	var req_lv: int = int(cfg.get("unlock_level", 10))
	var cur_tier: int = int(state.get("tier", 1))
	var cur_lv: int = int(state.get("level", 1))
	return cur_tier >= req_tier or cur_lv >= req_lv


func ensure_black_market_seeded() -> void:
	var listings_var: Variant = state.get("black_market_listings", [])
	var listings: Array = listings_var as Array if listings_var is Array else []
	if bool(state.get("black_market_seeded", false)) and not listings.is_empty():
		return
	var cfg: Dictionary = ConfigManager.get_black_market_config()
	var seeds_var: Variant = cfg.get("mock_listings", [])
	var seeded: Array = []
	if seeds_var is Array:
		for entry in (seeds_var as Array):
			if not (entry is Dictionary):
				continue
			var sd: Dictionary = entry as Dictionary
			var iid: String = str(sd.get("item_id", ""))
			var inst: Dictionary = ConfigManager.create_equipment_instance(iid)
			if inst.is_empty():
				continue
			inst["star"] = clampi(int(sd.get("star", 1)), 1, 5)
			inst["enhance"] = clampi(int(sd.get("enhance", 0)), 0, 10)
			inst["broken_until_ts"] = 0
			inst["bound"] = false
			seeded.append({
				"listing_id": str(sd.get("listing_id", "bm_%d" % seeded.size())),
				"seller_name": str(sd.get("seller_name", "ขาใหญ่ซอยข้างเคียง")),
				"seller_soi": str(sd.get("seller_soi", "ซอย 2 (พระนคร)")),
				"is_self": false,
				"price_gems": maxi(int(sd.get("price_gems", 25)), 10),
				"item": inst,
			})
	state["black_market_listings"] = seeded
	state["black_market_seeded"] = true


func get_black_market_listings() -> Array[Dictionary]:
	ensure_black_market_seeded()
	var raw_var: Variant = state.get("black_market_listings", [])
	var out: Array[Dictionary] = []
	if raw_var is Array:
		for entry in (raw_var as Array):
			if entry is Dictionary:
				out.append((entry as Dictionary).duplicate(true))
	return out


func get_black_market_listings_payload() -> Dictionary:
	var unlocked: bool = is_black_market_unlocked()
	var cfg: Dictionary = ConfigManager.get_black_market_config()
	var listings: Array[Dictionary] = []
	if unlocked:
		listings = get_black_market_listings()
	return {
		"ok": true,
		"unlocked": unlocked,
		"unlock_tier": int(cfg.get("unlock_tier", 2)),
		"unlock_level": int(cfg.get("unlock_level", 10)),
		"tax_pct": float(cfg.get("tax_pct", 0.10)),
		"closed_loop": true,
		"currency": "gems",
		"listings": listings,
	}


func buy_black_market_listing(listing_id: String) -> Dictionary:
	if not is_black_market_unlocked():
		return {"ok": false, "reason": "market_locked"}
	ensure_black_market_seeded()
	var listings: Array = state.get("black_market_listings", []) as Array
	var found_idx: int = -1
	var found: Dictionary = {}
	for i in range(listings.size()):
		if listings[i] is Dictionary and str((listings[i] as Dictionary).get("listing_id", "")) == listing_id:
			found_idx = i
			found = listings[i] as Dictionary
			break
	if found_idx < 0:
		return {"ok": false, "reason": "listing_not_found"}

	var price_gems: int = maxi(int(found.get("price_gems", 0)), 1)
	if int(state.get("gems", 0)) < price_gems:
		return {"ok": false, "reason": "not_enough_gems", "price_gems": price_gems}

	var item_var: Variant = found.get("item", {})
	if not (item_var is Dictionary) or (item_var as Dictionary).is_empty():
		return {"ok": false, "reason": "invalid_item"}

	var bought_item: Dictionary = normalize_equipment_instance(item_var as Dictionary)
	bought_item["uid"] = "eq_bm_%d_%d" % [Time.get_ticks_usec(), randi_range(100, 999)]
	add_gems(-price_gems)
	listings.remove_at(found_idx)
	state["black_market_listings"] = listings
	add_item_to_inventory(bought_item)
	save_game()
	EventBus.black_market_updated.emit()
	EventBus.post_auto_log(
		"ตลาดมืด 2499: ซื้อ [%s %d★ +%d] %s สำเร็จ (-%d Gems)" % [
			str(bought_item.get("rarity", "C")),
			int(bought_item.get("star", 1)),
			int(bought_item.get("enhance", 0)),
			str(bought_item.get("name_th", bought_item.get("name", ""))),
			price_gems,
		],
		"market"
	)
	return {
		"ok": true,
		"listing_id": listing_id,
		"price_gems": price_gems,
		"item": bought_item.duplicate(true),
	}


func sell_item_on_black_market(item_uid: String, price_gems: int) -> Dictionary:
	if not is_black_market_unlocked():
		return {"ok": false, "reason": "market_locked"}
	if is_item_equipped(item_uid):
		return {"ok": false, "reason": "item_equipped"}

	var idx: int = _find_inventory_index_by_uid(item_uid)
	if idx < 0:
		return {"ok": false, "reason": "not_found"}

	var inv: Array = state.get("inventory", [])
	var item: Dictionary = normalize_equipment_instance(inv[idx] as Dictionary)
	if bool(item.get("bound", false)):
		return {"ok": false, "reason": "item_bound"}
	if is_item_broken(item):
		return {"ok": false, "reason": "item_broken"}

	var rarity: String = str(item.get("rarity", "C")).strip_edges().to_upper()
	var band: Dictionary = ConfigManager.get_black_market_price_band(rarity)
	var min_g: int = maxi(int(band.get("min_gems", 10)), 1)
	var max_g: int = maxi(int(band.get("max_gems", 50)), min_g)
	if price_gems < min_g or price_gems > max_g:
		return {
			"ok": false,
			"reason": "price_out_of_band",
			"min_gems": min_g,
			"max_gems": max_g,
			"rarity": rarity,
		}

	var cfg: Dictionary = ConfigManager.get_black_market_config()
	var tax_pct: float = clampf(float(cfg.get("tax_pct", 0.10)), 0.0, 0.5)
	var tax_gems: int = int(round(float(price_gems) * tax_pct))
	var net_gems: int = maxi(price_gems - tax_gems, 0)

	inv.remove_at(idx)
	state["inventory"] = inv
	add_gems(net_gems)

	var history_var: Variant = state.get("black_market_sales_history", [])
	var history: Array = history_var as Array if history_var is Array else []
	var sale_rec: Dictionary = {
		"sale_id": "bms_%d_%d" % [Time.get_unix_time_from_system(), randi_range(100, 999)],
		"item_id": str(item.get("item_id", "")),
		"name_th": str(item.get("name_th", item.get("name", ""))),
		"rarity": rarity,
		"star": int(item.get("star", 1)),
		"enhance": int(item.get("enhance", 0)),
		"gross_gems": price_gems,
		"tax_pct": tax_pct,
		"tax_gems": tax_gems,
		"net_gems": net_gems,
		"ts": int(Time.get_unix_time_from_system()),
	}
	history.push_front(sale_rec)
	if history.size() > 20:
		history.resize(20)
	state["black_market_sales_history"] = history

	save_game()
	EventBus.inventory_changed.emit(inv)
	EventBus.black_market_updated.emit()
	EventBus.post_auto_log(
		"ตลาดมืด 2499: ขาย [%s %d★ +%d] %s ออกแล้ว! รับสุทธิ +%d Gems (หักภาษี %.0f%% = -%d Gems)" % [
			rarity,
			int(item.get("star", 1)),
			int(item.get("enhance", 0)),
			str(item.get("name_th", item.get("name", ""))),
			net_gems,
			tax_pct * 100.0,
			tax_gems,
		],
		"market"
	)
	return {
		"ok": true,
		"gross_gems": price_gems,
		"tax_pct": tax_pct,
		"tax_gems": tax_gems,
		"net_gems": net_gems,
		"sale": sale_rec,
	}


# ==============================================================================
# UI NOTIFICATION BADGES & MANUAL EVOLUTION READINESS HELPERS
# ==============================================================================

var _last_seen_inventory_count: int = 0


func mark_bag_seen() -> void:
	_last_seen_inventory_count = (state.get("inventory", []) as Array).size()
	EventBus.badges_refresh_requested.emit()


func has_new_unseen_items() -> bool:
	var cur_cnt: int = (state.get("inventory", []) as Array).size()
	return cur_cnt > _last_seen_inventory_count


func can_evolve_now() -> bool:
	var evo: Dictionary = get_evolution_status()
	if bool(evo.get("is_max", false)):
		return false
	return bool(evo.get("can_evolve_free", false)) or bool(evo.get("ready_for_paid_modal", false))


func has_mergeable_equipment() -> bool:
	var inv: Array = state.get("inventory", [])
	if inv.size() < 2:
		return false
	var now_ts: int = int(Time.get_unix_time_from_system())
	var counts: Dictionary = {}
	for entry in inv:
		if not (entry is Dictionary):
			continue
		var item: Dictionary = normalize_equipment_instance(entry as Dictionary)
		if is_item_broken(item, now_ts):
			continue
		var s: int = int(item.get("star", 1))
		if s >= 5:
			continue
		var key: String = "%s|%d" % [str(item.get("item_id", "")), s]
		var prev: int = int(counts.get(key, 0)) + 1
		if prev >= 2:
			return true
		counts[key] = prev
	return false


func has_craftable_shards() -> bool:
	var item_sh: Dictionary = get_item_shards()
	for iid in item_sh.keys():
		if can_craft_item_from_item_shards(str(iid)):
			return true
	var shards: Dictionary = get_shards()
	var cur_cash: int = int(state.get("cash", 0))
	for tier in ConfigManager.get_all_shard_tiers():
		var rec: Dictionary = ConfigManager.get_shard_craft_recipe(tier)
		var req_sh: int = int(rec.get("shards_req", rec.get("shards_required", 999)))
		var req_cash: int = int(rec.get("cash_fee", 0))
		if int(shards.get(tier, 0)) >= req_sh and cur_cash >= req_cash:
			return true
	return false


func has_bag_attention_badge() -> bool:
	return has_new_unseen_items() or has_mergeable_equipment() or has_craftable_shards()


func has_character_attention_badge() -> bool:
	return can_evolve_now() or get_stat_points() > 0 or has_bag_attention_badge() or get_pending_skill_drafts() > 0


func has_activities_attention_badge() -> bool:
	if get_claimable_daily_quest_count() > 0:
		return true
	if not is_feature_unlocked("activities_jobs"):
		return false
	if get_free_envelope_cooldown_remaining() <= 0.0:
		return true
	if can_claim_soi_roll_call():
		return true
	return false


# --- Manual 100% RO-Style Stat Points Allocation (Max 99, Escalating Cost) & 30-Gem Reset ---


func _ensure_allocated_stat_points_initialized() -> void:
	var alloc_v: Variant = state.get("allocated_stat_points", null)
	var alloc: Dictionary = alloc_v as Dictionary if alloc_v is Dictionary else {}
	var changed: bool = not (alloc_v is Dictionary)
	var spent_v: Variant = state.get("allocated_stat_points_spent", null)
	var spent: Dictionary = spent_v as Dictionary if spent_v is Dictionary else {}
	var spent_changed: bool = not (spent_v is Dictionary)
	for skey in BASE_STAT_KEYS:
		if not alloc.has(skey):
			alloc[skey] = 0
			changed = true
		if not spent.has(skey):
			spent[skey] = maxi(int(alloc.get(skey, 0)), 0)
			spent_changed = true
	if changed:
		state["allocated_stat_points"] = alloc
	if spent_changed:
		state["allocated_stat_points_spent"] = spent


func get_stat_points() -> int:
	return maxi(int(state.get("stat_points", 0)), 0)


func add_stat_points(amount: int) -> int:
	if amount <= 0:
		return get_stat_points()
	var updated: int = get_stat_points() + amount
	state["stat_points"] = updated
	EventBus.stat_points_changed.emit(updated)
	EventBus.badges_refresh_requested.emit()
	return updated


func get_base_stat(stat_key: String) -> int:
	var clean_key: String = _normalize_stat_key(stat_key)
	_ensure_stat_mastery_initialized()
	var mastery: Dictionary = state.get("stat_mastery", {}) as Dictionary
	var entry: Dictionary = mastery.get(clean_key, {"level": 1, "exp": 0}) as Dictionary
	return clampi(int(entry.get("level", 1)), 1, ConfigManager.get_stat_base_max())


func get_bonus_stat(stat_key: String) -> int:
	var clean_key: String = _normalize_stat_key(stat_key)
	var bmap_v: Variant = computed_stats.get("bonus_stats", {})
	if bmap_v is Dictionary and (bmap_v as Dictionary).has(clean_key):
		return maxi(int((bmap_v as Dictionary).get(clean_key, 0)), 0)
	var total_v: int = int(computed_stats.get(clean_key, get_base_stat(clean_key)))
	return maxi(total_v - get_base_stat(clean_key), 0)


func get_next_stat_point_cost(stat_key: String) -> int:
	return ConfigManager.get_stat_point_cost_for_base(get_base_stat(stat_key))


func get_stat_allocation_cost(stat_key: String, steps: int = 1) -> Dictionary:
	return ConfigManager.get_stat_points_cost_for_steps(get_base_stat(stat_key), steps)


func get_allocated_stat_points() -> Dictionary:
	_ensure_allocated_stat_points_initialized()
	return (state.get("allocated_stat_points", {}) as Dictionary).duplicate(true)


func get_total_allocated_stat_points() -> int:
	_ensure_allocated_stat_points_initialized()
	var alloc: Dictionary = state.get("allocated_stat_points", {}) as Dictionary
	var total: int = 0
	for skey in BASE_STAT_KEYS:
		total += maxi(int(alloc.get(skey, 0)), 0)
	return total


func allocate_stat_points(stat_key: String, amount: int = 1) -> Dictionary:
	var clean_key: String = _normalize_stat_key(stat_key)
	if not (clean_key in BASE_STAT_KEYS):
		return {"ok": false, "reason": "invalid_stat"}

	_ensure_stat_mastery_initialized()
	_ensure_allocated_stat_points_initialized()

	var mastery: Dictionary = state.get("stat_mastery", {}) as Dictionary
	var entry: Dictionary = mastery.get(clean_key, {"level": 1, "exp": 0}) as Dictionary
	var max_base: int = ConfigManager.get_stat_base_max()
	var prev_lv: int = clampi(int(entry.get("level", 1)), 1, max_base)
	if prev_lv >= max_base:
		return {"ok": false, "reason": "stat_maxed", "max_base": max_base, "stat_level": prev_lv}

	var req_steps: int = mini(maxi(amount, 1), max_base - prev_lv)
	var cost_info: Dictionary = ConfigManager.get_stat_points_cost_for_steps(prev_lv, req_steps)
	var pts_req: int = int(cost_info.get("total_cost", 1))
	var actual_steps: int = int(cost_info.get("steps", req_steps))
	var avail: int = get_stat_points()
	if avail < pts_req:
		return {
			"ok": false,
			"reason": "not_enough_stat_points",
			"available": avail,
			"required": pts_req,
			"steps": actual_steps,
		}

	state["stat_points"] = avail - pts_req
	var alloc: Dictionary = state.get("allocated_stat_points", {}) as Dictionary
	alloc[clean_key] = maxi(int(alloc.get(clean_key, 0)), 0) + actual_steps
	state["allocated_stat_points"] = alloc
	var spent_map: Dictionary = state.get("allocated_stat_points_spent", {}) as Dictionary
	spent_map[clean_key] = maxi(int(spent_map.get(clean_key, 0)), 0) + pts_req
	state["allocated_stat_points_spent"] = spent_map

	var new_lv: int = mini(prev_lv + actual_steps, max_base)
	entry["level"] = new_lv
	mastery[clean_key] = entry
	state["stat_mastery"] = mastery

	var milestone_hit: int = _detect_milestone_crossed(prev_lv, new_lv)
	var milestone_mult: int = ConfigManager.compute_milestone_multiplier(new_lv)

	recalculate_stats()
	progress_daily_quest("dq_upgrade_stat", 1)
	save_game()
	var total_val: int = int(computed_stats.get(clean_key, new_lv))
	EventBus.stat_points_changed.emit(int(state["stat_points"]))
	EventBus.stat_mastery_leveled_up.emit(clean_key, new_lv, total_val)
	EventBus.badges_refresh_requested.emit()
	if milestone_hit > 0:
		EventBus.milestone_x2_reached.emit("stat", clean_key, milestone_hit, milestone_mult)
		EventBus.post_auto_log("ปลดล็อกขั้นทอง! %s แตะ Lv.%d พลังพุ่งถาวร x%d!" % [clean_key, milestone_hit, milestone_mult], "milestone")
	return {
		"ok": true,
		"stat_key": clean_key,
		"steps_added": actual_steps,
		"spent": pts_req,
		"remaining_points": int(state["stat_points"]),
		"stat_level": new_lv,
		"base_value": new_lv,
		"bonus_value": get_bonus_stat(clean_key),
		"total_value": total_val,
		"next_cost": ConfigManager.get_stat_point_cost_for_base(new_lv),
		"milestone_hit": milestone_hit,
	}


func get_free_stat_reset_tokens() -> int:
	return maxi(int(state.get("free_stat_reset_tokens", 0)), 0)


func reset_stat_points() -> Dictionary:
	var free_tokens: int = get_free_stat_reset_tokens()
	var use_free: bool = free_tokens > 0
	var gem_cost: int = 0 if use_free else ConfigManager.get_stat_points_reset_gems()
	var total_alloc: int = get_total_allocated_stat_points()
	if total_alloc <= 0:
		return {"ok": false, "reason": "no_allocated_points", "gem_cost": gem_cost}
	var cur_gems: int = int(state.get("gems", 0))
	if not use_free and cur_gems < gem_cost:
		return {"ok": false, "reason": "not_enough_gems", "gem_cost": gem_cost, "gems": cur_gems}

	_ensure_stat_mastery_initialized()
	_ensure_allocated_stat_points_initialized()
	var alloc: Dictionary = state.get("allocated_stat_points", {}) as Dictionary
	var spent_map: Dictionary = state.get("allocated_stat_points_spent", {}) as Dictionary
	var mastery: Dictionary = state.get("stat_mastery", {}) as Dictionary
	var refunded: int = 0
	for skey in BASE_STAT_KEYS:
		var steps: int = maxi(int(alloc.get(skey, 0)), 0)
		var pts_spent: int = maxi(int(spent_map.get(skey, steps)), steps)
		if steps > 0 or pts_spent > 0:
			var entry: Dictionary = mastery.get(skey, {"level": 1, "exp": 0}) as Dictionary
			var cur_lv: int = maxi(int(entry.get("level", 1)), 1)
			entry["level"] = maxi(cur_lv - steps, 1)
			mastery[skey] = entry
			alloc[skey] = 0
			spent_map[skey] = 0
			refunded += pts_spent

	if use_free:
		state["free_stat_reset_tokens"] = maxi(free_tokens - 1, 0)
	else:
		state["gems"] = cur_gems - gem_cost
	state["stat_mastery"] = mastery
	state["allocated_stat_points"] = alloc
	state["allocated_stat_points_spent"] = spent_map
	state["stat_points"] = get_stat_points() + refunded
	recalculate_stats()
	save_game()
	EventBus.currency_changed.emit(int(state.get("cash", 0)), int(state["gems"]))
	EventBus.stat_points_changed.emit(int(state["stat_points"]))
	EventBus.badges_refresh_requested.emit()
	if use_free:
		EventBus.post_auto_log("รีเซ็ตแต้ม Stat ฟรี! คืน +%d แต้ม (สิทธิ์ฟรี Patch N)" % refunded, "stat")
	else:
		EventBus.post_auto_log("รีเซ็ตแต้ม Stat สำเร็จ! คืน +%d แต้ม (ใช้ %d Gems)" % [refunded, gem_cost], "stat")
	return {
		"ok": true,
		"refunded_points": refunded,
		"stat_points": int(state["stat_points"]),
		"gems_spent": gem_cost,
		"used_free_token": use_free,
	}


func is_auto_cast_skills_enabled() -> bool:
	return bool(state.get("auto_cast_skills", false))


func set_auto_cast_skills_enabled(enabled: bool) -> bool:
	state["auto_cast_skills"] = enabled
	save_game()
	return enabled


# --- Level / Tier Feature Unlock Progression ---


func is_feature_unlocked(feature_id: String) -> bool:
	var def: Dictionary = ConfigManager.get_feature_unlock_by_id(feature_id)
	if def.is_empty():
		return true
	var cur_lv: int = maxi(int(state.get("level", 1)), 1)
	var cur_tier: int = maxi(int(state.get("tier", 1)), 1)
	var req_lv: int = maxi(int(def.get("req_level", 1)), 1)
	var req_tier: int = maxi(int(def.get("req_tier", 1)), 1)
	var either: bool = bool(def.get("either_level_or_tier", false))
	if either:
		return cur_lv >= req_lv or cur_tier >= req_tier
	return cur_lv >= req_lv and cur_tier >= req_tier


func get_feature_unlock_requirement_text(feature_id: String) -> String:
	var def: Dictionary = ConfigManager.get_feature_unlock_by_id(feature_id)
	if def.is_empty():
		return ""
	return "ปลดล็อกที่ %s" % str(def.get("req_label", "Lv.%d" % int(def.get("req_level", 1))))


func check_and_emit_new_feature_unlocks() -> Array[Dictionary]:
	var newly_unlocked: Array[Dictionary] = []
	var announced_v: Variant = state.get("announced_feature_unlocks", [])
	var announced: Array = announced_v as Array if announced_v is Array else []
	var changed: bool = false
	for u in ConfigManager.get_feature_unlocks():
		var fid: String = str(u.get("id", ""))
		if fid.is_empty() or announced.has(fid):
			continue
		if is_feature_unlocked(fid):
			announced.append(fid)
			changed = true
			newly_unlocked.append(u)
			EventBus.feature_unlocked.emit(u)
			EventBus.post_auto_log("ปลดล็อกฟีเจอร์ใหม่! %s" % str(u.get("title_th", fid)), "unlock")
	if changed:
		state["announced_feature_unlocks"] = announced
		EventBus.badges_refresh_requested.emit()
	return newly_unlocked


# ==============================================================================
# PATCH H / N: Stone & Steal Shop (Cash C/B/A + Gem Grade S + Cash Steal Refill)
# ==============================================================================


func _get_today_date_key() -> String:
	return Time.get_date_string_from_system()


func _ensure_daily_cash_shop_state() -> Dictionary:
	var today: String = _get_today_date_key()
	var raw: Variant = state.get("daily_cash_shop", {})
	var d: Dictionary = raw as Dictionary if raw is Dictionary else {}
	if str(d.get("day", "")) != today or not (d.get("counts", null) is Dictionary):
		d = {"day": today, "counts": {}}
		state["daily_cash_shop"] = d
	return d


func get_daily_cash_shop_item_price(item_cfg: Dictionary, bought_today: int) -> int:
	if str(item_cfg.get("currency", "cash")).strip_edges().to_lower() == "gems":
		return maxi(int(item_cfg.get("gem_cost", 15)), 1)
	var esc_v: Variant = item_cfg.get("escalating_cash_costs", [])
	if esc_v is Array and not (esc_v as Array).is_empty():
		var arr: Array = esc_v as Array
		var idx: int = clampi(bought_today, 0, arr.size() - 1)
		return maxi(int(arr[idx]), 0)
	return maxi(int(item_cfg.get("cash_cost", 1500)), 0)


func get_daily_cash_shop_status() -> Array[Dictionary]:
	var d: Dictionary = _ensure_daily_cash_shop_state()
	var counts: Dictionary = d.get("counts", {}) as Dictionary
	var cur_cash: int = int(state.get("cash", 0))
	var cur_gems: int = int(state.get("gems", 0))
	var out: Array[Dictionary] = []
	for cfg in ConfigManager.get_daily_cash_shop_items():
		var iid: String = str(cfg.get("id", ""))
		var currency: String = str(cfg.get("currency", "cash")).strip_edges().to_lower()
		var raw_limit: int = int(cfg.get("daily_limit", 1))
		var unlimited: bool = raw_limit <= 0
		var limit: int = 0 if unlimited else maxi(raw_limit, 1)
		var bought: int = maxi(int(counts.get(iid, 0)), 0)
		if not unlimited:
			bought = clampi(bought, 0, limit)
		var rem: int = 9999 if unlimited else maxi(limit - bought, 0)
		var price: int = get_daily_cash_shop_item_price(cfg, bought)
		var row: Dictionary = cfg.duplicate(true)
		row["currency"] = currency
		row["unlimited"] = unlimited
		row["bought_today"] = bought
		row["remaining_today"] = rem
		row["daily_limit"] = limit
		row["current_cash_cost"] = 0 if currency == "gems" else price
		row["current_gem_cost"] = price if currency == "gems" else 0
		row["sold_out"] = (not unlimited) and (rem <= 0)
		var has_funds: bool = (cur_gems >= price) if currency == "gems" else (cur_cash >= price)
		row["can_afford"] = (not bool(row["sold_out"])) and has_funds
		out.append(row)
	return out


func get_daily_cash_steal_refill_info() -> Dictionary:
	for row in get_daily_cash_shop_status():
		if str(row.get("id", "")) == "cash_steal_refill":
			return row
	return {}


func buy_daily_cash_shop_item(item_id: String) -> Dictionary:
	var cfg: Dictionary = ConfigManager.get_daily_cash_shop_item(item_id)
	if cfg.is_empty():
		return {"ok": false, "reason": "invalid_item", "message_th": "ไม่พบสินค้าในร้านช่างซอย"}

	var d: Dictionary = _ensure_daily_cash_shop_state()
	var counts: Dictionary = d.get("counts", {}) as Dictionary
	var currency: String = str(cfg.get("currency", "cash")).strip_edges().to_lower()
	var raw_limit: int = int(cfg.get("daily_limit", 1))
	var unlimited: bool = raw_limit <= 0
	var limit: int = 0 if unlimited else maxi(raw_limit, 1)
	var bought: int = maxi(int(counts.get(item_id, 0)), 0)
	if not unlimited and bought >= limit:
		return {
			"ok": false,
			"reason": "daily_limit_reached",
			"bought_today": bought,
			"daily_limit": limit,
			"message_th": "ซื้อครบโควตารายวัน (%d/%d) แล้ว พรุ่งนี้ค่อยมาใหม่!" % [bought, limit],
		}

	var price: int = get_daily_cash_shop_item_price(cfg, bought)
	if currency == "gems":
		if int(state.get("gems", 0)) < price:
			return {
				"ok": false,
				"reason": "not_enough_gems",
				"gem_cost": price,
				"message_th": "Gems ไม่พอ! ต้องการ %d Gems" % price,
			}
	else:
		if int(state.get("cash", 0)) < price:
			return {
				"ok": false,
				"reason": "not_enough_cash",
				"cash_cost": price,
				"message_th": "Cash ไม่พอ! ต้องการ %d Cash" % price,
			}

	var reward_type: String = str(cfg.get("reward_type", ""))
	if reward_type == "steal_refill":
		var stam: Dictionary = get_stamina_snapshot()
		var cd_rem: float = get_steal_cooldown_remaining()
		if int(stam.get("steal_current", 0)) >= int(stam.get("steal_max", 10)) and cd_rem <= 0.0:
			return {
				"ok": false,
				"reason": "already_full",
				"message_th": "พลังล้วงกระเป๋าเต็มและพร้อมใช้งานอยู่แล้ว!",
			}

	if currency == "gems":
		add_gems(-price)
	else:
		add_cash(-price)
	counts[item_id] = bought + 1
	d["counts"] = counts
	state["daily_cash_shop"] = d

	var res: Dictionary = {
		"ok": true,
		"item_id": item_id,
		"name_th": str(cfg.get("name_th", item_id)),
		"reward_type": reward_type,
		"currency": currency,
		"unlimited": unlimited,
		"cash_spent": 0 if currency == "gems" else price,
		"gems_spent": price if currency == "gems" else 0,
		"bought_today": bought + 1,
		"daily_limit": limit,
		"remaining_today": 9999 if unlimited else maxi(limit - (bought + 1), 0),
	}

	if reward_type == "enhance_stone":
		var grade: String = str(cfg.get("grade", "C")).strip_edges().to_upper()
		var amt: int = maxi(int(cfg.get("amount", 1)), 1)
		var new_total: int = add_enhance_stones(grade, amt)
		res["grade"] = grade
		res["amount"] = amt
		res["total_stones"] = new_total
		if currency == "gems":
			EventBus.post_auto_log(
				"ซื้อ %s (+%d หิน %s • -%d Gems • คงเหลือ %d ก้อน)" % [str(res["name_th"]), amt, grade, price, new_total],
				"shop"
			)
		else:
			EventBus.post_auto_log(
				"ซื้อ %s x%d (-%d Cash • คงเหลือ %d/%d วันนี้)" % [str(res["name_th"]), amt, price, int(res["remaining_today"]), limit],
				"shop"
			)
	elif reward_type == "steal_refill":
		var stamina_cfg: Dictionary = ConfigManager.get_stamina_config()
		var steal_max: int = int(stamina_cfg.get("steal_max", 10))
		var add_amt: int = maxi(int(cfg.get("amount", 3)), 1)
		var stamina_dict: Dictionary = state.get("stamina", {})
		var cur_s: int = int(stamina_dict.get("steal_current", 0))
		var new_s: int = mini(cur_s + add_amt, steal_max)
		stamina_dict["steal_current"] = new_s
		stamina_dict["steal_last_ts"] = int(Time.get_unix_time_from_system())
		state["stamina"] = stamina_dict
		state["steal_cooldown_end_ts"] = 0.0
		_emit_stamina_sync()
		res["steal_added"] = maxi(new_s - cur_s, 0)
		res["ticket_amount"] = add_amt
		res["steal_current"] = new_s
		res["steal_max"] = steal_max
		EventBus.post_auto_log(
			"ซื้อตั๋วล้วงกระเป๋า +%d (แต้ม %d/%d • -%d Cash • เหลือ %d/%d วันนี้)" % [add_amt, new_s, steal_max, price, int(res["remaining_today"]), limit],
			"shop"
		)

	save_game()
	EventBus.cash_sinks_updated.emit()
	return res
