extends Control

## Stage Selector Modal (Patch M.1 — CanvasLayer = 102).
## Lists all 5 Bangkok 2499 Zones / Stage ranges with unlock status,
## Clear Loot Preview row (signature item icons + zone Enhance Stone icon),
## unlocked stage quick-pick buttons, and a quick [กลับด่านสูงสุด] button!

signal stage_selected(stage_num: int)
signal modal_closed()

var _card: PanelContainer = null
var _header_status_lbl: Label = null
var _btn_return_highest: Button = null
var _zones_vbox: VBoxContainer = null
var _btn_close: Button = null


func _ready() -> void:
	name = "StageSelectorModal"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.name = "DimBackdrop"
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.05, 0.03, 0.03, 0.80)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_card = PanelContainer.new()
	_card.name = "StageSelectorCard"
	_card.custom_minimum_size = Vector2(506.0, 790.0)
	_card.clip_contents = true
	UIStyle2499.apply_panel(_card, "modal")
	center.add_child(_card)

	var outer_margin := MarginContainer.new()
	outer_margin.add_theme_constant_override("margin_left", 10)
	outer_margin.add_theme_constant_override("margin_right", 10)
	outer_margin.add_theme_constant_override("margin_top", 10)
	outer_margin.add_theme_constant_override("margin_bottom", 10)
	_card.add_child(outer_margin)

	var root_vb := VBoxContainer.new()
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override("separation", 8)
	outer_margin.add_child(root_vb)

	# Title bar
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 6)
	root_vb.add_child(title_row)

	var title_lbl := Label.new()
	title_lbl.name = "StageSelectorTitle"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.text = "เลือกด่านฟาร์มบอส • 5 ย่านพระนคร 2499"
	title_lbl.add_theme_font_size_override("font_size", 18)
	title_lbl.add_theme_color_override("font_color", Color("#8B1E24"))
	title_row.add_child(title_lbl)

	var btn_x := Button.new()
	btn_x.name = "BtnStageSelectorTopClose"
	btn_x.text = "X"
	btn_x.custom_minimum_size = Vector2(36, 36)
	UIStyle2499.apply_button(btn_x, "dark_wood", 14)
	btn_x.pressed.connect(close_modal)
	title_row.add_child(btn_x)

	# Current / Highest status + quick [กลับด่านสูงสุด] button
	var status_row := HBoxContainer.new()
	status_row.add_theme_constant_override("separation", 6)
	root_vb.add_child(status_row)

	_header_status_lbl = Label.new()
	_header_status_lbl.name = "StageStatusLabel"
	_header_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_header_status_lbl.add_theme_font_size_override("font_size", 12)
	_header_status_lbl.add_theme_color_override("font_color", Color("#1F2937"))
	status_row.add_child(_header_status_lbl)

	_btn_return_highest = Button.new()
	_btn_return_highest.name = "BtnReturnHighestStage"
	_btn_return_highest.text = "กลับด่านสูงสุด"
	_btn_return_highest.custom_minimum_size = Vector2(138, 36)
	UIStyle2499.apply_button(_btn_return_highest, "gold", 13)
	_btn_return_highest.pressed.connect(_on_return_highest_pressed)
	status_row.add_child(_btn_return_highest)

	var note_lbl := Label.new()
	note_lbl.text = "บอสด่านการันตี เศษไอเทมเฉพาะย่าน 1-2 ชิ้น + หินตีบวกประจำย่าน + โอกาส 2%-4% ดรอปของเต็ม!"
	note_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note_lbl.add_theme_font_size_override("font_size", 11)
	note_lbl.add_theme_color_override("font_color", Color("#B45309"))
	root_vb.add_child(note_lbl)

	# Scrollable 5-Zone list
	var scroll := ScrollContainer.new()
	scroll.name = "StageZonesScroll"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_vb.add_child(scroll)

	_zones_vbox = VBoxContainer.new()
	_zones_vbox.name = "StageZonesList"
	_zones_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_zones_vbox.add_theme_constant_override("separation", 8)
	scroll.add_child(_zones_vbox)

	_btn_close = Button.new()
	_btn_close.name = "BtnCloseStageSelector"
	_btn_close.text = "ปิดหน้าต่าง"
	_btn_close.custom_minimum_size = Vector2(0, 44)
	_btn_close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIStyle2499.apply_button(_btn_close, "dark_wood", 15)
	_btn_close.pressed.connect(close_modal)
	root_vb.add_child(_btn_close)


