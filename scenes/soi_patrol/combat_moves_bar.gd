extends VBoxContainer

## Combat Moves Bar (Patch K — Manual Active Skills Default + AUTO Toggle + 64x64 Icon-First Arcade Slots + AURA CDR).

signal move_triggered(move_data: Dictionary, level: int)

const COLOR_CRIMSON := Color("#8b1e24")
const COLOR_GOLD := Color("#b45309")
const COLOR_CREAM := Color("#faf6ef")
const COLOR_CREAM_CARD := Color("#f3ead8")
const COLOR_DARK := Color("#1f2937")
const COLOR_MUTED := Color("#6b7280")
const COLOR_OK := Color("#15803d")

@onready var aura_bar: ProgressBar = %AuraBar
@onready var aura_label: Label = %AuraLabel
@onready var slots_row: HBoxContainer = %SlotsRow
@onready var btn_toggle_upgrade: Button = %BtnToggleUpgrade
@onready var upgrade_panel: PanelContainer = %UpgradePanel
@onready var upgrade_list: VBoxContainer = %UpgradeList

var _slot_cooldowns: Array[float] = [0.0, 0.0, 0.0]
var _slot_max_cooldowns: Array[float] = [4.0, 5.5, 6.5]
var _aura_gauge: float = 0.0 # 0..100
var _slot_buttons: Array[Button] = []
var _slot_cd_overlays: Array[ColorRect] = []
var _slot_cd_labels: Array[Label] = []
var _slot_lv_labels: Array[Label] = []
var _btn_auto_toggle: Button = null


func _ready() -> void:
	aura_label.add_theme_color_override("font_color", Color("#D92D20"))
	aura_bar.add_theme_stylebox_override("background", _make_box(Color("#1F2937"), Color("#111111"), 4, 2))
	aura_bar.add_theme_stylebox_override("fill", _make_box(Color("#F59E0B"), Color("#111111"), 3, 1))
	upgrade_panel.visible = false
	UIStyle2499.apply_panel(upgrade_panel, "parchment")

	# Compact shortcut button to open the dedicated "สกิล" tab
	btn_toggle_upgrade.text = "สกิล"
	btn_toggle_upgrade.custom_minimum_size = Vector2(56, 28)
	UIStyle2499.apply_button(btn_toggle_upgrade, "blue", 12)
	btn_toggle_upgrade.pressed.connect(func() -> void:
		EventBus.open_character_subtab_requested.emit("skills")
	)

	EventBus.combat_moves_changed.connect(refresh_slots)
	EventBus.tier_upgraded.connect(func(_t: int) -> void: refresh_slots())
	EventBus.level_changed.connect(func(_l: int, _e: int, _n: int) -> void: refresh_slots())
	refresh_slots()


func is_auto_cast_enabled() -> bool:
	return SaveManager.is_auto_cast_skills_enabled()


func set_auto_cast_enabled(enabled: bool) -> void:
	SaveManager.set_auto_cast_skills_enabled(enabled)
	_sync_auto_toggle_visual()


func get_effective_move_cooldown(move_data: Dictionary) -> float:
	var base_cd: float = maxf(float(move_data.get("cd_sec", 4.0)), 1.5)
	var skill_cdr_pct: float = clampf(float(SaveManager.computed_stats.get("skill_cdr_pct", 0.0)), 0.0, 0.40)
	return maxf(snappedf(base_cd * (1.0 - skill_cdr_pct), 0.1), 1.0)


func _process(delta: float) -> void:
	var passives: Dictionary = SaveManager.get_equipped_passives()
	var gauge_mult: float = maxf(float(passives.get("move_gauge_mult", 1.0)), 1.0)
	var aura_bonus: float = float(SaveManager.computed_stats.get("move_gauge_bonus_pct", float(SaveManager.computed_stats.get("AURA", 0.0)) * 0.015))
	_aura_gauge = clampf(_aura_gauge + delta * 8.0 * (1.0 + aura_bonus) * gauge_mult, 0.0, 100.0)
	aura_bar.value = _aura_gauge
	var cdr_pct: float = float(SaveManager.computed_stats.get("skill_cdr_pct", 0.0)) * 100.0
	var cdr_tag: String = " (-%.0f%%CD)" % cdr_pct if cdr_pct >= 1.0 else ""
	aura_label.text = "AURA %.0f%%%s" % [_aura_gauge, cdr_tag]

	var unlocked: int = SaveManager.get_unlocked_move_slot_count()
	for i in range(mini(3, _slot_buttons.size())):
		if i >= unlocked:
			continue
		if _slot_cooldowns[i] > 0.0:
			_slot_cooldowns[i] = maxf(_slot_cooldowns[i] - delta * gauge_mult, 0.0)
		_sync_slot_cooldown_visual(i)


