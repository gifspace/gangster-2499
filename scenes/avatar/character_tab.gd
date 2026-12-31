extends Control

## Character Tab controller for 2499 อันธพาลครองเมือง (Day 2).
## Connects KunioAvatar, 6-stat summary, 4-Tier Evolution, Inspection Roll + Lock + Pity,
## and 3 Equipment Slots + Inventory with SaveManager & ConfigManager.

const COLOR_CRIMSON := Color("#8b1e24")
const COLOR_GOLD := Color("#b45309")
const COLOR_CREAM := Color("#faf6ef")
const COLOR_CREAM_CARD := Color("#f3ead8")
const COLOR_STAGE_BG := Color("#e7dcc6")
const COLOR_DARK := Color("#1f2937")
const COLOR_MUTED := Color("#6b7280")
const COLOR_OK := Color("#15803d")
const COLOR_WARN := Color("#b91c1c")

const STAT_KEYS: Array[String] = ["PWR", "DEF", "DEX", "AGI", "LCK", "AURA"]

@onready var avatar_card: PanelContainer = %AvatarCard
@onready var avatar_title_label: Label = %AvatarTitleLabel
@onready var avatar_tier_label: Label = %AvatarTierLabel
@onready var avatar_stage: Panel = %AvatarStage
@onready var kunio_avatar: Node2D = %KunioAvatar
@onready var btn_anim_idle: Button = %BtnAnimIdle
@onready var btn_anim_walk: Button = %BtnAnimWalk
@onready var btn_anim_shock: Button = %BtnAnimShock
@onready var btn_anim_weapon: Button = %BtnAnimWeapon
@onready var btn_custom_face: Button = %BtnCustomFace
@onready var btn_toggle_hide_face: Button = %BtnToggleHideFace
@onready var gender_info_label: Label = %GenderInfoLabel
@onready var btn_gender_change: Button = %BtnGenderChange
@onready var face_crop_modal: Control = %FaceCropModal
@onready var stats_grid: GridContainer = %StatsGrid
@onready var derived_stats_label: Label = %DerivedStatsLabel

@onready var evolution_card: PanelContainer = %EvolutionCard
@onready var evo_title_label: Label = %EvoTitleLabel
@onready var evo_detail_label: Label = %EvoDetailLabel
@onready var btn_evolve: Button = %BtnEvolve

@onready var skills_card: PanelContainer = %SkillsCard
@onready var skills_title_label: Label = %SkillsTitleLabel
@onready var skills_summary_box: VBoxContainer = %SkillsSummaryBox
@onready var combos_summary_box: VBoxContainer = %CombosSummaryBox
@onready var btn_open_skill_draft: Button = %BtnOpenSkillDraft
@onready var skill_draft_panel: Control = %SkillDraftPanel

@onready var inspection_card: PanelContainer = %InspectionCard
@onready var insp_title_label: Label = %InspTitleLabel
@onready var pity_label: Label = %PityLabel
@onready var body_parts_list: VBoxContainer = %BodyPartsList
@onready var roll_status_label: Label = %RollStatusLabel
@onready var btn_roll_parts: Button = %BtnRollParts

@onready var equipment_card: PanelContainer = %EquipmentCard
@onready var equip_title_label: Label = %EquipTitleLabel
@onready var equip_slots_list: VBoxContainer = %EquipSlotsList
@onready var shards_panel: PanelContainer = %ShardsPanel
@onready var shards_summary_label: Label = %ShardsSummaryLabel
@onready var btn_salvage_all_dupes: Button = %BtnSalvageAllDupes
@onready var forge_slot_label: Label = %ForgeSlotLabel
@onready var forge_slot_option: OptionButton = %ForgeSlotOption
@onready var btn_forge_s: Button = %BtnForgeS
@onready var btn_forge_legend: Button = %BtnForgeLegend
@onready var btn_forge_mythic: Button = %BtnForgeMythic
@onready var shards_feedback_label: Label = %ShardsFeedbackLabel
@onready var inventory_title_label: Label = %InventoryTitleLabel
@onready var inventory_list: VBoxContainer = %InventoryList

@onready var boss_card_overlay: ColorRect = %BossCardOverlay
@onready var boss_card_modal: PanelContainer = %BossCardModal
@onready var modal_title_label: Label = %ModalTitleLabel
@onready var modal_body_label: Label = %ModalBodyLabel
@onready var btn_cancel_boss_card: Button = %BtnCancelBossCard
@onready var btn_confirm_boss_card: Button = %BtnConfirmBossCard

@onready var gender_change_overlay: ColorRect = %GenderChangeOverlay
@onready var gender_change_modal: PanelContainer = %GenderChangeModal
@onready var gender_modal_title_label: Label = %GenderModalTitleLabel
@onready var gender_modal_body_label: Label = %GenderModalBodyLabel
@onready var btn_pick_male: Button = %BtnPickMale
@onready var btn_pick_female: Button = %BtnPickFemale
@onready var btn_pick_queen: Button = %BtnPickQueen
@onready var btn_pick_tomdee: Button = %BtnPickTomdee
@onready var gender_modal_feedback_label: Label = %GenderModalFeedbackLabel
@onready var btn_cancel_gender_change: Button = %BtnCancelGenderChange

var _stat_value_labels: Dictionary = {}
var _selected_equip_category: String = "weapon"
var _swap_picker_overlay: ColorRect = null
var _swap_picker_title: Label = null
var _swap_picker_buttons_box: VBoxContainer = null
var _pending_swap_item_uid: String = ""
var _broken_timer_entries: Array[Dictionary] = []
var _merc_timer_entries: Array[Dictionary] = []
var _broken_timer_accum: float = 0.0
var _single_reroll_overlay: ColorRect = null
var _single_reroll_title: Label = null
var _single_reroll_info: Label = null
var _single_reroll_btn_cash: Button = null
var _single_reroll_btn_gems: Button = null
var _single_reroll_feedback: Label = null
var _single_reroll_slot_id: String = ""
var _btn_forge_c: Button = null
var _btn_forge_b: Button = null
var _btn_forge_a: Button = null

var _active_sub_tab: String = "status"
var _sub_tab_buttons: Dictionary = {}
var _sub_tab_badges: Dictionary = {}
var _main_scroll: ScrollContainer = null
var _stat_train_card: PanelContainer = null
var _stat_train_grid: GridContainer = null
var _stat_points_lbl: Label = null
var _btn_reset_stat_points: Button = null
var _stat_train_feedback: Label = null
var _cash_sinks_card: PanelContainer = null
var _altar_market_card: PanelContainer = null
var _altar_summary_lbl: Label = null
var _market_summary_lbl: Label = null
var _active_skills_card: PanelContainer = null
var _active_skills_slots_row: HBoxContainer = null
var _active_skills_list_box: VBoxContainer = null
var _active_skills_feedback: Label = null
var _item_shards_list_box: VBoxContainer = null
var _mounted_modals: Array[Control] = []


func _ready() -> void:
	_main_scroll = get_node_or_null("MainScroll") as ScrollContainer
	if btn_anim_idle != null and btn_anim_idle.get_parent() is Control:
		(btn_anim_idle.get_parent() as Control).visible = false
	_apply_theme()
	_setup_forge_slot_options()
	_setup_patch_g_shard_tier_buttons()
	_build_stat_grid()
	_connect_signals()
	_setup_patch_f_gang_crew_drawer()
	_setup_patch_b_cash_sinks_and_codex()
	_setup_patch_k_skills_tab()
	_setup_altar_and_market_card()
	_setup_swap_picker_modal()
	_setup_single_part_reroll_modal()
	_setup_help_buttons()
	_setup_sub_tab_navigation()
	_mount_character_modals_on_top_layer()
	select_sub_tab("status")
	refresh_all()


func _exit_tree() -> void:
	for m in _mounted_modals:
		if m != null and is_instance_valid(m):
			m.queue_free()
	_mounted_modals.clear()


func _mount_character_modals_on_top_layer() -> void:
	var cl: CanvasLayer = get_node_or_null("TopModalCanvasLayer") as CanvasLayer
	if cl == null:
		cl = CanvasLayer.new()
		cl.name = "TopModalCanvasLayer"
		cl.layer = 100
		add_child(cl)
	var modals: Array[Control] = [
		boss_card_overlay,
		gender_change_overlay,
		skill_draft_panel,
		face_crop_modal,
		_codex_panel,
		_swap_picker_overlay,
		_single_reroll_overlay,
	]
	for m in modals:
		if m != null and is_instance_valid(m):
			var was_unique: bool = m.unique_name_in_owner
			m.reparent(cl, false)
			m.owner = self
			if was_unique:
				m.unique_name_in_owner = true
			m.set_anchors_preset(Control.PRESET_FULL_RECT)
			m.z_index = 90


func _setup_sub_tab_navigation() -> void:
	if _main_scroll == null or get_node_or_null("SubTabBarPanel") != null:
		return

	var bar_panel := PanelContainer.new()
	bar_panel.name = "SubTabBarPanel"
	bar_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar_panel.offset_left = 0.0
	bar_panel.offset_top = 0.0
	bar_panel.offset_right = 0.0
	bar_panel.offset_bottom = 58.0
	var bar_sb := StyleBoxFlat.new()
	bar_sb.bg_color = Color("#161D36")
	bar_sb.border_color = Color("#F59E0B")
	bar_sb.border_width_bottom = 3
	bar_sb.set_corner_radius_all(6)
	bar_sb.content_margin_left = 4
	bar_sb.content_margin_right = 4
	bar_sb.content_margin_top = 4
	bar_sb.content_margin_bottom = 5
	bar_panel.clip_contents = true
	bar_panel.add_theme_stylebox_override("panel", bar_sb)
	add_child(bar_panel)

	var hbox := HBoxContainer.new()
	hbox.name = "SubTabHBox"
	hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.clip_contents = true
	hbox.add_theme_constant_override("separation", 4)
	bar_panel.add_child(hbox)

	var defs: Array[Dictionary] = [
		{"id": "status", "label": "สถานะ"},
		{"id": "skills", "label": "สกิล"},
		{"id": "bag", "label": "กระเป๋า"},
		{"id": "crew", "label": "ลูกน้อง"},
		{"id": "altar_market", "label": "หิ้งพระ"},
	]
	for d in defs:
		var sid: String = str(d["id"])
		var btn := Button.new()
		btn.name = "BtnSubTab_%s" % sid
		btn.text = str(d["label"])
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 42)
		btn.clip_text = true
		btn.add_theme_font_size_override("font_size", 12)
		btn.pressed.connect(select_sub_tab.bind(sid))
		hbox.add_child(btn)
		_sub_tab_buttons[sid] = btn

		var dot := Panel.new()
		dot.name = "RedDotBadge"
		dot.visible = false
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.custom_minimum_size = Vector2(10, 10)
		dot.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		dot.offset_left = -12.0
		dot.offset_top = 3.0
		dot.offset_right = -2.0
		dot.offset_bottom = 13.0
		var dot_sb := StyleBoxFlat.new()
		dot_sb.bg_color = Color("#EF4444")
		dot_sb.border_color = Color("#FEF08A")
		dot_sb.set_border_width_all(1)
		dot_sb.set_corner_radius_all(6)
		dot.add_theme_stylebox_override("panel", dot_sb)
		btn.add_child(dot)
		_sub_tab_badges[sid] = dot

	# Keep MainScroll in place (preserves all %UniqueName lookups!) and push top below sticky sub-tab bar
	_main_scroll.offset_top = 60.0

	# Add bottom breathing space inside ContentVBox so last card never clips
	var content_vb: VBoxContainer = get_node_or_null("%ContentVBox") as VBoxContainer
	if content_vb != null and content_vb.get_node_or_null("BottomSafeSpacer") == null:
		var sp := Control.new()
		sp.name = "BottomSafeSpacer"
		sp.custom_minimum_size = Vector2(0, 24)
		content_vb.add_child(sp)


func get_active_sub_tab() -> String:
	return _active_sub_tab


func select_sub_tab(sub_id: String) -> void:
	var open_bidding_direct: bool = (sub_id == "crew_bidding")
	var normalized: String = "crew" if open_bidding_direct else ("status" if sub_id == "stats" else sub_id)
	var valid: Array[String] = ["status", "skills", "bag", "crew", "altar_market"]
	_active_sub_tab = normalized if valid.has(normalized) else "status"

	var show_status: bool = (_active_sub_tab == "status")
	var show_skills: bool = (_active_sub_tab == "skills")
	var show_bag: bool = (_active_sub_tab == "bag")
	var show_crew: bool = (_active_sub_tab == "crew")
	var show_altar: bool = (_active_sub_tab == "altar_market")

	if avatar_card != null:
		avatar_card.visible = show_status
	if evolution_card != null:
		evolution_card.visible = show_status
	if _stat_train_card != null:
		_stat_train_card.visible = show_status
	if inspection_card != null:
		inspection_card.visible = show_status
	if _active_skills_card != null:
		_active_skills_card.visible = show_skills
	if skills_card != null:
		skills_card.visible = show_skills
	if equipment_card != null:
		equipment_card.visible = show_bag
	if _crew_drawer_card != null:
		_crew_drawer_card.visible = show_crew
	if _cash_sinks_card != null:
		# Patch L: ร้านโชห่วย moved into top-right [ร้านค้า] modal; keep ลูกน้อง tab strictly for 3+2 Squad & Mercenaries!
		_cash_sinks_card.visible = false
	if _altar_market_card != null:
		_altar_market_card.visible = show_altar

	for sid in _sub_tab_buttons.keys():
		var b: Button = _sub_tab_buttons[sid] as Button
		if b == null:
			continue
		var active: bool = (str(sid) == _active_sub_tab)
		UIStyle2499.apply_button(b, "nav_active" if active else "nav_inactive", 12)

	if show_skills:
		_refresh_active_skills_tab()
	if show_bag:
		SaveManager.mark_bag_seen()
		EventBus.badges_refresh_requested.emit()
	if show_altar:
		_refresh_altar_market_card()
	if open_bidding_direct:
		select_crew_sub_mode("mercenary")
	if _main_scroll != null:
		_main_scroll.scroll_vertical = 0
	_refresh_sub_tab_badges()


func _refresh_sub_tab_badges() -> void:
	var st_dot: Control = _sub_tab_badges.get("status", null) as Control
	if st_dot != null:
		st_dot.visible = SaveManager.can_evolve_now() or SaveManager.get_stat_points() > 0
	var sk_dot: Control = _sub_tab_badges.get("skills", null) as Control
	if sk_dot != null:
		sk_dot.visible = SaveManager.get_pending_skill_drafts() > 0
	var bag_dot: Control = _sub_tab_badges.get("bag", null) as Control
	if bag_dot != null:
		bag_dot.visible = SaveManager.has_bag_attention_badge()


func _process(delta: float) -> void:
	if _broken_timer_entries.is_empty() and _merc_timer_entries.is_empty():
		return
	_broken_timer_accum += delta
	if _broken_timer_accum < 1.0:
		return
	_broken_timer_accum = 0.0
	var now_ts: int = int(Time.get_unix_time_from_system())
	var any_expired: bool = false
	for entry in _broken_timer_entries:
		var lbl: Label = entry.get("label", null) as Label
		var until_ts: int = int(entry.get("until_ts", 0))
		if lbl == null or not is_instance_valid(lbl):
			continue
		var rem: int = maxi(until_ts - now_ts, 0)
		if rem <= 0:
			any_expired = true
			lbl.text = "[ซ่อมเสร็จแล้ว!]"
		else:
			lbl.text = "[ชำรุด! เหลือ %s]" % _format_duration_hms(rem)
	if any_expired:
		_refresh_equipment_and_inventory()

	var any_merc_expired: bool = false
	for mentry in _merc_timer_entries:
		var mlbl: Label = mentry.get("label", null) as Label
		var exp_ts: int = int(mentry.get("expires_ts", 0))
		var bid_fmt: String = str(mentry.get("bid_fmt", "0"))
		if mlbl == null or not is_instance_valid(mlbl):
			continue
		var mrem: int = maxi(exp_ts - now_ts, 0)
		if mrem <= 0:
			any_merc_expired = true
			mlbl.text = "[หมดสัญญาแล้ว!]"
		else:
			mlbl.text = "[รับจ้างอยู่] ค่าตัว %s$ • เหลือ %s" % [bid_fmt, _format_duration_hms(mrem)]
	if any_merc_expired:
		_refresh_gang_crew_drawer()


func _format_duration_hms(sec: int) -> String:
	var s: int = maxi(sec, 0)
	var h: int = int(floor(float(s) / 3600.0))
	var m: int = int(floor(float(s % 3600) / 60.0))
	var r: int = s % 60
	return "%02d:%02d:%02d" % [h, m, r]


func _setup_help_buttons() -> void:
	var info_script: GDScript = load("res://scenes/common/info_popup_modal.gd") as GDScript
	# [?] Help button for ตัวละคร / ค่าพลัง 6 อย่าง
	if avatar_title_label != null and avatar_title_label.get_parent() != null:
		var hdr: Node = avatar_title_label.get_parent()
		if hdr.get_node_or_null("BtnHelpStats") == null:
			var btn_s := Button.new()
			btn_s.name = "BtnHelpStats"
			btn_s.text = "?"
			btn_s.custom_minimum_size = Vector2(36, 36)
			btn_s.add_theme_font_size_override("font_size", 16)
			_style_button(btn_s, COLOR_GOLD, COLOR_CRIMSON, COLOR_CREAM)
			btn_s.pressed.connect(func() -> void: info_script.call("show_topic", self, "stats"))
			hdr.add_child(btn_s)

	# [?] Help button + Black Market quick entry for อุปกรณ์ / หิ้งพระ
	if equip_title_label != null and equip_title_label.get_parent() != null:
		var ep: Node = equip_title_label.get_parent()
		if ep.get_node_or_null("EquipHeaderRow") == null:
			var idx: int = equip_title_label.get_index()
			var row := HBoxContainer.new()
			row.name = "EquipHeaderRow"
			row.add_theme_constant_override("separation", 6)
			ep.add_child(row)
			ep.move_child(row, idx)
			ep.remove_child(equip_title_label)
			equip_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(equip_title_label)

			var btn_codex_hdr := Button.new()
			btn_codex_hdr.name = "BtnOpenCodex52"
			btn_codex_hdr.text = "สมุด 52"
			btn_codex_hdr.custom_minimum_size = Vector2(82, 40)
			UIStyle2499.apply_button(btn_codex_hdr, "gold", 14)
			btn_codex_hdr.pressed.connect(func() -> void: EventBus.open_codex_encyclopedia_requested.emit(_selected_equip_category))
			row.add_child(btn_codex_hdr)

			var btn_bm := Button.new()
			btn_bm.name = "BtnOpenBlackMarket"
			btn_bm.text = "ตลาดมืด"
			btn_bm.custom_minimum_size = Vector2(82, 40)
			UIStyle2499.apply_button(btn_bm, "dark_wood", 14)
			btn_bm.pressed.connect(func() -> void: EventBus.open_black_market_requested.emit())
			row.add_child(btn_bm)

			var btn_e := Button.new()
			btn_e.name = "BtnHelpEquip"
			btn_e.text = "?"
			btn_e.custom_minimum_size = Vector2(40, 40)
			UIStyle2499.apply_button(btn_e, "cream", 17)
			btn_e.pressed.connect(func() -> void: info_script.call("show_topic", self, "equipment"))
			row.add_child(btn_e)


func _setup_forge_slot_options() -> void:
	forge_slot_option.clear()
	var cats: Array[Dictionary] = ConfigManager.get_equipment_categories()
	for i in range(cats.size()):
		var c: Dictionary = cats[i]
		var cid: String = str(c.get("id", "weapon"))
		var cname: String = "%s %s" % [str(c.get("icon", "")), str(c.get("name", cid))]
		forge_slot_option.add_item(cname, i)
		forge_slot_option.set_item_metadata(i, cid)
	if forge_slot_option.item_count > 0:
		forge_slot_option.select(0)
	if forge_slot_label != null:
		forge_slot_label.text = "เลือกหมวดหลอม (4 หมวด):"


func _setup_patch_g_shard_tier_buttons() -> void:
	if btn_forge_s == null or btn_forge_s.get_parent() == null:
		return
	var forge_row: Node = btn_forge_s.get_parent()
	var shards_vbox: Node = forge_row.get_parent()
	if shards_vbox == null or shards_vbox.get_node_or_null("ForgeButtonsLowRow") != null:
		return
	var low_row := HBoxContainer.new()
	low_row.name = "ForgeButtonsLowRow"
	low_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	low_row.clip_contents = true
	low_row.add_theme_constant_override("separation", 5)
	shards_vbox.add_child(low_row)
	shards_vbox.move_child(low_row, forge_row.get_index())

	_btn_forge_c = Button.new()
	_btn_forge_c.name = "BtnForgeC"
	_btn_forge_c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_forge_c.custom_minimum_size = Vector2(0, 42)
	_btn_forge_c.clip_text = true
	_btn_forge_c.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UIStyle2499.apply_button(_btn_forge_c, "dark_wood", 12)
	_btn_forge_c.pressed.connect(_on_forge_shard_pressed.bind("C"))
	low_row.add_child(_btn_forge_c)

	_btn_forge_b = Button.new()
	_btn_forge_b.name = "BtnForgeB"
	_btn_forge_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_forge_b.custom_minimum_size = Vector2(0, 42)
	_btn_forge_b.clip_text = true
	_btn_forge_b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UIStyle2499.apply_button(_btn_forge_b, "blue", 12)
	_btn_forge_b.pressed.connect(_on_forge_shard_pressed.bind("B"))
	low_row.add_child(_btn_forge_b)

	_btn_forge_a = Button.new()
	_btn_forge_a.name = "BtnForgeA"
	_btn_forge_a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_forge_a.custom_minimum_size = Vector2(0, 42)
	_btn_forge_a.clip_text = true
	_btn_forge_a.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UIStyle2499.apply_button(_btn_forge_a, "purple", 12)
	_btn_forge_a.pressed.connect(_on_forge_shard_pressed.bind("A"))
	low_row.add_child(_btn_forge_a)


func _apply_theme() -> void:
	for card in [avatar_card, evolution_card, skills_card, inspection_card, equipment_card]:
		UIStyle2499.apply_panel(card, "parchment")

	UIStyle2499.apply_panel(avatar_stage, "wood")
	UIStyle2499.apply_panel(shards_panel, "parchment")
	UIStyle2499.apply_panel(boss_card_modal, "modal")
	UIStyle2499.apply_panel(gender_change_modal, "modal")

	for title_lbl in [avatar_title_label, evo_title_label, skills_title_label, insp_title_label, equip_title_label, modal_title_label, gender_modal_title_label]:
		title_lbl.add_theme_color_override("font_color", Color("#D92D20"))
		title_lbl.add_theme_font_size_override("font_size", 18)

	avatar_tier_label.add_theme_color_override("font_color", COLOR_GOLD)
	avatar_tier_label.add_theme_font_size_override("font_size", 15)
	gender_info_label.add_theme_color_override("font_color", COLOR_DARK)
	gender_info_label.add_theme_font_size_override("font_size", 14)
	derived_stats_label.add_theme_color_override("font_color", COLOR_DARK)
	derived_stats_label.add_theme_font_size_override("font_size", 14)
	evo_detail_label.add_theme_color_override("font_color", COLOR_DARK)
	evo_detail_label.add_theme_font_size_override("font_size", 15)
	pity_label.add_theme_color_override("font_color", COLOR_GOLD)
	pity_label.add_theme_font_size_override("font_size", 14)
	roll_status_label.add_theme_color_override("font_color", COLOR_DARK)
	roll_status_label.add_theme_font_size_override("font_size", 14)
	shards_summary_label.add_theme_color_override("font_color", Color("#D92D20"))
	shards_summary_label.add_theme_font_size_override("font_size", 13)
	forge_slot_label.add_theme_color_override("font_color", COLOR_DARK)
	forge_slot_label.add_theme_font_size_override("font_size", 13)
	shards_feedback_label.add_theme_color_override("font_color", COLOR_MUTED)
	shards_feedback_label.add_theme_font_size_override("font_size", 13)
	inventory_title_label.add_theme_color_override("font_color", Color("#111111"))
	inventory_title_label.add_theme_font_size_override("font_size", 16)
	modal_body_label.add_theme_color_override("font_color", COLOR_DARK)
	modal_body_label.add_theme_font_size_override("font_size", 15)
	gender_modal_body_label.add_theme_color_override("font_color", COLOR_DARK)
	gender_modal_body_label.add_theme_font_size_override("font_size", 15)
	gender_modal_feedback_label.add_theme_color_override("font_color", Color("#D92D20"))

	for anim_btn in [btn_anim_idle, btn_anim_walk, btn_anim_shock, btn_anim_weapon]:
		UIStyle2499.apply_button(anim_btn, "dark_wood", 13)

	UIStyle2499.apply_button(btn_custom_face, "gold", 14)
	btn_custom_face.clip_text = true
	UIStyle2499.apply_button(btn_toggle_hide_face, "dark_wood", 13)
	btn_toggle_hide_face.clip_text = true
	UIStyle2499.apply_button(btn_gender_change, "crimson", 14)
	btn_gender_change.clip_text = true
	UIStyle2499.apply_button(btn_evolve, "crimson", 17)
	UIStyle2499.apply_button(btn_open_skill_draft, "blue", 17)
	UIStyle2499.apply_button(btn_roll_parts, "gold", 17)
	UIStyle2499.apply_button(btn_salvage_all_dupes, "purple", 13)
	UIStyle2499.apply_button(btn_forge_s, "gold", 12)
	UIStyle2499.apply_button(btn_forge_legend, "crimson", 12)
	UIStyle2499.apply_button(btn_forge_mythic, "purple", 12)
	UIStyle2499.apply_button(btn_cancel_boss_card, "dark_wood", 15)
	UIStyle2499.apply_button(btn_confirm_boss_card, "gold", 17)
	UIStyle2499.apply_button(btn_cancel_gender_change, "dark_wood", 15)
	for g_btn in [btn_pick_male, btn_pick_female, btn_pick_queen, btn_pick_tomdee]:
		UIStyle2499.apply_button(g_btn, "dark_wood", 15)

	# Thumb-friendly mobile sizing for main CTAs (strictly clip-safe on 540px width)
	for big_btn in [btn_evolve, btn_open_skill_draft, btn_roll_parts]:
		big_btn.custom_minimum_size = Vector2(0, 48)
		big_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		big_btn.clip_text = true
		big_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		big_btn.add_theme_font_size_override("font_size", 15)
	btn_salvage_all_dupes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_salvage_all_dupes.size_flags_stretch_ratio = 0.52
	btn_salvage_all_dupes.custom_minimum_size = Vector2(0, 38)
	btn_salvage_all_dupes.clip_text = true
	btn_salvage_all_dupes.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	for med_btn in [btn_forge_s, btn_forge_legend, btn_forge_mythic]:
		med_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		med_btn.custom_minimum_size = Vector2(0, 42)
		med_btn.clip_text = true
		med_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		med_btn.add_theme_font_size_override("font_size", 12)


