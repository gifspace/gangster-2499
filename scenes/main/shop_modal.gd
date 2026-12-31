extends Control

## Shop & Payment Modal for 2499 อันธพาลครองเมือง (Day 7).
## Data-driven from ConfigManager.get_shop_config() (game_config.json).
## Supports:
## - Tier 4 Boss Card (Real Money Only: Telegram Stars / PromptPay)
## - Custom Face Card (Real Money: Telegram Stars / PromptPay)
## - Gem Packs (for Reroll/Lock, Equip Slots 2-3, Bidding, Oliang, Safe, Megaphone, Fortune Slip)
## - Gem Utilities (instant purchase with Gems)
## - Payment via TelegramBridge.open_invoice() (Telegram Stars) & Web Checkout (PromptPay)
## - Receipt verification via ApiClient.verify_shop_receipt() -> SaveManager.apply_verified_shop_purchase()

signal modal_closed()
signal purchase_finished(receipt: Dictionary)

const COLOR_CRIMSON := Color("#8b1e24")
const COLOR_GOLD := Color("#b45309")
const COLOR_GOLD_BRIGHT := Color("#d97706")
const COLOR_CREAM := Color("#faf6ef")
const COLOR_CREAM_CARD := Color("#f3ead8")
const COLOR_DARK := Color("#1f2937")
const COLOR_OK := Color("#15803d")
const COLOR_STARS := Color("#0284c7")
const COLOR_PROMPTPAY := Color("#0f766e")

@onready var modal_card: PanelContainer = %ModalCard
@onready var title_label: Label = %TitleLabel
@onready var subtitle_label: Label = %SubtitleLabel
@onready var close_button: Button = %CloseButton
@onready var wallet_bar: PanelContainer = %WalletBar
@onready var wallet_gems_label: Label = %WalletGemsLabel
@onready var tg_status_label: Label = %TgStatusLabel
@onready var status_label: Label = %StatusLabel
@onready var pending_verify_panel: PanelContainer = %PendingVerifyPanel
@onready var pending_info_label: Label = %PendingInfoLabel
@onready var pending_verify_btn: Button = %PendingVerifyBtn
@onready var items_vbox: VBoxContainer = %ItemsVBox

var _pending_promptpay_invoice: Dictionary = {}
var _megaphone_input: LineEdit = null
var _last_receipt: Dictionary = {}


func _ready() -> void:
	_apply_theme()
	close_button.pressed.connect(_on_close_pressed)
	pending_verify_btn.pressed.connect(_on_verify_pending_promptpay_pressed)
	EventBus.currency_changed.connect(_on_currency_changed)
	EventBus.shop_purchase_completed.connect(_on_shop_purchase_completed)
	EventBus.cash_sinks_updated.connect(refresh_all)
	refresh_all()


func _apply_theme() -> void:
	UIStyle2499.apply_panel(modal_card, "modal")
	UIStyle2499.apply_panel(wallet_bar, "wood")
	pending_verify_panel.add_theme_stylebox_override("panel", _make_box(Color("#fef3c7"), COLOR_GOLD_BRIGHT, 8, 2))

	title_label.add_theme_color_override("font_color", COLOR_CRIMSON)
	title_label.add_theme_font_size_override("font_size", 22)
	subtitle_label.add_theme_color_override("font_color", COLOR_GOLD)
	subtitle_label.add_theme_font_size_override("font_size", 15)
	wallet_gems_label.add_theme_color_override("font_color", COLOR_CREAM)
	wallet_gems_label.add_theme_font_size_override("font_size", 16)
	tg_status_label.add_theme_color_override("font_color", Color("#fde68a"))
	tg_status_label.add_theme_font_size_override("font_size", 15)
	status_label.add_theme_color_override("font_color", COLOR_DARK)
	status_label.add_theme_font_size_override("font_size", 15)
	pending_info_label.add_theme_color_override("font_color", COLOR_DARK)
	pending_info_label.add_theme_font_size_override("font_size", 15)

	UIStyle2499.apply_button(close_button, "crimson", 16)
	UIStyle2499.apply_button(pending_verify_btn, "gold", 16)