func _sync_slot_cooldown_visual(slot_idx: int) -> void:
	if slot_idx < 0 or slot_idx >= _slot_buttons.size():
		return
	var btn: Button = _slot_buttons[slot_idx]
	var ov: ColorRect = _slot_cd_overlays[slot_idx] if slot_idx < _slot_cd_overlays.size() else null
	var cd_lbl: Label = _slot_cd_labels[slot_idx] if slot_idx < _slot_cd_labels.size() else null
	var rem: float = _slot_cooldowns[slot_idx]
	var max_cd: float = maxf(_slot_max_cooldowns[slot_idx], 1.0)
	if rem <= 0.0:
		btn.disabled = false
		if ov != null:
			ov.visible = false
		if cd_lbl != null:
			cd_lbl.visible = false
			cd_lbl.text = ""
	else:
		btn.disabled = true
		var frac: float = clampf(rem / max_cd, 0.0, 1.0)
		if ov != null:
			ov.visible = true
			var h: float = maxf(btn.size.y, 64.0)
			var w: float = maxf(btn.size.x, 64.0)
			ov.size = Vector2(w - 6.0, (h - 6.0) * frac)
			ov.position = Vector2(3.0, 3.0 + (h - 6.0) * (1.0 - frac))
		if cd_lbl != null:
			cd_lbl.visible = true
			cd_lbl.text = "%.1fs" % rem


func tick_auto_cast() -> void:
	# Patch K: Manual casting by default; only auto-cast when player explicitly turns AUTO ON!
	if not is_auto_cast_enabled():
		return
	var unlocked: int = SaveManager.get_unlocked_move_slot_count()
	for i in range(unlocked):
		if _slot_cooldowns[i] <= 0.0 and (_aura_gauge >= 40.0 or i == 0):
			trigger_slot(i)
			break


func trigger_slot(slot_idx: int) -> Dictionary:
	var unlocked: int = SaveManager.get_unlocked_move_slot_count()
	if slot_idx < 0 or slot_idx >= unlocked:
		return {"ok": false, "reason": "slot_locked"}
	var equipped: Array[String] = SaveManager.get_equipped_moves()
	var move_id: String = equipped[slot_idx]
	var move_data: Dictionary = ConfigManager.get_combat_move_data(move_id)
	if move_data.is_empty():
		return {"ok": false, "reason": "invalid_move"}
	if _slot_cooldowns[slot_idx] > 0.0:
		return {"ok": false, "reason": "on_cooldown"}

	var lv: int = SaveManager.get_combat_move_level(move_id)
	var eff_cd: float = get_effective_move_cooldown(move_data)
	_slot_max_cooldowns[slot_idx] = eff_cd
	_slot_cooldowns[slot_idx] = eff_cd
	_aura_gauge = maxf(_aura_gauge - 20.0, 0.0)
	_sync_slot_cooldown_visual(slot_idx)
	move_triggered.emit(move_data, lv)
	return {"ok": true, "move": move_data, "level": lv, "cooldown_sec": eff_cd}


func reset_all_cooldowns() -> void:
	for i in range(_slot_cooldowns.size()):
		_slot_cooldowns[i] = 0.0
	_aura_gauge = 100.0
	if aura_bar != null:
		aura_bar.value = _aura_gauge
	refresh_slots()


func _sync_auto_toggle_visual() -> void:
	if _btn_auto_toggle == null:
		return
	var on: bool = is_auto_cast_enabled()
	_btn_auto_toggle.text = "AUTO:\nเปิด" if on else "AUTO:\nปิด"
	UIStyle2499.apply_button(_btn_auto_toggle, "gold" if on else "dark_wood", 11)


