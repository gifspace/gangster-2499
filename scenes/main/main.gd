extends Control

## Main Mobile UI Shell for 2499 อันธพาลครองเมือง (540x960 portrait).
## Provides Top HUD, collapsible Debug Bar, Center Sub-scene Container, and 5-tab Bottom Nav.

const COLOR_CRIMSON := Color("#8b1e24")
const COLOR_GOLD := Color("#b45309")
const COLOR_CREAM := Color("#faf6ef")
const COLOR_CREAM_CARD := Color("#f3ead8")
const COLOR_DARK := Color("#1f2937")
const COLOR_MUTED := Color("#6b7280")

const SOI_PATROL_TAB_SCENE: PackedScene = preload("res://scenes/soi_patrol/soi_patrol_tab.tscn")
const CHARACTER_TAB_SCENE: PackedScene = preload("res://scenes/avatar/character_tab.tscn")
const ACTIVITIES_TAB_SCENE: PackedScene = preload("res://scenes/activities/activities_tab.tscn")
const BATTLE_REPLAY_TAB_SCENE: PackedScene = preload("res://scenes/battle_replay/battle_replay_tab.tscn")
const SOCIAL_CHAT_TAB_SCENE: PackedScene = preload("res://scenes/social_chat/social_chat_tab.tscn")
const CHARACTER_CREATOR_SCENE: PackedScene = preload("res://scenes/onboarding/character_creator.tscn")
const SHOP_MODAL_SCENE: PackedScene = preload("res://scenes/main/shop_modal.tscn")
const WELCOME_BACK_MODAL_SCENE: PackedScene = preload("res://scenes/main/welcome_back_modal.tscn")
const AMULET_INSPECT_MODAL_SCENE: PackedScene = preload("res://scenes/avatar/amulet_inspect_modal.tscn")
const BLACK_MARKET_PANEL_SCENE: PackedScene = preload("res://scenes/market/black_market_panel.tscn")

const TAB_DEFS: Array[Dictionary] = [
	{"id": "soi_patrol", "label": "ซอย", "subtitle": "Async Soi Patrol (Day 3)"},
	{"id": "avatar", "label": "ตัวละคร", "subtitle": "6+1 Layer Kunio Avatar, Evolution & Reroll (Day 2)"},
	{"id": "activities", "label": "งาน", "subtitle": "10 กิจกรรมคูลดาวน์ Wave 1–3 (Day 4)"},
	{"id": "battle_replay", "label": "ตีกัน", "subtitle": "Auto-Battle 10–15 วิ & ซูมขิง (Day 5)"},
	{"id": "social_chat", "label": "แชต", "subtitle": "Auto-Log Broadcast & บิดดิ้ง (Day 6)"},
]

@onready var root_bg: ColorRect = %RootBg
@onready var top_hud_panel: PanelContainer = %TopHudPanel
@onready var player_name_label: Label = %PlayerNameLabel
@onready var location_label: Label = %LocationLabel
@onready var tier_badge_label: Label = %TierBadgeLabel
@onready var shop_button: Button = %ShopButton
@onready var debug_toggle_button: Button = %DebugToggleButton
@onready var exp_bar: ProgressBar = %ExpBar
@onready var exp_label: Label = %ExpLabel
@onready var cash_label: Label = %CashLabel
@onready var gems_label: Label = %GemsLabel
@onready var stamina_label: Label = %StaminaLabel

@onready var debug_bar_panel: PanelContainer = %DebugBarPanel
@onready var btn_add_cash: Button = %BtnAddCash
@onready var btn_add_gems: Button = %BtnAddGems
@onready var btn_add_exp: Button = %BtnAddExp
@onready var btn_reset_save: Button = %BtnResetSave
@onready var btn_add_random_item: Button = %BtnAddRandomItem

@onready var sub_scene_container: MarginContainer = %SubSceneContainer
@onready var bottom_nav_panel: PanelContainer = %BottomNavPanel
@onready var nav_bar: HBoxContainer = %NavBar

var _active_tab_id: String = "avatar"
var _active_sub_scene: Node = null
var _onboarding_overlay: Control = null
var _shop_modal: Control = null
var _black_market_panel: Control = null
var _welcome_back_modal: Control = null
var _amulet_inspect_modal: Control = null
var _nav_buttons: Dictionary = {}
var _auto_logs: Array[String] = []
var _pending_bidding_target: Dictionary = {}
var _placeholder_title: Label
var _placeholder_subtitle: Label
var _placeholder_body: Label


