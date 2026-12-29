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
const ACTIVITY_ACTION_MODAL_SCRIPT: GDScript = preload("res://scenes/activities/activity_action_modal.gd")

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
var _mounted_modals: Array[Control] = []
var _activity_action_modal: CanvasLayer = null


func _ready() -> void:
	active_wave = SaveManager.get_active_activity_wave()
	if wave_control_card != null:
		wave_control_card.visible = false
	_apply_theme()
	_connect_signals()
	_setup_patch_b_daily_quests()
	_setup_patch_f_bonus_modal()
	_setup_activity_action_modal()
	_mount_activities_modals_on_top_layer()
	_setup_help_button()
	refresh_all()


func _setup_activity_action_modal() -> void:
	if _activity_action_modal == null and ACTIVITY_ACTION_MODAL_SCRIPT != null:
		_activity_action_modal = ACTIVITY_ACTION_MODAL_SCRIPT.new() as CanvasLayer
		_activity_action_modal.name = "ActivityActionModal"
		add_child(_activity_action_modal)


func get_activity_action_modal() -> CanvasLayer:
	return _activity_action_modal


func _exit_tree() -> void:
	for m in _mounted_modals:
		if m != null and is_instance_valid(m):
			m.queue_free()
	_mounted_modals.clear()
	if _activity_action_modal != null and is_instance_valid(_activity_action_modal):
		_activity_action_modal.queue_free()
		_activity_action_modal = null


func _mount_activities_modals_on_top_layer() -> void:
	var vfx: Node = get_node_or_null("/root/VfxManager")
	if vfx == null or not vfx.has_method("attach_modal"):
		return
	for m in [_daily_quests_panel, _bonus_overlay]:
		if m != null and is_instance_valid(m):
			vfx.call("attach_modal", m, 90)
			if not _mounted_modals.has(m):
				_mounted_modals.append(m)


func _setup_help_button() -> void:
	var info_script: GDScript = load("res://scenes/common/info_popup_modal.gd") as GDScript
	if envelope_title_label != null and envelope_title_label.get_parent() != null:
		var row: Node = envelope_title_label.get_parent()
		if row.get_node_or_null("BtnHelpActivities") == null:
			var btn := Button.new()
			btn.name = "BtnHelpActivities"
			btn.text = "?"
			btn.custom_minimum_size = Vector2(36, 36)
			btn.add_theme_font_size_override("font_size", 16)
			_style_button(btn, COLOR_GOLD, COLOR_CRIMSON, COLOR_CREAM)
			btn.pressed.connect(func() -> void: info_script.call("show_topic", self, "activities"))
			row.add_child(btn)


func _process(delta: float) -> void:
	_tick_acc += delta
	if _tick_acc >= 0.25:
		_tick_acc = 0.0
		_refresh_envelope_card()
	_tick_bonus_minigame(delta)


func _apply_theme() -> void:
	for card in [free_envelope_card, roll_call_card, occupation_card, wave_control_card]:
		UIStyle2499.apply_panel(card, "parchment")

	UIStyle2499.apply_panel(result_banner_card, "parchment")
	fortune_hint_panel.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM, COLOR_SECRET, 6, 1))

	for title_lbl in [envelope_title_label, roll_call_title_label, occ_header_label, wave_header_label]:
		title_lbl.add_theme_color_override("font_color", COLOR_CRIMSON)
		title_lbl.add_theme_font_size_override("font_size", 20)

	envelope_ready_badge.add_theme_color_override("font_color", COLOR_OK)
	envelope_ready_badge.add_theme_font_size_override("font_size", 15)
	envelope_status_label.add_theme_color_override("font_color", COLOR_DARK)
	envelope_status_label.add_theme_font_size_override("font_size", 15)
	roll_call_status_label.add_theme_color_override("font_color", COLOR_DARK)
	roll_call_status_label.add_theme_font_size_override("font_size", 15)
	occ_secret_count_label.add_theme_color_override("font_color", COLOR_SECRET)
	occ_secret_count_label.add_theme_font_size_override("font_size", 15)
	occ_name_label.add_theme_font_size_override("font_size", 18)
	occ_buff_label.add_theme_color_override("font_color", COLOR_DARK)
	occ_buff_label.add_theme_font_size_override("font_size", 15)
	fortune_hint_label.add_theme_color_override("font_color", COLOR_SECRET)
	fortune_hint_label.add_theme_font_size_override("font_size", 15)
	result_banner_label.add_theme_color_override("font_color", COLOR_DARK)
	result_banner_label.add_theme_font_size_override("font_size", 16)

	UIStyle2499.apply_button(btn_claim_envelope, "gold", 17)
	UIStyle2499.apply_button(btn_roll_call, "crimson", 17)
	UIStyle2499.apply_button(btn_reroll_occ, "crimson", 16)
	UIStyle2499.apply_button(btn_fortune_slip, "gold", 16)
	UIStyle2499.apply_button(btn_reset_cd, "dark_wood", 15)

	for cta in [btn_claim_envelope, btn_roll_call, btn_reroll_occ, btn_fortune_slip]:
		cta.custom_minimum_size = Vector2(maxf(cta.custom_minimum_size.x, 128.0), 50.0)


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
	_refresh_activities_lock_banner()
	_refresh_envelope_card()
	_refresh_roll_call_card()
	_refresh_occupation_card()
	_refresh_wave_buttons()
	_rebuild_activity_cards()