func _make_box(bg: Color, border: Color, radius: int, border_w: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_corner_radius_all(radius)
	box.set_border_width_all(border_w)
	box.content_margin_left = 10
	box.content_margin_right = 10
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	return box


func _style_button(btn: Button, bg: Color, _border: Color, _text_col: Color) -> void:
	var variant: String = "crimson"
	if bg == COLOR_GOLD or bg == Color("#d97706") or bg == Color("#b45309"):
		variant = "gold"
	elif bg == COLOR_DARK or bg == Color("#2e1e1e") or bg == Color("#1f2937"):
		variant = "dark_wood"
	elif bg == COLOR_CREAM or bg == COLOR_CREAM_CARD:
		variant = "cream"
	UIStyle2499.apply_button(btn, variant)


var _stat_effect_labels: Dictionary = {}
var _stat_exp_bars: Dictionary = {}


func _build_stat_grid() -> void:
	for child in stats_grid.get_children():
		child.queue_free()
	_stat_value_labels.clear()
	_stat_effect_labels.clear()
	_stat_exp_bars.clear()

	for stat_key in STAT_KEYS:
		var box := PanelContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM, COLOR_GOLD, 6, 1))
		stats_grid.add_child(box)

		var margin := MarginContainer.new()
		for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
			margin.add_theme_constant_override(side, 5)
		box.add_child(margin)

		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 2)
		margin.add_child(vbox)

		var k_lbl := Label.new()
		k_lbl.text = "%s • Lv.1" % stat_key
		k_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		k_lbl.add_theme_font_size_override("font_size", 10)
		k_lbl.add_theme_color_override("font_color", COLOR_MUTED)
		vbox.add_child(k_lbl)

		var v_lbl := Label.new()
		v_lbl.text = "1"
		v_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v_lbl.add_theme_font_size_override("font_size", 15)
		v_lbl.add_theme_color_override("font_color", COLOR_CRIMSON)
		vbox.add_child(v_lbl)

		var exp_bar := ProgressBar.new()
		exp_bar.custom_minimum_size = Vector2(0, 5)
		exp_bar.show_percentage = false
		exp_bar.add_theme_stylebox_override("background", _make_box(COLOR_DARK, COLOR_GOLD, 2, 0))
		exp_bar.add_theme_stylebox_override("fill", _make_box(Color("#f59e0b"), COLOR_CREAM, 2, 0))
		vbox.add_child(exp_bar)

		var eff_lbl := Label.new()
		eff_lbl.text = ""
		eff_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		eff_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		eff_lbl.add_theme_font_size_override("font_size", 9)
		eff_lbl.add_theme_color_override("font_color", COLOR_DARK)
		vbox.add_child(eff_lbl)

		_stat_value_labels[stat_key] = v_lbl
		_stat_effect_labels[stat_key] = {"title": k_lbl, "effect": eff_lbl}
		_stat_exp_bars[stat_key] = exp_bar


func _connect_signals() -> void:
	btn_anim_idle.pressed.connect(_on_anim_idle_pressed)
	btn_anim_walk.pressed.connect(_on_anim_walk_pressed)
	btn_anim_shock.pressed.connect(_on_anim_shock_pressed)
	btn_anim_weapon.pressed.connect(_on_anim_weapon_pressed)
	btn_custom_face.pressed.connect(_on_custom_face_pressed)
	btn_toggle_hide_face.pressed.connect(_on_toggle_hide_face_pressed)
	btn_gender_change.pressed.connect(_on_open_gender_change_pressed)

	btn_evolve.pressed.connect(_on_evolve_pressed)
	btn_open_skill_draft.pressed.connect(_on_open_skill_draft_pressed)
	btn_roll_parts.pressed.connect(_on_roll_parts_pressed)
	btn_salvage_all_dupes.pressed.connect(_on_salvage_all_dupes_pressed)
	btn_forge_s.pressed.connect(_on_forge_shard_pressed.bind("S"))
	btn_forge_legend.pressed.connect(_on_forge_shard_pressed.bind("LEGEND"))
	btn_forge_mythic.pressed.connect(_on_forge_shard_pressed.bind("MYTHIC"))
	btn_cancel_boss_card.pressed.connect(_on_cancel_boss_card_pressed)
	btn_confirm_boss_card.pressed.connect(_on_confirm_boss_card_pressed)

	btn_pick_male.pressed.connect(_on_pick_new_gender_pressed.bind("male"))
	btn_pick_female.pressed.connect(_on_pick_new_gender_pressed.bind("female"))
	btn_pick_queen.pressed.connect(_on_pick_new_gender_pressed.bind("queen"))
	btn_pick_tomdee.pressed.connect(_on_pick_new_gender_pressed.bind("tomdee"))
	btn_cancel_gender_change.pressed.connect(_on_cancel_gender_change_pressed)

	EventBus.currency_changed.connect(_on_currency_or_exp_changed)
	EventBus.exp_changed.connect(_on_exp_changed)
	EventBus.level_changed.connect(_on_level_changed)
	EventBus.gender_changed.connect(_on_gender_changed)
	EventBus.shards_changed.connect(_on_shards_changed)
	EventBus.item_shards_changed.connect(func(_d: Dictionary) -> void: _refresh_shards_section())
	EventBus.enhance_stones_changed.connect(func(_es: Dictionary) -> void: _refresh_shards_section())
	EventBus.stats_recalculated.connect(_on_stats_recalculated)
	EventBus.tier_upgraded.connect(_on_tier_upgraded)
	EventBus.body_parts_changed.connect(_on_body_parts_changed)
	EventBus.equipment_changed.connect(_on_equipment_changed)
	EventBus.inventory_changed.connect(_on_inventory_changed)
	EventBus.occupation_changed.connect(_on_occupation_changed)
	EventBus.skills_changed.connect(_on_skills_changed)
	EventBus.combos_updated.connect(_on_combos_updated)
	EventBus.skill_draft_requested.connect(_on_skill_draft_requested)
	EventBus.custom_face_updated.connect(_on_custom_face_updated)
	EventBus.badges_refresh_requested.connect(_refresh_sub_tab_badges)
	EventBus.stat_points_changed.connect(func(_rem: int) -> void:
		_refresh_patch_b_cash_sinks()
		_refresh_sub_tab_badges()
	)
	EventBus.stat_mastery_leveled_up.connect(func(_k: String, _lv: int, _v: int) -> void:
		_refresh_avatar_and_stats()
		_refresh_patch_b_cash_sinks()
	)
	EventBus.combat_moves_changed.connect(func() -> void:
		_refresh_active_skills_tab()
	)


func refresh_all() -> void:
	_refresh_avatar_and_stats()
	_update_custom_face_buttons()
	_refresh_evolution()
	_refresh_skills_and_combos()
	_refresh_active_skills_tab()
	_refresh_inspection_roll()
	_refresh_equipment_and_inventory()
	_refresh_patch_b_cash_sinks()
	_refresh_altar_market_card()
	_refresh_sub_tab_badges()


func _refresh_avatar_and_stats() -> void:
	var st: Dictionary = SaveManager.state
	var tier_num: int = int(st.get("tier", 1))
	var lv_num: int = int(st.get("level", 1))
	var tier_data: Dictionary = ConfigManager.get_tier_data(tier_num)
	var occ_info: Dictionary = SaveManager.get_current_occupation_info()
	var occ_tag: String = "" if bool(occ_info.get("is_secret", false)) else ""
	var occ_label: String = str(occ_info.get("name", "")) if not str(occ_info.get("id", "")).is_empty() else "ยังไม่สุ่มอาชีพ"
	avatar_tier_label.text = "Lv.%d • ขั้น %d: %s  |  %s%s" % [lv_num, tier_num, str(tier_data.get("name", "")), occ_tag, occ_label]

	var gender_id: String = str(st.get("gender", "male"))
	var gender_data: Dictionary = ConfigManager.get_gender_data(gender_id)
	var g_name: String = str(gender_data.get("name", gender_id))
	var ticket_gems: int = ConfigManager.get_gender_change_ticket_gems()
	gender_info_label.text = "เพศปัจจุบัน: %s (%s)" % [g_name, str(gender_data.get("label", ""))]
	btn_gender_change.text = "ตั๋วแปลงโฉม 2499 (%d Gems)" % ticket_gems

	if kunio_avatar != null and kunio_avatar.has_method("apply_from_state"):
		kunio_avatar.call("apply_from_state", st)

	var stats: Dictionary = SaveManager.computed_stats
	var max_base: int = ConfigManager.get_stat_base_max()
	var m_pct_map: Dictionary = stats.get("stat_milestone_bonus_pcts", {}) as Dictionary
	for stat_key in STAT_KEYS:
		var m: Dictionary = SaveManager.get_stat_mastery(stat_key)
		var base_v: int = SaveManager.get_base_stat(stat_key)
		var bonus_v: int = SaveManager.get_bonus_stat(stat_key)
		var m_pct: float = float(m_pct_map.get(stat_key, ConfigManager.compute_stat_milestone_bonus_pct(base_v)))
		if _stat_value_labels.has(stat_key):
			var lbl: Label = _stat_value_labels[stat_key]
			lbl.text = ("%s %d +%d" % [stat_key, base_v, bonus_v]) if bonus_v > 0 else ("%s %d" % [stat_key, base_v])
		if _stat_effect_labels.has(stat_key):
			var pair: Dictionary = _stat_effect_labels[stat_key] as Dictionary
			var title_lbl: Label = pair.get("title", null) as Label
			var eff_lbl: Label = pair.get("effect", null) as Label
			if title_lbl != null:
				var m_tag: String = " [+%.0f%%]" % (m_pct * 100.0) if m_pct > 0.0 else ""
				var cap_tag: String = " MAX" if base_v >= max_base else ""
				title_lbl.text = "Base %d/%d%s%s" % [base_v, max_base, cap_tag, m_tag]
				title_lbl.add_theme_color_override("font_color", COLOR_GOLD if (m_pct > 0.0 or base_v >= max_base) else COLOR_MUTED)
			if eff_lbl != null:
				eff_lbl.text = SaveManager.get_stat_effect_summary(stat_key)
		if _stat_exp_bars.has(stat_key):
			var bar: ProgressBar = _stat_exp_bars[stat_key] as ProgressBar
			if bar != null:
				bar.max_value = float(max_base)
				bar.value = clampf(float(base_v), 0.0, float(max_base))

	var steal_cd: float = float(stats.get("steal_cooldown_sec", float(tier_data.get("steal_cooldown_sec", 60.0))))
	var max_hp_val: int = SaveManager.get_player_max_hp()
	var def_val: float = float(stats.get("def_value", 0.0))
	var dr_pct: float = float(stats.get("def_damage_reduction_pct", 0.0)) * 100.0
	var thorns_pct: float = float(stats.get("thorns_reflect_pct", 0.0)) * 100.0
	var armor_pen_pct: float = float(stats.get("armor_pen_pct", 0.0)) * 100.0
	var crit_pct: float = clampf((0.08 + float(stats.get("crit_chance_stat", 0.0))) * 100.0, 8.0, 85.0)
	var crit_dmg_pct: float = (1.75 + float(stats.get("crit_dmg_bonus_pct", 0.0))) * 100.0
	var cash_pct: float = float(stats.get("cash_bonus_pct", 0.0)) * 100.0
	var skill_dmg_pct: float = float(stats.get("skill_dmg_bonus_pct", 0.0)) * 100.0
	var cdr_pct: float = float(stats.get("skill_cdr_pct", 0.0)) * 100.0
	var eff_aps: float = float(stats.get("effective_aps", 0.95))
	var aspd_cap_v: float = float(stats.get("aspd_cap", 3.5))
	var evade_pct: float = float(stats.get("evade_pct", 0.0)) * 100.0
	derived_stats_label.text = "HP: %d  |  DEF: %.0f (ลด %.1f%% • สะท้อน %.1f%%)  |  เจาะเกราะ: %.1f%%\nคริ: %.1f%% (x%.0f%%)  |  Cash: +%.0f%%  |  สกิล: +%.0f%% (CD -%.1f%%)\nASPD: %.2f/%.1f/วิ  |  หลบ: %.1f%%  |  CD ล้วง: %.1f วิ" % [
		max_hp_val,
		def_val,
		dr_pct,
		thorns_pct,
		armor_pen_pct,
		crit_pct,
		crit_dmg_pct,
		cash_pct,
		skill_dmg_pct,
		cdr_pct,
		eff_aps,
		aspd_cap_v,
		evade_pct,
		steal_cd,
	]


func _refresh_evolution() -> void:
	var evo: Dictionary = SaveManager.get_evolution_status()
	if bool(evo.get("is_max", false)):
		evo_title_label.text = "ระบบเลื่อนขั้น 6 ขั้น — ถึงจุดสูงสุดแล้ว!"
		evo_detail_label.text = "คุณก้าวสู่จุดสูงสุดแล้ว! ขั้น %d: เจ้าพ่อระดับตำนาน (ปลดล็อกออร่าทอง + บอดี้การ์ด + ช็อตซูมอาชีพขั้น 6 + 6 ช่องร่างกาย)" % int(evo.get("cur_tier", 6))
		btn_evolve.text = "ระดับสูงสุดแล้ว (MAX TIER 6)"
		btn_evolve.disabled = true
		evolution_card.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM_CARD, COLOR_GOLD, 10, 2))
		_style_button(btn_evolve, COLOR_DARK, COLOR_GOLD, COLOR_CREAM)
		return

	var next_tier: int = int(evo["next_tier"])
	var next_name: String = str(evo["next_name"])
	var cur_lv: int = int(evo.get("level_cur", int(SaveManager.state.get("level", 1))))
	var req_lv: int = int(evo.get("level_req", 10))
	var cur_cash: int = int(evo["cash_cur"])
	var req_cash: int = int(evo["cash_req"])
	var unlock_type: String = str(evo["unlock_type"])
	var has_level: bool = bool(evo.get("has_level", evo.get("has_exp", false)))
	var has_cash: bool = bool(evo["has_cash"])
	var ready_now: bool = has_level and has_cash

	var promo_info: Dictionary = evo.get("first_promo_guarantee", {}) as Dictionary
	var promo_s: int = int(promo_info.get("total_guaranteed_count", evo.get("first_promo_guarantee_s", 0)))

	var lv_mark: String = "[ครบแล้ว]" if has_level else "[ยังไม่ครบ]"
	var cash_mark: String = "[ครบแล้ว]" if has_cash else "[ยังไม่ครบ]"
	var paid_line: String = "\n• สิทธิ์พิเศษ: ต้องใช้ บัตรเจ้าพ่อ (Paid Only)" if unlock_type == "paid_only" else "\n• การเลื่อนขั้น: กดยืนยันด้วยมือเองเท่านั้น (ไม่เลื่อนขั้นออโต้)"
	var reward_line: String = ""
	if promo_s > 0:
		reward_line = "\n• รางวัลการันตีครั้งแรก: ชิ้นส่วนร่างกายเกรด S x%d ชิ้น!" % promo_s
	if next_tier == 2:
		reward_line += "\n• ปลดล็อกใหม่: ช่องรอยสัก (Tattoo) + ตลาดมืด 2499"

	evo_title_label.text = "พร้อมเลื่อนขั้นแล้ว! กดยืนยันเลื่อนขั้นเลย!" if ready_now else "ระบบเลื่อนขั้น 6 ขั้น (Level + Cash)"
	evo_detail_label.text = "ขั้นถัดไป: ขั้น %d — %s\n• เลเวล: Lv.%d / Lv.%d %s\n• เงินสด Cash: %d / %d %s%s%s" % [
		next_tier,
		next_name,
		cur_lv,
		req_lv,
		lv_mark,
		cur_cash,
		req_cash,
		cash_mark,
		paid_line,
		reward_line,
	]

	if ready_now:
		UIStyle2499.apply_panel(evolution_card, "parchment", Color(1.06, 1.02, 0.90, 1.0))
		UIStyle2499.apply_button(btn_evolve, "gold", 15)
	else:
		UIStyle2499.apply_panel(evolution_card, "parchment")
		UIStyle2499.apply_button(btn_evolve, "crimson", 15)
	btn_evolve.clip_text = true
	btn_evolve.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS

	var star_ic: Texture2D = UIStyle2499.load_tex(UIStyle2499.TEX_ICON_STAR)
	if ready_now and star_ic != null:
		btn_evolve.icon = star_ic
		btn_evolve.expand_icon = true
		btn_evolve.add_theme_constant_override("icon_max_width", 22)
	else:
		btn_evolve.icon = null

	if unlock_type == "paid_only":
		btn_evolve.text = ("พร้อมเลื่อนขั้น %d! ใช้บัตรเจ้าพ่อ!" % next_tier) if ready_now else ("เลื่อนขั้น %d (ต้องใช้บัตรเจ้าพ่อ)" % next_tier)
		btn_evolve.disabled = not ready_now
	else:
		btn_evolve.text = ("พร้อมเลื่อนขั้น %d! กดเลย!" % next_tier) if ready_now else ("เลื่อนขั้น %d (%s)" % [next_tier, next_name])
		btn_evolve.disabled = not ready_now


func _refresh_inspection_roll() -> void:
	for child in body_parts_list.get_children():
		body_parts_list.remove_child(child)
		child.queue_free()

	var pity_cfg: Dictionary = ConfigManager.get_pity_config()
	var pity_a: int = int(pity_cfg.get("guarantee_A_plus", 20))
	var pity_s: int = int(pity_cfg.get("guarantee_S_plus", 50))
	var pity_cur: int = int(SaveManager.state.get("pity_counter", 0))
	var to_a: int = pity_cur % pity_a if pity_a > 0 else 0
	if insp_title_label != null:
		insp_title_label.add_theme_font_size_override("font_size", 16)
		insp_title_label.clip_text = true
		insp_title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var cur_tier: int = maxi(int(SaveManager.state.get("tier", 1)), 1)
	var cap_info: Dictionary = ConfigManager.get_body_part_tier_cap_info(cur_tier)
	var cap_grade: String = str(cap_info.get("max_grade", "B"))
	var cap_col: Color = ConfigManager.get_rarity_color(cap_grade)
	pity_label.text = "Pity: %d/%d(A+) | %d/%d(S+)" % [to_a, pity_a, pity_cur, pity_s]
	pity_label.add_theme_font_size_override("font_size", 12)

	# Patch M.1: Live Tier Cap & Next Unlock Teaser Banner right on Inspection Roll header!
	var cap_banner := PanelContainer.new()
	cap_banner.name = "BodyPartTierCapBanner"
	cap_banner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cap_banner.add_theme_stylebox_override("panel", UIStyle2499.make_arcade_box(Color("#1C1917"), cap_col, 6, 2, 2, 2, 2, 8.0, 5.0, 8.0, 5.0, Vector2(1, 1), Color("#111111")))
	var cap_lbl := Label.new()
	cap_lbl.name = "BodyPartTierCapLabel"
	cap_lbl.text = str(cap_info.get("summary_th", "เพดานเกรดปัจจุบัน: [%s]" % cap_grade))
	cap_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cap_lbl.add_theme_font_size_override("font_size", 12)
	cap_lbl.add_theme_color_override("font_color", cap_col.lightened(0.25))
	cap_lbl.add_theme_color_override("font_outline_color", Color("#111111"))
	cap_lbl.add_theme_constant_override("outline_size", 2)
	cap_banner.add_child(cap_lbl)
	body_parts_list.add_child(cap_banner)

	var all_slots: Array = ConfigManager.get_body_part_slots()
	var unlocked_ids: Array[String] = SaveManager.get_unlocked_body_slot_ids()
	var body_parts_dict: Dictionary = SaveManager.state.get("body_parts", {})

	for entry in all_slots:
		if not (entry is Dictionary):
			continue
		var slot_cfg: Dictionary = entry
		var slot_id: String = str(slot_cfg.get("id", ""))
		var slot_name: String = str(slot_cfg.get("name", slot_id))
		var stat_key: String = str(slot_cfg.get("stat", ""))
		var is_unlocked: bool = unlocked_ids.has(slot_id)

		var raw_part: Variant = body_parts_dict.get(slot_id, null)
		var has_part: bool = raw_part != null and raw_part is Dictionary and not (raw_part as Dictionary).is_empty()
		var part_data: Dictionary = raw_part as Dictionary if has_part else {}
		var rarity: String = str(part_data.get("rarity", "C")).strip_edges().to_upper()
		if rarity.is_empty():
			rarity = "C"
		var bonus_pct: float = float(part_data.get("bonus_pct", 0.0))
		var is_locked: bool = bool(part_data.get("locked", false))
		var vis_info: Dictionary = ConfigManager.get_body_part_visual_info(slot_id, rarity)
		var rar_col: Color = ConfigManager.get_rarity_color(rarity) if (is_unlocked and has_part) else COLOR_MUTED

		var row_panel := PanelContainer.new()
		row_panel.name = "BodyPartRow_%s" % slot_id
		row_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_panel.clip_contents = true
		var bg_col: Color = Color("#FFFDF5") if is_unlocked else Color("#E5E7EB")
		row_panel.add_theme_stylebox_override("panel", UIStyle2499.make_arcade_box(bg_col, rar_col if (is_unlocked and has_part) else Color("#374151"), 6, 3, 2, 3, 3, 6.0, 5.0, 6.0, 5.0, Vector2(2, 2), Color("#111111")))
		body_parts_list.add_child(row_panel)

		var hbox := HBoxContainer.new()
		hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hbox.clip_contents = true
		hbox.add_theme_constant_override("separation", 8)
		row_panel.add_child(hbox)

		# Patch M.1: Crisp 60x60px Kunio 1956 Framed Body Part Card with bright grade-colored glow border!
		var icon_frame := PanelContainer.new()
		icon_frame.name = "PartIconFrame_%s" % slot_id
		icon_frame.custom_minimum_size = Vector2(60, 60)
		icon_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var frame_bg: Color = rar_col.darkened(0.68) if (is_unlocked and has_part) else Color("#374151")
		var border_glow: Color = rar_col.lightened(0.18) if (is_unlocked and has_part) else Color("#4B5563")
		icon_frame.add_theme_stylebox_override("panel", UIStyle2499.make_arcade_box(frame_bg, border_glow, 7, 3, 3, 3, 3, 3.0, 3.0, 3.0, 3.0, Vector2(2, 2), Color("#111111")))
		hbox.add_child(icon_frame)

		var icon_path: String = str(part_data.get("icon_path", vis_info.get("icon_path", ""))).strip_edges()
		var part_tex: Texture2D = UIStyle2499.load_tex(icon_path)
		var icon_tr := TextureRect.new()
		icon_tr.name = "PartIconTex_%s" % slot_id
		icon_tr.texture = part_tex
		icon_tr.custom_minimum_size = Vector2(52, 52)
		icon_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_tr.modulate = Color.WHITE if (is_unlocked and has_part) else Color(0.45, 0.45, 0.48, 0.65)
		icon_frame.add_child(icon_tr)

		# Center info column: Grade + Slot + Stat + Funny 1956 flavor name
		var info_col := VBoxContainer.new()
		info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		info_col.clip_contents = true
		info_col.add_theme_constant_override("separation", 1)
		hbox.add_child(info_col)

		var top_line := HBoxContainer.new()
		top_line.add_theme_constant_override("separation", 4)
		info_col.add_child(top_line)

		var badge := Label.new()
		badge.add_theme_font_size_override("font_size", 13)
		if is_unlocked and has_part:
			badge.text = "[%s]" % rarity
			if rarity == "C":
				badge.add_theme_color_override("font_color", Color("#334155"))
				badge.add_theme_color_override("font_outline_color", Color("#FFFFFF"))
				badge.add_theme_constant_override("outline_size", 1)
			else:
				badge.add_theme_color_override("font_color", rar_col)
				badge.add_theme_color_override("font_outline_color", Color("#111111"))
				badge.add_theme_constant_override("outline_size", 2)
		elif is_unlocked and not has_part:
			badge.text = "[ว่าง]"
			badge.add_theme_color_override("font_color", Color("#374151"))
		else:
			badge.text = "[ล็อกขั้น]"
			badge.add_theme_color_override("font_color", Color("#991B1B"))
		top_line.add_child(badge)

		var slot_stat_lbl := Label.new()
		slot_stat_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot_stat_lbl.clip_text = true
		slot_stat_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		slot_stat_lbl.add_theme_font_size_override("font_size", 13)
		if is_unlocked and has_part:
			var bonus_int: int = maxi(int(round(bonus_pct)), 1)
			slot_stat_lbl.text = "%s (%s +%d)" % [slot_name, stat_key, bonus_int]
			slot_stat_lbl.add_theme_color_override("font_color", Color("#111111"))
		elif is_unlocked and not has_part:
			slot_stat_lbl.text = "%s (%s)" % [slot_name, stat_key]
			slot_stat_lbl.add_theme_color_override("font_color", Color("#1F2937"))
		else:
			slot_stat_lbl.text = "%s (%s)" % [slot_name, stat_key]
			slot_stat_lbl.add_theme_color_override("font_color", Color("#1F2937"))
		top_line.add_child(slot_stat_lbl)

		var flavor_lbl := Label.new()
		flavor_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		flavor_lbl.clip_text = true
		flavor_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		flavor_lbl.add_theme_font_size_override("font_size", 12)
		if is_unlocked and has_part:
			var part_name: String = str(part_data.get("name", "")).strip_edges()
			if part_name.is_empty():
				part_name = str(vis_info.get("flavor_name", slot_name))
			flavor_lbl.text = part_name
			flavor_lbl.add_theme_color_override("font_color", Color("#374151"))
		elif is_unlocked and not has_part:
			flavor_lbl.text = "ยังไม่มี — แตะสุ่มเพื่อรับ!"
			flavor_lbl.add_theme_color_override("font_color", Color("#374151"))
		else:
			flavor_lbl.text = "เลื่อนขั้น 2 เพื่อปลดล็อก"
			flavor_lbl.add_theme_color_override("font_color", Color("#374151"))
		info_col.add_child(flavor_lbl)

		# Action buttons (compact, crisp, zero clipping on 540px)
		if is_unlocked:
			var single_btn := Button.new()
			single_btn.name = "BtnSingleRoll_%s" % slot_id
			single_btn.custom_minimum_size = Vector2(72, 36)
			single_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			single_btn.clip_text = true
			single_btn.text = "สุ่มชิ้นนี้"
			UIStyle2499.apply_button(single_btn, "gold", 12)
			single_btn.pressed.connect(_open_single_part_reroll_modal.bind(slot_id))
			hbox.add_child(single_btn)

		var lock_btn := Button.new()
		lock_btn.name = "BtnLockPart_%s" % slot_id
		lock_btn.custom_minimum_size = Vector2(58, 36)
		lock_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		lock_btn.clip_text = true
		if is_unlocked and has_part:
			lock_btn.text = "ล็อก" if is_locked else "เปิด"
			UIStyle2499.apply_button(lock_btn, "crimson" if is_locked else "dark_wood", 12)
			lock_btn.pressed.connect(_on_toggle_lock_pressed.bind(slot_id))
		else:
			lock_btn.text = "ปิด"
			lock_btn.disabled = true
			UIStyle2499.apply_button(lock_btn, "dark_wood", 12)
		hbox.add_child(lock_btn)

	var locked_count: int = SaveManager.get_locked_body_part_count()
	var reroll_cost: int = SaveManager.get_current_reroll_cost()
	var all_locked: bool = locked_count >= unlocked_ids.size()
	var cur_gems: int = int(SaveManager.state.get("gems", 0))

	if all_locked:
		roll_status_label.text = "ล็อคครบทุกช่องแล้ว — ปลดล็อคอย่างน้อย 1 ช่อง หรือกด [สุ่มชิ้นนี้] รายจุด"
		roll_status_label.add_theme_color_override("font_color", COLOR_WARN)
		btn_roll_parts.text = "ปลดล็อคอย่างน้อย 1 ช่องเพื่อสุ่ม"
		btn_roll_parts.disabled = true
	else:
		roll_status_label.text = "ปลดล็อก %d/6 ช่อง | ล็อค %d | รวม %d Gems | รายชิ้น %s$ / %dG" % [
			unlocked_ids.size(),
			locked_count,
			reroll_cost,
			UIStyle2499.format_cash_compact(SaveManager.get_single_part_cash_reroll_cost()),
			SaveManager.get_single_part_gem_reroll_cost(),
		]
		roll_status_label.add_theme_color_override("font_color", COLOR_OK if cur_gems >= reroll_cost else COLOR_WARN)
		btn_roll_parts.text = "สุ่มตรวจร่างกายรวม (%d Gems)" % reroll_cost
		btn_roll_parts.disabled = cur_gems < reroll_cost


