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
const PROMOTION_CONFIRM_MODAL_SCENE: PackedScene = preload("res://scenes/common/promotion_confirm_modal.tscn")
const ITEM_DETAIL_MODAL_SCENE: PackedScene = preload("res://scenes/common/item_detail_modal.tscn")
const CODEX_ENCYCLOPEDIA_SCENE: PackedScene = preload("res://scenes/codex/codex_encyclopedia.tscn")
const FEATURE_UNLOCK_MODAL_SCENE: PackedScene = preload("res://scenes/common/feature_unlock_modal.tscn")

const TAB_DEFS: Array[Dictionary] = [
	{"id": "soi_patrol", "label": "ซอย", "icon": "res://assets/ui/nav_soi.webp", "subtitle": "เดินซอย 2499 • ล้วงกระเป๋า & ลุยเวฟ"},
	{"id": "avatar", "label": "ตัวละคร", "icon": "res://assets/ui/nav_hero.webp", "subtitle": "สถานะ • กระเป๋า & ตีบวก • ลูกน้อง • หิ้งพระ & ตลาดมืด"},
	{"id": "activities", "label": "งาน", "icon": "res://assets/ui/nav_jobs.webp", "subtitle": "กิจกรรมประจำซอย • ภารกิจรายวัน • อาชีพ", "unlock_feature": "activities_jobs", "lock_badge": "Lv.7"},
	{"id": "battle_replay", "label": "ตีกัน", "icon": "res://assets/ui/nav_brawl.webp", "subtitle": "ยกพวกตี 5v5 • เวทีมวย • สงครามชิงถิ่น", "unlock_feature": "tier2_suite", "lock_badge": "Lv.10"},
	{"id": "social_chat", "label": "แชต", "icon": "res://assets/ui/nav_chat.webp", "subtitle": "แชตซอย • บัญชีแค้น • ตลาดประมูลซื้อตัว"},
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
var _pending_character_subtab: String = ""
var _onboarding_overlay: Control = null
var _shop_modal: Control = null
var _black_market_panel: Control = null
var _welcome_back_modal: Control = null
var _amulet_inspect_modal: Control = null
var _promotion_modal: Control = null
var _item_detail_modal: Control = null
var _codex_encyclopedia: Control = null
var _feature_unlock_modal: Control = null
var _debug_modal: Control = null
var _daily_quests_layer: CanvasLayer = null
var _daily_quests_modal: Control = null
var _quest_toast_layer: CanvasLayer = null
var _quest_toast_btn: Button = null
var _quest_toast_tween: Tween = null
var _hud_currency_pop_count: int = 0
var _nav_buttons: Dictionary = {}
var _nav_red_dots: Dictionary = {}
var _nav_lock_pills: Dictionary = {}
var _evo_ready_banner: Button = null
var _evo_pulse_tween: Tween = null
var _audio_mute_button: Button = null
var _fight_stamina_label: Label = null
var _hud_timer_accum: float = 0.0
var _auto_logs: Array[String] = []
var _pending_bidding_target: Dictionary = {}
var _placeholder_title: Label
var _placeholder_subtitle: Label
var _placeholder_body: Label


func _ready() -> void:
	_apply_retro_theme()
	var show_dbg: bool = is_debug_ui_allowed()
	debug_toggle_button.visible = show_dbg
	debug_bar_panel.visible = false
	_setup_hud_currency_icons()
	_setup_audio_toggle_button()
	_setup_evo_ready_banner()
	_build_bottom_nav()
	_build_patch_d_debug_row()
	_connect_signals()
	_refresh_hud()
	_refresh_notification_badges()
	if bool(SaveManager.state.get("onboarding_completed", false)):
		_select_tab("soi_patrol")
	else:
		_show_onboarding_creator()
	_check_and_show_welcome_back()
	_handle_telegram_start_param()
	EventBus.post_auto_log("ยินดีต้อนรับสู่ %s — พร้อมลุยซอย!" % str(ConfigManager.get_meta_info().get("project", "2499")), "system")


func is_debug_ui_allowed() -> bool:
	return UIStyle2499.is_debug_ui_allowed()


func _process(delta: float) -> void:
	_hud_timer_accum += delta
	if _hud_timer_accum >= 1.0:
		_hud_timer_accum = 0.0
		_update_stamina_label()


func _exit_tree() -> void:
	for modal_ref in [_shop_modal, _black_market_panel, _welcome_back_modal, _amulet_inspect_modal, _promotion_modal, _item_detail_modal, _codex_encyclopedia, _feature_unlock_modal, _debug_modal]:
		if modal_ref != null and is_instance_valid(modal_ref):
			modal_ref.queue_free()
	if _daily_quests_layer != null and is_instance_valid(_daily_quests_layer):
		_daily_quests_layer.queue_free()
	if _quest_toast_layer != null and is_instance_valid(_quest_toast_layer):
		_quest_toast_layer.queue_free()
	_shop_modal = null
	_black_market_panel = null
	_welcome_back_modal = null
	_amulet_inspect_modal = null
	_promotion_modal = null
	_item_detail_modal = null
	_codex_encyclopedia = null
	_feature_unlock_modal = null
	_debug_modal = null
	_daily_quests_layer = null
	_daily_quests_modal = null
	_quest_toast_layer = null
	_quest_toast_btn = null


func _setup_hud_currency_icons() -> void:
	_wrap_label_in_hud_pill(cash_label, "cash_pill", "CashPill", Color("#FACC15"), UIStyle2499.TEX_ICON_CASH, "IconCash", 1.05)
	_wrap_label_in_hud_pill(gems_label, "gem_pill", "GemPill", Color("#FFFFFF"), UIStyle2499.TEX_ICON_GEM, "IconGem", 0.70)
	_wrap_stamina_in_dual_icon_pill()


func _wrap_label_in_hud_pill(target_lbl: Label, pill_variant: String, pill_name: String, font_col: Color = Color("#FFFFFF"), icon_path: String = "", icon_name: String = "HudIcon", stretch_ratio: float = 1.0) -> void:
	if target_lbl == null or target_lbl.get_parent() == null:
		return
	var parent: Node = target_lbl.get_parent()
	if parent.get_node_or_null(pill_name) != null:
		return
	var idx: int = target_lbl.get_index()
	var pill := PanelContainer.new()
	pill.name = pill_name
	pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pill.size_flags_stretch_ratio = stretch_ratio
	pill.custom_minimum_size = Vector2(0, 26)
	pill.clip_contents = false
	UIStyle2499.apply_panel(pill, pill_variant)
	parent.add_child(pill)
	parent.move_child(pill, idx)
	var was_unique: bool = target_lbl.unique_name_in_owner
	parent.remove_child(target_lbl)

	var hb := HBoxContainer.new()
	hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 5)
	pill.add_child(hb)

	var ic_tex: Texture2D = UIStyle2499.load_tex(icon_path)
	if ic_tex != null:
		var tr := TextureRect.new()
		tr.name = icon_name
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(16, 16)
		tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tr.texture = ic_tex
		hb.add_child(tr)

	target_lbl.clip_text = false
	target_lbl.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	target_lbl.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	target_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	target_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	target_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var bold_f: Font = UIStyle2499.get_bold_font()
	if bold_f != null:
		target_lbl.add_theme_font_override("font", bold_f)
	target_lbl.add_theme_font_size_override("font_size", 13)
	target_lbl.add_theme_color_override("font_color", font_col)
	target_lbl.add_theme_color_override("font_outline_color", Color("#111111"))
	target_lbl.add_theme_constant_override("outline_size", 2)
	hb.add_child(target_lbl)
	target_lbl.owner = self
	if was_unique:
		target_lbl.unique_name_in_owner = true


