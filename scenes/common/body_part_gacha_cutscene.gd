extends Control

## Body Part Gacha Reveal Cutscene (Patch I — CanvasLayer layer = 105).
## Retro 1956 "แฟ้มประวัติตำรวจ / ซองลับ 2499" slam -> light beam tear ->
## S / LEGEND / MYTHIC Blue [A] 0.35s fake-out shatter ->
## Large WebP icon + Grade badge + Funny 1956 flavor name + Before -> After stat diff + Live KunioAvatar mini-preview!
## Tap anywhere to fast-forward; closes cleanly without ever blocking input.

signal cutscene_closed(payload: Dictionary)

const KUNIO_AVATAR_SCENE: PackedScene = preload("res://scenes/avatar/kunio_avatar.tscn")

const GRADE_RANK: Dictionary = {
	"C": 0,
	"B": 1,
	"A": 2,
	"S": 3,
	"LEGEND": 4,
	"MYTHIC": 5,
}

var _dim_bg: ColorRect = null
var _spotlight_poly: Polygon2D = null
var _beam_poly: Polygon2D = null
var _sunburst_root: Node2D = null
var _burst_particles: CPUParticles2D = null
var _stage_holder: Control = null
var _dossier_card: PanelContainer = null
var _dossier_crack_lines: Node2D = null
var _dossier_title: Label = null
var _dossier_stamp: Label = null
var _dossier_sub: Label = null
var _result_card: PanelContainer = null
var _grade_banner_lbl: Label = null
var _part_icon_frame: PanelContainer = null
var _part_icon_rect: TextureRect = null
var _mini_avatar_stage: Panel = null
var _mini_avatar: Node2D = null
var _flavor_name_lbl: Label = null
var _diff_box: VBoxContainer = null
var _btn_close: Button = null
var _tap_hint_lbl: Label = null
var _screen_flash: ColorRect = null

var _payload: Dictionary = {}
var _best_rarity: String = "C"
var _phase: String = "idle" # idle, slam, fakeout, revealed
var _fakeout_triggered: bool = false
var _tween: Tween = null
var _flash_tween: Tween = null
var _shake_time: float = 0.0
var _shake_mag: float = 0.0
var _ray_speed: float = 1.6


func _ready() -> void:
	name = "BodyPartGachaModal"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()


