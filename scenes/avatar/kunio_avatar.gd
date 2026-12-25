extends Node2D

## Reusable 2D Kunio-inspired 2-head-tall Paper-Doll Avatar component.
## Supports both Male & Female 1956 (2499) Retro Kunio silhouettes, Grade C starter
## style variations, null-safe tattoo hiding, rarity tinting/auras, and custom face mask.

const OUTLINE_COLOR := Color("#111827")
const SKIN_COLOR_MALE := Color("#f6c9a2")
const SKIN_COLOR_FEMALE := Color("#fad7bc")
const SHIRT_BASE := Color("#faf6ef")
const JACKET_BASE := Color("#8b1e24")
const FEMALE_TOP_BASE := Color("#fff1f2")
const FEMALE_SKIRT_BASE := Color("#9f1239")
const FEMALE_ACCENT_GOLD := Color("#fbbf24")
const BLUSH_COLOR := Color("#fda4af")
const HAIR_DARK_BASE := Color("#1f2937")
const HAIR_CHESTNUT_BASE := Color("#3b2314")
const APPEARANCE_DIR := "res://assets/appearance/"
const HEAD_SPRITE_POS := Vector2(0, -52)
const HEAD_SPRITE_SCALE := Vector2(0.82, 0.82)

static var _appearance_tex_cache: Dictionary = {}

@onready var rig: Node2D = %Rig
@onready var layer_flex_aura_bodyguard: Node2D = %flex_aura_bodyguard
@onready var layer_leg: Node2D = %leg
@onready var layer_body_base: Node2D = %body_base
@onready var layer_tattoo: Node2D = %tattoo
@onready var layer_arm: Node2D = %arm
@onready var layer_hand: Node2D = %hand
@onready var layer_head_face: Node2D = %head_face
@onready var layer_custom_face_mask: Node2D = %custom_face_mask
@onready var layer_hair: Node2D = %hair
@onready var layer_charm: Node2D = %charm
@onready var layer_weapon: Node2D = %weapon

var _layers_by_name: Dictionary = {}
var _placeholder_groups: Dictionary = {}
var _rarity_tint_targets: Dictionary = {}
var _aura_polygons: Dictionary = {}
var _eye_normal_node: Node2D
var _eye_shock_node: Node2D
var _boss_aura_ring: Polygon2D
var _bodyguard_left: Node2D
var _bodyguard_right: Node2D
var _flex_prop_poly: Polygon2D
var _weapon_poly: Polygon2D
var _charm_poly: Polygon2D

var _anim_tween: Tween
var _aura_tween: Tween
var _current_anim: String = "idle"
var _current_tier: int = 1
var _highest_rarity: String = "C"
var _current_gender: String = "male"
var _base_face_id: String = "face_base_01"
var _base_hair_id: String = "hair_base_01"
var _part_styles: Dictionary = {
	"hair": "male_pompadour",
	"face": "male_smirk",
	"arm": "rolled_sleeve",
	"hand": "bare_fist",
	"leg": "runner_stance",
}
var _part_rarities: Dictionary = {
	"hair": "C",
	"face": "C",
	"arm": "C",
	"hand": "C",
	"leg": "C",
	"tattoo": "",
}


func _ready() -> void:
	_layers_by_name = {
		"flex_aura_bodyguard": layer_flex_aura_bodyguard,
		"leg": layer_leg,
		"body_base": layer_body_base,
		"tattoo": layer_tattoo,
		"arm": layer_arm,
		"hand": layer_hand,
		"head_face": layer_head_face,
		"custom_face_mask": layer_custom_face_mask,
		"hair": layer_hair,
		"charm": layer_charm,
		"weapon": layer_weapon,
	}
	_build_all_placeholders()
	layer_tattoo.visible = false
	_apply_appearance_textures()
	_sync_sprite_slot_visibility()
	play_idle()


func get_gender() -> String:
	return _current_gender


func is_tattoo_visible() -> bool:
	return layer_tattoo != null and layer_tattoo.visible


func _is_feminine_gender() -> bool:
	return _current_gender == "female" or _current_gender == "queen"


func _normalize_gender(gender: String) -> String:
	var clean: String = gender.strip_edges().to_lower()
	if clean in ["male", "female", "queen", "tomdee"]:
		return clean
	return "male"


func set_gender(gender: String) -> void:
	var clean_gender: String = _normalize_gender(gender)
	if _current_gender == clean_gender:
		return
	_current_gender = clean_gender
	match clean_gender:
		"female":
			_part_styles["hair"] = "female_bob"
			_part_styles["face"] = "female_smirk"
		"queen":
			_part_styles["hair"] = "female_wavy"
			_part_styles["face"] = "female_cute_sass"
		"tomdee":
			_part_styles["hair"] = "male_spiky"
			_part_styles["face"] = "male_cheeky"
		_:
			_part_styles["hair"] = "male_pompadour"
			_part_styles["face"] = "male_smirk"
	if not _placeholder_groups.is_empty():
		_rebuild_gendered_layers()


func set_layer_texture(layer_name: String, tex: Texture2D) -> void:
	if not _layers_by_name.has(layer_name):
		return
	var layer_node: Node2D = _layers_by_name[layer_name]
	var slot: Sprite2D = layer_node.get_node_or_null("SpriteSlot") as Sprite2D
	if slot != null:
		slot.texture = tex
	_sync_sprite_slot_visibility()


func _sync_sprite_slot_visibility() -> void:
	for layer_name in _layers_by_name.keys():
		var layer_node: Node2D = _layers_by_name[layer_name]
		var slot: Sprite2D = layer_node.get_node_or_null("SpriteSlot") as Sprite2D
		var has_tex: bool = slot != null and slot.texture != null
		if _placeholder_groups.has(layer_name):
			var holder: Node2D = _placeholder_groups[layer_name]
			holder.visible = not has_tex


func apply_from_state(player_state: Dictionary) -> void:
	var gender_val: String = _normalize_gender(str(player_state.get("gender", "male")))
	var gender_changed: bool = (_current_gender != gender_val)
	_current_gender = gender_val
	if player_state.has("base_face_id"):
		_base_face_id = str(player_state.get("base_face_id", _base_face_id))
	if player_state.has("base_hair_id"):
		_base_hair_id = str(player_state.get("base_hair_id", _base_hair_id))

	var tier_num: int = int(player_state.get("tier", 1))
	set_tier(tier_num)

	var body_parts_var: Variant = player_state.get("body_parts", {})
	var body_parts: Dictionary = body_parts_var as Dictionary if body_parts_var is Dictionary else {}
	var max_rank: int = 0
	var max_rarity: String = "C"

	var needs_rebuild: bool = gender_changed
	for slot_id in ["arm", "hand", "leg", "face", "hair"]:
		var part_entry: Variant = body_parts.get(slot_id, {})
		var part_dict: Dictionary = part_entry as Dictionary if part_entry is Dictionary else {}
		var resolved_style: String = _resolve_part_style(slot_id, part_dict)
		if str(_part_styles.get(slot_id, "")) != resolved_style:
			_part_styles[slot_id] = resolved_style
			needs_rebuild = true
		var r: String = str(part_dict.get("rarity", "C"))
		_part_rarities[slot_id] = r
		var rank: int = _rarity_rank(r)
		if rank > max_rank:
			max_rank = rank
			max_rarity = r

	if needs_rebuild and not _placeholder_groups.is_empty():
		_rebuild_gendered_layers()

	for slot_id in ["arm", "hand", "leg", "face", "hair"]:
		var part_entry: Variant = body_parts.get(slot_id, {})
		var part_dict: Dictionary = part_entry as Dictionary if part_entry is Dictionary else {}
		_apply_body_part_tint(slot_id, part_dict)

	# Null-safe tattoo handling: hide tattoo layer cleanly if null or empty
	var tattoo_entry: Variant = body_parts.get("tattoo", null)
	if tattoo_entry == null or not (tattoo_entry is Dictionary) or (tattoo_entry as Dictionary).is_empty():
		layer_tattoo.visible = false
		_part_rarities["tattoo"] = ""
	else:
		var tattoo_dict: Dictionary = tattoo_entry as Dictionary
		var has_tattoo_data: bool = not str(tattoo_dict.get("id", "")).is_empty() \
			or float(tattoo_dict.get("bonus_pct", 0.0)) > 0.0 \
			or not str(tattoo_dict.get("rarity", "")).is_empty()
		layer_tattoo.visible = has_tattoo_data
		if has_tattoo_data:
			var t_rarity: String = str(tattoo_dict.get("rarity", "C"))
			_part_rarities["tattoo"] = t_rarity
			_apply_body_part_tint("tattoo", tattoo_dict)
			var t_rank: int = _rarity_rank(t_rarity)
			if t_rank > max_rank:
				max_rank = t_rank
				max_rarity = t_rarity

	var equip_var: Variant = player_state.get("equipment", {})
	var equip_dict: Dictionary = equip_var as Dictionary if equip_var is Dictionary else {}
	for slot_id in ["weapon", "amulet", "drip", "flex"]:
		var item_entry: Variant = equip_dict.get(slot_id, {})
		if slot_id == "amulet" and (not (item_entry is Dictionary) or (item_entry as Dictionary).is_empty()):
			item_entry = equip_dict.get("charm", {})
		if item_entry is Dictionary and not (item_entry as Dictionary).is_empty():
			var item_dict: Dictionary = item_entry
			set_equipment(slot_id, item_dict)
			var r: String = str(item_dict.get("rarity", "C"))
			var rank: int = _rarity_rank(r)
			if rank > max_rank:
				max_rank = rank
				max_rarity = r
		else:
			set_equipment(slot_id, {})

	var custom_face_on: bool = bool(player_state.get("custom_face_enabled", false))
	var hide_face: bool = bool(player_state.get("hide_custom_face", false))
	var face_path: String = str(player_state.get("custom_face_path", ""))
	apply_custom_face(custom_face_on and not hide_face, face_path)

	_apply_appearance_textures()
	_highest_rarity = max_rarity
	_update_global_aura()


