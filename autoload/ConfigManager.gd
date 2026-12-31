extends Node

## Loads and validates res://data/game_config.json as the single source of truth.

const CONFIG_PATH := "res://data/game_config.json"
const REQUIRED_KEYS: Array[String] = [
	"constants",
	"tiers",
	"body_parts",
	"equipment",
	"occupations",
	"secret_occupations",
	"skills",
	"combos",
	"activities",
]

var is_loaded: bool = false
var _config: Dictionary = {}
var _tiers_by_id: Dictionary = {}
var _body_slots_by_id: Dictionary = {}
var _equipment_slots_by_id: Dictionary = {}
var _equipment_catalog_by_id: Dictionary = {}
var _occupations_by_id: Dictionary = {}
var _secret_occupations_by_id: Dictionary = {}
var _skills_by_id: Dictionary = {}
var _combos_by_id: Dictionary = {}
var _activities_by_id: Dictionary = {}
var _max_tier: int = 1


func _ready() -> void:
	load_config()


func load_config() -> bool:
	is_loaded = false
	_config.clear()
	_tiers_by_id.clear()
	_body_slots_by_id.clear()
	_equipment_slots_by_id.clear()
	_equipment_catalog_by_id.clear()
	_occupations_by_id.clear()
	_secret_occupations_by_id.clear()
	_skills_by_id.clear()
	_combos_by_id.clear()
	_activities_by_id.clear()
	_max_tier = 1

	var file := FileAccess.open(CONFIG_PATH, FileAccess.READ)
	if file == null:
		push_error("ConfigManager: Failed to open %s (%s)" % [CONFIG_PATH, error_string(FileAccess.get_open_error())])
		return false

	var raw_text: String = file.get_as_text()
	var json := JSON.new()
	var parse_err: Error = json.parse(raw_text)
	if parse_err != OK:
		push_error("ConfigManager: JSON parse error at line %d: %s" % [json.get_error_line(), json.get_error_message()])
		return false

	if typeof(json.data) != TYPE_DICTIONARY:
		push_error("ConfigManager: Root JSON value must be a Dictionary.")
		return false

	var parsed: Dictionary = json.data
	if not _validate_required_keys(parsed):
		return false

	_config = parsed
	_build_indexes()
	is_loaded = true
	return true


func _validate_required_keys(data: Dictionary) -> bool:
	var missing: Array[String] = []
	for req_key in REQUIRED_KEYS:
		if not data.has(req_key):
			missing.append(req_key)

	if not missing.is_empty():
		push_error("ConfigManager: Missing required config keys: %s" % ", ".join(missing))
		return false

	return true


func _build_indexes() -> void:
	var tiers_list: Array = _config.get("tiers", [])
	for entry in tiers_list:
		if entry is Dictionary:
			var tier_dict: Dictionary = entry
			var tier_num: int = int(tier_dict.get("tier", 0))
			if tier_num > 0:
				_tiers_by_id[tier_num] = tier_dict
				_max_tier = maxi(_max_tier, tier_num)

	var body_parts_cfg: Dictionary = _config.get("body_parts", {})
	var body_slots: Array = body_parts_cfg.get("slots", [])
	for entry in body_slots:
		if entry is Dictionary:
			var slot_dict: Dictionary = entry
			var slot_id: String = str(slot_dict.get("id", ""))
			if not slot_id.is_empty():
				_body_slots_by_id[slot_id] = slot_dict

	var equip_cfg: Dictionary = _config.get("equipment", {})
	var equip_slots: Array = equip_cfg.get("slots", [])
	for entry in equip_slots:
		if entry is Dictionary:
			var slot_dict: Dictionary = entry
			var slot_id: String = str(slot_dict.get("id", ""))
			if not slot_id.is_empty():
				_equipment_slots_by_id[slot_id] = slot_dict
	var equip_catalog: Array = equip_cfg.get("catalog", [])
	for entry in equip_catalog:
		if entry is Dictionary:
			var item_dict: Dictionary = entry
			var item_id: String = str(item_dict.get("id", ""))
			if not item_id.is_empty():
				_equipment_catalog_by_id[item_id] = item_dict

	var occupations_list: Array = _config.get("occupations", [])
	for entry in occupations_list:
		if entry is Dictionary:
			var occ_dict: Dictionary = entry
			var occ_id: String = str(occ_dict.get("id", ""))
			if not occ_id.is_empty():
				_occupations_by_id[occ_id] = occ_dict

	var secret_occ_list: Array = _config.get("secret_occupations", [])
	for entry in secret_occ_list:
		if entry is Dictionary:
			var sec_dict: Dictionary = entry
			var sec_id: String = str(sec_dict.get("id", ""))
			if not sec_id.is_empty():
				_secret_occupations_by_id[sec_id] = sec_dict

	var skills_list: Array = _config.get("skills", [])
	for entry in skills_list:
		if entry is Dictionary:
			var skill_dict: Dictionary = entry
			var skill_id: String = str(skill_dict.get("id", ""))
			if not skill_id.is_empty():
				_skills_by_id[skill_id] = skill_dict

	var combos_list: Array = _config.get("combos", [])
	for entry in combos_list:
		if entry is Dictionary:
			var combo_dict: Dictionary = entry
			var combo_id: String = str(combo_dict.get("id", ""))
			if not combo_id.is_empty():
				_combos_by_id[combo_id] = combo_dict

	var activities_list: Array = _config.get("activities", [])
	for entry in activities_list:
		if entry is Dictionary:
			var act_dict: Dictionary = entry
			var act_id: String = str(act_dict.get("id", ""))
			if not act_id.is_empty():
				_activities_by_id[act_id] = act_dict


func get_tier_data(tier: int) -> Dictionary:
	if _tiers_by_id.has(tier):
		var tier_dict: Dictionary = _tiers_by_id[tier]
		return tier_dict
	return {}


func get_max_tier() -> int:
	return _max_tier


func get_reroll_cost(locked_count: int) -> int:
	var constants_cfg: Dictionary = _config.get("constants", {})
	var costs_cfg: Dictionary = constants_cfg.get("reroll_lock_cost_gems", {})
	var clamped_locks: int = maxi(locked_count, 0)
	if clamped_locks >= 3:
		return int(costs_cfg.get("3_plus", 0))
	var key := str(clamped_locks)
	return int(costs_cfg.get(key, 0))


func get_activities_by_wave(max_wave: int) -> Array:
	var result: Array = []
	var activities_list: Array = _config.get("activities", [])
	for entry in activities_list:
		if entry is Dictionary:
			var act_dict: Dictionary = entry
			if int(act_dict.get("wave", 999)) <= max_wave:
				result.append(act_dict)
	return result


func roll_weighted(weights_dict: Dictionary) -> String:
	if weights_dict.is_empty():
		return ""

	var total_weight: float = 0.0
	for key in weights_dict.keys():
		var w: float = maxf(float(weights_dict[key]), 0.0)
		total_weight += w

	if total_weight <= 0.0:
		return ""

	var roll: float = randf() * total_weight
	var cumulative: float = 0.0
	var last_key: String = ""
	for key in weights_dict.keys():
		var w: float = maxf(float(weights_dict[key]), 0.0)
		if w <= 0.0:
			continue
		last_key = str(key)
		cumulative += w
		if roll <= cumulative:
			return last_key

	return last_key


func get_meta_info() -> Dictionary:
	var meta_dict: Dictionary = _config.get("meta", {})
	return meta_dict


func get_constant(key: String, default_value: Variant = null) -> Variant:
	var constants_cfg: Dictionary = _config.get("constants", {})
	return constants_cfg.get(key, default_value)


func get_stamina_config() -> Dictionary:
	var constants_cfg: Dictionary = _config.get("constants", {})
	var stamina_cfg: Dictionary = constants_cfg.get("stamina", {})
	return stamina_cfg


func get_body_part_slots() -> Array:
	var body_parts_cfg: Dictionary = _config.get("body_parts", {})
	var slots_arr: Array = body_parts_cfg.get("slots", [])
	return slots_arr


func get_body_part_stat_key(slot_id: String) -> String:
	if _body_slots_by_id.has(slot_id):
		var slot_dict: Dictionary = _body_slots_by_id[slot_id]
		return str(slot_dict.get("stat", ""))
	return ""


func get_body_part_rarity_weights() -> Dictionary:
	var body_parts_cfg: Dictionary = _config.get("body_parts", {})
	var weights: Dictionary = body_parts_cfg.get("rarity_weights", {})
	return weights


func get_equipment_slots() -> Array:
	var equip_cfg: Dictionary = _config.get("equipment", {})
	var slots_arr: Array = equip_cfg.get("slots", [])
	return slots_arr


func get_equipment_rarity_weights() -> Dictionary:
	var equip_cfg: Dictionary = _config.get("equipment", {})
	var weights: Dictionary = equip_cfg.get("rarity_weights", {})
	return weights


func get_occupation_data(occupation_id: String) -> Dictionary:
	if _occupations_by_id.has(occupation_id):
		var occ_dict: Dictionary = _occupations_by_id[occupation_id]
		return occ_dict
	return {}


func get_all_occupations() -> Array:
	var occ_arr: Array = _config.get("occupations", [])
	return occ_arr


func get_secret_occupation_data(occupation_id: String) -> Dictionary:
	if _secret_occupations_by_id.has(occupation_id):
		var sec_dict: Dictionary = _secret_occupations_by_id[occupation_id]
		return sec_dict
	return {}


func get_all_secret_occupations() -> Array:
	var sec_arr: Array = _config.get("secret_occupations", [])
	return sec_arr


func get_activity_data(activity_id: String) -> Dictionary:
	if _activities_by_id.has(activity_id):
		var act_dict: Dictionary = _activities_by_id[activity_id]
		return act_dict
	return {}


func get_all_activities() -> Array:
	var act_arr: Array = _config.get("activities", [])
	return act_arr


func get_free_envelope_interval_sec() -> int:
	return maxi(int(get_constant("free_envelope_interval_sec", 14400)), 60)


func get_skill_data(skill_id: String) -> Dictionary:
	if _skills_by_id.has(skill_id):
		var skill_dict: Dictionary = _skills_by_id[skill_id]
		return skill_dict
	return {}


func get_all_skills() -> Array:
	var skills_arr: Array = _config.get("skills", [])
	return skills_arr


func get_combo_data(combo_id: String) -> Dictionary:
	if _combos_by_id.has(combo_id):
		var combo_dict: Dictionary = _combos_by_id[combo_id]
		return combo_dict
	return {}


func get_all_combos() -> Array:
	var combos_arr: Array = _config.get("combos", [])
	return combos_arr


func get_battle_replay_config() -> Dictionary:
	var cfg: Variant = _config.get("battle_replay", {})
	if cfg is Dictionary:
		return cfg as Dictionary
	return {}


func get_spotlight_rarities() -> Array[String]:
	var cfg: Dictionary = get_battle_replay_config()
	var raw_arr: Variant = cfg.get("spotlight_rarities", ["S", "LEGEND", "MYTHIC"])
	var result: Array[String] = []
	if raw_arr is Array:
		for entry in (raw_arr as Array):
			result.append(str(entry).to_upper())
	if result.is_empty():
		return ["S", "LEGEND", "MYTHIC"]
	return result


func get_spotlight_freeze_sec() -> float:
	var cfg: Dictionary = get_battle_replay_config()
	return maxf(float(cfg.get("spotlight_freeze_sec", 1.0)), 0.5)


func get_battle_reactions() -> Array[String]:
	var cfg: Dictionary = get_battle_replay_config()
	var raw_arr: Variant = cfg.get("reactions", ["อย่างเถื่อน", "สมน้ำหน้า", "ขอซื้อตัวเลย!"])
	var result: Array[String] = []
	if raw_arr is Array:
		for entry in (raw_arr as Array):
			result.append(str(entry))
	if result.is_empty():
		return ["อย่างเถื่อน", "สมน้ำหน้า", "ขอซื้อตัวเลย!"]
	return result


func get_all_tiers() -> Array:
	var tiers_arr: Array = _config.get("tiers", [])
	return tiers_arr


func get_body_part_slot_data(slot_id: String) -> Dictionary:
	if _body_slots_by_id.has(slot_id):
		var slot_dict: Dictionary = _body_slots_by_id[slot_id]
		return slot_dict
	return {}


func get_body_part_stat_bonus_range(rarity: String) -> Array:
	var body_parts_cfg: Dictionary = _config.get("body_parts", {})
	var bonus_cfg: Dictionary = body_parts_cfg.get("stat_bonus_percent", {})
	var range_val: Variant = bonus_cfg.get(rarity, [2, 5])
	if range_val is Array and (range_val as Array).size() >= 2:
		return range_val as Array
	return [2, 5]