func _build_ui() -> void:
	_dim_bg = ColorRect.new()
	_dim_bg.name = "DimBg"
	_dim_bg.z_index = 0
	_dim_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim_bg.color = Color(0.03, 0.02, 0.04, 0.92)
	_dim_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim_bg)

	# Dark dramatic spotlight cone focusing center stage
	_spotlight_poly = Polygon2D.new()
	_spotlight_poly.name = "DarkSpotlightCone"
	_spotlight_poly.z_index = 1
	_spotlight_poly.polygon = PackedVector2Array([
		Vector2(180.0, 0.0),
		Vector2(360.0, 0.0),
		Vector2(500.0, 960.0),
		Vector2(40.0, 960.0),
	])
	_spotlight_poly.color = Color(1.0, 0.94, 0.72, 0.14)
	add_child(_spotlight_poly)

	_sunburst_root = Node2D.new()
	_sunburst_root.name = "SunburstRoot"
	_sunburst_root.z_index = 2
	_sunburst_root.position = Vector2(270.0, 440.0)
	_sunburst_root.visible = false
	add_child(_sunburst_root)
	for i in range(12):
		var a0: float = (TAU * float(i)) / 12.0
		var a1: float = a0 + (TAU / 24.0)
		var poly := Polygon2D.new()
		poly.polygon = PackedVector2Array([
			Vector2.ZERO,
			Vector2(cos(a0), sin(a0)) * 380.0,
			Vector2(cos(a1), sin(a1)) * 380.0,
		])
		poly.color = Color(1.0, 0.90, 0.45, 0.30) if (i % 2 == 0) else Color(1.0, 0.72, 0.25, 0.16)
		_sunburst_root.add_child(poly)

	_beam_poly = Polygon2D.new()
	_beam_poly.name = "LightBeam"
	_beam_poly.z_index = 3
	_beam_poly.visible = false
	_beam_poly.polygon = PackedVector2Array([
		Vector2(215.0, 0.0),
		Vector2(325.0, 0.0),
		Vector2(410.0, 960.0),
		Vector2(130.0, 960.0),
	])
	_beam_poly.color = Color(1.0, 0.88, 0.35, 0.48)
	add_child(_beam_poly)

	_burst_particles = CPUParticles2D.new()
	_burst_particles.name = "BurstParticles"
	_burst_particles.z_index = 12
	_burst_particles.position = Vector2(270.0, 440.0)
	_burst_particles.emitting = false
	_burst_particles.one_shot = true
	_burst_particles.amount = 48
	_burst_particles.lifetime = 0.85
	_burst_particles.explosiveness = 0.92
	_burst_particles.spread = 180.0
	_burst_particles.gravity = Vector2(0, 190)
	_burst_particles.initial_velocity_min = 95.0
	_burst_particles.initial_velocity_max = 290.0
	_burst_particles.scale_amount_min = 3.0
	_burst_particles.scale_amount_max = 7.5
	_burst_particles.color = Color("#FDE047")
	add_child(_burst_particles)

	_stage_holder = Control.new()
	_stage_holder.name = "StageHolder"
	_stage_holder.z_index = 10
	_stage_holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage_holder)

	# Phase 1 & 2: Retro 1956 Police Dossier / Secret Envelope ("แฟ้มประวัติตำรวจ/ซองลับ 2499")
	_dossier_card = PanelContainer.new()
	_dossier_card.name = "DossierEnvelope"
	_dossier_card.position = Vector2(85.0, 320.0)
	_dossier_card.size = Vector2(370.0, 220.0)
	_dossier_card.custom_minimum_size = Vector2(370.0, 220.0)
	_dossier_card.pivot_offset = Vector2(185.0, 110.0)
	_dossier_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dossier_card.add_theme_stylebox_override("panel", UIStyle2499.make_arcade_box(Color("#D6B683"), Color("#111111"), 8, 4, 4, 4, 6, 16.0, 14.0, 16.0, 14.0, Vector2(4, 4), Color("#78350F")))
	_stage_holder.add_child(_dossier_card)

	var d_vb := VBoxContainer.new()
	d_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	d_vb.add_theme_constant_override("separation", 10)
	d_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dossier_card.add_child(d_vb)

	_dossier_title = Label.new()
	_dossier_title.text = "แฟ้มประวัติตำรวจ • ซองลับ 2499"
	_dossier_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dossier_title.add_theme_font_size_override("font_size", 19)
	_dossier_title.add_theme_color_override("font_color", Color("#111111"))
	d_vb.add_child(_dossier_title)

	_dossier_stamp = Label.new()
	_dossier_stamp.text = "[ ลับสุดยอด • ตรวจร่างกาย ]"
	_dossier_stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dossier_stamp.add_theme_font_size_override("font_size", 22)
	_dossier_stamp.add_theme_color_override("font_color", Color("#D92D20"))
	_dossier_stamp.add_theme_color_override("font_outline_color", Color("#FFFDF5"))
	_dossier_stamp.add_theme_constant_override("outline_size", 3)
	d_vb.add_child(_dossier_stamp)

	_dossier_sub = Label.new()
	_dossier_sub.text = "กำลังฉีกซองตรวจโหงวเฮ้ง..."
	_dossier_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dossier_sub.add_theme_font_size_override("font_size", 14)
	_dossier_sub.add_theme_color_override("font_color", Color("#44403C"))
	d_vb.add_child(_dossier_sub)

	# Fake-out crack shatter lightning lines overlaid on the dossier card!
	_dossier_crack_lines = Node2D.new()
	_dossier_crack_lines.name = "FakeoutCrackLines"
	_dossier_crack_lines.visible = false
	_dossier_card.add_child(_dossier_crack_lines)
	var crack_paths: Array = [
		PackedVector2Array([Vector2(185, 0), Vector2(168, 56), Vector2(204, 108), Vector2(174, 162), Vector2(196, 220)]),
		PackedVector2Array([Vector2(0, 96), Vector2(92, 118), Vector2(185, 108), Vector2(278, 86), Vector2(370, 128)]),
		PackedVector2Array([Vector2(44, 0), Vector2(126, 74), Vector2(185, 108), Vector2(256, 158), Vector2(332, 220)]),
	]
	for cp in crack_paths:
		var glow_l := Line2D.new()
		glow_l.points = cp
		glow_l.width = 7.0
		glow_l.default_color = Color("#FDE047")
		_dossier_crack_lines.add_child(glow_l)
		var core_l := Line2D.new()
		core_l.points = cp
		core_l.width = 3.0
		core_l.default_color = Color("#FFFFFF")
		_dossier_crack_lines.add_child(core_l)

	# Phase 3: Crisp Kunio Arcade Result Reveal Card
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_holder.add_child(center)

	_result_card = PanelContainer.new()
	_result_card.name = "BodyPartResultCard"
	_result_card.visible = false
	_result_card.custom_minimum_size = Vector2(476.0, 0.0)
	_result_card.clip_contents = true
	UIStyle2499.apply_panel(_result_card, "modal")
	center.add_child(_result_card)

	var r_vb := VBoxContainer.new()
	r_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r_vb.add_theme_constant_override("separation", 10)
	_result_card.add_child(r_vb)

	_grade_banner_lbl = Label.new()
	_grade_banner_lbl.name = "GradeBannerLabel"
	_grade_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_grade_banner_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_grade_banner_lbl.add_theme_font_size_override("font_size", 24)
	_grade_banner_lbl.add_theme_color_override("font_outline_color", Color("#111111"))
	_grade_banner_lbl.add_theme_constant_override("outline_size", 4)
	r_vb.add_child(_grade_banner_lbl)

	# Large Body Part Icon + Live Mini KunioAvatar Preview side-by-side
	var visual_row := HBoxContainer.new()
	visual_row.alignment = BoxContainer.ALIGNMENT_CENTER
	visual_row.add_theme_constant_override("separation", 14)
	r_vb.add_child(visual_row)

	_part_icon_frame = PanelContainer.new()
	_part_icon_frame.name = "ResultPartIconFrame"
	_part_icon_frame.custom_minimum_size = Vector2(104.0, 104.0)
	_part_icon_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	visual_row.add_child(_part_icon_frame)

	_part_icon_rect = TextureRect.new()
	_part_icon_rect.name = "ResultPartIcon"
	_part_icon_rect.custom_minimum_size = Vector2(88.0, 88.0)
	_part_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_part_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_part_icon_frame.add_child(_part_icon_rect)

	_mini_avatar_stage = Panel.new()
	_mini_avatar_stage.name = "MiniAvatarStage"
	_mini_avatar_stage.custom_minimum_size = Vector2(132.0, 134.0)
	_mini_avatar_stage.clip_contents = true
	UIStyle2499.apply_panel(_mini_avatar_stage, "wood")
	visual_row.add_child(_mini_avatar_stage)

	if KUNIO_AVATAR_SCENE != null:
		_mini_avatar = KUNIO_AVATAR_SCENE.instantiate() as Node2D
		_mini_avatar.name = "PreviewKunioAvatar"
		_mini_avatar.position = Vector2(66.0, 82.0)
		_mini_avatar.scale = Vector2(0.76, 0.76)
		_mini_avatar_stage.add_child(_mini_avatar)

	_flavor_name_lbl = Label.new()
	_flavor_name_lbl.name = "FlavorNameLabel"
	_flavor_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_flavor_name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_flavor_name_lbl.add_theme_font_size_override("font_size", 18)
	_flavor_name_lbl.add_theme_color_override("font_color", Color("#111111"))
	r_vb.add_child(_flavor_name_lbl)

	# Before -> After Stat Diff Card
	var diff_panel := PanelContainer.new()
	diff_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIStyle2499.apply_panel(diff_panel, "wood")
	r_vb.add_child(diff_panel)

	_diff_box = VBoxContainer.new()
	_diff_box.name = "StatDiffBox"
	_diff_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_diff_box.add_theme_constant_override("separation", 4)
	diff_panel.add_child(_diff_box)

	_btn_close = Button.new()
	_btn_close.name = "BtnCloseBodyPartGacha"
	_btn_close.text = "สุดจัด! ใส่ลุยซอยเลย!"
	_btn_close.custom_minimum_size = Vector2(0, 50)
	_btn_close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIStyle2499.apply_button(_btn_close, "gold", 17)
	_btn_close.pressed.connect(close_cutscene)
	r_vb.add_child(_btn_close)

	_tap_hint_lbl = Label.new()
	_tap_hint_lbl.name = "TapHintLabel"
	_tap_hint_lbl.z_index = 14
	_tap_hint_lbl.text = "แตะหน้าจอเพื่อข้ามอนิเมชัน"
	_tap_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tap_hint_lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_tap_hint_lbl.offset_top = -54.0
	_tap_hint_lbl.offset_bottom = -20.0
	_tap_hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tap_hint_lbl.add_theme_font_size_override("font_size", 14)
	_tap_hint_lbl.add_theme_color_override("font_color", Color("#FDE047"))
	_tap_hint_lbl.add_theme_color_override("font_outline_color", Color("#111111"))
	_tap_hint_lbl.add_theme_constant_override("outline_size", 3)
	add_child(_tap_hint_lbl)

	_screen_flash = ColorRect.new()
	_screen_flash.name = "ScreenFlash"
	_screen_flash.z_index = 20
	_screen_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen_flash.color = Color(1.0, 0.94, 0.65, 0.0)
	add_child(_screen_flash)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _phase == "slam" or _phase == "fakeout":
			fast_forward()
		elif _phase == "revealed":
			close_cutscene()


