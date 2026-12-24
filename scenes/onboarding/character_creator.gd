extends Control

## Onboarding Character Creator (540x960 portrait, Retro 2499 theme).
## Opens automatically when SaveManager.state["onboarding_completed"] == false
## or when pressing Reset Save in Debug Bar.
## Iron rule: Only the 5 starter body slots (hair, face, arm, hand, leg) in Grade C.
## Tattoo is strictly excluded and remains null until unlocked & rolled later.

signal onboarding_finished

const COLOR_CRIMSON := Color("#8b1e24")
const COLOR_GOLD := Color("#b45309")
const COLOR_CREAM := Color("#faf6ef")
const COLOR_CREAM_CARD := Color("#f3ead8")
const COLOR_DARK := Color("#1f2937")
const COLOR_MUTED := Color("#6b7280")

const SLOT_LABELS: Dictionary = {
	"hair": "ทรงผม",
	"face": "ใบหน้า",
	"arm": "แขน",
	"hand": "มือ",
	"leg": "ขา",
}

@onready var bg_rect: ColorRect = %BgRect
@onready var header_panel: PanelContainer = %HeaderPanel
@onready var title_label: Label = %TitleLabel
@onready var subtitle_label: Label = %SubtitleLabel

@onready var preview_panel: Panel = %PreviewPanel
@onready var kunio_avatar: Node2D = %KunioAvatar
@onready var preview_badge_label: Label = %PreviewBadgeLabel

@onready var identity_panel: PanelContainer = %IdentityPanel
@onready var gender_label: Label = %GenderLabel
@onready var btn_gender_male: Button = %BtnGenderMale
@onready var btn_gender_female: Button = %BtnGenderFemale
@onready var btn_gender_queen: Button = %BtnGenderQueen
@onready var btn_gender_tomdee: Button = %BtnGenderTomdee
@onready var name_label: Label = %NameLabel
@onready var name_line_edit: LineEdit = %NameLineEdit
@onready var province_label: Label = %ProvinceLabel
@onready var province_option: OptionButton = %ProvinceOption

@onready var parts_panel: PanelContainer = %PartsPanel
@onready var parts_title_label: Label = %PartsTitleLabel
@onready var btn_randomize: Button = %BtnRandomize
@onready var slot_tabs_hbox: HBoxContainer = %SlotTabsHBox
@onready var btn_prev_part: Button = %BtnPrevPart
@onready var part_name_label: Label = %PartNameLabel
@onready var part_bonus_label: Label = %PartBonusLabel
@onready var btn_next_part: Button = %BtnNextPart
@onready var bonus_summary_label: Label = %BonusSummaryLabel

@onready var btn_confirm_start: Button = %BtnConfirmStart

var _starter_slots: Array[String] = []
var _slot_tab_buttons: Dictionary = {}
var _selected_gender: String = "male"
var _active_slot_id: String = "hair"
var _selected_indices: Dictionary = {}
var _user_edited_name: bool = false


func _ready() -> void:
	_starter_slots = ConfigManager.get_starter_body_slot_ids()
	if not _starter_slots.is_empty():
		_active_slot_id = _starter_slots[0]

	_apply_retro_theme()
	_populate_provinces()
	_build_slot_tabs()
	_connect_signals()
	_select_gender("male", true)


func _apply_retro_theme() -> void:
	bg_rect.color = COLOR_CREAM
	header_panel.add_theme_stylebox_override("panel", _make_box(COLOR_CRIMSON, COLOR_GOLD, 10, 2))
	title_label.add_theme_color_override("font_color", COLOR_CREAM)
	subtitle_label.add_theme_color_override("font_color", COLOR_CREAM_CARD)

	preview_panel.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM_CARD, COLOR_GOLD, 12, 2))
	preview_badge_label.add_theme_color_override("font_color", COLOR_DARK)

	identity_panel.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM_CARD, COLOR_GOLD, 10, 2))
	gender_label.add_theme_color_override("font_color", COLOR_DARK)
	name_label.add_theme_color_override("font_color", COLOR_DARK)
	province_label.add_theme_color_override("font_color", COLOR_DARK)

	parts_panel.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM_CARD, COLOR_GOLD, 10, 2))
	parts_title_label.add_theme_color_override("font_color", COLOR_CRIMSON)
	part_name_label.add_theme_color_override("font_color", COLOR_DARK)
	part_bonus_label.add_theme_color_override("font_color", COLOR_GOLD)
	bonus_summary_label.add_theme_color_override("font_color", COLOR_DARK)

	_style_button(btn_randomize, COLOR_GOLD, COLOR_DARK, COLOR_CREAM)
	_style_button(btn_prev_part, COLOR_DARK, COLOR_GOLD, COLOR_CREAM)
	_style_button(btn_next_part, COLOR_DARK, COLOR_GOLD, COLOR_CREAM)
	_style_button(btn_confirm_start, COLOR_CRIMSON, COLOR_GOLD, COLOR_CREAM)


