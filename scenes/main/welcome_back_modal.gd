extends ColorRect

## Welcome Back Modal ("ตื่นมาซอยเป็นไงบ้าง?") for O(1) Idle/Offline rewards.
## Shows Cash + EXP + items earned while sleeping (max 3 items, no Legend/Mythic)
## with [รับปกติ], [รับ x2 (แชร์ Telegram)], and [รับ x2 (20 Gems)].

signal closed(result: Dictionary)

const COLOR_CRIMSON := Color("#8b1e24")
const COLOR_GOLD := Color("#b45309")
const COLOR_CREAM := Color("#faf6ef")
const COLOR_CREAM_CARD := Color("#f3ead8")
const COLOR_DARK := Color("#1f2937")
const COLOR_MUTED := Color("#6b7280")
const COLOR_OK := Color("#15803d")
const COLOR_WARN := Color("#b91c1c")

@onready var modal_panel: PanelContainer = %ModalPanel
@onready var title_label: Label = %TitleLabel
@onready var duration_label: Label = %DurationLabel
@onready var rules_label: Label = %RulesLabel
@onready var rewards_panel: PanelContainer = %RewardsPanel
@onready var rewards_summary_label: Label = %RewardsSummaryLabel
@onready var items_header_label: Label = %ItemsHeaderLabel
@onready var items_list_box: VBoxContainer = %ItemsListBox
@onready var feedback_label: Label = %FeedbackLabel
@onready var btn_claim_normal: Button = %BtnClaimNormal
@onready var btn_claim_double_share: Button = %BtnClaimDoubleShare
@onready var btn_claim_double_gems: Button = %BtnClaimDoubleGems

var _summary: Dictionary = {}


func _ready() -> void:
	_apply_theme()
	btn_claim_normal.pressed.connect(_on_claim_pressed.bind("normal"))
	btn_claim_double_share.pressed.connect(_on_double_share_telegram_pressed)
	btn_claim_double_gems.pressed.connect(_on_claim_pressed.bind("double_gems"))
	_add_facebook_share_button()
	if SaveManager.has_pending_idle_reward():
		refresh_from_summary(SaveManager.get_pending_idle_reward())


func _apply_theme() -> void:
	modal_panel.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM, COLOR_GOLD, 12, 3))
	rewards_panel.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM_CARD, COLOR_CRIMSON, 8, 2))
	title_label.add_theme_color_override("font_color", COLOR_CRIMSON)
	duration_label.add_theme_color_override("font_color", COLOR_GOLD)
	rules_label.add_theme_color_override("font_color", COLOR_MUTED)
	rewards_summary_label.add_theme_color_override("font_color", COLOR_DARK)
	items_header_label.add_theme_color_override("font_color", COLOR_CRIMSON)
	feedback_label.add_theme_color_override("font_color", COLOR_WARN)

	_style_button(btn_claim_normal, COLOR_DARK, COLOR_GOLD, COLOR_CREAM)
	_style_button(btn_claim_double_share, Color("#0284c7"), COLOR_CREAM, COLOR_CREAM)
	_style_button(btn_claim_double_gems, COLOR_CRIMSON, COLOR_GOLD, COLOR_CREAM)
	for b in [btn_claim_normal, btn_claim_double_share, btn_claim_double_gems]:
		b.custom_minimum_size = Vector2(0, 48)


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


func open_with_summary(summary: Dictionary) -> void:
	visible = true
	refresh_from_summary(summary)