func _process(delta: float) -> void:
	if not visible:
		return
	if _sunburst_root != null and _sunburst_root.visible:
		_sunburst_root.rotation += _ray_speed * delta
	if _shake_time > 0.0:
		_shake_time = maxf(_shake_time - delta, 0.0)
		_stage_holder.position = Vector2(
			randf_range(-_shake_mag, _shake_mag),
			randf_range(-_shake_mag * 0.7, _shake_mag * 0.7)
		)
		if _shake_time <= 0.0:
			_stage_holder.position = Vector2.ZERO


func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	var pressed: bool = false
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		pressed = true
	elif event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		pressed = true
	if pressed and (_phase == "slam" or _phase == "fakeout"):
		fast_forward()


func has_fakeout_for_rarity(rarity: String) -> bool:
	var r: String = rarity.strip_edges().to_upper()
	return r in ["A", "S", "LEGEND", "MYTHIC"]


func was_fakeout_triggered() -> bool:
	return _fakeout_triggered


func is_open() -> bool:
	return visible


func get_canvas_layer() -> int:
	var p: Node = get_parent()
	if p is CanvasLayer:
		return (p as CanvasLayer).layer
	return 108


func open_cutscene(payload: Dictionary) -> Dictionary:
	_kill_tweens()
	_payload = payload.duplicate(true)
	_fakeout_triggered = false

	var rolled: Dictionary = _payload.get("rolled_parts", {}) as Dictionary
	_best_rarity = str(_payload.get("best_rarity", "")).strip_edges().to_upper()
	if _best_rarity.is_empty():
		_best_rarity = "C"
		var best_rk: int = -1
		for sid in rolled.keys():
			var pd: Dictionary = rolled[sid] as Dictionary
			var r: String = str(pd.get("rarity", "C")).strip_edges().to_upper()
			var rk: int = int(GRADE_RANK.get(r, 0))
			if rk > best_rk:
				best_rk = rk
				_best_rarity = r

	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_phase = "slam"
	_shake_time = 0.0
	_stage_holder.position = Vector2.ZERO

	_result_card.visible = false
	_beam_poly.visible = false
	_sunburst_root.visible = false
	_burst_particles.emitting = false
	if _dossier_crack_lines != null:
		_dossier_crack_lines.visible = false
	_tap_hint_lbl.visible = true
	_screen_flash.color = Color(1.0, 0.94, 0.65, 0.0)

	_dossier_card.visible = true
	_dossier_card.position = Vector2(85.0, -240.0)
	_dossier_card.rotation_degrees = -12.0
	_dossier_card.scale = Vector2(0.88, 0.88)
	_dossier_card.add_theme_stylebox_override("panel", UIStyle2499.make_arcade_box(Color("#D6B683"), Color("#111111"), 8, 4, 4, 4, 6, 16.0, 14.0, 16.0, 14.0, Vector2(4, 4), Color("#78350F")))
	_dossier_stamp.text = "[ ลับสุดยอด • ตรวจร่างกาย ]"
	_dossier_stamp.add_theme_color_override("font_color", Color("#D92D20"))
	_dossier_sub.text = "กำลังฉีกแฟ้มประวัติ 2499..."

	_play_sfx_pitched("gacha_tick", 0.92)

	if DisplayServer.get_name() == "headless":
		_fakeout_triggered = has_fakeout_for_rarity(_best_rarity)
		_reveal_result()
		return {"ok": true, "rarity": _best_rarity, "fakeout": _fakeout_triggered, "layer": get_canvas_layer()}

	# Step 1 (~0.62s): Manila police dossier spins/slams into spotlight & shakes with rising pitch SFX
	_tween = create_tween()
	_tween.tween_property(_dossier_card, "position:y", 335.0, 0.16).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	_tween.parallel().tween_property(_dossier_card, "rotation_degrees", 0.0, 0.16)
	_tween.parallel().tween_property(_dossier_card, "scale", Vector2(1.06, 1.06), 0.16)
	_tween.tween_callback(func() -> void:
		_trigger_shake(7.5, 0.18)
		_play_sfx("punch")
	)
	_tween.tween_property(_dossier_card, "rotation_degrees", -7.0, 0.065)
	_tween.tween_callback(func() -> void: _play_sfx_pitched("gacha_tick", 1.12))
	_tween.tween_property(_dossier_card, "rotation_degrees", 8.0, 0.065)
	_tween.tween_callback(func() -> void: _play_sfx_pitched("gacha_tick", 1.32))
	_tween.tween_property(_dossier_card, "rotation_degrees", -9.0, 0.06)
	_tween.tween_callback(func() -> void: _play_sfx_pitched("gacha_tick", 1.54))
	_tween.tween_property(_dossier_card, "rotation_degrees", 0.0, 0.06)
	_tween.parallel().tween_property(_dossier_card, "scale", Vector2(1.14, 0.90), 0.09)
	# Step 2: Burst of light beams (or dramatic Fake-Out crack for A+ / S / LEGEND / MYTHIC!)
	_tween.tween_callback(_begin_tear_or_fakeout)
	return {"ok": true, "rarity": _best_rarity, "fakeout": has_fakeout_for_rarity(_best_rarity), "layer": get_canvas_layer()}


