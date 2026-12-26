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

const STAT_KEYS: Array[String] = ["PWR", "DEX", "AGI", "CHA", "LCK", "AURA"]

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


func _ready() -> void:
	_apply_theme()
	_setup_forge_slot_options()
	_build_stat_grid()
	_connect_signals()
	_setup_patch_f_gang_crew_drawer()
	_setup_patch_b_cash_sinks_and_codex()
	_setup_swap_picker_modal()
	_setup_help_buttons()
	refresh_all()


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

	# [?] Help button for อุปกรณ์ / หิ้งพระ
	if equip_title_label != null and equip_title_label.get_parent() != null:
		var ep: Node = equip_title_label.get_parent()
		if ep.get_node_or_null("EquipHeaderRow") == null:
			var idx: int = equip_title_label.get_index()
			var row := HBoxContainer.new()
			row.name = "EquipHeaderRow"
			row.add_theme_constant_override("separation", 8)
			ep.add_child(row)
			ep.move_child(row, idx)
			ep.remove_child(equip_title_label)
			equip_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(equip_title_label)
			var btn_e := Button.new()
			btn_e.name = "BtnHelpEquip"
			btn_e.text = "?"
			btn_e.custom_minimum_size = Vector2(36, 36)
			btn_e.add_theme_font_size_override("font_size", 16)
			_style_button(btn_e, COLOR_GOLD, COLOR_CRIMSON, COLOR_CREAM)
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


func _apply_theme() -> void:
	for card in [avatar_card, evolution_card, skills_card, inspection_card, equipment_card]:
		card.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM_CARD, COLOR_GOLD, 10, 2))

	avatar_stage.add_theme_stylebox_override("panel", _make_box(COLOR_STAGE_BG, COLOR_CRIMSON, 8, 2))
	shards_panel.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM, COLOR_CRIMSON, 8, 2))
	boss_card_modal.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM, COLOR_GOLD, 12, 3))
	gender_change_modal.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM, COLOR_GOLD, 12, 3))

	for title_lbl in [avatar_title_label, evo_title_label, skills_title_label, insp_title_label, equip_title_label, modal_title_label, gender_modal_title_label]:
		title_lbl.add_theme_color_override("font_color", COLOR_CRIMSON)

	avatar_tier_label.add_theme_color_override("font_color", COLOR_GOLD)
	gender_info_label.add_theme_color_override("font_color", COLOR_DARK)
	derived_stats_label.add_theme_color_override("font_color", COLOR_DARK)
	evo_detail_label.add_theme_color_override("font_color", COLOR_DARK)
	pity_label.add_theme_color_override("font_color", COLOR_GOLD)
	roll_status_label.add_theme_color_override("font_color", COLOR_DARK)
	shards_summary_label.add_theme_color_override("font_color", COLOR_CRIMSON)
	forge_slot_label.add_theme_color_override("font_color", COLOR_DARK)
	shards_feedback_label.add_theme_color_override("font_color", COLOR_MUTED)
	inventory_title_label.add_theme_color_override("font_color", COLOR_DARK)
	modal_body_label.add_theme_color_override("font_color", COLOR_DARK)
	gender_modal_body_label.add_theme_color_override("font_color", COLOR_DARK)
	gender_modal_feedback_label.add_theme_color_override("font_color", COLOR_CRIMSON)

	for anim_btn in [btn_anim_idle, btn_anim_walk, btn_anim_shock, btn_anim_weapon]:
		_style_button(anim_btn, COLOR_DARK, COLOR_GOLD, COLOR_CREAM)

	_style_button(btn_custom_face, COLOR_GOLD, COLOR_CRIMSON, COLOR_CREAM)
	_style_button(btn_toggle_hide_face, COLOR_DARK, COLOR_MUTED, COLOR_CREAM)
	_style_button(btn_gender_change, COLOR_CRIMSON, COLOR_GOLD, COLOR_CREAM)
	_style_button(btn_evolve, COLOR_CRIMSON, COLOR_GOLD, COLOR_CREAM)
	_style_button(btn_open_skill_draft, COLOR_CRIMSON, COLOR_GOLD, COLOR_CREAM)
	_style_button(btn_roll_parts, COLOR_GOLD, COLOR_CRIMSON, COLOR_CREAM)
	_style_button(btn_salvage_all_dupes, COLOR_DARK, COLOR_GOLD, COLOR_CREAM)
	_style_button(btn_forge_s, Color("#d97706"), COLOR_CRIMSON, COLOR_CREAM)
	_style_button(btn_forge_legend, Color("#b91c1c"), COLOR_GOLD, COLOR_CREAM)
	_style_button(btn_forge_mythic, Color("#7e22ce"), Color("#fbbf24"), COLOR_CREAM)
	_style_button(btn_cancel_boss_card, COLOR_DARK, COLOR_MUTED, COLOR_CREAM)
	_style_button(btn_confirm_boss_card, COLOR_CRIMSON, COLOR_GOLD, COLOR_CREAM)
	_style_button(btn_cancel_gender_change, COLOR_DARK, COLOR_MUTED, COLOR_CREAM)
	for g_btn in [btn_pick_male, btn_pick_female, btn_pick_queen, btn_pick_tomdee]:
		_style_button(g_btn, COLOR_DARK, COLOR_GOLD, COLOR_CREAM)

	# Thumb-friendly mobile sizing for main CTAs
	for big_btn in [btn_evolve, btn_open_skill_draft, btn_roll_parts]:
		big_btn.custom_minimum_size = Vector2(0, 52)
		big_btn.add_theme_font_size_override("font_size", 17)
	for med_btn in [btn_salvage_all_dupes, btn_forge_s, btn_forge_legend, btn_forge_mythic]:
		med_btn.custom_minimum_size = Vector2(0, 48)
		med_btn.add_theme_font_size_override("font_size", 15)