func _refresh_equipment_and_inventory() -> void:
	for child in equip_slots_list.get_children():
		child.queue_free()
	for child in inventory_list.get_children():
		child.queue_free()
	_broken_timer_entries.clear()

	var now_ts: int = int(Time.get_unix_time_from_system())
	var max_slots: int = ConfigManager.get_max_equipped_slots()
	var equipped_list: Array[Dictionary] = SaveManager.get_equipped_items_list()
	var equipped_map: Dictionary = SaveManager.state.get("equipment", {})
	equip_title_label.text = "อุปกรณ์สวมใส่ (%d / %d ช่อง — เลือกได้ 3 จาก 4 หมวด)"% [equipped_list.size(), max_slots]

	# Top bar: 3 Active Loadout Slots (tap icon to open ItemDetailModal, or unequip / repair)
	var active_row := HBoxContainer.new()
	active_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	active_row.custom_minimum_size = Vector2(0, 0)
	active_row.clip_contents = true
	active_row.add_theme_constant_override("separation", 5)
	equip_slots_list.add_child(active_row)

	for slot_idx in range(max_slots):
		var slot_card := PanelContainer.new()
		slot_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot_card.custom_minimum_size = Vector2(0, 0)
		slot_card.clip_contents = true
		var has_item: bool = slot_idx < equipped_list.size()
		var border_c: Color = Color("#111111")
		var bg_c: Color = Color("#FFFDF5")
		if has_item:
			var eq_i: Dictionary = equipped_list[slot_idx]
			var eq_broken: bool = SaveManager.is_item_broken(eq_i, now_ts)
			var eq_star: int = int(eq_i.get("star", 1))
			var r_str: String = str(eq_i.get("rarity", "C"))
			if eq_broken:
				border_c = Color("#D92D20")
				bg_c = Color("#FEE2E2")
			elif eq_star >= 2:
				border_c = ConfigManager.get_star_aura_color(eq_star)
			else:
				border_c = ConfigManager.get_rarity_color(r_str)
		var slot_sb := UIStyle2499.make_arcade_box(bg_c, border_c, 6, 3, 3, 3, 3, 5.0, 6.0, 5.0, 6.0, Vector2(2, 2), Color("#111111"))
		slot_card.add_theme_stylebox_override("panel", slot_sb)
		active_row.add_child(slot_card)

		var sv := VBoxContainer.new()
		sv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sv.clip_contents = true
		sv.add_theme_constant_override("separation", 3)
		slot_card.add_child(sv)

		if has_item:
			var eq_item: Dictionary = equipped_list[slot_idx]
			var eq_uid: String = str(eq_item.get("uid", ""))
			var eq_iid: String = str(eq_item.get("item_id", eq_item.get("id", "")))
			var cat_id: String = str(eq_item.get("category", eq_item.get("slot_id", "weapon")))
			var rar: String = str(eq_item.get("rarity", "C")).to_upper()
			var eq_star: int = int(eq_item.get("star", 1))
			var eq_enh: int = int(eq_item.get("enhance", 0))
			var eq_broken: bool = SaveManager.is_item_broken(eq_item, now_ts)
			var icon: String = ConfigManager.get_equipment_category_icon(cat_id)
			var hdr := Label.new()
			var enh_s: String = " +%d" % eq_enh if eq_enh > 0 else ""
			hdr.text = "%s [%s]%s" % [icon, rar, enh_s]
			hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			hdr.clip_text = true
			hdr.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			hdr.add_theme_font_size_override("font_size", 12)
			hdr.add_theme_color_override("font_color", COLOR_WARN if eq_broken else (ConfigManager.get_star_aura_color(eq_star).darkened(0.15) if eq_star >= 2 else ConfigManager.get_rarity_color(rar).darkened(0.2)))
			sv.add_child(hdr)

			sv.add_child(UIStyle2499.build_star_row(eq_star, 5, 12, true))

			var eq_tex: Texture2D = _load_item_icon_texture(eq_item)
			var ic_btn := Button.new()
			ic_btn.custom_minimum_size = Vector2(52, 52)
			ic_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			if eq_tex != null:
				ic_btn.icon = eq_tex
				ic_btn.expand_icon = true
				ic_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			UIStyle2499.apply_button(ic_btn, "dark_wood", 12)
			if eq_broken:
				ic_btn.modulate = Color(1.0, 0.55, 0.55, 0.90)
			var eq_copy: Dictionary = eq_item.duplicate(true)
			ic_btn.pressed.connect(func() -> void:
				EventBus.open_item_detail_requested.emit({"item": eq_copy, "item_id": eq_iid})
			)
			sv.add_child(ic_btn)

			var nm := Label.new()
			nm.text = str(eq_item.get("name_th", eq_item.get("name", "")))
			nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			nm.custom_minimum_size = Vector2(0, 0)
			nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			nm.add_theme_font_size_override("font_size", 12)
			nm.add_theme_color_override("font_color", Color("#111111"))
			sv.add_child(nm)

			if eq_broken:
				var rem_sec: int = SaveManager.get_item_break_remaining_sec(eq_item, now_ts)
				var br_lbl := Label.new()
				br_lbl.text = "[ชำรุด %s]" % _format_duration_hms(rem_sec)
				br_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				br_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				br_lbl.clip_text = true
				br_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
				br_lbl.add_theme_font_size_override("font_size", 11)
				br_lbl.add_theme_color_override("font_color", COLOR_WARN)
				sv.add_child(br_lbl)
				_broken_timer_entries.append({"label": br_lbl, "until_ts": int(eq_item.get("broken_until_ts", 0))})

				var rep_cost: int = int(ConfigManager.get_break_repair_info(rar).get("repair_gems", 10))
				var btn_rep := Button.new()
				btn_rep.text = "ซ่อม %dG" % rep_cost
				btn_rep.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				btn_rep.custom_minimum_size = Vector2(0, 30)
				btn_rep.clip_text = true
				UIStyle2499.apply_button(btn_rep, "gold", 12)
				btn_rep.pressed.connect(_on_repair_item_pressed.bind(eq_uid))
				sv.add_child(btn_rep)

			var btn_un := Button.new()
			btn_un.text = "ถอด"
			btn_un.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn_un.custom_minimum_size = Vector2(0, 30)
			btn_un.clip_text = true
			UIStyle2499.apply_button(btn_un, "dark_wood", 12)
			btn_un.pressed.connect(_on_unequip_slot_pressed.bind(cat_id))
			sv.add_child(btn_un)
		else:
			var empty_slot_lbl := Label.new()
			empty_slot_lbl.text = "ช่อง %d\n(ว่าง)\nแตะใส่ด้านล่าง" % (slot_idx + 1)
			empty_slot_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			empty_slot_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			empty_slot_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			empty_slot_lbl.add_theme_font_size_override("font_size", 12)
			empty_slot_lbl.add_theme_color_override("font_color", COLOR_MUTED)
			sv.add_child(empty_slot_lbl)

	# Live Stat + Active Passives Summary
	var passive_lines: PackedStringArray = PackedStringArray()
	for eq_item in equipped_list:
		if SaveManager.is_item_broken(eq_item, now_ts):
			passive_lines.append("• [ชำรุด — ไม่แสดงผล] %s" % str(eq_item.get("name_th", eq_item.get("name", ""))))
			continue
		var pdesc: String = str(eq_item.get("passive_desc_th", "")).strip_edges()
		if not pdesc.is_empty():
			passive_lines.append("• %s: %s" % [str(eq_item.get("name_th", eq_item.get("name", ""))), pdesc])
	var altar_pct: float = SaveManager.get_amulet_altar_bonus_pct() * 100.0
	var summary_panel := PanelContainer.new()
	summary_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summary_panel.clip_contents = true
	UIStyle2499.apply_panel(summary_panel, "parchment")
	equip_slots_list.add_child(summary_panel)
	var sum_lbl := Label.new()
	sum_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sum_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sum_lbl.add_theme_font_size_override("font_size", 13)
	sum_lbl.add_theme_color_override("font_color", Color("#111111"))
	var p_body: String = "\n".join(passive_lines) if not passive_lines.is_empty() else "ยังไม่มีเอฟเฟกต์พิเศษ (สวมใส่ไอเทมจาก 4 หมวดด้านล่าง)"
	sum_lbl.text = "พุทธคุณ & สกิลติดตัวที่ทำงานอยู่ (หิ้งพระ +%.0f%% All-Stat):\n%s"% [altar_pct, p_body]
	summary_panel.add_child(sum_lbl)

	# 4 Category Tabs below Active Slots (strictly fits inside 540px!)
	var tabs_row := HBoxContainer.new()
	tabs_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs_row.custom_minimum_size = Vector2(0, 0)
	tabs_row.clip_contents = true
	tabs_row.add_theme_constant_override("separation", 4)
	equip_slots_list.add_child(tabs_row)
	for cat_def in ConfigManager.get_equipment_categories():
		var cid: String = str(cat_def.get("id", "weapon"))
		var tab_btn := Button.new()
		tab_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab_btn.custom_minimum_size = Vector2(0, 38)
		tab_btn.clip_text = true
		tab_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		tab_btn.text = str(cat_def.get("name", cid))
		UIStyle2499.apply_button(tab_btn, "crimson" if cid == _selected_equip_category else "dark_wood", 12)
		tab_btn.pressed.connect(func() -> void:
			_selected_equip_category = cid
			_refresh_equipment_and_inventory()
		)
		tabs_row.add_child(tab_btn)

	_refresh_shards_section()

	# Inventory section filtered by selected category
	var inv: Array = SaveManager.state.get("inventory", [])
	var filtered: Array[Dictionary] = []
	for i in range(inv.size() - 1, -1, -1):
		var item_entry: Variant = inv[i]
		if item_entry is Dictionary:
			var item_d: Dictionary = SaveManager.normalize_equipment_instance(item_entry as Dictionary)
			var item_cat: String = ConfigManager.normalize_equipment_category(str(item_d.get("category", item_d.get("slot_id", ""))))
			if item_cat == _selected_equip_category:
				filtered.append(item_d)

	inventory_title_label.text = "คลังหมวด%s (%d ชิ้น / รวมทั้งหมด %d ชิ้น)" % [
		_slot_short_name(_selected_equip_category),
		filtered.size(),
		inv.size(),
	]

	if filtered.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty_lbl.text = "ยังไม่มีไอเทมในหมวด%s (ล้วงกระเป๋าด้วยมือ / หลอมเศษเฉพาะชิ้น / ซื้อจากตลาดมืด)" % _slot_short_name(_selected_equip_category)
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.add_theme_font_size_override("font_size", 14)
		empty_lbl.add_theme_color_override("font_color", COLOR_MUTED)
		inventory_list.add_child(empty_lbl)
		return

	for item in filtered:
		var uid: String = str(item.get("uid", ""))
		var iid: String = str(item.get("item_id", item.get("id", "")))
		var cat_id: String = ConfigManager.normalize_equipment_category(str(item.get("category", item.get("slot_id", ""))))
		var rarity: String = str(item.get("rarity", "C")).to_upper()
		var star_lv: int = int(item.get("star", 1))
		var enh_lv: int = int(item.get("enhance", 0))
		var is_broken: bool = SaveManager.is_item_broken(item, now_ts)
		var item_name: String = str(item.get("name_th", item.get("name", "")))
		var equipped_entry: Dictionary = equipped_map.get(cat_id, {})
		var is_equipped: bool = str(equipped_entry.get("uid", "")) == uid
		var is_dupe: bool = SaveManager.is_duplicate_inventory_item(uid)
		var merge_cands: Array[Dictionary] = SaveManager.find_merge_candidates(uid)

		var item_panel := PanelContainer.new()
		item_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item_panel.custom_minimum_size = Vector2(0, 0)
		item_panel.clip_contents = true
		UIStyle2499.apply_panel(item_panel, "parchment", Color(1.0, 0.90, 0.90, 1.0) if is_broken else Color.WHITE)
		inventory_list.add_child(item_panel)

		var card_vb := VBoxContainer.new()
		card_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card_vb.clip_contents = true
		card_vb.add_theme_constant_override("separation", 5)
		item_panel.add_child(card_vb)

		var top_hb := HBoxContainer.new()
		top_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_hb.clip_contents = true
		top_hb.add_theme_constant_override("separation", 8)
		card_vb.add_child(top_hb)

		var item_tex: Texture2D = _load_item_icon_texture(item)
		var icon_tap_btn := Button.new()
		icon_tap_btn.custom_minimum_size = Vector2(58, 58)
		icon_tap_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if item_tex != null:
			icon_tap_btn.icon = item_tex
			icon_tap_btn.expand_icon = true
			icon_tap_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UIStyle2499.apply_button(icon_tap_btn, "dark_wood", 13)
		if is_broken:
			icon_tap_btn.modulate = Color(1.0, 0.55, 0.55, 0.90)
		var inv_item_copy: Dictionary = item.duplicate(true)
		icon_tap_btn.pressed.connect(func() -> void:
			EventBus.open_item_detail_requested.emit({"item": inv_item_copy, "item_id": iid})
		)
		top_hb.add_child(icon_tap_btn)

		var info_col := VBoxContainer.new()
		info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_col.custom_minimum_size = Vector2(0, 0)
		info_col.clip_contents = true
		info_col.add_theme_constant_override("separation", 2)
		top_hb.add_child(info_col)

		var enh_tag: String = " +%d" % enh_lv if enh_lv > 0 else ""
		var dupe_tag: String = " [ซ้ำ]" if is_dupe else ""
		var eff_stats: Dictionary = ConfigManager.compute_equipment_effective_stats(item)
		var pdesc: String = str(item.get("passive_desc_th", "")).strip_edges()
		var p_line: String = ("\n%s" % pdesc) if not pdesc.is_empty() else ""

		var title_row_lbl := Label.new()
		title_row_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_row_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title_row_lbl.add_theme_font_size_override("font_size", 15)
		title_row_lbl.add_theme_color_override("font_color", Color("#D92D20") if rarity in ["S", "LEGEND", "MYTHIC"] else Color("#111111"))
		title_row_lbl.text = "[%s]%s %s%s" % [rarity, enh_tag, item_name, dupe_tag]
		info_col.add_child(title_row_lbl)

		info_col.add_child(UIStyle2499.build_star_row(star_lv, 5, 14, false))

		var perk_note: String = ""
		if star_lv >= 5:
			perk_note += " [5★ พุทธคุณ x2]"
		if enh_lv >= 10:
			perk_note += " [+10: +25% Boss DMG]"
		elif enh_lv >= 5:
			perk_note += " [+5: +15% Crit DMG]"

		var info_lbl := Label.new()
		info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info_lbl.add_theme_font_size_override("font_size", 13)
		info_lbl.text = "%s%s%s" % [_format_mod_summary(eff_stats), perk_note, p_line]
		info_lbl.add_theme_color_override("font_color", Color("#111111"))
		info_col.add_child(info_lbl)

		if not is_broken and (enh_lv < 10 or (star_lv < 5 and not merge_cands.is_empty())):
			var jump_parts: PackedStringArray = PackedStringArray()
			if enh_lv < 10:
				var next_e_it: Dictionary = item.duplicate(true)
				next_e_it["enhance"] = enh_lv + 1
				var next_e_st: Dictionary = ConfigManager.compute_equipment_effective_stats(next_e_it)
				var ep: PackedStringArray = PackedStringArray()
				for k in next_e_st.keys():
					var ks: String = str(k)
					var vc: float = float(eff_stats.get(k, 0.0))
					var vn: float = float(next_e_st[k])
					ep.append("%s +%d→+%d" % [ks, int(round(vc)), int(round(vn))])
				if not ep.is_empty():
					jump_parts.append("ตี +%d: %s" % [enh_lv + 1, ", ".join(ep)])
			if star_lv < 5 and not merge_cands.is_empty():
				var next_s_it: Dictionary = item.duplicate(true)
				next_s_it["star"] = star_lv + 1
				var next_s_st: Dictionary = ConfigManager.compute_equipment_effective_stats(next_s_it)
				var sp: PackedStringArray = PackedStringArray()
				for k in next_s_st.keys():
					var ks: String = str(k)
					var vc: float = float(eff_stats.get(k, 0.0))
					var vn: float = float(next_s_st[k])
					sp.append("%s +%d→+%d" % [ks, int(round(vc)), int(round(vn))])
				if not sp.is_empty():
					jump_parts.append("ผสม %d★: %s" % [star_lv + 1, ", ".join(sp)])
			if not jump_parts.is_empty():
				var jump_lbl := Label.new()
				jump_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				jump_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				jump_lbl.add_theme_font_size_override("font_size", 11)
				jump_lbl.add_theme_color_override("font_color", COLOR_OK)
				jump_lbl.text = " • ".join(jump_parts)
				info_col.add_child(jump_lbl)

		if is_broken:
			var rem_sec: int = SaveManager.get_item_break_remaining_sec(item, now_ts)
			var rep_gems: int = int(ConfigManager.get_break_repair_info(rarity).get("repair_gems", 10))
			var br_row := HBoxContainer.new()
			br_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			br_row.clip_contents = true
			br_row.add_theme_constant_override("separation", 5)
			card_vb.add_child(br_row)

			var br_badge := Label.new()
			br_badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			br_badge.text = "[ชำรุด! เหลือ %s]" % _format_duration_hms(rem_sec)
			br_badge.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			br_badge.add_theme_font_size_override("font_size", 13)
			br_badge.add_theme_color_override("font_color", COLOR_WARN)
			br_row.add_child(br_badge)
			_broken_timer_entries.append({"label": br_badge, "until_ts": int(item.get("broken_until_ts", 0))})

			var btn_repair := Button.new()
			btn_repair.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn_repair.size_flags_stretch_ratio = 0.65
			btn_repair.custom_minimum_size = Vector2(0, 36)
			btn_repair.clip_text = true
			btn_repair.text = "ซ่อมด่วน %dG" % rep_gems
			UIStyle2499.apply_button(btn_repair, "gold", 13)
			btn_repair.pressed.connect(_on_repair_item_pressed.bind(uid))
			br_row.add_child(btn_repair)

		var act_buttons: Array[Button] = []

		var equip_btn := Button.new()
		equip_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		equip_btn.custom_minimum_size = Vector2(0, 38)
		equip_btn.clip_text = true
		equip_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		if is_equipped:
			equip_btn.text = "ใส่อยู่"
			equip_btn.disabled = true
			UIStyle2499.apply_button(equip_btn, "dark_wood", 13)
		else:
			equip_btn.text = "สวมใส่"
			UIStyle2499.apply_button(equip_btn, "crimson", 13)
			equip_btn.pressed.connect(_on_equip_item_pressed.bind(uid))
		act_buttons.append(equip_btn)

		var detail_btn := Button.new()
		detail_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		detail_btn.custom_minimum_size = Vector2(0, 38)
		detail_btn.clip_text = true
		detail_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		detail_btn.text = "ส่อง"
		UIStyle2499.apply_button(detail_btn, "blue", 13)
		detail_btn.pressed.connect(func() -> void:
			EventBus.open_item_detail_requested.emit({"item": inv_item_copy, "item_id": iid})
		)
		act_buttons.append(detail_btn)

		if not is_broken and enh_lv < 10:
			var next_enh: int = enh_lv + 1
			var ecost: Dictionary = ConfigManager.get_enhance_cost(rarity, next_enh)
			var enh_btn := Button.new()
			enh_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			enh_btn.custom_minimum_size = Vector2(0, 38)
			enh_btn.clip_text = true
			enh_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			enh_btn.text = "+%d (%d%%)" % [next_enh, int(round(float(ecost["success_rate"]) * 100.0))]
			UIStyle2499.apply_button(enh_btn, "gold", 13)
			enh_btn.pressed.connect(_on_enhance_item_pressed.bind(uid))
			act_buttons.append(enh_btn)

		if not is_broken and star_lv < 5 and not merge_cands.is_empty():
			var next_star: int = star_lv + 1
			var merge_fee: int = ConfigManager.get_star_merge_cash_fee(next_star, rarity)
			var cand_uid: String = str(merge_cands[0].get("uid", ""))
			var merge_btn := Button.new()
			merge_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			merge_btn.custom_minimum_size = Vector2(0, 38)
			merge_btn.clip_text = true
			merge_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			merge_btn.text = "ผสม %d ดาว (%s$)" % [next_star, UIStyle2499.format_cash_compact(merge_fee)]
			UIStyle2499.apply_button(merge_btn, "gold", 13)
			merge_btn.pressed.connect(_on_merge_star_pressed.bind(uid, cand_uid))
			act_buttons.append(merge_btn)

		if not is_equipped and not ConfigManager.get_duplicate_salvage_reward(rarity).is_empty():
			var salvage_btn := Button.new()
			salvage_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			salvage_btn.custom_minimum_size = Vector2(0, 38)
			salvage_btn.clip_text = true
			salvage_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			salvage_btn.text = "ย่อย"
			UIStyle2499.apply_button(salvage_btn, "dark_wood", 13)
			salvage_btn.pressed.connect(_on_salvage_item_pressed.bind(uid))
			act_buttons.append(salvage_btn)

		# Split into max 3 buttons per row so every CTA is crisp and never clipped on 540px
		for row_start in range(0, act_buttons.size(), 3):
			var act_row := HBoxContainer.new()
			act_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			act_row.custom_minimum_size = Vector2(0, 0)
			act_row.clip_contents = true
			act_row.add_theme_constant_override("separation", 5)
			card_vb.add_child(act_row)
			for idx_b in range(row_start, mini(row_start + 3, act_buttons.size())):
				act_row.add_child(act_buttons[idx_b])


static var _item_tex_cache: Dictionary = {}


func _load_item_icon_texture(item_data: Dictionary) -> Texture2D:
	var path: String = str(item_data.get("icon_path", "")).strip_edges()
	if path.is_empty():
		var cat: String = ConfigManager.normalize_equipment_category(str(item_data.get("category", item_data.get("slot_id", ""))))
		var iid: String = str(item_data.get("id", "")).strip_edges()
		if not iid.is_empty() and not cat.is_empty():
			path = "res://assets/items/%s/%s.webp" % [cat, iid]
	if path.is_empty():
		return null
	if _item_tex_cache.has(path):
		return _item_tex_cache[path] as Texture2D
	var tex: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	_item_tex_cache[path] = tex
	return tex


func _slot_short_name(slot_id: String) -> String:
	return ConfigManager.get_equipment_category_name(slot_id)


func _format_mod_summary(mods_variant: Variant) -> String:
	if not (mods_variant is Dictionary):
		return ""
	var mods: Dictionary = mods_variant
	var parts: PackedStringArray = PackedStringArray()
	for k in mods.keys():
		var key_str: String = str(k)
		var val: float = float(mods[k])
		if key_str.ends_with("_pct"):
			parts.append("%s +%.0f%%" % [key_str, val * 100.0])
		else:
			parts.append("%s +%.0f" % [key_str, val])
	return ", ".join(parts)


func _on_anim_idle_pressed() -> void:
	if kunio_avatar != null and kunio_avatar.has_method("play_idle"):
		kunio_avatar.call("play_idle")


func _on_anim_walk_pressed() -> void:
	if kunio_avatar != null and kunio_avatar.has_method("play_walk"):
		kunio_avatar.call("play_walk")


func _on_anim_shock_pressed() -> void:
	if kunio_avatar != null and kunio_avatar.has_method("play_shock"):
		kunio_avatar.call("play_shock")


func _on_anim_weapon_pressed() -> void:
	if kunio_avatar != null and kunio_avatar.has_method("play_raise_weapon"):
		kunio_avatar.call("play_raise_weapon")


