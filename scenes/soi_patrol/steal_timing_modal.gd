extends Control

## Pickpocket Timing Bar Modal (Patch K — 10-Charge, Fast 3-Sweep, Black Miss Zone).
## ~1.0s per single sweep across the bar, up to 3 full round-trip sweeps (Left->Right->Left = 1 round).
##  - Black (#18181B, left & right edges): Pure MISS — zero items/shards dropped (consumes 1 steal charge)
##  - Green (42%+ width, widens with DEX): Success (1-3 Item-Specific Shards + 50% Enhance Stone + full-item roll)
##  - Gold (10%+ center sweet spot): Jackpot (Shard x2 + 100% Enhance Stone + 1.5x full-item chance)

signal timing_completed(zone: String, target_data: Dictionary, needle_pos: float)
signal timing_cancelled()

const COLOR_CRIMSON := Color("#8b1e24")
const COLOR_GOLD := Color("#b45309")
const COLOR_GOLD_BRIGHT := Color("#f59e0b")
const COLOR_GOLD_LIGHT := Color("#fde047")
const COLOR_CREAM := Color("#faf6ef")
const COLOR_DARK := Color("#1f2937")
const COLOR_GREEN := Color("#16a34a")
const COLOR_BLACK_MISS := Color("#18181B")
const COLOR_RED := Color("#dc2626")

const BASE_SWEEP_DURATION_SEC := 1.02
const MAX_ROUND_TRIPS := 3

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

var _sweep_counter_label: Label = null
var _charge_timer_label: Label = null
var _legend_label: Label = null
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
var _max_elapsed: float = BASE_SWEEP_DURATION_SEC * 2.0 * float(MAX_ROUND_TRIPS)
var _current_round: int = 1
var _timer_refresh_accum: float = 0.0

const RESULT_HOLD_SEC := 0.45


func _ready() -> void:
	visible = false
	_ensure_patch_k_labels()
	_apply_theme()
	btn_strike.pressed.connect(trigger_stop)
	btn_cancel.pressed.connect(_on_cancel_pressed)


func _ensure_patch_k_labels() -> void:
	var card_vbox: Node = bar_track.get_parent() if bar_track != null else null
	if card_vbox == null:
		return
	_legend_label = card_vbox.get_node_or_null("LegendLabel") as Label
	if _legend_label != null:
		_legend_label.text = "ดำ: วืด! ไม่ได้ของเลย | เขียว (42%+): เศษ 1–3 + หิน 50% | ทอง (10%): เศษ x2 + หิน 100% + ไอเทม x1.5!"
		_legend_label.add_theme_color_override("font_color", COLOR_DARK)
	if card_vbox.get_node_or_null("ChargeStatusRow") == null:
		var charge_row := HBoxContainer.new()
		charge_row.name = "ChargeStatusRow"
		charge_row.alignment = BoxContainer.ALIGNMENT_CENTER
		charge_row.add_theme_constant_override("separation", 6)
		var hand_ic := TextureRect.new()
		hand_ic.name = "StealChargeIcon"
		hand_ic.texture = UIStyle2499.load_tex(UIStyle2499.TEX_ICON_STEAL)
		hand_ic.custom_minimum_size = Vector2(20, 20)
		hand_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		hand_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		charge_row.add_child(hand_ic)
		_charge_timer_label = Label.new()
		_charge_timer_label.name = "ChargeTimerLabel"
		_charge_timer_label.add_theme_font_size_override("font_size", 14)
		_charge_timer_label.add_theme_color_override("font_color", COLOR_CRIMSON)
		_charge_timer_label.text = "แต้มล้วง: เต็ม 10/10"
		charge_row.add_child(_charge_timer_label)
		card_vbox.add_child(charge_row)
		card_vbox.move_child(charge_row, target_info_label.get_index() + 1)
	if card_vbox.get_node_or_null("SweepCounterLabel") == null:
		_sweep_counter_label = Label.new()
		_sweep_counter_label.name = "SweepCounterLabel"
		_sweep_counter_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_sweep_counter_label.add_theme_font_size_override("font_size", 15)
		_sweep_counter_label.add_theme_color_override("font_color", COLOR_GOLD)
		_sweep_counter_label.add_theme_color_override("font_outline_color", Color("#111111"))
		_sweep_counter_label.add_theme_constant_override("outline_size", 2)
		_sweep_counter_label.text = "รอบที่ 1/%d" % MAX_ROUND_TRIPS
		card_vbox.add_child(_sweep_counter_label)
		card_vbox.move_child(_sweep_counter_label, bar_track.get_index())


