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
const BODY_PART_GACHA_SCRIPT_PATH := "res://scenes/common/body_part_gacha_cutscene.gd"
const TIER_EVO_CUTSCENE_SCRIPT_PATH := "res://scenes/common/tier_evolution_cutscene.gd"

var _overlay_layer: CanvasLayer = null
var _modal_layer: CanvasLayer = null
var _reveal_layer: CanvasLayer = null
var _body_part_gacha_layer: CanvasLayer = null
var _tier_evo_layer: CanvasLayer = null
var _hud_vfx_root: Control = null
var _flash_rect: ColorRect = null
var _milestone_banner: PanelContainer = null
var _milestone_title: Label = null
var _milestone_sub: Label = null
var _milestone_particles: CPUParticles2D = null
var _reveal_modal: Control = null
var _body_part_gacha_modal: Control = null
var _tier_evo_modal: Control = null
var _steal_reward_modal: Control = null

var _hitstop_active: bool = false
var _hitstop_count: int = 0
var _vfx_spawn_count: int = 0
var _body_part_gacha_count: int = 0
var _tier_evo_cutscene_count: int = 0


class ShockwaveRing extends Node2D:
	var radius: float = 10.0
	var max_radius: float = 90.0
	var ring_color: Color = Color("#fde047")
	var line_width: float = 5.0

	func _draw() -> void:
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 28, ring_color, line_width, true)


func _ready() -> void:
	_setup_layers()
	var tree: SceneTree = get_tree()
	if tree != null and not tree.node_added.is_connected(_on_scene_node_added):
		tree.node_added.connect(_on_scene_node_added)
	var bus: Node = get_node_or_null("/root/EventBus")
	if bus != null:
		if bus.has_signal("reveal_requested") and not bus.is_connected("reveal_requested", Callable(self, "open_reveal_cutscene")):
			bus.connect("reveal_requested", Callable(self, "open_reveal_cutscene"))
		if bus.has_signal("milestone_x2_reached") and not bus.is_connected("milestone_x2_reached", Callable(self, "_on_milestone_x2_reached")):
			bus.connect("milestone_x2_reached", Callable(self, "_on_milestone_x2_reached"))
		if bus.has_signal("wanted_bounty_claimed") and not bus.is_connected("wanted_bounty_claimed", Callable(self, "_on_wanted_bounty_claimed")):
			bus.connect("wanted_bounty_claimed", Callable(self, "_on_wanted_bounty_claimed"))


func _on_scene_node_added(node: Node) -> void:
	if node is ScrollContainer:
		TouchScrollHelper.attach(node as ScrollContainer)
	if DisplayServer.get_name() == "headless":
		return
	if node is Button:
		_bind_button_juice(node as Button)


func _bind_button_juice(btn: Button) -> void:
	if btn == null or not is_instance_valid(btn) or btn.has_meta("_vfx_juice_bound"):
		return
	btn.set_meta("_vfx_juice_bound", true)
	# Patch M.1.1: Never shrink btn.scale on button_down (shrinking the Control hit-rect before
	# mouse_up drops edge taps in WebGL!). Use tactile tint on down and bounce only after pressed!
	btn.button_down.connect(func() -> void:
		if not is_instance_valid(btn) or btn.disabled:
			return
		btn.modulate = Color(0.90, 0.88, 0.84, 1.0)
	)
	btn.button_up.connect(func() -> void:
		if not is_instance_valid(btn):
			return
		btn.modulate = Color.WHITE
	)
	btn.pressed.connect(func() -> void:
		if not is_instance_valid(btn) or btn.disabled:
			return
		if btn.size != Vector2.ZERO:
			btn.pivot_offset = btn.size * 0.5
		var tw: Tween = btn.create_tween()
		tw.tween_property(btn, "scale", Vector2(1.03, 1.03), 0.06).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "scale", Vector2.ONE, 0.07)
	)
	btn.mouse_exited.connect(func() -> void:
		if is_instance_valid(btn):
			btn.modulate = Color.WHITE
			if btn.scale != Vector2.ONE:
				btn.scale = Vector2.ONE
	)


func get_modal_layer() -> CanvasLayer:
	if _modal_layer == null or not is_instance_valid(_modal_layer):
		_modal_layer = CanvasLayer.new()
		_modal_layer.name = "ModalCanvasLayer"
		_modal_layer.layer = 100
		add_child(_modal_layer)
	return _modal_layer


func attach_modal(modal: Control, z_order: int = 80) -> void:
	if modal == null or not is_instance_valid(modal):
		return
	var ml: CanvasLayer = get_modal_layer()
	modal.z_index = maxi(modal.z_index, z_order)
	if modal.get_parent() == ml:
		ml.move_child(modal, ml.get_child_count() - 1)
		return
	if modal.get_parent() != null:
		modal.get_parent().remove_child(modal)
	ml.add_child(modal)
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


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

	_modal_layer = CanvasLayer.new()
	_modal_layer.name = "ModalCanvasLayer"
	_modal_layer.layer = 100
	add_child(_modal_layer)

	_reveal_layer = _modal_layer

	_body_part_gacha_layer = CanvasLayer.new()
	_body_part_gacha_layer.name = "BodyPartGachaModalLayer"
	_body_part_gacha_layer.layer = 108
	add_child(_body_part_gacha_layer)

	_tier_evo_layer = CanvasLayer.new()
	_tier_evo_layer.name = "TierEvolutionCutsceneLayer"
	_tier_evo_layer.layer = 110
	add_child(_tier_evo_layer)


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


class SlashArcVfx extends Node2D:
	var radius: float = 52.0
	var angle_start_rad: float = -1.2
	var angle_end_rad: float = 1.1
	var thickness: float = 12.0
	var slash_color: Color = Color("#fde047")

	func _draw() -> void:
		draw_arc(Vector2.ZERO, radius, angle_start_rad, angle_end_rad, 20, Color(slash_color.r, slash_color.g, slash_color.b, 0.88), thickness, true)
		draw_arc(Vector2.ZERO, radius, angle_start_rad + 0.08, angle_end_rad - 0.08, 16, Color(1.0, 1.0, 1.0, 0.92), maxf(thickness * 0.40, 2.5), true)