func _on_evolve_pressed() -> void:
	if EventBus.open_promotion_modal_requested.get_connections().size() > 0:
		EventBus.open_promotion_modal_requested.emit()
		return
	var evo: Dictionary = SaveManager.get_evolution_status()
	if bool(evo.get("ready_for_paid_modal", false)):
		boss_card_overlay.visible = true
		return
	var res: Dictionary = NetworkService.evolve_next_tier(false)
	if bool(res.get("ok", false)):
		_play_evolution_celebration(res)
		refresh_all()


func _on_cancel_boss_card_pressed() -> void:
	boss_card_overlay.visible = false


func _on_confirm_boss_card_pressed() -> void:
	boss_card_overlay.visible = false
	var res: Dictionary = NetworkService.evolve_next_tier(true)
	if bool(res.get("ok", false)):
		_play_evolution_celebration(res)
		refresh_all()


func _play_evolution_celebration(res: Dictionary) -> void:
	if kunio_avatar != null and kunio_avatar.has_method("play_raise_weapon"):
		kunio_avatar.call("play_raise_weapon")
	var audio: Node = get_node_or_null("/root/AudioManager")
	if audio != null and audio.has_method("play_sfx"):
		audio.call("play_sfx", "gacha_ssr")
	var vfx: Node = get_node_or_null("/root/VfxManager")
	if vfx != null and vfx.has_method("play_tier_evolution_cutscene"):
		vfx.call("play_tier_evolution_cutscene", res)
	EventBus.badges_refresh_requested.emit()


func _on_toggle_lock_pressed(slot_id: String) -> void:
	SaveManager.toggle_body_part_lock(slot_id)


func _on_roll_parts_pressed() -> void:
	var res: Dictionary = SaveManager.roll_body_parts()
	if bool(res.get("ok", false)):
		var pity_hit: String = str(res.get("pity_triggered", ""))
		if not pity_hit.is_empty() and kunio_avatar != null and kunio_avatar.has_method("play_raise_weapon"):
			kunio_avatar.call("play_raise_weapon")
		elif kunio_avatar != null and kunio_avatar.has_method("play_shock"):
			kunio_avatar.call("play_shock")

		var rolled: Dictionary = res.get("rolled", {}) as Dictionary
		var before_parts: Dictionary = res.get("before_parts", {}) as Dictionary
		var best_r: String = "C"
		var best_slot: String = ""
		var rank_map: Dictionary = {"C": 0, "B": 1, "A": 2, "S": 3, "LEGEND": 4, "MYTHIC": 5}
		for sid in rolled.keys():
			var pd: Dictionary = rolled[sid] as Dictionary
			var pr: String = str(pd.get("rarity", "C")).to_upper()
			if int(rank_map.get(pr, 0)) > int(rank_map.get(best_r, -1)) or best_slot.is_empty():
				best_r = pr
				best_slot = str(sid)
		var vfx: Node = get_node_or_null("/root/VfxManager")
		if vfx != null and vfx.has_method("play_body_part_gacha_cutscene") and not rolled.is_empty():
			vfx.call("play_body_part_gacha_cutscene", {
				"mode": "multi",
				"featured_slot": best_slot,
				"best_rarity": best_r,
				"rolled_parts": rolled,
				"before_parts": before_parts,
				"pity_triggered": pity_hit,
				"player_state": SaveManager.state.duplicate(true),
			})
		refresh_all()


func _on_unlock_equip_slot_pressed(slot_id: String) -> void:
	var res: Dictionary = SaveManager.unlock_equipment_slot(slot_id)
	if bool(res.get("ok", false)):
		refresh_all()


func _setup_swap_picker_modal() -> void:
	_swap_picker_overlay = ColorRect.new()
	_swap_picker_overlay.visible = false
	_swap_picker_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_swap_picker_overlay.color = Color(0, 0, 0, 0.7)
	add_child(_swap_picker_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_swap_picker_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(400, 260)
	card.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM, COLOR_GOLD, 12, 3))
	center.add_child(card)

	var m := MarginContainer.new()
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		m.add_theme_constant_override(side, 14)
	card.add_child(m)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	m.add_child(vb)

	_swap_picker_title = Label.new()
	_swap_picker_title.text = "ช่องสวมใส่เต็ม 3/3 — เลือกชิ้นที่จะสลับออก"
	_swap_picker_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_swap_picker_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_swap_picker_title.add_theme_font_size_override("font_size", 14)
	_swap_picker_title.add_theme_color_override("font_color", COLOR_CRIMSON)
	vb.add_child(_swap_picker_title)

	_swap_picker_buttons_box = VBoxContainer.new()
	_swap_picker_buttons_box.add_theme_constant_override("separation", 6)
	vb.add_child(_swap_picker_buttons_box)

	var btn_cancel := Button.new()
	btn_cancel.text = "ยกเลิก"
	btn_cancel.custom_minimum_size = Vector2(0, 34)
	_style_button(btn_cancel, COLOR_DARK, COLOR_MUTED, COLOR_CREAM)
	btn_cancel.pressed.connect(func() -> void: _swap_picker_overlay.visible = false)
	vb.add_child(btn_cancel)


func _open_swap_picker(item_uid: String, item_data: Dictionary) -> void:
	if _swap_picker_overlay == null:
		return
	_pending_swap_item_uid = item_uid
	_swap_picker_title.text = "ช่องเต็ม 3/3 — เลือกถอด 1 ชิ้นเพื่อใส่ [%s] %s"% [
		str(item_data.get("rarity", "C")),
		str(item_data.get("name_th", item_data.get("name", ""))),
	]
	for ch in _swap_picker_buttons_box.get_children():
		ch.queue_free()
	for eq_item in SaveManager.get_equipped_items_list():
		var cat_id: String = str(eq_item.get("category", ""))
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 38)
		btn.text = "สลับแทน %s [%s] %s" % [
			ConfigManager.get_equipment_category_icon(cat_id),
			str(eq_item.get("rarity", "C")),
			str(eq_item.get("name_th", eq_item.get("name", ""))),
		]
		var eq_tex: Texture2D = _load_item_icon_texture(eq_item)
		if eq_tex != null:
			btn.icon = eq_tex
			btn.expand_icon = true
			btn.add_theme_constant_override("icon_max_width", 28)
		_style_button(btn, COLOR_CRIMSON, COLOR_GOLD, COLOR_CREAM)
		btn.pressed.connect(func() -> void:
			_swap_picker_overlay.visible = false
			var sres: Dictionary = NetworkService.swap_equipment(_pending_swap_item_uid, cat_id)
			if bool(sres.get("ok", false)):
				if kunio_avatar != null and kunio_avatar.has_method("play_raise_weapon"):
					kunio_avatar.call("play_raise_weapon")
				refresh_all()
		)
		_swap_picker_buttons_box.add_child(btn)
	_swap_picker_overlay.visible = true


func refresh_avatar_visuals() -> void:
	if kunio_avatar != null:
		if kunio_avatar.has_method("refresh_avatar_visuals"):
			kunio_avatar.call("refresh_avatar_visuals", SaveManager.state)
		elif kunio_avatar.has_method("apply_from_state"):
			kunio_avatar.call("apply_from_state", SaveManager.state)


func _on_equip_item_pressed(item_uid: String) -> void:
	var res: Dictionary = NetworkService.equip_item(item_uid)
	if bool(res.get("ok", false)):
		refresh_avatar_visuals()
		if kunio_avatar != null and kunio_avatar.has_method("play_raise_weapon"):
			kunio_avatar.call("play_raise_weapon")
		refresh_all()
	elif str(res.get("reason", "")) == "slots_full":
		_open_swap_picker(item_uid, res.get("item", {}) as Dictionary)


func _on_unequip_slot_pressed(slot_id: String) -> void:
	NetworkService.unequip_category(slot_id)
	refresh_avatar_visuals()
	refresh_all()


func _on_currency_or_exp_changed(_a: int, _b: int) -> void:
	_refresh_evolution()
	_refresh_inspection_roll()
	_refresh_equipment_and_inventory()


func _on_exp_changed(_exp: float, _tier: int) -> void:
	_refresh_evolution()


func _on_level_changed(_lv: int, _exp: int, _next_exp: int) -> void:
	_refresh_avatar_and_stats()
	_refresh_evolution()


func _on_gender_changed(_new_gender: String) -> void:
	refresh_all()


func _on_shards_changed(_shards: Dictionary) -> void:
	_refresh_shards_section()


func _on_stats_recalculated(_stats_dict: Dictionary) -> void:
	_refresh_avatar_and_stats()


func _on_tier_upgraded(_new_tier: int) -> void:
	refresh_all()


func _on_body_parts_changed(_body_parts: Dictionary) -> void:
	refresh_avatar_visuals()
	_refresh_avatar_and_stats()
	_refresh_inspection_roll()


func _on_equipment_changed(_equipment: Dictionary) -> void:
	refresh_avatar_visuals()
	_refresh_avatar_and_stats()
	_refresh_equipment_and_inventory()


func _on_inventory_changed(_inventory: Array) -> void:
	_refresh_equipment_and_inventory()


func _on_occupation_changed(_occ_data: Dictionary, _is_secret: bool) -> void:
	_refresh_avatar_and_stats()


func _refresh_skills_and_combos() -> void:
	for child in skills_summary_box.get_children():
		child.queue_free()
	for child in combos_summary_box.get_children():
		child.queue_free()

	var owned: Array = SaveManager.get_owned_skills()
	var pending_free: int = SaveManager.get_pending_skill_drafts()
	if owned.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "ยังไม่มีสกิล (อัปขั้น Tier 2/3/4 รับเลือกฟรี หรือกดใช้ Gems สุ่ม 3 ใบเลือก 1)"
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.add_theme_font_size_override("font_size", 12)
		empty_lbl.add_theme_color_override("font_color", COLOR_MUTED)
		skills_summary_box.add_child(empty_lbl)
	else:
		for sid_var in owned:
			var sid: String = str(sid_var)
			var sk: Dictionary = ConfigManager.get_skill_data(sid)
			var locked_mark: String = " [ล็อก]" if SaveManager.is_skill_locked(sid) else ""
			var lbl := Label.new()
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lbl.add_theme_font_size_override("font_size", 12)
			lbl.add_theme_color_override("font_color", COLOR_DARK)
			lbl.text = "• %s%s — %s" % [str(sk.get("name", sid)), locked_mark, str(sk.get("effect", ""))]
			skills_summary_box.add_child(lbl)

	var active_combos: Array = SaveManager.check_active_combos(false)
	for cid_var in active_combos:
		var combo: Dictionary = ConfigManager.get_combo_data(str(cid_var))
		if combo.is_empty():
			continue
		var badge := PanelContainer.new()
		badge.add_theme_stylebox_override("panel", _make_box(Color("#fef3c7"), Color("#d97706"), 6, 2))
		combos_summary_box.add_child(badge)
		var m := MarginContainer.new()
		for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
			m.add_theme_constant_override(side, 5)
		badge.add_child(m)
		var c_lbl := Label.new()
		c_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		c_lbl.add_theme_font_size_override("font_size", 12)
		c_lbl.add_theme_color_override("font_color", COLOR_CRIMSON)
		c_lbl.text = "คอมโบ [%s]: %s"% [str(combo.get("name", "")), str(combo.get("effect", ""))]
		m.add_child(c_lbl)

	if pending_free > 0:
		btn_open_skill_draft.text = "เลือกสกิลฟรี! (%d สิทธิ์ • 3 ใบเลือก 1)" % pending_free
		UIStyle2499.apply_button(btn_open_skill_draft, "gold", 14)
	else:
		btn_open_skill_draft.text = "สุ่ม/ล็อคสกิล (ล็อค %d • %d Gems)" % [
			SaveManager.get_locked_skill_count(),
			SaveManager.get_skill_reroll_cost(),
		]
		UIStyle2499.apply_button(btn_open_skill_draft, "blue", 14)
	btn_open_skill_draft.clip_text = true
	btn_open_skill_draft.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS


func _on_open_skill_draft_pressed() -> void:
	if skill_draft_panel != null and skill_draft_panel.has_method("open_draft"):
		skill_draft_panel.call("open_draft", SaveManager.get_pending_skill_drafts() > 0)


func _on_skills_changed(_skills: Array, _combos: Array) -> void:
	_refresh_skills_and_combos()
	_refresh_avatar_and_stats()


func _on_combos_updated(_combos: Array) -> void:
	_refresh_skills_and_combos()


func _on_skill_draft_requested(reason: String, tier_num: int) -> void:
	_refresh_skills_and_combos()
	if skill_draft_panel != null and skill_draft_panel.has_method("open_draft"):
		var msg: String = "อัปขั้น Tier %d สำเร็จ! เลือกสกิลฟรี 1 จาก 3 ใบ"% tier_num if reason == "tier_upgrade"else ""
		skill_draft_panel.call("open_draft", true, msg)


func _on_custom_face_pressed() -> void:
	if face_crop_modal != null and face_crop_modal.has_method("open_modal"):
		face_crop_modal.call("open_modal")


func _on_toggle_hide_face_pressed() -> void:
	var currently_hidden: bool = bool(SaveManager.state.get("hide_custom_face", false))
	SaveManager.set_hide_custom_face(not currently_hidden, "self")
	_update_custom_face_buttons()


func _on_custom_face_updated(_enabled: bool, _face_path: String, _hidden: bool) -> void:
	_refresh_avatar_and_stats()
	_update_custom_face_buttons()


func _update_custom_face_buttons() -> void:
	var enabled: bool = bool(SaveManager.state.get("custom_face_enabled", false))
	var is_hidden: bool = bool(SaveManager.state.get("hide_custom_face", false))
	if enabled:
		btn_toggle_hide_face.disabled = false
		btn_toggle_hide_face.text = "เปิดหน้าจริง" if is_hidden else "ซ่อนหน้าจริง"
	else:
		btn_toggle_hide_face.disabled = true
		btn_toggle_hide_face.text = "หน้าการ์ตูนเดิม"


# --- Gender Change Ticket (150 Gems) ---


func _on_open_gender_change_pressed() -> void:
	var ticket_gems: int = ConfigManager.get_gender_change_ticket_gems()
	var cur_gender: String = str(SaveManager.state.get("gender", "male"))
	var cur_gems: int = int(SaveManager.state.get("gems", 0))
	gender_modal_title_label.text = "ตั๋วแปลงโฉม 2499 (%d Gems)"% ticket_gems
	gender_modal_body_label.text = "เลือกเพศใหม่ที่ต้องการเปลี่ยน (มี %d Gems)\n• สถิติทั้งหมดและชิ้นส่วนร่างกายที่ล็อคไว้จะยังคงอยู่" % cur_gems
	gender_modal_feedback_label.text = ""
	var btn_map: Dictionary = {
		"male": btn_pick_male,
		"female": btn_pick_female,
		"queen": btn_pick_queen,
		"tomdee": btn_pick_tomdee,
	}
	for g_id in btn_map.keys():
		var btn: Button = btn_map[g_id]
		var g_data: Dictionary = ConfigManager.get_gender_data(str(g_id))
		var is_cur: bool = str(g_id) == cur_gender
		btn.text = "%s%s" % [str(g_data.get("name", g_id)), " (ปัจจุบัน)" if is_cur else ""]
		btn.disabled = is_cur or cur_gems < ticket_gems
		_style_button(btn, COLOR_OK if is_cur else COLOR_CRIMSON, COLOR_GOLD, COLOR_CREAM)
	gender_change_overlay.visible = true


func _on_cancel_gender_change_pressed() -> void:
	gender_change_overlay.visible = false


func _on_pick_new_gender_pressed(new_gender: String) -> void:
	var res: Dictionary = SaveManager.buy_and_use_gender_change_ticket(new_gender)
	if bool(res.get("ok", false)):
		gender_change_overlay.visible = false
		refresh_all()
	else:
		gender_modal_feedback_label.text = str(res.get("reason", "เปลี่ยนเพศไม่สำเร็จ"))


# --- Item Shards & Duplicate Salvage ---


func _refresh_shards_section() -> void:
	var shards: Dictionary = SaveManager.get_shards()
	var c_cnt: int = int(shards.get("C", 0))
	var b_cnt: int = int(shards.get("B", 0))
	var a_cnt: int = int(shards.get("A", 0))
	var s_cnt: int = int(shards.get("S", 0))
	var l_cnt: int = int(shards.get("LEGEND", 0))
	var m_cnt: int = int(shards.get("MYTHIC", 0))
	var cur_cash: int = int(SaveManager.state.get("cash", 0))
	var item_shards: Dictionary = SaveManager.get_item_shards()
	var owned_item_shard_kinds: int = 0
	for k in item_shards.keys():
		if int(item_shards.get(k, 0)) > 0:
			owned_item_shard_kinds += 1
	shards_summary_label.text = "เศษเฉพาะชิ้น: %d แบบ  |  เศษรวม: C:%d B:%d A:%d S:%d L:%d M:%d" % [
		owned_item_shard_kinds, c_cnt, b_cnt, a_cnt, s_cnt, l_cnt, m_cnt
	]
	_ensure_shard_icons_row()
	_refresh_enhance_stones_bar()
	_refresh_item_specific_shards_list(item_shards)

	var rec_c: Dictionary = ConfigManager.get_shard_craft_recipe("C")
	var rec_b: Dictionary = ConfigManager.get_shard_craft_recipe("B")
	var rec_a: Dictionary = ConfigManager.get_shard_craft_recipe("A")
	var rec_s: Dictionary = ConfigManager.get_shard_craft_recipe("S")
	var rec_l: Dictionary = ConfigManager.get_shard_craft_recipe("LEGEND")
	var rec_m: Dictionary = ConfigManager.get_shard_craft_recipe("MYTHIC")

	if _btn_forge_c != null:
		var need_c: int = int(rec_c.get("shards_req", 10))
		var cash_c: int = int(rec_c.get("cash_fee", 1000))
		_btn_forge_c.text = "หลอม C %d/%d\n%dk$" % [c_cnt, need_c, maxi(int(round(float(cash_c) / 1000.0)), 1)]
		_btn_forge_c.disabled = c_cnt < need_c or cur_cash < cash_c
	if _btn_forge_b != null:
		var need_b: int = int(rec_b.get("shards_req", 15))
		var cash_b: int = int(rec_b.get("cash_fee", 3500))
		_btn_forge_b.text = "หลอม B %d/%d\n%.1fk$" % [b_cnt, need_b, float(cash_b) / 1000.0]
		_btn_forge_b.disabled = b_cnt < need_b or cur_cash < cash_b
	if _btn_forge_a != null:
		var need_a: int = int(rec_a.get("shards_req", 20))
		var cash_a: int = int(rec_a.get("cash_fee", 12000))
		_btn_forge_a.text = "หลอม A %d/%d\n%dk$" % [a_cnt, need_a, int(cash_a / 1000)]
		_btn_forge_a.disabled = a_cnt < need_a or cur_cash < cash_a

	var need_s: int = int(rec_s.get("shards_req", rec_s.get("shards_required", 30)))
	var cash_s: int = int(rec_s.get("cash_fee", 50000))
	var need_l: int = int(rec_l.get("shards_req", rec_l.get("shards_required", 50)))
	var cash_l: int = int(rec_l.get("cash_fee", 250000))
	var need_m: int = int(rec_m.get("shards_req", rec_m.get("shards_required", 100)))
	var cash_m: int = int(rec_m.get("cash_fee", 1000000))

	btn_forge_s.text = "หลอม S %d/%d\n%dk$" % [s_cnt, need_s, int(cash_s / 1000)]
	btn_forge_s.disabled = s_cnt < need_s or cur_cash < cash_s
	btn_forge_legend.text = "หลอม L %d/%d\n%dk$" % [l_cnt, need_l, int(cash_l / 1000)]
	btn_forge_legend.disabled = l_cnt < need_l or cur_cash < cash_l
	btn_forge_mythic.text = "หลอม M %d/%d\n%.1fM$" % [m_cnt, need_m, float(cash_m) / 1000000.0]
	btn_forge_mythic.disabled = m_cnt < need_m or cur_cash < cash_m


func _refresh_item_specific_shards_list(item_shards: Dictionary) -> void:
	if shards_summary_label == null or shards_summary_label.get_parent() == null:
		return
	var shards_vbox: Node = shards_summary_label.get_parent().get_parent()
	if shards_vbox == null:
		shards_vbox = shards_summary_label.get_parent()
	if _item_shards_list_box == null or not is_instance_valid(_item_shards_list_box):
		_item_shards_list_box = VBoxContainer.new()
		_item_shards_list_box.name = "ItemSpecificShardsList"
		_item_shards_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_item_shards_list_box.clip_contents = true
		_item_shards_list_box.add_theme_constant_override("separation", 6)
		shards_vbox.add_child(_item_shards_list_box)
		var hdr_idx: int = shards_summary_label.get_parent().get_index() if shards_summary_label.get_parent().get_parent() == shards_vbox else shards_summary_label.get_index()
		shards_vbox.move_child(_item_shards_list_box, hdr_idx + 1)
	for ch in _item_shards_list_box.get_children():
		ch.queue_free()

	# Sort collected item shards: craftable first, then highest progress %
	var entries: Array[Dictionary] = []
	for iid_var in item_shards.keys():
		var iid: String = str(iid_var)
		var cnt: int = int(item_shards.get(iid, 0))
		if cnt <= 0:
			continue
		var tpl: Dictionary = ConfigManager.get_equipment_catalog_item(iid)
		if tpl.is_empty():
			continue
		var rar: String = str(tpl.get("rarity", "C")).to_upper()
		var req: int = ConfigManager.get_item_shard_required_count(rar)
		var ratio: float = float(cnt) / float(maxi(req, 1))
		entries.append({
			"item_id": iid,
			"tpl": tpl,
			"count": cnt,
			"req": req,
			"ready": cnt >= req,
			"ratio": ratio,
		})
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if bool(a["ready"]) != bool(b["ready"]):
			return bool(a["ready"])
		return float(a["ratio"]) > float(b["ratio"])
	)

	var hdr_row := HBoxContainer.new()
	hdr_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_row.clip_contents = true
	hdr_row.add_theme_constant_override("separation", 5)
	_item_shards_list_box.add_child(hdr_row)
	var hdr_lbl := Label.new()
	hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hdr_lbl.text = "เศษอาวุธ & พระเครื่องเฉพาะชิ้น (ครบแล้วหลอมฟรี!)"
	hdr_lbl.add_theme_font_size_override("font_size", 13)
	hdr_lbl.add_theme_color_override("font_color", COLOR_GOLD)
	hdr_row.add_child(hdr_lbl)

	var btn_open_book := Button.new()
	btn_open_book.name = "BtnShardsOpenCodex52"
	btn_open_book.text = "สมุด 52 ชิ้น"
	btn_open_book.custom_minimum_size = Vector2(96, 34)
	btn_open_book.clip_text = true
	UIStyle2499.apply_button(btn_open_book, "blue", 12)
	btn_open_book.pressed.connect(func() -> void: EventBus.open_codex_encyclopedia_requested.emit("weapon"))
	hdr_row.add_child(btn_open_book)

	if entries.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty_lbl.text = "ยังไม่มีเศษเฉพาะชิ้น — ออกลาดตระเวนซอยแล้วกดล้วงกระเป๋าเพื่อสะสมเศษอาวุธ/พระเครื่อง!"
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.add_theme_font_size_override("font_size", 13)
		empty_lbl.add_theme_color_override("font_color", COLOR_MUTED)
		_item_shards_list_box.add_child(empty_lbl)
		return

	var shown: int = 0
	for e in entries:
		if shown >= 8 and not bool(e["ready"]):
			break
		shown += 1
		var iid: String = str(e["item_id"])
		var tpl: Dictionary = e["tpl"] as Dictionary
		var cnt: int = int(e["count"])
		var req: int = int(e["req"])
		var ready: bool = bool(e["ready"])
		var rar: String = str(tpl.get("rarity", "C")).to_upper()
		var item_name: String = str(tpl.get("name_th", tpl.get("name", iid)))
		var rcol: Color = ConfigManager.get_rarity_color(rar)

		var row_card := PanelContainer.new()
		row_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_card.clip_contents = true
		row_card.mouse_filter = Control.MOUSE_FILTER_PASS
		row_card.add_theme_stylebox_override("panel", _make_box(Color("#FEF3C7") if ready else Color("#FFFDF5"), rcol, 6, 2))
		_item_shards_list_box.add_child(row_card)

		var rm := MarginContainer.new()
		rm.mouse_filter = Control.MOUSE_FILTER_PASS
		for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
			rm.add_theme_constant_override(side, 4)
		row_card.add_child(rm)

		var hb := HBoxContainer.new()
		hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.clip_contents = true
		hb.mouse_filter = Control.MOUSE_FILTER_PASS
		hb.add_theme_constant_override("separation", 6)
		rm.add_child(hb)

		var icon_btn := Button.new()
		icon_btn.custom_minimum_size = Vector2(44, 44)
		icon_btn.flat = true
		var tex: Texture2D = _load_item_icon_texture(tpl)
		if tex != null:
			icon_btn.icon = tex
			icon_btn.expand_icon = true
			icon_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		icon_btn.pressed.connect(func() -> void: EventBus.open_item_detail_requested.emit({"item": tpl, "item_id": iid, "read_only": false}))
		hb.add_child(icon_btn)

		var info_vb := VBoxContainer.new()
		info_vb.mouse_filter = Control.MOUSE_FILTER_PASS
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.add_theme_constant_override("separation", 3)
		hb.add_child(info_vb)

		var title_lbl := Label.new()
		title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title_lbl.text = "[%s] %s (%d/%d เศษ)" % [rar, item_name, cnt, req]
		title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title_lbl.add_theme_font_size_override("font_size", 13)
		title_lbl.add_theme_color_override("font_color", Color("#D92D20") if ready else Color("#111111"))
		info_vb.add_child(title_lbl)

		var pbar := ProgressBar.new()
		pbar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pbar.custom_minimum_size = Vector2(0, 10)
		pbar.max_value = float(maxi(req, 1))
		pbar.value = float(mini(cnt, req))
		pbar.show_percentage = false
		pbar.add_theme_stylebox_override("background", _make_box(Color("#1F2937"), Color("#111111"), 3, 2))
		pbar.add_theme_stylebox_override("fill", _make_box(Color("#22C55E") if ready else Color("#F59E0B"), Color("#111111"), 3, 1))
		info_vb.add_child(pbar)

		var btn_craft := Button.new()
		btn_craft.custom_minimum_size = Vector2(90, 38)
		btn_craft.clip_text = true
		btn_craft.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		btn_craft.text = "หลอมเลย!" if ready else "ดูข้อมูล"
		UIStyle2499.apply_button(btn_craft, "gold" if ready else "blue", 12)
		if ready:
			btn_craft.pressed.connect(_on_craft_specific_item_shard_pressed.bind(iid))
		else:
			btn_craft.pressed.connect(func() -> void: EventBus.open_item_detail_requested.emit({"item": tpl, "item_id": iid, "read_only": false}))
		hb.add_child(btn_craft)


