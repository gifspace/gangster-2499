extends Control

## Day 3: Async 2D Side-Scrolling Soi Patrol, Steal-Only Item Drop (1%-10%),
## Tier-Scaled Cooldown + Stamina + Oliang Drink, Active Cash Pop-ups & Flash Hot-Time.

const COLOR_CRIMSON := Color("#8b1e24")
const COLOR_GOLD := Color("#b45309")
const COLOR_GOLD_BRIGHT := Color("#f59e0b")
const COLOR_CREAM := Color("#faf6ef")
const COLOR_CREAM_CARD := Color("#f3ead8")
const COLOR_DARK := Color("#1f2937")
const COLOR_MUTED := Color("#6b7280")
const COLOR_OK := Color("#15803d")
const COLOR_WARN := Color("#b91c1c")

const KUNIO_AVATAR_SCENE: PackedScene = preload("res://scenes/avatar/kunio_avatar.tscn")

const STAGE_SCROLL_WIDTH := 540.0
const PARALLAX_BASE_SPEED := 72.0
const PATROL_PASSIVE_CASH_INTERVAL := 5.0
const PASSERBY_SPEED := 88.0
const ACTIVE_POPUP_MIN_SEC := 30.0
const ACTIVE_POPUP_MAX_SEC := 60.0
const ACTIVE_POPUP_LIFETIME_SEC := 9.0

const NPC_ARCHETYPES: Array[Dictionary] = [
	{"role": "กุ๊ยท้ายซอย", "gender": "male", "names": ["ไอ้จืด", "ไอ้เปี๊ยก", "ไอ้เบี้ยว", "ไอ้แห้ง", "ไอ้ดำ", "ไอ้แหลม"], "tier": 1},
	{"role": "แม่ค้าปากแซ่บ", "gender": "female", "names": ["เจ๊แมว", "ป้าศรี", "เจ๊ติ๋ม", "แม่จำเนียร", "เจ๊อ้วน", "ป้าแดง"], "tier": 1},
	{"role": "สาวซ่าประจำซอย", "gender": "female", "names": ["อีหนูแอน", "เจ๊ฝ้าย", "ดาวรำวง", "หมวยเล็ก", "ส้มจี๊ด", "อีหนูพลอย"], "tier": 2},
	{"role": "นักเลงขาจร", "gender": "male", "names": ["ไอ้เสือ", "ไอ้เขี้ยว", "ไอ้โหด", "ไอ้เกรียง", "ไอ้บอย", "ไอ้ยอด"], "tier": 2},
	{"role": "วินยุคเก่า", "gender": "male", "names": ["ลุงหมาย", "พี่ชิต", "เฮียกวง", "น้าตึ๋ง", "พี่สมชาย", "ลุงสน"], "tier": 2},
]

const ASYNC_PLAYER_PREFIXES_MALE: Array[String] = [
	"แดง", "ปุ๊", "ดำ", "เขียว", "เปี๊ยก", "เสี่ยเฮง", "ตี๋ใหญ่", "จ๊อด", "แหลม", "ช้าง", "เสือ", "โก๋",
]

const ASYNC_PLAYER_PREFIXES_FEMALE: Array[String] = [
	"เจ๊หมวย", "อีหนูฟ้า", "ดาว", "แอน", "ฝ้าย", "ปุ๊ก", "นุช", "จี๊ด", "พลอย", "เจ๊แดง", "ออย", "มีน",
]

const ASYNC_PLAYER_SUFFIXES: Array[String] = [
	"ไบเล่ย์", "ระเบิดขวด", "เอสโซ่", "สะพานพุทธ", "คลองถม", "บางลำพู",
	"วงเวียนใหญ่", "เยาวราช", "ท่าเตียน", "ตรอกจันทน์", "ประตูน้ำ", "สามย่าน",
]

const EVENT_SPRITE_PIGEON := "res://assets/sprites/events/event_pigeon.webp"
const EVENT_SPRITE_POLICE := "res://assets/sprites/events/event_police.webp"
const EVENT_SPRITE_SALENG := "res://assets/sprites/events/event_saleng.webp"

const CASH_POPUP_EVENTS: Array[Dictionary] = [
	{"id": "police_distracted", "kind": "police", "label": "ตำรวจเผลอเดินผ่าน! กดคว้าเงิน!", "title": "ตำรวจเผลอเดินผ่าน"},
	{"id": "oliang_spill", "kind": "saleng", "label": "รถซาเล้งผ่านมา!", "title": "รถซาเล้งผ่านมา"},
	{"id": "messenger_tribute", "kind": "pigeon", "label": "นกพิราบส่งของ!", "title": "นกพิราบส่งของ"},
]

@onready var hot_time_banner: PanelContainer = %HotTimeBanner
@onready var hot_time_title_label: Label = %HotTimeTitleLabel
@onready var hot_time_desc_label: Label = %HotTimeDescLabel
@onready var btn_debug_hot_time: Button = %BtnDebugHotTime

@onready var patrol_stage_panel: Panel = %PatrolStagePanel
@onready var layer_sky: Node2D = %LayerSky
@onready var layer_shophouses: Node2D = %LayerShophouses
@onready var layer_coffee_shop: Node2D = %LayerCoffeeShop
@onready var layer_road: Node2D = %LayerRoad
@onready var player_avatar: Node2D = %PlayerAvatar
@onready var passerby_root: Node2D = %PasserbyRoot

@onready var active_badge_panel: PanelContainer = %ActiveBadgePanel
@onready var active_badge_label: Label = %ActiveBadgeLabel
@onready var soi_count_badge: PanelContainer = %SoiCountBadge
@onready var soi_count_label: Label = %SoiCountLabel
@onready var passerby_info_panel: PanelContainer = %PasserbyInfoPanel
@onready var passerby_info_label: Label = %PasserbyInfoLabel
@onready var steal_popup_button: Button = %StealPopupButton
@onready var active_event_button: Button = %ActiveEventButton
@onready var counter_alert_banner: PanelContainer = %CounterAlertBanner
@onready var counter_alert_label: Label = %CounterAlertLabel
@onready var floating_text_layer: Control = %FloatingTextLayer

@onready var steal_control_card: PanelContainer = %StealControlCard
@onready var cooldown_status_label: Label = %CooldownStatusLabel
@onready var stamina_status_label: Label = %StaminaStatusLabel
@onready var cooldown_bar: ProgressBar = %CooldownBar
@onready var steal_odds_label: Label = %StealOddsLabel
@onready var btn_oliang: Button = %BtnOliang
@onready var btn_test_popup: Button = %BtnTestPopup

@onready var soi_status_card: PanelContainer = %SoiStatusCard
@onready var soi_pool_summary_label: Label = %SoiPoolSummaryLabel
@onready var btn_sim_counter_alert: Button = %BtnSimCounterAlert
@onready var pending_counter_list: VBoxContainer = %PendingCounterList
@onready var recent_log_label: Label = %RecentLogLabel

@onready var celebration_overlay: ColorRect = %CelebrationOverlay
@onready var celebration_modal: PanelContainer = %CelebrationModal
@onready var celebration_title_label: Label = %CelebrationTitleLabel
@onready var celebration_body_label: Label = %CelebrationBodyLabel
@onready var btn_close_celebration: Button = %BtnCloseCelebration

var _parallax_strips: Array[Dictionary] = []
var _soi_pool: Array[Dictionary] = []
var _soi_pool_npc_count: int = 0
var _soi_pool_player_count: int = 0
var _pool_cursor: int = 0

var _current_passerby_data: Dictionary = {}
var _current_passerby_avatar: Node2D = null
var _passerby_x: float = 580.0
var _passerby_stolen_this_pass: bool = false
var _passerby_respawn_timer: float = 0.8

var _passive_cash_timer: float = 0.0
var _ui_tick_timer: float = 0.0
var _active_popup_cooldown: float = 35.0
var _active_popup_remaining: float = 0.0
var _active_popup_data: Dictionary = {}
var _counter_banner_timer: float = 0.0
var _recent_logs: Array[String] = []
var _quick_bag_btn: Button = null
var _quick_bag_dot: Panel = null
var _btn_steal_cash_ticket: Button = null
var _stage_selector_layer: CanvasLayer = null
var _stage_selector_modal: Control = null
var _btn_stage_selector: Button = null
var _btn_auto_boss_farm: Button = null
var _last_wave_drop_record: Dictionary = {}
var _last_boss_loot_record: Dictionary = {}
var _quest_tracker_panel: PanelContainer = null
var _quest_tracker_lbl: Label = null
var _quest_tracker_go_btn: Button = null
var _quest_tracker_open_btn: Button = null
var _quest_tracker_badge_panel: PanelContainer = null
var _quest_tracker_badge_lbl: Label = null


func _ready() -> void:
	_apply_theme()
	_setup_quick_bag_bar()
	_setup_daily_quest_tracker_bar()
	_build_parallax_street()
	_generate_async_soi_pool()
	_connect_signals()
	_schedule_next_cash_popup()
	_setup_patch_c_idle_combat()
	_setup_patch_f_systems()
	_setup_ftue_first_steal_ui()
	_mount_patrol_modals_on_top_layer()
	refresh_all()
	if player_avatar.has_method("play_walk"):
		player_avatar.call("play_walk")


func _exit_tree() -> void:
	for m in [_steal_timing_modal, _ftue_equip_overlay, celebration_overlay]:
		if m != null and is_instance_valid(m) and m.get_parent() != self:
			m.queue_free()
	if _stage_selector_layer != null and is_instance_valid(_stage_selector_layer):
		_stage_selector_layer.queue_free()
		_stage_selector_layer = null
		_stage_selector_modal = null


func _mount_patrol_modals_on_top_layer() -> void:
	var vfx: Node = get_node_or_null("/root/VfxManager")
	if vfx == null or not vfx.has_method("attach_modal"):
		return
	if celebration_overlay != null and is_instance_valid(celebration_overlay):
		vfx.call("attach_modal", celebration_overlay, 86)
	if _steal_timing_modal != null and is_instance_valid(_steal_timing_modal):
		vfx.call("attach_modal", _steal_timing_modal, 90)
	if _ftue_equip_overlay != null and is_instance_valid(_ftue_equip_overlay):
		vfx.call("attach_modal", _ftue_equip_overlay, 94)


func _setup_quick_bag_bar() -> void:
	var header_vbox: Node = get_node_or_null("%PatrolHeaderVBox")
	if header_vbox == null:
		header_vbox = patrol_stage_panel.get_parent()
	if header_vbox == null or header_vbox.get_node_or_null("StreetQuickBar") != null:
		return
	var row := HBoxContainer.new()
	row.name = "StreetQuickBar"
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.custom_minimum_size = Vector2(0, 44)
	row.clip_contents = false
	row.add_theme_constant_override("separation", 5)
	header_vbox.add_child(row)

	_quick_bag_btn = Button.new()
	_quick_bag_btn.name = "BtnQuickBag"
	_quick_bag_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_quick_bag_btn.custom_minimum_size = Vector2(0, 44)
	_quick_bag_btn.clip_text = true
	_quick_bag_btn.text = "กระเป๋า"
	var bag_tex: Texture2D = UIStyle2499.load_tex(UIStyle2499.TEX_NAV_BAG)
	if bag_tex != null:
		_quick_bag_btn.icon = bag_tex
		_quick_bag_btn.expand_icon = true
		_quick_bag_btn.add_theme_constant_override("icon_max_width", 22)
	UIStyle2499.apply_button(_quick_bag_btn, "crimson", 14)
	_quick_bag_btn.pressed.connect(func() -> void:
		_play_sfx("ui_click")
		EventBus.open_character_subtab_requested.emit("bag")
	)
	_quick_bag_dot = Panel.new()
	_quick_bag_dot.name = "BagRedDot"
	_quick_bag_dot.visible = false
	_quick_bag_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quick_bag_dot.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_quick_bag_dot.offset_left = -14.0
	_quick_bag_dot.offset_top = 3.0
	_quick_bag_dot.offset_right = -3.0
	_quick_bag_dot.offset_bottom = 14.0
	var dot_st := StyleBoxFlat.new()
	dot_st.bg_color = Color("#EF4444")
	dot_st.border_color = Color("#FEF08A")
	dot_st.set_border_width_all(2)
	dot_st.set_corner_radius_all(8)
	_quick_bag_dot.add_theme_stylebox_override("panel", dot_st)
	_quick_bag_btn.add_child(_quick_bag_dot)
	row.add_child(_quick_bag_btn)

	var btn_codex := Button.new()
	btn_codex.name = "BtnQuickCodex"
	btn_codex.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_codex.custom_minimum_size = Vector2(0, 44)
	btn_codex.clip_text = true
	btn_codex.text = "สมุด 52 ชิ้น"
	var cdx_tex: Texture2D = UIStyle2499.load_tex(UIStyle2499.TEX_ICON_CODEX)
	if cdx_tex != null:
		btn_codex.icon = cdx_tex
		btn_codex.expand_icon = true
		btn_codex.add_theme_constant_override("icon_max_width", 20)
	UIStyle2499.apply_button(btn_codex, "blue", 14)
	btn_codex.pressed.connect(func() -> void:
		_play_sfx("ui_click")
		EventBus.open_codex_encyclopedia_requested.emit("weapon")
	)
	row.add_child(btn_codex)

	var btn_bm := Button.new()
	btn_bm.name = "BtnQuickMarket"
	btn_bm.custom_minimum_size = Vector2(88, 44)
	btn_bm.clip_text = true
	btn_bm.text = "ตลาดมืด"
	UIStyle2499.apply_button(btn_bm, "purple", 14)
	btn_bm.pressed.connect(func() -> void:
		_play_sfx("ui_click")
		EventBus.open_black_market_requested.emit()
	)
	row.add_child(btn_bm)

	var btn_help_q := Button.new()
	btn_help_q.name = "BtnQuickHelpPatrol"
	btn_help_q.custom_minimum_size = Vector2(44, 44)
	btn_help_q.text = "?"
	UIStyle2499.apply_button(btn_help_q, "gold", 16)
	var info_script: GDScript = load("res://scenes/common/info_popup_modal.gd") as GDScript
	btn_help_q.pressed.connect(func() -> void: info_script.call("show_topic", self, "patrol"))
	row.add_child(btn_help_q)


func _refresh_quick_bag_badge() -> void:
	if _quick_bag_dot != null and is_instance_valid(_quick_bag_dot):
		_quick_bag_dot.visible = SaveManager.has_bag_attention_badge()


func _setup_daily_quest_tracker_bar() -> void:
	var header_vbox: Node = get_node_or_null("%PatrolHeaderVBox")
	if header_vbox == null:
		header_vbox = patrol_stage_panel.get_parent()
	if header_vbox == null or header_vbox.get_node_or_null("DailyQuestTrackerBar") != null:
		return
	_quest_tracker_panel = PanelContainer.new()
	_quest_tracker_panel.name = "DailyQuestTrackerBar"
	_quest_tracker_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_quest_tracker_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_quest_tracker_panel.custom_minimum_size = Vector2(0, 36)
	_quest_tracker_panel.clip_contents = false
	_quest_tracker_panel.add_theme_stylebox_override("panel", UIStyle2499.make_arcade_box(Color("#1C1917"), Color("#F59E0B"), 6, 2, 2, 2, 2, 6.0, 3.0, 6.0, 3.0, Vector2(1, 1), Color("#111111")))
	header_vbox.add_child(_quest_tracker_panel)

	var hb := HBoxContainer.new()
	hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 6)
	_quest_tracker_panel.add_child(hb)

	_quest_tracker_open_btn = Button.new()
	_quest_tracker_open_btn.name = "BtnStreetDailyQuest"
	_quest_tracker_open_btn.text = "ภารกิจ"
	_quest_tracker_open_btn.custom_minimum_size = Vector2(74, 28)
	UIStyle2499.apply_button(_quest_tracker_open_btn, "gold", 12)
	_quest_tracker_open_btn.pressed.connect(func() -> void:
		_play_sfx("ui_click")
		EventBus.open_daily_quests_requested.emit()
	)
	hb.add_child(_quest_tracker_open_btn)

	_quest_tracker_badge_panel = PanelContainer.new()
	_quest_tracker_badge_panel.name = "QuestTrackerRedBadge"
	_quest_tracker_badge_panel.visible = false
	_quest_tracker_badge_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quest_tracker_badge_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_quest_tracker_badge_panel.offset_left = -16.0
	_quest_tracker_badge_panel.offset_top = -5.0
	_quest_tracker_badge_panel.offset_right = 4.0
	_quest_tracker_badge_panel.offset_bottom = 13.0
	var b_st := StyleBoxFlat.new()
	b_st.bg_color = Color("#EF4444")
	b_st.border_color = Color("#FEF08A")
	b_st.set_border_width_all(2)
	b_st.set_corner_radius_all(9)
	_quest_tracker_badge_panel.add_theme_stylebox_override("panel", b_st)
	_quest_tracker_badge_lbl = Label.new()
	_quest_tracker_badge_lbl.text = "1"
	_quest_tracker_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_quest_tracker_badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_quest_tracker_badge_lbl.add_theme_font_size_override("font_size", 10)
	_quest_tracker_badge_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
	_quest_tracker_badge_panel.add_child(_quest_tracker_badge_lbl)
	_quest_tracker_open_btn.add_child(_quest_tracker_badge_panel)

	_quest_tracker_lbl = Label.new()
	_quest_tracker_lbl.name = "QuestTrackerTextLabel"
	_quest_tracker_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_quest_tracker_lbl.clip_text = true
	_quest_tracker_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_quest_tracker_lbl.add_theme_font_size_override("font_size", 12)
	_quest_tracker_lbl.add_theme_color_override("font_color", Color("#FEF3C7"))
	hb.add_child(_quest_tracker_lbl)

	_quest_tracker_go_btn = Button.new()
	_quest_tracker_go_btn.name = "BtnQuestTrackerAction"
	_quest_tracker_go_btn.text = "ไปทำ!"
	_quest_tracker_go_btn.custom_minimum_size = Vector2(86, 28)
	UIStyle2499.apply_button(_quest_tracker_go_btn, "blue", 12)
	_quest_tracker_go_btn.pressed.connect(_on_quest_tracker_action_pressed)
	hb.add_child(_quest_tracker_go_btn)


var _quest_tracker_next_nav: String = ""
var _quest_tracker_has_claimable: bool = false


func _refresh_daily_quest_tracker() -> void:
	if _quest_tracker_lbl == null or not is_instance_valid(_quest_tracker_lbl):
		return
	var st: Dictionary = SaveManager.get_daily_quests_status()
	var claim_cnt: int = SaveManager.get_claimable_daily_quest_count()
	_quest_tracker_has_claimable = claim_cnt > 0

	if _quest_tracker_badge_panel != null and is_instance_valid(_quest_tracker_badge_panel):
		_quest_tracker_badge_panel.visible = claim_cnt > 0
		if _quest_tracker_badge_lbl != null:
			_quest_tracker_badge_lbl.text = str(claim_cnt)

	# Prioritize claimable milestone chest -> claimable quest -> next incomplete quest
	var ready_chest_gems: int = 0
	for ch_v in st.get("chests", []):
		if ch_v is Dictionary:
			var ch: Dictionary = ch_v as Dictionary
			if bool(ch.get("unlocked", false)) and not bool(ch.get("claimed", false)):
				ready_chest_gems = int(ch.get("gems", 5))
				break

	var ready_quest_name: String = ""
	var next_quest: Dictionary = {}
	for q_v in st.get("quests", []):
		if q_v is Dictionary:
			var q: Dictionary = q_v as Dictionary
			var done: bool = bool(q.get("done", false))
			var claimed: bool = bool(q.get("claimed", false))
			if done and not claimed and ready_quest_name.is_empty():
				ready_quest_name = str(q.get("name", ""))
			elif not done and next_quest.is_empty():
				next_quest = q

	if ready_chest_gems > 0:
		_quest_tracker_lbl.text = "หีบภารกิจพร้อมเปิด! (%d/%d แต้ม)" % [int(st.get("total_points", 0)), int(st.get("max_points", 100))]
		_quest_tracker_lbl.add_theme_color_override("font_color", Color("#4ADE80"))
		_quest_tracker_go_btn.text = "รับ +%dG!" % ready_chest_gems
		UIStyle2499.apply_button(_quest_tracker_go_btn, "green", 12)
		_quest_tracker_next_nav = ""
	elif not ready_quest_name.is_empty():
		_quest_tracker_lbl.text = "สำเร็จ: %s" % ready_quest_name
		_quest_tracker_lbl.add_theme_color_override("font_color", Color("#4ADE80"))
		_quest_tracker_go_btn.text = "รับรางวัล!"
		UIStyle2499.apply_button(_quest_tracker_go_btn, "green", 12)
		_quest_tracker_next_nav = ""
	elif not next_quest.is_empty():
		_quest_tracker_lbl.text = "%s (%d/%d)" % [str(next_quest.get("name", "")), int(next_quest.get("current", 0)), int(next_quest.get("target", 1))]
		_quest_tracker_lbl.add_theme_color_override("font_color", Color("#FEF3C7"))
		_quest_tracker_go_btn.text = "ไปทำ!"
		UIStyle2499.apply_button(_quest_tracker_go_btn, "blue", 12)
		_quest_tracker_next_nav = str(next_quest.get("nav_target", "patrol"))
	else:
		_quest_tracker_lbl.text = "ภารกิจวันนี้ครบ 100/100 แต้มแล้ว! (รับครบ 30G)"
		_quest_tracker_lbl.add_theme_color_override("font_color", Color("#FDE047"))
		_quest_tracker_go_btn.text = "ดูรางวัล"
		UIStyle2499.apply_button(_quest_tracker_go_btn, "gold", 12)
		_quest_tracker_next_nav = ""


func _on_quest_tracker_action_pressed() -> void:
	_play_sfx("ui_click")
	if _quest_tracker_has_claimable or _quest_tracker_next_nav.is_empty():
		EventBus.open_daily_quests_requested.emit()
		return
	match _quest_tracker_next_nav:
		"patrol":
			_spawn_floating_text("แตะ [ล้วง!] บนหัวคนเดินผ่าน!", Vector2(120.0, 140.0), Color("#FDE047"), 14, 1.5)
		"patrol_boss":
			challenge_stage_boss()
		"activities":
			EventBus.open_tab_requested.emit("activities")
		"avatar_status":
			EventBus.open_character_subtab_requested.emit("status")
		"avatar_bag":
			EventBus.open_character_subtab_requested.emit("bag")
		"avatar_crew":
			EventBus.open_character_subtab_requested.emit("crew")
		"social":
			EventBus.open_tab_requested.emit("social")
		_:
			EventBus.open_daily_quests_requested.emit()


func _process(delta: float) -> void:
	_update_parallax(delta)
	_update_passerby(delta)
	_update_passive_patrol_cash(delta)
	_update_active_cash_popup(delta)
	_update_counter_banner(delta)
	_tick_patch_c_idle_combat(delta)
	_tick_patch_f_systems(delta)

	_ui_tick_timer += delta
	if _ui_tick_timer >= 0.15:
		_ui_tick_timer = 0.0
		_refresh_cooldown_and_stamina()
		_refresh_hot_time_banner()
		_refresh_pending_counters()


func _apply_theme() -> void:
	UIStyle2499.apply_panel(hot_time_banner, "wood")
	hot_time_title_label.add_theme_color_override("font_color", COLOR_GOLD_BRIGHT)
	hot_time_title_label.add_theme_font_size_override("font_size", 15)
	hot_time_desc_label.add_theme_color_override("font_color", COLOR_CREAM)

	patrol_stage_panel.add_theme_stylebox_override("panel", _make_box(Color("#d9c29c"), COLOR_CRIMSON, 10, 2))
	active_badge_panel.add_theme_stylebox_override("panel", _make_box(COLOR_CRIMSON, COLOR_GOLD_BRIGHT, 8, 2))
	active_badge_label.add_theme_color_override("font_color", COLOR_CREAM)
	active_badge_label.add_theme_font_size_override("font_size", 14)
	soi_count_badge.add_theme_stylebox_override("panel", _make_box(COLOR_DARK, COLOR_GOLD, 8, 2))
	soi_count_label.add_theme_color_override("font_color", COLOR_CREAM)
	soi_count_label.add_theme_font_size_override("font_size", 14)
	passerby_info_panel.add_theme_stylebox_override("panel", _make_box(Color(0.08, 0.11, 0.16, 0.72), Color(0.96, 0.62, 0.04, 0.80), 8, 1))
	passerby_info_label.add_theme_color_override("font_color", COLOR_CREAM)
	passerby_info_label.add_theme_font_size_override("font_size", 14)
	counter_alert_banner.add_theme_stylebox_override("panel", _make_box(COLOR_WARN, COLOR_GOLD_BRIGHT, 8, 2))
	counter_alert_label.add_theme_color_override("font_color", COLOR_CREAM)
	counter_alert_label.add_theme_font_size_override("font_size", 15)

	UIStyle2499.apply_panel(steal_control_card, "parchment")
	UIStyle2499.apply_panel(soi_status_card, "parchment")
	UIStyle2499.apply_panel(celebration_modal, "modal")

	cooldown_status_label.add_theme_color_override("font_color", COLOR_CRIMSON)
	cooldown_status_label.add_theme_font_size_override("font_size", 16)
	stamina_status_label.add_theme_color_override("font_color", COLOR_DARK)
	stamina_status_label.add_theme_font_size_override("font_size", 15)
	steal_odds_label.add_theme_color_override("font_color", COLOR_DARK)
	steal_odds_label.add_theme_font_size_override("font_size", 15)
	soi_pool_summary_label.add_theme_color_override("font_color", COLOR_CRIMSON)
	soi_pool_summary_label.add_theme_font_size_override("font_size", 16)
	recent_log_label.add_theme_color_override("font_color", COLOR_DARK)
	recent_log_label.add_theme_font_size_override("font_size", 14)
	celebration_title_label.add_theme_color_override("font_color", COLOR_CRIMSON)
	celebration_title_label.add_theme_font_size_override("font_size", 22)
	celebration_body_label.add_theme_color_override("font_color", COLOR_DARK)
	celebration_body_label.add_theme_font_size_override("font_size", 16)

	cooldown_bar.add_theme_stylebox_override("background", _make_box(COLOR_DARK, COLOR_GOLD, 6, 1))
	cooldown_bar.add_theme_stylebox_override("fill", _make_box(COLOR_GOLD_BRIGHT, COLOR_CREAM, 5, 0))

	UIStyle2499.apply_button(btn_debug_hot_time, "crimson", 14)
	btn_debug_hot_time.visible = false
	UIStyle2499.apply_button(steal_popup_button, "crimson", 14)
	steal_popup_button.custom_minimum_size = Vector2(112, 32)
	steal_popup_button.size = Vector2(112, 32)
	if floating_text_layer != null:
		floating_text_layer.z_index = 10
	passerby_info_panel.z_index = 44
	steal_popup_button.z_index = 45
	UIStyle2499.apply_button(active_event_button, "gold", 16)
	active_event_button.custom_minimum_size = Vector2(228, 50)
	UIStyle2499.apply_button(btn_oliang, "gold", 17)
	btn_oliang.custom_minimum_size = Vector2(0, 52)
	UIStyle2499.apply_button(btn_test_popup, "dark_wood", 14)
	btn_test_popup.visible = false
	UIStyle2499.apply_button(btn_sim_counter_alert, "crimson", 14)
	btn_sim_counter_alert.visible = false
	UIStyle2499.apply_button(btn_close_celebration, "crimson", 18)
	btn_close_celebration.custom_minimum_size = Vector2(0, 54)
	var btn_help: Button = get_node_or_null("%BtnHelpPatrol") as Button
	if btn_help != null:
		UIStyle2499.apply_button(btn_help, "gold", 16)


func _make_box(bg: Color, border: Color, radius: int, border_w: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_corner_radius_all(radius)
	box.set_border_width_all(border_w)
	box.content_margin_left = 10
	box.content_margin_right = 10
	box.content_margin_top = 6
	box.content_margin_bottom = 6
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
	btn_debug_hot_time.pressed.connect(_on_debug_hot_time_pressed)
	steal_popup_button.pressed.connect(_on_steal_popup_pressed)
	active_event_button.pressed.connect(_on_active_event_pressed)
	btn_oliang.pressed.connect(_on_oliang_pressed)
	btn_test_popup.pressed.connect(_on_test_popup_pressed)
	btn_sim_counter_alert.pressed.connect(_on_sim_counter_alert_pressed)
	btn_close_celebration.pressed.connect(_on_close_celebration_pressed)
	var btn_help: Button = get_node_or_null("%BtnHelpPatrol") as Button
	if btn_help != null:
		var info_script: GDScript = load("res://scenes/common/info_popup_modal.gd") as GDScript
		btn_help.pressed.connect(func() -> void: info_script.call("show_topic", self, "patrol"))

	EventBus.stats_recalculated.connect(_on_state_updated)
	EventBus.tier_upgraded.connect(_on_tier_upgraded)
	EventBus.body_parts_changed.connect(_on_avatar_visual_updated)
	EventBus.equipment_changed.connect(_on_avatar_visual_updated)
	EventBus.inventory_changed.connect(func(_inv: Array) -> void: _refresh_quick_bag_badge())
	EventBus.shards_changed.connect(func(_sh: Dictionary) -> void: _refresh_quick_bag_badge())
	EventBus.badges_refresh_requested.connect(_refresh_quick_bag_badge)
	EventBus.auto_log_posted.connect(_on_auto_log_posted)
	EventBus.flash_hot_time_changed.connect(_on_hot_time_changed)
	EventBus.stat_mastery_leveled_up.connect(_on_stat_mastery_leveled_up)
	EventBus.stage_changed.connect(_on_stage_changed_bg)
	EventBus.enhance_stones_changed.connect(func(_es: Dictionary) -> void: _refresh_quick_bag_badge())
	EventBus.cash_sinks_updated.connect(_refresh_cooldown_and_stamina)
	EventBus.daily_quests_updated.connect(func(_pts: int) -> void: _refresh_daily_quest_tracker())
	EventBus.open_stage_selector_requested.connect(open_stage_selector_modal)
	EventBus.challenge_boss_requested.connect(challenge_stage_boss)


func _on_stat_mastery_leveled_up(stat_key: String, _new_level: int, _total_value: int) -> void:
	_spawn_floating_text("%s +1!" % stat_key, Vector2(96.0, 212.0), Color("#fde047"), 20, 1.8)
	_play_sfx("coin")


func refresh_all() -> void:
	if player_avatar.has_method("apply_from_state"):
		player_avatar.call("apply_from_state", SaveManager.state)
	var active_mult: float = float(SaveManager.computed_stats.get("active_exp_mult", 1.5))
	active_badge_label.text = "Active x%.2f" % active_mult
	var soi_id: String = str(SaveManager.state.get("soi_id", "ซอย 1"))
	soi_count_label.text = "%s • %d คน" % [soi_id, _soi_pool.size()]
	soi_pool_summary_label.text = "บรรยากาศ%s: สมาชิก %d/%d คน (ขาโจ๋ %d | ชาวบ้าน %d)" % [
		soi_id,
		_soi_pool.size(),
		ConfigManager.get_soi_max_members(),
		_soi_pool_player_count,
		_soi_pool_npc_count,
	]
	_refresh_cooldown_and_stamina()
	_refresh_hot_time_banner()
	_refresh_pending_counters()
	_refresh_quick_bag_badge()
	_refresh_daily_quest_tracker()


var _bg_tile_sprites: Array[Sprite2D] = []
var _is_bg_scrolling: bool = true
var _player_anim_mode: String = "walk"
var _current_bg_path: String = "res://assets/bg/soi_1956_bg.webp"
var _current_district_id: String = ""
var _last_district_banner_title: String = ""
var _district_banner_node: Control = null
var _last_enemy_attack_anim: String = ""
var _last_player_attack_range: String = "melee"


func get_current_bg_path() -> String:
	return _current_bg_path


func get_last_district_banner_title() -> String:
	return _last_district_banner_title


func get_last_enemy_attack_anim() -> String:
	return _last_enemy_attack_anim


func get_last_player_attack_range() -> String:
	return _last_player_attack_range


func _on_stage_changed_bg(new_stage: int) -> void:
	_apply_stage_background(new_stage, true)


const STAGE_BG_HEIGHT := 376.0
const BG_TILE_BLEED_PX := 1.5


func _apply_stage_background(stage_num: int, show_banner: bool = false) -> void:
	var info: Dictionary = ConfigManager.get_stage_district_info(stage_num)
	var bg_path: String = str(info.get("bg_path", "res://assets/bg/soi_1956_bg.webp"))
	var district_id: String = str(info.get("id", "district_1_10"))
	var district_name: String = str(info.get("name_th", "ซอยสภากาแฟ 2499"))
	var prev_district: String = _current_district_id
	_current_district_id = district_id
	_current_bg_path = bg_path

	if ResourceLoader.exists(bg_path) and _bg_tile_sprites.size() >= 2:
		var bg_tex: Texture2D = load(bg_path) as Texture2D
		if bg_tex != null:
			var tex_w: float = maxf(float(bg_tex.get_width()), 1.0)
			var tex_h: float = maxf(float(bg_tex.get_height()), 1.0)
			var scale_x: float = (STAGE_SCROLL_WIDTH + BG_TILE_BLEED_PX) / tex_w
			var crop_y: float = maxf(tex_h * 0.28, 0.0)
			var crop_h: float = minf(tex_h * 0.56, tex_h - crop_y)
			var scale_y: float = STAGE_BG_HEIGHT / maxf(crop_h, 1.0)
			for i in range(_bg_tile_sprites.size()):
				var spr: Sprite2D = _bg_tile_sprites[i]
				if is_instance_valid(spr):
					spr.texture = bg_tex
					spr.region_enabled = true
					spr.region_rect = Rect2(0.0, crop_y, tex_w, crop_h)
					spr.scale = Vector2(scale_x, scale_y)
					spr.flip_h = (i % 2 == 1)
					spr.material = null

	if show_banner and not prev_district.is_empty() and prev_district != district_id:
		_show_district_transition_banner(district_name, stage_num)


func _show_district_transition_banner(district_name: String, stage_num: int) -> void:
	var banner_txt: String = "เข้าสู่ย่านใหม่ (Stage %d): %s" % [stage_num, district_name]
	_last_district_banner_title = banner_txt
	EventBus.post_auto_log(banner_txt, "stage")
	if patrol_stage_panel == null or not is_instance_valid(patrol_stage_panel):
		return
	if _district_banner_node != null and is_instance_valid(_district_banner_node):
		_district_banner_node.queue_free()
		_district_banner_node = null

	var banner := PanelContainer.new()
	banner.name = "DistrictTransitionBanner"
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.z_index = 60
	banner.set_anchors_preset(Control.PRESET_TOP_WIDE)
	banner.offset_left = 18.0
	banner.offset_right = -18.0
	banner.offset_top = 56.0
	banner.offset_bottom = 104.0
	var st := StyleBoxFlat.new()
	st.bg_color = Color("#7f1d1d")
	st.border_color = Color("#facc15")
	st.set_border_width_all(3)
	st.set_corner_radius_all(8)
	banner.add_theme_stylebox_override("panel", st)

	var lbl := Label.new()
	lbl.text = banner_txt
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.add_theme_color_override("font_color", Color("#fef08a"))
	lbl.add_theme_color_override("font_outline_color", Color("#1c1917"))
	lbl.add_theme_constant_override("outline_size", 3)
	banner.add_child(lbl)

	patrol_stage_panel.add_child(banner)
	_district_banner_node = banner

	banner.modulate.a = 0.0
	var tw: Tween = create_tween()
	tw.tween_property(banner, "modulate:a", 1.0, 0.22)
	tw.tween_interval(2.4)
	tw.tween_property(banner, "modulate:a", 0.0, 0.35)
	tw.tween_callback(func() -> void:
		if is_instance_valid(banner):
			banner.queue_free()
		if _district_banner_node == banner:
			_district_banner_node = null
	)


func _build_parallax_street() -> void:
	_parallax_strips.clear()
	_bg_tile_sprites.clear()

	# Hotfix M.2: Seamless alternating flip_h mirroring (tile_a=false, tile_b=true)
	# Adjacent mirrored edges match pixel-for-pixel with ZERO vertical cut seam!
	var bg_path: String = "res://assets/bg/soi_1956_bg.webp"
	if ResourceLoader.exists(bg_path):
		var bg_tex: Texture2D = load(bg_path) as Texture2D
		if bg_tex != null:
			var tile_a := Sprite2D.new()
			var tile_b := Sprite2D.new()
			var tex_w: float = maxf(float(bg_tex.get_width()), 1.0)
			var tex_h: float = maxf(float(bg_tex.get_height()), 1.0)
			var scale_x: float = (STAGE_SCROLL_WIDTH + BG_TILE_BLEED_PX) / tex_w
			var crop_y: float = maxf(tex_h * 0.28, 0.0)
			var crop_h: float = minf(tex_h * 0.56, tex_h - crop_y)
			var scale_y: float = STAGE_BG_HEIGHT / maxf(crop_h, 1.0)
			var tiles: Array[Sprite2D] = [tile_a, tile_b]
			for i in range(tiles.size()):
				var spr: Sprite2D = tiles[i]
				spr.texture = bg_tex
				spr.centered = false
				spr.region_enabled = true
				spr.region_rect = Rect2(0.0, crop_y, tex_w, crop_h)
				spr.scale = Vector2(scale_x, scale_y)
				spr.flip_h = (i % 2 == 1)
				spr.material = null
			tile_a.position = Vector2(0.0, 0.0)
			tile_a.z_index = 0
			tile_b.position = Vector2(STAGE_SCROLL_WIDTH, 0.0)
			tile_b.z_index = 0
			layer_sky.add_child(tile_a)
			layer_sky.add_child(tile_b)
			_bg_tile_sprites.append(tile_a)
			_bg_tile_sprites.append(tile_b)
			_parallax_strips.append({
				"tile_a": tile_a,
				"tile_b": tile_b,
				"speed_mult": 0.48,
			})
			# Subtle bottom foreground road grounding vignette
			var lane_shade := _make_rect_poly(Rect2(0.0, 326.0, STAGE_SCROLL_WIDTH, 52.0), Color(0.10, 0.08, 0.06, 0.16))
			layer_road.add_child(lane_shade)
			_apply_stage_background(SaveManager.get_current_stage(), false)
			return

	# Fallback procedural layers if background asset is unavailable
	var sky_bg := _make_poly([
		Vector2(0, 0), Vector2(STAGE_SCROLL_WIDTH, 0),
		Vector2(STAGE_SCROLL_WIDTH, 165), Vector2(0, 165),
	], Color("#e7c896"))
	layer_sky.add_child(sky_bg)
	var sun := _make_poly(_circle_points(Vector2(430, 56), 28.0, 16), Color("#f6d58e"))
	layer_sky.add_child(sun)
	_add_parallax_layer_tiles(layer_sky, 0.14, _build_skyline_tile)
	_add_parallax_layer_tiles(layer_shophouses, 0.36, _build_shophouse_tile)
	_add_parallax_layer_tiles(layer_coffee_shop, 0.64, _build_coffee_shop_tile)
	_add_parallax_layer_tiles(layer_road, 1.0, _build_road_tile)


func _add_parallax_layer_tiles(parent_layer: Node2D, speed_mult: float, builder: Callable) -> void:
	var slot: Sprite2D = parent_layer.get_node_or_null("SpriteSlot") as Sprite2D
	if slot != null and slot.texture != null:
		return
	var tile_a: Node2D = builder.call()
	var tile_b: Node2D = builder.call()
	tile_a.position.x = 0.0
	tile_b.position.x = STAGE_SCROLL_WIDTH
	parent_layer.add_child(tile_a)
	parent_layer.add_child(tile_b)
	_parallax_strips.append({
		"tile_a": tile_a,
		"tile_b": tile_b,
		"speed_mult": speed_mult,
	})


func _build_skyline_tile() -> Node2D:
	var root := Node2D.new()
	var silhouettes: Array[Rect2] = [
		Rect2(10, 88, 70, 82),
		Rect2(95, 72, 58, 98),
		Rect2(175, 96, 85, 74),
		Rect2(280, 68, 66, 102),
		Rect2(368, 90, 92, 80),
		Rect2(474, 78, 56, 92),
	]
	for r in silhouettes:
		root.add_child(_make_rect_poly(r, Color("#c79d6c")))
	return root


func _build_shophouse_tile() -> Node2D:
	var root := Node2D.new()
	var wall_colors: Array[Color] = [
		Color("#a87b51"), Color("#8e6240"), Color("#b88d61"), Color("#9a6d49"),
	]
	for i in range(4):
		var x0: float = float(i) * 135.0
		var wall := _make_rect_poly(Rect2(x0 + 4.0, 96.0, 127.0, 104.0), wall_colors[i % wall_colors.size()])
		root.add_child(wall)
		var roof := _make_poly([
			Vector2(x0, 96.0), Vector2(x0 + 134.0, 96.0),
			Vector2(x0 + 126.0, 78.0), Vector2(x0 + 8.0, 78.0),
		], Color("#6b3f2b"))
		root.add_child(roof)
		for w in range(2):
			var wx: float = x0 + 22.0 + float(w) * 56.0
			root.add_child(_make_rect_poly(Rect2(wx, 112.0, 34.0, 32.0), Color("#3f2718")))
			root.add_child(_make_rect_poly(Rect2(wx + 4.0, 116.0, 26.0, 24.0), Color("#d4a359")))
		root.add_child(_make_rect_poly(Rect2(x0 + 36.0, 154.0, 58.0, 46.0), Color("#2c1d13")))
		root.add_child(_make_rect_poly(Rect2(x0 + 18.0, 100.0, 98.0, 10.0), Color("#8b1e24")))
	return root


func _build_coffee_shop_tile() -> Node2D:
	var root := Node2D.new()
	var shop_x: float = 54.0
	root.add_child(_make_rect_poly(Rect2(shop_x, 128.0, 186.0, 78.0), Color("#6f4428")))
	for s in range(6):
		var col: Color = COLOR_CRIMSON if (s % 2 == 0) else COLOR_CREAM
		root.add_child(_make_rect_poly(Rect2(shop_x - 4.0 + float(s) * 32.0, 124.0, 32.0, 18.0), col))
	root.add_child(_make_rect_poly(Rect2(shop_x + 18.0, 104.0, 150.0, 20.0), Color("#1f2937")))
	var sign_lbl := Label.new()
	sign_lbl.text = "สภากาแฟ ๒๔๙๙"
	sign_lbl.position = Vector2(shop_x + 36.0, 105.0)
	sign_lbl.add_theme_font_size_override("font_size", 12)
	sign_lbl.add_theme_color_override("font_color", COLOR_GOLD_BRIGHT)
	root.add_child(sign_lbl)
	root.add_child(_make_poly(_circle_points(Vector2(shop_x + 14.0, 152.0), 8.0, 10), COLOR_CRIMSON))
	root.add_child(_make_rect_poly(Rect2(shop_x + 28.0, 178.0, 44.0, 26.0), Color("#b45309")))
	root.add_child(_make_rect_poly(Rect2(shop_x + 112.0, 178.0, 44.0, 26.0), Color("#b45309")))

	var cart_x: float = 350.0
	root.add_child(_make_rect_poly(Rect2(cart_x, 154.0, 96.0, 48.0), Color("#8b5a2b")))
	root.add_child(_make_rect_poly(Rect2(cart_x + 8.0, 140.0, 80.0, 16.0), Color("#b45309")))
	root.add_child(_make_poly(_circle_points(Vector2(cart_x + 22.0, 202.0), 10.0, 10), Color("#1f2937")))
	root.add_child(_make_poly(_circle_points(Vector2(cart_x + 74.0, 202.0), 10.0, 10), Color("#1f2937")))
	return root


func _build_road_tile() -> Node2D:
	var root := Node2D.new()
	root.add_child(_make_rect_poly(Rect2(0.0, 200.0, STAGE_SCROLL_WIDTH, 18.0), Color("#c2ab86")))
	root.add_child(_make_rect_poly(Rect2(0.0, 216.0, STAGE_SCROLL_WIDTH, 5.0), Color("#594737")))
	root.add_child(_make_rect_poly(Rect2(0.0, 221.0, STAGE_SCROLL_WIDTH, 74.0), Color("#463f3a")))
	for i in range(6):
		root.add_child(_make_rect_poly(Rect2(20.0 + float(i) * 90.0, 254.0, 46.0, 6.0), Color("#e5c17d")))
	root.add_child(_make_rect_poly(Rect2(262.0, 114.0, 8.0, 94.0), Color("#3b281c")))
	root.add_child(_make_rect_poly(Rect2(246.0, 122.0, 40.0, 5.0), Color("#3b281c")))
	return root


func _make_rect_poly(r: Rect2, col: Color) -> Polygon2D:
	return _make_poly([
		Vector2(r.position.x, r.position.y),
		Vector2(r.position.x + r.size.x, r.position.y),
		Vector2(r.position.x + r.size.x, r.position.y + r.size.y),
		Vector2(r.position.x, r.position.y + r.size.y),
	], col)


func _make_poly(pts: Array[Vector2], col: Color) -> Polygon2D:
	var poly := Polygon2D.new()
	poly.polygon = PackedVector2Array(pts)
	poly.color = col
	return poly


func _circle_points(center: Vector2, radius: float, segments: int) -> Array[Vector2]:
	var pts: Array[Vector2] = []
	for i in range(segments):
		var ang: float = (TAU * float(i)) / float(segments)
		pts.append(center + Vector2(cos(ang), sin(ang)) * radius)
	return pts


func _is_actively_brawling() -> bool:
	if _is_knocked_out:
		return true
	for ent in _active_enemies:
		if bool(ent.get("dying", false)):
			continue
		var ex: float = float(ent.get("x", SWARM_SPAWN_X))
		var stop_x: float = float(ent.get("stop_x", SWARM_STOP_BASE_X))
		if ex <= stop_x + 14.0:
			return true
	return false


func is_background_scrolling() -> bool:
	return _is_bg_scrolling


func get_bg_tiles_flip_state() -> Array[bool]:
	var out: Array[bool] = []
	for spr in _bg_tile_sprites:
		if is_instance_valid(spr):
			out.append(spr.flip_h)
	return out


func _update_parallax(delta: float) -> void:
	var brawling: bool = _is_actively_brawling()
	_is_bg_scrolling = not brawling

	if player_avatar != null and not _is_knocked_out:
		var desired_anim: String = "idle" if brawling else "walk"
		if _player_anim_mode != desired_anim:
			_player_anim_mode = desired_anim
			if desired_anim == "walk" and player_avatar.has_method("play_walk"):
				player_avatar.call("play_walk")
			elif desired_anim == "idle" and player_avatar.has_method("play_idle"):
				player_avatar.call("play_idle")

	if brawling:
		return

	for strip in _parallax_strips:
		var tile_a: Node2D = strip["tile_a"]
		var tile_b: Node2D = strip["tile_b"]
		var speed: float = PARALLAX_BASE_SPEED * float(strip["speed_mult"])
		tile_a.position.x -= speed * delta
		tile_b.position.x -= speed * delta
		if tile_a.position.x <= -STAGE_SCROLL_WIDTH:
			tile_a.position.x = tile_b.position.x + STAGE_SCROLL_WIDTH
		if tile_b.position.x <= -STAGE_SCROLL_WIDTH:
			tile_b.position.x = tile_a.position.x + STAGE_SCROLL_WIDTH


const MALE_HAIR_IDS: Array[String] = [
	"hair_base_01", "hair_base_02", "hair_base_03", "hair_base_04",
	"hair_base_05", "hair_base_10", "hair_base_11", "hair_base_12",
	"hair_base_13", "hair_base_15", "hair_base_16", "hair_base_18", "hair_base_20",
]
const FEMALE_HAIR_IDS: Array[String] = [
	"hair_base_06", "hair_base_07", "hair_base_08", "hair_base_09",
	"hair_base_14", "hair_base_17", "hair_base_19",
]


func _generate_async_soi_pool() -> void:
	_soi_pool.clear()
	_soi_pool_npc_count = 0
	_soi_pool_player_count = 0

	var max_members: int = ConfigManager.get_soi_max_members()
	var rng := RandomNumberGenerator.new()
	rng.seed = 249903
	var rarities: Array[String] = ["C", "B", "A", "S", "LEGEND"]
	var all_genders: Array[String] = ["male", "female", "queen", "tomdee"]

	for i in range(max_members):
		var is_player_snapshot: bool = (i % 20) < 11  # 55 real player snapshots, 45 NPCs
		var f_id: String = "face_base_%02d" % (1 + (rng.randi() % 10))
		if is_player_snapshot:
			var p_gender: String = all_genders[rng.randi() % all_genders.size()]
			var is_fem: bool = (p_gender == "female" or p_gender == "queen")
			var hair_pool: Array[String] = FEMALE_HAIR_IDS if is_fem else MALE_HAIR_IDS
			var h_id: String = hair_pool[rng.randi() % hair_pool.size()]
			var pref_pool: Array[String] = ASYNC_PLAYER_PREFIXES_FEMALE if is_fem else ASYNC_PLAYER_PREFIXES_MALE
			var pref: String = pref_pool[rng.randi() % pref_pool.size()]
			var suff: String = ASYNC_PLAYER_SUFFIXES[rng.randi() % ASYNC_PLAYER_SUFFIXES.size()]
			var p_tier: int = 1 + (rng.randi() % 4)
			var w_rarity: String = rarities[mini(p_tier - 1 + (rng.randi() % 2), rarities.size() - 1)]
			var weapon_name: String = ConfigManager.get_equipment_sample_name("weapon", w_rarity)
			_soi_pool.append({
				"id": "async_player_%03d" % (i + 1),
				"type": "player",
				"gender": p_gender,
				"name": "%s %s" % [pref, suff],
				"role": "ร่างจำลองผู้เล่น",
				"tier": p_tier,
				"weapon_name": weapon_name,
				"weapon_rarity": w_rarity,
				"hair_rarity": rarities[rng.randi() % rarities.size()],
				"base_face_id": f_id,
				"base_hair_id": h_id,
			})
			_soi_pool_player_count += 1
		else:
			var arch: Dictionary = NPC_ARCHETYPES[i % NPC_ARCHETYPES.size()]
			var n_gender: String = str(arch.get("gender", "male"))
			var is_fem_npc: bool = (n_gender == "female" or n_gender == "queen")
			var npc_hair_pool: Array[String] = FEMALE_HAIR_IDS if is_fem_npc else MALE_HAIR_IDS
			var h_id: String = npc_hair_pool[rng.randi() % npc_hair_pool.size()]
			var name_list: Array = arch["names"]
			var npc_name: String = "%s (%s)" % [str(name_list[rng.randi() % name_list.size()]), str(arch["role"])]
			var n_tier: int = int(arch.get("tier", 1))
			var w_rarity: String = "C" if n_tier == 1 else "B"
			var weapon_name: String = ConfigManager.get_equipment_sample_name("weapon", w_rarity)
			_soi_pool.append({
				"id": "soi_npc_%03d" % (i + 1),
				"type": "npc",
				"gender": n_gender,
				"name": npc_name,
				"role": str(arch["role"]),
				"tier": n_tier,
				"weapon_name": weapon_name,
				"weapon_rarity": w_rarity,
				"hair_rarity": w_rarity,
				"base_face_id": f_id,
				"base_hair_id": h_id,
			})
			_soi_pool_npc_count += 1


func get_soi_pool_size() -> int:
	return _soi_pool.size()


const SKY_LANE_Y := 62.0
const SIDEWALK_GROUND_Y := 234.0
const BACK_LANE_Y := SIDEWALK_GROUND_Y
const BACK_LANE_SCALE := 0.62
const PASSERBY_FEET_OFFSET_Y := 36.0
const PASSERBY_HEAD_OFFSET_Y := 56.0
const PASSERBY_SPRITE_HEIGHT := 92.0

var _passerby_walk_phase: float = 0.0
var _passerby_shadow: Polygon2D = null
var _passerby_rim_ring: Polygon2D = null
var _passerby_rim_outline: Line2D = null


func _spawn_next_passerby() -> void:
	if _soi_pool.is_empty():
		return
	if _current_passerby_avatar != null:
		_current_passerby_avatar.queue_free()
		_current_passerby_avatar = null
	if _passerby_shadow != null and is_instance_valid(_passerby_shadow):
		if _passerby_shadow.get_parent() != null:
			_passerby_shadow.get_parent().queue_free()
		else:
			_passerby_shadow.queue_free()
		_passerby_shadow = null
	_passerby_rim_ring = null
	_passerby_rim_outline = null

	_current_passerby_data = _soi_pool[_pool_cursor % _soi_pool.size()]
	_pool_cursor = (_pool_cursor + 1) % _soi_pool.size()
	_passerby_x = maxf(patrol_stage_panel.size.x, 516.0) + 46.0
	_passerby_stolen_this_pass = false
	_passerby_walk_phase = randf() * TAU

	# Sidewalk curb ground plane: soft oval ground shadow + subtle rim glow directly under shoes!
	var sh_holder := Node2D.new()
	sh_holder.name = "PasserbyShadowAnchor"
	sh_holder.z_index = 0
	sh_holder.position = Vector2(_passerby_x, SIDEWALK_GROUND_Y + PASSERBY_FEET_OFFSET_Y)
	passerby_root.add_child(sh_holder)

	var vfx: Node = get_node_or_null("/root/VfxManager")
	if vfx != null and vfx.has_method("spawn_ground_shadow"):
		_passerby_shadow = vfx.call("spawn_ground_shadow", sh_holder, Vector2.ZERO, 24.0, 7.5) as Polygon2D

	var rim_pts: PackedVector2Array = PackedVector2Array()
	var rim_ring_pts: PackedVector2Array = PackedVector2Array()
	for seg in range(25):
		var ang: float = (TAU * float(seg)) / 24.0
		var pt := Vector2(cos(ang) * 26.0, sin(ang) * 8.0)
		rim_pts.append(pt)
		if seg < 24:
			rim_ring_pts.append(pt)
	_passerby_rim_ring = Polygon2D.new()
	_passerby_rim_ring.name = "PasserbyRimGlow"
	_passerby_rim_ring.polygon = rim_ring_pts
	_passerby_rim_ring.color = Color(1.0, 0.96, 0.52, 0.28)
	sh_holder.add_child(_passerby_rim_ring)

	_passerby_rim_outline = Line2D.new()
	_passerby_rim_outline.name = "PasserbyRimOutline"
	_passerby_rim_outline.points = rim_pts
	_passerby_rim_outline.width = 2.0
	_passerby_rim_outline.default_color = Color(1.0, 0.98, 0.72, 0.85)
	sh_holder.add_child(_passerby_rim_outline)

	var avatar_inst: Node2D = KUNIO_AVATAR_SCENE.instantiate() as Node2D
	avatar_inst.z_index = 2
	avatar_inst.position = Vector2(_passerby_x, SIDEWALK_GROUND_Y)
	avatar_inst.scale = Vector2(-BACK_LANE_SCALE, BACK_LANE_SCALE)
	passerby_root.add_child(avatar_inst)
	_current_passerby_avatar = avatar_inst

	var mock_state: Dictionary = {
		"gender": str(_current_passerby_data.get("gender", "male")),
		"tier": int(_current_passerby_data.get("tier", 1)),
		"base_face_id": str(_current_passerby_data.get("base_face_id", "face_base_01")),
		"base_hair_id": str(_current_passerby_data.get("base_hair_id", "hair_base_01")),
		"body_parts": {
			"arm": {"rarity": str(_current_passerby_data.get("weapon_rarity", "C"))},
			"face": {"rarity": "C"},
			"hair": {"rarity": str(_current_passerby_data.get("hair_rarity", "C"))},
			"tattoo": null,
		},
		"equipment": {
			"weapon": {
				"name": str(_current_passerby_data.get("weapon_name", "")),
				"rarity": str(_current_passerby_data.get("weapon_rarity", "C")),
			},
		},
		"custom_face_enabled": false,
	}
	if avatar_inst.has_method("apply_from_state"):
		avatar_inst.call("apply_from_state", mock_state)
	if avatar_inst.has_method("play_walk"):
		avatar_inst.call("play_walk")

	var is_player: bool = str(_current_passerby_data.get("type", "npc")) == "player"
	var tag: String = "[T%d]" % int(_current_passerby_data.get("tier", 1)) if is_player else "[NPC]"
	var short_name: String = str(_current_passerby_data.get("name", ""))
	if not is_player:
		var paren_idx: int = short_name.find(" (")
		if paren_idx > 0:
			short_name = short_name.substr(0, paren_idx).strip_edges()
	if short_name.length() > 18:
		short_name = short_name.substr(0, 17) + "…"
	passerby_info_label.text = "%s %s" % [tag, short_name]
	passerby_info_panel.z_index = 44
	passerby_info_panel.visible = true
	steal_popup_button.z_index = 45


func _update_passerby(delta: float) -> void:
	if _steal_timing_modal != null and _steal_timing_modal.visible:
		return
	if _current_passerby_avatar == null:
		_passerby_respawn_timer -= delta
		if _passerby_respawn_timer <= 0.0:
			_spawn_next_passerby()
		return

	_passerby_x -= PASSERBY_SPEED * delta
	_passerby_walk_phase += delta * 10.5
	var walk_bob: float = -absf(sin(_passerby_walk_phase)) * 3.0
	_current_passerby_avatar.position = Vector2(_passerby_x, SIDEWALK_GROUND_Y + walk_bob)
	var rim_parent: Node2D = null
	if _passerby_rim_ring != null and is_instance_valid(_passerby_rim_ring):
		rim_parent = _passerby_rim_ring.get_parent() as Node2D
		var pulse: float = 0.85 + 0.15 * sin(_passerby_walk_phase * 0.7)
		_passerby_rim_ring.color = Color(1.0, 0.96, 0.52, 0.22 + 0.10 * pulse)
	elif _passerby_shadow != null and is_instance_valid(_passerby_shadow):
		rim_parent = _passerby_shadow.get_parent() as Node2D
	if rim_parent != null:
		rim_parent.position = Vector2(_passerby_x, SIDEWALK_GROUND_Y + PASSERBY_FEET_OFFSET_Y)

	var stage_w: float = maxf(patrol_stage_panel.size.x, 516.0)
	var badge_w: float = maxf(passerby_info_panel.size.x, 132.0)
	var badge_h: float = maxf(passerby_info_panel.size.y, 22.0)
	var btn_w: float = maxf(steal_popup_button.custom_minimum_size.x, 112.0)
	var btn_h: float = maxf(steal_popup_button.custom_minimum_size.y, 32.0)

	# Hotfix M.2: Walk-by character stands firmly on sidewalk curb (feet y=270);
	# anchor [T3] Name badge and red [ล้วง!] cleanly right above their head (zero overlap with sprite).
	var head_top_y: float = SIDEWALK_GROUND_Y - PASSERBY_HEAD_OFFSET_Y
	var steal_btn_y: float = clampf(head_top_y - btn_h - 8.0, 56.0, head_top_y - btn_h - 6.0)
	var head_badge_y: float = maxf(steal_btn_y - badge_h - 4.0, 32.0)

	var info_x: float = clampf(_passerby_x - badge_w * 0.5, 6.0, stage_w - badge_w - 6.0)
	passerby_info_panel.position = Vector2(info_x, head_badge_y)
	passerby_info_panel.z_index = 44

	var in_encounter_zone: bool = _passerby_x >= 72.0 and _passerby_x <= (stage_w - 24.0)
	var show_steal_btn: bool = in_encounter_zone and not _passerby_stolen_this_pass
	steal_popup_button.visible = show_steal_btn
	steal_popup_button.z_index = 45
	if show_steal_btn:
		var btn_x: float = clampf(_passerby_x - btn_w * 0.5, 8.0, stage_w - btn_w - 8.0)
		steal_popup_button.position = Vector2(btn_x, steal_btn_y)
		var cd_rem: float = SaveManager.get_steal_cooldown_remaining()
		var stam: Dictionary = SaveManager.get_stamina_snapshot()
		var is_ftue_steal: bool = not SaveManager.is_tutorial_first_steal_done()
		var can_steal: bool = is_ftue_steal or (cd_rem <= 0.0 and int(stam["steal_current"]) > 0)
		steal_popup_button.disabled = not can_steal
		if not is_ftue_steal and cd_rem > 0.0:
			steal_popup_button.text = "รอ %.0fs" % ceilf(cd_rem)
		elif not is_ftue_steal and int(stam["steal_current"]) <= 0:
			steal_popup_button.text = "แต้มหมด!"
		else:
			steal_popup_button.text = "ล้วง!"
		_update_ftue_steal_pointer(Vector2(btn_x, steal_btn_y), btn_w)
	else:
		_hide_ftue_steal_pointer()

	if _passerby_x < -64.0:
		_current_passerby_avatar.queue_free()
		_current_passerby_avatar = null
		if rim_parent != null and is_instance_valid(rim_parent):
			rim_parent.queue_free()
		_passerby_shadow = null
		_passerby_rim_ring = null
		_passerby_rim_outline = null
		passerby_info_panel.visible = false
		steal_popup_button.visible = false
		_hide_ftue_steal_pointer()
		_passerby_respawn_timer = randf_range(0.5, 1.1)


func get_passerby_steal_layout_metrics() -> Dictionary:
	var av_y: float = _current_passerby_avatar.position.y if (_current_passerby_avatar != null and is_instance_valid(_current_passerby_avatar)) else SIDEWALK_GROUND_Y
	var head_top_y: float = av_y - PASSERBY_HEAD_OFFSET_Y
	var feet_y: float = av_y + PASSERBY_FEET_OFFSET_Y
	var btn_h: float = maxf(steal_popup_button.custom_minimum_size.y, 32.0)
	var badge_h: float = maxf(passerby_info_panel.size.y, 22.0)
	return {
		"avatar_y": av_y,
		"avatar_head_top_y": head_top_y,
		"avatar_feet_y": feet_y,
		"info_panel_top_y": passerby_info_panel.position.y,
		"info_panel_bottom_y": passerby_info_panel.position.y + badge_h,
		"steal_btn_top_y": steal_popup_button.position.y,
		"steal_btn_bottom_y": steal_popup_button.position.y + btn_h,
		"steal_btn_z": steal_popup_button.z_index,
		"floating_text_z": floating_text_layer.z_index if floating_text_layer != null else 0,
		"has_rim_glow": _passerby_rim_ring != null and is_instance_valid(_passerby_rim_ring),
		"has_ground_shadow": _passerby_shadow != null and is_instance_valid(_passerby_shadow),
	}


func _update_passive_patrol_cash(delta: float) -> void:
	_passive_cash_timer += delta
	if _passive_cash_timer >= PATROL_PASSIVE_CASH_INTERVAL:
		_passive_cash_timer = 0.0
		var reward: Dictionary = SaveManager.claim_patrol_passive_reward()
		_spawn_floating_text(
			"+%d Cash | x%.2f" % [int(reward["cash"]), float(reward["active_exp_mult"])],
			Vector2(66.0, 224.0),
			COLOR_GOLD_BRIGHT,
			11
		)


func _schedule_next_cash_popup() -> void:
	var min_s: float = ACTIVE_POPUP_MIN_SEC
	var max_s: float = ACTIVE_POPUP_MAX_SEC
	if SaveManager.has_skill("sharp_eye"):
		min_s *= 0.8
		max_s *= 0.8
	_active_popup_cooldown = randf_range(min_s, max_s)


func _trigger_active_cash_popup(force_kind: String = "") -> void:
	var chosen: Dictionary = {}
	if not force_kind.is_empty():
		for ev in CASH_POPUP_EVENTS:
			if str(ev.get("kind", "")) == force_kind or str(ev.get("id", "")) == force_kind:
				chosen = ev.duplicate(true)
				break
	if chosen.is_empty():
		chosen = CASH_POPUP_EVENTS[randi() % CASH_POPUP_EVENTS.size()].duplicate(true)
	_active_popup_data = chosen
	_active_popup_remaining = ACTIVE_POPUP_LIFETIME_SEC
	# Patch J: Never show plain text-only floating button; spawn animated WebP entity + attached badge!
	if active_event_button != null:
		active_event_button.visible = false
	var ev_kind: String = str(_active_popup_data.get("kind", "police"))
	var ev_label: String = str(_active_popup_data.get("label", "ตำรวจเผลอเดินผ่าน! กดคว้าเงิน!"))
	_spawn_animated_event_actor("cash_popup", ev_kind, ev_label, Callable(self, "_on_active_event_pressed"))


func _update_active_cash_popup(delta: float) -> void:
	if _has_active_event_actor("cash_popup"):
		_active_popup_remaining -= delta
		if _active_popup_remaining <= 0.0:
			_clear_animated_event_actor("cash_popup")
			_active_popup_data = {}
			_schedule_next_cash_popup()
	else:
		if active_event_button != null and active_event_button.visible:
			active_event_button.visible = false
		_active_popup_cooldown -= delta
		if _active_popup_cooldown <= 0.0:
			_trigger_active_cash_popup()


func _update_counter_banner(delta: float) -> void:
	if _counter_banner_timer > 0.0:
		_counter_banner_timer -= delta
		if _counter_banner_timer <= 0.0:
			counter_alert_banner.visible = false


func _spawn_floating_text(msg: String, pos: Vector2, col: Color, font_sz: int = 13, duration_sec: float = 1.1) -> void:
	var lbl := Label.new()
	lbl.text = msg
	lbl.position = pos
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color("#111827"))
	lbl.add_theme_constant_override("outline_size", 5 if font_sz >= 20 else 3)
	floating_text_layer.add_child(lbl)

	var tw: Tween = create_tween()
	tw.tween_property(lbl, "position:y", pos.y - (44.0 if font_sz >= 20 else 32.0), duration_sec).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, duration_sec)
	tw.tween_callback(lbl.queue_free)


func _ensure_steal_icons() -> void:
	var steal_tex: Texture2D = UIStyle2499.load_tex(UIStyle2499.TEX_ICON_STEAL)
	var cash_tex: Texture2D = UIStyle2499.load_tex(UIStyle2499.TEX_ICON_CASH)
	var gem_tex: Texture2D = UIStyle2499.load_tex(UIStyle2499.TEX_ICON_GEM)
	if steal_tex != null:
		if steal_popup_button != null and steal_popup_button.icon == null:
			steal_popup_button.icon = steal_tex
			steal_popup_button.expand_icon = true
			steal_popup_button.add_theme_constant_override("icon_max_width", 20)
		if stamina_status_label != null and stamina_status_label.get_parent() != null:
			var p: Node = stamina_status_label.get_parent()
			if p.get_node_or_null("StealHandIcon") == null:
				var ic := TextureRect.new()
				ic.name = "StealHandIcon"
				ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				ic.custom_minimum_size = Vector2(18, 18)
				ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				ic.texture = steal_tex
				p.add_child(ic)
				p.move_child(ic, stamina_status_label.get_index())

	# Patch L: Ensure TWO side-by-side Steal Refill buttons exist cleanly in StealActionsRow:
	# 1. [ซื้อตั๋ว +3 (Cash)] (escalating Cash cost, 3/day)
	# 2. [เติมเต็ม 10/10 (15G)] (Gem instant full refill)
	if btn_oliang != null and btn_oliang.get_parent() != null:
		var actions_row: Node = btn_oliang.get_parent()
		if _btn_steal_cash_ticket == null or not is_instance_valid(_btn_steal_cash_ticket):
			_btn_steal_cash_ticket = actions_row.get_node_or_null("BtnStealCashTicket") as Button
		if _btn_steal_cash_ticket == null:
			_btn_steal_cash_ticket = Button.new()
			_btn_steal_cash_ticket.name = "BtnStealCashTicket"
			_btn_steal_cash_ticket.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_btn_steal_cash_ticket.custom_minimum_size = Vector2(0, 44)
			if cash_tex != null:
				_btn_steal_cash_ticket.icon = cash_tex
				_btn_steal_cash_ticket.expand_icon = true
				_btn_steal_cash_ticket.add_theme_constant_override("icon_max_width", 16)
			UIStyle2499.apply_button(_btn_steal_cash_ticket, "gold", 13)
			_btn_steal_cash_ticket.pressed.connect(_on_steal_cash_ticket_pressed)
			actions_row.add_child(_btn_steal_cash_ticket)
			actions_row.move_child(_btn_steal_cash_ticket, btn_oliang.get_index())
		btn_oliang.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_oliang.custom_minimum_size = Vector2(0, 44)
		UIStyle2499.apply_button(btn_oliang, "blue", 13)
		if gem_tex != null:
			btn_oliang.icon = gem_tex
			btn_oliang.expand_icon = true
			btn_oliang.add_theme_constant_override("icon_max_width", 16)


func _refresh_cooldown_and_stamina() -> void:
	_ensure_steal_icons()
	var tier_num: int = int(SaveManager.state.get("tier", 1))
	var tier_data: Dictionary = ConfigManager.get_tier_data(tier_num)
	var base_cd: float = float(tier_data.get("steal_cooldown_sec", 60.0))
	var eff_cd: float = SaveManager.get_effective_steal_cooldown_sec()
	var cd_rem: float = SaveManager.get_steal_cooldown_remaining()

	cooldown_bar.max_value = maxf(eff_cd, 1.0)
	cooldown_bar.value = clampf(eff_cd - cd_rem, 0.0, eff_cd)

	if cd_rem <= 0.0:
		cooldown_status_label.text = "ล้วงพร้อม! (%.0fs→%.1fs)" % [base_cd, eff_cd]
	else:
		cooldown_status_label.text = "รอ CD: %.1fs/%.1fs" % [cd_rem, eff_cd]

	var stam: Dictionary = SaveManager.get_stamina_snapshot()
	var cur_s: int = int(stam["steal_current"])
	var max_s: int = int(stam["steal_max"])
	if cur_s < max_s:
		var refill_s: int = SaveManager.get_steal_stamina_refill_remaining()
		@warning_ignore("integer_division")
		var mins: int = refill_s / 60
		var secs: int = refill_s % 60
		stamina_status_label.text = "%d/%d • เติม +1 ใน %02d:%02d" % [cur_s, max_s, mins, secs]
	else:
		stamina_status_label.text = "เต็ม %d/%d" % [cur_s, max_s]

	var target_tier: int = int(_current_passerby_data.get("tier", 1))
	var cur_stage: int = SaveManager.get_current_stage()
	var bracket: Dictionary = ConfigManager.get_steal_stage_bracket(cur_stage)
	var chance_pct: float = SaveManager.get_steal_success_chance(target_tier) * 100.0
	var drop_pct: float = SaveManager.get_steal_item_drop_rate(cur_stage) * 100.0
	steal_odds_label.text = "ล้วง ~%.0f%% | เศษ 1–3 + หิน (%s • ทอง 100%%) | เต็ม %.1f%%" % [
		chance_pct,
		str(bracket.get("primary_shard", "C")),
		drop_pct,
	]
	var cash_refill_info: Dictionary = SaveManager.get_daily_cash_steal_refill_info()
	var cash_rem: int = int(cash_refill_info.get("remaining_today", 0))
	var cash_lim: int = int(cash_refill_info.get("daily_limit", 3))
	var ticket_amt: int = maxi(int(cash_refill_info.get("amount", 3)), 1)
	var cash_cost_str: String = UIStyle2499.format_cash_compact(int(cash_refill_info.get("current_cash_cost", 5000)))
	if _btn_steal_cash_ticket != null and is_instance_valid(_btn_steal_cash_ticket):
		if cash_rem > 0:
			_btn_steal_cash_ticket.disabled = false
			_btn_steal_cash_ticket.text = "ซื้อตั๋ว +%d (%s$ • %d/%d)" % [ticket_amt, cash_cost_str, cash_rem, cash_lim]
			UIStyle2499.apply_button(_btn_steal_cash_ticket, "gold", 12)
		else:
			_btn_steal_cash_ticket.disabled = true
			_btn_steal_cash_ticket.text = "ตั๋ว +%d หมด (0/%d)" % [ticket_amt, cash_lim]
			UIStyle2499.apply_button(_btn_steal_cash_ticket, "dark_wood", 12)
	btn_oliang.text = "เติมเต็ม %d/%d (15G)" % [max_s, max_s]


func _refresh_hot_time_banner() -> void:
	var hot_info: Dictionary = SaveManager.get_active_hot_time()
	if bool(hot_info.get("active", false)):
		hot_time_banner.visible = true
		var ev: Dictionary = hot_info.get("event", {})
		var rem: int = maxi(int(ceil(float(hot_info.get("remaining_sec", 0.0)))), 0)
		@warning_ignore("integer_division")
		var mins: int = rem / 60
		var secs: int = rem % 60
		hot_time_title_label.text = "Hot-Time: %s (%02d:%02d) • %s" % [str(ev.get("name", "")), mins, secs, _describe_hot_time_event(ev)]
		hot_time_desc_label.visible = false
		hot_time_banner.add_theme_stylebox_override("panel", _make_box(COLOR_CRIMSON, COLOR_GOLD_BRIGHT, 6, 1))
	else:
		hot_time_banner.visible = false


func _describe_hot_time_event(ev: Dictionary) -> String:
	var parts: PackedStringArray = PackedStringArray()
	if ev.has("steal_rate_bonus"):
		parts.append("ขโมยสำเร็จ +%.0f%%" % (float(ev["steal_rate_bonus"]) * 100.0))
	if ev.has("steal_cd_mult"):
		parts.append("คูลดาวน์ขโมย x%.1f" % float(ev["steal_cd_mult"]))
	if ev.has("brawl_stamina_mult"):
		parts.append("แต้มตี x%.1f" % float(ev["brawl_stamina_mult"]))
	if bool(ev.get("no_loss_penalty", false)):
		parts.append("ไม่เสียค่าปรับตอนโดนจับ")
	if ev.has("popup_cash_mult"):
		parts.append("เงินป็อปอัปหน้าจอ x%.1f" % float(ev["popup_cash_mult"]))
	return " | ".join(parts)


func _refresh_pending_counters() -> void:
	for child in pending_counter_list.get_children():
		child.queue_free()

	var counters: Array = SaveManager.get_active_pending_counters()
	var now_ts: int = int(Time.get_unix_time_from_system())
	if counters.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "• ทางสะดวก! ยังไม่มีเจ้าทุกข์ตามจับ (ล้วงกระเป๋าขาโจ๋ในซอยเพื่อเก็บ Shard & ลุ้นไอเทม)"
		empty_lbl.add_theme_font_size_override("font_size", 11)
		empty_lbl.add_theme_color_override("font_color", COLOR_MUTED)
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pending_counter_list.add_child(empty_lbl)
		return

	for i in range(mini(counters.size(), 3)):
		var rec: Dictionary = counters[i]
		var rem: int = maxi(int(rec.get("expires_ts", now_ts)) - now_ts, 0)
		@warning_ignore("integer_division")
		var mins: int = rem / 60
		var secs: int = rem % 60
		var lbl := Label.new()
		lbl.text = "• ระวังตัว! %s (ขั้น %d) — เงิน %d$ | รอลุ้นเจ้าตัวรู้ตัวอีก %02d:%02d" % [
			str(rec.get("target_name", "")),
			int(rec.get("target_tier", 1)),
			int(rec.get("cash_stolen", 0)),
			mins,
			secs,
		]
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", COLOR_WARN)
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pending_counter_list.add_child(lbl)


func _show_rare_celebration(item_data: Dictionary) -> void:
	var rarity: String = str(item_data.get("rarity", "S")).to_upper()
	var rarity_col: Color = ConfigManager.get_rarity_color(rarity)
	celebration_modal.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM, rarity_col, 12, 4))
	celebration_title_label.text = "ไอเทมระดับ [%s] ดรอปจากการล้วง!" % rarity
	celebration_title_label.add_theme_color_override("font_color", rarity_col)
	var slot_data: Dictionary = ConfigManager.get_equipment_slot_data(str(item_data.get("slot_id", "weapon")))
	var slot_name: String = str(slot_data.get("name", str(item_data.get("slot_id", ""))))
	celebration_body_label.text = "%s\nประเภท: %s\nเก็บเข้าคลังเรียบร้อย และประกาศลงแชตซอยแล้ว!" % [
		str(item_data.get("name", "")),
		slot_name,
	]
	celebration_overlay.visible = true


func _show_counter_alert(msg: String) -> void:
	counter_alert_label.text = msg
	counter_alert_banner.visible = true
	_counter_banner_timer = 5.0


func _on_steal_popup_pressed() -> void:
	if _current_passerby_data.is_empty():
		return
	_start_steal_for_target(_current_passerby_data.duplicate(true))


func _on_steal_rival_pressed() -> void:
	if not _wave9_rival_data.is_empty():
		var rival_snap: Dictionary = _wave9_rival_data.duplicate(true)
		if not rival_snap.has("type"):
			rival_snap["type"] = "player"
		_start_steal_for_target(rival_snap)
		return
	_on_steal_popup_pressed()


func _start_steal_for_target(target_snapshot: Dictionary) -> void:
	if target_snapshot.is_empty():
		return
	var cd_rem: float = SaveManager.get_steal_cooldown_remaining()
	if cd_rem > 0.0:
		_spawn_floating_text("คูลดาวน์ยังไม่หมด!", Vector2(180.0, 120.0), COLOR_WARN)
		return
	var stam: Dictionary = SaveManager.get_stamina_snapshot()
	if int(stam.get("steal_current", 0)) <= 0:
		_spawn_floating_text("แต้มล้วงหมด! กดเติมพลังล้วง", Vector2(140.0, 120.0), COLOR_WARN)
		return
	if not SaveManager.is_tutorial_first_steal_done():
		_resolve_timed_steal("green", target_snapshot)
		return
	if _steal_timing_modal != null and _steal_timing_modal.has_method("open_for_target"):
		_steal_timing_modal.call("open_for_target", target_snapshot)
		return
	_resolve_timed_steal("green", target_snapshot)


func _on_steal_timing_completed(zone: String, target_data: Dictionary, _needle_pos: float) -> void:
	_resolve_timed_steal(zone, target_data)


func _resolve_timed_steal(zone: String, target_data: Dictionary) -> Dictionary:
	var res: Dictionary = NetworkService.attempt_steal_with_timing(target_data, zone)
	if not bool(res.get("ok", false)):
		var reason: String = str(res.get("reason", ""))
		if reason == "on_cooldown":
			_spawn_floating_text("คูลดาวน์ยังไม่หมด!", Vector2(180.0, 120.0), COLOR_WARN)
		elif reason == "no_stamina":
			_spawn_floating_text("แต้มล้วงหมด! กดเติมพลังล้วง", Vector2(140.0, 120.0), COLOR_WARN)
		return res

	_passerby_stolen_this_pass = true
	steal_popup_button.visible = false
	_hide_ftue_steal_pointer()
	var vfx: Node = get_node_or_null("/root/VfxManager")

	if bool(res.get("success", false)):
		_play_sfx("gacha_ssr" if zone == "gold" else "coin")
		if player_avatar.has_method("play_raise_weapon"):
			player_avatar.call("play_raise_weapon")
		if _current_passerby_avatar != null and _current_passerby_avatar.has_method("play_shock"):
			_current_passerby_avatar.call("play_shock")
		var cash_gained: int = int(res.get("cash_gained", 0))
		var sh_info: Dictionary = res.get("shards_gained", {}) as Dictionary
		var sh_amt: int = int(sh_info.get("amount", 0))
		var sh_type: String = str(sh_info.get("type", "C"))
		var sh_tag: String = (" + %d %s Shard" % [sh_amt, sh_type]) if sh_amt > 0 else ""
		var gold_tag: String = " [ทอง x2!]" if zone == "gold" else ""
		_spawn_floating_text("ล้วงสำเร็จ! +%d Cash%s%s" % [cash_gained, sh_tag, gold_tag], Vector2(130.0, 118.0), COLOR_GOLD_BRIGHT if zone == "gold" else COLOR_OK, 15 if zone == "gold" else 13)
		if vfx != null and vfx.has_method("spawn_hud_magnet_orbs"):
			vfx.call("spawn_hud_magnet_orbs", Vector2(260.0, 230.0), true, 4 if zone == "gold" else 2)

		var dropped: Dictionary = res.get("dropped_item", {})
		var is_ftue: bool = bool(res.get("is_first_steal_tutorial", false))
		if not dropped.is_empty():
			var rar: String = str(dropped.get("rarity", "C")).to_upper()
			_spawn_floating_text(
				"ดรอป [%s] %s!" % [rar, str(dropped.get("name", ""))],
				Vector2(140.0, 92.0),
				ConfigManager.get_rarity_color(rar)
			)
			if is_ftue:
				_play_ftue_reveal_and_open_equip_modal(dropped, sh_info)
			elif rar in ["A", "S", "LEGEND", "MYTHIC"] and vfx != null and vfx.has_method("open_reveal_cutscene"):
				var is_rare_am: bool = (str(dropped.get("category", "")) == "amulet" and rar in ["S", "LEGEND", "MYTHIC"])
				if vfx.has_method("show_steal_reward_popup"):
					vfx.call("show_steal_reward_popup", res)
				vfx.call("open_reveal_cutscene", {
					"source": "steal_drop",
					"rarity": rar,
					"title": "[%s] %s" % [rar, str(dropped.get("name_th", dropped.get("name", "")))],
					"detail": str(dropped.get("passive_desc_th", "ล้วงได้ของเด็ดกลางซอย 2499!")),
					"icon_path": str(dropped.get("icon_path", "")),
					"amulet_chain_item": dropped.duplicate(true) if is_rare_am else {},
				})
			elif vfx != null and vfx.has_method("show_steal_reward_popup"):
				vfx.call("show_steal_reward_popup", res)
		elif not is_ftue and vfx != null and vfx.has_method("show_steal_reward_popup"):
			# Mandatory Steal Reward Summary Popup with Shard Icon & confirmed inventory count!
			vfx.call("show_steal_reward_popup", res)

		if bool(res.get("wanted_triggered", false)):
			var wp: Dictionary = res.get("wanted_poster", {}) as Dictionary
			_show_counter_alert("ขึ้นใบประกาศจับ 2499! ล้วงติดกัน 3 ครั้ง — ค่าหัว +%d$ โพสต์ลงแชตซอยแล้ว!" % int(wp.get("bounty_cash", 600)))
			if vfx != null and vfx.has_method("play_screen_flash"):
				vfx.call("play_screen_flash", Color("#ef4444"), 0.45, 0.35)
		else:
			var pc: Dictionary = res.get("pending_counter", {})
			if not pc.is_empty():
				_show_counter_alert("เจ้าทุกข์ %s กำลังตรวจกระเป๋า! รอลุ้น 3–5 นาที" % str(pc.get("target_name", "")))
	elif bool(res.get("pure_miss", false)):
		_play_sfx("punch")
		_spawn_floating_text("วืด! ไม่ได้ของเลย (-1 แต้มล้วง)", Vector2(130.0, 118.0), Color("#E2E8F0"), 15)
	else:
		if player_avatar.has_method("play_shock"):
			player_avatar.call("play_shock")
		_trigger_screen_shake(7.0, 0.22)
		if vfx != null and vfx.has_method("play_screen_flash"):
			vfx.call("play_screen_flash", Color("#ef4444"), 0.40, 0.25)
		var fine_paid: int = int(res.get("fine_paid", 0))
		var slap_msg: String = "โดนตบสวนหน้าหัน! -%d Cash" % fine_paid if bool(res.get("counter_slapped", false)) else "โดนจับคาหนังคาเขา! -%d Cash" % fine_paid
		_spawn_floating_text(slap_msg, Vector2(120.0, 118.0), COLOR_WARN, 15)
		_show_counter_alert("โดนประจานลงแชตกลาง! (โดนจับสะสม %d ครั้ง)" % int(res.get("steal_caught_total", 1)))

	_refresh_cooldown_and_stamina()
	_refresh_pending_counters()
	_refresh_quick_bag_badge()
	return res


func _on_steal_cash_ticket_pressed() -> void:
	var c_res: Dictionary = NetworkService.buy_daily_cash_shop_item("cash_steal_refill")
	if bool(c_res.get("ok", false)):
		_play_sfx("coin")
		_spawn_floating_text("ซื้อตั๋ว +%d ล้วง (%d/%d • -%s$)!" % [
			int(c_res.get("ticket_amount", 3)),
			int(c_res.get("steal_current", 10)),
			int(c_res.get("steal_max", 10)),
			UIStyle2499.format_cash_compact(int(c_res.get("cash_spent", 0))),
		], Vector2(96.0, 132.0), COLOR_GOLD_BRIGHT)
		_refresh_cooldown_and_stamina()
	else:
		_spawn_floating_text(str(c_res.get("message_th", "Cash ไม่พอหรือซื้อครบ 3/3 วันนี้แล้ว!")), Vector2(105.0, 132.0), COLOR_WARN)


func _on_oliang_pressed() -> void:
	var res: Dictionary = SaveManager.buy_oliang_energy_drink()
	if bool(res.get("ok", false)):
		_play_sfx("coin")
		_spawn_floating_text("เติมเต็ม 10/10 + รีเซ็ต CD!", Vector2(120.0, 132.0), COLOR_GOLD_BRIGHT)
		_refresh_cooldown_and_stamina()
	else:
		_spawn_floating_text("Gems ไม่พอ! (ใช้ %d Gems)" % int(res.get("cost", 15)), Vector2(140.0, 132.0), COLOR_WARN)


func _play_sfx(sfx_name: String, jitter: float = 0.0) -> void:
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", sfx_name, jitter)


func _play_bgm(track_name: String) -> void:
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_bgm"):
		am.call("play_bgm", track_name)


func _on_active_event_pressed() -> void:
	if _active_popup_data.is_empty() and not _has_active_event_actor("cash_popup"):
		return
	var ev_kind: String = str(_active_popup_data.get("kind", "police"))
	var title: String = str(_active_popup_data.get("title", "เงินด่วนกลางซอย"))
	var claim_pos: Vector2 = _play_animated_event_claim_fx_and_exit("cash_popup", ev_kind)
	var reward: Dictionary = SaveManager.claim_active_cash_popup(title)
	if ev_kind == "police":
		_play_sfx("whistle")
	_play_sfx("coin")
	if active_event_button != null:
		active_event_button.visible = false
	_active_popup_data = {}
	_schedule_next_cash_popup()
	var funny_line: String = _get_event_funny_claim_text(ev_kind)
	_spawn_floating_text(funny_line, claim_pos + Vector2(-68.0, -56.0), Color("#FDE047"), 14, 1.35)
	_spawn_floating_text(
		"+%d Cash | +%.0f EXP!" % [int(reward["cash"]), float(reward["exp"])],
		claim_pos + Vector2(-56.0, -34.0),
		COLOR_GOLD_BRIGHT,
		15,
		1.45
	)


func _on_test_popup_pressed() -> void:
	_trigger_active_cash_popup()


func _on_debug_hot_time_pressed() -> void:
	SaveManager.cycle_debug_hot_time()
	_refresh_hot_time_banner()
	_refresh_cooldown_and_stamina()


func _on_sim_counter_alert_pressed() -> void:
	var res: Dictionary = SaveManager.simulate_counter_caught_alert()
	if bool(res.get("ok", false)):
		_show_counter_alert(str(res.get("message", "จับคาหนังคาเขา!")))
	else:
		_show_counter_alert("ยังไม่มีเหตุถูกจับคาหนังคาเขา — ลองล้วงนักเลงในซอยก่อน!")


func _on_close_celebration_pressed() -> void:
	celebration_overlay.visible = false


func _on_state_updated(_stats: Dictionary) -> void:
	refresh_all()


func _on_tier_upgraded(_new_tier: int) -> void:
	refresh_all()


func refresh_avatar_visuals() -> void:
	if player_avatar != null:
		if player_avatar.has_method("refresh_avatar_visuals"):
			player_avatar.call("refresh_avatar_visuals", SaveManager.state)
		elif player_avatar.has_method("apply_from_state"):
			player_avatar.call("apply_from_state", SaveManager.state)


func _on_avatar_visual_updated(_data: Dictionary) -> void:
	refresh_avatar_visuals()


func _on_hot_time_changed(_ev: Dictionary, _rem: float) -> void:
	_refresh_hot_time_banner()
	_refresh_cooldown_and_stamina()


func _on_auto_log_posted(message: String, category: String) -> void:
	_recent_logs.push_front("[%s] %s" % [category.to_upper(), message])
	if _recent_logs.size() > 4:
		_recent_logs.resize(4)
	recent_log_label.text = "\n".join(_recent_logs)


# ==============================================================================
# PATCH C–E: Real 2-Lane Idle Brawling, Continuous Swarm (max 4),
# Player HP & 3s Knockout/Respawn, 11 Thai Animals, Action Juice & Scaling EXP
# ==============================================================================

const COMBAT_MOVES_BAR_SCENE: PackedScene = preload("res://scenes/soi_patrol/combat_moves_bar.tscn")
const FRONT_LANE_Y := 320.0
const PLAYER_BASE_X := 148.0
const SWARM_STOP_BASE_X := 228.0
const RIVAL_BOSS_STOP_X := 234.0
const SWARM_SLOT_SPACING_X := 48.0
const SWARM_SPAWN_X := 570.0
const KNOCKOUT_DURATION_SEC := 3.0

var _combat_card: PanelContainer = null
var _combat_header_lbl: Label = null
var _combat_enemy_name_lbl: Label = null
var _combat_enemy_hp_bar: ProgressBar = null
var _combat_boss_timer_lbl: Label = null
var _combat_log_lbl: Label = null
var _combat_moves_bar: Node = null
var _combat_actions_row: HBoxContainer = null
var _btn_reroll_rival: Button = null
var _btn_steal_rival: Button = null
var _btn_bid_rival: Button = null
var _btn_retry_boss: Button = null
var _btn_wave9_share_fb: Button = null
var _btn_wave9_share_tg: Button = null

# Overhead player HP bar & KO overlay inside PatrolStagePanel
var _player_overhead_root: Control = null
var _player_name_overhead_lbl: Label = null
var _player_hp_bar: ProgressBar = null
var _ko_overlay: PanelContainer = null
var _ko_label: Label = null
var _dizzy_label: Label = null
var _street_world_node: Node2D = null
var _shake_timer: float = 0.0
var _shake_strength: float = 0.0

var _current_wave: int = 1
var _wave_generation: int = 0
var _wave_quota: int = 3
var _wave_spawned_count: int = 0
var _wave_killed_count: int = 0
var _swarm_spawn_timer: float = 0.0
var _swarm_spawn_interval: float = 3.5
var _max_active_enemies: int = 4
var _active_enemies: Array[Dictionary] = []
var _boss_summoned_helpers: bool = false

var _enemy_name: String = ""
var _enemy_hp: float = 100.0
var _enemy_max_hp: float = 100.0
var _enemy_evade: float = 0.08
var _enemy_swarm_count: int = 1
var _enemy_cash_reward: int = 50
var _enemy_exp_reward: int = 25
var _enemy_stun_sec: float = 0.0
var _true_hit_sec: float = 0.0
var _summon_boys_sec: float = 0.0
var _boss_timer_sec: float = 30.0
var _boss_farm_mode: bool = false
var _attack_accum: float = 0.0
var _wave9_rival_data: Dictionary = {}
var _wave9_reroll_cd: float = 0.0
var _wave9_defeated: bool = false
var _wave9_is_boss_retry: bool = false

# Patch D & E: Player HP, Miracle Passives, Knockout/Respawn & Visual Flex
var _player_max_hp: float = 130.0
var _player_hp: float = 130.0
var _is_knocked_out: bool = false
var _knockout_timer: float = 0.0
var _wave1_ko_streak: int = 0
var _player_base_pos: Vector2 = Vector2(PLAYER_BASE_X, FRONT_LANE_Y)
var _player_base_scale: Vector2 = Vector2(0.86, 0.86)
var _player_lunge_tween: Tween = null
var _camera_zoom_tween: Tween = null
var _rare_combo_step: int = 0
var _last_choreography_tag: String = ""
var _cheat_death_used_this_match: bool = false
var _hit_counter: int = 0
var _bleed_dot_sec: float = 0.0
var _bleed_dps: float = 0.0
var _enemy_atk_accum: float = 0.0
var _sidekick_node: Node2D = null
var _sidekick_shot_accum: float = 0.0
var _last_miracle_text: String = ""
var _combat_log_lock_timer: float = 0.0
var _enemies_root: Node2D = null

static var _enemy_tex_cache: Dictionary = {}


func _setup_patch_c_idle_combat() -> void:
	var parent_vbox: Node = patrol_stage_panel.get_parent()
	if parent_vbox == null:
		return

	_street_world_node = get_node_or_null("%StreetWorld") as Node2D
	var sw_cfg: Dictionary = ConfigManager.get_swarm_config()
	_swarm_spawn_interval = maxf(float(sw_cfg.get("spawn_interval_sec", 3.5)), 0.5)
	_max_active_enemies = clampi(int(sw_cfg.get("max_active_enemies", 4)), 1, 6)

	if player_avatar != null:
		_player_base_pos = Vector2(PLAYER_BASE_X, FRONT_LANE_Y)
		player_avatar.position = _player_base_pos
		player_avatar.scale = _player_base_scale
		player_avatar.z_index = 4
		var vfx_p: Node = get_node_or_null("/root/VfxManager")
		if vfx_p != null and vfx_p.has_method("spawn_ground_shadow"):
			vfx_p.call("spawn_ground_shadow", player_avatar, Vector2(0.0, 56.0), 32.0, 10.0)

	var chars_layer: Node2D = player_avatar.get_parent() as Node2D if player_avatar != null else passerby_root
	if chars_layer != null:
		_enemies_root = Node2D.new()
		_enemies_root.name = "FrontLaneEnemiesRoot"
		_enemies_root.z_index = 3
		chars_layer.add_child(_enemies_root)

	_build_player_overhead_ui()
	_build_knockout_overlay()

	_combat_card = PanelContainer.new()
	UIStyle2499.apply_panel(_combat_card, "parchment")
	parent_vbox.add_child(_combat_card)
	parent_vbox.move_child(_combat_card, patrol_stage_panel.get_index() + 1)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 4)
	margin.add_theme_constant_override("margin_right", 4)
	margin.add_theme_constant_override("margin_top", 2)
	margin.add_theme_constant_override("margin_bottom", 2)
	_combat_card.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 3)
	margin.add_child(vbox)

	var hdr_row := HBoxContainer.new()
	hdr_row.add_theme_constant_override("separation", 6)
	vbox.add_child(hdr_row)
	_combat_header_lbl = Label.new()
	_combat_header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_combat_header_lbl.custom_minimum_size = Vector2(0, 30)
	_combat_header_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_combat_header_lbl.clip_text = true
	_combat_header_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_combat_header_lbl.add_theme_font_size_override("font_size", 14)
	_combat_header_lbl.add_theme_color_override("font_color", Color("#D92D20"))
	hdr_row.add_child(_combat_header_lbl)

	# Patch M.1.1: Fixed-position right-aligned arcade buttons (32px tall, zero horizontal shift on Rival/Boss!)
	_btn_stage_selector = Button.new()
	_btn_stage_selector.name = "BtnStageSelector"
	_btn_stage_selector.text = "เลือกด่าน"
	_btn_stage_selector.custom_minimum_size = Vector2(86, 32)
	_btn_stage_selector.size_flags_horizontal = Control.SIZE_SHRINK_END
	_btn_stage_selector.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UIStyle2499.apply_button(_btn_stage_selector, "gold", 12)
	_btn_stage_selector.pressed.connect(func() -> void:
		_play_sfx("ui_click")
		open_stage_selector_modal()
	)
	hdr_row.add_child(_btn_stage_selector)

	_btn_auto_boss_farm = Button.new()
	_btn_auto_boss_farm.name = "BtnAutoBossFarm"
	_btn_auto_boss_farm.custom_minimum_size = Vector2(88, 32)
	_btn_auto_boss_farm.size_flags_horizontal = Control.SIZE_SHRINK_END
	_btn_auto_boss_farm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_btn_auto_boss_farm.pressed.connect(_on_toggle_auto_boss_farm)
	hdr_row.add_child(_btn_auto_boss_farm)
	_refresh_auto_boss_farm_btn()

	var enemy_row := HBoxContainer.new()
	enemy_row.add_theme_constant_override("separation", 6)
	vbox.add_child(enemy_row)

	_combat_enemy_name_lbl = Label.new()
	_combat_enemy_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_combat_enemy_name_lbl.clip_text = true
	_combat_enemy_name_lbl.add_theme_font_size_override("font_size", 13)
	_combat_enemy_name_lbl.add_theme_color_override("font_color", Color("#111111"))
	_combat_enemy_name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	enemy_row.add_child(_combat_enemy_name_lbl)

	_combat_boss_timer_lbl = Label.new()
	_combat_boss_timer_lbl.size_flags_horizontal = Control.SIZE_SHRINK_END
	_combat_boss_timer_lbl.add_theme_font_size_override("font_size", 11)
	_combat_boss_timer_lbl.add_theme_color_override("font_color", Color("#161D36"))
	enemy_row.add_child(_combat_boss_timer_lbl)

	_combat_enemy_hp_bar = ProgressBar.new()
	_combat_enemy_hp_bar.custom_minimum_size = Vector2(0, 16)
	_combat_enemy_hp_bar.show_percentage = false
	var ebar_bg := StyleBoxFlat.new()
	ebar_bg.bg_color = Color("#1F2937")
	ebar_bg.border_color = Color("#111111")
	ebar_bg.set_border_width_all(2)
	ebar_bg.set_corner_radius_all(3)
	var ebar_fill := StyleBoxFlat.new()
	ebar_fill.bg_color = Color("#EF4444")
	ebar_fill.border_color = Color("#111111")
	ebar_fill.set_border_width_all(2)
	ebar_fill.set_corner_radius_all(3)
	_combat_enemy_hp_bar.add_theme_stylebox_override("background", ebar_bg)
	_combat_enemy_hp_bar.add_theme_stylebox_override("fill", ebar_fill)
	var main_hp_lbl := Label.new()
	main_hp_lbl.name = "HpTextLabel"
	main_hp_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main_hp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main_hp_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	main_hp_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_hp_lbl.add_theme_font_size_override("font_size", 11)
	main_hp_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
	main_hp_lbl.add_theme_color_override("font_outline_color", Color("#111111"))
	main_hp_lbl.add_theme_constant_override("outline_size", 2)
	main_hp_lbl.text = ""
	_combat_enemy_hp_bar.add_child(main_hp_lbl)
	vbox.add_child(_combat_enemy_hp_bar)

	_combat_log_lbl = Label.new()
	_combat_log_lbl.add_theme_font_size_override("font_size", 12)
	_combat_log_lbl.add_theme_color_override("font_color", Color("#B45309"))
	_combat_log_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	vbox.add_child(_combat_log_lbl)

	_combat_actions_row = HBoxContainer.new()
	_combat_actions_row.add_theme_constant_override("separation", 6)
	vbox.add_child(_combat_actions_row)

	_btn_reroll_rival = Button.new()
	_btn_reroll_rival.text = "สุ่มใหม่"
	_btn_reroll_rival.custom_minimum_size = Vector2(0, 44)
	_btn_reroll_rival.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_reroll_rival.add_theme_font_size_override("font_size", 14)
	_btn_reroll_rival.visible = false
	_style_button(_btn_reroll_rival, COLOR_DARK, COLOR_GOLD, COLOR_CREAM)
	_btn_reroll_rival.pressed.connect(_on_reroll_rival_pressed)
	_combat_actions_row.add_child(_btn_reroll_rival)

	_btn_steal_rival = Button.new()
	_btn_steal_rival.text = "ล้วง!"
	var st_ic: Texture2D = UIStyle2499.load_tex(UIStyle2499.TEX_ICON_STEAL)
	if st_ic != null:
		_btn_steal_rival.icon = st_ic
		_btn_steal_rival.expand_icon = true
		_btn_steal_rival.add_theme_constant_override("icon_max_width", 20)
	_btn_steal_rival.custom_minimum_size = Vector2(0, 44)
	_btn_steal_rival.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_steal_rival.add_theme_font_size_override("font_size", 15)
	_btn_steal_rival.visible = false
	_style_button(_btn_steal_rival, COLOR_CRIMSON, COLOR_GOLD_BRIGHT, COLOR_CREAM)
	_btn_steal_rival.pressed.connect(_on_steal_rival_pressed)
	_combat_actions_row.add_child(_btn_steal_rival)

	_btn_bid_rival = Button.new()
	_btn_bid_rival.text = "ซื้อตัว"
	_btn_bid_rival.custom_minimum_size = Vector2(0, 44)
	_btn_bid_rival.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_bid_rival.add_theme_font_size_override("font_size", 15)
	_btn_bid_rival.visible = false
	_style_button(_btn_bid_rival, COLOR_GOLD, COLOR_CRIMSON, COLOR_CREAM)
	_btn_bid_rival.pressed.connect(func() -> void:
		EventBus.bidding_requested.emit({
			"player_id": str(_wave9_rival_data.get("user_id", "mock_rival")),
			"player_name": str(_wave9_rival_data.get("name", "คู่ปรับซอย")),
			"tier": int(_wave9_rival_data.get("tier", 1)),
			"weapon_rarity": str(_wave9_rival_data.get("weapon_rarity", "C")),
		})
	)
	_combat_actions_row.add_child(_btn_bid_rival)

	_btn_retry_boss = Button.new()
	_btn_retry_boss.text = "ท้าบอส"
	var fi_ic: Texture2D = UIStyle2499.load_tex(UIStyle2499.TEX_ICON_FIGHT)
	if fi_ic != null:
		_btn_retry_boss.icon = fi_ic
		_btn_retry_boss.expand_icon = true
		_btn_retry_boss.add_theme_constant_override("icon_max_width", 20)
	_btn_retry_boss.custom_minimum_size = Vector2(0, 44)
	_btn_retry_boss.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_retry_boss.add_theme_font_size_override("font_size", 15)
	_btn_retry_boss.visible = false
	_style_button(_btn_retry_boss, COLOR_WARN, COLOR_GOLD_BRIGHT, COLOR_CREAM)
	_btn_retry_boss.pressed.connect(func() -> void:
		_boss_farm_mode = false
		_spawn_wave(10)
	)
	_combat_actions_row.add_child(_btn_retry_boss)

	_btn_wave9_share_fb = Button.new()
	_btn_wave9_share_fb.text = "แชร์ FB"
	_btn_wave9_share_fb.custom_minimum_size = Vector2(0, 44)
	_btn_wave9_share_fb.add_theme_font_size_override("font_size", 14)
	_btn_wave9_share_fb.visible = false
	_style_button(_btn_wave9_share_fb, Color("#1877f2"), COLOR_GOLD, COLOR_CREAM)
	_btn_wave9_share_fb.pressed.connect(func() -> void:
		var sm: Node = get_node_or_null("/root/ShareManager")
		if sm != null:
			sm.call("share_to_facebook", "ฉันชนะคู่ปรับเวฟ 9 ในเกม 2499 อันธพาลครองเมือง!", "wave9_win")
	)
	_combat_actions_row.add_child(_btn_wave9_share_fb)

	_btn_wave9_share_tg = Button.new()
	_btn_wave9_share_tg.text = "แชร์ TG"
	_btn_wave9_share_tg.custom_minimum_size = Vector2(0, 44)
	_btn_wave9_share_tg.add_theme_font_size_override("font_size", 14)
	_btn_wave9_share_tg.visible = false
	_style_button(_btn_wave9_share_tg, Color("#0284c7"), COLOR_GOLD, COLOR_CREAM)
	_btn_wave9_share_tg.pressed.connect(func() -> void:
		var sm: Node = get_node_or_null("/root/ShareManager")
		if sm != null:
			sm.call("share_to_telegram", "ฉันชนะคู่ปรับเวฟ 9 ในเกม 2499 อันธพาลครองเมือง!", "wave9_win")
	)
	_combat_actions_row.add_child(_btn_wave9_share_tg)

	if COMBAT_MOVES_BAR_SCENE != null:
		_combat_moves_bar = COMBAT_MOVES_BAR_SCENE.instantiate()
		vbox.add_child(_combat_moves_bar)
		if _combat_moves_bar.has_signal("move_triggered"):
			_combat_moves_bar.connect("move_triggered", Callable(self, "_on_combat_move_triggered"))

	_sync_sidekick_visual()
	_refresh_player_max_hp(true)
	_spawn_wave(SaveManager.get_current_wave())


static func format_hp_number(val: float) -> String:
	var n: int = maxi(int(round(val)), 0)
	if n >= 1_000_000:
		return "%.1fM" % (float(n) / 1_000_000.0)
	if n >= 10_000:
		return "%.1fK" % (float(n) / 1_000.0)
	var s: String = str(n)
	if s.length() <= 3:
		return s
	var out: String = ""
	var rem: int = s.length() % 3
	if rem > 0:
		out = s.substr(0, rem)
	for i in range(rem, s.length(), 3):
		if not out.is_empty():
			out += ","
		out += s.substr(i, 3)
	return out


static func format_hp_pair(cur_hp: float, max_hp: float) -> String:
	return "%s/%s" % [format_hp_number(cur_hp), format_hp_number(maxf(max_hp, 1.0))]


func _create_arcade_overhead_hp_bar(bar_w: float, bar_h: float, fill_col: Color) -> ProgressBar:
	var eff_w: float = maxf(bar_w, 70.0)
	var eff_h: float = maxf(bar_h, 11.0)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.clip_contents = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_font_size_override("font_size", 1)
	var bg_sb := StyleBoxFlat.new()
	bg_sb.bg_color = Color("#1F2937")
	bg_sb.border_color = Color("#111111")
	bg_sb.set_border_width_all(2)
	bg_sb.set_corner_radius_all(2)
	bg_sb.set_content_margin_all(0.0)
	var fill_sb := StyleBoxFlat.new()
	fill_sb.bg_color = fill_col
	fill_sb.border_color = Color("#111111")
	fill_sb.set_border_width_all(2)
	fill_sb.set_corner_radius_all(2)
	fill_sb.set_content_margin_all(0.0)
	bar.add_theme_stylebox_override("background", bg_sb)
	bar.add_theme_stylebox_override("fill", fill_sb)
	bar.custom_minimum_size = Vector2(eff_w, eff_h)
	bar.size = Vector2(eff_w, eff_h)

	var hi := ColorRect.new()
	hi.name = "TopHighlight"
	hi.color = Color(1.0, 1.0, 1.0, 0.42)
	hi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hi.position = Vector2(2.0, 2.0)
	hi.size = Vector2(maxf(eff_w - 4.0, 0.0), 2.0)
	bar.add_child(hi)

	var hp_lbl := Label.new()
	hp_lbl.name = "HpTextLabel"
	hp_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lbl_w: float = maxf(eff_w + 32.0, 108.0)
	hp_lbl.position = Vector2((eff_w - lbl_w) * 0.5, -2.0)
	hp_lbl.size = Vector2(lbl_w, eff_h + 4.0)
	hp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hp_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hp_lbl.add_theme_font_size_override("font_size", 9)
	hp_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
	hp_lbl.add_theme_color_override("font_outline_color", Color("#111111"))
	hp_lbl.add_theme_constant_override("outline_size", 2)
	hp_lbl.text = "0/1"
	bar.add_child(hp_lbl)
	return bar


func _sync_arcade_hp_highlight(bar: ProgressBar) -> void:
	if bar == null or not is_instance_valid(bar):
		return
	var hi: ColorRect = bar.get_node_or_null("TopHighlight") as ColorRect
	if hi != null:
		var ratio: float = clampf(bar.value / maxf(bar.max_value, 1.0), 0.0, 1.0)
		hi.size = Vector2(maxf((bar.size.x - 4.0) * ratio, 0.0), 2.0)
	var hp_lbl: Label = bar.get_node_or_null("HpTextLabel") as Label
	if hp_lbl != null:
		hp_lbl.text = format_hp_pair(bar.value, bar.max_value)


func _build_player_overhead_ui() -> void:
	var overlay: Control = get_node_or_null("%StageOverlay") as Control
	if overlay == null:
		return
	# Player hair top sits near FRONT_LANE_Y(320) - 78 = 242.
	# Place slim 76x12 numeric HP bar cleanly above head/hair and well below Sidewalk [ล้วง!] (bottom ~170).
	_player_overhead_root = Control.new()
	_player_overhead_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_player_overhead_root.position = Vector2(PLAYER_BASE_X - 48.0, 206.0)
	_player_overhead_root.size = Vector2(96.0, 28.0)
	overlay.add_child(_player_overhead_root)

	_player_name_overhead_lbl = Label.new()
	_player_name_overhead_lbl.text = "Lv.1"
	_player_name_overhead_lbl.position = Vector2(0.0, 0.0)
	_player_name_overhead_lbl.size = Vector2(96.0, 14.0)
	_player_name_overhead_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_player_name_overhead_lbl.add_theme_font_size_override("font_size", 11)
	_player_name_overhead_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
	_player_name_overhead_lbl.add_theme_color_override("font_outline_color", Color("#111111"))
	_player_name_overhead_lbl.add_theme_constant_override("outline_size", 3)
	_player_overhead_root.add_child(_player_name_overhead_lbl)

	_player_hp_bar = _create_arcade_overhead_hp_bar(76.0, 12.0, Color("#22C55E"))
	_player_hp_bar.position = Vector2(10.0, 15.0)
	_player_overhead_root.add_child(_player_hp_bar)

	_dizzy_label = Label.new()
	_dizzy_label.visible = false
	_dizzy_label.text = "* @ * @ *"
	_dizzy_label.position = Vector2(0.0, -14.0)
	_dizzy_label.size = Vector2(96.0, 14.0)
	_dizzy_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dizzy_label.add_theme_font_size_override("font_size", 11)
	_dizzy_label.add_theme_color_override("font_color", Color("#FDE047"))
	_dizzy_label.add_theme_color_override("font_outline_color", Color("#111111"))
	_dizzy_label.add_theme_constant_override("outline_size", 3)
	_player_overhead_root.add_child(_dizzy_label)


func _build_knockout_overlay() -> void:
	var overlay: Control = get_node_or_null("%StageOverlay") as Control
	if overlay == null:
		return
	_ko_overlay = PanelContainer.new()
	_ko_overlay.visible = false
	_ko_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ko_overlay.add_theme_stylebox_override("panel", _make_box(Color(0.55, 0.09, 0.11, 0.92), Color("#fde047"), 10, 2))
	_ko_overlay.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_ko_overlay.offset_left = -210.0
	_ko_overlay.offset_top = 128.0
	_ko_overlay.offset_right = 210.0
	_ko_overlay.offset_bottom = 190.0
	overlay.add_child(_ko_overlay)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 10)
	m.add_theme_constant_override("margin_right", 10)
	m.add_theme_constant_override("margin_top", 6)
	m.add_theme_constant_override("margin_bottom", 6)
	_ko_overlay.add_child(m)

	_ko_label = Label.new()
	_ko_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ko_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ko_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ko_label.add_theme_font_size_override("font_size", 13)
	_ko_label.add_theme_color_override("font_color", COLOR_CREAM)
	m.add_child(_ko_label)


func _refresh_player_max_hp(fill_full: bool = false) -> void:
	var new_max: float = float(SaveManager.get_player_max_hp())
	_player_max_hp = new_max
	if fill_full or _player_hp > _player_max_hp:
		_player_hp = _player_max_hp
	_update_player_hp_ui()


func _update_player_hp_ui() -> void:
	if _player_hp_bar != null:
		_player_hp_bar.max_value = maxf(_player_max_hp, 1.0)
		_player_hp_bar.value = clampf(_player_hp, 0.0, maxf(_player_max_hp, 1.0))
		_sync_arcade_hp_highlight(_player_hp_bar)
	if _player_name_overhead_lbl != null:
		var lv: int = maxi(int(SaveManager.state.get("level", 1)), 1)
		_player_name_overhead_lbl.text = "Lv.%d" % lv


func _sync_sidekick_visual() -> void:
	var passives: Dictionary = SaveManager.get_equipped_passives()
	var has_sidekick: bool = float(passives.get("sidekick_assist", 0.0)) > 0.0
	if has_sidekick:
		if _sidekick_node == null or not is_instance_valid(_sidekick_node):
			if player_avatar != null and player_avatar.get_parent() != null and KUNIO_AVATAR_SCENE != null:
				_sidekick_node = KUNIO_AVATAR_SCENE.instantiate() as Node2D
				_sidekick_node.name = "SidekickGunner"
				_sidekick_node.z_index = 4
				_sidekick_node.scale = Vector2(0.58, 0.58)
				_sidekick_node.position = _player_base_pos + Vector2(-50.0, 10.0)
				player_avatar.get_parent().add_child(_sidekick_node)
				if _sidekick_node.has_method("play_walk"):
					_sidekick_node.call("play_walk")
	else:
		if _sidekick_node != null and is_instance_valid(_sidekick_node):
			_sidekick_node.queue_free()
		_sidekick_node = null


func _load_enemy_texture(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if _enemy_tex_cache.has(path):
		return _enemy_tex_cache[path] as Texture2D
	var tex: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	_enemy_tex_cache[path] = tex
	return tex


func _clear_active_enemies() -> void:
	for ent in _active_enemies:
		var node: Node = ent.get("node", null) as Node
		if node != null and is_instance_valid(node):
			node.queue_free()
	_active_enemies.clear()


func _build_enemy_visual_node(data: Dictionary, is_boss: bool, is_rival: bool) -> Dictionary:
	var root_n := Node2D.new()
	var visual_node: Node2D = null

	if is_rival and KUNIO_AVATAR_SCENE != null:
		# Wave 9 Rival renders using KunioAvatar with their actual gender/face/hair/weapon!
		var rival_av: Node2D = KUNIO_AVATAR_SCENE.instantiate() as Node2D
		rival_av.name = "RivalKunioAvatar"
		rival_av.scale = Vector2(-0.84, 0.84)
		root_n.add_child(rival_av)
		var rival_state: Dictionary = {
			"gender": str(data.get("gender", "male")),
			"tier": int(data.get("tier", 1)),
			"base_face_id": str(data.get("base_face_id", "face_base_01")),
			"base_hair_id": str(data.get("base_hair_id", "hair_base_01")),
			"body_parts": {"tattoo": null},
			"equipment": {
				"weapon": {
					"name": str(data.get("weapon_name", "")),
					"rarity": str(data.get("weapon_rarity", "C")),
				},
			},
			"custom_face_enabled": false,
		}
		if rival_av.has_method("apply_from_state"):
			rival_av.call("apply_from_state", rival_state)
		if rival_av.has_method("play_walk"):
			rival_av.call("play_walk")
		visual_node = rival_av
	else:
		var sprite_path: String = str(data.get("sprite_path", data.get("sprite", "")))
		if sprite_path.is_empty():
			var eid: String = str(data.get("id", ""))
			if not eid.is_empty():
				sprite_path = "res://assets/enemies/%s.webp" % eid
		var tex: Texture2D = _load_enemy_texture(sprite_path)
		if tex == null:
			var eid_fb: String = str(data.get("id", ""))
			if not eid_fb.is_empty():
				tex = _load_enemy_texture("res://assets/enemies/%s.webp" % eid_fb)
		if tex != null:
			var spr := Sprite2D.new()
			spr.texture = tex
			spr.centered = true
			var s: float = 0.92 if is_boss else (0.76 if bool(data.get("is_miniboss", false)) else 0.62)
			spr.scale = Vector2(s, s)
			visual_node = spr
			root_n.add_child(spr)
		else:
			# Crisp retro Kunio-style fallback badge sprite for street animals without custom webp
			var badge_root := Node2D.new()
			var radius: float = 34.0 if bool(data.get("is_miniboss", false)) else (30.0 if str(data.get("id", "")) == "canal_monitor" else 22.0)
			var fill_col: Color = Color(str(data.get("tint", "#64748b")))
			var outline := _make_poly(_circle_points(Vector2.ZERO, radius + 3.0, 14), Color("#111827"))
			badge_root.add_child(outline)
			var body := _make_poly(_circle_points(Vector2.ZERO, radius, 14), fill_col)
			badge_root.add_child(body)
			badge_root.add_child(_make_poly(_circle_points(Vector2(-8.0, -5.0), 3.2, 8), COLOR_CREAM))
			badge_root.add_child(_make_poly(_circle_points(Vector2(2.0, -5.0), 3.2, 8), COLOR_CREAM))
			badge_root.add_child(_make_poly(_circle_points(Vector2(-9.0, -5.0), 1.6, 6), Color("#111827")))
			badge_root.add_child(_make_poly(_circle_points(Vector2(1.0, -5.0), 1.6, 6), Color("#111827")))
			var tag_lbl := Label.new()
			tag_lbl.text = _get_animal_short_tag(str(data.get("id", "")))
			tag_lbl.position = Vector2(-28.0, 2.0)
			tag_lbl.size = Vector2(56.0, 18.0)
			tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			tag_lbl.add_theme_font_size_override("font_size", 10)
			tag_lbl.add_theme_color_override("font_color", COLOR_CREAM)
			tag_lbl.add_theme_color_override("font_outline_color", Color("#111827"))
			tag_lbl.add_theme_constant_override("outline_size", 3)
			badge_root.add_child(tag_lbl)
			visual_node = badge_root
			root_n.add_child(badge_root)

	var vfx_sh: Node = get_node_or_null("/root/VfxManager")
	if vfx_sh != null and vfx_sh.has_method("spawn_ground_shadow"):
		var sh_y: float = 48.0 if is_boss else (46.0 if is_rival else 30.0)
		var sh_rx: float = 42.0 if is_boss else (28.0 if is_rival else 24.0)
		var sh_ry: float = 12.0 if is_boss else 8.5
		vfx_sh.call("spawn_ground_shadow", root_n, Vector2(0.0, sh_y), sh_rx, sh_ry)

	# Overhead Lv badge + slim crisp Kunio Arcade numeric HP bar cleanly above enemy head (never overlaps Upper Sidewalk!)
	var is_miniboss: bool = bool(data.get("is_miniboss", false))
	var bar_w: float = 82.0 if (is_boss or is_rival) else (76.0 if is_miniboss else 72.0)
	var bar_h: float = 12.0 if (is_boss or is_rival or is_miniboss) else 11.0
	var top_y: float = -100.0 if is_rival else (-96.0 if is_boss else (-84.0 if is_miniboss else -74.0))

	var name_lbl := Label.new()
	name_lbl.position = Vector2(-46.0, top_y - 14.0)
	name_lbl.size = Vector2(92.0, 14.0)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_lbl.add_theme_font_size_override("font_size", 10)
	name_lbl.add_theme_color_override("font_color", Color("#FDE047") if is_boss else (Color("#38BDF8") if is_rival else Color("#FFFFFF")))
	name_lbl.add_theme_color_override("font_outline_color", Color("#111111"))
	name_lbl.add_theme_constant_override("outline_size", 3)
	root_n.add_child(name_lbl)

	var fill_color: Color = Color("#EF4444")
	var hp_bar := _create_arcade_overhead_hp_bar(bar_w, bar_h, fill_color)
	hp_bar.position = Vector2(-bar_w * 0.5, top_y)
	root_n.add_child(hp_bar)

	# Patch L: Compact, non-overlapping 18x18px elemental status row anchored neatly right above enemy's slim HP bar
	var status_row := HBoxContainer.new()
	status_row.name = "StatusIconsRow"
	status_row.alignment = BoxContainer.ALIGNMENT_CENTER
	status_row.position = Vector2(-56.0, top_y - 34.0)
	status_row.custom_minimum_size = Vector2(112.0, 20.0)
	status_row.size = Vector2(112.0, 20.0)
	status_row.add_theme_constant_override("separation", 4)
	status_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_n.add_child(status_row)

	var bold_f: Font = UIStyle2499.get_bold_font()
	var status_icon_nodes: Dictionary = {}
	for el_id in ["poison", "fire", "ice", "shock", "hex"]:
		var holder := Control.new()
		holder.name = "StatusIcon_%s" % el_id
		holder.custom_minimum_size = Vector2(18, 18)
		holder.size = Vector2(18, 18)
		holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		holder.visible = false
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var tr := TextureRect.new()
		tr.name = "IconTex"
		# IMPORTANT: set expand_mode BEFORE texture & size so Godot never clamps size to native 64x64!
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.position = Vector2.ZERO
		tr.custom_minimum_size = Vector2(18, 18)
		tr.size = Vector2(18, 18)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.texture = UIStyle2499.get_status_icon_tex(el_id)
		holder.add_child(tr)

		var stack_lbl := Label.new()
		stack_lbl.name = "StackLabel"
		stack_lbl.position = Vector2(6.0, 7.0)
		stack_lbl.size = Vector2(18.0, 12.0)
		stack_lbl.clip_text = false
		if bold_f != null:
			stack_lbl.add_theme_font_override("font", bold_f)
		stack_lbl.add_theme_font_size_override("font_size", 9)
		stack_lbl.add_theme_color_override("font_color", Color("#FDE047"))
		stack_lbl.add_theme_color_override("font_outline_color", Color("#111111"))
		stack_lbl.add_theme_constant_override("outline_size", 2)
		stack_lbl.visible = false
		holder.add_child(stack_lbl)

		status_row.add_child(holder)
		status_icon_nodes[el_id] = {"holder": holder, "stack_lbl": stack_lbl, "icon": tr}

	return {
		"root": root_n,
		"visual": visual_node,
		"hp_bar": hp_bar,
		"name_lbl": name_lbl,
		"status_row": status_row,
		"status_icon_nodes": status_icon_nodes,
	}


func _get_animal_short_tag(animal_id: String) -> String:
	match animal_id:
		"canal_monitor":
			return "เหี้ย!"
		"guard_goose":
			return "ห่าน"
		"temple_monkey":
			return "ลิง"
		"mosquito_swarm":
			return "ยุง"
		"cinema_bat":
			return "ค้างคาว"
		"runaway_buffalo":
			return "ควาย!"
	return "ซอย"


func _pick_enemy_for_stage(stage_num: int) -> Dictionary:
	var pool: Array[Dictionary] = ConfigManager.get_idle_enemies_for_stage(stage_num)
	if pool.is_empty():
		return {"id": "soi_dog", "name": "หมาซอยปากจัด", "group": "animal", "hp_mult": 1.0, "atk_mult": 0.9, "atk_interval": 2.2, "evade": 0.08, "sprite_path": "res://assets/enemies/soi_dog.webp"}
	return pool[randi() % pool.size()].duplicate(true)


const SWARM_LANE_Y_OFFSETS: Array[float] = [-14.0, 0.0, 14.0, 26.0]
const SWARM_DMG_X_OFFSETS: Array[float] = [-26.0, 18.0, -14.0, 28.0]
const PLAYER_MAX_ATTACK_TILT_DEG := 14.0


func _spawn_swarm_enemy_entity(enemy_data: Dictionary, is_boss: bool = false, is_rival: bool = false) -> bool:
	if _active_enemies.size() >= _max_active_enemies:
		return false
	var stage_num: int = SaveManager.get_current_stage()
	var diff_cfg: Dictionary = ConfigManager.get_stage_difficulty_multipliers(stage_num)
	var hp_curve: float = float(diff_cfg.get("hp_mult", 1.0))
	var atk_curve: float = float(diff_cfg.get("atk_mult", 1.0))
	var boss_hp_curve: float = float(diff_cfg.get("boss_hp_mult", 4.2))
	var slot_idx: int = _active_enemies.size()
	var enemy_attack_range: String = str(enemy_data.get("attack_range", "melee")).strip_edges().to_lower()
	var enemy_attack_anim: String = str(enemy_data.get("attack_anim", "street_combo")).strip_edges().to_lower()
	var stop_x: float = RIVAL_BOSS_STOP_X if (is_boss or is_rival) else (SWARM_STOP_BASE_X + float(slot_idx) * SWARM_SLOT_SPACING_X)
	if enemy_attack_range == "ranged":
		stop_x = clampf(PLAYER_BASE_X + 180.0 + float(slot_idx) * 20.0, PLAYER_BASE_X + 180.0, 420.0)
	else:
		stop_x = minf(stop_x, 420.0)
	# Patch M.1: Stagger swarm vertical depth (-14 / 0 / +14 / +26px) so 3-4 enemies NEVER stack HP bars!
	var depth_offset: float = 0.0 if (is_boss or is_rival) else SWARM_LANE_Y_OFFSETS[slot_idx % SWARM_LANE_Y_OFFSETS.size()]
	var lane_y: float = FRONT_LANE_Y - (6.0 if is_boss else 0.0) + depth_offset

	var max_hp: float = 100.0
	var atk_dmg: float = 14.0
	var atk_interval: float = 2.2
	var evade: float = float(enemy_data.get("evade", 0.08))
	var display_name: String = ""
	var overhead_tag: String = "Lv.%d" % stage_num
	var cash_rw: int = ConfigManager.compute_enemy_cash_reward(stage_num, _current_wave)
	var exp_rw: int = ConfigManager.compute_enemy_exp_reward(stage_num, _current_wave)

	if is_boss:
		max_hp = round(170.0 * hp_curve * maxf(boss_hp_curve, float(enemy_data.get("hp_mult", 3.2))))
		atk_dmg = round(26.0 * atk_curve * float(enemy_data.get("atk_mult", 1.5)) * 0.72)
		atk_interval = 1.9
		display_name = "BOSS Lv.%d %s" % [stage_num, str(enemy_data.get("name", "บอส"))]
		overhead_tag = "BOSS Lv.%d" % stage_num
	elif is_rival:
		var rs: Dictionary = enemy_data.get("computed_rival_stats", {}) as Dictionary
		max_hp = maxf(round(150.0 * hp_curve + float(rs.get("PWR", 10.0)) * 3.5), 110.0)
		atk_dmg = round(20.0 * atk_curve)
		atk_interval = 1.8
		evade = clampf(float(rs.get("AGI", 5.0)) * 0.003, 0.05, 0.25)
		display_name = str(enemy_data.get("nameplate", "คู่ปรับ Lv.%d" % stage_num))
		overhead_tag = "Lv.%d" % maxi(int(enemy_data.get("level", stage_num)), 1)
	else:
		max_hp = round(72.0 * hp_curve * float(enemy_data.get("hp_mult", 1.0)))
		atk_dmg = round(10.5 * atk_curve * float(enemy_data.get("atk_mult", 1.0)))
		atk_interval = maxf(float(enemy_data.get("atk_interval", 2.2)), 0.75)
		display_name = "%s Lv.%d" % [str(enemy_data.get("name", "กุ๊ยซอย")), stage_num]
		overhead_tag = "Lv.%d" % stage_num

	var built: Dictionary = _build_enemy_visual_node(enemy_data, is_boss, is_rival)
	var root_n: Node2D = built["root"] as Node2D
	var hp_bar: ProgressBar = built["hp_bar"] as ProgressBar
	var name_lbl: Label = built["name_lbl"] as Label
	root_n.position = Vector2(SWARM_SPAWN_X, lane_y)
	root_n.z_index = 2 + (slot_idx % 4)
	hp_bar.max_value = maxf(max_hp, 1.0)
	hp_bar.value = max_hp
	_sync_arcade_hp_highlight(hp_bar)
	name_lbl.text = overhead_tag
	if _enemies_root != null:
		_enemies_root.add_child(root_n)

	var ent: Dictionary = {
		"node": root_n,
		"visual": built["visual"] as Node2D,
		"hp_bar": hp_bar,
		"name_lbl": name_lbl,
		"status_row": built["status_row"] as HBoxContainer,
		"status_icon_nodes": built["status_icon_nodes"] as Dictionary,
		"statuses": {},
		"slot_idx": slot_idx,
		"name": display_name,
		"data": enemy_data,
		"is_boss": is_boss,
		"is_rival": is_rival,
		"attack_range": enemy_attack_range,
		"attack_anim": enemy_attack_anim,
		"hp": max_hp,
		"max_hp": max_hp,
		"x": SWARM_SPAWN_X,
		"stop_x": stop_x,
		"y": lane_y,
		"speed": 260.0 if bool(enemy_data.get("fast", false)) else (175.0 if is_boss else 220.0),
		"atk_dmg": maxf(atk_dmg, 2.0),
		"enemy_def": round(10.0 * float(stage_num)) if (is_boss or is_rival) else round(4.0 * float(stage_num)),
		"atk_interval": atk_interval,
		"atk_accum": randf_range(0.0, 0.4),
		"evade": evade,
		"cash_reward": cash_rw,
		"exp_reward": exp_rw,
		"stun_sec": 0.0,
		"bleed_sec": 0.0,
		"bleed_dps": 0.0,
		"dying": false,
		"bob_phase": randf() * TAU,
	}
	_active_enemies.append(ent)
	_sync_primary_enemy_vars()
	return true


func _sync_primary_enemy_vars() -> void:
	var target: Dictionary = _get_front_enemy()
	if target.is_empty():
		_enemy_hp = 0.0
		_enemy_swarm_count = 0
		return
	_enemy_name = str(target.get("name", ""))
	_enemy_hp = float(target.get("hp", 0.0))
	_enemy_max_hp = float(target.get("max_hp", 1.0))
	_enemy_evade = float(target.get("evade", 0.08))
	_enemy_cash_reward = int(target.get("cash_reward", 25))
	_enemy_exp_reward = int(target.get("exp_reward", 18))
	_enemy_swarm_count = _active_enemies.size()


func _get_front_enemy() -> Dictionary:
	for ent in _active_enemies:
		if not bool(ent.get("dying", false)) and float(ent.get("hp", 0.0)) > 0.0:
			return ent
	return {}


func _recompute_enemy_stop_positions() -> void:
	var melee_slot: int = 0
	var ranged_slot: int = 0
	for ent in _active_enemies:
		if bool(ent.get("dying", false)):
			continue
		var arng: String = str(ent.get("attack_range", "melee")).strip_edges().to_lower()
		if arng == "ranged":
			ent["stop_x"] = clampf(PLAYER_BASE_X + 180.0 + float(ranged_slot) * 20.0, PLAYER_BASE_X + 180.0, 420.0)
			ranged_slot += 1
		elif bool(ent.get("is_boss", false)) or bool(ent.get("is_rival", false)):
			ent["stop_x"] = RIVAL_BOSS_STOP_X
		else:
			ent["stop_x"] = minf(SWARM_STOP_BASE_X + float(melee_slot) * SWARM_SLOT_SPACING_X, 420.0)
			melee_slot += 1


func get_rare_weapon_combo_step() -> int:
	return _rare_combo_step


func get_last_choreography_tag() -> String:
	return _last_choreography_tag


func _get_equipped_weapon_dict() -> Dictionary:
	var eq: Dictionary = SaveManager.state.get("equipment", {}) as Dictionary
	var w_var: Variant = eq.get("weapon", {})
	if w_var is Dictionary and not (w_var as Dictionary).is_empty():
		return w_var as Dictionary
	return {}


func _play_player_lunge() -> void:
	_play_choreographed_attack(_get_front_enemy(), false)


func _play_choreographed_attack(target: Dictionary, is_crit: bool = false) -> Dictionary:
	var result: Dictionary = {"air_pop": false, "combo_aoe": false, "combo_tag": "", "combo_mult": 1.0}
	if player_avatar == null or not is_instance_valid(player_avatar) or _is_knocked_out:
		return result
	if _player_lunge_tween != null and _player_lunge_tween.is_valid():
		_player_lunge_tween.kill()
	player_avatar.position = _player_base_pos
	player_avatar.scale = _player_base_scale
	player_avatar.rotation_degrees = 0.0

	var vfx: Node = get_node_or_null("/root/VfxManager")
	var tx: float = float(target.get("x", 240.0)) if not target.is_empty() else 240.0
	var ty: float = float(target.get("y", FRONT_LANE_Y)) if not target.is_empty() else FRONT_LANE_Y
	var contact_pos := Vector2(tx - 16.0, ty - 24.0)
	var hand_pos := _player_base_pos + Vector2(28.0, -24.0)
	var foot_pos := _player_base_pos + Vector2(-4.0, 48.0)

	var weapon: Dictionary = _get_equipped_weapon_dict()
	var wid: String = str(weapon.get("item_id", weapon.get("id", "")))
	var rar: String = str(weapon.get("rarity", "C")).to_upper()
	var weapon_icon: String = str(weapon.get("icon_path", ""))
	var weapon_range: String = str(weapon.get("attack_range", "")).strip_edges().to_lower()
	if weapon_range != "ranged" and weapon_range != "melee":
		weapon_range = ConfigManager.get_weapon_attack_range(wid) if not wid.is_empty() else "melee"
	_last_player_attack_range = weapon_range
	var is_rare_weapon: bool = rar in ["S", "LEGEND", "MYTHIC"]
	var is_ranged_weapon: bool = (weapon_range == "ranged")
	var is_ranged_rare: bool = is_ranged_weapon and (wid in ["wp_gold_sandal", "wp_gold_guitar", "wp_boss_shotgun"])

	var step: int = 0
	if is_rare_weapon:
		step = _rare_combo_step % 3
		_rare_combo_step = (_rare_combo_step + 1) % 3
	else:
		_rare_combo_step = 0

	var slash_col: Color = Color("#fde047") if is_crit else Color("#f8fafc")
	if rar == "MYTHIC":
		slash_col = Color("#f43f5e")
	elif rar == "LEGEND":
		slash_col = Color("#facc15")
	elif rar == "S":
		slash_col = Color("#38bdf8")

	if player_avatar.has_method("play_raise_weapon"):
		player_avatar.call("play_raise_weapon")

	if vfx != null and vfx.has_method("spawn_dust_puff") and _enemies_root != null:
		vfx.call("spawn_dust_puff", _enemies_root, foot_pos, 7)

	_player_lunge_tween = create_tween()

	if is_rare_weapon and is_ranged_rare:
		# === RANGED / THROW / SOUNDWAVE RARE WEAPONS: 3 UNIQUE COMBO MOVES ===
		match step:
			0:
				# Hit 1: Straight power shot / throw with glowing tail
				_last_choreography_tag = "%s_hit1_linear" % wid
				_player_lunge_tween.tween_property(player_avatar, "scale", Vector2(_player_base_scale.x * 0.88, _player_base_scale.y * 1.12), 0.05)
				_player_lunge_tween.parallel().tween_property(player_avatar, "position:x", _player_base_pos.x - 10.0, 0.05)
				_player_lunge_tween.tween_property(player_avatar, "position:x", _player_base_pos.x + 18.0, 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				_player_lunge_tween.parallel().tween_property(player_avatar, "scale", Vector2(_player_base_scale.x * 1.10, _player_base_scale.y * 0.92), 0.06)
				_player_lunge_tween.tween_property(player_avatar, "position", _player_base_pos, 0.12)
				_player_lunge_tween.parallel().tween_property(player_avatar, "scale", _player_base_scale, 0.12)
				if vfx != null and _enemies_root != null:
					if vfx.has_method("spawn_ranged_projectile"):
						vfx.call("spawn_ranged_projectile", _enemies_root, hand_pos, contact_pos, {
							"icon_path": weapon_icon,
							"color": slash_col,
							"duration": 0.20,
							"arc_height": 22.0 if wid == "wp_gold_sandal" else 0.0,
							"spin_rad": 14.0 if wid == "wp_gold_sandal" else 2.0,
							"is_crit": is_crit,
						})
					elif vfx.has_method("spawn_projectile_trail"):
						vfx.call("spawn_projectile_trail", _enemies_root, hand_pos, contact_pos, slash_col, "linear", 0.18)
			1:
				# Hit 2: Boomerang 2-target arc (sandal) / Golden Soundwave Chord (guitar) / Wide Buckshot Blast (shotgun)
				_last_choreography_tag = "%s_hit2_special" % wid
				result["combo_aoe"] = true
				result["combo_mult"] = 1.18
				_player_lunge_tween.tween_property(player_avatar, "rotation_degrees", -12.0, 0.05)
				_player_lunge_tween.tween_property(player_avatar, "rotation_degrees", 14.0, 0.08)
				_player_lunge_tween.parallel().tween_property(player_avatar, "position:x", _player_base_pos.x + 16.0, 0.08)
				_player_lunge_tween.tween_property(player_avatar, "rotation_degrees", 0.0, 0.12)
				_player_lunge_tween.parallel().tween_property(player_avatar, "position", _player_base_pos, 0.12)
				if vfx != null and vfx.has_method("spawn_projectile_trail") and _enemies_root != null:
					if wid == "wp_gold_sandal":
						result["combo_tag"] = " [ช้างดาวบูมเมอแรง!]"
						vfx.call("spawn_projectile_trail", _enemies_root, hand_pos, contact_pos, Color("#facc15"), "boomerang", 0.32)
					elif wid == "wp_gold_guitar":
						result["combo_tag"] = " [คอร์ดคลื่นเสียงทอง!]"
						vfx.call("spawn_projectile_trail", _enemies_root, hand_pos, contact_pos, Color("#fde047"), "soundwave", 0.28)
					else:
						result["combo_tag"] = " [ลูกซองสาดกระสุน!]"
						vfx.call("spawn_projectile_trail", _enemies_root, hand_pos, contact_pos, Color("#fb923c"), "linear", 0.14)
						if vfx.has_method("spawn_slash_arc"):
							vfx.call("spawn_slash_arc", _enemies_root, contact_pos, Color("#f97316"), 64.0, -50.0, 50.0, 14.0, 0.20)
			_:
				# Hit 3: Signature Weapon Finisher (Cyclone Sandal / Rockstar Lightning Solo / Full-Lane Shotgun Beam!)
				_last_choreography_tag = "%s_hit3_finisher" % wid
				result["combo_aoe"] = true
				result["combo_mult"] = 1.38
				_trigger_screen_shake(7.5, 0.20)
				if vfx != null and vfx.has_method("trigger_hitstop"):
					vfx.call("trigger_hitstop", 0.04)
				_player_lunge_tween.tween_property(player_avatar, "position", _player_base_pos + Vector2(26.0, -30.0), 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				_player_lunge_tween.parallel().tween_property(player_avatar, "rotation_degrees", clampf(-14.0 if wid == "wp_gold_guitar" else 12.0, -PLAYER_MAX_ATTACK_TILT_DEG, PLAYER_MAX_ATTACK_TILT_DEG), 0.10)
				_player_lunge_tween.tween_property(player_avatar, "position", _player_base_pos, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				_player_lunge_tween.parallel().tween_property(player_avatar, "rotation_degrees", 0.0, 0.16)
				if vfx != null and vfx.has_method("spawn_projectile_trail") and _enemies_root != null:
					if wid == "wp_gold_sandal":
						result["combo_tag"] = " [พายุไซโคลนช้างดาว!]"
						vfx.call("spawn_projectile_trail", _enemies_root, hand_pos, contact_pos, Color("#facc15"), "cyclone", 0.34)
					elif wid == "wp_gold_guitar":
						result["combo_tag"] = " [โซโล่ฟ้าผ่าสีทอง!]"
						vfx.call("spawn_projectile_trail", _enemies_root, hand_pos, contact_pos, Color("#fde047"), "lightning", 0.30)
					else:
						result["combo_tag"] = " [ลูกซองทะลวงฝูง!]"
						vfx.call("spawn_projectile_trail", _enemies_root, hand_pos, contact_pos, Color("#f43f5e"), "shotgun_beam", 0.26)
						if vfx.has_method("play_screen_flash"):
							vfx.call("play_screen_flash", Color("#fb923c"), 0.24, 0.14)
	elif is_rare_weapon:
		# === MELEE RARE WEAPONS (Bat / Katana / Lek Lai Knuckles): 3 UNIQUE COMBO MOVES ===
		match step:
			0:
				# Hit 1: Fast diagonal dash slash (upright ±12° tilt)
				_last_choreography_tag = "%s_hit1_diagonal" % wid
				_player_lunge_tween.tween_property(player_avatar, "scale", Vector2(_player_base_scale.x * 0.86, _player_base_scale.y * 1.14), 0.05)
				_player_lunge_tween.parallel().tween_property(player_avatar, "position:x", _player_base_pos.x - 10.0, 0.05)
				_player_lunge_tween.parallel().tween_property(player_avatar, "rotation_degrees", -10.0, 0.05)
				_player_lunge_tween.tween_property(player_avatar, "position:x", minf(tx - 44.0, _player_base_pos.x + 175.0), 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				_player_lunge_tween.parallel().tween_property(player_avatar, "scale", Vector2(_player_base_scale.x * 1.12, _player_base_scale.y * 0.90), 0.07)
				_player_lunge_tween.parallel().tween_property(player_avatar, "rotation_degrees", 12.0, 0.07)
				_player_lunge_tween.tween_property(player_avatar, "position", _player_base_pos, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				_player_lunge_tween.parallel().tween_property(player_avatar, "scale", _player_base_scale, 0.14)
				_player_lunge_tween.parallel().tween_property(player_avatar, "rotation_degrees", 0.0, 0.14)
				if vfx != null and vfx.has_method("spawn_slash_arc") and _enemies_root != null:
					vfx.call("spawn_slash_arc", _enemies_root, contact_pos, slash_col, 58.0, -72.0, 58.0, 13.0, 0.22)
			1:
				# Hit 2: Rising Uppercut -> Enemy Air Pop! (Patch M.1: upright dynamic tilt clamped to ±14° max!)
				_last_choreography_tag = "%s_hit2_uppercut_airpop" % wid
				result["air_pop"] = true
				result["combo_mult"] = 1.15
				result["combo_tag"] = " [เสยลอยฟ้า!]"
				_player_lunge_tween.tween_property(player_avatar, "rotation_degrees", -12.0, 0.05)
				_player_lunge_tween.tween_property(player_avatar, "position", Vector2(minf(tx - 38.0, _player_base_pos.x + 175.0), _player_base_pos.y - 34.0), 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				_player_lunge_tween.parallel().tween_property(player_avatar, "rotation_degrees", PLAYER_MAX_ATTACK_TILT_DEG, 0.10)
				_player_lunge_tween.tween_property(player_avatar, "position", _player_base_pos, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				_player_lunge_tween.parallel().tween_property(player_avatar, "rotation_degrees", 0.0, 0.14)
				_player_lunge_tween.tween_callback(func() -> void:
					if is_instance_valid(player_avatar):
						player_avatar.rotation_degrees = 0.0
				)
				if vfx != null and vfx.has_method("spawn_slash_arc") and _enemies_root != null:
					vfx.call("spawn_slash_arc", _enemies_root, contact_pos + Vector2(0.0, -14.0), Color("#38bdf8"), 64.0, -135.0, -15.0, 14.0, 0.24)
			_:
				# Hit 3: Finisher! Afterimage Rapid Barrage (Lek Lai) OR Leap Ground Slam Shockwave (Bat / Katana)
				_last_choreography_tag = "%s_hit3_finisher" % wid
				result["combo_aoe"] = true
				result["combo_mult"] = 1.38
				_trigger_screen_shake(8.0, 0.22)
				if vfx != null and vfx.has_method("trigger_hitstop"):
					vfx.call("trigger_hitstop", 0.04)
				if wid == "wp_lek_lai_knuckles":
					result["combo_tag"] = " [เงาหมัดเหล็กไหล!]"
					var dash_x: float = minf(tx - 34.0, _player_base_pos.x + 175.0)
					if vfx != null and vfx.has_method("spawn_afterimage") and _enemies_root != null:
						for gi in range(4):
							var gp := Vector2(lerpf(_player_base_pos.x, dash_x, float(gi) / 3.0), _player_base_pos.y)
							vfx.call("spawn_afterimage", _enemies_root, gp, Color("#38bdf8") if gi % 2 == 0 else Color("#facc15"), 0.26)
					_player_lunge_tween.tween_property(player_avatar, "position:x", dash_x, 0.07)
					_player_lunge_tween.tween_property(player_avatar, "position:x", _player_base_pos.x, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				else:
					result["combo_tag"] = " [กระโดดทุบสะเทือนซอย!]"
					var slam_x: float = minf(tx - 36.0, _player_base_pos.x + 175.0)
					_player_lunge_tween.tween_property(player_avatar, "position", Vector2(lerpf(_player_base_pos.x, slam_x, 0.5), _player_base_pos.y - 58.0), 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
					_player_lunge_tween.tween_property(player_avatar, "position", Vector2(slam_x, _player_base_pos.y + 4.0), 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
					_player_lunge_tween.tween_property(player_avatar, "position", _player_base_pos, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				if vfx != null and _enemies_root != null:
					if vfx.has_method("spawn_shockwave_ring"):
						vfx.call("spawn_shockwave_ring", _enemies_root, Vector2(tx, FRONT_LANE_Y + 12.0), slash_col, 130.0)
					if vfx.has_method("spawn_dust_puff"):
						vfx.call("spawn_dust_puff", _enemies_root, Vector2(tx, FRONT_LANE_Y + 26.0), 14)
	elif is_ranged_weapon:
		# === STANDARD RANGED WEAPON (e.g. wp_glass_bottle): Safe-distance throw/shoot + spinning Projectile VFX ===
		_last_choreography_tag = "%s_ranged_throw" % (wid if not wid.is_empty() else "ranged")
		_player_lunge_tween.tween_property(player_avatar, "scale", Vector2(_player_base_scale.x * 0.88, _player_base_scale.y * 1.12), 0.05)
		_player_lunge_tween.parallel().tween_property(player_avatar, "position:x", _player_base_pos.x - 8.0, 0.05)
		_player_lunge_tween.tween_property(player_avatar, "position:x", _player_base_pos.x + 14.0, 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_player_lunge_tween.parallel().tween_property(player_avatar, "scale", Vector2(_player_base_scale.x * 1.08, _player_base_scale.y * 0.94), 0.06)
		_player_lunge_tween.tween_property(player_avatar, "position", _player_base_pos, 0.12)
		_player_lunge_tween.parallel().tween_property(player_avatar, "scale", _player_base_scale, 0.12)
		if vfx != null and vfx.has_method("spawn_ranged_projectile") and _enemies_root != null:
			vfx.call("spawn_ranged_projectile", _enemies_root, hand_pos, contact_pos, {
				"icon_path": weapon_icon,
				"shape": "circle",
				"color": Color("#4ade80") if wid == "wp_glass_bottle" else slash_col,
				"duration": 0.22,
				"arc_height": 32.0,
				"spin_rad": 14.0,
				"is_crit": is_crit,
			})
	else:
		# === WEIGHTY STANDARD ATTACK: Anticipation Squash -> Dash Lunge + Slash Trail -> Hitstop ===
		_last_choreography_tag = "standard_heavy_lunge"
		_player_lunge_tween.tween_property(player_avatar, "scale", Vector2(_player_base_scale.x * 0.86, _player_base_scale.y * 1.14), 0.055)
		_player_lunge_tween.parallel().tween_property(player_avatar, "position:x", _player_base_pos.x - 10.0, 0.055)
		_player_lunge_tween.tween_property(player_avatar, "position:x", minf(tx - 48.0, _player_base_pos.x + 175.0), 0.065).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_player_lunge_tween.parallel().tween_property(player_avatar, "scale", Vector2(_player_base_scale.x * 1.10, _player_base_scale.y * 0.90), 0.065)
		_player_lunge_tween.tween_property(player_avatar, "position", _player_base_pos, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_player_lunge_tween.parallel().tween_property(player_avatar, "scale", _player_base_scale, 0.14)
		if vfx != null and vfx.has_method("spawn_slash_arc") and _enemies_root != null:
			vfx.call("spawn_slash_arc", _enemies_root, contact_pos, slash_col, 48.0, -58.0, 52.0, 10.0, 0.19)
		if vfx != null and vfx.has_method("trigger_hitstop"):
			vfx.call("trigger_hitstop", 0.04)

	return result


func _play_skill_camera_zoom(zoom_peak: float = 1.07) -> void:
	if _street_world_node == null or not is_instance_valid(_street_world_node):
		return
	if _camera_zoom_tween != null and _camera_zoom_tween.is_valid():
		_camera_zoom_tween.kill()
	var pivot := Vector2(258.0, 240.0)
	_camera_zoom_tween = create_tween()
	_camera_zoom_tween.tween_method(func(z: float) -> void:
		if is_instance_valid(_street_world_node):
			_street_world_node.scale = Vector2(z, z)
			_street_world_node.position = pivot * (1.0 - z)
	, 1.0, zoom_peak, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_camera_zoom_tween.tween_interval(0.14)
	_camera_zoom_tween.tween_method(func(z: float) -> void:
		if is_instance_valid(_street_world_node):
			_street_world_node.scale = Vector2(z, z)
			_street_world_node.position = pivot * (1.0 - z)
	, zoom_peak, 1.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _trigger_screen_shake(strength: float = 5.0, duration: float = 0.14) -> void:
	_shake_strength = maxf(_shake_strength, strength)
	_shake_timer = maxf(_shake_timer, duration)


func _play_enemy_entity_hit_feedback(ent: Dictionary, is_heavy: bool = false, air_pop: bool = false) -> void:
	var visual: Node2D = ent.get("visual", null) as Node2D
	if visual == null or not is_instance_valid(visual):
		return
	var kb: float = 28.0 if is_heavy else 14.0
	ent["x"] = minf(float(ent.get("x", SWARM_STOP_BASE_X)) + kb, 470.0)
	visual.modulate = Color(2.4, 0.8, 0.8, 1.0) if is_heavy else Color(2.0, 2.0, 2.0, 1.0)
	var base_sc: Vector2 = visual.get_meta("base_scale", visual.scale)
	visual.set_meta("base_scale", base_sc)
	var tw: Tween = create_tween()
	tw.tween_property(visual, "scale", Vector2(base_sc.x * 1.22, base_sc.y * 0.78), 0.05)
	tw.parallel().tween_property(visual, "modulate", Color.WHITE, 0.14)
	if air_pop:
		tw.parallel().tween_property(visual, "position:y", -42.0, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(visual, "position:y", 0.0, 0.16).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(visual, "scale", base_sc, 0.12)
	else:
		tw.tween_property(visual, "scale", base_sc, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var vfx: Node = get_node_or_null("/root/VfxManager")
	if vfx != null and vfx.has_method("spawn_dust_puff") and _enemies_root != null:
		vfx.call("spawn_dust_puff", _enemies_root, Vector2(float(ent.get("x", 240.0)), float(ent.get("y", FRONT_LANE_Y)) + 26.0), 8 if is_heavy else 5)


func _spawn_death_flyoff_and_orbs(ent: Dictionary) -> void:
	var node: Node2D = ent.get("node", null) as Node2D
	var death_pos: Vector2 = node.position if (node != null and is_instance_valid(node)) else Vector2(240.0, FRONT_LANE_Y)
	if node != null and is_instance_valid(node):
		var tw: Tween = create_tween()
		tw.tween_property(node, "position", death_pos + Vector2(220.0, -56.0), 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(node, "rotation_degrees", 420.0, 0.42)
		tw.parallel().tween_property(node, "modulate:a", 0.0, 0.42)
		tw.tween_callback(node.queue_free)

	# Cash coins & EXP orbs popping toward player
	for i in range(2):
		var is_coin: bool = (i == 0)
		var orb := Label.new()
		orb.text = "$" if is_coin else "EXP"
		orb.position = death_pos + Vector2(randf_range(-10.0, 10.0), -28.0)
		orb.add_theme_font_size_override("font_size", 13 if is_coin else 10)
		orb.add_theme_color_override("font_color", Color("#fde047") if is_coin else Color("#38bdf8"))
		orb.add_theme_color_override("font_outline_color", Color("#111827"))
		orb.add_theme_constant_override("outline_size", 3)
		floating_text_layer.add_child(orb)
		var tw_o: Tween = create_tween()
		tw_o.tween_property(orb, "position", _player_base_pos + Vector2(0.0, -34.0), 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw_o.parallel().tween_property(orb, "modulate:a", 0.0, 0.58)
		tw_o.tween_callback(orb.queue_free)


func _spawn_wave(wave_num: int) -> void:
	_wave_generation += 1
	_current_wave = clampi(wave_num, 1, 10)
	SaveManager.set_current_wave(_current_wave)
	_clear_active_enemies()
	var stage_num: int = SaveManager.get_current_stage()
	_enemy_stun_sec = 0.0
	_bleed_dot_sec = 0.0
	_bleed_dps = 0.0
	_enemy_atk_accum = 0.0
	_boss_summoned_helpers = false
	_wave_spawned_count = 0
	_wave_killed_count = 0
	_swarm_spawn_timer = _swarm_spawn_interval

	_refresh_player_max_hp(_current_wave == 1 or _current_wave >= 9)
	if _current_wave == 1 or _current_wave >= 9:
		_cheat_death_used_this_match = false

	var keep_wave9_actions: bool = (_current_wave == 10 and _wave9_defeated)
	if not keep_wave9_actions:
		_wave9_defeated = false
	_btn_reroll_rival.visible = false
	_btn_steal_rival.visible = keep_wave9_actions
	_btn_bid_rival.visible = keep_wave9_actions
	_btn_wave9_share_fb.visible = keep_wave9_actions
	_btn_wave9_share_tg.visible = keep_wave9_actions
	# Patch M.1.1: Avoid duplicate [ท้าชนบอส] buttons in Farm Mode — use single golden stage-top button!
	_btn_retry_boss.visible = false

	var is_boss_wave: bool = false
	if _current_wave <= 8:
		var sw_cfg: Dictionary = ConfigManager.get_swarm_config()
		var qmin: int = maxi(int(sw_cfg.get("quota_min", 3)), 1)
		var qmax: int = maxi(int(sw_cfg.get("quota_max", 5)), qmin)
		_wave_quota = randi_range(qmin, qmax)
		_combat_header_lbl.text = "Stage %d-%d  (กำจัด %d/%d)" % [stage_num, _current_wave, _wave_killed_count, _wave_quota]
		_combat_boss_timer_lbl.text = "ฝูง 1/%d" % _max_active_enemies
		var first_e: Dictionary = _pick_enemy_for_stage(stage_num)
		_spawn_swarm_enemy_entity(first_e, false, false)
		_wave_spawned_count = 1
	elif _current_wave == 9:
		_wave_quota = 1
		_wave9_rival_data = SaveManager.pick_wave9_rival_snapshot(-1, _wave9_is_boss_retry)
		_spawn_swarm_enemy_entity(_wave9_rival_data, false, true)
		_wave_spawned_count = 1
		_combat_header_lbl.text = "Stage %d-9 — คู่ปรับขวางซอย!" % stage_num
		_combat_boss_timer_lbl.text = "RIVAL"
		_btn_reroll_rival.visible = true
	else:
		is_boss_wave = true
		_wave_quota = 1
		var bosses: Array[Dictionary] = ConfigManager.get_stage_bosses()
		var b: Dictionary = bosses[(stage_num - 1) % bosses.size()].duplicate(true) if not bosses.is_empty() else {"id": "boss_market_matron", "name": "เจ๊ใหญ่คุมตลาดสด", "timer_sec": 30, "hp_mult": 4.2, "atk_mult": 1.6}
		_spawn_swarm_enemy_entity(b, true, false)
		_wave_spawned_count = 1
		_boss_timer_sec = float(b.get("timer_sec", 30.0))
		_combat_header_lbl.text = "Stage %d-10 BOSS!" % stage_num
		_combat_boss_timer_lbl.text = "%.1fs" % _boss_timer_sec

	if is_boss_wave:
		_play_bgm("bgm_boss")
	else:
		_play_bgm("bgm_soi")
	_sync_sidekick_visual()

	# Patch D: Wave-start passives (wave_start_stun & wave_entry_ram)
	var passives: Dictionary = SaveManager.get_equipped_passives()
	var start_stun: float = float(passives.get("wave_start_stun", 0.0))
	if start_stun > 0.0:
		_enemy_stun_sec = maxf(_enemy_stun_sec, start_stun)
		_spawn_floating_text("คำรามสตั๊น %.1fs!" % start_stun, Vector2(180.0, 178.0), COLOR_GOLD_BRIGHT)

	var ram_mult: float = float(passives.get("wave_entry_ram", 0.0))
	if ram_mult > 0.0:
		var pwr: int = maxi(int(SaveManager.computed_stats.get("PWR", 1)), 1)
		var ram_dmg: float = (18.0 + float(pwr) * 3.0) * ram_mult
		_spawn_floating_text("รถจี๊ปพุ่งชน! -%.0f" % ram_dmg, Vector2(210.0, 198.0), COLOR_GOLD_BRIGHT)
		_apply_aoe_damage(ram_dmg, "รถจี๊ปทหารพุ่งชนเปิดเวฟ! -%.0f" % ram_dmg, true)

	_refresh_combat_ui()


func _is_steal_popup_blocking_combat() -> bool:
	if _steal_timing_modal != null and is_instance_valid(_steal_timing_modal) and _steal_timing_modal.visible:
		return true
	if _ftue_equip_overlay != null and is_instance_valid(_ftue_equip_overlay) and _ftue_equip_overlay.visible:
		return true
	var vfx: Node = get_node_or_null("/root/VfxManager")
	if vfx != null and vfx.has_method("is_steal_popup_open") and bool(vfx.call("is_steal_popup_open")):
		return true
	return false


func _tick_patch_c_idle_combat(delta: float) -> void:
	if _combat_card == null:
		return

	# Pause active battle ticks while Pickpocket Timing / Steal Reward popup is open so waves never glitch or KO mid-steal!
	if _is_steal_popup_blocking_combat():
		return

	# Update brief screen shake
	if _street_world_node != null:
		if _shake_timer > 0.0:
			_shake_timer = maxf(_shake_timer - delta, 0.0)
			_street_world_node.position = Vector2(randf_range(-_shake_strength, _shake_strength), randf_range(-_shake_strength * 0.6, _shake_strength * 0.6))
			if _shake_timer <= 0.0:
				_shake_strength = 0.0
				_street_world_node.position = Vector2.ZERO
		else:
			_street_world_node.position = Vector2.ZERO

	if _wave9_reroll_cd > 0.0:
		_wave9_reroll_cd = maxf(_wave9_reroll_cd - delta, 0.0)
		if _btn_reroll_rival != null:
			_btn_reroll_rival.disabled = _wave9_reroll_cd > 0.0
			_btn_reroll_rival.text = ("เปลี่ยน (%.0fs)" % _wave9_reroll_cd) if _wave9_reroll_cd > 0.0 else "เปลี่ยนคู่ปรับ"

	if _combat_log_lock_timer > 0.0:
		_combat_log_lock_timer = maxf(_combat_log_lock_timer - delta, 0.0)

	# Knockout & 3-second respawn countdown
	if _is_knocked_out:
		_knockout_timer -= delta
		if player_avatar != null:
			player_avatar.rotation_degrees = sin(_knockout_timer * 10.0) * 10.0 - 65.0
		if _ko_overlay != null and _ko_label != null:
			_ko_overlay.visible = true
			_ko_label.text = "น็อกแล้ว! โดนหามส่งคลินิกซอย... เกิดใหม่ใน %d วิ" % maxi(int(ceilf(_knockout_timer)), 1)
		if _knockout_timer <= 0.0:
			_complete_respawn()
		return

	# Patch M.1: Guarantee player stays upright (±14° max tilt) during all attacks & combat
	if player_avatar != null and is_instance_valid(player_avatar):
		player_avatar.rotation_degrees = clampf(player_avatar.rotation_degrees, -PLAYER_MAX_ATTACK_TILT_DEG, PLAYER_MAX_ATTACK_TILT_DEG)

	if _enemy_stun_sec > 0.0:
		_enemy_stun_sec = maxf(_enemy_stun_sec - delta, 0.0)
	if _true_hit_sec > 0.0:
		_true_hit_sec = maxf(_true_hit_sec - delta, 0.0)
	if _summon_boys_sec > 0.0:
		_summon_boys_sec = maxf(_summon_boys_sec - delta, 0.0)

	# Prune any dying/0-HP ghost entries before checking wave progression
	var cleaned_enemies: Array[Dictionary] = []
	for ent_c in _active_enemies:
		if not bool(ent_c.get("dying", false)) and float(ent_c.get("hp", 0.0)) > 0.0:
			cleaned_enemies.append(ent_c)
	if cleaned_enemies.size() != _active_enemies.size():
		_active_enemies = cleaned_enemies
		_recompute_enemy_stop_positions()

	# Bulletproof Wave Progression Watchdog: guarantees Waves 1-8, 9, and 10 NEVER stall!
	if _current_wave <= 8:
		if _wave_killed_count >= _wave_quota:
			_heal_player_wave_clear()
			var next_w_wd: int = _current_wave + 1
			if _boss_farm_mode and next_w_wd >= 9:
				next_w_wd = 1
			_spawn_wave(next_w_wd)
			return
		elif _active_enemies.is_empty():
			if _wave_spawned_count >= _wave_quota:
				_wave_spawned_count = mini(_wave_killed_count, maxi(_wave_quota - 1, 0))
			_swarm_spawn_timer = _swarm_spawn_interval
			var nxt_wd: Dictionary = _pick_enemy_for_stage(SaveManager.get_current_stage())
			if _spawn_swarm_enemy_entity(nxt_wd, false, false):
				_wave_spawned_count += 1
				_refresh_combat_ui()
	elif _current_wave == 9 and _active_enemies.is_empty():
		if _wave9_defeated:
			_spawn_wave(10)
		else:
			_spawn_wave(9)
		return
	elif _current_wave == 10 and _active_enemies.is_empty():
		_spawn_wave(10)
		return

	# Continuous swarm spawning on Waves 1–8 (every 3.5s, cap 4 active on screen)
	if _current_wave <= 8 and _wave_spawned_count < _wave_quota and _active_enemies.size() < _max_active_enemies:
		_swarm_spawn_timer -= delta
		if _swarm_spawn_timer <= 0.0:
			_swarm_spawn_timer = _swarm_spawn_interval
			var nxt: Dictionary = _pick_enemy_for_stage(SaveManager.get_current_stage())
			if _spawn_swarm_enemy_entity(nxt, false, false):
				_wave_spawned_count += 1
				_refresh_combat_ui()

	# Move enemies toward melee range & process independent enemy attacks + elemental statuses (snapshot-safe iteration)
	var enemy_snapshot: Array = _active_enemies.duplicate()
	for ent_var in enemy_snapshot:
		if not (ent_var is Dictionary):
			continue
		var ent: Dictionary = ent_var as Dictionary
		if bool(ent.get("dying", false)) or not _active_enemies.has(ent):
			continue

		# Patch I: Tick per-enemy elemental statuses (Poison, Fire/Burn, Ice/Freeze, Shock/Stun, Hex)
		_tick_enemy_elemental_statuses(ent, delta)
		if bool(ent.get("dying", false)) or not _active_enemies.has(ent):
			continue

		var st_map: Dictionary = ent.get("statuses", {}) as Dictionary
		var is_frozen: bool = float((st_map.get("ice", {}) as Dictionary).get("freeze_sec", 0.0)) > 0.0
		var is_stunned: bool = float((st_map.get("shock", {}) as Dictionary).get("stun_sec", 0.0)) > 0.0
		var chill_slow: float = float((st_map.get("ice", {}) as Dictionary).get("slow_pct", 0.0)) if float((st_map.get("ice", {}) as Dictionary).get("sec", 0.0)) > 0.0 else 0.0
		var spd_mult: float = 0.0 if (is_frozen or is_stunned) else clampf(1.0 - chill_slow, 0.25, 1.0)

		var ex: float = float(ent.get("x", SWARM_SPAWN_X))
		var stop_x: float = float(ent.get("stop_x", SWARM_STOP_BASE_X))
		var node: Node2D = ent.get("node", null) as Node2D
		if ex > stop_x and spd_mult > 0.0:
			ex = maxf(ex - float(ent.get("speed", 160.0)) * spd_mult * delta, stop_x)
			ent["x"] = ex
		var bob_phase: float = float(ent.get("bob_phase", 0.0)) + delta * (0.0 if is_frozen else (16.0 if is_stunned else 9.0 * spd_mult))
		ent["bob_phase"] = bob_phase
		if node != null and is_instance_valid(node):
			var stun_wobble: float = sin(bob_phase * 2.5) * 3.0 if is_stunned else 0.0
			node.position = Vector2(ex + stun_wobble, float(ent.get("y", FRONT_LANE_Y)) + (0.0 if is_frozen else absf(sin(bob_phase)) * -6.0))

		# Bleed DoT tick
		var b_sec: float = float(ent.get("bleed_sec", 0.0))
		if b_sec > 0.0:
			ent["bleed_sec"] = maxf(b_sec - delta, 0.0)
			_apply_damage_to_entity(ent, float(ent.get("bleed_dps", 0.0)) * delta, "เลือดไหล...", false, false)
			if bool(ent.get("dying", false)) or not _active_enemies.has(ent):
				continue

		# Melee attack when stopped in range (slowed by Ice Chill, halted by Freeze or Shock Stun)
		if ex <= stop_x + 4.0 and _enemy_stun_sec <= 0.0 and not is_frozen and not is_stunned:
			var acc: float = float(ent.get("atk_accum", 0.0)) + delta * spd_mult
			var intv: float = maxf(float(ent.get("atk_interval", 2.2)), 0.75)
			if acc >= intv:
				ent["atk_accum"] = 0.0
				_enemy_perform_attack(ent)
				if _is_knocked_out:
					return
				if bool(ent.get("dying", false)) or not _active_enemies.has(ent):
					continue
			else:
				ent["atk_accum"] = acc

	# Boss timer
	if _current_wave == 10 and not _get_front_enemy().is_empty():
		_boss_timer_sec -= delta
		_combat_boss_timer_lbl.text = "%.1fs" % maxf(_boss_timer_sec, 0.0)
		if _boss_timer_sec <= 0.0:
			enter_boss_farm_mode("หมดเวลาบอส! เข้าโหมด ฟาร์มซอยหาทุน (เวฟ 1–8) กด [ท้าชนบอส] เมื่อพร้อม")
			return

	# Player auto-attack speed: Patch L hard cap at 3.5 attacks/sec (excess AGI converts to Evade %)
	var passives: Dictionary = SaveManager.get_equipped_passives()
	var aspd_cap: float = float(SaveManager.computed_stats.get("aspd_cap", 3.5))
	var eff_aps: float = float(SaveManager.computed_stats.get("effective_aps", 0.95 + float(SaveManager.computed_stats.get("atk_speed_bonus", 0.0))))
	var walk_spd_bonus: float = float(passives.get("wave_walk_speed", 0.0))
	var aps: float = minf(eff_aps + walk_spd_bonus, aspd_cap)
	var min_interval: float = 1.0 / maxf(aspd_cap, 1.0)
	var atk_interval: float = clampf(1.0 / maxf(aps, 0.5), min_interval, 1.1)
	if bool(passives.get("double_sandal_max_spd", false)):
		atk_interval = min_interval

	var front_e: Dictionary = _get_front_enemy()
	var eq_w: Dictionary = _get_equipped_weapon_dict()
	var eq_wid: String = str(eq_w.get("item_id", eq_w.get("id", "")))
	var player_is_ranged: bool = str(eq_w.get("attack_range", ConfigManager.get_weapon_attack_range(eq_wid) if not eq_wid.is_empty() else "melee")).to_lower() == "ranged"
	var front_x: float = float(front_e.get("x", SWARM_SPAWN_X)) if not front_e.is_empty() else SWARM_SPAWN_X
	var front_stop_x: float = float(front_e.get("stop_x", SWARM_STOP_BASE_X)) if not front_e.is_empty() else SWARM_STOP_BASE_X
	var front_in_melee: bool = not front_e.is_empty() and (front_x <= front_stop_x + 36.0 or (player_is_ranged and front_x <= 430.0))
	_attack_accum += delta
	if _attack_accum >= atk_interval and front_in_melee:
		_attack_accum = 0.0
		_perform_idle_attack()
		if _combat_moves_bar != null and _combat_moves_bar.has_method("tick_auto_cast"):
			_combat_moves_bar.call("tick_auto_cast")

	# Sidekick / Hired Mercenary assist periodic shot (fx_righthand_gunner)
	var sidekick_mult: float = float(passives.get("sidekick_assist", 0.0))
	if sidekick_mult > 0.0 and not _get_front_enemy().is_empty():
		_sidekick_shot_accum += delta
		if _sidekick_shot_accum >= 1.6:
			_sidekick_shot_accum = 0.0
			var pwr: int = maxi(int(SaveManager.computed_stats.get("PWR", 1)), 1)
			var sk_dmg: float = (14.0 + float(pwr) * 3.0) * sidekick_mult
			_spawn_crew_overhead_damage("hired_merc", sk_dmg, "", Color("#FDE047"))
			_apply_enemy_damage(sk_dmg, "ลูกน้องมือขวาช่วยยิงเสริม! -%.0f" % sk_dmg)


func _enemy_perform_attack(ent: Dictionary, bypass_qte: bool = false) -> void:
	var edata: Dictionary = ent.get("data", {}) as Dictionary
	var is_boss_or_rival: bool = bool(ent.get("is_boss", false)) or bool(ent.get("is_rival", false))
	var raw_dmg: float = float(ent.get("atk_dmg", 10.0))

	# Patch I: Hex ("ดวงตกปีชง") gives enemy 30%+ Miss chance -> pops up "วืด!"
	var st_map: Dictionary = ent.get("statuses", {}) as Dictionary
	var hex_st: Dictionary = st_map.get("hex", {}) as Dictionary
	if float(hex_st.get("sec", 0.0)) > 0.0:
		var miss_ch: float = float(hex_st.get("miss_chance", 0.30))
		if randf() < miss_ch:
			_play_enemy_attack_animation(ent)
			var ex_m: float = float(ent.get("x", 240.0))
			var ey_m: float = float(ent.get("y", FRONT_LANE_Y))
			_spawn_floating_text("วืด! (ปีชง)", Vector2(ex_m - 32.0, ey_m - 82.0), Color("#C084FC"), 16, 1.1)
			return

	# Patch F: Wave 9 Rival & Wave 10 Boss heavy windup triggers 1.0s Perfect Counter QTE ([!] สวนเลย!)
	if is_boss_or_rival and not bypass_qte and not _qte_active:
		var atk_cnt: int = int(ent.get("heavy_counter", 0)) + 1
		ent["heavy_counter"] = atk_cnt
		if atk_cnt % 2 == 0:
			_start_perfect_counter_qte(ent, raw_dmg * 1.45)
			return

	# Patch H: Unique enemy attack choreography (Melee vs Ranged)
	_play_enemy_attack_animation(ent)

	# Animal trait: temple_monkey steals 5–15 Cash on hit!
	if str(edata.get("trait", "")) == "cash_thief":
		var steal_min: int = int(edata.get("steal_cash_min", 5))
		var steal_max: int = int(edata.get("steal_cash_max", 15))
		var steal_amt: int = mini(randi_range(steal_min, steal_max), int(SaveManager.state.get("cash", 0)))
		if steal_amt > 0:
			var ded_res: Dictionary = NetworkService.deduct_stolen_cash(steal_amt, "cash_thief")
			var actual_stolen: int = int(ded_res.get("deducted", steal_amt))
			if actual_stolen > 0:
				_spawn_floating_text("-%d$ ลิงฉก!" % actual_stolen, _player_base_pos + Vector2(-10.0, -78.0), Color("#fb923c"), 12)

	# Animal trait: canal_monitor / runaway_buffalo knockback shake
	var kb: float = float(edata.get("knockback", 0.0))
	if kb > 0.0:
		_trigger_screen_shake(4.5, 0.14)

	apply_incoming_damage(raw_dmg, is_boss_or_rival, false)


func _play_enemy_attack_animation(ent: Dictionary) -> void:
	var edata: Dictionary = ent.get("data", {}) as Dictionary
	var anim_id: String = str(ent.get("attack_anim", edata.get("attack_anim", "street_combo"))).strip_edges().to_lower()
	if anim_id.is_empty():
		anim_id = "street_combo"
	_last_enemy_attack_anim = anim_id

	var node: Node2D = ent.get("node", null) as Node2D
	var visual: Node2D = ent.get("visual", node) as Node2D
	var vfx: Node = get_node_or_null("/root/VfxManager")
	var ex: float = float(ent.get("x", 240.0))
	var ey: float = float(ent.get("y", FRONT_LANE_Y))
	var from_pos := Vector2(ex - 14.0, ey - 26.0)
	var to_pos := _player_base_pos + Vector2(12.0, -24.0)

	match anim_id:
		"dive_bomb":
			if visual != null and is_instance_valid(visual):
				var tw: Tween = create_tween()
				tw.tween_property(visual, "position", Vector2(-36.0, -44.0), 0.10)
				tw.tween_property(visual, "position", Vector2(to_pos.x - ex + 26.0, -8.0), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				tw.tween_property(visual, "position", Vector2.ZERO, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			if vfx != null and vfx.has_method("spawn_impact_starburst") and _enemies_root != null:
				vfx.call("spawn_impact_starburst", _enemies_root, to_pos, Color("#f8fafc"), false)
		"throw_banana":
			if visual != null and is_instance_valid(visual):
				var tw: Tween = create_tween()
				tw.tween_property(visual, "rotation_degrees", 16.0, 0.08)
				tw.tween_property(visual, "rotation_degrees", -18.0, 0.08)
				tw.tween_property(visual, "rotation_degrees", 0.0, 0.12)
			if vfx != null and vfx.has_method("spawn_ranged_projectile") and _enemies_root != null:
				vfx.call("spawn_ranged_projectile", _enemies_root, from_pos, to_pos, {
					"shape": "banana",
					"color": Color("#facc15"),
					"duration": 0.28,
					"arc_height": 54.0,
					"spin_rad": 14.0,
				})
		"sonic_ring":
			if visual != null and is_instance_valid(visual):
				var tw: Tween = create_tween()
				tw.tween_property(visual, "position:y", -18.0, 0.10)
				tw.tween_property(visual, "position:y", 0.0, 0.14)
			if vfx != null and vfx.has_method("spawn_ranged_projectile") and _enemies_root != null:
				vfx.call("spawn_ranged_projectile", _enemies_root, from_pos, to_pos, {
					"shape": "sonic_ring",
					"color": Color("#a855f7"),
					"duration": 0.25,
					"arc_height": 0.0,
					"spin_rad": 6.0,
				})
		"throw_basket":
			if visual != null and is_instance_valid(visual):
				var tw: Tween = create_tween()
				tw.tween_property(visual, "position:x", 10.0, 0.07)
				tw.tween_property(visual, "position:x", -14.0, 0.09)
				tw.tween_property(visual, "position:x", 0.0, 0.12)
			if vfx != null and vfx.has_method("spawn_ranged_projectile") and _enemies_root != null:
				vfx.call("spawn_ranged_projectile", _enemies_root, from_pos, to_pos, {
					"shape": "basket",
					"color": Color("#d97706"),
					"duration": 0.26,
					"arc_height": 26.0,
					"spin_rad": 16.0,
				})
		"whistle_baton":
			if visual != null and is_instance_valid(visual):
				var base_sc_wb: Vector2 = visual.get_meta("base_scale", visual.scale)
				visual.set_meta("base_scale", base_sc_wb)
				var tw: Tween = create_tween()
				tw.tween_property(visual, "scale", Vector2(base_sc_wb.x * 1.12, base_sc_wb.y * 0.90), 0.08)
				tw.tween_property(visual, "scale", base_sc_wb, 0.14)
			if vfx != null and _enemies_root != null:
				if vfx.has_method("spawn_shockwave_ring"):
					vfx.call("spawn_shockwave_ring", _enemies_root, from_pos, Color("#38bdf8"), 78.0)
				if vfx.has_method("spawn_ranged_projectile"):
					vfx.call("spawn_ranged_projectile", _enemies_root, from_pos, to_pos, {
						"shape": "baton",
						"color": Color("#38bdf8"),
						"duration": 0.24,
						"arc_height": 14.0,
						"spin_rad": 18.0,
					})
		"pounce_bite":
			if visual != null and is_instance_valid(visual):
				var base_sc_pb: Vector2 = visual.get_meta("base_scale", visual.scale)
				visual.set_meta("base_scale", base_sc_pb)
				var tw: Tween = create_tween()
				tw.tween_property(visual, "scale", Vector2(base_sc_pb.x * 1.15, base_sc_pb.y * 0.80), 0.07)
				tw.tween_property(visual, "position", Vector2(-34.0, -22.0), 0.10)
				tw.tween_property(visual, "position", Vector2.ZERO, 0.14)
				tw.parallel().tween_property(visual, "scale", base_sc_pb, 0.14)
		"claw_backflip":
			if visual != null and is_instance_valid(visual):
				var tw: Tween = create_tween()
				tw.tween_property(visual, "position:x", -28.0, 0.06)
				tw.tween_property(visual, "position:x", -14.0, 0.05)
				tw.tween_property(visual, "position:x", -32.0, 0.06)
				tw.tween_property(visual, "rotation_degrees", 360.0, 0.20)
				tw.parallel().tween_property(visual, "position", Vector2.ZERO, 0.20)
				tw.tween_callback(func() -> void:
					if is_instance_valid(visual):
						visual.rotation_degrees = 0.0
				)
		"air_spur_kick":
			if visual != null and is_instance_valid(visual):
				var tw: Tween = create_tween()
				tw.tween_property(visual, "position", Vector2(-12.0, -42.0), 0.10)
				tw.tween_property(visual, "position", Vector2(-38.0, -14.0), 0.08)
				tw.tween_property(visual, "position", Vector2.ZERO, 0.14)
		"wing_rapid_peck":
			if visual != null and is_instance_valid(visual):
				var tw: Tween = create_tween()
				for _i in range(3):
					tw.tween_property(visual, "position:x", -26.0, 0.05)
					tw.tween_property(visual, "position:x", -4.0, 0.05)
				tw.tween_property(visual, "position:x", 0.0, 0.08)
		"tail_whip":
			if visual != null and is_instance_valid(visual):
				var tw: Tween = create_tween()
				tw.tween_property(visual, "rotation_degrees", -24.0, 0.08)
				tw.tween_property(visual, "position:x", -30.0, 0.09)
				tw.parallel().tween_property(visual, "rotation_degrees", 18.0, 0.09)
				tw.tween_property(visual, "position:x", 0.0, 0.14)
				tw.parallel().tween_property(visual, "rotation_degrees", 0.0, 0.14)
			if vfx != null and vfx.has_method("spawn_dust_puff") and _enemies_root != null:
				vfx.call("spawn_dust_puff", _enemies_root, Vector2(ex - 20.0, ey + 18.0), 10)
			_trigger_screen_shake(5.0, 0.16)
		"bull_charge":
			if visual != null and is_instance_valid(visual):
				var tw: Tween = create_tween()
				tw.tween_property(visual, "position:x", 14.0, 0.10)
				tw.tween_property(visual, "position:x", -44.0, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				tw.tween_property(visual, "position:x", 0.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			if vfx != null and vfx.has_method("spawn_dust_puff") and _enemies_root != null:
				vfx.call("spawn_dust_puff", _enemies_root, Vector2(ex, ey + 20.0), 14)
			_trigger_screen_shake(7.5, 0.22)
		"zigzag_sting":
			if visual != null and is_instance_valid(visual):
				var tw: Tween = create_tween()
				tw.tween_property(visual, "position", Vector2(-18.0, -24.0), 0.06)
				tw.tween_property(visual, "position", Vector2(-34.0, 6.0), 0.06)
				tw.tween_property(visual, "position", Vector2(-14.0, -16.0), 0.06)
				tw.tween_property(visual, "position", Vector2.ZERO, 0.10)
		"scurry_nip":
			if visual != null and is_instance_valid(visual):
				var tw: Tween = create_tween()
				tw.tween_property(visual, "position", Vector2(-28.0, -10.0), 0.06)
				tw.tween_property(visual, "position", Vector2.ZERO, 0.10)
		"flying_kick":
			if visual != null and is_instance_valid(visual):
				var tw: Tween = create_tween()
				tw.tween_property(visual, "position", Vector2(-36.0, -28.0), 0.09)
				tw.parallel().tween_property(visual, "rotation_degrees", -22.0, 0.09)
				tw.tween_property(visual, "position", Vector2.ZERO, 0.15)
				tw.parallel().tween_property(visual, "rotation_degrees", 0.0, 0.15)
		"tiger_slash", "alpha_maul":
			if visual != null and is_instance_valid(visual):
				var tw: Tween = create_tween()
				tw.tween_property(visual, "position", Vector2(-42.0, -18.0), 0.09)
				tw.tween_property(visual, "position", Vector2.ZERO, 0.16)
			if vfx != null and vfx.has_method("spawn_slash_arc") and _enemies_root != null:
				vfx.call("spawn_slash_arc", _enemies_root, to_pos, Color("#ef4444"), 54.0, 120.0, 240.0, 11.0, 0.20)
			_trigger_screen_shake(6.0, 0.18)
		_:
			if visual != null and is_instance_valid(visual):
				var tw: Tween = create_tween()
				tw.tween_property(visual, "position:x", -24.0, 0.07)
				tw.tween_property(visual, "position:x", 0.0, 0.12)


func apply_incoming_damage(raw_dmg: float, is_boss_or_arena: bool = false, force_invuln_block: bool = false) -> Dictionary:
	var passives: Dictionary = SaveManager.get_equipped_passives()
	var dmg: float = maxf(raw_dmg, 0.0)
	_last_miracle_text = ""

	# 1. Evade check (gear passive + Patch N AGI Evade %, capped at 50%)
	var agi_evade: float = float(SaveManager.computed_stats.get("evade_pct", 0.0))
	var evade_ch: float = clampf(float(passives.get("evade", 0.0)) + agi_evade, 0.0, 0.50)
	if not force_invuln_block and evade_ch > 0.0 and randf() < evade_ch:
		_spawn_floating_text("พลิ้วหลบ!", _player_base_pos + Vector2(-24.0, -68.0), Color("#38bdf8"), 14)
		return {"blocked": false, "evaded": true, "cheated_death": false, "damage_taken": 0.0, "remaining_hp": _player_hp, "floating_text": "พลิ้วหลบ!"}

	# 2. Amulet S+ invulnerable_block ("เหนียว!" / "ไม่เข้า!" in cyan)
	var block_ch: float = float(passives.get("invulnerable_block_chance", 0.0))
	if (force_invuln_block and block_ch > 0.0) or (block_ch > 0.0 and randf() < block_ch):
		var block_txt: String = "เหนียว!" if (randi() % 2 == 0) else "ไม่เข้า!"
		_last_miracle_text = block_txt
		_play_sfx("block_invuln")
		_spawn_floating_text(block_txt, _player_base_pos + Vector2(-34.0, -86.0), Color("#22d3ee"), 24, 2.0)
		if _combat_log_lbl != null:
			_combat_log_lbl.text = "[พุทธคุณ] %s (กันดาเมจ 100%%)" % block_txt
			_combat_log_lbl.add_theme_color_override("font_color", Color("#0891b2"))
			_combat_log_lock_timer = 2.0
		return {"blocked": true, "evaded": false, "cheated_death": false, "damage_taken": 0.0, "remaining_hp": _player_hp, "floating_text": block_txt}

	# 3. Boss damage reduction (am_tiger_takrut -20%) & Patch N DEF Flat + % DR (cap 65%)
	if is_boss_or_arena:
		var boss_red: float = float(passives.get("boss_dmg_reduce", 0.0))
		if boss_red > 0.0:
			dmg *= (1.0 - boss_red)
	var def_flat: float = float(SaveManager.computed_stats.get("def_value", 0.0))
	var def_dr_pct: float = clampf(float(SaveManager.computed_stats.get("def_damage_reduction_pct", 0.0)), 0.0, 0.65)
	var pre_def_dmg: float = dmg
	if dmg > 0.0 and (def_flat > 0.0 or def_dr_pct > 0.0):
		dmg = maxf((dmg - def_flat * 0.5) * (1.0 - def_dr_pct), 1.0)
	var def_reduced: float = maxf(pre_def_dmg - dmg, 0.0)

	# 4. Reflect damage (gear reflect_dmg + Patch N DEF Thorns Reflect up to 18%)
	var gear_reflect_pct: float = float(passives.get("reflect_dmg", 0.0))
	var thorns_pct: float = clampf(float(SaveManager.computed_stats.get("thorns_reflect_pct", 0.0)), 0.0, 0.18)
	var total_reflect_pct: float = gear_reflect_pct + thorns_pct
	var reflected: float = 0.0
	var thorns_dmg: float = 0.0
	if total_reflect_pct > 0.0 and pre_def_dmg > 0.0 and not _get_front_enemy().is_empty():
		thorns_dmg = round(pre_def_dmg * thorns_pct)
		reflected = round(dmg * gear_reflect_pct) + thorns_dmg
		if reflected >= 1.0:
			var reflect_tag: String = "[สะท้อนหนาม/เหล็กไหล]" if (gear_reflect_pct > 0.0 and thorns_pct > 0.0) else ("[เหล็กไหล]" if gear_reflect_pct > 0.0 else "[ถึกสะท้อน]")
			_apply_enemy_damage(reflected, "%s สะท้อนดาเมจ -%.0f!" % [reflect_tag, reflected])

	# 5. Cheat death once (am_benjapakee_soiluek — survive lethal hit at 25% HP with radiant gold "แคล้วคลาด!")
	var has_cheat_death: bool = bool(passives.get("cheat_death_once", false))
	if (_player_hp - dmg) <= 0.0 and has_cheat_death and not _cheat_death_used_this_match:
		_cheat_death_used_this_match = true
		_player_hp = maxf(round(_player_max_hp * 0.25), 1.0)
		_last_miracle_text = "แคล้วคลาด!"
		_play_sfx("cheat_death_gong")
		_spawn_floating_text("แคล้วคลาด!", _player_base_pos + Vector2(-46.0, -96.0), Color("#fde047"), 28, 2.5)
		_play_golden_flash()
		_trigger_screen_shake(7.0, 0.22)
		_update_player_hp_ui()
		if _combat_log_lbl != null:
			_combat_log_lbl.text = "[แคล้วคลาด!] ชุดเบญจภาคีช่วยชีวิต รอดตายที่ 25% HP!"
			_combat_log_lbl.add_theme_color_override("font_color", COLOR_CRIMSON)
			_combat_log_lock_timer = 2.5
		return {
			"blocked": false,
			"evaded": false,
			"cheated_death": true,
			"damage_taken": 0.0,
			"def_reduced": def_reduced,
			"def_dr_pct": def_dr_pct,
			"remaining_hp": _player_hp,
			"reflected_dmg": reflected,
			"thorns_dmg": thorns_dmg,
			"floating_text": "แคล้วคลาด!",
		}

	_player_hp = maxf(_player_hp - dmg, 0.0)
	_update_player_hp_ui()
	EventBus.player_hp_changed.emit(_player_hp, _player_max_hp)
	if dmg > 0.0:
		_spawn_floating_text("-%.0f" % dmg, _player_base_pos + Vector2(-8.0, -64.0), Color("#fca5a5"), 12)
	if _player_hp <= 0.0:
		_trigger_knockout()

	return {
		"blocked": false,
		"evaded": false,
		"cheated_death": false,
		"damage_taken": dmg,
		"def_reduced": def_reduced,
		"def_dr_pct": def_dr_pct,
		"remaining_hp": _player_hp,
		"reflected_dmg": reflected,
		"thorns_dmg": thorns_dmg,
		"floating_text": "",
		"knocked_out": _is_knocked_out,
	}


func _trigger_knockout() -> void:
	if _is_knocked_out:
		return
	_is_knocked_out = true
	_knockout_timer = KNOCKOUT_DURATION_SEC
	_cancel_perfect_counter_qte()
	if _current_wave == 1:
		_wave1_ko_streak += 1
	else:
		_wave1_ko_streak = 0
	if _dizzy_label != null:
		_dizzy_label.visible = true
	if _ko_overlay != null and _ko_label != null:
		_ko_overlay.visible = true
		_ko_label.text = "น็อกแล้ว! โดนหามส่งคลินิกซอย... เกิดใหม่ใน 3 วิ"
	_trigger_screen_shake(8.0, 0.25)
	var will_drop: bool = (_wave1_ko_streak >= 2 and SaveManager.get_current_stage() > 1)
	var next_stage: int = maxi(SaveManager.get_current_stage() - 1, 1) if will_drop else SaveManager.get_current_stage()
	EventBus.player_knocked_out.emit(KNOCKOUT_DURATION_SEC, will_drop, next_stage)


func _reset_knockout_visuals() -> void:
	_is_knocked_out = false
	_knockout_timer = 0.0
	if player_avatar != null:
		player_avatar.rotation_degrees = 0.0
		player_avatar.position = _player_base_pos
	if _dizzy_label != null:
		_dizzy_label.visible = false
	if _ko_overlay != null:
		_ko_overlay.visible = false


func _complete_respawn() -> void:
	_reset_knockout_visuals()

	var cur_stage: int = SaveManager.get_current_stage()
	if _wave1_ko_streak >= 2:
		_wave1_ko_streak = 0
		if cur_stage > 1:
			var safe_stage: int = int(NetworkService.sync_stage(cur_stage - 1).get("stage", cur_stage - 1))
			if _combat_log_lbl != null:
				_combat_log_lbl.text = "แพ้เวฟ 1 ติดกัน! ถอยฟาร์ม Stage %d — แนะนำอัป Stat หรือใช้สกิล AoE" % safe_stage
		elif _combat_log_lbl != null:
			_combat_log_lbl.text = "ฟื้นที่คลินิกซอย! แนะนำอัป Stat หรือใช้สกิล AoE"
	if _current_wave == 10:
		enter_boss_farm_mode("น็อกหน้าบอส! สลับเข้าโหมด ฟาร์มซอยหาทุน (เวฟ 1–8) กด [ท้าชนบอส] เมื่อพร้อม")
		_refresh_player_max_hp(true)
		return
	_spawn_wave(1)
	_refresh_player_max_hp(true)


func debug_jump_to_boss_and_hit(mode: String = "cheat_death") -> Dictionary:
	_boss_farm_mode = false
	_reset_knockout_visuals()
	_spawn_wave(10)
	_cheat_death_used_this_match = false
	_player_hp = 50.0
	if mode == "invuln":
		return apply_incoming_damage(120.0, true, true)
	var res: Dictionary = {}
	for _i in range(25):
		_player_hp = 50.0
		_cheat_death_used_this_match = false
		res = apply_incoming_damage(9999.0, true, false)
		if bool(res.get("cheated_death", false)):
			break
		if not bool(res.get("blocked", false)) and not bool(res.get("evaded", false)):
			break
	return res


func _play_golden_flash() -> void:
	if patrol_stage_panel == null:
		return
	var flash := ColorRect.new()
	flash.color = Color(1.0, 0.9, 0.3, 0.55)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	patrol_stage_panel.add_child(flash)
	var tw: Tween = create_tween()
	tw.tween_property(flash, "modulate:a", 0.0, 0.45)
	tw.tween_callback(flash.queue_free)


func _spawn_vespa_stage_clear_flex() -> void:
	if patrol_stage_panel == null:
		return
	_spawn_floating_text("เวสป้า 1956 ซิ่งโชว์!", Vector2(120.0, 140.0), COLOR_GOLD_BRIGHT, 16, 1.5)
	var vespa := Label.new()
	vespa.text = ">> เวสป้า 1956 <<"
	vespa.add_theme_font_size_override("font_size", 18)
	vespa.add_theme_color_override("font_color", COLOR_GOLD_BRIGHT)
	vespa.position = Vector2(-120.0, 260.0)
	floating_text_layer.add_child(vespa)
	var tw: Tween = create_tween()
	tw.tween_property(vespa, "position:x", 560.0, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(vespa.queue_free)


func _perform_idle_attack() -> void:
	var target: Dictionary = _get_front_enemy()
	if target.is_empty():
		return
	var passives: Dictionary = SaveManager.get_equipped_passives()
	var dex_acc: float = float(SaveManager.computed_stats.get("accuracy_bonus", float(SaveManager.computed_stats.get("DEX", 0.0)) * 0.01))
	var acc_bonus: float = float(passives.get("accuracy_vs_fast", 0.0))
	var eff_evade: float = 0.0 if _true_hit_sec > 0.0 else maxf(float(target.get("evade", 0.08)) - dex_acc - acc_bonus, 0.0)

	if randf() < eff_evade:
		_play_choreographed_attack(target, false)
		var miss_x: float = float(target.get("x", 260.0)) - 22.0
		_spawn_floating_text("MISS!", Vector2(miss_x, FRONT_LANE_Y - 78.0), Color("#cbd5e1"), 13)
		if _combat_log_lbl != null and _combat_log_lock_timer <= 0.0:
			_combat_log_lbl.text = "MISS! %s หลบพ้น (เพิ่ม DEX / แว่นดำเรย์แบน!)" % str(target.get("name", ""))
		return

	_hit_counter += 1
	var pwr: int = maxi(int(SaveManager.computed_stats.get("PWR", 1)), 1)
	var crit_stat: float = float(SaveManager.computed_stats.get("crit_chance_stat", float(SaveManager.computed_stats.get("LCK", 0.0)) * 0.007))
	var crit_chance: float = clampf(0.08 + crit_stat + float(passives.get("crit_chance_bonus", 0.0)), 0.08, 0.85)
	var lck_crit_dmg: float = float(SaveManager.computed_stats.get("crit_dmg_bonus_pct", float(SaveManager.computed_stats.get("LCK", 0.0)) * 0.015))
	var enh_crit_dmg: float = float(passives.get("enhance_crit_dmg_bonus", 0.0))
	var crit_mult: float = maxf(float(passives.get("crit_dmg_mult", 1.75)), 1.75) + lck_crit_dmg + enh_crit_dmg
	var target_st: Dictionary = target.get("statuses", {}) as Dictionary
	var hex_info: Dictionary = target_st.get("hex", {}) as Dictionary
	if float(hex_info.get("sec", 0.0)) > 0.0:
		crit_mult += float(hex_info.get("crit_dmg_bonus", 0.50))
	var is_crit: bool = randf() < crit_chance
	var base_dmg: float = float(SaveManager.computed_stats.get("base_dmg", 12 + pwr * 8))
	var min_dmg_bonus: float = float(SaveManager.computed_stats.get("min_dmg_bonus", float(SaveManager.computed_stats.get("DEX", 0.0)) * 3.0))
	var min_hit: float = minf(base_dmg * 0.78 + min_dmg_bonus, base_dmg + min_dmg_bonus)
	var max_hit: float = base_dmg + min_dmg_bonus
	var rolled_dmg: float = randf_range(min_hit, max_hit)
	var dmg: float = rolled_dmg * (crit_mult if is_crit else 1.0)
	if bool(target.get("is_boss", false)):
		var boss_dmg_bonus: float = float(passives.get("enhance_boss_dmg_bonus", 0.0))
		if boss_dmg_bonus > 0.0:
			dmg *= (1.0 + boss_dmg_bonus)

	var choreo: Dictionary = _play_choreographed_attack(target, is_crit)
	var combo_mult: float = float(choreo.get("combo_mult", 1.0))
	dmg *= combo_mult

	# Weapon & Drip offensive passives
	var extra_tag: String = str(choreo.get("combo_tag", ""))
	var is_aoe: bool = bool(choreo.get("combo_aoe", false))
	var do_air_pop: bool = bool(choreo.get("air_pop", false))
	if int(passives.get("bounce_hit", 0)) >= 2 and _active_enemies.size() > 1:
		dmg *= 1.35
		is_aoe = true
		if extra_tag.is_empty():
			extra_tag = " [ช้างดาวชิ่ง!]"
	if float(passives.get("piercing_wave", 0.0)) > 0.0:
		dmg *= float(passives.get("piercing_wave", 1.6))
		is_aoe = true
		if extra_tag.is_empty():
			extra_tag = " [ลูกซองทะลุ!]"
	if int(passives.get("rapid_barrage_zoom", 0)) >= 3 and (_hit_counter % 4 == 0):
		dmg *= 1.5
		if extra_tag.is_empty():
			extra_tag = " [เหล็กไหลรัว!]"
	if bool(passives.get("double_sandal_max_spd", false)):
		dmg *= 1.25
	if float(passives.get("bleed_dot", 0.0)) > 0.0:
		target["bleed_sec"] = 3.0
		target["bleed_dps"] = dmg * float(passives.get("bleed_dot", 0.25)) * 0.5
	var aoe_n: int = int(passives.get("aoe_every_n_hits", 0))
	if aoe_n > 0 and (_hit_counter % aoe_n == 0):
		dmg *= 1.65
		is_aoe = true
		if extra_tag.is_empty():
			extra_tag = " [คลื่นเสียง AoE!]"

	if _summon_boys_sec > 0.0:
		dmg *= 1.45
	if _fire_fist_sec > 0.0:
		dmg *= 1.60
		extra_tag += " [หมัดไฟ!]"
	if _armor_break_sec > 0.0 and float((target_st.get("fire", {}) as Dictionary).get("sec", 0.0)) <= 0.0:
		dmg *= (1.0 + _armor_break_pct)

	if is_crit:
		_trigger_screen_shake(4.5, 0.12)
		var vfx: Node = get_node_or_null("/root/VfxManager")
		if vfx != null and vfx.has_method("trigger_hitstop"):
			vfx.call("trigger_hitstop", 0.04)
	_play_sfx("crit_hit" if is_crit else "punch", 0.08)
	var log_txt: String = ("CRIT! -%.0f%s" % [dmg, extra_tag]) if is_crit else ("-%.0f%s" % [dmg, extra_tag])
	if is_aoe:
		_apply_aoe_damage(dmg, log_txt, is_crit or combo_mult > 1.2)
	else:
		_apply_damage_to_entity(target, dmg, log_txt, is_crit or do_air_pop, true, do_air_pop)


func _on_combat_move_triggered(move_data: Dictionary, level: int) -> void:
	if _is_knocked_out or _get_front_enemy().is_empty():
		return
	var pwr: int = maxi(int(SaveManager.computed_stats.get("PWR", 1)), 1)
	var aura: int = maxi(int(SaveManager.computed_stats.get("AURA", 1)), 1)
	var hits: int = maxi(int(move_data.get("hits", 1)), 1)
	var pm: float = float(move_data.get("power_mult", 1.2)) * (1.0 + float(level - 1) * 0.12)
	var base_atk: float = float(SaveManager.computed_stats.get("base_dmg", 12 + pwr * 8))
	var skill_dmg_bonus: float = float(SaveManager.computed_stats.get("skill_dmg_bonus_pct", float(pwr) * 0.005 + float(aura) * 0.025))
	var aura_extra: float = float(aura) * 4.0 if str(move_data.get("scale_stat", "")) == "AURA" else 0.0
	var total_dmg: float = (base_atk + 10.0 + aura_extra) * pm * float(hits) * (1.0 + skill_dmg_bonus)
	var front_check: Dictionary = _get_front_enemy()
	if bool(front_check.get("is_boss", false)):
		var passives_m: Dictionary = SaveManager.get_equipped_passives()
		var boss_dmg_bonus_m: float = float(passives_m.get("enhance_boss_dmg_bonus", 0.0))
		if boss_dmg_bonus_m > 0.0:
			total_dmg *= (1.0 + boss_dmg_bonus_m)
	if _fire_fist_sec > 0.0:
		total_dmg *= 1.60
	var front_burn_on: bool = float(((front_check.get("statuses", {}) as Dictionary).get("fire", {}) as Dictionary).get("sec", 0.0)) > 0.0
	if _armor_break_sec > 0.0 and not front_burn_on:
		total_dmg *= (1.0 + _armor_break_pct)
	if bool(move_data.get("true_hit", false)):
		_true_hit_sec = 4.0
	if float(move_data.get("stun_sec", 0.0)) > 0.0:
		_enemy_stun_sec = float(move_data.get("stun_sec", 2.0))
	if float(move_data.get("summon_sec", 0.0)) > 0.0:
		_summon_boys_sec = float(move_data.get("summon_sec", 3.0))
	var mid: String = str(move_data.get("id", ""))
	var move_col: Color = Color("#fde047")
	if mid == "changdao_boomerang":
		_play_sfx("throw_sandal")
		move_col = Color("#facc15")
	elif mid == "guitar_soundwave":
		_play_sfx("guitar_chord")
		move_col = Color("#38bdf8")
	elif mid == "whistle_gang_rush":
		_play_sfx("whistle")
		move_col = Color("#f97316")
	else:
		_play_sfx("crit_hit")
		move_col = Color("#f43f5e")

	# Dramatic Ultimate Move Presentation: Camera Zoom (1.0 -> 1.07 -> 1.0) + Pre-cast Glow Aura + Full-Scene VFX
	_play_skill_camera_zoom(1.07)
	var front_t: Dictionary = _get_front_enemy()
	var t_pos := Vector2(float(front_t.get("x", 280.0)), float(front_t.get("y", FRONT_LANE_Y)) - 22.0)
	var vfx: Node = get_node_or_null("/root/VfxManager")
	if vfx != null and _enemies_root != null:
		# Glowing pre-cast aura ring around player
		if vfx.has_method("spawn_shockwave_ring"):
			vfx.call("spawn_shockwave_ring", _enemies_root, _player_base_pos + Vector2(0.0, -10.0), move_col, 88.0)
		if vfx.has_method("play_screen_flash"):
			vfx.call("play_screen_flash", move_col, 0.22, 0.16)
		if vfx.has_method("trigger_hitstop"):
			vfx.call("trigger_hitstop", 0.04)
		if vfx.has_method("spawn_projectile_trail"):
			if mid == "changdao_boomerang":
				vfx.call("spawn_projectile_trail", _enemies_root, _player_base_pos + Vector2(24.0, -24.0), t_pos, move_col, "boomerang", 0.34)
			elif mid == "guitar_soundwave":
				vfx.call("spawn_projectile_trail", _enemies_root, _player_base_pos + Vector2(24.0, -24.0), t_pos, move_col, "soundwave", 0.32)
			elif mid == "whistle_gang_rush":
				if vfx.has_method("spawn_afterimage"):
					for ri in range(4):
						vfx.call("spawn_afterimage", _enemies_root, Vector2(_player_base_pos.x + 28.0 + float(ri) * 44.0, FRONT_LANE_Y), move_col, 0.32)
			else:
				if vfx.has_method("spawn_slash_arc"):
					vfx.call("spawn_slash_arc", _enemies_root, t_pos, move_col, 74.0, -110.0, 95.0, 16.0, 0.26)

	_play_choreographed_attack(front_t, true)
	_trigger_screen_shake(7.5, 0.20)
	_spawn_floating_text("%s!" % str(move_data.get("name", "ท่าไม้ตาย")), Vector2(110.0, 152.0), move_col, 20, 1.15)
	var move_log: String = "%s (Lv.%d)! -%.0f" % [str(move_data.get("name", "")), level, total_dmg]
	if hits > 1 and vfx != null and vfx.has_method("spawn_ro_crit_damage") and floating_text_layer != null:
		var per_hit: float = maxf(total_dmg / float(hits), 1.0)
		var base_pop := Vector2(float(front_t.get("x", 260.0)) - 28.0, float(front_t.get("y", FRONT_LANE_Y)) - 74.0)
		for hi_idx in range(hits):
			vfx.call("spawn_ro_crit_damage", floating_text_layer, "%.0f" % per_hit, base_pop, hi_idx, 0.55)
	if bool(move_data.get("aoe", false)):
		_apply_aoe_damage(total_dmg, move_log, hits <= 1)
	else:
		_apply_damage_to_entity(front_t, total_dmg, move_log, hits <= 1, hits <= 1)


func _apply_enemy_damage(dmg: float, label_text: String, is_heavy: bool = false) -> void:
	var target: Dictionary = _get_front_enemy()
	if target.is_empty():
		return
	_apply_damage_to_entity(target, dmg, label_text, is_heavy, true)


func _apply_aoe_damage(dmg: float, label_text: String, is_heavy: bool = false) -> void:
	var vfx: Node = get_node_or_null("/root/VfxManager")
	if vfx != null and vfx.has_method("spawn_shockwave_ring") and _enemies_root != null:
		vfx.call("spawn_shockwave_ring", _enemies_root, Vector2(280.0, FRONT_LANE_Y - 18.0), Color("#fde047") if is_heavy else Color("#fb923c"), 115.0)
	var gen: int = _wave_generation
	var snapshot: Array[Dictionary] = []
	for ent in _active_enemies:
		if not bool(ent.get("dying", false)):
			snapshot.append(ent)
	for ent in snapshot:
		if _wave_generation != gen:
			break
		if bool(ent.get("dying", false)) or not _active_enemies.has(ent):
			continue
		_apply_damage_to_entity(ent, dmg, label_text, is_heavy, true)


func _apply_damage_to_entity(ent: Dictionary, dmg: float, label_text: String, is_crit_or_heavy: bool, show_dmg_num: bool, air_pop: bool = false, is_dot: bool = false, custom_num_color: Color = Color(0, 0, 0, 0)) -> void:
	if bool(ent.get("dying", false)) or not _active_enemies.has(ent):
		return
	# Patch I & N: Enemy DEF reduced by DEX Armor Pen %, then Burn + Armor Melt amplifies ALL Player & Crew hits!
	var final_dmg: float = dmg
	if not is_dot:
		var enemy_def: float = maxf(float(ent.get("enemy_def", 0.0)), 0.0)
		if enemy_def > 0.0:
			var armor_pen: float = clampf(float(SaveManager.computed_stats.get("armor_pen_pct", 0.0)), 0.0, 1.0)
			var eff_enemy_def: float = enemy_def * (1.0 - armor_pen)
			var enemy_dr: float = clampf(eff_enemy_def / (eff_enemy_def + 350.0), 0.0, 0.35)
			final_dmg = maxf(final_dmg * (1.0 - enemy_dr), 1.0)
		var st_m: Dictionary = ent.get("statuses", {}) as Dictionary
		var fire_st: Dictionary = st_m.get("fire", {}) as Dictionary
		if float(fire_st.get("sec", 0.0)) > 0.0:
			final_dmg *= (1.0 + float(fire_st.get("armor_melt_pct", 0.20)))
	var new_hp: float = maxf(float(ent.get("hp", 0.0)) - final_dmg, 0.0)
	ent["hp"] = new_hp
	var hp_bar: ProgressBar = ent.get("hp_bar", null) as ProgressBar
	if hp_bar != null and is_instance_valid(hp_bar):
		hp_bar.value = new_hp
		_sync_arcade_hp_highlight(hp_bar)

	if show_dmg_num and final_dmg >= 1.0:
		var ftue_glow: bool = _ftue_glow_hits_remaining > 0 and not is_dot
		if ftue_glow:
			_ftue_glow_hits_remaining -= 1
		var ex_pos: float = float(ent.get("x", 228.0))
		var ey_pos: float = float(ent.get("y", FRONT_LANE_Y))
		var e_slot: int = int(ent.get("slot_idx", 0))
		var x_stagger: float = SWARM_DMG_X_OFFSETS[e_slot % SWARM_DMG_X_OFFSETS.size()]
		var y_stagger: float = float((e_slot % 4) * -6)
		var tx: float = ex_pos + x_stagger + randf_range(-5.0, 5.0) - 14.0
		var ty: float = ey_pos - (86.0 if is_dot else 74.0) + y_stagger
		var is_big: bool = (is_crit_or_heavy or ftue_glow) and not is_dot
		var col: Color = custom_num_color if custom_num_color.a > 0.01 else (Color("#fde047") if is_big else Color("#ffffff"))
		var fsz: int = 14 if is_dot else (24 if ftue_glow else (22 if is_crit_or_heavy else 15))
		var vfx: Node = get_node_or_null("/root/VfxManager")
		if vfx != null and vfx.has_method("spawn_punchy_damage_text"):
			vfx.call("spawn_punchy_damage_text", floating_text_layer, "%.0f" % final_dmg, Vector2(tx, ty), col, fsz, is_big, 1.05 if ftue_glow else 0.88)
		else:
			_spawn_floating_text("%.0f" % final_dmg, Vector2(tx, ty), col, fsz, 1.05 if ftue_glow else 0.88)
		if not is_dot:
			if vfx != null and vfx.has_method("spawn_impact_starburst") and _enemies_root != null:
				vfx.call("spawn_impact_starburst", _enemies_root, Vector2(ex_pos - 10.0, ey_pos - 22.0), col, is_big)
			_play_enemy_entity_hit_feedback(ent, is_big, air_pop)

	if _combat_log_lbl != null and _combat_log_lock_timer <= 0.0 and not is_dot:
		_combat_log_lbl.text = label_text
		_combat_log_lbl.add_theme_color_override("font_color", COLOR_GOLD)

	# Boss at 50% HP summons 1–2 street animals (once per boss fight)
	if bool(ent.get("is_boss", false)) and not _boss_summoned_helpers and new_hp > 0.0 and new_hp <= float(ent.get("max_hp", 1.0)) * 0.5:
		_boss_summoned_helpers = true
		var animals: Array[Dictionary] = ConfigManager.get_idle_animal_enemies()
		if not animals.is_empty():
			var summon_cnt: int = randi_range(1, 2)
			for _s in range(summon_cnt):
				if _active_enemies.size() < _max_active_enemies:
					var ad: Dictionary = animals[randi() % animals.size()].duplicate(true)
					_spawn_swarm_enemy_entity(ad, false, false)
			_spawn_floating_text("บอสเรียกลูกฝูง!", Vector2(260.0, 168.0), Color("#f97316"), 16, 1.4)

	if new_hp <= 0.0:
		_handle_enemy_entity_defeated(ent)
	else:
		_sync_primary_enemy_vars()
		_refresh_combat_ui()


func _handle_enemy_defeated() -> void:
	var front: Dictionary = _get_front_enemy()
	if front.is_empty():
		var st: int = SaveManager.get_current_stage()
		front = {
			"is_boss": (_current_wave == 10),
			"is_rival": (_current_wave == 9),
			"cash_reward": ConfigManager.compute_enemy_cash_reward(st, _current_wave),
			"exp_reward": ConfigManager.compute_enemy_exp_reward(st, _current_wave),
			"dying": false,
		}
	else:
		if _current_wave == 9:
			front["is_rival"] = true
			front["is_boss"] = false
		elif _current_wave == 10:
			front["is_boss"] = true
			front["is_rival"] = false
	_handle_enemy_entity_defeated(front)


func _handle_enemy_entity_defeated(ent: Dictionary) -> void:
	ent["dying"] = true
	var is_boss: bool = bool(ent.get("is_boss", false))
	var is_rival: bool = bool(ent.get("is_rival", false))
	var cur_stage: int = SaveManager.get_current_stage()
	if is_boss or is_rival:
		_cancel_perfect_counter_qte()
	_play_sfx("coin")
	_spawn_death_flyoff_and_orbs(ent)
	var vfx: Node = get_node_or_null("/root/VfxManager")
	if vfx != null and vfx.has_method("spawn_hud_magnet_orbs"):
		var ex_g: float = float(ent.get("x", 280.0))
		vfx.call("spawn_hud_magnet_orbs", Vector2(ex_g, 300.0), true, 3 if (is_boss or is_rival) else 2)
		vfx.call("spawn_hud_magnet_orbs", Vector2(ex_g, 280.0), false, 2)
	_active_enemies.erase(ent)
	_recompute_enemy_stop_positions()

	var passives: Dictionary = SaveManager.get_equipped_passives()
	var lck: float = maxf(float(SaveManager.computed_stats.get("LCK", 0.0)), 0.0)
	var cash_bonus: float = float(SaveManager.computed_stats.get("cash_bonus_pct", lck * 0.03))
	var drop_luck_bonus: float = float(SaveManager.computed_stats.get("drop_luck_bonus_pct", clampf(lck * 0.003, 0.0, 0.45)))
	var cash_passive_mult: float = 1.0 + float(passives.get("cash_mult", 0.0))
	var ent_statuses: Dictionary = ent.get("statuses", {}) as Dictionary
	var was_shocked: bool = float((ent_statuses.get("shock", {}) as Dictionary).get("sec", 0.0)) > 0.0
	var was_hexed: bool = float((ent_statuses.get("hex", {}) as Dictionary).get("sec", 0.0)) > 0.0
	var shock_cash_mult: float = 1.25 if was_shocked else 1.0
	var cash_gain: int = int(round(float(ent.get("cash_reward", 25)) * (1.0 + cash_bonus) * cash_passive_mult * shock_cash_mult))
	var exp_gain: int = int(round(float(ent.get("exp_reward", 18)) * (1.0 + lck * 0.008)))

	# Patch M.1 Rule:
	# - Waves 1-8 (Regular Mobs) & Wave 9 (Rival): Cash + EXP + small zone-matching Enhance Stone chance ONLY.
	#   STRICTLY ZERO Equipment or Item Shards from regular mobs!
	# - Wave 10 Stage Boss ONLY: Guaranteed 1-2 Stage-Specific Item Shards + 2%-4% Full Item from stage loot table + guaranteed Enhance Stone!
	var reward_shards: Dictionary = {}
	var mob_stone_dropped: int = 0
	var dist_info: Dictionary = ConfigManager.get_stage_district_info(cur_stage)
	var zone_stone_grade: String = str(dist_info.get("enhance_stone_grade", "C")).strip_edges().to_upper()

	if not is_boss:
		var stone_chance: float = 0.06 + (0.10 if was_hexed else 0.0) + float(SaveManager.computed_stats.get("crew_shard_bonus", 0.0)) * 0.5 + drop_luck_bonus * 0.35
		if randf() < stone_chance:
			NetworkService.grant_enhance_stones(zone_stone_grade, 1, "wave_stone")
			mob_stone_dropped = 1
			_spawn_floating_text("+1 หินตีบวก %s" % zone_stone_grade, Vector2(210.0, 224.0), ConfigManager.get_rarity_color(zone_stone_grade), 12)
		_last_wave_drop_record = {
			"stage": cur_stage,
			"wave": _current_wave,
			"is_boss": false,
			"is_rival": is_rival,
			"cash": cash_gain,
			"exp": exp_gain,
			"enhance_stones": mob_stone_dropped,
			"shards_dropped": 0,
			"equipment_dropped": false,
		}

	NetworkService.grant_combat_reward(cash_gain, exp_gain, reward_shards, "boss" if is_boss else ("wave9" if is_rival else "wave"))
	NetworkService.grant_stat_exp("DEF", 5)

	if was_shocked:
		_spawn_floating_text("+%d$ (วินซิ่ง!)" % cash_gain, Vector2(220.0, 232.0), Color("#FACC15"), 12)

	if is_rival:
		_wave9_defeated = true
		_btn_steal_rival.visible = true
		_btn_bid_rival.visible = true
		_btn_wave9_share_fb.visible = true
		_btn_wave9_share_tg.visible = true
		_heal_player_wave_clear()
		var bounty_note: String = ""
		var active_wanted: Dictionary = SaveManager.get_active_wanted_poster()
		if not active_wanted.is_empty() and not SaveManager.is_self_wanted_poster(active_wanted):
			var b_res: Dictionary = NetworkService.claim_wanted_bounty(str(active_wanted.get("id", "")), "wave9")
			if bool(b_res.get("ok", false)):
				bounty_note = " + ล่าค่าหัว +%d$ +%dS!" % [int(b_res.get("cash_gained", 0)), int(b_res.get("shards_gained", 0))]
		if _combat_log_lbl != null:
			_combat_log_lbl.text = "ชนะคู่ปรับเวฟ 9! +%d$ +%d EXP (x2.5 EXP)%s" % [cash_gain, exp_gain, bounty_note]
		_spawn_wave(10)
		return
	elif is_boss:
		# Wave 10 Stage Boss ONLY: Stage-Specific Signature Loot Table!
		var boss_loot: Dictionary = ConfigManager.roll_stage_boss_loot(cur_stage)
		var boss_stone_grade: String = str(boss_loot.get("enhance_stone_grade", zone_stone_grade))
		var boss_stone_amt: int = maxi(int(boss_loot.get("enhance_stone_amount", 1)), 1)
		NetworkService.grant_enhance_stones(boss_stone_grade, boss_stone_amt, "boss")
		_spawn_floating_text("+%d หินตีบวกเกรด %s!" % [boss_stone_amt, boss_stone_grade], Vector2(180.0, 186.0), ConfigManager.get_rarity_color(boss_stone_grade), 14)

		# Patch N: First-Clear Boss Milestone Bonus (Stage 5, 10, 15, 20, 25, 30, 35, 40...) -> +20 Gems + 3 Zone Enhance Stones!
		var fc_res: Dictionary = SaveManager.claim_first_clear_boss_milestone(cur_stage)
		var fc_note: String = ""
		if bool(fc_res.get("claimed", false)):
			var fc_gems: int = int(fc_res.get("gems", 20))
			var fc_stones: int = int(fc_res.get("stones", 3))
			var fc_grade: String = str(fc_res.get("stone_grade", boss_stone_grade))
			fc_note = " + FIRST CLEAR! +%d Gems +%d หิน %s!" % [fc_gems, fc_stones, fc_grade]
			_spawn_floating_text("FIRST CLEAR Stage %d! +%dG +%d หิน %s!" % [cur_stage, fc_gems, fc_stones, fc_grade], Vector2(72.0, 146.0), COLOR_GOLD_BRIGHT, 16, 2.2)
			_play_golden_flash()

		var shard_note_parts: PackedStringArray = PackedStringArray()
		var total_item_shards_gained: int = 0
		for sh_v in boss_loot.get("shard_drops", []):
			if sh_v is Dictionary:
				var sh: Dictionary = sh_v as Dictionary
				var iid: String = str(sh.get("item_id", ""))
				var amt: int = maxi(int(sh.get("amount", 1)), 1)
				if not iid.is_empty():
					SaveManager.add_item_shards(iid, amt)
					total_item_shards_gained += amt
					shard_note_parts.append("+%d เศษ %s" % [amt, str(sh.get("item_name", iid))])

		var bonus_note: String = ""
		var full_drop: Dictionary = boss_loot.get("full_item", {}) as Dictionary
		if not full_drop.is_empty():
			NetworkService.grant_item_to_player(full_drop, "boss")
			var drop_rar: String = str(full_drop.get("rarity", "C")).to_upper()
			bonus_note = " + ของเต็ม [%s] %s!" % [drop_rar, str(full_drop.get("name_th", full_drop.get("name", "")))]
			if drop_rar in ["A", "S", "LEGEND", "MYTHIC"] and vfx != null and vfx.has_method("open_reveal_cutscene"):
				var is_rare_am: bool = (str(full_drop.get("category", "")) == "amulet" and drop_rar in ["S", "LEGEND", "MYTHIC"])
				vfx.call("open_reveal_cutscene", {
					"source": "boss_drop",
					"rarity": drop_rar,
					"title": "[%s] %s" % [drop_rar, str(full_drop.get("name_th", full_drop.get("name", "")))],
					"detail": str(full_drop.get("passive_desc_th", "ดรอปจากบอสประจำ Stage!")),
					"icon_path": str(full_drop.get("icon_path", "")),
					"amulet_chain_item": full_drop.duplicate(true) if is_rare_am else {},
				})

		_last_boss_loot_record = boss_loot.duplicate(true)
		_last_boss_loot_record["total_shards_gained"] = total_item_shards_gained
		_last_boss_loot_record["had_full_item"] = not full_drop.is_empty()
		_last_boss_loot_record["first_clear_milestone"] = fc_res.duplicate(true)

		# Celebratory Boss Loot Chest / Popup Burst!
		if vfx != null and vfx.has_method("show_boss_loot_burst"):
			vfx.call("show_boss_loot_burst", boss_loot)
		_play_sfx("gacha_ssr")

		# Progress Daily Quest ("ปราบบอสด่าน 1 ตัว")
		SaveManager.progress_daily_quest("dq_boss", 1)

		_wave9_is_boss_retry = false
		_wave1_ko_streak = 0
		if bool(passives.get("stage_clear_vespa", false)):
			_spawn_vespa_stage_clear_flex()

		var auto_boss: bool = SaveManager.is_auto_boss_farm_enabled()
		var is_replaying_old: bool = cur_stage < SaveManager.get_highest_unlocked_stage()
		var sh_summary: String = ", ".join(shard_note_parts) if not shard_note_parts.is_empty() else "+1 เศษไอเทม"

		if auto_boss:
			# Auto-Boss Farm ON: stay on selected Stage and immediately challenge Boss again!
			_heal_player_wave_clear()
			if _combat_log_lbl != null:
				_combat_log_lbl.text = "ฟาร์มบอส Stage %d สำเร็จ! (%s • +%d หิน %s%s%s)" % [cur_stage, sh_summary, boss_stone_amt, boss_stone_grade, bonus_note, fc_note]
			_spawn_wave(10)
			return
		elif is_replaying_old:
			# Replaying an older stage without Auto-Boss -> stay on selected Stage (Wave 1) without overwriting highest_stage!
			_heal_player_wave_clear()
			if _combat_log_lbl != null:
				_combat_log_lbl.text = "ปราบบอส Stage %d! (%s • +%d หิน %s%s%s)" % [cur_stage, sh_summary, boss_stone_amt, boss_stone_grade, bonus_note, fc_note]
			_spawn_wave(1)
			return
		else:
			_boss_farm_mode = false
			NetworkService.set_boss_farm_mode(false)
			_refresh_boss_farm_ui()
			var adv_res: Dictionary = NetworkService.advance_stage()
			var new_st: int = int(adv_res.get("stage", SaveManager.get_current_stage()))
			if _combat_log_lbl != null:
				_combat_log_lbl.text = "ปราบบอส! ขึ้น Stage %d (%s • +%d หิน %s%s%s)" % [new_st, sh_summary, boss_stone_amt, boss_stone_grade, bonus_note, fc_note]
			_spawn_wave(1)
			return
	else:
		# Regular Wave 1–8 kill (ignore boss-summoned helpers for quota if on Wave 10)
		if _current_wave <= 8:
			_wave_killed_count += 1
			if _wave_killed_count >= _wave_quota:
				_heal_player_wave_clear()
				var next_w: int = _current_wave + 1
				# Patch F: In Boss Farm Mode ("ฟาร์มซอยหาทุน"), loop Waves 1–8 safely!
				if _boss_farm_mode and next_w >= 9:
					next_w = 1
				_spawn_wave(next_w)
				return
			elif _active_enemies.is_empty() and _wave_spawned_count < _wave_quota:
				# Killed fast -> spawn next enemy right away to stay snappy 1v1!
				_swarm_spawn_timer = _swarm_spawn_interval
				var nxt_fast: Dictionary = _pick_enemy_for_stage(SaveManager.get_current_stage())
				if _spawn_swarm_enemy_entity(nxt_fast, false, false):
					_wave_spawned_count += 1

	_sync_primary_enemy_vars()
	_refresh_combat_ui()


func open_stage_selector_modal() -> Control:
	if _stage_selector_modal == null or not is_instance_valid(_stage_selector_modal):
		_stage_selector_layer = CanvasLayer.new()
		_stage_selector_layer.name = "StageSelectorModalLayer"
		_stage_selector_layer.layer = 102
		get_tree().root.add_child(_stage_selector_layer)
		var scr: GDScript = load("res://scenes/soi_patrol/stage_selector_modal.gd") as GDScript
		if scr != null:
			_stage_selector_modal = scr.new() as Control
			_stage_selector_layer.add_child(_stage_selector_modal)
			if _stage_selector_modal.has_signal("stage_selected"):
				_stage_selector_modal.connect("stage_selected", Callable(self, "_on_stage_selected_from_modal"))
	if _stage_selector_modal != null and _stage_selector_modal.has_method("open_modal"):
		_stage_selector_modal.call("open_modal")
	return _stage_selector_modal


func get_stage_selector_modal() -> Control:
	return _stage_selector_modal


func _on_stage_selected_from_modal(stage_num: int) -> void:
	_boss_farm_mode = false
	NetworkService.set_boss_farm_mode(false)
	_apply_stage_background(stage_num, true)
	_refresh_boss_farm_ui()
	_spawn_wave(10 if SaveManager.is_auto_boss_farm_enabled() else 1)
	_refresh_combat_ui()


func _on_toggle_auto_boss_farm() -> void:
	_play_sfx("ui_click")
	var next_on: bool = not SaveManager.is_auto_boss_farm_enabled()
	SaveManager.set_auto_boss_farm_enabled(next_on)
	_refresh_auto_boss_farm_btn()
	if next_on and _current_wave != 10:
		_boss_farm_mode = false
		NetworkService.set_boss_farm_mode(false)
		_spawn_wave(10)


func _refresh_auto_boss_farm_btn() -> void:
	if _btn_auto_boss_farm == null or not is_instance_valid(_btn_auto_boss_farm):
		return
	var on: bool = SaveManager.is_auto_boss_farm_enabled()
	_btn_auto_boss_farm.text = "Auto-บอส:ON" if on else "Auto-บอส"
	UIStyle2499.apply_button(_btn_auto_boss_farm, "green" if on else "dark_wood", 10)


func get_last_wave_drop_record() -> Dictionary:
	return _last_wave_drop_record.duplicate(true)


func get_last_boss_loot_record() -> Dictionary:
	return _last_boss_loot_record.duplicate(true)


func _heal_player_wave_clear() -> void:
	_refresh_player_max_hp(false)
	var heal_amt: float = round(_player_max_hp * 0.15)
	_player_hp = minf(_player_hp + heal_amt, _player_max_hp)
	_update_player_hp_ui()
	EventBus.player_hp_changed.emit(_player_hp, _player_max_hp)
	_spawn_floating_text("+%.0f HP (+15%%)" % heal_amt, _player_base_pos + Vector2(-24.0, -70.0), Color("#4ade80"), 12)


func _on_reroll_rival_pressed() -> void:
	if _wave9_reroll_cd > 0.0:
		return
	var cfg: Dictionary = ConfigManager.get_wave9_rival_config()
	_wave9_reroll_cd = float(cfg.get("reroll_cd_sec", 30.0))
	_clear_active_enemies()
	_wave9_rival_data = SaveManager.pick_wave9_rival_snapshot(-1, _wave9_is_boss_retry)
	_spawn_swarm_enemy_entity(_wave9_rival_data, false, true)
	_refresh_combat_ui()


func _refresh_combat_ui() -> void:
	if _combat_enemy_name_lbl == null:
		return
	var stage_num: int = SaveManager.get_current_stage()
	if _current_wave <= 8:
		var farm_tag: String = " [ฟาร์มซอย]" if _boss_farm_mode else ""
		_combat_header_lbl.text = "Stage %d-%d%s (%d/%d)" % [stage_num, _current_wave, farm_tag, _wave_killed_count, _wave_quota]
		_combat_boss_timer_lbl.text = "HP %.0f/%.0f | ฝูง %d/%d" % [maxf(_player_hp, 0.0), _player_max_hp, _active_enemies.size(), _max_active_enemies]
	var front: Dictionary = _get_front_enemy()
	if front.is_empty():
		_combat_enemy_name_lbl.text = "กำลังรอศัตรูวิ่งเข้าซอย..."
		_combat_enemy_hp_bar.value = 0.0
		var m_lbl_e: Label = _combat_enemy_hp_bar.get_node_or_null("HpTextLabel") as Label
		if m_lbl_e != null:
			m_lbl_e.text = ""
	else:
		var f_hp: float = float(front.get("hp", 0.0))
		var f_max: float = maxf(float(front.get("max_hp", 1.0)), 1.0)
		_combat_enemy_name_lbl.text = "%s%s" % [
			str(front.get("name", "")),
			("  +%d ตัวรุม!" % (_active_enemies.size() - 1)) if _active_enemies.size() > 1 else "",
		]
		_combat_enemy_hp_bar.max_value = f_max
		_combat_enemy_hp_bar.value = f_hp
		var m_lbl: Label = _combat_enemy_hp_bar.get_node_or_null("HpTextLabel") as Label
		if m_lbl != null:
			m_lbl.text = format_hp_pair(f_hp, f_max)
	_update_player_hp_ui()
	_refresh_boss_farm_ui()


# --- Public Helpers for Patch E Headless Verification ---

func get_active_enemy_count() -> int:
	return _active_enemies.size()


func get_max_active_enemies() -> int:
	return _max_active_enemies


func is_knocked_out() -> bool:
	return _is_knocked_out


func get_knockout_remaining() -> float:
	return maxf(_knockout_timer, 0.0)


func get_player_hp() -> float:
	return _player_hp


func get_player_max_hp() -> float:
	return _player_max_hp


func force_spawn_swarm_enemy() -> bool:
	return _spawn_swarm_enemy_entity(_pick_enemy_for_stage(SaveManager.get_current_stage()), false, false)


func tick_combat_for_test(delta: float) -> void:
	_tick_patch_c_idle_combat(delta)
	_tick_patch_f_systems(delta)


# ==============================================================================
# PATCH F: Steal Timing Bar, Perfect Counter QTE, 5-Member Gang Crew Sprites,
# Leave/Fight Boss Mode ("ฟาร์มซอยหาทุน"), and Passing Bonus Cart
# ==============================================================================

const STEAL_TIMING_MODAL_SCENE: PackedScene = preload("res://scenes/soi_patrol/steal_timing_modal.tscn")
const PASSING_CART_MIN_SEC := 60.0
const PASSING_CART_MAX_SEC := 90.0

var _steal_timing_modal: Control = null

# Perfect Counter QTE ([!] สวนเลย!)
var _btn_perfect_counter: Button = null
var _qte_active: bool = false
var _qte_timer: float = 0.0
var _qte_target_ent: Dictionary = {}
var _qte_pending_dmg: float = 0.0

# Boss Farm Mode glowing stage button ([ท้าชนบอส Stage X])
var _btn_stage_challenge_boss: Button = null

# Visible 5-Member Gang Crew mini-sprites behind player
var _crew_sprites_root: Node2D = null
var _crew_sprite_nodes: Array[Node2D] = []
var _crew_timers: Dictionary = {
	"crew_oliang_kid": 0.0,
	"crew_somtum_auntie": 0.0,
	"crew_tech_student": 0.0,
	"crew_win_moto": 0.0,
	"crew_fortune_teller": 0.0,
}
var _crew_bob_phase: float = 0.0
var _armor_break_sec: float = 0.0
var _armor_break_pct: float = 0.20

# Passing Bonus Cart & Animated Event Entities (นกพิราบ / ตำรวจ / รถซาเล้ง) + Fire-Fist Buff
var _btn_passing_cart: Button = null
var _passing_events_root: Node2D = null
var _event_actors: Dictionary = {}
var _passing_cart_active: bool = false
var _passing_cart_cooldown: float = 42.0
var _passing_cart_x: float = 560.0
var _passing_cart_type: String = "saleng"
var _passing_cart_reward_panel: PanelContainer = null
var _passing_cart_reward_lbl: Label = null
var _btn_passing_cart_share: Button = null
var _last_cart_reward_type: String = ""
var _active_cart_token: String = ""
var _last_cart_claim_token: String = ""
var _cart_banner_timer: float = 0.0
var _fire_fist_sec: float = 0.0


func _setup_patch_f_systems() -> void:
	# 1. Steal Timing Modal
	if STEAL_TIMING_MODAL_SCENE != null:
		_steal_timing_modal = STEAL_TIMING_MODAL_SCENE.instantiate() as Control
		add_child(_steal_timing_modal)
		if _steal_timing_modal.has_signal("timing_completed"):
			_steal_timing_modal.connect("timing_completed", Callable(self, "_on_steal_timing_completed"))

	var overlay: Control = get_node_or_null("%StageOverlay") as Control
	if overlay != null:
		# 2. Perfect Counter QTE button ([!] สวนเลย!)
		_btn_perfect_counter = Button.new()
		_btn_perfect_counter.name = "BtnPerfectCounter"
		_btn_perfect_counter.visible = false
		_btn_perfect_counter.text = "[!] สวนเลย!"
		_btn_perfect_counter.custom_minimum_size = Vector2(156, 48)
		_btn_perfect_counter.position = Vector2(180.0, 148.0)
		_btn_perfect_counter.add_theme_font_size_override("font_size", 18)
		_style_button(_btn_perfect_counter, Color("#dc2626"), Color("#fde047"), COLOR_CREAM)
		_btn_perfect_counter.pressed.connect(trigger_perfect_counter)
		overlay.add_child(_btn_perfect_counter)

		# 3. Glowing golden [ท้าชนบอส Stage X] button on top of combat viewport
		_btn_stage_challenge_boss = Button.new()
		_btn_stage_challenge_boss.name = "BtnStageChallengeBoss"
		_btn_stage_challenge_boss.visible = false
		_btn_stage_challenge_boss.custom_minimum_size = Vector2(216, 40)
		_btn_stage_challenge_boss.position = Vector2(150.0, 4.0)
		UIStyle2499.apply_button(_btn_stage_challenge_boss, "gold", 15)
		_btn_stage_challenge_boss.pressed.connect(challenge_stage_boss)
		overlay.add_child(_btn_stage_challenge_boss)

		# 4. Patch J: Keep legacy plain text-only floating buttons hidden; animated event entities attach their own sprite+badge
		if active_event_button != null:
			active_event_button.visible = false

		# 4b. Passing Cart reward toast with optional Share for x2
		_passing_cart_reward_panel = PanelContainer.new()
		_passing_cart_reward_panel.visible = false
		_passing_cart_reward_panel.position = Vector2(56.0, 92.0)
		_passing_cart_reward_panel.custom_minimum_size = Vector2(404, 40)
		_passing_cart_reward_panel.add_theme_stylebox_override("panel", _make_box(Color("#7c2d12"), Color("#fde047"), 8, 2))
		overlay.add_child(_passing_cart_reward_panel)
		var cr_row := HBoxContainer.new()
		cr_row.add_theme_constant_override("separation", 6)
		_passing_cart_reward_panel.add_child(cr_row)
		_passing_cart_reward_lbl = Label.new()
		_passing_cart_reward_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_passing_cart_reward_lbl.add_theme_font_size_override("font_size", 11)
		_passing_cart_reward_lbl.add_theme_color_override("font_color", COLOR_CREAM)
		_passing_cart_reward_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cr_row.add_child(_passing_cart_reward_lbl)
		_btn_passing_cart_share = Button.new()
		_btn_passing_cart_share.text = "แชร์รับ x2!"
		_btn_passing_cart_share.custom_minimum_size = Vector2(88, 28)
		_btn_passing_cart_share.add_theme_font_size_override("font_size", 11)
		_style_button(_btn_passing_cart_share, Color("#1877f2"), Color("#fde047"), COLOR_CREAM)
		_btn_passing_cart_share.pressed.connect(_on_passing_cart_share_x2)
		cr_row.add_child(_btn_passing_cart_share)

	# 5. Visible 3+2 Squad (NPC Crew + Hired Mercenaries) & Animated Passing Event Layer
	var chars_layer: Node2D = player_avatar.get_parent() as Node2D if player_avatar != null else passerby_root
	if chars_layer != null:
		_crew_sprites_root = Node2D.new()
		_crew_sprites_root.name = "GangCrewSpritesRoot"
		_crew_sprites_root.z_index = 2
		chars_layer.add_child(_crew_sprites_root)

		_passing_events_root = Node2D.new()
		_passing_events_root.name = "AnimatedPassingEventsRoot"
		_passing_events_root.z_index = 3
		chars_layer.add_child(_passing_events_root)

	if not EventBus.gang_crew_changed.is_connected(_on_gang_crew_changed):
		EventBus.gang_crew_changed.connect(_on_gang_crew_changed)
	if not EventBus.mercenaries_changed.is_connected(_on_mercenaries_changed):
		EventBus.mercenaries_changed.connect(_on_mercenaries_changed)

	_boss_farm_mode = SaveManager.is_boss_farm_mode()
	_passing_cart_cooldown = randf_range(PASSING_CART_MIN_SEC, PASSING_CART_MAX_SEC)
	_sync_gang_crew_sprites()
	_refresh_boss_farm_ui()


func _tick_patch_f_systems(delta: float) -> void:
	if _fire_fist_sec > 0.0:
		_fire_fist_sec = maxf(_fire_fist_sec - delta, 0.0)
	if _armor_break_sec > 0.0:
		_armor_break_sec = maxf(_armor_break_sec - delta, 0.0)
	if _cart_banner_timer > 0.0:
		_cart_banner_timer -= delta
		if _cart_banner_timer <= 0.0 and _passing_cart_reward_panel != null:
			_passing_cart_reward_panel.visible = false

	_tick_perfect_counter_qte(delta)
	_tick_gang_crew_combat(delta)
	_tick_passing_bonus_cart(delta)
	_tick_animated_event_actors(delta)


# --- Perfect Counter QTE ([!] สวนเลย!) ---

func _start_perfect_counter_qte(ent: Dictionary, pending_dmg: float) -> void:
	_qte_active = true
	_qte_timer = 1.0
	_qte_target_ent = ent
	_qte_pending_dmg = pending_dmg
	var visual: Node2D = ent.get("visual", null) as Node2D
	if visual != null and is_instance_valid(visual):
		visual.modulate = Color(2.2, 0.55, 0.35, 1.0)
	_spawn_floating_text("ระวังท่าหนัก!", Vector2(float(ent.get("x", 320.0)) - 38.0, FRONT_LANE_Y - 108.0), Color("#f97316"), 15, 1.0)
	if _btn_perfect_counter != null:
		_btn_perfect_counter.visible = true
		_btn_perfect_counter.text = "[!] สวนเลย! (1.0s)"
	_play_sfx("bell")


func _cancel_perfect_counter_qte() -> void:
	_qte_active = false
	_qte_timer = 0.0
	if not _qte_target_ent.is_empty():
		var visual: Node2D = _qte_target_ent.get("visual", null) as Node2D
		if visual != null and is_instance_valid(visual):
			visual.modulate = Color.WHITE
	_qte_target_ent = {}
	if _btn_perfect_counter != null:
		_btn_perfect_counter.visible = false


func _tick_perfect_counter_qte(delta: float) -> void:
	if not _qte_active:
		return
	_qte_timer -= delta
	if _btn_perfect_counter != null:
		_btn_perfect_counter.text = "[!] สวนเลย! (%.1fs)" % maxf(_qte_timer, 0.0)
		var pulse: float = 1.0 + sin(_qte_timer * 24.0) * 0.07
		_btn_perfect_counter.scale = Vector2(pulse, pulse)
	if _qte_timer <= 0.0:
		var ent_copy: Dictionary = _qte_target_ent
		var dmg_copy: float = _qte_pending_dmg
		_cancel_perfect_counter_qte()
		if not ent_copy.is_empty() and not bool(ent_copy.get("dying", false)):
			apply_incoming_damage(dmg_copy, true, false)


func trigger_perfect_counter() -> Dictionary:
	if not _qte_active:
		return {"ok": false, "reason": "no_qte_active"}
	var target: Dictionary = _qte_target_ent if not _qte_target_ent.is_empty() else _get_front_enemy()
	_cancel_perfect_counter_qte()
	if target.is_empty():
		return {"ok": false, "reason": "no_target"}

	var pwr: int = maxi(int(SaveManager.computed_stats.get("PWR", 1)), 1)
	var base_dmg: float = float(SaveManager.computed_stats.get("base_dmg", 12 + pwr * 3))
	var counter_dmg: float = base_dmg * 3.0
	if _fire_fist_sec > 0.0:
		counter_dmg *= 1.60

	_play_player_lunge()
	_trigger_screen_shake(9.0, 0.24)
	_play_sfx("crit_hit")
	var vfx: Node = get_node_or_null("/root/VfxManager")
	if vfx != null:
		if vfx.has_method("trigger_hitstop"):
			vfx.call("trigger_hitstop", 0.04)
		if vfx.has_method("play_screen_flash"):
			vfx.call("play_screen_flash", Color("#fde047"), 0.50, 0.26)
		if vfx.has_method("spawn_shockwave_ring") and _enemies_root != null:
			vfx.call("spawn_shockwave_ring", _enemies_root, Vector2(float(target.get("x", 300.0)), FRONT_LANE_Y - 22.0), Color("#fde047"), 145.0)

	# Heavy knockback + brief stun
	target["x"] = minf(float(target.get("x", 300.0)) + 48.0, 480.0)
	_enemy_stun_sec = maxf(_enemy_stun_sec, 1.2)
	_spawn_floating_text("สวนหมัดเทพ! 3x!", Vector2(140.0, 148.0), Color("#fde047"), 24, 1.5)
	var tname: String = str(target.get("name", "บอส"))
	_apply_damage_to_entity(target, counter_dmg, "สวนหมัดเทพ! (3x Crit Counter) -%.0f!" % counter_dmg, true, true)
	EventBus.perfect_counter_triggered.emit(counter_dmg, tname)
	return {"ok": true, "damage": counter_dmg, "target": tname}


func trigger_perfect_counter_window_for_test() -> bool:
	var target: Dictionary = _get_front_enemy()
	if target.is_empty():
		return false
	_start_perfect_counter_qte(target, float(target.get("atk_dmg", 20.0)) * 1.45)
	return _qte_active


# --- Leave Boss / Fight Boss Mode ("ฟาร์มซอยหาทุน" + [ท้าชนบอส Stage X]) ---

func enter_boss_farm_mode(reason_msg: String = "") -> void:
	_boss_farm_mode = true
	_wave9_is_boss_retry = true
	NetworkService.set_boss_farm_mode(true)
	if _combat_log_lbl != null and not reason_msg.is_empty():
		_combat_log_lbl.text = reason_msg
	_refresh_boss_farm_ui()
	_spawn_wave(1)


func challenge_stage_boss() -> void:
	_boss_farm_mode = false
	NetworkService.set_boss_farm_mode(false)
	_refresh_boss_farm_ui()
	_spawn_wave(10)


func is_boss_farm_mode() -> bool:
	return _boss_farm_mode


func _refresh_boss_farm_ui() -> void:
	var st: int = SaveManager.get_current_stage()
	if _btn_stage_challenge_boss != null:
		_btn_stage_challenge_boss.visible = _boss_farm_mode
		_btn_stage_challenge_boss.text = "[ท้าชนบอส Stage %d]" % st
	if _btn_retry_boss != null:
		_btn_retry_boss.visible = false


# --- Patch F / Patch J: 3+2 Squad (3 Active NPC Crew + 2 Hired Soi Mercenaries) & Forward-Dash Attacks ---

var _merc_timers: Dictionary = {}
var _rival_merc_outbid_timer: float = 120.0


func _on_gang_crew_changed(_crew_state: Dictionary) -> void:
	_sync_gang_crew_sprites()


func _on_mercenaries_changed(_hired_mercs: Array) -> void:
	_sync_gang_crew_sprites()


func _sync_gang_crew_sprites() -> void:
	if _crew_sprites_root == null:
		return
	for ch in _crew_sprites_root.get_children():
		if ch.has_meta("attack_tween"):
			var old_tw: Tween = ch.get_meta("attack_tween") as Tween
			if old_tw != null and old_tw.is_valid():
				old_tw.kill()
		ch.queue_free()
	_crew_sprite_nodes.clear()

	# Clean 2-Row Staggered Semi-Circle Formation behind player (mathematically zero label overlap!)
	# Slots 0-2: Up to 3 Deployed NPC Crew | Slots 3-4: Up to 2 Hired Soi Mercenaries
	var squad_slots: Array[Dictionary] = [
		{"offset": Vector2(-42.0, 24.0), "z": 3},   # Slot 0: NPC 1 (Front-Lower)
		{"offset": Vector2(-42.0, -38.0), "z": 1},  # Slot 1: NPC 2 (Front-Upper)
		{"offset": Vector2(-116.0, 24.0), "z": 3},  # Slot 2: NPC 3 (Rear-Lower)
		{"offset": Vector2(-116.0, -62.0), "z": 1}, # Slot 3: Merc 1 (Rear-Upper)
		{"offset": Vector2(-80.0, -10.0), "z": 2},  # Slot 4: Merc 2 (Mid-Center Staggered)
	]
	var crew_looks: Dictionary = {
		"crew_oliang_kid": {"gender": "male", "face": "face_base_03", "hair": "hair_base_04", "style": "ranged"},
		"crew_somtum_auntie": {"gender": "female", "face": "face_base_08", "hair": "hair_base_09", "style": "ranged"},
		"crew_tech_student": {"gender": "male", "face": "face_base_02", "hair": "hair_base_02", "style": "melee"},
		"crew_win_moto": {"gender": "male", "face": "face_base_01", "hair": "hair_base_03", "style": "melee"},
		"crew_fortune_teller": {"gender": "female", "face": "face_base_06", "hair": "hair_base_14", "style": "ranged"},
	}

	# 1. Spawn up to 3 actively deployed NPC Crew
	var deployed_npcs: Array[Dictionary] = SaveManager.get_deployed_crew_members()
	for i in range(mini(deployed_npcs.size(), 3)):
		var info: Dictionary = deployed_npcs[i]
		var cid: String = str(info.get("id", ""))
		var slot_cfg: Dictionary = squad_slots[i]
		var mini := Node2D.new()
		mini.name = "SquadNpc_%s" % cid
		mini.position = _player_base_pos + (slot_cfg["offset"] as Vector2)
		mini.z_index = int(slot_cfg["z"])
		mini.set_meta("base_pos", mini.position)
		mini.set_meta("home_z", mini.z_index)
		mini.set_meta("crew_id", cid)
		mini.set_meta("unit_kind", "npc")
		mini.set_meta("attacking", false)

		var look: Dictionary = crew_looks.get(cid, {"gender": "male", "face": "face_base_01", "hair": "hair_base_01", "style": "ranged"})
		mini.set_meta("combat_style", str(look.get("style", "ranged")))

		var vfx_c: Node = get_node_or_null("/root/VfxManager")
		if vfx_c != null and vfx_c.has_method("spawn_ground_shadow"):
			vfx_c.call("spawn_ground_shadow", mini, Vector2(0.0, 22.0), 15.0, 5.0)

		var tint_col: Color = Color(str(info.get("tint", "#f59e0b")))
		if KUNIO_AVATAR_SCENE != null:
			var av: Node2D = KUNIO_AVATAR_SCENE.instantiate() as Node2D
			av.name = "CrewKunioAvatar"
			av.scale = Vector2(0.42, 0.42)
			mini.add_child(av)
			var crew_state: Dictionary = {
				"gender": str(look.get("gender", "male")),
				"tier": 1,
				"base_face_id": str(look.get("face", "face_base_01")),
				"base_hair_id": str(look.get("hair", "hair_base_01")),
				"body_parts": {"tattoo": null},
				"equipment": {},
				"custom_face_enabled": false,
			}
			if av.has_method("apply_from_state"):
				av.call("apply_from_state", crew_state)
			if av.has_method("play_walk"):
				av.call("play_walk")

		var tag := Label.new()
		tag.name = "SquadNameTag"
		tag.text = str(info.get("short_tag", "แก๊ง"))
		tag.position = Vector2(-29.0, -46.0)
		tag.size = Vector2(58.0, 14.0)
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag.add_theme_font_size_override("font_size", 8)
		tag.add_theme_color_override("font_color", tint_col.lightened(0.35))
		tag.add_theme_color_override("font_outline_color", Color("#111827"))
		tag.add_theme_constant_override("outline_size", 3)
		mini.add_child(tag)

		_crew_sprites_root.add_child(mini)
		_crew_sprite_nodes.append(mini)

	# 2. Spawn up to 2 Bidding Hired Soi Mercenaries (Slots 3 & 4)
	var hired_mercs: Array[Dictionary] = NetworkService.get_hired_mercenaries()
	for j in range(mini(hired_mercs.size(), 2)):
		var m: Dictionary = hired_mercs[j]
		var mid: String = str(m.get("id", ""))
		var mname: String = str(m.get("name", mid))
		var short_name: String = mname.split(" ")[0] if mname.contains(" ") else mname
		var slot_cfg: Dictionary = squad_slots[3 + j]
		var mini := Node2D.new()
		mini.name = "SquadMerc_%s" % mid
		mini.position = _player_base_pos + (slot_cfg["offset"] as Vector2)
		mini.z_index = int(slot_cfg["z"])
		mini.set_meta("base_pos", mini.position)
		mini.set_meta("home_z", mini.z_index)
		mini.set_meta("crew_id", mid)
		mini.set_meta("unit_kind", "mercenary")
		mini.set_meta("combat_style", str(m.get("combat_style", "melee")))
		mini.set_meta("attacking", false)

		var vfx_m: Node = get_node_or_null("/root/VfxManager")
		if vfx_m != null and vfx_m.has_method("spawn_ground_shadow"):
			vfx_m.call("spawn_ground_shadow", mini, Vector2(0.0, 22.0), 16.0, 5.5)

		# Golden aura ring under Bidding Mercenary so they stand out in formation
		var m_ring := Line2D.new()
		m_ring.name = "MercGoldAura"
		var mr_pts: PackedVector2Array = PackedVector2Array()
		for seg in range(19):
			var ang: float = (TAU * float(seg)) / 18.0
			mr_pts.append(Vector2(cos(ang) * 18.0, 22.0 + sin(ang) * 6.0))
		m_ring.points = mr_pts
		m_ring.width = 2.0
		m_ring.default_color = Color("#FACC15")
		mini.add_child(m_ring)

		if KUNIO_AVATAR_SCENE != null:
			var av: Node2D = KUNIO_AVATAR_SCENE.instantiate() as Node2D
			av.name = "MercKunioAvatar"
			av.scale = Vector2(0.44, 0.44)
			mini.add_child(av)
			var w_def: Dictionary = ConfigManager.get_equipment_catalog_item(str(m.get("weapon_id", "")))
			var d_def: Dictionary = ConfigManager.get_equipment_catalog_item(str(m.get("drip_id", "")))
			var merc_state: Dictionary = {
				"gender": str(m.get("gender", "male")),
				"tier": int(m.get("tier", 3)),
				"base_face_id": str(m.get("base_face_id", "face_base_01")),
				"base_hair_id": str(m.get("base_hair_id", "hair_base_01")),
				"body_parts": {"tattoo": null},
				"equipment": {"weapon": w_def, "drip": d_def},
				"custom_face_enabled": false,
			}
			if av.has_method("apply_from_state"):
				av.call("apply_from_state", merc_state)
			if av.has_method("play_walk"):
				av.call("play_walk")

		# Golden [รับจ้าง] name tag
		var tag := Label.new()
		tag.name = "SquadNameTag"
		tag.text = "[รับจ้าง] %s" % short_name
		tag.position = Vector2(-38.0, -48.0)
		tag.size = Vector2(76.0, 14.0)
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag.add_theme_font_size_override("font_size", 8)
		tag.add_theme_color_override("font_color", Color("#FDE047"))
		tag.add_theme_color_override("font_outline_color", Color("#7C2D12"))
		tag.add_theme_constant_override("outline_size", 3)
		mini.add_child(tag)

		_crew_sprites_root.add_child(mini)
		_crew_sprite_nodes.append(mini)

	_refresh_street_merc_pill(hired_mercs.size())


var _btn_street_merc_pill: Button = null


func _refresh_street_merc_pill(hired_count: int) -> void:
	var overlay: Control = get_node_or_null("%StageOverlay") as Control
	if overlay == null:
		return
	if _btn_street_merc_pill == null or not is_instance_valid(_btn_street_merc_pill):
		_btn_street_merc_pill = Button.new()
		_btn_street_merc_pill.name = "BtnStreetMercPill"
		_btn_street_merc_pill.z_index = 24
		_btn_street_merc_pill.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		_btn_street_merc_pill.offset_left = 8.0
		_btn_street_merc_pill.offset_top = -32.0
		_btn_street_merc_pill.offset_right = 114.0
		_btn_street_merc_pill.offset_bottom = -6.0
		_btn_street_merc_pill.add_theme_stylebox_override("normal", UIStyle2499.make_arcade_box(Color(0.27, 0.11, 0.02, 0.88), Color("#FACC15"), 10, 2, 2, 2, 2, 6.0, 2.0, 6.0, 2.0, Vector2(1, 1), Color("#111111")))
		_btn_street_merc_pill.add_theme_stylebox_override("hover", UIStyle2499.make_arcade_box(Color(0.47, 0.21, 0.06, 0.95), Color("#FDE047"), 10, 2, 2, 2, 2, 6.0, 2.0, 6.0, 2.0, Vector2(1, 1), Color("#111111")))
		_btn_street_merc_pill.add_theme_stylebox_override("pressed", UIStyle2499.make_arcade_box(Color(0.57, 0.26, 0.06, 0.95), Color("#FEF08A"), 10, 2, 2, 2, 2, 6.0, 2.0, 6.0, 2.0, Vector2(1, 1), Color("#111111")))
		_btn_street_merc_pill.add_theme_font_size_override("font_size", 11)
		_btn_street_merc_pill.add_theme_color_override("font_color", Color("#FDE047"))
		_btn_street_merc_pill.add_theme_color_override("font_outline_color", Color("#111111"))
		_btn_street_merc_pill.add_theme_constant_override("outline_size", 2)
		_btn_street_merc_pill.pressed.connect(func() -> void:
			_play_sfx("ui_click")
			EventBus.open_character_subtab_requested.emit("crew_bidding")
		)
		overlay.add_child(_btn_street_merc_pill)
	_btn_street_merc_pill.text = "[มือปืน %d/2]" % hired_count
	_btn_street_merc_pill.visible = (hired_count == 0)


func get_visible_crew_sprite_count() -> int:
	return _crew_sprite_nodes.size()


func get_visible_squad_breakdown() -> Dictionary:
	var npc_cnt: int = 0
	var merc_cnt: int = 0
	var tag_rects: Array[Rect2] = []
	for n in _crew_sprite_nodes:
		if not is_instance_valid(n):
			continue
		if str(n.get_meta("unit_kind", "npc")) == "mercenary":
			merc_cnt += 1
		else:
			npc_cnt += 1
		var lbl: Label = n.get_node_or_null("SquadNameTag") as Label
		if lbl != null:
			var bp: Vector2 = n.get_meta("base_pos", n.position) as Vector2
			tag_rects.append(Rect2(bp + lbl.position, lbl.size))
	return {
		"total": _crew_sprite_nodes.size(),
		"npc_count": npc_cnt,
		"mercenary_count": merc_cnt,
		"tag_rects": tag_rects,
	}


func _find_crew_sprite_node(crew_id: String) -> Node2D:
	for n in _crew_sprite_nodes:
		if is_instance_valid(n) and str(n.get_meta("crew_id", "")) == crew_id:
			return n
	return null


func _animate_crew_attack_pose(crew_id: String, is_melee_charger: bool = false, target_pos: Vector2 = Vector2.ZERO) -> Vector2:
	var node: Node2D = _find_crew_sprite_node(crew_id)
	if node == null:
		return _player_base_pos + Vector2(22.0, -20.0)
	var bp: Vector2 = node.get_meta("base_pos", _player_base_pos) as Vector2
	var home_z: int = int(node.get_meta("home_z", 2))

	# Cleanly kill any previous in-flight tween so unit never gets stuck off-position
	if node.has_meta("attack_tween"):
		var prev_tw: Tween = node.get_meta("attack_tween") as Tween
		if prev_tw != null and prev_tw.is_valid():
			prev_tw.kill()

	var front_x: float = target_pos.x if target_pos.x > 0.0 else 280.0
	var lunge_pos: Vector2 = Vector2(clampf(front_x - 36.0, _player_base_pos.x + 42.0, 392.0), FRONT_LANE_Y - 2.0) if is_melee_charger else Vector2(_player_base_pos.x + 28.0, bp.y - 10.0)

	node.set_meta("attacking", true)
	node.set_meta("last_attack_lunge_x", lunge_pos.x)
	node.z_index = 9 if is_melee_charger else 8

	var vfx: Node = get_node_or_null("/root/VfxManager")
	if vfx != null and vfx.has_method("spawn_dust_puff") and _crew_sprites_root != null:
		vfx.call("spawn_dust_puff", _crew_sprites_root, bp + Vector2(0.0, 18.0), 8 if is_melee_charger else 5)

	if DisplayServer.get_name() == "headless":
		# In headless tests record lunge pose cleanly and return to base_pos
		node.position = bp
		node.rotation_degrees = 0.0
		node.scale = Vector2.ONE
		node.z_index = home_z
		node.set_meta("attacking", false)
		return lunge_pos + Vector2(14.0, -18.0)

	var tw: Tween = create_tween()
	node.set_meta("attack_tween", tw)
	if is_melee_charger:
		# Melee / Charger: sprint forward to enemy with hop + slam squash, then dash cleanly back to formation
		tw.tween_property(node, "position", Vector2((bp.x + lunge_pos.x) * 0.5, minf(bp.y, lunge_pos.y) - 18.0), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(node, "rotation_degrees", 12.0, 0.09)
		tw.tween_property(node, "position", lunge_pos, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(node, "scale", Vector2(1.16, 0.88), 0.07)
		tw.tween_property(node, "scale", Vector2.ONE, 0.07)
		tw.tween_property(node, "position", bp, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(node, "rotation_degrees", 0.0, 0.20)
	else:
		# Ranged: brisk hop past player line, wind up & throw, then hop cleanly back to formation
		tw.tween_property(node, "position", lunge_pos, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(node, "rotation_degrees", -8.0, 0.06)
		tw.tween_property(node, "rotation_degrees", 10.0, 0.07)
		tw.tween_property(node, "position", bp, 0.19).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(node, "rotation_degrees", 0.0, 0.16)

	tw.tween_callback(func() -> void:
		if is_instance_valid(node):
			node.position = bp
			node.rotation_degrees = 0.0
			node.scale = Vector2.ONE
			node.z_index = home_z
			node.set_meta("attacking", false)
	)
	return lunge_pos + Vector2(14.0, -18.0)


func _refresh_enemy_status_icons(ent: Dictionary) -> void:
	var icon_nodes: Dictionary = ent.get("status_icon_nodes", {}) as Dictionary
	var st_map: Dictionary = ent.get("statuses", {}) as Dictionary
	if icon_nodes.is_empty():
		return
	for el_id in ["poison", "fire", "ice", "shock", "hex"]:
		var entry: Dictionary = icon_nodes.get(el_id, {}) as Dictionary
		var holder: Control = entry.get("holder", null) as Control
		var stack_lbl: Label = entry.get("stack_lbl", null) as Label
		if holder == null or not is_instance_valid(holder):
			continue
		var st_d: Dictionary = st_map.get(el_id, {}) as Dictionary
		var active: bool = float(st_d.get("sec", 0.0)) > 0.0
		if el_id == "ice" and float(st_d.get("freeze_sec", 0.0)) > 0.0:
			active = true
		if el_id == "shock" and float(st_d.get("stun_sec", 0.0)) > 0.0:
			active = true
		holder.visible = active
		if stack_lbl != null and is_instance_valid(stack_lbl):
			if el_id == "poison" and active:
				var stk: int = int(st_d.get("stacks", 1))
				stack_lbl.visible = stk > 1
				stack_lbl.text = "x%d" % stk
			else:
				stack_lbl.visible = false

	# Visual tint feedback on enemy sprite (Ice Freeze cyan tint / Poison green tint / Fire warm tint / Hex purple tint)
	var visual: Node2D = ent.get("visual", null) as Node2D
	if visual != null and is_instance_valid(visual) and not _qte_active:
		var ice_d: Dictionary = st_map.get("ice", {}) as Dictionary
		var fire_d: Dictionary = st_map.get("fire", {}) as Dictionary
		var poison_d: Dictionary = st_map.get("poison", {}) as Dictionary
		var hex_d: Dictionary = st_map.get("hex", {}) as Dictionary
		if float(ice_d.get("freeze_sec", 0.0)) > 0.0:
			visual.modulate = Color(0.58, 0.90, 1.38, 1.0)
		elif float(fire_d.get("sec", 0.0)) > 0.0:
			visual.modulate = Color(1.18, 0.86, 0.72, 1.0)
		elif float(poison_d.get("sec", 0.0)) > 0.0:
			visual.modulate = Color(0.78, 1.15, 0.78, 1.0)
		elif float(hex_d.get("sec", 0.0)) > 0.0:
			visual.modulate = Color(0.96, 0.78, 1.20, 1.0)
		elif float(ice_d.get("sec", 0.0)) > 0.0:
			visual.modulate = Color(0.80, 0.95, 1.15, 1.0)
		else:
			visual.modulate = Color.WHITE


func _spawn_crew_overhead_damage(source_id: String, dmg: float, suffix: String, col: Color) -> Label:
	if floating_text_layer == null or dmg < 1.0:
		return null
	var origin: Vector2 = _player_base_pos + Vector2(-46.0, 0.0)
	if source_id == "hired_merc" or source_id == "sidekick":
		if _sidekick_node != null and is_instance_valid(_sidekick_node):
			origin = _sidekick_node.position
	else:
		var crew_n: Node2D = _find_crew_sprite_node(source_id)
		if crew_n != null and is_instance_valid(crew_n):
			origin = crew_n.position
		else:
			origin = _player_base_pos + Vector2(-36.0, 0.0)

	var txt: String = ("-%.0f %s" % [dmg, suffix]).strip_edges()
	var pos := Vector2(origin.x - 30.0 + randf_range(-6.0, 6.0), origin.y - 78.0)
	var lbl := Label.new()
	lbl.name = "CrewDmgFloat_%s" % source_id
	lbl.text = txt
	lbl.position = pos
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color("#111111"))
	lbl.add_theme_constant_override("outline_size", 3)
	lbl.set_meta("crew_source_id", source_id)
	lbl.set_meta("crew_dmg_color", col)
	lbl.set_meta("crew_origin_pos", origin)
	floating_text_layer.add_child(lbl)

	var tw: Tween = create_tween()
	tw.tween_property(lbl, "position:y", pos.y - 34.0, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 0.55).set_delay(0.45)
	tw.tween_callback(lbl.queue_free)
	return lbl


func _tick_enemy_elemental_statuses(ent: Dictionary, delta: float) -> void:
	var st_map: Dictionary = ent.get("statuses", {}) as Dictionary
	if st_map.is_empty():
		return
	var changed: bool = false
	var ex: float = float(ent.get("x", 260.0))
	var ey: float = float(ent.get("y", FRONT_LANE_Y))

	# 1. Toxic Poison ("ท้องเสียเรื้อรัง"): deals % of Enemy Max HP per second (stacks up to 5x)
	if st_map.has("poison"):
		var pd: Dictionary = st_map["poison"] as Dictionary
		var p_sec: float = float(pd.get("sec", 0.0))
		if p_sec > 0.0:
			p_sec = maxf(p_sec - delta, 0.0)
			pd["sec"] = p_sec
			var p_acc: float = float(pd.get("tick_accum", 0.0)) + delta
			while p_acc >= 1.0:
				p_acc -= 1.0
				var max_hp_e: float = maxf(float(ent.get("max_hp", 100.0)), 1.0)
				var stacks: int = clampi(int(pd.get("stacks", 1)), 1, 5)
				var pct_per_stk: float = float(pd.get("pct_per_stack", 0.020))
				var p_dmg: float = maxf(round(max_hp_e * pct_per_stk * float(stacks)), 1.0)
				_spawn_crew_overhead_damage("crew_somtum_auntie", p_dmg, "พิษ", Color("#4ADE80"))
				_apply_damage_to_entity(ent, p_dmg, "พิษปลาร้า x%d! -%.0f" % [stacks, p_dmg], false, true, false, true, Color("#4ADE80"))
				if bool(ent.get("dying", false)) or not _active_enemies.has(ent):
					return
			pd["tick_accum"] = p_acc
			if p_sec <= 0.0:
				st_map.erase("poison")
				changed = true

	# 2. Burn + Armor Melt ("ตูดไฟลุก"): heavy Fire DoT per second + +35% damage taken
	if st_map.has("fire"):
		var fd: Dictionary = st_map["fire"] as Dictionary
		var f_sec: float = float(fd.get("sec", 0.0))
		if f_sec > 0.0:
			f_sec = maxf(f_sec - delta, 0.0)
			fd["sec"] = f_sec
			var f_acc: float = float(fd.get("tick_accum", 0.0)) + delta
			while f_acc >= 1.0:
				f_acc -= 1.0
				var b_dmg: float = maxf(round(float(fd.get("burn_dps", 14.0))), 1.0)
				_spawn_crew_overhead_damage("crew_tech_student", b_dmg, "ไฟ", Color("#FB923C"))
				_apply_damage_to_entity(ent, b_dmg, "ตูดไฟลุก! -%.0f" % b_dmg, false, true, false, true, Color("#FB923C"))
				if bool(ent.get("dying", false)) or not _active_enemies.has(ent):
					return
			fd["tick_accum"] = f_acc
			if f_sec <= 0.0:
				st_map.erase("fire")
				changed = true

	# 3. Chill / Freeze ("จี๊ดขึ้นสมอง"): -40% attack speed + Freeze duration
	if st_map.has("ice"):
		var id_st: Dictionary = st_map["ice"] as Dictionary
		var i_sec: float = maxf(float(id_st.get("sec", 0.0)) - delta, 0.0)
		var fr_sec: float = maxf(float(id_st.get("freeze_sec", 0.0)) - delta, 0.0)
		id_st["sec"] = i_sec
		id_st["freeze_sec"] = fr_sec
		if i_sec <= 0.0 and fr_sec <= 0.0:
			st_map.erase("ice")
			changed = true

	# 4. Shock / Stun ("มึนควันท่อ")
	if st_map.has("shock"):
		var sd: Dictionary = st_map["shock"] as Dictionary
		var s_sec: float = maxf(float(sd.get("sec", 0.0)) - delta, 0.0)
		var st_sec: float = maxf(float(sd.get("stun_sec", 0.0)) - delta, 0.0)
		sd["sec"] = s_sec
		sd["stun_sec"] = st_sec
		if s_sec <= 0.0 and st_sec <= 0.0:
			st_map.erase("shock")
			changed = true

	# 5. Hex / Bad Luck ("ดวงตกปีชง")
	if st_map.has("hex"):
		var hd: Dictionary = st_map["hex"] as Dictionary
		var h_sec: float = maxf(float(hd.get("sec", 0.0)) - delta, 0.0)
		hd["sec"] = h_sec
		if h_sec <= 0.0:
			st_map.erase("hex")
			changed = true

	if changed or not st_map.is_empty():
		_refresh_enemy_status_icons(ent)
	var _unused_pos := Vector2(ex, ey)


func _execute_crew_elemental_attack(crew_id: String, force_proc: bool = false) -> Dictionary:
	var power: Dictionary = SaveManager.get_crew_power(crew_id)
	if not bool(power.get("hired", false)):
		return {"ok": false, "reason": "not_hired"}
	var target: Dictionary = _get_front_enemy()
	if target.is_empty():
		return {"ok": false, "reason": "no_enemy"}

	var vfx: Node = get_node_or_null("/root/VfxManager")
	var vfx_scale: float = float(power.get("vfx_scale", 1.0))
	var tx: float = float(target.get("x", 280.0))
	var ty: float = float(target.get("y", FRONT_LANE_Y))
	var to_pos := Vector2(tx, ty - 22.0)
	var crew_lv: int = maxi(int(power.get("level", 1)), 1)
	var player_base: float = maxf(float(SaveManager.computed_stats.get("base_dmg", 20.0)), 12.0)
	var aura_crew_mult: float = 1.0 + maxf(float(SaveManager.computed_stats.get("crew_merc_dmg_bonus_pct", 0.0)), 0.0)

	match crew_id:
		"crew_somtum_auntie":
			# ป้าส้มตำ (Ranged) — สายพิษ "ปลาร้าต้มเดือด 2499" -> Poison %MaxHP scales every level + base attack scales with player power
			var from_p: Vector2 = _animate_crew_attack_pose(crew_id, false, to_pos)
			if vfx != null and vfx.has_method("spawn_crew_elemental_attack") and _enemies_root != null:
				vfx.call("spawn_crew_elemental_attack", _enemies_root, "poison", from_p, to_pos, vfx_scale)
			var st_map: Dictionary = target.get("statuses", {}) as Dictionary
			var cur_p: Dictionary = st_map.get("poison", {}) as Dictionary
			var max_stk: int = int(power.get("poison_max_stacks", 5))
			var new_stk: int = mini(int(cur_p.get("stacks", 0)) + 1, max_stk)
			var p_pct: float = float(power.get("poison_pct", 0.02))
			st_map["poison"] = {
				"sec": float(power.get("poison_duration", 5.0)),
				"stacks": new_stk,
				"pct_per_stack": p_pct,
				"tick_accum": float(cur_p.get("tick_accum", 0.0)),
			}
			target["statuses"] = st_map
			_refresh_enemy_status_icons(target)
			_spawn_floating_text("ท้องเสีย! x%d" % new_stk, Vector2(tx - 32.0, ty - 92.0), Color("#4ADE80"), 14, 1.05)
			var hit_dmg: float = round((float(power.get("effective_value", 18.0)) + player_base * (0.35 + 0.03 * float(crew_lv - 1))) * aura_crew_mult)
			_spawn_crew_overhead_damage(crew_id, hit_dmg, "พิษ", Color("#4ADE80"))
			_apply_damage_to_entity(target, hit_dmg, "ป้าส้มตำสาดปลาร้าเดือด! ท้องเสีย x%d" % new_stk, false, true, false, false, Color("#4ADE80"))
			return {"ok": true, "element": "poison", "stacks": new_stk, "poison_pct": p_pct, "damage": hit_dmg}

		"crew_tech_student":
			# ไอ้ช้าง ช่างกล (Melee Charger) — Burn DoT + Armor Melt (+20%+2%/Lv up to +100%) scale every level
			var from_f: Vector2 = _animate_crew_attack_pose(crew_id, true, to_pos)
			if vfx != null and vfx.has_method("spawn_crew_elemental_attack") and _enemies_root != null:
				vfx.call("spawn_crew_elemental_attack", _enemies_root, "fire", from_f, to_pos, vfx_scale)
			var st_f: Dictionary = target.get("statuses", {}) as Dictionary
			var ab_pct: float = float(power.get("armor_break_pct", 0.20))
			var b_dps: float = round((float(power.get("burn_dps", 16.0)) + player_base * (0.20 + 0.02 * float(crew_lv - 1))) * aura_crew_mult)
			var b_dur: float = float(power.get("burn_duration", 5.0))
			st_f["fire"] = {
				"sec": b_dur,
				"burn_dps": b_dps,
				"armor_melt_pct": ab_pct,
				"tick_accum": 0.0,
			}
			target["statuses"] = st_f
			_armor_break_sec = b_dur
			_armor_break_pct = ab_pct
			_refresh_enemy_status_icons(target)
			_spawn_floating_text("ไฟลุก! (+%.0f%%)" % (ab_pct * 100.0), Vector2(tx - 38.0, ty - 96.0), Color("#FB923C"), 15, 1.1)
			var t_dmg: float = round((float(power.get("effective_value", 28.0)) + player_base * (0.42 + 0.03 * float(crew_lv - 1))) * aura_crew_mult)
			if _current_wave >= 9:
				t_dmg = round(t_dmg * 1.4)
			_spawn_crew_overhead_damage(crew_id, t_dmg, "ไฟ", Color("#FB923C"))
			_apply_damage_to_entity(target, t_dmg, "ไอ้ช้างพุ่งพ่นไฟหัวแร้ง! ตูดไฟลุก +%.0f%%" % (ab_pct * 100.0), false, true, false, false, Color("#FB923C"))
			return {"ok": true, "element": "fire", "burn_dps": b_dps, "armor_melt_pct": ab_pct, "damage": t_dmg}

		"crew_oliang_kid":
			# น้องโอเลี้ยง (Ranged) — Patch N: % of Player Max HP heal (6% + 0.5%/Lv, cap 20%) + Freeze & Slow scale every level!
			var from_i: Vector2 = _animate_crew_attack_pose(crew_id, false, to_pos)
			if vfx != null and vfx.has_method("spawn_crew_elemental_attack") and _enemies_root != null:
				vfx.call("spawn_crew_elemental_attack", _enemies_root, "ice", from_i, to_pos, vfx_scale)
			var heal_pct: float = clampf(float(power.get("heal_max_hp_pct", 0.06)), 0.01, 0.25)
			var heal_v: float = maxf(round(_player_max_hp * heal_pct), 1.0)
			if _player_hp < _player_max_hp:
				_player_hp = minf(_player_hp + heal_v, _player_max_hp)
				_update_player_hp_ui()
				EventBus.player_hp_changed.emit(_player_hp, _player_max_hp)
				_spawn_floating_text("โอเลี้ยง +%.0f HP (%.1f%%)" % [heal_v, heal_pct * 100.0], _player_base_pos + Vector2(-40.0, -76.0), Color("#38BDF8"), 12)
			var st_i: Dictionary = target.get("statuses", {}) as Dictionary
			var fr_ch: float = float(power.get("freeze_chance", 0.18))
			var did_freeze: bool = force_proc or (randf() < fr_ch)
			var cur_fr: float = float((st_i.get("ice", {}) as Dictionary).get("freeze_sec", 0.0))
			st_i["ice"] = {
				"sec": float(power.get("slow_duration", 4.0)),
				"slow_pct": float(power.get("slow_pct", 0.30)),
				"freeze_sec": float(power.get("freeze_duration", 1.5)) if did_freeze else cur_fr,
			}
			target["statuses"] = st_i
			_refresh_enemy_status_icons(target)
			_spawn_floating_text("แข็งโป๊ก!" if did_freeze else "จี๊ดขึ้นสมอง!", Vector2(tx - 38.0, ty - 92.0), Color("#38BDF8"), 15 if did_freeze else 13, 1.1)
			var ice_dmg: float = maxf(round((float(power.get("effective_value", 16.0)) + player_base * (0.35 + 0.025 * float(crew_lv - 1))) * aura_crew_mult), 12.0)
			_spawn_crew_overhead_damage(crew_id, ice_dmg, "เย็น", Color("#38BDF8"))
			_apply_damage_to_entity(target, ice_dmg, "น้องโอเลี้ยงสาดน้ำแข็งโม่! -%.0f" % ice_dmg, false, true, false, false, Color("#38BDF8"))
			return {"ok": true, "element": "ice", "frozen": did_freeze, "healed": heal_v, "heal_max_hp_pct": heal_pct, "slow_pct": float(power.get("slow_pct", 0.30)), "freeze_chance": fr_ch, "damage": ice_dmg}

		"crew_win_moto":
			# พี่วินซอย 1 (Melee Charger) — AoE damage, Stun (+1%/Lv up to 45%), Cash (+3%/Lv)
			var from_w: Vector2 = _animate_crew_attack_pose(crew_id, true, to_pos)
			if vfx != null and vfx.has_method("spawn_crew_elemental_attack") and _enemies_root != null:
				vfx.call("spawn_crew_elemental_attack", _enemies_root, "shock", from_w, to_pos, vfx_scale)
			var aoe_dmg: float = round((float(power.get("effective_value", 24.0)) + player_base * (0.38 + 0.03 * float(crew_lv - 1))) * aura_crew_mult)
			var stun_ch: float = float(power.get("stun_chance", 0.15))
			var stun_dur: float = float(power.get("stun_duration", 1.2))
			var shock_dur: float = float(power.get("shock_duration", 4.5))
			var stunned_cnt: int = 0
			var snapshot: Array[Dictionary] = []
			for ent in _active_enemies:
				if not bool(ent.get("dying", false)):
					snapshot.append(ent)
			var total_win_dmg: float = aoe_dmg * float(maxi(snapshot.size(), 1))
			_spawn_crew_overhead_damage(crew_id, total_win_dmg, "ชน!", Color("#FACC15"))
			for ent in snapshot:
				if bool(ent.get("dying", false)) or not _active_enemies.has(ent):
					continue
				var did_stun: bool = force_proc or (randf() < stun_ch)
				if did_stun:
					stunned_cnt += 1
				var st_s: Dictionary = ent.get("statuses", {}) as Dictionary
				var prev_stun: float = float((st_s.get("shock", {}) as Dictionary).get("stun_sec", 0.0))
				st_s["shock"] = {
					"sec": shock_dur,
					"stun_sec": stun_dur if did_stun else prev_stun,
				}
				ent["statuses"] = st_s
				_refresh_enemy_status_icons(ent)
				var ex_s: float = float(ent.get("x", tx))
				var ey_s: float = float(ent.get("y", ty))
				_spawn_floating_text("มึนควัน!" if not did_stun else "มึนควัน! สตั๊น!", Vector2(ex_s - 36.0, ey_s - 94.0), Color("#FACC15"), 14, 1.05)
				_apply_damage_to_entity(ent, aoe_dmg, "พี่วินพุ่งชนแหลก AoE! -%.0f" % aoe_dmg, false, true, false, false, Color("#FACC15"))
			return {"ok": true, "element": "shock", "hit_count": snapshot.size(), "stunned_count": stunned_cnt, "stun_chance": stun_ch, "damage": total_win_dmg}

		"crew_fortune_teller":
			# หมอดูท้ายซอย (Ranged) — Miss (+1%/Lv up to 45%) + Crit DMG (+3%/Lv) + Shard/Stone drop luck
			var from_h: Vector2 = _animate_crew_attack_pose(crew_id, false, to_pos)
			if vfx != null and vfx.has_method("spawn_crew_elemental_attack") and _enemies_root != null:
				vfx.call("spawn_crew_elemental_attack", _enemies_root, "hex", from_h, to_pos, vfx_scale)
			var st_h: Dictionary = target.get("statuses", {}) as Dictionary
			var miss_ch: float = float(power.get("hex_miss_chance", 0.18))
			var crit_bonus: float = float(power.get("hex_crit_dmg_bonus", 0.35))
			st_h["hex"] = {
				"sec": float(power.get("hex_duration", 5.0)),
				"miss_chance": miss_ch,
				"crit_dmg_bonus": crit_bonus,
			}
			target["statuses"] = st_h
			_refresh_enemy_status_icons(target)
			_spawn_floating_text("ติดปีชง!", Vector2(tx - 28.0, ty - 96.0), Color("#C084FC"), 15, 1.1)
			var hex_dmg: float = maxf(round(player_base * (0.55 + 0.03 * float(crew_lv - 1)) * aura_crew_mult), 14.0)
			_spawn_crew_overhead_damage(crew_id, hex_dmg, "สาป", Color("#C084FC"))
			_apply_damage_to_entity(target, hex_dmg, "หมอดูสาปปีชง! -%.0f" % hex_dmg, false, true, false, false, Color("#C084FC"))
			return {"ok": true, "element": "hex", "miss_chance": miss_ch, "crit_dmg_bonus": crit_bonus, "damage": hex_dmg}

	return {"ok": false, "reason": "unknown_crew"}


func _execute_mercenary_attack(merc: Dictionary) -> Dictionary:
	var mid: String = str(merc.get("id", ""))
	var mname: String = str(merc.get("name", mid))
	var target: Dictionary = _get_front_enemy()
	if target.is_empty():
		return {"ok": false, "reason": "no_enemy"}

	var tx: float = float(target.get("x", 280.0))
	var ty: float = float(target.get("y", FRONT_LANE_Y))
	var to_pos := Vector2(tx, ty - 22.0)
	var is_melee: bool = (str(merc.get("combat_style", "melee")) == "melee")
	var from_p: Vector2 = _animate_crew_attack_pose(mid, is_melee, to_pos)

	# Patch N: Level/stage-scaled mercenary DPS (already includes AURA crew/merc buff from SaveManager)
	var scaled_combat: Dictionary = SaveManager.compute_mercenary_scaled_combat_stats(merc)
	var dps: float = maxf(float(scaled_combat.get("dps", merc.get("dps", 50.0))), 25.0)
	var intv: float = maxf(float(merc.get("interval_sec", 3.0)), 1.5)
	var merc_dmg: float = maxf(round(dps * intv), 25.0)

	var vfx: Node = get_node_or_null("/root/VfxManager")
	if vfx != null and _enemies_root != null:
		if is_melee:
			if vfx.has_method("spawn_shockwave_ring"):
				vfx.call("spawn_shockwave_ring", _enemies_root, to_pos, Color("#FDE047"), 66.0)
		else:
			if vfx.has_method("spawn_ranged_projectile"):
				vfx.call("spawn_ranged_projectile", _enemies_root, from_p, to_pos, {
					"shape": "circle",
					"color": Color("#FDE047"),
					"trail_color": Color(0.98, 0.80, 0.08, 0.80),
					"duration": 0.24,
					"arc_height": 34.0,
					"spin_rad": 14.0,
					"scale": 1.15,
				})
	_play_sfx("punch" if is_melee else "throw_sandal", 0.08)
	_spawn_crew_overhead_damage(mid, merc_dmg, "", Color("#FDE047"))
	_spawn_floating_text("[รับจ้าง] -%.0f!" % merc_dmg, Vector2(tx - 34.0, ty - 98.0), Color("#FDE047"), 14, 1.05)
	_apply_damage_to_entity(target, merc_dmg, "มือปืนรับจ้าง %s ซัดเปรี้ยง! -%.0f" % [mname, merc_dmg], false, true, false, false, Color("#FDE047"))
	return {
		"ok": true,
		"mercenary_id": mid,
		"name": mname,
		"combat_style": "melee" if is_melee else "ranged",
		"dps": dps,
		"damage": merc_dmg,
	}


func trigger_crew_attack_for_test(crew_id: String, force_proc: bool = true) -> Dictionary:
	return _execute_crew_elemental_attack(crew_id, force_proc)


func trigger_mercenary_attack_for_test(merc_id: String) -> Dictionary:
	for m in NetworkService.get_hired_mercenaries():
		if str(m.get("id", "")) == merc_id:
			return _execute_mercenary_attack(m)
	return {"ok": false, "reason": "not_hired"}


func _tick_gang_crew_combat(delta: float) -> void:
	if _is_knocked_out:
		return
	_crew_bob_phase += delta * 7.5
	for i in range(_crew_sprite_nodes.size()):
		var n: Node2D = _crew_sprite_nodes[i]
		if is_instance_valid(n) and not bool(n.get_meta("attacking", false)):
			var bp: Vector2 = n.get_meta("base_pos", _player_base_pos) as Vector2
			n.position = bp + Vector2(0.0, absf(sin(_crew_bob_phase + float(i) * 1.1)) * -4.0)

	# Periodically simulate rival Soi outbidding drama in mock mode (refunding Cash!)
	var hired_mercs: Array[Dictionary] = NetworkService.get_hired_mercenaries()
	if not hired_mercs.is_empty() and NetworkService.USE_MOCK and DisplayServer.get_name() != "headless":
		_rival_merc_outbid_timer -= delta
		if _rival_merc_outbid_timer <= 0.0:
			_rival_merc_outbid_timer = randf_range(95.0, 155.0)
			var outbid_res: Dictionary = NetworkService.simulate_rival_mercenary_outbid()
			if bool(outbid_res.get("ok", false)):
				_show_counter_alert(str(outbid_res.get("drama_message", "โดนคู่แข่งเกทับฉกตัวมือปืน! คืนเงิน Cash ให้แล้ว")))

	if _get_front_enemy().is_empty():
		return

	# 1. Tick ONLY the up-to-3 actively deployed NPC Crew
	for cid in SaveManager.get_deployed_crew_ids():
		var cp: Dictionary = SaveManager.get_crew_power(cid)
		if not bool(cp.get("hired", false)) or not bool(cp.get("deployed", false)):
			continue
		var intv: float = maxf(float(cp.get("interval_sec", 4.5)), 1.5)
		_crew_timers[cid] = float(_crew_timers.get(cid, 0.0)) + delta
		if float(_crew_timers[cid]) >= intv:
			_crew_timers[cid] = 0.0
			_execute_crew_elemental_attack(cid, false)
			if _get_front_enemy().is_empty():
				return

	# 2. Tick the up-to-2 Hired Soi Mercenaries
	for merc in hired_mercs:
		var mid: String = str(merc.get("id", ""))
		if mid.is_empty():
			continue
		var m_intv: float = maxf(float(merc.get("interval_sec", 3.0)), 1.6)
		_merc_timers[mid] = float(_merc_timers.get(mid, 0.0)) + delta
		if float(_merc_timers[mid]) >= m_intv:
			_merc_timers[mid] = 0.0
			_execute_mercenary_attack(merc)
			if _get_front_enemy().is_empty():
				return


# --- Patch J: Animated Passing Event Entities (นกพิราบ / ตำรวจเผลอ / รถซาเล้ง) ---

func _get_event_sprite_path(kind: String) -> String:
	match kind:
		"pigeon":
			return EVENT_SPRITE_PIGEON
		"police":
			return EVENT_SPRITE_POLICE
		_:
			return EVENT_SPRITE_SALENG


func _get_event_funny_claim_text(kind: String) -> String:
	match kind:
		"pigeon":
			return "คว้าถุงโอเลี้ยงกลางอากาศ!"
		"police":
			return "ล้วงกระเป๋าจ่าได้เฉย! เฮ้ย!"
		_:
			return "เหมาซาเล้งของหลุด 2499!"


func _has_active_event_actor(slot_key: String) -> bool:
	if not _event_actors.has(slot_key):
		return false
	var actor: Dictionary = _event_actors[slot_key] as Dictionary
	var root_n: Node2D = actor.get("root", null) as Node2D
	return root_n != null and is_instance_valid(root_n) and not bool(actor.get("exiting", false))


func _clear_animated_event_actor(slot_key: String) -> void:
	if not _event_actors.has(slot_key):
		return
	var actor: Dictionary = _event_actors[slot_key] as Dictionary
	_event_actors.erase(slot_key)
	for k in ["root", "hit_btn", "badge_btn"]:
		var n: Node = actor.get(k, null) as Node
		if n != null and is_instance_valid(n):
			n.queue_free()


func _spawn_animated_event_actor(slot_key: String, kind: String, badge_text: String, on_tap: Callable) -> Dictionary:
	_clear_animated_event_actor(slot_key)
	var overlay: Control = get_node_or_null("%StageOverlay") as Control
	if _passing_events_root == null or overlay == null:
		return {}

	var norm_kind: String = kind.strip_edges().to_lower()
	if norm_kind == "cart":
		norm_kind = "saleng"
	if not (norm_kind in ["pigeon", "police", "saleng"]):
		norm_kind = "saleng"

	var stage_w: float = maxf(patrol_stage_panel.size.x, 516.0)
	var start_x: float = stage_w + 54.0
	# Patch L: Strict vertical lane separation
	# Sky Lane (10%-22% -> y=42..90): Pigeon + badge
	# Upper Sidewalk Lane (26%-44% -> y=104..180): Walk-by Soi player + [ล้วง!] AND Police/Saleng (offset horizontally when active)
	var base_y: float = SIDEWALK_GROUND_Y + 4.0
	var base_scale := Vector2(0.60, 0.60)
	var speed: float = 68.0
	var actor_z: int = 3
	var hit_size := Vector2(82.0, 72.0)
	var badge_offset := Vector2(0.0, -48.0)

	match norm_kind:
		"pigeon":
			base_y = SKY_LANE_Y
			base_scale = Vector2(0.48, 0.48)
			speed = 86.0
			actor_z = 9
			hit_size = Vector2(68.0, 60.0)
			badge_offset = Vector2(0.0, 22.0)
		"police":
			base_y = SIDEWALK_GROUND_Y + 4.0
			base_scale = Vector2(0.54, 0.54)
			speed = 56.0
			actor_z = 2
			hit_size = Vector2(68.0, 76.0)
			badge_offset = Vector2(0.0, -48.0)
		"saleng":
			base_y = SIDEWALK_GROUND_Y + 6.0
			base_scale = Vector2(0.60, 0.60)
			speed = 68.0
			actor_z = 3
			hit_size = Vector2(84.0, 74.0)
			badge_offset = Vector2(0.0, -50.0)

	var actor_root := Node2D.new()
	actor_root.name = "PassingEventActor_%s_%s" % [slot_key, norm_kind]
	actor_root.position = Vector2(start_x, base_y)
	actor_root.z_index = actor_z
	_passing_events_root.add_child(actor_root)

	if norm_kind != "pigeon":
		var vfx_s: Node = get_node_or_null("/root/VfxManager")
		if vfx_s != null and vfx_s.has_method("spawn_ground_shadow"):
			vfx_s.call("spawn_ground_shadow", actor_root, Vector2(0.0, 28.0 if norm_kind == "police" else 30.0), 22.0 if norm_kind == "police" else 30.0, 6.5)

	var spr := Sprite2D.new()
	spr.name = "EventSprite"
	spr.centered = true
	spr.scale = base_scale
	var tex_path: String = _get_event_sprite_path(norm_kind)
	if ResourceLoader.exists(tex_path):
		spr.texture = load(tex_path) as Texture2D
	actor_root.add_child(spr)

	# Clickable transparent hit area locked directly over the moving WebP sprite
	var hit_btn := Button.new()
	hit_btn.name = "EventSpriteHit_%s" % slot_key
	hit_btn.flat = true
	hit_btn.text = ""
	hit_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	hit_btn.custom_minimum_size = hit_size
	hit_btn.size = hit_size
	var empty_sb := StyleBoxEmpty.new()
	for st_name in ["normal", "hover", "pressed", "focus", "disabled"]:
		hit_btn.add_theme_stylebox_override(st_name, empty_sb)
	if on_tap.is_valid():
		hit_btn.pressed.connect(on_tap)
	overlay.add_child(hit_btn)

	# Crisp Kunio arcade clickable badge attached directly above/below the moving sprite
	var badge_btn := Button.new()
	badge_btn.name = "EventBadge_%s" % slot_key
	badge_btn.text = badge_text
	badge_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	badge_btn.custom_minimum_size = Vector2(140.0, 24.0)
	UIStyle2499.apply_button(badge_btn, "gold", 11)
	if on_tap.is_valid():
		badge_btn.pressed.connect(on_tap)
	overlay.add_child(badge_btn)

	var actor: Dictionary = {
		"slot": slot_key,
		"kind": norm_kind,
		"sprite_path": tex_path,
		"root": actor_root,
		"sprite": spr,
		"hit_btn": hit_btn,
		"badge_btn": badge_btn,
		"x": start_x,
		"base_y": base_y,
		"speed": speed,
		"phase": 0.0,
		"base_scale": base_scale,
		"hit_size": hit_size,
		"badge_offset": badge_offset,
		"exiting": false,
	}
	_event_actors[slot_key] = actor
	_sync_event_actor_controls(actor)
	if slot_key == "passing_cart":
		_btn_passing_cart = badge_btn
	return actor


func _sync_event_actor_controls(actor: Dictionary) -> void:
	var root_n: Node2D = actor.get("root", null) as Node2D
	if root_n == null or not is_instance_valid(root_n):
		return
	var pos: Vector2 = root_n.position
	var kind: String = str(actor.get("kind", "saleng"))
	var hit_btn: Button = actor.get("hit_btn", null) as Button
	var badge_btn: Button = actor.get("badge_btn", null) as Button
	var hit_sz: Vector2 = actor.get("hit_size", Vector2(76.0, 72.0)) as Vector2
	var badge_off: Vector2 = actor.get("badge_offset", Vector2(0.0, -48.0)) as Vector2
	if hit_btn != null and is_instance_valid(hit_btn):
		hit_btn.position = pos - hit_sz * 0.5
	if badge_btn != null and is_instance_valid(badge_btn):
		var bw: float = maxf(badge_btn.size.x, badge_btn.get_combined_minimum_size().x)
		var bh: float = maxf(badge_btn.size.y, 24.0)
		var stage_w: float = maxf(patrol_stage_panel.size.x, 516.0)
		var bx: float = clampf(pos.x - bw * 0.5, 6.0, maxf(6.0, stage_w - bw - 6.0))
		var by: float = pos.y + badge_off.y - bh * 0.5
		if kind == "pigeon":
			# Strictly inside Sky Lane (y = 42..92)
			by = clampf(by, 42.0, 92.0 - bh)
		else:
			# Cleanly above sidewalk actors (y = 104..198)
			by = clampf(by, 104.0, 198.0 - bh)
			# Collect obstacle rects: passerby badge, steal button, and any other active event actor badges
			var obstacles: Array[Rect2] = []
			if passerby_info_panel != null and passerby_info_panel.visible:
				obstacles.append(Rect2(passerby_info_panel.position, Vector2(maxf(passerby_info_panel.size.x, 132.0), maxf(passerby_info_panel.size.y, 24.0))))
			if steal_popup_button != null and steal_popup_button.visible:
				obstacles.append(Rect2(steal_popup_button.position, Vector2(maxf(steal_popup_button.size.x, 112.0), maxf(steal_popup_button.size.y, 32.0))))
			for other_key in _event_actors.keys():
				var other_a: Dictionary = _event_actors[other_key] as Dictionary
				var other_b: Button = other_a.get("badge_btn", null) as Button
				if other_b == null or other_b == badge_btn or not is_instance_valid(other_b) or not other_b.visible:
					continue
				obstacles.append(Rect2(other_b.position, Vector2(maxf(other_b.size.x, other_b.get_combined_minimum_size().x), maxf(other_b.size.y, 24.0))))
			for obs in obstacles:
				var b_rect := Rect2(Vector2(bx, by), Vector2(bw, bh))
				if b_rect.grow(4.0).intersects(obs):
					var push_right: float = obs.position.x + obs.size.x + 8.0
					var push_left: float = obs.position.x - bw - 8.0
					var push_down: float = obs.position.y + obs.size.y + 4.0
					var push_up: float = obs.position.y - bh - 4.0
					if push_down + bh <= 198.0:
						by = push_down
					elif push_up >= 96.0:
						by = push_up
					elif push_right + bw <= stage_w - 6.0:
						bx = push_right
					elif push_left >= 6.0:
						bx = push_left
		badge_btn.position = Vector2(bx, by)


func _tick_animated_event_actors(delta: float) -> void:
	if _event_actors.is_empty():
		return
	var expired_keys: Array[String] = []
	for slot_key in _event_actors.keys():
		var actor: Dictionary = _event_actors[slot_key] as Dictionary
		if bool(actor.get("exiting", false)):
			continue
		var root_n: Node2D = actor.get("root", null) as Node2D
		var spr: Sprite2D = actor.get("sprite", null) as Sprite2D
		if root_n == null or not is_instance_valid(root_n):
			expired_keys.append(str(slot_key))
			continue

		var kind: String = str(actor.get("kind", "saleng"))
		var spd: float = float(actor.get("speed", 68.0))
		var x: float = float(actor.get("x", 540.0)) - spd * delta
		var phase: float = float(actor.get("phase", 0.0)) + delta
		var base_y: float = float(actor.get("base_y", 240.0))
		var base_sc: Vector2 = actor.get("base_scale", Vector2(0.7, 0.7)) as Vector2

		actor["x"] = x
		actor["phase"] = phase

		match kind:
			"pigeon":
				# Rhythmic sky bobbing + wing-flap squash & stretch
				var bob_y: float = sin(phase * 6.5) * 10.0
				var flap: float = sin(phase * 15.0)
				root_n.position = Vector2(x, base_y + bob_y)
				if spr != null and is_instance_valid(spr):
					spr.scale = Vector2(base_sc.x * (1.0 - flap * 0.07), base_sc.y * (1.0 + flap * 0.14))
					spr.rotation_degrees = cos(phase * 6.5) * 5.0
			"police":
				# Bouncy patrol walk cycle + cheerful sway
				var step: float = absf(sin(phase * 8.5))
				root_n.position = Vector2(x, base_y - step * 7.5)
				if spr != null and is_instance_valid(spr):
					spr.scale = Vector2(base_sc.x * (1.0 + (1.0 - step) * 0.05), base_sc.y * (1.0 - (1.0 - step) * 0.05))
					spr.rotation_degrees = sin(phase * 8.5) * 5.5
			"saleng":
				# Smooth street cart roll + wobbling wheel bounce
				var bounce: float = absf(sin(phase * 12.5))
				root_n.position = Vector2(x, base_y - bounce * 3.8)
				if spr != null and is_instance_valid(spr):
					spr.scale = Vector2(base_sc.x * (1.0 + (1.0 - bounce) * 0.03), base_sc.y * (1.0 - (1.0 - bounce) * 0.04))
					spr.rotation_degrees = sin(phase * 12.5) * 3.2

		_sync_event_actor_controls(actor)

		if slot_key == "passing_cart":
			_passing_cart_x = x

		if x < -110.0:
			expired_keys.append(str(slot_key))

	for k in expired_keys:
		_clear_animated_event_actor(k)
		if k == "passing_cart":
			_passing_cart_active = false
			_active_cart_token = ""
			_passing_cart_cooldown = randf_range(PASSING_CART_MIN_SEC, PASSING_CART_MAX_SEC)
		elif k == "cash_popup":
			_active_popup_data = {}
			_schedule_next_cash_popup()


func _play_animated_event_claim_fx_and_exit(slot_key: String, kind: String) -> Vector2:
	var fallback_pos := Vector2(260.0, 160.0)
	if not _event_actors.has(slot_key):
		return fallback_pos
	var actor: Dictionary = _event_actors[slot_key] as Dictionary
	actor["exiting"] = true
	_event_actors.erase(slot_key)

	var root_n: Node2D = actor.get("root", null) as Node2D
	var spr: Sprite2D = actor.get("sprite", null) as Sprite2D
	var hit_btn: Button = actor.get("hit_btn", null) as Button
	var badge_btn: Button = actor.get("badge_btn", null) as Button
	if hit_btn != null and is_instance_valid(hit_btn):
		hit_btn.disabled = true
		hit_btn.queue_free()
	if badge_btn != null and is_instance_valid(badge_btn):
		badge_btn.disabled = true
		badge_btn.queue_free()

	var pos: Vector2 = root_n.position if (root_n != null and is_instance_valid(root_n)) else fallback_pos

	# Burst of coins / sparkles VFX at sprite position
	if _passing_events_root != null and is_instance_valid(_passing_events_root):
		var burst := CPUParticles2D.new()
		burst.position = pos
		burst.z_index = 48
		burst.one_shot = true
		burst.explosiveness = 0.92
		burst.amount = 18
		burst.lifetime = 0.52
		burst.spread = 180.0
		burst.gravity = Vector2(0.0, 180.0)
		burst.initial_velocity_min = 65.0
		burst.initial_velocity_max = 175.0
		burst.scale_amount_min = 3.0
		burst.scale_amount_max = 6.5
		burst.color = Color("#FDE047")
		_passing_events_root.add_child(burst)
		burst.emitting = true
		var tw_b: Tween = _passing_events_root.create_tween()
		tw_b.tween_interval(0.65)
		tw_b.tween_callback(func() -> void:
			if is_instance_valid(burst):
				burst.queue_free()
		)

	var vfx: Node = get_node_or_null("/root/VfxManager")
	if vfx != null:
		if vfx.has_method("spawn_shockwave_ring") and _passing_events_root != null:
			vfx.call("spawn_shockwave_ring", _passing_events_root, pos, Color("#FDE047"), 86.0)
		if vfx.has_method("spawn_hud_magnet_orbs"):
			vfx.call("spawn_hud_magnet_orbs", pos, true, 5)
		if kind == "saleng" and vfx.has_method("spawn_dust_puff") and _passing_events_root != null:
			vfx.call("spawn_dust_puff", _passing_events_root, pos + Vector2(22.0, 26.0), 10)

	# Clean fly/dash offscreen animation before removing node
	if root_n != null and is_instance_valid(root_n):
		if DisplayServer.get_name() == "headless":
			root_n.queue_free()
		else:
			var tw: Tween = root_n.create_tween()
			match kind:
				"pigeon":
					tw.tween_property(root_n, "position", pos + Vector2(-240.0, -140.0), 0.44).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
					if spr != null and is_instance_valid(spr):
						tw.parallel().tween_property(spr, "rotation_degrees", -24.0, 0.20)
				"police":
					tw.tween_property(root_n, "position", pos + Vector2(0.0, -24.0), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
					tw.tween_property(root_n, "position", pos + Vector2(-290.0, 0.0), 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
					if spr != null and is_instance_valid(spr):
						tw.parallel().tween_property(spr, "rotation_degrees", -16.0, 0.14)
				_:
					if spr != null and is_instance_valid(spr):
						tw.tween_property(spr, "rotation_degrees", 14.0, 0.08)
					tw.tween_property(root_n, "position", pos + Vector2(-310.0, -4.0), 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.parallel().tween_property(root_n, "modulate:a", 0.0, 0.18).set_delay(0.24)
			tw.tween_callback(func() -> void:
				if is_instance_valid(root_n):
					root_n.queue_free()
			)
	return pos


func spawn_passing_bonus_cart_now(force_kind: String = "") -> void:
	if _passing_events_root == null:
		return
	_passing_cart_active = true
	_active_cart_token = "cart_%d_%d" % [Time.get_ticks_usec(), randi_range(100, 999)]
	var kinds: Array[String] = ["pigeon", "police", "saleng"]
	var chosen: String = force_kind.strip_edges().to_lower()
	if chosen == "cart":
		chosen = "saleng"
	if not (chosen in kinds):
		chosen = kinds[randi() % kinds.size()]
	_passing_cart_type = chosen
	var label_map: Dictionary = {
		"pigeon": "[นกพิราบส่งของ!]",
		"police": "[ตำรวจเผลอเดินผ่าน! กดคว้าเงิน!]",
		"saleng": "[รถซาเล้งผ่านมา!]",
	}
	_passing_cart_x = maxf(patrol_stage_panel.size.x, 516.0) + 54.0
	_spawn_animated_event_actor("passing_cart", chosen, str(label_map[chosen]), Callable(self, "_on_passing_cart_tapped"))


func spawn_passing_event_entity_for_test(kind: String) -> Dictionary:
	spawn_passing_bonus_cart_now(kind)
	return get_active_passing_event_info("passing_cart")


func get_active_passing_event_info(slot_key: String = "passing_cart") -> Dictionary:
	if not _event_actors.has(slot_key):
		return {}
	var actor: Dictionary = _event_actors[slot_key] as Dictionary
	var spr: Sprite2D = actor.get("sprite", null) as Sprite2D
	var hit_btn: Button = actor.get("hit_btn", null) as Button
	var badge_btn: Button = actor.get("badge_btn", null) as Button
	return {
		"slot": slot_key,
		"kind": str(actor.get("kind", "")),
		"sprite_path": str(actor.get("sprite_path", "")),
		"has_texture": spr != null and is_instance_valid(spr) and spr.texture != null,
		"texture_path": spr.texture.resource_path if (spr != null and is_instance_valid(spr) and spr.texture != null) else "",
		"x": float(actor.get("x", 0.0)),
		"hit_btn": hit_btn,
		"badge_btn": badge_btn,
		"badge_text": badge_btn.text if (badge_btn != null and is_instance_valid(badge_btn)) else "",
	}


func _tick_passing_bonus_cart(delta: float) -> void:
	if _passing_cart_active:
		if not _has_active_event_actor("passing_cart"):
			_passing_cart_active = false
			_active_cart_token = ""
			_passing_cart_cooldown = randf_range(PASSING_CART_MIN_SEC, PASSING_CART_MAX_SEC)
	else:
		_passing_cart_cooldown -= delta
		if _passing_cart_cooldown <= 0.0:
			spawn_passing_bonus_cart_now()


func _on_passing_cart_tapped() -> void:
	if not _passing_cart_active:
		return
	_passing_cart_active = false
	var claim_token: String = _active_cart_token
	_active_cart_token = ""
	var kind: String = _passing_cart_type
	var claim_pos: Vector2 = _play_animated_event_claim_fx_and_exit("passing_cart", kind)
	_passing_cart_cooldown = randf_range(PASSING_CART_MIN_SEC, PASSING_CART_MAX_SEC)

	var res: Dictionary = NetworkService.claim_passing_cart_reward("", false, Callable(), claim_token, false)
	if not bool(res.get("ok", false)):
		return
	if kind == "police":
		_play_sfx("whistle")
	_apply_passing_cart_effects(res)
	_spawn_floating_text(_get_event_funny_claim_text(kind), claim_pos + Vector2(-72.0, -54.0), Color("#FDE047"), 14, 1.35)

	var vfx: Node = get_node_or_null("/root/VfxManager")
	if vfx != null:
		if vfx.has_method("play_screen_flash"):
			vfx.call("play_screen_flash", Color("#fde047"), 0.42, 0.28)
		if vfx.has_method("spawn_hud_magnet_orbs") and int(res.get("cash_gained", 0)) > 0:
			vfx.call("spawn_hud_magnet_orbs", claim_pos, true, 4)

	_last_cart_reward_type = str(res.get("reward_type", ""))
	_last_cart_claim_token = claim_token
	if _passing_cart_reward_panel != null and _passing_cart_reward_lbl != null:
		_passing_cart_reward_lbl.text = "%s %s" % [str(res.get("title", "")), str(res.get("summary", ""))]
		_passing_cart_reward_panel.visible = true
		_cart_banner_timer = 7.0


func _on_passing_cart_share_x2() -> void:
	if _last_cart_reward_type.is_empty() or _last_cart_claim_token.is_empty():
		return
	var share_ok: bool = false
	var sm: Node = get_node_or_null("/root/ShareManager")
	if sm != null and sm.has_method("share_to_telegram"):
		var share_res: Variant = sm.call("share_to_telegram", "ฉันเก็บรถซาเล้งของหลุดรับโบนัส x2 ในเกม 2499 อันธพาลครองเมือง!", "passing_cart")
		if share_res is Dictionary:
			share_ok = bool((share_res as Dictionary).get("ok", false))
	_complete_passing_cart_share_x2(share_ok)


func _complete_passing_cart_share_x2(share_ok: bool) -> Dictionary:
	if _last_cart_reward_type.is_empty() or _last_cart_claim_token.is_empty():
		return {"ok": false, "reason": "no_active_cart_claim"}
	if not share_ok:
		_spawn_floating_text("แชร์ไม่สำเร็จ ยังไม่ได้รับโบนัส x2", Vector2(150.0, 120.0), COLOR_WARN, 14, 1.3)
		return {"ok": false, "reason": "share_failed"}
	var bonus_res: Dictionary = NetworkService.claim_passing_cart_reward(
		_last_cart_reward_type,
		true,
		Callable(),
		_last_cart_claim_token,
		true
	)
	if not bool(bonus_res.get("ok", false)):
		return bonus_res
	_apply_passing_cart_effects(bonus_res)
	_last_cart_reward_type = ""
	_last_cart_claim_token = ""
	if _passing_cart_reward_panel != null:
		_passing_cart_reward_panel.visible = false
	_spawn_floating_text("แชร์รับ x2 สำเร็จ!", Vector2(180.0, 120.0), Color("#fde047"), 18, 1.4)
	return bonus_res


func _apply_passing_cart_effects(res: Dictionary) -> void:
	_play_sfx("gacha_ssr")
	if bool(res.get("reset_move_cds", false)) and _combat_moves_bar != null and _combat_moves_bar.has_method("reset_all_cooldowns"):
		_combat_moves_bar.call("reset_all_cooldowns")
	var ff: float = float(res.get("fire_fist_sec", 0.0))
	if ff > 0.0:
		_fire_fist_sec += ff
	_spawn_floating_text(str(res.get("summary", "รับของหลุด!")), Vector2(140.0, 118.0), Color("#fde047"), 15, 1.5)



# ==============================================================================
# FIRST-STEAL GUARANTEED GRADE-B WEAPON & INTERACTIVE EQUIP TUTORIAL (FTUE)
# ==============================================================================

var _ftue_pointer_panel: PanelContainer = null
var _ftue_pointer_lbl: Label = null
var _ftue_equip_overlay: ColorRect = null
var _ftue_equip_modal: PanelContainer = null
var _ftue_weapon_icon_rect: TextureRect = null
var _ftue_weapon_name_lbl: Label = null
var _ftue_compare_lbl: Label = null
var _ftue_equip_btn: Button = null
var _ftue_toast_panel: PanelContainer = null
var _ftue_toast_lbl: Label = null
var _ftue_pending_weapon: Dictionary = {}
var _ftue_glow_hits_remaining: int = 0


func _setup_ftue_first_steal_ui() -> void:
	var overlay: Control = get_node_or_null("%StageOverlay") as Control
	if overlay != null:
		# 1. Friendly FTUE pointer highlighting [ล้วง/ขโมย!]
		_ftue_pointer_panel = PanelContainer.new()
		_ftue_pointer_panel.name = "FtueStealPointer"
		_ftue_pointer_panel.visible = false
		_ftue_pointer_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ftue_pointer_panel.add_theme_stylebox_override("panel", _make_box(Color(0.55, 0.12, 0.14, 0.94), Color("#fde047"), 10, 2))
		overlay.add_child(_ftue_pointer_panel)

		_ftue_pointer_lbl = Label.new()
		_ftue_pointer_lbl.text = "▲ ลองล้วงกระเป๋าขาโจ๋ในซอยดูสิ!\nครั้งแรกการันตีของเกรด B สุดเท่!"
		_ftue_pointer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_ftue_pointer_lbl.add_theme_font_size_override("font_size", 13)
		_ftue_pointer_lbl.add_theme_color_override("font_color", Color("#fef08a"))
		_ftue_pointer_panel.add_child(_ftue_pointer_lbl)

		# 4. Congratulatory toast after equipping FTUE weapon
		_ftue_toast_panel = PanelContainer.new()
		_ftue_toast_panel.name = "FtueCongratsToast"
		_ftue_toast_panel.visible = false
		_ftue_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ftue_toast_panel.add_theme_stylebox_override("panel", _make_box(Color(0.08, 0.32, 0.18, 0.94), Color("#fde047"), 10, 2))
		_ftue_toast_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
		_ftue_toast_panel.offset_left = -230.0
		_ftue_toast_panel.offset_top = 34.0
		_ftue_toast_panel.offset_right = 230.0
		_ftue_toast_panel.offset_bottom = 94.0
		overlay.add_child(_ftue_toast_panel)

		_ftue_toast_lbl = Label.new()
		_ftue_toast_lbl.text = "แรงขึ้นทันตา! ต่อไปลองล่าของเกรด S และพระเครื่องกรอบทองกันเลย!"
		_ftue_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_ftue_toast_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_ftue_toast_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_ftue_toast_lbl.add_theme_font_size_override("font_size", 13)
		_ftue_toast_lbl.add_theme_color_override("font_color", Color("#fef9c3"))
		_ftue_toast_panel.add_child(_ftue_toast_lbl)

	# 3. Interactive Before/After Equip Tutorial Modal
	_ftue_equip_overlay = ColorRect.new()
	_ftue_equip_overlay.name = "FtueEquipOverlay"
	_ftue_equip_overlay.visible = false
	_ftue_equip_overlay.z_index = 80
	_ftue_equip_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ftue_equip_overlay.color = Color(0.05, 0.04, 0.03, 0.84)
	add_child(_ftue_equip_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ftue_equip_overlay.add_child(center)

	_ftue_equip_modal = PanelContainer.new()
	_ftue_equip_modal.custom_minimum_size = Vector2(468, 0)
	_ftue_equip_modal.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM, Color("#22c55e"), 14, 3))
	center.add_child(_ftue_equip_modal)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	_ftue_equip_modal.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)

	var hdr := Label.new()
	hdr.text = "ล้วงครั้งแรกสำเร็จ! ได้ของเด็ดเกรด B!"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 20)
	hdr.add_theme_color_override("font_color", COLOR_CRIMSON)
	vbox.add_child(hdr)

	var icon_center := CenterContainer.new()
	vbox.add_child(icon_center)
	var icon_frame := PanelContainer.new()
	icon_frame.custom_minimum_size = Vector2(96, 96)
	icon_frame.add_theme_stylebox_override("panel", _make_box(COLOR_DARK, Color("#22c55e"), 12, 3))
	icon_center.add_child(icon_frame)

	_ftue_weapon_icon_rect = TextureRect.new()
	_ftue_weapon_icon_rect.custom_minimum_size = Vector2(80, 80)
	_ftue_weapon_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ftue_weapon_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_frame.add_child(_ftue_weapon_icon_rect)

	_ftue_weapon_name_lbl = Label.new()
	_ftue_weapon_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ftue_weapon_name_lbl.add_theme_font_size_override("font_size", 17)
	_ftue_weapon_name_lbl.add_theme_color_override("font_color", Color("#15803d"))
	vbox.add_child(_ftue_weapon_name_lbl)

	var compare_card := PanelContainer.new()
	compare_card.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM_CARD, COLOR_GOLD_BRIGHT, 10, 2))
	vbox.add_child(compare_card)

	_ftue_compare_lbl = Label.new()
	_ftue_compare_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ftue_compare_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ftue_compare_lbl.add_theme_font_size_override("font_size", 15)
	_ftue_compare_lbl.add_theme_color_override("font_color", COLOR_DARK)
	compare_card.add_child(_ftue_compare_lbl)

	_ftue_equip_btn = Button.new()
	_ftue_equip_btn.custom_minimum_size = Vector2(0, 56)
	_ftue_equip_btn.add_theme_font_size_override("font_size", 17)
	_ftue_equip_btn.text = "สวมใส่ทันที แล้วลองหวดเลย!"
	_style_button(_ftue_equip_btn, COLOR_GOLD, COLOR_CRIMSON, COLOR_CREAM)
	_ftue_equip_btn.pressed.connect(_on_ftue_equip_now_pressed)
	vbox.add_child(_ftue_equip_btn)


func _update_ftue_steal_pointer(btn_pos: Vector2, btn_w: float) -> void:
	if _ftue_pointer_panel == null:
		return
	if SaveManager.is_tutorial_first_steal_done():
		_ftue_pointer_panel.visible = false
		return
	var stage_w: float = maxf(patrol_stage_panel.size.x, 516.0)
	var pw: float = 228.0
	var ph: float = 46.0
	# Patch M.1.1: Anchor FTUE box cleanly beside [ล้วง!] (never on top of walk-by character sprite!)
	var px: float = btn_pos.x - pw - 8.0
	if px < 8.0:
		px = minf(btn_pos.x + btn_w + 8.0, stage_w - pw - 8.0)
	var py: float = clampf(btn_pos.y - 6.0, 32.0, 148.0)
	_ftue_pointer_panel.position = Vector2(px, py)
	_ftue_pointer_panel.size = Vector2(pw, ph)
	_ftue_pointer_panel.z_index = 46
	_ftue_pointer_panel.visible = true


func _hide_ftue_steal_pointer() -> void:
	if _ftue_pointer_panel != null:
		_ftue_pointer_panel.visible = false


func _play_ftue_reveal_and_open_equip_modal(dropped_weapon: Dictionary, sh_info: Dictionary = {}) -> void:
	_ftue_pending_weapon = dropped_weapon.duplicate(true)
	_play_golden_flash()
	_play_sfx("gacha_ssr")
	_trigger_screen_shake(5.5, 0.18)

	var icon_path: String = str(dropped_weapon.get("icon_path", "res://assets/items/weapon/wp_barbed_bat.webp"))
	if _ftue_weapon_icon_rect != null and ResourceLoader.exists(icon_path):
		_ftue_weapon_icon_rect.texture = load(icon_path) as Texture2D

	var w_name: String = str(dropped_weapon.get("name_th", dropped_weapon.get("name", "ไม้เบสบอลพันเทป 2499")))
	var w_rar: String = str(dropped_weapon.get("rarity", "B")).to_upper()
	if _ftue_weapon_name_lbl != null:
		_ftue_weapon_name_lbl.text = "อาวุธใหม่: %s [เกรด %s]" % [w_name, w_rar]

	var pwr_before: int = maxi(int(SaveManager.computed_stats.get("PWR", 10)), 1)
	var w_stats: Dictionary = dropped_weapon.get("stats", dropped_weapon.get("mod", {})) as Dictionary
	var pwr_gain: int = maxi(int(w_stats.get("PWR", 8)), 1)
	var pwr_after: int = pwr_before + pwr_gain
	var dmg_before: int = maxi(int(SaveManager.computed_stats.get("base_dmg", 12 + pwr_before * 3)), 1)
	var dmg_after: int = 12 + pwr_after * 3
	var pct_jump: int = maxi(int(round((float(dmg_after - dmg_before) / float(dmg_before)) * 100.0)), 1)

	if _ftue_compare_lbl != null:
		var sh_line: String = ""
		var sh_cnt: int = int(sh_info.get("amount", sh_info.get("count", 0)))
		var sh_rar: String = str(sh_info.get("type", sh_info.get("rarity", "C"))).to_upper()
		if sh_cnt > 0:
			var inv_sh: int = int(SaveManager.get_shards().get(sh_rar, 0))
			sh_line = "\nเศษของแถม (Shard): +%d เกรด %s (เข้าคลังแล้ว มี %d ชิ้น)" % [sh_cnt, sh_rar, inv_sh]
		_ftue_compare_lbl.text = "พลังโจมตี (PWR): %d → %d  (+%d)\nดาเมจต่อหมัด: %d → %d  (+%d%%!)%s" % [
			pwr_before, pwr_after, pwr_gain, dmg_before, dmg_after, pct_jump, sh_line,
		]

	if _ftue_equip_overlay != null:
		_ftue_equip_overlay.visible = true
		if _ftue_equip_modal != null:
			_ftue_equip_modal.scale = Vector2(0.86, 0.86)
			_ftue_equip_modal.pivot_offset = Vector2(234.0, 180.0)
			var tw: Tween = create_tween()
			tw.tween_property(_ftue_equip_modal, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_ftue_equip_now_pressed() -> void:
	var uid: String = str(_ftue_pending_weapon.get("uid", ""))
	if not uid.is_empty():
		var eq_cats: Array[String] = SaveManager.get_equipped_categories()
		var rep_cat: String = ""
		if not eq_cats.has("weapon") and eq_cats.size() >= ConfigManager.get_max_equipped_slots():
			rep_cat = eq_cats[eq_cats.size() - 1]
		NetworkService.equip_item(uid, rep_cat)
	SaveManager.mark_tutorial_first_steal_done()
	_ftue_pending_weapon = {}
	_ftue_glow_hits_remaining = 5

	if _ftue_equip_overlay != null:
		_ftue_equip_overlay.visible = false
	_hide_ftue_steal_pointer()

	if player_avatar != null:
		if player_avatar.has_method("apply_from_state"):
			player_avatar.call("apply_from_state", SaveManager.state)
		if player_avatar.has_method("play_raise_weapon"):
			player_avatar.call("play_raise_weapon")

	_play_sfx("coin")
	_play_golden_flash()
	_show_ftue_congrats_toast()


func _show_ftue_congrats_toast() -> void:
	if _ftue_toast_panel == null:
		return
	_ftue_toast_panel.visible = true
	_ftue_toast_panel.modulate = Color.WHITE
	var tw: Tween = create_tween()
	tw.tween_interval(3.8)
	tw.tween_property(_ftue_toast_panel, "modulate:a", 0.0, 0.45)
	tw.tween_callback(func() -> void:
		if _ftue_toast_panel != null:
			_ftue_toast_panel.visible = false
	)


func is_ftue_equip_modal_visible() -> bool:
	return _ftue_equip_overlay != null and _ftue_equip_overlay.visible


func trigger_ftue_equip_now_for_test() -> void:
	_on_ftue_equip_now_pressed()