func get_canvas_layer() -> int:
	var p: Node = get_parent()
	if p is CanvasLayer:
		return (p as CanvasLayer).layer
	return 102


func open_modal() -> void:
	visible = true
	refresh()


func close_modal() -> void:
	visible = false
	modal_closed.emit()


func refresh() -> void:
	var cur_st: int = SaveManager.get_current_stage()
	var high_st: int = SaveManager.get_highest_unlocked_stage()
	if _header_status_lbl != null:
		_header_status_lbl.text = "ด่านปัจจุบัน: Stage %d  •  ปลดล็อกสูงสุด: Stage %d" % [cur_st, high_st]
	if _btn_return_highest != null:
		_btn_return_highest.text = "กลับด่านสูงสุด (%d)" % high_st
		_btn_return_highest.disabled = (cur_st == high_st)

	if _zones_vbox == null:
		return
	for ch in _zones_vbox.get_children():
		_zones_vbox.remove_child(ch)
		ch.queue_free()

	var districts: Array[Dictionary] = ConfigManager.get_all_stage_districts()
	for dist in districts:
		_zones_vbox.add_child(_build_zone_card(dist, cur_st, high_st))


func _build_zone_card(dist: Dictionary, cur_st: int, high_st: int) -> PanelContainer:
	var min_s: int = int(dist.get("min_stage", 1))
	var max_s: int = int(dist.get("max_stage", 10))
	var dist_id: String = str(dist.get("id", "district_1_10"))
	var zone_short: String = str(dist.get("zone_short_th", str(dist.get("name_th", dist_id))))
	var loot_desc: String = str(dist.get("loot_desc_th", ""))
	var stone_grade: String = str(dist.get("enhance_stone_grade", "C")).to_upper()
	var bonus_stone: String = str(dist.get("enhance_stone_bonus_grade", "")).to_upper()
	var unlocked: bool = high_st >= min_s
	var is_current_zone: bool = cur_st >= min_s and cur_st <= max_s
	var stone_col: Color = ConfigManager.get_rarity_color(stone_grade)

	var card := PanelContainer.new()
	card.name = "StageZoneCard_%s" % dist_id
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bg_col: Color = Color("#FFFBEB") if is_current_zone else (Color("#FFFDF5") if unlocked else Color("#E5E7EB"))
	var bdr_col: Color = Color("#D92D20") if is_current_zone else (stone_col if unlocked else Color("#6B7280"))
	card.add_theme_stylebox_override("panel", UIStyle2499.make_arcade_box(bg_col, bdr_col, 8, 3, 2, 3, 3, 8.0, 7.0, 8.0, 7.0, Vector2(2, 2), Color("#111111")))

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 5)
	card.add_child(vb)

	# Zone header row
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 6)
	vb.add_child(hdr)

	var z_lbl := Label.new()
	z_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	z_lbl.text = zone_short
	z_lbl.add_theme_font_size_override("font_size", 15)
	z_lbl.add_theme_color_override("font_color", Color("#8B1E24") if unlocked else Color("#6B7280"))
	hdr.add_child(z_lbl)

	var st_badge := Label.new()
	st_badge.add_theme_font_size_override("font_size", 11)
	if is_current_zone:
		st_badge.text = "[กำลังฟาร์ม]"
		st_badge.add_theme_color_override("font_color", Color("#15803D"))
	elif unlocked:
		st_badge.text = "[ปลดล็อก]"
		st_badge.add_theme_color_override("font_color", Color("#B45309"))
	else:
		st_badge.text = "[ล็อก • ผ่านด่าน %d]" % (min_s - 1)
		st_badge.add_theme_color_override("font_color", Color("#6B7280"))
	hdr.add_child(st_badge)

	if not loot_desc.is_empty():
		var desc_lbl := Label.new()
		desc_lbl.text = loot_desc
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.add_theme_font_size_override("font_size", 11)
		desc_lbl.add_theme_color_override("font_color", Color("#374151") if unlocked else Color("#6B7280"))
		vb.add_child(desc_lbl)

	# Clear Loot Preview Row: Signature Item/Shard Icons + Zone Enhance Stone Icon
	var loot_row := HBoxContainer.new()
	loot_row.name = "LootPreviewRow_%s" % dist_id
	loot_row.add_theme_constant_override("separation", 5)
	vb.add_child(loot_row)

	# Zone Enhance Stone Icon Chip
	loot_row.add_child(_make_loot_icon_chip(
		ConfigManager.get_enhance_stone_icon_path(stone_grade),
		"หิน %s" % stone_grade,
		stone_col,
		unlocked
	))
	if not bonus_stone.is_empty():
		loot_row.add_child(_make_loot_icon_chip(
			ConfigManager.get_enhance_stone_icon_path(bonus_stone),
			"หิน M",
			ConfigManager.get_rarity_color(bonus_stone),
			unlocked
		))

	var sig_items: Array[Dictionary] = ConfigManager.get_stage_district_signature_items(min_s)
	var shown_max: int = 5 if bonus_stone.is_empty() else 4
	for idx in range(mini(sig_items.size(), shown_max)):
		var it: Dictionary = sig_items[idx]
		var irar: String = str(it.get("rarity", "C")).to_upper()
		loot_row.add_child(_make_loot_icon_chip(
			str(it.get("icon_path", "")),
			"[%s]" % irar,
			ConfigManager.get_rarity_color(irar),
			unlocked
		))

	# Stage Quick-Pick Buttons (only unlocked stages inside this zone)
	var picks_row := HBoxContainer.new()
	picks_row.name = "StagePickRow_%s" % dist_id
	picks_row.add_theme_constant_override("separation", 5)
	vb.add_child(picks_row)

	if unlocked:
		var cap_in_zone: int = mini(high_st, max_s) if max_s < 9999 else high_st
		var candidates: Array[int] = []
		if max_s < 9999:
			var step_list: Array[int] = [min_s, min_s + 4, max_s]
			for s in step_list:
				if s <= cap_in_zone and not candidates.has(s):
					candidates.append(s)
			if not candidates.has(cap_in_zone):
				candidates.append(cap_in_zone)
		else:
			candidates.append(min_s)
			if high_st > min_s and not candidates.has(high_st):
				candidates.append(high_st)
		candidates.sort()
		for st_pick in candidates:
			var pbtn := Button.new()
			pbtn.name = "BtnPickStage_%d" % st_pick
			pbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pbtn.custom_minimum_size = Vector2(0, 34)
			pbtn.text = "ด่าน %d%s" % [st_pick, " (อยู่)" if st_pick == cur_st else ""]
			UIStyle2499.apply_button(pbtn, "green" if st_pick == cur_st else "crimson", 12)
			pbtn.pressed.connect(_on_stage_picked.bind(st_pick))
			picks_row.add_child(pbtn)
	else:
		var lock_btn := Button.new()
		lock_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lock_btn.custom_minimum_size = Vector2(0, 32)
		lock_btn.text = "ผ่านบอส Stage %d เพื่อปลดล็อกย่านนี้" % (min_s - 1)
		lock_btn.disabled = true
		UIStyle2499.apply_button(lock_btn, "dark_wood", 11)
		picks_row.add_child(lock_btn)

	return card