func _wrap_stamina_in_dual_icon_pill() -> void:
	if stamina_label == null or stamina_label.get_parent() == null:
		return
	var parent: Node = stamina_label.get_parent()
	if parent.get_node_or_null("StaminaPill") != null:
		return
	var idx: int = stamina_label.get_index()
	var pill := PanelContainer.new()
	pill.name = "StaminaPill"
	pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pill.size_flags_stretch_ratio = 1.65
	pill.custom_minimum_size = Vector2(0, 26)
	pill.clip_contents = false
	UIStyle2499.apply_panel(pill, "stamina_pill")
	parent.add_child(pill)
	parent.move_child(pill, idx)
	var was_unique: bool = stamina_label.unique_name_in_owner
	parent.remove_child(stamina_label)

	var hb := HBoxContainer.new()
	hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 4)
	pill.add_child(hb)

	var bold_f: Font = UIStyle2499.get_bold_font()

	var steal_tex: Texture2D = UIStyle2499.load_tex(UIStyle2499.TEX_ICON_STEAL)
	if steal_tex != null:
		var tr_s := TextureRect.new()
		tr_s.name = "IconSteal"
		tr_s.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr_s.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr_s.custom_minimum_size = Vector2(16, 16)
		tr_s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tr_s.texture = steal_tex
		hb.add_child(tr_s)

	stamina_label.clip_text = false
	stamina_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	stamina_label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stamina_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stamina_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stamina_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if bold_f != null:
		stamina_label.add_theme_font_override("font", bold_f)
	stamina_label.add_theme_font_size_override("font_size", 12)
	stamina_label.add_theme_color_override("font_color", Color("#FFFFFF"))
	stamina_label.add_theme_color_override("font_outline_color", Color("#111111"))
	stamina_label.add_theme_constant_override("outline_size", 2)
	hb.add_child(stamina_label)
	stamina_label.owner = self
	if was_unique:
		stamina_label.unique_name_in_owner = true

	var sep := Label.new()
	sep.text = "|"
	sep.clip_text = false
	sep.add_theme_font_size_override("font_size", 11)
	sep.add_theme_color_override("font_color", Color("#CBD5E1"))
	sep.add_theme_color_override("font_outline_color", Color("#111111"))
	sep.add_theme_constant_override("outline_size", 1)
	hb.add_child(sep)

	var fight_tex: Texture2D = UIStyle2499.load_tex(UIStyle2499.TEX_ICON_FIGHT)
	if fight_tex != null:
		var tr_f := TextureRect.new()
		tr_f.name = "IconFight"
		tr_f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr_f.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr_f.custom_minimum_size = Vector2(16, 16)
		tr_f.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tr_f.texture = fight_tex
		hb.add_child(tr_f)

	_fight_stamina_label = Label.new()
	_fight_stamina_label.name = "FightStaminaLabel"
	_fight_stamina_label.text = "5/5"
	_fight_stamina_label.clip_text = false
	_fight_stamina_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	_fight_stamina_label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_fight_stamina_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if bold_f != null:
		_fight_stamina_label.add_theme_font_override("font", bold_f)
	_fight_stamina_label.add_theme_font_size_override("font_size", 12)
	_fight_stamina_label.add_theme_color_override("font_color", Color("#FACC15"))
	_fight_stamina_label.add_theme_color_override("font_outline_color", Color("#111111"))
	_fight_stamina_label.add_theme_constant_override("outline_size", 2)
	hb.add_child(_fight_stamina_label)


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
	root_bg.color = Color("#FFFDF5")

	UIStyle2499.apply_panel(top_hud_panel, "hud_bar")

	var debug_style := _make_box(Color("#161D36"), Color("#F59E0B"), 0, 2)
	debug_style.border_width_top = 0
	debug_style.border_width_left = 0
	debug_style.border_width_right = 0
	debug_bar_panel.add_theme_stylebox_override("panel", debug_style)

	UIStyle2499.apply_panel(bottom_nav_panel, "nav_bar")

	exp_bar.custom_minimum_size = Vector2(0, 12)
	exp_bar.add_theme_stylebox_override("background", UIStyle2499.get_panel_stylebox("hp_bar_bg"))
	var exp_fill := _make_box(Color("#F59E0B"), Color("#FDE047"), 2, 0)
	exp_bar.add_theme_stylebox_override("fill", exp_fill)

	player_name_label.add_theme_color_override("font_color", Color("#FFFFFF"))
	player_name_label.add_theme_font_size_override("font_size", 14)
	player_name_label.add_theme_color_override("font_outline_color", Color("#111111"))
	player_name_label.add_theme_constant_override("outline_size", 2)
	location_label.add_theme_color_override("font_color", Color("#CBD5E1"))
	location_label.add_theme_font_size_override("font_size", 10)
	tier_badge_label.add_theme_color_override("font_color", Color("#FDE047"))
	tier_badge_label.add_theme_font_size_override("font_size", 11)
	tier_badge_label.add_theme_color_override("font_outline_color", Color("#111111"))
	tier_badge_label.add_theme_constant_override("outline_size", 2)
	exp_label.add_theme_color_override("font_color", Color("#FFFFFF"))
	exp_label.add_theme_font_size_override("font_size", 11)
	exp_label.add_theme_color_override("font_outline_color", Color("#111111"))
	exp_label.add_theme_constant_override("outline_size", 2)
	cash_label.add_theme_color_override("font_color", Color("#FDE047"))
	gems_label.add_theme_color_override("font_color", Color("#7DD3FC"))
	stamina_label.add_theme_color_override("font_color", Color("#FEF3C7"))
	stamina_label.add_theme_font_size_override("font_size", 11)

	UIStyle2499.apply_button(shop_button, "gold", 12)
	shop_button.text = "ร้าน"
	var shop_tex: Texture2D = UIStyle2499.load_tex(UIStyle2499.TEX_ICON_SHOP)
	if shop_tex != null:
		shop_button.icon = shop_tex
		shop_button.expand_icon = true
		shop_button.add_theme_constant_override("icon_max_width", 18)
	shop_button.custom_minimum_size = Vector2(54, 28)
	UIStyle2499.apply_button(debug_toggle_button, "dark_wood", 10)
	debug_toggle_button.custom_minimum_size = Vector2(36, 28)
	UIStyle2499.apply_button(btn_add_cash, "crimson", 12)
	UIStyle2499.apply_button(btn_add_gems, "blue", 12)
	UIStyle2499.apply_button(btn_add_exp, "gold", 12)
	UIStyle2499.apply_button(btn_reset_save, "dark_wood", 12)
	UIStyle2499.apply_button(btn_add_random_item, "gold", 12)


