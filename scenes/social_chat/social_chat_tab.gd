extends Control

## Social Chat Tab for 2499 อันธพาลครองเมือง (Day 6).
## 3 Sub-Tabs:
##  1. แชตกลาง (100-member Soi chat + Auto-Log live broadcasts, NO AI, instant Action buttons)
##  2. บัญชีแค้น & ค่าหัวคนรวย (Top 3 unbanked rich targets + +15% revenge buff + counter-catch)
##  3. ตลาดประมูลซื้อตัว (Bidding War with 60m countdown, Cash+Gems offer, highest-value credit)
## Includes Player Profile modal with Report button & admin/boss hide_custom_face flag.

const COLOR_CRIMSON := Color("#8b1e24")
const COLOR_GOLD := Color("#b45309")
const COLOR_CREAM := Color("#faf6ef")
const COLOR_CREAM_CARD := Color("#f3ead8")
const COLOR_STAGE_BG := Color("#e7dcc6")
const COLOR_DARK := Color("#1f2937")
const COLOR_MUTED := Color("#6b7280")
const COLOR_OK := Color("#15803d")
const COLOR_WARN := Color("#b91c1c")

@onready var header_card: PanelContainer = %HeaderCard
@onready var header_title_label: Label = %HeaderTitleLabel
@onready var header_sub_label: Label = %HeaderSubLabel
@onready var btn_api_mode: Button = %BtnApiMode
@onready var btn_sub_chat: Button = %BtnSubChat
@onready var btn_sub_revenge: Button = %BtnSubRevenge
@onready var btn_sub_bidding: Button = %BtnSubBidding
@onready var toast_label: Label = %ToastLabel

@onready var chat_panel: VBoxContainer = %ChatPanel
@onready var chat_feed_list: VBoxContainer = %ChatFeedList
@onready var chat_input_bar: PanelContainer = %ChatInputBar
@onready var chat_input: LineEdit = %ChatInput
@onready var btn_send_chat: Button = %BtnSendChat

@onready var revenge_bounty_panel: ScrollContainer = %RevengeBountyPanel
@onready var rich_bounty_card: PanelContainer = %RichBountyCard
@onready var rich_title_label: Label = %RichTitleLabel
@onready var rich_bounty_list: VBoxContainer = %RichBountyList
@onready var revenge_card: PanelContainer = %RevengeCard
@onready var rev_title_label: Label = %RevTitleLabel
@onready var revenge_list: VBoxContainer = %RevengeList

@onready var bidding_panel: ScrollContainer = %BiddingPanel
@onready var top_value_banner: PanelContainer = %TopValueBanner
@onready var top_value_title: Label = %TopValueTitle
@onready var top_value_detail: Label = %TopValueDetail
@onready var btn_open_new_bid: Button = %BtnOpenNewBid
@onready var bidding_list: VBoxContainer = %BiddingList

@onready var bidding_offer_overlay: ColorRect = %BiddingOfferOverlay
@onready var bid_modal_panel: PanelContainer = %BidModalPanel
@onready var bid_modal_title: Label = %BidModalTitle
@onready var bid_target_info_label: Label = %BidTargetInfoLabel
@onready var cash_offer_label: Label = %CashOfferLabel
@onready var spin_offer_cash: SpinBox = %SpinOfferCash
@onready var gems_offer_label: Label = %GemsOfferLabel
@onready var spin_offer_gems: SpinBox = %SpinOfferGems
@onready var bid_summary_label: Label = %BidSummaryLabel
@onready var bid_error_label: Label = %BidErrorLabel
@onready var btn_cancel_bid: Button = %BtnCancelBid
@onready var btn_confirm_bid: Button = %BtnConfirmBid

@onready var profile_overlay: ColorRect = %ProfileOverlay
@onready var profile_modal_panel: PanelContainer = %ProfileModalPanel
@onready var profile_title_label: Label = %ProfileTitleLabel
@onready var profile_stage: Panel = %ProfileStage
@onready var profile_avatar: Node2D = %ProfileAvatar
@onready var profile_info_label: Label = %ProfileInfoLabel
@onready var btn_report_face: Button = %BtnReportFace
@onready var btn_admin_hide_face: Button = %BtnAdminHideFace
@onready var btn_profile_bid: Button = %BtnProfileBid
@onready var btn_close_profile: Button = %BtnCloseProfile

var _active_sub_tab: String = "chat"
var _current_bid_target: Dictionary = {}
var _inspected_profile: Dictionary = {}
var _tick_accum: float = 0.0
var _toast_timer: float = 0.0
var _bidding_countdown_labels: Array[Dictionary] = []
var _revenge_countdown_labels: Array[Dictionary] = []
var _mounted_modals: Array[Control] = []


func _ready() -> void:
	if btn_api_mode != null:
		btn_api_mode.visible = false
	_apply_theme()
	_connect_signals()
	_setup_patch_b_chat_actions()
	_mount_chat_modals_on_top_layer()
	_select_sub_tab("chat")
	refresh_all()


func _exit_tree() -> void:
	for m in _mounted_modals:
		if m != null and is_instance_valid(m):
			m.queue_free()
	_mounted_modals.clear()


func _mount_chat_modals_on_top_layer() -> void:
	var cl: CanvasLayer = get_node_or_null("TopModalCanvasLayer") as CanvasLayer
	if cl == null:
		cl = CanvasLayer.new()
		cl.name = "TopModalCanvasLayer"
		cl.layer = 100
		add_child(cl)
	for m in [bidding_offer_overlay, profile_overlay]:
		if m != null and is_instance_valid(m):
			var was_unique: bool = m.unique_name_in_owner
			m.reparent(cl, false)
			m.owner = self
			if was_unique:
				m.unique_name_in_owner = true
			m.set_anchors_preset(Control.PRESET_FULL_RECT)
			m.z_index = 90


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			toast_label.visible = false

	_tick_accum += delta
	if _tick_accum >= 1.0:
		_tick_accum = 0.0
		_update_live_countdowns()