func _make_loot_icon_chip(icon_path: String, tag_text: String, border_col: Color, unlocked: bool) -> PanelContainer:
	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(48, 52)
	var bg: Color = Color("#1F2937") if unlocked else Color("#4B5563")
	box.add_theme_stylebox_override("panel", UIStyle2499.make_arcade_box(bg, border_col if unlocked else Color("#6B7280"), 5, 2, 2, 2, 2, 2.0, 2.0, 2.0, 2.0, Vector2(1, 1), Color("#111111")))

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 1)
	box.add_child(vb)

	var tr := TextureRect.new()
	tr.texture = UIStyle2499.load_tex(icon_path)
	tr.custom_minimum_size = Vector2(32, 32)
	tr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.modulate = Color.WHITE if unlocked else Color(0.55, 0.55, 0.58, 0.7)
	vb.add_child(tr)

	var lbl := Label.new()
	lbl.text = tag_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 9)
	lbl.add_theme_color_override("font_color", border_col.lightened(0.28) if unlocked else Color("#9CA3AF"))
	vb.add_child(lbl)
	return box


func _on_stage_picked(stage_num: int) -> void:
	var res: Dictionary = NetworkService.select_stage_for_farming(stage_num)
	if bool(res.get("ok", false)):
		stage_selected.emit(stage_num)
		close_modal()


func _on_return_highest_pressed() -> void:
	var res: Dictionary = NetworkService.return_to_highest_stage()
	if bool(res.get("ok", false)):
		stage_selected.emit(int(res.get("stage", SaveManager.get_current_stage())))
		close_modal()