func _make_box(bg: Color, border: Color, radius: int, border_w: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_corner_radius_all(radius)
	box.set_border_width_all(border_w)
	box.content_margin_left = 8
	box.content_margin_right = 8
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	return box


func _style_button(btn: Button, bg: Color, border: Color, text_col: Color) -> void:
	btn.add_theme_stylebox_override("normal", _make_box(bg, border, 8, 2))
	btn.add_theme_stylebox_override("hover", _make_box(bg.lightened(0.12), border, 8, 2))
	btn.add_theme_stylebox_override("pressed", _make_box(bg.darkened(0.12), border, 8, 2))
	btn.add_theme_stylebox_override("disabled", _make_box(COLOR_MUTED, COLOR_DARK, 8, 1))
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)
	btn.add_theme_color_override("font_disabled_color", COLOR_CREAM_CARD)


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
	EventBus.stat_mastery_leveled_up.connect(func(_k: String, _lv: int, _v: int) -> void:
		_refresh_avatar_and_stats()
		_refresh_patch_b_cash_sinks()
	)


func refresh_all() -> void:
	_refresh_avatar_and_stats()
	_update_custom_face_buttons()
	_refresh_evolution()
	_refresh_skills_and_combos()
	_refresh_inspection_roll()
	_refresh_equipment_and_inventory()


func _refresh_avatar_and_stats() -> void:
	var st: Dictionary = SaveManager.state
	var tier_num: int = int(st.get("tier", 1))
	var lv_num: int = int(st.get("level", 1))
	var tier_data: Dictionary = ConfigManager.get_tier_data(tier_num)
	var occ_info: Dictionary = SaveManager.get_current_occupation_info()
	var occ_tag: String = ""if bool(occ_info.get("is_secret", false)) else ""
	var occ_label: String = str(occ_info.get("name", "")) if not str(occ_info.get("id", "")).is_empty() else "ยังไม่สุ่มอาชีพ"
	avatar_tier_label.text = "Lv.%d • ขั้น %d: %s  |  %s%s" % [lv_num, tier_num, str(tier_data.get("name", "")), occ_tag, occ_label]

	var gender_id: String = str(st.get("gender", "male"))
	var gender_data: Dictionary = ConfigManager.get_gender_data(gender_id)
	var g_name: String = str(gender_data.get("name", gender_id))
	var ticket_gems: int = ConfigManager.get_gender_change_ticket_gems()
	gender_info_label.text = "เพศปัจจุบัน: %s (%s)" % [g_name, str(gender_data.get("label", ""))]
	btn_gender_change.text = "ตั๋วแปลงโฉม 2499 (%d Gems)"% ticket_gems

	if kunio_avatar != null and kunio_avatar.has_method("apply_from_state"):
		kunio_avatar.call("apply_from_state", st)

	var stats: Dictionary = SaveManager.computed_stats
	for stat_key in STAT_KEYS:
		var m: Dictionary = SaveManager.get_stat_mastery(stat_key)
		var slv: int = int(m.get("level", 1))
		var sexp: int = int(m.get("exp", 0))
		var sreq: int = maxi(int(m.get("exp_to_next", 60)), 1)
		var smult: int = SaveManager.get_stat_milestone_multiplier(stat_key)
		var total_int: int = int(stats.get(stat_key, slv))
		if _stat_value_labels.has(stat_key):
			var lbl: Label = _stat_value_labels[stat_key]
			lbl.text = "%s %d" % [stat_key, total_int]
		if _stat_effect_labels.has(stat_key):
			var pair: Dictionary = _stat_effect_labels[stat_key] as Dictionary
			var title_lbl: Label = pair.get("title", null) as Label
			var eff_lbl: Label = pair.get("effect", null) as Label
			if title_lbl != null:
				var m_tag: String = " [x%d!]" % smult if smult > 1 else ""
				title_lbl.text = "Lv.%d (%d/%d)%s" % [slv, sexp, sreq, m_tag]
				title_lbl.add_theme_color_override("font_color", COLOR_GOLD if smult > 1 else COLOR_MUTED)
			if eff_lbl != null:
				eff_lbl.text = SaveManager.get_stat_effect_summary(stat_key)
		if _stat_exp_bars.has(stat_key):
			var bar: ProgressBar = _stat_exp_bars[stat_key] as ProgressBar
			if bar != null:
				bar.max_value = float(sreq)
				bar.value = clampf(float(sexp), 0.0, float(sreq))

	var drop_pct: float = float(stats.get("item_drop_rate", 0.01)) * 100.0
	var min_pct: float = float(ConfigManager.get_constant("steal_item_drop_rate_min", 0.01)) * 100.0
	var max_pct: float = float(ConfigManager.get_constant("steal_item_drop_rate_max", 0.10)) * 100.0
	var steal_cd: float = float(stats.get("steal_cooldown_sec", float(tier_data.get("steal_cooldown_sec", 60.0))))
	var max_hp_val: int = SaveManager.get_player_max_hp()
	derived_stats_label.text = "HP สูงสุด: %d  |  ดรอปไอเทม: %.2f%% (%.0f%%–%.0f%%)  |  CD ล้วง: %.1f วิ" % [
		max_hp_val,
		drop_pct,
		min_pct,
		max_pct,
		steal_cd,
	]


