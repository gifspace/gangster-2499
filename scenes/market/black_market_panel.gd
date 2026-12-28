extends Control

## Closed-Loop Black Market UI (ตลาดมืด 2499) — Patch G.
## Gems-only trading (zero real-money cash-out), unlocks at Tier 2 / Lv.10.
## All actions route through NetworkService (`market/list`, `market/buy`, `market/sell`).

signal modal_closed()

const COLOR_CRIMSON := Color("#8b1e24")
const COLOR_GOLD := Color("#b45309")
const COLOR_GOLD_BRIGHT := Color("#f59e0b")
const COLOR_CREAM := Color("#faf6ef")
const COLOR_CREAM_CARD := Color("#f3ead8")
const COLOR_DARK := Color("#1f2937")
const COLOR_MUTED := Color("#6b7280")
const COLOR_OK := Color("#15803d")
const COLOR_WARN := Color("#b91c1c")

@onready var modal_card: PanelContainer = %ModalCard
@onready var title_label: Label = %TitleLabel
@onready var subtitle_label: Label = %SubtitleLabel
@onready var btn_close: Button = %BtnClose
@onready var wallet_bar: PanelContainer = %WalletBar
@onready var wallet_label: Label = %WalletLabel
@onready var btn_tab_browse: Button = %BtnTabBrowse
@onready var btn_tab_sell: Button = %BtnTabSell
@onready var feedback_label: Label = %FeedbackLabel
@onready var content_vbox: VBoxContainer = %ContentVBox

var _active_subtab: String = "browse" # "browse" | "sell"
var _last_listings_payload: Dictionary = {}


func _ready() -> void:
	_apply_theme()
	btn_close.pressed.connect(_on_close_pressed)
	btn_tab_browse.pressed.connect(func() -> void: _select_subtab("browse"))
	btn_tab_sell.pressed.connect(func() -> void: _select_subtab("sell"))
	EventBus.currency_changed.connect(func(_c: int, _g: int) -> void:
		if visible:
			refresh_all()
	)
	EventBus.black_market_updated.connect(func() -> void:
		if visible:
			refresh_all()
	)
	refresh_all()


func open_panel() -> void:
	visible = true
	refresh_all()


func _apply_theme() -> void:
	UIStyle2499.apply_panel(modal_card, "modal")
	UIStyle2499.apply_panel(wallet_bar, "wood")
	title_label.add_theme_color_override("font_color", COLOR_CRIMSON)
	title_label.add_theme_font_size_override("font_size", 23)
	subtitle_label.add_theme_color_override("font_color", COLOR_GOLD)
	subtitle_label.add_theme_font_size_override("font_size", 15)
	wallet_label.add_theme_color_override("font_color", COLOR_CREAM)
	wallet_label.add_theme_font_size_override("font_size", 15)
	feedback_label.add_theme_color_override("font_color", COLOR_DARK)
	feedback_label.add_theme_font_size_override("font_size", 15)
	UIStyle2499.apply_button(btn_close, "dark_wood", 16)


func _select_subtab(tab_name: String) -> void:
	_active_subtab = tab_name
	refresh_all()


func refresh_all() -> void:
	var cur_gems: int = int(SaveManager.state.get("gems", 0))
	var unlocked: bool = SaveManager.is_black_market_unlocked()
	var cfg: Dictionary = ConfigManager.get_black_market_config()
	var tax_pct_int: int = int(round(float(cfg.get("tax_pct", 0.10)) * 100.0))

	wallet_label.text = "Gems: %d  |  ภาษีตลาด: %d%%  |  %s" % [
		cur_gems,
		tax_pct_int,
		"เปิดตลาดแล้ว (Closed-Loop)" if unlocked else "ล็อก (ต้อง Tier 2 หรือ Lv.10)",
	]

	UIStyle2499.apply_button(btn_tab_browse, "crimson" if _active_subtab == "browse" else "dark_wood", 16)
	UIStyle2499.apply_button(btn_tab_sell, "crimson" if _active_subtab == "sell" else "dark_wood", 16)

	for ch in content_vbox.get_children():
		ch.queue_free()

	if not unlocked:
		var lock_card := PanelContainer.new()
		UIStyle2499.apply_panel(lock_card, "parchment")
		content_vbox.add_child(lock_card)
		var l_lbl := Label.new()
		l_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l_lbl.add_theme_font_size_override("font_size", 16)
		l_lbl.add_theme_color_override("font_color", COLOR_WARN)
		l_lbl.text = "ตลาดมืด 2499 ยังล็อกอยู่!\nปลดล็อกเมื่อเลื่อนขั้นเป็น ขั้น 2 (Tier 2) หรือถึง Lv.10\n• ซื้อขายเฉพาะ Gems ในเกม (Closed-Loop)\n• ห้ามแลกเป็นเงินจริงทุกกรณี"
		lock_card.add_child(l_lbl)
		return

	if _active_subtab == "browse":
		_build_browse_view()
	else:
		_build_sell_view()


