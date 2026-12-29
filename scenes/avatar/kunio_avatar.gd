extends Node2D

## Reusable 2D Kunio-inspired 2-head-tall Paper-Doll Avatar component.
## Uses real layered 2D Sprite2D textures for all 4 genders (male, female, queen, tomdee),
## 10 base faces, 20 base hairs, tattoos, held equipment weapons, and glowing neck amulets.
## Pure layered Sprite2D paper-doll with zero placeholder geometry.

const APPEARANCE_DIR := "res://assets/appearance/"
const PARTS_DIR := "res://assets/parts/"
const BODY_SPRITE_POS := Vector2(0, 18)
const BODY_SPRITE_SCALE := Vector2(0.68, 0.68)
const HEAD_SPRITE_POS := Vector2(0, -54)
const HEAD_SPRITE_SCALE := Vector2(0.76, 0.76)
const WEAPON_SPRITE_POS := Vector2(30, -8)
const WEAPON_SPRITE_SCALE := Vector2(0.46, 0.46)
const WEAPON_SPRITE_ROT := 0.28
const AMULET_POS := Vector2(0, -9)

static var _tex_cache: Dictionary = {}
static var _glow_tex: Texture2D = null
static var _shadow_tex: Texture2D = null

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

@onready var shadow_sprite: Sprite2D = %ShadowSprite
@onready var boss_aura_glow: Sprite2D = %BossAuraGlow
@onready var body_sprite: Sprite2D = %BodySprite
@onready var tattoo_sprite: Sprite2D = %TattooSprite
@onready var face_sprite: Sprite2D = %FaceSprite
@onready var hair_sprite: Sprite2D = %HairSprite
@onready var amulet_glow: Sprite2D = %AmuletGlow
@onready var amulet_sprite: Sprite2D = %AmuletSprite
@onready var weapon_glow: Sprite2D = %WeaponGlow
@onready var weapon_sprite: Sprite2D = %WeaponSprite

var _layers_by_name: Dictionary = {}
var _anim_tween: Tween
var _aura_tween: Tween
var _amulet_tween: Tween
var _current_anim: String = "idle"
var _current_tier: int = 1
var _highest_rarity: String = "C"
var _highest_equipped_star: int = 1
var _star_spark_particles: CPUParticles2D = null
var _current_gender: String = "male"
var _base_face_id: String = "face_base_01"
var _base_hair_id: String = "hair_base_01"
var _equipped_weapon_data: Dictionary = {}
var _equipped_amulet_data: Dictionary = {}
var _equipped_drip_data: Dictionary = {}
var _equipped_flex_data: Dictionary = {}
var _drip_body_overlay: Sprite2D = null
var _drip_foot_overlay: Sprite2D = null
var _glasses_overlay: Sprite2D = null
var _flex_prop_sprite: Sprite2D = null
var _body_part_overlays: Dictionary = {}
var _body_part_visuals_state: Dictionary = {}
var _body_part_aura_glow: Sprite2D = null
var _body_part_aura_tween: Tween = null
var _highest_body_part_rarity: String = "C"
var _pending_state: Dictionary = {}
var _pending_anim: String = ""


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
	_ensure_procedural_soft_textures()
	_setup_sprite_defaults()
	layer_tattoo.visible = false
	layer_charm.visible = false
	layer_weapon.visible = false
	_apply_body_texture()
	_apply_appearance_textures()
	_sync_sprite_slot_visibility()
	if not _pending_state.is_empty():
		var st_copy: Dictionary = _pending_state
		_pending_state = {}
		apply_from_state(st_copy)
	if not _pending_anim.is_empty():
		var a_name: String = _pending_anim
		_pending_anim = ""
		if a_name == "walk":
			play_walk()
		elif a_name == "shock":
			play_shock()
		elif a_name == "raise_weapon":
			play_raise_weapon()
		else:
			play_idle()
	else:
		play_idle()


func _ensure_procedural_soft_textures() -> void:
	if _glow_tex == null:
		var grad := Gradient.new()
		grad.set_offset(0, 0.0)
		grad.set_color(0, Color(1.0, 1.0, 1.0, 0.95))
		grad.set_offset(1, 1.0)
		grad.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
		var gtex := GradientTexture2D.new()
		gtex.gradient = grad
		gtex.width = 96
		gtex.height = 96
		gtex.fill = GradientTexture2D.FILL_RADIAL
		gtex.fill_from = Vector2(0.5, 0.5)
		gtex.fill_to = Vector2(0.5, 0.0)
		_glow_tex = gtex

	if _shadow_tex == null:
		var sgrad := Gradient.new()
		sgrad.set_offset(0, 0.0)
		sgrad.set_color(0, Color(0.0, 0.0, 0.0, 0.34))
		sgrad.set_offset(1, 1.0)
		sgrad.set_color(1, Color(0.0, 0.0, 0.0, 0.0))
		var stex := GradientTexture2D.new()
		stex.gradient = sgrad
		stex.width = 96
		stex.height = 36
		stex.fill = GradientTexture2D.FILL_RADIAL
		stex.fill_from = Vector2(0.5, 0.5)
		stex.fill_to = Vector2(0.5, 0.0)
		_shadow_tex = stex