func _make_box(bg: Color, border: Color, radius: int, border_w: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_corner_radius_all(radius)
	box.set_border_width_all(border_w)
	return box


func _style_button(btn: Button, bg: Color, _border: Color, _text_col: Color) -> void:
	var variant: String = "crimson"
	if bg == COLOR_GOLD or bg == COLOR_GOLD_BRIGHT or bg == COLOR_PROMPTPAY:
		variant = "gold"
	elif bg == COLOR_DARK or bg == Color("#4b5563"):
		variant = "dark_wood"
	elif bg == COLOR_CREAM or bg == COLOR_CREAM_CARD:
		variant = "cream"
	UIStyle2499.apply_button(btn, variant)


func refresh_all() -> void:
	_refresh_wallet()
	_rebuild_catalog()


func _refresh_wallet() -> void:
	var cash: int = int(SaveManager.state.get("cash", 0))
	var gems: int = int(SaveManager.state.get("gems", 0))
	wallet_gems_label.text = "Gems: %d | Cash: %d"% [gems, cash]

	var tg_bridge: Node = get_node_or_null("/root/TelegramBridge")
	var tg_info: Dictionary = tg_bridge.call("get_user_summary") if (tg_bridge != null and tg_bridge.has_method("get_user_summary")) else {}
	var uname: String = str(tg_info.get("username", ""))
	if bool(tg_info.get("is_telegram", false)):
		tg_status_label.text = "TG: @%s" % (uname if not uname.is_empty() else str(tg_info.get("user_id", "")))
	else:
		tg_status_label.text = "บัญชี: เว็บ 2499"


func _rebuild_catalog() -> void:
	for child in items_vbox.get_children():
		child.queue_free()
	_megaphone_input = null

	# 0. Patch G: Closed-Loop Black Market Entry (unlocks Tier 2 / Lv.10)
	var bm_unlocked: bool = SaveManager.is_black_market_unlocked()
	var btn_bm := Button.new()
	btn_bm.custom_minimum_size = Vector2(0, 48)
	btn_bm.add_theme_font_size_override("font_size", 14)
	btn_bm.text = "เข้าสู่ ตลาดมืด 2499 (ซื้อขายด้วย Gems • ภาษี 10%)" if bm_unlocked else "ตลาดมืด 2499 (ปลดล็อกที่ Tier 2 หรือ Lv.10)"
	_style_button(btn_bm, Color("#581c87") if bm_unlocked else Color("#4b5563"), Color("#FACC15"), COLOR_CREAM)
	btn_bm.pressed.connect(func() -> void:
		visible = false
		EventBus.open_black_market_requested.emit()
	)
	items_vbox.add_child(btn_bm)

	# 0.5 Patch L: ร้านโชห่วยปากซอย (Cash Buff Shop — moved cleanly from ลูกน้อง tab)
	_add_section_header("ร้านโชห่วยปากซอย (ซื้อบัฟด้วย Cash)")
	_add_corner_shop_buffs_section()

	# 0.6 Patch H/N: ร้านหินตีบวก & ตั๋วล้วง (C/B/A ด้วย Cash รายวัน + หิน S ด้วย Gems)
	_add_section_header("ร้านหินตีบวก & ตั๋วล้วง (Cash รายวัน • หิน S ด้วย Gems)")
	for cash_item in SaveManager.get_daily_cash_shop_status():
		_add_daily_cash_shop_card(cash_item)

	# 1. VIP Real-Money Cards (Tier 4 Boss Card + Custom Face Card)
	_add_section_header("บัตรพิเศษเจ้าพ่อ (เงินจริง / Telegram Stars & PromptPay)")
	for item in ConfigManager.get_shop_real_money_items():
		_add_real_money_card(item)

	# 2. Gem Packs
	_add_section_header("ร้านเพชร & แพ็ก Gems (รีโรล/ล็อค • ช่องอุปกรณ์ 2–3 • บิดดิ้ง)")
	for pack in ConfigManager.get_shop_gem_packs():
		_add_real_money_card(pack)

	# 3. Gem Utilities (Oliang, Safe, Megaphone, Secret Fortune Slip)
	_add_section_header("ของใช้ซอยด้วย Gems (กดซื้อใช้ทันที)")
	for util in ConfigManager.get_shop_gem_utilities():
		_add_gem_utility_card(util)


func _add_section_header(text: String) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", COLOR_CRIMSON)
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	items_vbox.add_child(lbl)


func _add_real_money_card(item: Dictionary) -> void:
	var item_id: String = str(item.get("id", ""))
	var is_owned: bool = _is_one_time_item_owned(item_id)
	var is_paid_only: bool = bool(item.get("paid_only", false))

	var card := PanelContainer.new()
	var border_col: Color = COLOR_GOLD_BRIGHT if is_paid_only else COLOR_GOLD
	card.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM_CARD, border_col, 8, 2))
	items_vbox.add_child(card)

	var margin := MarginContainer.new()
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		margin.add_theme_constant_override(side, 10)
	card.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	margin.add_child(vbox)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 6)
	vbox.add_child(top_row)

	var name_lbl := Label.new()
	name_lbl.text = str(item.get("name", item_id))
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.add_theme_font_size_override("font_size", 15)
	name_lbl.add_theme_color_override("font_color", COLOR_DARK)
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top_row.add_child(name_lbl)

	var badge_text: String = "[OK] มีแล้ว" if is_owned else str(item.get("badge", ""))
	if not badge_text.is_empty():
		var badge := Label.new()
		badge.text = "[%s]" % badge_text
		badge.add_theme_font_size_override("font_size", 11)
		badge.add_theme_color_override("font_color", COLOR_OK if is_owned else COLOR_CRIMSON)
		top_row.add_child(badge)

	var desc_lbl := Label.new()
	desc_lbl.text = str(item.get("description", ""))
	desc_lbl.add_theme_font_size_override("font_size", 12)
	desc_lbl.add_theme_color_override("font_color", Color("#4b5563"))
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(desc_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	vbox.add_child(btn_row)

	var stars_price: int = int(item.get("stars_price", 0))
	var thb_price: int = int(item.get("thb_price", 0))

	var btn_stars := Button.new()
	btn_stars.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_stars.custom_minimum_size = Vector2(0, 34)
	btn_stars.add_theme_font_size_override("font_size", 12)
	btn_stars.text = "[OK] ปลดล็อกแล้ว"if is_owned else ("%d Stars (TG)"% stars_price)
	btn_stars.disabled = is_owned
	_style_button(btn_stars, COLOR_STARS, COLOR_GOLD, COLOR_CREAM)
	btn_stars.pressed.connect(start_purchase.bind(item_id, "telegram_stars"))
	btn_row.add_child(btn_stars)

	var btn_pp := Button.new()
	btn_pp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_pp.custom_minimum_size = Vector2(0, 34)
	btn_pp.add_theme_font_size_override("font_size", 12)
	btn_pp.text = "[OK] ปลดล็อกแล้ว"if is_owned else ("฿%d PromptPay"% thb_price)
	btn_pp.disabled = is_owned
	_style_button(btn_pp, COLOR_PROMPTPAY, COLOR_GOLD, COLOR_CREAM)
	btn_pp.pressed.connect(start_purchase.bind(item_id, "promptpay"))
	btn_row.add_child(btn_pp)


func _add_gem_utility_card(util: Dictionary) -> void:
	var util_id: String = str(util.get("id", ""))
	var cost: int = int(util.get("gem_cost", 15))

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM_CARD, COLOR_MUTED_BORDER(), 8, 1))
	items_vbox.add_child(card)

	var margin := MarginContainer.new()
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		margin.add_theme_constant_override(side, 10)
	card.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	margin.add_child(vbox)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	vbox.add_child(row)

	var info_col := VBoxContainer.new()
	info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_col.add_theme_constant_override("separation", 2)
	row.add_child(info_col)

	var name_lbl := Label.new()
	var title_txt: String = str(util.get("name", util_id))
	if util_id == "anti_steal_safe" and SaveManager.is_safe_shield_active():
		var rem_min: int = int(ceil(float(SaveManager.get_safe_shield_remaining_sec()) / 60.0))
		title_txt += " [คุ้มกันเหลือ %d นาที]" % rem_min
	name_lbl.text = title_txt
	name_lbl.add_theme_font_size_override("font_size", 14)
	name_lbl.add_theme_color_override("font_color", COLOR_DARK)
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_col.add_child(name_lbl)

	var desc_lbl := Label.new()
	desc_lbl.text = str(util.get("description", ""))
	desc_lbl.add_theme_font_size_override("font_size", 11)
	desc_lbl.add_theme_color_override("font_color", Color("#4b5563"))
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_col.add_child(desc_lbl)

	var buy_btn := Button.new()
	buy_btn.custom_minimum_size = Vector2(96, 34)
	buy_btn.add_theme_font_size_override("font_size", 12)
	buy_btn.text = "%d Gems"% cost
	_style_button(buy_btn, COLOR_CRIMSON, COLOR_GOLD, COLOR_CREAM)
	buy_btn.pressed.connect(buy_gem_utility.bind(util_id))
	row.add_child(buy_btn)

	if util_id == "soi_megaphone":
		_megaphone_input = LineEdit.new()
		_megaphone_input.placeholder_text = "พิมพ์ข้อความประกาศโทรโข่ง (เว้นว่างใช้ข้อความเท่ๆ อัตโนมัติ)"
		_megaphone_input.max_length = 80
		vbox.add_child(_megaphone_input)