func get_body_part_visual_info(slot_id: String, rarity: String) -> Dictionary:
	var clean_slot: String = slot_id.strip_edges().to_lower()
	var clean_r: String = rarity.strip_edges().to_upper()
	if not (clean_r in ["C", "B", "A", "S", "LEGEND", "MYTHIC"]):
		clean_r = "C"
	var body_parts_cfg: Dictionary = _config.get("body_parts", {}) as Dictionary
	var visuals_cfg: Dictionary = body_parts_cfg.get("visuals", {}) as Dictionary
	if visuals_cfg.has(clean_slot) and visuals_cfg[clean_slot] is Dictionary:
		var slot_map: Dictionary = visuals_cfg[clean_slot] as Dictionary
		if slot_map.has(clean_r) and slot_map[clean_r] is Dictionary:
			return (slot_map[clean_r] as Dictionary).duplicate(true)
	var vtier: String = "basic"
	match clean_r:
		"A":
			vtier = "cool"
		"S":
			vtier = "epic"
		"LEGEND", "MYTHIC":
			vtier = "legend"
	var fallback_path: String = "res://assets/sprites/body_parts/%s_%s.webp" % [clean_slot, vtier]
	return {
		"visual_tier": vtier,
		"icon_path": fallback_path,
		"overlay_path": fallback_path,
		"aura_color": get_rarity_color(clean_r).to_html(),
		"flavor_name": str(get_body_part_slot_data(clean_slot).get("name", clean_slot)),
	}


func get_status_effect_info(effect_id: String) -> Dictionary:
	var clean_id: String = effect_id.strip_edges().to_lower()
	var se_cfg: Dictionary = _config.get("status_effects", {}) as Dictionary
	if se_cfg.has(clean_id) and se_cfg[clean_id] is Dictionary:
		return (se_cfg[clean_id] as Dictionary).duplicate(true)
	return {}



func get_equipment_slot_data(slot_id: String) -> Dictionary:
	if _equipment_slots_by_id.has(slot_id):
		var slot_dict: Dictionary = _equipment_slots_by_id[slot_id]
		return slot_dict
	return {}


func get_pity_config() -> Dictionary:
	var constants_cfg: Dictionary = _config.get("constants", {})
	var pity_cfg: Dictionary = constants_cfg.get("pity", {})
	return pity_cfg


func get_rarity_color(rarity: String) -> Color:
	match rarity.to_upper():
		"B":
			return Color("#22c55e")
		"A":
			return Color("#3b82f6")
		"S":
			return Color("#f59e0b")
		"LEGEND":
			return Color("#ef4444")
		"MYTHIC":
			return Color("#a855f7")
		_:
			return Color("#9ca3af")


func get_rarity_glow_color(rarity: String) -> Color:
	match rarity.to_upper():
		"B":
			return Color(0.133, 0.773, 0.369, 0.35)
		"A":
			return Color(0.231, 0.510, 0.965, 0.45)
		"S":
			return Color(0.961, 0.620, 0.043, 0.65)
		"LEGEND":
			return Color(0.984, 0.749, 0.141, 0.85)
		"MYTHIC":
			return Color(0.992, 0.878, 0.278, 0.95)
		_:
			return Color(0.612, 0.639, 0.686, 0.0)


func get_equipment_sample_name(slot_id: String, rarity: String) -> String:
	var norm_cat: String = normalize_equipment_category(slot_id)
	var rar_key: String = rarity.strip_edges().to_upper()
	var matches: Array[String] = []
	for item_def in get_equipment_catalog_by_category(norm_cat):
		if str(item_def.get("rarity", "")).strip_edges().to_upper() == rar_key:
			var n: String = str(item_def.get("name_th", "")).strip_edges()
			if not n.is_empty():
				matches.append(n)
	if not matches.is_empty():
		return matches[randi() % matches.size()]
	var slot_data: Dictionary = get_equipment_slot_data(norm_cat if not norm_cat.is_empty() else slot_id)
	var samples: Variant = slot_data.get("samples", {})
	if samples is Dictionary:
		var samples_dict: Dictionary = samples
		if samples_dict.has(rar_key):
			return str(samples_dict[rar_key])
	var cat_name: String = get_equipment_category_name(norm_cat) if not norm_cat.is_empty() else slot_id
	return "%s (%s)" % [cat_name, rar_key]


func get_flash_hot_time_config() -> Dictionary:
	var constants_cfg: Dictionary = _config.get("constants", {})
	var hot_cfg: Variant = constants_cfg.get("flash_hot_time", {})
	if hot_cfg is Dictionary:
		return hot_cfg as Dictionary
	return {}


func get_flash_hot_time_events() -> Array:
	var hot_cfg: Dictionary = get_flash_hot_time_config()
	var events: Variant = hot_cfg.get("events", [])
	if events is Array:
		return events as Array
	return []


func get_counter_steal_window_sec() -> int:
	return maxi(int(get_constant("counter_steal_window_sec", 300)), 180)


func get_soi_max_members() -> int:
	return maxi(int(get_constant("soi_max_members", 100)), 1)


func get_equipment_counts_per_slot() -> Dictionary:
	var equip_cfg: Dictionary = _config.get("equipment", {})
	var counts: Variant = equip_cfg.get("counts_per_slot", {})
	if counts is Dictionary:
		return counts as Dictionary
	return {}


func get_equipment_total_assets() -> int:
	var equip_cfg: Dictionary = _config.get("equipment", {})
	var cat_arr: Variant = equip_cfg.get("catalog", [])
	if cat_arr is Array and not (cat_arr as Array).is_empty():
		return (cat_arr as Array).size()
	return int(equip_cfg.get("total_assets", 52))


func normalize_equipment_category(cat_id: String) -> String:
	var clean: String = cat_id.strip_edges().to_lower()
	if clean == "charm":
		return "amulet"
	if clean in ["weapon", "amulet", "drip", "flex"]:
		return clean
	return ""


func get_max_equipped_slots() -> int:
	var equip_cfg: Dictionary = _config.get("equipment", {})
	return maxi(int(equip_cfg.get("max_equipped_slots", 3)), 1)


func get_equipment_categories() -> Array[Dictionary]:
	var equip_cfg: Dictionary = _config.get("equipment", {})
	var raw_arr: Variant = equip_cfg.get("categories", [])
	var result: Array[Dictionary] = []
	if raw_arr is Array:
		for entry in (raw_arr as Array):
			if entry is Dictionary:
				result.append((entry as Dictionary).duplicate(true))
	if result.is_empty():
		return [
			{"id": "weapon", "name": "อาวุธ", "icon": "[W]", "focus_stats": ["PWR", "DEX"]},
			{"id": "amulet", "name": "พระเครื่อง", "icon": "[A]", "focus_stats": ["AURA", "LCK"]},
			{"id": "drip", "name": "แต่งกาย", "icon": "[D]", "focus_stats": ["AGI", "DEF"], "allow_hats": false},
			{"id": "flex", "name": "ของขิง", "icon": "[F]", "focus_stats": ["DEF", "AURA"]},
		]
	return result


func get_equipment_category_name(cat_id: String) -> String:
	var norm: String = normalize_equipment_category(cat_id)
	for c in get_equipment_categories():
		if str(c.get("id", "")) == norm:
			return str(c.get("name", norm))
	return norm


func get_equipment_category_icon(cat_id: String) -> String:
	var norm: String = normalize_equipment_category(cat_id)
	for c in get_equipment_categories():
		if str(c.get("id", "")) == norm:
			return str(c.get("icon", "[I]"))
	return "[I]"


func get_equipment_stat_scale(rarity: String) -> float:
	var equip_cfg: Dictionary = _config.get("equipment", {})
	var scale_var: Variant = equip_cfg.get("stat_scale_by_rarity", {})
	var r_key: String = rarity.strip_edges().to_upper()
	if scale_var is Dictionary and (scale_var as Dictionary).has(r_key):
		return float((scale_var as Dictionary)[r_key])
	match r_key:
		"B":
			return 1.25
		"A":
			return 1.55
		"S":
			return 2.0
		"LEGEND":
			return 2.35
		"MYTHIC":
			return 2.7
		_:
			return 1.0


func get_amulet_frames_map() -> Dictionary:
	var equip_cfg: Dictionary = _config.get("equipment", {})
	var frames_var: Variant = equip_cfg.get("amulet_frames", {})
	if frames_var is Dictionary:
		return (frames_var as Dictionary).duplicate(true)
	return {}


func get_amulet_frame_info(rarity: String) -> Dictionary:
	var frames: Dictionary = get_amulet_frames_map()
	var r_key: String = rarity.strip_edges().to_upper()
	if frames.has(r_key) and frames[r_key] is Dictionary:
		return (frames[r_key] as Dictionary).duplicate(true)
	return {"style": "cord_plastic", "name_th": "เชือกร่ม/กรอบพลาสติก", "border_color": "#9ca3af", "shimmer": false, "particles": false}


func get_equipment_catalog() -> Array[Dictionary]:
	var equip_cfg: Dictionary = _config.get("equipment", {})
	var raw_arr: Variant = equip_cfg.get("catalog", [])
	var result: Array[Dictionary] = []
	if raw_arr is Array:
		for entry in (raw_arr as Array):
			if entry is Dictionary:
				result.append((entry as Dictionary).duplicate(true))
	return result


func get_equipment_catalog_by_category(category_id: String) -> Array[Dictionary]:
	var norm: String = normalize_equipment_category(category_id)
	var result: Array[Dictionary] = []
	for item in get_equipment_catalog():
		if str(item.get("category", "")) == norm:
			result.append(item)
	return result


func get_amulet_catalog() -> Array[Dictionary]:
	return get_equipment_catalog_by_category("amulet")


func get_equipment_catalog_item(item_id: String) -> Dictionary:
	if _equipment_catalog_by_id.has(item_id):
		return (_equipment_catalog_by_id[item_id] as Dictionary).duplicate(true)
	return {}


func create_equipment_instance(item_id: String) -> Dictionary:
	var def: Dictionary = get_equipment_catalog_item(item_id)
	if def.is_empty():
		return {}
	var cat_id: String = normalize_equipment_category(str(def.get("category", "weapon")))
	if cat_id.is_empty():
		cat_id = "weapon"
	var rarity: String = str(def.get("rarity", "C")).strip_edges().to_upper()
	var stats_var: Variant = def.get("stats", {})
	var mod_dict: Dictionary = (stats_var as Dictionary).duplicate(true) if stats_var is Dictionary else {}
	var name_th: String = str(def.get("name_th", item_id))
	var frame_style: String = str(def.get("frame_style", ""))
	if cat_id == "amulet" and frame_style.is_empty():
		frame_style = str(get_amulet_frame_info(rarity).get("style", "cord_plastic"))
	var uid: String = "eq_%s_%d_%d" % [cat_id, Time.get_ticks_usec(), randi_range(100, 999)]
	var extra_var: Variant = def.get("extra_passives", {})
	return {
		"uid": uid,
		"item_id": item_id,
		"id": item_id,
		"catalog_id": item_id,
		"category": cat_id,
		"slot_id": cat_id,
		"name": name_th,
		"name_th": name_th,
		"rarity": rarity,
		"star": 1,
		"enhance": 0,
		"broken_until_ts": 0,
		"bound": false,
		"frame_style": frame_style,
		"stats": mod_dict.duplicate(true),
		"mod": mod_dict,
		"passive_type": str(def.get("passive_type", "none")),
		"passive_value": float(def.get("passive_value", 0.0)),
		"passive_desc_th": str(def.get("passive_desc_th", "")),
		"extra_passives": (extra_var as Dictionary).duplicate(true) if extra_var is Dictionary else {},
		"vfx_tag": str(def.get("vfx_tag", "")),
		"icon_path": str(def.get("icon_path", "")),
		"attack_range": str(def.get("attack_range", "melee" if cat_id == "weapon" else "")),
	}


