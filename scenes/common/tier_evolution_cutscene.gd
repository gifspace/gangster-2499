extends Control

## Tier Evolution Cutscene (Patch I — CanvasLayer layer = 110).
## Dramatic 2.2s sequence (with tap-to-skip):
##  1. Screen dims with dramatic retro spotlight on live player KunioAvatar
##  2. Golden 1956 aura pillar spirals upward; character leaps/poses while new tier aura equips
##  3. Heavy red/gold Thai stamp ("ตราประทับเลื่อนขั้น!") slams down with screen shake + impact SFX
##  4. Displays new Tier title, bonus Stat Points gained, crisp unlock checklist, and big [ลุยต่อ!] button.

signal evolution_cutscene_closed(result: Dictionary)

const KUNIO_AVATAR_SCENE: PackedScene = preload("res://scenes/avatar/kunio_avatar.tscn")

var _dim_bg: ColorRect = null
var _spotlight_poly: Polygon2D = null
var _aura_pillar: Polygon2D = null
var _spiral_particles: CPUParticles2D = null
var _burst_particles: CPUParticles2D = null
var _stage_root: Control = null
var _avatar_holder: Control = null
var _avatar: Node2D = null
var _stamp_panel: PanelContainer = null
var _stamp_lbl: Label = null
var _summary_card: PanelContainer = null
var _stars_holder: HBoxContainer = null
var _tier_title_lbl: Label = null
var _sp_bonus_lbl: Label = null
var _checklist_box: VBoxContainer = null
var _btn_continue: Button = null
var _tap_hint_lbl: Label = null
var _screen_flash: ColorRect = null

var _result: Dictionary = {}
var _phase: String = "idle" # idle, spotlight, pillar, stamp, revealed
var _tween: Tween = null
var _flash_tween: Tween = null
var _shake_time: float = 0.0
var _shake_mag: float = 0.0


func _ready() -> void:
	name = "TierEvolutionCutscene"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()