func _get_skill_slot_colors(move_data: Dictionary) -> Dictionary:
	var eff: String = str(move_data.get("effect", "")).strip_edges().to_lower()
	match eff:
		"multi_hit_crit":
			return {"bg": Color("#3B1117"), "border": Color("#F87171"), "lip": Color("#991B1B")}
		"aoe_swarm":
			return {"bg": Color("#0F2E2A"), "border": Color("#34D399"), "lip": Color("#065F46")}
		"heavy_stun":
			return {"bg": Color("#3D2407"), "border": Color("#FACC15"), "lip": Color("#B45309")}
		"anti_evade":
			return {"bg": Color("#0C2742"), "border": Color("#38BDF8"), "lip": Color("#0369A1")}
		"aoe_shock", "soundwave":
			return {"bg": Color("#2A1447"), "border": Color("#C084FC"), "lip": Color("#6B21A8")}
		_:
			return {"bg": Color("#3A1612"), "border": Color("#FB923C"), "lip": Color("#9A3412")}


func _apply_skill_slot_style(btn: Button, move_data: Dictionary) -> void:
	var cols: Dictionary = _get_skill_slot_colors(move_data)
	var bg_col: Color = cols["bg"] as Color
	var border_col: Color = cols["border"] as Color
	var lip_col: Color = cols["lip"] as Color
	var normal_sb := UIStyle2499.make_arcade_box(bg_col, border_col, 8, 2, 2, 2, 4, 0.0, 0.0, 0.0, 0.0, Vector2(2, 2), Color("#111111"))
	var hover_sb := UIStyle2499.make_arcade_box(bg_col.lightened(0.14), border_col.lightened(0.15), 8, 2, 2, 2, 4, 0.0, 0.0, 0.0, 0.0, Vector2(2, 2), Color("#111111"))
	var press_sb := UIStyle2499.make_arcade_box(lip_col, border_col, 8, 2, 3, 2, 2, 0.0, 0.0, 0.0, 0.0, Vector2(1, 1), Color("#111111"))
	var dis_sb := UIStyle2499.make_arcade_box(bg_col.darkened(0.25), border_col.darkened(0.35), 8, 2, 2, 2, 3, 0.0, 0.0, 0.0, 0.0, Vector2(1, 1), Color("#111111"))
	btn.add_theme_stylebox_override("normal", normal_sb)
	btn.add_theme_stylebox_override("hover", hover_sb)
	btn.add_theme_stylebox_override("pressed", press_sb)
	btn.add_theme_stylebox_override("focus", hover_sb)
	btn.add_theme_stylebox_override("disabled", dis_sb)