func _begin_tear_or_fakeout() -> void:
	if _phase == "revealed":
		return
	var rar_col: Color = ConfigManager.get_rarity_color(_best_rarity)
	_beam_poly.visible = true
	_sunburst_root.visible = true

	if has_fakeout_for_rarity(_best_rarity):
		# Dramatic Fake-Out Crack: flashes Green/Blue -> cracks open with lightning lines ->
		# shatters into Gold/Purple/Rainbow with heavy screen shake!
		_phase = "fakeout"
		_fakeout_triggered = true
		var is_a_only: bool = (_best_rarity == "A")
		var fake_col: Color = Color("#22C55E") if is_a_only else Color("#3B82F6")
		var fake_bg: Color = Color("#DCFCE7") if is_a_only else Color("#DBEAFE")
		var fake_label: String = "[ เกรด B ... เดี๋ยวก่อน!! ]" if is_a_only else "[ เกรด A ... เดี๋ยวก่อน!! ]"
		_beam_poly.color = Color(fake_col.r, fake_col.g, fake_col.b, 0.62)
		_sunburst_root.modulate = Color(fake_col.r, fake_col.g, fake_col.b, 0.55)
		_dossier_card.add_theme_stylebox_override("panel", UIStyle2499.make_arcade_box(fake_bg, fake_col, 8, 4, 4, 4, 6, 16.0, 14.0, 16.0, 14.0, Vector2(4, 4), Color("#1E3A8A")))
		_dossier_stamp.text = fake_label
		_dossier_stamp.add_theme_color_override("font_color", fake_col.darkened(0.25))
		_dossier_sub.text = "รอยร้าวสีทองทะลุแฟ้ม! มันกำลังแตกตัว!!"
		if _dossier_crack_lines != null:
			_dossier_crack_lines.visible = true
		_flash(Color(fake_col.r, fake_col.g, fake_col.b, 0.56), 0.24)
		_trigger_shake(8.0, 0.24)
		_play_sfx("loupe_shimmer")

		_tween = create_tween()
		_tween.tween_interval(0.36)
		_tween.tween_callback(func() -> void:
			_trigger_shake(16.0, 0.34)
			_play_sfx("cheat_death_gong")
			var shatter_col: Color = Color("#C084FC") if _best_rarity == "MYTHIC" else rar_col
			_flash(Color(shatter_col.r, shatter_col.g, shatter_col.b, 0.90), 0.44)
			_fire_burst(shatter_col, 62, 310.0)
			_reveal_result()
		)
	else:
		_beam_poly.color = Color(rar_col.r, rar_col.g, rar_col.b, 0.52)
		_sunburst_root.modulate = Color(rar_col.r, rar_col.g, rar_col.b, 0.45)
		_flash(Color(rar_col.r, rar_col.g, rar_col.b, 0.48), 0.28)
		_fire_burst(rar_col, 24, 190.0)
		_tween = create_tween()
		_tween.tween_interval(0.28)
		_tween.tween_callback(_reveal_result)