func generate_random_equipment_item(slot_id: String = "", forced_rarity: String = "") -> Dictionary:
	var chosen_cat: String = normalize_equipment_category(slot_id)
	if chosen_cat.is_empty():
		var cats: Array[Dictionary] = get_equipment_categories()
		if cats.is_empty():
			chosen_cat = "weapon"
		else:
			chosen_cat = str(cats[randi() % cats.size()].get("id", "weapon"))

	var rarity: String = forced_rarity.strip_edges().to_upper()
	if rarity.is_empty():
		rarity = roll_weighted(get_equipment_rarity_weights())
	if rarity.is_empty():
		rarity = "C"

	var pool: Array[Dictionary] = []
	for item_def in get_equipment_catalog_by_category(chosen_cat):
		if str(item_def.get("rarity", "C")).to_upper() == rarity:
			pool.append(item_def)

	if not pool.is_empty():
		var picked: Dictionary = pool[randi() % pool.size()]
		return create_equipment_instance(str(picked.get("id", "")))

	# Fallback if a rarity/category combination is missing from catalog
	var all_cat: Array[Dictionary] = get_equipment_catalog_by_category(chosen_cat)
	if not all_cat.is_empty():
		var fallback: Dictionary = all_cat[randi() % all_cat.size()]
		return create_equipment_instance(str(fallback.get("id", "")))

	return {}


func get_exp_formula_config() -> Dictionary:
	var constants_cfg: Dictionary = _config.get("constants", {})
	var formula_var: Variant = constants_cfg.get("exp_formula", {})
	if formula_var is Dictionary and not (formula_var as Dictionary).is_empty():
		return formula_var as Dictionary
	return {"base": 150, "exponent": 1.35}


func get_exp_to_next_level(level: int) -> int:
	var lv: int = maxi(level, 1)
	var cfg: Dictionary = get_exp_formula_config()
	var base_val: float = float(cfg.get("base", 150.0))
	var exp_val: float = float(cfg.get("exponent", 1.35))
	return maxi(int(round(base_val * pow(float(lv), exp_val))), 1)


func get_idle_offline_config() -> Dictionary:
	var constants_cfg: Dictionary = _config.get("constants", {})
	var idle_var: Variant = constants_cfg.get("idle_offline", {})
	if idle_var is Dictionary and not (idle_var as Dictionary).is_empty():
		return (idle_var as Dictionary).duplicate(true)
	return {
		"drop_rate_mult": 0.3,
		"cooldown_mult": 5.0,
		"max_offline_sec_free": 28800,
		"max_offline_sec_pass": 43200,
		"max_items_per_claim": 3,
		"allowed_rarities": ["C", "B", "A", "S"],
		"allow_legend_or_mythic": false,
		"welcome_back_min_sec": 1800,
		"double_claim_gems_cost": 20,
		"double_claim_allow_share": true,
	}


func get_onboarding_config() -> Dictionary:
	var cfg_var: Variant = _config.get("onboarding", {})
	if cfg_var is Dictionary and not (cfg_var as Dictionary).is_empty():
		return (cfg_var as Dictionary).duplicate(true)
	return {
		"selectable_parts": ["arm", "hand", "leg", "face", "hair"],
		"exclude_parts": ["tattoo"],
		"starter_rarity": "C",
		"tutorial_guarantee": {"rarity": "A", "count": 1},
		"gender_change_ticket_gems": 150,
	}


func get_gender_change_ticket_gems() -> int:
	var cfg: Dictionary = get_onboarding_config()
	return maxi(int(cfg.get("gender_change_ticket_gems", 150)), 1)


func get_item_shards_config() -> Dictionary:
	var cfg_var: Variant = _config.get("item_shards", {})
	if cfg_var is Dictionary and not (cfg_var as Dictionary).is_empty():
		return (cfg_var as Dictionary).duplicate(true)
	return {
		"craft_recipes": {
			"S": {"shards_req": 30, "cash_fee": 50000, "choose_slot": true},
			"LEGEND": {"shards_req": 50, "cash_fee": 250000, "choose_slot": false},
			"MYTHIC": {"shards_req": 100, "cash_fee": 1000000, "choose_slot": true},
		},
		"duplicate_salvage": {
			"C": {"cash": 500},
			"B": {"cash": 2000},
			"A": {"shard_type": "S", "amount": 2},
			"S": {"shard_type": "LEGEND", "amount": 5},
			"LEGEND": {"shard_type": "MYTHIC", "amount": 10},
		},
	}


func get_shard_craft_recipe(rarity: String) -> Dictionary:
	var cfg: Dictionary = get_item_shards_config()
	var recipes_var: Variant = cfg.get("craft_recipes", {})
	if recipes_var is Dictionary:
		var key: String = rarity.strip_edges().to_upper()
		if (recipes_var as Dictionary).has(key) and (recipes_var as Dictionary)[key] is Dictionary:
			return ((recipes_var as Dictionary)[key] as Dictionary).duplicate(true)
	return {}


func get_duplicate_salvage_reward(rarity: String) -> Dictionary:
	var cfg: Dictionary = get_item_shards_config()
	var salvage_var: Variant = cfg.get("duplicate_salvage", {})
	if salvage_var is Dictionary:
		var key: String = rarity.strip_edges().to_upper()
		if (salvage_var as Dictionary).has(key) and (salvage_var as Dictionary)[key] is Dictionary:
			return ((salvage_var as Dictionary)[key] as Dictionary).duplicate(true)
	return {}


func is_tier6_occupation_spotlight_enabled() -> bool:
	var cfg: Dictionary = get_battle_replay_config()
	return bool(cfg.get("spotlight_tier6_occupation", true))


func is_occupation_allowed_for_gender(occ_dict: Dictionary, gender: String) -> bool:
	var allowed_var: Variant = occ_dict.get("allowed_genders", [])
	if not (allowed_var is Array) or (allowed_var as Array).is_empty():
		return true
	var clean_gender: String = gender.strip_edges().to_lower()
	for entry in (allowed_var as Array):
		if str(entry).strip_edges().to_lower() == clean_gender:
			return true
	return false


func get_occupations_for_gender(gender: String) -> Array:
	var result: Array = []
	for entry in get_all_occupations():
		if entry is Dictionary and is_occupation_allowed_for_gender(entry as Dictionary, gender):
			result.append(entry as Dictionary)
	return result


func get_occupation_evolution_stage(tier: int, is_secret: bool = false) -> int:
	if is_secret:
		return 2 if tier >= 6 else 1
	if tier >= 6:
		return 4
	if tier >= 4:
		return 3
	if tier == 3:
		return 2
	return 1


func get_occupation_display_name(occ_dict: Dictionary, tier: int, is_secret: bool = false) -> String:
	var evos_var: Variant = occ_dict.get("evolutions", [])
	if evos_var is Array and not (evos_var as Array).is_empty():
		var evos: Array = evos_var as Array
		var stage: int = get_occupation_evolution_stage(tier, is_secret)
		var idx: int = clampi(stage - 1, 0, evos.size() - 1)
		return str(evos[idx])
	return str(occ_dict.get("name", occ_dict.get("id", "")))


func get_gender_entries() -> Array[Dictionary]:
	var raw_arr: Variant = _config.get("genders", [])
	var result: Array[Dictionary] = []
	if raw_arr is Array:
		for entry in (raw_arr as Array):
			if entry is Dictionary:
				var d: Dictionary = (entry as Dictionary).duplicate(true)
				var gid: String = str(d.get("id", "")).strip_edges().to_lower()
				if not gid.is_empty():
					d["id"] = gid
					result.append(d)
			else:
				var gid_str: String = str(entry).strip_edges().to_lower()
				if not gid_str.is_empty():
					result.append({"id": gid_str, "name": gid_str, "label": gid_str})
	if result.is_empty():
		return [
			{"id": "male", "name": "ชาย", "label": "หนุ่มหล่อพระนคร"},
			{"id": "female", "name": "หญิง", "label": "สาวแสบ 2499"},
			{"id": "queen", "name": "เกย์/กะเทย", "label": "สายตัวแม่ปากซอย"},
			{"id": "tomdee", "name": "ทอม/ดี้", "label": "สายเท่ลุยซอย"},
		]
	return result


func get_gender_data(gender_id: String) -> Dictionary:
	var clean_id: String = gender_id.strip_edges().to_lower()
	for entry in get_gender_entries():
		if str(entry.get("id", "")) == clean_id:
			return entry
	return {"id": "male", "name": "ชาย", "label": "หนุ่มหล่อพระนคร"}


func get_genders() -> Array[String]:
	var result: Array[String] = []
	for entry in get_gender_entries():
		var gid: String = str(entry.get("id", "")).strip_edges().to_lower()
		if not gid.is_empty():
			result.append(gid)
	if result.is_empty():
		return ["male", "female", "queen", "tomdee"]
	return result


func get_provinces() -> Array[String]:
	var raw_arr: Variant = _config.get("provinces", ["พระนคร", "ธนบุรี", "เชียงใหม่", "ขอนแก่น", "สงขลา", "ชลบุรี", "นครราชสีมา"])
	var result: Array[String] = []
	if raw_arr is Array:
		for entry in (raw_arr as Array):
			var p: String = str(entry).strip_edges()
			if not p.is_empty():
				result.append(p)
	if result.is_empty():
		return ["พระนคร"]
	return result


func get_starter_preset(gender: String) -> Dictionary:
	var key: String = gender.strip_edges().to_lower()
	var presets: Variant = _config.get("starter_presets", {})
	if presets is Dictionary:
		var presets_dict: Dictionary = presets
		if presets_dict.has(key) and presets_dict[key] is Dictionary:
			return (presets_dict[key] as Dictionary).duplicate(true)

	var gdata: Dictionary = get_gender_data(key)
	var g_name: String = str(gdata.get("name", "ชาย"))
	match key:
		"female":
			return {
				"id": "female_2499_starter",
				"label": g_name,
				"outfit_name": "ชุดสาวแสบ 2499",
				"default_name": "อีสาวซอย 1",
				"body_shape": "female_slim",
				"skin_color": "#fde1c8",
				"top_color": "#be185d",
				"inner_color": "#fffbeb",
				"bottom_color": "#1f2937",
				"default_parts": {
					"hair": "hair_female_bob",
					"face": "face_female_smirk",
					"arm": "arm_sleeve_roll",
					"hand": "hand_bare_fist",
					"leg": "leg_runner_stance",
				},
			}
		"queen":
			return {
				"id": "queen_2499_starter",
				"label": g_name,
				"outfit_name": "ชุดตัวแม่ปากซอย 2499",
				"default_name": "เจ๊ตัวแม่ซอย 1",
				"body_shape": "queen_glam",
				"skin_color": "#fce2ca",
				"top_color": "#9333ea",
				"inner_color": "#fef3c7",
				"bottom_color": "#312e81",
				"default_parts": {
					"hair": "hair_queen_wave",
					"face": "face_queen_glam",
					"arm": "arm_sleeve_roll",
					"hand": "hand_bare_fist",
					"leg": "leg_runner_stance",
				},
			}
		"tomdee":
			return {
				"id": "tomdee_2499_starter",
				"label": g_name,
				"outfit_name": "แจ็กเก็ตสายเท่ 2499",
				"default_name": "พี่เท่ซอย 1",
				"body_shape": "tomdee_cool",
				"skin_color": "#f4c8a0",
				"top_color": "#1e3a8a",
				"inner_color": "#f8fafc",
				"bottom_color": "#1f2937",
				"default_parts": {
					"hair": "hair_tomdee_slick",
					"face": "face_tomdee_cool",
					"arm": "arm_sleeve_roll",
					"hand": "hand_bare_fist",
					"leg": "leg_runner_stance",
				},
			}
		_:
			return {
				"id": "male_2499_starter",
				"label": g_name,
				"outfit_name": "เสื้อกล้ามเชิ้ต 2499",
				"default_name": "ไอ้หนุ่มซอย 1",
				"body_shape": "male_chunky",
				"skin_color": "#f6c9a2",
				"top_color": "#8b1e24",
				"inner_color": "#faf6ef",
				"bottom_color": "#374151",
				"default_parts": {
					"hair": "hair_male_pompadour",
					"face": "face_male_smirk",
					"arm": "arm_sleeve_roll",
					"hand": "hand_bare_fist",
					"leg": "leg_runner_stance",
				},
			}


func get_starter_body_slot_ids() -> Array[String]:
	var onboarding_cfg: Dictionary = get_onboarding_config()
	var raw_slots: Variant = onboarding_cfg.get("selectable_parts", [])
	if not (raw_slots is Array) or (raw_slots as Array).is_empty():
		var body_parts_cfg: Dictionary = _config.get("body_parts", {})
		raw_slots = body_parts_cfg.get("starter_slots", ["arm", "hand", "leg", "face", "hair"])
	var result: Array[String] = []
	if raw_slots is Array:
		for entry in (raw_slots as Array):
			var slot_id: String = str(entry).strip_edges().to_lower()
			# Iron rule: never include tattoo in starter character creation
			if not slot_id.is_empty() and slot_id != "tattoo":
				result.append(slot_id)
	if result.is_empty():
		return ["arm", "hand", "leg", "face", "hair"]
	return result


