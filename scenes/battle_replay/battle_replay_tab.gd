extends Control

## Battle Replay Tab (Day 5) — 2499 อันธพาลครองเมือง
## - Pre-battle screen: Soi Rank leaderboard (ชิงหัวโจกซอย) + Province Rival Sois + [ยกพวกตี!] + [ดูรีเพลย์ล่าสุด]
## - Deterministic Auto-Battle Resolver: 5v5 power calculation (PWR, AURA, skills, combos, equipment) -> 10-15s Timeline Event Array
## - 2D Street Clash with kunio_avatar, Tween rush, Screen Shake, floating damage numbers
## - Rare Weapon Flex Spotlight: 1.0s freeze-frame camera zoom + Gold (or Purple-Gold for MYTHIC) flash + cheeky Thai quote
## - Live Reaction Bar ([อย่างเถื่อน], [สมน้ำหน้า], [ขอซื้อตัวเลย!] -> EventBus.bidding_requested) + Victory Summary + [แชร์ลง Telegram]

const KUNIO_AVATAR_SCENE: PackedScene = preload("res://scenes/avatar/kunio_avatar.tscn")

const COLOR_CRIMSON := Color("#8b1e24")
const COLOR_GOLD := Color("#b45309")
const COLOR_GOLD_BRIGHT := Color("#f59e0b")
const COLOR_MYTHIC_PURPLE := Color("#9333ea")
const COLOR_CREAM := Color("#faf6ef")
const COLOR_CREAM_CARD := Color("#f3ead8")
const COLOR_DARK := Color("#1f2937")
const COLOR_MUTED := Color("#6b7280")
const COLOR_OK := Color("#15803d")
const COLOR_WARN := Color("#dc2626")

const RIVAL_SOIS: Array[Dictionary] = [
	{
		"id": "soi_2_old_market",
		"name": "ซอย 2 ตลาดเก่า",
		"power_mult": 0.90,
		"star_name": "พี่เสือ ตลาดเก่า",
		"star_tier": 3,
		"star_rarity": "S",
		"star_slot": "weapon",
		"star_item": "โซ่เหล็กแต่ง",
	},
	{
		"id": "soi_4_tha_tian",
		"name": "ซอย 4 ท่าเตียน",
		"power_mult": 1.02,
		"star_name": "เฮียก้อง ท่าเตียน",
		"star_tier": 3,
		"star_rarity": "LEGEND",
		"star_slot": "weapon",
		"star_item": "กีตาร์โปร่งทองคำ",
	},
	{
		"id": "soi_7_bang_lamphu",
		"name": "ซอย 7 บางลำพู",
		"power_mult": 1.12,
		"star_name": "เจ๊หงส์ บางลำพู",
		"star_tier": 4,
		"star_rarity": "LEGEND",
		"star_slot": "flex",
		"star_item": "ลูกสมุนถือพัด",
	},
	{
		"id": "soi_9_yaowarat",
		"name": "ซอย 9 เยาวราช",
		"power_mult": 1.24,
		"star_name": "เจ้าพ่อมังกร เยาวราช",
		"star_tier": 4,
		"star_rarity": "MYTHIC",
		"star_slot": "weapon",
		"star_item": "ปืนฉีดน้ำทองคำรุ่นปู่พระนคร",
	},
]

const SOI_BOSS_CONTENDERS: Array[Dictionary] = [
	{"rank": 1, "name": "พี่เสือ หัวโจกซอย 1", "tier": 4, "rarity": "MYTHIC", "item": "ปืนฉีดน้ำทองคำรุ่นปู่พระนคร", "pwr_est": 920},
	{"rank": 2, "name": "เจ๊แดง ปากซอย", "tier": 3, "rarity": "LEGEND", "item": "กีตาร์โปร่งทองคำ", "pwr_est": 740},
	{"rank": 3, "name": "ไอ้ดำ หมัดสั่ง", "tier": 3, "rarity": "S", "item": "โซ่เหล็กแต่ง", "pwr_est": 590},
]

@onready var prep_scroll: ScrollContainer = %PrepScroll
@onready var header_card: PanelContainer = %HeaderCard
@onready var title_label: Label = %TitleLabel
@onready var status_label: Label = %StatusLabel
@onready var btn_start_brawl: Button = %BtnStartBrawl
@onready var btn_watch_last_replay: Button = %BtnWatchLastReplay

@onready var soi_rank_card: PanelContainer = %SoiRankCard
@onready var soi_rank_title: Label = %SoiRankTitle
@onready var soi_rank_list: VBoxContainer = %SoiRankList
@onready var btn_challenge_boss: Button = %BtnChallengeBoss

@onready var rival_sois_card: PanelContainer = %RivalSoisCard
@onready var rival_sois_title: Label = %RivalSoisTitle
@onready var rival_sois_list: VBoxContainer = %RivalSoisList

@onready var replay_root: VBoxContainer = %ReplayRoot
@onready var battle_hud_panel: PanelContainer = %BattleHudPanel
@onready var team_a_label: Label = %TeamALabel
@onready var team_b_label: Label = %TeamBLabel
@onready var team_a_hp_bar: ProgressBar = %TeamAHpBar
@onready var team_b_hp_bar: ProgressBar = %TeamBHpBar
@onready var clock_label: Label = %ClockLabel
@onready var btn_skip_replay: Button = %BtnSkipReplay

@onready var arena_stage: Panel = %ArenaStage
@onready var camera_rig: Node2D = %CameraRig
@onready var street_backdrop: Node2D = %StreetBackdrop
@onready var fighters_layer: Node2D = %FightersLayer
@onready var effects_layer: Node2D = %EffectsLayer

@onready var spotlight_overlay: ColorRect = %SpotlightOverlay
@onready var spotlight_card: PanelContainer = %SpotlightCard
@onready var spotlight_rarity_label: Label = %SpotlightRarityLabel
@onready var spotlight_avatar_anchor: Control = %SpotlightAvatarAnchor
@onready var spotlight_item_label: Label = %SpotlightItemLabel
@onready var spotlight_quote_label: Label = %SpotlightQuoteLabel

@onready var ticker_panel: PanelContainer = %TickerPanel
@onready var ticker_label: Label = %TickerLabel
@onready var reaction_bar: HBoxContainer = %ReactionBar
@onready var reaction_toast_label: Label = %ReactionToastLabel

@onready var summary_overlay: ColorRect = %SummaryOverlay
@onready var summary_card: PanelContainer = %SummaryCard
@onready var summary_title_label: Label = %SummaryTitleLabel
@onready var summary_body_label: Label = %SummaryBodyLabel
@onready var share_feedback_label: Label = %ShareFeedbackLabel
@onready var btn_share_telegram: Button = %BtnShareTelegram
@onready var btn_bid_mvp: Button = %BtnBidMvp
@onready var btn_replay_again: Button = %BtnReplayAgain
@onready var btn_back_to_prep: Button = %BtnBackToPrep

var _selected_rival_idx: int = 0
var _active_replay: Dictionary = {}
var _is_playing: bool = false
var _is_frozen_spotlight: bool = false
var _replay_elapsed: float = 0.0
var _spotlight_remaining: float = 0.0
var _timeline_cursor: int = 0
var _spotlight_triggers_played: int = 0
var _fighter_nodes: Dictionary = {} # key -> {root, avatar, hp_bar, base_pos, side, data, hp, max_hp}
var _spotlight_avatar: Node2D = null
var _camera_base_pos: Vector2 = Vector2(252.0, 170.0)
var _camera_tween: Tween
var _shake_tween: Tween
var _flash_tween: Tween
var _mounted_modals: Array[Control] = []


func _ready() -> void:
	_apply_theme()
	_build_street_backdrop()
	_build_reaction_buttons()
	_connect_signals()
	_setup_patch_b_arena_and_war()
	_mount_battle_modals_on_top_layer()
	_setup_help_button()
	refresh_all()


func _exit_tree() -> void:
	for m in _mounted_modals:
		if m != null and is_instance_valid(m):
			m.queue_free()
	_mounted_modals.clear()


func _mount_battle_modals_on_top_layer() -> void:
	var vfx: Node = get_node_or_null("/root/VfxManager")
	if vfx == null or not vfx.has_method("attach_modal"):
		return
	for m in [_arena_panel, summary_overlay, spotlight_overlay]:
		if m != null and is_instance_valid(m):
			vfx.call("attach_modal", m, 90)
			if not _mounted_modals.has(m):
				_mounted_modals.append(m)


func _setup_help_button() -> void:
	var info_script: GDScript = load("res://scenes/common/info_popup_modal.gd") as GDScript
	if title_label != null and title_label.get_parent() != null:
		var p: Node = title_label.get_parent()
		if p.get_node_or_null("BrawlTitleRow") == null:
			var idx: int = title_label.get_index()
			var row := HBoxContainer.new()
			row.name = "BrawlTitleRow"
			row.add_theme_constant_override("separation", 8)
			p.add_child(row)
			p.move_child(row, idx)
			p.remove_child(title_label)
			title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(title_label)
			var btn := Button.new()
			btn.name = "BtnHelpBrawl"
			btn.text = "?"
			btn.custom_minimum_size = Vector2(36, 36)
			btn.add_theme_font_size_override("font_size", 16)
			_style_button(btn, COLOR_GOLD, COLOR_CRIMSON, COLOR_CREAM)
			btn.pressed.connect(func() -> void: info_script.call("show_topic", self, "brawl"))
			row.add_child(btn)