func _apply_theme() -> void:
	UIStyle2499.apply_panel(header_card, "parchment")
	UIStyle2499.apply_panel(chat_input_bar, "parchment")
	UIStyle2499.apply_panel(rich_bounty_card, "parchment")
	UIStyle2499.apply_panel(revenge_card, "parchment")
	UIStyle2499.apply_panel(top_value_banner, "wood")
	UIStyle2499.apply_panel(bid_modal_panel, "modal")
	UIStyle2499.apply_panel(profile_modal_panel, "modal")
	UIStyle2499.apply_panel(profile_stage, "wood")

	header_title_label.add_theme_color_override("font_color", COLOR_CRIMSON)
	header_title_label.add_theme_font_size_override("font_size", 21)
	header_sub_label.add_theme_color_override("font_color", COLOR_DARK)
	header_sub_label.add_theme_font_size_override("font_size", 15)
	toast_label.add_theme_color_override("font_color", COLOR_OK)
	toast_label.add_theme_font_size_override("font_size", 15)
	rich_title_label.add_theme_color_override("font_color", COLOR_GOLD)
	rich_title_label.add_theme_font_size_override("font_size", 19)
	rev_title_label.add_theme_color_override("font_color", COLOR_CRIMSON)
	rev_title_label.add_theme_font_size_override("font_size", 19)
	top_value_title.add_theme_color_override("font_color", Color("#fde68a"))
	top_value_title.add_theme_font_size_override("font_size", 18)
	top_value_detail.add_theme_color_override("font_color", COLOR_CREAM)
	top_value_detail.add_theme_font_size_override("font_size", 15)

	bid_modal_title.add_theme_color_override("font_color", COLOR_CRIMSON)
	bid_modal_title.add_theme_font_size_override("font_size", 21)
	bid_target_info_label.add_theme_color_override("font_color", COLOR_DARK)
	bid_target_info_label.add_theme_font_size_override("font_size", 15)
	cash_offer_label.add_theme_color_override("font_color", COLOR_DARK)
	cash_offer_label.add_theme_font_size_override("font_size", 15)
	gems_offer_label.add_theme_color_override("font_color", COLOR_DARK)
	gems_offer_label.add_theme_font_size_override("font_size", 15)
	bid_summary_label.add_theme_color_override("font_color", COLOR_GOLD)
	bid_summary_label.add_theme_font_size_override("font_size", 15)
	bid_error_label.add_theme_color_override("font_color", COLOR_WARN)
	bid_error_label.add_theme_font_size_override("font_size", 15)

	profile_title_label.add_theme_color_override("font_color", COLOR_CRIMSON)
	profile_title_label.add_theme_font_size_override("font_size", 21)
	profile_info_label.add_theme_color_override("font_color", COLOR_DARK)
	profile_info_label.add_theme_font_size_override("font_size", 15)

	UIStyle2499.apply_button(btn_send_chat, "crimson", 16)
	UIStyle2499.apply_button(btn_open_new_bid, "gold", 16)
	UIStyle2499.apply_button(btn_cancel_bid, "dark_wood", 16)
	UIStyle2499.apply_button(btn_confirm_bid, "crimson", 17)
	UIStyle2499.apply_button(btn_report_face, "crimson", 15)
	UIStyle2499.apply_button(btn_admin_hide_face, "dark_wood", 15)
	UIStyle2499.apply_button(btn_profile_bid, "gold", 16)
	UIStyle2499.apply_button(btn_close_profile, "dark_wood", 16)
	for cta in [btn_send_chat, btn_open_new_bid, btn_confirm_bid, btn_cancel_bid, btn_profile_bid, btn_close_profile]:
		cta.custom_minimum_size = Vector2(maxf(cta.custom_minimum_size.x, 78.0), 48.0)
	_sync_api_mode_button()