func _get_fallback_starter_grade_c_parts() -> Dictionary:
	return {
		"hair": [
			{"id": "hair_male_pompadour", "name": "ปอมปาดัวร์ 2499", "style": "male_pompadour", "gender": "male", "bonus_pct": 3},
			{"id": "hair_male_spiky", "name": "ตั้งเด่เด็กซอย", "style": "male_spiky", "gender": "male", "bonus_pct": 4},
			{"id": "hair_male_parted", "name": "แสกข้างเด็กเรียนแสบ", "style": "male_parted", "gender": "male", "bonus_pct": 3},
			{"id": "hair_female_bob", "name": "บ๊อบสั้นสาวพระนคร", "style": "female_bob", "gender": "female", "bonus_pct": 3},
			{"id": "hair_female_ponytail", "name": "หางม้าสายลุย", "style": "female_ponytail", "gender": "female", "bonus_pct": 4},
			{"id": "hair_female_ribbon", "name": "ผูกโบว์ดาวงานวัด", "style": "female_ribbon", "gender": "female", "bonus_pct": 3},
			{"id": "hair_queen_wave", "name": "ลอนใหญ่ตัวแม่ 2499", "style": "queen_wave", "gender": "queen", "bonus_pct": 4},
			{"id": "hair_queen_beehive", "name": "ตีโป่งราชินีซอย", "style": "queen_beehive", "gender": "queen", "bonus_pct": 3},
			{"id": "hair_queen_bob", "name": "บ๊อบเชิดปากซอย", "style": "female_bob", "gender": "queen", "bonus_pct": 3},
			{"id": "hair_tomdee_slick", "name": "เสยเรียบสายเท่", "style": "tomdee_slick", "gender": "tomdee", "bonus_pct": 4},
			{"id": "hair_tomdee_spiky", "name": "รองทรงซอยสั้น", "style": "male_spiky", "gender": "tomdee", "bonus_pct": 3},
			{"id": "hair_tomdee_parted", "name": "แสกข้างมาดนิ่ง", "style": "male_parted", "gender": "tomdee", "bonus_pct": 3},
		],
		"face": [
			{"id": "face_male_smirk", "name": "ยิ้มกวนตีน", "style": "male_smirk", "gender": "male", "bonus_pct": 3},
			{"id": "face_male_glare", "name": "คิ้วขมวดหาเรื่อง", "style": "male_glare", "gender": "male", "bonus_pct": 4},
			{"id": "face_male_cool", "name": "มาดนิ่งจิบโอเลี้ยง", "style": "male_cool", "gender": "male", "bonus_pct": 3},
			{"id": "face_female_smirk", "name": "ยิ้มร้ายสายแสบ", "style": "female_smirk", "gender": "female", "bonus_pct": 3},
			{"id": "face_female_wink", "name": "ขยิบตาพิฆาต", "style": "female_wink", "gender": "female", "bonus_pct": 4},
			{"id": "face_female_fierce", "name": "ตาดุคุมซอย", "style": "female_fierce", "gender": "female", "bonus_pct": 3},
			{"id": "face_queen_glam", "name": "ตาคมปากจี๊ดตัวแม่", "style": "queen_glam", "gender": "queen", "bonus_pct": 4},
			{"id": "face_queen_wink", "name": "จิกกล้องแตก", "style": "female_wink", "gender": "queen", "bonus_pct": 3},
			{"id": "face_queen_fierce", "name": "สายตาวีนระดับตำนาน", "style": "female_fierce", "gender": "queen", "bonus_pct": 3},
			{"id": "face_tomdee_cool", "name": "ยิ้มมุมปากสายเท่", "style": "tomdee_cool", "gender": "tomdee", "bonus_pct": 4},
			{"id": "face_tomdee_glare", "name": "ตาดุดันลุยซอย", "style": "male_glare", "gender": "tomdee", "bonus_pct": 3},
			{"id": "face_tomdee_smirk", "name": "หน้ากวนขวัญใจซอย", "style": "male_smirk", "gender": "tomdee", "bonus_pct": 3},
		],
		"arm": [
			{"id": "arm_sleeve_roll", "name": "พับแขนเสื้อพร้อมบวก", "style": "rolled_sleeve", "gender": "all", "bonus_pct": 3},
			{"id": "arm_wrist_band", "name": "ผ้าพันข้อมือนักมวย", "style": "wrist_band", "gender": "all", "bonus_pct": 4},
			{"id": "arm_watch_retro", "name": "นาฬิกาเหล็ก 2499", "style": "retro_watch", "gender": "all", "bonus_pct": 3},
		],
		"hand": [
			{"id": "hand_bare_fist", "name": "หมัดเปล่าเด็กซอย", "style": "bare_fist", "gender": "all", "bonus_pct": 3},
			{"id": "hand_tape_wrap", "name": "พันผ้าดิบกันมือแตก", "style": "tape_wrap", "gender": "all", "bonus_pct": 4},
			{"id": "hand_lucky_ring", "name": "แหวนทองเหลืองนำโชค", "style": "lucky_ring", "gender": "all", "bonus_pct": 3},
		],
		"leg": [
			{"id": "leg_runner_stance", "name": "ท่ายืนพร้อมวิ่งหนี", "style": "runner_stance", "gender": "all", "bonus_pct": 3},
			{"id": "leg_wide_stance", "name": "กางขาข่มขวัญ", "style": "wide_stance", "gender": "all", "bonus_pct": 4},
			{"id": "leg_sneaker_retro", "name": "ผ้าใบเก่าเก๋าซอย", "style": "retro_sneaker", "gender": "all", "bonus_pct": 3},
		],
	}


func get_starter_grade_c_parts(slot_id: String, gender: String = "male") -> Array[Dictionary]:
	var clean_slot: String = slot_id.strip_edges().to_lower()
	if clean_slot == "tattoo" or clean_slot.is_empty():
		return []
	var clean_gender: String = gender.strip_edges().to_lower()
	var body_parts_cfg: Dictionary = _config.get("body_parts", {})
	var starter_map: Variant = body_parts_cfg.get("starter_grade_c_parts", {})
	if not (starter_map is Dictionary) or (starter_map as Dictionary).is_empty():
		starter_map = _get_fallback_starter_grade_c_parts()
	var result: Array[Dictionary] = []
	if starter_map is Dictionary:
		var slot_list: Variant = (starter_map as Dictionary).get(clean_slot, [])
		if slot_list is Array:
			for entry in (slot_list as Array):
				if entry is Dictionary:
					var part_dict: Dictionary = entry
					var part_gender: String = str(part_dict.get("gender", "all")).to_lower()
					if part_gender == "all" or part_gender == clean_gender:
						result.append(part_dict.duplicate(true))
	return result


func get_starter_part_by_id(slot_id: String, part_id: String) -> Dictionary:
	var clean_slot: String = slot_id.strip_edges().to_lower()
	if clean_slot == "tattoo" or clean_slot.is_empty() or part_id.is_empty():
		return {}
	var body_parts_cfg: Dictionary = _config.get("body_parts", {})
	var starter_map: Variant = body_parts_cfg.get("starter_grade_c_parts", {})
	if not (starter_map is Dictionary) or (starter_map as Dictionary).is_empty():
		starter_map = _get_fallback_starter_grade_c_parts()
	if starter_map is Dictionary:
		var slot_list: Variant = (starter_map as Dictionary).get(clean_slot, [])
		if slot_list is Array:
			for entry in (slot_list as Array):
				if entry is Dictionary and str((entry as Dictionary).get("id", "")) == part_id:
					return (entry as Dictionary).duplicate(true)
	return {}


func get_shop_config() -> Dictionary:
	var shop_cfg: Variant = _config.get("shop", {})
	if shop_cfg is Dictionary and not (shop_cfg as Dictionary).is_empty():
		return (shop_cfg as Dictionary).duplicate(true)
	return {
		"real_money_items": [
			{
				"id": "tier4_boss_card",
				"name": "บัตรเจ้าพ่อระดับตำนาน (Tier 6)",
				"description": "ปลดล็อกสิทธิ์เลื่อนขั้นเป็นเจ้าพ่อขั้น 6 + ออร่าทอง + บอดี้การ์ด",
				"price_thb": 199,
				"price_stars": 250,
				"grants": {"has_boss_card": true},
			},
			{
				"id": "custom_face_card",
				"name": "บัตรสลักหน้าเจ้าพ่อ",
				"description": "อัปโหลดหน้าจริงพร้อมฟิลเตอร์ซีเปีย 2499 แปะทับตัวละคร",
				"price_thb": 99,
				"price_stars": 120,
				"grants": {"has_face_engraving_card": true},
			},
		],
		"gem_packs": [
			{
				"id": "gems_pack_starter",
				"name": "ถุงเพชรเริ่มต้น (120 Gems)",
				"description": "ใช้รีโรลอวัยวะ ปลดล็อกช่องอุปกรณ์ หรือซื้อตั๋วแปลงโฉม",
				"price_thb": 35,
				"price_stars": 50,
				"grants": {"gems": 120},
			},
			{
				"id": "gems_pack_boss",
				"name": "หีบเพชรเจ้าพ่อ (500 Gems)",
				"description": "คุ้มสุดสำหรับสายรีโรลและบิดดิ้งข้ามซอย",
				"price_thb": 129,
				"price_stars": 160,
				"grants": {"gems": 500},
			},
		],
		"gem_utilities": [
			{"id": "oliang_drink", "name": "น้ำโอเลี้ยงชูกำลัง", "description": "ฟื้นแต้มขโมย +1 ทันที", "gems_cost": 15},
			{"id": "anti_steal_safe", "name": "ตู้เซฟกันล้วง 6 ชม.", "description": "ป้องกันโดนล้วงกระเป๋า 6 ชั่วโมง", "gems_cost": 35},
			{"id": "soi_megaphone", "name": "โทรโข่งประกาศทั้งซอย", "description": "ส่งข้อความประกาศเด่นกลางแชตซอย", "gems_cost": 25},
			{"id": "secret_fortune_slip", "name": "ใบดูดวงลับอาชีพลับ", "description": "ส่องเงื่อนไขอาชีพลับที่ใกล้ปลดล็อกที่สุด", "gems_cost": 15},
			{"id": "gender_change_ticket", "name": "ตั๋วแปลงโฉม 2499", "description": "เปลี่ยนเพศตัวละครโดยคงสถิติและชิ้นส่วนที่ล็อคไว้", "gems_cost": 150},
		],
	}


func get_shop_real_money_items() -> Array[Dictionary]:
	var shop_cfg: Dictionary = get_shop_config()
	var raw_arr: Variant = shop_cfg.get("real_money_items", [])
	var result: Array[Dictionary] = []
	if raw_arr is Array:
		for entry in (raw_arr as Array):
			if entry is Dictionary:
				result.append((entry as Dictionary).duplicate(true))
	return result


func get_shop_gem_packs() -> Array[Dictionary]:
	var shop_cfg: Dictionary = get_shop_config()
	var raw_arr: Variant = shop_cfg.get("gem_packs", [])
	var result: Array[Dictionary] = []
	if raw_arr is Array:
		for entry in (raw_arr as Array):
			if entry is Dictionary:
				result.append((entry as Dictionary).duplicate(true))
	return result


func get_shop_gem_utilities() -> Array[Dictionary]:
	var shop_cfg: Dictionary = get_shop_config()
	var raw_arr: Variant = shop_cfg.get("gem_utilities", [])
	var result: Array[Dictionary] = []
	if raw_arr is Array:
		for entry in (raw_arr as Array):
			if entry is Dictionary:
				result.append((entry as Dictionary).duplicate(true))
	return result


func get_shop_item_by_id(item_id: String) -> Dictionary:
	for entry in get_shop_real_money_items():
		if str(entry.get("id", "")) == item_id:
			return entry
	for entry in get_shop_gem_packs():
		if str(entry.get("id", "")) == item_id:
			return entry
	for entry in get_shop_gem_utilities():
		if str(entry.get("id", "")) == item_id:
			return entry
	return {}


# --- Patch B: Cash Sinks, Safe, Arena, Social & Endgame, Daily Quests ---

func get_safe_deposit_fee_pct() -> float:
	return clampf(float(get_constant("safe_deposit_fee_pct", 0.05)), 0.0, 0.5)


func get_arena_daily_tickets() -> int:
	var stamina_cfg: Dictionary = get_stamina_config()
	return maxi(int(stamina_cfg.get("arena_daily_tickets", 5)), 1)


