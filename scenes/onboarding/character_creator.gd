extends Control

## Onboarding Character Creator (540x960 portrait, Retro 2499 theme).
## Streamlined flow: Gender (4), Name, Province, Base Face (10), Base Hair (20),
## and big Birth Gacha button with animated 5-part icon card reveal (integer stats, no '%').

signal onboarding_finished

const COLOR_CRIMSON := Color("#8b1e24")
const COLOR_GOLD := Color("#b45309")
const COLOR_GOLD_BRIGHT := Color("#f59e0b")
const COLOR_CREAM := Color("#faf6ef")
const COLOR_CREAM_CARD := Color("#f3ead8")
const COLOR_DARK := Color("#1f2937")
const COLOR_MUTED := Color("#6b7280")

const SLOT_LABELS: Dictionary = {
	"hair": "ทรงผม",
	"face": "ใบหน้า",
	"arm": "แขน / หมัด",
	"hand": "มือ / นิ้ว",
	"leg": "ขา / ท่ายืน",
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

@onready var appearance_panel: PanelContainer = %AppearancePanel
@onready var appearance_title_label: Label = %AppearanceTitleLabel
@onready var appearance_row: HBoxContainer = %AppearanceRow
@onready var btn_gacha_start: Button = %BtnGachaStart

var _starter_slots: Array[String] = []
var _selected_gender: String = "male"
var _active_slot_id: String = "hair"
var _selected_indices: Dictionary = {}
var _user_edited_name: bool = false

var _selected_base_face_id: String = "face_base_01"
var _selected_base_hair_id: String = "hair_base_01"
var _gacha_rolled_parts: Dictionary = {}
var _gacha_overlay: ColorRect = null
var _gacha_modal: PanelContainer = null
var _gacha_cards_box: VBoxContainer = null
var _gacha_summary_label: Label = null
var _btn_share_fb: Button = null
var _btn_share_tg: Button = null
var _btn_gacha_enter: Button = null
var _face_base_option: OptionButton = null
var _hair_base_option: OptionButton = null


func _ready() -> void:
	_starter_slots = ConfigManager.get_starter_body_slot_ids()
	if not _starter_slots.is_empty():
		_active_slot_id = _starter_slots[0]

	_apply_retro_theme()
	_populate_provinces()
	_setup_appearance_selectors()
	_build_gacha_overlay()
	_connect_signals()
	_select_gender("male", true)
	_apply_base_appearance_preview()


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

	appearance_panel.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM_CARD, COLOR_GOLD, 10, 2))
	appearance_title_label.add_theme_color_override("font_color", COLOR_CRIMSON)

	_style_line_edit(name_line_edit)
	_style_option_button(province_option)
	_style_button(btn_gacha_start, COLOR_CRIMSON, COLOR_GOLD_BRIGHT, COLOR_CREAM)


func _style_line_edit(edit: LineEdit) -> void:
	if edit == null:
		return
	edit.add_theme_stylebox_override("normal", _make_box(Color("#fffdf8"), COLOR_GOLD, 8, 2))
	edit.add_theme_stylebox_override("focus", _make_box(Color("#ffffff"), COLOR_CRIMSON, 8, 2))
	edit.add_theme_color_override("font_color", COLOR_DARK)
	edit.add_theme_color_override("font_placeholder_color", COLOR_MUTED)
	edit.add_theme_color_override("caret_color", COLOR_CRIMSON)