func spawn_slash_arc(parent: Node, pos: Vector2, color: Color = Color("#fde047"), radius: float = 54.0, angle_start_deg: float = -65.0, angle_end_deg: float = 55.0, thickness: float = 11.0, duration: float = 0.22) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	_vfx_spawn_count += 1
	var arc := SlashArcVfx.new()
	arc.position = pos
	arc.radius = radius
	arc.angle_start_rad = deg_to_rad(angle_start_deg)
	arc.angle_end_rad = deg_to_rad(angle_end_deg)
	arc.thickness = thickness
	arc.slash_color = color
	arc.z_index = 14
	arc.scale = Vector2(0.55, 0.55)
	parent.add_child(arc)

	var tw: Tween = arc.create_tween()
	tw.tween_property(arc, "scale", Vector2(1.18, 1.12), duration * 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(arc, "rotation_degrees", 16.0, duration)
	tw.tween_property(arc, "modulate:a", 0.0, duration * 0.65)
	tw.tween_callback(arc.queue_free)


func spawn_dust_puff(parent: Node, pos: Vector2, count: int = 8) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	_vfx_spawn_count += 1
	var dust := CPUParticles2D.new()
	dust.position = pos
	dust.z_index = 9
	dust.emitting = true
	dust.one_shot = true
	dust.amount = clampi(count, 4, 18)
	dust.lifetime = 0.36
	dust.explosiveness = 0.90
	dust.direction = Vector2(-1.0, -0.45)
	dust.spread = 58.0
	dust.gravity = Vector2(0.0, 45.0)
	dust.initial_velocity_min = 24.0
	dust.initial_velocity_max = 78.0
	dust.scale_amount_min = 3.5
	dust.scale_amount_max = 8.0
	dust.color = Color(0.86, 0.78, 0.66, 0.72)
	parent.add_child(dust)

	var tw: Tween = dust.create_tween()
	tw.tween_interval(0.45)
	tw.tween_callback(dust.queue_free)


func spawn_afterimage(parent: Node, pos: Vector2, tint: Color = Color("#38bdf8"), duration: float = 0.24) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	_vfx_spawn_count += 1
	var ghost := Node2D.new()
	ghost.position = pos
	ghost.z_index = 10
	var pts := PackedVector2Array([
		Vector2(-16.0, -56.0), Vector2(16.0, -56.0),
		Vector2(22.0, -8.0), Vector2(14.0, 46.0),
		Vector2(-14.0, 46.0), Vector2(-22.0, -8.0),
	])
	var poly := Polygon2D.new()
	poly.polygon = pts
	poly.color = Color(tint.r, tint.g, tint.b, 0.52)
	ghost.add_child(poly)
	var head := Polygon2D.new()
	var hpts: Array[Vector2] = []
	for i in range(12):
		var a: float = (TAU * float(i)) / 12.0
		hpts.append(Vector2(0.0, -64.0) + Vector2(cos(a), sin(a)) * 16.0)
	head.polygon = PackedVector2Array(hpts)
	head.color = Color(tint.r, tint.g, tint.b, 0.58)
	ghost.add_child(head)
	parent.add_child(ghost)

	var tw: Tween = ghost.create_tween()
	tw.tween_property(ghost, "modulate:a", 0.0, duration)
	tw.parallel().tween_property(ghost, "scale", Vector2(1.16, 0.94), duration)
	tw.tween_callback(ghost.queue_free)


func spawn_projectile_trail(parent: Node, from_pos: Vector2, to_pos: Vector2, color: Color = Color("#fde047"), style: String = "linear", duration: float = 0.26) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	_vfx_spawn_count += 1
	match style:
		"boomerang":
			var proj := Node2D.new()
			proj.position = from_pos
			proj.z_index = 15
			var body := Polygon2D.new()
			body.polygon = PackedVector2Array([Vector2(-14, -7), Vector2(14, -5), Vector2(16, 5), Vector2(-14, 7)])
			body.color = color
			proj.add_child(body)
			parent.add_child(proj)
			var mid_hi := Vector2(lerpf(from_pos.x, to_pos.x, 0.55), minf(from_pos.y, to_pos.y) - 52.0)
			var mid_lo := Vector2(lerpf(from_pos.x, to_pos.x, 0.50), maxf(from_pos.y, to_pos.y) + 26.0)
			var tw: Tween = proj.create_tween()
			tw.tween_property(proj, "position", mid_hi, duration * 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(proj, "rotation_degrees", 540.0, duration * 1.15)
			tw.tween_property(proj, "position", to_pos + Vector2(36.0, -8.0), duration * 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_property(proj, "position", mid_lo, duration * 0.25)
			tw.tween_property(proj, "position", from_pos, duration * 0.25)
			tw.parallel().tween_property(proj, "modulate:a", 0.0, duration * 0.25)
			tw.tween_callback(proj.queue_free)
		"cyclone":
			var cyc := Node2D.new()
			cyc.position = from_pos
			cyc.z_index = 15
			for ring_i in range(3):
				var r_y: float = -float(ring_i) * 20.0
				var r_w: float = 18.0 + float(ring_i) * 10.0
				var band := Polygon2D.new()
				band.polygon = PackedVector2Array([
					Vector2(-r_w, r_y - 5.0), Vector2(r_w, r_y - 5.0),
					Vector2(r_w * 0.85, r_y + 5.0), Vector2(-r_w * 0.85, r_y + 5.0),
				])
				band.color = Color(color.r, color.g, color.b, 0.80 - float(ring_i) * 0.15)
				cyc.add_child(band)
			parent.add_child(cyc)
			var tw: Tween = cyc.create_tween()
			tw.tween_property(cyc, "position", to_pos + Vector2(60.0, 0.0), duration * 1.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(cyc, "scale", Vector2(1.45, 1.35), duration * 1.1)
			tw.tween_property(cyc, "modulate:a", 0.0, 0.16)
			tw.tween_callback(cyc.queue_free)
		"soundwave":
			for wi in range(3):
				var wave_pos := from_pos.lerp(to_pos, 0.25 + float(wi) * 0.32)
				spawn_shockwave_ring(parent, wave_pos, color, 58.0 + float(wi) * 26.0)
		"lightning":
			var bolt := Line2D.new()
			bolt.width = 7.0
			bolt.default_color = color
			bolt.z_index = 16
			var top_p := Vector2(to_pos.x + randf_range(-16.0, 16.0), to_pos.y - 190.0)
			var pts: PackedVector2Array = PackedVector2Array()
			for seg in range(7):
				var t: float = float(seg) / 6.0
				var p: Vector2 = top_p.lerp(to_pos, t)
				if seg > 0 and seg < 6:
					p.x += (-18.0 if seg % 2 == 0 else 18.0)
				pts.append(p)
			bolt.points = pts
			parent.add_child(bolt)
			spawn_shockwave_ring(parent, to_pos, color, 108.0)
			var tw: Tween = bolt.create_tween()
			tw.tween_property(bolt, "width", 12.0, 0.06)
			tw.tween_property(bolt, "modulate:a", 0.0, 0.22)
			tw.tween_callback(bolt.queue_free)
		"shotgun_beam":
			var beam := Line2D.new()
			beam.width = 24.0
			beam.default_color = Color(color.r, color.g, color.b, 0.92)
			beam.z_index = 16
			var end_p := Vector2(maxf(to_pos.x + 150.0, 480.0), from_pos.y)
			beam.points = PackedVector2Array([from_pos, end_p])
			parent.add_child(beam)
			var core := Line2D.new()
			core.width = 9.0
			core.default_color = Color(1.0, 0.98, 0.92, 0.98)
			core.points = PackedVector2Array([from_pos, end_p])
			beam.add_child(core)
			var tw: Tween = beam.create_tween()
			tw.tween_property(beam, "width", 32.0, 0.06)
			tw.tween_property(beam, "modulate:a", 0.0, 0.24)
			tw.tween_callback(beam.queue_free)
		_:
			var trail := Line2D.new()
			trail.width = 8.0
			trail.default_color = color
			trail.z_index = 14
			trail.points = PackedVector2Array([from_pos, from_pos])
			parent.add_child(trail)
			var tw: Tween = trail.create_tween()
			tw.tween_method(func(t: float) -> void:
				if is_instance_valid(trail):
					var head_p: Vector2 = from_pos.lerp(to_pos, t)
					var tail_p: Vector2 = from_pos.lerp(to_pos, maxf(t - 0.35, 0.0))
					trail.points = PackedVector2Array([tail_p, head_p])
			, 0.0, 1.0, duration)
			tw.tween_property(trail, "modulate:a", 0.0, 0.08)
			tw.tween_callback(trail.queue_free)


func spawn_ground_shadow(parent: Node, offset: Vector2 = Vector2(0.0, 52.0), rx: float = 28.0, ry: float = 9.0) -> Polygon2D:
	if parent == null or not is_instance_valid(parent):
		return null
	var existing: Polygon2D = parent.get_node_or_null("GroundShadow") as Polygon2D
	if existing != null:
		existing.position = offset
		return existing
	var shadow := Polygon2D.new()
	shadow.name = "GroundShadow"
	shadow.position = offset
	shadow.z_index = -1
	var pts: Array[Vector2] = []
	for i in range(18):
		var a: float = (TAU * float(i)) / 18.0
		pts.append(Vector2(cos(a) * rx, sin(a) * ry))
	shadow.polygon = PackedVector2Array(pts)
	shadow.color = Color(0.05, 0.03, 0.02, 0.42)
	parent.add_child(shadow)
	parent.move_child(shadow, 0)
	return shadow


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


var _boss_loot_burst_count: int = 0
var _quest_fly_vfx_count: int = 0


func get_boss_loot_burst_count() -> int:
	return _boss_loot_burst_count


func get_quest_fly_vfx_count() -> int:
	return _quest_fly_vfx_count


func show_boss_loot_burst(loot_record: Dictionary) -> Control:
	_boss_loot_burst_count += 1
	_vfx_spawn_count += 1
	if _hud_vfx_root == null:
		return null

	var banner := PanelContainer.new()
	banner.name = "BossLootBurstPopup"
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.position = Vector2(36.0, 148.0)
	banner.custom_minimum_size = Vector2(468.0, 0.0)
	banner.add_theme_stylebox_override("panel", UIStyle2499.make_arcade_box(Color("#450A0A"), Color("#FACC15"), 10, 3, 3, 3, 4, 12.0, 8.0, 12.0, 8.0, Vector2(3, 3), Color("#111111")))
	_hud_vfx_root.add_child(banner)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	banner.add_child(vb)

	var hdr := Label.new()
	hdr.text = "หีบสมบัติบอส Stage %d แตกกระจาย!" % int(loot_record.get("stage", 1))
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 16)
	hdr.add_theme_color_override("font_color", Color("#FDE047"))
	hdr.add_theme_color_override("font_outline_color", Color("#111111"))
	hdr.add_theme_constant_override("outline_size", 3)
	vb.add_child(hdr)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	vb.add_child(row)

	var stone_g: String = str(loot_record.get("enhance_stone_grade", "C")).to_upper()
	var stone_amt: int = int(loot_record.get("enhance_stone_amount", 1))
	if stone_amt > 0:
		row.add_child(_make_reward_burst_chip(ConfigManager.get_enhance_stone_icon_path(stone_g), "+%d หิน %s" % [stone_amt, stone_g], ConfigManager.get_rarity_color(stone_g)))

	for sh_v in loot_record.get("shard_drops", []):
		if sh_v is Dictionary:
			var sh: Dictionary = sh_v as Dictionary
			row.add_child(_make_reward_burst_chip(
				str(sh.get("icon_path", UIStyle2499.TEX_ICON_SHARD)),
				"+%d เศษ %s" % [int(sh.get("amount", 1)), str(sh.get("item_name", ""))],
				ConfigManager.get_rarity_color(str(sh.get("rarity", "C")))
			))

	var full_it: Dictionary = loot_record.get("full_item", {}) as Dictionary
	if not full_it.is_empty():
		var fr: String = str(full_it.get("rarity", "C")).to_upper()
		row.add_child(_make_reward_burst_chip(
			str(full_it.get("icon_path", "")),
			"ของเต็ม! [%s]" % fr,
			ConfigManager.get_rarity_color(fr)
		))

	if DisplayServer.get_name() != "headless":
		banner.pivot_offset = Vector2(234.0, 42.0)
		banner.scale = Vector2(0.55, 0.55)
		var tw: Tween = banner.create_tween()
		tw.tween_property(banner, "scale", Vector2(1.06, 1.06), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(banner, "scale", Vector2.ONE, 0.08)
		tw.tween_interval(1.9)
		tw.tween_property(banner, "modulate:a", 0.0, 0.35)
		tw.parallel().tween_property(banner, "position:y", 112.0, 0.35)
		tw.tween_callback(banner.queue_free)
	return banner


func _make_reward_burst_chip(icon_path: String, label_txt: String, col: Color) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 4)
	var tr := TextureRect.new()
	tr.texture = UIStyle2499.load_tex(icon_path)
	tr.custom_minimum_size = Vector2(24, 24)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hb.add_child(tr)
	var l := Label.new()
	l.text = label_txt
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", col.lightened(0.22))
	l.add_theme_color_override("font_outline_color", Color("#111111"))
	l.add_theme_constant_override("outline_size", 2)
	hb.add_child(l)
	return hb


func play_quest_reward_claim_vfx(origin_global: Vector2, rewards: Dictionary, is_milestone_chest: bool = false) -> Dictionary:
	_quest_fly_vfx_count += 1
	_vfx_spawn_count += 1
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", "gacha_ssr" if is_milestone_chest else "coin")
		if not is_milestone_chest:
			am.call("play_sfx", "bell")

	var gems_amt: int = int(rewards.get("gems", 0))
	var cash_amt: int = int(rewards.get("cash", 0))
	var stones_amt: int = int(rewards.get("stones", 0))
	var stone_grade: String = str(rewards.get("stone_grade", "C")).to_upper()
	var shards_amt: int = int(rewards.get("shards", 0))
	var shard_type: String = str(rewards.get("shard_type", "C")).to_upper()

	var spawned_fly_sprites: int = 0
	if _hud_vfx_root == null:
		return {"ok": true, "fly_sprites": 0}

	var start_pos := Vector2(clampf(origin_global.x, 40.0, 500.0), clampf(origin_global.y, 120.0, 860.0))

	# 1. Celebratory golden reward burst popup showing icons & exact amounts
	var pop := PanelContainer.new()
	pop.name = "QuestRewardBurstPopup"
	pop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pop.position = Vector2(clampf(start_pos.x - 150.0, 24.0, 216.0), clampf(start_pos.y - 76.0, 96.0, 740.0))
	pop.custom_minimum_size = Vector2(300.0, 0.0)
	pop.add_theme_stylebox_override("panel", UIStyle2499.make_arcade_box(Color("#451A03"), Color("#FACC15"), 10, 3, 3, 3, 3, 10.0, 7.0, 10.0, 7.0, Vector2(2, 2), Color("#111111")))
	_hud_vfx_root.add_child(pop)

	var pop_vb := VBoxContainer.new()
	pop_vb.add_theme_constant_override("separation", 3)
	pop.add_child(pop_vb)

	var pop_hdr := Label.new()
	pop_hdr.text = "เปิดหีบรางวัลสำเร็จ!" if is_milestone_chest else "รับรางวัลภารกิจแล้ว!"
	pop_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pop_hdr.add_theme_font_size_override("font_size", 14)
	pop_hdr.add_theme_color_override("font_color", Color("#FDE047"))
	pop_hdr.add_theme_color_override("font_outline_color", Color("#111111"))
	pop_hdr.add_theme_constant_override("outline_size", 3)
	pop_vb.add_child(pop_hdr)

	var pop_row := HBoxContainer.new()
	pop_row.alignment = BoxContainer.ALIGNMENT_CENTER
	pop_row.add_theme_constant_override("separation", 10)
	pop_vb.add_child(pop_row)
	if gems_amt > 0:
		pop_row.add_child(_make_reward_burst_chip(UIStyle2499.TEX_ICON_GEM, "+%d Gems" % gems_amt, Color("#38BDF8")))
	if cash_amt > 0:
		pop_row.add_child(_make_reward_burst_chip(UIStyle2499.TEX_ICON_CASH, "+%s Cash" % UIStyle2499.format_cash_compact(cash_amt), Color("#FACC15")))
	if stones_amt > 0:
		pop_row.add_child(_make_reward_burst_chip(ConfigManager.get_enhance_stone_icon_path(stone_grade), "+%d หิน %s" % [stones_amt, stone_grade], ConfigManager.get_rarity_color(stone_grade)))
	if shards_amt > 0:
		pop_row.add_child(_make_reward_burst_chip(UIStyle2499.TEX_ICON_SHARD, "+%d เศษ %s" % [shards_amt, shard_type], Color("#C084FC")))

	# 2. Physical glowing Gem & Cash sprites flying in curved arcs straight to Top HUD pills!
	var cash_target := Vector2(102.0, 68.0)
	var gem_target := Vector2(218.0, 68.0)
	var gem_sprites_n: int = clampi(gems_amt, 3, 7) if gems_amt > 0 else 0
	var cash_sprites_n: int = 5 if cash_amt > 0 else 0

	for g_i in range(gem_sprites_n):
		_spawn_flying_hud_currency_sprite(start_pos, gem_target, UIStyle2499.TEX_ICON_GEM, "gems", g_i)
		spawned_fly_sprites += 1
	for c_i in range(cash_sprites_n):
		_spawn_flying_hud_currency_sprite(start_pos, cash_target, UIStyle2499.TEX_ICON_CASH, "cash", c_i)
		spawned_fly_sprites += 1

	if DisplayServer.get_name() == "headless":
		if gems_amt > 0:
			EventBus.hud_currency_pop_requested.emit("gems")
		if cash_amt > 0:
			EventBus.hud_currency_pop_requested.emit("cash")
		return {"ok": true, "fly_sprites": spawned_fly_sprites, "popup": pop}

	pop.pivot_offset = Vector2(150.0, 32.0)
	pop.scale = Vector2(0.55, 0.55)
	var ptw: Tween = pop.create_tween()
	ptw.tween_property(pop, "scale", Vector2(1.08, 1.08), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	ptw.tween_property(pop, "scale", Vector2.ONE, 0.08)
	ptw.tween_interval(1.35)
	ptw.tween_property(pop, "modulate:a", 0.0, 0.30)
	ptw.parallel().tween_property(pop, "position:y", pop.position.y - 26.0, 0.30)
	ptw.tween_callback(pop.queue_free)
	return {"ok": true, "fly_sprites": spawned_fly_sprites, "popup": pop}


func _spawn_flying_hud_currency_sprite(origin: Vector2, target: Vector2, icon_path: String, kind: String, idx: int) -> void:
	var holder := Control.new()
	holder.name = "FlyingHud_%s_%d" % [kind, idx]
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.size = Vector2(28, 28)
	holder.position = origin + Vector2(randf_range(-24.0, 24.0), randf_range(-16.0, 16.0))
	holder.pivot_offset = Vector2(14, 14)

	var glow := Panel.new()
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gst := StyleBoxFlat.new()
	gst.bg_color = Color(0.22, 0.74, 0.97, 0.45) if kind == "gems" else Color(0.98, 0.80, 0.08, 0.45)
	gst.set_corner_radius_all(14)
	glow.add_theme_stylebox_override("panel", gst)
	holder.add_child(glow)

	var tr := TextureRect.new()
	tr.texture = UIStyle2499.load_tex(icon_path)
	tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tr.offset_left = 3.0
	tr.offset_top = 3.0
	tr.offset_right = -3.0
	tr.offset_bottom = -3.0
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(tr)

	_hud_vfx_root.add_child(holder)

	if DisplayServer.get_name() == "headless":
		holder.queue_free()
		return

	var arc_mid := Vector2(
		lerpf(holder.position.x, target.x, 0.42) + randf_range(-62.0, 62.0),
		minf(holder.position.y, target.y) - randf_range(40.0, 96.0)
	)
	var tw: Tween = holder.create_tween()
	tw.tween_interval(float(idx) * 0.055)
	tw.tween_property(holder, "position", arc_mid, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(holder, "scale", Vector2(1.22, 1.22), 0.24)
	tw.tween_property(holder, "position", target, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(holder, "scale", Vector2(0.68, 0.68), 0.34)
	tw.tween_callback(func() -> void:
		EventBus.hud_currency_pop_requested.emit(kind)
		var am: Node = get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("play_sfx_pitched"):
			am.call("play_sfx_pitched", "coin", 1.15 + float(idx) * 0.06)
		holder.queue_free()
	)


var _crit_cascade_index: int = 0
var _crit_cascade_last_msec: int = 0
var _ro_crit_burst_tex: Texture2D = null


func _get_ro_crit_burst_texture() -> Texture2D:
	if _ro_crit_burst_tex == null and ResourceLoader.exists(UIStyle2499.TEX_RO_CRIT_BURST):
		_ro_crit_burst_tex = load(UIStyle2499.TEX_RO_CRIT_BURST) as Texture2D
	return _ro_crit_burst_tex


func reset_crit_cascade() -> void:
	_crit_cascade_index = 0
	_crit_cascade_last_msec = 0


func spawn_ro_crit_damage(parent: Node, dmg_text: String, pos: Vector2, cascade_step: int = -1, duration_sec: float = 0.55) -> Control:
	if parent == null or not is_instance_valid(parent):
		return null
	_vfx_spawn_count += 1
	var now_ms: int = Time.get_ticks_msec()
	var step: int = cascade_step
	if step < 0:
		if now_ms - _crit_cascade_last_msec <= 550:
			_crit_cascade_index = (_crit_cascade_index + 1) % 6
		else:
			_crit_cascade_index = 0
		_crit_cascade_last_msec = now_ms
		step = _crit_cascade_index

	# Compact RO Katar staircase cascade (~42% of native 192x144 starburst -> 82x60)
	var stair_offset := Vector2(float(step) * 11.0, -float(step) * 18.0)
	var spawn_pos: Vector2 = pos + stair_offset
	var life: float = clampf(duration_sec, 0.35, 0.65)

	var holder := Control.new()
	holder.name = "RoCritPopup"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.position = spawn_pos
	holder.size = Vector2(82.0, 60.0)
	holder.pivot_offset = Vector2(41.0, 30.0)
	holder.z_index = 60 + step
	holder.scale = Vector2(0.55, 0.55)
	holder.set_meta("cascade_step", step)
	holder.set_meta("is_ro_crit", true)
	holder.set_meta("lifetime_sec", life)
	parent.add_child(holder)

	var burst_tex: Texture2D = _get_ro_crit_burst_texture()
	if burst_tex != null:
		var burst := TextureRect.new()
		burst.name = "CritBurstSprite"
		burst.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# IMPORTANT: set expand_mode BEFORE texture & size so starburst stays strictly 82x60 (~42% of 192x144)!
		burst.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		burst.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		burst.position = Vector2(0.0, 0.0)
		burst.custom_minimum_size = Vector2(82.0, 60.0)
		burst.size = Vector2(82.0, 60.0)
		burst.texture = burst_tex
		holder.add_child(burst)

	var bold_f: Font = UIStyle2499.get_bold_font()

	var tag_lbl := Label.new()
	tag_lbl.name = "CritTagLabel"
	tag_lbl.text = "CRIT!"
	tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag_lbl.position = Vector2(0.0, 3.0)
	tag_lbl.size = Vector2(82.0, 14.0)
	tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if bold_f != null:
		tag_lbl.add_theme_font_override("font", bold_f)
	tag_lbl.add_theme_font_size_override("font_size", 9)
	tag_lbl.add_theme_color_override("font_color", Color("#FEF08A"))
	tag_lbl.add_theme_color_override("font_outline_color", Color("#7F1D1D"))
	tag_lbl.add_theme_constant_override("outline_size", 3)
	holder.add_child(tag_lbl)

	# Center bold crit damage directly in the middle of the 82x60 starburst (center Y = 30)
	var num_lbl := Label.new()
	num_lbl.name = "CritDmgLabel"
	num_lbl.text = dmg_text
	num_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	num_lbl.position = Vector2(-14.0, 10.0)
	num_lbl.size = Vector2(110.0, 40.0)
	num_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	num_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if bold_f != null:
		num_lbl.add_theme_font_override("font", bold_f)
	num_lbl.add_theme_font_size_override("font_size", 20)
	num_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
	num_lbl.add_theme_color_override("font_outline_color", Color("#111111"))
	num_lbl.add_theme_constant_override("outline_size", 5)
	holder.add_child(num_lbl)

	var tw: Tween = holder.create_tween()
	tw.tween_property(holder, "scale", Vector2(1.18, 1.18), 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(holder, "scale", Vector2.ONE, 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(holder, "position:y", spawn_pos.y - 34.0, life).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(holder, "modulate:a", 0.0, life * 0.42).set_delay(life * 0.58)
	tw.tween_callback(holder.queue_free)
	return holder


func spawn_punchy_damage_text(parent: Node, text: String, pos: Vector2, color: Color, font_size: int = 15, is_crit: bool = false, duration_sec: float = 0.95) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	if is_crit:
		spawn_ro_crit_damage(parent, text, pos - Vector2(24.0, 14.0), -1, 0.55)
		return
	_vfx_spawn_count += 1
	var lbl := Label.new()
	lbl.text = text
	lbl.position = pos
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color("#111827"))
	lbl.add_theme_constant_override("outline_size", 5 if font_size >= 20 else 3)
	lbl.scale = Vector2(0.45, 0.45)
	parent.add_child(lbl)

	var peak_scale: Vector2 = Vector2(1.16, 1.16)
	var rise_dist: float = 36.0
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
	var aura_name: String = "%d ดาว" % new_star
	var bonus_pct: int = 0
	if cfg != null and cfg.has_method("get_star_aura_info"):
		var ainfo: Dictionary = cfg.call("get_star_aura_info", new_star) as Dictionary
		aura_col = Color(str(ainfo.get("color", "#FACC15")))
		aura_name = UIStyle2499.strip_star_glyph(str(ainfo.get("name_th", aura_name)))
		bonus_pct = int(round(float(ainfo.get("stat_bonus_pct", 0.0)) * 100.0))

	var overlay := ColorRect.new()
	overlay.name = "StarMergeCutsceneOverlay"
	overlay.z_index = 96
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.05, 0.03, 0.04, 0.84)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	get_modal_layer().add_child(overlay)

	var tex: Texture2D = _load_vfx_item_texture(item_data)
	var item_name: String = str(item_data.get("name_th", item_data.get("name", "ไอเทม")))

	# Two icons slamming together from left and right
	var left_icon := _make_cutscene_icon_box(tex, "%d ดาว" % old_star, Color("#9ca3af"))
	left_icon.position = Vector2(70.0, 390.0)
	overlay.add_child(left_icon)

	var right_icon := _make_cutscene_icon_box(tex, "%d ดาว" % old_star, Color("#9ca3af"))
	right_icon.position = Vector2(374.0, 390.0)
	overlay.add_child(right_icon)

	var result_card := PanelContainer.new()
	result_card.visible = false
	result_card.position = Vector2(54.0, 290.0)
	result_card.custom_minimum_size = Vector2(432.0, 280.0)
	UIStyle2499.apply_panel(result_card, "modal")
	overlay.add_child(result_card)

	var rm := MarginContainer.new()
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		rm.add_theme_constant_override(side, 12)
	result_card.add_child(rm)

	var rvb := VBoxContainer.new()
	rvb.alignment = BoxContainer.ALIGNMENT_CENTER
	rvb.add_theme_constant_override("separation", 8)
	rm.add_child(rvb)

	var star_lbl := Label.new()
	star_lbl.text = "%s (%d → %d ดาว!)" % [aura_name, old_star, new_star]
	star_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	star_lbl.add_theme_font_size_override("font_size", 22)
	star_lbl.add_theme_color_override("font_color", Color("#8b1e24"))
	rvb.add_child(star_lbl)

	rvb.add_child(UIStyle2499.build_star_row(new_star, 5, 24, true))

	if tex != null:
		var r_icon := TextureRect.new()
		r_icon.texture = tex
		r_icon.custom_minimum_size = Vector2(96, 96)
		r_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		rvb.add_child(r_icon)

	var name_lbl := Label.new()
	name_lbl.text = "%s (+%d%% Stat Aura)" % [item_name, bonus_pct]
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_lbl.add_theme_font_size_override("font_size", 17)
	name_lbl.add_theme_color_override("font_color", Color("#1c1917"))
	rvb.add_child(name_lbl)

	var btn_ok := Button.new()
	btn_ok.text = "สุดจัด! รับเข้าคลัง"
	btn_ok.custom_minimum_size = Vector2(200, 48)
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
	overlay.z_index = 96
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.06, 0.04, 0.03, 0.78)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	get_modal_layer().add_child(overlay)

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


# --- 6. Mandatory Steal Reward Summary Popup (CanvasLayer layer = 100) ---

var _steal_popup_count: int = 0


func get_steal_popup_count() -> int:
	return _steal_popup_count


func _get_shard_icon_texture(shard_rarity: String) -> Dictionary:
	var r: String = shard_rarity.strip_edges().to_upper()
	var path: String = "res://assets/ui/shard_s.webp"
	var tint: Color = Color.WHITE
	match r:
		"C":
			path = "res://assets/ui/shard_s.webp"
			tint = Color("#cbd5e1")
		"B":
			path = "res://assets/ui/shard_s.webp"
			tint = Color("#4ade80")
		"A":
			path = "res://assets/ui/shard_s.webp"
			tint = Color("#60a5fa")
		"S":
			path = "res://assets/ui/shard_s.webp"
			tint = Color.WHITE
		"LEGEND":
			path = "res://assets/ui/shard_legend.webp"
			tint = Color.WHITE
		"MYTHIC":
			path = "res://assets/ui/shard_mythic.webp"
			tint = Color.WHITE
	var tex: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return {"texture": tex, "tint": tint}


func is_steal_popup_open() -> bool:
	return _steal_reward_modal != null and is_instance_valid(_steal_reward_modal) and _steal_reward_modal.visible


func show_steal_reward_popup(steal_result: Dictionary) -> Control:
	_steal_popup_count += 1
	_vfx_spawn_count += 1
	if _steal_reward_modal != null and is_instance_valid(_steal_reward_modal):
		_steal_reward_modal.queue_free()
		_steal_reward_modal = null

	var cfg: Node = get_node_or_null("/root/ConfigManager")
	var save: Node = get_node_or_null("/root/SaveManager")
	var zone: String = str(steal_result.get("timing_zone", "green")).to_lower()
	var is_gold: bool = (zone == "gold")
	var cash_gained: int = int(steal_result.get("cash_gained", 0))
	var sh_info: Dictionary = steal_result.get("shards_gained", {}) as Dictionary
	var sh_type: String = str(sh_info.get("type", "C")).to_upper()
	var sh_amt: int = int(sh_info.get("amount", 0))
	var sh_item_id: String = str(sh_info.get("item_id", "")).strip_edges()
	var sh_item_name: String = str(sh_info.get("item_name_th", "")).strip_edges()
	var sh_item_icon: String = str(sh_info.get("item_icon_path", "")).strip_edges()
	var sh_item_total: int = int(sh_info.get("item_shards_total", 0))
	var sh_item_req: int = maxi(int(sh_info.get("item_shards_req", 10)), 1)
	var stage_bracket: String = str(steal_result.get("stage_bracket", sh_info.get("stage_bracket", "Stage 1-10")))
	var target_name: String = str(steal_result.get("target_name", "ขาโจ๋ในซอย"))
	var dropped: Dictionary = steal_result.get("dropped_item", {}) as Dictionary

	if sh_item_id.is_empty() and save != null and save.has_method("get_shards"):
		var all_sh: Dictionary = save.call("get_shards") as Dictionary
		sh_item_total = int(all_sh.get(sh_type, 0))
	elif not sh_item_id.is_empty() and save != null and save.has_method("get_item_shard_count"):
		sh_item_total = int(save.call("get_item_shard_count", sh_item_id))

	var sh_col: Color = Color("#f59e0b")
	if cfg != null and cfg.has_method("get_rarity_color"):
		sh_col = cfg.call("get_rarity_color", sh_type) as Color

	var overlay := ColorRect.new()
	overlay.name = "StealRewardSummaryPopup"
	overlay.z_index = 92
	overlay.color = Color(0.04, 0.03, 0.02, 0.80)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	attach_modal(overlay, 92)
	_steal_reward_modal = overlay

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(468, 0)
	UIStyle2499.apply_panel(card, "modal")
	center.add_child(card)

	var margin := MarginContainer.new()
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		margin.add_theme_constant_override(side, 12)
	card.add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	margin.add_child(vb)

	var hdr := Label.new()
	hdr.text = "ล้วงกระเป๋าจังหวะทอง! (เศษ x2!)" if is_gold else "ล้วงกระเป๋าสำเร็จ!"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 23)
	hdr.add_theme_color_override("font_color", Color("#b45309") if is_gold else Color("#8b1e24"))
	hdr.add_theme_color_override("font_outline_color", Color(1.0, 0.96, 0.86, 0.8))
	hdr.add_theme_constant_override("outline_size", 2)
	vb.add_child(hdr)

	var sub := Label.new()
	sub.text = "เป้าหมาย: %s  •  โซน %s" % [target_name, stage_bracket]
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_font_size_override("font_size", 15)
	sub.add_theme_color_override("font_color", Color("#57534e"))
	vb.add_child(sub)

	# Item-Specific Shard + Cash reward card
	var rw_panel := PanelContainer.new()
	UIStyle2499.apply_panel(rw_panel, "parchment")
	vb.add_child(rw_panel)

	var rw_vb := VBoxContainer.new()
	rw_vb.add_theme_constant_override("separation", 10)
	rw_panel.add_child(rw_vb)

	# Real Item Icon + Item-Specific Shard progress bar
	var sh_row := HBoxContainer.new()
	sh_row.add_theme_constant_override("separation", 12)
	rw_vb.add_child(sh_row)

	var sh_icon_box := PanelContainer.new()
	sh_icon_box.custom_minimum_size = Vector2(72, 72)
	var sib_st := StyleBoxFlat.new()
	sib_st.bg_color = Color("#24150e")
	sib_st.border_color = sh_col
	sib_st.set_corner_radius_all(10)
	sib_st.set_border_width_all(3)
	sh_icon_box.add_theme_stylebox_override("panel", sib_st)
	sh_row.add_child(sh_icon_box)

	var item_tex: Texture2D = null
	if not sh_item_icon.is_empty() and ResourceLoader.exists(sh_item_icon):
		item_tex = load(sh_item_icon) as Texture2D
	if item_tex == null:
		item_tex = UIStyle2499.load_tex(UIStyle2499.TEX_ICON_SHARD)
	if item_tex != null:
		var sh_rect := TextureRect.new()
		sh_rect.texture = item_tex
		sh_rect.custom_minimum_size = Vector2(58, 58)
		sh_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sh_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sh_icon_box.add_child(sh_rect)

	var sh_text_col := VBoxContainer.new()
	sh_text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sh_text_col.alignment = BoxContainer.ALIGNMENT_CENTER
	sh_text_col.add_theme_constant_override("separation", 4)
	sh_row.add_child(sh_text_col)

	var display_name: String = sh_item_name if not sh_item_name.is_empty() else ("เกรด %s" % sh_type)
	var sh_title := Label.new()
	sh_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sh_title.text = "ได้รับ เศษ [%s] x%d (สะสม %d/%d ชิ้น!)" % [display_name, sh_amt, sh_item_total, sh_item_req]
	sh_title.add_theme_font_size_override("font_size", 16)
	sh_title.add_theme_color_override("font_color", sh_col.darkened(0.28))
	sh_text_col.add_child(sh_title)

	var sh_prog := ProgressBar.new()
	sh_prog.custom_minimum_size = Vector2(0, 16)
	sh_prog.max_value = float(sh_item_req)
	sh_prog.value = clampf(float(sh_item_total), 0.0, float(sh_item_req))
	sh_prog.show_percentage = false
	var prog_bg := StyleBoxFlat.new()
	prog_bg.bg_color = Color("#24150e")
	prog_bg.border_color = Color("#b45309")
	prog_bg.set_corner_radius_all(6)
	prog_bg.set_border_width_all(1)
	var prog_fill := StyleBoxFlat.new()
	prog_fill.bg_color = Color("#22c55e") if sh_item_total >= sh_item_req else Color("#f59e0b")
	prog_fill.border_color = Color("#fde047")
	prog_fill.set_corner_radius_all(5)
	prog_fill.set_border_width_all(1)
	sh_prog.add_theme_stylebox_override("background", prog_bg)
	sh_prog.add_theme_stylebox_override("fill", prog_fill)
	sh_text_col.add_child(sh_prog)

	var sh_bank := Label.new()
	sh_bank.text = ("ครบแล้ว! พร้อมหลอมชิ้นเต็ม 1 ดาวทันที!" if sh_item_total >= sh_item_req else "เกรด %s • สะสมอีก %d ชิ้นเพื่อหลอมเป็นชิ้นเต็ม" % [sh_type, maxi(sh_item_req - sh_item_total, 0)])
	sh_bank.add_theme_font_size_override("font_size", 14)
	sh_bank.add_theme_color_override("font_color", Color("#15803d") if sh_item_total >= sh_item_req else Color("#57534e"))
	sh_text_col.add_child(sh_bank)

	# Cash row with real icon
	var cash_row := HBoxContainer.new()
	cash_row.add_theme_constant_override("separation", 8)
	rw_vb.add_child(cash_row)
	if ResourceLoader.exists("res://assets/ui/icon_cash.webp"):
		var c_rect := TextureRect.new()
		c_rect.texture = load("res://assets/ui/icon_cash.webp") as Texture2D
		c_rect.custom_minimum_size = Vector2(28, 28)
		c_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		c_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		cash_row.add_child(c_rect)
	var cash_lbl := Label.new()
	cash_lbl.text = "เงินสด Cash: +%d $" % cash_gained
	cash_lbl.add_theme_font_size_override("font_size", 17)
	cash_lbl.add_theme_color_override("font_color", Color("#1c1917"))
	cash_row.add_child(cash_lbl)

	# Patch H: Enhance Stone reward row (if dropped from pickpocket)
	var es_info: Dictionary = steal_result.get("enhance_stones_gained", {}) as Dictionary
	var es_amt: int = int(es_info.get("amount", 0))
	if es_amt > 0:
		var es_grade: String = str(es_info.get("grade", "C")).to_upper()
		var es_total: int = int(es_info.get("total", 0))
		var es_icon: String = str(es_info.get("icon_path", ""))
		if es_icon.is_empty() and cfg != null and cfg.has_method("get_enhance_stone_icon_path"):
			es_icon = str(cfg.call("get_enhance_stone_icon_path", es_grade))
		var es_col: Color = cfg.call("get_rarity_color", es_grade) as Color if (cfg != null and cfg.has_method("get_rarity_color")) else Color("#d97706")
		var es_row := HBoxContainer.new()
		es_row.name = "EnhanceStoneRewardRow"
		es_row.add_theme_constant_override("separation", 8)
		rw_vb.add_child(es_row)
		if not es_icon.is_empty() and ResourceLoader.exists(es_icon):
			var es_rect := TextureRect.new()
			es_rect.texture = load(es_icon) as Texture2D
			es_rect.custom_minimum_size = Vector2(28, 28)
			es_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			es_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			es_row.add_child(es_rect)
		var es_lbl := Label.new()
		es_lbl.text = "หินตีบวกเกรด %s: +%d ก้อน (มี %d ก้อน)" % [es_grade, es_amt, es_total]
		es_lbl.add_theme_font_size_override("font_size", 16)
		es_lbl.add_theme_color_override("font_color", es_col.darkened(0.25))
		es_row.add_child(es_lbl)

	# Optional Full Item Drop card
	if not dropped.is_empty():
		var d_rar: String = str(dropped.get("rarity", "C")).to_upper()
		var d_col: Color = cfg.call("get_rarity_color", d_rar) as Color if (cfg != null and cfg.has_method("get_rarity_color")) else Color("#f59e0b")
		var item_panel := PanelContainer.new()
		var ip_st := StyleBoxFlat.new()
		ip_st.bg_color = Color("#fffbeb")
		ip_st.border_color = d_col
		ip_st.set_corner_radius_all(10)
		ip_st.set_border_width_all(3)
		item_panel.add_theme_stylebox_override("panel", ip_st)
		vb.add_child(item_panel)

		var im := MarginContainer.new()
		for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
			im.add_theme_constant_override(side, 10)
		item_panel.add_child(im)

		var i_row := HBoxContainer.new()
		i_row.add_theme_constant_override("separation", 10)
		im.add_child(i_row)

		var it_tex: Texture2D = _load_vfx_item_texture(dropped)
		if it_tex != null:
			var it_rect := TextureRect.new()
			it_rect.texture = it_tex
			it_rect.custom_minimum_size = Vector2(60, 60)
			it_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			it_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			i_row.add_child(it_rect)

		var it_lbl := Label.new()
		it_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		it_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		it_lbl.add_theme_font_size_override("font_size", 16)
		it_lbl.add_theme_color_override("font_color", Color("#8b1e24"))
		it_lbl.text = "แจ็กพอตไอเทมเต็มชิ้น!\n[%s] %s (เก็บเข้ากระเป๋าแล้ว)" % [d_rar, str(dropped.get("name_th", dropped.get("name", "")))]
		i_row.add_child(it_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	vb.add_child(btn_row)

	if not sh_item_id.is_empty() and sh_item_total >= sh_item_req:
		var btn_craft := Button.new()
		btn_craft.text = "หลอมชิ้นนี้เลย!"
		btn_craft.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_craft.custom_minimum_size = Vector2(0, 52)
		UIStyle2499.apply_button(btn_craft, "gold", 18)
		btn_craft.pressed.connect(func() -> void:
			var net: Node = get_node_or_null("/root/NetworkService")
			if net != null and net.has_method("craft_item_from_item_shards"):
				var cres: Dictionary = net.call("craft_item_from_item_shards", sh_item_id) as Dictionary
				if bool(cres.get("ok", false)):
					var c_item: Dictionary = cres.get("item", {}) as Dictionary
					if is_instance_valid(overlay):
						overlay.queue_free()
					_steal_reward_modal = null
					open_reveal_cutscene({
						"source": "shard_craft",
						"rarity": str(c_item.get("rarity", sh_type)),
						"title": "[%s] %s" % [str(c_item.get("rarity", sh_type)), str(c_item.get("name_th", display_name))],
						"detail": "หลอมจากเศษเฉพาะชิ้น %d/%d สำเร็จ!" % [sh_item_req, sh_item_req],
						"icon_path": str(c_item.get("icon_path", sh_item_icon)),
					})
		)
		btn_row.add_child(btn_craft)
	else:
		var btn_bag := Button.new()
		btn_bag.text = "เปิดกระเป๋า"
		btn_bag.custom_minimum_size = Vector2(146, 52)
		UIStyle2499.apply_button(btn_bag, "dark_wood", 17)
		btn_bag.pressed.connect(func() -> void:
			if is_instance_valid(overlay):
				overlay.queue_free()
			_steal_reward_modal = null
			var bus: Node = get_node_or_null("/root/EventBus")
			if bus != null:
				bus.emit_signal("open_character_subtab_requested", "bag")
		)
		btn_row.add_child(btn_bag)

	var btn_ok := Button.new()
	btn_ok.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_ok.text = "รับของเข้าคลัง!"
	btn_ok.custom_minimum_size = Vector2(0, 52)
	UIStyle2499.apply_button(btn_ok, "crimson", 18)
	btn_ok.pressed.connect(func() -> void:
		if is_instance_valid(overlay):
			overlay.queue_free()
		_steal_reward_modal = null
	)
	btn_row.add_child(btn_ok)

	if DisplayServer.get_name() != "headless":
		card.scale = Vector2(0.84, 0.84)
		var tw: Tween = card.create_tween()
		tw.tween_property(card, "scale", Vector2(1.04, 1.04), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(card, "scale", Vector2.ONE, 0.10)

	return overlay


func spawn_ranged_projectile(parent: Node, from_pos: Vector2, to_pos: Vector2, opts: Dictionary = {}) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	_vfx_spawn_count += 1

	var icon_path: String = str(opts.get("icon_path", "")).strip_edges()
	var shape: String = str(opts.get("shape", "circle")).strip_edges().to_lower()
	var col: Color = opts.get("color", Color("#fde047")) as Color
	var trail_col: Color = opts.get("trail_color", Color(col.r, col.g, col.b, 0.72)) as Color
	var duration: float = clampf(float(opts.get("duration", 0.24)), 0.10, 0.65)
	var arc_h: float = float(opts.get("arc_height", 0.0))
	var spin_rad: float = float(opts.get("spin_rad", 11.0))
	var is_crit: bool = bool(opts.get("is_crit", false))
	var proj_scale: float = float(opts.get("scale", 1.15 if is_crit else 1.0))

	var root := Node2D.new()
	root.name = "RangedProjectileVfx"
	root.position = from_pos
	root.z_index = 46
	parent.add_child(root)

	# Trail Line2D in parent space (WebGL 2 safe)
	var trail := Line2D.new()
	trail.name = "ProjectileTrail"
	trail.z_index = 44
	trail.width = 7.0 if is_crit else 4.5
	trail.default_color = trail_col
	trail.begin_cap_mode = Line2D.LINE_CAP_ROUND
	trail.end_cap_mode = Line2D.LINE_CAP_ROUND
	trail.add_point(from_pos)
	trail.add_point(from_pos)
	parent.add_child(trail)

	var has_sprite: bool = false
	if not icon_path.is_empty() and ResourceLoader.exists(icon_path):
		var tex: Texture2D = load(icon_path) as Texture2D
		if tex != null:
			var spr := Sprite2D.new()
			spr.texture = tex
			var max_dim: float = maxf(float(tex.get_width()), float(tex.get_height()))
			var target_px: float = 38.0 * proj_scale
			var sc: float = target_px / maxf(max_dim, 1.0)
			spr.scale = Vector2(sc, sc)
			root.add_child(spr)
			has_sprite = true

	if not has_sprite:
		match shape:
			"ring", "sonic_ring", "note":
				var ring := Line2D.new()
				ring.width = 4.5
				ring.default_color = col
				ring.closed = true
				var pts := PackedVector2Array()
				for i in range(16):
					var ang: float = (TAU * float(i)) / 16.0
					pts.append(Vector2(cos(ang) * 14.0 * proj_scale, sin(ang) * 14.0 * proj_scale))
				ring.points = pts
				root.add_child(ring)
			"banana":
				var poly := Polygon2D.new()
				poly.color = col
				poly.polygon = PackedVector2Array([
					Vector2(-12, 4), Vector2(-4, -10), Vector2(10, -10),
					Vector2(14, -2), Vector2(4, -2), Vector2(-4, 8),
				])
				poly.scale = Vector2(proj_scale, proj_scale)
				root.add_child(poly)
			"baton":
				var poly := Polygon2D.new()
				poly.color = col
				poly.polygon = PackedVector2Array([
					Vector2(-16, -4), Vector2(16, -4), Vector2(16, 4), Vector2(-16, 4),
				])
				poly.scale = Vector2(proj_scale, proj_scale)
				root.add_child(poly)
			"basket":
				var poly := Polygon2D.new()
				poly.color = col
				poly.polygon = PackedVector2Array([
					Vector2(-14, -9), Vector2(14, -9), Vector2(11, 10), Vector2(-11, 10),
				])
				poly.scale = Vector2(proj_scale, proj_scale)
				root.add_child(poly)
			_:
				var poly := Polygon2D.new()
				poly.color = col
				var pts := PackedVector2Array()
				for i in range(10):
					var ang: float = (TAU * float(i)) / 10.0
					pts.append(Vector2(cos(ang) * 9.0 * proj_scale, sin(ang) * 9.0 * proj_scale))
				poly.polygon = pts
				root.add_child(poly)

	var step_fn := func(t: float) -> void:
		if not is_instance_valid(root):
			return
		var cur_pos: Vector2 = from_pos.lerp(to_pos, t)
		if arc_h != 0.0:
			cur_pos.y -= sin(t * PI) * arc_h
		root.position = cur_pos
		root.rotation = t * spin_rad
		if is_instance_valid(trail):
			trail.add_point(cur_pos)
			while trail.get_point_count() > 8:
				trail.remove_point(0)
	var tw: Tween = parent.create_tween()
	tw.tween_method(step_fn, 0.0, 1.0, duration)
	tw.tween_callback(func() -> void:
		if is_instance_valid(root):
			root.queue_free()
		if is_instance_valid(trail):
			trail.queue_free()
		if is_instance_valid(parent):
			spawn_impact_starburst(parent, to_pos, col, is_crit)
			var burst := CPUParticles2D.new()
			burst.position = to_pos
			burst.z_index = 47
			burst.one_shot = true
			burst.explosiveness = 0.92
			burst.amount = 14 if is_crit else 8
			burst.lifetime = 0.28
			burst.direction = Vector2(0.0, -1.0)
			burst.spread = 180.0
			burst.initial_velocity_min = 60.0
			burst.initial_velocity_max = 175.0
			burst.scale_amount_min = 2.5
			burst.scale_amount_max = 5.5
			burst.color = col
			parent.add_child(burst)
			burst.emitting = true
			var cleanup_tw: Tween = parent.create_tween()
			cleanup_tw.tween_interval(0.35)
			cleanup_tw.tween_callback(func() -> void:
				if is_instance_valid(burst):
					burst.queue_free()
			)
	)


# ==============================================================================
# PATCH I: Body Part Gacha Cutscene (layer=105), Tier Evolution Cutscene (layer=110),
#          & 5 Elemental Comedy Crew Attack VFX
# ==============================================================================

func get_or_create_body_part_gacha_cutscene() -> Control:
	if _body_part_gacha_modal != null and is_instance_valid(_body_part_gacha_modal):
		return _body_part_gacha_modal
	if _body_part_gacha_layer == null or not is_instance_valid(_body_part_gacha_layer):
		_body_part_gacha_layer = CanvasLayer.new()
		_body_part_gacha_layer.name = "BodyPartGachaModalLayer"
		_body_part_gacha_layer.layer = 108
		add_child(_body_part_gacha_layer)
	if not ResourceLoader.exists(BODY_PART_GACHA_SCRIPT_PATH):
		return null
	var scr: GDScript = load(BODY_PART_GACHA_SCRIPT_PATH) as GDScript
	if scr == null:
		return null
	_body_part_gacha_modal = scr.new() as Control
	_body_part_gacha_layer.add_child(_body_part_gacha_modal)
	return _body_part_gacha_modal


func play_body_part_gacha_cutscene(payload: Dictionary) -> Dictionary:
	_body_part_gacha_count += 1
	_vfx_spawn_count += 1
	var modal: Control = get_or_create_body_part_gacha_cutscene()
	if modal == null or not modal.has_method("open_cutscene"):
		return {"ok": false, "reason": "body_part_gacha_unavailable"}
	return modal.call("open_cutscene", payload) as Dictionary


func is_body_part_gacha_open() -> bool:
	return _body_part_gacha_modal != null and is_instance_valid(_body_part_gacha_modal) and _body_part_gacha_modal.visible


func get_body_part_gacha_count() -> int:
	return _body_part_gacha_count


func get_or_create_tier_evolution_cutscene() -> Control:
	if _tier_evo_modal != null and is_instance_valid(_tier_evo_modal):
		return _tier_evo_modal
	if _tier_evo_layer == null or not is_instance_valid(_tier_evo_layer):
		_tier_evo_layer = CanvasLayer.new()
		_tier_evo_layer.name = "TierEvolutionCutsceneLayer"
		_tier_evo_layer.layer = 110
		add_child(_tier_evo_layer)
	if not ResourceLoader.exists(TIER_EVO_CUTSCENE_SCRIPT_PATH):
		return null
	var scr: GDScript = load(TIER_EVO_CUTSCENE_SCRIPT_PATH) as GDScript
	if scr == null:
		return null
	_tier_evo_modal = scr.new() as Control
	_tier_evo_layer.add_child(_tier_evo_modal)
	return _tier_evo_modal


func play_tier_evolution_cutscene(evo_result: Dictionary) -> Dictionary:
	_tier_evo_cutscene_count += 1
	_vfx_spawn_count += 1
	var modal: Control = get_or_create_tier_evolution_cutscene()
	if modal == null or not modal.has_method("open_cutscene"):
		return {"ok": false, "reason": "tier_evo_cutscene_unavailable"}
	return modal.call("open_cutscene", evo_result) as Dictionary


func is_tier_evolution_cutscene_open() -> bool:
	return _tier_evo_modal != null and is_instance_valid(_tier_evo_modal) and _tier_evo_modal.visible


func get_tier_evo_cutscene_count() -> int:
	return _tier_evo_cutscene_count


func spawn_crew_elemental_attack(parent: Node, element: String, from_pos: Vector2, to_pos: Vector2, scale_mult: float = 1.0) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	_vfx_spawn_count += 1
	var el: String = element.strip_edges().to_lower()
	var sc: float = clampf(scale_mult, 0.85, 2.2)

	match el:
		"poison":
			# ป้าส้มตำ: Glowing green plara splash projectile + toxic bubble burst
			spawn_ranged_projectile(parent, from_pos, to_pos, {
				"shape": "circle",
				"color": Color("#22C55E"),
				"trail_color": Color(0.13, 0.77, 0.37, 0.78),
				"duration": 0.28,
				"arc_height": 42.0,
				"spin_rad": 9.0,
				"scale": 1.15 * sc,
			})
			_spawn_elemental_particles(parent, to_pos, Color("#4ADE80"), int(round(12.0 * sc)), 0.48, Vector2(0.0, -45.0))
		"fire":
			# ไอ้ช้าง ช่างกล: Blowtorch flame stream + orange-red shockwave
			var flame_beam := Line2D.new()
			flame_beam.width = 16.0 * sc
			flame_beam.default_color = Color(0.98, 0.45, 0.08, 0.90)
			flame_beam.begin_cap_mode = Line2D.LINE_CAP_ROUND
			flame_beam.end_cap_mode = Line2D.LINE_CAP_ROUND
			flame_beam.z_index = 46
			flame_beam.points = PackedVector2Array([from_pos, to_pos])
			parent.add_child(flame_beam)
			var core := Line2D.new()
			core.width = 6.5 * sc
			core.default_color = Color(1.0, 0.95, 0.65, 0.95)
			core.points = PackedVector2Array([from_pos, to_pos])
			flame_beam.add_child(core)
			var tw_f: Tween = flame_beam.create_tween()
			tw_f.tween_property(flame_beam, "width", 22.0 * sc, 0.08)
			tw_f.tween_property(flame_beam, "modulate:a", 0.0, 0.24)
			tw_f.tween_callback(flame_beam.queue_free)
			spawn_shockwave_ring(parent, to_pos, Color("#F97316"), 72.0 * sc)
			_spawn_elemental_particles(parent, to_pos, Color("#FB923C"), int(round(16.0 * sc)), 0.42, Vector2(0.0, -90.0))
		"ice":
			# น้องโอเลี้ยง: Iced black-coffee plastic bag arc + cyan ice shard splash
			spawn_ranged_projectile(parent, from_pos, to_pos, {
				"shape": "basket",
				"color": Color("#38BDF8"),
				"trail_color": Color(0.22, 0.74, 0.97, 0.75),
				"duration": 0.26,
				"arc_height": 48.0,
				"spin_rad": 14.0,
				"scale": 1.10 * sc,
			})
			spawn_shockwave_ring(parent, to_pos, Color("#7DD3FC"), 64.0 * sc)
			_spawn_elemental_particles(parent, to_pos, Color("#BAE6FD"), int(round(14.0 * sc)), 0.45, Vector2(0.0, 40.0))
		"shock":
			# พี่วินซอย 1: Exhaust smoke dash trail + yellow lightning sparks across front lane
			spawn_dust_puff(parent, from_pos + Vector2(10.0, 14.0), int(round(12.0 * sc)))
			spawn_projectile_trail(parent, from_pos, to_pos, Color("#FACC15"), "lightning", 0.28)
			spawn_shockwave_ring(parent, to_pos, Color("#FDE047"), 92.0 * sc)
			_spawn_elemental_particles(parent, to_pos, Color("#FEF08A"), int(round(16.0 * sc)), 0.36, Vector2(0.0, 0.0))
		"hex":
			# หมอดูท้ายซอย: Glowing purple tarot/yantra cards orbiting enemy
			spawn_ranged_projectile(parent, from_pos, to_pos, {
				"shape": "baton",
				"color": Color("#A855F7"),
				"trail_color": Color(0.66, 0.33, 0.97, 0.78),
				"duration": 0.28,
				"arc_height": 24.0,
				"spin_rad": 20.0,
				"scale": 1.05 * sc,
			})
			_spawn_orbiting_hex_cards(parent, to_pos, sc)


func _spawn_elemental_particles(parent: Node, pos: Vector2, col: Color, amt: int, life: float, grav: Vector2) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var p := CPUParticles2D.new()
	p.position = pos
	p.z_index = 48
	p.one_shot = true
	p.explosiveness = 0.88
	p.amount = clampi(amt, 6, 36)
	p.lifetime = life
	p.spread = 180.0
	p.gravity = grav
	p.initial_velocity_min = 45.0
	p.initial_velocity_max = 155.0
	p.scale_amount_min = 2.5
	p.scale_amount_max = 6.0
	p.color = col
	parent.add_child(p)
	p.emitting = true
	var tw: Tween = parent.create_tween()
	tw.tween_interval(life + 0.12)
	tw.tween_callback(func() -> void:
		if is_instance_valid(p):
			p.queue_free()
	)


func _spawn_orbiting_hex_cards(parent: Node, center_pos: Vector2, sc: float) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var orbit := Node2D.new()
	orbit.position = center_pos
	orbit.z_index = 47
	parent.add_child(orbit)
	for i in range(3):
		var ang: float = (TAU * float(i)) / 3.0
		var card := Polygon2D.new()
		var w: float = 6.0 * sc
		var h: float = 9.0 * sc
		card.polygon = PackedVector2Array([Vector2(-w, -h), Vector2(w, -h), Vector2(w, h), Vector2(-w, h)])
		card.color = Color("#C084FC") if (i % 2 == 0) else Color("#FDE047")
		card.position = Vector2(cos(ang), sin(ang)) * (26.0 * sc)
		orbit.add_child(card)
	var tw: Tween = orbit.create_tween()
	tw.tween_property(orbit, "rotation_degrees", 420.0, 0.72)
	tw.parallel().tween_property(orbit, "modulate:a", 0.0, 0.30).set_delay(0.42)
	tw.tween_callback(orbit.queue_free)

