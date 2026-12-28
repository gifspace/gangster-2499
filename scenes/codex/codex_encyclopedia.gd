extends Control

## 52-Item Codex Encyclopedia (สมุดสารานุกรมอาวุธและไอเทม 2499).
## Displays ALL 52 catalog items across 4 categories (อาวุธ, พระเครื่อง/หิ้งพระ, แต่งกาย, ของขิง),
## including unowned items (dimmed with "ยังไม่มี • เศษ X/Y" + drop stage),
## preserves the Amulet Altar (+1% All-Stat per amulet, max +25%),
## and opens ItemDetailModal when tapping ANY item card!

signal close_requested()

const CATEGORY_TABS: Array[Dictionary] = [
	{"id": "weapon", "label": "อาวุธ"},
	{"id": "amulet", "label": "หิ้งพระ"},
	{"id": "drip", "label": "แต่งกาย"},
	{"id": "flex", "label": "ของขิง"},
]

var _card: PanelContainer = null
var _title_lbl: Label = null
var _summary_lbl: Label = null
var _altar_banner: PanelContainer = null
var _altar_banner_lbl: Label = null
var _tab_buttons: Dictionary = {}
var _scroll: ScrollContainer = null
var _grid: GridContainer = null
var _active_category: String = "weapon"
var _is_refreshing: bool = false


func _ready() -> void:
	visible = false
	_build_ui()
	EventBus.codex_updated.connect(func(_c: int) -> void:
		if visible:
			refresh()
	)
	EventBus.item_shards_changed.connect(func(_d: Dictionary) -> void:
		if visible:
			refresh()
	)
	EventBus.inventory_changed.connect(func(_i: Array) -> void:
		if visible:
			refresh()
	)


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.05, 0.03, 0.02, 0.82)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var outer_m := MarginContainer.new()
	outer_m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outer_m.add_theme_constant_override("margin_left", 10)
	outer_m.add_theme_constant_override("margin_right", 10)
	outer_m.add_theme_constant_override("margin_top", 20)
	outer_m.add_theme_constant_override("margin_bottom", 20)
	add_child(outer_m)

	_card = PanelContainer.new()
	_card.name = "CodexModalCard"
	_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UIStyle2499.apply_panel(_card, "modal")
	outer_m.add_child(_card)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	_card.add_child(vb)

	# Header
	var hdr_row := HBoxContainer.new()
	hdr_row.add_theme_constant_override("separation", 8)
	vb.add_child(hdr_row)

	var book_ic := TextureRect.new()
	book_ic.texture = UIStyle2499.load_tex(UIStyle2499.TEX_ICON_CODEX)
	book_ic.custom_minimum_size = Vector2(36, 36)
	book_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	book_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hdr_row.add_child(book_ic)

	_title_lbl = Label.new()
	_title_lbl.text = "สมุดสารานุกรม 2499 (52 ชิ้น)"
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.add_theme_font_size_override("font_size", 22)
	_title_lbl.add_theme_color_override("font_color", Color("#8b1e24"))
	_title_lbl.add_theme_color_override("font_outline_color", Color(1.0, 0.96, 0.85, 0.85))
	_title_lbl.add_theme_constant_override("outline_size", 2)
	hdr_row.add_child(_title_lbl)

	var btn_close := Button.new()
	btn_close.name = "BtnCloseCodex"
	btn_close.text = "ปิด"
	btn_close.custom_minimum_size = Vector2(72, 44)
	UIStyle2499.apply_button(btn_close, "dark_wood", 17)
	btn_close.pressed.connect(close_panel)
	hdr_row.add_child(btn_close)

	_summary_lbl = Label.new()
	_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_summary_lbl.add_theme_font_size_override("font_size", 15)
	_summary_lbl.add_theme_color_override("font_color", Color("#44403c"))
	vb.add_child(_summary_lbl)

	# 4 Category Tabs
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 6)
	vb.add_child(tab_row)
	for td in CATEGORY_TABS:
		var cid: String = str(td["id"])
		var btn := Button.new()
		btn.name = "BtnCodexCat_%s" % cid
		btn.text = str(td["label"])
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 46)
		btn.pressed.connect(select_category.bind(cid))
		tab_row.add_child(btn)
		_tab_buttons[cid] = btn

	# Amulet Altar Teakwood Bonus Banner (always visible on Amulet tab, compact summary on others)
	_altar_banner = PanelContainer.new()
	UIStyle2499.apply_panel(_altar_banner, "wood")
	vb.add_child(_altar_banner)

	_altar_banner_lbl = Label.new()
	_altar_banner_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_altar_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_altar_banner_lbl.add_theme_font_size_override("font_size", 15)
	_altar_banner_lbl.add_theme_color_override("font_color", Color("#fde047"))
	_altar_banner.add_child(_altar_banner_lbl)

	# Scrollable 2-Column Encyclopedia Grid
	_scroll = ScrollContainer.new()
	_scroll.name = "EncyclopediaScroll"
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(_scroll)
	UIStyle2499.attach_touch_scroll(_scroll)

	_grid = GridContainer.new()
	_grid.name = "EncyclopediaGrid"
	_grid.columns = 2
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	_scroll.add_child(_grid)