func refresh_slots() -> void:
	for ch in slots_row.get_children():
		ch.queue_free()
	_slot_buttons.clear()
	_slot_cd_overlays.clear()
	_slot_cd_labels.clear()
	_slot_lv_labels.clear()
	_btn_auto_toggle = null

	slots_row.alignment = BoxContainer.ALIGNMENT_CENTER
	slots_row.add_theme_constant_override("separation", 8)

	var unlocked: int = SaveManager.get_unlocked_move_slot_count()
	var unlock_tiers: Array[int] = ConfigManager.get_combat_move_slot_unlock_tiers()
	var equipped: Array[String] = SaveManager.get_equipped_moves()
	var bold_f: Font = UIStyle2499.get_bold_font()

	for i in range(3):
		var btn := Button.new()
		btn.name = "SkillSlotBtn_%d" % i
		btn.text = ""
		btn.custom_minimum_size = Vector2(64, 64)
		btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		btn.clip_contents = true

		var cd_ov: ColorRect = null
		var cd_lbl: Label = null
		var lv_lbl: Label = null

		if i < unlocked:
			var mid: String = equipped[i]
			var md: Dictionary = ConfigManager.get_combat_move_data(mid)
			var lv: int = SaveManager.get_combat_move_level(mid)
			btn.tooltip_text = "%s (Lv.%d)" % [str(md.get("name", mid)), lv]
			_apply_skill_slot_style(btn, md)

			# 6px inner padding (pos 6,6 / size 52x52 inside 64x64 button) with EXPAND_IGNORE_SIZE set BEFORE texture!
			var icon_tr := TextureRect.new()
			icon_tr.name = "SkillIcon"
			icon_tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			icon_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon_tr.position = Vector2(6.0, 6.0)
			icon_tr.custom_minimum_size = Vector2(52.0, 52.0)
			icon_tr.size = Vector2(52.0, 52.0)
			icon_tr.texture = _load_move_icon(md)
			btn.add_child(icon_tr)

			# Corner Lv.X pill (bottom-right, compact)
			var lv_bg := PanelContainer.new()
			lv_bg.name = "LvBadge"
			lv_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
			lv_bg.position = Vector2(28.0, 44.0)
			lv_bg.custom_minimum_size = Vector2(32.0, 16.0)
			var lv_sb := StyleBoxFlat.new()
			lv_sb.bg_color = Color(0.06, 0.09, 0.16, 0.92)
			lv_sb.border_color = Color("#F59E0B")
			lv_sb.set_border_width_all(1)
			lv_sb.set_corner_radius_all(4)
			lv_sb.content_margin_left = 3.0
			lv_sb.content_margin_right = 3.0
			lv_sb.content_margin_top = 0.0
			lv_sb.content_margin_bottom = 0.0
			lv_bg.add_theme_stylebox_override("panel", lv_sb)
			btn.add_child(lv_bg)

			lv_lbl = Label.new()
			lv_lbl.name = "LvLabel"
			lv_lbl.text = "Lv.%d" % lv
			lv_lbl.clip_text = false
			lv_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lv_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			lv_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if bold_f != null:
				lv_lbl.add_theme_font_override("font", bold_f)
			lv_lbl.add_theme_font_size_override("font_size", 9)
			lv_lbl.add_theme_color_override("font_color", Color("#FDE047"))
			lv_bg.add_child(lv_lbl)

			# Dark translucent cooldown fill overlay
			cd_ov = ColorRect.new()
			cd_ov.name = "CooldownOverlay"
			cd_ov.color = Color(0.04, 0.06, 0.10, 0.76)
			cd_ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cd_ov.position = Vector2(2.0, 2.0)
			cd_ov.size = Vector2(60.0, 60.0)
			cd_ov.visible = false
			btn.add_child(cd_ov)

			# Bold centered cooldown seconds label
			cd_lbl = Label.new()
			cd_lbl.name = "CooldownSecondsLabel"
			cd_lbl.text = ""
			cd_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			cd_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cd_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			cd_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if bold_f != null:
				cd_lbl.add_theme_font_override("font", bold_f)
			cd_lbl.add_theme_font_size_override("font_size", 16)
			cd_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
			cd_lbl.add_theme_color_override("font_outline_color", Color("#111111"))
			cd_lbl.add_theme_constant_override("outline_size", 4)
			cd_lbl.visible = false
			btn.add_child(cd_lbl)

			btn.pressed.connect(func() -> void: trigger_slot(i))
		else:
			var req_t: int = unlock_tiers[i] if i < unlock_tiers.size() else (i + 1)
			var req_lv_txt: String = "Lv.10" if req_t == 2 else ("Lv.25" if req_t == 3 else "T%d" % req_t)
			btn.text = "ล็อก\n%s" % req_lv_txt
			btn.disabled = true
			UIStyle2499.apply_button(btn, "dark_wood", 11)

		slots_row.add_child(btn)
		_slot_buttons.append(btn)
		_slot_cd_overlays.append(cd_ov)
		_slot_cd_labels.append(cd_lbl)
		_slot_lv_labels.append(lv_lbl)

		if i < unlocked:
			_sync_slot_cooldown_visual(i)

	# Compact [AUTO: ปิด / เปิด] toggle pill right beside the 3 skill icons
	_btn_auto_toggle = Button.new()
	_btn_auto_toggle.name = "BtnToggleAutoCast"
	_btn_auto_toggle.custom_minimum_size = Vector2(62, 52)
	_btn_auto_toggle.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_btn_auto_toggle.pressed.connect(func() -> void:
		set_auto_cast_enabled(not is_auto_cast_enabled())
	)
	slots_row.add_child(_btn_auto_toggle)
	_sync_auto_toggle_visual()


static var _move_icon_cache: Dictionary = {}


func _load_move_icon(move_data: Dictionary) -> Texture2D:
	var path: String = str(move_data.get("icon_path", "")).strip_edges()
	if path.is_empty():
		return null
	if _move_icon_cache.has(path):
		return _move_icon_cache[path] as Texture2D
	var tex: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	_move_icon_cache[path] = tex
	return tex


func _make_box(bg: Color, border: Color, radius: int, border_w: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_corner_radius_all(radius)
	box.set_border_width_all(border_w)
	box.content_margin_left = 0
	box.content_margin_right = 0
	box.content_margin_top = 0
	box.content_margin_bottom = 0
	return box


func _style_btn(btn: Button, bg: Color, _border: Color) -> void:
	var variant: String = "crimson"
	if bg == COLOR_GOLD:
		variant = "gold"
	elif bg == COLOR_DARK or bg == COLOR_MUTED:
		variant = "dark_wood"
	UIStyle2499.apply_button(btn, variant)
