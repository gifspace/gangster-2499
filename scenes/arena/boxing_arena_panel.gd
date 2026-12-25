extends Control

## Boxing Arena Panel (เวทีมวยสนาม) — Patch B
## PvE Infinite Tower (Floor 1 -> 100+, Boss every 10 floors drops S Shard + Stat point)
## PvP Arena (5 tickets/day from config, awards Stat Tomes + Cash)

signal close_requested()

const COLOR_CRIMSON := Color("#8b1e24")
const COLOR_GOLD := Color("#b45309")
const COLOR_CREAM := Color("#faf6ef")
const COLOR_CREAM_CARD := Color("#f3ead8")
const COLOR_DARK := Color("#1f2937")
const COLOR_OK := Color("#15803d")

@onready var modal_card: PanelContainer = %ModalCard
@onready var title_label: Label = %TitleLabel
@onready var tower_status_label: Label = %TowerStatusLabel
@onready var btn_tower_fight: Button = %BtnTowerFight
@onready var pvp_status_label: Label = %PvpStatusLabel
@onready var btn_pvp_fight: Button = %BtnPvpFight
@onready var feedback_label: Label = %FeedbackLabel
@onready var btn_close: Button = %BtnClose


func _ready() -> void:
	_setup_arena_bg()
	modal_card.add_theme_stylebox_override("panel", _make_box(Color(COLOR_CREAM.r, COLOR_CREAM.g, COLOR_CREAM.b, 0.90), COLOR_GOLD, 12, 3))
	title_label.add_theme_color_override("font_color", COLOR_CRIMSON)
	tower_status_label.add_theme_color_override("font_color", COLOR_DARK)
	pvp_status_label.add_theme_color_override("font_color", COLOR_DARK)
	feedback_label.add_theme_color_override("font_color", COLOR_OK)
	_style_btn(btn_tower_fight, COLOR_CRIMSON, COLOR_GOLD)
	_style_btn(btn_pvp_fight, COLOR_GOLD, COLOR_CRIMSON)
	_style_btn(btn_close, COLOR_DARK, COLOR_GOLD)

	btn_tower_fight.pressed.connect(_on_tower_pressed)
	btn_pvp_fight.pressed.connect(_on_pvp_pressed)
	btn_close.pressed.connect(_on_close_pressed)
	EventBus.arena_updated.connect(_on_arena_updated)
	refresh()


func _setup_arena_bg() -> void:
	var bg_path: String = "res://assets/bg/arena_bg.webp"
	if not ResourceLoader.exists(bg_path):
		return
	var bg_tex: Texture2D = load(bg_path) as Texture2D
	if bg_tex == null:
		return
	var bg_rect := TextureRect.new()
	bg_rect.name = "ArenaBgTexture"
	bg_rect.texture = bg_tex
	bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg_rect)
	move_child(bg_rect, 0)


func open_panel() -> void:
	visible = true
	refresh()


func refresh() -> void:
	var st: Dictionary = SaveManager.get_boxing_arena_status()
	var floor_num: int = int(st.get("tower_floor", 1))
	var is_boss: bool = bool(st.get("next_is_boss", false))
	var tickets: int = int(st.get("pvp_tickets", 0))
	var max_tickets: int = int(st.get("pvp_max_tickets", 5))
	tower_status_label.text = "หอคอยนักมวย (PvE Infinite Tower)\nชั้นปัจจุบัน: %d (สูงสุดที่ผ่าน: %d)\n%s"% [
		floor_num,
		int(st.get("highest_floor", 0)),
		"ชั้นนี้เป็นบอส! ชนะรับ 3 S Shards + 1 PWR ถาวร"if is_boss else "ทุก 10 ชั้นเจอบอส (แจก S Shard & แต้ม Stat)",
	]
	btn_tower_fight.text = "ท้าชกชั้น %d%s"% [floor_num, "(BOSS)"if is_boss else ""]

	var rival: Dictionary = SaveManager.pick_wave9_rival_snapshot(-1, false)
	var rival_plate: String = str(rival.get("nameplate", "คู่ปรับซอย Lv.1"))
	pvp_status_label.text = "สนามประลอง PvP Arena\nคู่ชก: %s\nตั๋ววันนี้: %d / %d • ชนะสะสม: %d • ตำรา Stat: %d เล่ม"% [
		rival_plate,
		tickets,
		max_tickets,
		int(st.get("pvp_wins", 0)),
		int(st.get("stat_tomes", 0)),
	]
	btn_pvp_fight.disabled = tickets <= 0
	btn_pvp_fight.text = "ขึ้นชก PvP (-1 ตั๋ว)"if tickets > 0 else "ตั๋ววันนี้หมดแล้ว"


func _on_tower_pressed() -> void:
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", "bell")
	var res: Dictionary = SaveManager.challenge_tower_floor()
	if bool(res.get("ok", false)):
		var msg: String = "ชนะชั้น %d! +%d Cash, +%d EXP" % [
			int(res.get("cleared_floor", 1)),
			int(res.get("reward_cash", 0)),
			int(res.get("reward_exp", 0)),
		]
		if bool(res.get("is_boss", false)):
			msg += " + %d S Shard + %d PWR!" % [int(res.get("s_shards_gained", 0)), int(res.get("stat_pts_gained", 0))]
		feedback_label.text = msg
		refresh()


func _on_pvp_pressed() -> void:
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", "bell")
	var res: Dictionary = SaveManager.challenge_pvp_arena()
	if bool(res.get("ok", false)):
		feedback_label.text = "ชนะ PvP! +%d Cash + 1 ตำรา Stat (รวม %d เล่ม)" % [
			int(res.get("reward_cash", 0)),
			int(res.get("stat_tomes_total", 0)),
		]
	else:
		feedback_label.text = "ตั๋ว PvP วันนี้หมดแล้ว"
	refresh()


func _on_arena_updated(_floor: int, _tickets: int) -> void:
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
