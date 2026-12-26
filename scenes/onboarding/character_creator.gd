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
	_setup_patch_c_gacha_onboarding()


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
		btn.add_theme_font_size_override("font_size", 12)
		var slot_icon: Texture2D = _load_optional_texture("res://assets/parts/%s_icon.webp" % slot_id)
		if slot_icon != null:
			btn.icon = slot_icon
			btn.expand_icon = true
			btn.add_theme_constant_override("icon_max_width", 20)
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
		"base_face_id": _selected_base_face_id,
		"base_hair_id": _selected_base_hair_id,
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
	SaveManager.set_appearance_bases(_selected_base_face_id, _selected_base_hair_id)
	var selected_parts: Dictionary = _gacha_rolled_parts.duplicate(true) if not _gacha_rolled_parts.is_empty() else get_selected_parts_dictionary()
	SaveManager.complete_onboarding(_selected_gender, name_line_edit.text, selected_province, selected_parts)
	SaveManager.set_appearance_bases(_selected_base_face_id, _selected_base_hair_id)
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_bgm"):
		am.call("play_bgm", "bgm_soi")
	onboarding_finished.emit()


# --- Patch C: 10 Face Bases / 20 Hair Bases -> Gacha Spawn -> Summary & Share ---

var _selected_base_face_id: String = "face_base_01"
var _selected_base_hair_id: String = "hair_base_01"
var _gacha_rolled_parts: Dictionary = {}
var _gacha_overlay: ColorRect = null
var _gacha_cards_box: VBoxContainer = null
var _gacha_summary_label: Label = null
var _btn_gacha_start: Button = null
var _btn_share_fb: Button = null
var _btn_share_tg: Button = null
var _btn_gacha_enter: Button = null
var _face_base_option: OptionButton = null
var _hair_base_option: OptionButton = null


func _setup_patch_c_gacha_onboarding() -> void:
	var parent_vbox: Node = identity_panel.get_parent()
	if parent_vbox == null:
		return

	# Step 1: Appearance-only selectors (10 face bases, 20 hair bases)
	var app_card := PanelContainer.new()
	app_card.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM_CARD, COLOR_GOLD, 10, 2))
	parent_vbox.add_child(app_card)
	parent_vbox.move_child(app_card, identity_panel.get_index() + 1)

	var margin := MarginContainer.new()
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		margin.add_theme_constant_override(side, 10)
	app_card.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	margin.add_child(vbox)

	var app_title := Label.new()
	app_title.text = "โครงหน้า (10 แบบ) & ทรงผม (20 แบบ) — ไม่มีผลต่อ Stat"
	app_title.add_theme_font_size_override("font_size", 12)
	app_title.add_theme_color_override("font_color", COLOR_CRIMSON)
	vbox.add_child(app_title)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	vbox.add_child(row)

	_face_base_option = OptionButton.new()
	_face_base_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_face_base_option.fit_to_longest_item = false
	_face_base_option.clip_text = true
	_face_base_option.add_theme_constant_override("icon_max_width", 26)
	for fb in ConfigManager.get_face_bases():
		var fid: String = str(fb.get("id", ""))
		_face_base_option.add_item(str(fb.get("name", fid)))
		var f_idx: int = _face_base_option.item_count - 1
		_face_base_option.set_item_metadata(f_idx, fid)
		var f_tex: Texture2D = _load_optional_texture("res://assets/appearance/%s.webp" % fid)
		if f_tex != null:
			_face_base_option.set_item_icon(f_idx, f_tex)
	_face_base_option.item_selected.connect(func(idx: int) -> void:
		_selected_base_face_id = str(_face_base_option.get_item_metadata(idx))
		_apply_base_appearance_preview()
	)
	row.add_child(_face_base_option)

	_hair_base_option = OptionButton.new()
	_hair_base_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hair_base_option.fit_to_longest_item = false
	_hair_base_option.clip_text = true
	_hair_base_option.add_theme_constant_override("icon_max_width", 26)
	for hb in ConfigManager.get_hair_bases():
		var hid: String = str(hb.get("id", ""))
		_hair_base_option.add_item(str(hb.get("name", hid)))
		var h_idx: int = _hair_base_option.item_count - 1
		_hair_base_option.set_item_metadata(h_idx, hid)
		var h_tex: Texture2D = _load_optional_texture("res://assets/appearance/%s.webp" % hid)
		if h_tex != null:
			_hair_base_option.set_item_icon(h_idx, h_tex)
	_hair_base_option.item_selected.connect(func(idx: int) -> void:
		_selected_base_hair_id = str(_hair_base_option.get_item_metadata(idx))
		_apply_base_appearance_preview()
	)
	row.add_child(_hair_base_option)

	# Button to open Step 2 Gacha Spawn Roll
	_btn_gacha_start = Button.new()
	_btn_gacha_start.custom_minimum_size = Vector2(0, 40)
	_btn_gacha_start.text = "สุ่มดวงเกิดนักเลง! (การันตี 1 เกรด A)"
	_style_button(_btn_gacha_start, COLOR_GOLD, COLOR_CRIMSON, COLOR_CREAM)
	_btn_gacha_start.pressed.connect(trigger_spawn_gacha_animation)
	vbox.add_child(_btn_gacha_start)

	_build_gacha_overlay()
	_apply_base_appearance_preview()


