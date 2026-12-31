extends Control

## Commercial Item Detail Showcase Modal (Popup โชว์อาวุธ/ไอเทม 2499).
## Displays 140x140 icon with 1-5 star WebP aura, full stats, Passive/พุทธคุณ,
## cheeky 2499 lore, Item-Specific Shard progress bar + Craft button,
## and large 3D buttons for Equip/Unequip, Enhance, Star Merge, Repair, and Black Market Sell.

signal modal_closed()
signal item_changed()

var _card: PanelContainer = null
var _scroll: ScrollContainer = null
var _content_vb: VBoxContainer = null
var _aura_frame: PanelContainer = null
var _icon_rect: TextureRect = null
var _star_row_holder: CenterContainer = null
var _aura_badge_lbl: Label = null
var _btn_preview_5star: Button = null
var _name_lbl: Label = null
var _meta_lbl: Label = null
var _lore_lbl: Label = null
var _stats_lbl: Label = null
var _passive_lbl: Label = null
var _drop_lbl: Label = null
var _shard_lbl: Label = null
var _shard_bar: ProgressBar = null
var _btn_craft_shard: Button = null
var _actions_grid: VBoxContainer = null
var _feedback_lbl: Label = null
var _btn_close: Button = null

var _item_id: String = ""
var _item_uid: String = ""
var _item_instance: Dictionary = {}
var _read_only_preview: bool = false
var _preview_5star_mode: bool = false
var _aura_tween: Tween = null