func _refresh_charge_timer_text() -> void:
	if _charge_timer_label == null:
		return
	var stam: Dictionary = SaveManager.get_stamina_snapshot()
	var cur_s: int = int(stam.get("steal_current", 0))
	var max_s: int = int(stam.get("steal_max", 10))
	if cur_s >= max_s:
		_charge_timer_label.text = "แต้มล้วง: เต็ม %d/%d" % [cur_s, max_s]
		_charge_timer_label.add_theme_color_override("font_color", COLOR_GREEN)
	else:
		var rem_s: int = SaveManager.get_steal_stamina_refill_remaining()
		@warning_ignore("integer_division")
		var mins: int = rem_s / 60
		var secs: int = rem_s % 60
		_charge_timer_label.text = "แต้มล้วง: %d/%d • เติม +1 ใน %02d:%02d" % [cur_s, max_s, mins, secs]
		_charge_timer_label.add_theme_color_override("font_color", COLOR_CRIMSON)


func _gui_input(event: InputEvent) -> void:
	if not visible or not _is_holding_result:
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		_commit_and_close()


func _process(delta: float) -> void:
	if visible:
		_timer_refresh_accum += delta
		if _timer_refresh_accum >= 0.5:
			_timer_refresh_accum = 0.0
			_refresh_charge_timer_text()
	if _is_holding_result:
		_result_hold_remaining -= delta
		if _result_hold_remaining <= 0.0:
			_commit_and_close()
		return
	if not _is_active:
		return
	_elapsed += delta
	var speed: float = 1.0 / maxf(_sweep_duration, 0.35)
	_needle_norm += _needle_dir * speed * delta
	if _needle_norm >= 1.0:
		_needle_norm = 1.0 - (_needle_norm - 1.0)
		_needle_dir = -1.0
	elif _needle_norm <= 0.0:
		_needle_norm = absf(_needle_norm)
		_needle_dir = 1.0
	_needle_norm = clampf(_needle_norm, 0.0, 1.0)
	_update_needle_visual()

	var round_dur: float = maxf(_sweep_duration * 2.0, 0.5)
	var new_round: int = clampi(int(floor(_elapsed / round_dur)) + 1, 1, MAX_ROUND_TRIPS)
	if new_round != _current_round:
		_current_round = new_round
		_update_sweep_counter_label()

	if _elapsed >= _max_elapsed:
		# 3 full back-and-forth sweeps timed out without tapping -> pure Black MISS
		_finish_with_zone("black")


func _update_sweep_counter_label() -> void:
	if _sweep_counter_label != null:
		_sweep_counter_label.text = "รอบที่ %d/%d" % [_current_round, MAX_ROUND_TRIPS]


func get_current_sweep_round() -> int:
	return _current_round


static func compute_zone_layout(dex: int, anti_steal_pct: float) -> Dictionary:
	var clean_dex: int = maxi(dex, 0)
	var clean_anti: float = clampf(anti_steal_pct, 0.0, 0.75)

	# Patch K: Wider Green Zone (42% base, scales slightly wider with DEX) & Gold Center (10% base)
	var green_w: float = clampf(0.42 + float(clean_dex) * 0.003, 0.42, 0.66)
	var gold_w: float = clampf(0.10 + float(clean_dex) * 0.001, 0.10, 0.18)

	# Centered on the track so blind instant tapping at x=0 always lands in Black Miss Zone!
	var center: float = 0.50
	var green_start: float = clampf(center - green_w * 0.5, 0.14, 0.45)
	var green_end: float = clampf(center + green_w * 0.5, 0.55, 0.86)
	var gold_start: float = clampf(center - gold_w * 0.5, green_start, green_end)
	var gold_end: float = clampf(center + gold_w * 0.5, green_start, green_end)

	# Snappy ~0.95s-1.10s per single sweep; target's anti_steal amulet speeds up needle
	var speed_mult: float = 1.0 + clean_anti * 0.75
	var sweep_sec: float = clampf(BASE_SWEEP_DURATION_SEC / speed_mult, 0.62, 1.10)
	var round_trips: int = MAX_ROUND_TRIPS

	return {
		"dex": clean_dex,
		"anti_steal_pct": clean_anti,
		"green_width": green_end - green_start,
		"gold_width": gold_end - gold_start,
		"black_width": 1.0 - (green_end - green_start),
		"green_start": green_start,
		"green_end": green_end,
		"gold_start": gold_start,
		"gold_end": gold_end,
		"speed_mult": speed_mult,
		"sweep_duration_sec": sweep_sec,
		"max_round_trips": round_trips,
		"max_elapsed_sec": sweep_sec * 2.0 * float(round_trips),
	}