func _process(delta: float) -> void:
	if not _is_playing:
		return

	if _is_frozen_spotlight:
		_spotlight_remaining -= delta
		if _spotlight_remaining <= 0.0:
			_end_spotlight_freeze()
		return

	_replay_elapsed += delta
	var total_dur: float = float(_active_replay.get("duration_sec", 12.0))
	clock_label.text = "%.1f / %.1f วิ" % [minf(_replay_elapsed, total_dur), total_dur]

	var timeline: Array = _active_replay.get("timeline", [])
	while _timeline_cursor < timeline.size():
		var ev_var: Variant = timeline[_timeline_cursor]
		if not (ev_var is Dictionary):
			_timeline_cursor += 1
			continue
		var ev: Dictionary = ev_var
		var ev_time: float = float(ev.get("time", 0.0))
		if ev_time > _replay_elapsed:
			break
		_timeline_cursor += 1
		_execute_timeline_event(ev)
		if _is_frozen_spotlight or not _is_playing:
			break


func _apply_theme() -> void:
	for card in [header_card, soi_rank_card, rival_sois_card]:
		UIStyle2499.apply_panel(card, "parchment")
	UIStyle2499.apply_panel(battle_hud_panel, "wood")
	UIStyle2499.apply_panel(arena_stage, "wood")
	UIStyle2499.apply_panel(ticker_panel, "parchment")
	UIStyle2499.apply_panel(spotlight_card, "wood")
	UIStyle2499.apply_panel(summary_card, "modal")

	for t_lbl in [title_label, soi_rank_title, rival_sois_title, summary_title_label]:
		t_lbl.add_theme_color_override("font_color", COLOR_CRIMSON)
		t_lbl.add_theme_font_size_override("font_size", 21)

	status_label.add_theme_color_override("font_color", COLOR_DARK)
	status_label.add_theme_font_size_override("font_size", 15)
	team_a_label.add_theme_color_override("font_color", Color("#93c5fd"))
	team_a_label.add_theme_font_size_override("font_size", 15)
	team_b_label.add_theme_color_override("font_color", Color("#fca5a5"))
	team_b_label.add_theme_font_size_override("font_size", 15)
	clock_label.add_theme_color_override("font_color", COLOR_GOLD_BRIGHT)
	clock_label.add_theme_font_size_override("font_size", 16)
	ticker_label.add_theme_color_override("font_color", COLOR_DARK)
	ticker_label.add_theme_font_size_override("font_size", 15)
	reaction_toast_label.add_theme_color_override("font_color", COLOR_CRIMSON)
	reaction_toast_label.add_theme_font_size_override("font_size", 15)
	summary_body_label.add_theme_color_override("font_color", COLOR_DARK)
	summary_body_label.add_theme_font_size_override("font_size", 16)
	share_feedback_label.add_theme_color_override("font_color", COLOR_OK)
	share_feedback_label.add_theme_font_size_override("font_size", 15)
	spotlight_rarity_label.add_theme_color_override("font_color", COLOR_GOLD_BRIGHT)
	spotlight_rarity_label.add_theme_font_size_override("font_size", 18)

	btn_start_brawl.custom_minimum_size = Vector2(0, 54)
	UIStyle2499.apply_button(btn_start_brawl, "crimson", 18)
	btn_watch_last_replay.custom_minimum_size = Vector2(156, 54)
	UIStyle2499.apply_button(btn_watch_last_replay, "dark_wood", 16)
	btn_challenge_boss.custom_minimum_size = Vector2(0, 54)
	UIStyle2499.apply_button(btn_challenge_boss, "gold", 17)
	spotlight_item_label.add_theme_color_override("font_color", COLOR_CREAM)
	spotlight_item_label.add_theme_font_size_override("font_size", 18)
	spotlight_quote_label.add_theme_color_override("font_color", Color("#fde68a"))
	spotlight_quote_label.add_theme_font_size_override("font_size", 15)

	var hp_bg := _make_box(Color("#111827"), COLOR_GOLD, 4, 1)
	team_a_hp_bar.add_theme_stylebox_override("background", hp_bg)
	team_a_hp_bar.add_theme_stylebox_override("fill", _make_box(Color("#2563eb"), COLOR_CREAM, 4, 0))
	team_b_hp_bar.add_theme_stylebox_override("background", hp_bg)
	team_b_hp_bar.add_theme_stylebox_override("fill", _make_box(COLOR_CRIMSON, COLOR_CREAM, 4, 0))

	_style_button(btn_start_brawl, COLOR_CRIMSON, COLOR_GOLD_BRIGHT, COLOR_CREAM)
	_style_button(btn_watch_last_replay, COLOR_DARK, COLOR_GOLD, COLOR_CREAM)
	_style_button(btn_challenge_boss, COLOR_GOLD, COLOR_CRIMSON, COLOR_CREAM)
	_style_button(btn_skip_replay, COLOR_DARK, COLOR_GOLD, COLOR_CREAM)
	_style_button(btn_share_telegram, Color("#0284c7"), COLOR_CREAM, COLOR_CREAM)
	_style_button(btn_bid_mvp, COLOR_GOLD, COLOR_CRIMSON, COLOR_CREAM)
	_style_button(btn_replay_again, COLOR_DARK, COLOR_GOLD, COLOR_CREAM)
	_style_button(btn_back_to_prep, COLOR_CRIMSON, COLOR_GOLD, COLOR_CREAM)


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


func _connect_signals() -> void:
	btn_start_brawl.pressed.connect(_on_start_brawl_pressed)
	btn_watch_last_replay.pressed.connect(_on_watch_last_replay_pressed)
	btn_challenge_boss.pressed.connect(_on_challenge_boss_pressed)
	btn_skip_replay.pressed.connect(_on_skip_replay_pressed)
	btn_share_telegram.pressed.connect(_on_share_telegram_pressed)
	btn_bid_mvp.pressed.connect(_on_bid_mvp_pressed)
	btn_replay_again.pressed.connect(_on_replay_again_pressed)
	btn_back_to_prep.pressed.connect(_on_back_to_prep_pressed)

	EventBus.stamina_changed.connect(_on_stamina_changed)
	EventBus.stats_recalculated.connect(_on_stats_recalculated)


func _build_reaction_buttons() -> void:
	for child in reaction_bar.get_children():
		child.queue_free()

	var reactions: Array[String] = ConfigManager.get_battle_reactions()
	for label_text in reactions:
		var btn := Button.new()
		btn.text = label_text
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 40)
		btn.add_theme_font_size_override("font_size", 13)
		if label_text.find("ซื้อตัว") != -1:
			_style_button(btn, COLOR_GOLD, COLOR_CRIMSON, COLOR_CREAM)
		elif label_text.find("เถื่อน") != -1:
			_style_button(btn, COLOR_CRIMSON, COLOR_GOLD_BRIGHT, COLOR_CREAM)
		else:
			_style_button(btn, COLOR_DARK, COLOR_GOLD, COLOR_CREAM)
		btn.pressed.connect(_on_reaction_pressed.bind(label_text))
		reaction_bar.add_child(btn)


func _build_street_backdrop() -> void:
	for child in street_backdrop.get_children():
		child.queue_free()

	# Warm 2499 evening sepia sky
	_add_poly(street_backdrop, PackedVector2Array([
		Vector2(-360, -240), Vector2(360, -240), Vector2(360, -10), Vector2(-360, -10)
	]), Color("#4a2c20"))

	# Retro Bangkok wooden shophouses silhouette
	var shop_colors: Array[Color] = [Color("#3b2319"), Color("#522b1e"), Color("#3e2723"), Color("#4e2a1f")]
	for i in range(6):
		var sx: float = -330.0 + float(i) * 112.0
		_add_poly(street_backdrop, PackedVector2Array([
			Vector2(sx, -160), Vector2(sx + 104, -160), Vector2(sx + 104, -10), Vector2(sx, -10)
		]), shop_colors[i % shop_colors.size()])
		# Crimson/gold shop awning
		_add_poly(street_backdrop, PackedVector2Array([
			Vector2(sx - 2, -62), Vector2(sx + 106, -62), Vector2(sx + 100, -44), Vector2(sx + 4, -44)
		]), COLOR_CRIMSON if (i % 2 == 0) else COLOR_GOLD)
		# Warm window glow
		_add_poly(street_backdrop, PackedVector2Array([
			Vector2(sx + 18, -135), Vector2(sx + 44, -135), Vector2(sx + 44, -95), Vector2(sx + 18, -95)
		]), Color("#f59e0b", 0.45))
		_add_poly(street_backdrop, PackedVector2Array([
			Vector2(sx + 60, -135), Vector2(sx + 86, -135), Vector2(sx + 86, -95), Vector2(sx + 60, -95)
		]), Color("#f59e0b", 0.35))

	# Sidewalk curb
	_add_poly(street_backdrop, PackedVector2Array([
		Vector2(-360, -10), Vector2(360, -10), Vector2(360, 22), Vector2(-360, 22)
	]), Color("#786552"))

	# Asphalt Soi 2499 road
	_add_poly(street_backdrop, PackedVector2Array([
		Vector2(-360, 22), Vector2(360, 22), Vector2(360, 240), Vector2(-360, 240)
	]), Color("#2c2521"))

	# Center dashed street line
	for j in range(9):
		var dx: float = -300.0 + float(j) * 74.0
		_add_poly(street_backdrop, PackedVector2Array([
			Vector2(dx, 92), Vector2(dx + 40, 92), Vector2(dx + 40, 99), Vector2(dx, 99)
		]), Color("#d97706", 0.65))


