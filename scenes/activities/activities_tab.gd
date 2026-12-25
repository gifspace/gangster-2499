extends Control

## Activities Tab for 2499 อันธพาลครองเมือง (Day 4).
## Renders Free 4-Hour Envelope, Soi Roll Call, Occupation Reroll + Secret Fortune Slip,
## Wave 1-3 Switcher, and 10 Cooldown Activities via a single generic ActivityCard scene.

const COLOR_CRIMSON := Color("#8b1e24")
const COLOR_GOLD := Color("#b45309")
const COLOR_CREAM := Color("#faf6ef")
const COLOR_CREAM_CARD := Color("#f3ead8")
const COLOR_DARK := Color("#1f2937")
const COLOR_MUTED := Color("#6b7280")
const COLOR_OK := Color("#15803d")
const COLOR_WARN := Color("#b91c1c")
const COLOR_SECRET := Color("#7e22ce")

const ACTIVITY_CARD_SCENE: PackedScene = preload("res://scenes/activities/activity_card.tscn")

@export_range(1, 3) var active_wave: int = 1

@onready var free_envelope_card: PanelContainer = %FreeEnvelopeCard
@onready var envelope_title_label: Label = %EnvelopeTitleLabel
@onready var envelope_ready_badge: Label = %EnvelopeReadyBadge
@onready var envelope_status_label: Label = %EnvelopeStatusLabel
@onready var btn_claim_envelope: Button = %BtnClaimEnvelope

@onready var roll_call_card: PanelContainer = %RollCallCard
@onready var roll_call_title_label: Label = %RollCallTitleLabel
@onready var roll_call_status_label: Label = %RollCallStatusLabel
@onready var btn_roll_call: Button = %BtnRollCall

@onready var occupation_card: PanelContainer = %OccupationCard
@onready var occ_header_label: Label = %OccHeaderLabel
@onready var occ_secret_count_label: Label = %OccSecretCountLabel
@onready var occ_name_label: Label = %OccNameLabel
@onready var occ_buff_label: Label = %OccBuffLabel
@onready var btn_reroll_occ: Button = %BtnRerollOcc
@onready var btn_fortune_slip: Button = %BtnFortuneSlip
@onready var fortune_hint_panel: PanelContainer = %FortuneHintPanel
@onready var fortune_hint_label: Label = %FortuneHintLabel

@onready var wave_control_card: PanelContainer = %WaveControlCard
@onready var wave_header_label: Label = %WaveHeaderLabel
@onready var btn_wave_1: Button = %BtnWave1
@onready var btn_wave_2: Button = %BtnWave2
@onready var btn_wave_3: Button = %BtnWave3
@onready var btn_reset_cd: Button = %BtnResetCd

@onready var result_banner_card: PanelContainer = %ResultBannerCard
@onready var result_banner_label: Label = %ResultBannerLabel
@onready var activities_list: VBoxContainer = %ActivitiesList

var _card_by_id: Dictionary = {}
var _tick_acc: float = 0.0


func _ready() -> void:
	active_wave = SaveManager.get_active_activity_wave()
	_apply_theme()
	_connect_signals()
	_setup_patch_b_daily_quests()
	refresh_all()


func _process(delta: float) -> void:
	_tick_acc += delta
	if _tick_acc >= 0.25:
		_tick_acc = 0.0
		_refresh_envelope_card()


func _apply_theme() -> void:
	for card in [free_envelope_card, roll_call_card, occupation_card, wave_control_card]:
		card.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM_CARD, COLOR_GOLD, 10, 2))

	result_banner_card.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM, COLOR_CRIMSON, 8, 2))
	fortune_hint_panel.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM, COLOR_SECRET, 6, 1))

	for title_lbl in [envelope_title_label, roll_call_title_label, occ_header_label, wave_header_label]:
		title_lbl.add_theme_color_override("font_color", COLOR_CRIMSON)

	envelope_ready_badge.add_theme_color_override("font_color", COLOR_OK)
	envelope_status_label.add_theme_color_override("font_color", COLOR_DARK)
	roll_call_status_label.add_theme_color_override("font_color", COLOR_DARK)
	occ_secret_count_label.add_theme_color_override("font_color", COLOR_SECRET)
	occ_buff_label.add_theme_color_override("font_color", COLOR_DARK)
	fortune_hint_label.add_theme_color_override("font_color", COLOR_SECRET)
	result_banner_label.add_theme_color_override("font_color", COLOR_DARK)

	_style_button(btn_claim_envelope, COLOR_GOLD, COLOR_CRIMSON, COLOR_CREAM)
	_style_button(btn_roll_call, COLOR_CRIMSON, COLOR_GOLD, COLOR_CREAM)
	_style_button(btn_reroll_occ, COLOR_CRIMSON, COLOR_GOLD, COLOR_CREAM)
	_style_button(btn_fortune_slip, COLOR_SECRET, COLOR_GOLD, COLOR_CREAM)
	_style_button(btn_reset_cd, COLOR_DARK, COLOR_GOLD, COLOR_CREAM)