func _make_box(bg: Color, border: Color, radius: int, border_w: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_corner_radius_all(radius)
	box.set_border_width_all(border_w)
	return box


func _style_button(btn: Button, bg: Color, _border: Color, _text_col: Color) -> void:
	var variant: String = "crimson"
	if bg == COLOR_GOLD or bg == Color("#d97706") or bg == Color("#b45309"):
		variant = "gold"
	elif bg == COLOR_DARK or bg == Color("#1f2937"):
		variant = "dark_wood"
	elif bg == COLOR_CREAM or bg == COLOR_CREAM_CARD:
		variant = "cream"
	UIStyle2499.apply_button(btn, variant)


func _connect_signals() -> void:
	btn_api_mode.pressed.connect(_on_toggle_api_mode_pressed)
	btn_sub_chat.pressed.connect(_select_sub_tab.bind("chat"))
	btn_sub_revenge.pressed.connect(_select_sub_tab.bind("revenge"))
	btn_sub_bidding.pressed.connect(_select_sub_tab.bind("bidding"))

	btn_send_chat.pressed.connect(_on_send_chat_pressed)
	chat_input.text_submitted.connect(_on_chat_text_submitted)

	btn_open_new_bid.pressed.connect(_on_open_new_bid_pressed)
	btn_cancel_bid.pressed.connect(_on_cancel_bid_pressed)
	btn_confirm_bid.pressed.connect(_on_confirm_bid_pressed)
	spin_offer_cash.value_changed.connect(_on_offer_spin_changed)
	spin_offer_gems.value_changed.connect(_on_offer_spin_changed)

	btn_report_face.pressed.connect(_on_report_face_pressed)
	btn_admin_hide_face.pressed.connect(_on_admin_hide_face_pressed)
	btn_profile_bid.pressed.connect(_on_profile_bid_pressed)
	btn_close_profile.pressed.connect(_on_close_profile_pressed)

	EventBus.chat_feed_updated.connect(_refresh_chat_feed)
	EventBus.bidding_updated.connect(_refresh_bidding_tab)
	EventBus.revenge_list_updated.connect(_refresh_revenge_and_bounty)
	ApiClient.mock_mode_changed.connect(_on_api_mock_mode_changed)


func _select_sub_tab(sub_id: String) -> void:
	_active_sub_tab = sub_id
	chat_panel.visible = sub_id == "chat"
	revenge_bounty_panel.visible = sub_id == "revenge"
	bidding_panel.visible = sub_id == "bidding"

	var map: Dictionary = {
		"chat": btn_sub_chat,
		"revenge": btn_sub_revenge,
		"bidding": btn_sub_bidding,
	}
	for k in map.keys():
		var b: Button = map[k]
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		if str(k) == sub_id:
			UIStyle2499.apply_button(b, "crimson", 13)
		else:
			UIStyle2499.apply_button(b, "dark_wood", 13)


func refresh_all() -> void:
	var soi_id: String = str(SaveManager.state.get("soi_id", "ซอย 1"))
	var max_members: int = int(ConfigManager.get_constant("soi_max_members", 100))
	header_sub_label.text = "%s • สมาชิก %d/%d คน • ประกาศสด" % [soi_id, max_members, max_members]
	_sync_api_mode_button()
	_refresh_chat_feed()
	_refresh_revenge_and_bounty()
	_refresh_bidding_tab()


func open_bidding_offer_for_target(target_player: Dictionary) -> void:
	_select_sub_tab("bidding")
	_current_bid_target = target_player.duplicate(true)
	if _current_bid_target.is_empty():
		_current_bid_target = {
			"player_id": "rival_star_01",
			"player_name": "พี่เสือ ตลาดเก่า",
			"soi_id": "ซอย 2 ตลาดเก่า",
			"tier": 3,
			"bid_value": 12000,
			"featured_item": "โซ่เหล็กแต่ง",
			"rarity": "S",
		}
	var base_cash: int = maxi(1000, int(_current_bid_target.get("bid_value", 5000)))
	var my_cash: int = int(SaveManager.state.get("cash", 0))
	var my_gems: int = int(SaveManager.state.get("gems", 0))
	spin_offer_cash.value = float(mini(base_cash, maxi(1000, my_cash))) if my_cash >= 1000 else float(base_cash)
	spin_offer_gems.value = float(mini(25, maxi(5, my_gems))) if my_gems >= 5 else 25.0

	bid_target_info_label.text = "เป้าหมาย: %s (%s • Tier %d)\nอาวุธเด่น: [%s] %s" % [
		str(_current_bid_target.get("player_name", "")),
		str(_current_bid_target.get("soi_id", "ซอยคู่แข่ง")),
		int(_current_bid_target.get("tier", 3)),
		str(_current_bid_target.get("rarity", "S")),
		str(_current_bid_target.get("featured_item", "ไม้หน้าสาม")),
	]
	bid_error_label.visible = false
	_update_bid_summary_label()
	bidding_offer_overlay.visible = true


func _show_toast(msg: String, is_warn: bool = false) -> void:
	toast_label.text = msg
	toast_label.add_theme_color_override("font_color", COLOR_WARN if is_warn else COLOR_OK)
	toast_label.visible = true
	_toast_timer = 4.0


func _sync_api_mode_button() -> void:
	if ApiClient.MOCK_MODE:
		btn_api_mode.text = "API: MOCK"
		_style_button(btn_api_mode, COLOR_DARK, COLOR_GOLD, COLOR_CREAM)
	else:
		btn_api_mode.text = "API: LIVE"
		_style_button(btn_api_mode, COLOR_OK, COLOR_GOLD, COLOR_CREAM)


func _on_toggle_api_mode_pressed() -> void:
	ApiClient.set_mock_mode(not ApiClient.MOCK_MODE)
	_show_toast("สลับ Backend API Client เป็น %s" % ("MOCK_MODE (ออฟไลน์)" if ApiClient.MOCK_MODE else "LIVE HTTPRequest"))


func _on_api_mock_mode_changed(_is_mock: bool) -> void:
	_sync_api_mode_button()


# =============================================================================
# SUB-TAB 1: CENTRAL CHAT + AUTO-LOG
# =============================================================================

func _refresh_chat_feed() -> void:
	for child in chat_feed_list.get_children():
		child.queue_free()

	var feed: Array = SaveManager.get_social_chat_feed()
	for entry in feed:
		if not (entry is Dictionary):
			continue
		var msg: Dictionary = entry
		chat_feed_list.add_child(_build_chat_card(msg))


func _build_chat_card(msg: Dictionary) -> PanelContainer:
	var is_auto: bool = str(msg.get("type", "auto_log")) == "auto_log"
	var cat: String = str(msg.get("category", "system"))
	var bg: Color = COLOR_CREAM_CARD if is_auto else Color("#ffffff")
	var border: Color = COLOR_GOLD
	if cat == "counter_alert":
		border = COLOR_WARN
		bg = Color("#fef2f2")
	elif cat == "bidding":
		border = COLOR_GOLD
		bg = Color("#fffbeb")
	elif cat == "rare_drop" or cat == "tier_upgrade":
		border = COLOR_CRIMSON
		bg = Color("#fdf2f2")
	elif cat == "wanted_poster":
		border = COLOR_CRIMSON
		bg = Color("#f5e6c8")

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _make_box(bg, border, 8, 3 if cat == "wanted_poster" else (2 if is_auto else 1)))

	var m := MarginContainer.new()
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		m.add_theme_constant_override(side, 8)
	card.add_child(m)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	m.add_child(vbox)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 6)
	vbox.add_child(top_row)

	var sender_lbl := Label.new()
	sender_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sender_lbl.add_theme_font_size_override("font_size", 12)
	sender_lbl.add_theme_color_override("font_color", COLOR_CRIMSON if is_auto else COLOR_DARK)
	var badge: String = "[ใบประกาศจับ 2499!]" if cat == "wanted_poster" else ("[AUTO-LOG • %s]" % cat.to_upper() if is_auto else "")
	sender_lbl.text = "%s %s" % [badge, str(msg.get("sender", "นักเลงซอย 1"))]
	top_row.add_child(sender_lbl)

	var target_data: Dictionary = msg.get("target_data", {}) if msg.get("target_data", {}) is Dictionary else {}
	if not str(target_data.get("player_name", "")).is_empty():
		var prof_btn := Button.new()
		prof_btn.text = "โปรไฟล์"
		prof_btn.custom_minimum_size = Vector2(68, 24)
		prof_btn.add_theme_font_size_override("font_size", 11)
		_style_button(prof_btn, COLOR_DARK, COLOR_MUTED, COLOR_CREAM)
		prof_btn.pressed.connect(_open_profile_modal.bind(target_data))
		top_row.add_child(prof_btn)

	if cat == "wanted_poster" and not target_data.is_empty():
		var poster_box := PanelContainer.new()
		poster_box.add_theme_stylebox_override("panel", _make_box(Color("#ede0c4"), COLOR_DARK, 6, 2))
		vbox.add_child(poster_box)
		var pm := MarginContainer.new()
		for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
			pm.add_theme_constant_override(side, 6)
		poster_box.add_child(pm)
		var p_row := HBoxContainer.new()
		p_row.add_theme_constant_override("separation", 8)
		pm.add_child(p_row)
		var av_badge := PanelContainer.new()
		av_badge.custom_minimum_size = Vector2(46, 46)
		av_badge.add_theme_stylebox_override("panel", _make_box(COLOR_CRIMSON, COLOR_GOLD, 6, 2))
		var av_lbl := Label.new()
		av_lbl.text = "WANTED\nT%d" % int(target_data.get("tier", 1))
		av_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		av_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		av_lbl.add_theme_font_size_override("font_size", 10)
		av_lbl.add_theme_color_override("font_color", Color("#fde047"))
		av_badge.add_child(av_lbl)
		p_row.add_child(av_badge)
		var p_info := Label.new()
		p_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		p_info.add_theme_font_size_override("font_size", 12)
		p_info.add_theme_color_override("font_color", COLOR_CRIMSON)
		p_info.text = "ประกาศจับ: %s (%s)\nรางวัลนำจับ: +%d Cash + %d S Shard" % [
			str(target_data.get("player_name", "มือดีซอย 1")),
			str(target_data.get("soi_id", "ซอย 1")),
			int(target_data.get("bounty_cash", 600)),
			int(target_data.get("bounty_shards", 2)),
		]
		p_row.add_child(p_info)

	var body_lbl := RichTextLabel.new()
	body_lbl.bbcode_enabled = true
	body_lbl.fit_content = true
	body_lbl.scroll_active = false
	body_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body_lbl.add_theme_font_size_override("normal_font_size", 15)
	body_lbl.add_theme_color_override("default_color", COLOR_DARK)
	body_lbl.text = UIStyle2499.bbcode_replace_stars(str(msg.get("text", "")), 16)
	vbox.add_child(body_lbl)

	var action_type: String = str(msg.get("action_type", ""))
	var action_label: String = str(msg.get("action_label", ""))
	if not action_type.is_empty() and not action_label.is_empty():
		var action_row := HBoxContainer.new()
		action_row.add_theme_constant_override("separation", 6)
		vbox.add_child(action_row)

		var act_btn := Button.new()
		act_btn.text = "[%s]" % action_label
		act_btn.custom_minimum_size = Vector2(0, 30)
		act_btn.add_theme_font_size_override("font_size", 12)
		var btn_bg: Color = COLOR_CRIMSON
		if action_type == "counter_bid":
			btn_bg = COLOR_GOLD
		elif action_type == "counter_catch":
			btn_bg = COLOR_WARN
		elif action_type == "rally":
			btn_bg = COLOR_DARK
		elif action_type == "hunt_wanted":
			btn_bg = Color("#991b1b")
		_style_button(act_btn, btn_bg, COLOR_GOLD, COLOR_CREAM)
		act_btn.pressed.connect(_on_chat_action_pressed.bind(action_type, target_data))
		action_row.add_child(act_btn)

	return card