func _add_poly(parent_node: Node2D, pts: PackedVector2Array, col: Color) -> Polygon2D:
	var p := Polygon2D.new()
	p.polygon = pts
	p.color = col
	parent_node.add_child(p)
	return p


func refresh_all() -> void:
	if not _is_playing:
		prep_scroll.visible = true
		replay_root.visible = false
		summary_overlay.visible = false
	_refresh_battle_unlock_banners()
	_refresh_prep_header()
	_refresh_soi_rank_list()
	_refresh_rival_sois_list()


var _brawl_lock_banner: PanelContainer = null


func _refresh_battle_unlock_banners() -> void:
	var brawl_unlocked: bool = SaveManager.is_feature_unlocked("tier2_suite")
	var arena_unlocked: bool = SaveManager.is_feature_unlocked("tier3_suite")
	var parent_vb: Node = header_card.get_parent() if header_card != null else null
	if _brawl_lock_banner == null and parent_vb != null:
		_brawl_lock_banner = PanelContainer.new()
		_brawl_lock_banner.name = "BrawlLockBanner"
		UIStyle2499.apply_panel(_brawl_lock_banner, "wood")
		var lbl := Label.new()
		lbl.name = "BrawlLockLabel"
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 16)
		lbl.add_theme_color_override("font_color", Color("#fde047"))
		_brawl_lock_banner.add_child(lbl)
		parent_vb.add_child(_brawl_lock_banner)
		parent_vb.move_child(_brawl_lock_banner, 0)
	if _brawl_lock_banner != null:
		var lbl: Label = _brawl_lock_banner.get_node_or_null("BrawlLockLabel") as Label
		if not brawl_unlocked:
			_brawl_lock_banner.visible = true
			if lbl != null:
				lbl.text = "[ล็อก] ศึกยกพวกตี 5v5 — %s\n(สังเวียนมวยงานวัดปลดล็อกที่ Lv.25 / ขั้น 3)" % SaveManager.get_feature_unlock_requirement_text("tier2_suite")
		elif not arena_unlocked:
			_brawl_lock_banner.visible = true
			if lbl != null:
				lbl.text = "ศึกยกพวกตี 5v5 ปลดล็อกแล้ว! • สังเวียนมวยงานวัด %s" % SaveManager.get_feature_unlock_requirement_text("tier3_suite")
		else:
			_brawl_lock_banner.visible = false


func _refresh_prep_header() -> void:
	var stam: Dictionary = SaveManager.get_stamina_snapshot()
	var brawl_cur: int = int(stam.get("brawl_current", 0))
	var brawl_max: int = int(stam.get("brawl_max", 5))
	var soi_rank: int = int(SaveManager.state.get("soi_rank", 7))
	var wins: int = int(SaveManager.state.get("battle_wins", 0))
	var losses: int = int(SaveManager.state.get("battle_losses", 0))
	var player_pwr: int = SaveManager.get_player_battle_power()
	var combo_cnt: int = int(SaveManager.computed_stats.get("active_combo_count", 0))
	var soi_name: String = str(SaveManager.state.get("soi_id", "ซอย 1"))
	var province: String = str(SaveManager.state.get("province", "พระนคร"))

	var hot_note: String = ""
	var hot_info: Dictionary = SaveManager.get_active_hot_time()
	if bool(hot_info.get("active", false)):
		var ev: Dictionary = hot_info.get("event", {})
		if bool(ev.get("no_loss_penalty", false)):
			hot_note = "\n [Hot-Time: %s] แพ้ไม่เสียค่าปรับ!"% str(ev.get("name", ""))

	status_label.text = "ซอยของคุณ: %s (%s) • อันดับในซอย #%d\nพลังรบเดี่ยว: %d (คอมโบ %d ชุด) | สถิติ: ชนะ %d / แพ้ %d\nแต้มยกพวกตี (Brawl Stamina): %d / %d%s" % [
		soi_name,
		province,
		soi_rank,
		player_pwr,
		combo_cnt,
		wins,
		losses,
		brawl_cur,
		brawl_max,
		hot_note,
	]

	var rival: Dictionary = RIVAL_SOIS[clampi(_selected_rival_idx, 0, RIVAL_SOIS.size() - 1)]
	btn_start_brawl.text = "ยกพวกตี %s! (ใช้ 1 แต้มตี)"% str(rival["name"])
	btn_start_brawl.disabled = brawl_cur <= 0
	btn_challenge_boss.disabled = brawl_cur <= 0

	var last_rep: Dictionary = SaveManager.get_last_battle_replay()
	btn_watch_last_replay.disabled = last_rep.is_empty()
	if last_rep.is_empty():
		btn_watch_last_replay.text = "ดูรีเพลย์ล่าสุด (ยังไม่มี)"
	else:
		btn_watch_last_replay.text = "ดูรีเพลย์ล่าสุด (%s)"% str(last_rep.get("rival_soi_name", ""))


func _refresh_soi_rank_list() -> void:
	for child in soi_rank_list.get_children():
		child.queue_free()

	var player_rank: int = int(SaveManager.state.get("soi_rank", 7))
	var player_name: String = str(SaveManager.state.get("player_name", "ไอ้หนุ่มซอย 1"))
	var player_pwr: int = SaveManager.get_player_battle_power()

	for entry in SOI_BOSS_CONTENDERS:
		var row := PanelContainer.new()
		var r_col: Color = ConfigManager.get_rarity_color(str(entry["rarity"]))
		row.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM, r_col, 6, 2))
		soi_rank_list.add_child(row)

		var m := MarginContainer.new()
		for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
			m.add_theme_constant_override(side, 6)
		row.add_child(m)

		var lbl := Label.new()
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", COLOR_DARK)
		lbl.text = "#%d %s (Tier %d) — พลัง ~%d | [%s] %s" % [
			int(entry["rank"]),
			str(entry["name"]),
			int(entry["tier"]),
			int(entry["pwr_est"]),
			str(entry["rarity"]),
			str(entry["item"]),
		]
		m.add_child(lbl)

	var me_lbl := Label.new()
	me_lbl.add_theme_font_size_override("font_size", 12)
	me_lbl.add_theme_color_override("font_color", COLOR_CRIMSON)
	me_lbl.text = "อันดับของคุณตอนนี้: #%d %s (พลัง %d) — ชนะศึกชิงหัวโจกเพื่อไต่อันดับ!"% [player_rank, player_name, player_pwr]
	me_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	soi_rank_list.add_child(me_lbl)


func _refresh_rival_sois_list() -> void:
	for child in rival_sois_list.get_children():
		child.queue_free()

	var base_team_est: int = maxi(SaveManager.get_player_battle_power() * 4, 600)
	for i in range(RIVAL_SOIS.size()):
		var rival: Dictionary = RIVAL_SOIS[i]
		var is_sel: bool = (i == _selected_rival_idx)
		var est_pwr: int = int(round(float(base_team_est) * float(rival["power_mult"])))
		var rarity: String = str(rival["star_rarity"])
		var border_col: Color = COLOR_CRIMSON if is_sel else ConfigManager.get_rarity_color(rarity)
		var bg_col: Color = Color("#fef3c7") if is_sel else COLOR_CREAM

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _make_box(bg_col, border_col, 8, 3 if is_sel else 1))
		rival_sois_list.add_child(card)

		var m := MarginContainer.new()
		for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
			m.add_theme_constant_override(side, 8)
		card.add_child(m)

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 8)
		m.add_child(hbox)

		var info := Label.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_theme_font_size_override("font_size", 12)
		info.add_theme_color_override("font_color", COLOR_DARK)
		info.text = "%s (พลังรวมทีม ~%d)\nตัวตึง: %s (T%d) ถือ [%s] %s" % [
			str(rival["name"]),
			est_pwr,
			str(rival["star_name"]),
			int(rival["star_tier"]),
			rarity,
			str(rival["star_item"]),
		]
		hbox.add_child(info)

		var pick_btn := Button.new()
		pick_btn.custom_minimum_size = Vector2(76, 36)
		pick_btn.add_theme_font_size_override("font_size", 12)
		pick_btn.text = "เลือกแล้ว" if is_sel else "เลือกซอย"
		_style_button(pick_btn, COLOR_OK if is_sel else COLOR_DARK, COLOR_GOLD, COLOR_CREAM)
		pick_btn.pressed.connect(_on_select_rival_soi.bind(i))
		hbox.add_child(pick_btn)


# --- Auto-Battle Resolver (Deterministic Timeline 10-15s) ---