func _refresh_evolution() -> void:
	var evo: Dictionary = SaveManager.get_evolution_status()
	if bool(evo.get("is_max", false)):
		evo_detail_label.text = "คุณก้าวสู่จุดสูงสุดแล้ว! ขั้น %d: เจ้าพ่อระดับตำนาน (ปลดล็อกออร่าทอง + บอดี้การ์ด + ช็อตซูมอาชีพขั้น 6 + 6 ช่องร่างกาย)" % int(evo.get("cur_tier", 6))
		btn_evolve.text = "ระดับสูงสุดแล้ว (MAX TIER 6)"
		btn_evolve.disabled = true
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
	var promo_s: int = int(evo.get("first_promo_guarantee_s", 0))

	var lv_mark: String = "[ผ่าน]" if has_level else "[ยังไม่ครบ]"
	var cash_mark: String = "[ผ่าน]" if has_cash else "[ยังไม่ครบ]"
	var paid_line: String = "\n• สิทธิ์พิเศษ: บังคับใช้ บัตรเจ้าพ่อ (Paid Only)" if unlock_type == "paid_only" else "\n• สิทธิ์เลื่อนขั้น: ฟรี (Free)"
	var reward_line: String = ""
	if promo_s > 0:
		reward_line = "\n• การันตีเลื่อนขั้นครั้งแรก: อุปกรณ์เกรด S x%d ชิ้น (ไม่การันตี Legend/Mythic)" % promo_s
	if next_tier == 2:
		reward_line += " + ปลดล็อกช่องรอยสัก (Tattoo)"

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

	if unlock_type == "paid_only":
		btn_evolve.text = "เลื่อนขั้นเป็น ขั้น %d (ต้องซื้อบัตรเจ้าพ่อ)" % next_tier
		btn_evolve.disabled = not (has_level and has_cash)
	else:
		btn_evolve.text = "เลื่อนขั้นเป็น ขั้น %d (%s)" % [next_tier, next_name]
		btn_evolve.disabled = not (has_level and has_cash)


func _refresh_inspection_roll() -> void:
	for child in body_parts_list.get_children():
		child.queue_free()

	var pity_cfg: Dictionary = ConfigManager.get_pity_config()
	var pity_a: int = int(pity_cfg.get("guarantee_A_plus", 20))
	var pity_s: int = int(pity_cfg.get("guarantee_S_plus", 50))
	var pity_cur: int = int(SaveManager.state.get("pity_counter", 0))
	var to_a: int = pity_cur % pity_a if pity_a > 0 else 0
	pity_label.text = "Pity: %d/%d (A+) | %d/%d (S+)" % [to_a, pity_a, pity_cur, pity_s]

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

		var row_panel := PanelContainer.new()
		var bg_col: Color = COLOR_CREAM if is_unlocked else Color("#e5e7eb")
		row_panel.add_theme_stylebox_override("panel", _make_box(bg_col, COLOR_GOLD if is_unlocked else COLOR_MUTED, 6, 1))
		body_parts_list.add_child(row_panel)

		var row_margin := MarginContainer.new()
		for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
			row_margin.add_theme_constant_override(side, 6)
		row_panel.add_child(row_margin)

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 8)
		row_margin.add_child(hbox)

		var raw_part: Variant = body_parts_dict.get(slot_id, null)
		var has_part: bool = raw_part != null and raw_part is Dictionary and not (raw_part as Dictionary).is_empty()
		var part_data: Dictionary = raw_part as Dictionary if has_part else {}
		var rarity: String = str(part_data.get("rarity", "C"))
		var bonus_pct: float = float(part_data.get("bonus_pct", 0.0))
		var is_locked: bool = bool(part_data.get("locked", false))

		var badge := Label.new()
		badge.custom_minimum_size = Vector2(58, 28)
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		badge.add_theme_font_size_override("font_size", 12)
		if is_unlocked and has_part:
			badge.text = "[%s]" % rarity
			badge.add_theme_color_override("font_color", ConfigManager.get_rarity_color(rarity))
		elif is_unlocked and not has_part:
			badge.text = "[ว่าง]"
			badge.add_theme_color_override("font_color", COLOR_MUTED)
		else:
			badge.text = "[ล็อกขั้น]"
			badge.add_theme_color_override("font_color", COLOR_MUTED)
		hbox.add_child(badge)

		var info_lbl := Label.new()
		info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_lbl.add_theme_font_size_override("font_size", 13)
		if is_unlocked and has_part:
			var part_name: String = str(part_data.get("name", ""))
			var bonus_int: int = maxi(int(round(bonus_pct)), 1)
			if not part_name.is_empty():
				info_lbl.text = "%s: %s (%s +%d)" % [slot_name, part_name, stat_key, bonus_int]
			else:
				info_lbl.text = "%s (%s +%d)" % [slot_name, stat_key, bonus_int]
			info_lbl.add_theme_color_override("font_color", COLOR_DARK)
		elif is_unlocked and not has_part:
			info_lbl.text = "%s (%s) — ยังไม่มี (สุ่มตรวจเพื่อรับ)" % [slot_name, stat_key]
			info_lbl.add_theme_color_override("font_color", COLOR_MUTED)
		else:
			info_lbl.text = "%s (%s) — เลื่อนขั้นเพื่อปลดล็อก" % [slot_name, stat_key]
			info_lbl.add_theme_color_override("font_color", COLOR_MUTED)
		hbox.add_child(info_lbl)

		var lock_btn := Button.new()
		lock_btn.custom_minimum_size = Vector2(78, 30)
		lock_btn.add_theme_font_size_override("font_size", 12)
		if is_unlocked and has_part:
			lock_btn.text = "[ล็อก] ล็อค" if is_locked else "[เปิด] ปลด"
			_style_button(
				lock_btn,
				COLOR_CRIMSON if is_locked else COLOR_DARK,
				COLOR_GOLD,
				COLOR_CREAM
			)
			lock_btn.pressed.connect(_on_toggle_lock_pressed.bind(slot_id))
		else:
			lock_btn.text = "ปิด"
			lock_btn.disabled = true
			_style_button(lock_btn, COLOR_MUTED, COLOR_DARK, COLOR_CREAM_CARD)
		hbox.add_child(lock_btn)

	var locked_count: int = SaveManager.get_locked_body_part_count()
	var reroll_cost: int = SaveManager.get_current_reroll_cost()
	var all_locked: bool = locked_count >= unlocked_ids.size()
	var cur_gems: int = int(SaveManager.state.get("gems", 0))

	if all_locked:
		roll_status_label.text = "ล็อคครบทุกช่องที่เปิดอยู่แล้ว — กรุณาปลดล็อคอย่างน้อย 1 ช่องก่อนสุ่ม"
		roll_status_label.add_theme_color_override("font_color", COLOR_WARN)
		btn_roll_parts.text = "ปลดล็อคอย่างน้อย 1 ช่องเพื่อสุ่ม"
		btn_roll_parts.disabled = true
	else:
		roll_status_label.text = "ปลดล็อก %d/6 ช่อง | ล็อคอยู่ %d ช่อง | ค่ารีโรล %d Gems (มี %d Gems)" % [
			unlocked_ids.size(),
			locked_count,
			reroll_cost,
			cur_gems,
		]
		roll_status_label.add_theme_color_override("font_color", COLOR_OK if cur_gems >= reroll_cost else COLOR_WARN)
		btn_roll_parts.text = "สุ่มตรวจร่างกาย (ใช้ %d Gems)" % reroll_cost
		btn_roll_parts.disabled = cur_gems < reroll_cost