func _resolve_part_style(slot_id: String, part_dict: Dictionary) -> String:
	var explicit_style: String = str(part_dict.get("style", "")).strip_edges()
	if not explicit_style.is_empty():
		return explicit_style
	var part_id: String = str(part_dict.get("id", "")).strip_edges()
	if not part_id.is_empty() and slot_id != "tattoo":
		var starter_cfg: Dictionary = ConfigManager.get_starter_part_by_id(slot_id, part_id)
		var cfg_style: String = str(starter_cfg.get("style", "")).strip_edges()
		if not cfg_style.is_empty():
			return cfg_style
	match slot_id:
		"hair":
			if _current_gender == "queen":
				return "female_wavy"
			if _current_gender == "female":
				return "female_bob"
			if _current_gender == "tomdee":
				return "male_spiky"
			return "male_pompadour"
		"face":
			if _current_gender == "queen":
				return "female_cute_sass"
			if _current_gender == "female":
				return "female_smirk"
			if _current_gender == "tomdee":
				return "male_cheeky"
			return "male_smirk"
		"arm":
			return "rolled_sleeve"
		"hand":
			return "bare_fist"
		"leg":
			return "runner_stance"
	return ""


func apply_custom_face(show_face: bool, face_path: String = "") -> void:
	layer_custom_face_mask.visible = show_face
	var slot: Sprite2D = layer_custom_face_mask.get_node_or_null("SpriteSlot") as Sprite2D
	if not show_face:
		if slot != null:
			slot.texture = null
		_sync_sprite_slot_visibility()
		return

	if slot != null:
		if not face_path.is_empty() and FileAccess.file_exists(face_path):
			var img := Image.new()
			if img.load(face_path) == OK:
				var tex := ImageTexture.create_from_image(img)
				slot.texture = tex
				slot.position = Vector2(0, -47)
				var max_dim: float = float(maxi(1, maxi(img.get_width(), img.get_height())))
				var scale_f: float = 54.0 / max_dim
				slot.scale = Vector2(scale_f, scale_f)
		else:
			slot.texture = null
	_sync_sprite_slot_visibility()


func set_tier(tier: int) -> void:
	_current_tier = tier
	var is_boss: bool = tier >= 4
	if _boss_aura_ring != null:
		_boss_aura_ring.visible = is_boss or _rarity_rank(_highest_rarity) >= 3
	if _bodyguard_left != null:
		_bodyguard_left.visible = is_boss
	if _bodyguard_right != null:
		_bodyguard_right.visible = is_boss


func set_body_part(slot_id: String, part_data: Variant) -> void:
	if slot_id == "tattoo":
		if part_data == null or not (part_data is Dictionary) or (part_data as Dictionary).is_empty():
			layer_tattoo.visible = false
			_part_rarities["tattoo"] = ""
			return
		layer_tattoo.visible = true
		_apply_body_part_tint("tattoo", part_data as Dictionary)
		return

	var part_dict: Dictionary = part_data as Dictionary if part_data is Dictionary else {}
	var resolved_style: String = _resolve_part_style(slot_id, part_dict)
	if str(_part_styles.get(slot_id, "")) != resolved_style:
		_part_styles[slot_id] = resolved_style
		if not _placeholder_groups.is_empty():
			_rebuild_single_layer(slot_id)
	_apply_body_part_tint(slot_id, part_dict)


func _apply_body_part_tint(slot_id: String, part_data: Dictionary) -> void:
	var rarity: String = str(part_data.get("rarity", "C"))
	var target_layer: String = "head_face" if slot_id == "face" else slot_id
	var rarity_col: Color = ConfigManager.get_rarity_color(rarity)
	var skin_col: Color = _get_skin_color()

	if _rarity_tint_targets.has(target_layer):
		var polys: Array = _rarity_tint_targets[target_layer]
		for entry in polys:
			if entry is Polygon2D:
				var poly: Polygon2D = entry
				if target_layer == "head_face":
					poly.color = skin_col.lerp(rarity_col, 0.14 if rarity != "C" else 0.0)
				elif target_layer == "tattoo":
					poly.color = rarity_col.darkened(0.15) if rarity != "C" else Color("#1f2937")
				elif target_layer == "hair":
					var base_hair: Color = HAIR_DARK_BASE
					if _current_gender == "female":
						base_hair = HAIR_CHESTNUT_BASE
					elif _current_gender == "queen":
						base_hair = Color("#581c87")
					elif _current_gender == "tomdee":
						base_hair = Color("#1e293b")
					poly.color = rarity_col if rarity != "C" else base_hair
				elif target_layer == "hand":
					poly.color = rarity_col if rarity != "C" else skin_col
				elif target_layer == "leg":
					var default_leg_col: Color = skin_col if _is_feminine_gender() else Color("#374151")
					poly.color = rarity_col if rarity != "C" else default_leg_col
				elif target_layer == "arm":
					var default_arm_col: Color = skin_col if _is_feminine_gender() else (Color("#1e3a8a") if _current_gender == "tomdee" else Color("#9ca3af"))
					poly.color = rarity_col if rarity != "C" else default_arm_col
				else:
					poly.color = rarity_col

	if _aura_polygons.has(target_layer):
		var aura_poly: Polygon2D = _aura_polygons[target_layer]
		var glow_col: Color = ConfigManager.get_rarity_glow_color(rarity)
		aura_poly.color = glow_col
		aura_poly.visible = glow_col.a > 0.01


func _get_skin_color() -> Color:
	return SKIN_COLOR_FEMALE if _is_feminine_gender() else SKIN_COLOR_MALE