func resolve_auto_battle(target_info: Dictionary, mode: String = "soi_vs_soi") -> Dictionary:
	var cfg: Dictionary = ConfigManager.get_battle_replay_config()
	var dur_range: Variant = cfg.get("duration_sec", [10, 15])
	var min_dur: float = 10.0
	var max_dur: float = 15.0
	if dur_range is Array and (dur_range as Array).size() >= 2:
		min_dur = float((dur_range as Array)[0])
		max_dur = float((dur_range as Array)[1])
	var freeze_sec: float = ConfigManager.get_spotlight_freeze_sec()

	var player_pwr: int = SaveManager.get_player_battle_power()
	var team_a: Array[Dictionary] = _build_player_team(player_pwr)
	var team_b: Array[Dictionary] = _build_rival_team(target_info, player_pwr)

	var team_a_power: int = 0
	for f in team_a:
		team_a_power += int(f.get("power", 100))
	var team_b_power: int = 0
	for f in team_b:
		team_b_power += int(f.get("power", 100))

	# Small variance (+/- 6%) so close fights stay exciting while higher power wins reliably
	var roll_a: float = float(team_a_power) * randf_range(0.95, 1.06)
	var roll_b: float = float(team_b_power) * randf_range(0.95, 1.06)
	var player_won: bool = roll_a >= roll_b

	var total_dur: float = snappedf(clampf(randf_range(11.4, 13.8), min_dur, max_dur), 0.1)
	var timeline: Array[Dictionary] = []

	# 0.2s: Both squads rush into the street!
	timeline.append({
		"time": 0.2,
		"type": "clash_charge",
		"text": "ยกพวกประจันหน้า! %s ปะทะ %s กลางถนนซอย 2499!"% [
			str(SaveManager.state.get("soi_id", "ซอย 1")),
			str(target_info.get("name", "ซอยคู่แข่ง")),
		],
	})

	# Track simulated HP for each fighter
	var hp_map: Dictionary = {}
	for f in team_a:
		hp_map[str(f["key"])] = int(f["max_hp"])
	for f in team_b:
		hp_map[str(f["key"])] = int(f["max_hp"])

	# Pick spotlight candidates (S, LEGEND, MYTHIC or Tier 4 aura) from both sides
	var spotlight_queue: Array[Dictionary] = []
	for f in team_a:
		var sp: Dictionary = get_fighter_spotlight_info(f)
		if bool(sp.get("eligible", false)):
			spotlight_queue.append({"fighter": f, "side": "A", "info": sp})
			break
	for f in team_b:
		var sp: Dictionary = get_fighter_spotlight_info(f)
		if bool(sp.get("eligible", false)):
			spotlight_queue.append({"fighter": f, "side": "B", "info": sp})
			break

	# Generate evenly spaced combat beats across 1.2s -> (total_dur - 1.0s)
	var beat_times: Array[float] = []
	var t_cursor: float = 1.2
	while t_cursor <= total_dur - 1.2:
		beat_times.append(snappedf(t_cursor, 0.2))
		t_cursor += 1.05

	var spotlight_slots: Dictionary = {}
	if spotlight_queue.size() >= 1 and beat_times.size() >= 4:
		spotlight_slots[2] = spotlight_queue[0]
	if spotlight_queue.size() >= 2 and beat_times.size() >= 7:
		spotlight_slots[5] = spotlight_queue[1]

	var spotlight_count: int = 0
	for beat_idx in range(beat_times.size()):
		var bt: float = beat_times[beat_idx]
		if spotlight_slots.has(beat_idx):
			var sp_entry: Dictionary = spotlight_slots[beat_idx]
			var sp_attacker: Dictionary = sp_entry["fighter"]
			var side: String = str(sp_entry["side"])
			var sp_info: Dictionary = sp_entry["info"]
			var sp_target: Dictionary = _pick_alive_fighter(team_b if side == "A" else team_a, hp_map)
			var sp_dmg: int = int(round(float(sp_attacker.get("power", 200)) * 0.55))
			var sp_tgt_key: String = str(sp_target["key"])
			hp_map[sp_tgt_key] = maxi(int(hp_map[sp_tgt_key]) - sp_dmg, 10)
			spotlight_count += 1
			timeline.append({
				"time": bt,
				"type": "rare_spotlight",
				"side": side,
				"attacker_key": str(sp_attacker["key"]),
				"attacker_name": str(sp_attacker["name"]),
				"attacker_state": sp_attacker.get("avatar_state", {}),
				"target_key": sp_tgt_key,
				"target_name": str(sp_target["name"]),
				"rarity": str(sp_info["rarity"]),
				"item_name": str(sp_info["item_name"]),
				"flash_theme": "purple_gold" if bool(sp_info["is_mythic"]) else "gold",
				"freeze_sec": freeze_sec,
				"damage": sp_dmg,
				"quote": str(sp_info["quote"]),
				"text": "ช็อตขิง! %s"% str(sp_info["quote"]),
			})
			continue

		var atk_side: String = "A" if ((beat_idx % 2 == 0) == player_won or (beat_idx % 3 == 0)) else "B"
		if beat_idx >= beat_times.size() - 2:
			atk_side = "A" if player_won else "B"
		var atk_team: Array[Dictionary] = team_a if atk_side == "A" else team_b
		var def_team: Array[Dictionary] = team_b if atk_side == "A" else team_a
		var attacker: Dictionary = _pick_alive_fighter(atk_team, hp_map)
		var target: Dictionary = _pick_alive_fighter(def_team, hp_map)
		var is_crit: bool = (beat_idx % 3 == 1)
		var dmg_mult: float = 0.34 if is_crit else 0.22
		if (atk_side == "A" and player_won) or (atk_side == "B" and not player_won):
			dmg_mult *= 1.25
		var dmg: int = maxi(int(round(float(attacker.get("power", 150)) * dmg_mult)), 25)
		var tgt_key: String = str(target["key"])
		hp_map[tgt_key] = maxi(int(hp_map[tgt_key]) - dmg, 0)

		timeline.append({
			"time": bt,
			"type": "attack_hit",
			"side": atk_side,
			"attacker_key": str(attacker["key"]),
			"attacker_name": str(attacker["name"]),
			"target_key": tgt_key,
			"target_name": str(target["name"]),
			"damage": dmg,
			"is_crit": is_crit,
			"text": "%s ซัด %s %s -%d!" % [
				str(attacker["name"]),
				str(target["name"]),
				"เข้าเต็มเบ้า (CRIT!)" if is_crit else "กระเด็น",
				dmg,
			],
		})

		if int(hp_map[tgt_key]) <= 0:
			timeline.append({
				"time": snappedf(bt + 0.15, 0.05),
				"type": "knockout",
				"target_key": tgt_key,
				"target_name": str(target["name"]),
				"text": "%s ร่วงลงกองกับพื้นซอย!"% str(target["name"]),
			})

	# Final finish event at total_dur
	timeline.append({
		"time": total_dur,
		"type": "finish",
		"player_won": player_won,
		"text": "%s ครองถนนซอย 2499!"% (
			str(SaveManager.state.get("soi_id", "ซอย 1")) if player_won else str(target_info.get("name", "ซอยคู่แข่ง"))
		),
	})

	var mvp_rival_fighter: Dictionary = team_b[0]
	var mvp_rival: Dictionary = {
		"player_name": str(mvp_rival_fighter.get("name", "พี่เสือ")),
		"soi_id": str(target_info.get("name", "ซอยคู่แข่ง")),
		"province": str(SaveManager.state.get("province", "พระนคร")),
		"tier": int(mvp_rival_fighter.get("tier", 3)),
		"power": int(mvp_rival_fighter.get("power", 300)),
		"bid_value": int(mvp_rival_fighter.get("power", 300)) * 25,
		"featured_item": str(target_info.get("star_item", "โซ่เหล็กแต่ง")),
		"rarity": str(target_info.get("star_rarity", "S")),
	}

	return {
		"mode": mode,
		"player_soi_name": str(SaveManager.state.get("soi_id", "ซอย 1")),
		"rival_soi_name": str(target_info.get("name", "ซอยคู่แข่ง")),
		"duration_sec": total_dur,
		"team_a_power": team_a_power,
		"team_b_power": team_b_power,
		"player_won": player_won,
		"team_a": team_a,
		"team_b": team_b,
		"timeline": timeline,
		"spotlight_count": spotlight_count,
		"mvp_rival": mvp_rival,
	}


func get_fighter_spotlight_info(fighter: Dictionary) -> Dictionary:
	var spotlight_rarities: Array[String] = ConfigManager.get_spotlight_rarities()
	var avatar_state: Dictionary = fighter.get("avatar_state", {})
	var equip_dict: Dictionary = avatar_state.get("equipment", {})
	var fighter_name: String = str(fighter.get("name", "นักเลง"))
	var tier_num: int = int(avatar_state.get("tier", int(fighter.get("tier", 1))))
	var occ_name: String = str(fighter.get("occupation_name", str(avatar_state.get("occupation_name", ""))))

	var best_rarity: String = ""
	var best_rank: int = -1
	var best_item_name: String = ""
	for slot_id in ["weapon", "flex", "charm"]:
		var item_var: Variant = equip_dict.get(slot_id, {})
		if item_var is Dictionary and not (item_var as Dictionary).is_empty():
			var item: Dictionary = item_var
			var r: String = str(item.get("rarity", "C")).to_upper()
			if spotlight_rarities.has(r):
				var rk: int = _rarity_order(r)
				if rk > best_rank:
					best_rank = rk
					best_rarity = r
					best_item_name = str(item.get("name", "อาวุธลับ"))

	if best_rarity == "MYTHIC" or best_rarity == "LEGEND":
		var rarity_th: String = "ตำนานลับ" if best_rarity == "MYTHIC" else "ระดับตำนาน"
		return {
			"eligible": true,
			"rarity": best_rarity,
			"item_name": best_item_name,
			"is_mythic": best_rarity == "MYTHIC",
			"quote": "%s ชัก [%s - %s] ฟาดทั้งซอย!" % [fighter_name, best_item_name, rarity_th],
		}

	# Patch A: Tier 6 Occupation 1.0s zoom spotlight
	if tier_num >= 6 and ConfigManager.is_tier6_occupation_spotlight_enabled() and not occ_name.is_empty():
		return {
			"eligible": true,
			"rarity": "TIER 6",
			"item_name": occ_name,
			"is_mythic": true,
			"tier6_occupation": true,
			"quote": "%s เปิดร่างแรร์ขั้น 6 [%s] สะเทือนทั้งซอย!" % [fighter_name, occ_name],
		}

	if not best_rarity.is_empty():
		return {
			"eligible": true,
			"rarity": best_rarity,
			"item_name": best_item_name,
			"is_mythic": false,
			"quote": "%s ชัก [%s - ระดับ S] ฟาดทั้งซอย!" % [fighter_name, best_item_name],
		}

	if tier_num >= 4:
		var tier_tag: String = "TIER %d" % tier_num
		var aura_title: String = "ออร่าเจ้าพ่อระดับตำนาน" if tier_num >= 6 else "ออร่าขาใหญ่คุมซอย"
		return {
			"eligible": true,
			"rarity": tier_tag,
			"item_name": aura_title,
			"is_mythic": tier_num >= 6,
			"quote": "%s ระเบิดออร่า [%s] ข่มขวัญทั้งซอย!" % [fighter_name, aura_title],
		}

	return {"eligible": false}