func _build_ui() -> void:
	_dim_bg = ColorRect.new()
	_dim_bg.name = "DimBg"
	_dim_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim_bg.color = Color(0.03, 0.02, 0.04, 0.90)
	_dim_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim_bg)

	# Retro dramatic spotlight cone onto player character
	_spotlight_poly = Polygon2D.new()
	_spotlight_poly.name = "RetroSpotlight"
	_spotlight_poly.visible = false
	_spotlight_poly.polygon = PackedVector2Array([
		Vector2(210.0, 0.0),
		Vector2(330.0, 0.0),
		Vector2(430.0, 440.0),
		Vector2(110.0, 440.0),
	])
	_spotlight_poly.color = Color(1.0, 0.95, 0.72, 0.34)
	add_child(_spotlight_poly)

	# Golden 1956 aura pillar spiraling upward
	_aura_pillar = Polygon2D.new()
	_aura_pillar.name = "GoldenAuraPillar"
	_aura_pillar.visible = false
	_aura_pillar.polygon = PackedVector2Array([
		Vector2(175.0, 0.0),
		Vector2(365.0, 0.0),
		Vector2(340.0, 450.0),
		Vector2(200.0, 450.0),
	])
	_aura_pillar.color = Color(0.98, 0.78, 0.16, 0.45)
	add_child(_aura_pillar)

	_spiral_particles = CPUParticles2D.new()
	_spiral_particles.name = "GoldenSpiralParticles"
	_spiral_particles.position = Vector2(270.0, 380.0)
	_spiral_particles.emitting = false
	_spiral_particles.one_shot = false
	_spiral_particles.amount = 36
	_spiral_particles.lifetime = 1.1
	_spiral_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_spiral_particles.emission_rect_extents = Vector2(78.0, 18.0)
	_spiral_particles.direction = Vector2(0.0, -1.0)
	_spiral_particles.spread = 18.0
	_spiral_particles.gravity = Vector2(0.0, -90.0)
	_spiral_particles.initial_velocity_min = 120.0
	_spiral_particles.initial_velocity_max = 260.0
	_spiral_particles.scale_amount_min = 3.0
	_spiral_particles.scale_amount_max = 7.5
	_spiral_particles.color = Color("#FDE047")
	add_child(_spiral_particles)

	_burst_particles = CPUParticles2D.new()
	_burst_particles.name = "StampBurstParticles"
	_burst_particles.position = Vector2(270.0, 310.0)
	_burst_particles.emitting = false
	_burst_particles.one_shot = true
	_burst_particles.amount = 54
	_burst_particles.lifetime = 0.9
	_burst_particles.explosiveness = 0.94
	_burst_particles.spread = 180.0
	_burst_particles.gravity = Vector2(0, 180)
	_burst_particles.initial_velocity_min = 95.0
	_burst_particles.initial_velocity_max = 290.0
	_burst_particles.scale_amount_min = 3.5
	_burst_particles.scale_amount_max = 8.0
	_burst_particles.color = Color("#F59E0B")
	add_child(_burst_particles)

	_stage_root = Control.new()
	_stage_root.name = "StageRoot"
	_stage_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage_root)

	# Center-top live player character spotlight stage
	_avatar_holder = Control.new()
	_avatar_holder.name = "AvatarHolder"
	_avatar_holder.position = Vector2(270.0, 265.0)
	_avatar_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_root.add_child(_avatar_holder)

	if KUNIO_AVATAR_SCENE != null:
		_avatar = KUNIO_AVATAR_SCENE.instantiate() as Node2D
		_avatar.name = "EvoKunioAvatar"
		_avatar.scale = Vector2(1.45, 1.45)
		_avatar_holder.add_child(_avatar)

	# Heavy Red/Gold Thai Promotion Stamp ("ตราประทับเลื่อนขั้น!")
	_stamp_panel = PanelContainer.new()
	_stamp_panel.name = "ThaiPromotionStamp"
	_stamp_panel.visible = false
	_stamp_panel.position = Vector2(105.0, 74.0)
	_stamp_panel.size = Vector2(330.0, 62.0)
	_stamp_panel.custom_minimum_size = Vector2(330.0, 62.0)
	_stamp_panel.pivot_offset = Vector2(165.0, 31.0)
	_stamp_panel.rotation_degrees = -5.0
	_stamp_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stamp_panel.add_theme_stylebox_override("panel", UIStyle2499.make_arcade_box(Color("#991B1B"), Color("#FDE047"), 8, 4, 4, 4, 5, 10.0, 6.0, 10.0, 6.0, Vector2(3, 3), Color("#111111")))
	_stage_root.add_child(_stamp_panel)

	_stamp_lbl = Label.new()
	_stamp_lbl.text = "ตราประทับเลื่อนขั้น!"
	_stamp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stamp_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_stamp_lbl.add_theme_font_size_override("font_size", 24)
	_stamp_lbl.add_theme_color_override("font_color", Color("#FDE047"))
	_stamp_lbl.add_theme_color_override("font_outline_color", Color("#111111"))
	_stamp_lbl.add_theme_constant_override("outline_size", 4)
	_stamp_panel.add_child(_stamp_lbl)

	# Bottom summary card (New Tier Title, Stat Points Bonus, Unlocked Features Checklist, [ลุยต่อ!])
	_summary_card = PanelContainer.new()
	_summary_card.name = "EvoSummaryCard"
	_summary_card.visible = false
	_summary_card.position = Vector2(28.0, 392.0)
	_summary_card.size = Vector2(484.0, 496.0)
	_summary_card.custom_minimum_size = Vector2(484.0, 0.0)
	_summary_card.pivot_offset = Vector2(242.0, 210.0)
	_summary_card.add_theme_stylebox_override("panel", UIStyle2499.make_arcade_box(Color("#FFFDF5"), Color("#F59E0B"), 8, 4, 4, 4, 5, 14.0, 12.0, 14.0, 12.0, Vector2(4, 4), Color("#111111")))
	_stage_root.add_child(_summary_card)

	var svb := VBoxContainer.new()
	svb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	svb.add_theme_constant_override("separation", 8)
	_summary_card.add_child(svb)

	_stars_holder = HBoxContainer.new()
	_stars_holder.alignment = BoxContainer.ALIGNMENT_CENTER
	svb.add_child(_stars_holder)

	_tier_title_lbl = Label.new()
	_tier_title_lbl.name = "NewTierTitleLabel"
	_tier_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tier_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tier_title_lbl.add_theme_font_size_override("font_size", 23)
	_tier_title_lbl.add_theme_color_override("font_color", Color("#D92D20"))
	_tier_title_lbl.add_theme_color_override("font_outline_color", Color("#FEF08A"))
	_tier_title_lbl.add_theme_constant_override("outline_size", 2)
	svb.add_child(_tier_title_lbl)

	_sp_bonus_lbl = Label.new()
	_sp_bonus_lbl.name = "StatPointsBonusLabel"
	_sp_bonus_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sp_bonus_lbl.add_theme_font_size_override("font_size", 17)
	_sp_bonus_lbl.add_theme_color_override("font_color", Color("#B45309"))
	svb.add_child(_sp_bonus_lbl)

	var check_panel := PanelContainer.new()
	check_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIStyle2499.apply_panel(check_panel, "wood")
	svb.add_child(check_panel)

	_checklist_box = VBoxContainer.new()
	_checklist_box.name = "UnlocksChecklistBox"
	_checklist_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_checklist_box.add_theme_constant_override("separation", 5)
	check_panel.add_child(_checklist_box)

	_btn_continue = Button.new()
	_btn_continue.name = "BtnEvoContinue"
	_btn_continue.text = "ลุยต่อ!"
	_btn_continue.custom_minimum_size = Vector2(0, 54)
	_btn_continue.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIStyle2499.apply_button(_btn_continue, "gold", 20)
	_btn_continue.pressed.connect(close_cutscene)
	svb.add_child(_btn_continue)

	_tap_hint_lbl = Label.new()
	_tap_hint_lbl.name = "TapHintLabel"
	_tap_hint_lbl.text = "แตะหน้าจอเพื่อข้ามอนิเมชัน"
	_tap_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tap_hint_lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_tap_hint_lbl.offset_top = -50.0
	_tap_hint_lbl.offset_bottom = -18.0
	_tap_hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tap_hint_lbl.add_theme_font_size_override("font_size", 14)
	_tap_hint_lbl.add_theme_color_override("font_color", Color("#FDE047"))
	_tap_hint_lbl.add_theme_color_override("font_outline_color", Color("#111111"))
	_tap_hint_lbl.add_theme_constant_override("outline_size", 3)
	add_child(_tap_hint_lbl)

	_screen_flash = ColorRect.new()
	_screen_flash.name = "ScreenFlash"
	_screen_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen_flash.color = Color(1.0, 0.92, 0.45, 0.0)
	add_child(_screen_flash)