func get_cash_sinks_config() -> Dictionary:
	var cfg_var: Variant = _config.get("cash_sinks", {})
	if cfg_var is Dictionary:
		return (cfg_var as Dictionary).duplicate(true)
	return {}


func get_stat_training_config() -> Dictionary:
	var cs: Dictionary = get_cash_sinks_config()
	var st: Variant = cs.get("stat_training", {})
	if st is Dictionary and not (st as Dictionary).is_empty():
		return (st as Dictionary).duplicate(true)
	return {"base_cost": 100, "cost_multiplier": 1.4, "stat_gain_per_level": 1}


func get_corner_shop_buffs() -> Array[Dictionary]:
	var cs: Dictionary = get_cash_sinks_config()
	var raw_arr: Variant = cs.get("corner_shop_buffs", [])
	var result: Array[Dictionary] = []
	if raw_arr is Array:
		for entry in (raw_arr as Array):
			if entry is Dictionary:
				result.append((entry as Dictionary).duplicate(true))
	return result


func get_corner_shop_buff_data(buff_id: String) -> Dictionary:
	for entry in get_corner_shop_buffs():
		if str(entry.get("id", "")) == buff_id:
			return entry
	return {}


func get_turf_businesses() -> Array[Dictionary]:
	var cs: Dictionary = get_cash_sinks_config()
	var raw_arr: Variant = cs.get("turf_businesses", [])
	var result: Array[Dictionary] = []
	if raw_arr is Array:
		for entry in (raw_arr as Array):
			if entry is Dictionary:
				result.append((entry as Dictionary).duplicate(true))
	return result


func get_turf_business_data(biz_id: String) -> Dictionary:
	for entry in get_turf_businesses():
		if str(entry.get("id", "")) == biz_id:
			return entry
	return {}


func get_social_and_endgame_config() -> Dictionary:
	var cfg_var: Variant = _config.get("social_and_endgame", {})
	if cfg_var is Dictionary:
		return (cfg_var as Dictionary).duplicate(true)
	return {}


func get_province_landmarks() -> Array[String]:
	var se: Dictionary = get_social_and_endgame_config()
	var raw_arr: Variant = se.get("province_landmarks", ["ตลาดกลาง", "สถานีรถไฟ", "ท่าเรือ"])
	var result: Array[String] = []
	if raw_arr is Array:
		for entry in (raw_arr as Array):
			var name_str: String = str(entry).strip_edges()
			if not name_str.is_empty():
				result.append(name_str)
	if result.is_empty():
		return ["ตลาดกลาง", "สถานีรถไฟ", "ท่าเรือ"]
	return result


func get_daily_chat_reward_config() -> Dictionary:
	var se: Dictionary = get_social_and_endgame_config()
	var cfg_var: Variant = se.get("daily_chat_reward", {})
	if cfg_var is Dictionary and not (cfg_var as Dictionary).is_empty():
		return (cfg_var as Dictionary).duplicate(true)
	return {"exp_buff_pct": 0.1, "duration_sec": 3600}


func get_daily_share_reward_config() -> Dictionary:
	var se: Dictionary = get_social_and_endgame_config()
	var cfg_var: Variant = se.get("daily_share_reward", {})
	if cfg_var is Dictionary and not (cfg_var as Dictionary).is_empty():
		return (cfg_var as Dictionary).duplicate(true)
	return {"oliang_refill": 1, "gems": 20, "limit_per_day": 1}


func get_daily_quests_config() -> Array[Dictionary]:
	var se: Dictionary = get_social_and_endgame_config()
	var raw_arr: Variant = se.get("daily_quests", [])
	var result: Array[Dictionary] = []
	if raw_arr is Array:
		for entry in (raw_arr as Array):
			if entry is Dictionary:
				result.append((entry as Dictionary).duplicate(true))
	return result


func get_daily_quest_chests_config() -> Array[Dictionary]:
	var se: Dictionary = get_social_and_endgame_config()
	var raw_arr: Variant = se.get("daily_quest_chests", [])
	var result: Array[Dictionary] = []
	if raw_arr is Array:
		for entry in (raw_arr as Array):
			if entry is Dictionary:
				result.append((entry as Dictionary).duplicate(true))
	return result


# --- Patch C: Appearance (10 faces / 20 hairs), Idle Combat, Combat Moves ---

func get_appearance_config() -> Dictionary:
	var cfg_var: Variant = _config.get("appearance", {})
	if cfg_var is Dictionary:
		return (cfg_var as Dictionary).duplicate(true)
	return {}


func get_face_bases() -> Array[Dictionary]:
	var app: Dictionary = get_appearance_config()
	var raw_arr: Variant = app.get("face_bases", [])
	var result: Array[Dictionary] = []
	if raw_arr is Array:
		for entry in (raw_arr as Array):
			if entry is Dictionary:
				result.append((entry as Dictionary).duplicate(true))
	return result


func get_hair_bases() -> Array[Dictionary]:
	var app: Dictionary = get_appearance_config()
	var raw_arr: Variant = app.get("hair_bases", [])
	var result: Array[Dictionary] = []
	if raw_arr is Array:
		for entry in (raw_arr as Array):
			if entry is Dictionary:
				result.append((entry as Dictionary).duplicate(true))
	return result


func get_idle_combat_config() -> Dictionary:
	var cfg_var: Variant = _config.get("idle_combat", {})
	if cfg_var is Dictionary:
		return (cfg_var as Dictionary).duplicate(true)
	return {}


func get_idle_enemies() -> Array[Dictionary]:
	var ic: Dictionary = get_idle_combat_config()
	var raw_arr: Variant = ic.get("enemies", [])
	var result: Array[Dictionary] = []
	if raw_arr is Array:
		for entry in (raw_arr as Array):
			if entry is Dictionary:
				result.append((entry as Dictionary).duplicate(true))
	return result


func get_stage_bosses() -> Array[Dictionary]:
	var ic: Dictionary = get_idle_combat_config()
	var raw_arr: Variant = ic.get("stage_bosses", [])
	var result: Array[Dictionary] = []
	if raw_arr is Array:
		for entry in (raw_arr as Array):
			if entry is Dictionary:
				result.append((entry as Dictionary).duplicate(true))
	return result


func get_wave9_rival_config() -> Dictionary:
	var ic: Dictionary = get_idle_combat_config()
	var cfg_var: Variant = ic.get("wave9_rival", {})
	if cfg_var is Dictionary and not (cfg_var as Dictionary).is_empty():
		return (cfg_var as Dictionary).duplicate(true)
	return {
		"base_scale_range": [0.80, 0.90],
		"gear_handicap": {"C": 1.0, "B": 1.0, "A": 0.92, "S": 0.85, "LEGEND": 0.75, "MYTHIC": 0.65},
		"hard_cap_mult": 0.95,
		"retry_cap_mult": 0.85,
		"reroll_cd_sec": 30,
	}


func get_combat_moves_config() -> Dictionary:
	var cfg_var: Variant = _config.get("combat_moves", {})
	if cfg_var is Dictionary:
		return (cfg_var as Dictionary).duplicate(true)
	return {}


func get_combat_moves() -> Array[Dictionary]:
	var cm: Dictionary = get_combat_moves_config()
	var raw_arr: Variant = cm.get("moves", [])
	var result: Array[Dictionary] = []
	if raw_arr is Array:
		for entry in (raw_arr as Array):
			if entry is Dictionary:
				result.append((entry as Dictionary).duplicate(true))
	return result


func get_combat_move_data(move_id: String) -> Dictionary:
	for entry in get_combat_moves():
		if str(entry.get("id", "")) == move_id:
			return entry
	return {}


func get_combat_move_slot_unlock_tiers() -> Array[int]:
	var cm: Dictionary = get_combat_moves_config()
	var raw_arr: Variant = cm.get("slot_unlock_tiers", [1, 2, 3])
	var result: Array[int] = []
	if raw_arr is Array:
		for entry in (raw_arr as Array):
			result.append(int(entry))
	if result.is_empty():
		return [1, 2, 3]
	return result


# --- Patch E: Swarm, Stage-filtered 11 Thai Street Animals, Scaling Rewards & Stat EXP ---

func get_idle_animal_enemies() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for e in get_idle_enemies():
		if str(e.get("group", "")) == "animal":
			result.append(e)
	return result


func get_idle_enemies_for_stage(stage_num: int) -> Array[Dictionary]:
	var st: int = maxi(stage_num, 1)
	var result: Array[Dictionary] = []
	for e in get_idle_enemies():
		if int(e.get("min_stage", 1)) <= st:
			result.append(e)
	if result.is_empty():
		return get_idle_enemies()
	return result


func get_swarm_config() -> Dictionary:
	var ic: Dictionary = get_idle_combat_config()
	var sw: Variant = ic.get("swarm", {})
	if sw is Dictionary and not (sw as Dictionary).is_empty():
		return (sw as Dictionary).duplicate(true)
	return {
		"spawn_interval_sec": 3.5,
		"max_active_enemies": 4,
		"quota_min": 3,
		"quota_max": 5,
	}


func get_reward_scaling_config() -> Dictionary:
	var ic: Dictionary = get_idle_combat_config()
	var rs: Variant = ic.get("reward_scaling", {})
	if rs is Dictionary and not (rs as Dictionary).is_empty():
		return (rs as Dictionary).duplicate(true)
	return {
		"exp_base": 18.0,
		"exp_stage_mult": 1.22,
		"exp_wave_step": 0.08,
		"cash_base": 25.0,
		"cash_stage_mult": 1.27,
		"cash_wave_step": 0.10,
		"wave9_exp_mult": 2.5,
		"wave9_cash_mult": 2.0,
		"wave10_exp_mult": 5.0,
		"wave10_cash_mult": 4.0,
	}


func compute_enemy_exp_reward(stage_num: int, wave_num: int) -> int:
	var st: int = maxi(stage_num, 1)
	var wv: int = clampi(wave_num, 1, 10)
	var rs: Dictionary = get_reward_scaling_config()
	var base_exp: float = float(rs.get("exp_base", 18.0)) * pow(float(rs.get("exp_stage_mult", 1.22)), float(st - 1)) * (1.0 + float(rs.get("exp_wave_step", 0.08)) * float(wv - 1))
	if wv == 9:
		return maxi(int(round(base_exp * float(rs.get("wave9_exp_mult", 2.5)))), 1)
	elif wv == 10:
		return maxi(int(round(base_exp * float(rs.get("wave10_exp_mult", 5.0)))), 1)
	return maxi(int(round(base_exp)), 1)


func compute_enemy_cash_reward(stage_num: int, wave_num: int) -> int:
	var st: int = maxi(stage_num, 1)
	var wv: int = clampi(wave_num, 1, 10)
	var rs: Dictionary = get_reward_scaling_config()
	var base_cash: float = float(rs.get("cash_base", 25.0)) * pow(float(rs.get("cash_stage_mult", 1.27)), float(st - 1)) * (1.0 + float(rs.get("cash_wave_step", 0.10)) * float(wv - 1))
	if wv == 9:
		return maxi(int(round(base_cash * float(rs.get("wave9_cash_mult", 2.0)))), 1)
	elif wv == 10:
		return maxi(int(round(base_cash * float(rs.get("wave10_cash_mult", 4.0)))), 1)
	return maxi(int(round(base_cash)), 1)


func get_stat_exp_to_next(stat_level: int) -> int:
	var lv: int = maxi(stat_level, 1)
	return maxi(int(round(60.0 * pow(float(lv), 1.25))), 1)


# --- Patch F: 5-Member Gang Crew & Lv.10 / 25 / 50 x2 Milestones ---

func get_gang_crew_config() -> Dictionary:
	var raw: Variant = _config.get("gang_crew", {})
	if raw is Dictionary and not (raw as Dictionary).is_empty():
		return (raw as Dictionary).duplicate(true)
	return {
		"milestones": [10, 25, 50],
		"milestone_mult": 2,
		"respec_gem_cost": 20,
		"respec_refund_pct": 0.80,
		"upgrade_formula": {"cost_multiplier": 1.26, "breakthrough_cost_mult": 3.0},
		"members": [],
	}


func get_gang_crew_members() -> Array[Dictionary]:
	var cfg: Dictionary = get_gang_crew_config()
	var raw_arr: Variant = cfg.get("members", [])
	var result: Array[Dictionary] = []
	if raw_arr is Array:
		for entry in (raw_arr as Array):
			if entry is Dictionary:
				result.append((entry as Dictionary).duplicate(true))
	return result