func _setup_sprite_defaults() -> void:
	# Patch J: Strict 0..6 layer z_index hierarchy (stays strictly under StageOverlay z_index=20)
	# Layer 0: aura_back
	if layer_flex_aura_bodyguard != null:
		layer_flex_aura_bodyguard.z_index = 0
	# Layer 1: body_base + leg_overlay (+ drip_foot_overlay)
	if layer_body_base != null:
		layer_body_base.z_index = 1
	if layer_leg != null:
		layer_leg.z_index = 1
	# Layer 2: tattoo_overlay + drip_body_overlay
	if layer_tattoo != null:
		layer_tattoo.z_index = 2
	# Layer 3: head_base + face_base + custom_face_mask + face_overlay
	if layer_head_face != null:
		layer_head_face.z_index = 3
	if layer_custom_face_mask != null:
		layer_custom_face_mask.z_index = 3
	# Layer 4: hair_overlay
	if layer_hair != null:
		layer_hair.z_index = 4
	# Layer 6: arm_overlay + hand_overlay + amulet_held + weapon_held + flex_overlay
	if layer_arm != null:
		layer_arm.z_index = 6
	if layer_hand != null:
		layer_hand.z_index = 6
	if layer_charm != null:
		layer_charm.z_index = 6
	if layer_weapon != null:
		layer_weapon.z_index = 6

	if shadow_sprite != null:
		shadow_sprite.texture = _shadow_tex
		shadow_sprite.position = Vector2(0, 56)
		shadow_sprite.scale = Vector2(0.85, 0.65)
	if boss_aura_glow != null:
		boss_aura_glow.texture = _glow_tex
		boss_aura_glow.position = Vector2(0, -12)
		boss_aura_glow.scale = Vector2(1.75, 1.85)
		boss_aura_glow.visible = false
	if body_sprite != null:
		body_sprite.position = BODY_SPRITE_POS
		body_sprite.scale = BODY_SPRITE_SCALE
		body_sprite.centered = true
	if face_sprite != null:
		face_sprite.position = HEAD_SPRITE_POS
		face_sprite.scale = HEAD_SPRITE_SCALE
		face_sprite.centered = true
	if hair_sprite != null:
		hair_sprite.position = HEAD_SPRITE_POS
		hair_sprite.scale = HEAD_SPRITE_SCALE
		hair_sprite.centered = true
	if amulet_glow != null:
		amulet_glow.texture = _glow_tex
		amulet_glow.position = AMULET_POS
		amulet_glow.scale = Vector2(0.45, 0.45)
	if amulet_sprite != null:
		amulet_sprite.position = AMULET_POS
		amulet_sprite.scale = Vector2(0.22, 0.22)
		amulet_sprite.centered = true
	if weapon_glow != null:
		weapon_glow.texture = _glow_tex
		weapon_glow.position = WEAPON_SPRITE_POS
		weapon_glow.scale = Vector2(0.65, 0.65)
		weapon_glow.visible = false
	if weapon_sprite != null:
		weapon_sprite.position = WEAPON_SPRITE_POS
		weapon_sprite.scale = WEAPON_SPRITE_SCALE
		weapon_sprite.rotation = WEAPON_SPRITE_ROT
		weapon_sprite.centered = true

	# Layer 2: drip_body_overlay (jackets/shirts/suits over torso)
	if _drip_body_overlay == null and rig != null:
		_drip_body_overlay = Sprite2D.new()
		_drip_body_overlay.name = "drip_body_overlay"
		_drip_body_overlay.position = Vector2(0, 10)
		_drip_body_overlay.scale = Vector2(0.48, 0.46)
		_drip_body_overlay.z_index = 2
		_drip_body_overlay.centered = true
		_drip_body_overlay.visible = false
		rig.add_child(_drip_body_overlay)

	# Layer 1: drip_foot_overlay (sandals/sneakers/loafers over feet)
	if _drip_foot_overlay == null and layer_leg != null:
		_drip_foot_overlay = Sprite2D.new()
		_drip_foot_overlay.name = "drip_foot_overlay"
		_drip_foot_overlay.position = Vector2(0, 48)
		_drip_foot_overlay.scale = Vector2(0.42, 0.36)
		_drip_foot_overlay.z_index = 0
		_drip_foot_overlay.centered = true
		_drip_foot_overlay.visible = false
		layer_leg.add_child(_drip_foot_overlay)

	# Layer 5: glasses_overlay (sunglasses/eyewear right over eyes, strictly above hair/face)
	if _glasses_overlay == null and rig != null:
		_glasses_overlay = Sprite2D.new()
		_glasses_overlay.name = "glasses_overlay"
		_glasses_overlay.position = Vector2(0, -45)
		_glasses_overlay.scale = Vector2(0.50, 0.50)
		_glasses_overlay.z_index = 5
		_glasses_overlay.centered = true
		_glasses_overlay.visible = false
		rig.add_child(_glasses_overlay)

	# Layer 6: flex_overlay (pet/vehicle/prop beside player)
	if _flex_prop_sprite == null and rig != null:
		_flex_prop_sprite = Sprite2D.new()
		_flex_prop_sprite.name = "flex_overlay"
		_flex_prop_sprite.position = Vector2(-46, 22)
		_flex_prop_sprite.scale = Vector2(0.40, 0.40)
		_flex_prop_sprite.z_index = 6
		_flex_prop_sprite.centered = true
		_flex_prop_sprite.visible = false
		rig.add_child(_flex_prop_sprite)

	if _star_spark_particles == null and layer_flex_aura_bodyguard != null:
		_star_spark_particles = CPUParticles2D.new()
		_star_spark_particles.name = "StarAuraSparks"
		_star_spark_particles.position = Vector2(0, -14)
		_star_spark_particles.emitting = false
		_star_spark_particles.amount = 14
		_star_spark_particles.lifetime = 0.85
		_star_spark_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
		_star_spark_particles.emission_sphere_radius = 44.0
		_star_spark_particles.direction = Vector2(0, -1)
		_star_spark_particles.spread = 110.0
		_star_spark_particles.gravity = Vector2(0, -25)
		_star_spark_particles.initial_velocity_min = 12.0
		_star_spark_particles.initial_velocity_max = 36.0
		_star_spark_particles.scale_amount_min = 2.0
		_star_spark_particles.scale_amount_max = 4.5
		_star_spark_particles.color = Color("#38BDF8")
		layer_flex_aura_bodyguard.add_child(_star_spark_particles)
	_ensure_body_part_overlays()


func _ensure_body_part_overlays() -> void:
	if _body_part_aura_glow == null and layer_flex_aura_bodyguard != null:
		_body_part_aura_glow = Sprite2D.new()
		_body_part_aura_glow.name = "BodyPartAuraGlow"
		_body_part_aura_glow.texture = _glow_tex
		_body_part_aura_glow.position = Vector2(0, -10)
		_body_part_aura_glow.scale = Vector2(1.55, 1.65)
		_body_part_aura_glow.visible = false
		layer_flex_aura_bodyguard.add_child(_body_part_aura_glow)

	var slot_parents: Dictionary = {
		"arm": {"parent": layer_arm, "name": "arm_overlay", "pos": BODY_SPRITE_POS, "scale": BODY_SPRITE_SCALE, "z": 0},
		"hand": {"parent": layer_hand, "name": "hand_overlay", "pos": Vector2(18, 6), "scale": Vector2(0.26, 0.26), "z": 0},
		"leg": {"parent": layer_leg, "name": "leg_overlay", "pos": Vector2(0, 46), "scale": Vector2(0.42, 0.42), "z": 0},
		"face": {"parent": layer_head_face, "name": "face_overlay", "pos": Vector2(0, -45), "scale": Vector2(0.44, 0.44), "z": 0},
		"hair": {"parent": layer_hair, "name": "hair_overlay", "pos": Vector2(0, -72), "scale": Vector2(0.56, 0.56), "z": 0},
		"tattoo": {"parent": layer_tattoo, "name": "tattoo_overlay", "pos": Vector2(0, 6), "scale": Vector2(0.28, 0.28), "z": 0},
	}
	for slot_id in slot_parents.keys():
		if _body_part_overlays.has(slot_id) and is_instance_valid(_body_part_overlays[slot_id]):
			continue
		var spec: Dictionary = slot_parents[slot_id] as Dictionary
		var pnode: Node2D = spec["parent"] as Node2D
		if pnode == null:
			continue
		var spr := Sprite2D.new()
		spr.name = str(spec["name"])
		spr.position = spec["pos"] as Vector2
		spr.scale = spec["scale"] as Vector2
		spr.z_index = int(spec["z"])
		spr.centered = true
		spr.visible = false
		pnode.add_child(spr)
		_body_part_overlays[slot_id] = spr