func _make_box(bg: Color, border: Color, radius: int, border_w: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_corner_radius_all(radius)
	box.set_border_width_all(border_w)
	return box


func _style_button(btn: Button, bg: Color, border: Color, text_col: Color) -> void:
	btn.add_theme_stylebox_override("normal", _make_box(bg, border, 8, 1))
	btn.add_theme_stylebox_override("hover", _make_box(bg.lightened(0.12), border, 8, 1))
	btn.add_theme_stylebox_override("pressed", _make_box(bg.darkened(0.12), border, 8, 1))
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)


func _populate_provinces() -> void:
	province_option.clear()
	var provinces: Array[String] = ConfigManager.get_provinces()
	for prov in provinces:
		province_option.add_item(prov)
	if province_option.item_count > 0:
		province_option.select(0)


func _build_slot_tabs() -> void:
	for child in slot_tabs_hbox.get_children():
		child.queue_free()
	_slot_tab_buttons.clear()

	for slot_id in _starter_slots:
		# Extra guard: never render tattoo tab
		if slot_id == "tattoo":
			continue
		var btn := Button.new()
		btn.text = str(SLOT_LABELS.get(slot_id, slot_id))
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 34)
		btn.add_theme_font_size_override("font_size", 13)
		btn.pressed.connect(_select_slot_tab.bind(slot_id))
		slot_tabs_hbox.add_child(btn)
		_slot_tab_buttons[slot_id] = btn


func _connect_signals() -> void:
	btn_gender_male.pressed.connect(_on_gender_button_pressed.bind("male"))
	btn_gender_female.pressed.connect(_on_gender_button_pressed.bind("female"))
	btn_gender_queen.pressed.connect(_on_gender_button_pressed.bind("queen"))
	btn_gender_tomdee.pressed.connect(_on_gender_button_pressed.bind("tomdee"))
	name_line_edit.text_changed.connect(_on_name_text_changed)
	btn_randomize.pressed.connect(_on_randomize_pressed)
	btn_prev_part.pressed.connect(_on_step_part.bind(-1))
	btn_next_part.pressed.connect(_on_step_part.bind(1))
	btn_confirm_start.pressed.connect(_on_confirm_start_pressed)


func _on_gender_button_pressed(gender: String) -> void:
	_select_gender(gender, false)


func _on_name_text_changed(_new_text: String) -> void:
	_user_edited_name = true


func _select_gender(gender: String, force_default_name: bool) -> void:
	var valid_genders: Array[String] = ConfigManager.get_genders()
	var clean_gender: String = gender.strip_edges().to_lower()
	if not valid_genders.has(clean_gender):
		clean_gender = "male"
	_selected_gender = clean_gender

	var gender_btns: Dictionary = {
		"male": btn_gender_male,
		"female": btn_gender_female,
		"queen": btn_gender_queen,
		"tomdee": btn_gender_tomdee,
	}
	for g_key in gender_btns.keys():
		var b: Button = gender_btns[g_key]
		var g_info: Dictionary = ConfigManager.get_gender_data(str(g_key))
		b.text = str(g_info.get("name", g_key))
		var is_sel: bool = (str(g_key) == clean_gender)
		_style_button(
			b,
			COLOR_CRIMSON if is_sel else COLOR_DARK,
			COLOR_GOLD if is_sel else COLOR_MUTED,
			COLOR_CREAM
		)

	var preset: Dictionary = ConfigManager.get_starter_preset(clean_gender)
	if force_default_name or not _user_edited_name or name_line_edit.text.strip_edges().is_empty():
		name_line_edit.text = str(preset.get("default_name", "ไอ้หนุ่มซอย 1"))

	var default_parts: Dictionary = preset.get("default_parts", {})
	for slot_id in _starter_slots:
		var pool: Array[Dictionary] = ConfigManager.get_starter_grade_c_parts(slot_id, clean_gender)
		if pool.is_empty():
			_selected_indices[slot_id] = 0
			continue
		var cur_idx: int = int(_selected_indices.get(slot_id, -1))
		if slot_id == "hair" or slot_id == "face" or cur_idx < 0 or cur_idx >= pool.size():
			var def_id: String = str(default_parts.get(slot_id, ""))
			var matched_idx: int = 0
			for i in range(pool.size()):
				if str(pool[i].get("id", "")) == def_id:
					matched_idx = i
					break
			_selected_indices[slot_id] = matched_idx

	_select_slot_tab(_active_slot_id)
	_refresh_preview_and_summary()


func _select_slot_tab(slot_id: String) -> void:
	if not _starter_slots.has(slot_id):
		return
	_active_slot_id = slot_id
	for key in _slot_tab_buttons.keys():
		var btn: Button = _slot_tab_buttons[key]
		if str(key) == _active_slot_id:
			_style_button(btn, COLOR_CRIMSON, COLOR_GOLD, COLOR_CREAM)
		else:
			_style_button(btn, COLOR_DARK, COLOR_MUTED, COLOR_CREAM_CARD)
	_refresh_active_slot_display()