var _lock_banner_panel: PanelContainer = null


func _refresh_activities_lock_banner() -> void:
	var unlocked: bool = SaveManager.is_feature_unlocked("activities_jobs")
	var parent_vb: Node = free_envelope_card.get_parent() if free_envelope_card != null else null
	if _lock_banner_panel == null and parent_vb != null:
		_lock_banner_panel = PanelContainer.new()
		_lock_banner_panel.name = "ActivitiesLockBanner"
		UIStyle2499.apply_panel(_lock_banner_panel, "wood")
		var lbl := Label.new()
		lbl.name = "LockBannerText"
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 16)
		lbl.add_theme_color_override("font_color", Color("#fde047"))
		_lock_banner_panel.add_child(lbl)
		parent_vb.add_child(_lock_banner_panel)
		parent_vb.move_child(_lock_banner_panel, 0)
	if _lock_banner_panel != null:
		_lock_banner_panel.visible = not unlocked
		var lbl: Label = _lock_banner_panel.get_node_or_null("LockBannerText") as Label
		if lbl != null:
			var cur_lv: int = maxi(int(SaveManager.state.get("level", 1)), 1)
			lbl.text = "[ล็อก] กิจกรรมซอย 10 อย่าง & อาชีพประจำซอย — %s\n(ปัจจุบัน Lv.%d • ลุยด่านในซอยเก็บ EXP อีกนิดเดียว!)" % [
				SaveManager.get_feature_unlock_requirement_text("activities_jobs"),
				cur_lv,
			]
	if occupation_card != null:
		occupation_card.modulate = Color.WHITE if unlocked else Color(0.75, 0.72, 0.70, 0.92)
	if activities_list != null:
		activities_list.modulate = Color.WHITE if unlocked else Color(0.75, 0.72, 0.70, 0.92)


func set_active_wave(wave: int) -> void:
	active_wave = clampi(wave, 1, 3)
	SaveManager.set_active_activity_wave(active_wave)
	_refresh_wave_buttons()
	_rebuild_activity_cards()


func execute_activity(activity_id: String, bonus_won: bool = false) -> Dictionary:
	var result: Dictionary = NetworkService.claim_activity_with_bonus(activity_id, bonus_won)
	if not bool(result.get("ok", false)):
		var reason: String = str(result.get("reason", ""))
		if reason == "on_cooldown":
			var rem: int = int(ceil(float(result.get("cooldown_remaining", 0.0))))
			_show_result_banner("กิจกรรมนี้ยังติดคูลดาวน์อีก %s" % _format_mm_ss(rem), false)
		else:
			_show_result_banner("ไม่สามารถทำกิจกรรม %s ได้ (%s)" % [activity_id, reason], false)
		return result

	var summary: String = str(result.get("summary", ""))
	if bonus_won:
		summary = "[โบนัส +30%% สำเร็จ!] %s" % summary
		var vfx: Node = get_node_or_null("/root/VfxManager")
		if vfx != null and vfx.has_method("play_screen_flash"):
			vfx.call("play_screen_flash", Color("#fde047"), 0.45, 0.30)

	var is_pos: bool = bool(result.get("success", true))
	var finalize_ui := func(_aid: String, _res: Dictionary) -> void:
		_show_result_banner(summary, is_pos)
		if _card_by_id.has(activity_id):
			var card_node: Node = _card_by_id[activity_id]
			if card_node != null and is_instance_valid(card_node) and card_node.has_method("refresh_state"):
				card_node.call("refresh_state", true)
		_refresh_occupation_card()

	if _activity_action_modal != null and _activity_action_modal.has_method("play_activity_action"):
		_activity_action_modal.call("play_activity_action", activity_id, result, bonus_won, finalize_ui)
	else:
		finalize_ui.call(activity_id, result)
	return result