func _style_option_button(opt: OptionButton) -> void:
	if opt == null:
		return
	opt.add_theme_stylebox_override("normal", _make_box(Color("#fffdf8"), COLOR_GOLD, 8, 2))
	opt.add_theme_stylebox_override("hover", _make_box(Color("#fef3c7"), COLOR_GOLD_BRIGHT, 8, 2))
	opt.add_theme_stylebox_override("pressed", _make_box(Color("#fde68a"), COLOR_CRIMSON, 8, 2))
	opt.add_theme_stylebox_override("hover_pressed", _make_box(Color("#fde68a"), COLOR_CRIMSON, 8, 2))
	opt.add_theme_stylebox_override("focus", _make_box(Color("#fffdf8"), COLOR_CRIMSON, 8, 2))
	opt.add_theme_color_override("font_color", COLOR_DARK)
	opt.add_theme_color_override("font_hover_color", COLOR_DARK)
	opt.add_theme_color_override("font_pressed_color", COLOR_CRIMSON)
	opt.add_theme_color_override("font_hover_pressed_color", COLOR_CRIMSON)
	opt.add_theme_color_override("font_focus_color", COLOR_DARK)
	opt.add_theme_color_override("font_disabled_color", COLOR_MUTED)
	var popup: PopupMenu = opt.get_popup()
	if popup != null:
		popup.add_theme_stylebox_override("panel", _make_box(Color("#fffdf8"), COLOR_GOLD, 8, 2))
		popup.add_theme_stylebox_override("hover", _make_box(Color("#fde68a"), COLOR_CRIMSON, 6, 1))
		popup.add_theme_color_override("font_color", COLOR_DARK)
		popup.add_theme_color_override("font_hover_color", COLOR_CRIMSON)
		popup.add_theme_color_override("font_accelerator_color", COLOR_MUTED)


func _make_box(bg: Color, border: Color, radius: int, border_w: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_corner_radius_all(radius)
	box.set_border_width_all(border_w)
	box.content_margin_left = 10
	box.content_margin_right = 10
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	return box


func _style_button(btn: Button, bg: Color, border: Color, text_col: Color) -> void:
	btn.add_theme_stylebox_override("normal", _make_box(bg, border, 10, 2))
	btn.add_theme_stylebox_override("hover", _make_box(bg.lightened(0.12), border, 10, 2))
	btn.add_theme_stylebox_override("pressed", _make_box(bg.darkened(0.12), border, 10, 2))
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


func _setup_appearance_selectors() -> void:
	for ch in appearance_row.get_children():
		ch.queue_free()

	_face_base_option = OptionButton.new()
	_face_base_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_face_base_option.custom_minimum_size = Vector2(0, 48)
	_face_base_option.add_theme_font_size_override("font_size", 15)
	_face_base_option.fit_to_longest_item = false
	_face_base_option.clip_text = true
	_face_base_option.add_theme_constant_override("icon_max_width", 30)
	_style_option_button(_face_base_option)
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
	appearance_row.add_child(_face_base_option)

	_hair_base_option = OptionButton.new()
	_hair_base_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hair_base_option.custom_minimum_size = Vector2(0, 48)
	_hair_base_option.add_theme_font_size_override("font_size", 15)
	_hair_base_option.fit_to_longest_item = false
	_hair_base_option.clip_text = true
	_hair_base_option.add_theme_constant_override("icon_max_width", 30)
	_style_option_button(_hair_base_option)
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
	appearance_row.add_child(_hair_base_option)


func _connect_signals() -> void:
	btn_gender_male.pressed.connect(_on_gender_button_pressed.bind("male"))
	btn_gender_female.pressed.connect(_on_gender_button_pressed.bind("female"))
	btn_gender_queen.pressed.connect(_on_gender_button_pressed.bind("queen"))
	btn_gender_tomdee.pressed.connect(_on_gender_button_pressed.bind("tomdee"))
	name_line_edit.text_changed.connect(_on_name_text_changed)
	btn_gacha_start.pressed.connect(trigger_spawn_gacha_animation)


func _on_gender_button_pressed(gender: String) -> void:
	_select_gender(gender, false)


func _on_name_text_changed(_new_text: String) -> void:
	_user_edited_name = true


const GENDER_DEFAULT_APPEARANCE: Dictionary = {
	"male": {"face": "face_base_01", "hair": "hair_base_01"},
	"female": {"face": "face_base_05", "hair": "hair_base_07"},
	"queen": {"face": "face_base_06", "hair": "hair_base_09"},
	"tomdee": {"face": "face_base_07", "hair": "hair_base_10"},
}


func _select_option_by_metadata(opt: OptionButton, target_id: String) -> void:
	if opt == null:
		return
	for i in range(opt.item_count):
		if str(opt.get_item_metadata(i)) == target_id:
			opt.select(i)
			return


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
			COLOR_GOLD_BRIGHT if is_sel else COLOR_MUTED,
			COLOR_CREAM
		)

	var preset: Dictionary = ConfigManager.get_starter_preset(clean_gender)
	if force_default_name or not _user_edited_name or name_line_edit.text.strip_edges().is_empty():
		name_line_edit.text = str(preset.get("default_name", "ไอ้หนุ่มซอย 1"))

	# Apply distinct gender-matched default face & hairstyle and sync both dropdowns
	var g_app: Dictionary = GENDER_DEFAULT_APPEARANCE.get(clean_gender, GENDER_DEFAULT_APPEARANCE["male"]) as Dictionary
	_selected_base_face_id = str(g_app.get("face", "face_base_01"))
	_selected_base_hair_id = str(g_app.get("hair", "hair_base_01"))
	_select_option_by_metadata(_face_base_option, _selected_base_face_id)
	_select_option_by_metadata(_hair_base_option, _selected_base_hair_id)

	var default_parts: Dictionary = preset.get("default_parts", {})
	for slot_id in _starter_slots:
		var pool: Array[Dictionary] = ConfigManager.get_starter_grade_c_parts(slot_id, clean_gender)
		if pool.is_empty():
			_selected_indices[slot_id] = 0
			continue
		var def_id: String = str(default_parts.get(slot_id, ""))
		var matched_idx: int = 0
		for i in range(pool.size()):
			if str(pool[i].get("id", "")) == def_id:
				matched_idx = i
				break
		_selected_indices[slot_id] = matched_idx

	_refresh_preview_and_summary()
	_apply_base_appearance_preview()