func _on_step_part(delta: int) -> void:
	var pool: Array[Dictionary] = ConfigManager.get_starter_grade_c_parts(_active_slot_id, _selected_gender)
	if pool.is_empty():
		return
	var cur_idx: int = int(_selected_indices.get(_active_slot_id, 0))
	var next_idx: int = (cur_idx + delta + pool.size()) % pool.size()
	_selected_indices[_active_slot_id] = next_idx
	_refresh_active_slot_display()
	_refresh_preview_and_summary()


func _on_randomize_pressed() -> void:
	for slot_id in _starter_slots:
		var pool: Array[Dictionary] = ConfigManager.get_starter_grade_c_parts(slot_id, _selected_gender)
		if not pool.is_empty():
			_selected_indices[slot_id] = randi() % pool.size()
	if province_option.item_count > 0:
		province_option.select(randi() % province_option.item_count)
	_refresh_active_slot_display()
	_refresh_preview_and_summary()


func get_selected_parts_dictionary() -> Dictionary:
	var selected: Dictionary = {}
	for slot_id in _starter_slots:
		if slot_id == "tattoo":
			continue
		var pool: Array[Dictionary] = ConfigManager.get_starter_grade_c_parts(slot_id, _selected_gender)
		if pool.is_empty():
			continue
		var idx: int = clampi(int(_selected_indices.get(slot_id, 0)), 0, pool.size() - 1)
		selected[slot_id] = pool[idx].duplicate(true)
	return selected


func _refresh_active_slot_display() -> void:
	var pool: Array[Dictionary] = ConfigManager.get_starter_grade_c_parts(_active_slot_id, _selected_gender)
	if pool.is_empty():
		part_name_label.text = "-"
		part_bonus_label.text = "[เกรด C]"
		return
	var idx: int = clampi(int(_selected_indices.get(_active_slot_id, 0)), 0, pool.size() - 1)
	var part: Dictionary = pool[idx]
	var stat_key: String = ConfigManager.get_body_part_stat_key(_active_slot_id)
	var bonus_pct: float = float(part.get("bonus_pct", 3.0))
	part_name_label.text = "%s (%d/%d)" % [str(part.get("name", "")), idx + 1, pool.size()]
	part_bonus_label.text = "[เกรด C] โบนัส %s +%.0f%%" % [stat_key, bonus_pct]


func _refresh_preview_and_summary() -> void:
	var selected_parts: Dictionary = get_selected_parts_dictionary()
	var preview_body_parts: Dictionary = selected_parts.duplicate(true)
	preview_body_parts["tattoo"] = null

	var preview_state: Dictionary = {
		"gender": _selected_gender,
		"tier": 1,
		"body_parts": preview_body_parts,
		"equipment": {},
		"custom_face_enabled": false,
	}
	if kunio_avatar != null and kunio_avatar.has_method("apply_from_state"):
		kunio_avatar.call("apply_from_state", preview_state)

	var preset: Dictionary = ConfigManager.get_starter_preset(_selected_gender)
	var gender_text: String = str(preset.get("label", "หญิง" if _selected_gender == "female" else "ชาย"))
	var outfit_text: String = str(preset.get("outfit_name", ""))
	preview_badge_label.text = "เพศ: %s • ชุดตั้งต้น: %s" % [gender_text, outfit_text]

	var pwr: float = float((selected_parts.get("arm", {}) as Dictionary).get("bonus_pct", 0.0))
	var dex: float = float((selected_parts.get("hand", {}) as Dictionary).get("bonus_pct", 0.0))
	var agi: float = float((selected_parts.get("leg", {}) as Dictionary).get("bonus_pct", 0.0))
	var cha: float = float((selected_parts.get("face", {}) as Dictionary).get("bonus_pct", 0.0))
	var lck: float = float((selected_parts.get("hair", {}) as Dictionary).get("bonus_pct", 0.0))
	bonus_summary_label.text = "โบนัสรวมเกรด C: PWR +%.0f%% | DEX +%.0f%% | AGI +%.0f%% | CHA +%.0f%% | LCK +%.0f%%\n* รอยสัก (AURA) เริ่มต้นเป็นว่าง — ปลดล็อกและสุ่มได้ตอนเลื่อนขั้น" % [
		pwr, dex, agi, cha, lck,
	]


func _on_confirm_start_pressed() -> void:
	var selected_province: String = "พระนคร"
	if province_option.item_count > 0 and province_option.selected >= 0:
		selected_province = province_option.get_item_text(province_option.selected)
	var selected_parts: Dictionary = get_selected_parts_dictionary()
	SaveManager.complete_onboarding(_selected_gender, name_line_edit.text, selected_province, selected_parts)
	onboarding_finished.emit()