func _on_craft_specific_item_shard_pressed(item_id: String) -> void:
	var res: Dictionary = NetworkService.craft_item_from_item_shards(item_id)
	if bool(res.get("ok", false)):
		var crafted: Dictionary = res.get("item", {}) as Dictionary
		var rar: String = str(crafted.get("rarity", "C")).to_upper()
		var cname: String = str(crafted.get("name_th", crafted.get("name", item_id)))
		shards_feedback_label.text = "หลอมชิ้นเต็มสำเร็จ! ได้รับ [%s] %s (1 ดาว)" % [rar, cname]
		shards_feedback_label.add_theme_color_override("font_color", COLOR_OK)
		if kunio_avatar != null and kunio_avatar.has_method("play_raise_weapon"):
			kunio_avatar.call("play_raise_weapon")
		var vfx: Node = get_node_or_null("/root/VfxManager")
		if vfx != null and vfx.has_method("open_reveal_cutscene"):
			var is_rare_am: bool = (str(crafted.get("category", "")) == "amulet" and rar in ["S", "LEGEND", "MYTHIC"])
			vfx.call("open_reveal_cutscene", {
				"source": "item_shard_craft",
				"rarity": rar,
				"title": "[%s] %s" % [rar, cname],
				"detail": str(crafted.get("passive_desc_th", "หลอมจากเศษเฉพาะชิ้นสำเร็จ!")),
				"icon_path": str(crafted.get("icon_path", "")),
				"amulet_chain_item": crafted.duplicate(true) if is_rare_am else {},
			})
		refresh_all()
	else:
		var msg_c: String = str(res.get("message_th", "")).strip_edges()
		if msg_c.is_empty():
			msg_c = "เศษเฉพาะชิ้นยังไม่พอหลอม (%d/%d ชิ้น)" % [int(res.get("current", 0)), int(res.get("required", 10))]
		shards_feedback_label.text = msg_c
		shards_feedback_label.add_theme_color_override("font_color", COLOR_WARN)


func _ensure_shard_icons_row() -> void:
	var btn_map: Dictionary = {
		btn_forge_s: "res://assets/ui/shard_s.webp",
		btn_forge_legend: "res://assets/ui/shard_legend.webp",
		btn_forge_mythic: "res://assets/ui/shard_mythic.webp",
	}
	for b in btn_map.keys():
		var btn: Button = b as Button
		if btn != null and btn.icon == null:
			var p: String = str(btn_map[b])
			if ResourceLoader.exists(p):
				btn.icon = load(p) as Texture2D
				btn.expand_icon = true
				btn.add_theme_constant_override("icon_max_width", 18)


func _on_salvage_item_pressed(item_uid: String) -> void:
	var res: Dictionary = NetworkService.salvage_item(item_uid)
	if bool(res.get("ok", false)):
		var cash_gain: int = int(res.get("cash_gained", 0))
		var shard_r: String = str(res.get("shard_type", res.get("shard_rarity", "")))
		var shard_amt: int = int(res.get("shard_amount", 0))
		if cash_gain > 0:
			shards_feedback_label.text = "ย่อยสำเร็จ! ได้รับ +%d Cash" % cash_gain
		else:
			shards_feedback_label.text = "ย่อยสำเร็จ! ได้รับ +%d เศษ %s Shard" % [shard_amt, shard_r]
		shards_feedback_label.add_theme_color_override("font_color", COLOR_OK)
		_refresh_equipment_and_inventory()
	else:
		shards_feedback_label.text = str(res.get("message_th", "ไม่สามารถย่อยไอเทมชิ้นนี้ได้"))
		shards_feedback_label.add_theme_color_override("font_color", COLOR_WARN)


func _on_salvage_all_dupes_pressed() -> void:
	var res: Dictionary = NetworkService.salvage_all_duplicates()
	var count: int = int(res.get("salvaged_count", 0))
	if count <= 0:
		shards_feedback_label.text = "ไม่มีไอเทมซ้ำในคลังให้ย่อย"
		shards_feedback_label.add_theme_color_override("font_color", COLOR_MUTED)
		return
	var sg: Dictionary = res.get("total_shards", {})
	shards_feedback_label.text = "ย่อยซ้ำ %d ชิ้น! +%d Cash | +S:%d +L:%d +M:%d" % [
		count,
		int(res.get("total_cash", 0)),
		int(sg.get("S", 0)),
		int(sg.get("LEGEND", 0)),
		int(sg.get("MYTHIC", 0)),
	]
	shards_feedback_label.add_theme_color_override("font_color", COLOR_OK)
	_refresh_equipment_and_inventory()


func _on_forge_shard_pressed(target_rarity: String) -> void:
	var sel_idx: int = forge_slot_option.selected
	var slot_id: String = str(forge_slot_option.get_item_metadata(sel_idx)) if sel_idx >= 0 else "weapon"
	var res: Dictionary = NetworkService.craft_shard_item(target_rarity, slot_id)
	if bool(res.get("ok", false)):
		var crafted: Dictionary = res.get("item", {})
		var rar: String = str(crafted.get("rarity", target_rarity)).to_upper()
		var cname: String = str(crafted.get("name_th", crafted.get("name", "")))
		shards_feedback_label.text = "หลอมสำเร็จ! ได้รับ [%s] %s"% [rar, cname]
		shards_feedback_label.add_theme_color_override("font_color", COLOR_OK)
		if kunio_avatar != null and kunio_avatar.has_method("play_raise_weapon"):
			kunio_avatar.call("play_raise_weapon")
		var vfx: Node = get_node_or_null("/root/VfxManager")
		if vfx != null and vfx.has_method("open_reveal_cutscene"):
			var is_rare_am: bool = (str(crafted.get("category", "")) == "amulet" and rar in ["S", "LEGEND", "MYTHIC"])
			vfx.call("open_reveal_cutscene", {
				"source": "shard_craft",
				"rarity": rar,
				"title": "[%s] %s" % [rar, cname],
				"detail": str(crafted.get("passive_desc_th", "หลอมจากเศษ Shard 2499 สำเร็จ!")),
				"icon_path": str(crafted.get("icon_path", "")),
				"amulet_chain_item": crafted.duplicate(true) if is_rare_am else {},
			})
		_refresh_equipment_and_inventory()
	else:
		var msg_f: String = str(res.get("message_th", "")).strip_edges()
		if msg_f.is_empty():
			msg_f = "เศษเกรด [%s] หรือ Cash ยังไม่พอสำหรับหลอม" % target_rarity
		shards_feedback_label.text = msg_f
		shards_feedback_label.add_theme_color_override("font_color", COLOR_WARN)


# --- Patch B: Cash Sinks & Codex Panel ---

var _codex_panel: Control = null
var _patch_b_box: VBoxContainer = null
var _patch_b_feedback: Label = null


func _setup_patch_b_cash_sinks_and_codex() -> void:
	var codex_scene: PackedScene = load("res://scenes/avatar/codex_panel.tscn") as PackedScene
	if codex_scene != null:
		_codex_panel = codex_scene.instantiate() as Control
		add_child(_codex_panel)

	var parent_vbox: Node = equipment_card.get_parent()
	if parent_vbox == null:
		return

	# Card A (Status sub-tab): +1 Stat Training Card right below EvolutionCard
	_stat_train_card = PanelContainer.new()
	_stat_train_card.name = "StatTrainCard"
	UIStyle2499.apply_panel(_stat_train_card, "parchment")
	parent_vbox.add_child(_stat_train_card)
	if evolution_card != null:
		parent_vbox.move_child(_stat_train_card, evolution_card.get_index() + 1)

	var st_m := MarginContainer.new()
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		st_m.add_theme_constant_override(side, 12)
	_stat_train_card.add_child(st_m)

	var st_vb := VBoxContainer.new()
	st_vb.add_theme_constant_override("separation", 8)
	st_m.add_child(st_vb)

	var st_hdr := Label.new()
	st_hdr.text = "อัป Stat เอง 100% (เลือกปั้นสายตามใจชอบ!)"
	st_hdr.add_theme_font_size_override("font_size", 19)
	st_hdr.add_theme_color_override("font_color", COLOR_CRIMSON)
	st_vb.add_child(st_hdr)

	var sp_bar := PanelContainer.new()
	UIStyle2499.apply_panel(sp_bar, "wood")
	st_vb.add_child(sp_bar)

	var sp_row := HBoxContainer.new()
	sp_row.add_theme_constant_override("separation", 8)
	sp_bar.add_child(sp_row)

	_stat_points_lbl = Label.new()
	_stat_points_lbl.name = "StatPointsRemainingLabel"
	_stat_points_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stat_points_lbl.text = "แต้มอัปคงเหลือ: 0 แต้ม"
	_stat_points_lbl.add_theme_font_size_override("font_size", 18)
	_stat_points_lbl.add_theme_color_override("font_color", Color("#fde047"))
	sp_row.add_child(_stat_points_lbl)

	_btn_reset_stat_points = Button.new()
	_btn_reset_stat_points.name = "BtnResetStatPoints"
	_btn_reset_stat_points.text = "รีเซ็ตแต้ม (30 Gems)"
	_btn_reset_stat_points.custom_minimum_size = Vector2(168, 42)
	UIStyle2499.apply_button(_btn_reset_stat_points, "crimson", 14)
	_btn_reset_stat_points.pressed.connect(func() -> void:
		var res: Dictionary = NetworkService.reset_stat_points()
		if _stat_train_feedback != null:
			if bool(res.get("ok", false)):
				var used_free: bool = bool(res.get("used_free_token", false))
				if used_free:
					_stat_train_feedback.text = "รีเซ็ตแต้มฟรีสำเร็จ! คืน +%d แต้ม (ใช้สิทธิ์ฟรี)" % int(res.get("refunded_points", 0))
				else:
					_stat_train_feedback.text = "รีเซ็ตแต้มสำเร็จ! คืน +%d แต้ม (-%d Gems)" % [int(res.get("refunded_points", 0)), int(res.get("gems_spent", 30))]
				_stat_train_feedback.add_theme_color_override("font_color", COLOR_OK)
			else:
				var r: String = str(res.get("reason", "error"))
				_stat_train_feedback.text = "ยังไม่มีแต้มที่อัปไว้ให้รีเซ็ต" if r == "no_allocated_points" else "Gems ไม่พอรีเซ็ต (ต้องใช้ %d Gems)" % int(res.get("gem_cost", 30))
				_stat_train_feedback.add_theme_color_override("font_color", COLOR_WARN)
		_refresh_avatar_and_stats()
		_refresh_patch_b_cash_sinks()
	)
	sp_row.add_child(_btn_reset_stat_points)

	_stat_train_grid = GridContainer.new()
	_stat_train_grid.columns = 1
	_stat_train_grid.add_theme_constant_override("h_separation", 8)
	_stat_train_grid.add_theme_constant_override("v_separation", 8)
	st_vb.add_child(_stat_train_grid)

	_stat_train_feedback = Label.new()
	_stat_train_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stat_train_feedback.add_theme_font_size_override("font_size", 15)
	_stat_train_feedback.add_theme_color_override("font_color", COLOR_OK)
	st_vb.add_child(_stat_train_feedback)

	# Card B (Crew sub-tab): Turf Businesses, Corner Shop, Safe Deposit
	_cash_sinks_card = PanelContainer.new()
	_cash_sinks_card.name = "CashSinksCard"
	UIStyle2499.apply_panel(_cash_sinks_card, "parchment")
	parent_vbox.add_child(_cash_sinks_card)

	var margin := MarginContainer.new()
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		margin.add_theme_constant_override(side, 12)
	_cash_sinks_card.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	margin.add_child(vbox)

	var header := Label.new()
	header.text = "กิจการซอย • ร้านโชห่วย • ตู้เซฟกันล้วง"
	header.add_theme_font_size_override("font_size", 18)
	header.add_theme_color_override("font_color", COLOR_CRIMSON)
	vbox.add_child(header)

	_patch_b_box = VBoxContainer.new()
	_patch_b_box.add_theme_constant_override("separation", 6)
	vbox.add_child(_patch_b_box)

	_patch_b_feedback = Label.new()
	_patch_b_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_patch_b_feedback.add_theme_font_size_override("font_size", 15)
	_patch_b_feedback.add_theme_color_override("font_color", COLOR_OK)
	vbox.add_child(_patch_b_feedback)

	EventBus.cash_sinks_updated.connect(_refresh_patch_b_cash_sinks)
	_refresh_patch_b_cash_sinks()


func _setup_altar_and_market_card() -> void:
	var parent_vbox: Node = equipment_card.get_parent()
	if parent_vbox == null or _altar_market_card != null:
		return
	_altar_market_card = PanelContainer.new()
	_altar_market_card.name = "AltarMarketCard"
	UIStyle2499.apply_panel(_altar_market_card, "parchment")
	parent_vbox.add_child(_altar_market_card)

	var m := MarginContainer.new()
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		m.add_theme_constant_override(side, 12)
	_altar_market_card.add_child(m)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	m.add_child(vb)

	# Section 1: Teakwood Amulet Altar & 52-Item Encyclopedia
	var altar_panel := PanelContainer.new()
	UIStyle2499.apply_panel(altar_panel, "wood")
	vb.add_child(altar_panel)
	var am := MarginContainer.new()
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		am.add_theme_constant_override(side, 12)
	altar_panel.add_child(am)
	var avb := VBoxContainer.new()
	avb.add_theme_constant_override("separation", 8)
	am.add_child(avb)

	var a_hdr := Label.new()
	a_hdr.text = "หิ้งพระไม้สัก 2499 & สมุดรวมอาวุธ 52 ชิ้น"
	a_hdr.add_theme_font_size_override("font_size", 19)
	a_hdr.add_theme_color_override("font_color", Color("#fde047"))
	avb.add_child(a_hdr)

	_altar_summary_lbl = Label.new()
	_altar_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_altar_summary_lbl.add_theme_font_size_override("font_size", 15)
	_altar_summary_lbl.add_theme_color_override("font_color", COLOR_CREAM)
	avb.add_child(_altar_summary_lbl)

	var btn_codex_52 := Button.new()
	btn_codex_52.name = "BtnOpenCodexEncyclopedia52"
	btn_codex_52.text = "เปิดสมุดรวมอาวุธ & ไอเทมครบ 52 ชิ้น"
	btn_codex_52.custom_minimum_size = Vector2(0, 52)
	UIStyle2499.apply_button(btn_codex_52, "gold", 17)
	btn_codex_52.pressed.connect(func() -> void: EventBus.open_codex_encyclopedia_requested.emit("weapon"))
	avb.add_child(btn_codex_52)

	var a_btn_row := HBoxContainer.new()
	a_btn_row.add_theme_constant_override("separation", 8)
	avb.add_child(a_btn_row)

	var btn_altar := Button.new()
	btn_altar.name = "BtnOpenAltarPanel"
	btn_altar.text = "เปิดหิ้งพระไม้สัก"
	btn_altar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_altar.custom_minimum_size = Vector2(0, 48)
	UIStyle2499.apply_button(btn_altar, "crimson", 15)
	btn_altar.pressed.connect(func() -> void:
		if _codex_panel != null and _codex_panel.has_method("open_panel"):
			_codex_panel.call("open_panel", "altar")
	)
	a_btn_row.add_child(btn_altar)

	var btn_codex := Button.new()
	btn_codex.name = "BtnOpenCodexOverview"
	btn_codex.text = "สมุดสะสม Codex"
	btn_codex.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_codex.custom_minimum_size = Vector2(0, 48)
	UIStyle2499.apply_button(btn_codex, "dark_wood", 15)
	btn_codex.pressed.connect(func() -> void:
		if _codex_panel != null and _codex_panel.has_method("open_panel"):
			_codex_panel.call("open_panel", "overview")
	)
	a_btn_row.add_child(btn_codex)

	# Section 2: Closed-Loop Gems Black Market
	var market_panel := PanelContainer.new()
	UIStyle2499.apply_panel(market_panel, "wood")
	vb.add_child(market_panel)
	var mm := MarginContainer.new()
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		mm.add_theme_constant_override(side, 12)
	market_panel.add_child(mm)
	var mvb := VBoxContainer.new()
	mvb.add_theme_constant_override("separation", 8)
	mm.add_child(mvb)

	var m_hdr := Label.new()
	m_hdr.text = "ตลาดมืด 2499 (ซื้อขายอุปกรณ์ด้วย Gems)"
	m_hdr.add_theme_font_size_override("font_size", 19)
	m_hdr.add_theme_color_override("font_color", Color("#FACC15"))
	mvb.add_child(m_hdr)

	_market_summary_lbl = Label.new()
	_market_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_market_summary_lbl.add_theme_font_size_override("font_size", 15)
	_market_summary_lbl.add_theme_color_override("font_color", COLOR_CREAM)
	mvb.add_child(_market_summary_lbl)

	var btn_market := Button.new()
	btn_market.name = "BtnEnterBlackMarket"
	btn_market.text = "เข้าสู่ ตลาดมืด 2499 (ซื้อขายด้วย Gems)"
	btn_market.custom_minimum_size = Vector2(0, 52)
	UIStyle2499.apply_button(btn_market, "crimson", 17)
	btn_market.pressed.connect(func() -> void: EventBus.open_black_market_requested.emit())
	mvb.add_child(btn_market)

	_refresh_altar_market_card()


func _refresh_altar_market_card() -> void:
	if _altar_summary_lbl != null:
		var codex: Dictionary = SaveManager.get_codex_summary()
		var am_owned: int = (codex.get("amulets", []) as Array).size()
		var am_total: int = maxi(int(codex.get("amulets_total", 20)), 1)
		var altar_pct: float = float(codex.get("amulet_altar_bonus_pct", 0.0)) * 100.0
		var items_owned: int = (codex.get("items", []) as Array).size()
		var items_total: int = maxi(int(codex.get("items_total", 40)), 1)
		_altar_summary_lbl.text = "พระเครื่องบนหิ้ง: %d / %d องค์  |  โบนัส All-Stat ถาวร: +%.0f%%\nสมุดสะสมไอเทม: %d / %d ชิ้น (ยิ่งสะสมเยอะ พลังยิ่งพุ่ง)" % [
			am_owned, am_total, altar_pct, items_owned, items_total,
		]
	if _market_summary_lbl != null:
		var tier_num: int = int(SaveManager.state.get("tier", 1))
		var lv_num: int = int(SaveManager.state.get("level", 1))
		var gems_num: int = int(SaveManager.state.get("gems", 0))
		var unlocked: bool = tier_num >= 2 or lv_num >= 10
		var lock_txt: String = "ปลดล็อกพร้อมใช้งานแล้ว!" if unlocked else "ปลดล็อกที่ ขั้น 2 หรือ Lv.10 (ปัจจุบัน ขั้น %d / Lv.%d)" % [tier_num, lv_num]
		_market_summary_lbl.text = "สถานะ: %s\nเพชรในตัว: %d Gems • ซื้อขายไอเทมไม่ผูกมัดด้วย Gems ภายในเกมเท่านั้น (ภาษีตลาด 10%%)" % [lock_txt, gems_num]