func _on_chat_action_pressed(action_type: String, target_data: Dictionary) -> void:
	match action_type:
		"revenge":
			var res: Dictionary = NetworkService.execute_revenge_attack(
				str(target_data.get("entry_id", "")),
				str(target_data.get("player_name", "คู่อริ"))
			)
			_show_toast("เอาคืนสำเร็จ (+15%% บัฟ)! ยึดคืน %d Cash"% int(res.get("loot_cash", 0)))
		"counter_catch":
			var eid: String = str(target_data.get("entry_id", ""))
			var res: Dictionary = NetworkService.execute_counter_catch(eid)
			ApiClient.counter_steal(eid)
			_show_toast("จับได้คาหนังคาเขา! ยึดเงินคืนพร้อมค่าปรับ %d Cash"% int(res.get("recovered_cash", 0)))
		"counter_bid":
			_select_sub_tab("bidding")
			var aid: String = str(target_data.get("auction_id", ""))
			if not aid.is_empty():
				var res: Dictionary = NetworkService.counter_bid_offer(aid, 2000, 10)
				if bool(res.get("ok", false)):
					ApiClient.submit_bidding_offer({"auction_id": aid, "counter": true, "add_cash": 2000, "add_gems": 10})
					_show_toast("สู้ราคาแล้ว! (+2,000 Cash +10 Gems)")
				else:
					_show_toast("เงิน/เพชรไม่พอสู้ราคา (%s) — กดเพิ่มเงินใน Debug Bar ได้" % str(res.get("reason", "")), true)
			else:
				open_bidding_offer_for_target(target_data)
		"rally":
			var tname: String = str(target_data.get("player_name", target_data.get("soi_id", "ซอยคู่แข่ง")))
			var res: Dictionary = NetworkService.execute_gang_rally(tname)
			_show_toast("ช่วยกันรุม %s สำเร็จ! รับ +%d Cash"% [tname, int(res.get("bonus_cash", 0))])
		"hunt_wanted":
			EventBus.open_tab_requested.emit("soi_patrol")
			_show_toast("กำลังออกล่าเป้าหมายค่าหัวในซอย (เวฟ 9 / บอสซอย)!")