func _ready() -> void:
	visible = false
	_build_ui()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.name = "DimOverlay"
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.04, 0.03, 0.02, 0.84)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var outer_margin := MarginContainer.new()
	outer_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outer_margin.add_theme_constant_override("margin_left", 16)
	outer_margin.add_theme_constant_override("margin_right", 16)
	outer_margin.add_theme_constant_override("margin_top", 26)
	outer_margin.add_theme_constant_override("margin_bottom", 26)
	add_child(outer_margin)

	_card = PanelContainer.new()
	_card.name = "ItemDetailCard"
	_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UIStyle2499.apply_panel(_card, "modal")
	outer_margin.add_child(_card)

	var card_vb := VBoxContainer.new()
	card_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card_vb.add_theme_constant_override("separation", 8)
	_card.add_child(card_vb)

	# Top title bar
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 8)
	card_vb.add_child(top_bar)

	_name_lbl = Label.new()
	_name_lbl.name = "ItemNameLabel"
	_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name_lbl.add_theme_font_size_override("font_size", 22)
	_name_lbl.add_theme_color_override("font_color", Color("#8b1e24"))
	_name_lbl.add_theme_color_override("font_outline_color", Color(1.0, 0.96, 0.85, 0.85))
	_name_lbl.add_theme_constant_override("outline_size", 2)
	top_bar.add_child(_name_lbl)

	_btn_close = Button.new()
	_btn_close.name = "BtnCloseItemDetail"
	_btn_close.text = "ปิด"
	_btn_close.custom_minimum_size = Vector2(72, 44)
	UIStyle2499.apply_button(_btn_close, "dark_wood", 17)
	_btn_close.pressed.connect(close_modal)
	top_bar.add_child(_btn_close)

	# Scrollable body so everything has generous breathing room on 540x960
	_scroll = ScrollContainer.new()
	_scroll.name = "ItemDetailScroll"
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card_vb.add_child(_scroll)
	UIStyle2499.attach_touch_scroll(_scroll)

	_content_vb = VBoxContainer.new()
	_content_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_vb.add_theme_constant_override("separation", 10)
	_scroll.add_child(_content_vb)

	# 1. Hero 140x140 Icon Showcase with Star Aura Ring
	var hero_center := CenterContainer.new()
	_content_vb.add_child(hero_center)

	_aura_frame = PanelContainer.new()
	_aura_frame.name = "AuraIconFrame"
	_aura_frame.custom_minimum_size = Vector2(168, 168)
	hero_center.add_child(_aura_frame)

	var icon_center := CenterContainer.new()
	_aura_frame.add_child(icon_center)

	_icon_rect = TextureRect.new()
	_icon_rect.name = "HeroItemIcon"
	_icon_rect.custom_minimum_size = Vector2(140, 140)
	_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_center.add_child(_icon_rect)

	# Star WebP Row + Aura Label + 5-Star Preview toggle
	_star_row_holder = CenterContainer.new()
	_content_vb.add_child(_star_row_holder)

	var aura_row := HBoxContainer.new()
	aura_row.alignment = BoxContainer.ALIGNMENT_CENTER
	aura_row.add_theme_constant_override("separation", 8)
	_content_vb.add_child(aura_row)

	_aura_badge_lbl = Label.new()
	_aura_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aura_badge_lbl.add_theme_font_size_override("font_size", 16)
	_aura_badge_lbl.add_theme_color_override("font_color", Color("#b45309"))
	aura_row.add_child(_aura_badge_lbl)

	_btn_preview_5star = Button.new()
	_btn_preview_5star.name = "BtnPreview5Star"
	_btn_preview_5star.text = "ส่องร่าง 5 ดาว!"
	_btn_preview_5star.custom_minimum_size = Vector2(138, 36)
	UIStyle2499.apply_button(_btn_preview_5star, "gold", 14)
	_btn_preview_5star.pressed.connect(func() -> void:
		_preview_5star_mode = not _preview_5star_mode
		refresh()
	)
	aura_row.add_child(_btn_preview_5star)

	_meta_lbl = Label.new()
	_meta_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_meta_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_meta_lbl.add_theme_font_size_override("font_size", 16)
	_meta_lbl.add_theme_color_override("font_color", Color("#57534e"))
	_content_vb.add_child(_meta_lbl)

	# 2. Cheeky 2499 Lore Card
	var lore_card := PanelContainer.new()
	UIStyle2499.apply_panel(lore_card, "parchment")
	_content_vb.add_child(lore_card)

	_lore_lbl = Label.new()
	_lore_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lore_lbl.add_theme_font_size_override("font_size", 15)
	_lore_lbl.add_theme_color_override("font_color", Color("#44403c"))
	lore_card.add_child(_lore_lbl)

	# 3. Stats & Passive Card
	var stats_card := PanelContainer.new()
	UIStyle2499.apply_panel(stats_card, "wood")
	_content_vb.add_child(stats_card)

	var stats_vb := VBoxContainer.new()
	stats_vb.add_theme_constant_override("separation", 6)
	stats_card.add_child(stats_vb)

	var stats_hdr := Label.new()
	stats_hdr.text = "ค่าพลัง & พุทธคุณติดตัว"
	stats_hdr.add_theme_font_size_override("font_size", 18)
	stats_hdr.add_theme_color_override("font_color", Color("#fde047"))
	stats_vb.add_child(stats_hdr)

	_stats_lbl = Label.new()
	_stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stats_lbl.add_theme_font_size_override("font_size", 17)
	_stats_lbl.add_theme_color_override("font_color", Color("#faf6ef"))
	stats_vb.add_child(_stats_lbl)

	_passive_lbl = Label.new()
	_passive_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_passive_lbl.add_theme_font_size_override("font_size", 16)
	_passive_lbl.add_theme_color_override("font_color", Color("#86efac"))
	stats_vb.add_child(_passive_lbl)

	_drop_lbl = Label.new()
	_drop_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_drop_lbl.add_theme_font_size_override("font_size", 15)
	_drop_lbl.add_theme_color_override("font_color", Color("#fcd34d"))
	stats_vb.add_child(_drop_lbl)

	# 4. Item-Specific Shard Progress Card
	var shard_card := PanelContainer.new()
	UIStyle2499.apply_panel(shard_card, "parchment")
	_content_vb.add_child(shard_card)

	var sh_vb := VBoxContainer.new()
	sh_vb.add_theme_constant_override("separation", 8)
	shard_card.add_child(sh_vb)

	var sh_top := HBoxContainer.new()
	sh_top.add_theme_constant_override("separation", 8)
	sh_vb.add_child(sh_top)

	var sh_ic := TextureRect.new()
	sh_ic.texture = UIStyle2499.load_tex(UIStyle2499.TEX_ICON_SHARD)
	sh_ic.custom_minimum_size = Vector2(28, 28)
	sh_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sh_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sh_top.add_child(sh_ic)

	_shard_lbl = Label.new()
	_shard_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shard_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_shard_lbl.add_theme_font_size_override("font_size", 16)
	_shard_lbl.add_theme_color_override("font_color", Color("#8b1e24"))
	sh_top.add_child(_shard_lbl)

	_shard_bar = ProgressBar.new()
	_shard_bar.custom_minimum_size = Vector2(0, 18)
	_shard_bar.show_percentage = false
	sh_vb.add_child(_shard_bar)

	_btn_craft_shard = Button.new()
	_btn_craft_shard.name = "BtnCraftFromItemShards"
	_btn_craft_shard.text = "หลอมชิ้นใหม่"
	_btn_craft_shard.custom_minimum_size = Vector2(0, 50)
	UIStyle2499.apply_button(_btn_craft_shard, "gold", 18)
	_btn_craft_shard.pressed.connect(_on_craft_item_shards_pressed)
	sh_vb.add_child(_btn_craft_shard)

	# 5. Feedback Banner
	_feedback_lbl = Label.new()
	_feedback_lbl.visible = false
	_feedback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback_lbl.add_theme_font_size_override("font_size", 16)
	_content_vb.add_child(_feedback_lbl)

	# 6. Action Buttons Box (Equip/Unequip, Enhance, Merge, Repair, Sell Black Market)
	_actions_grid = VBoxContainer.new()
	_actions_grid.name = "ItemDetailActionsBox"
	_actions_grid.add_theme_constant_override("separation", 8)
	_content_vb.add_child(_actions_grid)