func _refresh_patch_b_cash_sinks() -> void:
	# 1. Manual 100% Stat Points Allocation + Cash Training (Status sub-tab)
	var avail_sp: int = SaveManager.get_stat_points()
	var total_alloc_sp: int = SaveManager.get_total_allocated_stat_points()
	var reset_gems: int = ConfigManager.get_stat_points_reset_gems()
	var free_resets: int = SaveManager.get_free_stat_reset_tokens()
	var cur_gems: int = int(SaveManager.state.get("gems", 0))
	if _stat_points_lbl != null:
		_stat_points_lbl.text = "แต้มอัปคงเหลือ: %d แต้ม" % avail_sp
	if _btn_reset_stat_points != null:
		if free_resets > 0:
			_btn_reset_stat_points.text = "รีเซ็ตฟรี! (%d ครั้ง)" % free_resets
			_btn_reset_stat_points.disabled = total_alloc_sp <= 0
			UIStyle2499.apply_button(_btn_reset_stat_points, "green" if total_alloc_sp > 0 else "dark_wood", 14)
		else:
			_btn_reset_stat_points.text = "รีเซ็ต (%d Gems)" % reset_gems
			_btn_reset_stat_points.disabled = total_alloc_sp <= 0 or cur_gems < reset_gems
			UIStyle2499.apply_button(_btn_reset_stat_points, "crimson", 14)

	if _stat_train_grid != null:
		for ch in _stat_train_grid.get_children():
			ch.queue_free()
		var stat_roles: Dictionary = {
			"PWR": "สายหมัดหนัก",
			"DEF": "สายถึก/สะท้อน",
			"DEX": "สายแม่น/เจาะเกราะ",
			"AGI": "สายตีไว/พริ้ว",
			"LCK": "สายคริ/รวย/ดวง",
			"AURA": "สายสกิล/คุมแก๊ง",
		}
		var cur_cash: int = int(SaveManager.state.get("cash", 0))
		var max_base: int = ConfigManager.get_stat_base_max()
		for skey in STAT_KEYS:
			var base_v: int = SaveManager.get_base_stat(skey)
			var bonus_v: int = SaveManager.get_bonus_stat(skey)
			var sval: int = int(SaveManager.computed_stats.get(skey, base_v + bonus_v))
			var is_maxed: bool = base_v >= max_base
			var next_sp_cost: int = SaveManager.get_next_stat_point_cost(skey)
			var step5_info: Dictionary = SaveManager.get_stat_allocation_cost(skey, 5)
			var step5_n: int = int(step5_info.get("steps", 0))
			var step5_cost: int = int(step5_info.get("total_cost", 999999))
			var cost: int = SaveManager.get_stat_training_cost(skey)

			var row_card := PanelContainer.new()
			row_card.mouse_filter = Control.MOUSE_FILTER_PASS
			row_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var can_afford_1: bool = (not is_maxed) and avail_sp >= next_sp_cost
			row_card.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM, COLOR_GOLD if can_afford_1 else COLOR_MUTED, 8, 2 if can_afford_1 else 1))
			_stat_train_grid.add_child(row_card)

			var hb := HBoxContainer.new()
			hb.mouse_filter = Control.MOUSE_FILTER_PASS
			hb.add_theme_constant_override("separation", 6)
			row_card.add_child(hb)

			var info_vb := VBoxContainer.new()
			info_vb.mouse_filter = Control.MOUSE_FILTER_PASS
			info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info_vb.add_theme_constant_override("separation", 2)
			hb.add_child(info_vb)

			var ro_stat_str: String = ("%s %d +%d" % [skey, base_v, bonus_v]) if bonus_v > 0 else ("%s %d" % [skey, base_v])
			var title_lbl := Label.new()
			title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			title_lbl.text = "%s (%s)" % [ro_stat_str, str(stat_roles.get(skey, ""))]
			title_lbl.add_theme_font_size_override("font_size", 15)
			title_lbl.add_theme_color_override("font_color", COLOR_CRIMSON)
			info_vb.add_child(title_lbl)

			var eff_lbl := Label.new()
			eff_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			eff_lbl.text = SaveManager.get_stat_effect_summary(skey)
			eff_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			eff_lbl.add_theme_font_size_override("font_size", 12)
			eff_lbl.add_theme_color_override("font_color", COLOR_DARK)
			info_vb.add_child(eff_lbl)

			# Manual [+1 (ใช้ X)] RO Escalating Stat Point button — cleanly disabled at MAX 99
			var btn_p1 := Button.new()
			btn_p1.name = "BtnAlloc1_%s" % skey
			btn_p1.custom_minimum_size = Vector2(78, 46)
			if is_maxed:
				btn_p1.text = "MAX %d" % max_base
				btn_p1.disabled = true
				UIStyle2499.apply_button(btn_p1, "dark_wood", 12)
			else:
				btn_p1.text = "+1 (ใช้ %d)" % next_sp_cost
				btn_p1.disabled = avail_sp < next_sp_cost
				UIStyle2499.apply_button(btn_p1, "gold" if can_afford_1 else "dark_wood", 12)
			btn_p1.pressed.connect(func() -> void:
				var res: Dictionary = NetworkService.allocate_stat_points(skey, 1)
				if _stat_train_feedback != null:
					if bool(res.get("ok", false)):
						_stat_train_feedback.text = "อัป %s +1 (ใช้ %d แต้ม • Base %d/%d • เหลือ %d)" % [
							skey, int(res.get("spent", next_sp_cost)), int(res.get("base_value", base_v + 1)), max_base, int(res.get("remaining_points", 0))
						]
						_stat_train_feedback.add_theme_color_override("font_color", COLOR_OK)
					elif str(res.get("reason", "")) == "stat_maxed":
						_stat_train_feedback.text = "%s ถึงขีดสุด MAX %d แล้ว!" % [skey, max_base]
						_stat_train_feedback.add_theme_color_override("font_color", COLOR_GOLD)
					else:
						_stat_train_feedback.text = "แต้มอัปไม่พอ! (ต้องใช้ %d แต้ม)" % int(res.get("required", next_sp_cost))
						_stat_train_feedback.add_theme_color_override("font_color", COLOR_WARN)
				_refresh_avatar_and_stats()
				_refresh_patch_b_cash_sinks()
			)
			hb.add_child(btn_p1)

			# Manual [+5] Stat Point button when not maxed and affordable
			if (not is_maxed) and step5_n >= 2 and avail_sp >= step5_cost:
				var btn_p5 := Button.new()
				btn_p5.name = "BtnAlloc5_%s" % skey
				btn_p5.text = "+%d\n(ใช้ %d)" % [step5_n, step5_cost]
				btn_p5.custom_minimum_size = Vector2(64, 46)
				UIStyle2499.apply_button(btn_p5, "crimson", 11)
				btn_p5.pressed.connect(func() -> void:
					var res: Dictionary = NetworkService.allocate_stat_points(skey, step5_n)
					if _stat_train_feedback != null and bool(res.get("ok", false)):
						_stat_train_feedback.text = "อัป %s +%d รวด (ใช้ %d แต้ม • Base %d/%d • เหลือ %d)" % [
							skey, int(res.get("steps_added", step5_n)), int(res.get("spent", step5_cost)), int(res.get("base_value", base_v + step5_n)), max_base, int(res.get("remaining_points", 0))
						]
						_stat_train_feedback.add_theme_color_override("font_color", COLOR_OK)
					_refresh_avatar_and_stats()
					_refresh_patch_b_cash_sinks()
				)
				hb.add_child(btn_p5)

			# Cash training button preserved alongside Stat Points (also respects MAX 99)
			var btn_cash := Button.new()
			btn_cash.name = "BtnTrainCash_%s" % skey
			btn_cash.text = "MAX" if is_maxed else ("ฝึก\n%s$" % UIStyle2499.format_cash_compact(cost))
			btn_cash.custom_minimum_size = Vector2(68, 46)
			btn_cash.disabled = is_maxed or cur_cash < cost
			UIStyle2499.apply_button(btn_cash, "dark_wood", 12)
			btn_cash.pressed.connect(func() -> void:
				var res: Dictionary = NetworkService.train_stat(skey)
				if _stat_train_feedback != null:
					if bool(res.get("ok", false)):
						_stat_train_feedback.text = "ฝึก %s +1! (รวม %d • Base %d/%d) -%s Cash" % [skey, int(res.get("total_value", sval + 1)), int(res.get("stat_level", base_v + 1)), max_base, UIStyle2499.format_cash_compact(int(res.get("cost_paid", 0)))]
						_stat_train_feedback.add_theme_color_override("font_color", COLOR_OK)
					else:
						_stat_train_feedback.text = "Cash ไม่พอฝึก %s (ต้องใช้ %s$)" % [skey, UIStyle2499.format_cash_compact(int(res.get("cost", cost)))]
						_stat_train_feedback.add_theme_color_override("font_color", COLOR_WARN)
				_refresh_avatar_and_stats()
				_refresh_patch_b_cash_sinks()
			)
			hb.add_child(btn_cash)

	if _patch_b_box == null:
		return
	for ch in _patch_b_box.get_children():
		ch.queue_free()

	# 2. Corner shop buffs (4 buffs)
	var s_lbl := Label.new()
	s_lbl.text = "ร้านโชห่วยปากซอย (ซื้อบัฟด้วย Cash)"
	s_lbl.add_theme_font_size_override("font_size", 13)
	s_lbl.add_theme_color_override("font_color", COLOR_GOLD)
	_patch_b_box.add_child(s_lbl)

	var s_grid := GridContainer.new()
	s_grid.columns = 2
	s_grid.add_theme_constant_override("h_separation", 6)
	s_grid.add_theme_constant_override("v_separation", 6)
	_patch_b_box.add_child(s_grid)
	for bcfg in ConfigManager.get_corner_shop_buffs():
		var bid: String = str(bcfg.get("id", ""))
		var bname: String = str(bcfg.get("name", bid))
		var bcost: int = int(bcfg.get("cash_cost", 0))
		var rem: int = int(ceil(SaveManager.get_corner_shop_buff_remaining(bid)))
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 44)
		btn.text = "%s (%d$)%s" % [bname, bcost, (" • %ds" % rem) if rem > 0 else ""]
		_style_button(btn, Color("#0f766e") if rem > 0 else COLOR_GOLD, COLOR_CRIMSON, COLOR_CREAM)
		btn.pressed.connect(func() -> void:
			var res: Dictionary = SaveManager.buy_corner_shop_buff(bid)
			if bool(res.get("ok", false)):
				_patch_b_feedback.text = "ซื้อ %s สำเร็จ! (-%d Cash)" % [bname, bcost]
			else:
				_patch_b_feedback.text = "Cash ไม่พอซื้อ %s (%d$)" % [bname, bcost]
			_refresh_patch_b_cash_sinks()
		)
		s_grid.add_child(btn)

	# 3. Safe Deposit (5% fee)
	var fee_pct: int = int(round(ConfigManager.get_safe_deposit_fee_pct() * 100.0))
	var safe_lbl := Label.new()
	safe_lbl.text = "ตู้เซฟกันล้วง (ค่าธรรมเนียม %d%%): เก็บอยู่ %d Cash"% [fee_pct, SaveManager.get_safe_cash()]
	safe_lbl.add_theme_font_size_override("font_size", 13)
	safe_lbl.add_theme_color_override("font_color", COLOR_GOLD)
	_patch_b_box.add_child(safe_lbl)

	var safe_row := HBoxContainer.new()
	safe_row.add_theme_constant_override("separation", 6)
	_patch_b_box.add_child(safe_row)
	var btn_dep := Button.new()
	btn_dep.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_dep.custom_minimum_size = Vector2(0, 44)
	btn_dep.text = "ฝาก 1,000$ (หัก %d%%)" % fee_pct
	_style_button(btn_dep, COLOR_CRIMSON, COLOR_GOLD, COLOR_CREAM)
	btn_dep.pressed.connect(func() -> void:
		var res: Dictionary = SaveManager.deposit_to_safe(1000)
		_patch_b_feedback.text = ("ฝากสำเร็จ +%d$ (ค่าธรรมเนียม %d$)" % [int(res.get("net_deposited", 0)), int(res.get("fee", 0))]) if bool(res.get("ok", false)) else "Cash ไม่พอฝาก 1,000$"
		_refresh_patch_b_cash_sinks()
	)
	safe_row.add_child(btn_dep)
	var btn_wd := Button.new()
	btn_wd.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_wd.custom_minimum_size = Vector2(0, 44)
	btn_wd.text = "ถอน 1,000$"
	_style_button(btn_wd, COLOR_DARK, COLOR_GOLD, COLOR_CREAM)
	btn_wd.pressed.connect(func() -> void:
		var res: Dictionary = SaveManager.withdraw_from_safe(1000)
		_patch_b_feedback.text = "ถอนจากตู้เซฟ 1,000$ เรียบร้อย" if bool(res.get("ok", false)) else "เงินในตู้เซฟไม่พอ"
		_refresh_patch_b_cash_sinks()
	)
	safe_row.add_child(btn_wd)

	# 4. Turf Businesses (5 businesses)
	var biz_hdr := HBoxContainer.new()
	_patch_b_box.add_child(biz_hdr)
	var biz_lbl := Label.new()
	biz_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	biz_lbl.text = "กิจการในซอย (5 กิจการ)"
	biz_lbl.add_theme_font_size_override("font_size", 13)
	biz_lbl.add_theme_color_override("font_color", COLOR_GOLD)
	biz_hdr.add_child(biz_lbl)
	var btn_collect_biz := Button.new()
	btn_collect_biz.text = "เก็บรายได้"
	btn_collect_biz.custom_minimum_size = Vector2(96, 40)
	_style_button(btn_collect_biz, COLOR_OK, COLOR_GOLD, COLOR_CREAM)
	btn_collect_biz.pressed.connect(func() -> void:
		var res: Dictionary = SaveManager.collect_turf_businesses(60.0)
		_patch_b_feedback.text = "เก็บรายได้กิจการ +%d Cash" % int(res.get("total_cash", 0))
		_refresh_patch_b_cash_sinks()
	)
	biz_hdr.add_child(btn_collect_biz)

	for biz in ConfigManager.get_turf_businesses():
		var bid: String = str(biz.get("id", ""))
		var bstate: Dictionary = SaveManager.get_turf_business_state(bid)
		var lv: int = int(bstate.get("level", 0))
		var damaged: bool = bool(bstate.get("damaged", false))
		var up_cost: int = SaveManager.get_turf_business_upgrade_cost(bid)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		_patch_b_box.add_child(row)

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", COLOR_WARN if damaged else COLOR_DARK)
		lbl.text = "%s Lv.%d (%d$/นาที)%s" % [str(biz.get("name", bid)), lv, int(biz.get("cash_per_min", 0)) * maxi(lv, 1), " [โดนป่วน!]" if damaged else ""]
		row.add_child(lbl)

		if damaged:
			var btn_rep := Button.new()
			btn_rep.text = "ซ่อม (%d$)" % SaveManager.get_turf_business_repair_cost(bid)
			btn_rep.custom_minimum_size = Vector2(0, 38)
			_style_button(btn_rep, COLOR_WARN, COLOR_GOLD, COLOR_CREAM)
			btn_rep.pressed.connect(func() -> void:
				var res: Dictionary = SaveManager.repair_turf_business(bid)
				_patch_b_feedback.text = "ซ่อมร้านเรียบร้อย!" if bool(res.get("ok", false)) else "Cash ไม่พอซ่อมร้าน"
				_refresh_patch_b_cash_sinks()
			)
			row.add_child(btn_rep)

		var btn_up := Button.new()
		btn_up.text = "อัป (%d$)" % up_cost
		btn_up.custom_minimum_size = Vector2(88, 38)
		_style_button(btn_up, COLOR_CRIMSON, COLOR_GOLD, COLOR_CREAM)
		btn_up.pressed.connect(func() -> void:
			var res: Dictionary = SaveManager.upgrade_turf_business(bid)
			if bool(res.get("ok", false)):
				_patch_b_feedback.text = "อัป %s เป็น Lv.%d!" % [str(biz.get("name", bid)), int(res.get("new_level", 0))]
			else:
				_patch_b_feedback.text = "Cash ไม่พออัป (%d$)" % up_cost
			_refresh_patch_b_cash_sinks()
		)
		row.add_child(btn_up)


# --- Patch F / Patch J: 3+2 Squad Drawer (3 Active NPC Crew from 5 + 2 Bidding Hired Soi Mercenaries) ---

const CREW_KUNIO_AVATAR_SCENE: PackedScene = preload("res://scenes/avatar/kunio_avatar.tscn")

var _crew_drawer_card: PanelContainer = null
var _crew_hdr_lbl: Label = null
var _squad_formation_strip: HBoxContainer = null
var _crew_sub_mode: String = "npc" # "npc" | "mercenary"
var _btn_crew_sub_npc: Button = null
var _btn_crew_sub_merc: Button = null
var _crew_list_box: VBoxContainer = null
var _mercenary_list_box: VBoxContainer = null
var _crew_feedback_lbl: Label = null
var _crew_drawer_expanded: bool = true
var _btn_toggle_crew: Button = null


func _setup_patch_f_gang_crew_drawer() -> void:
	var parent_vbox: Node = avatar_card.get_parent()
	if parent_vbox == null:
		return

	_crew_drawer_card = PanelContainer.new()
	_crew_drawer_card.name = "GangCrewCard"
	UIStyle2499.apply_panel(_crew_drawer_card, "parchment")
	parent_vbox.add_child(_crew_drawer_card)
	parent_vbox.move_child(_crew_drawer_card, avatar_card.get_index() + 1)

	var margin := MarginContainer.new()
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		margin.add_theme_constant_override(side, 10)
	_crew_drawer_card.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	margin.add_child(vbox)

	var hdr_row := HBoxContainer.new()
	hdr_row.add_theme_constant_override("separation", 6)
	vbox.add_child(hdr_row)

	_crew_hdr_lbl = Label.new()
	_crew_hdr_lbl.name = "CrewSquadHeader"
	_crew_hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_crew_hdr_lbl.text = "จัดทัพซอย 3+2 (NPC 0/3 • เช่ามือปืน 0/2)"
	_crew_hdr_lbl.add_theme_font_size_override("font_size", 16)
	_crew_hdr_lbl.add_theme_color_override("font_color", COLOR_CRIMSON)
	hdr_row.add_child(_crew_hdr_lbl)

	_btn_toggle_crew = Button.new()
	_btn_toggle_crew.text = "ย่อ"
	_btn_toggle_crew.custom_minimum_size = Vector2(54, 26)
	_btn_toggle_crew.add_theme_font_size_override("font_size", 11)
	_style_button(_btn_toggle_crew, COLOR_DARK, COLOR_GOLD, COLOR_CREAM)
	_btn_toggle_crew.pressed.connect(func() -> void:
		_crew_drawer_expanded = not _crew_drawer_expanded
		_sync_crew_subtab_visibility()
		_btn_toggle_crew.text = "ย่อ" if _crew_drawer_expanded else "เปิด"
	)
	hdr_row.add_child(_btn_toggle_crew)

	# Patch M.1: Compact 5-Slot Active Formation Strip:
	# [NPC 1] [NPC 2] [NPC 3] | [มือปืนบิด 1 (+เช่า)] [มือปืนบิด 2 (+เช่า)]
	var strip_panel := PanelContainer.new()
	strip_panel.name = "SquadFormationStripPanel"
	strip_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	strip_panel.add_theme_stylebox_override("panel", UIStyle2499.make_arcade_box(Color("#1C1917"), Color("#F59E0B"), 6, 2, 2, 2, 2, 5.0, 5.0, 5.0, 5.0, Vector2(1, 1), Color("#111111")))
	vbox.add_child(strip_panel)

	_squad_formation_strip = HBoxContainer.new()
	_squad_formation_strip.name = "SquadFormationStrip"
	_squad_formation_strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_squad_formation_strip.add_theme_constant_override("separation", 4)
	strip_panel.add_child(_squad_formation_strip)

	# Patch J: Sub-tab bar switching between 3/5 NPC Crew and 2-Slot Bidding Soi Mercenaries
	var sub_row := HBoxContainer.new()
	sub_row.name = "CrewSubTabRow"
	sub_row.add_theme_constant_override("separation", 6)
	vbox.add_child(sub_row)

	_btn_crew_sub_npc = Button.new()
	_btn_crew_sub_npc.name = "BtnCrewSubNpc"
	_btn_crew_sub_npc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_crew_sub_npc.custom_minimum_size = Vector2(0, 36)
	_btn_crew_sub_npc.text = "ลูกน้องแก๊ง (ลงสนาม 0/3)"
	_btn_crew_sub_npc.pressed.connect(func() -> void:
		select_crew_sub_mode("npc")
	)
	sub_row.add_child(_btn_crew_sub_npc)

	_btn_crew_sub_merc = Button.new()
	_btn_crew_sub_merc.name = "BtnCrewSubMerc"
	_btn_crew_sub_merc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_crew_sub_merc.custom_minimum_size = Vector2(0, 36)
	_btn_crew_sub_merc.text = "เช่าคนเก่งในซอย (Bidding 0/2)"
	_btn_crew_sub_merc.pressed.connect(func() -> void:
		select_crew_sub_mode("mercenary")
	)
	sub_row.add_child(_btn_crew_sub_merc)

	_crew_list_box = VBoxContainer.new()
	_crew_list_box.name = "NpcCrewListBox"
	_crew_list_box.add_theme_constant_override("separation", 5)
	vbox.add_child(_crew_list_box)

	_mercenary_list_box = VBoxContainer.new()
	_mercenary_list_box.name = "MercenaryBiddingListBox"
	_mercenary_list_box.add_theme_constant_override("separation", 6)
	_mercenary_list_box.visible = false
	vbox.add_child(_mercenary_list_box)

	_crew_feedback_lbl = Label.new()
	_crew_feedback_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_crew_feedback_lbl.add_theme_font_size_override("font_size", 11)
	_crew_feedback_lbl.add_theme_color_override("font_color", COLOR_OK)
	vbox.add_child(_crew_feedback_lbl)

	EventBus.gang_crew_changed.connect(func(_c: Dictionary) -> void: _refresh_gang_crew_drawer())
	EventBus.mercenaries_changed.connect(func(_m: Array) -> void: _refresh_gang_crew_drawer())
	EventBus.currency_changed.connect(func(_c: int, _g: int) -> void: _refresh_gang_crew_drawer())
	_refresh_gang_crew_drawer()


func select_crew_sub_mode(mode: String) -> void:
	_crew_sub_mode = "mercenary" if mode == "mercenary" else "npc"
	_sync_crew_subtab_visibility()
	_refresh_gang_crew_drawer()


func _sync_crew_subtab_visibility() -> void:
	if _crew_list_box != null:
		_crew_list_box.visible = _crew_drawer_expanded and (_crew_sub_mode == "npc")
	if _mercenary_list_box != null:
		_mercenary_list_box.visible = _crew_drawer_expanded and (_crew_sub_mode == "mercenary")
	if _btn_crew_sub_npc != null:
		UIStyle2499.apply_button(_btn_crew_sub_npc, "crimson" if _crew_sub_mode == "npc" else "dark_wood", 12)
	if _btn_crew_sub_merc != null:
		UIStyle2499.apply_button(_btn_crew_sub_merc, "gold" if _crew_sub_mode == "mercenary" else "dark_wood", 12)


func _refresh_squad_formation_strip(deployed_npcs: Array[Dictionary], hired_mercs: Array[Dictionary]) -> void:
	if _squad_formation_strip == null:
		return
	for ch in _squad_formation_strip.get_children():
		_squad_formation_strip.remove_child(ch)
		ch.queue_free()

	# 3 NPC Crew Slots
	for i in range(3):
		var slot_btn := Button.new()
		slot_btn.name = "FormationNpcSlot_%d" % (i + 1)
		slot_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot_btn.custom_minimum_size = Vector2(0, 48)
		slot_btn.clip_text = true
		if i < deployed_npcs.size():
			var info: Dictionary = deployed_npcs[i]
			var short_t: String = str(info.get("short_tag", "NPC %d" % (i + 1)))
			var lv: int = int(info.get("level", 1))
			slot_btn.text = "%s\nLv.%d" % [short_t, lv]
			UIStyle2499.apply_button(slot_btn, "green", 10)
		else:
			slot_btn.text = "NPC %d\n(+ใส่)" % (i + 1)
			UIStyle2499.apply_button(slot_btn, "dark_wood", 10)
		slot_btn.pressed.connect(func() -> void:
			select_crew_sub_mode("npc")
		)
		_squad_formation_strip.add_child(slot_btn)

	# Visual vertical divider between 3 NPC slots & 2 Bidding Mercenary slots
	var div := Panel.new()
	div.name = "SquadFormationDivider"
	div.custom_minimum_size = Vector2(3, 44)
	div.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var div_st := StyleBoxFlat.new()
	div_st.bg_color = Color("#FACC15")
	div_st.set_corner_radius_all(2)
	div.add_theme_stylebox_override("panel", div_st)
	_squad_formation_strip.add_child(div)

	# 2 Golden Bidding Mercenary Slots (tapping jumps straight to เช่าคนเก่งในซอย!)
	for j in range(2):
		var merc_btn := Button.new()
		merc_btn.name = "FormationMercSlot_%d" % (j + 1)
		merc_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		merc_btn.size_flags_stretch_ratio = 1.18
		merc_btn.custom_minimum_size = Vector2(0, 48)
		merc_btn.clip_text = true
		if j < hired_mercs.size():
			var m: Dictionary = hired_mercs[j]
			var mname: String = str(m.get("name", "มือปืน"))
			var short_m: String = mname.split(" ")[0] if mname.contains(" ") else mname
			merc_btn.text = "[รับจ้าง]\n%s" % short_m
			UIStyle2499.apply_button(merc_btn, "gold", 10)
		else:
			merc_btn.text = "มือปืนบิด %d\n(+เช่า)" % (j + 1)
			merc_btn.add_theme_stylebox_override("normal", UIStyle2499.make_arcade_box(Color("#451A03"), Color("#FACC15"), 6, 2, 2, 2, 3, 4.0, 4.0, 4.0, 4.0, Vector2(1, 2), Color("#111111")))
			merc_btn.add_theme_stylebox_override("hover", UIStyle2499.make_arcade_box(Color("#78350F"), Color("#FDE047"), 6, 2, 2, 2, 3, 4.0, 4.0, 4.0, 4.0, Vector2(1, 2), Color("#111111")))
			merc_btn.add_theme_stylebox_override("pressed", UIStyle2499.make_arcade_box(Color("#92400E"), Color("#FEF08A"), 6, 2, 2, 2, 2, 4.0, 4.0, 4.0, 4.0, Vector2(1, 1), Color("#111111")))
			merc_btn.add_theme_font_size_override("font_size", 10)
			merc_btn.add_theme_color_override("font_color", Color("#FDE047"))
			merc_btn.add_theme_color_override("font_outline_color", Color("#111111"))
			merc_btn.add_theme_constant_override("outline_size", 2)
		merc_btn.pressed.connect(func() -> void:
			select_crew_sub_mode("mercenary")
		)
		_squad_formation_strip.add_child(merc_btn)


