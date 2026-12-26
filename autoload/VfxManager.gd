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