func set_equipment(slot_id: String, item_data: Dictionary) -> void:
	var has_item: bool = not item_data.is_empty()
	var rarity: String = str(item_data.get("rarity", "C")).strip_edges().to_upper()
	var rarity_col: Color = ConfigManager.get_rarity_color(rarity)
	var norm_slot: String = "amulet" if slot_id == "charm" else slot_id

	match norm_slot:
		"weapon":
			layer_weapon.visible = has_item
			if _weapon_poly != null:
				_weapon_poly.color = rarity_col
			if _aura_polygons.has("weapon"):
				var aura_w: Polygon2D = _aura_polygons["weapon"]
				var glow_w: Color = ConfigManager.get_rarity_glow_color(rarity)
				aura_w.color = glow_w
				aura_w.visible = has_item and glow_w.a > 0.01
		"amulet":
			layer_charm.visible = has_item
			var frame_info: Dictionary = ConfigManager.get_amulet_frame_info(rarity)
			var frame_style: String = str(item_data.get("frame_style", frame_info.get("style", "cord_plastic")))
			var frame_col: Color = Color(str(frame_info.get("border_color", "#f59e0b")))
			if _charm_poly != null:
				_charm_poly.color = frame_col
			if _aura_polygons.has("charm"):
				var aura_c: Polygon2D = _aura_polygons["charm"]
				var glow_c: Color = ConfigManager.get_rarity_glow_color(rarity)
				if frame_style == "ancient_gold_aura":
					glow_c = Color(1.0, 0.88, 0.28, 0.92)
					aura_c.scale = Vector2(1.45, 1.45)
				elif frame_style == "diamond_gold_5baht":
					glow_c = Color(0.99, 0.78, 0.18, 0.82)
					aura_c.scale = Vector2(1.25, 1.25)
				elif frame_style == "gold_frame":
					glow_c = Color(0.96, 0.65, 0.08, 0.65)
					aura_c.scale = Vector2(1.1, 1.1)
				else:
					aura_c.scale = Vector2.ONE
				aura_c.color = glow_c
				aura_c.visible = has_item and (frame_style in ["gold_frame", "diamond_gold_5baht", "ancient_gold_aura"] or glow_c.a > 0.01)
		"drip":
			# Drip affects torso/accent tinting only; never covers the 20 base hairstyles
			if _rarity_tint_targets.has("body_base"):
				var body_poly: Polygon2D = _rarity_tint_targets["body_base"]
				if body_poly != null:
					var item_id: String = str(item_data.get("id", ""))
					if has_item and item_id == "dr_white_silk_suit":
						body_poly.color = Color("#f8fafc")
					elif has_item and item_id == "dr_leather_jacket":
						body_poly.color = Color("#1f2937")
					elif has_item:
						body_poly.color = JACKET_BASE.lerp(rarity_col, 0.28)
					else:
						body_poly.color = FEMALE_TOP_BASE if _is_feminine_gender() else JACKET_BASE
		"flex":
			if _flex_prop_poly != null:
				_flex_prop_poly.visible = has_item
				_flex_prop_poly.color = rarity_col
			var extra_p: Variant = item_data.get("extra_passives", {})
			var has_bg_flex: bool = has_item and extra_p is Dictionary and int((extra_p as Dictionary).get("bodyguards", 0)) >= 2
			if _bodyguard_left != null:
				_bodyguard_left.visible = _current_tier >= 4 or has_bg_flex
			if _bodyguard_right != null:
				_bodyguard_right.visible = _current_tier >= 4 or has_bg_flex
			if _aura_polygons.has("flex_aura_bodyguard"):
				var aura_f: Polygon2D = _aura_polygons["flex_aura_bodyguard"]
				var glow_f: Color = ConfigManager.get_rarity_glow_color(rarity)
				aura_f.color = glow_f
				aura_f.visible = (has_item and glow_f.a > 0.01) or _current_tier >= 4