func _ready() -> void:
	_apply_retro_theme()
	debug_bar_panel.visible = false
	_setup_hud_currency_icons()
	_build_bottom_nav()
	_build_patch_d_debug_row()
	_connect_signals()
	_refresh_hud()
	if bool(SaveManager.state.get("onboarding_completed", false)):
		_select_tab("soi_patrol")
	else:
		_show_onboarding_creator()
	_check_and_show_welcome_back()
	_handle_telegram_start_param()
	EventBus.post_auto_log("ยินดีต้อนรับสู่ %s — พร้อมลุยซอย!" % str(ConfigManager.get_meta_info().get("project", "2499")), "system")


func _setup_hud_currency_icons() -> void:
	_insert_label_icon(cash_label, "res://assets/ui/icon_cash.webp", "CashIcon")
	_insert_label_icon(gems_label, "res://assets/ui/icon_gem.webp", "GemIcon")


func _insert_label_icon(target_lbl: Label, path: String, node_name: String) -> void:
	if target_lbl == null or target_lbl.get_parent() == null or not ResourceLoader.exists(path):
		return
	var tex: Texture2D = load(path) as Texture2D
	if tex == null:
		return
	var rect := TextureRect.new()
	rect.name = node_name
	rect.texture = tex
	rect.custom_minimum_size = Vector2(20, 20)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var parent: Node = target_lbl.get_parent()
	parent.add_child(rect)
	parent.move_child(rect, target_lbl.get_index())


func _check_and_show_onboarding() -> void:
	if not bool(SaveManager.state.get("onboarding_completed", false)):
		_show_onboarding_creator()


func _check_and_show_welcome_back() -> void:
	if not bool(SaveManager.state.get("onboarding_completed", false)):
		return
	if SaveManager.has_pending_idle_reward():
		open_welcome_back_modal(SaveManager.get_pending_idle_reward())


func _set_main_shell_paused_for_onboarding(paused: bool) -> void:
	var main_vbox: Control = get_node_or_null("MainVBox") as Control
	if main_vbox != null:
		main_vbox.visible = not paused
		main_vbox.process_mode = Node.PROCESS_MODE_DISABLED if paused else Node.PROCESS_MODE_INHERIT
	if paused and sub_scene_container != null:
		for child in sub_scene_container.get_children():
			child.queue_free()
		_active_sub_scene = null


func _show_onboarding_creator() -> void:
	_set_main_shell_paused_for_onboarding(true)
	if _onboarding_overlay != null and is_instance_valid(_onboarding_overlay):
		_onboarding_overlay.visible = true
		_onboarding_overlay.z_index = 100
		return
	var creator: Control = CHARACTER_CREATOR_SCENE.instantiate() as Control
	creator.z_index = 100
	add_child(creator)
	_onboarding_overlay = creator
	if creator.has_signal("onboarding_finished"):
		creator.connect("onboarding_finished", _on_onboarding_finished)


func _on_onboarding_finished() -> void:
	if _onboarding_overlay != null and is_instance_valid(_onboarding_overlay):
		_onboarding_overlay.queue_free()
	_onboarding_overlay = null
	_set_main_shell_paused_for_onboarding(false)
	_refresh_hud()
	_select_tab("soi_patrol")


func is_onboarding_visible() -> bool:
	return _onboarding_overlay != null and is_instance_valid(_onboarding_overlay) and _onboarding_overlay.visible


func get_onboarding_overlay() -> Control:
	return _onboarding_overlay


