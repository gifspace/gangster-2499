extends VBoxContainer

## Combat Moves Bar (3 slots unlocked at Tier 1/2/3) + Upgradeable 6 starter moves — Patch C.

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
var _aura_gauge: float = 0.0 # 0..100
var _slot_buttons: Array[Button] = []


func _ready() -> void:
	aura_label.add_theme_color_override("font_color", COLOR_CRIMSON)
	aura_bar.add_theme_stylebox_override("background", _make_box(COLOR_DARK, COLOR_GOLD, 4, 1))
	aura_bar.add_theme_stylebox_override("fill", _make_box(Color("#f59e0b"), COLOR_CREAM, 4, 0))
	upgrade_panel.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM_CARD, COLOR_GOLD, 8, 2))
	_style_btn(btn_toggle_upgrade, COLOR_DARK, COLOR_GOLD)
	btn_toggle_upgrade.pressed.connect(func() -> void:
		upgrade_panel.visible = not upgrade_panel.visible
		if upgrade_panel.visible:
			_refresh_upgrade_list()
	)
	EventBus.combat_moves_changed.connect(refresh_slots)
	EventBus.tier_upgraded.connect(func(_t: int) -> void: refresh_slots())
	EventBus.level_changed.connect(func(_l: int, _e: int, _n: int) -> void: refresh_slots())
	refresh_slots()


func _process(delta: float) -> void:
	var passives: Dictionary = SaveManager.get_equipped_passives()
	var gauge_mult: float = maxf(float(passives.get("move_gauge_mult", 1.0)), 1.0)
	var aura_bonus: float = float(SaveManager.computed_stats.get("move_gauge_bonus_pct", float(SaveManager.computed_stats.get("AURA", 0.0)) * 0.015))
	_aura_gauge = clampf(_aura_gauge + delta * 8.0 * (1.0 + aura_bonus) * gauge_mult, 0.0, 100.0)
	aura_bar.value = _aura_gauge
	aura_label.text = "AURA %.0f%%%s" % [_aura_gauge, " (x%.0f)" % gauge_mult if gauge_mult > 1.05 else ""]

	var unlocked: int = SaveManager.get_unlocked_move_slot_count()
	var equipped: Array[String] = SaveManager.get_equipped_moves()
	for i in range(mini(3, _slot_buttons.size())):
		if i >= unlocked:
			continue
		if _slot_cooldowns[i] > 0.0:
			_slot_cooldowns[i] = maxf(_slot_cooldowns[i] - delta * gauge_mult, 0.0)
		var move_data: Dictionary = ConfigManager.get_combat_move_data(equipped[i])
		var btn: Button = _slot_buttons[i]
		if _slot_cooldowns[i] <= 0.0:
			btn.text = "%s\nLv.%d พร้อม!" % [str(move_data.get("name", equipped[i])), SaveManager.get_combat_move_level(equipped[i])]
			btn.disabled = false
		else:
			btn.text = "%s\nCD %.1fs" % [str(move_data.get("name", equipped[i])), _slot_cooldowns[i]]
			btn.disabled = true


func tick_auto_cast() -> void:
	var unlocked: int = SaveManager.get_unlocked_move_slot_count()
	var equipped: Array[String] = SaveManager.get_equipped_moves()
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
	_slot_cooldowns[slot_idx] = maxf(float(move_data.get("cd_sec", 4.0)), 1.5)
	_aura_gauge = maxf(_aura_gauge - 20.0, 0.0)
	move_triggered.emit(move_data, lv)
	return {"ok": true, "move": move_data, "level": lv}


func reset_all_cooldowns() -> void:
	for i in range(_slot_cooldowns.size()):
		_slot_cooldowns[i] = 0.0
	_aura_gauge = 100.0
	if aura_bar != null:
		aura_bar.value = _aura_gauge
	refresh_slots()


func refresh_slots() -> void:
	for ch in slots_row.get_children():
		ch.queue_free()
	_slot_buttons.clear()

	var unlocked: int = SaveManager.get_unlocked_move_slot_count()
	var unlock_tiers: Array[int] = ConfigManager.get_combat_move_slot_unlock_tiers()
	var equipped: Array[String] = SaveManager.get_equipped_moves()
	for i in range(3):
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 54)
		btn.add_theme_font_size_override("font_size", 14)
		if i < unlocked:
			var mid: String = equipped[i]
			var md: Dictionary = ConfigManager.get_combat_move_data(mid)
			btn.text = "%s\nLv.%d พร้อม!" % [str(md.get("name", mid)), SaveManager.get_combat_move_level(mid)]
			var m_tex: Texture2D = _load_move_icon(md)
			if m_tex != null:
				btn.icon = m_tex
				btn.expand_icon = true
				btn.add_theme_constant_override("icon_max_width", 28)
			_style_btn(btn, COLOR_CRIMSON, COLOR_GOLD)
			btn.pressed.connect(func() -> void: trigger_slot(i))
		else:
			var req_t: int = unlock_tiers[i] if i < unlock_tiers.size() else (i + 1)
			var req_lv_txt: String = "Lv.10" if req_t == 2 else ("Lv.25" if req_t == 3 else "")
			btn.text = "[ล็อก] ช่อง %d\nปลดขั้น %d / %s" % [i + 1, req_t, req_lv_txt]
			btn.disabled = true
			_style_btn(btn, COLOR_MUTED, COLOR_DARK)
		slots_row.add_child(btn)
		_slot_buttons.append(btn)

	if upgrade_panel.visible:
		_refresh_upgrade_list()


func _refresh_upgrade_list() -> void:
	for ch in upgrade_list.get_children():
		ch.queue_free()

	for m in ConfigManager.get_combat_moves():
		var mid: String = str(m.get("id", ""))
		var lv: int = SaveManager.get_combat_move_level(mid)
		var cost: int = SaveManager.get_combat_move_upgrade_cost(mid)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		upgrade_list.add_child(row)

		var m_tex: Texture2D = _load_move_icon(m)
		if m_tex != null:
			var icon_rect := TextureRect.new()
			icon_rect.texture = m_tex
			icon_rect.custom_minimum_size = Vector2(40, 40)
			icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(icon_rect)

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", COLOR_DARK)
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.text = "%s Lv.%d — %s" % [str(m.get("name", mid)), lv, str(m.get("desc", ""))]
		row.add_child(lbl)

		var btn_up := Button.new()
		btn_up.custom_minimum_size = Vector2(118, 48)
		btn_up.add_theme_font_size_override("font_size", 15)
		btn_up.text = "อัป (%d$)" % cost
		_style_btn(btn_up, COLOR_GOLD, COLOR_CRIMSON)
		btn_up.pressed.connect(func() -> void:
			NetworkService.upgrade_combat_move(mid)
			_refresh_upgrade_list()
		)
		row.add_child(btn_up)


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
	box.content_margin_left = 8
	box.content_margin_right = 8
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	return box


func _style_btn(btn: Button, bg: Color, border: Color) -> void:
	btn.add_theme_stylebox_override("normal", _make_box(bg, border, 8, 2))
	btn.add_theme_stylebox_override("hover", _make_box(bg.lightened(0.12), border, 8, 2))
	btn.add_theme_stylebox_override("pressed", _make_box(bg.darkened(0.12), border, 8, 2))
	btn.add_theme_stylebox_override("disabled", _make_box(COLOR_MUTED, COLOR_DARK, 8, 1))
	btn.add_theme_color_override("font_color", COLOR_CREAM)