static func evaluate_needle(norm_pos: float, layout: Dictionary) -> String:
	var p: float = clampf(norm_pos, 0.0, 1.0)
	var gs: float = float(layout.get("gold_start", 0.45))
	var ge: float = float(layout.get("gold_end", 0.55))
	if p >= gs and p <= ge:
		return "gold"
	var grs: float = float(layout.get("green_start", 0.29))
	var gre: float = float(layout.get("green_end", 0.71))
	if p >= grs and p <= gre:
		return "green"
	return "black"


func open_for_target(target_data: Dictionary) -> Dictionary:
	_ensure_patch_k_labels()
	_target_data = target_data.duplicate(true)
	var player_dex: int = int(SaveManager.computed_stats.get("DEX", 1))
	var anti_steal_pct: float = NetworkService.get_target_anti_steal_pct(_target_data)
	_layout = compute_zone_layout(player_dex, anti_steal_pct)
	_sweep_duration = float(_layout["sweep_duration_sec"])
	_max_elapsed = float(_layout["max_elapsed_sec"])
	_needle_norm = 0.0
	_needle_dir = 1.0
	_elapsed = 0.0
	_current_round = 1
	_timer_refresh_accum = 0.0
	_is_active = true
	_is_holding_result = false
	_pending_zone = ""
	_result_hold_remaining = 0.0
	visible = true

	var tname: String = str(_target_data.get("name", "เป้าหมายในซอย"))
	var ttier: int = int(_target_data.get("tier", 1))
	target_info_label.text = "เป้าหมาย: %s (T%d)" % [tname, ttier]
	var anti_txt: String = " | พระกันล้วง %.0f%% (เข็มไว x%.2f!)" % [anti_steal_pct * 100.0, float(_layout["speed_mult"])] if anti_steal_pct > 0.0 else " | เข็ม %.2fs/เที่ยว (%d รอบไป-กลับ)" % [_sweep_duration, MAX_ROUND_TRIPS]
	stats_hint_label.text = "DEX %d (เขียว %.0f%% • ทอง %.0f%%)%s" % [
		player_dex,
		float(_layout["green_width"]) * 100.0,
		float(_layout["gold_width"]) * 100.0,
		anti_txt,
	]
	_refresh_charge_timer_text()
	_update_sweep_counter_label()
	result_label.text = "กดหยุดให้ตรงเขียวหรือทอง! (ดำ = วืด ไม่ได้ของเลย)"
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
			result_label.text = "ทอง! เศษ x2 + การันตีหินตีบวก 100% + บูสต์ไอเทม x1.5!"
			result_label.add_theme_color_override("font_color", COLOR_GOLD)
			if am != null and am.has_method("play_sfx"):
				am.call("play_sfx", "gacha_ssr")
		"green":
			result_label.text = "เข้าโซนเขียว! รับเศษ 1–3 ชิ้น + ลุ้นหินตีบวกและไอเทม!"
			result_label.add_theme_color_override("font_color", COLOR_GREEN)
			if am != null and am.has_method("play_sfx"):
				am.call("play_sfx", "coin")
		_:
			result_label.text = "วืด! ไม่ได้ของเลย (เสีย 1 แต้มล้วง)"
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
	red_fill.color = COLOR_BLACK_MISS
	red_fill.position = Vector2.ZERO
	red_fill.size = Vector2(track_w, track_h)

	var grs: float = float(_layout.get("green_start", 0.29))
	var gre: float = float(_layout.get("green_end", 0.71))
	green_zone.position = Vector2(track_w * grs, 2.0)
	green_zone.size = Vector2(track_w * (gre - grs), track_h - 4.0)

	var gs: float = float(_layout.get("gold_start", 0.45))
	var ge: float = float(_layout.get("gold_end", 0.55))
	gold_zone.position = Vector2(track_w * gs, 1.0)
	gold_zone.size = Vector2(track_w * (ge - gs), track_h - 2.0)


func _update_needle_visual() -> void:
	var track_w: float = maxf(bar_track.size.x, 360.0)
	var nx: float = clampf(_needle_norm * track_w - 4.0, 0.0, track_w - 8.0)
	needle_rect.position.x = nx


func _apply_theme() -> void:
	UIStyle2499.apply_panel(modal_card, "modal")
	bar_track.add_theme_stylebox_override("panel", _make_box(COLOR_BLACK_MISS, COLOR_GOLD_BRIGHT, 6, 2))
	red_fill.color = COLOR_BLACK_MISS
	title_label.add_theme_color_override("font_color", COLOR_CRIMSON)
	title_label.add_theme_font_size_override("font_size", 22)
	target_info_label.add_theme_color_override("font_color", COLOR_DARK)
	target_info_label.add_theme_font_size_override("font_size", 16)
	stats_hint_label.add_theme_color_override("font_color", COLOR_GOLD)
	stats_hint_label.add_theme_font_size_override("font_size", 14)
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