func get_body_part_overlay(slot_id: String) -> Sprite2D:
	return _body_part_overlays.get(slot_id.strip_edges().to_lower(), null) as Sprite2D


func get_glasses_overlay() -> Sprite2D:
	return _glasses_overlay


func get_drip_body_overlay() -> Sprite2D:
	return _drip_body_overlay


func get_drip_foot_overlay() -> Sprite2D:
	return _drip_foot_overlay


func get_flex_overlay() -> Sprite2D:
	return _flex_prop_sprite


func refresh_avatar_visuals(player_state: Dictionary = {}) -> void:
	if not player_state.is_empty():
		apply_from_state(player_state)
	else:
		var sm: Node = get_node_or_null("/root/SaveManager")
		if sm != null and sm.get("state") is Dictionary:
			apply_from_state(sm.get("state") as Dictionary)


func get_equipped_body_part_visuals() -> Dictionary:
	return _body_part_visuals_state.duplicate(true)


func get_gender() -> String:
	return _current_gender


func is_tattoo_visible() -> bool:
	return layer_tattoo != null and layer_tattoo.visible


func _normalize_gender(gender: String) -> String:
	var clean: String = gender.strip_edges().to_lower()
	if clean in ["male", "female", "queen", "tomdee"]:
		return clean
	return "male"


func set_gender(gender: String) -> void:
	var clean_gender: String = _normalize_gender(gender)
	if _current_gender == clean_gender and body_sprite != null and body_sprite.texture != null:
		return
	_current_gender = clean_gender
	_apply_body_texture()


func set_layer_texture(layer_name: String, tex: Texture2D) -> void:
	if not _layers_by_name.has(layer_name):
		return
	var layer_node: Node2D = _layers_by_name[layer_name]
	var slot: Sprite2D = layer_node.get_node_or_null("SpriteSlot") as Sprite2D
	if slot != null:
		slot.texture = tex
	_sync_sprite_slot_visibility()


func _sync_sprite_slot_visibility() -> void:
	if body_sprite != null and layer_body_base != null:
		var slot: Sprite2D = layer_body_base.get_node_or_null("SpriteSlot") as Sprite2D
		body_sprite.visible = (slot == null or slot.texture == null)
	if face_sprite != null and layer_head_face != null:
		var fslot: Sprite2D = layer_head_face.get_node_or_null("SpriteSlot") as Sprite2D
		face_sprite.visible = (fslot == null or fslot.texture == null)
	if hair_sprite != null and layer_hair != null:
		var hslot: Sprite2D = layer_hair.get_node_or_null("SpriteSlot") as Sprite2D
		hair_sprite.visible = (hslot == null or hslot.texture == null)
	if weapon_sprite != null and layer_weapon != null:
		var wslot: Sprite2D = layer_weapon.get_node_or_null("SpriteSlot") as Sprite2D
		weapon_sprite.visible = (wslot == null or wslot.texture == null)


func apply_from_state(player_state: Dictionary) -> void:
	_current_gender = _normalize_gender(str(player_state.get("gender", "male")))
	if player_state.has("base_face_id") and not str(player_state.get("base_face_id", "")).strip_edges().is_empty():
		_base_face_id = str(player_state.get("base_face_id", _base_face_id))
	if player_state.has("base_hair_id") and not str(player_state.get("base_hair_id", "")).strip_edges().is_empty():
		_base_hair_id = str(player_state.get("base_hair_id", _base_hair_id))
	if not is_node_ready():
		_pending_state = player_state.duplicate(true)
		return

	var tier_num: int = int(player_state.get("tier", 1))
	set_tier(tier_num)

	var body_parts_var: Variant = player_state.get("body_parts", {})
	var body_parts: Dictionary = body_parts_var as Dictionary if body_parts_var is Dictionary else {}
	var max_rank: int = 0
	var max_rarity: String = "C"
	var max_bp_rank: int = 0
	var max_bp_rarity: String = "C"

	_ensure_body_part_overlays()
	_body_part_visuals_state.clear()

	for slot_id in ["arm", "hand", "leg", "face", "hair"]:
		var part_entry: Variant = body_parts.get(slot_id, {})
		var part_dict: Dictionary = part_entry as Dictionary if part_entry is Dictionary else {}
		if not part_dict.is_empty():
			var r: String = str(part_dict.get("rarity", "C")).strip_edges().to_upper()
			_apply_body_part_overlay(slot_id, part_dict)
			var rank: int = _rarity_rank(r)
			if rank > max_rank:
				max_rank = rank
				max_rarity = r
			if rank > max_bp_rank:
				max_bp_rank = rank
				max_bp_rarity = r
		else:
			_apply_body_part_overlay(slot_id, {})

	# Null-safe tattoo handling: hide tattoo layer cleanly if null or empty
	var tattoo_entry: Variant = body_parts.get("tattoo", null)
	if tattoo_entry == null or not (tattoo_entry is Dictionary) or (tattoo_entry as Dictionary).is_empty():
		layer_tattoo.visible = false
		_apply_body_part_overlay("tattoo", {})
	else:
		var tattoo_dict: Dictionary = tattoo_entry as Dictionary
		var has_tattoo_data: bool = not str(tattoo_dict.get("id", "")).is_empty() \
			or float(tattoo_dict.get("bonus_pct", 0.0)) > 0.0 \
			or not str(tattoo_dict.get("rarity", "")).is_empty()
		layer_tattoo.visible = has_tattoo_data
		if has_tattoo_data:
			var t_rarity: String = str(tattoo_dict.get("rarity", "C")).strip_edges().to_upper()
			_apply_tattoo_texture(t_rarity)
			_apply_body_part_overlay("tattoo", tattoo_dict)
			var t_rank: int = _rarity_rank(t_rarity)
			if t_rank > max_rank:
				max_rank = t_rank
				max_rarity = t_rarity
			if t_rank > max_bp_rank:
				max_bp_rank = t_rank
				max_bp_rarity = t_rarity
		else:
			_apply_body_part_overlay("tattoo", {})

	var equip_var: Variant = player_state.get("equipment", {})
	var equip_dict: Dictionary = equip_var as Dictionary if equip_var is Dictionary else {}
	var max_star: int = 1
	var now_ts: int = int(Time.get_unix_time_from_system())
	for slot_id in ["weapon", "amulet", "drip", "flex"]:
		var item_entry: Variant = equip_dict.get(slot_id, {})
		if slot_id == "amulet" and (not (item_entry is Dictionary) or (item_entry as Dictionary).is_empty()):
			item_entry = equip_dict.get("charm", {})
		if item_entry is Dictionary and not (item_entry as Dictionary).is_empty():
			var item_dict: Dictionary = item_entry
			set_equipment(slot_id, item_dict)
			var is_broken: bool = int(item_dict.get("broken_until_ts", 0)) > now_ts
			if not is_broken:
				var star_lv: int = clampi(int(item_dict.get("star", 1)), 1, 5)
				if star_lv > max_star:
					max_star = star_lv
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

	_apply_body_texture()
	_apply_appearance_textures()
	_highest_rarity = max_rarity
	_highest_body_part_rarity = max_bp_rarity
	_highest_equipped_star = max_star
	_update_global_aura()
	_update_body_part_aura()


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
				slot.position = Vector2(0, -50)
				var max_dim: float = float(maxi(1, maxi(img.get_width(), img.get_height())))
				var scale_f: float = 54.0 / max_dim
				slot.scale = Vector2(scale_f, scale_f)
		else:
			slot.texture = null
	_sync_sprite_slot_visibility()