func _rarity_order(rarity: String) -> int:
	match rarity.to_upper():
		"S":
			return 1
		"LEGEND":
			return 2
		"MYTHIC":
			return 3
		_:
			return 0


func _build_player_team(player_pwr: int) -> Array[Dictionary]:
	var team: Array[Dictionary] = []
	var st: Dictionary = SaveManager.state
	var occ_info: Dictionary = SaveManager.get_current_occupation_info()
	var player_avatar_state: Dictionary = {
		"gender": str(st.get("gender", "male")),
		"base_character_id": str(st.get("base_character_id", "")),
		"tier": int(st.get("tier", 1)),
		"occupation_id": str(occ_info.get("id", "")),
		"occupation_name": str(occ_info.get("name", "")),
		"body_parts": (st.get("body_parts", {}) as Dictionary).duplicate(true),
		"equipment": (st.get("equipment", {}) as Dictionary).duplicate(true),
		"custom_face_enabled": bool(st.get("custom_face_enabled", false)),
		"hide_custom_face": bool(st.get("hide_custom_face", false)),
		"custom_face_path": str(st.get("custom_face_path", "")),
	}
	team.append({
		"key": "A_0",
		"name": str(st.get("player_name", "ไอ้หนุ่มซอย 1")),
		"tier": int(st.get("tier", 1)),
		"occupation_id": str(occ_info.get("id", "")),
		"occupation_name": str(occ_info.get("name", "")),
		"power": player_pwr,
		"max_hp": maxi(player_pwr * 2, 400),
		"avatar_state": player_avatar_state,
	})

	var mate_names: Array[String] = ["ไอ้จืด หน้าปากซอย", "เจ๊ฝ้าย แม่ค้าส้มตำ", "เจ๊หมวย คิวรถ", "ไอ้เปี๊ยก มือไว"]
	var mate_genders: Array[String] = ["male", "female", "female", "male"]
	for i in range(4):
		var m_tier: int = clampi(int(st.get("tier", 1)), 1, 4)
		var m_rarity: String = "S" if i == 0 else ("A" if i == 1 else "B")
		var m_pwr: int = maxi(int(round(float(player_pwr) * (0.86 - float(i) * 0.06))), 110)
		team.append({
			"key": "A_%d" % (i + 1),
			"name": mate_names[i],
			"tier": m_tier,
			"power": m_pwr,
			"max_hp": maxi(m_pwr * 2, 320),
			"avatar_state": _make_npc_avatar_state(m_tier, m_rarity, "weapon", ConfigManager.get_equipment_sample_name("weapon", m_rarity), mate_genders[i]),
		})
	return team


func _build_rival_team(target_info: Dictionary, player_pwr: int) -> Array[Dictionary]:
	var team: Array[Dictionary] = []
	var mult: float = float(target_info.get("power_mult", 1.0))
	var star_tier: int = int(target_info.get("star_tier", 3))
	var star_rarity: String = str(target_info.get("star_rarity", "S"))
	var star_slot: String = str(target_info.get("star_slot", "weapon"))
	var star_item: String = str(target_info.get("star_item", "โซ่เหล็กแต่ง"))
	var star_name: String = str(target_info.get("star_name", "พี่เสือ คู่แข่ง"))
	var star_gender: String = "female" if (star_name.begins_with("เจ๊") or star_name.begins_with("อีหนู") or star_name.begins_with("ป้า")) else "male"

	var star_pwr: int = maxi(int(round(float(player_pwr) * mult * 1.05)), 150)
	team.append({
		"key": "B_0",
		"name": star_name,
		"tier": star_tier,
		"power": star_pwr,
		"max_hp": maxi(star_pwr * 2, 420),
		"avatar_state": _make_npc_avatar_state(star_tier, star_rarity, star_slot, star_item, star_gender),
	})

	var goons: Array[String] = ["สมุนเอก", "สาวซ่ามือขวา", "เด็กคุมวิน", "เจ๊ใหญ่คุมซอย"]
	var goon_genders: Array[String] = ["male", "female", "male", "female"]
	for i in range(4):
		var g_tier: int = maxi(star_tier - 1, 1)
		var g_rarity: String = "A" if i == 0 else "B"
		var g_pwr: int = maxi(int(round(float(player_pwr) * mult * (0.82 - float(i) * 0.06))), 100)
		team.append({
			"key": "B_%d" % (i + 1),
			"name": "%s #%d" % [goons[i], i + 1],
			"tier": g_tier,
			"power": g_pwr,
			"max_hp": maxi(g_pwr * 2, 300),
			"avatar_state": _make_npc_avatar_state(g_tier, g_rarity, "weapon", ConfigManager.get_equipment_sample_name("weapon", g_rarity), goon_genders[i]),
		})
	return team


func _make_npc_avatar_state(tier_num: int, rarity: String, slot_id: String, item_name: String, gender: String = "male") -> Dictionary:
	var equip: Dictionary = {"weapon": {}, "charm": {}, "flex": {}}
	equip[slot_id] = {
		"slot_id": slot_id,
		"name": item_name,
		"rarity": rarity,
	}
	var hair_style: String = "female_ponytail" if gender == "female" else "male_pompadour"
	var face_style: String = "female_glare" if gender == "female" else "male_scowl"
	var tattoo_val: Variant = null
	if tier_num >= 3:
		tattoo_val = {"rarity": rarity}
	return {
		"gender": gender,
		"tier": tier_num,
		"body_parts": {
			"arm": {"rarity": rarity},
			"hand": {"rarity": "B"},
			"leg": {"rarity": "B"},
			"face": {"rarity": rarity, "style": face_style},
			"hair": {"rarity": "A", "style": hair_style},
			"tattoo": tattoo_val,
		},
		"equipment": equip,
		"custom_face_enabled": false,
	}


func _pick_alive_fighter(team: Array[Dictionary], hp_map: Dictionary) -> Dictionary:
	var alive: Array[Dictionary] = []
	for f in team:
		if int(hp_map.get(str(f["key"]), 0)) > 0:
			alive.append(f)
	if alive.is_empty():
		return team[0]
	return alive[randi() % alive.size()]


# --- 2D Replay Playback & Rare Weapon 1.0s Zoom Spotlight ---


func start_replay_playback(replay_data: Dictionary) -> void:
	_active_replay = replay_data.duplicate(true)
	_is_playing = true
	_is_frozen_spotlight = false
	_replay_elapsed = 0.0
	_spotlight_remaining = 0.0
	_timeline_cursor = 0
	_spotlight_triggers_played = 0

	prep_scroll.visible = false
	replay_root.visible = true
	summary_overlay.visible = false
	spotlight_overlay.visible = false
	reaction_toast_label.text = ""
	share_feedback_label.text = ""

	team_a_label.text = "%s (พลัง %d)" % [str(_active_replay.get("player_soi_name", "ซอย 1")), int(_active_replay.get("team_a_power", 0))]
	team_b_label.text = "%s (พลัง %d)" % [str(_active_replay.get("rival_soi_name", "ซอยคู่แข่ง")), int(_active_replay.get("team_b_power", 0))]
	team_a_hp_bar.max_value = 100.0
	team_a_hp_bar.value = 100.0
	team_b_hp_bar.max_value = 100.0
	team_b_hp_bar.value = 100.0
	clock_label.text = "0.0 / %.1f วิ" % float(_active_replay.get("duration_sec", 12.0))
	ticker_label.text = "เตรียมประจันหน้ากลางถนนซอย 2499..."

	_reset_camera()
	_spawn_fighters()


func _reset_camera() -> void:
	if _camera_tween != null and _camera_tween.is_valid():
		_camera_tween.kill()
	if _shake_tween != null and _shake_tween.is_valid():
		_shake_tween.kill()
	camera_rig.position = _camera_base_pos
	camera_rig.scale = Vector2.ONE