func _make_box(bg: Color, border: Color, radius: int, border_w: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_corner_radius_all(radius)
	box.set_border_width_all(border_w)
	return box


func _style_action_button(btn: Button, bg: Color, _border: Color, _text_col: Color) -> void:
	var variant: String = "crimson"
	if bg == COLOR_GOLD or bg == Color("#d97706") or bg == Color("#b45309"):
		variant = "gold"
	elif bg == Color("#1e3a8a") or bg == Color("#2563eb"):
		variant = "blue"
	elif bg == Color("#7e22ce") or bg == Color("#7c3aed"):
		variant = "purple"
	elif bg == COLOR_DARK:
		variant = "dark_wood"
	elif bg == COLOR_CREAM or bg == COLOR_CREAM_CARD:
		variant = "cream"
	UIStyle2499.apply_button(btn, variant)


func _setup_audio_toggle_button() -> void:
	if shop_button == null or shop_button.get_parent() == null:
		return
	var row: Node = shop_button.get_parent()
	_audio_mute_button = Button.new()
	_audio_mute_button.name = "AudioToggleButton"
	_audio_mute_button.custom_minimum_size = Vector2(34, 28)
	_audio_mute_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_audio_mute_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_audio_mute_button.expand_icon = true
	_audio_mute_button.add_theme_constant_override("icon_max_width", 18)
	_sync_audio_toggle_text()
	UIStyle2499.apply_button(_audio_mute_button, "blue", 11)
	_audio_mute_button.pressed.connect(func() -> void:
		var am: Node = get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("toggle_muted"):
			am.call("toggle_muted")
		_sync_audio_toggle_text()
	)
	row.add_child(_audio_mute_button)
	row.move_child(_audio_mute_button, shop_button.get_index())


func _sync_audio_toggle_text() -> void:
	if _audio_mute_button == null:
		return
	var am: Node = get_node_or_null("/root/AudioManager")
	var muted: bool = bool(am.call("is_muted")) if (am != null and am.has_method("is_muted")) else false
	var ic_path: String = UIStyle2499.TEX_ICON_SOUND_OFF if muted else UIStyle2499.TEX_ICON_SOUND_ON
	var tex: Texture2D = UIStyle2499.load_tex(ic_path)
	if tex != null:
		_audio_mute_button.icon = tex
		_audio_mute_button.text = ""
	else:
		_audio_mute_button.text = "เงียบ" if muted else "เสียง"
	_audio_mute_button.tooltip_text = "ปิดเสียง" if muted else "เปิดเสียง"


func _setup_evo_ready_banner() -> void:
	var main_vbox: Node = get_node_or_null("MainVBox")
	if main_vbox == null or sub_scene_container == null:
		return
	_evo_ready_banner = Button.new()
	_evo_ready_banner.name = "EvoReadyBannerButton"
	_evo_ready_banner.visible = false
	_evo_ready_banner.custom_minimum_size = Vector2(0, 42)
	_evo_ready_banner.clip_text = true
	_evo_ready_banner.text = "พร้อมเลื่อนขั้นแล้ว! กดเลย! (รับเกรด S ฟรี!)"
	var star_tex: Texture2D = UIStyle2499.load_tex(UIStyle2499.TEX_ICON_STAR)
	if star_tex != null:
		_evo_ready_banner.icon = star_tex
		_evo_ready_banner.expand_icon = true
		_evo_ready_banner.add_theme_constant_override("icon_max_width", 22)
	UIStyle2499.apply_button(_evo_ready_banner, "gold", 15)
	var dot := _create_red_dot_badge()
	dot.visible = true
	_evo_ready_banner.add_child(dot)
	_evo_ready_banner.pressed.connect(func() -> void:
		_play_sfx("gacha_ssr")
		open_promotion_confirm_modal()
	)
	main_vbox.add_child(_evo_ready_banner)
	main_vbox.move_child(_evo_ready_banner, sub_scene_container.get_index())


func _create_red_dot_badge() -> Panel:
	var dot := Panel.new()
	dot.name = "RedDotBadge"
	dot.visible = false
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	dot.offset_left = -16.0
	dot.offset_top = 4.0
	dot.offset_right = -4.0
	dot.offset_bottom = 16.0
	var st := StyleBoxFlat.new()
	st.bg_color = Color("#ef4444")
	st.border_color = Color("#fef08a")
	st.set_border_width_all(2)
	st.set_corner_radius_all(8)
	dot.add_theme_stylebox_override("panel", st)
	return dot


func _refresh_notification_badges() -> void:
	var can_evo: bool = SaveManager.can_evolve_now()
	if _evo_ready_banner != null:
		var evo: Dictionary = SaveManager.get_evolution_status()
		var next_t: int = int(evo.get("next_tier", 2))
		var next_n: String = str(evo.get("next_name", "ขั้น %d" % next_t))
		_evo_ready_banner.text = "พร้อมเลื่อนขั้น %d (%s) แล้ว! กดเลย!" % [next_t, next_n]
		_evo_ready_banner.visible = can_evo
		if can_evo and DisplayServer.get_name() != "headless":
			if _evo_pulse_tween == null or not _evo_pulse_tween.is_valid():
				_evo_pulse_tween = create_tween().set_loops()
				_evo_pulse_tween.tween_property(_evo_ready_banner, "modulate", Color(1.16, 1.08, 0.82, 1.0), 0.55).set_trans(Tween.TRANS_SINE)
				_evo_pulse_tween.tween_property(_evo_ready_banner, "modulate", Color.WHITE, 0.55).set_trans(Tween.TRANS_SINE)
		else:
			if _evo_pulse_tween != null and _evo_pulse_tween.is_valid():
				_evo_pulse_tween.kill()
			_evo_pulse_tween = null
			_evo_ready_banner.modulate = Color.WHITE

	if _nav_red_dots.has("avatar"):
		(_nav_red_dots["avatar"] as Control).visible = SaveManager.has_character_attention_badge()
	if _nav_red_dots.has("activities"):
		(_nav_red_dots["activities"] as Control).visible = SaveManager.has_activities_attention_badge()
	for tab_def in TAB_DEFS:
		var tid: String = str(tab_def["id"])
		var feat: String = str(tab_def.get("unlock_feature", ""))
		if not feat.is_empty() and _nav_lock_pills.has(tid):
			var pill: Control = _nav_lock_pills[tid] as Control
			if pill != null:
				pill.visible = not SaveManager.is_feature_unlocked(feat)


func _build_bottom_nav() -> void:
	for child in nav_bar.get_children():
		child.queue_free()
	_nav_buttons.clear()
	_nav_red_dots.clear()
	_nav_lock_pills.clear()

	for tab_def in TAB_DEFS:
		var tab_id: String = str(tab_def["id"])
		var btn := Button.new()
		btn.text = str(tab_def["label"])
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 62)
		btn.clip_text = true
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		btn.expand_icon = true
		btn.add_theme_constant_override("icon_max_width", 30)
		var ic_path: String = str(tab_def.get("icon", ""))
		var ic_tex: Texture2D = UIStyle2499.load_tex(ic_path)
		if ic_tex != null:
			btn.icon = ic_tex
		UIStyle2499.apply_button(btn, "nav_inactive", 13)
		btn.pressed.connect(_select_tab.bind(tab_id))
		var dot := _create_red_dot_badge()
		btn.add_child(dot)
		var lock_txt: String = str(tab_def.get("lock_badge", ""))
		if not lock_txt.is_empty():
			var pill := Label.new()
			pill.name = "NavLockPill_%s" % tab_id
			pill.text = lock_txt
			pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pill.set_anchors_preset(Control.PRESET_TOP_LEFT)
			pill.offset_left = 3.0
			pill.offset_top = 2.0
			pill.add_theme_font_size_override("font_size", 10)
			pill.add_theme_color_override("font_color", Color("#FDE047"))
			pill.add_theme_color_override("font_outline_color", Color("#111111"))
			pill.add_theme_constant_override("outline_size", 3)
			btn.add_child(pill)
			_nav_lock_pills[tab_id] = pill
		nav_bar.add_child(btn)
		_nav_buttons[tab_id] = btn
		_nav_red_dots[tab_id] = dot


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
	EventBus.open_character_subtab_requested.connect(_on_open_character_subtab_requested)
	EventBus.badges_refresh_requested.connect(_refresh_notification_badges)
	EventBus.stat_points_changed.connect(func(_rem: int) -> void: _refresh_notification_badges())
	EventBus.feature_unlocked.connect(show_feature_unlock_modal)
	EventBus.inventory_changed.connect(func(_inv: Array) -> void: _refresh_notification_badges())
	EventBus.shards_changed.connect(func(_sh: Dictionary) -> void: _refresh_notification_badges())
	EventBus.item_shards_changed.connect(func(_sh: Dictionary) -> void: _refresh_notification_badges())
	EventBus.daily_quests_updated.connect(func(_pts: int) -> void: _refresh_notification_badges())
	EventBus.open_shop_requested.connect(_on_open_shop_requested)
	EventBus.open_black_market_requested.connect(open_black_market_panel)
	EventBus.amulet_obtained_rare.connect(open_amulet_inspect_modal)
	EventBus.open_promotion_modal_requested.connect(open_promotion_confirm_modal)
	EventBus.open_item_detail_requested.connect(open_item_detail_modal)
	EventBus.open_codex_encyclopedia_requested.connect(open_codex_encyclopedia)
	EventBus.open_daily_quests_requested.connect(open_daily_quests_modal)
	EventBus.daily_quest_completed.connect(_on_daily_quest_completed_toast)
	EventBus.hud_currency_pop_requested.connect(_on_hud_currency_pop)
	EventBus.reset_save_requested.connect(_on_reset_save_pressed)