func COLOR_MUTED_BORDER() -> Color:
	return Color("#c4a46c")


func _is_one_time_item_owned(item_id: String) -> bool:
	if item_id == "tier4_boss_card":
		return bool(SaveManager.state.get("has_boss_card", false))
	if item_id == "custom_face_card":
		return bool(SaveManager.state.get("has_face_engraving_card", false))
	return false


## Initiates real-money checkout via Telegram Stars (openInvoice) or Web Checkout (PromptPay).
func start_purchase(product_id: String, payment_method: String) -> void:
	if _is_one_time_item_owned(product_id):
		status_label.text = "[OK] คุณมีบัตรนี้อยู่แล้ว ไม่ต้องซื้อซ้ำ!"
		return

	var item_cfg: Dictionary = ConfigManager.get_shop_item_by_id(product_id)
	if item_cfg.is_empty():
		status_label.text = "[X] ไม่พบสินค้าในระบบ (%s)" % product_id
		return

	status_label.text = "กำลังสร้างใบแจ้งหนี้ [%s]..."% str(item_cfg.get("name", product_id))
	ApiClient.create_shop_invoice(product_id, payment_method, _on_invoice_created.bind(product_id, payment_method))


func _on_invoice_created(ok: bool, response: Dictionary, product_id: String, payment_method: String) -> void:
	if not ok or not bool(response.get("ok", false)):
		status_label.text = "[X] สร้างใบแจ้งหนี้ไม่สำเร็จ กรุณาลองใหม่"
		return

	var invoice_id: String = str(response.get("invoice_id", ""))
	var tg_bridge: Node = get_node_or_null("/root/TelegramBridge")
	if payment_method == "telegram_stars":
		var invoice_url: String = str(response.get("invoice_url", ""))
		status_label.text = "เปิดหน้าต่างชำระ Telegram Stars..."
		if tg_bridge != null and tg_bridge.has_method("open_invoice"):
			tg_bridge.call("open_invoice", invoice_url, _on_telegram_invoice_closed.bind(product_id, invoice_id))
	else:
		var checkout_url: String = str(response.get("checkout_url", ""))
		if tg_bridge != null and tg_bridge.has_method("open_external_checkout"):
			tg_bridge.call("open_external_checkout", checkout_url)
		_pending_promptpay_invoice = {
			"product_id": product_id,
			"invoice_id": invoice_id,
			"checkout_url": checkout_url,
			"amount": int(response.get("amount", 0)),
		}
		pending_verify_panel.visible = true
		pending_info_label.text = "เปิดลิงก์ PromptPay (฿%d) แล้ว! โอนเสร็จกดปุ่มด้านล่างเพื่อตรวจใบเสร็จ #%s"% [
			int(response.get("amount", 0)),
			invoice_id.right(8),
		]
		status_label.text = "รอชำระผ่าน PromptPay Web Checkout..."