func _on_send_chat_pressed() -> void:
	_submit_player_chat(chat_input.text)


func _on_chat_text_submitted(new_text: String) -> void:
	_submit_player_chat(new_text)


func _submit_player_chat(text: String) -> void:
	var res: Dictionary = NetworkService.post_player_chat_message(text)
	if not bool(res.get("ok", false)):
		return
	ApiClient.post_chat_message(text)
	chat_input.clear()
	_refresh_chat_feed()


# =============================================================================
# SUB-TAB 2: REVENGE LEDGER & TOP 3 RICH BOUNTY
# =============================================================================

func _refresh_revenge_and_bounty() -> void:
	for child in rich_bounty_list.get_children():
		child.queue_free()
	for child in revenge_list.get_children():
		child.queue_free()
	_revenge_countdown_labels.clear()

	var top3: Array = SaveManager.get_top_bounty_targets()
	for idx in range(top3.size()):
		if top3[idx] is Dictionary:
			rich_bounty_list.add_child(_build_bounty_card(idx + 1, top3[idx] as Dictionary))

	var ledger: Array = SaveManager.get_revenge_ledger()
	if ledger.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "ยังไม่มีบัญชีแค้นในซอย"
		empty_lbl.add_theme_color_override("font_color", COLOR_MUTED)
		revenge_list.add_child(empty_lbl)
	else:
		for entry in ledger:
			if entry is Dictionary:
				revenge_list.add_child(_build_revenge_card(entry as Dictionary))


func _build_bounty_card(rank: int, target: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _make_box(Color("#fffbeb"), COLOR_GOLD, 8, 1))
	var m := MarginContainer.new()
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		m.add_theme_constant_override(side, 8)
	card.add_child(m)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	m.add_child(vbox)

	var title := Label.new()
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", COLOR_CRIMSON)
	title.text = "#%d %s (Tier %d • %s)" % [
		rank,
		str(target.get("player_name", "")),
		int(target.get("tier", 1)),
		str(target.get("soi_id", "")),
	]
	vbox.add_child(title)

	var sub := Label.new()
	sub.add_theme_font_size_override("font_size", 12)
	sub.add_theme_color_override("font_color", COLOR_DARK)
	sub.text = "พกเงินสดยังไม่ฝากเซฟ: %d Cash | ค่าหัว: +%d Cash" % [
		int(target.get("unbanked_cash", 0)),
		int(target.get("bounty_reward", 0)),
	]
	vbox.add_child(sub)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	vbox.add_child(row)

	var btn_prof := Button.new()
	btn_prof.text = "โปรไฟล์/Report"
	btn_prof.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_prof.add_theme_font_size_override("font_size", 11)
	_style_button(btn_prof, COLOR_DARK, COLOR_MUTED, COLOR_CREAM)
	btn_prof.pressed.connect(_open_profile_modal.bind(target))
	row.add_child(btn_prof)

	var btn_steal := Button.new()
	btn_steal.text = "เอาคืน (+15%)"
	btn_steal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_steal.add_theme_font_size_override("font_size", 11)
	_style_button(btn_steal, COLOR_CRIMSON, COLOR_GOLD, COLOR_CREAM)
	btn_steal.pressed.connect(_on_bounty_attack_pressed.bind(target))
	row.add_child(btn_steal)

	var btn_bid := Button.new()
	btn_bid.text = "ขอซื้อตัว"
	btn_bid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_bid.add_theme_font_size_override("font_size", 11)
	_style_button(btn_bid, COLOR_GOLD, COLOR_CRIMSON, COLOR_CREAM)
	btn_bid.pressed.connect(open_bidding_offer_for_target.bind(target))
	row.add_child(btn_bid)

	return card


func _build_revenge_card(rec: Dictionary) -> PanelContainer:
	var now_ts: int = int(Time.get_unix_time_from_system())
	var status: String = str(rec.get("status", "active"))
	var exp_ts: int = int(rec.get("counter_expires_ts", 0))
	var can_catch: bool = status == "active" and exp_ts > now_ts

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _make_box(Color("#ffffff"), COLOR_CRIMSON if status == "active" else COLOR_MUTED, 8, 1))
	var m := MarginContainer.new()
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		m.add_theme_constant_override(side, 8)
	card.add_child(m)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	m.add_child(vbox)

	var title := Label.new()
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", COLOR_CRIMSON)
	title.text = "%s (%s • Tier %d) [%s]" % [
		str(rec.get("player_name", "")),
		str(rec.get("soi_id", "")),
		int(rec.get("tier", 1)),
		"รอเอาคืน" if status == "active" else ("จับแล้ว" if status == "caught" else "เอาคืนแล้ว"),
	]
	vbox.add_child(title)

	var detail := Label.new()
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_theme_font_size_override("font_size", 12)
	detail.add_theme_color_override("font_color", COLOR_DARK)
	detail.text = "%s • เสียไป %d Cash (เอาคืนได้บัฟ +15%%)" % [
		str(rec.get("reason", "")),
		int(rec.get("stolen_cash", 0)),
	]
	vbox.add_child(detail)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	vbox.add_child(row)

	var btn_rev := Button.new()
	btn_rev.text = "เอาคืน (+15%)"
	btn_rev.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_rev.disabled = status != "active"
	btn_rev.add_theme_font_size_override("font_size", 12)
	_style_button(btn_rev, COLOR_CRIMSON, COLOR_GOLD, COLOR_CREAM)
	btn_rev.pressed.connect(_on_chat_action_pressed.bind("revenge", {"entry_id": str(rec.get("id", "")), "player_name": str(rec.get("player_name", ""))}))
	row.add_child(btn_rev)

	if can_catch:
		var btn_catch := Button.new()
		var rem: int = maxi(0, exp_ts - now_ts)
		btn_catch.text = "จับคาหนังคาเขา! (%s)"% _format_mm_ss(rem)
		btn_catch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_catch.add_theme_font_size_override("font_size", 11)
		_style_button(btn_catch, COLOR_WARN, COLOR_GOLD, COLOR_CREAM)
		btn_catch.pressed.connect(_on_chat_action_pressed.bind("counter_catch", {"entry_id": str(rec.get("id", ""))}))
		row.add_child(btn_catch)
		_revenge_countdown_labels.append({"button": btn_catch, "expires_ts": exp_ts})

	return card


