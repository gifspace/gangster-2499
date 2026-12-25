extends Control

## Amulet 10x Loupe Inspection Cutscene (กล้องส่องพระ 10x — Patch D).
## Plays a 1.5s interactive/auto cutscene whenever the player obtains an S / LEGEND / MYTHIC amulet:
##   1. Circular 10x Jeweler's Loupe glides & zooms over the amulet silhouette with warm retro light rays.
##   2. Golden flash reveals the framed amulet + rarity badge + frame style + Thai passive description.
##   3. Auto-posts to Soi Central Chat via NetworkService.post_amulet_reveal_chat().
##   4. Includes "แชร์อวดพระลงเฟส / Telegram" buttons wired to ShareManager (with daily share reward hook).

signal inspection_revealed(item_data: Dictionary)
signal modal_closed()

const COLOR_CRIMSON := Color("#8b1e24")
const COLOR_GOLD := Color("#b45309")
const COLOR_GOLD_BRIGHT := Color("#f59e0b")
const COLOR_CREAM := Color("#faf6ef")
const COLOR_DARK := Color("#1f2937")
const COLOR_OK := Color("#15803d")

@onready var modal_card: PanelContainer = %ModalCard
@onready var header_label: Label = %HeaderLabel
@onready var stage_panel: Panel = %StagePanel
@onready var light_rays: ColorRect = %LightRays
@onready var amulet_frame_box: PanelContainer = %AmuletFrameBox
@onready var amulet_glyph_label: Label = %AmuletGlyphLabel
@onready var loupe_ring: PanelContainer = %LoupeRing
@onready var flash_rect: ColorRect = %FlashRect
@onready var rarity_badge_label: Label = %RarityBadgeLabel
@onready var amulet_name_label: Label = %AmuletNameLabel
@onready var frame_style_label: Label = %FrameStyleLabel
@onready var passive_desc_label: Label = %PassiveDescLabel
@onready var chat_log_status_label: Label = %ChatLogStatusLabel
@onready var share_row: HBoxContainer = %ShareRow
@onready var btn_share_fb: Button = %BtnShareFB
@onready var btn_share_tg: Button = %BtnShareTG
@onready var btn_close: Button = %BtnClose

var _current_item: Dictionary = {}
var _is_revealed: bool = false
var _cutscene_tween: Tween = null
var _amulet_icon_rect: TextureRect = null


func _ready() -> void:
	_setup_amulet_icon_rect()
	_apply_theme()
	btn_share_fb.pressed.connect(_on_share_facebook_pressed)
	btn_share_tg.pressed.connect(_on_share_telegram_pressed)
	btn_close.pressed.connect(_on_close_pressed)


func _setup_amulet_icon_rect() -> void:
	if amulet_frame_box == null or _amulet_icon_rect != null:
		return
	_amulet_icon_rect = TextureRect.new()
	_amulet_icon_rect.custom_minimum_size = Vector2(88, 88)
	_amulet_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_amulet_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_amulet_icon_rect.visible = false
	amulet_frame_box.add_child(_amulet_icon_rect)

	var loupe_path: String = "res://assets/ui/loupe_10x.webp"
	if loupe_ring != null and ResourceLoader.exists(loupe_path):
		var l_tex: Texture2D = load(loupe_path) as Texture2D
		if l_tex != null:
			var l_lbl: Label = loupe_ring.get_node_or_null("LoupeLabel") as Label
			if l_lbl != null:
				l_lbl.visible = false
			var l_icon := TextureRect.new()
			l_icon.texture = l_tex
			l_icon.custom_minimum_size = Vector2(80, 80)
			l_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			l_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			l_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			loupe_ring.add_child(l_icon)


func _load_item_texture(item_data: Dictionary) -> Texture2D:
	var path: String = str(item_data.get("icon_path", "")).strip_edges()
	if path.is_empty():
		var cat: String = str(item_data.get("category", "amulet")).strip_edges()
		var iid: String = str(item_data.get("id", "")).strip_edges()
		if not iid.is_empty():
			path = "res://assets/items/%s/%s.webp" % [cat, iid]
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


func _apply_theme() -> void:
	modal_card.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM, COLOR_GOLD_BRIGHT, 14, 3))
	stage_panel.add_theme_stylebox_override("panel", _make_box(Color("#291d14"), COLOR_GOLD_BRIGHT, 10, 2))
	loupe_ring.add_theme_stylebox_override("panel", _make_box(Color(1.0, 0.94, 0.72, 0.22), Color("#fde047"), 48, 4))

	header_label.add_theme_color_override("font_color", COLOR_CRIMSON)
	amulet_name_label.add_theme_color_override("font_color", COLOR_CRIMSON)
	frame_style_label.add_theme_color_override("font_color", COLOR_GOLD)
	passive_desc_label.add_theme_color_override("font_color", COLOR_DARK)
	chat_log_status_label.add_theme_color_override("font_color", COLOR_OK)

	_style_button(btn_share_fb, Color("#1877f2"), COLOR_GOLD, COLOR_CREAM)
	_style_button(btn_share_tg, Color("#0284c7"), COLOR_GOLD, COLOR_CREAM)
	_style_button(btn_close, COLOR_CRIMSON, COLOR_GOLD_BRIGHT, COLOR_CREAM)


