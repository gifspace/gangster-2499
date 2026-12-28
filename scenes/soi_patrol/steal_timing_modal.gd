extends Control

## Pickpocket Timing Bar Modal (Patch F — Anti-AutoClicker Skill Interaction).
## 1.8s horizontal needle-sweep bar with 3 zones:
##  - Red (outer): Caught — counter-slap + Soi Chat shame log (spamming blindly hits Red!)
##  - Green (middle): Success
##  - Gold (center sweet spot): Success + x1.5 rare item/amulet drop bonus
## Player integer DEX widens Green/Gold zones; target's anti_steal amulet speeds up the needle.

signal timing_completed(zone: String, target_data: Dictionary, needle_pos: float)
signal timing_cancelled()

const COLOR_CRIMSON := Color("#8b1e24")
const COLOR_GOLD := Color("#b45309")
const COLOR_GOLD_BRIGHT := Color("#f59e0b")
const COLOR_GOLD_LIGHT := Color("#fde047")
const COLOR_CREAM := Color("#faf6ef")
const COLOR_DARK := Color("#1f2937")
const COLOR_GREEN := Color("#16a34a")
const COLOR_RED := Color("#dc2626")

const BASE_SWEEP_DURATION_SEC := 1.8

@onready var modal_card: PanelContainer = %ModalCard
@onready var title_label: Label = %TitleLabel
@onready var target_info_label: Label = %TargetInfoLabel
@onready var stats_hint_label: Label = %StatsHintLabel
@onready var bar_track: Panel = %BarTrack
@onready var red_fill: ColorRect = %RedFill
@onready var green_zone: ColorRect = %GreenZone
@onready var gold_zone: ColorRect = %GoldZone
@onready var needle_rect: ColorRect = %NeedleRect
@onready var result_label: Label = %ResultLabel
@onready var btn_strike: Button = %BtnStrike
@onready var btn_cancel: Button = %BtnCancel

var _target_data: Dictionary = {}
var _layout: Dictionary = {}
var _is_active: bool = false
var _is_holding_result: bool = false
var _pending_zone: String = ""
var _pending_needle: float = 0.0
var _result_hold_remaining: float = 0.0
var _needle_norm: float = 0.0
var _needle_dir: float = 1.0
var _elapsed: float = 0.0
var _sweep_duration: float = BASE_SWEEP_DURATION_SEC
var _max_elapsed: float = BASE_SWEEP_DURATION_SEC * 2.0

const RESULT_HOLD_SEC := 0.45


func _ready() -> void:
	visible = false
	_apply_theme()
	btn_strike.pressed.connect(trigger_stop)
	btn_cancel.pressed.connect(_on_cancel_pressed)


func _gui_input(event: InputEvent) -> void:
	if not visible or not _is_holding_result:
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		_commit_and_close()


func _process(delta: float) -> void:
	if _is_holding_result:
		_result_hold_remaining -= delta
		if _result_hold_remaining <= 0.0:
			_commit_and_close()
		return
	if not _is_active:
		return
	_elapsed += delta
	var speed: float = 1.0 / maxf(_sweep_duration, 0.4)
	_needle_norm += _needle_dir * speed * delta
	if _needle_norm >= 1.0:
		_needle_norm = 1.0 - (_needle_norm - 1.0)
		_needle_dir = -1.0
	elif _needle_norm <= 0.0:
		_needle_norm = absf(_needle_norm)
		_needle_dir = 1.0
	_needle_norm = clampf(_needle_norm, 0.0, 1.0)
	_update_needle_visual()
	if _elapsed >= _max_elapsed:
		# Full out-and-back sweep timed out without tapping -> automatic Red
		_finish_with_zone("red")