func open_panel(initial_category: String = "weapon") -> void:
	var clean_cat: String = ConfigManager.normalize_equipment_category(initial_category)
	if clean_cat.is_empty():
		clean_cat = "weapon"
	visible = true
	select_category(clean_cat)


func close_panel() -> void:
	visible = false
	close_requested.emit()


func select_category(cat_id: String) -> void:
	var norm: String = ConfigManager.normalize_equipment_category(cat_id)
	_active_category = norm if not norm.is_empty() else "weapon"
	for cid in _tab_buttons.keys():
		var b: Button = _tab_buttons[cid] as Button
		if b != null:
			UIStyle2499.apply_button(b, "crimson" if str(cid) == _active_category else "dark_wood", 16)
	if _scroll != null:
		_scroll.scroll_vertical = 0
	refresh()


func get_rendered_item_count() -> int:
	return _grid.get_child_count() if _grid != null else 0


func refresh() -> void:
	if _grid == null or _is_refreshing:
		return
	_is_refreshing = true
	for ch in _grid.get_children():
		_grid.remove_child(ch)
		ch.queue_free()

	var codex: Dictionary = SaveManager.get_codex_summary()
	var owned_codex_items: Array = codex.get("items", []) as Array
	var owned_amulets: Array = codex.get("amulets", []) as Array
	var all_catalog: Array[Dictionary] = ConfigManager.get_equipment_catalog()
	var amulets_total: int = maxi(ConfigManager.get_amulet_catalog().size(), 1)
	var altar_pct: float = float(codex.get("amulet_altar_bonus_pct", 0.0)) * 100.0

	_title_lbl.text = "สมุดสารานุกรม 2499 (%d ชิ้น)" % all_catalog.size()
	_summary_lbl.text = "สะสมแล้ว %d/%d ชิ้น • แตะที่ไอเทมใดก็ได้เพื่อดูสเตตัส ร่าง 5 ดาว พุทธคุณ แหล่งดรอป และหลอมเศษ!" % [
		owned_codex_items.size(),
		all_catalog.size(),
	]

	_altar_banner.visible = (_active_category == "amulet")
	_altar_banner_lbl.text = "หิ้งพระไม้สัก 2499: บูชาแล้ว %d / %d องค์  •  โบนัสถาวร +%.0f%% All-Stat (+1%% ต่อองค์ สูงสุด +25%%)" % [
		owned_amulets.size(),
		amulets_total,
		altar_pct,
	]

	# Build quick lookup of highest-star owned inventory instance per item_id
	var owned_best: Dictionary = {}
	var inv: Array = SaveManager.state.get("inventory", [])
	for entry in inv:
		if entry is Dictionary:
			var it: Dictionary = SaveManager.normalize_equipment_instance(entry as Dictionary)
			var iid: String = str(it.get("item_id", ""))
			if iid.is_empty():
				continue
			if not owned_best.has(iid) or int(it.get("star", 1)) > int((owned_best[iid] as Dictionary).get("star", 1)):
				owned_best[iid] = it

	var cat_items: Array[Dictionary] = ConfigManager.get_equipment_catalog_by_category(_active_category)
	var rar_order: Dictionary = {"C": 1, "B": 2, "A": 3, "S": 4, "LEGEND": 5, "MYTHIC": 6}
	cat_items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ra: int = int(rar_order.get(str(a.get("rarity", "C")).to_upper(), 1))
		var rb: int = int(rar_order.get(str(b.get("rarity", "C")).to_upper(), 1))
		if ra != rb:
			return ra < rb
		return str(a.get("id", "")) < str(b.get("id", ""))
	)

	for item_def in cat_items:
		var iid: String = str(item_def.get("id", ""))
		var rar: String = str(item_def.get("rarity", "C")).to_upper()
		var name_th: String = str(item_def.get("name_th", iid))
		var has_inst: bool = owned_best.has(iid)
		var is_unlocked: bool = has_inst or owned_codex_items.has(iid) or owned_amulets.has(iid)
		var best_inst: Dictionary = owned_best.get(iid, {}) as Dictionary
		var cur_sh: int = SaveManager.get_item_shard_count(iid)
		var req_sh: int = ConfigManager.get_item_shard_required_count(rar)
		var can_craft: bool = cur_sh >= req_sh
		var rar_col: Color = ConfigManager.get_rarity_color(rar)

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.mouse_filter = Control.MOUSE_FILTER_PASS
		if _active_category == "amulet":
			UIStyle2499.apply_panel(card, "wood", Color.WHITE if is_unlocked else Color(0.82, 0.78, 0.75, 1.0))
		else:
			UIStyle2499.apply_panel(card, "parchment", Color.WHITE if is_unlocked else Color(0.88, 0.85, 0.82, 1.0))
		_grid.add_child(card)

		var vb_c := VBoxContainer.new()
		vb_c.add_theme_constant_override("separation", 5)
		vb_c.mouse_filter = Control.MOUSE_FILTER_PASS
		card.add_child(vb_c)

		# Rarity & Craftable Status Header
		var top_r := HBoxContainer.new()
		top_r.mouse_filter = Control.MOUSE_FILTER_PASS
		vb_c.add_child(top_r)

		var rar_lbl := Label.new()
		rar_lbl.text = "[%s]" % rar
		rar_lbl.add_theme_font_size_override("font_size", 15)
		rar_lbl.add_theme_color_override("font_color", rar_col if _active_category == "amulet" else rar_col.darkened(0.22))
		top_r.add_child(rar_lbl)

		var sp := Control.new()
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_r.add_child(sp)

		var badge_lbl := Label.new()
		badge_lbl.add_theme_font_size_override("font_size", 14)
		if can_craft:
			badge_lbl.text = "พร้อมหลอม!"
			badge_lbl.add_theme_color_override("font_color", Color("#22c55e") if _active_category == "amulet" else Color("#15803d"))
		elif is_unlocked:
			badge_lbl.text = "ครอบครองแล้ว"
			badge_lbl.add_theme_color_override("font_color", Color("#fde047") if _active_category == "amulet" else Color("#b45309"))
		else:
			badge_lbl.text = "ยังไม่มี"
			badge_lbl.add_theme_color_override("font_color", Color("#a8a29e") if _active_category == "amulet" else Color("#78716c"))
		top_r.add_child(badge_lbl)

		# Item Icon
		var ic_center := CenterContainer.new()
		ic_center.mouse_filter = Control.MOUSE_FILTER_PASS
		vb_c.add_child(ic_center)

		var icon_path: String = str(item_def.get("icon_path", "")).strip_edges()
		if icon_path.is_empty():
			icon_path = "res://assets/items/%s/%s.webp" % [_active_category, iid]
		var tr := TextureRect.new()
		tr.texture = UIStyle2499.load_tex(icon_path)
		tr.custom_minimum_size = Vector2(78, 78)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_PASS
		tr.modulate = Color.WHITE if is_unlocked else Color(0.68, 0.64, 0.60, 0.85)
		ic_center.add_child(tr)

		# Star row if owned
		if has_inst:
			vb_c.add_child(UIStyle2499.build_star_row(int(best_inst.get("star", 1)), 5, 16, true))

		# Name
		var nm := Label.new()
		nm.text = name_th
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nm.add_theme_font_size_override("font_size", 15)
		nm.add_theme_color_override("font_color", Color("#faf6ef") if _active_category == "amulet" else Color("#1c1917"))
		vb_c.add_child(nm)

		# Shard & Drop Stage line
		var sh_lbl := Label.new()
		sh_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sh_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sh_lbl.add_theme_font_size_override("font_size", 14)
		var status_prefix: String = "เศษ" if is_unlocked else "ยังไม่มี • เศษ"
		sh_lbl.text = "%s %d/%d\n%s" % [status_prefix, cur_sh, req_sh, ConfigManager.get_item_drop_stage_label(rar).split(" (")[0]]
		sh_lbl.add_theme_color_override("font_color", Color("#fde68a") if _active_category == "amulet" else Color("#57534e"))
		vb_c.add_child(sh_lbl)

		# Tap button to open Item Detail Modal (or instant forge)
		var btn_open := Button.new()
		btn_open.custom_minimum_size = Vector2(0, 40)
		btn_open.mouse_filter = Control.MOUSE_FILTER_PASS
		btn_open.text = "หลอม / ดูรายละเอียด" if can_craft else "ดูรายละเอียด"
		UIStyle2499.apply_button(btn_open, "gold" if can_craft else ("cream" if _active_category == "amulet" else "crimson"), 15)
		var payload_item: Dictionary = best_inst if has_inst else item_def
		var is_ro: bool = not has_inst
		btn_open.pressed.connect(func() -> void:
			EventBus.open_item_detail_requested.emit({
				"item": payload_item,
				"item_id": iid,
				"read_only": is_ro,
			})
		)
		vb_c.add_child(btn_open)
	_is_refreshing = false