func set_tier(tier: int) -> void:
	_current_tier = tier
	_update_global_aura()


func set_body_part(slot_id: String, part_data: Variant) -> void:
	_ensure_body_part_overlays()
	var clean_slot: String = slot_id.strip_edges().to_lower()
	if clean_slot == "tattoo":
		if part_data == null or not (part_data is Dictionary) or (part_data as Dictionary).is_empty():
			layer_tattoo.visible = false
			_apply_body_part_overlay("tattoo", {})
			return
		layer_tattoo.visible = true
		var t_rar: String = str((part_data as Dictionary).get("rarity", "C")).strip_edges().to_upper()
		_apply_tattoo_texture(t_rar)
		_apply_body_part_overlay("tattoo", part_data as Dictionary)
	else:
		var pd: Dictionary = part_data as Dictionary if (part_data is Dictionary) else {}
		_apply_body_part_overlay(clean_slot, pd)
	_recompute_highest_body_part_rarity()
	_update_body_part_aura()


func _apply_body_part_overlay(slot_id: String, part_data: Dictionary) -> void:
	var spr: Sprite2D = _body_part_overlays.get(slot_id, null) as Sprite2D
	if spr == null or not is_instance_valid(spr):
		return
	if part_data.is_empty():
		spr.texture = null
		spr.visible = false
		_body_part_visuals_state.erase(slot_id)
		return
	var rar: String = str(part_data.get("rarity", "C")).strip_edges().to_upper()
	var vis: Dictionary = ConfigManager.get_body_part_visual_info(slot_id, rar)
	var ov_path: String = str(part_data.get("overlay_path", vis.get("overlay_path", ""))).strip_edges()
	var vtier: String = str(vis.get("visual_tier", "basic"))
	var aura_col_hex: String = str(part_data.get("aura_color", vis.get("aura_color", "#94A3B8")))
	# Patch L: Always use fitted dual-forearm wrap/aura overlays for arm_overlay so character never sprouts a 3rd arm!
	if slot_id == "arm":
		var fitted_wrap_path: String = "res://assets/sprites/body_parts/arm_wrap_%s.webp" % vtier
		if ResourceLoader.exists(fitted_wrap_path):
			ov_path = fitted_wrap_path
	var tex: Texture2D = _load_cached_texture(ov_path)
	spr.texture = tex
	spr.visible = (tex != null)
	if slot_id == "tattoo" and tattoo_sprite != null:
		# Avoid double-drawing tattoo_sprite underneath tattoo_overlay
		tattoo_sprite.visible = (tex == null)

	# Tune per-slot & per-tier alignment on the 128x128 Kunio paper-doll proportions
	match slot_id:
		"arm":
			spr.position = BODY_SPRITE_POS
			spr.scale = BODY_SPRITE_SCALE
			spr.modulate = Color(1.06, 1.04, 0.96, 1.0) if vtier == "legend" else Color.WHITE
		"hand":
			if vtier == "basic":
				# Base body sprites already draw Kunio hands/fists; hide disembodied hand_basic fist icon
				spr.visible = false
			else:
				spr.position = Vector2(18, 6)
				spr.scale = Vector2(0.28, 0.28) if vtier == "legend" else Vector2(0.25, 0.25)
				spr.modulate = Color(1.08, 1.04, 0.94, 1.0) if vtier == "legend" else Color.WHITE
		"leg":
			if vtier == "basic":
				# Patch M.1.1: Base body WebPs already draw red Kunio sneakers; hide leg_basic
				# thumbnail so stray blue flip-flop never peeks behind right foot!
				spr.visible = false
			else:
				spr.position = Vector2(0, 47)
				spr.scale = Vector2(0.46, 0.44) if vtier == "legend" else Vector2(0.42, 0.40)
				spr.modulate = Color.WHITE
		"face":
			if vtier == "basic":
				# Base face_base_01..10 sprites already draw matching eyebrows; hide stray angry brows
				spr.visible = false
			elif vtier == "cool":
				spr.position = Vector2(14, -36)
				spr.scale = Vector2(0.20, 0.20)
			elif vtier == "epic":
				spr.position = Vector2(0, -45)
				spr.scale = Vector2(0.48, 0.46)
			elif vtier == "legend":
				spr.position = Vector2(0, -45)
				spr.scale = Vector2(0.52, 0.50)
			spr.modulate = Color.WHITE
		"hair":
			if vtier == "legend":
				# Golden Thai flame crown sits cleanly above the player's chosen hairstyle
				spr.position = Vector2(0, -86)
				spr.scale = Vector2(0.54, 0.54)
			else:
				# HairSprite already renders the player's chosen hair_base_01..20;
				# hide basic/cool/epic full-wig icons so hair NEVER double-stacks!
				spr.visible = false
			spr.modulate = Color.WHITE
		"tattoo":
			spr.position = Vector2(0, 6)
			spr.scale = Vector2(0.34, 0.34) if vtier == "legend" else Vector2(0.28, 0.28)
			spr.modulate = Color(1.0, 1.0, 1.0, 0.92 if vtier == "legend" else 0.86)

	_body_part_visuals_state[slot_id] = {
		"rarity": rar,
		"visual_tier": vtier,
		"overlay_path": ov_path,
		"aura_color": aura_col_hex,
	}