func open_for_payload(payload: Dictionary) -> void:
	_item_instance = {}
	_item_uid = ""
	_item_id = ""
	_read_only_preview = bool(payload.get("read_only", false))
	_preview_5star_mode = false
	_feedback_lbl.visible = false

	var inst_v: Variant = payload.get("item", {})
	if inst_v is Dictionary and not (inst_v as Dictionary).is_empty():
		_item_instance = (inst_v as Dictionary).duplicate(true)
		_item_uid = str(_item_instance.get("uid", "")).strip_edges()
		_item_id = str(_item_instance.get("item_id", _item_instance.get("id", _item_instance.get("catalog_id", "")))).strip_edges()
	if _item_id.is_empty():
		_item_id = str(payload.get("item_id", "")).strip_edges()
	if _item_uid.is_empty():
		_item_uid = str(payload.get("uid", "")).strip_edges()

	_sync_live_instance()
	visible = true
	if _scroll != null:
		_scroll.scroll_vertical = 0
	refresh()
	if DisplayServer.get_name() != "headless" and _card != null:
		_card.scale = Vector2(0.88, 0.88)
		var tw: Tween = _card.create_tween()
		tw.tween_property(_card, "scale", Vector2(1.02, 1.02), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(_card, "scale", Vector2.ONE, 0.08)


func close_modal() -> void:
	if _aura_tween != null and _aura_tween.is_valid():
		_aura_tween.kill()
	_aura_tween = null
	visible = false
	modal_closed.emit()


func _sync_live_instance() -> void:
	if not _item_uid.is_empty():
		var inv: Array = SaveManager.state.get("inventory", [])
		for entry in inv:
			if entry is Dictionary and str((entry as Dictionary).get("uid", "")) == _item_uid:
				_item_instance = SaveManager.normalize_equipment_instance(entry as Dictionary)
				_item_id = str(_item_instance.get("item_id", _item_id))
				return
		# Also check equipped dictionary
		var eq_d: Dictionary = SaveManager.state.get("equipment", {})
		for k in eq_d.keys():
			var e_v: Variant = eq_d[k]
			if e_v is Dictionary and str((e_v as Dictionary).get("uid", "")) == _item_uid:
				_item_instance = SaveManager.normalize_equipment_instance(e_v as Dictionary)
				_item_id = str(_item_instance.get("item_id", _item_id))
				return
		# Item was consumed/sold
		_item_uid = ""


func refresh() -> void:
	_sync_live_instance()
	var def: Dictionary = ConfigManager.get_equipment_catalog_item(_item_id)
	var data: Dictionary = _item_instance.duplicate(true) if not _item_instance.is_empty() else def.duplicate(true)
	if data.is_empty():
		return

	var now_ts: int = int(Time.get_unix_time_from_system())
	var rar: String = str(data.get("rarity", def.get("rarity", "C"))).to_upper()
	var cat: String = ConfigManager.normalize_equipment_category(str(data.get("category", def.get("category", "weapon"))))
	var cat_name: String = ConfigManager.get_equipment_category_name(cat)
	var name_th: String = str(data.get("name_th", data.get("name", def.get("name_th", _item_id))))
	var star_lv: int = 5 if _preview_5star_mode else clampi(int(data.get("star", 1)), 1, 5)
	var enh_lv: int = 10 if _preview_5star_mode else clampi(int(data.get("enhance", 0)), 0, 10)
	var is_broken: bool = (not _item_uid.is_empty()) and SaveManager.is_item_broken(data, now_ts) and not _preview_5star_mode

	var preview_calc: Dictionary = data.duplicate(true)
	preview_calc["star"] = star_lv
	preview_calc["enhance"] = enh_lv
	var eff_stats: Dictionary = ConfigManager.compute_equipment_effective_stats(preview_calc)
	var aura_info: Dictionary = ConfigManager.get_star_aura_info(star_lv)
	var aura_col: Color = Color(str(aura_info.get("color", "#9CA3AF")))
	var rar_col: Color = ConfigManager.get_rarity_color(rar)
	var frame_col: Color = Color("#ef4444") if is_broken else (aura_col if star_lv >= 2 else rar_col)

	var enh_tag: String = " +%d" % enh_lv if enh_lv > 0 else ""
	_name_lbl.text = "%s%s" % [name_th, enh_tag]
	_meta_lbl.text = "เกรด [%s]  •  หมวด %s%s" % [
		rar,
		cat_name,
		"  •  [กำลังส่องร่างสุดยอด 5 ดาว +10]" if _preview_5star_mode else ("  •  [ชำรุดชั่วคราว!]" if is_broken else ""),
	]

	# Update 140x140 icon & Aura Frame
	var icon_path: String = str(data.get("icon_path", def.get("icon_path", ""))).strip_edges()
	if icon_path.is_empty() and not _item_id.is_empty():
		icon_path = "res://assets/items/%s/%s.webp" % [cat, _item_id]
	var tex: Texture2D = UIStyle2499.load_tex(icon_path)
	_icon_rect.texture = tex
	_icon_rect.modulate = Color(1.0, 0.45, 0.45, 0.85) if is_broken else Color.WHITE

	var af_sb := StyleBoxFlat.new()
	af_sb.bg_color = Color("#1c110d") if star_lv < 5 else Color("#2e1a09")
	af_sb.border_color = frame_col
	af_sb.set_corner_radius_all(20)
	af_sb.set_border_width_all(5 if star_lv >= 4 else 4)
	af_sb.shadow_color = Color(frame_col.r, frame_col.g, frame_col.b, 0.65 if star_lv >= 2 else 0.25)
	af_sb.shadow_size = 18 if star_lv >= 5 else (12 if star_lv >= 3 else 6)
	_aura_frame.add_theme_stylebox_override("panel", af_sb)

	if _aura_tween != null and _aura_tween.is_valid():
		_aura_tween.kill()
	_aura_frame.modulate = Color.WHITE
	if star_lv >= 4 and DisplayServer.get_name() != "headless":
		_aura_tween = create_tween().set_loops()
		_aura_tween.tween_property(_aura_frame, "modulate", Color(1.16, 1.12, 0.92, 1.0), 0.7).set_trans(Tween.TRANS_SINE)
		_aura_tween.tween_property(_aura_frame, "modulate", Color.WHITE, 0.7).set_trans(Tween.TRANS_SINE)

	# Real WebP Gold Star Row
	for ch in _star_row_holder.get_children():
		ch.queue_free()
	_star_row_holder.add_child(UIStyle2499.build_star_row(star_lv, 5, 26, true))

	var aura_clean: String = UIStyle2499.strip_star_glyph(str(aura_info.get("name_th", "%d ดาว" % star_lv)))
	var star_pct: int = int(round(float(aura_info.get("stat_bonus_pct", 0.0)) * 100.0))
	var star_extra_tag: String = " • พุทธคุณ x2!" if bool(aura_info.get("double_passive", star_lv >= 5)) else ""
	_aura_badge_lbl.text = "%s (+%d%% Stat%s)" % [aura_clean, star_pct, star_extra_tag]
	_aura_badge_lbl.add_theme_color_override("font_color", frame_col.darkened(0.20) if star_lv >= 2 else Color("#57534e"))
	_btn_preview_5star.text = "กลับร่างเดิม" if _preview_5star_mode else "ส่องร่าง 5 ดาว!"

	# Lore, Stats, Passive, Drop Stage
	_lore_lbl.text = ConfigManager.get_item_lore_th(_item_id)

	var stat_parts: PackedStringArray = PackedStringArray()
	for k in eff_stats.keys():
		var ks: String = str(k)
		var v: float = float(eff_stats[k])
		if ks.ends_with("_pct"):
			stat_parts.append("%s +%.0f%%" % [ks, v * 100.0])
		else:
			stat_parts.append("%s +%d" % [ks, int(round(v))])
	var mult_note: String = ""
	if star_lv > 1 or enh_lv > 0:
		var mult: float = ConfigManager.compute_equipment_stat_multiplier(star_lv, enh_lv)
		mult_note = "  (ตัวคูณรวม x%.2f)" % mult
	_stats_lbl.text = "สเตตัส: %s%s" % [", ".join(stat_parts) if not stat_parts.is_empty() else "-", mult_note]

	var pdesc: String = str(data.get("passive_desc_th", def.get("passive_desc_th", ""))).strip_edges()
	var passive_lines: PackedStringArray = PackedStringArray()
	if not pdesc.is_empty():
		var x2_txt: String = " [5★ พลัง x2!]" if star_lv >= 5 else ""
		passive_lines.append("สกิล / พุทธคุณติดตัว: %s%s" % [pdesc, x2_txt])
	else:
		passive_lines.append("สกิล / พุทธคุณติดตัว: ไม่มีเอฟเฟกต์พิเศษ")
	var enh_perks: Dictionary = ConfigManager.get_enhance_milestone_perks(enh_lv)
	var perk_tags: PackedStringArray = PackedStringArray()
	if float(enh_perks.get("crit_dmg_bonus", 0.0)) > 0.0:
		perk_tags.append("+5 ปลดล็อก: +15% Crit DMG")
	else:
		perk_tags.append("ตีบวก +5: ปลด +15% Crit DMG")
	if float(enh_perks.get("boss_dmg_bonus", 0.0)) > 0.0:
		perk_tags.append("+10 ปลดล็อก: +25% Boss DMG")
	else:
		perk_tags.append("ตีบวก +10: ปลด +25% Boss DMG")
	passive_lines.append("โบนัสตีบวก: %s" % " • ".join(perk_tags))
	_passive_lbl.text = "\n".join(passive_lines)
	_drop_lbl.text = "แหล่งดรอปเศษ: %s" % ConfigManager.get_item_drop_stage_label(rar)

	# Item-Specific Shards progress
	var cur_sh: int = SaveManager.get_item_shard_count(_item_id)
	var req_sh: int = ConfigManager.get_item_shard_required_count(rar)
	var can_craft: bool = cur_sh >= req_sh and not _item_id.is_empty()
	_shard_lbl.text = "เศษเฉพาะชิ้น [%s]: %d / %d เศษ" % [name_th, cur_sh, req_sh]
	_shard_bar.max_value = float(maxi(req_sh, 1))
	_shard_bar.value = clampf(float(cur_sh), 0.0, float(maxi(req_sh, 1)))
	var fill_sb := StyleBoxFlat.new()
	fill_sb.bg_color = Color("#22c55e") if can_craft else Color("#f59e0b")
	fill_sb.border_color = Color("#fde047")
	fill_sb.set_corner_radius_all(5)
	fill_sb.set_border_width_all(1)
	_shard_bar.add_theme_stylebox_override("fill", fill_sb)

	_btn_craft_shard.disabled = not can_craft
	_btn_craft_shard.text = ("หลอมชิ้นใหม่ทันที! (%d/%d เศษ)" % [cur_sh, req_sh]) if can_craft else ("สะสมเศษอีก %d ชิ้นเพื่อหลอม" % maxi(req_sh - cur_sh, 0))

	# Rebuild Owned Action Buttons
	for ch in _actions_grid.get_children():
		ch.queue_free()

	if _item_uid.is_empty() or _read_only_preview:
		return

	var live_star: int = clampi(int(data.get("star", 1)), 1, 5)
	var live_enh: int = clampi(int(data.get("enhance", 0)), 0, 10)
	var live_stats: Dictionary = ConfigManager.compute_equipment_effective_stats(data)

	var is_eq: bool = SaveManager.is_item_equipped(_item_uid)
	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 8)
	_actions_grid.add_child(row1)

	var btn_eq := Button.new()
	btn_eq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_eq.custom_minimum_size = Vector2(0, 52)
	btn_eq.text = "ถอดออก" if is_eq else "สวมใส่"
	UIStyle2499.apply_button(btn_eq, "dark_wood" if is_eq else "crimson", 18)
	btn_eq.pressed.connect(func() -> void:
		if is_eq:
			NetworkService.unequip_category(cat)
			_show_feedback("ถอด [%s] ออกแล้ว" % name_th, Color("#15803d"))
		else:
			var eq_res: Dictionary = NetworkService.equip_item(_item_uid)
			if bool(eq_res.get("ok", false)):
				_show_feedback("สวมใส่ [%s] เรียบร้อย!" % name_th, Color("#15803d"))
			elif str(eq_res.get("reason", "")) == "slots_full":
				var eq_cats: Array[String] = SaveManager.get_equipped_categories()
				var rep_cat: String = eq_cats[eq_cats.size() - 1] if not eq_cats.is_empty() else ""
				if not rep_cat.is_empty():
					NetworkService.swap_equipment(_item_uid, rep_cat)
					_show_feedback("สลับสวมใส่ [%s] เรียบร้อย!" % name_th, Color("#15803d"))
		item_changed.emit()
		refresh()
	)
	row1.add_child(btn_eq)

	var enh_unlocked: bool = SaveManager.is_feature_unlocked("enhance_merge")
	if is_broken:
		var rep_gems: int = int(ConfigManager.get_break_repair_info(rar).get("repair_gems", 10))
		var btn_rep := Button.new()
		btn_rep.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_rep.custom_minimum_size = Vector2(0, 52)
		btn_rep.text = "ซ่อมด่วน (%d Gems)" % rep_gems
		UIStyle2499.apply_button(btn_rep, "gold", 18)
		btn_rep.pressed.connect(func() -> void:
			var rres: Dictionary = NetworkService.repair_equipment(_item_uid)
			if bool(rres.get("ok", false)):
				_show_feedback("ซ่อมด่วนสำเร็จ! กลับมาใช้งานได้ 100%%", Color("#15803d"))
				item_changed.emit()
			else:
				_show_feedback("Gems ไม่พอซ่อมด่วน (ต้องใช้ %d Gems)" % rep_gems, Color("#b91c1c"))
			refresh()
		)
		row1.add_child(btn_rep)
	elif live_enh < 10:
		var next_enh: int = live_enh + 1
		var ecost: Dictionary = ConfigManager.get_enhance_cost(rar, next_enh)
		var stone_g: String = str(ecost.get("stone_grade", rar))
		var stones_req: int = int(ecost.get("stones_cost", 1))
		var stones_have: int = SaveManager.get_enhance_stone_count(stone_g)
		var enh_cash: int = int(ecost.get("cash_cost", 135))

		# Patch N: Exact Before -> After stat jump preview for Enhance (+22%/Lv both Primary & Secondary)
		var next_enh_item: Dictionary = data.duplicate(true)
		next_enh_item["enhance"] = next_enh
		var next_enh_stats: Dictionary = ConfigManager.compute_equipment_effective_stats(next_enh_item)
		var enh_jump_txt: String = _format_stat_jump_text(live_stats, next_enh_stats)
		var enh_milestone_hint: String = ""
		if next_enh == 5:
			enh_milestone_hint = "  [ปลด +15% Crit DMG!]"
		elif next_enh == 10:
			enh_milestone_hint = "  [ปลด +25% Boss DMG!]"
		var enh_preview_lbl := Label.new()
		enh_preview_lbl.name = "EnhanceJumpPreview"
		enh_preview_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		enh_preview_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		enh_preview_lbl.text = "ตีบวก +%d → +%d (+22%%): %s%s" % [live_enh, next_enh, enh_jump_txt, enh_milestone_hint]
		enh_preview_lbl.add_theme_font_size_override("font_size", 14)
		enh_preview_lbl.add_theme_color_override("font_color", Color("#15803d"))
		_actions_grid.add_child(enh_preview_lbl)
		_actions_grid.move_child(enh_preview_lbl, 0)

		# Patch H: Show Enhance Stone stock & next-level cost strip
		var stone_bar := HBoxContainer.new()
		stone_bar.name = "EnhanceStoneCostBar"
		stone_bar.alignment = BoxContainer.ALIGNMENT_CENTER
		stone_bar.add_theme_constant_override("separation", 6)
		var st_tex: Texture2D = UIStyle2499.get_enhance_stone_tex(stone_g)
		if st_tex != null:
			var st_icon := TextureRect.new()
			st_icon.texture = st_tex
			st_icon.custom_minimum_size = Vector2(24, 24)
			st_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			st_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			stone_bar.add_child(st_icon)
		var st_lbl := Label.new()
		st_lbl.text = "หินตีบวก %s: %d/%d ก้อน • ใช้ %s Cash" % [stone_g, stones_have, stones_req, UIStyle2499.format_cash_compact(enh_cash)]
		st_lbl.add_theme_font_size_override("font_size", 14)
		st_lbl.add_theme_color_override("font_color", Color("#15803d") if stones_have >= stones_req else Color("#b91c1c"))
		stone_bar.add_child(st_lbl)
		_actions_grid.add_child(stone_bar)
		_actions_grid.move_child(stone_bar, 1)

		var btn_enh := Button.new()
		btn_enh.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_enh.custom_minimum_size = Vector2(0, 52)
		if not enh_unlocked:
			btn_enh.text = "[ล็อก] ตีบวก (ปลดที่ Lv.5)"
			btn_enh.disabled = true
			UIStyle2499.apply_button(btn_enh, "dark_wood", 15)
		else:
			btn_enh.text = "ตีบวก +%d (%d%%)" % [next_enh, int(round(float(ecost["success_rate"]) * 100.0))]
			UIStyle2499.apply_button(btn_enh, "gold", 17)
			btn_enh.pressed.connect(func() -> void:
				var eres: Dictionary = NetworkService.enhance_equipment(_item_uid)
				if bool(eres.get("ok", false)):
					var vfx: Node = get_node_or_null("/root/VfxManager")
					if vfx != null and vfx.has_method("play_enhance_animation"):
						vfx.call("play_enhance_animation", eres.get("item", {}), eres)
					if bool(eres.get("success", false)):
						_show_feedback("ตีบวกติด! เลื่อนเป็น +%d สำเร็จ!" % int(eres.get("new_enhance", next_enh)), Color("#15803d"))
					elif bool(eres.get("broke", false)):
						_show_feedback("ตีบวกพลาด! ชำรุดชั่วคราว (กดซ่อมด่วนได้ทันที)", Color("#b91c1c"))
					else:
						_show_feedback("ตีบวกพลาดแต่ปลอดภัย คงระดับ +%d!" % int(eres.get("new_enhance", 0)), Color("#b45309"))
					item_changed.emit()
				else:
					_show_feedback(SaveManager.format_enhance_error_th(eres), Color("#b91c1c"))
				refresh()
			)
		row1.add_child(btn_enh)

	# Patch N: Exact Before -> After stat jump preview for Star Merge (1★..5★)
	if not is_broken and live_star < 5:
		var next_s_prev: int = live_star + 1
		var next_star_item: Dictionary = data.duplicate(true)
		next_star_item["star"] = next_s_prev
		var next_star_stats: Dictionary = ConfigManager.compute_equipment_effective_stats(next_star_item)
		var next_aura: Dictionary = ConfigManager.get_star_aura_info(next_s_prev)
		var next_mult_val: float = 1.0 + float(next_aura.get("stat_bonus_pct", 0.0))
		var star_jump_txt: String = _format_stat_jump_text(live_stats, next_star_stats)
		var star_x2_note: String = "  [พุทธคุณติดตัว x2!]" if next_s_prev >= 5 else ""
		var merge_preview_lbl := Label.new()
		merge_preview_lbl.name = "StarMergeJumpPreview"
		merge_preview_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		merge_preview_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		merge_preview_lbl.text = "ผสมดาว %d★ → %d★ (x%.2f): %s%s" % [live_star, next_s_prev, next_mult_val, star_jump_txt, star_x2_note]
		merge_preview_lbl.add_theme_font_size_override("font_size", 14)
		merge_preview_lbl.add_theme_color_override("font_color", Color("#b45309"))
		_actions_grid.add_child(merge_preview_lbl)

	# Row 2: Star Merge & Sell on Black Market
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 8)
	_actions_grid.add_child(row2)

	var merge_cands: Array[Dictionary] = SaveManager.find_merge_candidates(_item_uid)
	if not is_broken and live_star < 5:
		var next_s: int = live_star + 1
		var fee: int = ConfigManager.get_star_merge_cash_fee(next_s, rar)
		var btn_merge := Button.new()
		btn_merge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_merge.custom_minimum_size = Vector2(0, 50)
		if not enh_unlocked:
			btn_merge.disabled = true
			btn_merge.text = "[ล็อก] ผสมดาว (ปลดที่ Lv.5)"
			UIStyle2499.apply_button(btn_merge, "dark_wood", 15)
		else:
			btn_merge.disabled = merge_cands.is_empty()
			btn_merge.text = ("ผสมเพิ่ม %d ดาว (%s$)" % [next_s, UIStyle2499.format_cash_compact(fee)]) if not merge_cands.is_empty() else ("ผสม %d ดาว (ต้องมีซ้ำดาวเท่ากัน)" % next_s)
			UIStyle2499.apply_button(btn_merge, "gold" if not merge_cands.is_empty() else "dark_wood", 16)
			if not merge_cands.is_empty():
				var cand_uid: String = str(merge_cands[0].get("uid", ""))
				btn_merge.pressed.connect(func() -> void:
					var mres: Dictionary = NetworkService.merge_equipment_stars(_item_uid, cand_uid)
					if bool(mres.get("ok", false)):
						var vfx: Node = get_node_or_null("/root/VfxManager")
						if vfx != null and vfx.has_method("play_merge_cutscene"):
							vfx.call("play_merge_cutscene", mres.get("item", {}), int(mres.get("old_star", 1)), int(mres.get("new_star", next_s)))
						_show_feedback("ผสมดาวสำเร็จ! เลื่อนเป็น %d ดาว!" % int(mres.get("new_star", next_s)), Color("#15803d"))
						item_changed.emit()
					else:
						_show_feedback(SaveManager.format_merge_error_th(mres), Color("#b91c1c"))
					refresh()
				)
		row2.add_child(btn_merge)

	var btn_sell := Button.new()
	btn_sell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_sell.custom_minimum_size = Vector2(0, 50)
	btn_sell.text = "ขายตลาดมืด"
	UIStyle2499.apply_button(btn_sell, "cream", 17)
	btn_sell.pressed.connect(func() -> void:
		close_modal()
		EventBus.open_black_market_requested.emit()
	)
	row2.add_child(btn_sell)


