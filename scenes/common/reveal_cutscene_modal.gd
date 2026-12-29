extends Control

## Universal High-Excitement Reveal Cutscene Modal (Patch F).
## Supports Gacha Birth rolls, Body Part rerolls, Item drops (A+), and Shard Crafting.
## Tap anywhere to fast-forward; S+ Amulets chain smoothly into the 10x Loupe cutscene.
## WebGL 2 Compatibility safe: uses CPUParticles2D + Tween + CanvasItem + Polygon2D only.

signal result_revealed(payload: Dictionary)
signal reveal_finished(payload: Dictionary)
signal chain_loupe_requested(amulet_item: Dictionary)

const COLOR_CRIMSON := Color("#8b1e24")
const COLOR_GOLD := Color("#b45309")
const COLOR_GOLD_BRIGHT := Color("#f59e0b")
const COLOR_GOLD_LIGHT := Color("#fde047")
const COLOR_CREAM := Color("#faf6ef")
const COLOR_DARK := Color("#1f2937")
const COLOR_ELECTRIC := Color("#6366f1")

@onready var blackout_bg: ColorRect = %BlackoutBg
@onready var spotlight_beam: Polygon2D = %SpotlightBeam
@onready var god_rays_root: Node2D = %GodRaysRoot
@onready var burst_particles: CPUParticles2D = %BurstParticles
@onready var ember_particles: CPUParticles2D = %EmberParticles
@onready var stage_center: Control = %StageCenter
@onready var crate_panel: PanelContainer = %CratePanel
@onready var crate_title_label: Label = %CrateTitleLabel
@onready var crate_sub_label: Label = %CrateSubLabel
@onready var result_card: PanelContainer = %ResultCard
@onready var impact_stamp_label: Label = %ImpactStampLabel
@onready var icon_rect: TextureRect = %IconRect
@onready var icon_fallback_label: Label = %IconFallbackLabel
@onready var item_title_label: Label = %ItemTitleLabel
@onready var item_detail_label: Label = %ItemDetailLabel
@onready var share_row: HBoxContainer = %ShareRow
@onready var btn_share_fb: Button = %BtnShareFB
@onready var btn_share_tg: Button = %BtnShareTG
@onready var btn_continue: Button = %BtnContinue
@onready var tap_hint_label: Label = %TapHintLabel
@onready var screen_flash: ColorRect = %ScreenFlash

var _payload: Dictionary = {}
var _rarity: String = "C"
var _phase: String = "idle" # idle, anticipation, fakeout, revealed
var _active_tween: Tween = null
var _flash_tween: Tween = null
var _pop_tween: Tween = null
var _ray_rot_speed: float = 1.4
var _shake_time: float = 0.0
var _shake_mag: float = 0.0
var _base_stage_pos: Vector2 = Vector2.ZERO
var _shockwave_layer: Node2D = null


func _ready() -> void:
	visible = false
	_apply_base_theme()
	_build_sunburst_rays()
	_shockwave_layer = Node2D.new()
	_shockwave_layer.name = "ShockwaveLayer"
	_shockwave_layer.z_index = 3
	god_rays_root.get_parent().add_child(_shockwave_layer)
	# Patch M.1.1: Strict Z-ordering so sunburst rays & spotlight NEVER draw in front of reveal cards!
	blackout_bg.z_index = 0
	spotlight_beam.z_index = 1
	god_rays_root.z_index = 2
	stage_center.z_index = 10
	burst_particles.z_index = 12
	ember_particles.z_index = 12
	tap_hint_label.z_index = 14
	screen_flash.z_index = 20
	_base_stage_pos = stage_center.position

	btn_share_fb.pressed.connect(_on_share_fb_pressed)
	btn_share_tg.pressed.connect(_on_share_tg_pressed)
	btn_continue.pressed.connect(_on_continue_pressed)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _phase == "anticipation" or _phase == "fakeout":
			fast_forward_reveal()
		elif _phase == "revealed" and btn_continue.visible:
			_on_continue_pressed()


func _process(delta: float) -> void:
	if not visible:
		return
	if god_rays_root != null and god_rays_root.visible:
		god_rays_root.rotation += _ray_rot_speed * delta
	if _shake_time > 0.0:
		_shake_time = maxf(_shake_time - delta, 0.0)
		stage_center.position = _base_stage_pos + Vector2(
			randf_range(-_shake_mag, _shake_mag),
			randf_range(-_shake_mag * 0.7, _shake_mag * 0.7)
		)
		if _shake_time <= 0.0:
			stage_center.position = _base_stage_pos