func get_gang_crew_member(crew_id: String) -> Dictionary:
	var clean_id: String = crew_id.strip_edges()
	for m in get_gang_crew_members():
		if str(m.get("id", "")) == clean_id:
			return m
	return {}


func get_milestone_levels() -> Array[int]:
	var cfg: Dictionary = get_gang_crew_config()
	var raw_arr: Variant = cfg.get("milestones", [10, 25, 50])
	var result: Array[int] = []
	if raw_arr is Array:
		for v in (raw_arr as Array):
			result.append(int(v))
	if result.is_empty():
		return [10, 25, 50]
	return result


func compute_milestone_multiplier(level: int) -> int:
	var lv: int = maxi(level, 0)
	var mult: int = 1
	for threshold in get_milestone_levels():
		if lv >= threshold:
			mult *= 2
	return mult


func get_next_milestone_level(level: int) -> int:
	for threshold in get_milestone_levels():
		if level < threshold:
			return threshold
	return 0


# --- Patch G: Deep Item Economy (Star Merge, Enhance/Break/Repair, Stage Steal Shards, Single-Part Reroll, Black Market) ---

const ALL_SHARD_TIERS: Array[String] = ["C", "B", "A", "S", "LEGEND", "MYTHIC"]


func get_all_shard_tiers() -> Array[String]:
	return ALL_SHARD_TIERS.duplicate()


func get_star_merge_config() -> Dictionary:
	var eq: Dictionary = _config.get("equipment", {})
	var sm: Variant = eq.get("star_merge", {})
	if sm is Dictionary and not (sm as Dictionary).is_empty():
		return (sm as Dictionary).duplicate(true)
	return {
		"max_star": 5,
		"copies_required": 2,
		"cash_fee_by_target_star": {"2": 1500, "3": 6000, "4": 25000, "5": 100000},
		"auras": {
			"1": {"star": 1, "name_th": "1★ ธรรมดา", "stat_bonus_pct": 0.0, "color": "#9CA3AF", "has_aura": false, "spark_particles": false, "pulsing_glow": false, "radiant_rainbow": false},
			"2": {"star": 2, "name_th": "2★ ออร่ามรกต", "stat_bonus_pct": 0.45, "color": "#22C55E", "has_aura": true, "spark_particles": false, "pulsing_glow": false, "radiant_rainbow": false},
			"3": {"star": 3, "name_th": "3★ สายฟ้าคราม", "stat_bonus_pct": 1.10, "color": "#38BDF8", "has_aura": true, "spark_particles": true, "pulsing_glow": false, "radiant_rainbow": false},
			"4": {"star": 4, "name_th": "4★ ม่วงนักเลง", "stat_bonus_pct": 2.00, "color": "#A855F7", "has_aura": true, "spark_particles": true, "pulsing_glow": true, "radiant_rainbow": false},
			"5": {"star": 5, "name_th": "5★ ออร่าจักรพรรดิ", "stat_bonus_pct": 3.50, "double_passive": true, "color": "#FACC15", "has_aura": true, "spark_particles": true, "pulsing_glow": true, "radiant_rainbow": true},
		},
	}


func get_star_aura_info(star_level: int) -> Dictionary:
	var clamped: int = clampi(star_level, 1, 5)
	var cfg: Dictionary = get_star_merge_config()
	var auras_var: Variant = cfg.get("auras", {})
	var key: String = str(clamped)
	if auras_var is Dictionary and (auras_var as Dictionary).has(key) and (auras_var as Dictionary)[key] is Dictionary:
		return ((auras_var as Dictionary)[key] as Dictionary).duplicate(true)
	return {"star": clamped, "name_th": "%d★" % clamped, "stat_bonus_pct": 0.0, "color": "#9CA3AF", "has_aura": false, "spark_particles": false, "pulsing_glow": false, "radiant_rainbow": false}


func get_star_aura_color(star_level: int) -> Color:
	var info: Dictionary = get_star_aura_info(star_level)
	return Color(str(info.get("color", "#9CA3AF")))


func get_star_stat_bonus_pct(star_level: int) -> float:
	var info: Dictionary = get_star_aura_info(star_level)
	return maxf(float(info.get("stat_bonus_pct", 0.0)), 0.0)


func get_star_merge_cash_fee(target_star: int, rarity: String = "C") -> int:
	var cfg: Dictionary = get_star_merge_config()
	var fees_var: Variant = cfg.get("cash_fee_by_target_star", {})
	var base_fee: int = 1500
	if fees_var is Dictionary:
		base_fee = int((fees_var as Dictionary).get(str(clampi(target_star, 2, 5)), 1500))
	var enh_cfg: Dictionary = get_enhancement_config()
	var r_mults: Variant = enh_cfg.get("rarity_cash_mult", {})
	var r_mult: float = 1.0
	var r_key: String = rarity.strip_edges().to_upper()
	if r_mults is Dictionary and (r_mults as Dictionary).has(r_key):
		r_mult = float((r_mults as Dictionary)[r_key])
	return maxi(int(round(float(base_fee) * r_mult)), 100)


func get_enhancement_config() -> Dictionary:
	var eq: Dictionary = _config.get("equipment", {})
	var enh: Variant = eq.get("enhancement", {})
	if enh is Dictionary and not (enh as Dictionary).is_empty():
		return (enh as Dictionary).duplicate(true)
	return {
		"max_enhance": 10,
		"stat_bonus_per_level": 0.22,
		"break_min_target_level": 6,
		"broadcast_levels": [7, 10],
		"success_rates": {"1": 1.0, "2": 1.0, "3": 1.0, "4": 0.75, "5": 0.6, "6": 0.45, "7": 0.35, "8": 0.25, "9": 0.15, "10": 0.1},
		"base_cash_by_target_level": {"1": 135, "2": 270, "3": 540, "4": 1125, "5": 2250, "6": 4500, "7": 9000, "8": 18000, "9": 36000, "10": 67500},
		"rarity_cash_mult": {"C": 1.0, "B": 1.5, "A": 2.5, "S": 4.0, "LEGEND": 7.0, "MYTHIC": 12.0},
		"shards_by_target_level": {"1": 1, "2": 1, "3": 2, "4": 2, "5": 3, "6": 4, "7": 5, "8": 6, "9": 8, "10": 10},
		"milestone_perks": {
			"5": {"crit_dmg_bonus": 0.15, "label_th": "+5 ปลดล็อก: +15% Crit DMG"},
			"10": {"boss_dmg_bonus": 0.25, "label_th": "+10 ปลดล็อก: +25% Boss DMG"},
		},
		"break_by_rarity": {
			"C": {"duration_sec": 3600, "repair_gems": 10},
			"B": {"duration_sec": 7200, "repair_gems": 20},
			"A": {"duration_sec": 14400, "repair_gems": 35},
			"S": {"duration_sec": 28800, "repair_gems": 60},
			"LEGEND": {"duration_sec": 57600, "repair_gems": 100},
			"MYTHIC": {"duration_sec": 86400, "repair_gems": 150},
		},
	}


func get_enhance_milestone_perks(enhance_level: int) -> Dictionary:
	var lv: int = clampi(enhance_level, 0, 10)
	var crit_dmg_bonus: float = 0.15 if lv >= 5 else 0.0
	var boss_dmg_bonus: float = 0.25 if lv >= 10 else 0.0
	return {
		"crit_dmg_bonus": crit_dmg_bonus,
		"boss_dmg_bonus": boss_dmg_bonus,
	}


func get_effective_passive_value(ptype: String, raw_val: Variant, star_lv: int) -> Variant:
	if star_lv < 5:
		return raw_val
	if raw_val is bool:
		return raw_val
	var fval: float = float(raw_val)
	if fval <= 0.0:
		return raw_val
	match ptype:
		"move_gauge_mult", "crit_dmg_mult", "piercing_wave", "flirt_mult":
			# Multiplier > 1.0: double the bonus above 1.0
			return 1.0 + maxf(fval - 1.0, 0.0) * 2.0
		"aoe_every_n_hits":
			return maxi(int(floor(fval * 0.5)), 1)
		"bounce_hit", "rapid_barrage_zoom", "bodyguards":
			return maxi(int(round(fval * 2.0)), 1)
		_:
			return fval * 2.0


func get_enhance_success_rate(target_level: int) -> float:
	var cfg: Dictionary = get_enhancement_config()
	var rates_var: Variant = cfg.get("success_rates", {})
	var key: String = str(clampi(target_level, 1, 10))
	if rates_var is Dictionary and (rates_var as Dictionary).has(key):
		return clampf(float((rates_var as Dictionary)[key]), 0.0, 1.0)
	return 0.1


func get_enhance_cost(rarity: String, target_level: int) -> Dictionary:
	var cfg: Dictionary = get_enhancement_config()
	var lv: int = clampi(target_level, 1, int(cfg.get("max_enhance", 10)))
	var r_key: String = rarity.strip_edges().to_upper()
	if not ALL_SHARD_TIERS.has(r_key):
		r_key = "C"
	var cash_map: Variant = cfg.get("base_cash_by_target_level", {})
	var mult_map: Variant = cfg.get("rarity_cash_mult", {})
	var shard_map: Variant = cfg.get("shards_by_target_level", {})
	var base_cash: float = float((cash_map as Dictionary).get(str(lv), 135)) if cash_map is Dictionary else 135.0
	var r_mult: float = float((mult_map as Dictionary).get(r_key, 1.0)) if mult_map is Dictionary else 1.0
	var shards_req: int = int((shard_map as Dictionary).get(str(lv), 1)) if shard_map is Dictionary else 1
	var stones_req: int = maxi(shards_req, 1)
	return {
		"target_level": lv,
		"cash_cost": maxi(int(round(base_cash * r_mult)), 50),
		"stone_grade": r_key,
		"stones_cost": stones_req,
		"shard_type": r_key,
		"shards_cost": stones_req,
		"success_rate": get_enhance_success_rate(lv),
		"can_break": lv >= int(cfg.get("break_min_target_level", 6)),
	}


func get_break_repair_info(rarity: String) -> Dictionary:
	var cfg: Dictionary = get_enhancement_config()
	var br_map: Variant = cfg.get("break_by_rarity", {})
	var r_key: String = rarity.strip_edges().to_upper()
	if br_map is Dictionary and (br_map as Dictionary).has(r_key) and (br_map as Dictionary)[r_key] is Dictionary:
		return ((br_map as Dictionary)[r_key] as Dictionary).duplicate(true)
	return {"duration_sec": 3600, "repair_gems": 10}


func compute_equipment_stat_multiplier(star_level: int, enhance_level: int) -> float:
	var star_bonus: float = get_star_stat_bonus_pct(star_level)
	var enh_cfg: Dictionary = get_enhancement_config()
	var enh_per: float = float(enh_cfg.get("stat_bonus_per_level", 0.22))
	var enh_bonus: float = float(clampi(enhance_level, 0, int(enh_cfg.get("max_enhance", 10)))) * enh_per
	return (1.0 + star_bonus) * (1.0 + enh_bonus)


func compute_equipment_effective_stats(item_dict: Dictionary) -> Dictionary:
	var base_mods: Variant = item_dict.get("stats", item_dict.get("mod", {}))
	if not (base_mods is Dictionary):
		return {}
	var star_lv: int = clampi(int(item_dict.get("star", 1)), 1, 5)
	var enh_lv: int = clampi(int(item_dict.get("enhance", 0)), 0, 10)
	var mult: float = compute_equipment_stat_multiplier(star_lv, enh_lv)
	var out: Dictionary = {}
	for k in (base_mods as Dictionary).keys():
		var raw_k: String = str(k)
		var ks: String = "DEF" if raw_k == "CHA" else raw_k
		var base_val: float = float((base_mods as Dictionary)[k])
		if ks.ends_with("_pct"):
			out[ks] = float(out.get(ks, 0.0)) + base_val * mult
		else:
			var scaled_i: int = maxi(int(round(base_val * mult)), 1) if base_val > 0.0 else 0
			out[ks] = int(out.get(ks, 0)) + scaled_i
	return out