func _on_telegram_invoice_closed(status: String, product_id: String, invoice_id: String) -> void:
	if status != "paid":
		status_label.text = "การชำระ Telegram Stars ถูกยกเลิก (%s)"% status
		return
	status_label.text = "กำลังตรวจสอบใบเสร็จ Telegram Stars กับเซิร์ฟเวอร์..."
	ApiClient.verify_shop_receipt(product_id, invoice_id, "telegram_stars", status, _on_receipt_verified)


func _on_verify_pending_promptpay_pressed() -> void:
	verify_pending_promptpay()


func verify_pending_promptpay() -> void:
	if _pending_promptpay_invoice.is_empty():
		return
	var product_id: String = str(_pending_promptpay_invoice.get("product_id", ""))
	var invoice_id: String = str(_pending_promptpay_invoice.get("invoice_id", ""))
	status_label.text = "กำลังตรวจสอบใบเสร็จ PromptPay..."
	ApiClient.verify_shop_receipt(product_id, invoice_id, "promptpay", "paid", _on_receipt_verified)


func _on_receipt_verified(ok: bool, response: Dictionary) -> void:
	if not ok or not bool(response.get("verified", false)):
		status_label.text = "[X] ตรวจสอบใบเสร็จไม่ผ่าน กรุณาติดต่อแอดมินซอย"
		return

	var product_id: String = str(response.get("product_id", ""))
	var receipt_id: String = str(response.get("receipt_id", ""))
	var payment_method: String = str(response.get("payment_method", "telegram_stars"))
	var apply_res: Dictionary = SaveManager.apply_verified_shop_purchase(product_id, receipt_id, payment_method)
	if bool(apply_res.get("ok", false)):
		_pending_promptpay_invoice.clear()
		pending_verify_panel.visible = false
		_last_receipt = apply_res.get("receipt", {}) as Dictionary
		status_label.text = "[OK] รับสินค้า [%s] เรียบร้อย! (ตรวจใบเสร็จผ่านแล้ว)" % str(_last_receipt.get("product_name", product_id))
		purchase_finished.emit(_last_receipt)
		refresh_all()
	else:
		status_label.text = "ไม่สามารถรับสินค้าซ้ำได้ (%s)"% str(apply_res.get("reason", "error"))