func _build_browse_view() -> void:
	_last_listings_payload = NetworkService.market_list()
	var listings_var: Variant = _last_listings_payload.get("listings", [])
	var listings: Array = listings_var as Array if listings_var is Array else []
	if listings.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "ตอนนี้ยังไม่มีของวางขายในตลาดมืด (ลองลงขายของของคุณในแท็บ 'ลงขายของฉัน')"
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.add_theme_font_size_override("font_size", 16)
		empty_lbl.add_theme_color_override("font_color", COLOR_MUTED)
		content_vbox.add_child(empty_lbl)
		return

	var cur_gems: int = int(SaveManager.state.get("gems", 0))
	for entry in listings:
		if not (entry is Dictionary):
			continue
		var listing: Dictionary = entry as Dictionary
		var lid: String = str(listing.get("listing_id", ""))
		var price_gems: int = int(listing.get("price_gems", 10))
		var item: Dictionary = listing.get("item", {}) as Dictionary
		var star_lv: int = clampi(int(item.get("star", 1)), 1, 5)
		var enh_lv: int = clampi(int(item.get("enhance", 0)), 0, 10)
		var rarity: String = str(item.get("rarity", "C")).to_upper()

		var card := PanelContainer.new()
		UIStyle2499.apply_panel(card, "parchment")
		content_vbox.add_child(card)

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 10)
		card.add_child(hbox)

		var icon_path: String = str(item.get("icon_path", "")).strip_edges()
		if not icon_path.is_empty() and ResourceLoader.exists(icon_path):
			var icon_btn := Button.new()
			icon_btn.custom_minimum_size = Vector2(62, 62)
			icon_btn.icon = load(icon_path) as Texture2D
			icon_btn.expand_icon = true
			icon_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			UIStyle2499.apply_button(icon_btn, "dark_wood", 14)
			var item_copy: Dictionary = item.duplicate(true)
			icon_btn.pressed.connect(func() -> void:
				EventBus.open_item_detail_requested.emit({
					"item": item_copy,
					"item_id": str(item_copy.get("item_id", item_copy.get("id", ""))),
					"read_only": true,
				})
			)
			hbox.add_child(icon_btn)

		var info_col := VBoxContainer.new()
		info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_col.add_theme_constant_override("separation", 3)
		hbox.add_child(info_col)

		var enh_tag: String = " +%d" % enh_lv if enh_lv > 0 else ""
		var title := Label.new()
		title.text = "[%s]%s %s" % [rarity, enh_tag, str(item.get("name_th", item.get("name", "")))]
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title.add_theme_font_size_override("font_size", 16)
		title.add_theme_color_override("font_color", COLOR_DARK)
		info_col.add_child(title)

		info_col.add_child(UIStyle2499.build_star_row(star_lv, 5, 16, false))

		var eff_stats: Dictionary = ConfigManager.compute_equipment_effective_stats(item)
		var stat_parts: PackedStringArray = PackedStringArray()
		for k in eff_stats.keys():
			stat_parts.append("%s +%d" % [str(k), int(round(float(eff_stats[k])))])
		var stat_lbl := Label.new()
		stat_lbl.text = "%s | ผู้ขาย: %s (%s)" % [
			", ".join(stat_parts),
			str(listing.get("seller_name", "")),
			str(listing.get("seller_soi", "")),
		]
		stat_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		stat_lbl.add_theme_font_size_override("font_size", 14)
		stat_lbl.add_theme_color_override("font_color", COLOR_MUTED)
		info_col.add_child(stat_lbl)

		var btn_buy := Button.new()
		btn_buy.custom_minimum_size = Vector2(106, 52)
		btn_buy.text = "ซื้อ\n%d Gems" % price_gems
		btn_buy.disabled = cur_gems < price_gems
		UIStyle2499.apply_button(btn_buy, "crimson", 15)
		btn_buy.pressed.connect(_on_buy_pressed.bind(lid))
		hbox.add_child(btn_buy)