func _on_open_character_subtab_requested(subtab_id: String) -> void:
	_pending_character_subtab = subtab_id
	if _active_tab_id == "avatar" and _active_sub_scene != null and _active_sub_scene.has_method("select_sub_tab"):
		_active_sub_scene.call("select_sub_tab", subtab_id)
		_pending_character_subtab = ""
		return
	_select_tab("avatar")


func _attach_to_modal_layer(modal: Control, z_order: int = 85) -> void:
	var vfx: Node = get_node_or_null("/root/VfxManager")
	if vfx != null and vfx.has_method("attach_modal"):
		vfx.call("attach_modal", modal, z_order)
	else:
		if modal.get_parent() != self:
			add_child(modal)
		move_child(modal, get_child_count() - 1)


func open_promotion_confirm_modal() -> Control:
	if _promotion_modal == null or not is_instance_valid(_promotion_modal):
		_promotion_modal = PROMOTION_CONFIRM_MODAL_SCENE.instantiate() as Control
		if _promotion_modal.has_signal("promotion_completed"):
			_promotion_modal.connect("promotion_completed", func(_res: Dictionary) -> void:
				_refresh_hud()
				_refresh_notification_badges()
				if _active_sub_scene != null and _active_sub_scene.has_method("refresh_all"):
					_active_sub_scene.call("refresh_all")
			)
	_attach_to_modal_layer(_promotion_modal, 95)
	if _promotion_modal.has_method("open_modal"):
		_promotion_modal.call("open_modal")
	return _promotion_modal


func get_promotion_confirm_modal() -> Control:
	return _promotion_modal


func open_item_detail_modal(payload: Dictionary) -> Control:
	if _item_detail_modal == null or not is_instance_valid(_item_detail_modal):
		_item_detail_modal = ITEM_DETAIL_MODAL_SCENE.instantiate() as Control
		if _item_detail_modal.has_signal("item_changed"):
			_item_detail_modal.connect("item_changed", func() -> void:
				_refresh_hud()
				_refresh_notification_badges()
				if _active_sub_scene != null and _active_sub_scene.has_method("refresh_all"):
					_active_sub_scene.call("refresh_all")
				if _codex_encyclopedia != null and is_instance_valid(_codex_encyclopedia) and _codex_encyclopedia.visible and _codex_encyclopedia.has_method("refresh"):
					_codex_encyclopedia.call("refresh")
			)
	_attach_to_modal_layer(_item_detail_modal, 96)
	if _item_detail_modal.has_method("open_for_payload"):
		_item_detail_modal.call("open_for_payload", payload)
	return _item_detail_modal


func get_item_detail_modal() -> Control:
	return _item_detail_modal


func open_codex_encyclopedia(initial_category: String = "weapon") -> Control:
	if _codex_encyclopedia == null or not is_instance_valid(_codex_encyclopedia):
		_codex_encyclopedia = CODEX_ENCYCLOPEDIA_SCENE.instantiate() as Control
	_attach_to_modal_layer(_codex_encyclopedia, 90)
	if _codex_encyclopedia.has_method("open_panel"):
		_codex_encyclopedia.call("open_panel", initial_category)
	return _codex_encyclopedia


func get_codex_encyclopedia() -> Control:
	return _codex_encyclopedia


func open_amulet_inspect_modal(item_data: Dictionary) -> void:
	var vfx: Node = get_node_or_null("/root/VfxManager")
	if vfx != null and vfx.has_method("is_reveal_open") and bool(vfx.call("is_reveal_open")):
		return
	if _amulet_inspect_modal == null or not is_instance_valid(_amulet_inspect_modal):
		_amulet_inspect_modal = AMULET_INSPECT_MODAL_SCENE.instantiate() as Control
	_attach_to_modal_layer(_amulet_inspect_modal, 92)
	if _amulet_inspect_modal.has_method("open_for_amulet"):
		_amulet_inspect_modal.call("open_for_amulet", item_data, true)


func get_amulet_inspect_modal() -> Control:
	return _amulet_inspect_modal


func _play_sfx(sfx_name: String) -> void:
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", sfx_name)