func _recompute_highest_body_part_rarity() -> void:
	var best_rank: int = 0
	var best_r: String = "C"
	for sid in _body_part_visuals_state.keys():
		var st: Dictionary = _body_part_visuals_state[sid] as Dictionary
		var r: String = str(st.get("rarity", "C"))
		var rk: int = _rarity_rank(r)
		if rk > best_rank:
			best_rank = rk
			best_r = r
	_highest_body_part_rarity = best_r


func _update_body_part_aura() -> void:
	if _body_part_aura_tween != null and _body_part_aura_tween.is_valid():
		_body_part_aura_tween.kill()
	_body_part_aura_tween = null
	if _body_part_aura_glow == null:
		return
	var bp_rank: int = _rarity_rank(_highest_body_part_rarity)
	if bp_rank < 2:
		_body_part_aura_glow.visible = false
		return
	var base_col: Color = ConfigManager.get_rarity_color(_highest_body_part_rarity)
	var peak_col: Color = base_col.lightened(0.28)
	base_col.a = 0.28 if bp_rank == 2 else (0.42 if bp_rank == 3 else 0.54)
	peak_col.a = 0.48 if bp_rank == 2 else (0.68 if bp_rank == 3 else 0.82)
	_body_part_aura_glow.visible = true
	_body_part_aura_glow.modulate = base_col
	_body_part_aura_glow.scale = Vector2(1.50, 1.62)
	if DisplayServer.get_name() != "headless":
		var period: float = 0.65 if bp_rank == 2 else (0.48 if bp_rank == 3 else 0.34)
		_body_part_aura_tween = create_tween().set_loops()
		_body_part_aura_tween.tween_property(_body_part_aura_glow, "modulate", peak_col, period).set_trans(Tween.TRANS_SINE)
		_body_part_aura_tween.parallel().tween_property(_body_part_aura_glow, "scale", Vector2(1.74, 1.86), period).set_trans(Tween.TRANS_SINE)
		_body_part_aura_tween.tween_property(_body_part_aura_glow, "modulate", base_col, period).set_trans(Tween.TRANS_SINE)
		_body_part_aura_tween.parallel().tween_property(_body_part_aura_glow, "scale", Vector2(1.48, 1.60), period).set_trans(Tween.TRANS_SINE)


func set_equipment(slot_id: String, item_data: Dictionary) -> void:
	var has_item: bool = not item_data.is_empty()
	var rarity: String = str(item_data.get("rarity", "C")).strip_edges().to_upper()
	var norm_slot: String = "amulet" if slot_id == "charm" else slot_id

	match norm_slot:
		"weapon":
			_equipped_weapon_data = item_data.duplicate(true) if has_item else {}
			layer_weapon.visible = has_item
			if has_item and weapon_sprite != null:
				weapon_sprite.texture = _resolve_equipment_texture("weapon", item_data)
				weapon_sprite.position = WEAPON_SPRITE_POS
				weapon_sprite.scale = WEAPON_SPRITE_SCALE
				weapon_sprite.rotation = WEAPON_SPRITE_ROT
			elif weapon_sprite != null:
				weapon_sprite.texture = null
			if weapon_glow != null:
				var glow_w: Color = ConfigManager.get_rarity_glow_color(rarity)
				weapon_glow.modulate = glow_w
				weapon_glow.visible = has_item and _rarity_rank(rarity) >= 2
		"amulet":
			_equipped_amulet_data = item_data.duplicate(true) if has_item else {}
			layer_charm.visible = has_item
			if _amulet_tween != null and _amulet_tween.is_valid():
				_amulet_tween.kill()
			_amulet_tween = null
			if has_item:
				if amulet_sprite != null:
					amulet_sprite.texture = _resolve_equipment_texture("amulet", item_data)
				var frame_info: Dictionary = ConfigManager.get_amulet_frame_info(rarity)
				var frame_style: String = str(item_data.get("frame_style", frame_info.get("style", "cord_plastic")))
				var frame_col: Color = Color(str(frame_info.get("border_color", "#f59e0b")))
				if amulet_glow != null:
					var base_scale := Vector2(0.42, 0.42)
					var glow_col: Color = Color(frame_col.r, frame_col.g, frame_col.b, 0.65)
					if frame_style == "ancient_gold_aura":
						base_scale = Vector2(0.68, 0.68)
						glow_col = Color(1.0, 0.88, 0.28, 0.92)
					elif frame_style == "diamond_gold_5baht":
						base_scale = Vector2(0.58, 0.58)
						glow_col = Color(0.99, 0.78, 0.18, 0.85)
					elif frame_style == "gold_frame":
						base_scale = Vector2(0.50, 0.50)
						glow_col = Color(0.96, 0.65, 0.08, 0.78)
					amulet_glow.modulate = glow_col
					amulet_glow.scale = base_scale
					amulet_glow.visible = true
					if frame_style in ["gold_frame", "diamond_gold_5baht", "ancient_gold_aura"]:
						_amulet_tween = create_tween().set_loops()
						_amulet_tween.tween_property(amulet_glow, "scale", base_scale * 1.18, 0.65).set_trans(Tween.TRANS_SINE)
						_amulet_tween.tween_property(amulet_glow, "scale", base_scale * 0.92, 0.65).set_trans(Tween.TRANS_SINE)
			else:
				if amulet_sprite != null:
					amulet_sprite.texture = null
				if amulet_glow != null:
					amulet_glow.visible = false
		"drip":
			_equipped_drip_data = item_data.duplicate(true) if has_item else {}
			# Always clear previous drip overlays cleanly before applying new item
			if _glasses_overlay != null:
				_glasses_overlay.texture = null
				_glasses_overlay.visible = false
			if _drip_body_overlay != null:
				_drip_body_overlay.texture = null
				_drip_body_overlay.visible = false
			if _drip_foot_overlay != null:
				_drip_foot_overlay.texture = null
				_drip_foot_overlay.visible = false
			if body_sprite != null:
				body_sprite.modulate = Color.WHITE

			if has_item:
				var drip_tex: Texture2D = _resolve_equipment_texture("drip", item_data)
				var drip_slot: String = _resolve_drip_sub_slot(item_data)
				match drip_slot:
					"glasses":
						if _glasses_overlay != null and drip_tex != null:
							_glasses_overlay.texture = drip_tex
							_glasses_overlay.position = Vector2(0, -45)
							_glasses_overlay.scale = Vector2(0.50, 0.50)
							_glasses_overlay.z_index = 5
							_glasses_overlay.visible = true
					"footwear":
						if _drip_foot_overlay != null and drip_tex != null:
							_drip_foot_overlay.texture = drip_tex
							_drip_foot_overlay.position = Vector2(0, 48)
							_drip_foot_overlay.scale = Vector2(0.42, 0.36)
							_drip_foot_overlay.visible = true
					_:
						if _drip_body_overlay != null and drip_tex != null:
							_drip_body_overlay.texture = drip_tex
							_drip_body_overlay.position = Vector2(0, 10)
							_drip_body_overlay.scale = Vector2(0.48, 0.46)
							_drip_body_overlay.z_index = 2
							_drip_body_overlay.visible = true
				if body_sprite != null:
					if str(item_data.get("id", "")) == "dr_white_silk_suit":
						body_sprite.modulate = Color(1.06, 1.06, 1.04, 1.0)
					elif _rarity_rank(rarity) >= 3:
						body_sprite.modulate = Color.WHITE.lerp(ConfigManager.get_rarity_color(rarity), 0.08)
		"flex":
			_equipped_flex_data = item_data.duplicate(true) if has_item else {}
			if _flex_prop_sprite != null:
				if has_item:
					_flex_prop_sprite.texture = _resolve_equipment_texture("flex", item_data)
					_flex_prop_sprite.position = Vector2(-46, 22)
					_flex_prop_sprite.scale = Vector2(0.40, 0.40)
					_flex_prop_sprite.z_index = 6
					_flex_prop_sprite.visible = _flex_prop_sprite.texture != null
				else:
					_flex_prop_sprite.texture = null
					_flex_prop_sprite.visible = false