static func compute_zone_layout(dex: int, anti_steal_pct: float) -> Dictionary:
	var clean_dex: int = maxi(dex, 0)
	var clean_anti: float = clampf(anti_steal_pct, 0.0, 0.75)

	# Higher integer DEX widens Green & Gold sweet spots smoothly
	var green_w: float = clampf(0.24 + float(clean_dex) * 0.008, 0.24, 0.56)
	var gold_w: float = clampf(0.06 + float(clean_dex) * 0.0025, 0.06, 0.18)

	# Centered on the track so blind instant tapping at x=0 always lands in Red!
	var center: float = 0.50
	var green_start: float = clampf(center - green_w * 0.5, 0.12, 0.45)
	var green_end: float = clampf(center + green_w * 0.5, 0.55, 0.88)
	var gold_start: float = clampf(center - gold_w * 0.5, green_start, green_end)
	var gold_end: float = clampf(center + gold_w * 0.5, green_start, green_end)

	# Target's anti_steal amulet speeds up the sweeping needle (shorter sweep_duration_sec)
	var speed_mult: float = 1.0 + clean_anti * 1.6
	var sweep_sec: float = clampf(BASE_SWEEP_DURATION_SEC / speed_mult, 0.65, BASE_SWEEP_DURATION_SEC)

	return {
		"dex": clean_dex,
		"anti_steal_pct": clean_anti,
		"green_width": green_end - green_start,
		"gold_width": gold_end - gold_start,
		"green_start": green_start,
		"green_end": green_end,
		"gold_start": gold_start,
		"gold_end": gold_end,
		"speed_mult": speed_mult,
		"sweep_duration_sec": sweep_sec,
		"max_elapsed_sec": sweep_sec * 2.0,
	}


static func evaluate_needle(norm_pos: float, layout: Dictionary) -> String:
	var p: float = clampf(norm_pos, 0.0, 1.0)
	var gs: float = float(layout.get("gold_start", 0.47))
	var ge: float = float(layout.get("gold_end", 0.53))
	if p >= gs and p <= ge:
		return "gold"
	var grs: float = float(layout.get("green_start", 0.38))
	var gre: float = float(layout.get("green_end", 0.62))
	if p >= grs and p <= gre:
		return "green"
	return "red"


func open_for_target(target_data: Dictionary) -> Dictionary:
	_target_data = target_data.duplicate(true)
	var player_dex: int = int(SaveManager.computed_stats.get("DEX", 1))
	var anti_steal_pct: float = NetworkService.get_target_anti_steal_pct(_target_data)
	_layout = compute_zone_layout(player_dex, anti_steal_pct)
	_sweep_duration = float(_layout["sweep_duration_sec"])
	_max_elapsed = _sweep_duration * 2.0
	_needle_norm = 0.0
	_needle_dir = 1.0
	_elapsed = 0.0
	_is_active = true
	_is_holding_result = false
	_pending_zone = ""
	_result_hold_remaining = 0.0
	visible = true

	var tname: String = str(_target_data.get("name", "เป้าหมายในซอย"))
	var ttier: int = int(_target_data.get("tier", 1))
	target_info_label.text = "เป้าหมาย: %s (T%d)" % [tname, ttier]
	var anti_txt: String = " | พระกันล้วง %.0f%% (เข็มไว x%.2f!)" % [anti_steal_pct * 100.0, float(_layout["speed_mult"])] if anti_steal_pct > 0.0 else " | ความไวเข็ม %.2fs (ไป-กลับ)" % _sweep_duration
	stats_hint_label.text = "DEX %d (โซนเขียว %.0f%% • ทอง %.0f%%)%s" % [
		player_dex,
		float(_layout["green_width"]) * 100.0,
		float(_layout["gold_width"]) * 100.0,
		anti_txt,
	]
	result_label.text = "กดให้ตรงแถบเขียวหรือทอง! ทอง = เศษ x2 + การันตีหินตีบวก 100%!"
	result_label.add_theme_color_override("font_color", COLOR_DARK)
	btn_strike.disabled = false

	_apply_zone_visuals()
	_update_needle_visual()
	return _layout.duplicate(true)


func trigger_stop() -> String:
	if _is_holding_result:
		var z: String = _pending_zone
		_commit_and_close()
		return z
	if not _is_active:
		return ""
	var zone: String = evaluate_needle(_needle_norm, _layout)
	_finish_with_zone(zone)
	return zone