func _on_bounty_attack_pressed(target: Dictionary) -> void:
	var res: Dictionary = NetworkService.execute_revenge_attack("", str(target.get("player_name", "")))
	ApiClient.attempt_steal(str(target.get("player_id", "")), {"bounty": true})
	_show_toast("ล่าค่าหัว %s สำเร็จ! ยึดเงิน %d Cash"% [str(target.get("player_name", "")), int(res.get("loot_cash", 0))])


# =============================================================================
# SUB-TAB 3: BIDDING WAR (60-MIN COUNTDOWN + CASH/GEMS + PRESTIGE CREDIT)
# =============================================================================

func _refresh_bidding_tab() -> void:
	for child in bidding_list.get_children():
		child.queue_free()
	_bidding_countdown_labels.clear()

	var top_bid: Dictionary = SaveManager.get_highest_value_bidding()
	if top_bid.is_empty():
		top_value_detail.text = "ยังไม่มีการประมูลซื้อตัวข้ามซอย — กดปุ่มด้านล่างเพื่อเปิดประมูล!"
	else:
		top_value_detail.text = "%s (%s) — ค่าตัวแพงสุด %d แต้ม (%d Cash + %d Gems)\nผู้ยื่นสูงสุด: %s (%s)"% [
			str(top_bid.get("target_name", "")),
			str(top_bid.get("origin_soi", "")),
			int(top_bid.get("total_valuation", 0)),
			int(top_bid.get("bid_cash", 0)),
			int(top_bid.get("bid_gems", 0)),
			str(top_bid.get("highest_bidder", "")),
			str(top_bid.get("bidder_soi", "")),
		]

	var biddings: Array = SaveManager.get_active_biddings()
	var top_id: String = str(top_bid.get("id", ""))
	for entry in biddings:
		if entry is Dictionary:
			var a: Dictionary = entry
			bidding_list.add_child(_build_bidding_card(a, str(a.get("id", "")) == top_id))


func _build_bidding_card(auction: Dictionary, is_top_credit: bool) -> PanelContainer:
	var now_ts: int = int(Time.get_unix_time_from_system())
	var exp_ts: int = int(auction.get("expires_ts", now_ts))
	var rem_sec: int = maxi(0, exp_ts - now_ts)

	var card := PanelContainer.new()
	card.add_theme_stylebox_override(
		"panel",
		_make_box(Color("#fffbeb") if is_top_credit else COLOR_CREAM_CARD, COLOR_CRIMSON if is_top_credit else COLOR_GOLD, 10, 2)
	)
	var m := MarginContainer.new()
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		m.add_theme_constant_override(side, 10)
	card.add_child(m)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	m.add_child(vbox)

	var crown: String = "[ค่าตัวแพงสุด] "if is_top_credit else ""
	var title := Label.new()
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", COLOR_CRIMSON)
	title.text = "%s%s (Tier %d • %s → %s)" % [
		crown,
		str(auction.get("target_name", "")),
		int(auction.get("tier", 3)),
		str(auction.get("origin_soi", "")),
		str(auction.get("bidder_soi", "")),
	]
	vbox.add_child(title)

	var offer_lbl := Label.new()
	offer_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	offer_lbl.add_theme_font_size_override("font_size", 12)
	offer_lbl.add_theme_color_override("font_color", COLOR_DARK)
	offer_lbl.text = "ข้อเสนอล่าสุด: %d Cash + %d Gems (มูลค่ารวม %d) • สู้ราคาแล้ว %d รอบ\nผู้ยื่นสูงสุด: %s | อาวุธเด่น: [%s] %s" % [
		int(auction.get("bid_cash", 0)),
		int(auction.get("bid_gems", 0)),
		int(auction.get("total_valuation", 0)),
		int(auction.get("counter_count", 1)),
		str(auction.get("highest_bidder", "")),
		str(auction.get("rarity", "S")),
		str(auction.get("featured_item", "")),
	]
	vbox.add_child(offer_lbl)

	var timer_lbl := Label.new()
	timer_lbl.add_theme_font_size_override("font_size", 12)
	timer_lbl.add_theme_color_override("font_color", COLOR_GOLD)
	timer_lbl.text = "ซอยเดิมเหลือเวลาสู้ราคาเพื่อรั้งตัว: %s นาที"% _format_mm_ss(rem_sec)
	vbox.add_child(timer_lbl)
	_bidding_countdown_labels.append({"label": timer_lbl, "expires_ts": exp_ts})

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	vbox.add_child(row)

	var btn_prof := Button.new()
	btn_prof.text = "โปรไฟล์/Report"
	btn_prof.custom_minimum_size = Vector2(110, 34)
	btn_prof.add_theme_font_size_override("font_size", 11)
	_style_button(btn_prof, COLOR_DARK, COLOR_MUTED, COLOR_CREAM)
	btn_prof.pressed.connect(_open_profile_modal.bind({
		"player_id": str(auction.get("target_id", "")),
		"player_name": str(auction.get("target_name", "")),
		"soi_id": str(auction.get("origin_soi", "")),
		"tier": int(auction.get("tier", 3)),
		"has_custom_face": bool(auction.get("has_custom_face", false)),
		"hide_custom_face": bool(auction.get("hide_custom_face", false)),
	}))
	row.add_child(btn_prof)

	var btn_counter := Button.new()
	btn_counter.text = "สู้ราคาเพื่อรั้งตัว (+2,000 Cash +10 Gems)"
	btn_counter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_counter.custom_minimum_size = Vector2(0, 34)
	btn_counter.add_theme_font_size_override("font_size", 11)
	_style_button(btn_counter, COLOR_CRIMSON, COLOR_GOLD, COLOR_CREAM)
	btn_counter.pressed.connect(_on_counter_bid_pressed.bind(str(auction.get("id", ""))))
	row.add_child(btn_counter)

	return card