func fast_forward() -> void:
	_kill_tweens()
	if has_fakeout_for_rarity(_best_rarity):
		_fakeout_triggered = true
	_screen_flash.color.a = 0.0
	_reveal_result()


func _reveal_result() -> void:
	if _phase == "revealed":
		return
	_phase = "revealed"
	_dossier_card.visible = false
	_tap_hint_lbl.visible = false
	_result_card.visible = true

	var rar_col: Color = ConfigManager.get_rarity_color(_best_rarity)
	_beam_poly.visible = true
	_beam_poly.color = Color(rar_col.r, rar_col.g, rar_col.b, 0.36)
	_sunburst_root.visible = true
	_sunburst_root.modulate = Color(rar_col.r, rar_col.g, rar_col.b, 0.65)
	_ray_speed = 3.2 if has_fakeout_for_rarity(_best_rarity) else 1.4

	var rolled: Dictionary = _payload.get("rolled_parts", {}) as Dictionary
	var before: Dictionary = _payload.get("before_parts", {}) as Dictionary
	var feat_slot: String = str(_payload.get("featured_slot", "")).strip_edges().to_lower()
	if feat_slot.is_empty() or not rolled.has(feat_slot):
		var best_rk: int = -1
		for sid in rolled.keys():
			var pd: Dictionary = rolled[sid] as Dictionary
			var rk: int = int(GRADE_RANK.get(str(pd.get("rarity", "C")).to_upper(), 0))
			if rk > best_rk:
				best_rk = rk
				feat_slot = str(sid)

	var feat_part: Dictionary = rolled.get(feat_slot, {}) as Dictionary
	var feat_rar: String = str(feat_part.get("rarity", _best_rarity)).strip_edges().to_upper()
	var vis: Dictionary = ConfigManager.get_body_part_visual_info(feat_slot, feat_rar)
	var pity_hit: String = str(_payload.get("pity_triggered", ""))

	var banner_suffix: String = " (Pity %s!)" % pity_hit if not pity_hit.is_empty() else ""
	if _best_rarity == "MYTHIC":
		_grade_banner_lbl.text = "MYTHIC ตำนานเจ้าพ่อ!%s" % banner_suffix
	elif _best_rarity == "LEGEND":
		_grade_banner_lbl.text = "LEGEND แตกสลาย!%s" % banner_suffix
	elif _best_rarity == "S":
		_grade_banner_lbl.text = "เกรด S สุดโหด!%s" % banner_suffix
	elif _best_rarity == "A":
		_grade_banner_lbl.text = "เกรด A โก๋หลังวัง!%s" % banner_suffix
	else:
		_grade_banner_lbl.text = "ผลตรวจร่างกาย เกรด %s%s" % [_best_rarity, banner_suffix]
	var banner_col: Color = Color("#334155") if _best_rarity == "C" else rar_col
	_grade_banner_lbl.add_theme_color_override("font_color", banner_col)
	_grade_banner_lbl.add_theme_color_override("font_outline_color", Color("#FFFFFF") if _best_rarity == "C" else Color("#111111"))

	var card_bg: Color = Color("#2E1065") if _best_rarity == "MYTHIC" else (Color("#FEF2F2") if _best_rarity == "LEGEND" else (Color("#FFFBEB") if _best_rarity == "S" else Color("#FFFDF5")))
	_result_card.add_theme_stylebox_override("panel", UIStyle2499.make_arcade_box(card_bg, rar_col, 8, 4, 4, 4, 5, 14.0, 12.0, 14.0, 12.0, Vector2(4, 4), Color("#111111")))

	_part_icon_frame.add_theme_stylebox_override("panel", UIStyle2499.make_arcade_box(Color("#161D36"), rar_col, 8, 3, 3, 3, 3, 6.0, 6.0, 6.0, 6.0, Vector2(2, 2), Color("#111111")))
	var icon_path: String = str(feat_part.get("icon_path", vis.get("icon_path", "")))
	_part_icon_rect.texture = UIStyle2499.load_tex(icon_path)

	var fname: String = str(feat_part.get("name", vis.get("flavor_name", feat_slot)))
	var slot_cfg: Dictionary = ConfigManager.get_body_part_slot_data(feat_slot)
	var slot_label: String = str(slot_cfg.get("name", feat_slot))
	_flavor_name_lbl.text = "[%s] %s — %s" % [feat_rar, slot_label, fname]
	_flavor_name_lbl.add_theme_color_override("font_color", Color("#FDE047") if _best_rarity == "MYTHIC" else Color("#111111"))

	# Live mini-preview of the newly rolled part on the player character!
	var pstate: Dictionary = _payload.get("player_state", SaveManager.state) as Dictionary
	if _mini_avatar != null and is_instance_valid(_mini_avatar):
		if _mini_avatar.has_method("apply_from_state"):
			_mini_avatar.call("apply_from_state", pstate)
		if has_fakeout_for_rarity(_best_rarity) and _mini_avatar.has_method("play_raise_weapon"):
			_mini_avatar.call("play_raise_weapon")
		elif _mini_avatar.has_method("play_shock"):
			_mini_avatar.call("play_shock")

	# Clear Before -> After Stat Diff rows
	for ch in _diff_box.get_children():
		ch.queue_free()
	var diff_hdr := Label.new()
	diff_hdr.text = "เปรียบเทียบค่าพลัง (ก่อน → หลัง)"
	diff_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	diff_hdr.add_theme_font_size_override("font_size", 13)
	diff_hdr.add_theme_color_override("font_color", Color("#FDE047"))
	_diff_box.add_child(diff_hdr)

	for sid in ["arm", "hand", "leg", "face", "hair", "tattoo"]:
		if not rolled.has(sid):
			continue
		var np: Dictionary = rolled[sid] as Dictionary
		var op: Dictionary = before.get(sid, {}) as Dictionary
		var stat_k: String = ConfigManager.get_body_part_stat_key(sid)
		var scfg: Dictionary = ConfigManager.get_body_part_slot_data(sid)
		var sname: String = str(scfg.get("name", sid))
		var old_v: int = int(round(float(op.get("bonus_pct", 0.0)))) if not op.is_empty() else 0
		var new_v: int = maxi(int(round(float(np.get("bonus_pct", 0.0)))), 1)
		var old_r: String = str(op.get("rarity", "-")).to_upper() if not op.is_empty() else "-"
		var new_r: String = str(np.get("rarity", "C")).to_upper()
		var delta_v: int = new_v - old_v
		var delta_s: String = (" (+%d)" % delta_v) if delta_v > 0 else ((" (%d)" % delta_v) if delta_v < 0 else " (=)")
		var row_lbl := Label.new()
		row_lbl.text = "%s [%s→%s]: %s +%d → +%d%s" % [sname, old_r, new_r, stat_k, old_v, new_v, delta_s]
		row_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row_lbl.add_theme_font_size_override("font_size", 14)
		row_lbl.add_theme_color_override("font_color", Color("#4ADE80") if delta_v > 0 else (Color("#FCA5A5") if delta_v < 0 else Color("#E5E7EB")))
		_diff_box.add_child(row_lbl)

	if has_fakeout_for_rarity(_best_rarity):
		_play_sfx("gacha_ssr")
	elif _best_rarity == "A":
		_play_sfx("crit_hit")
	else:
		_play_sfx("coin")

	if DisplayServer.get_name() != "headless":
		_result_card.pivot_offset = Vector2(238.0, 200.0)
		_result_card.scale = Vector2(0.55, 0.55)
		var pop_tw: Tween = create_tween()
		pop_tw.tween_property(_result_card, "scale", Vector2(1.06, 1.06), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		pop_tw.tween_property(_result_card, "scale", Vector2.ONE, 0.10)


func close_cutscene() -> void:
	_kill_tweens()
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_burst_particles.emitting = false
	_beam_poly.visible = false
	_sunburst_root.visible = false
	var done_payload: Dictionary = _payload.duplicate(true)
	_payload = {}
	_phase = "idle"
	cutscene_closed.emit(done_payload)


func _kill_tweens() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_tween = null


func _fire_burst(col: Color, amt: int, spd: float) -> void:
	_burst_particles.color = col
	_burst_particles.amount = amt
	_burst_particles.initial_velocity_min = spd * 0.4
	_burst_particles.initial_velocity_max = spd
	_burst_particles.restart()
	_burst_particles.emitting = true


func _flash(col: Color, dur: float) -> void:
	_screen_flash.color = col
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.tween_property(_screen_flash, "color:a", 0.0, dur)


func _trigger_shake(mag: float, dur: float) -> void:
	_shake_mag = maxf(_shake_mag, mag)
	_shake_time = maxf(_shake_time, dur)


func _play_sfx(sfx_name: String) -> void:
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", sfx_name)


func _play_sfx_pitched(sfx_name: String, pitch_val: float) -> void:
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx_pitched"):
		am.call("play_sfx_pitched", sfx_name, pitch_val)
	elif am != null and am.has_method("play_sfx"):
		am.call("play_sfx", sfx_name)