func open_for_amulet(item_data: Dictionary, auto_post_chat: bool = true) -> Dictionary:
	if item_data.is_empty():
		return {"ok": false, "reason": "empty_item"}

	_current_item = item_data.duplicate(true)
	_is_revealed = false
	visible = true

	var rarity: String = str(_current_item.get("rarity", "S")).strip_edges().to_upper()
	var name_th: String = str(_current_item.get("name_th", _current_item.get("name", "พระเครื่องพิมพ์นิยม")))
	var frame_info: Dictionary = ConfigManager.get_amulet_frame_info(rarity)
	var frame_name: String = str(frame_info.get("name_th", "กรอบทองคำแท้"))
	var passive_desc: String = str(_current_item.get("passive_desc_th", "พุทธคุณแคล้วคลาด 2499"))

	# Pre-reveal silhouette state
	header_label.text = "กล้องส่องพระ 10x — กำลังส่องพิมพ์..."
	var am_tex: Texture2D = _load_item_texture(_current_item)
	if _amulet_icon_rect != null and am_tex != null:
		_amulet_icon_rect.texture = am_tex
		_amulet_icon_rect.modulate = Color(0.06, 0.04, 0.03, 0.90)
		_amulet_icon_rect.visible = true
		amulet_glyph_label.visible = false
	else:
		if _amulet_icon_rect != null:
			_amulet_icon_rect.visible = false
		amulet_glyph_label.visible = true
		amulet_glyph_label.text = "?"
	amulet_frame_box.add_theme_stylebox_override("panel", _make_box(Color("#111827"), Color("#6b7280"), 14, 3))
	rarity_badge_label.text = "กำลังตรวจเนื้อพระ 2499..."
	rarity_badge_label.add_theme_color_override("font_color", COLOR_GOLD)
	amulet_name_label.text = "???"
	frame_style_label.text = ""
	passive_desc_label.text = "กำลังซูมส่องมวลสารและรอยจาร..."
	chat_log_status_label.text = ""
	share_row.visible = false
	btn_close.text = "ข้ามอนิเมชัน / ดูผลเลย"
	flash_rect.color = Color(1.0, 0.94, 0.6, 0.0)
	light_rays.color = Color(0.98, 0.78, 0.25, 0.22)

	# Auto-post Soi Central Chat via NetworkService immediately so headless & live flows always log it,
	# but wait until _reveal_now() to display the amulet name on screen so the cutscene isn't spoiled.
	var chat_res: Dictionary = {}
	if auto_post_chat:
		chat_res = NetworkService.post_amulet_reveal_chat(_current_item)
	_current_item["_pending_chat_msg"] = str(chat_res.get("message", ""))
	chat_log_status_label.text = "กำลังตรวจสอบประวัติพระเครื่อง..." if auto_post_chat else ""

	# Start 1.5s 10x Loupe glide & zoom cutscene
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", "loupe_shimmer")
	if _cutscene_tween != null and _cutscene_tween.is_valid():
		_cutscene_tween.kill()

	loupe_ring.visible = true
	loupe_ring.position = Vector2(36.0, 62.0)
	loupe_ring.scale = Vector2(0.85, 0.85)
	_cutscene_tween = create_tween()
	_cutscene_tween.tween_property(loupe_ring, "position", Vector2(210.0, 44.0), 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_cutscene_tween.parallel().tween_property(loupe_ring, "scale", Vector2(1.18, 1.18), 0.55)
	_cutscene_tween.parallel().tween_property(light_rays, "color:a", 0.45, 0.55)
	_cutscene_tween.tween_property(loupe_ring, "position", Vector2(142.0, 38.0), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_cutscene_tween.parallel().tween_property(loupe_ring, "scale", Vector2(1.38, 1.38), 0.55)
	_cutscene_tween.tween_property(flash_rect, "color:a", 0.92, 0.18)
	_cutscene_tween.tween_callback(_reveal_now.bind(rarity, name_th, frame_info, frame_name, passive_desc))
	_cutscene_tween.tween_property(flash_rect, "color:a", 0.0, 0.22)

	return {"ok": true, "item": _current_item, "chat": chat_res}


func _reveal_now(rarity: String, name_th: String, frame_info: Dictionary, frame_name: String, passive_desc: String) -> void:
	if _is_revealed:
		return
	_is_revealed = true
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", "gacha_ssr")
	loupe_ring.visible = false
	var border_col: Color = Color(str(frame_info.get("border_color", "#f59e0b")))
	var rar_col: Color = ConfigManager.get_rarity_color(rarity)

	header_label.text = "พิมพ์นิยม! ส่องเจอของแท้ 2499!"
	if _amulet_icon_rect != null and _amulet_icon_rect.texture != null:
		_amulet_icon_rect.modulate = Color.WHITE
		_amulet_icon_rect.visible = true
		amulet_glyph_label.visible = false
	else:
		amulet_glyph_label.visible = true
		amulet_glyph_label.text = "พระแท้"
		amulet_glyph_label.add_theme_font_size_override("font_size", 20)
		amulet_glyph_label.add_theme_color_override("font_color", Color("#fde047"))
	amulet_frame_box.add_theme_stylebox_override("panel", _make_box(Color("#451a03"), border_col, 14, 4))
	rarity_badge_label.text = "[%s] พระเครื่องระดับตำนาน" % rarity
	rarity_badge_label.add_theme_color_override("font_color", rar_col)
	amulet_name_label.text = name_th
	frame_style_label.text = "กรอบพระ: %s" % frame_name
	passive_desc_label.text = "พุทธคุณ: %s" % passive_desc
	var pending_chat: String = str(_current_item.get("_pending_chat_msg", ""))
	if not pending_chat.is_empty():
		chat_log_status_label.text = "ประกาศแชตซอย: %s" % pending_chat
	share_row.visible = true
	btn_close.text = "เก็บขึ้นหิ้งพระ 2499"
	inspection_revealed.emit(_current_item)


func is_revealed() -> bool:
	return _is_revealed


func _on_share_facebook_pressed() -> void:
	var quote: String = "ฉันส่องได้ [%s] %s พิมพ์นิยม ในเกม 2499 อันธพาลครองเมือง!" % [
		str(_current_item.get("rarity", "S")),
		str(_current_item.get("name_th", _current_item.get("name", ""))),
	]
	ShareManager.share_to_facebook(quote, "amulet_inspect")
	_claim_daily_share_bonus_if_ready()


func _on_share_telegram_pressed() -> void:
	var quote: String = "ฉันส่องได้ [%s] %s พิมพ์นิยม ในเกม 2499 อันธพาลครองเมือง!" % [
		str(_current_item.get("rarity", "S")),
		str(_current_item.get("name_th", _current_item.get("name", ""))),
	]
	ShareManager.share_to_telegram(quote, "amulet_inspect")
	_claim_daily_share_bonus_if_ready()


func _claim_daily_share_bonus_if_ready() -> void:
	if SaveManager.has_method("claim_daily_share_reward"):
		var res: Dictionary = SaveManager.claim_daily_share_reward()
		if bool(res.get("ok", false)):
			chat_log_status_label.text = "แชร์อวดพระสำเร็จ! รับรางวัลแชร์รายวัน (+%d Gems)"% int(res.get("gems", 20))
			return
	chat_log_status_label.text = "แชร์อวดพระลงโซเชียลเรียบร้อยแล้ว!"


func _on_close_pressed() -> void:
	if not _is_revealed and not _current_item.is_empty():
		if _cutscene_tween != null and _cutscene_tween.is_valid():
			_cutscene_tween.kill()
		var rarity: String = str(_current_item.get("rarity", "S")).strip_edges().to_upper()
		var name_th: String = str(_current_item.get("name_th", _current_item.get("name", "พระเครื่องพิมพ์นิยม")))
		var frame_info: Dictionary = ConfigManager.get_amulet_frame_info(rarity)
		var frame_name: String = str(frame_info.get("name_th", "กรอบทองคำแท้"))
		var passive_desc: String = str(_current_item.get("passive_desc_th", "พุทธคุณแคล้วคลาด 2499"))
		flash_rect.color.a = 0.0
		_reveal_now(rarity, name_th, frame_info, frame_name, passive_desc)
		return
	visible = false
	modal_closed.emit()


func _make_box(bg: Color, border: Color, radius: int, border_w: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_corner_radius_all(radius)
	box.set_border_width_all(border_w)
	return box


func _style_button(btn: Button, bg: Color, border: Color, text_col: Color) -> void:
	btn.add_theme_stylebox_override("normal", _make_box(bg, border, 6, 1))
	btn.add_theme_stylebox_override("hover", _make_box(bg.lightened(0.12), border, 6, 1))
	btn.add_theme_stylebox_override("pressed", _make_box(bg.darkened(0.12), border, 6, 1))
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)