func _format_mm_ss(total_sec: int) -> String:
	var clamped: int = maxi(0, total_sec)
	var mins: int = int(floor(float(clamped) / 60.0))
	var secs: int = clamped % 60
	return "%02d:%02d" % [mins, secs]


func _update_live_countdowns() -> void:
	var now_ts: int = int(Time.get_unix_time_from_system())
	for item in _bidding_countdown_labels:
		var lbl: Label = item.get("label") as Label
		if is_instance_valid(lbl):
			var rem: int = maxi(0, int(item.get("expires_ts", 0)) - now_ts)
			lbl.text = "ซอยเดิมเหลือเวลาสู้ราคาเพื่อรั้งตัว: %s นาที"% _format_mm_ss(rem)

	for item in _revenge_countdown_labels:
		var btn: Button = item.get("button") as Button
		if is_instance_valid(btn):
			var rem: int = maxi(0, int(item.get("expires_ts", 0)) - now_ts)
			if rem > 0:
				btn.text = "จับคาหนังคาเขา! (%s)"% _format_mm_ss(rem)
			else:
				btn.text = "หมดเวลาจับคาหนังคาเขา"
				btn.disabled = true


func _on_open_new_bid_pressed() -> void:
	open_bidding_offer_for_target({})


func _on_offer_spin_changed(_val: float) -> void:
	_update_bid_summary_label()


func _update_bid_summary_label() -> void:
	var c: int = int(spin_offer_cash.value)
	var g: int = int(spin_offer_gems.value)
	var val: int = c + g * 200
	var win_min: int = int(ConfigManager.get_constant("bidding_window_min", 60))
	bid_summary_label.text = "มูลค่าประเมินรวม: %d แต้ม (%d Cash + %d Gems)\nนับถอยหลัง %d นาทีให้ซอยเดิมสู้ราคาเพื่อรั้งตัว" % [val, c, g, win_min]


func _on_cancel_bid_pressed() -> void:
	bidding_offer_overlay.visible = false


func _on_confirm_bid_pressed() -> void:
	var c: int = int(spin_offer_cash.value)
	var g: int = int(spin_offer_gems.value)
	var res: Dictionary = NetworkService.create_bidding_offer(_current_bid_target, c, g)
	if not bool(res.get("ok", false)):
		var reason: String = str(res.get("reason", "unknown"))
		if reason == "insufficient_cash":
			bid_error_label.text = "เงินสดไม่พอ (ต้องการ %d Cash) — ลองลดราคาหรือกด +1,000 Cash ใน Debug Bar"% int(res.get("needed", c))
		elif reason == "insufficient_gems":
			bid_error_label.text = "เพชรไม่พอ (ต้องการ %d Gems) — ลองลดจำนวนเพชรหรือกด +100 Gems ใน Debug Bar"% int(res.get("needed", g))
		else:
			bid_error_label.text = "กรุณาระบุ Cash หรือ Gems มากกว่า 0"
		bid_error_label.visible = true
		return

	var auction: Dictionary = res.get("auction", {})
	ApiClient.submit_bidding_offer({
		"auction_id": str(auction.get("id", "")),
		"target_name": str(auction.get("target_name", "")),
		"bid_cash": c,
		"bid_gems": g,
	})
	bidding_offer_overlay.visible = false
	_refresh_bidding_tab()
	_refresh_chat_feed()
	_show_toast("ยื่นประมูลซื้อตัว %s สำเร็จ! Auto-Log เด้งลงแชตกลางแล้ว"% str(auction.get("target_name", "")))


func _on_counter_bid_pressed(auction_id: String) -> void:
	var res: Dictionary = NetworkService.counter_bid_offer(auction_id, 2000, 10)
	if not bool(res.get("ok", false)):
		_show_toast("เงินหรือเพชรไม่พอสู้ราคา (+2,000 Cash / +10 Gems)", true)
		return
	ApiClient.submit_bidding_offer({"auction_id": auction_id, "counter": true, "add_cash": 2000, "add_gems": 10})
	_refresh_bidding_tab()
	_refresh_chat_feed()
	_show_toast("สู้ราคาเพื่อรั้งตัวสำเร็จ! อัปเดต Auto-Log ในแชตกลางแล้ว")


# =============================================================================
# PLAYER PROFILE MODAL (REPORT + HIDE_CUSTOM_FACE MODERATION)
# =============================================================================

