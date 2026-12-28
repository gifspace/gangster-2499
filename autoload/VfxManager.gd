extends Node

## VfxManager Autoload — High-Excitement Combat Juice & Universal Reveal Theater (Patch F).
## Strictly WebGL 2 Compatibility safe (CPUParticles2D + Tween + CanvasItem + Polygon2D, zero shaders).
## Provides:
##  - Brief hitstop micro-freeze (0.04s) on Crits & Perfect Counters
##  - Impact starbursts on every hit + expanding shockwave rings on AoE/Counters
##  - Magnetic Cash coin & EXP orb arcs flying into the top HUD bars
##  - Punchy scale-bounce floating damage text
##  - Golden milestone & bounty celebration flashes
##  - Universal RevealCutsceneModal hosting

const REVEAL_MODAL_SCENE_PATH := "res://scenes/common/reveal_cutscene_modal.tscn"

var _overlay_layer: CanvasLayer = null
var _reveal_layer: CanvasLayer = null
var _hud_vfx_root: Control = null
var _flash_rect: ColorRect = null
var _milestone_banner: PanelContainer = null
var _milestone_title: Label = null
var _milestone_sub: Label = null
var _milestone_particles: CPUParticles2D = null
var _reveal_modal: Control = null

var _hitstop_active: bool = false
var _hitstop_count: int = 0
var _vfx_spawn_count: int = 0


class ShockwaveRing extends Node2D:
	var radius: float = 10.0
	var max_radius: float = 90.0
	var ring_color: Color = Color("#fde047")
	var line_width: float = 5.0

	func _draw() -> void:
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 28, ring_color, line_width, true)


func _ready() -> void:
	_setup_layers()
	var bus: Node = get_node_or_null("/root/EventBus")
	if bus != null:
		if bus.has_signal("reveal_requested") and not bus.is_connected("reveal_requested", Callable(self, "open_reveal_cutscene")):
			bus.connect("reveal_requested", Callable(self, "open_reveal_cutscene"))
		if bus.has_signal("milestone_x2_reached") and not bus.is_connected("milestone_x2_reached", Callable(self, "_on_milestone_x2_reached")):
			bus.connect("milestone_x2_reached", Callable(self, "_on_milestone_x2_reached"))
		if bus.has_signal("wanted_bounty_claimed") and not bus.is_connected("wanted_bounty_claimed", Callable(self, "_on_wanted_bounty_claimed")):
			bus.connect("wanted_bounty_claimed", Callable(self, "_on_wanted_bounty_claimed"))