func play_idle() -> void:
	_stop_anim_tween()
	_current_anim = "idle"
	_reset_rig_pose()
	_anim_tween = create_tween().set_loops()
	_anim_tween.tween_property(rig, "position:y", -3.0, 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_anim_tween.parallel().tween_property(rig, "scale", Vector2(1.015, 0.985), 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_anim_tween.tween_property(rig, "position:y", 0.0, 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_anim_tween.parallel().tween_property(rig, "scale", Vector2.ONE, 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func play_walk() -> void:
	_stop_anim_tween()
	_current_anim = "walk"
	_reset_rig_pose()
	_anim_tween = create_tween().set_loops()
	_anim_tween.tween_property(rig, "position:y", -7.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_anim_tween.parallel().tween_property(rig, "rotation_degrees", 4.5, 0.18)
	_anim_tween.parallel().tween_property(layer_leg, "rotation_degrees", -8.0, 0.18)
	_anim_tween.parallel().tween_property(layer_arm, "rotation_degrees", 10.0, 0.18)
	_anim_tween.tween_property(rig, "position:y", 0.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_anim_tween.parallel().tween_property(rig, "rotation_degrees", 0.0, 0.18)
	_anim_tween.tween_property(rig, "position:y", -7.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_anim_tween.parallel().tween_property(rig, "rotation_degrees", -4.5, 0.18)
	_anim_tween.parallel().tween_property(layer_leg, "rotation_degrees", 8.0, 0.18)
	_anim_tween.parallel().tween_property(layer_arm, "rotation_degrees", -10.0, 0.18)
	_anim_tween.tween_property(rig, "position:y", 0.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_anim_tween.parallel().tween_property(rig, "rotation_degrees", 0.0, 0.18)


func play_shock() -> void:
	_stop_anim_tween()
	_current_anim = "shock"
	_reset_rig_pose()
	if _eye_normal_node != null:
		_eye_normal_node.visible = false
	if _eye_shock_node != null:
		_eye_shock_node.visible = true

	_anim_tween = create_tween()
	_anim_tween.tween_property(rig, "position:y", -18.0, 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_anim_tween.parallel().tween_property(rig, "scale", Vector2(0.90, 1.15), 0.10)
	_anim_tween.tween_property(rig, "position:x", -6.0, 0.05)
	_anim_tween.tween_property(rig, "position:x", 6.0, 0.05)
	_anim_tween.tween_property(rig, "position:x", -4.0, 0.05)
	_anim_tween.tween_property(rig, "position:x", 0.0, 0.05)
	_anim_tween.tween_property(rig, "position:y", 0.0, 0.14).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_anim_tween.parallel().tween_property(rig, "scale", Vector2.ONE, 0.14)
	_anim_tween.tween_interval(0.25)
	_anim_tween.tween_callback(play_idle)


func play_raise_weapon() -> void:
	_stop_anim_tween()
	_current_anim = "raise_weapon"
	_reset_rig_pose()

	_anim_tween = create_tween()
	_anim_tween.tween_property(rig, "position:y", -6.0, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_anim_tween.parallel().tween_property(layer_arm, "rotation_degrees", -24.0, 0.16)
	_anim_tween.parallel().tween_property(layer_hand, "position:y", -14.0, 0.16)
	_anim_tween.parallel().tween_property(layer_weapon, "position:y", -18.0, 0.16)
	_anim_tween.parallel().tween_property(layer_weapon, "rotation_degrees", -28.0, 0.16)
	_anim_tween.parallel().tween_property(layer_weapon, "scale", Vector2(1.22, 1.22), 0.16)
	_anim_tween.tween_interval(0.35)
	_anim_tween.tween_property(rig, "position:y", 0.0, 0.18)
	_anim_tween.parallel().tween_property(layer_arm, "rotation_degrees", 0.0, 0.18)
	_anim_tween.parallel().tween_property(layer_hand, "position:y", 0.0, 0.18)
	_anim_tween.parallel().tween_property(layer_weapon, "position:y", 0.0, 0.18)
	_anim_tween.parallel().tween_property(layer_weapon, "rotation_degrees", 0.0, 0.18)
	_anim_tween.parallel().tween_property(layer_weapon, "scale", Vector2.ONE, 0.18)
	_anim_tween.tween_callback(play_idle)


func _stop_anim_tween() -> void:
	if _anim_tween != null and _anim_tween.is_valid():
		_anim_tween.kill()
	_anim_tween = null


func _reset_rig_pose() -> void:
	rig.position = Vector2.ZERO
	rig.rotation_degrees = 0.0
	rig.scale = Vector2.ONE
	layer_leg.rotation_degrees = 0.0
	layer_arm.rotation_degrees = 0.0
	layer_hand.position = Vector2.ZERO
	layer_weapon.position = Vector2.ZERO
	layer_weapon.rotation_degrees = 0.0
	layer_weapon.scale = Vector2.ONE
	if _eye_normal_node != null:
		_eye_normal_node.visible = true
	if _eye_shock_node != null:
		_eye_shock_node.visible = false


func _update_global_aura() -> void:
	if _aura_tween != null and _aura_tween.is_valid():
		_aura_tween.kill()
	_aura_tween = null

	if _boss_aura_ring == null:
		return

	var rank: int = _rarity_rank(_highest_rarity)
	if _current_tier >= 4 or rank >= 3:
		_boss_aura_ring.visible = true
		var base_col: Color = Color("#f59e0b")
		var pulse_col: Color = Color("#fef08a")
		var period: float = 0.75
		if _highest_rarity == "MYTHIC":
			base_col = Color("#a855f7")
			pulse_col = Color("#fde047")
			period = 0.25
		elif _highest_rarity == "LEGEND":
			base_col = Color("#ef4444")
			pulse_col = Color("#fbbf24")
			period = 0.40
		elif _current_tier >= 4:
			base_col = Color("#f59e0b")
			pulse_col = Color("#fef08a")
			period = 0.55

		base_col.a = 0.35
		pulse_col.a = 0.70
		_boss_aura_ring.color = base_col

		_aura_tween = create_tween().set_loops()
		_aura_tween.tween_property(_boss_aura_ring, "color", pulse_col, period)
		_aura_tween.parallel().tween_property(_boss_aura_ring, "scale", Vector2(1.08, 1.08), period)
		_aura_tween.tween_property(_boss_aura_ring, "color", base_col, period)
		_aura_tween.parallel().tween_property(_boss_aura_ring, "scale", Vector2(0.96, 0.96), period)
	else:
		_boss_aura_ring.visible = false


func _rarity_rank(rarity: String) -> int:
	match rarity.to_upper():
		"B":
			return 1
		"A":
			return 2
		"S":
			return 3
		"LEGEND":
			return 4
		"MYTHIC":
			return 5
		_:
			return 0


func _clear_holder(holder: Node2D) -> void:
	for child in holder.get_children():
		holder.remove_child(child)
		child.queue_free()


func _rebuild_gendered_layers() -> void:
	_rebuild_leg_visual()
	_rebuild_body_visual()
	_rebuild_arm_visual()
	_rebuild_hand_visual()
	_rebuild_head_visual()
	_rebuild_hair_visual()
	_sync_sprite_slot_visibility()


func _rebuild_single_layer(slot_id: String) -> void:
	match slot_id:
		"leg":
			_rebuild_leg_visual()
		"arm":
			_rebuild_arm_visual()
		"hand":
			_rebuild_hand_visual()
		"face":
			_rebuild_head_visual()
		"hair":
			_rebuild_hair_visual()
	_sync_sprite_slot_visibility()


func _build_all_placeholders() -> void:
	# 1. flex_aura_bodyguard (Back layer)
	var flex_holder := _make_holder("flex_aura_bodyguard", layer_flex_aura_bodyguard)
	_boss_aura_ring = _make_circle_poly(Vector2(0, -18), 72.0, 20, Color(0.96, 0.62, 0.04, 0.35))
	_boss_aura_ring.visible = false
	flex_holder.add_child(_boss_aura_ring)
	_aura_polygons["flex_aura_bodyguard"] = _boss_aura_ring

	_bodyguard_left = _build_bodyguard_silhouette(Vector2(-56, 4))
	_bodyguard_left.visible = false
	flex_holder.add_child(_bodyguard_left)
	_bodyguard_right = _build_bodyguard_silhouette(Vector2(56, 4))
	_bodyguard_right.visible = false
	flex_holder.add_child(_bodyguard_right)

	_flex_prop_poly = _add_outlined_poly(
		flex_holder,
		PackedVector2Array([Vector2(-48, 22), Vector2(48, 22), Vector2(56, 54), Vector2(-56, 54)]),
		Color("#9ca3af"),
		3.0
	)
	_flex_prop_poly.visible = false

	var shadow := _make_circle_poly(Vector2(0, 56), 34.0, 16, Color(0.0, 0.0, 0.0, 0.18))
	shadow.scale = Vector2(1.2, 0.32)
	flex_holder.add_child(shadow)

	# 2-3, 5-7, 9: Gender & style-driven holders
	_make_holder("leg", layer_leg)
	_make_holder("body_base", layer_body_base)

	# 4. tattoo (Sak Yant / Yantra chest & shoulder motif)
	var tattoo_holder := _make_holder("tattoo", layer_tattoo)
	var tat_aura := _make_circle_poly(Vector2(0, 2), 20.0, 12, Color(0, 0, 0, 0))
	tat_aura.visible = false
	tattoo_holder.add_child(tat_aura)
	_aura_polygons["tattoo"] = tat_aura
	var tat_center := _add_outlined_poly(
		tattoo_holder,
		PackedVector2Array([Vector2(0, -6), Vector2(8, 3), Vector2(0, 12), Vector2(-8, 3)]),
		Color("#1f2937"),
		1.8
	)
	_rarity_tint_targets["tattoo"] = [tat_center]

	_make_holder("arm", layer_arm)
	_make_holder("hand", layer_hand)
	_make_holder("head_face", layer_head_face)

	# 8. custom_face_mask (Oval sepia/halftone photo overlay placeholder)
	var mask_holder := _make_holder("custom_face_mask", layer_custom_face_mask)
	var mask_poly := _make_circle_poly(Vector2(0, -43), 26.0, 18, Color(0.84, 0.72, 0.56, 0.85))
	mask_holder.add_child(mask_poly)
	var mask_ring := Line2D.new()
	mask_ring.points = mask_poly.polygon
	mask_ring.closed = true
	mask_ring.width = 2.5
	mask_ring.default_color = Color("#78350f")
	mask_holder.add_child(mask_ring)

	_make_holder("hair", layer_hair)

	# 10. charm (Amulet / talisman necklace on chest)
	var charm_holder := _make_holder("charm", layer_charm)
	var charm_aura := _make_circle_poly(Vector2(0, 3), 13.0, 12, Color(0, 0, 0, 0))
	charm_aura.visible = false
	charm_holder.add_child(charm_aura)
	_aura_polygons["charm"] = charm_aura

	var necklace := Line2D.new()
	necklace.points = PackedVector2Array([Vector2(-10, -10), Vector2(0, 0), Vector2(10, -10)])
	necklace.width = 2.5
	necklace.default_color = Color("#fbbf24")
	charm_holder.add_child(necklace)

	_charm_poly = _add_outlined_poly(
		charm_holder,
		PackedVector2Array([Vector2(0, -4), Vector2(7, 3), Vector2(0, 12), Vector2(-7, 3)]),
		Color("#f59e0b"),
		2.2
	)

	# 11. weapon (Held in right hand)
	var weapon_holder := _make_holder("weapon", layer_weapon)
	var weapon_aura := _make_circle_poly(Vector2(44, 0), 18.0, 12, Color(0, 0, 0, 0))
	weapon_aura.visible = false
	weapon_holder.add_child(weapon_aura)
	_aura_polygons["weapon"] = weapon_aura

	_weapon_poly = _add_outlined_poly(
		weapon_holder,
		PackedVector2Array([
			Vector2(34, 24), Vector2(42, 24), Vector2(48, -24),
			Vector2(36, -24),
		]),
		Color("#9ca3af"),
		3.0
	)

	_rebuild_gendered_layers()


func _rebuild_leg_visual() -> void:
	var leg_holder: Node2D = _placeholder_groups["leg"]
	_clear_holder(leg_holder)

	var leg_aura := _make_circle_poly(Vector2(0, 40), 28.0, 14, Color(0, 0, 0, 0))
	leg_aura.visible = false
	leg_holder.add_child(leg_aura)
	_aura_polygons["leg"] = leg_aura

	var leg_style: String = str(_part_styles.get("leg", "runner_stance"))
	var spread: float = 4.0 if leg_style == "wide_stance" else (2.0 if leg_style == "agile_step" else 0.0)

	if _is_feminine_gender():
		var skin_col: Color = _get_skin_color()
		var left_leg := _add_outlined_poly(
			leg_holder,
			PackedVector2Array([
				Vector2(-15, 24), Vector2(-4, 24),
				Vector2(-5 - spread, 48), Vector2(-17 - spread, 48),
			]),
			skin_col,
			2.6
		)
		var right_leg := _add_outlined_poly(
			leg_holder,
			PackedVector2Array([
				Vector2(4, 24), Vector2(15, 24),
				Vector2(17 + spread, 48), Vector2(5 + spread, 48),
			]),
			skin_col,
			2.6
		)
		# Retro white socks
		_add_outlined_poly(
			leg_holder,
			PackedVector2Array([Vector2(-17 - spread, 41), Vector2(-5 - spread, 41), Vector2(-5 - spread, 49), Vector2(-17 - spread, 49)]),
			SHIRT_BASE,
			1.8
		)
		_add_outlined_poly(
			leg_holder,
			PackedVector2Array([Vector2(5 + spread, 41), Vector2(17 + spread, 41), Vector2(17 + spread, 49), Vector2(5 + spread, 49)]),
			SHIRT_BASE,
			1.8
		)
		# Retro Mary Jane shoes
		var shoe_col: Color = Color("#7f1d1d") if leg_style == "agile_step" else Color("#1f2937")
		_add_outlined_poly(leg_holder, PackedVector2Array([Vector2(-22 - spread, 48), Vector2(-4 - spread, 48), Vector2(-4 - spread, 56), Vector2(-24 - spread, 56)]), shoe_col, 2.4)
		_add_outlined_poly(leg_holder, PackedVector2Array([Vector2(4 + spread, 48), Vector2(22 + spread, 48), Vector2(24 + spread, 56), Vector2(4 + spread, 56)]), shoe_col, 2.4)
		_rarity_tint_targets["leg"] = [left_leg, right_leg]
	else:
		var left_leg := _add_outlined_poly(
			leg_holder,
			PackedVector2Array([
				Vector2(-20, 22), Vector2(-4, 22),
				Vector2(-6 - spread, 52), Vector2(-24 - spread, 52),
			]),
			Color("#374151"),
			3.0
		)
		var right_leg := _add_outlined_poly(
			leg_holder,
			PackedVector2Array([
				Vector2(4, 22), Vector2(20, 22),
				Vector2(24 + spread, 52), Vector2(6 + spread, 52),
			]),
			Color("#374151"),
			3.0
		)
		var sneaker_col: Color = Color("#991b1b") if leg_style == "agile_step" else Color("#1f2937")
		_add_outlined_poly(leg_holder, PackedVector2Array([Vector2(-28 - spread, 48), Vector2(-4 - spread, 48), Vector2(-4 - spread, 56), Vector2(-30 - spread, 56)]), sneaker_col, 2.5)
		_add_outlined_poly(leg_holder, PackedVector2Array([Vector2(4 + spread, 48), Vector2(28 + spread, 48), Vector2(30 + spread, 56), Vector2(4 + spread, 56)]), sneaker_col, 2.5)
		_rarity_tint_targets["leg"] = [left_leg, right_leg]


func _rebuild_body_visual() -> void:
	var body_holder: Node2D = _placeholder_groups["body_base"]
	_clear_holder(body_holder)

	if _is_feminine_gender():
		var top_col: Color = Color("#9333ea") if _current_gender == "queen" else FEMALE_TOP_BASE
		var bow_col: Color = Color("#f59e0b") if _current_gender == "queen" else Color("#f43f5e")
		var skirt_col: Color = Color("#312e81") if _current_gender == "queen" else FEMALE_SKIRT_BASE
		# Retro 2499 sleeveless blouse (tapered Kunio torso)
		_add_outlined_poly(
			body_holder,
			PackedVector2Array([Vector2(-20, -12), Vector2(20, -12), Vector2(17, 13), Vector2(-17, 13)]),
			top_col,
			3.2
		)
		# Retro collar bow / trim
		_add_outlined_poly(
			body_holder,
			PackedVector2Array([Vector2(-8, -12), Vector2(8, -12), Vector2(4, -3), Vector2(-4, -3)]),
			bow_col,
			2.0
		)
		# Flared retro 2499 A-line skirt
		_add_outlined_poly(
			body_holder,
			PackedVector2Array([Vector2(-18, 12), Vector2(18, 12), Vector2(27, 32), Vector2(-27, 32)]),
			skirt_col,
			3.2
		)
		# Gold waist sash
		_add_outlined_poly(
			body_holder,
			PackedVector2Array([Vector2(-18, 10), Vector2(18, 10), Vector2(19, 16), Vector2(-19, 16)]),
			FEMALE_ACCENT_GOLD,
			2.0
		)
	else:
		var jacket_col: Color = Color("#1e3a8a") if _current_gender == "tomdee" else JACKET_BASE
		# Chunky Kunio torso & 1956 collar shirt/jacket
		_add_outlined_poly(
			body_holder,
			PackedVector2Array([Vector2(-24, -12), Vector2(24, -12), Vector2(26, 26), Vector2(-26, 26)]),
			jacket_col,
			3.5
		)
		_add_outlined_poly(
			body_holder,
			PackedVector2Array([Vector2(-9, -12), Vector2(9, -12), Vector2(6, 24), Vector2(-6, 24)]),
			SHIRT_BASE,
			2.5
		)
		_add_outlined_poly(
			body_holder,
			PackedVector2Array([Vector2(-25, 19), Vector2(25, 19), Vector2(25, 26), Vector2(-25, 26)]),
			Color("#1f2937"),
			2.0
		)


func _rebuild_arm_visual() -> void:
	var arm_holder: Node2D = _placeholder_groups["arm"]
	_clear_holder(arm_holder)

	var arm_aura := _make_circle_poly(Vector2(0, 4), 34.0, 14, Color(0, 0, 0, 0))
	arm_aura.visible = false
	arm_holder.add_child(arm_aura)
	_aura_polygons["arm"] = arm_aura

	var arm_style: String = str(_part_styles.get("arm", "rolled_sleeve"))
	var left_arm: Polygon2D
	var right_arm: Polygon2D

	if _is_feminine_gender():
		var skin_col: Color = _get_skin_color()
		left_arm = _add_outlined_poly(
			arm_holder,
			PackedVector2Array([Vector2(-20, -9), Vector2(-31, -2), Vector2(-33, 17), Vector2(-21, 15)]),
			skin_col,
			2.6
		)
		right_arm = _add_outlined_poly(
			arm_holder,
			PackedVector2Array([Vector2(20, -9), Vector2(31, -2), Vector2(33, 17), Vector2(21, 15)]),
			skin_col,
			2.6
		)
	else:
		var bulk: float = 3.0 if arm_style == "athletic" else 0.0
		left_arm = _add_outlined_poly(
			arm_holder,
			PackedVector2Array([Vector2(-24, -8), Vector2(-38 - bulk, -2), Vector2(-40 - bulk, 18), Vector2(-24, 16)]),
			Color("#9ca3af"),
			3.0
		)
		right_arm = _add_outlined_poly(
			arm_holder,
			PackedVector2Array([Vector2(24, -8), Vector2(38 + bulk, -2), Vector2(40 + bulk, 18), Vector2(24, 16)]),
			Color("#9ca3af"),
			3.0
		)

	# Style accent band on arms
	if arm_style == "wrapped_arm":
		var band_x: float = 28.0 if _current_gender == "female" else 33.0
		_add_outlined_poly(arm_holder, PackedVector2Array([Vector2(-band_x - 5, 7), Vector2(-band_x + 5, 7), Vector2(-band_x + 5, 13), Vector2(-band_x - 5, 13)]), SHIRT_BASE, 1.8)
		_add_outlined_poly(arm_holder, PackedVector2Array([Vector2(band_x - 5, 7), Vector2(band_x + 5, 7), Vector2(band_x + 5, 13), Vector2(band_x - 5, 13)]), SHIRT_BASE, 1.8)
	elif arm_style == "rolled_sleeve" and _current_gender == "male":
		_add_outlined_poly(arm_holder, PackedVector2Array([Vector2(-38, 1), Vector2(-25, 1), Vector2(-25, 6), Vector2(-38, 6)]), SHIRT_BASE, 1.8)
		_add_outlined_poly(arm_holder, PackedVector2Array([Vector2(25, 1), Vector2(38, 1), Vector2(38, 6), Vector2(25, 6)]), SHIRT_BASE, 1.8)

	_rarity_tint_targets["arm"] = [left_arm, right_arm]


func _rebuild_hand_visual() -> void:
	var hand_holder: Node2D = _placeholder_groups["hand"]
	_clear_holder(hand_holder)

	var hand_aura := _make_circle_poly(Vector2(34, 22), 14.0, 12, Color(0, 0, 0, 0))
	hand_aura.visible = false
	hand_holder.add_child(hand_aura)
	_aura_polygons["hand"] = hand_aura

	var hand_style: String = str(_part_styles.get("hand", "bare_fist"))
	var skin_col: Color = _get_skin_color()
	var left_fist: Polygon2D
	var right_fist: Polygon2D

	if _current_gender == "female":
		left_fist = _add_outlined_poly(
			hand_holder,
			PackedVector2Array([Vector2(-34, 16), Vector2(-23, 16), Vector2(-23, 27), Vector2(-34, 27)]),
			skin_col,
			2.4
		)
		right_fist = _add_outlined_poly(
			hand_holder,
			PackedVector2Array([Vector2(23, 16), Vector2(34, 16), Vector2(34, 27), Vector2(23, 27)]),
			skin_col,
			2.4
		)
	else:
		left_fist = _add_outlined_poly(
			hand_holder,
			PackedVector2Array([Vector2(-41, 16), Vector2(-27, 16), Vector2(-27, 29), Vector2(-41, 29)]),
			skin_col,
			2.8
		)
		right_fist = _add_outlined_poly(
			hand_holder,
			PackedVector2Array([Vector2(27, 16), Vector2(41, 16), Vector2(41, 29), Vector2(27, 29)]),
			skin_col,
			2.8
		)

	if hand_style == "taped_knuckle" or hand_style == "cloth_wrap":
		var wrap_col: Color = Color("#fef3c7") if hand_style == "cloth_wrap" else SHIRT_BASE
		var fx: float = 28.5 if _current_gender == "female" else 34.0
		_add_outlined_poly(hand_holder, PackedVector2Array([Vector2(-fx - 5, 19), Vector2(-fx + 5, 19), Vector2(-fx + 5, 24), Vector2(-fx - 5, 24)]), wrap_col, 1.5)
		_add_outlined_poly(hand_holder, PackedVector2Array([Vector2(fx - 5, 19), Vector2(fx + 5, 19), Vector2(fx + 5, 24), Vector2(fx - 5, 24)]), wrap_col, 1.5)

	_rarity_tint_targets["hand"] = [left_fist, right_fist]


func _rebuild_head_visual() -> void:
	var head_holder: Node2D = _placeholder_groups["head_face"]
	_clear_holder(head_holder)

	var face_aura := _make_circle_poly(Vector2(0, -44), 40.0, 16, Color(0, 0, 0, 0))
	face_aura.visible = false
	head_holder.add_child(face_aura)
	_aura_polygons["head_face"] = face_aura

	var skin_col: Color = _get_skin_color()
	var face_style: String = str(_part_styles.get("face", "female_smirk" if _is_feminine_gender() else "male_smirk"))

	# Oversized 2-head-tall Kunio chibi head
	var head_pts: PackedVector2Array
	if _is_feminine_gender():
		head_pts = PackedVector2Array([
			Vector2(-29, -73), Vector2(29, -73),
			Vector2(34, -60), Vector2(33, -23),
			Vector2(22, -12), Vector2(-22, -12),
			Vector2(-33, -23), Vector2(-34, -60),
		])
	else:
		head_pts = PackedVector2Array([
			Vector2(-32, -74), Vector2(32, -74),
			Vector2(36, -62), Vector2(36, -20),
			Vector2(26, -12), Vector2(-26, -12),
			Vector2(-36, -20), Vector2(-36, -62),
		])

	var head_poly := _add_outlined_poly(head_holder, head_pts, skin_col, 3.6)
	_rarity_tint_targets["head_face"] = [head_poly]

	# Ears
	var ear_x: float = 33.0 if _is_feminine_gender() else 34.0
	_add_outlined_poly(head_holder, PackedVector2Array([Vector2(-ear_x - 5, -50), Vector2(-ear_x, -50), Vector2(-ear_x, -36), Vector2(-ear_x - 5, -36)]), skin_col, 2.4)
	_add_outlined_poly(head_holder, PackedVector2Array([Vector2(ear_x, -50), Vector2(ear_x + 5, -50), Vector2(ear_x + 5, -36), Vector2(ear_x, -36)]), skin_col, 2.4)

	# Normal eyes & expression
	_eye_normal_node = Node2D.new()
	head_holder.add_child(_eye_normal_node)

	if _is_feminine_gender():
		# Rosy chibi blush cheeks
		_eye_normal_node.add_child(_make_circle_poly(Vector2(-21, -30), 5.5, 10, Color(BLUSH_COLOR.r, BLUSH_COLOR.g, BLUSH_COLOR.b, 0.7)))
		_eye_normal_node.add_child(_make_circle_poly(Vector2(21, -30), 5.5, 10, Color(BLUSH_COLOR.r, BLUSH_COLOR.g, BLUSH_COLOR.b, 0.7)))

		# Female eyebrows & eyes by style
		if face_style == "female_glare":
			# Sharp glare eyebrows + narrowed fierce eyes
			_add_outlined_poly(_eye_normal_node, PackedVector2Array([Vector2(-23, -55), Vector2(-7, -49), Vector2(-8, -46), Vector2(-24, -52)]), OUTLINE_COLOR, 1.0)
			_add_outlined_poly(_eye_normal_node, PackedVector2Array([Vector2(23, -55), Vector2(7, -49), Vector2(8, -46), Vector2(24, -52)]), OUTLINE_COLOR, 1.0)
			_add_outlined_poly(_eye_normal_node, PackedVector2Array([Vector2(-21, -46), Vector2(-7, -45), Vector2(-8, -36), Vector2(-21, -36)]), Color.WHITE, 2.0)
			_add_outlined_poly(_eye_normal_node, PackedVector2Array([Vector2(7, -45), Vector2(21, -46), Vector2(21, -36), Vector2(8, -36)]), Color.WHITE, 2.0)
			_add_outlined_poly(_eye_normal_node, PackedVector2Array([Vector2(-14, -44), Vector2(-9, -44), Vector2(-9, -38), Vector2(-14, -38)]), OUTLINE_COLOR, 1.0)
			_add_outlined_poly(_eye_normal_node, PackedVector2Array([Vector2(9, -44), Vector2(14, -44), Vector2(14, -38), Vector2(9, -38)]), OUTLINE_COLOR, 1.0)
			# Small sassy pout
			_add_outlined_poly(_eye_normal_node, PackedVector2Array([Vector2(-7, -25), Vector2(7, -25), Vector2(5, -21), Vector2(-5, -21)]), Color("#be123c"), 1.8)
		elif face_style == "female_cute_sass":
			# Arched playful brows + big sparkly eyes + cheeky grin
			_add_outlined_poly(_eye_normal_node, PackedVector2Array([Vector2(-22, -55), Vector2(-8, -55), Vector2(-8, -52), Vector2(-22, -52)]), OUTLINE_COLOR, 0.8)
			_add_outlined_poly(_eye_normal_node, PackedVector2Array([Vector2(8, -55), Vector2(22, -55), Vector2(22, -52), Vector2(8, -52)]), OUTLINE_COLOR, 0.8)
			_add_outlined_poly(_eye_normal_node, PackedVector2Array([Vector2(-22, -50), Vector2(-7, -50), Vector2(-7, -34), Vector2(-22, -34)]), Color.WHITE, 2.2)
			_add_outlined_poly(_eye_normal_node, PackedVector2Array([Vector2(7, -50), Vector2(22, -50), Vector2(22, -34), Vector2(7, -34)]), Color.WHITE, 2.2)
			_add_outlined_poly(_eye_normal_node, PackedVector2Array([Vector2(-17, -46), Vector2(-10, -46), Vector2(-10, -37), Vector2(-17, -37)]), OUTLINE_COLOR, 1.0)
			_add_outlined_poly(_eye_normal_node, PackedVector2Array([Vector2(10, -46), Vector2(17, -46), Vector2(17, -37), Vector2(10, -37)]), OUTLINE_COLOR, 1.0)
			_eye_normal_node.add_child(_make_circle_poly(Vector2(-15, -44), 2.0, 8, Color.WHITE))
			_eye_normal_node.add_child(_make_circle_poly(Vector2(12, -44), 2.0, 8, Color.WHITE))
			_add_outlined_poly(_eye_normal_node, PackedVector2Array([Vector2(-9, -27), Vector2(9, -27), Vector2(6, -20), Vector2(-6, -20)]), Color("#e11d48"), 1.8)
		else:
			# female_smirk (ยิ้มมุมปาก + ขนตางอน)
			_add_outlined_poly(_eye_normal_node, PackedVector2Array([Vector2(-22, -54), Vector2(-8, -51), Vector2(-9, -49), Vector2(-23, -52)]), OUTLINE_COLOR, 0.8)
			_add_outlined_poly(_eye_normal_node, PackedVector2Array([Vector2(22, -54), Vector2(8, -51), Vector2(9, -49), Vector2(23, -52)]), OUTLINE_COLOR, 0.8)
			_add_outlined_poly(_eye_normal_node, PackedVector2Array([Vector2(-21, -48), Vector2(-7, -48), Vector2(-7, -35), Vector2(-21, -35)]), Color.WHITE, 2.0)
			_add_outlined_poly(_eye_normal_node, PackedVector2Array([Vector2(7, -48), Vector2(21, -48), Vector2(21, -35), Vector2(7, -35)]), Color.WHITE, 2.0)
			_add_outlined_poly(_eye_normal_node, PackedVector2Array([Vector2(-16, -45), Vector2(-10, -45), Vector2(-10, -38), Vector2(-16, -38)]), OUTLINE_COLOR, 1.0)
			_add_outlined_poly(_eye_normal_node, PackedVector2Array([Vector2(10, -45), Vector2(16, -45), Vector2(16, -38), Vector2(10, -38)]), OUTLINE_COLOR, 1.0)
			_eye_normal_node.add_child(_make_circle_poly(Vector2(-14, -43), 1.6, 8, Color.WHITE))
			_eye_normal_node.add_child(_make_circle_poly(Vector2(12, -43), 1.6, 8, Color.WHITE))
			_add_outlined_poly(_eye_normal_node, PackedVector2Array([Vector2(-9, -25), Vector2(12, -28), Vector2(9, -21), Vector2(-6, -21)]), Color("#be123c"), 1.8)

		# Eyelashes for female Kunio style
		var lash_l := Line2D.new()
		lash_l.points = PackedVector2Array([Vector2(-21, -48), Vector2(-25, -51)])
		lash_l.width = 2.4
		lash_l.default_color = OUTLINE_COLOR
		_eye_normal_node.add_child(lash_l)
		var lash_r := Line2D.new()
		lash_r.points = PackedVector2Array([Vector2(21, -48), Vector2(25, -51)])
		lash_r.width = 2.4
		lash_r.default_color = OUTLINE_COLOR
		_eye_normal_node.add_child(lash_r)
	else:
		# Male Kunio eyes & expressions
		if face_style == "male_scowl":
			_add_outlined_poly(_eye_normal_node, PackedVector2Array([Vector2(-26, -58), Vector2(-5, -48), Vector2(-7, -44), Vector2(-27, -53)]), OUTLINE_COLOR, 1.0)
			_add_outlined_poly(_eye_normal_node, PackedVector2Array([Vector2(26, -58), Vector2(5, -48), Vector2(7, -44), Vector2(27, -53)]), OUTLINE_COLOR, 1.0)
		elif face_style == "male_cheeky":
			_add_outlined_poly(_eye_normal_node, PackedVector2Array([Vector2(-24, -55), Vector2(-7, -55), Vector2(-7, -51), Vector2(-24, -51)]), OUTLINE_COLOR, 1.0)
			_add_outlined_poly(_eye_normal_node, PackedVector2Array([Vector2(7, -55), Vector2(24, -55), Vector2(24, -51), Vector2(7, -51)]), OUTLINE_COLOR, 1.0)
		else:
			_add_outlined_poly(_eye_normal_node, PackedVector2Array([Vector2(-24, -56), Vector2(-6, -50), Vector2(-8, -46), Vector2(-26, -52)]), OUTLINE_COLOR, 1.0)
			_add_outlined_poly(_eye_normal_node, PackedVector2Array([Vector2(24, -56), Vector2(6, -50), Vector2(8, -46), Vector2(26, -52)]), OUTLINE_COLOR, 1.0)

		_add_outlined_poly(_eye_normal_node, PackedVector2Array([Vector2(-22, -48), Vector2(-8, -48), Vector2(-8, -36), Vector2(-22, -36)]), Color.WHITE, 2.2)
		_add_outlined_poly(_eye_normal_node, PackedVector2Array([Vector2(8, -48), Vector2(22, -48), Vector2(22, -36), Vector2(8, -36)]), Color.WHITE, 2.2)
		_add_outlined_poly(_eye_normal_node, PackedVector2Array([Vector2(-15, -45), Vector2(-10, -45), Vector2(-10, -39), Vector2(-15, -39)]), OUTLINE_COLOR, 1.0)
		_add_outlined_poly(_eye_normal_node, PackedVector2Array([Vector2(10, -45), Vector2(15, -45), Vector2(15, -39), Vector2(10, -39)]), OUTLINE_COLOR, 1.0)

		if face_style == "male_cheeky":
			_add_outlined_poly(_eye_normal_node, PackedVector2Array([Vector2(-14, -27), Vector2(14, -27), Vector2(10, -19), Vector2(-10, -19)]), Color("#7f1d1d"), 2.0)
		else:
			_add_outlined_poly(_eye_normal_node, PackedVector2Array([Vector2(-12, -26), Vector2(14, -28), Vector2(10, -21), Vector2(-8, -21)]), Color("#7f1d1d"), 2.0)

	# Shocked Kunio expression (shared over-the-top wide eyes + O-mouth)
	_eye_shock_node = Node2D.new()
	_eye_shock_node.visible = false
	head_holder.add_child(_eye_shock_node)
	_add_outlined_poly(_eye_shock_node, PackedVector2Array([Vector2(-26, -54), Vector2(-6, -54), Vector2(-6, -34), Vector2(-26, -34)]), Color.WHITE, 2.6)
	_add_outlined_poly(_eye_shock_node, PackedVector2Array([Vector2(6, -54), Vector2(26, -54), Vector2(26, -34), Vector2(6, -34)]), Color.WHITE, 2.6)
	_add_outlined_poly(_eye_shock_node, PackedVector2Array([Vector2(-18, -46), Vector2(-14, -46), Vector2(-14, -42), Vector2(-18, -42)]), OUTLINE_COLOR, 1.0)
	_add_outlined_poly(_eye_shock_node, PackedVector2Array([Vector2(14, -46), Vector2(18, -46), Vector2(18, -42), Vector2(14, -42)]), OUTLINE_COLOR, 1.0)
	_add_outlined_poly(_eye_shock_node, PackedVector2Array([Vector2(-10, -29), Vector2(10, -29), Vector2(12, -17), Vector2(-12, -17)]), Color("#7f1d1d"), 2.5)


func _rebuild_hair_visual() -> void:
	var hair_holder: Node2D = _placeholder_groups["hair"]
	_clear_holder(hair_holder)

	var hair_aura := _make_circle_poly(Vector2(2, -76), 28.0, 14, Color(0, 0, 0, 0))
	hair_aura.visible = false
	hair_holder.add_child(hair_aura)
	_aura_polygons["hair"] = hair_aura

	var hair_style: String = str(_part_styles.get("hair", "female_bob" if _is_feminine_gender() else "male_pompadour"))
	if hair_style == "queen_wave" or hair_style == "queen_beehive":
		hair_style = "female_wavy"
	elif hair_style == "tomdee_slick":
		hair_style = "male_pompadour"
	var base_hair_col: Color = HAIR_DARK_BASE
	if _current_gender == "female":
		base_hair_col = HAIR_CHESTNUT_BASE
	elif _current_gender == "queen":
		base_hair_col = Color("#581c87")
	elif _current_gender == "tomdee":
		base_hair_col = Color("#1e293b")
	var tint_list: Array = []

	match hair_style:
		"female_bob":
			# Retro 2499 bob cut framing both cheeks + gold hairpin
			var main_bob := _add_outlined_poly(
				hair_holder,
				PackedVector2Array([
					Vector2(-38, -26), Vector2(-39, -62), Vector2(-28, -82),
					Vector2(0, -86), Vector2(28, -82), Vector2(39, -62),
					Vector2(38, -26), Vector2(28, -26), Vector2(28, -58),
					Vector2(10, -64), Vector2(-10, -64), Vector2(-28, -58),
					Vector2(-28, -26),
				]),
				base_hair_col,
				3.2
			)
			tint_list.append(main_bob)
			_add_outlined_poly(hair_holder, PackedVector2Array([Vector2(16, -68), Vector2(28, -64), Vector2(26, -59), Vector2(14, -63)]), FEMALE_ACCENT_GOLD, 1.6)
		"female_wavy":
			# Retro 1956 voluminous wavy curls
			var wavy_top := _add_outlined_poly(
				hair_holder,
				PackedVector2Array([
					Vector2(-42, -20), Vector2(-46, -42), Vector2(-42, -66),
					Vector2(-26, -86), Vector2(0, -90), Vector2(26, -86),
					Vector2(42, -66), Vector2(46, -42), Vector2(42, -20),
					Vector2(29, -24), Vector2(30, -56), Vector2(12, -65),
					Vector2(-12, -65), Vector2(-30, -56), Vector2(-29, -24),
				]),
				base_hair_col,
				3.2
			)
			tint_list.append(wavy_top)
		"female_ponytail":
			# Cheeky high ponytail + red retro ribbon
			var pony_tail := _add_outlined_poly(
				hair_holder,
				PackedVector2Array([
					Vector2(20, -78), Vector2(44, -84), Vector2(52, -56),
					Vector2(40, -34), Vector2(30, -48), Vector2(32, -66),
				]),
				base_hair_col,
				3.0
			)
			var pony_top := _add_outlined_poly(
				hair_holder,
				PackedVector2Array([
					Vector2(-36, -58), Vector2(-32, -80), Vector2(0, -86),
					Vector2(32, -80), Vector2(36, -58), Vector2(18, -64),
					Vector2(0, -60), Vector2(-18, -64),
				]),
				base_hair_col,
				3.2
			)
			tint_list.append(pony_tail)
			tint_list.append(pony_top)
			_add_outlined_poly(hair_holder, PackedVector2Array([Vector2(18, -82), Vector2(30, -86), Vector2(32, -74), Vector2(20, -72)]), Color("#e11d48"), 1.8)
		"male_slick":
			# Slicked-back 1956 brillantine hair
			var slick := _add_outlined_poly(
				hair_holder,
				PackedVector2Array([
					Vector2(-36, -62), Vector2(-34, -80), Vector2(-10, -86),
					Vector2(22, -84), Vector2(38, -72), Vector2(35, -60),
					Vector2(12, -68), Vector2(-16, -68),
				]),
				base_hair_col,
				3.4
			)
			tint_list.append(slick)
		"male_spiky":
			# Rebellious spiky retro cut
			var spiky := _add_outlined_poly(
				hair_holder,
				PackedVector2Array([
					Vector2(-38, -60), Vector2(-36, -84), Vector2(-22, -76),
					Vector2(-14, -96), Vector2(0, -80), Vector2(12, -96),
					Vector2(22, -78), Vector2(38, -86), Vector2(36, -60),
					Vector2(12, -67), Vector2(-14, -67),
				]),
				base_hair_col,
				3.4
			)
			tint_list.append(spiky)
		_:
			# Default male_pompadour (Retro 1956 pompadour!)
			var pomp := _add_outlined_poly(
				hair_holder,
				PackedVector2Array([
					Vector2(-38, -64), Vector2(-34, -84), Vector2(-8, -94),
					Vector2(26, -92), Vector2(44, -76), Vector2(36, -62),
					Vector2(14, -68), Vector2(-18, -68),
				]),
				base_hair_col,
				3.5
			)
			tint_list.append(pomp)

	_rarity_tint_targets["hair"] = tint_list


func _make_holder(layer_name: String, parent_layer: Node2D) -> Node2D:
	var holder := Node2D.new()
	holder.name = "PlaceholderVisual"
	parent_layer.add_child(holder)
	_placeholder_groups[layer_name] = holder
	return holder


func _add_outlined_poly(parent_node: Node2D, pts: PackedVector2Array, fill_color: Color, outline_width: float) -> Polygon2D:
	var poly := Polygon2D.new()
	poly.polygon = pts
	poly.color = fill_color
	parent_node.add_child(poly)

	var line := Line2D.new()
	line.points = pts
	line.closed = true
	line.width = outline_width
	line.default_color = OUTLINE_COLOR
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	poly.add_child(line)
	return poly


func _make_circle_poly(center: Vector2, radius: float, segments: int, fill_color: Color) -> Polygon2D:
	var pts := PackedVector2Array()
	for i in range(segments):
		var angle: float = (TAU * float(i)) / float(segments)
		pts.append(center + Vector2(cos(angle) * radius, sin(angle) * radius))
	var poly := Polygon2D.new()
	poly.polygon = pts
	poly.color = fill_color
	return poly


func _build_bodyguard_silhouette(offset_pos: Vector2) -> Node2D:
	var bg := Node2D.new()
	bg.position = offset_pos
	var suit_col := Color(0.12, 0.16, 0.22, 0.82)
	_add_outlined_poly(bg, PackedVector2Array([Vector2(-14, -12), Vector2(14, -12), Vector2(16, 36), Vector2(-16, 36)]), suit_col, 2.0)
	_add_outlined_poly(bg, PackedVector2Array([Vector2(-12, -36), Vector2(12, -36), Vector2(12, -14), Vector2(-12, -14)]), suit_col, 2.0)
	_add_outlined_poly(bg, PackedVector2Array([Vector2(-10, -28), Vector2(10, -28), Vector2(10, -23), Vector2(-10, -23)]), Color("#fbbf24"), 1.0)
	return bg


func _load_appearance_texture(asset_id: String) -> Texture2D:
	var clean_id: String = asset_id.strip_edges()
	if clean_id.is_empty():
		return null
	if _appearance_tex_cache.has(clean_id):
		return _appearance_tex_cache[clean_id] as Texture2D
	var path: String = APPEARANCE_DIR + clean_id + ".webp"
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	_appearance_tex_cache[clean_id] = tex
	return tex


func _apply_appearance_textures() -> void:
	var face_tex: Texture2D = _load_appearance_texture(_base_face_id)
	var hair_tex: Texture2D = _load_appearance_texture(_base_hair_id)

	if layer_head_face != null:
		var f_slot: Sprite2D = layer_head_face.get_node_or_null("SpriteSlot") as Sprite2D
		if f_slot != null:
			f_slot.texture = face_tex
			f_slot.position = HEAD_SPRITE_POS
			f_slot.scale = HEAD_SPRITE_SCALE
			f_slot.centered = true
		if face_tex != null:
			layer_head_face.modulate = Color.WHITE
		else:
			var f_num: int = maxi(int(_base_face_id.get_slice("_", 2)), 1)
			layer_head_face.modulate = Color.WHITE.lerp(Color(1.0, 0.96, 0.92), float((f_num - 1) % 5) * 0.08)

	if layer_hair != null:
		var h_slot: Sprite2D = layer_hair.get_node_or_null("SpriteSlot") as Sprite2D
		if h_slot != null:
			h_slot.texture = hair_tex
			h_slot.position = HEAD_SPRITE_POS
			h_slot.scale = HEAD_SPRITE_SCALE
			h_slot.centered = true
		if hair_tex != null:
			layer_hair.modulate = Color.WHITE
		else:
			var h_num: int = maxi(int(_base_hair_id.get_slice("_", 2)), 1)
			var palette: Array[Color] = [
				Color.WHITE,
				Color("#e5e7eb"),
				Color("#fef3c7"),
				Color("#d6ccc2"),
				Color("#fed7aa"),
				Color("#cbd5e1"),
			]
			layer_hair.modulate = palette[(h_num - 1) % palette.size()]

	_sync_sprite_slot_visibility()


func set_base_appearance(face_base_id: String, hair_base_id: String) -> void:
	_base_face_id = face_base_id if not face_base_id.is_empty() else _base_face_id
	_base_hair_id = hair_base_id if not hair_base_id.is_empty() else _base_hair_id
	_apply_appearance_textures()


func get_base_face_id() -> String:
	return _base_face_id


func get_base_hair_id() -> String:
	return _base_hair_id