func _load_optional_texture(path: String) -> Texture2D:
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


func _apply_base_appearance_preview() -> void:
	SaveManager.set_appearance_bases(_selected_base_face_id, _selected_base_hair_id)
	if kunio_avatar != null and kunio_avatar.has_method("set_base_appearance"):
		kunio_avatar.call("set_base_appearance", _selected_base_face_id, _selected_base_hair_id)


func _build_gacha_overlay() -> void:
	_gacha_overlay = ColorRect.new()
	_gacha_overlay.visible = false
	_gacha_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gacha_overlay.color = Color(0.06, 0.04, 0.02, 0.88)
	add_child(_gacha_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gacha_overlay.add_child(center)

	var modal := PanelContainer.new()
	modal.custom_minimum_size = Vector2(460, 480)
	modal.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM, COLOR_GOLD, 12, 3))
	center.add_child(modal)

	var margin := MarginContainer.new()
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		margin.add_theme_constant_override(side, 16)
	modal.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)

	var title := Label.new()
	title.text = "ดวงเกิดนักเลง 2499! (5 ส่วน — ล็อกรอยสักไว้ขั้น 2)"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 17)
	title.add_theme_color_override("font_color", COLOR_CRIMSON)
	vbox.add_child(title)

	_gacha_cards_box = VBoxContainer.new()
	_gacha_cards_box.add_theme_constant_override("separation", 6)
	vbox.add_child(_gacha_cards_box)

	_gacha_summary_label = Label.new()
	_gacha_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_gacha_summary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gacha_summary_label.add_theme_font_size_override("font_size", 13)
	_gacha_summary_label.add_theme_color_override("font_color", COLOR_DARK)
	vbox.add_child(_gacha_summary_label)

	var share_row := HBoxContainer.new()
	share_row.add_theme_constant_override("separation", 8)
	vbox.add_child(share_row)

	_btn_share_fb = Button.new()
	_btn_share_fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_share_fb.text = "แชร์ดวงเกิด (FB)"
	_style_button(_btn_share_fb, Color("#1877f2"), COLOR_GOLD, COLOR_CREAM)
	_btn_share_fb.pressed.connect(func() -> void:
		var sm: Node = get_node_or_null("/root/ShareManager")
		if sm != null:
			sm.call("share_to_facebook", "ฉันสุ่มดวงเกิด 2499 อันธพาลครองเมือง ได้เกรด A!", "gacha_spawn")
	)
	share_row.add_child(_btn_share_fb)

	_btn_share_tg = Button.new()
	_btn_share_tg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_share_tg.text = "แชร์ดวงเกิด (TG)"
	_style_button(_btn_share_tg, Color("#0284c7"), COLOR_GOLD, COLOR_CREAM)
	_btn_share_tg.pressed.connect(func() -> void:
		var sm: Node = get_node_or_null("/root/ShareManager")
		if sm != null:
			sm.call("share_to_telegram", "ฉันสุ่มดวงเกิด 2499 อันธพาลครองเมือง ได้เกรด A!", "gacha_spawn")
	)
	share_row.add_child(_btn_share_tg)

	_btn_gacha_enter = Button.new()
	_btn_gacha_enter.custom_minimum_size = Vector2(0, 44)
	_btn_gacha_enter.text = "เข้าซอยลุยเลย!"
	_style_button(_btn_gacha_enter, COLOR_CRIMSON, COLOR_GOLD, COLOR_CREAM)
	_btn_gacha_enter.pressed.connect(func() -> void:
		_gacha_overlay.visible = false
		_on_confirm_start_pressed()
	)
	vbox.add_child(_btn_gacha_enter)