func _resolve_drip_sub_slot(item_data: Dictionary) -> String:
	var explicit_slot: String = str(item_data.get("drip_slot", "")).strip_edges().to_lower()
	if explicit_slot in ["glasses", "body", "footwear"]:
		return explicit_slot
	var iid: String = str(item_data.get("id", item_data.get("catalog_id", ""))).strip_edges().to_lower()
	if not iid.is_empty():
		var def: Dictionary = ConfigManager.get_equipment_catalog_item(iid)
		var def_slot: String = str(def.get("drip_slot", "")).strip_edges().to_lower()
		if def_slot in ["glasses", "body", "footwear"]:
			return def_slot
	var name_th: String = str(item_data.get("name_th", item_data.get("name", ""))).strip_edges()
	if iid.contains("shade") or iid.contains("rayban") or iid.contains("glass") or name_th.contains("แว่น"):
		return "glasses"
	if iid.contains("flipflop") or iid.contains("kick") or iid.contains("sneaker") or iid.contains("loafer") or iid.contains("sandal") or name_th.contains("รองเท้า"):
		return "footwear"
	return "body"


func get_weapon_sprite() -> Sprite2D:
	return weapon_sprite


func get_body_sprite() -> Sprite2D:
	return body_sprite


func get_face_sprite() -> Sprite2D:
	return face_sprite


func get_hair_sprite() -> Sprite2D:
	return hair_sprite