func _refresh_gang_crew_drawer() -> void:
	if _crew_list_box == null:
		return
	for ch in _crew_list_box.get_children():
		_crew_list_box.remove_child(ch)
		ch.queue_free()

	var dep_ids: Array[String] = SaveManager.get_deployed_crew_ids()
	var dep_members: Array[Dictionary] = SaveManager.get_deployed_crew_members()
	var hired_mercs: Array[Dictionary] = NetworkService.get_hired_mercenaries()
	_refresh_squad_formation_strip(dep_members, hired_mercs)
	if _crew_hdr_lbl != null:
		_crew_hdr_lbl.text = "จัดทัพซอย 3+2 (ช่องลงสนาม %d/3 • เช่ามือปืน %d/2)" % [dep_ids.size(), hired_mercs.size()]
	if _btn_crew_sub_npc != null:
		_btn_crew_sub_npc.text = "ลูกน้องแก๊ง (%d/3)" % dep_ids.size()
	if _btn_crew_sub_merc != null:
		_btn_crew_sub_merc.text = "เช่าคนเก่งในซอย (%d/2)" % hired_mercs.size()
	_sync_crew_subtab_visibility()

	var crew_unlocked: bool = SaveManager.is_feature_unlocked("gang_crew")
	var crew_parent: Node = _crew_list_box.get_parent()
	if crew_parent != null:
		var lock_card: PanelContainer = crew_parent.get_node_or_null("CrewLockBanner") as PanelContainer
		if lock_card == null:
			lock_card = PanelContainer.new()
			lock_card.name = "CrewLockBanner"
			UIStyle2499.apply_panel(lock_card, "wood")
			var lock_lbl := Label.new()
			lock_lbl.name = "CrewLockLabel"
			lock_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lock_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lock_lbl.add_theme_font_size_override("font_size", 15)
			lock_lbl.add_theme_color_override("font_color", Color("#fde047"))
			lock_card.add_child(lock_lbl)
			crew_parent.add_child(lock_card)
			crew_parent.move_child(lock_card, _crew_list_box.get_index())
		lock_card.visible = not crew_unlocked
		var ll: Label = lock_card.get_node_or_null("CrewLockLabel") as Label
		if ll != null:
			ll.text = "[ล็อก] มินิแก๊งลูกน้อง 3+2 — %s\n(เก็บ EXP ในซอยให้ถึง Lv.3 เพื่อปลดล็อกลูกน้องและเช่ามือปืนช่วยสู้!)" % SaveManager.get_feature_unlock_requirement_text("gang_crew")

	var cur_cash: int = int(SaveManager.state.get("cash", 0))
	if crew_unlocked:
		var respec_prev: Dictionary = SaveManager.get_crew_respec_preview()
		var refund_cash: int = int(respec_prev.get("refund_cash", 0))
		var respec_gems: int = int(respec_prev.get("gem_cost", 20))
		var can_respec: bool = bool(respec_prev.get("can_respec", false))
		var respec_row := HBoxContainer.new()
		respec_row.name = "CrewRespecRow"
		respec_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		respec_row.add_theme_constant_override("separation", 6)
		var respec_info := Label.new()
		respec_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		respec_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		respec_info.add_theme_font_size_override("font_size", 11)
		respec_info.add_theme_color_override("font_color", Color("#78350F"))
		respec_info.text = ("รีเซ็ตลูกน้องทุกคน คืน Cash 80%% (+%s$)" % UIStyle2499.format_cash_compact(refund_cash)) if refund_cash > 0 else "ทดลองจัดทัพ 3 ธาตุได้ตลอด (คืนเงิน 80%)"
		respec_row.add_child(respec_info)

		var btn_respec := Button.new()
		btn_respec.name = "BtnRespecCrew"
		btn_respec.custom_minimum_size = Vector2(186, 36)
		btn_respec.text = "คืนเงินลูกน้อง 80%% (%d Gems)" % respec_gems
		btn_respec.disabled = not can_respec
		UIStyle2499.apply_button(btn_respec, "crimson" if can_respec else "dark_wood", 11)
		btn_respec.pressed.connect(func() -> void:
			var rres: Dictionary = NetworkService.respec_all_gang_crew()
			if bool(rres.get("ok", false)):
				_crew_feedback_lbl.add_theme_color_override("font_color", COLOR_OK)
				_crew_feedback_lbl.text = "คืนเงินลูกน้อง 80%% สำเร็จ! รับคืน +%s Cash (-%d Gems)" % [
					UIStyle2499.format_cash_compact(int(rres.get("refund_cash", 0))),
					int(rres.get("gems_spent", respec_gems)),
				]
			else:
				_crew_feedback_lbl.add_theme_color_override("font_color", COLOR_WARN)
				_crew_feedback_lbl.text = str(rres.get("message_th", "ไม่สามารถคืนเงินลูกน้องได้"))
			_refresh_gang_crew_drawer()
		)
		respec_row.add_child(btn_respec)
		_crew_list_box.add_child(respec_row)

	for info in SaveManager.get_all_crew_summary():
		var cid: String = str(info.get("id", ""))
		var cname: String = str(info.get("name", cid))
		var skill_name: String = str(info.get("skill_name", ""))
		var el_id: String = str(info.get("element", ""))
		var el_tag: String = str(info.get("element_tag", ""))
		var lv: int = int(info.get("level", 0))
		var is_deployed: bool = bool(info.get("deployed", false))
		var mult: int = int(info.get("milestone_mult", 1))
		var next_m: int = int(info.get("next_milestone", 10))
		var is_bt: bool = bool(info.get("is_next_breakthrough", false))
		var cost: int = int(info.get("upgrade_cost", 1500))
		var cost_fmt: String = UIStyle2499.format_cash_compact(cost)
		var tint_col: Color = Color(str(info.get("tint", "#f59e0b")))

		var row_card := PanelContainer.new()
		row_card.name = "CrewCard_%s" % cid
		row_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_card.clip_contents = true
		var card_bg: Color = Color("#F0FDF4") if is_deployed else (Color("#FFFBEB") if is_bt else Color("#FFFDF5"))
		var border_col: Color = Color("#16A34A") if is_deployed else (Color("#F59E0B") if is_bt else (tint_col if lv > 0 else Color("#374151")))
		row_card.add_theme_stylebox_override("panel", UIStyle2499.make_arcade_box(card_bg, border_col, 6, 3, 2, 3, 3, 6.0, 6.0, 6.0, 6.0, Vector2(2, 2), Color("#111111")))
		_crew_list_box.add_child(row_card)

		var hbox := HBoxContainer.new()
		hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hbox.clip_contents = true
		hbox.add_theme_constant_override("separation", 7)
		row_card.add_child(hbox)

		# Left: Bright 1956 Kunio-style Character Portrait inside retro arcade frame + prop badge & Lv.X pill
		var portrait_frame := PanelContainer.new()
		portrait_frame.name = "CrewPortraitFrame_%s" % cid
		portrait_frame.custom_minimum_size = Vector2(64, 64)
		portrait_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		portrait_frame.clip_contents = true
		var frame_bg: Color = Color("#FFFBEB") if lv > 0 else Color("#FEF3C7")
		var frame_border: Color = tint_col if lv > 0 else Color("#B45309")
		portrait_frame.add_theme_stylebox_override("panel", UIStyle2499.make_arcade_box(frame_bg, frame_border, 8, 2, 2, 2, 3, 2.0, 2.0, 2.0, 2.0, Vector2(1, 1), Color("#111111")))

		var portrait_canvas := Control.new()
		portrait_canvas.custom_minimum_size = Vector2(58, 58)
		portrait_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		portrait_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
		portrait_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
		portrait_frame.add_child(portrait_canvas)

		var p_path: String = str(info.get("portrait_path", "")).strip_edges()
		var p_tex: Texture2D = UIStyle2499.load_tex(p_path) if not p_path.is_empty() else UIStyle2499.get_crew_portrait_tex(cid)
		if p_tex == null:
			p_tex = UIStyle2499.get_crew_portrait_tex(cid)
		var p_tr := TextureRect.new()
		p_tr.name = "CrewPortrait_%s" % cid
		p_tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# IMPORTANT: set expand_mode BEFORE texture so full 128x128 portrait fits cleanly inside 58x58 frame!
		p_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		p_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		p_tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		p_tr.texture = p_tex
		portrait_canvas.add_child(p_tr)

		# Small 1956-themed prop badge in top-left corner
		var prop_text_map: Dictionary = {
			"crew_oliang_kid": "ถุงชา",
			"crew_somtum_auntie": "ครกตำ",
			"crew_tech_student": "ประแจ",
			"crew_win_moto": "มอไซค์",
			"crew_fortune_teller": "ไพ่ดวง",
		}
		var prop_pill := PanelContainer.new()
		prop_pill.name = "CrewPropBadge_%s" % cid
		prop_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		prop_pill.position = Vector2(1.0, 1.0)
		prop_pill.add_theme_stylebox_override("panel", UIStyle2499.make_arcade_box(tint_col.darkened(0.22), Color("#111111"), 3, 1, 1, 1, 1, 3.0, 0.0, 3.0, 0.0, Vector2.ZERO, Color(0, 0, 0, 0)))
		var prop_lbl := Label.new()
		prop_lbl.text = str(prop_text_map.get(cid, "2499"))
		prop_lbl.clip_text = false
		prop_lbl.add_theme_font_size_override("font_size", 8)
		prop_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
		prop_lbl.add_theme_color_override("font_outline_color", Color("#111111"))
		prop_lbl.add_theme_constant_override("outline_size", 2)
		prop_pill.add_child(prop_lbl)
		portrait_canvas.add_child(prop_pill)

		# Crisp Lv.X pill along bottom-right edge
		var lv_pill := PanelContainer.new()
		lv_pill.name = "CrewLvBadge_%s" % cid
		lv_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lv_pill.position = Vector2(20.0, 42.0)
		lv_pill.custom_minimum_size = Vector2(36.0, 15.0)
		lv_pill.add_theme_stylebox_override("panel", UIStyle2499.make_arcade_box(Color(0.08, 0.11, 0.20, 0.92), Color("#FACC15") if mult > 1 else Color("#F59E0B"), 3, 1, 1, 1, 1, 2.0, 0.0, 2.0, 0.0, Vector2.ZERO, Color(0, 0, 0, 0)))
		var tag_lbl := Label.new()
		tag_lbl.text = "Lv.%d" % lv
		tag_lbl.clip_text = false
		tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var bold_f: Font = UIStyle2499.get_bold_font()
		if bold_f != null:
			tag_lbl.add_theme_font_override("font", bold_f)
		tag_lbl.add_theme_font_size_override("font_size", 9)
		tag_lbl.add_theme_color_override("font_color", Color("#FDE047") if mult > 1 else Color("#FFFFFF"))
		tag_lbl.add_theme_color_override("font_outline_color", Color("#111111"))
		tag_lbl.add_theme_constant_override("outline_size", 2)
		lv_pill.add_child(tag_lbl)
		portrait_canvas.add_child(lv_pill)
		hbox.add_child(portrait_frame)

		# Center: Name + Element Tag + Deploy Status + Stats + Skill
		var info_vb := VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.clip_contents = true
		info_vb.add_theme_constant_override("separation", 2)
		hbox.add_child(info_vb)

		var hdr_line := HBoxContainer.new()
		hdr_line.add_theme_constant_override("separation", 4)
		info_vb.add_child(hdr_line)

		var el_pill := PanelContainer.new()
		el_pill.add_theme_stylebox_override("panel", UIStyle2499.make_arcade_box(tint_col.darkened(0.32), Color("#111111"), 4, 1, 1, 1, 2, 4.0, 1.0, 4.0, 1.0, Vector2.ZERO, Color(0, 0, 0, 0)))
		var el_lbl := Label.new()
		el_lbl.name = "CrewElementTag_%s" % cid
		el_lbl.text = el_tag if not el_tag.is_empty() else "[%s]" % el_id
		el_lbl.add_theme_font_size_override("font_size", 10)
		el_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
		el_lbl.add_theme_color_override("font_outline_color", Color("#111111"))
		el_lbl.add_theme_constant_override("outline_size", 2)
		el_pill.add_child(el_lbl)
		hdr_line.add_child(el_pill)

		if lv > 0:
			var dep_pill := PanelContainer.new()
			dep_pill.name = "CrewDeployBadge_%s" % cid
			dep_pill.add_theme_stylebox_override("panel", UIStyle2499.make_arcade_box(Color("#15803D") if is_deployed else Color("#64748B"), Color("#111111"), 4, 1, 1, 1, 2, 4.0, 1.0, 4.0, 1.0, Vector2.ZERO, Color(0, 0, 0, 0)))
			var dep_lbl := Label.new()
			dep_lbl.text = "ลงซอย" if is_deployed else "พักตัว"
			dep_lbl.add_theme_font_size_override("font_size", 9)
			dep_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
			dep_pill.add_child(dep_lbl)
			hdr_line.add_child(dep_pill)

		var mult_tag: String = " x%d!" % mult if mult > 1 else ""
		var name_lbl := Label.new()
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.clip_text = true
		name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_lbl.text = "%s%s" % [cname, mult_tag]
		name_lbl.add_theme_font_size_override("font_size", 13)
		name_lbl.add_theme_color_override("font_color", Color("#111111"))
		hdr_line.add_child(name_lbl)

		var stat_lbl := Label.new()
		stat_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stat_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		stat_lbl.add_theme_font_size_override("font_size", 12)
		stat_lbl.add_theme_color_override("font_color", Color("#1E3A8A"))
		stat_lbl.text = _format_crew_effect_text(info)
		info_vb.add_child(stat_lbl)

		var sub_lbl := Label.new()
		sub_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sub_lbl.add_theme_font_size_override("font_size", 11)
		sub_lbl.add_theme_color_override("font_color", Color("#57534E"))
		var next_tag: String = " • ปลดขั้นทอง Lv.%d (x2)" % next_m if next_m > 0 else " • MAX ขั้นทอง x8!"
		sub_lbl.text = "\"%s\"%s" % [skill_name if not skill_name.is_empty() else str(info.get("desc", "")), next_tag]
		info_vb.add_child(sub_lbl)

		# Right: Deploy Toggle ([ส่งลงซอย]/[พักตัว]) + Breakthrough Badge + Upgrade Button
		var btn_col := VBoxContainer.new()
		btn_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		btn_col.add_theme_constant_override("separation", 3)
		hbox.add_child(btn_col)

		if lv > 0 and crew_unlocked:
			var btn_dep := Button.new()
			btn_dep.name = "BtnDeployCrew_%s" % cid
			btn_dep.custom_minimum_size = Vector2(96, 26)
			btn_dep.text = "[พักตัว]" if is_deployed else "[ส่งลงซอย]"
			UIStyle2499.apply_button(btn_dep, "dark_wood" if is_deployed else "gold", 11)
			btn_dep.pressed.connect(func() -> void:
				var dres: Dictionary = NetworkService.toggle_crew_deploy(cid)
				if bool(dres.get("ok", false)):
					var now_on: bool = bool(dres.get("deployed", false))
					_crew_feedback_lbl.add_theme_color_override("font_color", COLOR_OK)
					_crew_feedback_lbl.text = "ส่ง %s ลงซอยเรียบร้อย! (%d/3)" % [cname, int(dres.get("deployed_count", 0))] if now_on else "ให้ %s พักตัวชั่วคราว (%d/3)" % [cname, int(dres.get("deployed_count", 0))]
				else:
					_crew_feedback_lbl.add_theme_color_override("font_color", COLOR_WARN)
					_crew_feedback_lbl.text = str(dres.get("message_th", "ช่องลงสนามเต็ม 3/3 แล้ว! กด [พักตัว] คนอื่นก่อน"))
				_refresh_gang_crew_drawer()
			)
			btn_col.add_child(btn_dep)

		if is_bt and crew_unlocked:
			var bt_pill := PanelContainer.new()
			bt_pill.name = "BreakthroughBadge_%s" % cid
			bt_pill.add_theme_stylebox_override("panel", UIStyle2499.make_arcade_box(Color("#F59E0B"), Color("#111111"), 4, 2, 1, 2, 2, 3.0, 1.0, 3.0, 1.0, Vector2.ZERO, Color(0, 0, 0, 0)))
			var bt_lbl := Label.new()
			bt_lbl.text = "[ปลดขีดจำกัด x2!]"
			bt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			bt_lbl.add_theme_font_size_override("font_size", 9)
			bt_lbl.add_theme_color_override("font_color", Color("#111111"))
			bt_pill.add_child(bt_lbl)
			btn_col.add_child(bt_pill)

		var btn_up := Button.new()
		btn_up.name = "BtnUpgradeCrew_%s" % cid
		btn_up.custom_minimum_size = Vector2(96, 40)
		btn_up.clip_text = true
		if not crew_unlocked:
			btn_up.text = "ปลด Lv.3"
		elif lv == 0:
			btn_up.text = "จ้าง\n%s$" % cost_fmt
		elif is_bt:
			btn_up.text = "ปลด Lv.%d\n%s$" % [lv + 1, cost_fmt]
		else:
			btn_up.text = "+1 Lv\n%s$" % cost_fmt
		btn_up.disabled = (not crew_unlocked) or (cur_cash < cost)
		UIStyle2499.apply_button(btn_up, "gold" if (is_bt or lv > 0) else "crimson", 12)
		btn_up.pressed.connect(func() -> void:
			var res: Dictionary = NetworkService.upgrade_crew_member(cid)
			if bool(res.get("ok", false)):
				_crew_feedback_lbl.add_theme_color_override("font_color", COLOR_OK)
				var m_hit: int = int(res.get("milestone_hit", 0))
				if m_hit > 0:
					_crew_feedback_lbl.text = "ปลดขีดจำกัด x2! %s แตะ Lv.%d พลังธาตุ x%d + สกิลใหญ่ขึ้น!" % [cname, m_hit, int(res.get("milestone_mult", 2))]
				else:
					_crew_feedback_lbl.text = "อัป %s เป็น Lv.%d สำเร็จ! (-%s Cash)" % [cname, int(res.get("new_level", 1)), UIStyle2499.format_cash_compact(int(res.get("cost_paid", 0)))]
			else:
				_crew_feedback_lbl.add_theme_color_override("font_color", COLOR_WARN)
				_crew_feedback_lbl.text = "Cash ไม่พออัป %s (ต้องใช้ %s$)" % [cname, UIStyle2499.format_cash_compact(int(res.get("cost", cost)))]
			_refresh_gang_crew_drawer()
		)
		btn_col.add_child(btn_up)

	_refresh_mercenary_bidding_list(crew_unlocked, cur_cash)


func _refresh_mercenary_bidding_list(crew_unlocked: bool, cur_cash: int) -> void:
	if _mercenary_list_box == null:
		return
	_merc_timer_entries.clear()
	for ch in _mercenary_list_box.get_children():
		_mercenary_list_box.remove_child(ch)
		ch.queue_free()

	var hired_list: Array[Dictionary] = NetworkService.get_hired_mercenaries()
	var banner := PanelContainer.new()
	banner.name = "MercenaryBiddingBanner"
	banner.add_theme_stylebox_override("panel", UIStyle2499.make_arcade_box(Color("#FEF3C7"), Color("#B45309"), 6, 2, 2, 2, 3, 8.0, 6.0, 8.0, 6.0, Vector2.ZERO, Color(0, 0, 0, 0)))
	var b_lbl := Label.new()
	b_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b_lbl.add_theme_font_size_override("font_size", 12)
	b_lbl.add_theme_color_override("font_color", Color("#78350F"))
	b_lbl.text = "ประมูลเช่ามือปืนในซอย (ช่อง %d/2 • สัญญา 6 ชม. • พลังปรับตามเลเวล)\nบิด +20%% แย่งตัวลงซอยทันที! ถ้าโดนคู่แข่งเกทับ คืนเงิน Cash ครบ!" % hired_list.size()
	banner.add_child(b_lbl)
	_mercenary_list_box.add_child(banner)

	for m in NetworkService.get_soi_mercenary_pool():
		var mid: String = str(m.get("id", ""))
		var mname: String = str(m.get("name", mid))
		var tier_n: int = int(m.get("tier", 3))
		var pwr_n: int = int(m.get("power", 1200))
		var dps_n: int = int(m.get("dps", 50))
		var hp_n: int = int(m.get("hp", 600))
		var style_s: String = str(m.get("combat_style", "melee"))
		var cur_bid: int = int(m.get("current_bid", 1500))
		var next_bid: int = int(m.get("next_bid_cost", 1800))
		var boss_name: String = str(m.get("employer_name", "ว่างงานหน้าซอย"))
		var is_mine: bool = bool(m.get("is_hired_by_player", false))
		var rem_sec: int = int(m.get("remaining_sec", 0))
		var exp_ts: int = int(m.get("contract_expires_ts", 0))

		var card := PanelContainer.new()
		card.name = "MercCard_%s" % mid
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bg_c: Color = Color("#FFFBEB") if is_mine else Color("#FFFDF5")
		var bd_c: Color = Color("#D97706") if is_mine else Color("#111111")
		card.add_theme_stylebox_override("panel", UIStyle2499.make_arcade_box(bg_c, bd_c, 6, 3, 2, 3, 3, 6.0, 6.0, 6.0, 6.0, Vector2(2, 2), Color("#111111")))
		_mercenary_list_box.add_child(card)

		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)

		# Mini KunioAvatar preview frame
		var av_frame := Panel.new()
		av_frame.custom_minimum_size = Vector2(56, 62)
		av_frame.clip_contents = true
		av_frame.add_theme_stylebox_override("panel", UIStyle2499.make_arcade_box(Color("#1F2937"), Color("#F59E0B") if is_mine else Color("#4B5563"), 6, 2, 2, 2, 2, 0.0, 0.0, 0.0, 0.0, Vector2.ZERO, Color(0, 0, 0, 0)))
		row.add_child(av_frame)

		if CREW_KUNIO_AVATAR_SCENE != null:
			var av: Node2D = CREW_KUNIO_AVATAR_SCENE.instantiate() as Node2D
			av.position = Vector2(28.0, 44.0)
			av.scale = Vector2(0.36, 0.36)
			av_frame.add_child(av)
			var w_def: Dictionary = ConfigManager.get_equipment_catalog_item(str(m.get("weapon_id", "")))
			var d_def: Dictionary = ConfigManager.get_equipment_catalog_item(str(m.get("drip_id", "")))
			var m_state: Dictionary = {
				"gender": str(m.get("gender", "male")),
				"tier": tier_n,
				"base_face_id": str(m.get("base_face_id", "face_base_01")),
				"base_hair_id": str(m.get("base_hair_id", "hair_base_01")),
				"body_parts": {"tattoo": null},
				"equipment": {"weapon": w_def, "drip": d_def},
				"custom_face_enabled": false,
			}
			if av.has_method("apply_from_state"):
				av.call("apply_from_state", m_state)

		var mid_vb := VBoxContainer.new()
		mid_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mid_vb.add_theme_constant_override("separation", 2)
		row.add_child(mid_vb)

		var top_line := HBoxContainer.new()
		top_line.add_theme_constant_override("separation", 4)
		mid_vb.add_child(top_line)

		var name_l := Label.new()
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_l.clip_text = true
		name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_l.text = "%s (ขั้น %d)" % [mname, tier_n]
		name_l.add_theme_font_size_override("font_size", 13)
		name_l.add_theme_color_override("font_color", Color("#991B1B") if is_mine else Color("#111111"))
		top_line.add_child(name_l)

		var style_l := Label.new()
		style_l.text = "[บู๊ประชิด]" if style_s == "melee" else "[ยิงไกล]"
		style_l.add_theme_font_size_override("font_size", 10)
		style_l.add_theme_color_override("font_color", Color("#1D4ED8"))
		top_line.add_child(style_l)

		var pwr_l := Label.new()
		pwr_l.text = "DPS %s • HP %s • พลัง %s" % [
			UIStyle2499.format_cash_compact(dps_n),
			UIStyle2499.format_cash_compact(hp_n),
			UIStyle2499.format_cash_compact(pwr_n),
		]
		pwr_l.add_theme_font_size_override("font_size", 12)
		pwr_l.add_theme_color_override("font_color", Color("#15803D"))
		mid_vb.add_child(pwr_l)

		var bid_l := Label.new()
		bid_l.name = "MercTimerLabel_%s" % mid
		bid_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bid_l.add_theme_font_size_override("font_size", 11)
		bid_l.add_theme_color_override("font_color", Color("#92400E") if is_mine else Color("#57534E"))
		var bid_fmt: String = UIStyle2499.format_cash_compact(cur_bid)
		if is_mine:
			bid_l.text = "[รับจ้างอยู่] ค่าตัว %s$ • เหลือ %s" % [bid_fmt, _format_duration_hms(rem_sec)]
			if exp_ts > 0:
				_merc_timer_entries.append({
					"label": bid_l,
					"expires_ts": exp_ts,
					"bid_fmt": bid_fmt,
				})
		else:
			bid_l.text = "ค่าตัว %s$ • นายจ้าง: %s" % [bid_fmt, boss_name]
		mid_vb.add_child(bid_l)

		var act_col := VBoxContainer.new()
		act_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		act_col.add_theme_constant_override("separation", 3)
		row.add_child(act_col)

		if is_mine:
			var btn_rel := Button.new()
			btn_rel.name = "BtnReleaseMerc_%s" % mid
			btn_rel.custom_minimum_size = Vector2(98, 36)
			btn_rel.text = "[รับจ้าง]\nปลดสัญญา"
			UIStyle2499.apply_button(btn_rel, "dark_wood", 11)
			btn_rel.pressed.connect(func() -> void:
				NetworkService.release_mercenary(mid)
				_crew_feedback_lbl.add_theme_color_override("font_color", COLOR_OK)
				_crew_feedback_lbl.text = "ปลดสัญญา [%s] เรียบร้อย พร้อมประมูลคนใหม่!" % mname
				_refresh_gang_crew_drawer()
			)
			act_col.add_child(btn_rel)
		else:
			var btn_bid := Button.new()
			btn_bid.name = "BtnBidMerc_%s" % mid
			btn_bid.custom_minimum_size = Vector2(102, 46)
			btn_bid.text = "บิดแย่ง +20%%\n%s$" % UIStyle2499.format_cash_compact(next_bid)
			btn_bid.disabled = (not crew_unlocked) or (cur_cash < next_bid)
			UIStyle2499.apply_button(btn_bid, "gold", 11)
			btn_bid.pressed.connect(func() -> void:
				var bres: Dictionary = NetworkService.bid_hire_mercenary(mid)
				if bool(bres.get("ok", false)):
					_crew_feedback_lbl.add_theme_color_override("font_color", COLOR_OK)
					_crew_feedback_lbl.text = str(bres.get("drama_message", "ประมูลเช่าสำเร็จ!"))
				else:
					_crew_feedback_lbl.add_theme_color_override("font_color", COLOR_WARN)
					_crew_feedback_lbl.text = str(bres.get("message_th", "ไม่สามารถประมูลได้"))
				_refresh_gang_crew_drawer()
			)
			act_col.add_child(btn_bid)


func _format_crew_effect_text(info: Dictionary) -> String:
	var cid: String = str(info.get("id", ""))
	var hired: bool = bool(info.get("hired", false))
	var next_m: Dictionary = info.get("next_metrics", {}) as Dictionary
	if not hired:
		match cid:
			"crew_somtum_auntie":
				return "Lv.1: พิษ %.2f%% MaxHP/วิ (ซ้อน 5x) • ตีปรับตามพลัง" % (float(next_m.get("poison_pct", 0.02)) * 100.0)
			"crew_tech_student":
				return "Lv.1: ไฟ %.0f/วิ + เจาะเกราะ +%.0f%% (อัปทุกเลเวล)" % [float(next_m.get("burn_dps", 18.0)), float(next_m.get("armor_break_pct", 0.20)) * 100.0]
			"crew_oliang_kid":
				return "Lv.1: ฮีล %.1f%% MaxHP • แช่แข็ง %.0f%% • สโลว์ -%.0f%%" % [float(next_m.get("heal_max_hp_pct", 0.06)) * 100.0, float(next_m.get("freeze_chance", 0.18)) * 100.0, float(next_m.get("slow_pct", 0.30)) * 100.0]
			"crew_win_moto":
				return "Lv.1: AoE %.0f • สตั๊น %.0f%% • Cash +%.0f%%" % [float(next_m.get("effective_value", 24.0)), float(next_m.get("stun_chance", 0.15)) * 100.0, float(next_m.get("cash_bonus_pct", 0.12)) * 100.0]
			"crew_fortune_teller":
				return "Lv.1: ศัตรูวืด %.0f%% • คริแรง +%.0f%% • ดรอป +%.1f%%" % [float(next_m.get("hex_miss_chance", 0.18)) * 100.0, float(next_m.get("hex_crit_dmg_bonus", 0.30)) * 100.0, float(next_m.get("secondary_value", 0.04)) * 100.0]
		return "ยังไม่จ้าง"

	match cid:
		"crew_somtum_auntie":
			var p_cur: float = float(info.get("poison_pct", 0.02)) * 100.0
			var p_nxt: float = float(next_m.get("poison_pct", p_cur / 100.0)) * 100.0
			return "พิษ %.2f%%→%.2f%% MaxHP/วิ (5x) | ตี %.0f→%.0f" % [p_cur, p_nxt, float(info.get("effective_value", 0.0)), float(next_m.get("effective_value", 0.0))]
		"crew_tech_student":
			var b_cur: float = float(info.get("burn_dps", 18.0))
			var b_nxt: float = float(next_m.get("burn_dps", b_cur))
			var ab_cur: float = float(info.get("armor_break_pct", 0.20)) * 100.0
			var ab_nxt: float = float(next_m.get("armor_break_pct", ab_cur / 100.0)) * 100.0
			return "ไฟ %.0f→%.0f/วิ | เจาะเกราะ +%.0f%%→+%.0f%%" % [b_cur, b_nxt, ab_cur, ab_nxt]
		"crew_oliang_kid":
			var hp_cur: float = float(info.get("heal_max_hp_pct", 0.06)) * 100.0
			var hp_nxt: float = float(next_m.get("heal_max_hp_pct", hp_cur / 100.0)) * 100.0
			var fr_cur: float = float(info.get("freeze_chance", 0.18)) * 100.0
			var fr_nxt: float = float(next_m.get("freeze_chance", fr_cur / 100.0)) * 100.0
			var sl_cur: float = float(info.get("slow_pct", 0.30)) * 100.0
			var sl_nxt: float = float(next_m.get("slow_pct", sl_cur / 100.0)) * 100.0
			return "ฮีล %.1f%%→%.1f%% MaxHP | แช่ %.0f%%→%.0f%% | สโลว์ -%.0f%%→-%.0f%%" % [hp_cur, hp_nxt, fr_cur, fr_nxt, sl_cur, sl_nxt]
		"crew_win_moto":
			var d_cur: float = float(info.get("effective_value", 24.0))
			var d_nxt: float = float(next_m.get("effective_value", d_cur))
			var c_cur: float = float(info.get("cash_bonus_pct", 0.12)) * 100.0
			var c_nxt: float = float(next_m.get("cash_bonus_pct", c_cur / 100.0)) * 100.0
			var st_cur: float = float(info.get("stun_chance", 0.15)) * 100.0
			var st_nxt: float = float(next_m.get("stun_chance", st_cur / 100.0)) * 100.0
			return "AoE %.0f→%.0f | สตั๊น %.0f%%→%.0f%% | Cash +%.0f%%→+%.0f%%" % [d_cur, d_nxt, st_cur, st_nxt, c_cur, c_nxt]
		"crew_fortune_teller":
			var ms_cur: float = float(info.get("hex_miss_chance", 0.18)) * 100.0
			var ms_nxt: float = float(next_m.get("hex_miss_chance", ms_cur / 100.0)) * 100.0
			var cd_cur: float = float(info.get("hex_crit_dmg_bonus", 0.30)) * 100.0
			var cd_nxt: float = float(next_m.get("hex_crit_dmg_bonus", cd_cur / 100.0)) * 100.0
			var sh_cur: float = float(info.get("secondary_value", 0.04)) * 100.0
			var sh_nxt: float = float(next_m.get("secondary_value", sh_cur / 100.0)) * 100.0
			return "วืด %.0f%%→%.0f%% | คริแรง +%.0f%%→+%.0f%% | ดรอป +%.1f%%→+%.1f%%" % [ms_cur, ms_nxt, cd_cur, cd_nxt, sh_cur, sh_nxt]
	return ""