func _select_tab(tab_id: String) -> void:
	if tab_id == "patrol":
		tab_id = "soi_patrol"
	elif tab_id == "social":
		tab_id = "social_chat"
	if _active_tab_id != tab_id:
		_play_sfx("ui_click")
	_active_tab_id = tab_id
	for key in _nav_buttons.keys():
		var btn: Button = _nav_buttons[key]
		if str(key) == tab_id:
			UIStyle2499.apply_button(btn, "nav_active", 13)
		else:
			UIStyle2499.apply_button(btn, "nav_inactive", 13)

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
		if not _pending_character_subtab.is_empty() and char_tab.has_method("select_sub_tab"):
			var sub_copy: String = _pending_character_subtab
			_pending_character_subtab = ""
			char_tab.call("select_sub_tab", sub_copy)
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
			lines.append("สเตตัสรวม: PWR %d | DEF %d | DEX %d | AGI %d | LCK %d | AURA %d" % [
				int(stats.get("PWR", 0)),
				int(stats.get("DEF", 0)),
				int(stats.get("DEX", 0)),
				int(stats.get("AGI", 0)),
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
			lines.append("ประกาศสด Auto-Log ล่าสุด:")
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
	location_label.text = "%s • %s • %s" % [str(st.get("province", "")), str(st.get("soi_id", "")), tier_name]
	tier_badge_label.text = "Lv.%d ขั้น %d" % [lv_num, tier_num]

	_update_currency_labels(int(st.get("cash", 0)), int(st.get("gems", 0)))
	_update_exp_bar(float(st.get("exp", 0)), tier_num)
	_update_stamina_label()


static func _format_hud_cash(cash: int) -> String:
	var av: float = absf(float(cash))
	var sgn: String = "-" if cash < 0 else ""
	if av >= 1_000_000_000.0:
		return "%s%.1fB" % [sgn, av / 1_000_000_000.0]
	if av >= 1_000_000.0:
		return "%s%.1fM" % [sgn, av / 1_000_000.0]
	if av >= 1_000.0:
		return "%s%.1fK" % [sgn, av / 1_000.0]
	return "%s%d" % [sgn, int(av)]


func _update_currency_labels(cash: int, gems: int) -> void:
	cash_label.text = _format_hud_cash(cash)
	gems_label.text = "%d" % gems


func _update_exp_bar(_exp_val: float, _tier_num: int) -> void:
	var lv: int = int(SaveManager.state.get("level", 1))
	var cur_exp: int = int(SaveManager.state.get("exp", 0))
	var exp_to_next: int = SaveManager.get_exp_to_next_level(lv)
	exp_bar.max_value = float(maxi(exp_to_next, 1))
	exp_bar.value = clampf(float(cur_exp), 0.0, float(maxi(exp_to_next, 1)))
	exp_label.text = "EXP %d/%d" % [cur_exp, exp_to_next]
	_update_stamina_label()


func _update_stamina_label() -> void:
	var stam: Dictionary = SaveManager.get_stamina_snapshot()
	var s_cur: int = int(stam["steal_current"])
	var s_max: int = int(stam["steal_max"])
	stamina_label.text = "%d/%d" % [s_cur, s_max]
	if s_cur < s_max:
		var rem_s: int = int(stam.get("steal_refill_remaining_sec", SaveManager.get_steal_stamina_refill_remaining()))
		@warning_ignore("integer_division")
		var mins: int = rem_s / 60
		var secs: int = rem_s % 60
		stamina_label.tooltip_text = "แต้มล้วง %d/%d • เติม +1 ใน %02d:%02d" % [s_cur, s_max, mins, secs]
	else:
		stamina_label.tooltip_text = "แต้มล้วงเต็ม %d/%d" % [s_cur, s_max]
	if _fight_stamina_label != null:
		_fight_stamina_label.text = "%d/%d" % [int(stam["brawl_current"]), int(stam["brawl_max"])]


func _on_debug_toggle_pressed() -> void:
	if _debug_modal != null and is_instance_valid(_debug_modal) and _debug_modal.visible:
		close_debug_dev_modal()
	else:
		open_debug_dev_modal()


func get_debug_dev_modal() -> Control:
	return _debug_modal


func close_debug_dev_modal() -> void:
	if _debug_modal != null and is_instance_valid(_debug_modal):
		_debug_modal.visible = false
	if debug_bar_panel != null:
		debug_bar_panel.visible = false


func _close_all_modals_for_reset() -> void:
	close_debug_dev_modal()
	for modal_ref in [_shop_modal, _black_market_panel, _welcome_back_modal, _amulet_inspect_modal, _promotion_modal, _item_detail_modal, _codex_encyclopedia, _feature_unlock_modal, _daily_quests_modal]:
		if modal_ref != null and is_instance_valid(modal_ref):
			modal_ref.visible = false
	var vfx: Node = get_node_or_null("/root/VfxManager")
	if vfx != null and vfx.has_method("get_modal_layer"):
		var ml: Node = vfx.call("get_modal_layer") as Node
		if ml != null:
			var info_m: Control = ml.get_node_or_null("InfoPopupModal") as Control
			if info_m != null and is_instance_valid(info_m):
				info_m.visible = false


func open_debug_dev_modal() -> Control:
	if _debug_modal == null or not is_instance_valid(_debug_modal):
		_debug_modal = _build_debug_dev_modal()
	_attach_to_modal_layer(_debug_modal, 98)
	_debug_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_debug_modal.visible = true
	_refresh_debug_modal_status()
	return _debug_modal


func _refresh_debug_modal_status(custom_msg: String = "") -> void:
	if _debug_modal == null or not is_instance_valid(_debug_modal):
		return
	var lbl: Label = _debug_modal.find_child("DbgStatusLabel", true, false) as Label
	if lbl == null:
		return
	var stam: Dictionary = SaveManager.get_stamina_snapshot()
	var base_info: String = "Stage %d (สูงสุด %d) | Cash %s | Gems %d | ล้วง %d/%d" % [
		SaveManager.get_current_stage(),
		SaveManager.get_highest_unlocked_stage(),
		UIStyle2499.format_cash_compact(int(SaveManager.state.get("cash", 0))),
		int(SaveManager.state.get("gems", 0)),
		int(stam.get("steal_current", 0)),
		int(stam.get("steal_max", 10)),
	]
	lbl.text = custom_msg + "\n" + base_info if not custom_msg.is_empty() else base_info


func _build_debug_dev_modal() -> Control:
	var overlay := ColorRect.new()
	overlay.name = "DebugDevModal"
	overlay.color = Color(0.05, 0.04, 0.04, 0.82)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var card := PanelContainer.new()
	card.name = "DebugDevCard"
	card.custom_minimum_size = Vector2(492.0, 0.0)
	UIStyle2499.apply_panel(card, "modal")
	center.add_child(card)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 14)
	card.add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	margin.add_child(vb)

	# Title row
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	vb.add_child(hdr)

	var title_lbl := Label.new()
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.text = "DBG • โหมดผู้พัฒนา (2499 Dev Tools)"
	title_lbl.add_theme_font_size_override("font_size", 18)
	title_lbl.add_theme_color_override("font_color", COLOR_CRIMSON)
	hdr.add_child(title_lbl)

	var btn_x := Button.new()
	btn_x.name = "BtnDbgCloseX"
	btn_x.text = "X"
	btn_x.custom_minimum_size = Vector2(36, 36)
	UIStyle2499.apply_button(btn_x, "dark_wood", 14)
	btn_x.pressed.connect(close_debug_dev_modal)
	hdr.add_child(btn_x)

	# Status bar
	var status_lbl := Label.new()
	status_lbl.name = "DbgStatusLabel"
	status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_lbl.add_theme_font_size_override("font_size", 12)
	status_lbl.add_theme_color_override("font_color", COLOR_DARK)
	vb.add_child(status_lbl)

	# Prominent Red Reset Save button
	var btn_reset_big := Button.new()
	btn_reset_big.name = "BtnDbgModalResetSave"
	btn_reset_big.text = "เริ่มต้นใหม่ / Reset Save"
	btn_reset_big.custom_minimum_size = Vector2(0, 48)
	UIStyle2499.apply_button(btn_reset_big, "crimson", 16)
	btn_reset_big.pressed.connect(func() -> void:
		_play_sfx("ui_click")
		_on_reset_save_pressed()
	)
	vb.add_child(btn_reset_big)

	# Core Dev Actions (2-column grid)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	vb.add_child(grid)

	var core_specs: Array[Dictionary] = [
		{"name": "BtnDbgAdd100kCash", "label": "+100K Cash", "variant": "gold", "cb": _dbg_add_100k_cash},
		{"name": "BtnDbgAdd500Gems", "label": "+500 Gems", "variant": "blue", "cb": _dbg_add_500_gems},
		{"name": "BtnDbgRefillSteal", "label": "เติมแต้มล้วง 10/10", "variant": "gold", "cb": _dbg_refill_steal},
		{"name": "BtnDbgSkip5Stages", "label": "ข้าม +5 ด่าน", "variant": "purple", "cb": _dbg_skip_5_stages},
		{"name": "BtnDbgSpawnBoss", "label": "เสกบอสทันที", "variant": "crimson", "cb": _dbg_spawn_boss},
		{"name": "BtnDbgUnlockAllStages", "label": "ปลดล็อกทุกด่าน", "variant": "blue", "cb": _dbg_unlock_all_stages},
	]
	for spec in core_specs:
		var b := Button.new()
		b.name = str(spec["name"])
		b.text = str(spec["label"])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 44)
		UIStyle2499.apply_button(b, str(spec["variant"]), 14)
		var cb: Callable = spec["cb"] as Callable
		b.pressed.connect(func() -> void:
			_play_sfx("ui_click")
			cb.call()
		)
		grid.add_child(b)

	# Secondary QA tools row
	var extra_grid := GridContainer.new()
	extra_grid.columns = 3
	extra_grid.add_theme_constant_override("h_separation", 6)
	extra_grid.add_theme_constant_override("v_separation", 6)
	vb.add_child(extra_grid)

	var extra_specs: Array[Dictionary] = [
		{"name": "BtnDbgAddExp1h", "label": "+1 ชม. EXP", "variant": "cream", "cb": _on_add_exp_pressed},
		{"name": "BtnDbgRandomItem", "label": "+สุ่มไอเทม", "variant": "cream", "cb": _on_add_random_item_pressed},
		{"name": "BtnDbgGrant4Kit", "label": "+ชุด 4 หมวด", "variant": "cream", "cb": _dbg_grant_4kit_close},
		{"name": "BtnDbgGrantMythic", "label": "เสกพระ MYTHIC", "variant": "cream", "cb": _on_debug_grant_mythic_amulet},
		{"name": "BtnDbgHotTime", "label": "สลับ Hot-Time", "variant": "cream", "cb": _dbg_cycle_hot_time},
		{"name": "BtnDbgResetCD", "label": "รีเซ็ต CD", "variant": "cream", "cb": _dbg_reset_all_cd},
	]
	for espec in extra_specs:
		var eb := Button.new()
		eb.name = str(espec["name"])
		eb.text = str(espec["label"])
		eb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		eb.custom_minimum_size = Vector2(0, 34)
		UIStyle2499.apply_button(eb, str(espec["variant"]), 12)
		var ecb: Callable = espec["cb"] as Callable
		eb.pressed.connect(func() -> void:
			_play_sfx("ui_click")
			ecb.call()
			_refresh_debug_modal_status()
		)
		extra_grid.add_child(eb)

	var btn_close := Button.new()
	btn_close.name = "BtnDbgCloseBottom"
	btn_close.text = "ปิดหน้าต่าง DBG"
	btn_close.custom_minimum_size = Vector2(0, 42)
	UIStyle2499.apply_button(btn_close, "dark_wood", 14)
	btn_close.pressed.connect(close_debug_dev_modal)
	vb.add_child(btn_close)

	return overlay