func _apply_retro_theme() -> void:
	root_bg.color = COLOR_CREAM

	var hud_style := _make_box(COLOR_CRIMSON, COLOR_GOLD, 0, 2)
	hud_style.border_width_top = 0
	hud_style.border_width_left = 0
	hud_style.border_width_right = 0
	top_hud_panel.add_theme_stylebox_override("panel", hud_style)

	var debug_style := _make_box(COLOR_DARK, COLOR_GOLD, 0, 1)
	debug_style.border_width_top = 0
	debug_style.border_width_left = 0
	debug_style.border_width_right = 0
	debug_bar_panel.add_theme_stylebox_override("panel", debug_style)

	var nav_style := _make_box(COLOR_DARK, COLOR_GOLD, 0, 2)
	nav_style.border_width_bottom = 0
	nav_style.border_width_left = 0
	nav_style.border_width_right = 0
	bottom_nav_panel.add_theme_stylebox_override("panel", nav_style)

	var exp_bg := _make_box(COLOR_DARK, COLOR_GOLD, 4, 1)
	var exp_fill := _make_box(COLOR_GOLD, COLOR_CREAM, 4, 0)
	exp_bar.add_theme_stylebox_override("background", exp_bg)
	exp_bar.add_theme_stylebox_override("fill", exp_fill)

	player_name_label.add_theme_color_override("font_color", COLOR_CREAM)
	location_label.add_theme_color_override("font_color", COLOR_CREAM_CARD)
	tier_badge_label.add_theme_color_override("font_color", COLOR_CREAM)
	exp_label.add_theme_color_override("font_color", COLOR_CREAM)
	cash_label.add_theme_color_override("font_color", COLOR_CREAM)
	gems_label.add_theme_color_override("font_color", COLOR_CREAM)
	stamina_label.add_theme_color_override("font_color", COLOR_CREAM)

	_style_action_button(shop_button, COLOR_GOLD, COLOR_CREAM, COLOR_CREAM)
	_style_action_button(debug_toggle_button, COLOR_DARK, COLOR_GOLD, COLOR_CREAM)
	_style_action_button(btn_add_cash, COLOR_CRIMSON, COLOR_GOLD, COLOR_CREAM)
	_style_action_button(btn_add_gems, COLOR_CRIMSON, COLOR_GOLD, COLOR_CREAM)
	_style_action_button(btn_add_exp, COLOR_GOLD, COLOR_CREAM, COLOR_CREAM)
	_style_action_button(btn_reset_save, COLOR_DARK, COLOR_CRIMSON, COLOR_CREAM)
	_style_action_button(btn_add_random_item, COLOR_GOLD, COLOR_CRIMSON, COLOR_CREAM)


func _make_box(bg: Color, border: Color, radius: int, border_w: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_corner_radius_all(radius)
	box.set_border_width_all(border_w)
	return box


func _style_action_button(btn: Button, bg: Color, border: Color, text_col: Color) -> void:
	btn.add_theme_stylebox_override("normal", _make_box(bg, border, 6, 1))
	btn.add_theme_stylebox_override("hover", _make_box(bg.lightened(0.12), border, 6, 1))
	btn.add_theme_stylebox_override("pressed", _make_box(bg.darkened(0.12), border, 6, 1))
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)


func _build_bottom_nav() -> void:
	for child in nav_bar.get_children():
		child.queue_free()
	_nav_buttons.clear()

	for tab_def in TAB_DEFS:
		var tab_id: String = str(tab_def["id"])
		var btn := Button.new()
		btn.text = str(tab_def["label"])
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 56)
		btn.add_theme_font_size_override("font_size", 16)
		btn.pressed.connect(_select_tab.bind(tab_id))
		nav_bar.add_child(btn)
		_nav_buttons[tab_id] = btn


func _connect_signals() -> void:
	shop_button.pressed.connect(func() -> void:
		_play_sfx("ui_click")
		open_shop_modal()
	)
	debug_toggle_button.pressed.connect(func() -> void:
		_play_sfx("ui_click")
		_on_debug_toggle_pressed()
	)
	btn_add_cash.pressed.connect(_on_add_cash_pressed)
	btn_add_gems.pressed.connect(_on_add_gems_pressed)
	btn_add_exp.pressed.connect(_on_add_exp_pressed)
	btn_reset_save.pressed.connect(_on_reset_save_pressed)
	btn_add_random_item.pressed.connect(_on_add_random_item_pressed)

	EventBus.currency_changed.connect(_on_currency_changed)
	EventBus.exp_changed.connect(_on_exp_changed)
	EventBus.level_changed.connect(_on_level_changed)
	EventBus.idle_reward_ready.connect(_on_idle_reward_ready)
	EventBus.stats_recalculated.connect(_on_stats_recalculated)
	EventBus.auto_log_posted.connect(_on_auto_log_posted)
	EventBus.tier_upgraded.connect(_on_tier_upgraded)
	EventBus.stamina_changed.connect(_on_stamina_changed)
	EventBus.bidding_requested.connect(_on_bidding_requested)
	EventBus.open_tab_requested.connect(_select_tab)
	EventBus.open_shop_requested.connect(_on_open_shop_requested)
	EventBus.open_black_market_requested.connect(open_black_market_panel)
	EventBus.amulet_obtained_rare.connect(open_amulet_inspect_modal)