func get_steal_stage_brackets() -> Array[Dictionary]:
	var raw: Variant = get_constant("steal_stage_brackets", [])
	var result: Array[Dictionary] = []
	if raw is Array:
		for entry in (raw as Array):
			if entry is Dictionary:
				result.append((entry as Dictionary).duplicate(true))
	if result.is_empty():
		return [
			{"min_stage": 1, "max_stage": 10, "label": "Stage 1-10", "primary_shard": "C", "shard_weights": {"C": 1.0}, "full_item_rate": 0.025, "full_item_weights": {"C": 0.7, "B": 0.3}},
			{"min_stage": 11, "max_stage": 20, "label": "Stage 11-20", "primary_shard": "B", "shard_weights": {"C": 0.45, "B": 0.55}, "full_item_rate": 0.03, "full_item_weights": {"B": 0.7, "A": 0.3}},
			{"min_stage": 21, "max_stage": 30, "label": "Stage 21-30", "primary_shard": "A", "shard_weights": {"B": 0.45, "A": 0.55}, "full_item_rate": 0.035, "full_item_weights": {"A": 0.72, "S": 0.28}},
			{"min_stage": 31, "max_stage": 45, "label": "Stage 31-45", "primary_shard": "S", "shard_weights": {"A": 0.45, "S": 0.55}, "full_item_rate": 0.04, "full_item_weights": {"S": 0.78, "LEGEND": 0.22}},
			{"min_stage": 46, "max_stage": 9999, "label": "Stage 46+", "primary_shard": "LEGEND", "shard_weights": {"S": 0.52, "LEGEND": 0.42, "MYTHIC": 0.06}, "full_item_rate": 0.05, "full_item_weights": {"S": 0.55, "LEGEND": 0.35, "MYTHIC": 0.10}},
		]
	return result


func get_steal_stage_bracket(stage_num: int) -> Dictionary:
	var st: int = maxi(stage_num, 1)
	var brackets: Array[Dictionary] = get_steal_stage_brackets()
	for br in brackets:
		var min_s: int = int(br.get("min_stage", 1))
		var max_s: int = int(br.get("max_stage", 9999))
		if st >= min_s and st <= max_s:
			return br
	return brackets[brackets.size() - 1]


func get_single_part_reroll_config() -> Dictionary:
	var bp: Dictionary = _config.get("body_parts", {})
	var sp: Variant = bp.get("single_part_reroll", {})
	if sp is Dictionary and not (sp as Dictionary).is_empty():
		return (sp as Dictionary).duplicate(true)
	return {
		"cash_base_cost": 1000,
		"cash_cost_mult": 1.6,
		"cash_rarity_weights": {"C": 0.5, "B": 0.32, "A": 0.165, "S": 0.015},
		"gem_cost": 15,
		"gem_rarity_weights": {"C": 0.25, "B": 0.3, "A": 0.27, "S": 0.14, "LEGEND": 0.04},
	}


func get_black_market_config() -> Dictionary:
	var bm: Variant = _config.get("black_market", {})
	if bm is Dictionary and not (bm as Dictionary).is_empty():
		return (bm as Dictionary).duplicate(true)
	return {
		"title_th": "ตลาดมืด 2499",
		"currency": "gems",
		"closed_loop": true,
		"allow_real_money_cashout": false,
		"unlock_tier": 2,
		"unlock_level": 10,
		"tax_pct": 0.1,
		"price_bands_by_rarity": {
			"C": {"min_gems": 10, "max_gems": 50},
			"B": {"min_gems": 25, "max_gems": 150},
			"A": {"min_gems": 60, "max_gems": 400},
			"S": {"min_gems": 150, "max_gems": 1200},
			"LEGEND": {"min_gems": 400, "max_gems": 3500},
			"MYTHIC": {"min_gems": 1000, "max_gems": 10000},
		},
		"mock_listings": [],
	}


func get_black_market_price_band(rarity: String) -> Dictionary:
	var bm: Dictionary = get_black_market_config()
	var bands_var: Variant = bm.get("price_bands_by_rarity", {})
	var r_key: String = rarity.strip_edges().to_upper()
	if bands_var is Dictionary and (bands_var as Dictionary).has(r_key) and (bands_var as Dictionary)[r_key] is Dictionary:
		return ((bands_var as Dictionary)[r_key] as Dictionary).duplicate(true)
	return {"min_gems": 10, "max_gems": 50}


# --- Commercial Update: Item-Specific Shards, Drop Stage Info & 2499 Item Lore ---

const ITEM_SHARD_REQUIRED_BY_RARITY: Dictionary = {
	"C": 10,
	"B": 15,
	"A": 20,
	"S": 30,
	"LEGEND": 50,
	"MYTHIC": 100,
}


func get_item_shard_required_count(rarity: String) -> int:
	var key: String = rarity.strip_edges().to_upper()
	return int(ITEM_SHARD_REQUIRED_BY_RARITY.get(key, 10))


func get_item_drop_stage_label(rarity: String) -> String:
	match rarity.strip_edges().to_upper():
		"C":
			return "Stage 1–20 (ล้วงกระเป๋าในซอย)"
		"B":
			return "Stage 11–30 (ล้วงกระเป๋าในซอย)"
		"A":
			return "Stage 21–45 (ล้วงกระเป๋าในซอย)"
		"S":
			return "Stage 31+ (ล้วงกระเป๋า / ปราบบอส)"
		"LEGEND":
			return "Stage 46+ (ล้วงกระเป๋าระดับสูง)"
		"MYTHIC":
			return "Stage 46+ (ล้วงกระเป๋าจังหวะทอง)"
		_:
			return "Stage 1+ (ล้วงกระเป๋าในซอย)"


func pick_random_catalog_item_for_rarity(rarity: String) -> Dictionary:
	var r_key: String = rarity.strip_edges().to_upper()
	var pool: Array[Dictionary] = []
	for item_def in get_equipment_catalog():
		if str(item_def.get("rarity", "C")).strip_edges().to_upper() == r_key:
			pool.append(item_def)
	if not pool.is_empty():
		return pool[randi() % pool.size()].duplicate(true)
	var all_items: Array[Dictionary] = get_equipment_catalog()
	if not all_items.is_empty():
		return all_items[randi() % all_items.size()].duplicate(true)
	return {}


func get_item_lore_th(item_id: String) -> String:
	var def: Dictionary = get_equipment_catalog_item(item_id)
	if def.is_empty():
		return "ของดีในตำนานพระนคร พ.ศ. 2499 ที่นักเลงทุกซอยต้องมีติดตัว!"
	var existing_lore: String = str(def.get("lore_th", "")).strip_edges()
	if not existing_lore.is_empty():
		return existing_lore
	var name_th: String = str(def.get("name_th", item_id))
	var cat: String = normalize_equipment_category(str(def.get("category", "weapon")))
	var rar: String = str(def.get("rarity", "C")).to_upper()
	var prefix: String = ""
	match rar:
		"MYTHIC":
			prefix = "ตำนานลับแห่ง พ.ศ. 2499! แค่ชักออกมาโชว์กลางสภากาแฟ กุ๊ยทั้งตลาดก็เงียบกริบ — "
		"LEGEND":
			prefix = "ของแรร์ระดับเจ้าพ่อคุมเมือง! ลือกันว่ามีไม่กี่ชิ้นในพระนคร — "
		"S":
			prefix = "ของเด็ดเกรด S ประจำถิ่น! รุ่นพี่ซอยข้างๆ ยังต้องเหลียวหลังมอง — "
		"A":
			prefix = "ของเกรด A ตัวตึงปากซอย พกแล้วเดินกร่างได้เต็มซอย — "
		"B":
			prefix = "อาวุธคู่ใจขาโจ๋รุ่นใหม่ ผ่านศึกหลังโรงหนังเฉลิมกรุงมาโชกโชน — "
		_:
			prefix = "ของบ้านๆ ประจำซอย 2499 แต่ใช้งานจริงโคตรคุ้มเกินราคา — "
	match cat:
		"amulet":
			return "%s'%s' ขึ้นหิ้งบูชาแล้วอุ่นใจ เหนียวแน่นแคล้วคลาดทั่วพระนคร!" % [prefix, name_th]
		"drip":
			return "%s'%s' แต่งแล้วหล่อเฟี้ยวสาวกรี๊ด เดินเข้าซอยทีไรคนต้องหลีกทาง!" % [prefix, name_th]
		"flex":
			return "%s'%s' พกมาขิงทีไร ขาใหญ่ซอยอื่นถึงกับต้องรีบควักกระเป๋าขอซื้อตัว!" % [prefix, name_th]
		_:
			return "%s'%s' หวดทีไรเสียงดังสะเทือนตั้งแต่ปากซอยยันท้ายคลอง!" % [prefix, name_th]


func get_stat_base_max() -> int:
	return maxi(int(get_constant("stat_base_max", 99)), 1)


func get_stat_points_per_level(level: int = 1) -> int:
	var lv: int = maxi(level, 1)
	var tiers_v: Variant = get_constant("stat_points_level_tiers", [])
	if tiers_v is Array and not (tiers_v as Array).is_empty():
		for entry_v in (tiers_v as Array):
			if entry_v is Dictionary:
				var e: Dictionary = entry_v as Dictionary
				var mn: int = int(e.get("min_lv", 1))
				var mx: int = int(e.get("max_lv", 9999))
				if lv >= mn and lv <= mx:
					return maxi(int(e.get("points", 5)), 1)
	if lv >= 51:
		return 12
	if lv >= 21:
		return 8
	return maxi(int(get_constant("stat_points_per_level", 5)), 1)


func get_stat_point_cost_for_base(current_base: int) -> int:
	var max_b: int = get_stat_base_max()
	if current_base >= max_b:
		return 0
	var b: int = maxi(current_base, 1)
	var curve_v: Variant = get_constant("stat_point_cost_curve", [])
	if curve_v is Array and not (curve_v as Array).is_empty():
		for entry_v in (curve_v as Array):
			if entry_v is Dictionary:
				var e: Dictionary = entry_v as Dictionary
				if b >= int(e.get("min_base", 1)) and b <= int(e.get("max_base", max_b)):
					return maxi(int(e.get("cost", 1)), 1)
	if b <= 15:
		return 1
	if b <= 30:
		return 2
	if b <= 45:
		return 3
	if b <= 60:
		return 4
	if b <= 75:
		return 6
	if b <= 90:
		return 8
	return 10


func get_stat_points_cost_for_steps(current_base: int, steps: int) -> Dictionary:
	var max_b: int = get_stat_base_max()
	var b: int = clampi(current_base, 1, max_b)
	var actual_steps: int = mini(maxi(steps, 0), max_b - b)
	var total_cost: int = 0
	for i in range(actual_steps):
		total_cost += get_stat_point_cost_for_base(b + i)
	return {
		"steps": actual_steps,
		"total_cost": total_cost,
		"target_base": b + actual_steps,
	}


func get_stat_points_reset_gems() -> int:
	return maxi(int(get_constant("stat_points_reset_gems", 30)), 1)


func get_tier_evo_stat_points_bonus(new_tier: int) -> int:
	var tbl_var: Variant = get_constant("stat_points_tier_bonus", {"2": 10, "3": 10, "4": 15, "5": 15, "6": 20})
	if tbl_var is Dictionary:
		var tbl: Dictionary = tbl_var as Dictionary
		if tbl.has(str(new_tier)):
			return maxi(int(tbl[str(new_tier)]), 0)
	if new_tier >= 6:
		return 20
	if new_tier >= 4:
		return 15
	return 10


func get_def_tank_config() -> Dictionary:
	return {
		"def_per_point": float(get_constant("def_flat_per_point", 4.0)),
		"hp_per_point": float(get_constant("def_hp_per_point", 28.0)),
		"def_dr_cap": clampf(float(get_constant("def_dr_cap", 0.65)), 0.0, 0.90),
		"dr_denom": maxf(float(get_constant("def_dr_denom", 180.0)), 1.0),
		"thorns_per_point": float(get_constant("def_thorns_per_point", 0.0015)),
		"thorns_cap": clampf(float(get_constant("def_thorns_cap", 0.18)), 0.0, 0.50),
	}


func get_aura_tank_config() -> Dictionary:
	return {
		"def_per_point": float(get_constant("def_flat_per_point", 4.0)),
		"def_dr_cap": clampf(float(get_constant("def_dr_cap", 0.65)), 0.0, 0.90),
		"dr_denom": maxf(float(get_constant("def_dr_denom", 180.0)), 1.0),
		"skill_dmg_per_point": float(get_constant("aura_skill_dmg_per_point", 0.025)),
		"skill_cdr_per_point": float(get_constant("aura_skill_cdr_per_point", 0.005)),
		"skill_cdr_cap": clampf(float(get_constant("aura_skill_cdr_cap", 0.45)), 0.0, 0.80),
		"gauge_per_point": float(get_constant("aura_gauge_per_point", 0.02)),
		"crew_merc_dmg_per_point": float(get_constant("aura_crew_merc_dmg_per_point", 0.008)),
		"hp_per_point": 0.0,
	}