func refresh_from_summary(summary: Dictionary) -> void:
	_summary = summary.duplicate(true)
	feedback_label.text = ""

	var elapsed_sec: float = float(_summary.get("elapsed_sec", 0.0))
	var max_sec: float = float(_summary.get("max_offline_sec", 28800.0))
	var has_pass: bool = bool(_summary.get("has_battle_pass", false))
	var hours: int = int(floor(elapsed_sec / 3600.0))
	var mins: int = int(floor(fmod(elapsed_sec, 3600.0) / 60.0))
	var max_hours: int = int(round(max_sec / 3600.0))
	var pass_label: String = "Battle Pass" if has_pass else "ฟรี"

	duration_label.text = "ออฟไลน์ไป %d ชม. %d นาที (เพดาน %d ชม. — %s)" % [hours, mins, max_hours, pass_label]

	var cash_val: int = int(_summary.get("cash", 0))
	var exp_val: int = int(_summary.get("exp", 0))
	rewards_summary_label.text = "เงินสด Cash: +%d\n EXP: +%d"% [cash_val, exp_val]

	for child in items_list_box.get_children():
		child.queue_free()

	var items_var: Variant = _summary.get("items", [])
	var items_arr: Array = items_var as Array if items_var is Array else []
	items_header_label.text = "ระบบ Idle ออฟไลน์ (Cash & EXP เท่านั้น):"

	if items_arr.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "• ออฟไลน์เก็บ Cash & EXP เท่านั้น (เศษ Shard และอุปกรณ์ดรอปจากการกดล้วงกระเป๋าด้วยมือในซอย!)"
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.add_theme_font_size_override("font_size", 12)
		empty_lbl.add_theme_color_override("font_color", COLOR_MUTED)
		items_list_box.add_child(empty_lbl)
	else:
		for entry in items_arr:
			if not (entry is Dictionary):
				continue
			var it: Dictionary = entry
			var rarity: String = str(it.get("rarity", "C"))
			var lbl := Label.new()
			lbl.text = "• [%s] %s (%s)" % [rarity, str(it.get("name", "")), str(it.get("slot_id", ""))]
			lbl.add_theme_font_size_override("font_size", 12)
			lbl.add_theme_color_override("font_color", ConfigManager.get_rarity_color(rarity).darkened(0.15))
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			items_list_box.add_child(lbl)

	var gems_cost: int = int(_summary.get("double_claim_gems_cost", 20))
	var allow_share: bool = bool(_summary.get("double_claim_allow_share", true))
	var cur_gems: int = int(SaveManager.state.get("gems", 0))

	btn_claim_normal.text = "รับปกติ (Cash +%d | EXP +%d)" % [cash_val, exp_val]
	btn_claim_double_share.visible = allow_share
	btn_claim_double_gems.text = "รับ x2 (%d Gems)"% gems_cost
	btn_claim_double_gems.disabled = cur_gems < gems_cost


func _on_claim_pressed(mode: String) -> void:
	var res: Dictionary = SaveManager.claim_idle_offline_reward(mode)
	if not bool(res.get("ok", false)):
		feedback_label.text = "รับรางวัลไม่สำเร็จ: %s" % str(res.get("reason", ""))
		return
	visible = false
	closed.emit(res)


func _on_double_share_telegram_pressed() -> void:
	var sm: Node = get_node_or_null("/root/ShareManager")
	if sm != null:
		sm.call("share_to_telegram", "ตื่นมาเก็บของ Idle x2 ในเกม 2499 อันธพาลครองเมือง!", "welcome_back_idle")
	_on_claim_pressed("double_share_tg")


func _on_double_share_facebook_pressed() -> void:
	var sm: Node = get_node_or_null("/root/ShareManager")
	if sm != null:
		sm.call("share_to_facebook", "ตื่นมาเก็บของ Idle x2 ในเกม 2499 อันธพาลครองเมือง!", "welcome_back_idle")
	_on_claim_pressed("double_share_fb")


func _add_facebook_share_button() -> void:
	var btn_parent: Node = btn_claim_double_share.get_parent()
	if btn_parent == null:
		return
	var btn_fb := Button.new()
	btn_fb.name = "BtnClaimDoubleFacebook"
	btn_fb.custom_minimum_size = Vector2(0, 38)
	btn_fb.text = "รับ x2 (แชร์ Facebook)"
	_style_button(btn_fb, Color("#1877f2"), COLOR_GOLD, COLOR_CREAM)
	btn_fb.pressed.connect(_on_double_share_facebook_pressed)
	btn_parent.add_child(btn_fb)
	btn_parent.move_child(btn_fb, btn_claim_double_share.get_index() + 1)