func _build_sell_view() -> void:
	var inv: Array = SaveManager.state.get("inventory", [])
	if inv.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "คลังไอเทมว่างเปล่า (ล้วงกระเป๋าหรือหลอม Shard เพื่อหาของมาขายในตลาดมืด)"
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.add_theme_font_size_override("font_size", 16)
		empty_lbl.add_theme_color_override("font_color", COLOR_MUTED)
		content_vbox.add_child(empty_lbl)
		return

	var now_ts: int = int(Time.get_unix_time_from_system())
	for i in range(inv.size() - 1, -1, -1):
		if not (inv[i] is Dictionary):
			continue
		var item: Dictionary = SaveManager.normalize_equipment_instance(inv[i] as Dictionary)
		var uid: String = str(item.get("uid", ""))
		var rarity: String = str(item.get("rarity", "C")).to_upper()
		var star_lv: int = int(item.get("star", 1))
		var enh_lv: int = int(item.get("enhance", 0))
		var is_eq: bool = SaveManager.is_item_equipped(uid)
		var is_bound: bool = bool(item.get("bound", false))
		var is_broken: bool = SaveManager.is_item_broken(item, now_ts)
		var band: Dictionary = ConfigManager.get_black_market_price_band(rarity)
		var min_g: int = int(band.get("min_gems", 10))
		var max_g: int = int(band.get("max_gems", 50))

		var card := PanelContainer.new()
		UIStyle2499.apply_panel(card, "parchment")
		content_vbox.add_child(card)

		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 6)
		card.add_child(vb)

		var enh_tag: String = " +%d" % enh_lv if enh_lv > 0 else ""
		var status_tag: String = ""
		if is_eq:
			status_tag = " [ใส่อยู่]"
		elif is_bound:
			status_tag = " [ผูกติดไอดี]"
		elif is_broken:
			status_tag = " [ชำรุด]"

		var hdr := Label.new()
		hdr.text = "[%s]%s %s%s (ช่วงราคา %d–%d Gems)" % [
			rarity,
			enh_tag,
			str(item.get("name_th", item.get("name", ""))),
			status_tag,
			min_g,
			max_g,
		]
		hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hdr.add_theme_font_size_override("font_size", 15)
		hdr.add_theme_color_override("font_color", COLOR_WARN if (is_bound or is_broken) else COLOR_DARK)
		vb.add_child(hdr)

		vb.add_child(UIStyle2499.build_star_row(star_lv, 5, 16, false))

		var ctrl_row := HBoxContainer.new()
		ctrl_row.add_theme_constant_override("separation", 8)
		vb.add_child(ctrl_row)

		var spin := SpinBox.new()
		spin.min_value = float(min_g)
		spin.max_value = float(max_g)
		spin.step = 5.0
		spin.value = float(clampi(min_g + int((max_g - min_g) / 3), min_g, max_g))
		spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		spin.editable = not (is_eq or is_bound or is_broken)
		ctrl_row.add_child(spin)

		var btn_sell := Button.new()
		btn_sell.custom_minimum_size = Vector2(142, 44)
		btn_sell.text = "ลงขาย (หัก 10%)"
		btn_sell.disabled = is_eq or is_bound or is_broken
		UIStyle2499.apply_button(btn_sell, "gold", 15)
		btn_sell.pressed.connect(func() -> void:
			_on_sell_pressed(uid, int(spin.value))
		)
		ctrl_row.add_child(btn_sell)


func _on_buy_pressed(listing_id: String) -> void:
	var res: Dictionary = NetworkService.market_buy(listing_id)
	if bool(res.get("ok", false)):
		var it: Dictionary = res.get("item", {}) as Dictionary
		feedback_label.text = "[สำเร็จ] ซื้อ %s (%d ดาว +%d) เข้าคลังแล้ว (-%d Gems)" % [
			str(it.get("name_th", it.get("name", ""))),
			int(it.get("star", 1)),
			int(it.get("enhance", 0)),
			int(res.get("price_gems", 0)),
		]
		feedback_label.add_theme_color_override("font_color", COLOR_OK)
	else:
		feedback_label.text = "ซื้อไม่สำเร็จ: %s" % str(res.get("reason", "error"))
		feedback_label.add_theme_color_override("font_color", COLOR_WARN)
	refresh_all()


func _on_sell_pressed(item_uid: String, price_gems: int) -> void:
	var res: Dictionary = NetworkService.market_sell(item_uid, price_gems)
	if bool(res.get("ok", false)):
		feedback_label.text = "[ขายสำเร็จ] รับสุทธิ +%d Gems (ราคา %d • หักภาษี 10%% = -%d Gems)" % [
			int(res.get("net_gems", 0)),
			int(res.get("gross_gems", price_gems)),
			int(res.get("tax_gems", 0)),
		]
		feedback_label.add_theme_color_override("font_color", COLOR_OK)
	else:
		feedback_label.text = "ลงขายไม่ได้: %s" % str(res.get("reason", "error"))
		feedback_label.add_theme_color_override("font_color", COLOR_WARN)
	refresh_all()


func _on_close_pressed() -> void:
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
	btn.add_theme_stylebox_override("disabled", _make_box(COLOR_MUTED, COLOR_DARK, 6, 1))
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)
	btn.add_theme_color_override("font_disabled_color", COLOR_CREAM_CARD)