func _refresh_equipment_and_inventory() -> void:
	for child in equip_slots_list.get_children():
		child.queue_free()
	for child in inventory_list.get_children():
		child.queue_free()

	var max_slots: int = ConfigManager.get_max_equipped_slots()
	var equipped_list: Array[Dictionary] = SaveManager.get_equipped_items_list()
	var equipped_map: Dictionary = SaveManager.state.get("equipment", {})
	equip_title_label.text = "อุปกรณ์สวมใส่ (%d / %d ช่อง — เลือกได้ 3 จาก 4 หมวด)"% [equipped_list.size(), max_slots]

	# Top bar: 3 Active Loadout Slots (tap to unequip)
	var active_row := HBoxContainer.new()
	active_row.add_theme_constant_override("separation", 6)
	equip_slots_list.add_child(active_row)

	for slot_idx in range(max_slots):
		var slot_card := PanelContainer.new()
		slot_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var has_item: bool = slot_idx < equipped_list.size()
		var border_c: Color = COLOR_MUTED
		if has_item:
			var r_str: String = str(equipped_list[slot_idx].get("rarity", "C"))
			border_c = ConfigManager.get_rarity_color(r_str)
		slot_card.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM, border_c, 8, 2))
		active_row.add_child(slot_card)

		var sm := MarginContainer.new()
		for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
			sm.add_theme_constant_override(side, 6)
		slot_card.add_child(sm)

		var sv := VBoxContainer.new()
		sv.add_theme_constant_override("separation", 3)
		sm.add_child(sv)

		if has_item:
			var eq_item: Dictionary = equipped_list[slot_idx]
			var cat_id: String = str(eq_item.get("category", eq_item.get("slot_id", "weapon")))
			var rar: String = str(eq_item.get("rarity", "C"))
			var icon: String = ConfigManager.get_equipment_category_icon(cat_id)
			var hdr := Label.new()
			hdr.text = "%s [%s]" % [icon, rar]
			hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			hdr.add_theme_font_size_override("font_size", 11)
			hdr.add_theme_color_override("font_color", ConfigManager.get_rarity_color(rar).darkened(0.2))
			sv.add_child(hdr)

			var eq_tex: Texture2D = _load_item_icon_texture(eq_item)
			if eq_tex != null:
				var icon_rect := TextureRect.new()
				icon_rect.texture = eq_tex
				icon_rect.custom_minimum_size = Vector2(56, 56)
				icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				icon_rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
				sv.add_child(icon_rect)

			var nm := Label.new()
			nm.text = str(eq_item.get("name_th", eq_item.get("name", "")))
			nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			nm.add_theme_font_size_override("font_size", 11)
			nm.add_theme_color_override("font_color", COLOR_DARK)
			sv.add_child(nm)

			var btn_un := Button.new()
			btn_un.text = "ถอด"
			btn_un.custom_minimum_size = Vector2(0, 26)
			btn_un.add_theme_font_size_override("font_size", 10)
			_style_button(btn_un, COLOR_DARK, COLOR_GOLD, COLOR_CREAM)
			btn_un.pressed.connect(_on_unequip_slot_pressed.bind(cat_id))
			sv.add_child(btn_un)
		else:
			var empty_slot_lbl := Label.new()
			empty_slot_lbl.text = "ช่อง %d\n(ว่าง)\nแตะใส่ด้านล่าง" % (slot_idx + 1)
			empty_slot_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			empty_slot_lbl.add_theme_font_size_override("font_size", 11)
			empty_slot_lbl.add_theme_color_override("font_color", COLOR_MUTED)
			sv.add_child(empty_slot_lbl)

	# Live Stat + Active Passives Summary
	var passive_lines: PackedStringArray = PackedStringArray()
	for eq_item in equipped_list:
		var pdesc: String = str(eq_item.get("passive_desc_th", "")).strip_edges()
		if not pdesc.is_empty():
			passive_lines.append("• %s: %s" % [str(eq_item.get("name_th", eq_item.get("name", ""))), pdesc])
	var altar_pct: float = SaveManager.get_amulet_altar_bonus_pct() * 100.0
	var summary_panel := PanelContainer.new()
	summary_panel.add_theme_stylebox_override("panel", _make_box(Color("#fef9ee"), COLOR_GOLD, 6, 1))
	equip_slots_list.add_child(summary_panel)
	var sum_m := MarginContainer.new()
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		sum_m.add_theme_constant_override(side, 6)
	summary_panel.add_child(sum_m)
	var sum_lbl := Label.new()
	sum_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sum_lbl.add_theme_font_size_override("font_size", 11)
	sum_lbl.add_theme_color_override("font_color", COLOR_DARK)
	var p_body: String = "\n".join(passive_lines) if not passive_lines.is_empty() else "ยังไม่มีเอฟเฟกต์พิเศษ (สวมใส่ไอเทมจาก 4 หมวดด้านล่าง)"
	sum_lbl.text = "พุทธคุณ & สกิลติดตัวที่ทำงานอยู่ (หิ้งพระ +%.0f%% All-Stat):\n%s"% [altar_pct, p_body]
	sum_m.add_child(sum_lbl)

	# 4 Category Tabs below Active Slots
	var tabs_row := HBoxContainer.new()
	tabs_row.add_theme_constant_override("separation", 4)
	equip_slots_list.add_child(tabs_row)
	for cat_def in ConfigManager.get_equipment_categories():
		var cid: String = str(cat_def.get("id", "weapon"))
		var tab_btn := Button.new()
		tab_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab_btn.custom_minimum_size = Vector2(0, 32)
		tab_btn.add_theme_font_size_override("font_size", 11)
		tab_btn.text = "%s %s" % [str(cat_def.get("icon", "")), str(cat_def.get("name", cid))]
		if cid == _selected_equip_category:
			_style_button(tab_btn, COLOR_CRIMSON, COLOR_GOLD, COLOR_CREAM)
		else:
			_style_button(tab_btn, COLOR_DARK, COLOR_MUTED, COLOR_CREAM_CARD)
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
			var item_d: Dictionary = item_entry as Dictionary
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
		empty_lbl.text = "ยังไม่มีไอเทมในหมวด%s (ล้วงกระเป๋า / ตีซอย / หลอม Shard เพื่อสุ่มรับ)" % _slot_short_name(_selected_equip_category)
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.add_theme_font_size_override("font_size", 12)
		empty_lbl.add_theme_color_override("font_color", COLOR_MUTED)
		inventory_list.add_child(empty_lbl)
		return

	for item in filtered:
		var uid: String = str(item.get("uid", ""))
		var cat_id: String = ConfigManager.normalize_equipment_category(str(item.get("category", item.get("slot_id", ""))))
		var rarity: String = str(item.get("rarity", "C"))
		var item_name: String = str(item.get("name_th", item.get("name", "")))
		var equipped_entry: Dictionary = equipped_map.get(cat_id, {})
		var is_equipped: bool = str(equipped_entry.get("uid", "")) == uid
		var is_dupe: bool = SaveManager.is_duplicate_inventory_item(uid)

		var item_panel := PanelContainer.new()
		var border_col: Color = ConfigManager.get_rarity_color(rarity)
		item_panel.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM, border_col, 6, 2))
		inventory_list.add_child(item_panel)

		var item_margin := MarginContainer.new()
		for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
			item_margin.add_theme_constant_override(side, 6)
		item_panel.add_child(item_margin)

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 6)
		item_margin.add_child(hbox)

		var item_tex: Texture2D = _load_item_icon_texture(item)
		if item_tex != null:
			var icon_rect := TextureRect.new()
			icon_rect.texture = item_tex
			icon_rect.custom_minimum_size = Vector2(52, 52)
			icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			hbox.add_child(icon_rect)

		var dupe_tag: String = " [ซ้ำ]" if is_dupe else ""
		var pdesc: String = str(item.get("passive_desc_th", "")).strip_edges()
		var p_line: String = ("\n %s"% pdesc) if not pdesc.is_empty() else ""
		var info_lbl := Label.new()
		info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info_lbl.add_theme_font_size_override("font_size", 12)
		info_lbl.text = "[%s] %s%s\n%s%s" % [
			rarity,
			item_name,
			dupe_tag,
			_format_mod_summary(item.get("mod", item.get("stats", {}))),
			p_line,
		]
		info_lbl.add_theme_color_override("font_color", COLOR_DARK)
		hbox.add_child(info_lbl)

		var equip_btn := Button.new()
		equip_btn.custom_minimum_size = Vector2(96, 48)
		equip_btn.add_theme_font_size_override("font_size", 16)
		if is_equipped:
			equip_btn.text = "ใส่อยู่"
			equip_btn.disabled = true
			_style_button(equip_btn, COLOR_OK, COLOR_GOLD, COLOR_CREAM)
		else:
			equip_btn.text = "สวมใส่"
			_style_button(equip_btn, COLOR_CRIMSON, COLOR_GOLD, COLOR_CREAM)
			equip_btn.pressed.connect(_on_equip_item_pressed.bind(uid))
		hbox.add_child(equip_btn)

		if not is_equipped and not ConfigManager.get_duplicate_salvage_reward(rarity).is_empty():
			var salvage_btn := Button.new()
			salvage_btn.custom_minimum_size = Vector2(72, 48)
			salvage_btn.add_theme_font_size_override("font_size", 15)
			salvage_btn.text = "ย่อย"
			_style_button(salvage_btn, COLOR_DARK, COLOR_GOLD, COLOR_CREAM)
			salvage_btn.pressed.connect(_on_salvage_item_pressed.bind(uid))
			hbox.add_child(salvage_btn)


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
	var evo: Dictionary = SaveManager.get_evolution_status()
	if bool(evo.get("ready_for_paid_modal", false)):
		boss_card_overlay.visible = true
		return
	var res: Dictionary = SaveManager.evolve_next_tier(false)
	if bool(res.get("ok", false)):
		if kunio_avatar != null and kunio_avatar.has_method("play_raise_weapon"):
			kunio_avatar.call("play_raise_weapon")
		refresh_all()


