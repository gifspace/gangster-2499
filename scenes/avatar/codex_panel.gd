extends Control

## Codex Panel (สมุดสะสม 2499) & Amulet Altar ("หิ้งพระ 2499") — Patch B + Patch D.
## Tracks unlocked items, amulets (+1% all-stat per unique amulet, capped at +25%),
## body parts, and occupations for permanent account-wide stat bonuses.

signal close_requested()

const COLOR_CRIMSON := Color("#8b1e24")
const COLOR_GOLD := Color("#b45309")
const COLOR_GOLD_BRIGHT := Color("#f59e0b")
const COLOR_CREAM := Color("#faf6ef")
const COLOR_CREAM_CARD := Color("#f3ead8")
const COLOR_DARK := Color("#1f2937")
const COLOR_MUTED := Color("#6b7280")
const COLOR_OK := Color("#15803d")
const COLOR_TEAK_WOOD := Color("#3f2314")
const COLOR_TEAK_CARD := Color("#53301c")

@onready var modal_card: PanelContainer = %ModalCard
@onready var title_label: Label = %TitleLabel
@onready var btn_tab_overview: Button = %BtnTabOverview
@onready var btn_tab_altar: Button = %BtnTabAltar
@onready var overview_box: VBoxContainer = %OverviewBox
@onready var bonus_label: Label = %BonusLabel
@onready var items_list_label: Label = %ItemsListLabel
@onready var parts_list_label: Label = %PartsListLabel
@onready var occs_list_label: Label = %OccsListLabel
@onready var altar_box: VBoxContainer = %AltarBox
@onready var altar_bonus_label: Label = %AltarBonusLabel
@onready var altar_shelf_panel: PanelContainer = %AltarShelfPanel
@onready var altar_grid: GridContainer = %AltarGrid
@onready var btn_close: Button = %BtnClose

var _active_tab: String = "overview"


func _ready() -> void:
	modal_card.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM, COLOR_GOLD, 12, 3))
	altar_shelf_panel.add_theme_stylebox_override("panel", _make_box(COLOR_TEAK_WOOD, COLOR_GOLD_BRIGHT, 8, 2))
	_setup_altar_bg()
	title_label.add_theme_color_override("font_color", COLOR_CRIMSON)
	bonus_label.add_theme_color_override("font_color", COLOR_OK)
	altar_bonus_label.add_theme_color_override("font_color", COLOR_GOLD)
	items_list_label.add_theme_color_override("font_color", COLOR_DARK)
	parts_list_label.add_theme_color_override("font_color", COLOR_DARK)
	occs_list_label.add_theme_color_override("font_color", COLOR_DARK)
	_style_btn(btn_close, COLOR_CRIMSON, COLOR_GOLD)

	btn_tab_overview.pressed.connect(func() -> void: select_tab("overview"))
	btn_tab_altar.pressed.connect(func() -> void: select_tab("altar"))
	btn_close.pressed.connect(_on_close_pressed)
	EventBus.codex_updated.connect(_on_codex_updated)
	select_tab("overview")
	refresh()


func _setup_altar_bg() -> void:
	var bg_path: String = "res://assets/bg/altar_wood_bg.webp"
	if altar_shelf_panel == null or not ResourceLoader.exists(bg_path):
		return
	var bg_tex: Texture2D = load(bg_path) as Texture2D
	if bg_tex == null:
		return
	var bg_rect := TextureRect.new()
	bg_rect.name = "AltarWoodBg"
	bg_rect.texture = bg_tex
	bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	altar_shelf_panel.add_child(bg_rect)
	altar_shelf_panel.move_child(bg_rect, 0)


func open_panel(initial_tab: String = "overview") -> void:
	visible = true
	select_tab(initial_tab)
	refresh()


func select_tab(tab_name: String) -> void:
	_active_tab = "altar" if tab_name == "altar" else "overview"
	overview_box.visible = (_active_tab == "overview")
	altar_box.visible = (_active_tab == "altar")
	_style_btn(btn_tab_overview, COLOR_CRIMSON if _active_tab == "overview" else COLOR_DARK, COLOR_GOLD)
	_style_btn(btn_tab_altar, COLOR_CRIMSON if _active_tab == "altar" else COLOR_DARK, COLOR_GOLD)


func refresh() -> void:
	var summary: Dictionary = SaveManager.get_codex_summary()
	var items_arr: Array = summary.get("items", [])
	var amulets_arr: Array = summary.get("amulets", [])
	var parts_arr: Array = summary.get("body_parts", [])
	var occs_arr: Array = summary.get("occupations", [])
	var bonus: Dictionary = summary.get("permanent_bonus", {})
	var altar_bonus_pct: float = float(summary.get("amulet_altar_bonus_pct", 0.0)) * 100.0
	var amulets_total: int = int(summary.get("amulets_total", ConfigManager.get_amulet_catalog().size()))

	bonus_label.text = "โบนัสถาวรทั้งไอดี (ทำงานแม้ไม่ได้สวมใส่):\nPWR +%d | DEF +%d | DEX +%d | AGI +%d | AURA +%d | LCK +%d\n โบนัสหิ้งพระ 2499: +%.0f%% All-Stat (สูงสุด +25%%)"% [
		roundi(float(bonus.get("PWR", 0.0))),
		roundi(float(bonus.get("DEF", 0.0))),
		roundi(float(bonus.get("DEX", 0.0))),
		roundi(float(bonus.get("AGI", 0.0))),
		roundi(float(bonus.get("AURA", 0.0))),
		roundi(float(bonus.get("LCK", 0.0))),
		altar_bonus_pct,
	]
	items_list_label.text = "ไอเทมสวมใส่: %d / %d ชิ้น\n(+1 PWR ต่อชิ้น, +1 DEX ทุก 2 ชิ้น)"% [items_arr.size(), int(summary.get("items_total", 52))]
	parts_list_label.text = "อวัยวะ/รอยสัก: %d / %d ชิ้น\n(+1 DEF ต่อชิ้น, +1 AGI ทุก 2 ชิ้น)"% [parts_arr.size(), int(summary.get("body_parts_total", 66))]
	occs_list_label.text = "อาชีพหลัก & อาชีพลับ: %d / %d อาชีพ\n(+2 AURA, +1 LCK ต่ออาชีพ)"% [occs_arr.size(), int(summary.get("occupations_total", 14))]

	altar_bonus_label.text = "หิ้งพระ 2499: ค้นพบ %d / %d องค์ — โบนัสถาวร +%.0f%% All-Stat (1%% ต่อองค์, สูงสุด 25%%)"% [
		amulets_arr.size(),
		amulets_total,
		altar_bonus_pct,
	]
	_rebuild_altar_shelf(amulets_arr)