func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		_on_tap_anywhere()
	elif event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		_on_tap_anywhere()


func _on_tap_anywhere() -> void:
	if _phase == "anticipation" or _phase == "fakeout":
		fast_forward_reveal()


func open_reveal(payload: Dictionary) -> Dictionary:
	_payload = payload.duplicate(true)
	_rarity = str(_payload.get("rarity", "C")).strip_edges().to_upper()
	if not (_rarity in ["C", "B", "A", "S", "LEGEND", "MYTHIC"]):
		_rarity = "C"

	visible = true
	_phase = "anticipation"
	_shake_time = 0.0
	stage_center.position = _base_stage_pos

	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()

	var source_tag: String = str(_payload.get("source", "drop"))
	var is_envelope: bool = (source_tag == "gacha_birth" or source_tag == "body_reroll")
	crate_title_label.text = "ซองทองดวงเกิด 2499" if is_envelope else "ลังไม้ลับหลังซอย 2499"
	crate_sub_label.text = "กำลังเปิดลุ้นของ..."
	crate_panel.visible = true
	crate_panel.scale = Vector2.ONE
	crate_panel.rotation_degrees = 0.0
	crate_panel.modulate = Color.WHITE
	if is_envelope:
		crate_panel.add_theme_stylebox_override("panel", _make_box(Color("#b45309"), COLOR_GOLD_LIGHT, 12, 3))
	else:
		crate_panel.add_theme_stylebox_override("panel", _make_box(Color("#6b3f2b"), COLOR_GOLD_BRIGHT, 10, 3))

	result_card.visible = false
	share_row.visible = false
	btn_continue.visible = false
	spotlight_beam.visible = false
	tap_hint_label.visible = true
	tap_hint_label.text = "แตะหน้าจอเพื่อข้ามอนิเมชัน"
	screen_flash.color = Color(1.0, 0.94, 0.65, 0.0)
	blackout_bg.color = Color(0.05, 0.03, 0.02, 0.86)

	god_rays_root.visible = true
	god_rays_root.modulate = Color(1.0, 0.82, 0.35, 0.45)
	_ray_rot_speed = 2.0

	burst_particles.emitting = false
	ember_particles.emitting = false

	_play_sfx("gacha_tick")

	# Phase 1: 0.7s Anticipation (shaking crate/envelope + accelerating tension bounce)
	_active_tween = create_tween()
	_active_tween.tween_property(crate_panel, "rotation_degrees", -7.0, 0.10)
	_active_tween.parallel().tween_property(crate_panel, "scale", Vector2(1.06, 0.94), 0.10)
	_active_tween.tween_property(crate_panel, "rotation_degrees", 8.0, 0.10)
	_active_tween.parallel().tween_property(crate_panel, "scale", Vector2(0.95, 1.07), 0.10)
	_active_tween.tween_property(crate_panel, "rotation_degrees", -10.0, 0.09)
	_active_tween.parallel().tween_property(crate_panel, "scale", Vector2(1.10, 0.92), 0.09)
	_active_tween.tween_property(crate_panel, "rotation_degrees", 11.0, 0.09)
	_active_tween.parallel().tween_property(crate_panel, "scale", Vector2(0.93, 1.12), 0.09)
	_active_tween.tween_property(crate_panel, "rotation_degrees", -13.0, 0.08)
	_active_tween.parallel().tween_property(crate_panel, "scale", Vector2(1.16, 0.88), 0.08)
	_active_tween.tween_property(crate_panel, "rotation_degrees", 0.0, 0.08)
	_active_tween.parallel().tween_property(crate_panel, "scale", Vector2(1.22, 1.22), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	_active_tween.tween_interval(0.12)
	_active_tween.tween_callback(_begin_climax_sequence)

	return {"ok": true, "rarity": _rarity, "phase": _phase}


func _begin_climax_sequence() -> void:
	if _phase == "revealed":
		return
	match _rarity:
		"LEGEND":
			# Fake-Out Climax: Glows Gold like S -> pauses 0.25s -> shatters into crimson-gold!
			_phase = "fakeout"
			crate_panel.add_theme_stylebox_override("panel", _make_box(Color("#f59e0b"), COLOR_GOLD_LIGHT, 12, 4))
			crate_sub_label.text = "เกรด S ... เดี๋ยวก่อน! มันแตก!!"
			screen_flash.color = Color(1.0, 0.88, 0.35, 0.65)
			_trigger_shake(7.0, 0.20)
			_play_sfx("loupe_shimmer")
			_active_tween = create_tween()
			_active_tween.tween_property(screen_flash, "color:a", 0.22, 0.25)
			_active_tween.tween_callback(_shatter_to_legend_climax)
		"MYTHIC":
			# Full-Screen Spotlight Blackout -> dramatic beam drop -> rainbow-gold god-rays + double shake!
			_phase = "fakeout"
			blackout_bg.color = Color(0.01, 0.01, 0.02, 0.98)
			crate_panel.visible = false
			god_rays_root.visible = false
			spotlight_beam.visible = true
			spotlight_beam.modulate = Color(1.0, 0.95, 0.65, 0.0)
			_play_sfx("cheat_death_gong")
			_active_tween = create_tween()
			_active_tween.tween_property(spotlight_beam, "modulate:a", 0.90, 0.28).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			_active_tween.tween_callback(func() -> void:
				_trigger_shake(10.0, 0.22)
				_spawn_shockwave(COLOR_GOLD_LIGHT, 190.0)
			)
			_active_tween.tween_interval(0.24)
			_active_tween.tween_callback(func() -> void:
				_trigger_shake(14.0, 0.28)
				_spawn_shockwave(Color("#a855f7"), 230.0)
				_reveal_final_result()
			)
		_:
			_reveal_final_result()


func _shatter_to_legend_climax() -> void:
	if _phase == "revealed":
		return
	_trigger_shake(12.0, 0.32)
	_spawn_shockwave(Color("#ef4444"), 180.0)
	_spawn_shockwave(COLOR_GOLD_LIGHT, 130.0)
	_flash_overlay(Color(0.98, 0.35, 0.2, 0.85), 0.38)
	_reveal_final_result()


func _kill_reveal_tweens() -> void:
	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()
	_active_tween = null
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_tween = null
	if _pop_tween != null and _pop_tween.is_valid():
		_pop_tween.kill()
	_pop_tween = null


func fast_forward_reveal() -> void:
	_kill_reveal_tweens()
	screen_flash.color.a = 0.0
	_reveal_final_result()


func _sync_result_card_pivot() -> void:
	if result_card != null and is_instance_valid(result_card) and result_card.size != Vector2.ZERO:
		result_card.pivot_offset = result_card.size * 0.5


func _reveal_final_result() -> void:
	if _phase == "revealed":
		return
	_phase = "revealed"
	crate_panel.visible = false
	result_card.visible = true
	tap_hint_label.visible = false
	btn_continue.visible = true

	var rar_col: Color = ConfigManager.get_rarity_color(_rarity)
	var title_txt: String = str(_payload.get("title", "ได้รับไอเทมใหม่!"))
	var detail_txt: String = str(_payload.get("detail", ""))
	var icon_path: String = str(_payload.get("icon_path", ""))
	var amulet_item: Dictionary = _payload.get("amulet_chain_item", {}) as Dictionary

	item_title_label.text = title_txt
	item_detail_label.text = detail_txt
	item_title_label.add_theme_color_override("font_color", COLOR_CRIMSON if _rarity != "MYTHIC" else Color("#fde047"))

	if not icon_path.is_empty() and ResourceLoader.exists(icon_path):
		icon_rect.texture = load(icon_path) as Texture2D
		icon_rect.visible = true
		icon_fallback_label.visible = false
	else:
		icon_rect.visible = false
		icon_fallback_label.visible = true
		icon_fallback_label.text = "[%s]" % _rarity
		icon_fallback_label.add_theme_color_override("font_color", rar_col)

	# Rarity-scaled Climax presentation
	match _rarity:
		"C", "B":
			impact_stamp_label.text = "เกรด %s" % _rarity
			impact_stamp_label.add_theme_color_override("font_color", rar_col)
			result_card.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM, rar_col, 12, 3))
			god_rays_root.modulate = Color(rar_col.r, rar_col.g, rar_col.b, 0.25)
			_ray_rot_speed = 0.8
			_fire_burst(rar_col, 14, 130.0)
			_play_sfx("coin")
		"A":
			impact_stamp_label.text = "เกรด A! สายฟ้าฟาด!"
			impact_stamp_label.add_theme_color_override("font_color", COLOR_ELECTRIC)
			result_card.add_theme_stylebox_override("panel", _make_box(Color("#eff6ff"), COLOR_ELECTRIC, 12, 4))
			god_rays_root.modulate = Color(0.45, 0.55, 1.0, 0.55)
			_ray_rot_speed = 1.9
			_spawn_shockwave(COLOR_ELECTRIC, 140.0)
			_fire_burst(Color("#818cf8"), 24, 180.0)
			_flash_overlay(Color(0.45, 0.55, 1.0, 0.45), 0.28)
			_trigger_shake(5.0, 0.16)
			_play_sfx("crit_hit")
		"S":
			impact_stamp_label.text = "เกรด S!"
			impact_stamp_label.add_theme_color_override("font_color", COLOR_GOLD_BRIGHT)
			result_card.add_theme_stylebox_override("panel", _make_box(Color("#fffbeb"), COLOR_GOLD_BRIGHT, 14, 4))
			god_rays_root.modulate = Color(1.0, 0.84, 0.25, 0.78)
			_ray_rot_speed = 2.6
			_spawn_shockwave(COLOR_GOLD_LIGHT, 170.0)
			_fire_burst(COLOR_GOLD_LIGHT, 38, 220.0)
			_start_embers(COLOR_GOLD_LIGHT)
			_flash_overlay(Color(1.0, 0.90, 0.40, 0.72), 0.38)
			_trigger_shake(8.5, 0.24)
			_play_sfx("gacha_ssr")
		"LEGEND":
			impact_stamp_label.text = "ระดับ LEGEND! แตกสลาย!"
			impact_stamp_label.add_theme_color_override("font_color", Color("#ef4444"))
			result_card.add_theme_stylebox_override("panel", _make_box(Color("#fef2f2"), Color("#ef4444"), 14, 5))
			god_rays_root.modulate = Color(0.98, 0.35, 0.22, 0.85)
			_ray_rot_speed = 3.2
			_fire_burst(Color("#f97316"), 48, 250.0)
			_start_embers(Color("#fb923c"))
			_play_sfx("gacha_ssr")
		"MYTHIC":
			impact_stamp_label.text = "ระดับตำนาน MYTHIC!"
			impact_stamp_label.add_theme_color_override("font_color", COLOR_GOLD_LIGHT)
			result_card.add_theme_stylebox_override("panel", _make_box(Color("#2e1065"), COLOR_GOLD_LIGHT, 14, 5))
			item_detail_label.add_theme_color_override("font_color", COLOR_CREAM)
			god_rays_root.visible = true
			god_rays_root.modulate = Color(1.0, 0.88, 0.35, 0.92)
			spotlight_beam.visible = true
			_ray_rot_speed = 3.8
			_fire_burst(COLOR_GOLD_LIGHT, 64, 280.0)
			_start_embers(COLOR_GOLD_LIGHT)
			_flash_overlay(Color(1.0, 0.96, 0.72, 0.85), 0.45)
			share_row.visible = true
			_play_sfx("gacha_ssr")

	if _rarity != "MYTHIC":
		item_detail_label.add_theme_color_override("font_color", COLOR_DARK)
		share_row.visible = (_rarity == "S" or _rarity == "LEGEND")

	if not amulet_item.is_empty():
		btn_continue.text = "ส่องกล้องพระ 10x ต่อ!"
	else:
		btn_continue.text = "รับของเข้าคลัง!"

	# Punchy scale-bounce pop on result card with safe pivot_offset fallback
	var card_size: Vector2 = result_card.size
	if card_size == Vector2.ZERO:
		card_size = result_card.custom_minimum_size
	if card_size == Vector2.ZERO:
		card_size = Vector2(400.0, 260.0)
	result_card.pivot_offset = card_size * 0.5
	call_deferred("_sync_result_card_pivot")
	result_card.scale = Vector2(0.55, 0.55)
	if _pop_tween != null and _pop_tween.is_valid():
		_pop_tween.kill()
	_pop_tween = create_tween()
	_pop_tween.tween_property(result_card, "scale", Vector2(1.08, 1.08), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pop_tween.tween_property(result_card, "scale", Vector2.ONE, 0.12)

	result_revealed.emit(_payload)


func is_revealed() -> bool:
	return _phase == "revealed"


func get_current_rarity() -> String:
	return _rarity


func _on_continue_pressed() -> void:
	_kill_reveal_tweens()
	visible = false
	burst_particles.emitting = false
	ember_particles.emitting = false
	var amulet_item: Dictionary = _payload.get("amulet_chain_item", {}) as Dictionary
	var done_payload: Dictionary = _payload.duplicate(true)
	_payload = {}
	_phase = "idle"
	if not amulet_item.is_empty():
		chain_loupe_requested.emit(amulet_item)
		var bus: Node = get_node_or_null("/root/EventBus")
		if bus != null:
			bus.emit_signal("amulet_obtained_rare", amulet_item)
	reveal_finished.emit(done_payload)


func _on_share_fb_pressed() -> void:
	var sm: Node = get_node_or_null("/root/ShareManager")
	var txt: String = "ฉันเปิดได้ระดับ %s — %s ในเกม 2499 อันธพาลครองเมือง!" % [_rarity, str(_payload.get("title", "ของแรร์"))]
	if sm != null and sm.has_method("share_to_facebook"):
		sm.call("share_to_facebook", txt, "reveal_%s" % _rarity.to_lower())


func _on_share_tg_pressed() -> void:
	var sm: Node = get_node_or_null("/root/ShareManager")
	var txt: String = "ฉันเปิดได้ระดับ %s — %s ในเกม 2499 อันธพาลครองเมือง!" % [_rarity, str(_payload.get("title", "ของแรร์"))]
	if sm != null and sm.has_method("share_to_telegram"):
		sm.call("share_to_telegram", txt, "reveal_%s" % _rarity.to_lower())


func _build_sunburst_rays() -> void:
	for ch in god_rays_root.get_children():
		ch.queue_free()
	var ray_count: int = 12
	for i in range(ray_count):
		var a0: float = (TAU * float(i)) / float(ray_count)
		var a1: float = a0 + (TAU / float(ray_count * 2))
		var poly := Polygon2D.new()
		poly.polygon = PackedVector2Array([
			Vector2.ZERO,
			Vector2(cos(a0), sin(a0)) * 340.0,
			Vector2(cos(a1), sin(a1)) * 340.0,
		])
		poly.color = Color(1.0, 0.92, 0.55, 0.35) if (i % 2 == 0) else Color(1.0, 0.72, 0.25, 0.22)
		god_rays_root.add_child(poly)


func _fire_burst(col: Color, amt: int, speed: float) -> void:
	burst_particles.color = col
	burst_particles.amount = amt
	burst_particles.initial_velocity_min = speed * 0.45
	burst_particles.initial_velocity_max = speed
	burst_particles.restart()
	burst_particles.emitting = true


func _start_embers(col: Color) -> void:
	ember_particles.color = col
	ember_particles.restart()
	ember_particles.emitting = true


func _flash_overlay(col: Color, dur: float) -> void:
	screen_flash.color = col
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.tween_property(screen_flash, "color:a", 0.0, dur)


func _trigger_shake(mag: float, dur: float) -> void:
	_shake_mag = maxf(_shake_mag, mag)
	_shake_time = maxf(_shake_time, dur)


func _spawn_shockwave(col: Color, max_r: float) -> void:
	if _shockwave_layer == null:
		return
	var vfx: Node = get_node_or_null("/root/VfxManager")
	if vfx != null and vfx.has_method("spawn_shockwave_ring"):
		vfx.call("spawn_shockwave_ring", _shockwave_layer, Vector2(270.0, 440.0), col, max_r)


func _play_sfx(sfx_name: String) -> void:
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", sfx_name)


func _apply_base_theme() -> void:
	_style_button(btn_share_fb, Color("#1877f2"), COLOR_GOLD_BRIGHT, COLOR_CREAM)
	_style_button(btn_share_tg, Color("#0284c7"), COLOR_GOLD_BRIGHT, COLOR_CREAM)
	_style_button(btn_continue, COLOR_CRIMSON, COLOR_GOLD_LIGHT, COLOR_CREAM)
	crate_title_label.add_theme_color_override("font_color", COLOR_GOLD_LIGHT)
	crate_sub_label.add_theme_color_override("font_color", COLOR_CREAM)
	tap_hint_label.add_theme_color_override("font_color", Color("#e5e7eb"))


func _make_box(bg: Color, border: Color, radius: int, border_w: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_corner_radius_all(radius)
	box.set_border_width_all(border_w)
	return box


func _style_button(btn: Button, bg: Color, border: Color, text_col: Color) -> void:
	btn.add_theme_stylebox_override("normal", _make_box(bg, border, 8, 2))
	btn.add_theme_stylebox_override("hover", _make_box(bg.lightened(0.12), border, 8, 2))
	btn.add_theme_stylebox_override("pressed", _make_box(bg.darkened(0.12), border, 8, 2))
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)