func _on_cancel_boss_card_pressed() -> void:
	boss_card_overlay.visible = false


func _on_confirm_boss_card_pressed() -> void:
	boss_card_overlay.visible = false
	var res: Dictionary = SaveManager.evolve_next_tier(true)
	if bool(res.get("ok", false)):
		if kunio_avatar != null and kunio_avatar.has_method("play_raise_weapon"):
			kunio_avatar.call("play_raise_weapon")
		refresh_all()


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
		var best_r: String = "C"
		var rank_map: Dictionary = {"C": 0, "B": 1, "A": 2, "S": 3, "LEGEND": 4, "MYTHIC": 5}
		var parts_summary: PackedStringArray = PackedStringArray()
		for sid in rolled.keys():
			var pd: Dictionary = rolled[sid] as Dictionary
			var pr: String = str(pd.get("rarity", "C")).to_upper()
			if int(rank_map.get(pr, 0)) > int(rank_map.get(best_r, 0)):
				best_r = pr
			var stat_k: String = ConfigManager.get_body_part_stat_key(str(sid))
			var b_int: int = maxi(int(round(float(pd.get("bonus_pct", 0.0)))), 1)
			parts_summary.append("[%s] %s +%d %s" % [pr, str(sid), b_int, stat_k])
		var vfx: Node = get_node_or_null("/root/VfxManager")
		if vfx != null and vfx.has_method("open_reveal_cutscene") and not rolled.is_empty():
			vfx.call("open_reveal_cutscene", {
				"source": "body_reroll",
				"rarity": best_r,
				"title": "สุ่มตรวจร่างกาย 2499!%s" % (" (Pity %s!)" % pity_hit if not pity_hit.is_empty() else ""),
				"detail": " | ".join(parts_summary),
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


func _on_equip_item_pressed(item_uid: String) -> void:
	var res: Dictionary = NetworkService.equip_item(item_uid)
	if bool(res.get("ok", false)):
		if kunio_avatar != null and kunio_avatar.has_method("play_raise_weapon"):
			kunio_avatar.call("play_raise_weapon")
		refresh_all()
	elif str(res.get("reason", "")) == "slots_full":
		_open_swap_picker(item_uid, res.get("item", {}) as Dictionary)


func _on_unequip_slot_pressed(slot_id: String) -> void:
	NetworkService.unequip_category(slot_id)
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
	_refresh_avatar_and_stats()
	_refresh_inspection_roll()


func _on_equipment_changed(_equipment: Dictionary) -> void:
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
		btn_open_skill_draft.text = "เลือกสกิลฟรี! (คงเหลือ %d สิทธิ์ — 3 ใบเลือก 1)"% pending_free
		_style_button(btn_open_skill_draft, COLOR_OK, Color("#f59e0b"), COLOR_CREAM)
	else:
		btn_open_skill_draft.text = "เลือก / ล็อค / รีโรลสกิล (ล็อค %d • %d Gems)" % [
			SaveManager.get_locked_skill_count(),
			SaveManager.get_skill_reroll_cost(),
		]
		_style_button(btn_open_skill_draft, COLOR_CRIMSON, COLOR_GOLD, COLOR_CREAM)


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
	var s_cnt: int = int(shards.get("S", 0))
	var l_cnt: int = int(shards.get("LEGEND", 0))
	var m_cnt: int = int(shards.get("MYTHIC", 0))
	var cur_cash: int = int(SaveManager.state.get("cash", 0))
	shards_summary_label.text = "เศษ Shard: S %d | LEGEND %d | MYTHIC %d" % [s_cnt, l_cnt, m_cnt]
	_ensure_shard_icons_row()

	var rec_s: Dictionary = ConfigManager.get_shard_craft_recipe("S")
	var rec_l: Dictionary = ConfigManager.get_shard_craft_recipe("LEGEND")
	var rec_m: Dictionary = ConfigManager.get_shard_craft_recipe("MYTHIC")
	var need_s: int = int(rec_s.get("shards_req", rec_s.get("shards_required", 30)))
	var cash_s: int = int(rec_s.get("cash_fee", 50000))
	var need_l: int = int(rec_l.get("shards_req", rec_l.get("shards_required", 50)))
	var cash_l: int = int(rec_l.get("cash_fee", 250000))
	var need_m: int = int(rec_m.get("shards_req", rec_m.get("shards_required", 100)))
	var cash_m: int = int(rec_m.get("cash_fee", 1000000))

	btn_forge_s.text = "หลอม S (%d/%d • %dk)" % [s_cnt, need_s, int(cash_s / 1000)]
	btn_forge_s.disabled = s_cnt < need_s or cur_cash < cash_s
	btn_forge_legend.text = "หลอม L (%d/%d • %dk)" % [l_cnt, need_l, int(cash_l / 1000)]
	btn_forge_legend.disabled = l_cnt < need_l or cur_cash < cash_l
	btn_forge_mythic.text = "หลอม M (%d/%d • %.1fM)" % [m_cnt, need_m, float(cash_m) / 1000000.0]
	btn_forge_mythic.disabled = m_cnt < need_m or cur_cash < cash_m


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
		shards_feedback_label.text = str(res.get("reason", "ย่อยไม่สำเร็จ"))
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
		shards_feedback_label.text = str(res.get("reason", "หลอมไม่สำเร็จ"))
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

	var header := Label.new()
	header.text = "เผาเงินเกม (Cash Sinks) & สมุดสะสม Codex"
	header.add_theme_font_size_override("font_size", 15)
	header.add_theme_color_override("font_color", COLOR_CRIMSON)
	vbox.add_child(header)

	var btn_codex := Button.new()
	btn_codex.text = "สมุดสะสม / หิ้งพระ 2499 (โบนัสถาวร)"
	btn_codex.custom_minimum_size = Vector2(0, 38)
	_style_button(btn_codex, COLOR_CRIMSON, COLOR_GOLD, COLOR_CREAM)
	btn_codex.pressed.connect(func() -> void:
		if _codex_panel != null and _codex_panel.has_method("open_panel"):
			_codex_panel.call("open_panel")
	)
	vbox.add_child(btn_codex)

	_patch_b_box = VBoxContainer.new()
	_patch_b_box.add_theme_constant_override("separation", 6)
	vbox.add_child(_patch_b_box)

	_patch_b_feedback = Label.new()
	_patch_b_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_patch_b_feedback.add_theme_font_size_override("font_size", 12)
	_patch_b_feedback.add_theme_color_override("font_color", COLOR_OK)
	vbox.add_child(_patch_b_feedback)

	EventBus.cash_sinks_updated.connect(_refresh_patch_b_cash_sinks)
	_refresh_patch_b_cash_sinks()


func _refresh_patch_b_cash_sinks() -> void:
	if _patch_b_box == null:
		return
	for ch in _patch_b_box.get_children():
		ch.queue_free()

	# 1. Stat training (6 base stats — integer +1 per level & Stat Mastery EXP)
	var t_lbl := Label.new()
	t_lbl.text = "ฝึก Stat (+1 หน่วย/เลเวล • ราคา x1.4) + เก็บ EXP จากการเล่น"
	t_lbl.add_theme_font_size_override("font_size", 12)
	t_lbl.add_theme_color_override("font_color", COLOR_GOLD)
	_patch_b_box.add_child(t_lbl)

	var t_grid := GridContainer.new()
	t_grid.columns = 2
	t_grid.add_theme_constant_override("h_separation", 6)
	t_grid.add_theme_constant_override("v_separation", 6)
	_patch_b_box.add_child(t_grid)
	for skey in STAT_KEYS:
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var m: Dictionary = SaveManager.get_stat_mastery(skey)
		var slv: int = int(m.get("level", 1))
		var sexp: int = int(m.get("exp", 0))
		var sreq: int = int(m.get("exp_to_next", 60))
		var sval: int = int(SaveManager.computed_stats.get(skey, slv))
		var cost: int = SaveManager.get_stat_training_cost(skey)
		btn.text = "%s %d • Lv.%d (+1)\nEXP %d/%d | %d$" % [skey, sval, slv, sexp, sreq, cost]
		btn.tooltip_text = SaveManager.get_stat_effect_summary(skey)
		btn.add_theme_font_size_override("font_size", 11)
		_style_button(btn, COLOR_DARK, COLOR_GOLD, COLOR_CREAM)
		btn.pressed.connect(func() -> void:
			var res: Dictionary = NetworkService.train_stat(skey)
			if bool(res.get("ok", false)):
				_patch_b_feedback.text = "อัป %s +1! (รวม %d • Lv.%d) -%d Cash" % [skey, int(res.get("total_value", sval + 1)), int(res.get("stat_level", slv + 1)), int(res.get("cost_paid", 0))]
			else:
				_patch_b_feedback.text = "Cash ไม่พออัป %s (ต้องใช้ %d)" % [skey, int(res.get("cost", cost))]
			_refresh_patch_b_cash_sinks()
		)
		t_grid.add_child(btn)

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
			_style_button(btn_rep, COLOR_WARN, COLOR_GOLD, COLOR_CREAM)
			btn_rep.pressed.connect(func() -> void:
				var res: Dictionary = SaveManager.repair_turf_business(bid)
				_patch_b_feedback.text = "ซ่อมร้านเรียบร้อย!" if bool(res.get("ok", false)) else "Cash ไม่พอซ่อมร้าน"
				_refresh_patch_b_cash_sinks()
			)
			row.add_child(btn_rep)

		var btn_up := Button.new()
		btn_up.text = "อัป (%d$)" % up_cost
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


# --- Patch F: 5-Member Gang Crew Drawer ("มินิแก๊งลูกน้อง 5 สาย") & Lv.10/25/50 x2 Milestones ---

var _crew_drawer_card: PanelContainer = null
var _crew_list_box: VBoxContainer = null
var _crew_feedback_lbl: Label = null
var _crew_drawer_expanded: bool = true
var _btn_toggle_crew: Button = null


func _setup_patch_f_gang_crew_drawer() -> void:
	var parent_vbox: Node = avatar_card.get_parent()
	if parent_vbox == null:
		return

	_crew_drawer_card = PanelContainer.new()
	_crew_drawer_card.name = "GangCrewCard"
	_crew_drawer_card.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM_CARD, COLOR_CRIMSON, 10, 2))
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

	var hdr := Label.new()
	hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.text = "มินิแก๊งลูกน้อง 5 สาย (Lv.10/25/50 = x2 ถาวร!)"
	hdr.add_theme_font_size_override("font_size", 14)
	hdr.add_theme_color_override("font_color", COLOR_CRIMSON)
	hdr_row.add_child(hdr)

	_btn_toggle_crew = Button.new()
	_btn_toggle_crew.text = "ย่อ"
	_btn_toggle_crew.custom_minimum_size = Vector2(54, 26)
	_btn_toggle_crew.add_theme_font_size_override("font_size", 11)
	_style_button(_btn_toggle_crew, COLOR_DARK, COLOR_GOLD, COLOR_CREAM)
	_btn_toggle_crew.pressed.connect(func() -> void:
		_crew_drawer_expanded = not _crew_drawer_expanded
		_crew_list_box.visible = _crew_drawer_expanded
		_btn_toggle_crew.text = "ย่อ" if _crew_drawer_expanded else "เปิด"
	)
	hdr_row.add_child(_btn_toggle_crew)

	_crew_list_box = VBoxContainer.new()
	_crew_list_box.add_theme_constant_override("separation", 5)
	vbox.add_child(_crew_list_box)

	_crew_feedback_lbl = Label.new()
	_crew_feedback_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_crew_feedback_lbl.add_theme_font_size_override("font_size", 11)
	_crew_feedback_lbl.add_theme_color_override("font_color", COLOR_OK)
	vbox.add_child(_crew_feedback_lbl)

	EventBus.gang_crew_changed.connect(func(_c: Dictionary) -> void: _refresh_gang_crew_drawer())
	EventBus.currency_changed.connect(func(_c: int, _g: int) -> void: _refresh_gang_crew_drawer())
	_refresh_gang_crew_drawer()


