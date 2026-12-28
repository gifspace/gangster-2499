extends Control

## Commercial Feature Unlock Celebration Modal (Popup ฉลองปลดล็อกฟีเจอร์ใหม่).
## Triggers when reaching Lv.3 / Lv.5 / Lv.7 / Lv.10 (Tier 2) / Lv.25 (Tier 3),
## displays ornate 9-slice modal with icon + title + description, and a CTA button
## to jump directly to the newly unlocked feature!

signal try_now_requested(target_tab: String, target_subtab: String)
signal modal_closed()

var _card: PanelContainer = null
var _icon_rect: TextureRect = null
var _badge_lbl: Label = null
var _title_lbl: Label = null
var _desc_lbl: Label = null
var _btn_try_now: Button = null
var _btn_later: Button = null
var _queue: Array[Dictionary] = []
var _current_unlock: Dictionary = {}


func _ready() -> void:
	visible = false
	_build_ui()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.name = "UnlockDimBg"
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.05, 0.03, 0.02, 0.80)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_card = PanelContainer.new()
	_card.name = "FeatureUnlockCard"
	_card.custom_minimum_size = Vector2(464, 0)
	UIStyle2499.apply_panel(_card, "modal")
	center.add_child(_card)

	var m := MarginContainer.new()
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		m.add_theme_constant_override(side, 14)
	_card.add_child(m)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	m.add_child(vb)

	# Star header row (WebP gold stars — zero missing glyphs!)
	var hdr_row := HBoxContainer.new()
	hdr_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hdr_row.add_theme_constant_override("separation", 8)
	vb.add_child(hdr_row)

	var star_tex: Texture2D = UIStyle2499.load_tex(UIStyle2499.TEX_ICON_STAR)
	for side_i in range(2):
		if side_i == 1:
			var top_lbl := Label.new()
			top_lbl.text = "ปลดล็อกฟีเจอร์ใหม่!"
			top_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			top_lbl.add_theme_font_size_override("font_size", 24)
			top_lbl.add_theme_color_override("font_color", Color("#8b1e24"))
			top_lbl.add_theme_color_override("font_outline_color", Color(1.0, 0.96, 0.85, 0.9))
			top_lbl.add_theme_constant_override("outline_size", 2)
			hdr_row.add_child(top_lbl)
		if star_tex != null:
			var st := TextureRect.new()
			st.texture = star_tex
			st.custom_minimum_size = Vector2(24, 24)
			st.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			st.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			hdr_row.add_child(st)

	var ic_center := CenterContainer.new()
	vb.add_child(ic_center)

	var ic_frame := PanelContainer.new()
	UIStyle2499.apply_panel(ic_frame, "wood")
	ic_frame.custom_minimum_size = Vector2(108, 108)
	ic_center.add_child(ic_frame)

	var ic_in := CenterContainer.new()
	ic_frame.add_child(ic_in)

	_icon_rect = TextureRect.new()
	_icon_rect.name = "UnlockFeatureIcon"
	_icon_rect.custom_minimum_size = Vector2(82, 82)
	_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic_in.add_child(_icon_rect)

	_badge_lbl = Label.new()
	_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_badge_lbl.add_theme_font_size_override("font_size", 16)
	_badge_lbl.add_theme_color_override("font_color", Color("#b45309"))
	vb.add_child(_badge_lbl)

	_title_lbl = Label.new()
	_title_lbl.name = "UnlockFeatureTitle"
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title_lbl.add_theme_font_size_override("font_size", 21)
	_title_lbl.add_theme_color_override("font_color", Color("#8b1e24"))
	vb.add_child(_title_lbl)

	var desc_panel := PanelContainer.new()
	UIStyle2499.apply_panel(desc_panel, "parchment")
	vb.add_child(desc_panel)

	_desc_lbl = Label.new()
	_desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc_lbl.add_theme_font_size_override("font_size", 16)
	_desc_lbl.add_theme_color_override("font_color", Color("#1c1917"))
	desc_panel.add_child(_desc_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	vb.add_child(btn_row)

	_btn_later = Button.new()
	_btn_later.name = "BtnUnlockLater"
	_btn_later.text = "รับทราบ"
	_btn_later.custom_minimum_size = Vector2(126, 52)
	UIStyle2499.apply_button(_btn_later, "dark_wood", 17)
	_btn_later.pressed.connect(_on_later_pressed)
	btn_row.add_child(_btn_later)

	_btn_try_now = Button.new()
	_btn_try_now.name = "BtnUnlockTryNow"
	_btn_try_now.text = "ไปลองเล่นเลย!"
	_btn_try_now.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_try_now.custom_minimum_size = Vector2(0, 52)
	UIStyle2499.apply_button(_btn_try_now, "gold", 18)
	_btn_try_now.pressed.connect(_on_try_now_pressed)
	btn_row.add_child(_btn_try_now)


func enqueue_unlock(unlock_data: Dictionary) -> void:
	if unlock_data.is_empty():
		return
	_queue.append(unlock_data.duplicate(true))
	if not visible:
		_show_next()


func _show_next() -> void:
	if _queue.is_empty():
		visible = false
		modal_closed.emit()
		return
	_current_unlock = _queue.pop_front() as Dictionary
	var req_lbl: String = str(_current_unlock.get("req_label", ""))
	_badge_lbl.text = "ปลดล็อกสำเร็จ (%s)" % req_lbl if not req_lbl.is_empty() else "ปลดล็อกสำเร็จ!"
	_title_lbl.text = str(_current_unlock.get("title_th", "ฟีเจอร์ใหม่"))
	_desc_lbl.text = str(_current_unlock.get("desc_th", ""))
	var ic_path: String = str(_current_unlock.get("icon_path", UIStyle2499.TEX_ICON_STAR))
	var tex: Texture2D = UIStyle2499.load_tex(ic_path)
	if tex == null:
		tex = UIStyle2499.load_tex(UIStyle2499.TEX_ICON_STAR)
	_icon_rect.texture = tex
	visible = true

	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", "gacha_ssr")
	var vfx: Node = get_node_or_null("/root/VfxManager")
	if vfx != null and vfx.has_method("play_screen_flash"):
		vfx.call("play_screen_flash", Color("#fde047"), 0.42, 0.28)
	if DisplayServer.get_name() != "headless" and _card != null:
		_card.scale = Vector2(0.84, 0.84)
		var tw: Tween = _card.create_tween()
		tw.tween_property(_card, "scale", Vector2(1.04, 1.04), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(_card, "scale", Vector2.ONE, 0.08)


func _on_later_pressed() -> void:
	_show_next()


func _on_try_now_pressed() -> void:
	var target_tab: String = str(_current_unlock.get("target_tab", ""))
	var target_subtab: String = str(_current_unlock.get("target_subtab", ""))
	_queue.clear()
	visible = false
	if not target_tab.is_empty():
		try_now_requested.emit(target_tab, target_subtab)
	modal_closed.emit()