func play_idle() -> void:
	if not is_node_ready() or rig == null:
		_pending_anim = "idle"
		return
	_stop_anim_tween()
	_current_anim = "idle"
	_reset_rig_pose()
	_anim_tween = create_tween().set_loops()
	_anim_tween.tween_property(rig, "position:y", -3.0, 0.72).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_anim_tween.parallel().tween_property(rig, "scale", Vector2(1.015, 0.985), 0.72).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_anim_tween.tween_property(rig, "position:y", 0.0, 0.72).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_anim_tween.parallel().tween_property(rig, "scale", Vector2.ONE, 0.72).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func play_walk() -> void:
	if not is_node_ready() or rig == null:
		_pending_anim = "walk"
		return
	_stop_anim_tween()
	_current_anim = "walk"
	_reset_rig_pose()
	_anim_tween = create_tween().set_loops()
	_anim_tween.tween_property(rig, "position:y", -7.0, 0.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_anim_tween.parallel().tween_property(rig, "rotation_degrees", 4.0, 0.17)
	_anim_tween.parallel().tween_property(layer_weapon, "rotation_degrees", 8.0, 0.17)
	_anim_tween.tween_property(rig, "position:y", 0.0, 0.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_anim_tween.parallel().tween_property(rig, "rotation_degrees", 0.0, 0.17)
	_anim_tween.tween_property(rig, "position:y", -7.0, 0.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_anim_tween.parallel().tween_property(rig, "rotation_degrees", -4.0, 0.17)
	_anim_tween.parallel().tween_property(layer_weapon, "rotation_degrees", -8.0, 0.17)
	_anim_tween.tween_property(rig, "position:y", 0.0, 0.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_anim_tween.parallel().tween_property(rig, "rotation_degrees", 0.0, 0.17)


func play_shock() -> void:
	if not is_node_ready() or rig == null:
		_pending_anim = "shock"
		return
	_stop_anim_tween()
	_current_anim = "shock"
	_reset_rig_pose()
	_anim_tween = create_tween()
	_anim_tween.tween_property(rig, "position:y", -18.0, 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_anim_tween.parallel().tween_property(rig, "scale", Vector2(0.90, 1.14), 0.10)
	_anim_tween.tween_property(rig, "position:x", -6.0, 0.05)
	_anim_tween.tween_property(rig, "position:x", 6.0, 0.05)
	_anim_tween.tween_property(rig, "position:x", -4.0, 0.05)
	_anim_tween.tween_property(rig, "position:x", 0.0, 0.05)
	_anim_tween.tween_property(rig, "position:y", 0.0, 0.14).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_anim_tween.parallel().tween_property(rig, "scale", Vector2.ONE, 0.14)
	_anim_tween.tween_interval(0.22)
	_anim_tween.tween_callback(play_idle)


func play_raise_weapon() -> void:
	if not is_node_ready() or rig == null:
		_pending_anim = "raise_weapon"
		return
	_stop_anim_tween()
	_current_anim = "raise_weapon"
	_reset_rig_pose()
	_anim_tween = create_tween()
	_anim_tween.tween_property(rig, "position:y", -6.0, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_anim_tween.parallel().tween_property(layer_weapon, "position:y", -18.0, 0.16)
	_anim_tween.parallel().tween_property(layer_weapon, "rotation_degrees", -32.0, 0.16)
	_anim_tween.parallel().tween_property(layer_weapon, "scale", Vector2(1.25, 1.25), 0.16)
	_anim_tween.tween_interval(0.32)
	_anim_tween.tween_property(rig, "position:y", 0.0, 0.18)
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
	layer_weapon.position = Vector2.ZERO
	layer_weapon.rotation_degrees = 0.0
	layer_weapon.scale = Vector2.ONE


func get_highest_equipped_star() -> int:
	return _highest_equipped_star


func get_star_aura_color() -> Color:
	return ConfigManager.get_star_aura_color(_highest_equipped_star)


func _update_global_aura() -> void:
	if _aura_tween != null and _aura_tween.is_valid():
		_aura_tween.kill()
	_aura_tween = null

	if boss_aura_glow == null:
		return

	if _star_spark_particles != null:
		_star_spark_particles.emitting = false

	# Patch G: 2★–5★ Star Aura Ladder takes visual priority on KunioAvatar (CharacterTab + Street Scene)
	if _highest_equipped_star >= 2:
		var aura_info: Dictionary = ConfigManager.get_star_aura_info(_highest_equipped_star)
		var star_col: Color = Color(str(aura_info.get("color", "#22C55E")))
		var has_sparks: bool = bool(aura_info.get("spark_particles", false))
		var has_pulse: bool = bool(aura_info.get("pulsing_glow", false))
		var has_rainbow: bool = bool(aura_info.get("radiant_rainbow", false))

		boss_aura_glow.visible = true
		if _star_spark_particles != null and has_sparks:
			_star_spark_particles.color = star_col
			_star_spark_particles.amount = 24 if _highest_equipped_star >= 5 else (16 if _highest_equipped_star >= 4 else 12)
			_star_spark_particles.emitting = true

		if has_rainbow:
			# 5★ Imperial Gold/Rainbow Shimmer full radiant aura
			var c_gold := Color("#FACC15", 0.82)
			var c_rose := Color("#F472B6", 0.78)
			var c_cyan := Color("#38BDF8", 0.80)
			var c_purple := Color("#A855F7", 0.82)
			boss_aura_glow.modulate = c_gold
			boss_aura_glow.scale = Vector2(2.05, 2.15)
			_aura_tween = create_tween().set_loops()
			_aura_tween.tween_property(boss_aura_glow, "modulate", c_rose, 0.35)
			_aura_tween.parallel().tween_property(boss_aura_glow, "scale", Vector2(2.28, 2.38), 0.35)
			_aura_tween.tween_property(boss_aura_glow, "modulate", c_cyan, 0.35)
			_aura_tween.parallel().tween_property(boss_aura_glow, "scale", Vector2(2.00, 2.10), 0.35)
			_aura_tween.tween_property(boss_aura_glow, "modulate", c_purple, 0.35)
			_aura_tween.parallel().tween_property(boss_aura_glow, "scale", Vector2(2.26, 2.36), 0.35)
			_aura_tween.tween_property(boss_aura_glow, "modulate", c_gold, 0.35)
			_aura_tween.parallel().tween_property(boss_aura_glow, "scale", Vector2(2.05, 2.15), 0.35)
		elif has_pulse:
			# 4★ Gangster Purple pulsing glow
			var base_c := Color(star_col.r, star_col.g, star_col.b, 0.48)
			var peak_c := Color(star_col.lightened(0.25).r, star_col.lightened(0.25).g, star_col.lightened(0.25).b, 0.86)
			boss_aura_glow.modulate = base_c
			boss_aura_glow.scale = Vector2(1.82, 1.92)
			_aura_tween = create_tween().set_loops()
			_aura_tween.tween_property(boss_aura_glow, "modulate", peak_c, 0.42)
			_aura_tween.parallel().tween_property(boss_aura_glow, "scale", Vector2(2.08, 2.18), 0.42)
			_aura_tween.tween_property(boss_aura_glow, "modulate", base_c, 0.42)
			_aura_tween.parallel().tween_property(boss_aura_glow, "scale", Vector2(1.78, 1.88), 0.42)
		elif has_sparks:
			# 3★ Electric Blue aura + spark particles
			var base_c := Color(star_col.r, star_col.g, star_col.b, 0.46)
			var peak_c := Color(star_col.lightened(0.2).r, star_col.lightened(0.2).g, star_col.lightened(0.2).b, 0.72)
			boss_aura_glow.modulate = base_c
			boss_aura_glow.scale = Vector2(1.72, 1.82)
			_aura_tween = create_tween().set_loops()
			_aura_tween.tween_property(boss_aura_glow, "modulate", peak_c, 0.58)
			_aura_tween.tween_property(boss_aura_glow, "modulate", base_c, 0.58)
		else:
			# 2★ Emerald Green subtle aura
			boss_aura_glow.modulate = Color(star_col.r, star_col.g, star_col.b, 0.45)
			boss_aura_glow.scale = Vector2(1.58, 1.68)
		return

	var rank: int = _rarity_rank(_highest_rarity)
	if _current_tier >= 4 or rank >= 3:
		boss_aura_glow.visible = true
		var base_col: Color = Color("#f59e0b")
		var pulse_col: Color = Color("#fef08a")
		var period: float = 0.72
		if _highest_rarity == "MYTHIC":
			base_col = Color("#a855f7")
			pulse_col = Color("#fde047")
			period = 0.30
		elif _highest_rarity == "LEGEND":
			base_col = Color("#ef4444")
			pulse_col = Color("#fbbf24")
			period = 0.44
		elif _current_tier >= 4:
			base_col = Color("#f59e0b")
			pulse_col = Color("#fef08a")
			period = 0.56

		base_col.a = 0.42
		pulse_col.a = 0.78
		boss_aura_glow.modulate = base_col
		boss_aura_glow.scale = Vector2(1.70, 1.80)

		_aura_tween = create_tween().set_loops()
		_aura_tween.tween_property(boss_aura_glow, "modulate", pulse_col, period)
		_aura_tween.parallel().tween_property(boss_aura_glow, "scale", Vector2(1.92, 2.02), period)
		_aura_tween.tween_property(boss_aura_glow, "modulate", base_col, period)
		_aura_tween.parallel().tween_property(boss_aura_glow, "scale", Vector2(1.65, 1.75), period)
	else:
		boss_aura_glow.visible = false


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


func _load_cached_texture(path: String) -> Texture2D:
	var clean_path: String = path.strip_edges()
	if clean_path.is_empty():
		return null
	if _tex_cache.has(clean_path):
		return _tex_cache[clean_path] as Texture2D
	var tex: Texture2D = null
	if ResourceLoader.exists(clean_path):
		tex = load(clean_path) as Texture2D
	_tex_cache[clean_path] = tex
	return tex


func _apply_body_texture() -> void:
	if body_sprite == null:
		return
	var g: String = _normalize_gender(_current_gender)
	var body_path: String = PARTS_DIR + "body_%s.webp" % g
	var tex: Texture2D = _load_cached_texture(body_path)
	if tex == null:
		tex = _load_cached_texture(PARTS_DIR + "body_male.webp")
	body_sprite.texture = tex
	body_sprite.position = BODY_SPRITE_POS
	body_sprite.scale = BODY_SPRITE_SCALE
	body_sprite.centered = true
	_sync_sprite_slot_visibility()


func _apply_tattoo_texture(rarity: String) -> void:
	if tattoo_sprite == null:
		return
	var r_low: String = rarity.strip_edges().to_lower()
	if not (r_low in ["c", "b", "a", "s", "legend"]):
		r_low = "s" if r_low == "mythic" else "c"
	var t_path: String = PARTS_DIR + "tattoo_%s.webp" % r_low
	var tex: Texture2D = _load_cached_texture(t_path)
	if tex == null:
		tex = _load_cached_texture(PARTS_DIR + "tattoo_icon.webp")
	tattoo_sprite.texture = tex
	tattoo_sprite.position = Vector2(0, 4)
	tattoo_sprite.scale = Vector2(0.28, 0.28)
	tattoo_sprite.modulate = Color(1.0, 1.0, 1.0, 0.82)


func _resolve_equipment_texture(category: String, item_data: Dictionary) -> Texture2D:
	var direct_overlay: String = str(item_data.get("overlay_path", "")).strip_edges()
	if not direct_overlay.is_empty():
		var ov_tex: Texture2D = _load_cached_texture(direct_overlay)
		if ov_tex != null:
			return ov_tex

	var direct_path: String = str(item_data.get("icon_path", "")).strip_edges()
	if not direct_path.is_empty():
		var direct_tex: Texture2D = _load_cached_texture(direct_path)
		if direct_tex != null:
			return direct_tex

	var item_id: String = str(item_data.get("id", item_data.get("catalog_id", ""))).strip_edges()
	if not item_id.is_empty():
		var def: Dictionary = ConfigManager.get_equipment_catalog_item(item_id)
		var def_ov: String = str(def.get("overlay_path", "")).strip_edges()
		if not def_ov.is_empty():
			var def_ov_tex: Texture2D = _load_cached_texture(def_ov)
			if def_ov_tex != null:
				return def_ov_tex
		var def_path: String = str(def.get("icon_path", "")).strip_edges()
		if not def_path.is_empty():
			var id_tex: Texture2D = _load_cached_texture(def_path)
			if id_tex != null:
				return id_tex

	var target_name: String = str(item_data.get("name_th", item_data.get("name", ""))).strip_edges()
	var target_rarity: String = str(item_data.get("rarity", "C")).strip_edges().to_upper()
	var cat_items: Array[Dictionary] = ConfigManager.get_equipment_catalog_by_category(category)
	var rarity_fallback_path: String = ""
	for entry in cat_items:
		var ep: String = str(entry.get("icon_path", "")).strip_edges()
		if ep.is_empty():
			continue
		if not target_name.is_empty() and str(entry.get("name_th", "")).strip_edges() == target_name:
			var name_tex: Texture2D = _load_cached_texture(ep)
			if name_tex != null:
				return name_tex
		if rarity_fallback_path.is_empty() and str(entry.get("rarity", "C")).strip_edges().to_upper() == target_rarity:
			rarity_fallback_path = ep

	if not rarity_fallback_path.is_empty():
		var rf_tex: Texture2D = _load_cached_texture(rarity_fallback_path)
		if rf_tex != null:
			return rf_tex
	if not cat_items.is_empty():
		return _load_cached_texture(str(cat_items[0].get("icon_path", "")))
	return null


func _apply_appearance_textures() -> void:
	var face_tex: Texture2D = _load_cached_texture(APPEARANCE_DIR + _base_face_id + ".webp")
	if face_tex == null:
		face_tex = _load_cached_texture(APPEARANCE_DIR + "face_base_01.webp")
	var hair_tex: Texture2D = _load_cached_texture(APPEARANCE_DIR + _base_hair_id + ".webp")
	if hair_tex == null:
		hair_tex = _load_cached_texture(APPEARANCE_DIR + "hair_base_01.webp")

	if face_sprite != null:
		face_sprite.texture = face_tex
		face_sprite.position = HEAD_SPRITE_POS
		face_sprite.scale = HEAD_SPRITE_SCALE
		face_sprite.centered = true
	if layer_head_face != null:
		layer_head_face.modulate = Color.WHITE

	if hair_sprite != null:
		hair_sprite.texture = hair_tex
		hair_sprite.position = HEAD_SPRITE_POS
		hair_sprite.scale = HEAD_SPRITE_SCALE
		hair_sprite.centered = true
	if layer_hair != null:
		layer_hair.modulate = Color.WHITE

	_sync_sprite_slot_visibility()


func set_base_appearance(face_base_id: String, hair_base_id: String) -> void:
	if not face_base_id.strip_edges().is_empty():
		_base_face_id = face_base_id.strip_edges()
	if not hair_base_id.strip_edges().is_empty():
		_base_hair_id = hair_base_id.strip_edges()
	_apply_appearance_textures()


func get_base_face_id() -> String:
	return _base_face_id


func get_base_hair_id() -> String:
	return _base_hair_id