func _on_activity_card_requested(activity_id: String) -> void:
	if activity_id in BONUS_ACTIVITY_IDS and SaveManager.is_activity_ready(activity_id):
		open_activity_bonus_choice(activity_id)
		return
	execute_activity(activity_id, false)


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
			card.connect("execute_requested", Callable(self, "_on_activity_card_requested"))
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
		occ_name_label.text = "[อาชีพลับ] %s"% occ_name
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
		fortune_hint_label.text = "ซื้อ \"ใบดูดวงลับ\" เพื่อแอบส่องสถิติที่ใกล้ปลดล็อกอาชีพลับที่สุด!"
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
		var prefix: String = "ปลดล็อกอาชีพลับ! "if is_sec else "เปลี่ยนอาชีพเป็น "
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
	btn_dq.text = "ภารกิจรายวัน (7 ข้อ / 100 แต้ม) & สมุดบารมี 30 วัน"
	_style_button(btn_dq, COLOR_CRIMSON, COLOR_GOLD, COLOR_CREAM)
	btn_dq.pressed.connect(func() -> void:
		if EventBus.open_daily_quests_requested.get_connections().size() > 0:
			EventBus.open_daily_quests_requested.emit()
		elif _daily_quests_panel != null and _daily_quests_panel.has_method("open_panel"):
			_daily_quests_panel.call("open_panel")
	)
	parent_vbox.add_child(btn_dq)
	parent_vbox.move_child(btn_dq, 0)


# --- Patch F: Optional 3s Activity Bonus (รับปกติ vs ลุ้นโบนัส +30% 3 วิ) ---

const BONUS_ACTIVITY_IDS: Array[String] = ["hilo_market", "flirt_soi", "rob_shop"]
const FLIRT_LINES_2499: Array[Dictionary] = [
	{"good": "น้องจ๋า โอเลี้ยงไม่ใส่นมยังหวานน้อยกว่าตาพี่นะ", "bad": "ขอยืมตังค์ค่ารถเมล์หน่อยได้มั้ยจ๊ะ"},
	{"good": "คืนนี้ซอยเปลี่ยว ให้พี่ขี่เวสป้าไปส่งถึงหน้าบ้านนะ", "bad": "หน้าตาน้องคุ้นๆ เหมือนเจ๊เก็บค่าเช่าแผงเลย"},
	{"good": "งานวัดคืนนี้ชิงช้าสวรรค์ยังหมุนไม่เท่าใจพี่เลยนะ", "bad": "พี่มาทวงหนี้พ่อแกนะน้อง"},
]

var _bonus_overlay: ColorRect = null
var _bonus_title_lbl: Label = null
var _bonus_desc_lbl: Label = null
var _bonus_timer_lbl: Label = null
var _bonus_choice_box: VBoxContainer = null
var _bonus_dial_panel: Panel = null
var _bonus_dial_green: ColorRect = null
var _bonus_dial_needle: ColorRect = null
var _bonus_activity_id: String = ""
var _bonus_minigame_active: bool = false
var _bonus_time_left: float = 3.0
var _bonus_dial_pos: float = 0.0
var _bonus_dial_dir: float = 1.0