func _format_stat_jump_text(cur_stats: Dictionary, next_stats: Dictionary) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for k in next_stats.keys():
		var ks: String = str(k)
		var v_cur: float = float(cur_stats.get(k, 0.0))
		var v_nxt: float = float(next_stats[k])
		if ks.ends_with("_pct"):
			parts.append("%s +%.0f%%→+%.0f%%" % [ks, v_cur * 100.0, v_nxt * 100.0])
		else:
			parts.append("%s +%d→+%d" % [ks, int(round(v_cur)), int(round(v_nxt))])
	return ", ".join(parts) if not parts.is_empty() else "-"


func _on_craft_item_shards_pressed() -> void:
	var res: Dictionary = NetworkService.craft_item_from_item_shards(_item_id)
	if bool(res.get("ok", false)):
		var crafted: Dictionary = res.get("item", {}) as Dictionary
		_item_instance = crafted.duplicate(true)
		_item_uid = str(crafted.get("uid", ""))
		_read_only_preview = false
		_preview_5star_mode = false
		_show_feedback("หลอมชิ้นใหม่ [%s] สำเร็จ! เก็บเข้ากระเป๋าแล้ว!" % str(crafted.get("name_th", _item_id)), Color("#15803d"))
		var vfx: Node = get_node_or_null("/root/VfxManager")
		if vfx != null and vfx.has_method("open_reveal_cutscene"):
			vfx.call("open_reveal_cutscene", {
				"source": "shard_craft",
				"rarity": str(crafted.get("rarity", "C")),
				"title": "[%s] %s" % [str(crafted.get("rarity", "C")), str(crafted.get("name_th", _item_id))],
				"detail": "หลอมจากเศษเฉพาะชิ้นสำเร็จ! พร้อมสวมใส่ทันที!",
				"icon_path": str(crafted.get("icon_path", "")),
			})
		item_changed.emit()
	else:
		_show_feedback("เศษยังไม่พอหลอม (%d/%d)" % [int(res.get("current", 0)), int(res.get("required", 10))], Color("#b91c1c"))
	refresh()


func _show_feedback(msg: String, col: Color) -> void:
	_feedback_lbl.text = msg
	_feedback_lbl.add_theme_color_override("font_color", col)
	_feedback_lbl.visible = true