func _spawn_fighters() -> void:
	for child in fighters_layer.get_children():
		child.queue_free()
	for child in effects_layer.get_children():
		child.queue_free()
	_fighter_nodes.clear()

	var left_positions: Array[Vector2] = [
		Vector2(-115, 78),
		Vector2(-155, 42),
		Vector2(-160, 112),
		Vector2(-205, 58),
		Vector2(-210, 102),
	]
	var right_positions: Array[Vector2] = [
		Vector2(115, 78),
		Vector2(155, 42),
		Vector2(160, 112),
		Vector2(205, 58),
		Vector2(210, 102),
	]

	var team_a: Array = _active_replay.get("team_a", [])
	for i in range(mini(team_a.size(), left_positions.size())):
		var f: Dictionary = team_a[i]
		_spawn_one_fighter(f, "A", left_positions[i], false)

	var team_b: Array = _active_replay.get("team_b", [])
	for i in range(mini(team_b.size(), right_positions.size())):
		var f: Dictionary = team_b[i]
		_spawn_one_fighter(f, "B", right_positions[i], true)


func _spawn_one_fighter(fighter_data: Dictionary, side: String, pos: Vector2, flip_left: bool) -> void:
	var holder := Node2D.new()
	holder.position = pos + Vector2(-90.0 if side == "A" else 90.0, 0.0)
	fighters_layer.add_child(holder)

	var av: Node2D = KUNIO_AVATAR_SCENE.instantiate() as Node2D
	av.scale = Vector2(-0.52 if flip_left else 0.52, 0.52)
	holder.add_child(av)
	if av.has_method("apply_from_state"):
		av.call("apply_from_state", fighter_data.get("avatar_state", {}))

	var hp_bg := ColorRect.new()
	hp_bg.position = Vector2(-24, -68)
	hp_bg.size = Vector2(48, 6)
	hp_bg.color = Color("#111827")
	holder.add_child(hp_bg)

	var hp_fill := ColorRect.new()
	hp_fill.position = Vector2(1, 1)
	hp_fill.size = Vector2(46, 4)
	hp_fill.color = Color("#3b82f6") if side == "A" else Color("#ef4444")
	hp_bg.add_child(hp_fill)

	var name_lbl := Label.new()
	name_lbl.position = Vector2(-46, -84)
	name_lbl.custom_minimum_size = Vector2(92, 16)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.add_theme_font_size_override("font_size", 10)
	name_lbl.add_theme_color_override("font_color", COLOR_CREAM)
	name_lbl.text = str(fighter_data.get("name", ""))
	holder.add_child(name_lbl)

	var max_hp: int = maxi(int(fighter_data.get("max_hp", 300)), 1)
	_fighter_nodes[str(fighter_data["key"])] = {
		"root": holder,
		"avatar": av,
		"hp_fill": hp_fill,
		"base_pos": pos,
		"side": side,
		"data": fighter_data,
		"hp": max_hp,
		"max_hp": max_hp,
	}