func _connect_signals() -> void:
	btn_claim_envelope.pressed.connect(_on_claim_envelope_pressed)
	btn_roll_call.pressed.connect(_on_roll_call_pressed)
	btn_reroll_occ.pressed.connect(_on_reroll_occupation_pressed)
	btn_fortune_slip.pressed.connect(_on_buy_fortune_slip_pressed)
	btn_wave_1.pressed.connect(_on_wave_button_pressed.bind(1))
	btn_wave_2.pressed.connect(_on_wave_button_pressed.bind(2))
	btn_wave_3.pressed.connect(_on_wave_button_pressed.bind(3))
	btn_reset_cd.pressed.connect(_on_reset_cd_pressed)

	EventBus.currency_changed.connect(_on_currency_changed)
	EventBus.occupation_changed.connect(_on_occupation_changed)


func refresh_all() -> void:
	active_wave = SaveManager.get_active_activity_wave()
	_refresh_envelope_card()
	_refresh_roll_call_card()
	_refresh_occupation_card()
	_refresh_wave_buttons()
	_rebuild_activity_cards()


func set_active_wave(wave: int) -> void:
	active_wave = clampi(wave, 1, 3)
	SaveManager.set_active_activity_wave(active_wave)
	_refresh_wave_buttons()
	_rebuild_activity_cards()


func execute_activity(activity_id: String) -> Dictionary:
	var result: Dictionary = SaveManager.execute_activity(activity_id)
	if not bool(result.get("ok", false)):
		var reason: String = str(result.get("reason", ""))
		if reason == "on_cooldown":
			var rem: int = int(ceil(float(result.get("cooldown_remaining", 0.0))))
			_show_result_banner("กิจกรรมนี้ยังติดคูลดาวน์อีก %s" % _format_mm_ss(rem), false)
		else:
			_show_result_banner("ไม่สามารถทำกิจกรรม %s ได้ (%s)" % [activity_id, reason], false)
		return result

	var summary: String = str(result.get("summary", ""))
	_show_result_banner(summary, bool(result.get("success", true)))

	if _card_by_id.has(activity_id):
		var card_node: Node = _card_by_id[activity_id]
		if card_node != null and card_node.has_method("refresh_state"):
			card_node.call("refresh_state", true)

	_refresh_occupation_card()
	return result


func _rebuild_activity_cards() -> void:
	for child in activities_list.get_children():
		child.queue_free()
	_card_by_id.clear()

	var acts: Array = ConfigManager.get_activities_by_wave(active_wave)
	wave_header_label.text = "กิจกรรมประจำซอย — เปิด Wave 1–%d (%d / %d กิจกรรม)" % [
		active_wave,
		acts.size(),
		ConfigManager.get_all_activities().size(),
	]

	for entry in acts:
		if not (entry is Dictionary):
			continue
		var act_dict: Dictionary = entry
		var act_id: String = str(act_dict.get("id", ""))
		var card: Node = ACTIVITY_CARD_SCENE.instantiate()
		activities_list.add_child(card)
		if card.has_method("setup"):
			card.call("setup", act_dict)
		if card.has_signal("execute_requested"):
			card.connect("execute_requested", Callable(self, "execute_activity"))
		if not act_id.is_empty():
			_card_by_id[act_id] = card


func _refresh_wave_buttons() -> void:
	var wave_btns: Array[Button] = [btn_wave_1, btn_wave_2, btn_wave_3]
	for i in range(wave_btns.size()):
		var btn: Button = wave_btns[i]
		var w: int = i + 1
		if w == active_wave:
			_style_button(btn, COLOR_CRIMSON, COLOR_GOLD, COLOR_CREAM)
		else:
			_style_button(btn, COLOR_DARK, COLOR_MUTED, COLOR_CREAM_CARD)