func get_aspd_config() -> Dictionary:
	return {
		"base_aps": float(get_constant("aspd_base", 0.95)),
		"per_agi": float(get_constant("aspd_per_agi", 0.04)),
		"aspd_cap": float(get_constant("aspd_cap", 3.5)),
		"evade_per_agi": float(get_constant("agi_evade_per_pt", 0.007)),
		"excess_agi_evade_per_pt": float(get_constant("agi_evade_per_pt", 0.007)),
		"evade_cap": clampf(float(get_constant("evade_cap", 0.50)), 0.0, 0.75),
	}


func compute_stat_milestone_bonus_pct(level: int) -> float:
	var lv: int = maxi(level, 1)
	if lv >= 50:
		return 0.25
	if lv >= 25:
		return 0.15
	if lv >= 10:
		return 0.08
	return 0.0


func get_stage_difficulty_multipliers(stage_num: int) -> Dictionary:
	var st: int = maxi(stage_num, 1)
	var idle_cfg: Dictionary = _config.get("idle_combat", {}) as Dictionary
	var curve: Dictionary = idle_cfg.get("difficulty_curve", {}) as Dictionary
	var stages_map: Dictionary = curve.get("stages", {}) as Dictionary
	var key: String = str(st)
	if stages_map.has(key) and stages_map[key] is Dictionary:
		var entry: Dictionary = stages_map[key] as Dictionary
		return {
			"stage": st,
			"hp_mult": float(entry.get("hp_mult", 1.0)),
			"atk_mult": float(entry.get("atk_mult", 1.0)),
			"boss_hp_mult": float(entry.get("boss_hp_mult", 4.2)),
			"label": str(entry.get("label", "")),
		}
	# Stage 6+: Patch N fairer exponential curve pow(1.24, st - 1) / pow(1.17, st - 1)
	var hp_base: float = float(curve.get("post_stage5_hp_base", curve.get("post_stage6_hp_growth", 1.24)))
	var atk_base: float = float(curve.get("post_stage5_atk_base", curve.get("post_stage6_atk_growth", 1.17)))
	return {
		"stage": st,
		"hp_mult": pow(hp_base, float(st - 1)),
		"atk_mult": pow(atk_base, float(st - 1)),
		"boss_hp_mult": float(curve.get("post_stage6_boss_hp_mult", 5.2)),
		"label": "Stage %d เขตอิทธิพลสูง" % st,
	}


func get_feature_unlocks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var arr_v: Variant = _config.get("feature_unlocks", [])
	if arr_v is Array:
		for entry in (arr_v as Array):
			if entry is Dictionary:
				out.append((entry as Dictionary).duplicate(true))
	return out


func get_feature_unlock_by_id(feature_id: String) -> Dictionary:
	for u in get_feature_unlocks():
		if str(u.get("id", "")) == feature_id:
			return u
	return {}


# ==============================================================================
# Patch H Helpers: Ranged Weapons, Enhance Stones, Stage Districts, Daily Cash Shop
# ==============================================================================

func get_weapon_attack_range(item_id: String) -> String:
	var def: Dictionary = get_equipment_catalog_item(item_id)
	if def.is_empty():
		return "melee"
	var rng: String = str(def.get("attack_range", "")).strip_edges().to_lower()
	if rng == "ranged" or rng == "melee":
		return rng
	return "melee"


func get_enhance_stone_icon_path(grade: String) -> String:
	var g: String = grade.strip_edges().to_upper()
	match g:
		"C":
			return "res://assets/ui/stone_c.webp"
		"B":
			return "res://assets/ui/stone_b.webp"
		"A":
			return "res://assets/ui/stone_a.webp"
		"S":
			return "res://assets/ui/stone_s.webp"
		"LEGEND":
			return "res://assets/ui/stone_legend.webp"
		"MYTHIC":
			return "res://assets/ui/stone_mythic.webp"
		_:
			return "res://assets/ui/stone_c.webp"


func get_stage_district_info(stage_num: int) -> Dictionary:
	var st: int = maxi(stage_num, 1)
	var idle_cfg: Dictionary = _config.get("idle_combat", {}) as Dictionary
	var list_v: Variant = idle_cfg.get("stage_districts", [])
	if list_v is Array:
		for entry in (list_v as Array):
			if entry is Dictionary:
				var d: Dictionary = entry as Dictionary
				var min_s: int = int(d.get("min_stage", 1))
				var max_s: int = int(d.get("max_stage", 9999))
				if st >= min_s and st <= max_s:
					return d.duplicate(true)
	return {
		"min_stage": 1,
		"max_stage": 10,
		"id": "district_1_10",
		"name_th": "ซอยสภากาแฟ 2499",
		"bg_path": "res://assets/bg/soi_1956_bg.webp",
	}


func get_stage_background_path(stage_num: int) -> String:
	var info: Dictionary = get_stage_district_info(stage_num)
	return str(info.get("bg_path", "res://assets/bg/soi_1956_bg.webp"))


func get_daily_cash_shop_items() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var cs_v: Variant = _config.get("cash_sinks", {})
	if cs_v is Dictionary:
		var arr_v: Variant = (cs_v as Dictionary).get("daily_cash_shop", [])
		if arr_v is Array:
			for entry in (arr_v as Array):
				if entry is Dictionary:
					out.append((entry as Dictionary).duplicate(true))
	return out


func get_daily_cash_shop_item(item_id: String) -> Dictionary:
	for it in get_daily_cash_shop_items():
		if str(it.get("id", "")) == item_id:
			return it
	return {}


# ==============================================================================
# PATCH M.1: Tier-Gated Body Part Grade Caps & Stage-Specific Boss Loot Tables
# ==============================================================================

const BODY_PART_GRADE_ORDER: Array[String] = ["C", "B", "A", "S", "LEGEND", "MYTHIC"]


func get_body_part_grade_rank(grade: String) -> int:
	var g: String = grade.strip_edges().to_upper()
	var idx: int = BODY_PART_GRADE_ORDER.find(g)
	return idx if idx >= 0 else 0


func get_body_part_tier_cap_info(tier_num: int) -> Dictionary:
	var t: int = clampi(tier_num, 1, 6)
	var bp_cfg: Dictionary = _config.get("body_parts", {}) as Dictionary
	var caps_cfg: Dictionary = bp_cfg.get("tier_grade_caps", {}) as Dictionary
	var weights_cfg: Dictionary = bp_cfg.get("tier_rarity_weights", {}) as Dictionary

	var default_caps: Dictionary = {
		"1": "B",
		"2": "A",
		"3": "S",
		"4": "LEGEND",
		"5": "MYTHIC",
		"6": "MYTHIC",
	}
	var default_weights: Dictionary = {
		"1": {"C": 0.82, "B": 0.18},
		"2": {"C": 0.58, "B": 0.32, "A": 0.10},
		"3": {"C": 0.42, "B": 0.36, "A": 0.18, "S": 0.04},
		"4": {"C": 0.30, "B": 0.36, "A": 0.24, "S": 0.085, "LEGEND": 0.015},
		"5": {"C": 0.20, "B": 0.32, "A": 0.28, "S": 0.15, "LEGEND": 0.045, "MYTHIC": 0.005},
		"6": {"C": 0.20, "B": 0.32, "A": 0.28, "S": 0.15, "LEGEND": 0.045, "MYTHIC": 0.005},
	}

	var tkey: String = str(t)
	var max_grade: String = str(caps_cfg.get(tkey, default_caps.get(tkey, "B"))).strip_edges().to_upper()
	var w_var: Variant = weights_cfg.get(tkey, default_weights.get(tkey, {"C": 0.82, "B": 0.18}))
	var weights: Dictionary = (w_var as Dictionary).duplicate(true) if w_var is Dictionary else {"C": 0.82, "B": 0.18}

	var next_tier: int = 0
	var next_grade: String = ""
	for nt in range(t + 1, 7):
		var ng: String = str(caps_cfg.get(str(nt), default_caps.get(str(nt), "MYTHIC"))).strip_edges().to_upper()
		if get_body_part_grade_rank(ng) > get_body_part_grade_rank(max_grade):
			next_tier = nt
			next_grade = ng
			break

	var summary_th: String = "เพดานเกรดปัจจุบัน: [%s] • เลื่อนขั้น %d เพื่อปลดล็อก [%s]!" % [max_grade, next_tier, next_grade] if next_tier > 0 else "เพดานเกรดปัจจุบัน: [%s] (ปลดล็อกสูงสุดแล้ว!)" % max_grade
	return {
		"tier": t,
		"max_grade": max_grade,
		"max_rank": get_body_part_grade_rank(max_grade),
		"weights": weights,
		"next_unlock_tier": next_tier,
		"next_unlock_grade": next_grade,
		"summary_th": summary_th,
	}


func get_body_part_rarity_weights_for_tier(tier_num: int) -> Dictionary:
	var info: Dictionary = get_body_part_tier_cap_info(tier_num)
	return (info.get("weights", {"C": 0.82, "B": 0.18}) as Dictionary).duplicate(true)


func clamp_body_part_rarity_to_tier(rarity: String, tier_num: int) -> String:
	var info: Dictionary = get_body_part_tier_cap_info(tier_num)
	var max_g: String = str(info.get("max_grade", "B"))
	var max_rk: int = int(info.get("max_rank", 1))
	var r: String = rarity.strip_edges().to_upper()
	var rk: int = get_body_part_grade_rank(r)
	if rk > max_rk:
		return max_g
	return r if BODY_PART_GRADE_ORDER.has(r) else "C"


func get_all_stage_districts() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var idle_cfg: Dictionary = _config.get("idle_combat", {}) as Dictionary
	var list_v: Variant = idle_cfg.get("stage_districts", [])
	if list_v is Array:
		for entry in (list_v as Array):
			if entry is Dictionary:
				out.append((entry as Dictionary).duplicate(true))
	return out


func get_stage_district_signature_items(stage_num: int) -> Array[Dictionary]:
	var info: Dictionary = get_stage_district_info(stage_num)
	var ids_v: Variant = info.get("signature_item_ids", [])
	var out: Array[Dictionary] = []
	if ids_v is Array:
		for iid_v in (ids_v as Array):
			var it: Dictionary = get_equipment_catalog_item(str(iid_v))
			if not it.is_empty():
				out.append(it)
	return out


func roll_stage_boss_loot(stage_num: int, force_full_item: bool = false) -> Dictionary:
	var st: int = maxi(stage_num, 1)
	var info: Dictionary = get_stage_district_info(st)
	var sig_items: Array[Dictionary] = get_stage_district_signature_items(st)
	var shard_range_v: Variant = info.get("boss_shard_range", [1, 2])
	var sh_min: int = 1
	var sh_max: int = 2
	if shard_range_v is Array and (shard_range_v as Array).size() >= 2:
		sh_min = maxi(int((shard_range_v as Array)[0]), 1)
		sh_max = maxi(int((shard_range_v as Array)[1]), sh_min)
	var shard_count: int = randi_range(sh_min, sh_max)

	var shard_drops: Array[Dictionary] = []
	if not sig_items.is_empty():
		var picked_sh: Dictionary = sig_items[randi() % sig_items.size()]
		shard_drops.append({
			"item_id": str(picked_sh.get("id", "")),
			"item_name": str(picked_sh.get("name_th", picked_sh.get("name", ""))),
			"rarity": str(picked_sh.get("rarity", "C")).to_upper(),
			"icon_path": str(picked_sh.get("icon_path", "")),
			"amount": shard_count,
		})

	var stone_grade: String = str(info.get("enhance_stone_grade", "C")).strip_edges().to_upper()
	var bonus_stone_grade: String = str(info.get("enhance_stone_bonus_grade", "")).strip_edges().to_upper()
	if not bonus_stone_grade.is_empty() and randf() < 0.25:
		stone_grade = bonus_stone_grade
	var stone_amount: int = randi_range(1, 2)

	var full_rate: float = clampf(float(info.get("boss_full_item_rate", 0.03)), 0.02, 0.04)
	var full_item: Dictionary = {}
	if (force_full_item or randf() < full_rate) and not sig_items.is_empty():
		var picked_full: Dictionary = sig_items[randi() % sig_items.size()]
		full_item = create_equipment_instance(str(picked_full.get("id", "")))

	return {
		"stage": st,
		"district_id": str(info.get("id", "district_1_10")),
		"district_name": str(info.get("name_th", "ซอยสภากาแฟ 2499")),
		"shard_drops": shard_drops,
		"full_item": full_item,
		"full_item_rate": full_rate,
		"enhance_stone_grade": stone_grade,
		"enhance_stone_amount": stone_amount,
	}