func _execute_timeline_event(ev: Dictionary) -> void:
	var ev_type: String = str(ev.get("type", ""))
	ticker_label.text = str(ev.get("text", ""))

	match ev_type:
		"clash_charge":
			for key in _fighter_nodes.keys():
				var fnode: Dictionary = _fighter_nodes[key]
				var holder: Node2D = fnode["root"]
				var av: Node2D = fnode["avatar"]
				var base_pos: Vector2 = fnode["base_pos"]
				if av.has_method("play_walk"):
					av.call("play_walk")
				var tw := create_tween()
				tw.tween_property(holder, "position", base_pos, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			_trigger_screen_shake(5.0, 0.22)

		"attack_hit":
			_animate_attack_hit(ev)

		"rare_spotlight":
			_trigger_rare_spotlight(ev)

		"knockout":
			var tgt_key: String = str(ev.get("target_key", ""))
			if _fighter_nodes.has(tgt_key):
				var fnode: Dictionary = _fighter_nodes[tgt_key]
				var holder: Node2D = fnode["root"]
				var av: Node2D = fnode["avatar"]
				if av.has_method("play_shock"):
					av.call("play_shock")
				var tw := create_tween()
				tw.tween_property(holder, "modulate:a", 0.35, 0.35)
				tw.parallel().tween_property(holder, "rotation_degrees", -25.0 if str(fnode["side"]) == "A" else 25.0, 0.35)

		"finish":
			_finish_replay()


func _animate_attack_hit(ev: Dictionary) -> void:
	var atk_key: String = str(ev.get("attacker_key", ""))
	var tgt_key: String = str(ev.get("target_key", ""))
	var dmg: int = int(ev.get("damage", 30))
	var is_crit: bool = bool(ev.get("is_crit", false))

	if _fighter_nodes.has(atk_key) and _fighter_nodes.has(tgt_key):
		var atk_node: Dictionary = _fighter_nodes[atk_key]
		var tgt_node: Dictionary = _fighter_nodes[tgt_key]
		var atk_holder: Node2D = atk_node["root"]
		var tgt_holder: Node2D = tgt_node["root"]
		var atk_base: Vector2 = atk_node["base_pos"]
		var lunge_pos: Vector2 = atk_base.lerp(tgt_holder.position, 0.55)

		var tw := create_tween()
		tw.tween_property(atk_holder, "position", lunge_pos, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(atk_holder, "position", atk_base, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

		var tgt_av: Node2D = tgt_node["avatar"]
		if tgt_av.has_method("play_shock"):
			tgt_av.call("play_shock")

		_apply_visual_damage(tgt_key, dmg)
		_spawn_damage_number(tgt_holder.position + Vector2(0, -45), dmg, is_crit, false)
		_trigger_screen_shake(8.0 if is_crit else 4.0, 0.18)


func _trigger_rare_spotlight(ev: Dictionary) -> void:
	_is_frozen_spotlight = true
	_spotlight_remaining = float(ev.get("freeze_sec", ConfigManager.get_spotlight_freeze_sec()))
	_spotlight_triggers_played += 1

	var rarity: String = str(ev.get("rarity", "S")).to_upper()
	var flash_theme: String = str(ev.get("flash_theme", "gold"))
	var is_mythic: bool = (flash_theme == "purple_gold" or rarity == "MYTHIC")
	var item_name: String = str(ev.get("item_name", "อาวุธลับ"))
	var quote: String = str(ev.get("quote", ""))
	var atk_key: String = str(ev.get("attacker_key", ""))

	# 1. Zoom camera into the attacker during the 1.0s freeze-frame
	var focus_offset: Vector2 = Vector2.ZERO
	if _fighter_nodes.has(atk_key):
		var fnode: Dictionary = _fighter_nodes[atk_key]
		var holder: Node2D = fnode["root"]
		focus_offset = -holder.position * 0.45
		var av: Node2D = fnode["avatar"]
		if av.has_method("play_raise_weapon"):
			av.call("play_raise_weapon")

	if _camera_tween != null and _camera_tween.is_valid():
		_camera_tween.kill()
	_camera_tween = create_tween()
	_camera_tween.tween_property(camera_rig, "scale", Vector2(1.75, 1.75), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_camera_tween.parallel().tween_property(camera_rig, "position", _camera_base_pos + focus_offset, 0.16)

	# 2. Gold or Purple-Gold full-frame flash + Spotlight Banner
	spotlight_overlay.visible = true
	var flash_col: Color = Color(0.58, 0.20, 0.92, 0.72) if is_mythic else Color(0.96, 0.62, 0.04, 0.62)
	var border_col: Color = Color("#fbbf24") if is_mythic else COLOR_GOLD_BRIGHT
	var card_bg: Color = Color("#2e1065") if is_mythic else Color("#3b1518")
	spotlight_overlay.color = flash_col
	spotlight_card.add_theme_stylebox_override("panel", _make_box(card_bg, border_col, 12, 3))

	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.tween_property(spotlight_overlay, "color:a", 0.85, 0.12)
	_flash_tween.tween_property(spotlight_overlay, "color:a", 0.58, 0.35)

	var rarity_banner: String = "MYTHIC ตำนานลับ "if is_mythic else ("ระดับ %s "% rarity)
	spotlight_rarity_label.text = rarity_banner
	spotlight_item_label.text = "[%s] — %s" % [item_name, str(ev.get("attacker_name", ""))]
	spotlight_quote_label.text = quote

	# Close-up Kunio Avatar inside Spotlight Card
	for child in spotlight_avatar_anchor.get_children():
		child.queue_free()
	_spotlight_avatar = KUNIO_AVATAR_SCENE.instantiate() as Node2D
	_spotlight_avatar.scale = Vector2(0.82, 0.82)
	_spotlight_avatar.position = Vector2(0, 14)
	spotlight_avatar_anchor.add_child(_spotlight_avatar)
	if _spotlight_avatar.has_method("apply_from_state"):
		_spotlight_avatar.call("apply_from_state", ev.get("attacker_state", {}))
	if _spotlight_avatar.has_method("play_raise_weapon"):
		_spotlight_avatar.call("play_raise_weapon")

	# Apply massive spotlight damage on target
	var tgt_key: String = str(ev.get("target_key", ""))
	var dmg: int = int(ev.get("damage", 150))
	if _fighter_nodes.has(tgt_key):
		var tgt_holder: Node2D = _fighter_nodes[tgt_key]["root"]
		_apply_visual_damage(tgt_key, dmg)
		_spawn_damage_number(tgt_holder.position + Vector2(0, -56), dmg, true, true)


func _end_spotlight_freeze() -> void:
	_is_frozen_spotlight = false
	spotlight_overlay.visible = false
	if _camera_tween != null and _camera_tween.is_valid():
		_camera_tween.kill()
	_camera_tween = create_tween()
	_camera_tween.tween_property(camera_rig, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_camera_tween.parallel().tween_property(camera_rig, "position", _camera_base_pos, 0.22)
	_trigger_screen_shake(11.0, 0.25)


func _apply_visual_damage(tgt_key: String, dmg: int) -> void:
	if not _fighter_nodes.has(tgt_key):
		return
	var fnode: Dictionary = _fighter_nodes[tgt_key]
	var new_hp: int = maxi(int(fnode["hp"]) - dmg, 0)
	fnode["hp"] = new_hp
	_fighter_nodes[tgt_key] = fnode
	var ratio: float = clampf(float(new_hp) / float(maxi(int(fnode["max_hp"]), 1)), 0.0, 1.0)
	var hp_fill: ColorRect = fnode["hp_fill"]
	hp_fill.size.x = 46.0 * ratio
	_refresh_team_hp_bars()


func _refresh_team_hp_bars() -> void:
	var a_hp: int = 0
	var a_max: int = 1
	var b_hp: int = 0
	var b_max: int = 1
	for key in _fighter_nodes.keys():
		var fnode: Dictionary = _fighter_nodes[key]
		if str(fnode["side"]) == "A":
			a_hp += int(fnode["hp"])
			a_max += int(fnode["max_hp"])
		else:
			b_hp += int(fnode["hp"])
			b_max += int(fnode["max_hp"])
	team_a_hp_bar.value = clampf((float(a_hp) / float(a_max)) * 100.0, 0.0, 100.0)
	team_b_hp_bar.value = clampf((float(b_hp) / float(b_max)) * 100.0, 0.0, 100.0)


func _spawn_damage_number(pos: Vector2, dmg: int, is_crit: bool, is_spotlight: bool) -> void:
	var lbl := Label.new()
	lbl.position = pos + Vector2(randf_range(-16.0, 16.0), 0.0)
	lbl.text = "-%d!"% dmg if is_spotlight else (("CRIT -%d!"% dmg) if is_crit else ("-%d"% dmg))
	lbl.add_theme_font_size_override("font_size", 20 if is_spotlight else (16 if is_crit else 13))
	lbl.add_theme_color_override("font_color", Color("#fde047") if is_spotlight else (Color("#fb923c") if is_crit else COLOR_CREAM))
	effects_layer.add_child(lbl)

	var tw := create_tween()
	tw.tween_property(lbl, "position:y", lbl.position.y - 44.0, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 0.65).set_delay(0.25)
	tw.tween_callback(lbl.queue_free)


func _trigger_screen_shake(intensity: float, duration: float) -> void:
	if _is_frozen_spotlight:
		return
	if _shake_tween != null and _shake_tween.is_valid():
		_shake_tween.kill()
	_shake_tween = create_tween()
	var steps: int = 5
	var step_t: float = duration / float(steps)
	for _i in range(steps - 1):
		var offset := Vector2(randf_range(-intensity, intensity), randf_range(-intensity, intensity))
		_shake_tween.tween_property(camera_rig, "position", _camera_base_pos + offset, step_t)
	_shake_tween.tween_property(camera_rig, "position", _camera_base_pos, step_t)


func _finish_replay() -> void:
	_is_playing = false
	_is_frozen_spotlight = false
	spotlight_overlay.visible = false
	_reset_camera()
	_show_summary_card()


func _show_summary_card() -> void:
	summary_overlay.visible = true
	var won: bool = bool(_active_replay.get("player_won", false))
	var rival_name: String = str(_active_replay.get("rival_soi_name", "ซอยคู่แข่ง"))
	var a_pwr: int = int(_active_replay.get("team_a_power", 0))
	var b_pwr: int = int(_active_replay.get("team_b_power", 0))
	var cash_delta: int = int(_active_replay.get("cash_delta", 0))
	var exp_gain: float = float(_active_replay.get("exp_gain", 0.0))
	var sp_cnt: int = int(_active_replay.get("spotlight_count", 0))
	var mvp: Dictionary = _active_replay.get("mvp_rival", {})

	summary_title_label.text = "ชัยชนะ! ยึดศักดิ์ศรีซอย 2499!"if won else "พ่ายแพ้ศึกยกพวกตี!"
	summary_title_label.add_theme_color_override("font_color", COLOR_OK if won else COLOR_WARN)

	var cash_line: String = "+%d Cash" % cash_delta if cash_delta >= 0 else "%d Cash" % cash_delta
	summary_body_label.text = "คู่ปะทะ: %s\nพลังรวมฝั่งเรา: %d  vs  ฝั่งคู่แข่ง: %d\nผลรางวัล: %s | +%.0f EXP\nช็อตซูมอาวุธแรร์ในศึกนี้: %d ช็อต\nตัวตึงฝั่งตรงข้าม: %s (ค่าตัว ~%d Cash)" % [
		rival_name,
		a_pwr,
		b_pwr,
		cash_line,
		exp_gain,
		sp_cnt,
		str(mvp.get("player_name", "-")),
		int(mvp.get("bid_value", 0)),
	]


# --- Button Handlers ---


func _on_select_rival_soi(idx: int) -> void:
	_selected_rival_idx = idx
	_refresh_prep_header()
	_refresh_rival_sois_list()


func _on_start_brawl_pressed() -> void:
	var cost_res: Dictionary = SaveManager.consume_brawl_stamina(1)
	if not bool(cost_res.get("ok", false)):
		return
	var rival: Dictionary = RIVAL_SOIS[clampi(_selected_rival_idx, 0, RIVAL_SOIS.size() - 1)]
	var replay: Dictionary = resolve_auto_battle(rival, "soi_vs_soi")
	replay = SaveManager.record_battle_replay_result(replay)
	start_replay_playback(replay)


func _on_challenge_boss_pressed() -> void:
	var cost_res: Dictionary = SaveManager.consume_brawl_stamina(1)
	if not bool(cost_res.get("ok", false)):
		return
	var boss_target: Dictionary = {
		"id": "soi_boss_challenge",
		"name": "แก๊งหัวโจก %s" % str(SaveManager.state.get("soi_id", "ซอย 1")),
		"power_mult": 1.05,
		"star_name": "พี่เสือ หัวโจกซอย 1",
		"star_tier": 4,
		"star_rarity": "MYTHIC",
		"star_slot": "weapon",
		"star_item": "ปืนฉีดน้ำทองคำรุ่นปู่พระนคร",
	}
	var replay: Dictionary = resolve_auto_battle(boss_target, "soi_boss")
	replay = SaveManager.record_battle_replay_result(replay)
	start_replay_playback(replay)


func _on_watch_last_replay_pressed() -> void:
	var last_rep: Dictionary = SaveManager.get_last_battle_replay()
	if last_rep.is_empty():
		return
	start_replay_playback(last_rep)


func _on_skip_replay_pressed() -> void:
	_finish_replay()


func _on_reaction_pressed(reaction_text: String) -> void:
	var mvp_rival: Dictionary = _active_replay.get("mvp_rival", {})
	if reaction_text.find("ซื้อตัว") != -1:
		var target_player: Dictionary = mvp_rival.duplicate(true)
		if target_player.is_empty():
			target_player = {
				"player_name": "พี่เสือ ตลาดเก่า",
				"soi_id": "ซอย 2 ตลาดเก่า",
				"province": str(SaveManager.state.get("province", "พระนคร")),
				"tier": 3,
				"bid_value": 12000,
			}
		reaction_toast_label.text = "ส่งคำขอซื้อตัว [%s] ไปหน้าบิดดิ้งทันที!"% str(target_player.get("player_name", ""))
		EventBus.post_auto_log(
			"%s กด [ขอซื้อตัวเลย!] เตรียมเปิดประมูลดึงตัว %s เข้าซอย!"% [
				str(SaveManager.state.get("player_name", "ไอ้หนุ่มซอย 1")),
				str(target_player.get("player_name", "")),
			],
			"bidding"
		)
		EventBus.bidding_requested.emit(target_player)
		return

	reaction_toast_label.text = "ส่งรีแอ็กชันสด: [%s]!"% reaction_text
	EventBus.post_auto_log(
		"%s ตะโกน [%s] กลางฉากยกพวกตี %s!"% [
			str(SaveManager.state.get("player_name", "ไอ้หนุ่มซอย 1")),
			reaction_text,
			str(_active_replay.get("rival_soi_name", "ซอยคู่แข่ง")),
		],
		"brawl"
	)


func _on_share_telegram_pressed() -> void:
	var tg_bridge: Node = get_node_or_null("/root/TelegramBridge")
	var share_res: Dictionary = {}
	if tg_bridge != null and tg_bridge.has_method("share_victory_card"):
		share_res = tg_bridge.call("share_victory_card", _active_replay)
	# Also attach rare weapon spotlight highlight if any spotlight occurred in this match
	var events: Array = _active_replay.get("events", []) as Array
	for ev in events:
		if ev is Dictionary and str((ev as Dictionary).get("type", "")) == "rare_spotlight":
			if tg_bridge != null and tg_bridge.has_method("share_rare_weapon_spotlight"):
				tg_bridge.call(
					"share_rare_weapon_spotlight",
					str((ev as Dictionary).get("item_name", "")),
					str((ev as Dictionary).get("rarity", "S")),
					str((ev as Dictionary).get("attacker_name", "")),
					str((ev as Dictionary).get("quote", ""))
				)
			break
	var mode_str: String = str(share_res.get("mode", "clipboard_fallback"))
	if mode_str == "telegram_inline_share":
		share_feedback_label.text = "[OK] เปิดหน้าต่างแชร์การ์ดชัยชนะลงกลุ่ม Telegram แล้ว!"
	else:
		share_feedback_label.text = "[OK] คัดลอกการ์ดชัยชนะ/อาวุธแรร์พร้อมแชร์ลง Telegram เรียบร้อย!"
	var sm: Node = get_node_or_null("/root/ShareManager")
	if sm != null:
		sm.call("share_to_telegram", "ชนะศึกยกพวกตีในเกม 2499 อันธพาลครองเมือง!", "battle_replay")
	EventBus.post_auto_log("แชร์ผลศึกยกพวกตีและช็อตอาวุธแรร์ลง Telegram แล้ว!", "share")


func _on_bid_mvp_pressed() -> void:
	_on_reaction_pressed("ขอซื้อตัวเลย!")


func _on_replay_again_pressed() -> void:
	if not _active_replay.is_empty():
		start_replay_playback(_active_replay)


func _on_back_to_prep_pressed() -> void:
	_is_playing = false
	_is_frozen_spotlight = false
	summary_overlay.visible = false
	spotlight_overlay.visible = false
	replay_root.visible = false
	prep_scroll.visible = true
	refresh_all()


func _on_stamina_changed(_sc: int, _sm: int, _bc: int, _bm: int) -> void:
	if not _is_playing:
		_refresh_prep_header()


func _on_stats_recalculated(_stats: Dictionary) -> void:
	if not _is_playing:
		_refresh_prep_header()
		_refresh_soi_rank_list()
		_refresh_rival_sois_list()


# --- Patch B: Boxing Arena, Territory War, Rally War & Soi Boss 20:00 TH ---

var _arena_panel: Control = null
var _patch_b_war_box: VBoxContainer = null
var _patch_b_war_feedback: Label = null


func _setup_patch_b_arena_and_war() -> void:
	var arena_scene: PackedScene = load("res://scenes/arena/boxing_arena_panel.tscn") as PackedScene
	if arena_scene != null:
		_arena_panel = arena_scene.instantiate() as Control
		add_child(_arena_panel)

	var parent_vbox: Node = rival_sois_card.get_parent()
	if parent_vbox == null:
		return

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM_CARD, COLOR_GOLD, 10, 2))
	parent_vbox.add_child(card)

	var margin := MarginContainer.new()
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		margin.add_theme_constant_override(side, 12)
	card.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	margin.add_child(vbox)

	var hdr := Label.new()
	hdr.text = "เวทีมวยสนาม • ศึกชิงดินแดน • บอสซอย 20:00 น."
	hdr.add_theme_font_size_override("font_size", 14)
	hdr.add_theme_color_override("font_color", COLOR_CRIMSON)
	vbox.add_child(hdr)

	var btn_arena := Button.new()
	btn_arena.text = "เปิดเวทีมวยสนาม (PvE Tower 1–100+ / PvP 5 ตั๋ว)"
	btn_arena.custom_minimum_size = Vector2(0, 48)
	_style_button(btn_arena, COLOR_CRIMSON, COLOR_GOLD_BRIGHT, COLOR_CREAM)
	btn_arena.pressed.connect(func() -> void:
		if _arena_panel != null and _arena_panel.has_method("open_panel"):
			_arena_panel.call("open_panel")
	)
	vbox.add_child(btn_arena)

	_patch_b_war_box = VBoxContainer.new()
	_patch_b_war_box.add_theme_constant_override("separation", 6)
	vbox.add_child(_patch_b_war_box)

	_patch_b_war_feedback = Label.new()
	_patch_b_war_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_patch_b_war_feedback.add_theme_font_size_override("font_size", 12)
	_patch_b_war_feedback.add_theme_color_override("font_color", COLOR_OK)
	vbox.add_child(_patch_b_war_feedback)

	EventBus.territory_war_updated.connect(_refresh_patch_b_war)
	EventBus.boss_raid_updated.connect(func(_s: Dictionary) -> void: _refresh_patch_b_war())
	_refresh_patch_b_war()


func _refresh_patch_b_war() -> void:
	if _patch_b_war_box == null:
		return
	for ch in _patch_b_war_box.get_children():
		ch.queue_free()

	var tw: Dictionary = SaveManager.get_territory_war_status()
	var raid: Dictionary = SaveManager.get_soi_boss_raid_status()

	# Tournament Cheer
	var btn_cheer := Button.new()
	btn_cheer.text = "ทัวร์นาเมนต์หัวโจก: ลงขันเชียร์ 500$ (รวม %d$)"% int(tw.get("tournament_bet_cash", 0))
	_style_button(btn_cheer, COLOR_GOLD, COLOR_CRIMSON, COLOR_CREAM)
	btn_cheer.pressed.connect(func() -> void:
		var res: Dictionary = SaveManager.cheer_soi_tournament("rank_1", 500)
		_patch_b_war_feedback.text = "ลงขันเชียร์สำเร็จ! รวม %d$" % int(res.get("total_bet", 0)) if bool(res.get("ok", false)) else "Cash ไม่พอลงขัน 500$"
		_refresh_patch_b_war()
	)
	_patch_b_war_box.add_child(btn_cheer)

	# Rally War + Warehouse Loot
	var rally_row := HBoxContainer.new()
	rally_row.add_theme_constant_override("separation", 6)
	_patch_b_war_box.add_child(rally_row)
	var btn_rally := Button.new()
	btn_rally.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_rally.text = "Rally War 30น. (%d/5)"% int(tw.get("rally_participants", 0))
	_style_button(btn_rally, COLOR_CRIMSON, COLOR_GOLD, COLOR_CREAM)
	btn_rally.pressed.connect(func() -> void:
		var res: Dictionary = SaveManager.start_or_join_rally_war()
		_patch_b_war_feedback.text = "เป่านกหวีดรวมพล %d/%d คน!" % [int(res.get("participants", 0)), int(res.get("min_participants", 5))]
		_refresh_patch_b_war()
	)
	rally_row.add_child(btn_rally)

	var charges: int = int(tw.get("warehouse_loot_charges", 0))
	var btn_loot := Button.new()
	btn_loot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_loot.text = "ปล้นโกดัง (%d)"% charges
	btn_loot.disabled = charges <= 0
	_style_button(btn_loot, COLOR_DARK if charges > 0 else COLOR_MUTED, COLOR_GOLD, COLOR_CREAM)
	btn_loot.pressed.connect(func() -> void:
		var res: Dictionary = SaveManager.raid_losing_warehouse()
		if bool(res.get("ok", false)):
			var drop: Dictionary = res.get("dropped_item", {})
			_patch_b_war_feedback.text = "ปล้นโกดังได้ +%d$%s (ไม่เสีย Stamina)" % [int(res.get("reward_cash", 0)), (" + ดรอป %s!" % str(drop.get("name", ""))) if not drop.is_empty() else ""]
		_refresh_patch_b_war()
	)
	rally_row.add_child(btn_loot)

	# 3 Province Landmarks
	var lm_row := HBoxContainer.new()
	lm_row.add_theme_constant_override("separation", 4)
	_patch_b_war_box.add_child(lm_row)
	var lms: Dictionary = tw.get("landmarks", {})
	for lm_name in ConfigManager.get_province_landmarks():
		var owner: String = str(lms.get(lm_name, "-"))
		var b := Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.text = "%s\n(%s)"% [lm_name, owner]
		_style_button(b, Color("#0f766e") if owner == str(SaveManager.state.get("soi_id", "ซอย 1")) else COLOR_DARK, COLOR_GOLD, COLOR_CREAM)
		b.pressed.connect(func() -> void:
			var res: Dictionary = SaveManager.attack_province_landmark(lm_name)
			_patch_b_war_feedback.text = "ยึด '%s' สำเร็จ! +%d Cash" % [lm_name, int(res.get("reward_cash", 0))]
			_refresh_patch_b_war()
		)
		lm_row.add_child(b)

	# Boss Raid 20:00 TH
	var btn_boss := Button.new()
	btn_boss.text = "บอสซอย %s น. (HP %d/%d) — รุมตีรับ Legend Shard"% [
		str(raid.get("raid_time_th", "20:00")),
		int(raid.get("hp", 0)),
		int(raid.get("max_hp", 50000)),
	]
	btn_boss.disabled = bool(raid.get("defeated", false))
	_style_button(btn_boss, Color("#7e22ce") if not btn_boss.disabled else COLOR_MUTED, COLOR_GOLD_BRIGHT, COLOR_CREAM)
	btn_boss.pressed.connect(func() -> void:
		var res: Dictionary = SaveManager.attack_soi_boss_raid(true)
		if bool(res.get("ok", false)):
			_patch_b_war_feedback.text = "ตีบอส -%d HP! รับ +%d Legend Shard" % [int(res.get("damage", 0)), int(res.get("legend_shards_gained", 0))]
		_refresh_patch_b_war()
	)
	_patch_b_war_box.add_child(btn_boss)