func _refresh_envelope_card() -> void:
	var rem_sec: float = SaveManager.get_free_envelope_cooldown_remaining()
	var is_ready: bool = rem_sec <= 0.0
	envelope_ready_badge.visible = is_ready
	btn_claim_envelope.disabled = not is_ready
	if is_ready:
		envelope_status_label.text = "ซองขาวฟรีพร้อมเปิด! รับ Cash + Gems ฟรีทุก 4 ชม."
		btn_claim_envelope.text = "[เปิดซองขาวฟรี!]"
	else:
		var mm_ss: String = _format_mm_ss(int(ceil(rem_sec)))
		envelope_status_label.text = "รอบถัดไปใน %s (ทุก 4 ชม.)" % mm_ss
		btn_claim_envelope.text = mm_ss


func _refresh_roll_call_card() -> void:
	var can_claim: bool = SaveManager.can_claim_soi_roll_call()
	var streak: int = int(SaveManager.state.get("soi_roll_call_streak", 0))
	var soi_id: String = str(SaveManager.state.get("soi_id", "ซอย 1"))
	btn_roll_call.disabled = not can_claim
	if can_claim:
		roll_call_status_label.text = "เช็กชื่อรวมพลหน้า%s (ต่อเนื่อง %d วัน) • รับ Cash + 10 Gems" % [soi_id, streak]
		btn_roll_call.text = "[ลงชื่อคุมซอย]"
	else:
		roll_call_status_label.text = "ลงชื่อคุม%sวันนี้แล้ว! (ต่อเนื่อง %d วัน)" % [soi_id, streak]
		btn_roll_call.text = "ลงชื่อแล้ว"


func _refresh_occupation_card() -> void:
	var occ_info: Dictionary = SaveManager.get_current_occupation_info()
	var is_secret: bool = bool(occ_info.get("is_secret", false))
	var occ_name: String = str(occ_info.get("name", ""))
	var occ_buff: String = str(occ_info.get("buff", ""))

	if is_secret:
		occ_name_label.text = "★ [อาชีพลับ] %s" % occ_name
		occ_name_label.add_theme_color_override("font_color", COLOR_SECRET)
	else:
		occ_name_label.text = "อาชีพปัจจุบัน: %s" % occ_name
		occ_name_label.add_theme_color_override("font_color", COLOR_CRIMSON)

	occ_buff_label.text = "ผลบัฟ: %s" % occ_buff

	var eligible_secrets: Array = SaveManager.get_eligible_secret_occupations()
	var total_secrets: int = ConfigManager.get_all_secret_occupations().size()
	occ_secret_count_label.text = "อาชีพลับเข้าถังสุ่ม: %d/%d" % [eligible_secrets.size(), total_secrets]

	var cur_gems: int = int(SaveManager.state.get("gems", 0))
	var reroll_cost: int = SaveManager.get_occupation_reroll_cost()
	if reroll_cost <= 0:
		btn_reroll_occ.text = "สุ่มอาชีพครั้งแรก (ฟรี!)"
		btn_reroll_occ.disabled = false
	else:
		btn_reroll_occ.text = "รีโรลอาชีพ (%d Gems)" % reroll_cost
		btn_reroll_occ.disabled = cur_gems < reroll_cost

	var fortune_cost: int = SaveManager.FORTUNE_SLIP_GEM_COST
	btn_fortune_slip.text = "ใบดูดวงลับ (%d Gems)" % fortune_cost
	btn_fortune_slip.disabled = cur_gems < fortune_cost

	var saved_hint: String = str(SaveManager.state.get("last_fortune_hint", ""))
	if saved_hint.is_empty():
		fortune_hint_label.text = "🔮 ซื้อ \"ใบดูดวงลับ\" เพื่อแอบส่องสถิติที่ใกล้ปลดล็อกอาชีพลับที่สุด!"
	else:
		fortune_hint_label.text = saved_hint


func _show_result_banner(message: String, is_positive: bool) -> void:
	result_banner_label.text = message
	var border_col: Color = COLOR_OK if is_positive else COLOR_WARN
	result_banner_card.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM, border_col, 8, 2))
	result_banner_label.add_theme_color_override("font_color", COLOR_DARK)


func _format_mm_ss(total_seconds: int) -> String:
	var clamped: int = maxi(total_seconds, 0)
	var mins: int = floori(float(clamped) / 60.0)
	var secs: int = clamped % 60
	return "%02d:%02d" % [mins, secs]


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