func _setup_patch_f_bonus_modal() -> void:
	_bonus_overlay = ColorRect.new()
	_bonus_overlay.name = "ActivityBonusOverlay"
	_bonus_overlay.visible = false
	_bonus_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bonus_overlay.color = Color(0.06, 0.04, 0.03, 0.80)
	add_child(_bonus_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bonus_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(410, 0)
	card.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM, COLOR_GOLD, 12, 3))
	center.add_child(card)

	var margin := MarginContainer.new()
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		margin.add_theme_constant_override(side, 16)
	card.add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	margin.add_child(vb)

	_bonus_title_lbl = Label.new()
	_bonus_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bonus_title_lbl.add_theme_font_size_override("font_size", 18)
	_bonus_title_lbl.add_theme_color_override("font_color", COLOR_CRIMSON)
	vb.add_child(_bonus_title_lbl)

	_bonus_desc_lbl = Label.new()
	_bonus_desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bonus_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bonus_desc_lbl.add_theme_font_size_override("font_size", 13)
	_bonus_desc_lbl.add_theme_color_override("font_color", COLOR_DARK)
	vb.add_child(_bonus_desc_lbl)

	_bonus_timer_lbl = Label.new()
	_bonus_timer_lbl.visible = false
	_bonus_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bonus_timer_lbl.add_theme_font_size_override("font_size", 16)
	_bonus_timer_lbl.add_theme_color_override("font_color", COLOR_WARN)
	vb.add_child(_bonus_timer_lbl)

	_bonus_dial_panel = Panel.new()
	_bonus_dial_panel.visible = false
	_bonus_dial_panel.clip_contents = true
	_bonus_dial_panel.custom_minimum_size = Vector2(340, 32)
	_bonus_dial_panel.add_theme_stylebox_override("panel", _make_box(COLOR_DARK, COLOR_GOLD, 6, 2))
	vb.add_child(_bonus_dial_panel)

	_bonus_dial_green = ColorRect.new()
	_bonus_dial_green.color = Color("#16a34a")
	_bonus_dial_green.position = Vector2(119.0, 2.0)
	_bonus_dial_green.size = Vector2(102.0, 28.0)
	_bonus_dial_panel.add_child(_bonus_dial_green)

	_bonus_dial_needle = ColorRect.new()
	_bonus_dial_needle.color = Color("#fde047")
	_bonus_dial_needle.position = Vector2(0.0, 0.0)
	_bonus_dial_needle.size = Vector2(8.0, 32.0)
	_bonus_dial_panel.add_child(_bonus_dial_needle)

	_bonus_choice_box = VBoxContainer.new()
	_bonus_choice_box.add_theme_constant_override("separation", 8)
	vb.add_child(_bonus_choice_box)


func open_activity_bonus_choice(activity_id: String) -> void:
	if _bonus_overlay == null:
		execute_activity(activity_id, false)
		return
	_bonus_activity_id = activity_id
	_bonus_minigame_active = false
	_bonus_timer_lbl.visible = false
	_bonus_dial_panel.visible = false
	_bonus_overlay.visible = true

	var act_data: Dictionary = ConfigManager.get_activity_data(activity_id)
	_bonus_title_lbl.text = str(act_data.get("name", activity_id))
	_bonus_desc_lbl.text = "เลือกรับรางวัลทันที หรือท้าทายโบนัสไว 3 วินาทีเพื่อรับรางวัล +30%!"

	for ch in _bonus_choice_box.get_children():
		ch.queue_free()

	var btn_normal := Button.new()
	btn_normal.custom_minimum_size = Vector2(0, 42)
	btn_normal.text = "[รับปกติ]"
	_style_button(btn_normal, COLOR_DARK, COLOR_GOLD, COLOR_CREAM)
	btn_normal.pressed.connect(func() -> void:
		_close_bonus_modal_and_claim(false)
	)
	_bonus_choice_box.add_child(btn_normal)

	var btn_bonus := Button.new()
	btn_bonus.custom_minimum_size = Vector2(0, 46)
	btn_bonus.text = "[ลุ้นโบนัส +30% (3 วิ)]"
	_style_button(btn_bonus, COLOR_CRIMSON, Color("#fde047"), COLOR_CREAM)
	btn_bonus.pressed.connect(_start_3s_activity_minigame)
	_bonus_choice_box.add_child(btn_bonus)


