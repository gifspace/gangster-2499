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
	var slot_data: Dictionary = get_equipment_slot_data(slot_id)
	var samples: Variant = slot_data.get("samples", {})
	if samples is Dictionary:
		var samples_dict: Dictionary = samples
		if samples_dict.has(rarity):
			return str(samples_dict[rarity])
	return "ของแต่ง %s (%s)" % [slot_id, rarity]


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
	return int(equip_cfg.get("total_assets", 69))


func generate_random_equipment_item(slot_id: String = "", forced_rarity: String = "") -> Dictionary:
	var slots: Array = get_equipment_slots()
	if slots.is_empty():
		return {}

	var chosen_slot_id: String = slot_id
	if chosen_slot_id.is_empty():
		var idx: int = randi() % slots.size()
		var slot_entry: Variant = slots[idx]
		if slot_entry is Dictionary:
			chosen_slot_id = str((slot_entry as Dictionary).get("id", "weapon"))
		else:
			chosen_slot_id = "weapon"

	var rarity: String = forced_rarity
	if rarity.is_empty():
		rarity = roll_weighted(get_equipment_rarity_weights())
	if rarity.is_empty():
		rarity = "C"

	var counts_per_slot: Dictionary = get_equipment_counts_per_slot()
	var variant_max: int = maxi(int(counts_per_slot.get(rarity, 1)), 1)
	var variant_idx: int = randi_range(1, variant_max)
	var base_name: String = get_equipment_sample_name(chosen_slot_id, rarity)
	var item_name: String = base_name if variant_idx == 1 else "%s รุ่น %d" % [base_name, variant_idx]
	var catalog_id: String = "%s_%s_%02d" % [chosen_slot_id, rarity.to_lower(), variant_idx]

	var power_rank: int = 1
	match rarity.to_upper():
		"B":
			power_rank = 2
		"A":
			power_rank = 3
		"S":
			power_rank = 4
		"LEGEND":
			power_rank = 5
		"MYTHIC":
			power_rank = 6
		_:
			power_rank = 1

	var mod_dict: Dictionary = {}
	match chosen_slot_id:
		"weapon":
			mod_dict["PWR"] = float(power_rank * 6 + randi_range(0, power_rank * 2))
			mod_dict["soi_atk_pct"] = snappedf(0.02 * float(power_rank), 0.01)
		"charm":
			mod_dict["AGI"] = float(power_rank * 4 + randi_range(0, power_rank))
			mod_dict["CHA"] = float(power_rank * 4 + randi_range(0, power_rank))
			mod_dict["steal_success_pct"] = snappedf(0.015 * float(power_rank), 0.005)
		"flex":
			mod_dict["AURA"] = float(power_rank * 7 + randi_range(0, power_rank * 2))
			mod_dict["bid_value_pct"] = snappedf(0.03 * float(power_rank), 0.01)
		_:
			mod_dict["PWR"] = float(power_rank * 5)

	var uid: String = "eq_%s_%d_%d" % [chosen_slot_id, Time.get_ticks_usec(), randi_range(100, 999)]
	return {
		"uid": uid,
		"catalog_id": catalog_id,
		"slot_id": chosen_slot_id,
		"name": item_name,
		"rarity": rarity,
		"mod": mod_dict,
	}


func get_genders() -> Array[String]:
	var raw_arr: Variant = _config.get("genders", ["male", "female"])
	var result: Array[String] = []
	if raw_arr is Array:
		for entry in (raw_arr as Array):
			var g: String = str(entry).strip_edges().to_lower()
			if not g.is_empty():
				result.append(g)
	if result.is_empty():
		return ["male", "female"]
	return result


func get_provinces() -> Array[String]:
	var raw_arr: Variant = _config.get("provinces", ["พระนคร", "ธนบุรี", "เชียงใหม่", "ขอนแก่น", "สงขลา"])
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
	var presets: Variant = _config.get("starter_presets", {})
	if presets is Dictionary:
		var presets_dict: Dictionary = presets
		var key: String = gender.to_lower()
		if presets_dict.has(key) and presets_dict[key] is Dictionary:
			return (presets_dict[key] as Dictionary).duplicate(true)
		if presets_dict.has("male") and presets_dict["male"] is Dictionary:
			return (presets_dict["male"] as Dictionary).duplicate(true)
	return {
		"id": "male_2499_starter",
		"label": "ชาย",
		"default_name": "ไอ้หนุ่มซอย 1",
		"body_shape": "male_chunky",
		"skin_color": "#f6c9a2",
		"top_color": "#8b1e24",
		"inner_color": "#faf6ef",
		"bottom_color": "#374151",
		"default_parts": {},
	}


func get_starter_body_slot_ids() -> Array[String]:
	var body_parts_cfg: Dictionary = _config.get("body_parts", {})
	var raw_slots: Variant = body_parts_cfg.get("starter_slots", ["hair", "face", "arm", "hand", "leg"])
	var result: Array[String] = []
	if raw_slots is Array:
		for entry in (raw_slots as Array):
			var slot_id: String = str(entry).strip_edges().to_lower()
			# Iron rule: never include tattoo in starter character creation
			if not slot_id.is_empty() and slot_id != "tattoo":
				result.append(slot_id)
	if result.is_empty():
		return ["hair", "face", "arm", "hand", "leg"]
	return result


func get_starter_grade_c_parts(slot_id: String, gender: String = "male") -> Array[Dictionary]:
	var clean_slot: String = slot_id.strip_edges().to_lower()
	if clean_slot == "tattoo" or clean_slot.is_empty():
		return []
	var clean_gender: String = gender.strip_edges().to_lower()
	var body_parts_cfg: Dictionary = _config.get("body_parts", {})
	var starter_map: Variant = body_parts_cfg.get("starter_grade_c_parts", {})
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
	if starter_map is Dictionary:
		var slot_list: Variant = (starter_map as Dictionary).get(clean_slot, [])
		if slot_list is Array:
			for entry in (slot_list as Array):
				if entry is Dictionary and str((entry as Dictionary).get("id", "")) == part_id:
					return (entry as Dictionary).duplicate(true)
	return {}


func get_shop_config() -> Dictionary:
	var shop_cfg: Variant = _config.get("shop", {})
	if shop_cfg is Dictionary:
		return (shop_cfg as Dictionary).duplicate(true)
	return {}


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