func _setup_layers() -> void:
	_overlay_layer = CanvasLayer.new()
	_overlay_layer.name = "VfxOverlayLayer"
	_overlay_layer.layer = 90
	add_child(_overlay_layer)

	_hud_vfx_root = Control.new()
	_hud_vfx_root.name = "HudVfxRoot"
	_hud_vfx_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_vfx_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_layer.add_child(_hud_vfx_root)

	_flash_rect = ColorRect.new()
	_flash_rect.name = "GlobalScreenFlash"
	_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_rect.color = Color(1.0, 0.92, 0.45, 0.0)
	_hud_vfx_root.add_child(_flash_rect)

	_milestone_particles = CPUParticles2D.new()
	_milestone_particles.position = Vector2(270.0, 220.0)
	_milestone_particles.emitting = false
	_milestone_particles.one_shot = true
	_milestone_particles.amount = 34
	_milestone_particles.lifetime = 0.9
	_milestone_particles.explosiveness = 0.88
	_milestone_particles.spread = 180.0
	_milestone_particles.gravity = Vector2(0, 180)
	_milestone_particles.initial_velocity_min = 80.0
	_milestone_particles.initial_velocity_max = 210.0
	_milestone_particles.scale_amount_min = 3.0
	_milestone_particles.scale_amount_max = 6.5
	_milestone_particles.color = Color("#fde047")
	_overlay_layer.add_child(_milestone_particles)

	_milestone_banner = PanelContainer.new()
	_milestone_banner.visible = false
	_milestone_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_milestone_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_milestone_banner.offset_left = -220.0
	_milestone_banner.offset_top = 132.0
	_milestone_banner.offset_right = 220.0
	_milestone_banner.offset_bottom = 206.0
	var b_style := StyleBoxFlat.new()
	b_style.bg_color = Color("#7c2d12")
	b_style.border_color = Color("#fde047")
	b_style.set_corner_radius_all(12)
	b_style.set_border_width_all(3)
	_milestone_banner.add_theme_stylebox_override("panel", b_style)
	_hud_vfx_root.add_child(_milestone_banner)

	var m_vb := VBoxContainer.new()
	m_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	m_vb.add_theme_constant_override("separation", 2)
	_milestone_banner.add_child(m_vb)

	_milestone_title = Label.new()
	_milestone_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_milestone_title.add_theme_font_size_override("font_size", 18)
	_milestone_title.add_theme_color_override("font_color", Color("#fde047"))
	m_vb.add_child(_milestone_title)

	_milestone_sub = Label.new()
	_milestone_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_milestone_sub.add_theme_font_size_override("font_size", 12)
	_milestone_sub.add_theme_color_override("font_color", Color("#faf6ef"))
	m_vb.add_child(_milestone_sub)

	_reveal_layer = CanvasLayer.new()
	_reveal_layer.name = "RevealTheaterLayer"
	_reveal_layer.layer = 100
	add_child(_reveal_layer)


# --- 1. Hitstop Micro-Freeze (0.04s on Crits & Perfect Counters) ---

func trigger_hitstop(duration_sec: float = 0.04) -> void:
	_hitstop_count += 1
	var dur: float = clampf(duration_sec, 0.015, 0.08)
	# Never alter Engine.time_scale in headless test mode so SceneTree tests stay instant and deterministic
	if DisplayServer.get_name() == "headless":
		return
	if _hitstop_active:
		return
	_hitstop_active = true
	Engine.time_scale = 0.05
	var t: SceneTreeTimer = get_tree().create_timer(dur, true, false, true)
	t.timeout.connect(func() -> void:
		Engine.time_scale = 1.0
		_hitstop_active = false
	)


func get_hitstop_count() -> int:
	return _hitstop_count


func get_vfx_spawn_count() -> int:
	return _vfx_spawn_count


# --- 2. Combat Juice: Starbursts, Shockwaves, Magnetic HUD Orbs, Punchy Damage Text ---