func _dbg_add_100k_cash() -> void:
	SaveManager.add_cash(100000)
	_refresh_hud()
	_refresh_debug_modal_status("เพิ่มเงิน +100,000 Cash แล้ว!")


func _dbg_add_500_gems() -> void:
	SaveManager.add_gems(500)
	_refresh_hud()
	_refresh_debug_modal_status("เพิ่มเพชร +500 Gems แล้ว!")


func _dbg_refill_steal() -> void:
	SaveManager.debug_refill_steal_stamina()
	_refresh_hud()
	if _active_sub_scene != null and _active_sub_scene.has_method("refresh_all"):
		_active_sub_scene.call("refresh_all")
	_refresh_debug_modal_status("เติมแต้มล้วงเต็ม 10/10 และล้างคูลดาวน์แล้ว!")


func _dbg_skip_5_stages() -> void:
	var st: int = SaveManager.debug_skip_stages(5)
	_refresh_hud()
	if _active_sub_scene != null:
		if _active_sub_scene.has_method("refresh_all"):
			_active_sub_scene.call("refresh_all")
		if _active_sub_scene.has_method("_spawn_wave"):
			_active_sub_scene.call("_spawn_wave", 1)
	_refresh_debug_modal_status("ข้ามไปยัง Stage %d เรียบร้อย!" % st)


func _dbg_spawn_boss() -> void:
	if _active_tab_id != "soi_patrol" or _active_sub_scene == null or not is_instance_valid(_active_sub_scene):
		_select_tab("soi_patrol")
	if _active_sub_scene != null and is_instance_valid(_active_sub_scene) and _active_sub_scene.has_method("challenge_stage_boss"):
		_active_sub_scene.call("challenge_stage_boss")
	close_debug_dev_modal()


func _dbg_unlock_all_stages() -> void:
	var high: int = SaveManager.debug_unlock_all_stages(50)
	_refresh_hud()
	if _active_sub_scene != null and _active_sub_scene.has_method("refresh_all"):
		_active_sub_scene.call("refresh_all")
	_refresh_debug_modal_status("ปลดล็อกทุกด่าน (Stage 1–%d) แล้ว!" % high)


