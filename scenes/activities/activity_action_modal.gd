extends CanvasLayer

## Patch J — Juicy 1.3-Second Activity Action Modal (Tab: งาน)
## CanvasLayer (layer=105, tap-to-skip):
## 1. Mini 1956 comic stage with the player's actual KunioAvatar vigorously shaking, hopping & leaning forward.
## 2. Activity-themed flying WebP props & comic CPUParticles2D for all 10 activities.
## 3. Punchy retro action SFX + comic speech bubble.
## 4. Crisp comic outcome stamp (+Cash / +EXP / +Buff), then closes cleanly at 1.3s (or tap-to-skip).

signal action_modal_finished(activity_id: String, result: Dictionary)

const KUNIO_AVATAR_SCENE: PackedScene = preload("res://scenes/avatar/kunio_avatar.tscn")
const TOTAL_DURATION_SEC := 1.30
const STAMP_TIME_SEC := 0.80

const ACTIVITY_THEMES: Dictionary = {
	"sell_herbs": {
		"bubble": "ยาผีบอกแท้ 100% จ้า!",
		"sfx": "gacha_tick",
		"bg_tint": Color("#14532D"),
		"particle_col": Color("#4ADE80"),
		"props": [
			"res://assets/items/amulet/am_wooden_salika.webp",
			"res://assets/sprites/status/status_poison.webp",
			"res://assets/items/amulet/am_lucky_charm.webp",
		],
		"chips": ["สมุนไพรแท้!", "ฟู่วว~", "+สรรพคุณ"],
	},
	"flirt_soi": {
		"bubble": "จีบติดปุ๊บ เปย์ปั๊บ!",
		"sfx": "guitar_chord",
		"bg_tint": Color("#831843"),
		"particle_col": Color("#F472B6"),
		"props": [
			"res://assets/items/drip/dr_floral_shirt.webp",
			"res://assets/items/drip/dr_rayban_2499.webp",
			"res://assets/items/flex/fx_gold_toothpick.webp",
		],
		"chips": ["วิ้งๆ!", "เขินจัง!", "เปย์เลย!"],
	},
	"hilo_market": {
		"bubble": "สูง-ต่ำ เปิดถ้วย!",
		"sfx": "gacha_tick",
		"bg_tint": Color("#78350F"),
		"particle_col": Color("#FACC15"),
		"props": [
			"res://assets/items/amulet/am_clay_coin_2499.webp",
			"res://assets/items/flex/fx_boom_megaphone.webp",
			"res://assets/items/amulet/am_lucky_charm.webp",
		],
		"chips": ["เขย่า!", "สูง!", "ต่ำ!", "ตอง!"],
	},
	"rob_shop": {
		"bubble": "งัดเซฟเจ๊ใหญ่ รวยเละ!",
		"sfx": "punch",
		"bg_tint": Color("#450A0A"),
		"particle_col": Color("#FDE047"),
		"props": [
			"res://assets/items/weapon/wp_barbed_bat.webp",
			"res://assets/items/drip/dr_aviator_shades.webp",
			"res://assets/items/amulet/am_clay_coin_2499.webp",
		],
		"chips": ["กริ๊ก!", "ปลดเซฟ!", "Cash$$$"],
	},
	"ambush_soi": {
		"bubble": "เก็บค่าคุ้มครองทั้งซอย!",
		"sfx": "punch",
		"bg_tint": Color("#7F1D1D"),
		"particle_col": Color("#FB923C"),
		"props": [
			"res://assets/sprites/body_parts/arm_epic.webp",
			"res://assets/items/weapon/wp_brass_knuckles.webp",
			"res://assets/items/drip/dr_leather_jacket.webp",
		],
		"chips": ["จ่ายส่วยมา!", "ปึ้ก!", "Cash$$$"],
	},
	"scout_soi": {
		"bubble": "ซุ่มดูลาดเลา ซอยนี้ของดี!",
		"sfx": "whistle",
		"bg_tint": Color("#1E3A5F"),
		"particle_col": Color("#38BDF8"),
		"props": [
			"res://assets/items/drip/dr_rayban_2499.webp",
			"res://assets/items/flex/fx_alley_lookout.webp",
			"res://assets/items/flex/fx_transistor_radio.webp",
		],
		"chips": ["แอบส่อง!", "ชู่ว์...", "เจอเป้าหมาย!"],
	},
	"vespa_ride": {
		"bubble": "บิดเวสป้า 2499 แว้นทั่วกรุง!",
		"sfx": "bell",
		"bg_tint": Color("#1E3A8A"),
		"particle_col": Color("#93C5FD"),
		"props": [
			"res://assets/items/flex/fx_vespa_1956.webp",
			"res://assets/items/drip/dr_denim_vest.webp",
			"res://assets/sprites/status/status_shock.webp",
		],
		"chips": ["บรื้นน!", "แว้น!", "เฟี้ยว!"],
	},
	"secret_delivery": {
		"bubble": "ส่งของลับทันเวลาเป๊ะ!",
		"sfx": "throw_sandal",
		"bg_tint": Color("#3B0764"),
		"particle_col": Color("#C084FC"),
		"props": [
			"res://assets/sprites/events/event_pigeon.webp",
			"res://assets/items/flex/fx_old_bicycle.webp",
			"res://assets/items/amulet/am_copper_takrut.webp",
		],
		"chips": ["ฟิ้วว!", "ของลับ!", "ส่งถึงมือ!"],
	},
	"temple_boxing": {
		"bubble": "หมัดสั่งงานวัด น็อกยกแรก!",
		"sfx": "crit_hit",
		"bg_tint": Color("#7C2D12"),
		"particle_col": Color("#EF4444"),
		"props": [
			"res://assets/sprites/body_parts/hand_legend.webp",
			"res://assets/sprites/status/status_fire.webp",
			"res://assets/items/weapon/wp_brass_knuckles.webp",
		],
		"chips": ["เป๊ง!", "โครม!", "น็อกเอาต์!"],
	},
	"treat_soi": {
		"bubble": "เลี้ยงโอเลี้ยงทั้งซอย บารมีพุ่ง!",
		"sfx": "coin",
		"bg_tint": Color("#713F12"),
		"particle_col": Color("#FDE047"),
		"props": [
			"res://assets/sprites/events/event_saleng.webp",
			"res://assets/items/flex/fx_parade_band.webp",
			"res://assets/items/drip/dr_white_silk_suit.webp",
		],
		"chips": ["ชนแก้ว!", "โอเลี้ยง!", "ใจถึง!"],
	},
}