func buy_gem_utility(util_id: String) -> Dictionary:
	var res: Dictionary = {}
	match util_id:
		"oliang_drink":
			res = SaveManager.buy_oliang_energy_drink()
		"anti_steal_safe":
			res = SaveManager.buy_anti_steal_safe()
		"soi_megaphone":
			var msg: String = _megaphone_input.text if _megaphone_input != null else ""
			res = SaveManager.buy_soi_megaphone(msg)
			if bool(res.get("ok", false)) and _megaphone_input != null:
				_megaphone_input.text = ""
		"secret_fortune_slip":
			res = SaveManager.buy_secret_fortune_hint()
		_:
			res = {"ok": false, "reason": "unknown_utility"}

	if bool(res.get("ok", false)):
		var hint_extra: String = (" — คำใบ้: %s" % str(res.get("hint", ""))) if res.has("hint") else ""
		status_label.text = "[OK] ซื้อและใช้งานสำเร็จ!%s" % hint_extra
		refresh_all()
	else:
		var reason: String = str(res.get("reason", "error"))
		if reason == "not_enough_gems" or reason == "insufficient_gems":
			status_label.text = "Gems ไม่พอ! กดเติมแพ็ก Gems ด้านบนได้เลย"
		else:
			status_label.text = "ไม่สามารถซื้อได้ (%s)"% reason
	return res