func open_amulet_inspect_modal(item_data: Dictionary) -> void:
	var vfx: Node = get_node_or_null("/root/VfxManager")
	if vfx != null and vfx.has_method("is_reveal_open") and bool(vfx.call("is_reveal_open")):
		return
	if _amulet_inspect_modal == null or not is_instance_valid(_amulet_inspect_modal):
		_amulet_inspect_modal = AMULET_INSPECT_MODAL_SCENE.instantiate() as Control
		add_child(_amulet_inspect_modal)
	move_child(_amulet_inspect_modal, get_child_count() - 1)
	if _amulet_inspect_modal.has_method("open_for_amulet"):
		_amulet_inspect_modal.call("open_for_amulet", item_data, true)


func get_amulet_inspect_modal() -> Control:
	return _amulet_inspect_modal


func _play_sfx(sfx_name: String) -> void:
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", sfx_name)


func _select_tab(tab_id: String) -> void:
	if _active_tab_id != tab_id:
		_play_sfx("ui_click")
	_active_tab_id = tab_id
	for key in _nav_buttons.keys():
		var btn: Button = _nav_buttons[key]
		if str(key) == tab_id:
			_style_action_button(btn, COLOR_CRIMSON, COLOR_GOLD, COLOR_CREAM)
		else:
			_style_action_button(btn, COLOR_DARK, COLOR_MUTED, COLOR_CREAM_CARD)

	for child in sub_scene_container.get_children():
		child.queue_free()
	_active_sub_scene = null
	_placeholder_title = null
	_placeholder_subtitle = null
	_placeholder_body = null

	if tab_id == "soi_patrol":
		var patrol_tab: Node = SOI_PATROL_TAB_SCENE.instantiate()
		sub_scene_container.add_child(patrol_tab)
		_active_sub_scene = patrol_tab
		return

	if tab_id == "avatar":
		var char_tab: Node = CHARACTER_TAB_SCENE.instantiate()
		sub_scene_container.add_child(char_tab)
		_active_sub_scene = char_tab
		return

	if tab_id == "activities":
		var act_tab: Node = ACTIVITIES_TAB_SCENE.instantiate()
		sub_scene_container.add_child(act_tab)
		_active_sub_scene = act_tab
		return

	if tab_id == "battle_replay":
		var battle_tab: Node = BATTLE_REPLAY_TAB_SCENE.instantiate()
		sub_scene_container.add_child(battle_tab)
		_active_sub_scene = battle_tab
		return

	if tab_id == "social_chat":
		var social_tab: Node = SOCIAL_CHAT_TAB_SCENE.instantiate()
		sub_scene_container.add_child(social_tab)
		_active_sub_scene = social_tab
		if not _pending_bidding_target.is_empty() and social_tab.has_method("open_bidding_offer_for_target"):
			var target_copy: Dictionary = _pending_bidding_target.duplicate(true)
			_pending_bidding_target = {}
			social_tab.call("open_bidding_offer_for_target", target_copy)
		return

	_rebuild_placeholder_view(tab_id)