var _backdrop: ColorRect = null
var _card: PanelContainer = null
var _header_lbl: Label = null
var _stage_panel: Panel = null
var _stage_world: Node2D = null
var _avatar_holder: Node2D = null
var _player_avatar: Node2D = null
var _props_root: Node2D = null
var _particles: CPUParticles2D = null
var _bubble_panel: PanelContainer = null
var _bubble_lbl: Label = null
var _stamp_panel: PanelContainer = null
var _stamp_title_lbl: Label = null
var _stamp_reward_lbl: Label = null
var _skip_btn: Button = null

var _is_playing: bool = false
var _elapsed: float = 0.0
var _stamp_shown: bool = false
var _current_activity_id: String = ""
var _current_result: Dictionary = {}
var _current_bonus_won: bool = false
var _on_complete_cb: Callable = Callable()
var _avatar_base_pos := Vector2(126.0, 140.0)
var _spawned_prop_count: int = 0


func _ready() -> void:
	layer = 105
	visible = false
	_build_ui()


func _build_ui() -> void:
	_backdrop = ColorRect.new()
	_backdrop.name = "ActivityActionBackdrop"
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.05, 0.03, 0.02, 0.78)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.gui_input.connect(_on_backdrop_input)
	add_child(_backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop.add_child(center)

	_card = PanelContainer.new()
	_card.name = "ActivityActionCard"
	_card.custom_minimum_size = Vector2(430, 0)
	_card.add_theme_stylebox_override("panel", UIStyle2499.make_arcade_box(Color("#FFFDF5"), Color("#111111"), 10, 4, 4, 4, 6, 12.0, 10.0, 12.0, 12.0, Vector2(4, 4), Color("#111111")))
	center.add_child(_card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	_card.add_child(vb)

	# Header bar
	var hdr_row := HBoxContainer.new()
	hdr_row.add_theme_constant_override("separation", 6)
	vb.add_child(hdr_row)

	_header_lbl = Label.new()
	_header_lbl.name = "ActivityActionHeader"
	_header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header_lbl.text = "กำลังลุยงานซอย 2499!"
	_header_lbl.add_theme_font_size_override("font_size", 17)
	_header_lbl.add_theme_color_override("font_color", Color("#991B1B"))
	hdr_row.add_child(_header_lbl)

	_skip_btn = Button.new()
	_skip_btn.name = "BtnSkipActivityAction"
	_skip_btn.text = "ข้าม >>"
	_skip_btn.custom_minimum_size = Vector2(74, 28)
	UIStyle2499.apply_button(_skip_btn, "dark_wood", 11)
	_skip_btn.pressed.connect(skip_and_close)
	hdr_row.add_child(_skip_btn)

	# Mini 1956 comic stage
	_stage_panel = Panel.new()
	_stage_panel.name = "ActivityComicStage"
	_stage_panel.clip_contents = true
	_stage_panel.custom_minimum_size = Vector2(398, 198)
	_stage_panel.add_theme_stylebox_override("panel", UIStyle2499.make_arcade_box(Color("#78350F"), Color("#111111"), 8, 3, 3, 3, 4, 0.0, 0.0, 0.0, 0.0, Vector2.ZERO, Color(0, 0, 0, 0)))
	vb.add_child(_stage_panel)

	_stage_world = Node2D.new()
	_stage_world.name = "ComicStageWorld"
	_stage_panel.add_child(_stage_world)

	# Comic radial sunburst polygon behind avatar
	var burst_poly := Polygon2D.new()
	burst_poly.name = "ComicSunburst"
	burst_poly.position = Vector2(199.0, 108.0)
	var pts := PackedVector2Array()
	for i in range(16):
		var ang: float = (TAU * float(i)) / 16.0
		var rad: float = 165.0 if (i % 2 == 0) else 72.0
		pts.append(Vector2(cos(ang) * rad, sin(ang) * rad))
	burst_poly.polygon = pts
	burst_poly.color = Color(1.0, 0.94, 0.65, 0.24)
	_stage_world.add_child(burst_poly)

	# Ground strip (comic stage floor)
	var floor_poly := Polygon2D.new()
	floor_poly.name = "StageFloor"
	floor_poly.polygon = PackedVector2Array([Vector2(0, 152), Vector2(400, 152), Vector2(400, 202), Vector2(0, 202)])
	floor_poly.color = Color(0.12, 0.09, 0.07, 0.52)
	_stage_world.add_child(floor_poly)

	_avatar_holder = Node2D.new()
	_avatar_holder.name = "AvatarHolder"
	_avatar_holder.position = _avatar_base_pos
	_stage_world.add_child(_avatar_holder)

	if KUNIO_AVATAR_SCENE != null:
		_player_avatar = KUNIO_AVATAR_SCENE.instantiate() as Node2D
		_player_avatar.name = "ActivityPlayerAvatar"
		_player_avatar.scale = Vector2(0.86, 0.86)
		_avatar_holder.add_child(_player_avatar)

	_props_root = Node2D.new()
	_props_root.name = "FlyingPropsRoot"
	_props_root.z_index = 10
	_stage_world.add_child(_props_root)

	_particles = CPUParticles2D.new()
	_particles.name = "ActivityComicParticles"
	_particles.position = Vector2(180.0, 110.0)
	_particles.z_index = 12
	_particles.emitting = false
	_particles.amount = 22
	_particles.lifetime = 0.72
	_particles.spread = 180.0
	_particles.gravity = Vector2(0.0, -40.0)
	_particles.initial_velocity_min = 60.0
	_particles.initial_velocity_max = 170.0
	_particles.scale_amount_min = 3.0
	_particles.scale_amount_max = 6.5
	_stage_world.add_child(_particles)

	# Comic Speech Bubble
	_bubble_panel = PanelContainer.new()
	_bubble_panel.name = "ComicSpeechBubble"
	_bubble_panel.position = Vector2(182.0, 14.0)
	_bubble_panel.custom_minimum_size = Vector2(202, 46)
	_bubble_panel.add_theme_stylebox_override("panel", UIStyle2499.make_arcade_box(Color("#FFFFFF"), Color("#111111"), 12, 3, 3, 3, 4, 10.0, 6.0, 10.0, 6.0, Vector2(2, 2), Color("#111111")))
	_stage_panel.add_child(_bubble_panel)

	_bubble_lbl = Label.new()
	_bubble_lbl.name = "ComicSpeechLabel"
	_bubble_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bubble_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bubble_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_bubble_lbl.add_theme_font_size_override("font_size", 14)
	_bubble_lbl.add_theme_color_override("font_color", Color("#111111"))
	_bubble_panel.add_child(_bubble_lbl)

	# Comic Outcome Stamp (slams in at ~0.80s)
	_stamp_panel = PanelContainer.new()
	_stamp_panel.name = "ComicOutcomeStamp"
	_stamp_panel.visible = false
	_stamp_panel.add_theme_stylebox_override("panel", UIStyle2499.make_arcade_box(Color("#FEF3C7"), Color("#991B1B"), 8, 3, 3, 3, 5, 10.0, 8.0, 10.0, 8.0, Vector2(3, 3), Color("#111111")))
	vb.add_child(_stamp_panel)

	var stamp_vb := VBoxContainer.new()
	stamp_vb.add_theme_constant_override("separation", 3)
	_stamp_panel.add_child(stamp_vb)

	_stamp_title_lbl = Label.new()
	_stamp_title_lbl.name = "StampTitleLabel"
	_stamp_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stamp_title_lbl.add_theme_font_size_override("font_size", 18)
	_stamp_title_lbl.add_theme_color_override("font_color", Color("#15803D"))
	stamp_vb.add_child(_stamp_title_lbl)

	_stamp_reward_lbl = Label.new()
	_stamp_reward_lbl.name = "StampRewardLabel"
	_stamp_reward_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stamp_reward_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stamp_reward_lbl.add_theme_font_size_override("font_size", 14)
	_stamp_reward_lbl.add_theme_color_override("font_color", Color("#111111"))
	stamp_vb.add_child(_stamp_reward_lbl)


func play_activity_action(activity_id: String, result: Dictionary, bonus_won: bool = false, on_complete: Callable = Callable()) -> void:
	_current_activity_id = activity_id
	_current_result = result.duplicate(true)
	_current_bonus_won = bonus_won
	_on_complete_cb = on_complete
	_elapsed = 0.0
	_stamp_shown = false
	_is_playing = true

	var act_cfg: Dictionary = ConfigManager.get_activity_data(activity_id)
	var act_name: String = str(act_cfg.get("name", activity_id))
	var theme: Dictionary = ACTIVITY_THEMES.get(activity_id, ACTIVITY_THEMES["sell_herbs"]) as Dictionary

	if _header_lbl != null:
		_header_lbl.text = "กำลังลุย: %s!" % act_name
	if _bubble_lbl != null:
		_bubble_lbl.text = str(theme.get("bubble", "จัดเต็มสไตล์ 2499!"))

	var bg_tint: Color = theme.get("bg_tint", Color("#78350F")) as Color
	if _stage_panel != null:
		_stage_panel.add_theme_stylebox_override("panel", UIStyle2499.make_arcade_box(bg_tint, Color("#111111"), 8, 3, 3, 3, 4, 0.0, 0.0, 0.0, 0.0, Vector2.ZERO, Color(0, 0, 0, 0)))

	# Sync player's actual KunioAvatar (glasses, drip, hair, weapon, body parts!)
	if _player_avatar != null:
		if _player_avatar.has_method("apply_from_state"):
			_player_avatar.call("apply_from_state", SaveManager.state)
		if _player_avatar.has_method("play_raise_weapon"):
			_player_avatar.call("play_raise_weapon")

	if _avatar_holder != null:
		_avatar_holder.position = _avatar_base_pos
		_avatar_holder.rotation_degrees = 0.0
		_avatar_holder.scale = Vector2.ONE

	# Populate outcome stamp text (hidden until t >= STAMP_TIME_SEC)
	if _stamp_panel != null:
		_stamp_panel.visible = false
		_stamp_panel.scale = Vector2.ONE
	_prepare_stamp_copy(result, bonus_won)

	# Spawn activity-themed flying props + particles
	_spawn_activity_props(theme)

	if _particles != null:
		_particles.color = theme.get("particle_col", Color("#FDE047")) as Color
		_particles.emitting = true

	_play_sfx(str(theme.get("sfx", "punch")))
	visible = true


func _prepare_stamp_copy(result: Dictionary, bonus_won: bool) -> void:
	var ok_success: bool = bool(result.get("success", true))
	var cash_delta: int = int(result.get("cash_delta", 0))
	var exp_gain: float = float(result.get("exp_gained", result.get("exp_delta", 0.0)))
	var summary: String = str(result.get("summary", ""))

	if _stamp_title_lbl != null:
		if bonus_won:
			_stamp_title_lbl.text = "โบนัส +30% สำเร็จเป๊ะ!"
			_stamp_title_lbl.add_theme_color_override("font_color", Color("#B45309"))
		elif ok_success:
			_stamp_title_lbl.text = "ลุยงานสำเร็จ!"
			_stamp_title_lbl.add_theme_color_override("font_color", Color("#15803D"))
		else:
			_stamp_title_lbl.text = "พลาดท่ากลางซอย!"
			_stamp_title_lbl.add_theme_color_override("font_color", Color("#B91C1C"))

	var parts: Array[String] = []
	if cash_delta > 0:
		parts.append("+%d Cash" % cash_delta)
	elif cash_delta < 0:
		parts.append("%d Cash" % cash_delta)
	if exp_gain > 0.0:
		parts.append("+%.0f EXP" % exp_gain)
	var buff_txt: String = str(result.get("buff_text", ""))
	if not buff_txt.is_empty():
		parts.append(buff_txt)

	if _stamp_reward_lbl != null:
		if not summary.is_empty():
			_stamp_reward_lbl.text = summary
		elif not parts.is_empty():
			_stamp_reward_lbl.text = " | ".join(parts)
		else:
			_stamp_reward_lbl.text = "เรียบร้อย!"


func _spawn_activity_props(theme: Dictionary) -> void:
	_spawned_prop_count = 0
	if _props_root == null:
		return
	for ch in _props_root.get_children():
		ch.queue_free()

	var prop_paths: Array = theme.get("props", []) as Array
	for i in range(prop_paths.size()):
		var ppath: String = str(prop_paths[i])
		var spr := Sprite2D.new()
		spr.name = "ActivityProp_%d" % i
		if ResourceLoader.exists(ppath):
			spr.texture = load(ppath) as Texture2D
		spr.scale = Vector2(0.42, 0.42)
		var start_p := _avatar_base_pos + Vector2(26.0, -24.0 + float(i) * 10.0)
		spr.position = start_p
		_props_root.add_child(spr)
		_spawned_prop_count += 1

		if DisplayServer.get_name() != "headless":
			var target_p := Vector2(235.0 + float(i) * 48.0, 56.0 + float(i % 2) * 58.0)
			var tw: Tween = spr.create_tween()
			tw.tween_interval(float(i) * 0.09)
			tw.tween_property(spr, "position", target_p, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(spr, "rotation_degrees", -18.0 if (i % 2 == 0) else 22.0, 0.34)
			tw.tween_property(spr, "position:y", target_p.y - 16.0, 0.18).set_trans(Tween.TRANS_SINE)
			tw.tween_property(spr, "position:y", target_p.y + 8.0, 0.18).set_trans(Tween.TRANS_SINE)

	var chips: Array = theme.get("chips", []) as Array
	for j in range(chips.size()):
		var chip_lbl := Label.new()
		chip_lbl.name = "ComicChip_%d" % j
		chip_lbl.text = str(chips[j])
		chip_lbl.add_theme_font_size_override("font_size", 14)
		chip_lbl.add_theme_color_override("font_color", Color("#FDE047"))
		chip_lbl.add_theme_color_override("font_outline_color", Color("#111111"))
		chip_lbl.add_theme_constant_override("outline_size", 4)
		var c_start := Vector2(185.0 + float(j) * 52.0, 128.0 - float(j % 2) * 28.0)
		chip_lbl.position = c_start
		_props_root.add_child(chip_lbl)
		_spawned_prop_count += 1
		if DisplayServer.get_name() != "headless":
			var tw_c: Tween = chip_lbl.create_tween()
			tw_c.tween_interval(float(j) * 0.11)
			tw_c.tween_property(chip_lbl, "position:y", c_start.y - 38.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw_c.parallel().tween_property(chip_lbl, "modulate:a", 0.0, 0.35).set_delay(0.25)


func _process(delta: float) -> void:
	if not _is_playing:
		return
	_elapsed += delta

	# Vigorously shake, hop, squash/stretch, and lean forward!
	if _avatar_holder != null:
		var intensity: float = 1.0 if _elapsed < STAMP_TIME_SEC else 0.35
		var shake_x: float = sin(_elapsed * 58.0) * 9.0 * intensity
		var hop_y: float = -absf(sin(_elapsed * 19.0)) * 24.0 * intensity
		var lean_deg: float = (12.0 + sin(_elapsed * 32.0) * 8.0) * intensity
		var sq_x: float = 1.0 + sin(_elapsed * 38.0) * 0.10 * intensity
		var sq_y: float = 1.0 - sin(_elapsed * 38.0) * 0.10 * intensity
		_avatar_holder.position = _avatar_base_pos + Vector2(shake_x, hop_y)
		_avatar_holder.rotation_degrees = lean_deg
		_avatar_holder.scale = Vector2(sq_x, sq_y)

	if not _stamp_shown and _elapsed >= STAMP_TIME_SEC:
		_show_comic_stamp()

	if _elapsed >= TOTAL_DURATION_SEC:
		_finish_and_close()


func _show_comic_stamp() -> void:
	_stamp_shown = true
	if _stamp_panel != null:
		_stamp_panel.visible = true
		if DisplayServer.get_name() != "headless":
			_stamp_panel.pivot_offset = _stamp_panel.size * 0.5
			_stamp_panel.scale = Vector2(1.45, 1.45)
			var tw: Tween = _stamp_panel.create_tween()
			tw.tween_property(_stamp_panel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_play_sfx("gacha_ssr" if _current_bonus_won else "coin")


func _on_backdrop_input(event: InputEvent) -> void:
	if not _is_playing or _elapsed < 0.10:
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		skip_and_close()
	elif event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		skip_and_close()


func skip_and_close() -> void:
	if not _is_playing:
		return
	if not _stamp_shown:
		_show_comic_stamp()
	_finish_and_close()


func _finish_and_close() -> void:
	if not _is_playing:
		return
	_is_playing = false
	visible = false
	if _particles != null:
		_particles.emitting = false
	var aid: String = _current_activity_id
	var res: Dictionary = _current_result
	var cb: Callable = _on_complete_cb
	_on_complete_cb = Callable()
	if cb.is_valid():
		cb.call(aid, res)
	action_modal_finished.emit(aid, res)


func is_playing() -> bool:
	return _is_playing


func get_debug_state() -> Dictionary:
	return {
		"layer": layer,
		"visible": visible,
		"playing": _is_playing,
		"activity_id": _current_activity_id,
		"bubble_text": _bubble_lbl.text if _bubble_lbl != null else "",
		"stamp_title": _stamp_title_lbl.text if _stamp_title_lbl != null else "",
		"stamp_reward": _stamp_reward_lbl.text if _stamp_reward_lbl != null else "",
		"has_avatar": _player_avatar != null and is_instance_valid(_player_avatar),
		"prop_count": _spawned_prop_count,
	}


func _play_sfx(sfx_name: String) -> void:
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", sfx_name, 0.06)