func _finish_with_zone(zone: String) -> void:
	_is_active = false
	var am: Node = get_node_or_null("/root/AudioManager")
	match zone:
		"gold":
			result_label.text = "จังหวะทอง! เศษ x2 + การันตีหินตีบวก 100% & บูสต์ดรอปไอเทม!"
			result_label.add_theme_color_override("font_color", COLOR_GOLD)
			if am != null and am.has_method("play_sfx"):
				am.call("play_sfx", "gacha_ssr")
		"green":
			result_label.text = "เข้าโซนเขียว! กำลังลุ้นมือเบากับดวง..."
			result_label.add_theme_color_override("font_color", COLOR_GREEN)
			if am != null and am.has_method("play_sfx"):
				am.call("play_sfx", "coin")
		_:
			result_label.text = "พลาดโซนแดง! โดนตบสวน + ประจานลงแชตซอย!"
			result_label.add_theme_color_override("font_color", COLOR_RED)
			if am != null and am.has_method("play_sfx"):
				am.call("play_sfx", "punch")

	_pending_zone = zone
	_pending_needle = _needle_norm
	if DisplayServer.get_name() == "headless":
		_commit_and_close()
	else:
		_is_holding_result = true
		_result_hold_remaining = RESULT_HOLD_SEC
		btn_strike.disabled = false


func _commit_and_close() -> void:
	var zone_out: String = _pending_zone
	var needle_out: float = _pending_needle
	_is_holding_result = false
	_pending_zone = ""
	_result_hold_remaining = 0.0
	btn_strike.disabled = true
	visible = false
	timing_completed.emit(zone_out, _target_data.duplicate(true), needle_out)


func _on_cancel_pressed() -> void:
	if _is_holding_result:
		_commit_and_close()
		return
	_is_active = false
	_is_holding_result = false
	visible = false
	timing_cancelled.emit()


func _apply_zone_visuals() -> void:
	var track_w: float = maxf(bar_track.size.x, 360.0)
	var track_h: float = maxf(bar_track.size.y, 34.0)
	red_fill.position = Vector2.ZERO
	red_fill.size = Vector2(track_w, track_h)

	var grs: float = float(_layout.get("green_start", 0.38))
	var gre: float = float(_layout.get("green_end", 0.62))
	green_zone.position = Vector2(track_w * grs, 2.0)
	green_zone.size = Vector2(track_w * (gre - grs), track_h - 4.0)

	var gs: float = float(_layout.get("gold_start", 0.47))
	var ge: float = float(_layout.get("gold_end", 0.53))
	gold_zone.position = Vector2(track_w * gs, 1.0)
	gold_zone.size = Vector2(track_w * (ge - gs), track_h - 2.0)


func _update_needle_visual() -> void:
	var track_w: float = maxf(bar_track.size.x, 360.0)
	var nx: float = clampf(_needle_norm * track_w - 4.0, 0.0, track_w - 8.0)
	needle_rect.position.x = nx


func _apply_theme() -> void:
	UIStyle2499.apply_panel(modal_card, "modal")
	bar_track.add_theme_stylebox_override("panel", _make_box(COLOR_DARK, COLOR_GOLD_BRIGHT, 6, 2))
	title_label.add_theme_color_override("font_color", COLOR_CRIMSON)
	title_label.add_theme_font_size_override("font_size", 22)
	target_info_label.add_theme_color_override("font_color", COLOR_DARK)
	target_info_label.add_theme_font_size_override("font_size", 16)
	stats_hint_label.add_theme_color_override("font_color", COLOR_GOLD)
	stats_hint_label.add_theme_font_size_override("font_size", 15)
	result_label.add_theme_color_override("font_color", COLOR_DARK)
	result_label.add_theme_font_size_override("font_size", 16)
	btn_strike.custom_minimum_size = Vector2(0, 56)
	btn_cancel.custom_minimum_size = Vector2(0, 48)
	UIStyle2499.apply_button(btn_strike, "crimson", 19)
	UIStyle2499.apply_button(btn_cancel, "dark_wood", 16)


func _make_box(bg: Color, border: Color, radius: int, border_w: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_corner_radius_all(radius)
	box.set_border_width_all(border_w)
	return box


func _style_button(btn: Button, bg: Color, _border: Color, _text_col: Color) -> void:
	var variant: String = "crimson"
	if bg == COLOR_GOLD or bg == COLOR_GOLD_BRIGHT:
		variant = "gold"
	elif bg == COLOR_DARK:
		variant = "dark_wood"
	UIStyle2499.apply_button(btn, variant)