func _refresh_gang_crew_drawer() -> void:
	if _crew_list_box == null:
		return
	for ch in _crew_list_box.get_children():
		ch.queue_free()

	var cur_cash: int = int(SaveManager.state.get("cash", 0))
	for info in SaveManager.get_all_crew_summary():
		var cid: String = str(info.get("id", ""))
		var cname: String = str(info.get("name", cid))
		var lv: int = int(info.get("level", 0))
		var mult: int = int(info.get("milestone_mult", 1))
		var next_m: int = int(info.get("next_milestone", 10))
		var cost: int = int(info.get("upgrade_cost", 300))
		var tint_col: Color = Color(str(info.get("tint", "#f59e0b")))

		var row_card := PanelContainer.new()
		row_card.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM, tint_col if lv > 0 else COLOR_MUTED, 6, 2 if mult > 1 else 1))
		_crew_list_box.add_child(row_card)

		var rm := MarginContainer.new()
		for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
			rm.add_theme_constant_override(side, 6)
		row_card.add_child(rm)

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 6)
		rm.add_child(hbox)

		var tag_box := PanelContainer.new()
		tag_box.custom_minimum_size = Vector2(52, 38)
		tag_box.add_theme_stylebox_override("panel", _make_box(tint_col if lv > 0 else COLOR_MUTED, COLOR_DARK, 6, 1))
		var tag_lbl := Label.new()
		tag_lbl.text = "%s\nLv.%d" % [str(info.get("short_tag", "แก๊ง")), lv]
		tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tag_lbl.add_theme_font_size_override("font_size", 10)
		tag_lbl.add_theme_color_override("font_color", COLOR_CREAM)
		tag_box.add_child(tag_lbl)
		hbox.add_child(tag_box)

		var mult_tag: String = " [x%d!]" % mult if mult > 1 else ""
		var next_tag: String = " (ขั้นทองถัดไป Lv.%d)" % next_m if next_m > 0 else " (MAX ขั้นทอง x8!)"
		var info_lbl := Label.new()
		info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info_lbl.add_theme_font_size_override("font_size", 11)
		info_lbl.add_theme_color_override("font_color", COLOR_DARK)
		info_lbl.text = "%s%s — %s\n%s" % [cname, mult_tag, _format_crew_effect_text(info), str(info.get("desc", "")) + next_tag]
		hbox.add_child(info_lbl)

		var btn_up := Button.new()
		btn_up.custom_minimum_size = Vector2(86, 38)
		btn_up.add_theme_font_size_override("font_size", 11)
		btn_up.text = ("จ้าง\n%d$" % cost) if lv == 0 else ("+1 Lv\n%d$" % cost)
		btn_up.disabled = cur_cash < cost
		_style_button(btn_up, COLOR_CRIMSON if lv == 0 else COLOR_GOLD, COLOR_DARK, COLOR_CREAM)
		btn_up.pressed.connect(func() -> void:
			var res: Dictionary = NetworkService.upgrade_crew_member(cid)
			if bool(res.get("ok", false)):
				var m_hit: int = int(res.get("milestone_hit", 0))
				if m_hit > 0:
					_crew_feedback_lbl.text = "ปลดล็อกขั้นทอง! %s แตะ Lv.%d พลัง x%d!" % [cname, m_hit, int(res.get("milestone_mult", 2))]
				else:
					_crew_feedback_lbl.text = "อัป %s เป็น Lv.%d สำเร็จ! (-%d Cash)" % [cname, int(res.get("new_level", 1)), int(res.get("cost_paid", 0))]
			else:
				_crew_feedback_lbl.text = "Cash ไม่พออัป %s (ต้องใช้ %d$)" % [cname, int(res.get("cost", cost))]
			_refresh_gang_crew_drawer()
		)
		hbox.add_child(btn_up)


func _format_crew_effect_text(info: Dictionary) -> String:
	if not bool(info.get("hired", false)):
		return "ยังไม่จ้าง"
	var role: String = str(info.get("role", ""))
	var eff: float = float(info.get("effective_value", 0.0))
	var sec: float = float(info.get("secondary_value", 0.0))
	match role:
		"heal_splash":
			return "ฮีล +%.0f HP" % eff
		"aoe_mortar":
			return "AoE %.0f DMG" % eff
		"armor_break":
			return "เจาะเกราะ %.0f DMG (+%.0f%%)" % [eff, sec * 100.0]
		"cash_collector":
			return "Cash +%.0f%%" % (eff * 100.0)
		"crit_shard_boost":
			return "Crit +%.1f%% | Shard +%.1f%%" % [eff * 100.0, sec * 100.0]
	return ""