func _on_claim_envelope_pressed() -> void:
	var res: Dictionary = SaveManager.claim_free_envelope()
	if bool(res.get("ok", false)):
		_show_result_banner(str(res.get("message", "เปิดซองขาวสำเร็จ!")), true)
	else:
		_show_result_banner("ซองขาวฟรียังไม่ครบเวลา 4 ชม.", false)
	_refresh_envelope_card()


func _on_roll_call_pressed() -> void:
	var res: Dictionary = SaveManager.claim_soi_roll_call()
	if bool(res.get("ok", false)):
		_show_result_banner(str(res.get("message", "ลงชื่อคุมซอยสำเร็จ!")), true)
	else:
		_show_result_banner("วันนี้ลงชื่อคุมซอยไปแล้ว กลับมาใหม่พรุ่งนี้!", false)
	_refresh_roll_call_card()


func _on_reroll_occupation_pressed() -> void:
	var res: Dictionary = SaveManager.roll_occupation(true)
	if bool(res.get("ok", false)):
		var occ: Dictionary = res.get("occupation", {})
		var is_sec: bool = bool(res.get("is_secret", false))
		var prefix: String = "🌟 ปลดล็อกอาชีพลับ! " if is_sec else "💼 เปลี่ยนอาชีพเป็น "
		_show_result_banner("%s[%s] — %s" % [prefix, str(occ.get("name", "")), str(occ.get("buff", ""))], true)
	else:
		_show_result_banner("Gems ไม่พอสำหรับรีโรลอาชีพ (ต้องใช้ %d Gems)" % int(res.get("cost", SaveManager.OCCUPATION_REROLL_GEM_COST)), false)
	_refresh_occupation_card()


func _on_buy_fortune_slip_pressed() -> void:
	var res: Dictionary = SaveManager.buy_secret_fortune_hint()
	if bool(res.get("ok", false)):
		_show_result_banner(str(res.get("hint", "")), true)
	else:
		_show_result_banner("Gems ไม่พอซื้อใบดูดวงลับ (ต้องใช้ %d Gems)" % SaveManager.FORTUNE_SLIP_GEM_COST, false)
	_refresh_occupation_card()


func _on_wave_button_pressed(wave: int) -> void:
	set_active_wave(wave)
	_show_result_banner("สลับเปิดกิจกรรมถึง Wave %d เรียบร้อย (%d กิจกรรม)" % [wave, _card_by_id.size()], true)


func _on_reset_cd_pressed() -> void:
	SaveManager.reset_all_activity_cooldowns()
	_refresh_envelope_card()
	for card_id in _card_by_id.keys():
		var card_node: Node = _card_by_id[card_id]
		if card_node != null and card_node.has_method("refresh_state"):
			card_node.call("refresh_state", true)
	_show_result_banner("[เทส] รีเซ็ตคูลดาวน์กิจกรรมทั้งหมด + ซองขาวเรียบร้อย!", true)


func _on_currency_changed(_cash: int, _gems: int) -> void:
	_refresh_occupation_card()


func _on_occupation_changed(_occ_data: Dictionary, _is_secret: bool) -> void:
	_refresh_occupation_card()


# --- Patch B: Daily Quests (7 quests = 100 pts) & 30-Day Battle Pass ---

var _daily_quests_panel: Control = null


func _setup_patch_b_daily_quests() -> void:
	var dq_scene: PackedScene = load("res://scenes/activities/daily_quests_panel.tscn") as PackedScene
	if dq_scene != null:
		_daily_quests_panel = dq_scene.instantiate() as Control
		add_child(_daily_quests_panel)

	var parent_vbox: Node = free_envelope_card.get_parent()
	if parent_vbox == null:
		return

	var btn_dq := Button.new()
	btn_dq.name = "BtnDailyQuests"
	btn_dq.custom_minimum_size = Vector2(0, 42)
	btn_dq.text = "📋 ภารกิจรายวัน (7 ข้อ / 100 แต้ม) & สมุดบารมี 30 วัน"
	_style_button(btn_dq, COLOR_CRIMSON, COLOR_GOLD, COLOR_CREAM)
	btn_dq.pressed.connect(func() -> void:
		if _daily_quests_panel != null and _daily_quests_panel.has_method("open_panel"):
			_daily_quests_panel.call("open_panel")
	)
	parent_vbox.add_child(btn_dq)
	parent_vbox.move_child(btn_dq, 0)

