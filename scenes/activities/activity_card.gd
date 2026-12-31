extends PanelContainer

## Generic reusable Activity Card for all 10 activities (Wave 1-3).
## Driven entirely by activity_data Dictionary from res://data/game_config.json.

signal execute_requested(activity_id: String)

const COLOR_CRIMSON := Color("#8b1e24")
const COLOR_GOLD := Color("#b45309")
const COLOR_CREAM := Color("#faf6ef")
const COLOR_CREAM_CARD := Color("#f3ead8")
const COLOR_DARK := Color("#1f2937")
const COLOR_MUTED := Color("#6b7280")
const COLOR_READY_BG := Color("#15803d")
const COLOR_WAVE2 := Color("#9a3412")
const COLOR_WAVE3 := Color("#6b21a8")

@onready var wave_badge_panel: PanelContainer = %WaveBadgePanel
@onready var wave_badge_label: Label = %WaveBadgeLabel
@onready var activity_name_label: Label = %ActivityNameLabel
@onready var ready_badge_panel: PanelContainer = %ReadyBadgePanel
@onready var ready_badge_label: Label = %ReadyBadgeLabel
@onready var reward_label: Label = %RewardLabel
@onready var cooldown_label: Label = %CooldownLabel
@onready var action_button: Button = %ActionButton

var activity_data: Dictionary = {}
var _activity_id: String = ""
var _tick_acc: float = 0.0
var _last_ready_state: bool = false
var _last_display_sec: int = -1


func _ready() -> void:
	_apply_base_theme()
	action_button.pressed.connect(_on_action_button_pressed)
	if not activity_data.is_empty():
		_apply_activity_data()
		refresh_state(true)


func _process(delta: float) -> void:
	if _activity_id.is_empty():
		return
	_tick_acc += delta
	if _tick_acc >= 0.25:
		_tick_acc = 0.0
		refresh_state(false)


func setup(data: Dictionary) -> void:
	activity_data = data.duplicate(true)
	_activity_id = str(activity_data.get("id", ""))
	if is_node_ready():
		_apply_activity_data()
		refresh_state(true)


func get_activity_id() -> String:
	return _activity_id


func refresh_state(force: bool = false) -> void:
	if _activity_id.is_empty() or not is_node_ready():
		return

	var rem_sec: float = SaveManager.get_activity_cooldown_remaining(_activity_id)
	var is_ready: bool = rem_sec <= 0.0
	var display_sec: int = int(ceil(rem_sec))

	if not force and is_ready == _last_ready_state and display_sec == _last_display_sec:
		return

	_last_ready_state = is_ready
	_last_display_sec = display_sec

	ready_badge_panel.visible = is_ready
	action_button.disabled = not is_ready

	if is_ready:
		var base_cd_sec: int = int(SaveManager.get_effective_activity_cooldown_sec(activity_data))
		cooldown_label.text = "คูลดาวน์: %s • พร้อมทำทันที" % _format_mm_ss(base_cd_sec)
		cooldown_label.add_theme_color_override("font_color", COLOR_READY_BG)
		action_button.text = "[ทำเลย!]"
		UIStyle2499.apply_panel(self, "parchment")
		UIStyle2499.apply_button(action_button, "crimson", 16)
	else:
		var mm_ss: String = _format_mm_ss(display_sec)
		cooldown_label.text = "เหลือเวลา: %s" % mm_ss
		cooldown_label.add_theme_color_override("font_color", COLOR_MUTED)
		action_button.text = mm_ss
		add_theme_stylebox_override("panel", _make_box(COLOR_CREAM_CARD, COLOR_MUTED, 8, 1))
		UIStyle2499.apply_button(action_button, "dark_wood", 15)


func _apply_base_theme() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	UIStyle2499.apply_panel(self, "parchment")
	ready_badge_panel.add_theme_stylebox_override("panel", _make_box(COLOR_READY_BG, COLOR_GOLD, 5, 1))
	ready_badge_label.add_theme_color_override("font_color", COLOR_CREAM)
	ready_badge_label.add_theme_font_size_override("font_size", 14)
	wave_badge_label.add_theme_color_override("font_color", COLOR_CREAM)
	wave_badge_label.add_theme_font_size_override("font_size", 14)
	activity_name_label.add_theme_color_override("font_color", COLOR_CRIMSON)
	activity_name_label.add_theme_font_size_override("font_size", 17)
	reward_label.add_theme_color_override("font_color", COLOR_DARK)
	reward_label.add_theme_font_size_override("font_size", 15)
	cooldown_label.add_theme_font_size_override("font_size", 14)
	action_button.custom_minimum_size = Vector2(104, 46)
	UIStyle2499.apply_button(action_button, "crimson", 16)


func _apply_activity_data() -> void:
	var wave_num: int = int(activity_data.get("wave", 1))
	wave_badge_label.text = "W%d" % wave_num
	var wave_col: Color = COLOR_GOLD
	if wave_num == 2:
		wave_col = COLOR_WAVE2
	elif wave_num >= 3:
		wave_col = COLOR_WAVE3
	wave_badge_panel.add_theme_stylebox_override("panel", _make_box(wave_col, COLOR_DARK, 5, 1))

	activity_name_label.text = str(activity_data.get("name", _activity_id))
	var reward_code: String = str(activity_data.get("reward", ""))
	reward_label.text = "รางวัลหลัก: %s" % _format_reward_text(reward_code)


func _format_reward_text(reward_code: String) -> String:
	match reward_code:
		"cash_small + exp":
			return "เงินสด Cash + Active EXP"
		"cha_buff + bid_value":
			return "บัฟ DEF + ค่าตัวบิดดิ้งพุ่ง (ระวังโดนจับจีบซ้อน!)"
		"cash_mult_1.5_to_3":
			return "ลุ้นเงิน x1.5–x3 เท่า (พลาดมีหมดตูด!)"
		"cash_big + item_roll":
			return "เงินสดก้อนโต + เศษตั๋วรีโรล"
		"cash + aura":
			return "เงินส่วย Cash + บัฟ AURA"
		"steal_and_drop_buff":
			return "บัฟสอดแนม: ล้วงแม่นและดรอปดีขึ้น"
		"exp_big + steal_cd_buff":
			return "EXP ก้อนใหญ่ + บัฟลดคูลดาวน์ขโมย (ระวังแหกโค้ง!)"
		"reroll_ticket_shards_or_gems":
			return "Gems หรือ เศษตั๋วรีโรล + Cash"
		"prize_cash + title":
			return "เงินรางวัลมวยงานวัด + ฉายาแชมป์"
		"soi_100_buff_1h":
			return "บัฟทั้งซอย 100 คน นาน 1 ชม. + Gems"
		_:
			return reward_code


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


func _on_action_button_pressed() -> void:
	if _activity_id.is_empty():
		return
	execute_requested.emit(_activity_id)