func _start_3s_activity_minigame() -> void:
	_bonus_minigame_active = true
	_bonus_time_left = 3.0
	_bonus_timer_lbl.visible = true
	_bonus_timer_lbl.text = "เหลือเวลา: 3.0 วิ!"

	for ch in _bonus_choice_box.get_children():
		ch.queue_free()

	match _bonus_activity_id:
		"hilo_market":
			_bonus_dial_panel.visible = false
			_bonus_desc_lbl.text = "ปั่นแปะ / ไฮโลด่วน! ทายผลเต๋า สูง หรือ ต่ำ ภายใน 3 วิ!"
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			_bonus_choice_box.add_child(row)
			for pick in [{"id": "high", "label": "แทงสูง (11–18)"}, {"id": "low", "label": "แทงต่ำ (3–10)"}]:
				var b := Button.new()
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				b.custom_minimum_size = Vector2(0, 48)
				b.text = str(pick["label"])
				_style_button(b, COLOR_CRIMSON if str(pick["id"]) == "high" else COLOR_GOLD, Color("#fde047"), COLOR_CREAM)
				b.pressed.connect(func() -> void:
					var roll_sum: int = randi_range(1, 6) + randi_range(1, 6) + randi_range(1, 6)
					var won: bool = (roll_sum >= 11 and str(pick["id"]) == "high") or (roll_sum <= 10 and str(pick["id"]) == "low")
					_close_bonus_modal_and_claim(won)
				)
				row.add_child(b)
		"flirt_soi":
			_bonus_dial_panel.visible = false
			_bonus_desc_lbl.text = "หยอดมุก 2499 ให้โดนใจภายใน 3 วิ!"
			var pair: Dictionary = FLIRT_LINES_2499[randi() % FLIRT_LINES_2499.size()]
			var opts: Array[Dictionary] = [
				{"text": str(pair["good"]), "win": true},
				{"text": str(pair["bad"]), "win": false},
			]
			if randi() % 2 == 1:
				opts.reverse()
			for opt in opts:
				var b := Button.new()
				b.custom_minimum_size = Vector2(0, 44)
				b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				b.text = str(opt["text"])
				_style_button(b, COLOR_CRIMSON, COLOR_GOLD, COLOR_CREAM)
				b.pressed.connect(func() -> void:
					_close_bonus_modal_and_claim(bool(opt["win"]))
				)
				_bonus_choice_box.add_child(b)
		"rob_shop":
			_bonus_dial_panel.visible = true
			_bonus_dial_pos = 0.0
			_bonus_dial_dir = 1.0
			_bonus_desc_lbl.text = "หมุนรหัสตู้เซฟเจ๊ใหญ่! กดหยุดให้ตรงแถบเขียวกลางภายใน 3 วิ!"
			var btn_stop := Button.new()
			btn_stop.custom_minimum_size = Vector2(0, 48)
			btn_stop.text = "[หยุดรหัสเซฟเลย!]"
			_style_button(btn_stop, COLOR_OK, Color("#fde047"), COLOR_CREAM)
			btn_stop.pressed.connect(func() -> void:
				var won: bool = (_bonus_dial_pos >= 0.35 and _bonus_dial_pos <= 0.65)
				_close_bonus_modal_and_claim(won)
			)
			_bonus_choice_box.add_child(btn_stop)
		_:
			_close_bonus_modal_and_claim(false)


func _tick_bonus_minigame(delta: float) -> void:
	if not _bonus_minigame_active:
		return
	_bonus_time_left -= delta
	if _bonus_timer_lbl != null:
		_bonus_timer_lbl.text = "เหลือเวลา: %.1f วิ!" % maxf(_bonus_time_left, 0.0)
	if _bonus_activity_id == "rob_shop" and _bonus_dial_panel != null and _bonus_dial_needle != null:
		_bonus_dial_pos += _bonus_dial_dir * delta * 1.35
		if _bonus_dial_pos >= 1.0:
			_bonus_dial_pos = 1.0
			_bonus_dial_dir = -1.0
		elif _bonus_dial_pos <= 0.0:
			_bonus_dial_pos = 0.0
			_bonus_dial_dir = 1.0
		var w: float = maxf(_bonus_dial_panel.size.x, 340.0)
		_bonus_dial_needle.position.x = clampf(_bonus_dial_pos * w - 4.0, 0.0, w - 8.0)
	if _bonus_time_left <= 0.0:
		_close_bonus_modal_and_claim(false)


func _close_bonus_modal_and_claim(bonus_won: bool) -> void:
	_bonus_minigame_active = false
	if _bonus_overlay != null:
		_bonus_overlay.visible = false
	var aid: String = _bonus_activity_id
	_bonus_activity_id = ""
	if not aid.is_empty():
		execute_activity(aid, bonus_won)