func _rebuild_altar_shelf(discovered_ids: Array) -> void:
	for ch in altar_grid.get_children():
		ch.queue_free()

	var all_amulets: Array[Dictionary] = ConfigManager.get_amulet_catalog()
	for am_def in all_amulets:
		var aid: String = str(am_def.get("id", ""))
		var rar: String = str(am_def.get("rarity", "C")).to_upper()
		var owned: bool = discovered_ids.has(aid)
		var frame_info: Dictionary = ConfigManager.get_amulet_frame_info(rar)
		var border_col: Color = Color(str(frame_info.get("border_color", "#f59e0b"))) if owned else Color("#271810")
		var bg_col: Color = COLOR_TEAK_CARD if owned else Color("#24150d")

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _make_box(bg_col, border_col, 8, 2 if owned else 1))
		altar_grid.add_child(card)

		var m := MarginContainer.new()
		for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
			m.add_theme_constant_override(side, 6)
		card.add_child(m)

		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 3)
		m.add_child(vb)

		var am_tex: Texture2D = _load_item_texture(am_def)
		if am_tex != null:
			var icon_rect := TextureRect.new()
			icon_rect.texture = am_tex
			icon_rect.custom_minimum_size = Vector2(68, 68)
			icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon_rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			icon_rect.modulate = Color.WHITE if owned else Color(0.08, 0.05, 0.03, 0.72)
			vb.add_child(icon_rect)
		else:
			var glyph_lbl := Label.new()
			glyph_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			glyph_lbl.add_theme_font_size_override("font_size", 18)
			glyph_lbl.text = "พระแท้" if (owned and rar in ["S", "LEGEND", "MYTHIC"]) else ("พระ" if owned else "?")
			glyph_lbl.add_theme_color_override("font_color", border_col if owned else COLOR_MUTED)
			vb.add_child(glyph_lbl)

		var name_lbl := Label.new()
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_lbl.add_theme_font_size_override("font_size", 11)
		if owned:
			name_lbl.text = "[%s] %s" % [rar, str(am_def.get("name_th", aid))]
			name_lbl.add_theme_color_override("font_color", COLOR_CREAM)
		else:
			name_lbl.text = "[%s] ??? (ยังไม่ค้นพบ)" % rar
			name_lbl.add_theme_color_override("font_color", COLOR_MUTED)
		vb.add_child(name_lbl)

		var sub_lbl := Label.new()
		sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sub_lbl.add_theme_font_size_override("font_size", 10)
		if owned:
			sub_lbl.text = "%s\n%s" % [str(frame_info.get("name_th", "")), str(am_def.get("passive_desc_th", ""))]
			sub_lbl.add_theme_color_override("font_color", Color("#fde68a"))
		else:
			sub_lbl.text = "ส่องหาจากล้วง/ตีซอย/หลอม Shard"
			sub_lbl.add_theme_color_override("font_color", Color("#78716c"))
		vb.add_child(sub_lbl)


static var _item_tex_cache: Dictionary = {}


func _load_item_texture(item_def: Dictionary) -> Texture2D:
	var path: String = str(item_def.get("icon_path", "")).strip_edges()
	if path.is_empty():
		var cat: String = str(item_def.get("category", "amulet")).strip_edges()
		var iid: String = str(item_def.get("id", "")).strip_edges()
		if not iid.is_empty():
			path = "res://assets/items/%s/%s.webp" % [cat, iid]
	if path.is_empty():
		return null
	if _item_tex_cache.has(path):
		return _item_tex_cache[path] as Texture2D
	var tex: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	_item_tex_cache[path] = tex
	return tex


func _on_codex_updated(_count: int) -> void:
	if visible:
		refresh()


func _on_close_pressed() -> void:
	visible = false
	close_requested.emit()


func _make_box(bg: Color, border: Color, radius: int, border_w: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_corner_radius_all(radius)
	box.set_border_width_all(border_w)
	return box


func _style_btn(btn: Button, bg: Color, border: Color) -> void:
	btn.add_theme_stylebox_override("normal", _make_box(bg, border, 6, 1))
	btn.add_theme_stylebox_override("hover", _make_box(bg.lightened(0.12), border, 6, 1))
	btn.add_theme_stylebox_override("pressed", _make_box(bg.darkened(0.12), border, 6, 1))
	btn.add_theme_color_override("font_color", COLOR_CREAM)