func trigger_spawn_gacha_animation() -> Dictionary:
	SaveManager.set_appearance_bases(_selected_base_face_id, _selected_base_hair_id)
	var result: Dictionary = SaveManager.roll_spawn_gacha_parts(_selected_gender)
	_gacha_rolled_parts = (result.get("parts", {}) as Dictionary).duplicate(true)

	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null:
		if am.has_method("play_bgm"):
			am.call("play_bgm", "bgm_gacha")
		if am.has_method("play_sfx"):
			am.call("play_sfx", "gacha_tick")
			am.call("play_sfx", "gacha_ssr")

	if kunio_avatar != null and kunio_avatar.has_method("play_shock"):
		kunio_avatar.call("play_shock")

	if _gacha_overlay != null and _gacha_cards_box != null:
		_gacha_overlay.visible = true
		for ch in _gacha_cards_box.get_children():
			ch.queue_free()

		var delay_idx: int = 0
		for entry_var in result.get("order", []):
			var entry: Dictionary = entry_var
			var slot_id: String = str(entry.get("slot_id", ""))
			var part: Dictionary = entry.get("part", {})
			var rarity: String = str(part.get("rarity", "C"))
			var card := PanelContainer.new()
			var border_col: Color = Color("#3b82f6") if rarity == "A" else ConfigManager.get_rarity_color(rarity)
			var bg_col: Color = Color("#eff6ff") if rarity == "A" else COLOR_CREAM_CARD
			card.add_theme_stylebox_override("panel", _make_box(bg_col, border_col, 8, 2))
			card.modulate.a = 0.0
			var lbl := Label.new()
			lbl.text = "%s [%s] %s (+%.0f%% %s)%s" % [
				""if rarity == "A"else "•",
				rarity,
				str(SLOT_LABELS.get(slot_id, slot_id)),
				float(part.get("bonus_pct", 0.0)),
				ConfigManager.get_body_part_stat_key(slot_id),
				" — การันตีเกรด A!" if rarity == "A" else "",
			]
			lbl.add_theme_font_size_override("font_size", 14)
			lbl.add_theme_color_override("font_color", Color("#1d4ed8") if rarity == "A" else COLOR_DARK)
			card.add_child(lbl)
			_gacha_cards_box.add_child(card)
			var tw: Tween = create_tween()
			tw.tween_interval(float(delay_idx) * 0.14)
			tw.tween_property(card, "modulate:a", 1.0, 0.25)
			delay_idx += 1

		var lock_lbl := Label.new()
		lock_lbl.text = "[ล็อก] รอยสัก (AURA): ล็อกไว้ — ปลดล็อกตอนเลื่อนขั้น 2"
		lock_lbl.add_theme_font_size_override("font_size", 12)
		lock_lbl.add_theme_color_override("font_color", COLOR_MUTED)
		_gacha_cards_box.add_child(lock_lbl)

		_gacha_summary_label.text = "โครงหน้า: %s | ทรงผม: %s (ไม่ถูกเขียนทับ!)" % [
			_selected_base_face_id,
			_selected_base_hair_id,
		]

	# Patch F: Trigger Universal Reveal Theater for Gacha Birth roll
	var best_rarity: String = "A"
	var order_arr: Array = result.get("order", [])
	var rank_map: Dictionary = {"C": 0, "B": 1, "A": 2, "S": 3, "LEGEND": 4, "MYTHIC": 5}
	var detail_lines: PackedStringArray = PackedStringArray()
	for entry_var in order_arr:
		if entry_var is Dictionary:
			var e_dict: Dictionary = entry_var as Dictionary
			var sid: String = str(e_dict.get("slot_id", ""))
			var p: Dictionary = e_dict.get("part", {}) as Dictionary
			var pr: String = str(p.get("rarity", "C")).to_upper()
			if int(rank_map.get(pr, 0)) > int(rank_map.get(best_rarity, 0)):
				best_rarity = pr
			detail_lines.append("[%s] %s (+%.0f%%)" % [pr, str(SLOT_LABELS.get(sid, sid)), float(p.get("bonus_pct", 0.0))])
	var vfx: Node = get_node_or_null("/root/VfxManager")
	if vfx != null and vfx.has_method("open_reveal_cutscene"):
		vfx.call("open_reveal_cutscene", {
			"source": "gacha_birth",
			"rarity": best_rarity,
			"title": "ดวงเกิดนักเลง 2499!",
			"detail": " | ".join(detail_lines),
		})

	return result