# Kept for backwards compatibility with legacy headless tests
func _select_slot_tab(slot_id: String) -> void:
	if _starter_slots.has(slot_id):
		_active_slot_id = slot_id


func _on_step_part(delta: int) -> void:
	var pool: Array[Dictionary] = ConfigManager.get_starter_grade_c_parts(_active_slot_id, _selected_gender)
	if pool.is_empty():
		return
	var cur_idx: int = int(_selected_indices.get(_active_slot_id, 0))
	_selected_indices[_active_slot_id] = (cur_idx + delta + pool.size()) % pool.size()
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
	var g_info: Dictionary = ConfigManager.get_gender_data(_selected_gender)
	var gender_text: String = str(g_info.get("name", preset.get("label", _selected_gender)))
	var outfit_text: String = str(preset.get("outfit_name", ""))
	preview_badge_label.text = "เพศ: %s • %s" % [gender_text, outfit_text]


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


func _load_optional_texture(path: String) -> Texture2D:
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


func _apply_base_appearance_preview() -> void:
	SaveManager.set_appearance_bases(_selected_base_face_id, _selected_base_hair_id)
	if kunio_avatar != null and kunio_avatar.has_method("set_base_appearance"):
		kunio_avatar.call("set_base_appearance", _selected_base_face_id, _selected_base_hair_id)


func _set_creator_form_interactive(enabled: bool) -> void:
	var fmode: Control.FocusMode = Control.FOCUS_ALL if enabled else Control.FOCUS_NONE
	for ctrl in [
		name_line_edit, province_option, _face_base_option, _hair_base_option,
		btn_gacha_start, btn_gender_male, btn_gender_female, btn_gender_queen, btn_gender_tomdee,
	]:
		if ctrl != null and is_instance_valid(ctrl):
			ctrl.focus_mode = fmode
			if ctrl is BaseButton:
				(ctrl as BaseButton).disabled = not enabled
			elif ctrl is LineEdit:
				(ctrl as LineEdit).editable = enabled


