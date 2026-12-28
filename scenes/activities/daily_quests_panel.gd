extends Control

## Daily Quests Panel (7 quests = 100 pts, 30/60/100 chests) & 30-Day Battle Pass UI — Patch B

signal close_requested()

const COLOR_CRIMSON := Color("#8b1e24")
const COLOR_GOLD := Color("#b45309")
const COLOR_CREAM := Color("#faf6ef")
const COLOR_CREAM_CARD := Color("#f3ead8")
const COLOR_DARK := Color("#1f2937")
const COLOR_OK := Color("#15803d")
const COLOR_MUTED := Color("#6b7280")

@onready var modal_card: PanelContainer = %ModalCard
@onready var title_label: Label = %TitleLabel
@onready var points_bar: ProgressBar = %PointsBar
@onready var points_label: Label = %PointsLabel
@onready var chests_row: HBoxContainer = %ChestsRow
@onready var quests_list: VBoxContainer = %QuestsList
@onready var pass_status_label: Label = %PassStatusLabel
@onready var pass_buttons_row: HBoxContainer = %PassButtonsRow
@onready var feedback_label: Label = %FeedbackLabel
@onready var btn_close: Button = %BtnClose


func _ready() -> void:
	modal_card.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM, COLOR_GOLD, 12, 3))
	title_label.add_theme_color_override("font_color", COLOR_CRIMSON)
	points_label.add_theme_color_override("font_color", COLOR_GOLD)
	pass_status_label.add_theme_color_override("font_color", COLOR_DARK)
	feedback_label.add_theme_color_override("font_color", COLOR_OK)
	_style_btn(btn_close, COLOR_DARK, COLOR_GOLD)
	btn_close.pressed.connect(_on_close_pressed)
	EventBus.daily_quests_updated.connect(_on_quests_updated)
	refresh()


func open_panel() -> void:
	visible = true
	refresh()


func refresh() -> void:
	var st: Dictionary = SaveManager.get_daily_quests_status()
	var total_pts: int = int(st.get("total_points", 0))
	var max_pts: int = maxi(int(st.get("max_points", 100)), 100)
	points_bar.max_value = max_pts
	points_bar.value = total_pts
	points_label.text = "แต้มภารกิจรายวัน: %d / %d แต้ม" % [total_pts, max_pts]

	for ch in chests_row.get_children():
		ch.queue_free()
	for chest_var in st.get("chests", []):
		var chest: Dictionary = chest_var
		var req_pts: int = int(chest.get("points", 0))
		var reward_txt: String = str(chest.get("reward", ""))
		var claimed: bool = bool(chest.get("claimed", false))
		var unlocked: bool = bool(chest.get("unlocked", false))
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 56)
		btn.add_theme_font_size_override("font_size", 11)
		btn.text = "%d แต้ม (%s)\n%s"% [req_pts, "รับแล้ว" if claimed else ("เปิด!" if unlocked else "ล็อก"), reward_txt]
		btn.disabled = (not unlocked) or claimed
		_style_btn(btn, COLOR_GOLD if (unlocked and not claimed) else COLOR_MUTED, COLOR_CRIMSON)
		btn.pressed.connect(_on_claim_chest_pressed.bind(req_pts))
		chests_row.add_child(btn)

	btn_close.custom_minimum_size = Vector2(0, 48)
	for ch in quests_list.get_children():
		ch.queue_free()
	for q_var in st.get("quests", []):
		var q: Dictionary = q_var
		var row := Label.new()
		var done: bool = bool(q.get("done", false))
		row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_theme_font_size_override("font_size", 12)
		row.add_theme_color_override("font_color", COLOR_OK if done else COLOR_DARK)
		row.text = "%s %s (%d/%d) • +%d แต้ม" % [
			"[สำเร็จ]" if done else "•",
			str(q.get("name", "")),
			int(q.get("current", 0)),
			int(q.get("target", 1)),
			int(q.get("points", 0)),
		]
		quests_list.add_child(row)

	var bp_lv: int = int(st.get("battle_pass_level", 1))
	var bp_xp: int = int(st.get("battle_pass_xp", 0))
	var has_bp: bool = bool(st.get("has_battle_pass", false))
	pass_status_label.text = "สมุดบารมี 30 วัน (Battle Pass): Lv.%d / 30 (XP %d) • %s"% [
		bp_lv,
		bp_xp,
		"ปลดล็อกสายพรีเมียมแล้ว" if has_bp else "สายฟรี (ซื้อบัตรบารมีปลดล็อกสายพรีเมียม)",
	]
	for ch in pass_buttons_row.get_children():
		ch.queue_free()
	var btn_free := Button.new()
	btn_free.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_free.custom_minimum_size = Vector2(0, 48)
	btn_free.text = "รับสายฟรี Lv.%d" % bp_lv
	_style_btn(btn_free, COLOR_CRIMSON, COLOR_GOLD)
	btn_free.pressed.connect(_on_claim_bp_pressed.bind(bp_lv, false))
	pass_buttons_row.add_child(btn_free)

	var btn_paid := Button.new()
	btn_paid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_paid.custom_minimum_size = Vector2(0, 48)
	btn_paid.text = "รับพรีเมียม Lv.%d" % bp_lv
	btn_paid.disabled = not has_bp
	_style_btn(btn_paid, COLOR_GOLD if has_bp else COLOR_MUTED, COLOR_CRIMSON)
	btn_paid.pressed.connect(_on_claim_bp_pressed.bind(bp_lv, true))
	pass_buttons_row.add_child(btn_paid)


func _on_claim_chest_pressed(req_pts: int) -> void:
	var res: Dictionary = NetworkService.claim_daily_quest_chest(req_pts)
	if bool(res.get("ok", false)):
		var rw: Dictionary = res.get("rewards", {}) as Dictionary
		var parts: PackedStringArray = PackedStringArray()
		if int(rw.get("gems", 0)) > 0:
			parts.append("+%d Gems" % int(rw["gems"]))
		if int(rw.get("cash", 0)) > 0:
			parts.append("+%d Cash" % int(rw["cash"]))
		if int(rw.get("shards", 0)) > 0:
			parts.append("+%d %s Shards" % [int(rw["shards"]), str(rw.get("shard_type", "C"))])
		if int(rw.get("oliang_energy", 0)) > 0:
			parts.append("+%d โอเลี้ยงชูกำลัง" % int(rw["oliang_energy"]))
		feedback_label.text = "เปิดหีบ %d แต้มสำเร็จ! (%s)" % [req_pts, ", ".join(parts)]
	else:
		feedback_label.text = "เปิดหีบไม่สำเร็จ (%s)" % str(res.get("reason", ""))
	refresh()


func _on_claim_bp_pressed(day_lv: int, is_paid: bool) -> void:
	var res: Dictionary = SaveManager.claim_battle_pass_reward(day_lv, is_paid)
	if bool(res.get("ok", false)):
		feedback_label.text = "รับรางวัลสมุดบารมี Lv.%d สำเร็จ! (+%d Cash, +%d Gems)" % [
			day_lv,
			int(res.get("cash", 0)),
			int(res.get("gems", 0)),
		]
	else:
		feedback_label.text = "รับรางวัลไม่ได้ (%s)" % str(res.get("reason", ""))
	refresh()


func _on_quests_updated(_total_pts: int) -> void:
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