func _process(delta: float) -> void:
	if not visible:
		return
	if _shake_time > 0.0:
		_shake_time = maxf(_shake_time - delta, 0.0)
		_stage_root.position = Vector2(
			randf_range(-_shake_mag, _shake_mag),
			randf_range(-_shake_mag * 0.7, _shake_mag * 0.7)
		)
		if _shake_time <= 0.0:
			_stage_root.position = Vector2.ZERO


func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	var pressed: bool = false
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		pressed = true
	elif event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		pressed = true
	if pressed and _phase != "revealed" and _phase != "idle":
		fast_forward()


func is_open() -> bool:
	return visible


func get_canvas_layer() -> int:
	var p: Node = get_parent()
	if p is CanvasLayer:
		return (p as CanvasLayer).layer
	return 110


func open_cutscene(res: Dictionary) -> Dictionary:
	_kill_tweens()
	_result = res.duplicate(true)

	var new_tier: int = int(_result.get("new_tier", int(SaveManager.state.get("tier", 2))))
	var tier_cfg: Dictionary = ConfigManager.get_tier_data(new_tier)
	var tier_name: String = str(_result.get("tier_name", str(tier_cfg.get("name", "ขั้น %d" % new_tier))))
	var sp_bonus: int = int(_result.get("stat_points_gained", ConfigManager.get_tier_evo_stat_points_bonus(new_tier)))

	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_phase = "spotlight"
	_shake_time = 0.0
	_stage_root.position = Vector2.ZERO

	_spotlight_poly.visible = true
	_spotlight_poly.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_aura_pillar.visible = false
	_spiral_particles.emitting = false
	_burst_particles.emitting = false
	_stamp_panel.visible = false
	_summary_card.visible = false
	_tap_hint_lbl.visible = true
	_screen_flash.color = Color(1.0, 0.92, 0.45, 0.0)

	# Populate live player KunioAvatar
	if _avatar != null and is_instance_valid(_avatar):
		_avatar.position = Vector2.ZERO
		_avatar.scale = Vector2(1.45, 1.45)
		if _avatar.has_method("apply_from_state"):
			_avatar.call("apply_from_state", SaveManager.state)
		if _avatar.has_method("play_idle"):
			_avatar.call("play_idle")

	_populate_summary(new_tier, tier_name, sp_bonus, tier_cfg)

	if DisplayServer.get_name() == "headless":
		_reveal_final()
		return {"ok": true, "new_tier": new_tier, "tier_name": tier_name, "layer": get_canvas_layer()}

	_play_sfx("loupe_shimmer")
	# 2.2s full sequence:
	# 0.00-0.60s: Dramatic retro spotlight sweeps in on player character
	_tween = create_tween()
	_tween.tween_property(_spotlight_poly, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(0.15)

	# 0.60-1.45s: Golden 1956 aura pillar spirals upward + character leaps/poses
	_tween.tween_callback(func() -> void:
		_phase = "pillar"
		_aura_pillar.visible = true
		_aura_pillar.modulate.a = 0.0
		_spiral_particles.emitting = true
		_play_sfx("cheat_death_gong")
		if _avatar != null and is_instance_valid(_avatar) and _avatar.has_method("play_raise_weapon"):
			_avatar.call("play_raise_weapon")
	)
	_tween.tween_property(_aura_pillar, "modulate:a", 0.92, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if _avatar != null:
		_tween.parallel().tween_property(_avatar, "position:y", -28.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_tween.tween_property(_avatar, "position:y", 0.0, 0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	else:
		_tween.tween_interval(0.50)

	# 1.45-2.20s: Heavy Red/Gold Thai Stamp slams down + shake + SFX + summary card pop
	_tween.tween_callback(_slam_promotion_stamp)
	_tween.tween_interval(0.55)
	_tween.tween_callback(_reveal_final)

	return {"ok": true, "new_tier": new_tier, "tier_name": tier_name, "layer": get_canvas_layer()}


func _slam_promotion_stamp() -> void:
	if _phase == "revealed":
		return
	_phase = "stamp"
	_stamp_panel.visible = true
	_stamp_panel.scale = Vector2(2.6, 2.6)
	_stamp_panel.modulate.a = 0.0
	var st_tw: Tween = create_tween()
	st_tw.tween_property(_stamp_panel, "scale", Vector2(1.0, 1.0), 0.16).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	st_tw.parallel().tween_property(_stamp_panel, "modulate:a", 1.0, 0.12)
	st_tw.tween_callback(func() -> void:
		_trigger_shake(14.0, 0.32)
		_play_sfx("punch")
		_play_sfx("gacha_ssr")
		_flash(Color(1.0, 0.90, 0.35, 0.78), 0.42)
		_burst_particles.restart()
		_burst_particles.emitting = true
	)


func fast_forward() -> void:
	_kill_tweens()
	_screen_flash.color.a = 0.0
	_reveal_final()


func _reveal_final() -> void:
	if _phase == "revealed":
		return
	_phase = "revealed"
	_tap_hint_lbl.visible = false
	_spotlight_poly.visible = true
	_spotlight_poly.modulate.a = 0.85
	_aura_pillar.visible = true
	_aura_pillar.modulate.a = 0.65
	_spiral_particles.emitting = true
	_stamp_panel.visible = true
	_stamp_panel.scale = Vector2.ONE
	_stamp_panel.modulate.a = 1.0
	if _avatar != null and is_instance_valid(_avatar):
		_avatar.position = Vector2.ZERO
		if _avatar.has_method("apply_from_state"):
			_avatar.call("apply_from_state", SaveManager.state)
	_summary_card.visible = true
	if DisplayServer.get_name() != "headless":
		_summary_card.scale = Vector2(0.75, 0.75)
		var pop_tw: Tween = create_tween()
		pop_tw.tween_property(_summary_card, "scale", Vector2(1.04, 1.04), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		pop_tw.tween_property(_summary_card, "scale", Vector2.ONE, 0.10)


func _populate_summary(new_tier: int, tier_name: String, sp_bonus: int, tier_cfg: Dictionary) -> void:
	for ch in _stars_holder.get_children():
		ch.queue_free()
	_stars_holder.add_child(UIStyle2499.build_star_row(mini(new_tier, 5), 5, 22, true))

	_tier_title_lbl.text = "ขั้น %d: %s" % [new_tier, tier_name]
	_sp_bonus_lbl.text = "รับโบนัส +%d แต้ม Stat ทันที!" % sp_bonus

	for ch in _checklist_box.get_children():
		ch.queue_free()

	var hdr := Label.new()
	hdr.text = "สิทธิ์ปลดล็อก & ของรางวัลที่ได้รับ"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 14)
	hdr.add_theme_color_override("font_color", Color("#FDE047"))
	_checklist_box.add_child(hdr)

	var checks: Array[String] = []
	var promo: Dictionary = _result.get("promo_guarantee", {}) as Dictionary
	var s_parts: Array = promo.get("guaranteed_slots", []) as Array
	var g_items: Array = _result.get("guaranteed_items", []) as Array
	if not s_parts.is_empty():
		checks.append("[✓] อัปเกรดอวัยวะเกรด S ทันที: %s" % ", ".join(s_parts))
	if not g_items.is_empty():
		checks.append("[✓] รับอุปกรณ์เกรด S เข้ากระเป๋า x%d ชิ้น!" % g_items.size())
	if bool(_result.get("skill_draft_granted", new_tier >= 2)):
		checks.append("[✓] สิทธิ์เลือกสกิลประจำซอยฟรี +1 (3 ใบเลือก 1)")
	var cd_sec: int = int(tier_cfg.get("steal_cooldown_sec", 35))
	checks.append("[✓] คูลดาวน์ล้วงกระเป๋าลดเหลือ %d วินาที" % cd_sec)
	if new_tier == 2:
		checks.append("[✓] ปลดล็อกช่องรอยสัก (Tattoo / AURA)!")
		checks.append("[✓] ปลดล็อกตลาดมืด 2499 (Black Market)!")
	var move_unlocks: Array[int] = ConfigManager.get_combat_move_slot_unlock_tiers()
	if move_unlocks.has(new_tier):
		checks.append("[✓] ปลดล็อกช่องท่าไม้ตายนักเลงใหม่ +1 ช่อง!")
	if new_tier >= 6:
		checks.append("[✓] ปลดล็อกออร่าทองเจ้าพ่อ + บอดี้การ์ด + ศึกชิงประเทศ!")

	for line in checks:
		var lbl := Label.new()
		lbl.text = line
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", Color("#FAF6EF"))
		_checklist_box.add_child(lbl)


func close_cutscene() -> void:
	_kill_tweens()
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_spiral_particles.emitting = false
	_burst_particles.emitting = false
	_spotlight_poly.visible = false
	_aura_pillar.visible = false
	var done_res: Dictionary = _result.duplicate(true)
	_result = {}
	_phase = "idle"
	evolution_cutscene_closed.emit(done_res)


func _kill_tweens() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_tween = null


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