func _open_profile_modal(profile: Dictionary) -> void:
	_inspected_profile = profile.duplicate(true)
	var pid: String = str(_inspected_profile.get("player_id", "unknown"))
	var pname: String = str(_inspected_profile.get("player_name", "นักเลงซอย 1"))
	var psoi: String = str(_inspected_profile.get("soi_id", "ซอย 1"))
	var ptier: int = int(_inspected_profile.get("tier", 2))
	var has_face: bool = bool(_inspected_profile.get("has_custom_face", true))
	var is_hidden: bool = SaveManager.is_profile_face_hidden(pid) or bool(_inspected_profile.get("hide_custom_face", false))

	profile_title_label.text = "โปรไฟล์: %s"% pname
	var face_status: String = "หน้าการ์ตูนเดิม (ถูกซ่อนโดย hide_custom_face)" if is_hidden else ("เปิดใช้หน้าจริง 2499" if has_face else "หน้าการ์ตูนเดิม")
	profile_info_label.text = "สังกัด: %s • Tier %d\nสถานะรูปหน้า: %s" % [psoi, ptier, face_status]
	btn_admin_hide_face.text = "เลิกซ่อนหน้าจริง"if is_hidden else "ซ่อนหน้าจริง (hide_custom_face)"

	if profile_avatar != null and profile_avatar.has_method("apply_from_state"):
		var inferred_gender: String = str(_inspected_profile.get("gender", ""))
		if inferred_gender.is_empty():
			inferred_gender = "female" if (pname.begins_with("เจ๊") or pname.begins_with("อีหนู") or pname.begins_with("ป้า")) else "male"
		profile_avatar.call("apply_from_state", {
			"gender": inferred_gender,
			"tier": ptier,
			"custom_face_enabled": has_face,
			"hide_custom_face": is_hidden,
			"custom_face_path": "",
			"body_parts": {"tattoo": null},
			"equipment": {},
		})

	profile_overlay.visible = true


func _on_report_face_pressed() -> void:
	var pid: String = str(_inspected_profile.get("player_id", "unknown"))
	var pname: String = str(_inspected_profile.get("player_name", "นักเลง"))
	SaveManager.report_player_custom_face(pid, pname, "รูปหน้าไม่เหมาะสม")
	_show_toast("ส่ง Report รูปหน้าของ %s แล้ว!"% pname)


func _on_admin_hide_face_pressed() -> void:
	var pid: String = str(_inspected_profile.get("player_id", "unknown"))
	var currently_hidden: bool = SaveManager.is_profile_face_hidden(pid) or bool(_inspected_profile.get("hide_custom_face", false))
	var next_hidden: bool = not currently_hidden
	SaveManager.set_hide_custom_face(next_hidden, pid)
	_inspected_profile["hide_custom_face"] = next_hidden
	_open_profile_modal(_inspected_profile)
	_show_toast("ตั้งค่า hide_custom_face = %s เรียบร้อย!"% str(next_hidden))


func _on_profile_bid_pressed() -> void:
	profile_overlay.visible = false
	open_bidding_offer_for_target(_inspected_profile)


func _on_close_profile_pressed() -> void:
	profile_overlay.visible = false


# --- Patch B: Daily Chat Check-in, Report, Help Repair & Share Reward ---

func _setup_patch_b_chat_actions() -> void:
	if chat_panel == null:
		return
	var row := GridContainer.new()
	row.columns = 2
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.clip_contents = true
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 4)
	chat_panel.add_child(row)
	var input_idx: int = chat_input_bar.get_index()
	chat_panel.move_child(row, input_idx)

	var btn_checkin := Button.new()
	btn_checkin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_checkin.custom_minimum_size = Vector2(0, 36)
	btn_checkin.clip_text = true
	btn_checkin.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	btn_checkin.text = "เช็กชื่อแชต (+10% EXP)"
	UIStyle2499.apply_button(btn_checkin, "gold", 12)
	btn_checkin.pressed.connect(func() -> void:
		var res: Dictionary = NetworkService.claim_daily_chat_checkin()
		if bool(res.get("ok", false)):
			_show_toast("เช็กชื่อแชตสำเร็จ! EXP +10% นาน 1 ชม.")
		else:
			_show_toast("วันนี้เช็กชื่อแชตไปแล้วครับ")
	)
	row.add_child(btn_checkin)

	var btn_report := Button.new()
	btn_report.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_report.custom_minimum_size = Vector2(0, 36)
	btn_report.clip_text = true
	btn_report.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	btn_report.text = "[ฟ้องแชตซอย]"
	UIStyle2499.apply_button(btn_report, "crimson", 12)
	btn_report.pressed.connect(func() -> void:
		SaveManager.report_to_soi_chat("มือดีท้ายซอย", "มาป่วนร้านและล้วงกระเป๋า!")
		_show_toast("โพสต์ [ฟ้องแชตซอย] ลงแชตกลางแล้ว!")
	)
	row.add_child(btn_report)

	var btn_help := Button.new()
	btn_help.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_help.custom_minimum_size = Vector2(0, 36)
	btn_help.clip_text = true
	btn_help.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	btn_help.text = "[ช่วยซ่อมร้าน]"
	UIStyle2499.apply_button(btn_help, "purple", 12)
	btn_help.pressed.connect(func() -> void:
		var res: Dictionary = NetworkService.help_repair_friend_shop("เพื่อนซอย 1")
		_show_toast("ช่วยซ่อมร้านสำเร็จ! +%d Cash" % int(res.get("reward_cash", 0)))
	)
	row.add_child(btn_help)

	var btn_share := Button.new()
	btn_share.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_share.custom_minimum_size = Vector2(0, 36)
	btn_share.clip_text = true
	btn_share.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	btn_share.text = "แชร์ TG (+20G +โอเลี้ยง)"
	UIStyle2499.apply_button(btn_share, "blue", 12)
	btn_share.pressed.connect(func() -> void:
		var res: Dictionary = NetworkService.claim_daily_share_reward()
		if bool(res.get("ok", false)):
			_show_toast("แชร์สำเร็จ! +%d Gems + %d โอเลี้ยง" % [int(res.get("gems", 0)), int(res.get("oliang_refill", 0))])
		else:
			_show_toast("วันนี้รับรางวัลแชร์ไปแล้วครับ")
	)
	row.add_child(btn_share)