func spawn_impact_starburst(parent: Node, pos: Vector2, color: Color = Color("#fde047"), is_crit: bool = false) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	_vfx_spawn_count += 1
	var star := Node2D.new()
	star.position = pos
	star.z_index = 12
	var pts: Array[Vector2] = []
	var spikes: int = 8 if is_crit else 6
	var outer_r: float = 28.0 if is_crit else 17.0
	var inner_r: float = 10.0 if is_crit else 6.0
	for i in range(spikes * 2):
		var ang: float = (TAU * float(i)) / float(spikes * 2)
		var rad: float = outer_r if (i % 2 == 0) else inner_r
		pts.append(Vector2(cos(ang), sin(ang)) * rad)
	var poly := Polygon2D.new()
	poly.polygon = PackedVector2Array(pts)
	poly.color = color
	star.add_child(poly)

	var sparks := CPUParticles2D.new()
	sparks.emitting = true
	sparks.one_shot = true
	sparks.amount = 12 if is_crit else 6
	sparks.lifetime = 0.28 if is_crit else 0.20
	sparks.explosiveness = 0.95
	sparks.spread = 180.0
	sparks.gravity = Vector2(0, 120)
	sparks.initial_velocity_min = 60.0
	sparks.initial_velocity_max = 160.0 if is_crit else 105.0
	sparks.scale_amount_min = 2.0
	sparks.scale_amount_max = 4.5 if is_crit else 3.0
	sparks.color = color
	star.add_child(sparks)
	parent.add_child(star)

	star.scale = Vector2(0.35, 0.35)
	var tw: Tween = star.create_tween()
	tw.tween_property(star, "scale", Vector2(1.25, 1.25) if is_crit else Vector2(1.05, 1.05), 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(poly, "modulate:a", 0.0, 0.16)
	tw.tween_interval(0.18)
	tw.tween_callback(star.queue_free)


func spawn_shockwave_ring(parent: Node, pos: Vector2, color: Color = Color("#fde047"), max_radius: float = 95.0) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	_vfx_spawn_count += 1
	var ring := ShockwaveRing.new()
	ring.position = pos
	ring.radius = 12.0
	ring.max_radius = max_radius
	ring.ring_color = color
	ring.z_index = 11
	parent.add_child(ring)

	var tw: Tween = ring.create_tween()
	tw.tween_method(func(r: float) -> void:
		if is_instance_valid(ring):
			ring.radius = r
			ring.queue_redraw()
	, 12.0, max_radius, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(ring, "modulate:a", 0.0, 0.30)
	tw.tween_callback(ring.queue_free)


func spawn_hud_magnet_orbs(origin_global: Vector2, is_cash: bool = true, count: int = 3) -> void:
	if _hud_vfx_root == null:
		return
	_vfx_spawn_count += 1
	# Top HUD targets: Cash sits top-left (~x=92, y=68), EXP bar sits top-center (~x=265, y=48)
	var target_pos: Vector2 = Vector2(92.0, 68.0) if is_cash else Vector2(265.0, 48.0)
	var clamped_origin := Vector2(clampf(origin_global.x, 20.0, 520.0), clampf(origin_global.y, 80.0, 900.0))
	var orb_count: int = clampi(count, 1, 6)
	for i in range(orb_count):
		var orb := Label.new()
		orb.text = "$" if is_cash else "EXP"
		orb.position = clamped_origin + Vector2(randf_range(-18.0, 18.0), randf_range(-12.0, 12.0))
		orb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		orb.add_theme_font_size_override("font_size", 14 if is_cash else 10)
		orb.add_theme_color_override("font_color", Color("#fde047") if is_cash else Color("#38bdf8"))
		orb.add_theme_color_override("font_outline_color", Color("#111827"))
		orb.add_theme_constant_override("outline_size", 3)
		_hud_vfx_root.add_child(orb)

		var arc_mid := Vector2(
			lerpf(orb.position.x, target_pos.x, 0.45) + randf_range(-38.0, 38.0),
			minf(orb.position.y, target_pos.y) - randf_range(26.0, 64.0)
		)
		var tw: Tween = orb.create_tween()
		tw.tween_interval(float(i) * 0.045)
		tw.tween_property(orb, "position", arc_mid, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(orb, "position", target_pos, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(orb, "scale", Vector2(0.55, 0.55), 0.34)
		tw.parallel().tween_property(orb, "modulate:a", 0.0, 0.36)
		tw.tween_callback(orb.queue_free)


func spawn_punchy_damage_text(parent: Node, text: String, pos: Vector2, color: Color, font_size: int = 15, is_crit: bool = false, duration_sec: float = 0.95) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	_vfx_spawn_count += 1
	var lbl := Label.new()
	lbl.text = text
	lbl.position = pos
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color("#111827"))
	lbl.add_theme_constant_override("outline_size", 5 if (is_crit or font_size >= 20) else 3)
	lbl.scale = Vector2(0.45, 0.45)
	parent.add_child(lbl)

	var peak_scale: Vector2 = Vector2(1.42, 1.42) if is_crit else Vector2(1.16, 1.16)
	var rise_dist: float = 52.0 if is_crit else 36.0
	var tw: Tween = lbl.create_tween()
	tw.tween_property(lbl, "scale", peak_scale, 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "scale", Vector2.ONE, 0.10)
	tw.parallel().tween_property(lbl, "position:y", pos.y - rise_dist, duration_sec).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, duration_sec * 0.55).set_delay(duration_sec * 0.45)
	tw.tween_callback(lbl.queue_free)


# --- 3. Screen Flashes & Milestone / Bounty Celebration ---

func play_screen_flash(color: Color = Color("#fde047"), peak_alpha: float = 0.55, duration: float = 0.35) -> void:
	if _flash_rect == null:
		return
	_flash_rect.color = Color(color.r, color.g, color.b, clampf(peak_alpha, 0.0, 0.95))
	var tw: Tween = _flash_rect.create_tween()
	tw.tween_property(_flash_rect, "color:a", 0.0, maxf(duration, 0.1))


func play_milestone_flash(title_text: String, subtitle_text: String = "") -> void:
	play_screen_flash(Color("#fde047"), 0.58, 0.42)
	if _milestone_particles != null:
		_milestone_particles.restart()
		_milestone_particles.emitting = true
	if _milestone_banner != null and _milestone_title != null and _milestone_sub != null:
		_milestone_title.text = title_text
		_milestone_sub.text = subtitle_text
		_milestone_banner.visible = true
		_milestone_banner.modulate.a = 1.0
		_milestone_banner.scale = Vector2(0.7, 0.7)
		var tw: Tween = _milestone_banner.create_tween()
		tw.tween_property(_milestone_banner, "scale", Vector2(1.06, 1.06), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(_milestone_banner, "scale", Vector2.ONE, 0.12)
		tw.tween_interval(1.9)
		tw.tween_property(_milestone_banner, "modulate:a", 0.0, 0.35)
		tw.tween_callback(func() -> void:
			if is_instance_valid(_milestone_banner):
				_milestone_banner.visible = false
		)
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", "gacha_ssr")


func _on_milestone_x2_reached(target_type: String, target_id: String, level: int, multiplier: int) -> void:
	var label_name: String = target_id
	if target_type == "crew":
		var cfg: Node = get_node_or_null("/root/ConfigManager")
		if cfg != null and cfg.has_method("get_gang_crew_member"):
			var cdef: Dictionary = cfg.call("get_gang_crew_member", target_id) as Dictionary
			label_name = str(cdef.get("name", target_id))
	play_milestone_flash(
		"ปลดล็อกขั้นทอง Lv.%d — x%d พลังถาวร!" % [level, multiplier],
		"%s พลังพุ่งแบบก้าวกระโดด (x2 Milestone!)" % label_name
	)


func _on_wanted_bounty_claimed(bounty: Dictionary) -> void:
	play_milestone_flash(
		"ปิดบัญชีค่าหัว 2499!",
		"รับรางวัล +%d Cash + %d S Shard!" % [int(bounty.get("cash_gained", 0)), int(bounty.get("shards_gained", 0))]
	)


# --- 4. Universal Reveal Cutscene Modal Hosting ---

func get_or_create_reveal_modal() -> Control:
	if _reveal_modal != null and is_instance_valid(_reveal_modal):
		return _reveal_modal
	if not ResourceLoader.exists(REVEAL_MODAL_SCENE_PATH):
		return null
	var packed: PackedScene = load(REVEAL_MODAL_SCENE_PATH) as PackedScene
	if packed == null:
		return null
	_reveal_modal = packed.instantiate() as Control
	_reveal_layer.add_child(_reveal_modal)
	return _reveal_modal


func open_reveal_cutscene(payload: Dictionary) -> Dictionary:
	var modal: Control = get_or_create_reveal_modal()
	if modal == null or not modal.has_method("open_reveal"):
		return {"ok": false, "reason": "reveal_modal_unavailable"}
	return modal.call("open_reveal", payload) as Dictionary


func is_reveal_open() -> bool:
	return _reveal_modal != null and is_instance_valid(_reveal_modal) and _reveal_modal.visible


# --- 5. Patch G: Star Merge Cutscene & 1.2s Enhance Hammer-Spark Animation ---

var _merge_cutscene_count: int = 0
var _enhance_anim_count: int = 0


func get_merge_cutscene_count() -> int:
	return _merge_cutscene_count


func get_enhance_anim_count() -> int:
	return _enhance_anim_count


func _load_vfx_item_texture(item_data: Dictionary) -> Texture2D:
	var p: String = str(item_data.get("icon_path", "")).strip_edges()
	if not p.is_empty() and ResourceLoader.exists(p):
		return load(p) as Texture2D
	return null


func play_merge_cutscene(item_data: Dictionary, old_star: int, new_star: int) -> Dictionary:
	_merge_cutscene_count += 1
	_vfx_spawn_count += 1
	if _hud_vfx_root == null:
		return {"ok": false, "reason": "no_vfx_root"}

	var cfg: Node = get_node_or_null("/root/ConfigManager")
	var aura_col: Color = Color("#FACC15")
	var aura_name: String = "%d★" % new_star
	var bonus_pct: int = 0
	if cfg != null and cfg.has_method("get_star_aura_info"):
		var ainfo: Dictionary = cfg.call("get_star_aura_info", new_star) as Dictionary
		aura_col = Color(str(ainfo.get("color", "#FACC15")))
		aura_name = str(ainfo.get("name_th", aura_name))
		bonus_pct = int(round(float(ainfo.get("stat_bonus_pct", 0.0)) * 100.0))

	var overlay := ColorRect.new()
	overlay.name = "StarMergeCutsceneOverlay"
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.05, 0.03, 0.04, 0.82)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_hud_vfx_root.add_child(overlay)

	var tex: Texture2D = _load_vfx_item_texture(item_data)
	var item_name: String = str(item_data.get("name_th", item_data.get("name", "ไอเทม")))

	# Two icons slamming together from left and right
	var left_icon := _make_cutscene_icon_box(tex, "%d★" % old_star, Color("#9ca3af"))
	left_icon.position = Vector2(70.0, 390.0)
	overlay.add_child(left_icon)

	var right_icon := _make_cutscene_icon_box(tex, "%d★" % old_star, Color("#9ca3af"))
	right_icon.position = Vector2(374.0, 390.0)
	overlay.add_child(right_icon)

	var result_card := PanelContainer.new()
	result_card.visible = false
	result_card.position = Vector2(70.0, 310.0)
	result_card.custom_minimum_size = Vector2(400.0, 260.0)
	var r_style := StyleBoxFlat.new()
	r_style.bg_color = Color("#1e1b2e") if new_star >= 4 else Color("#faf6ef")
	r_style.border_color = aura_col
	r_style.set_corner_radius_all(14)
	r_style.set_border_width_all(4)
	result_card.add_theme_stylebox_override("panel", r_style)
	overlay.add_child(result_card)

	var rm := MarginContainer.new()
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		rm.add_theme_constant_override(side, 14)
	result_card.add_child(rm)

	var rvb := VBoxContainer.new()
	rvb.alignment = BoxContainer.ALIGNMENT_CENTER
	rvb.add_theme_constant_override("separation", 6)
	rm.add_child(rvb)

	var star_lbl := Label.new()
	star_lbl.text = "%s (%d★ → %d★)" % [aura_name, old_star, new_star]
	star_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	star_lbl.add_theme_font_size_override("font_size", 20)
	star_lbl.add_theme_color_override("font_color", aura_col)
	rvb.add_child(star_lbl)

	if tex != null:
		var r_icon := TextureRect.new()
		r_icon.texture = tex
		r_icon.custom_minimum_size = Vector2(88, 88)
		r_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		rvb.add_child(r_icon)

	var name_lbl := Label.new()
	name_lbl.text = "%s (+%d%% Stat Aura)" % [item_name, bonus_pct]
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_lbl.add_theme_font_size_override("font_size", 15)
	name_lbl.add_theme_color_override("font_color", Color("#faf6ef") if new_star >= 4 else Color("#1f2937"))
	rvb.add_child(name_lbl)

	var btn_ok := Button.new()
	btn_ok.text = "สุดจัด! รับเข้าคลัง"
	btn_ok.custom_minimum_size = Vector2(180, 38)
	btn_ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var btn_style := StyleBoxFlat.new()
	btn_style.bg_color = Color("#8b1e24")
	btn_style.border_color = aura_col
	btn_style.set_corner_radius_all(8)
	btn_style.set_border_width_all(2)
	btn_ok.add_theme_stylebox_override("normal", btn_style)
	btn_ok.add_theme_color_override("font_color", Color("#faf6ef"))
	btn_ok.pressed.connect(func() -> void:
		if is_instance_valid(overlay):
			overlay.queue_free()
	)
	rvb.add_child(btn_ok)

	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", "gacha_tick")

	if DisplayServer.get_name() == "headless":
		overlay.queue_free()
		return {"ok": true, "new_star": new_star, "aura_color": aura_col.to_html()}

	var tw: Tween = overlay.create_tween()
	tw.tween_property(left_icon, "position:x", 222.0, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(right_icon, "position:x", 222.0, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		if not is_instance_valid(overlay):
			return
		left_icon.visible = false
		right_icon.visible = false
		play_screen_flash(aura_col, 0.85, 0.40)
		var burst := CPUParticles2D.new()
		burst.position = Vector2(270.0, 440.0)
		burst.emitting = true
		burst.one_shot = true
		burst.amount = 42 if new_star >= 5 else 28
		burst.lifetime = 0.85
		burst.explosiveness = 0.92
		burst.spread = 180.0
		burst.gravity = Vector2(0, 140)
		burst.initial_velocity_min = 90.0
		burst.initial_velocity_max = 260.0
		burst.scale_amount_min = 3.0
		burst.scale_amount_max = 7.0
		burst.color = aura_col
		overlay.add_child(burst)
		result_card.visible = true
		result_card.scale = Vector2(0.55, 0.55)
		result_card.pivot_offset = Vector2(200.0, 130.0)
		var pop_tw: Tween = result_card.create_tween()
		pop_tw.tween_property(result_card, "scale", Vector2(1.08, 1.08), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		pop_tw.tween_property(result_card, "scale", Vector2.ONE, 0.12)
		if am != null and am.has_method("play_sfx"):
			am.call("play_sfx", "gacha_ssr")
	)
	return {"ok": true, "new_star": new_star, "aura_color": aura_col.to_html()}


func _make_cutscene_icon_box(tex: Texture2D, badge_txt: String, border_col: Color) -> PanelContainer:
	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(96, 96)
	var st := StyleBoxFlat.new()
	st.bg_color = Color("#faf6ef")
	st.border_color = border_col
	st.set_corner_radius_all(12)
	st.set_border_width_all(3)
	box.add_theme_stylebox_override("panel", st)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(vb)
	if tex != null:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.custom_minimum_size = Vector2(64, 64)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		vb.add_child(tr)
	var lbl := Label.new()
	lbl.text = badge_txt
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", Color("#8b1e24"))
	vb.add_child(lbl)
	return box


func play_enhance_animation(item_data: Dictionary, enhance_result: Dictionary) -> Dictionary:
	_enhance_anim_count += 1
	_vfx_spawn_count += 1
	if _hud_vfx_root == null:
		return {"ok": false, "reason": "no_vfx_root"}

	var succeeded: bool = bool(enhance_result.get("success", false))
	var broke: bool = bool(enhance_result.get("broke", false))
	var new_enh: int = int(enhance_result.get("new_enhance", int(item_data.get("enhance", 0))))
	var item_name: String = str(item_data.get("name_th", item_data.get("name", "ไอเทม")))

	if DisplayServer.get_name() == "headless":
		return {"ok": true, "duration_sec": 1.2, "success": succeeded, "broke": broke}

	var overlay := ColorRect.new()
	overlay.name = "EnhanceHammerOverlay"
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.06, 0.04, 0.03, 0.72)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_hud_vfx_root.add_child(overlay)

	var card := PanelContainer.new()
	card.position = Vector2(95.0, 350.0)
	card.custom_minimum_size = Vector2(350.0, 210.0)
	var st := StyleBoxFlat.new()
	st.bg_color = Color("#1f2937")
	st.border_color = Color("#f59e0b")
	st.set_corner_radius_all(14)
	st.set_border_width_all(3)
	card.add_theme_stylebox_override("panel", st)
	overlay.add_child(card)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 8)
	card.add_child(vb)

	var hammer_lbl := Label.new()
	hammer_lbl.text = "[ตีเหล็ก 2499!]"
	hammer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hammer_lbl.add_theme_font_size_override("font_size", 24)
	hammer_lbl.add_theme_color_override("font_color", Color("#fde047"))
	hammer_lbl.pivot_offset = Vector2(150.0, 18.0)
	vb.add_child(hammer_lbl)

	var sub_lbl := Label.new()
	sub_lbl.text = "กำลังตีบวก %s..." % item_name
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub_lbl.add_theme_font_size_override("font_size", 14)
	sub_lbl.add_theme_color_override("font_color", Color("#faf6ef"))
	vb.add_child(sub_lbl)

	var sparks := CPUParticles2D.new()
	sparks.position = Vector2(270.0, 440.0)
	sparks.emitting = false
	sparks.one_shot = true
	sparks.amount = 24
	sparks.lifetime = 0.45
	sparks.explosiveness = 0.9
	sparks.spread = 180.0
	sparks.gravity = Vector2(0, 220)
	sparks.initial_velocity_min = 70.0
	sparks.initial_velocity_max = 190.0
	sparks.scale_amount_min = 2.5
	sparks.scale_amount_max = 5.5
	sparks.color = Color("#fde047")
	overlay.add_child(sparks)

	var am: Node = get_node_or_null("/root/AudioManager")
	var tw: Tween = overlay.create_tween()
	# 1.2s total hammer-spark animation: 2 strikes (0.0-0.65s) + climax reveal (0.65-1.2s)
	tw.tween_property(hammer_lbl, "rotation_degrees", -28.0, 0.14)
	tw.tween_property(hammer_lbl, "rotation_degrees", 14.0, 0.12).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		if is_instance_valid(sparks):
			sparks.restart()
			sparks.emitting = true
		if am != null and am.has_method("play_sfx"):
			am.call("play_sfx", "punch")
	)
	tw.tween_property(hammer_lbl, "rotation_degrees", -30.0, 0.16)
	tw.tween_property(hammer_lbl, "rotation_degrees", 16.0, 0.12).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		if not is_instance_valid(overlay):
			return
		var res_col: Color = Color("#22C55E") if succeeded else (Color("#ef4444") if broke else Color("#f59e0b"))
		sparks.color = res_col
		sparks.restart()
		sparks.emitting = true
		play_screen_flash(res_col, 0.55 if succeeded else 0.45, 0.30)
		hammer_lbl.rotation_degrees = 0.0
		if succeeded:
			hammer_lbl.text = "ตีบวกติด! +%d" % new_enh
			sub_lbl.text = "%s แกร่งขึ้น +%d%%!" % [item_name, new_enh * 12]
		elif broke:
			hammer_lbl.text = "แตกร้าวชั่วคราว!"
			sub_lbl.text = "%s คงระดับ +%d (ไม่หาย!) ซ่อมด่วนได้ด้วย Gems" % [item_name, new_enh]
		else:
			hammer_lbl.text = "พลาดแต่ปลอดภัย!"
			sub_lbl.text = "%s คงระดับ +%d ไม่ชำรุด" % [item_name, new_enh]
		hammer_lbl.add_theme_color_override("font_color", res_col)
		if am != null and am.has_method("play_sfx"):
			am.call("play_sfx", "gacha_ssr" if succeeded else "punch")
	)
	tw.tween_interval(0.66)
	tw.tween_callback(func() -> void:
		if is_instance_valid(overlay):
			overlay.queue_free()
	)
	return {"ok": true, "duration_sec": 1.2, "success": succeeded, "broke": broke}