func _dbg_grant_4kit_close() -> void:
	close_debug_dev_modal()
	_on_debug_grant_4cat_kit()


func _dbg_cycle_hot_time() -> void:
	SaveManager.cycle_debug_hot_time()
	_refresh_debug_modal_status("สลับเหตุการณ์ Hot-Time แล้ว!")


func _dbg_reset_all_cd() -> void:
	SaveManager.reset_all_activity_cooldowns()
	if _active_sub_scene != null and _active_sub_scene.has_method("refresh_all"):
		_active_sub_scene.call("refresh_all")
	_refresh_debug_modal_status("รีเซ็ตคูลดาวน์กิจกรรมทั้งหมดแล้ว!")


func _on_add_cash_pressed() -> void:
	SaveManager.add_cash(100000)


func _on_add_gems_pressed() -> void:
	SaveManager.add_gems(500)


func _on_add_exp_pressed() -> void:
	SaveManager.add_active_exp_hours(1.0)


func _on_reset_save_pressed() -> void:
	_close_all_modals_for_reset()
	SaveManager.reset_save()
	_refresh_hud()
	_refresh_notification_badges()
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

	# Row 3: Developer test buttons moved cleanly out of player UI (Activities W1-3 / Reset CD / Patrol tests)
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 4)
	dbg_vbox.add_child(row2)

	for w in [1, 2, 3]:
		var btn_w := Button.new()
		btn_w.text = "งาน W1" if w == 1 else ("งาน W1-%d" % w)
		btn_w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_w.custom_minimum_size = Vector2(0, 26)
		btn_w.add_theme_font_size_override("font_size", 10)
		_style_action_button(btn_w, COLOR_DARK, COLOR_GOLD, COLOR_CREAM)
		btn_w.pressed.connect(func() -> void:
			SaveManager.set_active_activity_wave(w)
			if _active_sub_scene != null and _active_sub_scene.has_method("set_active_wave"):
				_active_sub_scene.call("set_active_wave", w)
		)
		row2.add_child(btn_w)

	var btn_rcd := Button.new()
	btn_rcd.text = "รีเซ็ต CD"
	btn_rcd.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_rcd.custom_minimum_size = Vector2(0, 26)
	btn_rcd.add_theme_font_size_override("font_size", 10)
	_style_action_button(btn_rcd, COLOR_CRIMSON, COLOR_GOLD, COLOR_CREAM)
	btn_rcd.pressed.connect(func() -> void:
		SaveManager.reset_all_activity_cooldowns()
		if _active_sub_scene != null and _active_sub_scene.has_method("refresh_all"):
			_active_sub_scene.call("refresh_all")
	)
	row2.add_child(btn_rcd)

	var btn_pop := Button.new()
	btn_pop.text = "เทสเงินเด้ง"
	btn_pop.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_pop.custom_minimum_size = Vector2(0, 26)
	btn_pop.add_theme_font_size_override("font_size", 10)
	_style_action_button(btn_pop, COLOR_GOLD, COLOR_CRIMSON, COLOR_CREAM)
	btn_pop.pressed.connect(func() -> void:
		if _active_sub_scene != null and _active_sub_scene.has_method("_on_test_popup_pressed"):
			_active_sub_scene.call("_on_test_popup_pressed")
	)
	row2.add_child(btn_pop)

	var btn_simc := Button.new()
	btn_simc.text = "เทสจับคาหนัง"
	btn_simc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_simc.custom_minimum_size = Vector2(0, 26)
	btn_simc.add_theme_font_size_override("font_size", 10)
	_style_action_button(btn_simc, Color("#7c2d12"), COLOR_GOLD, COLOR_CREAM)
	btn_simc.pressed.connect(func() -> void:
		if _active_sub_scene != null and _active_sub_scene.has_method("_on_sim_counter_alert_pressed"):
			_active_sub_scene.call("_on_sim_counter_alert_pressed")
	)
	row2.add_child(btn_simc)


func _on_debug_grant_4cat_kit() -> void:
	for item_id in ["wp_gold_guitar", "am_silver_naga_2499", "fx_vespa_1956", "dr_street_sneakers"]:
		var inst: Dictionary = ConfigManager.create_equipment_instance(item_id)
		if not inst.is_empty():
			NetworkService.grant_item_to_player(inst, "debug_kit")
	EventBus.post_auto_log("[เทส] เสกชุด 4 หมวด (อาวุธ + พระ + เวสป้า + รองเท้า) เข้าคลังแล้ว!", "debug")
	_on_open_character_subtab_requested("bag")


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
	_refresh_notification_badges()


func _on_exp_changed(exp_val: float, tier_num: int) -> void:
	_update_exp_bar(exp_val, tier_num)


func _on_level_changed(_lv: int, _exp: int, _exp_to_next: int) -> void:
	_refresh_hud()
	_refresh_notification_badges()


func _on_idle_reward_ready(summary: Dictionary) -> void:
	if bool(SaveManager.state.get("onboarding_completed", false)):
		open_welcome_back_modal(summary)


func _on_stats_recalculated(_stats_dict: Dictionary) -> void:
	_refresh_hud()
	_refresh_notification_badges()
	_update_placeholder_body()


func _on_tier_upgraded(_new_tier: int) -> void:
	_refresh_hud()
	_refresh_notification_badges()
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
		_attach_to_modal_layer(_shop_modal, 85)
		if _shop_modal.has_method("refresh_all"):
			_shop_modal.call("refresh_all")
		return _shop_modal
	var modal: Control = SHOP_MODAL_SCENE.instantiate() as Control
	_shop_modal = modal
	_attach_to_modal_layer(modal, 85)
	return modal


func get_shop_modal() -> Control:
	return _shop_modal


func open_black_market_panel() -> Control:
	if _black_market_panel != null and is_instance_valid(_black_market_panel):
		_black_market_panel.visible = true
		_attach_to_modal_layer(_black_market_panel, 86)
		if _black_market_panel.has_method("open_panel"):
			_black_market_panel.call("open_panel")
		return _black_market_panel
	var panel: Control = BLACK_MARKET_PANEL_SCENE.instantiate() as Control
	_black_market_panel = panel
	_attach_to_modal_layer(panel, 86)
	if panel.has_method("open_panel"):
		panel.call("open_panel")
	return panel


func get_black_market_panel() -> Control:
	return _black_market_panel


func open_welcome_back_modal(summary: Dictionary = {}) -> Control:
	var data: Dictionary = summary if not summary.is_empty() else SaveManager.get_pending_idle_reward()
	if _welcome_back_modal != null and is_instance_valid(_welcome_back_modal):
		_attach_to_modal_layer(_welcome_back_modal, 88)
		if _welcome_back_modal.has_method("open_with_summary"):
			_welcome_back_modal.call("open_with_summary", data)
		return _welcome_back_modal
	var modal: Control = WELCOME_BACK_MODAL_SCENE.instantiate() as Control
	_welcome_back_modal = modal
	_attach_to_modal_layer(modal, 88)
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