func get_last_receipt() -> Dictionary:
	return _last_receipt.duplicate(true)


func _on_currency_changed(_cash: int, _gems: int) -> void:
	_refresh_wallet()


func _on_shop_purchase_completed(_receipt: Dictionary) -> void:
	refresh_all()


func _on_close_pressed() -> void:
	modal_closed.emit()
	queue_free()


func _add_daily_cash_shop_card(item: Dictionary) -> void:
	var item_id: String = str(item.get("id", ""))
	var name_th: String = str(item.get("name_th", item_id))
	var desc_th: String = str(item.get("desc_th", ""))
	var icon_path: String = str(item.get("icon_path", ""))
	var currency: String = str(item.get("currency", "cash")).strip_edges().to_lower()
	var is_gem_item: bool = (currency == "gems")
	var price: int = int(item.get("gem_cost", 15)) if is_gem_item else int(item.get("current_cash_cost", 1500))
	var bought: int = int(item.get("bought_today", 0))
	var limit: int = int(item.get("daily_limit", 1))
	var rem: int = int(item.get("remaining_today", 0))
	var sold_out: bool = bool(item.get("sold_out", false))

	var card := PanelContainer.new()
	card.name = "DailyCashCard_%s" % item_id
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var border_col: Color = Color("#9333ea") if is_gem_item else COLOR_GOLD_BRIGHT
	var bg_col: Color = Color("#fef9c3") if is_gem_item else COLOR_CREAM_CARD
	card.add_theme_stylebox_override("panel", _make_box(bg_col, border_col, 8, 2))
	items_vbox.add_child(card)

	var pad := MarginContainer.new()
	for s in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		pad.add_theme_constant_override(s, 8)
	card.add_child(pad)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	pad.add_child(row)

	if not icon_path.is_empty() and ResourceLoader.exists(icon_path):
		var ic := TextureRect.new()
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.custom_minimum_size = Vector2(44, 44)
		ic.texture = load(icon_path) as Texture2D
		row.add_child(ic)

	var info_vb := VBoxContainer.new()
	info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vb.add_theme_constant_override("separation", 2)
	row.add_child(info_vb)

	var title_lb := Label.new()
	if is_gem_item and limit <= 0:
		title_lb.text = "%s [ร้าน Gems]" % name_th
	else:
		title_lb.text = "%s (%d/%d วันนี้)" % [name_th, bought, limit]
	title_lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_lb.add_theme_font_size_override("font_size", 15)
	title_lb.add_theme_color_override("font_color", Color("#6b21a8") if is_gem_item else COLOR_DARK)
	info_vb.add_child(title_lb)

	var desc_lb := Label.new()
	if is_gem_item and limit <= 0:
		desc_lb.text = "%s • ซื้อได้ตลอด (ไม่จำกัด)" % desc_th
	else:
		desc_lb.text = "%s • คงเหลือ %d ครั้ง" % [desc_th, rem]
	desc_lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lb.add_theme_font_size_override("font_size", 13)
	desc_lb.add_theme_color_override("font_color", Color("#57534e"))
	info_vb.add_child(desc_lb)

	var btn := Button.new()
	btn.name = "BtnBuyDaily_%s" % item_id
	btn.custom_minimum_size = Vector2(118, 44)
	btn.disabled = sold_out
	if sold_out:
		btn.text = "หมดวันนี้"
	elif is_gem_item:
		btn.text = "%d Gems" % price
	else:
		btn.text = "%s Cash" % UIStyle2499.format_cash_compact(price)
	var btn_variant: String = "dark_wood" if sold_out else ("crimson" if is_gem_item else "gold")
	UIStyle2499.apply_button(btn, btn_variant, 14)
	btn.pressed.connect(func() -> void:
		var res: Dictionary = NetworkService.buy_daily_cash_shop_item(item_id)
		if bool(res.get("ok", false)):
			if str(res.get("currency", currency)) == "gems":
				status_label.text = "ซื้อ %s สำเร็จ! (-%d Gems • มีหิน S รวม %d ก้อน)" % [
					str(res.get("name_th", name_th)),
					int(res.get("gems_spent", price)),
					SaveManager.get_enhance_stone_count("S"),
				]
			else:
				status_label.text = "ซื้อ %s สำเร็จ! (-%d Cash • เหลือ %d/%d วันนี้)" % [
					str(res.get("name_th", name_th)),
					int(res.get("cash_spent", price)),
					int(res.get("remaining_today", 0)),
					int(res.get("daily_limit", limit)),
				]
			status_label.add_theme_color_override("font_color", COLOR_OK)
		else:
			status_label.text = str(res.get("message_th", "ไม่สามารถซื้อได้ในขณะนี้"))
			status_label.add_theme_color_override("font_color", COLOR_CRIMSON)
		refresh_all()
	)
	row.add_child(btn)