func _rebuild_placeholder_view(tab_id: String) -> void:

	var selected_def: Dictionary = {}
	for tab_def in TAB_DEFS:
		if str(tab_def["id"]) == tab_id:
			selected_def = tab_def
			break

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM_CARD, COLOR_GOLD, 10, 2))
	sub_scene_container.add_child(card)

	var inner_margin := MarginContainer.new()
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		inner_margin.add_theme_constant_override(side, 16)
	card.add_child(inner_margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	inner_margin.add_child(vbox)

	_placeholder_title = Label.new()
	_placeholder_title.text = str(selected_def.get("label", tab_id))
	_placeholder_title.add_theme_font_size_override("font_size", 24)
	_placeholder_title.add_theme_color_override("font_color", COLOR_CRIMSON)
	vbox.add_child(_placeholder_title)

	_placeholder_subtitle = Label.new()
	_placeholder_subtitle.text = str(selected_def.get("subtitle", ""))
	_placeholder_subtitle.add_theme_font_size_override("font_size", 14)
	_placeholder_subtitle.add_theme_color_override("font_color", COLOR_GOLD)
	vbox.add_child(_placeholder_subtitle)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	_placeholder_body = Label.new()
	_placeholder_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_placeholder_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_placeholder_body.add_theme_font_size_override("font_size", 15)
	_placeholder_body.add_theme_color_override("font_color", COLOR_DARK)
	scroll.add_child(_placeholder_body)

	_update_placeholder_body()


func _update_placeholder_body() -> void:
	if _placeholder_body == null:
		return

	var tier_num: int = int(SaveManager.state.get("tier", 1))
	var tier_data: Dictionary = ConfigManager.get_tier_data(tier_num)
	var stats: Dictionary = SaveManager.computed_stats
	var lines: PackedStringArray = PackedStringArray()

	match _active_tab_id:
		"soi_patrol":
			lines.append("สถานะซอย: %s (%s)" % [str(SaveManager.state.get("soi_id", "")), str(SaveManager.state.get("province", ""))])
			lines.append("ขั้นปัจจุบัน: Tier %d — %s" % [tier_num, str(tier_data.get("name", ""))])
			lines.append("คูลดาวน์ขโมยพื้นฐาน: %d วินาที" % int(tier_data.get("steal_cooldown_sec", 0)))
			lines.append("เรตดรอปไอเทมสวมใส่ (ขโมยเท่านั้น): %.1f%%" % (float(stats.get("item_drop_rate", 0.01)) * 100.0))
			lines.append("ตัวคูณ Active EXP เปิดจอ: x%.2f" % float(stats.get("active_exp_mult", 1.5)))
		"avatar":
			lines.append("ช่องอวัยวะที่ปลดล็อก: %d / %d" % [int(tier_data.get("unlocked_body_slots", 0)), ConfigManager.get_body_part_slots().size()])
			lines.append("ค่ารีโรล (ล็อก 0 / 1 / 2 / 3+): %d / %d / %d / %d Gems" % [
				ConfigManager.get_reroll_cost(0),
				ConfigManager.get_reroll_cost(1),
				ConfigManager.get_reroll_cost(2),
				ConfigManager.get_reroll_cost(3),
			])
			lines.append("Pity Counter: %d" % int(SaveManager.state.get("pity_counter", 0)))
			lines.append("สเตตัสรวม: PWR %d | DEX %d | AGI %d | CHA %d | LCK %d | AURA %d" % [
				int(stats.get("PWR", 0)),
				int(stats.get("DEX", 0)),
				int(stats.get("AGI", 0)),
				int(stats.get("CHA", 0)),
				int(stats.get("LCK", 0)),
				int(stats.get("AURA", 0)),
			])
			lines.append("เรตดรอปไอเทม (เพดาน %.0f%%–%.0f%%): %.2f%%" % [
				float(ConfigManager.get_constant("steal_item_drop_rate_min", 0.01)) * 100.0,
				float(ConfigManager.get_constant("steal_item_drop_rate_max", 0.10)) * 100.0,
				float(stats.get("item_drop_rate", 0.01)) * 100.0,
			])
		"activities":
			var wave1: Array = ConfigManager.get_activities_by_wave(1)
			var all_acts: Array = ConfigManager.get_activities_by_wave(3)
			lines.append("โหลดกิจกรรมจาก game_config.json แล้ว %d รายการ (Wave 1 พร้อมเปิด %d รายการ):" % [all_acts.size(), wave1.size()])
			for entry in wave1:
				if entry is Dictionary:
					var act: Dictionary = entry
					var cd_minutes: int = int(floor(float(act.get("cooldown_sec", 0)) / 60.0))
					lines.append("• %s (CD %d นาที)" % [str(act.get("name", "")), cd_minutes])
		"battle_replay":
			var stam: Dictionary = SaveManager.get_stamina_snapshot()
			lines.append("แต้มยกพวกตี (Brawl Stamina): %d / %d" % [int(stam["brawl_current"]), int(stam["brawl_max"])])
			lines.append("พลังโจมตีซอยโบนัส: +%.0f%%" % (float(stats.get("soi_atk_pct", 0.0)) * 100.0))
			lines.append("หน้าจอ Auto-Battle Replay 10–15 วิ พร้อมช็อตซูมอาวุธระดับ S+ จะเชื่อมต่อใน Day 5")
		"social_chat":
			if not _pending_bidding_target.is_empty():
				lines.append("คำขอประมูลซื้อตัวด่วน (พร้อมเปิดบิดดิ้ง Day 6):")
				lines.append("• เป้าหมาย: %s (%s • Tier %d)" % [
					str(_pending_bidding_target.get("player_name", "")),
					str(_pending_bidding_target.get("soi_id", "")),
					int(_pending_bidding_target.get("tier", 1)),
				])
				lines.append("• ค่าตัวประเมิน: %d Cash | อาวุธเด่น: [%s] %s" % [
					int(_pending_bidding_target.get("bid_value", 0)),
					str(_pending_bidding_target.get("rarity", "S")),
					str(_pending_bidding_target.get("featured_item", "")),
				])
				lines.append("")
			lines.append("Auto-Log Broadcast ล่าสุด (ไม่ใช้ AI):")
			if _auto_logs.is_empty():
				lines.append("• ยังไม่มีข้อความในซอย")
			else:
				for msg in _auto_logs:
					lines.append("• %s" % msg)

	_placeholder_body.text = "\n".join(lines)


func _refresh_hud() -> void:
	var st: Dictionary = SaveManager.state
	var tier_num: int = int(st.get("tier", 1))
	var lv_num: int = int(st.get("level", 1))
	var tier_data: Dictionary = ConfigManager.get_tier_data(tier_num)
	var tier_name: String = str(tier_data.get("name", "ขั้น %d" % tier_num))

	player_name_label.text = str(st.get("player_name", ""))
	location_label.text = "%s • %s" % [str(st.get("province", "")), str(st.get("soi_id", ""))]
	tier_badge_label.text = "Lv.%d • ขั้น %d: %s" % [lv_num, tier_num, tier_name]

	_update_currency_labels(int(st.get("cash", 0)), int(st.get("gems", 0)))
	_update_exp_bar(float(st.get("exp", 0)), tier_num)
	_update_stamina_label()


func _update_currency_labels(cash: int, gems: int) -> void:
	cash_label.text = "Cash: %d" % cash
	gems_label.text = "Gems: %d" % gems


func _update_exp_bar(_exp_val: float, _tier_num: int) -> void:
	var lv: int = int(SaveManager.state.get("level", 1))
	var cur_exp: int = int(SaveManager.state.get("exp", 0))
	var exp_to_next: int = SaveManager.get_exp_to_next_level(lv)
	exp_bar.max_value = float(maxi(exp_to_next, 1))
	exp_bar.value = clampf(float(cur_exp), 0.0, float(maxi(exp_to_next, 1)))
	exp_label.text = "Lv.%d | EXP %d / %d" % [lv, cur_exp, exp_to_next]
	_update_stamina_label()


func _update_stamina_label() -> void:
	var stam: Dictionary = SaveManager.get_stamina_snapshot()
	stamina_label.text = "ขโมย %d/%d | ตี %d/%d" % [
		int(stam["steal_current"]),
		int(stam["steal_max"]),
		int(stam["brawl_current"]),
		int(stam["brawl_max"]),
	]


func _on_debug_toggle_pressed() -> void:
	debug_bar_panel.visible = not debug_bar_panel.visible


func _on_add_cash_pressed() -> void:
	SaveManager.add_cash(1000)


func _on_add_gems_pressed() -> void:
	SaveManager.add_gems(100)


func _on_add_exp_pressed() -> void:
	SaveManager.add_active_exp_hours(1.0)


func _on_reset_save_pressed() -> void:
	SaveManager.reset_save()
	_refresh_hud()
	_update_placeholder_body()
	if _active_sub_scene != null and _active_sub_scene.has_method("refresh_all"):
		_active_sub_scene.call("refresh_all")
	_show_onboarding_creator()


func _on_add_random_item_pressed() -> void:
	var item: Dictionary = ConfigManager.generate_random_equipment_item()
	if item.is_empty():
		return
	NetworkService.grant_item_to_player(item, "debug")
	EventBus.post_auto_log(
		"[เทส] สุ่มได้ไอเทม [%s] %s เข้าคลัง" % [str(item.get("rarity", "C")), str(item.get("name", ""))],
		"debug"
	)


func _build_patch_d_debug_row() -> void:
	var dbg_vbox: VBoxContainer = debug_bar_panel.get_node_or_null("DebugMargin/DebugVBox") as VBoxContainer
	if dbg_vbox == null:
		return
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	dbg_vbox.add_child(row)

	var btn_kit := Button.new()
	btn_kit.text = "+ชุด 4 หมวด"
	btn_kit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_kit.custom_minimum_size = Vector2(0, 26)
	btn_kit.add_theme_font_size_override("font_size", 10)
	_style_action_button(btn_kit, Color("#1e3a8a"), COLOR_GOLD, COLOR_CREAM)
	btn_kit.pressed.connect(_on_debug_grant_4cat_kit)
	row.add_child(btn_kit)

	var btn_mythic := Button.new()
	btn_mythic.text = "เสกพระ MYTHIC"
	btn_mythic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_mythic.custom_minimum_size = Vector2(0, 26)
	btn_mythic.add_theme_font_size_override("font_size", 10)
	_style_action_button(btn_mythic, Color("#7e22ce"), Color("#fde047"), COLOR_CREAM)
	btn_mythic.pressed.connect(_on_debug_grant_mythic_amulet)
	row.add_child(btn_mythic)

	var btn_block := Button.new()
	btn_block.text = "เทส: เหนียว!"
	btn_block.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_block.custom_minimum_size = Vector2(0, 26)
	btn_block.add_theme_font_size_override("font_size", 10)
	_style_action_button(btn_block, Color("#b45309"), COLOR_CREAM, COLOR_CREAM)
	btn_block.pressed.connect(_on_debug_boss_miracle.bind("invuln"))
	row.add_child(btn_block)

	var btn_cheat := Button.new()
	btn_cheat.text = "เทส: แคล้วคลาด!"
	btn_cheat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_cheat.custom_minimum_size = Vector2(0, 26)
	btn_cheat.add_theme_font_size_override("font_size", 10)
	_style_action_button(btn_cheat, COLOR_CRIMSON, Color("#fde047"), COLOR_CREAM)
	btn_cheat.pressed.connect(_on_debug_boss_miracle.bind("cheat_death"))
	row.add_child(btn_cheat)

	var btn_hot := Button.new()
	btn_hot.name = "BtnDebugHotTimeToggle"
	btn_hot.text = "สลับ Hot-Time"
	btn_hot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_hot.custom_minimum_size = Vector2(0, 26)
	btn_hot.add_theme_font_size_override("font_size", 10)
	_style_action_button(btn_hot, COLOR_GOLD, COLOR_CREAM, COLOR_CREAM)
	btn_hot.pressed.connect(func() -> void:
		SaveManager.cycle_debug_hot_time()
	)
	row.add_child(btn_hot)


func _on_debug_grant_4cat_kit() -> void:
	for item_id in ["wp_gold_guitar", "am_silver_naga_2499", "fx_vespa_1956", "dr_street_sneakers"]:
		var inst: Dictionary = ConfigManager.create_equipment_instance(item_id)
		if not inst.is_empty():
			NetworkService.grant_item_to_player(inst, "debug_kit")
	EventBus.post_auto_log("[เทส] เสกชุด 4 หมวด (อาวุธ + พระ + เวสป้า + รองเท้า) เข้าคลังแล้ว!", "debug")
	_select_tab("avatar")


func _on_debug_grant_mythic_amulet() -> void:
	var am: Dictionary = ConfigManager.create_equipment_instance("am_benjapakee_soiluek")
	if not am.is_empty():
		NetworkService.grant_item_to_player(am, "debug_mythic")


func _on_debug_boss_miracle(mode: String) -> void:
	_select_tab("soi_patrol")
	var eq_map: Dictionary = SaveManager.state.get("equipment", {})
	var cur_am: Variant = eq_map.get("amulet", {})
	var has_benja: bool = (cur_am is Dictionary and str((cur_am as Dictionary).get("id", "")) == "am_benjapakee_soiluek")
	if not has_benja:
		var am: Dictionary = ConfigManager.create_equipment_instance("am_benjapakee_soiluek")
		if not am.is_empty():
			# Put straight into inventory & equip cleanly without reopening modal during combat test
			var inv: Array = SaveManager.state.get("inventory", [])
			inv.append(am)
			SaveManager.state["inventory"] = inv
			SaveManager.register_codex_unlock("items", "am_benjapakee_soiluek")
			SaveManager.register_codex_unlock("amulets", "am_benjapakee_soiluek")
			var equipped_cats: Array[String] = SaveManager.get_equipped_categories()
			var rep_cat: String = ""
			if not equipped_cats.has("amulet") and equipped_cats.size() >= ConfigManager.get_max_equipped_slots():
				rep_cat = equipped_cats[equipped_cats.size() - 1]
			NetworkService.equip_item(str(am["uid"]), rep_cat)
	if _active_sub_scene != null and _active_sub_scene.has_method("debug_jump_to_boss_and_hit"):
		_active_sub_scene.call("debug_jump_to_boss_and_hit", mode)


func _on_currency_changed(cash: int, gems: int) -> void:
	_update_currency_labels(cash, gems)


func _on_exp_changed(exp_val: float, tier_num: int) -> void:
	_update_exp_bar(exp_val, tier_num)


func _on_level_changed(_lv: int, _exp: int, _exp_to_next: int) -> void:
	_refresh_hud()


func _on_idle_reward_ready(summary: Dictionary) -> void:
	if bool(SaveManager.state.get("onboarding_completed", false)):
		open_welcome_back_modal(summary)


func _on_stats_recalculated(_stats_dict: Dictionary) -> void:
	_refresh_hud()
	_update_placeholder_body()


func _on_tier_upgraded(_new_tier: int) -> void:
	_refresh_hud()
	_update_placeholder_body()


func _on_stamina_changed(_steal_cur: int, _steal_max: int, _brawl_cur: int, _brawl_max: int) -> void:
	_update_stamina_label()


func _on_auto_log_posted(message: String, category: String) -> void:
	_auto_logs.push_front("[%s] %s" % [category.to_upper(), message])
	if _auto_logs.size() > 20:
		_auto_logs.resize(20)
	if _active_tab_id == "social_chat":
		_update_placeholder_body()


func _on_bidding_requested(target_player: Dictionary) -> void:
	_pending_bidding_target = target_player.duplicate(true)
	_select_tab("social_chat")


func open_shop_modal() -> Control:
	if _shop_modal != null and is_instance_valid(_shop_modal):
		_shop_modal.visible = true
		if _shop_modal.has_method("refresh_all"):
			_shop_modal.call("refresh_all")
		return _shop_modal
	var modal: Control = SHOP_MODAL_SCENE.instantiate() as Control
	add_child(modal)
	_shop_modal = modal
	return modal


func get_shop_modal() -> Control:
	return _shop_modal


func open_black_market_panel() -> Control:
	if _black_market_panel != null and is_instance_valid(_black_market_panel):
		_black_market_panel.visible = true
		move_child(_black_market_panel, get_child_count() - 1)
		if _black_market_panel.has_method("open_panel"):
			_black_market_panel.call("open_panel")
		return _black_market_panel
	var panel: Control = BLACK_MARKET_PANEL_SCENE.instantiate() as Control
	add_child(panel)
	_black_market_panel = panel
	if panel.has_method("open_panel"):
		panel.call("open_panel")
	return panel


func get_black_market_panel() -> Control:
	return _black_market_panel


func open_welcome_back_modal(summary: Dictionary = {}) -> Control:
	var data: Dictionary = summary if not summary.is_empty() else SaveManager.get_pending_idle_reward()
	if _welcome_back_modal != null and is_instance_valid(_welcome_back_modal):
		if _welcome_back_modal.has_method("open_with_summary"):
			_welcome_back_modal.call("open_with_summary", data)
		return _welcome_back_modal
	var modal: Control = WELCOME_BACK_MODAL_SCENE.instantiate() as Control
	add_child(modal)
	_welcome_back_modal = modal
	if modal.has_method("open_with_summary"):
		modal.call("open_with_summary", data)
	return modal


func get_welcome_back_modal() -> Control:
	return _welcome_back_modal


func _on_open_shop_requested(_focus_section: String = "") -> void:
	open_shop_modal()


func _handle_telegram_start_param() -> void:
	var tg_bridge: Node = get_node_or_null("/root/TelegramBridge")
	if tg_bridge == null or not tg_bridge.has_method("get_start_param"):
		return
	var sp: String = str(tg_bridge.call("get_start_param"))
	if sp.is_empty():
		return
	if sp.begins_with("bid_") or sp == "tab_social_chat":
		_select_tab("social_chat")
	elif sp.begins_with("counter_") or sp.begins_with("hottime_"):
		_select_tab("soi_patrol")
	elif sp == "shop":
		open_shop_modal()