func show_feature_unlock_modal(unlock_data: Dictionary) -> Control:
	if not bool(SaveManager.state.get("onboarding_completed", false)):
		return null
	if _feature_unlock_modal == null or not is_instance_valid(_feature_unlock_modal):
		_feature_unlock_modal = FEATURE_UNLOCK_MODAL_SCENE.instantiate() as Control
		_attach_to_modal_layer(_feature_unlock_modal, 94)
		if _feature_unlock_modal.has_signal("try_now_requested"):
			_feature_unlock_modal.connect("try_now_requested", func(target_tab: String, target_subtab: String) -> void:
				if target_tab == "avatar" and not target_subtab.is_empty():
					_on_open_character_subtab_requested(target_subtab)
				elif not target_tab.is_empty():
					_select_tab(target_tab)
			)
	_attach_to_modal_layer(_feature_unlock_modal, 94)
	if _feature_unlock_modal.has_method("enqueue_unlock"):
		_feature_unlock_modal.call("enqueue_unlock", unlock_data)
	return _feature_unlock_modal


func get_feature_unlock_modal() -> Control:
	return _feature_unlock_modal


# ==============================================================================
# PATCH M.1: Guided Daily Quest Modal (CanvasLayer=104), Live Completion Toast,
#            & Top HUD Gem/Cash Pop VFX
# ==============================================================================

func open_daily_quests_modal() -> Control:
	if _daily_quests_modal == null or not is_instance_valid(_daily_quests_modal):
		_daily_quests_layer = CanvasLayer.new()
		_daily_quests_layer.name = "DailyQuestsModalLayer"
		_daily_quests_layer.layer = 104
		get_tree().root.add_child(_daily_quests_layer)
		var dq_scene: PackedScene = load("res://scenes/activities/daily_quests_panel.tscn") as PackedScene
		if dq_scene != null:
			_daily_quests_modal = dq_scene.instantiate() as Control
			_daily_quests_layer.add_child(_daily_quests_modal)
	if _daily_quests_modal != null and _daily_quests_modal.has_method("open_panel"):
		_daily_quests_modal.call("open_panel")
	return _daily_quests_modal


func get_daily_quests_modal() -> Control:
	return _daily_quests_modal


func _on_daily_quest_completed_toast(quest_info: Dictionary) -> void:
	if not bool(SaveManager.state.get("onboarding_completed", false)):
		return
	_play_sfx("bell")
	if _quest_toast_layer == null or not is_instance_valid(_quest_toast_layer):
		_quest_toast_layer = CanvasLayer.new()
		_quest_toast_layer.name = "DailyQuestToastLayer"
		_quest_toast_layer.layer = 112
		get_tree().root.add_child(_quest_toast_layer)
	if _quest_toast_btn == null or not is_instance_valid(_quest_toast_btn):
		_quest_toast_btn = Button.new()
		_quest_toast_btn.name = "DailyQuestCompletionToast"
		_quest_toast_btn.set_anchors_preset(Control.PRESET_TOP_WIDE)
		_quest_toast_btn.offset_left = 16.0
		_quest_toast_btn.offset_right = -16.0
		_quest_toast_btn.offset_top = -66.0
		_quest_toast_btn.offset_bottom = -10.0
		_quest_toast_btn.clip_text = true
		_quest_toast_btn.add_theme_stylebox_override("normal", UIStyle2499.make_arcade_box(Color("#14532D"), Color("#FACC15"), 10, 3, 3, 3, 4, 12.0, 8.0, 12.0, 8.0, Vector2(2, 3), Color("#111111")))
		_quest_toast_btn.add_theme_stylebox_override("hover", UIStyle2499.make_arcade_box(Color("#166534"), Color("#FDE047"), 10, 3, 3, 3, 4, 12.0, 8.0, 12.0, 8.0, Vector2(2, 3), Color("#111111")))
		_quest_toast_btn.add_theme_stylebox_override("pressed", UIStyle2499.make_arcade_box(Color("#15803D"), Color("#FEF08A"), 10, 3, 3, 3, 2, 12.0, 8.0, 12.0, 8.0, Vector2(1, 2), Color("#111111")))
		_quest_toast_btn.add_theme_font_size_override("font_size", 13)
		_quest_toast_btn.add_theme_color_override("font_color", Color("#FEF08A"))
		_quest_toast_btn.add_theme_color_override("font_outline_color", Color("#111111"))
		_quest_toast_btn.add_theme_constant_override("outline_size", 3)
		_quest_toast_btn.pressed.connect(func() -> void:
			_play_sfx("ui_click")
			_quest_toast_btn.visible = false
			open_daily_quests_modal()
		)
		_quest_toast_layer.add_child(_quest_toast_btn)

	var qname: String = str(quest_info.get("name", "ภารกิจรายวัน"))
	var cur: int = int(quest_info.get("current", 1))
	var tgt: int = int(quest_info.get("target", 1))
	_quest_toast_btn.text = "ภารกิจสำเร็จ: %s (%d/%d)! — แตะเพื่อรับรางวัล" % [qname, cur, tgt]
	_quest_toast_btn.visible = true
	_quest_toast_btn.modulate = Color.WHITE

	if _quest_toast_tween != null and _quest_toast_tween.is_valid():
		_quest_toast_tween.kill()

	if DisplayServer.get_name() == "headless":
		_quest_toast_btn.offset_top = 10.0
		_quest_toast_btn.offset_bottom = 66.0
		return

	_quest_toast_btn.offset_top = -66.0
	_quest_toast_btn.offset_bottom = -10.0
	_quest_toast_tween = create_tween()
	_quest_toast_tween.tween_property(_quest_toast_btn, "offset_top", 10.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_quest_toast_tween.parallel().tween_property(_quest_toast_btn, "offset_bottom", 66.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_quest_toast_tween.tween_interval(2.5)
	_quest_toast_tween.tween_property(_quest_toast_btn, "offset_top", -66.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_quest_toast_tween.parallel().tween_property(_quest_toast_btn, "offset_bottom", -10.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_quest_toast_tween.tween_callback(func() -> void:
		if is_instance_valid(_quest_toast_btn):
			_quest_toast_btn.visible = false
	)


func get_active_quest_toast() -> Button:
	return _quest_toast_btn


func _on_hud_currency_pop(kind: String) -> void:
	_hud_currency_pop_count += 1
	var pill_name: String = "GemPill" if kind == "gems" else "CashPill"
	var pill: Control = find_child(pill_name, true, false) as Control
	if pill == null or not is_instance_valid(pill):
		return
	if DisplayServer.get_name() == "headless":
		return
	pill.pivot_offset = pill.size * 0.5
	var tw: Tween = pill.create_tween()
	tw.tween_property(pill, "scale", Vector2(1.16, 1.16), 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(pill, "modulate", Color(1.45, 1.32, 0.72, 1.0), 0.08)
	tw.tween_property(pill, "scale", Vector2.ONE, 0.16)
	tw.parallel().tween_property(pill, "modulate", Color.WHITE, 0.16)


func get_hud_currency_pop_count() -> int:
	return _hud_currency_pop_count