func _add_corner_shop_buffs_section() -> void:
	var card := PanelContainer.new()
	card.name = "CornerShopBuffsCard"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM_CARD, COLOR_GOLD_BRIGHT, 8, 2))
	items_vbox.add_child(card)

	var pad := MarginContainer.new()
	for s in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		pad.add_theme_constant_override(s, 8)
	card.add_child(pad)

	var grid := GridContainer.new()
	grid.name = "CornerShopBuffsGrid"
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	pad.add_child(grid)

	var eff_desc_map: Dictionary = {
		"oliang_cold": "ลด CD ล้วง -15% (10 นาที)",
		"american_fried_rice": "EXP กิจกรรม +20% (15 นาที)",
		"tiger_balm": "หายเจ็บทันที!",
		"milk_toast": "ป็อปอัปเงินถี่ +25% (10 นาที)",
	}
	var cur_cash: int = int(SaveManager.state.get("cash", 0))
	for bcfg in ConfigManager.get_corner_shop_buffs():
		var bid: String = str(bcfg.get("id", ""))
		var bname: String = str(bcfg.get("name", bid))
		var bcost: int = int(bcfg.get("cash_cost", 0))
		var rem: int = int(ceil(SaveManager.get_corner_shop_buff_remaining(bid)))

		var btn := Button.new()
		btn.name = "BtnCornerBuff_%s" % bid
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 52)
		var sub_txt: String = "เหลือ %ds" % rem if rem > 0 else str(eff_desc_map.get(bid, ""))
		btn.text = "%s (%s$)\n%s" % [bname, UIStyle2499.format_cash_compact(bcost), sub_txt]
		btn.disabled = cur_cash < bcost and rem <= 0
		UIStyle2499.apply_button(btn, "blue" if rem > 0 else "gold", 12)
		btn.pressed.connect(func() -> void:
			var res: Dictionary = SaveManager.buy_corner_shop_buff(bid)
			if bool(res.get("ok", false)):
				status_label.text = "[OK] ซื้อ %s สำเร็จ! (-%d Cash)" % [bname, bcost]
				status_label.add_theme_color_override("font_color", COLOR_OK)
			else:
				status_label.text = "Cash ไม่พอซื้อ %s (ต้องใช้ %d$)" % [bname, bcost]
				status_label.add_theme_color_override("font_color", COLOR_CRIMSON)
			refresh_all()
		)
		grid.add_child(btn)