# --- Patch G: Single-Part Body Reroll Modal (Cash vs. Gems) & Star Merge / Enhance / Repair Handlers ---


func _setup_single_part_reroll_modal() -> void:
	_single_reroll_overlay = ColorRect.new()
	_single_reroll_overlay.name = "SinglePartRerollOverlay"
	_single_reroll_overlay.visible = false
	_single_reroll_overlay.z_index = 90
	_single_reroll_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_single_reroll_overlay.color = Color(0.05, 0.03, 0.04, 0.78)
	add_child(_single_reroll_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_single_reroll_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(430, 290)
	card.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM, COLOR_GOLD, 12, 3))
	center.add_child(card)

	var m := MarginContainer.new()
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		m.add_theme_constant_override(side, 14)
	card.add_child(m)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	m.add_child(vb)

	_single_reroll_title = Label.new()
	_single_reroll_title.text = "รีโรลเฉพาะจุด"
	_single_reroll_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_single_reroll_title.add_theme_font_size_override("font_size", 17)
	_single_reroll_title.add_theme_color_override("font_color", COLOR_CRIMSON)
	vb.add_child(_single_reroll_title)

	_single_reroll_info = Label.new()
	_single_reroll_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_single_reroll_info.add_theme_font_size_override("font_size", 12)
	_single_reroll_info.add_theme_color_override("font_color", COLOR_DARK)
	vb.add_child(_single_reroll_info)

	_single_reroll_btn_cash = Button.new()
	_single_reroll_btn_cash.custom_minimum_size = Vector2(0, 44)
	_single_reroll_btn_cash.add_theme_font_size_override("font_size", 13)
	_style_button(_single_reroll_btn_cash, COLOR_OK, COLOR_GOLD, COLOR_CREAM)
	_single_reroll_btn_cash.pressed.connect(func() -> void: _execute_single_part_reroll("cash"))
	vb.add_child(_single_reroll_btn_cash)

	_single_reroll_btn_gems = Button.new()
	_single_reroll_btn_gems.custom_minimum_size = Vector2(0, 44)
	_single_reroll_btn_gems.add_theme_font_size_override("font_size", 13)
	_style_button(_single_reroll_btn_gems, Color("#7e22ce"), Color("#FACC15"), COLOR_CREAM)
	_single_reroll_btn_gems.pressed.connect(func() -> void: _execute_single_part_reroll("gems"))
	vb.add_child(_single_reroll_btn_gems)

	_single_reroll_feedback = Label.new()
	_single_reroll_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_single_reroll_feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_single_reroll_feedback.add_theme_font_size_override("font_size", 12)
	_single_reroll_feedback.add_theme_color_override("font_color", COLOR_WARN)
	vb.add_child(_single_reroll_feedback)

	var btn_close := Button.new()
	btn_close.text = "ปิดหน้าต่าง"
	btn_close.custom_minimum_size = Vector2(0, 36)
	_style_button(btn_close, COLOR_DARK, COLOR_MUTED, COLOR_CREAM)
	btn_close.pressed.connect(func() -> void: _single_reroll_overlay.visible = false)
	vb.add_child(btn_close)


func _open_single_part_reroll_modal(slot_id: String) -> void:
	if _single_reroll_overlay == null:
		return
	_single_reroll_slot_id = slot_id
	_refresh_single_part_reroll_modal()
	_single_reroll_feedback.text = ""
	_single_reroll_overlay.visible = true


func _refresh_single_part_reroll_modal() -> void:
	if _single_reroll_slot_id.is_empty():
		return
	var slot_cfg: Dictionary = ConfigManager.get_body_part_slot_data(_single_reroll_slot_id)
	var slot_name: String = str(slot_cfg.get("name", _single_reroll_slot_id))
	var stat_key: String = str(slot_cfg.get("stat", ""))
	var cash_cost: int = SaveManager.get_single_part_cash_reroll_cost()
	var rolls_today: int = SaveManager.get_single_part_cash_reroll_count_today()
	var gem_cost: int = SaveManager.get_single_part_gem_reroll_cost()
	var cur_cash: int = int(SaveManager.state.get("cash", 0))
	var cur_gems: int = int(SaveManager.state.get("gems", 0))
	var pity_cur: int = int(SaveManager.state.get("pity_counter", 0))

	var cur_tier: int = maxi(int(SaveManager.state.get("tier", 1)), 1)
	var cap_info: Dictionary = ConfigManager.get_body_part_tier_cap_info(cur_tier)
	_single_reroll_title.text = "รีโรลเฉพาะจุด: %s (%s)" % [slot_name, stat_key]
	_single_reroll_info.text = "%s\n• สุ่มด้วย Cash (ครั้งที่ %d วันนี้) หรือ Gems (นับ Pity %d/50)" % [
		str(cap_info.get("summary_th", "")),
		rolls_today + 1,
		pity_cur,
	]
	_single_reroll_btn_cash.text = "สุ่มด้วย Cash (%d$ • มี %d$)" % [cash_cost, cur_cash]
	_single_reroll_btn_cash.disabled = cur_cash < cash_cost
	_single_reroll_btn_gems.text = "สุ่มด้วย Gems (%d Gems • มี %d Gems)" % [gem_cost, cur_gems]
	_single_reroll_btn_gems.disabled = cur_gems < gem_cost


func _execute_single_part_reroll(currency: String) -> void:
	var res: Dictionary = NetworkService.reroll_single_body_part(_single_reroll_slot_id, currency)
	if not bool(res.get("ok", false)):
		_single_reroll_feedback.text = "สุ่มไม่สำเร็จ: %s" % str(res.get("reason", "error"))
		_refresh_single_part_reroll_modal()
		return
	var rar: String = str(res.get("rarity", "C")).to_upper()
	var part_d: Dictionary = res.get("part", {}) as Dictionary
	var prev_d: Dictionary = res.get("prev_part", {}) as Dictionary
	var pity_hit: String = str(res.get("pity_triggered", ""))
	_single_reroll_overlay.visible = false
	var vfx: Node = get_node_or_null("/root/VfxManager")
	if vfx != null and vfx.has_method("play_body_part_gacha_cutscene"):
		vfx.call("play_body_part_gacha_cutscene", {
			"mode": "single",
			"featured_slot": _single_reroll_slot_id,
			"best_rarity": rar,
			"rolled_parts": {_single_reroll_slot_id: part_d},
			"before_parts": {_single_reroll_slot_id: prev_d},
			"pity_triggered": pity_hit,
			"currency": currency,
			"player_state": SaveManager.state.duplicate(true),
		})
	refresh_all()


func _on_merge_star_pressed(uid_a: String, uid_b: String) -> void:
	var res: Dictionary = NetworkService.merge_equipment_stars(uid_a, uid_b)
	if bool(res.get("ok", false)):
		var upgraded: Dictionary = res.get("item", {}) as Dictionary
		var old_s: int = int(res.get("old_star", 1))
		var new_s: int = int(res.get("new_star", 2))
		shards_feedback_label.text = "ผสมดาวสำเร็จ! %s → %d ดาว (+%d คงระดับตีบวก!)" % [
			str(upgraded.get("name_th", upgraded.get("name", ""))),
			new_s,
			int(res.get("enhance", 0)),
		]
		shards_feedback_label.add_theme_color_override("font_color", COLOR_OK)
		var vfx: Node = get_node_or_null("/root/VfxManager")
		if vfx != null and vfx.has_method("play_merge_cutscene"):
			vfx.call("play_merge_cutscene", upgraded, old_s, new_s)
		refresh_all()
	else:
		shards_feedback_label.text = SaveManager.format_merge_error_th(res)
		shards_feedback_label.add_theme_color_override("font_color", COLOR_WARN)


func _on_enhance_item_pressed(item_uid: String) -> void:
	var res: Dictionary = NetworkService.enhance_equipment(item_uid)
	if bool(res.get("ok", false)):
		var item_d: Dictionary = res.get("item", {}) as Dictionary
		var vfx: Node = get_node_or_null("/root/VfxManager")
		if vfx != null and vfx.has_method("play_enhance_animation"):
			vfx.call("play_enhance_animation", item_d, res)
		if bool(res.get("success", false)):
			shards_feedback_label.text = "ตีบวกติด! %s → +%d!" % [str(item_d.get("name_th", "")), int(res.get("new_enhance", 0))]
			shards_feedback_label.add_theme_color_override("font_color", COLOR_OK)
		elif bool(res.get("broke", false)):
			shards_feedback_label.text = "ตีบวกพลาด! %s ชำรุดชั่วคราว (คงระดับ +%d • กดซ่อมด่วน %d Gems)" % [
				str(item_d.get("name_th", "")),
				int(res.get("new_enhance", 0)),
				int(res.get("repair_gems", 10)),
			]
			shards_feedback_label.add_theme_color_override("font_color", COLOR_WARN)
		else:
			shards_feedback_label.text = "ตีบวกพลาดแต่ปลอดภัย! %s คงระดับ +%d ไม่ชำรุด" % [str(item_d.get("name_th", "")), int(res.get("new_enhance", 0))]
			shards_feedback_label.add_theme_color_override("font_color", COLOR_GOLD)
		refresh_all()
	else:
		shards_feedback_label.text = SaveManager.format_enhance_error_th(res)
		shards_feedback_label.add_theme_color_override("font_color", COLOR_WARN)


func _on_repair_item_pressed(item_uid: String) -> void:
	var res: Dictionary = NetworkService.repair_equipment(item_uid)
	if bool(res.get("ok", false)):
		var item_d: Dictionary = res.get("item", {}) as Dictionary
		shards_feedback_label.text = "ซ่อมด่วนสำเร็จ! %s กลับมาใช้งานได้ 100%% (-%d Gems)" % [
			str(item_d.get("name_th", "")),
			int(res.get("gems_spent", 0)),
		]
		shards_feedback_label.add_theme_color_override("font_color", COLOR_OK)
		refresh_all()
	else:
		var reason_r: String = str(res.get("reason", ""))
		var rep_g: int = int(res.get("repair_gems", 0))
		if reason_r == "not_enough_gems":
			shards_feedback_label.text = "Gems ไม่พอสำหรับซ่อมด่วน! (ต้องใช้ %d Gems)" % rep_g
		else:
			shards_feedback_label.text = "ไม่สามารถซ่อมอุปกรณ์ชิ้นนี้ได้ในขณะนี้"
		shards_feedback_label.add_theme_color_override("font_color", COLOR_WARN)


func _refresh_enhance_stones_bar() -> void:
	if shards_summary_label == null or not is_instance_valid(shards_summary_label):
		return
	var parent_box: Node = shards_summary_label.get_parent()
	if parent_box == null:
		return
	var panel: PanelContainer = parent_box.get_node_or_null("EnhanceStonesBarPanel") as PanelContainer
	if panel == null:
		panel = PanelContainer.new()
		panel.name = "EnhanceStonesBarPanel"
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var pst := StyleBoxFlat.new()
		pst.bg_color = Color("#24150e")
		pst.border_color = Color("#b45309")
		pst.set_corner_radius_all(8)
		pst.set_border_width_all(2)
		pst.content_margin_left = 8
		pst.content_margin_right = 8
		pst.content_margin_top = 6
		pst.content_margin_bottom = 6
		panel.add_theme_stylebox_override("panel", pst)

		var vb := VBoxContainer.new()
		vb.name = "StonesBarVBox"
		vb.add_theme_constant_override("separation", 5)
		panel.add_child(vb)

		var title := Label.new()
		title.text = "หินตีบวก (Enhance Stones — ใช้ตีบวก +1 ถึง +10)"
		title.add_theme_font_size_override("font_size", 13)
		title.add_theme_color_override("font_color", Color("#fef08a"))
		vb.add_child(title)

		var grid := GridContainer.new()
		grid.name = "EnhanceStonesGrid"
		grid.columns = 3
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 4)
		vb.add_child(grid)

		parent_box.add_child(panel)
		parent_box.move_child(panel, shards_summary_label.get_index() + 1)

	var grid_n: GridContainer = panel.get_node_or_null("StonesBarVBox/EnhanceStonesGrid") as GridContainer
	if grid_n == null:
		return
	for child in grid_n.get_children():
		child.queue_free()

	var stones: Dictionary = SaveManager.get_enhance_stones()
	var grade_specs: Array = [
		{"grade": "C", "short": "C", "color": Color("#cbd5e1")},
		{"grade": "B", "short": "B", "color": Color("#4ade80")},
		{"grade": "A", "short": "A", "color": Color("#38bdf8")},
		{"grade": "S", "short": "S", "color": Color("#facc15")},
		{"grade": "LEGEND", "short": "L", "color": Color("#fb7185")},
		{"grade": "MYTHIC", "short": "M", "color": Color("#c084fc")},
	]
	for spec_v in grade_specs:
		var spec: Dictionary = spec_v as Dictionary
		var g: String = str(spec["grade"])
		var short_lbl: String = str(spec["short"])
		var g_col: Color = spec["color"] as Color
		var cnt: int = int(stones.get(g, 0))

		var pill := PanelContainer.new()
		pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var pill_st := StyleBoxFlat.new()
		pill_st.bg_color = Color("#3b2316")
		pill_st.border_color = g_col
		pill_st.set_corner_radius_all(6)
		pill_st.set_border_width_all(1)
		pill_st.content_margin_left = 5
		pill_st.content_margin_right = 5
		pill_st.content_margin_top = 3
		pill_st.content_margin_bottom = 3
		pill.add_theme_stylebox_override("panel", pill_st)

		var hb := HBoxContainer.new()
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		hb.add_theme_constant_override("separation", 4)
		pill.add_child(hb)

		var tex: Texture2D = UIStyle2499.get_enhance_stone_tex(g)
		if tex != null:
			var ic := TextureRect.new()
			ic.texture = tex
			ic.custom_minimum_size = Vector2(20, 20)
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			hb.add_child(ic)

		var lb := Label.new()
		lb.text = "%s: %d" % [short_lbl, cnt]
		lb.add_theme_font_size_override("font_size", 13)
		lb.add_theme_color_override("font_color", g_col)
		hb.add_child(lb)

		grid_n.add_child(pill)


# --- Patch K: Dedicated "สกิล" (Active Combat Skills + Equip/Swap 3 Slots + Upgrade) Sub-Tab ---


func _setup_patch_k_skills_tab() -> void:
	var content_vb: VBoxContainer = get_node_or_null("%ContentVBox") as VBoxContainer
	if content_vb == null or _active_skills_card != null:
		return

	_active_skills_card = PanelContainer.new()
	_active_skills_card.name = "ActiveSkillsTabCard"
	_active_skills_card.visible = false
	UIStyle2499.apply_panel(_active_skills_card, "parchment")
	content_vb.add_child(_active_skills_card)
	if skills_card != null and skills_card.get_parent() == content_vb:
		content_vb.move_child(_active_skills_card, skills_card.get_index())

	var margin := MarginContainer.new()
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		margin.add_theme_constant_override(side, 10)
	_active_skills_card.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	margin.add_child(vbox)

	var hdr := Label.new()
	hdr.text = "สกิลต่อสู้แบบกดใช้เอง (ติดตั้งได้ 3 ช่อง)"
	hdr.add_theme_font_size_override("font_size", 17)
	hdr.add_theme_color_override("font_color", COLOR_CRIMSON)
	vbox.add_child(hdr)

	var slots_box := PanelContainer.new()
	slots_box.name = "EquippedSkillSlotsBox"
	slots_box.add_theme_stylebox_override("panel", _make_box(Color("#161D36"), COLOR_GOLD, 8, 2))
	vbox.add_child(slots_box)

	var slots_margin := MarginContainer.new()
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		slots_margin.add_theme_constant_override(side, 8)
	slots_box.add_child(slots_margin)

	_active_skills_slots_row = HBoxContainer.new()
	_active_skills_slots_row.name = "EquippedSkillSlotsRow"
	_active_skills_slots_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_active_skills_slots_row.add_theme_constant_override("separation", 8)
	slots_margin.add_child(_active_skills_slots_row)

	_active_skills_feedback = Label.new()
	_active_skills_feedback.name = "ActiveSkillsFeedbackLabel"
	_active_skills_feedback.text = "แตะ [ช่อง 1 / 2 / 3] เพื่อติดตั้งหรือสลับสกิลเข้าแถบต่อสู้!"
	_active_skills_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_active_skills_feedback.add_theme_font_size_override("font_size", 12)
	_active_skills_feedback.add_theme_color_override("font_color", COLOR_GOLD)
	vbox.add_child(_active_skills_feedback)

	_active_skills_list_box = VBoxContainer.new()
	_active_skills_list_box.name = "ActiveSkillsListBox"
	_active_skills_list_box.add_theme_constant_override("separation", 8)
	vbox.add_child(_active_skills_list_box)


func _refresh_active_skills_tab() -> void:
	if _active_skills_slots_row == null or _active_skills_list_box == null:
		return

	for ch in _active_skills_slots_row.get_children():
		ch.queue_free()
	for ch in _active_skills_list_box.get_children():
		ch.queue_free()

	var unlocked_slots: int = SaveManager.get_unlocked_move_slot_count()
	var equipped: Array[String] = SaveManager.get_equipped_moves()
	var cdr_pct: float = clampf(float(SaveManager.computed_stats.get("skill_cdr_pct", 0.0)), 0.0, 0.40)
	var cur_cash: int = int(SaveManager.state.get("cash", 0))

	# 1. Top 3 Equipped Active Skill Slots visual preview
	for i in range(3):
		var slot_card := PanelContainer.new()
		slot_card.name = "ActiveSlotPreview_%d" % i
		slot_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var is_unlocked: bool = i < unlocked_slots
		slot_card.add_theme_stylebox_override("panel", _make_box(Color("#1F2937") if is_unlocked else Color("#111827"), COLOR_GOLD if is_unlocked else COLOR_MUTED, 6, 2))
		_active_skills_slots_row.add_child(slot_card)

		var svb := VBoxContainer.new()
		svb.alignment = BoxContainer.ALIGNMENT_CENTER
		svb.add_theme_constant_override("separation", 3)
		slot_card.add_child(svb)

		var slot_title := Label.new()
		slot_title.text = "ช่อง %d" % (i + 1)
		slot_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot_title.add_theme_font_size_override("font_size", 11)
		slot_title.add_theme_color_override("font_color", Color("#FDE047") if is_unlocked else COLOR_MUTED)
		svb.add_child(slot_title)

		if is_unlocked:
			var mid: String = equipped[i]
			var md: Dictionary = ConfigManager.get_combat_move_data(mid)
			var mlv: int = SaveManager.get_combat_move_level(mid)
			var base_cd: float = maxf(float(md.get("cd_sec", 4.0)), 1.5)
			var eff_cd: float = maxf(snappedf(base_cd * (1.0 - cdr_pct), 0.1), 1.0)
			var tex: Texture2D = UIStyle2499.load_tex(str(md.get("icon_path", "")))
			if tex != null:
				var ic := TextureRect.new()
				ic.texture = tex
				ic.custom_minimum_size = Vector2(46, 46)
				ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
				ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				svb.add_child(ic)
			var name_l := Label.new()
			name_l.text = "%s\nLv.%d • %.1fs" % [str(md.get("name", mid)), mlv, eff_cd]
			name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			name_l.add_theme_font_size_override("font_size", 10)
			name_l.add_theme_color_override("font_color", Color("#FFFFFF"))
			svb.add_child(name_l)
		else:
			var lock_l := Label.new()
			lock_l.text = "ล็อก\n%s" % ("ขั้น 2 / Lv.10" if i == 1 else "ขั้น 3 / Lv.25")
			lock_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lock_l.custom_minimum_size = Vector2(0, 62)
			lock_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			lock_l.add_theme_font_size_override("font_size", 11)
			lock_l.add_theme_color_override("font_color", COLOR_MUTED)
			svb.add_child(lock_l)

	# 2. All Combat Moves List with large WebP art, scaling/CD info, Upgrade & Equip into Slot 1/2/3
	for m in ConfigManager.get_combat_moves():
		var mid: String = str(m.get("id", ""))
		var mname: String = str(m.get("name", mid))
		var mdesc: String = str(m.get("desc", ""))
		var mrar: String = str(m.get("rarity", "C")).to_upper()
		var mlv: int = SaveManager.get_combat_move_level(mid)
		var up_cost: int = SaveManager.get_combat_move_upgrade_cost(mid)
		var base_cd: float = maxf(float(m.get("cd_sec", 4.0)), 1.5)
		var eff_cd: float = maxf(snappedf(base_cd * (1.0 - cdr_pct), 0.1), 1.0)
		var hits_n: int = maxi(int(m.get("hits", 1)), 1)
		var pm_pct: int = int(round(float(m.get("power_mult", 1.2)) * (1.0 + float(mlv - 1) * 0.12) * 100.0))
		var scale_tag: String = " • สเกล AURA" if str(m.get("scale_stat", "")) == "AURA" else ""
		var cd_str: String = ("CD %.1fs → %.1fs" % [base_cd, eff_cd]) if cdr_pct >= 0.005 else ("CD %.1fs" % base_cd)

		var row_card := PanelContainer.new()
		row_card.name = "SkillRowCard_%s" % mid
		row_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var rar_col: Color = ConfigManager.get_rarity_color(mrar)
		row_card.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM, rar_col, 8, 2))
		_active_skills_list_box.add_child(row_card)

		var r_margin := MarginContainer.new()
		for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
			r_margin.add_theme_constant_override(side, 6)
		row_card.add_child(r_margin)

		var outer_vb := VBoxContainer.new()
		outer_vb.add_theme_constant_override("separation", 6)
		r_margin.add_child(outer_vb)

		var top_hb := HBoxContainer.new()
		top_hb.add_theme_constant_override("separation", 8)
		outer_vb.add_child(top_hb)

		var tex: Texture2D = UIStyle2499.load_tex(str(m.get("icon_path", "")))
		var ic_box := PanelContainer.new()
		ic_box.custom_minimum_size = Vector2(56, 56)
		ic_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic_box.add_theme_stylebox_override("panel", _make_box(Color("#161D36"), rar_col, 6, 2))
		top_hb.add_child(ic_box)
		if tex != null:
			var ic_tr := TextureRect.new()
			ic_tr.texture = tex
			ic_tr.custom_minimum_size = Vector2(48, 48)
			ic_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic_box.add_child(ic_tr)

		var info_vb := VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.add_theme_constant_override("separation", 2)
		top_hb.add_child(info_vb)

		var nm_lbl := Label.new()
		nm_lbl.text = "[%s] %s  Lv.%d" % [mrar, mname, mlv]
		nm_lbl.add_theme_font_size_override("font_size", 15)
		nm_lbl.add_theme_color_override("font_color", COLOR_CRIMSON)
		info_vb.add_child(nm_lbl)

		var meta_lbl := Label.new()
		meta_lbl.text = "%s | พลัง %d%%%s%s" % [cd_str, pm_pct, (" x%d ฮิต" % hits_n if hits_n > 1 else ""), scale_tag]
		meta_lbl.add_theme_font_size_override("font_size", 11)
		meta_lbl.add_theme_color_override("font_color", COLOR_GOLD)
		info_vb.add_child(meta_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = mdesc
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.add_theme_font_size_override("font_size", 12)
		desc_lbl.add_theme_color_override("font_color", COLOR_DARK)
		info_vb.add_child(desc_lbl)

		var btn_up := Button.new()
		btn_up.name = "BtnUpgradeMove_%s" % mid
		btn_up.text = "อัป\n%s$" % UIStyle2499.format_cash_compact(up_cost)
		btn_up.custom_minimum_size = Vector2(76, 48)
		btn_up.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		btn_up.disabled = cur_cash < up_cost
		UIStyle2499.apply_button(btn_up, "gold" if cur_cash >= up_cost else "dark_wood", 12)
		btn_up.pressed.connect(func() -> void:
			var ures: Dictionary = NetworkService.upgrade_combat_move(mid)
			if _active_skills_feedback != null:
				if bool(ures.get("ok", false)):
					_active_skills_feedback.text = "อัปเกรด %s เป็น Lv.%d สำเร็จ!" % [mname, int(ures.get("new_level", mlv + 1))]
					_active_skills_feedback.add_theme_color_override("font_color", COLOR_OK)
				else:
					_active_skills_feedback.text = "Cash ไม่พออัป %s (ต้องใช้ %s$)" % [mname, UIStyle2499.format_cash_compact(up_cost)]
					_active_skills_feedback.add_theme_color_override("font_color", COLOR_WARN)
			_refresh_active_skills_tab()
		)
		top_hb.add_child(btn_up)

		# Equip / Swap row (ช่อง 1, ช่อง 2, ช่อง 3)
		var eq_row := HBoxContainer.new()
		eq_row.add_theme_constant_override("separation", 6)
		outer_vb.add_child(eq_row)
		for s_idx in range(3):
			var btn_eq := Button.new()
			btn_eq.name = "BtnEquipMove_%s_Slot%d" % [mid, s_idx]
			btn_eq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn_eq.custom_minimum_size = Vector2(0, 34)
			var is_slot_unlocked: bool = s_idx < unlocked_slots
			var is_equipped_here: bool = is_slot_unlocked and equipped[s_idx] == mid
			if not is_slot_unlocked:
				btn_eq.text = "ช่อง %d (ล็อก)" % (s_idx + 1)
				btn_eq.disabled = true
				UIStyle2499.apply_button(btn_eq, "dark_wood", 11)
			elif is_equipped_here:
				btn_eq.text = "ติดตั้งช่อง %d ✓" % (s_idx + 1)
				btn_eq.disabled = true
				UIStyle2499.apply_button(btn_eq, "gold", 11)
			else:
				btn_eq.text = "ใส่ช่อง %d" % (s_idx + 1)
				UIStyle2499.apply_button(btn_eq, "blue", 11)
				btn_eq.pressed.connect(func() -> void:
					var eq_res: Dictionary = SaveManager.equip_combat_move(s_idx, mid)
					if _active_skills_feedback != null and bool(eq_res.get("ok", false)):
						_active_skills_feedback.text = "ติดตั้ง [%s] ลงช่อง %d แล้ว!" % [mname, s_idx + 1]
						_active_skills_feedback.add_theme_color_override("font_color", COLOR_OK)
					_refresh_active_skills_tab()
				)
			eq_row.add_child(btn_eq)