func _build_gacha_overlay() -> void:
	_gacha_overlay = ColorRect.new()
	_gacha_overlay.visible = false
	_gacha_overlay.z_index = 80
	_gacha_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_gacha_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gacha_overlay.color = Color(0.06, 0.04, 0.02, 0.88)
	add_child(_gacha_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gacha_overlay.add_child(center)

	# Compact content-fit modal height (no blank bottom gap!)
	_gacha_modal = PanelContainer.new()
	_gacha_modal.custom_minimum_size = Vector2(468, 0)
	_gacha_modal.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM, COLOR_GOLD_BRIGHT, 14, 3))
	center.add_child(_gacha_modal)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	_gacha_modal.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)

	var title := Label.new()
	title.text = "ดวงเกิดนักเลง 2499! (การันตี 1 เกรด A)"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", COLOR_CRIMSON)
	vbox.add_child(title)

	_gacha_cards_box = VBoxContainer.new()
	_gacha_cards_box.add_theme_constant_override("separation", 8)
	vbox.add_child(_gacha_cards_box)

	_gacha_summary_label = Label.new()
	_gacha_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_gacha_summary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gacha_summary_label.add_theme_font_size_override("font_size", 13)
	_gacha_summary_label.add_theme_color_override("font_color", COLOR_MUTED)
	vbox.add_child(_gacha_summary_label)

	var share_row := HBoxContainer.new()
	share_row.add_theme_constant_override("separation", 8)
	vbox.add_child(share_row)

	_btn_share_fb = Button.new()
	_btn_share_fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_share_fb.custom_minimum_size = Vector2(0, 48)
	_btn_share_fb.add_theme_font_size_override("font_size", 15)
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
	_btn_share_tg.custom_minimum_size = Vector2(0, 48)
	_btn_share_tg.add_theme_font_size_override("font_size", 15)
	_btn_share_tg.text = "แชร์ดวงเกิด (TG)"
	_style_button(_btn_share_tg, Color("#0284c7"), COLOR_GOLD, COLOR_CREAM)
	_btn_share_tg.pressed.connect(func() -> void:
		var sm: Node = get_node_or_null("/root/ShareManager")
		if sm != null:
			sm.call("share_to_telegram", "ฉันสุ่มดวงเกิด 2499 อันธพาลครองเมือง ได้เกรด A!", "gacha_spawn")
	)
	share_row.add_child(_btn_share_tg)

	_btn_gacha_enter = Button.new()
	_btn_gacha_enter.custom_minimum_size = Vector2(0, 56)
	_btn_gacha_enter.add_theme_font_size_override("font_size", 18)
	_btn_gacha_enter.text = "เข้าซอยลุยเลย!"
	_style_button(_btn_gacha_enter, COLOR_CRIMSON, COLOR_GOLD_BRIGHT, COLOR_CREAM)
	_btn_gacha_enter.pressed.connect(func() -> void:
		_gacha_overlay.visible = false
		if kunio_avatar != null:
			kunio_avatar.visible = true
		_set_creator_form_interactive(true)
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
		if kunio_avatar != null:
			kunio_avatar.visible = false
		_set_creator_form_interactive(false)
		if _btn_gacha_enter != null:
			_btn_gacha_enter.grab_focus()
		for ch in _gacha_cards_box.get_children():
			ch.queue_free()

		var delay_idx: int = 0
		for entry_var in result.get("order", []):
			var entry: Dictionary = entry_var
			var slot_id: String = str(entry.get("slot_id", ""))
			var part: Dictionary = entry.get("part", {})
			var rarity: String = str(part.get("rarity", "C")).to_upper()
			var stat_key: String = ConfigManager.get_body_part_stat_key(slot_id)
			var bonus_int: int = maxi(int(round(float(part.get("bonus_pct", 2.0)))), 1)
			var rarity_col: Color = ConfigManager.get_rarity_color(rarity)

			var card := PanelContainer.new()
			var bg_col: Color = Color("#eff6ff") if rarity == "A" else (Color("#f0fdf4") if rarity == "B" else COLOR_CREAM_CARD)
			card.add_theme_stylebox_override("panel", _make_box(bg_col, rarity_col, 10, 3 if rarity == "A" else 2))
			card.modulate = Color(1.0, 1.0, 1.0, 0.0)
			card.scale = Vector2(0.84, 0.84)
			card.pivot_offset = Vector2(210, 28)

			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			card.add_child(row)

			# Body-part icon in rarity frame
			var icon_frame := PanelContainer.new()
			icon_frame.custom_minimum_size = Vector2(46, 46)
			icon_frame.add_theme_stylebox_override("panel", _make_box(Color("#1f2937"), rarity_col, 8, 2))
			row.add_child(icon_frame)

			var icon_tex: Texture2D = _load_optional_texture("res://assets/parts/%s_icon.webp" % slot_id)
			if icon_tex != null:
				var icon_rect := TextureRect.new()
				icon_rect.texture = icon_tex
				icon_rect.custom_minimum_size = Vector2(36, 36)
				icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				icon_frame.add_child(icon_rect)

			var text_col := VBoxContainer.new()
			text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			text_col.alignment = BoxContainer.ALIGNMENT_CENTER
			row.add_child(text_col)

			var title_lbl := Label.new()
			title_lbl.text = "[เกรด %s] %s%s" % [
				rarity,
				str(SLOT_LABELS.get(slot_id, slot_id)),
				"  [การันตี!]" if rarity == "A" else "",
			]
			title_lbl.add_theme_font_size_override("font_size", 15)
			title_lbl.add_theme_color_override("font_color", Color("#1d4ed8") if rarity == "A" else (Color("#15803d") if rarity == "B" else COLOR_DARK))
			text_col.add_child(title_lbl)

			var stat_lbl := Label.new()
			stat_lbl.text = "+%d %s" % [bonus_int, stat_key]
			stat_lbl.add_theme_font_size_override("font_size", 17)
			stat_lbl.add_theme_color_override("font_color", COLOR_CRIMSON if rarity == "A" else COLOR_GOLD)
			row.add_child(stat_lbl)

			_gacha_cards_box.add_child(card)

			# Staggered bounce + spark flash reveal VFX
			var tw: Tween = create_tween()
			tw.tween_interval(float(delay_idx) * 0.13)
			tw.tween_property(card, "modulate", Color(1.35, 1.35, 1.15, 1.0) if rarity == "A" else Color.WHITE, 0.16)
			tw.parallel().tween_property(card, "scale", Vector2(1.05, 1.05) if rarity == "A" else Vector2(1.02, 1.02), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(card, "modulate", Color.WHITE, 0.14)
			tw.parallel().tween_property(card, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_SINE)
			delay_idx += 1

		# Clean tattoo lock note with real tattoo icon
		var lock_row := HBoxContainer.new()
		lock_row.add_theme_constant_override("separation", 8)
		lock_row.alignment = BoxContainer.ALIGNMENT_CENTER
		var tat_tex: Texture2D = _load_optional_texture("res://assets/parts/tattoo_icon.webp")
		if tat_tex != null:
			var tat_rect := TextureRect.new()
			tat_rect.texture = tat_tex
			tat_rect.custom_minimum_size = Vector2(24, 24)
			tat_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tat_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			lock_row.add_child(tat_rect)
		var lock_lbl := Label.new()
		lock_lbl.text = "รอยสัก (AURA): ล็อกไว้ — ปลดล็อกเมื่อเลื่อนขั้น 2"
		lock_lbl.add_theme_font_size_override("font_size", 13)
		lock_lbl.add_theme_color_override("font_color", COLOR_MUTED)
		lock_row.add_child(lock_lbl)
		_gacha_cards_box.add_child(lock_row)

		_gacha_summary_label.text = "โครงหน้าและทรงผมที่คุณเลือกพร้อมลุยซอยแล้ว!"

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
			var stat_k: String = ConfigManager.get_body_part_stat_key(sid)
			var bonus_i: int = maxi(int(round(float(p.get("bonus_pct", 2.0)))), 1)
			detail_lines.append("[%s] %s (+%d %s)" % [pr, str(SLOT_LABELS.get(sid, sid)), bonus_i, stat_k])
	var vfx: Node = get_node_or_null("/root/VfxManager")
	if vfx != null and vfx.has_method("open_reveal_cutscene"):
		vfx.call("open_reveal_cutscene", {
			"source": "gacha_birth",
			"rarity": best_rarity,
			"title": "ดวงเกิดนักเลง 2499!",
			"detail": " | ".join(detail_lines),
		})

	return result
