extends Control

## Skill Draft & Reroll Popup Panel (Day 5).
## - Draws 3 random skills from game_config.json["skills"] (pick 1 of 3).
## - Triggered free on Tier 2/3/4 upgrades, or via Gems reroll with Lock + Shared Pity.
## - Runs SaveManager.check_active_combos() on every change and displays glowing combo badges.

signal draft_closed

const COLOR_CRIMSON := Color("#8b1e24")
const COLOR_GOLD := Color("#b45309")
const COLOR_GOLD_BRIGHT := Color("#f59e0b")
const COLOR_CREAM := Color("#faf6ef")
const COLOR_CREAM_CARD := Color("#f3ead8")
const COLOR_DARK := Color("#1f2937")
const COLOR_MUTED := Color("#6b7280")
const COLOR_OK := Color("#15803d")
const COLOR_COMBO_BG := Color("#fef3c7")
const COLOR_COMBO_BORDER := Color("#d97706")

@onready var modal_panel: PanelContainer = %ModalPanel
@onready var title_label: Label = %TitleLabel
@onready var subtitle_label: Label = %SubtitleLabel
@onready var pity_label: Label = %PityLabel
@onready var owned_skills_box: VBoxContainer = %OwnedSkillsBox
@onready var combos_header_label: Label = %CombosHeaderLabel
@onready var active_combos_box: VBoxContainer = %ActiveCombosBox
@onready var draft_status_label: Label = %DraftStatusLabel
@onready var choices_box: VBoxContainer = %ChoicesBox
@onready var btn_reroll_draft: Button = %BtnRerollDraft
@onready var btn_close_panel: Button = %BtnClosePanel

var _current_choices: Array[Dictionary] = []
var _is_free_draft_mode: bool = false
var _selected_replace_idx: int = -1
var _combo_glow_tween: Tween


func _ready() -> void:
	_apply_theme()
	btn_reroll_draft.pressed.connect(_on_reroll_draft_pressed)
	btn_close_panel.pressed.connect(_on_close_pressed)
	EventBus.skills_changed.connect(_on_skills_changed)
	EventBus.currency_changed.connect(_on_currency_changed)


func _apply_theme() -> void:
	modal_panel.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM, COLOR_GOLD_BRIGHT, 12, 3))
	title_label.add_theme_color_override("font_color", COLOR_CRIMSON)
	subtitle_label.add_theme_color_override("font_color", COLOR_DARK)
	pity_label.add_theme_color_override("font_color", COLOR_GOLD)
	combos_header_label.add_theme_color_override("font_color", COLOR_CRIMSON)
	draft_status_label.add_theme_color_override("font_color", COLOR_DARK)
	_style_button(btn_reroll_draft, COLOR_GOLD, COLOR_CRIMSON, COLOR_CREAM)
	_style_button(btn_close_panel, COLOR_DARK, COLOR_MUTED, COLOR_CREAM)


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


func open_draft(is_free_upgrade: bool = false, reason_text: String = "") -> void:
	visible = true
	_is_free_draft_mode = is_free_upgrade or SaveManager.get_pending_skill_drafts() > 0
	_selected_replace_idx = -1
	_current_choices = SaveManager.generate_skill_draft_choices("")
	if not reason_text.is_empty():
		subtitle_label.text = reason_text
	elif _is_free_draft_mode:
		subtitle_label.text = "🎉 อัปขั้นสำเร็จ! เลือกสกิลฟรี 1 จาก 3 ใบ (สิทธิ์ฟรีคงเหลือ %d)" % SaveManager.get_pending_skill_drafts()
	else:
		subtitle_label.text = "ล็อคสกิลดีไว้ แล้วจ่าย Gems รีโรลหาสกิลจับคู่คอมโบ 6 ชุด!"
	draft_status_label.text = "เลือก 1 ใบจากสกิลที่สุ่มขึ้นมาด้านล่าง:"
	refresh_view()


func close_draft() -> void:
	visible = false
	if _combo_glow_tween != null and _combo_glow_tween.is_valid():
		_combo_glow_tween.kill()
	draft_closed.emit()


func refresh_view() -> void:
	var pity_cfg: Dictionary = ConfigManager.get_pity_config()
	var pity_a: int = int(pity_cfg.get("guarantee_A_plus", 20))
	var pity_s: int = int(pity_cfg.get("guarantee_S_plus", 50))
	var pity_cur: int = int(SaveManager.state.get("pity_counter", 0))
	pity_label.text = "Pity ร่วม: %d/%d (การันตีคู่คอมโบ) | %d/%d (ซูเปอร์)" % [pity_cur, pity_a, pity_cur, pity_s]

	_refresh_owned_skills()
	_refresh_active_combos()
	_refresh_draft_choices()
	_refresh_reroll_button()


func _refresh_owned_skills() -> void:
	for child in owned_skills_box.get_children():
		child.queue_free()

	var owned: Array = SaveManager.get_owned_skills()
	if owned.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "ยังไม่มีสกิลติดตัว (0/%d ช่อง) — เลือกสกิลด้านล่างได้เลย!" % SaveManager.MAX_EQUIPPED_SKILLS
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.add_theme_font_size_override("font_size", 12)
		empty_lbl.add_theme_color_override("font_color", COLOR_MUTED)
		owned_skills_box.add_child(empty_lbl)
		return

	for i in range(owned.size()):
		var sid: String = str(owned[i])
		var sk: Dictionary = ConfigManager.get_skill_data(sid)
		var is_locked: bool = SaveManager.is_skill_locked(sid)
		var is_replace_target: bool = (owned.size() >= SaveManager.MAX_EQUIPPED_SKILLS and _selected_replace_idx == i and not is_locked)

		var row_panel := PanelContainer.new()
		var border_col: Color = COLOR_GOLD_BRIGHT if is_locked else (COLOR_CRIMSON if is_replace_target else COLOR_MUTED)
		var bg_col: Color = Color("#fef9c3") if is_locked else COLOR_CREAM_CARD
		row_panel.add_theme_stylebox_override("panel", _make_box(bg_col, border_col, 6, 2 if (is_locked or is_replace_target) else 1))
		owned_skills_box.add_child(row_panel)

		var margin := MarginContainer.new()
		for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
			margin.add_theme_constant_override(side, 6)
		row_panel.add_child(margin)

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 6)
		margin.add_child(hbox)

		var info_lbl := Label.new()
		info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info_lbl.add_theme_font_size_override("font_size", 12)
		info_lbl.add_theme_color_override("font_color", COLOR_DARK)
		var group_tag: String = _group_label(str(sk.get("group", "")))
		info_lbl.text = "%d) %s [%s] — %s" % [i + 1, str(sk.get("name", sid)), group_tag, str(sk.get("effect", ""))]
		hbox.add_child(info_lbl)

		if owned.size() >= SaveManager.MAX_EQUIPPED_SKILLS and not is_locked:
			var target_btn := Button.new()
			target_btn.custom_minimum_size = Vector2(58, 28)
			target_btn.add_theme_font_size_override("font_size", 11)
			target_btn.text = "แทนช่องนี้" if is_replace_target else "เลือกแทน"
			_style_button(target_btn, COLOR_CRIMSON if is_replace_target else COLOR_DARK, COLOR_GOLD, COLOR_CREAM)
			target_btn.pressed.connect(_on_select_replace_slot.bind(i))
			hbox.add_child(target_btn)

		var lock_btn := Button.new()
		lock_btn.custom_minimum_size = Vector2(68, 28)
		lock_btn.add_theme_font_size_override("font_size", 11)
		lock_btn.text = "🔒 ล็อค" if is_locked else "🔓 ปลด"
		_style_button(lock_btn, COLOR_CRIMSON if is_locked else COLOR_DARK, COLOR_GOLD, COLOR_CREAM)
		lock_btn.pressed.connect(_on_toggle_skill_lock.bind(sid))
		hbox.add_child(lock_btn)


func _refresh_active_combos() -> void:
	for child in active_combos_box.get_children():
		child.queue_free()
	if _combo_glow_tween != null and _combo_glow_tween.is_valid():
		_combo_glow_tween.kill()

	var active_ids: Array = SaveManager.check_active_combos(false)
	var total_combos: int = ConfigManager.get_all_combos().size()
	combos_header_label.text = "✨ ป้ายคอมโบทำงาน (%d/%d ชุด)" % [active_ids.size(), total_combos]

	if active_ids.is_empty():
		var hint_lbl := Label.new()
		hint_lbl.text = "ยังไม่มีคอมโบทำงาน — สะสมสกิลคู่ให้ครบเพื่อปลดล็อกโบนัสพิเศษ!"
		hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint_lbl.add_theme_font_size_override("font_size", 11)
		hint_lbl.add_theme_color_override("font_color", COLOR_MUTED)
		active_combos_box.add_child(hint_lbl)
		return

	var badge_panels: Array[PanelContainer] = []
	for cid_var in active_ids:
		var combo: Dictionary = ConfigManager.get_combo_data(str(cid_var))
		if combo.is_empty():
			continue
		var badge := PanelContainer.new()
		badge.add_theme_stylebox_override("panel", _make_box(COLOR_COMBO_BG, COLOR_COMBO_BORDER, 8, 2))
		active_combos_box.add_child(badge)
		badge_panels.append(badge)

		var m := MarginContainer.new()
		for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
			m.add_theme_constant_override(side, 6)
		badge.add_child(m)

		var lbl := Label.new()
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", COLOR_CRIMSON)
		lbl.text = "🔥 [คอมโบ] %s — %s" % [str(combo.get("name", "")), str(combo.get("effect", ""))]
		m.add_child(lbl)

	if not badge_panels.is_empty() and is_inside_tree():
		_combo_glow_tween = create_tween().set_loops()
		for panel in badge_panels:
			_combo_glow_tween.parallel().tween_property(panel, "modulate", Color(1.08, 1.04, 0.88, 1.0), 0.7).set_trans(Tween.TRANS_SINE)
		_combo_glow_tween.chain()
		for panel in badge_panels:
			_combo_glow_tween.parallel().tween_property(panel, "modulate", Color.WHITE, 0.7).set_trans(Tween.TRANS_SINE)


func _refresh_draft_choices() -> void:
	for child in choices_box.get_children():
		child.queue_free()

	var owned: Array = SaveManager.get_owned_skills()
	var locked_count: int = SaveManager.get_locked_skill_count()
	var all_locked: bool = owned.size() >= SaveManager.MAX_EQUIPPED_SKILLS and locked_count >= SaveManager.MAX_EQUIPPED_SKILLS

	for sk in _current_choices:
		var sid: String = str(sk.get("id", ""))
		var sk_name: String = str(sk.get("name", sid))
		var sk_group: String = _group_label(str(sk.get("group", "")))
		var sk_effect: String = str(sk.get("effect", ""))
		var potential_combo: Dictionary = SaveManager.get_potential_combo_for_skill(sid)
		var is_synergy: bool = not potential_combo.is_empty()
		var already_owned: bool = owned.has(sid)

		var card := PanelContainer.new()
		var border_col: Color = COLOR_GOLD_BRIGHT if is_synergy else COLOR_CRIMSON
		var bg_col: Color = Color("#fffbeb") if is_synergy else COLOR_CREAM_CARD
		card.add_theme_stylebox_override("panel", _make_box(bg_col, border_col, 8, 2))
		choices_box.add_child(card)

		var margin := MarginContainer.new()
		for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
			margin.add_theme_constant_override(side, 8)
		card.add_child(margin)

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 8)
		margin.add_child(hbox)

		var text_box := VBoxContainer.new()
		text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_box.add_theme_constant_override("separation", 2)
		hbox.add_child(text_box)

		var name_lbl := Label.new()
		name_lbl.add_theme_font_size_override("font_size", 14)
		name_lbl.add_theme_color_override("font_color", COLOR_CRIMSON)
		name_lbl.text = "%s  [%s]" % [sk_name, sk_group]
		text_box.add_child(name_lbl)

		var eff_lbl := Label.new()
		eff_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		eff_lbl.add_theme_font_size_override("font_size", 12)
		eff_lbl.add_theme_color_override("font_color", COLOR_DARK)
		eff_lbl.text = sk_effect
		text_box.add_child(eff_lbl)

		if is_synergy:
			var syn_lbl := Label.new()
			syn_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			syn_lbl.add_theme_font_size_override("font_size", 11)
			syn_lbl.add_theme_color_override("font_color", COLOR_OK)
			syn_lbl.text = "🔥 จับคู่คอมโบ [%s]: %s" % [str(potential_combo.get("name", "")), str(potential_combo.get("effect", ""))]
			text_box.add_child(syn_lbl)

		var pick_btn := Button.new()
		pick_btn.custom_minimum_size = Vector2(92, 40)
		pick_btn.add_theme_font_size_override("font_size", 12)
		if already_owned:
			pick_btn.text = "มีแล้ว"
			pick_btn.disabled = true
			_style_button(pick_btn, COLOR_MUTED, COLOR_DARK, COLOR_CREAM_CARD)
		elif all_locked:
			pick_btn.text = "ล็อคเต็ม"
			pick_btn.disabled = true
			_style_button(pick_btn, COLOR_MUTED, COLOR_DARK, COLOR_CREAM_CARD)
		else:
			pick_btn.text = "เลือกใบนี้"
			_style_button(pick_btn, COLOR_OK if is_synergy else COLOR_CRIMSON, COLOR_GOLD_BRIGHT, COLOR_CREAM)
			pick_btn.pressed.connect(_on_pick_skill_pressed.bind(sid))
		hbox.add_child(pick_btn)


func _refresh_reroll_button() -> void:
	var locked_count: int = SaveManager.get_locked_skill_count()
	var cost: int = SaveManager.get_skill_reroll_cost()
	var cur_gems: int = int(SaveManager.state.get("gems", 0))
	var owned: Array = SaveManager.get_owned_skills()
	var all_locked: bool = owned.size() >= SaveManager.MAX_EQUIPPED_SKILLS and locked_count >= SaveManager.MAX_EQUIPPED_SKILLS

	if all_locked:
		btn_reroll_draft.text = "ปลดล็อคอย่างน้อย 1 ช่องก่อนรีโรล"
		btn_reroll_draft.disabled = true
	else:
		btn_reroll_draft.text = "รีโรล 3 ใบใหม่ (ล็อค %d ช่อง • ใช้ %d Gems)" % [locked_count, cost]
		btn_reroll_draft.disabled = cur_gems < cost


func _group_label(group_id: String) -> String:
	match group_id:
		"steal":
			return "สายล้วง"
		"brawl":
			return "สายบวก"
		"cash":
			return "สายรวย"
		"bid":
			return "สายปั่นค่าตัว"
		"defense":
			return "สายกันซอย"
		_:
			return group_id


func _on_select_replace_slot(idx: int) -> void:
	_selected_replace_idx = idx
	refresh_view()


func _on_toggle_skill_lock(skill_id: String) -> void:
	SaveManager.toggle_skill_lock(skill_id)
	refresh_view()


func _on_pick_skill_pressed(skill_id: String) -> void:
	var use_free: bool = _is_free_draft_mode and SaveManager.get_pending_skill_drafts() > 0
	var res: Dictionary = SaveManager.equip_drafted_skill(skill_id, _selected_replace_idx, use_free)
	if not bool(res.get("ok", false)):
		draft_status_label.text = "ไม่สามารถเลือกสกิลนี้ได้ (%s)" % str(res.get("reason", ""))
		return

	var sk_dict: Dictionary = res.get("skill", {})
	var unlocked_combos: Array = res.get("newly_unlocked_combos", [])
	if not unlocked_combos.is_empty():
		var first_c: Dictionary = unlocked_combos[0]
		draft_status_label.text = "🔥 ติดตั้ง [%s] และปลดล็อกคอมโบ [%s]!" % [
			str(sk_dict.get("name", "")),
			str(first_c.get("name", "")),
		]
	else:
		draft_status_label.text = "✅ ติดตั้งสกิล [%s] เรียบร้อยแล้ว!" % str(sk_dict.get("name", ""))

	_is_free_draft_mode = SaveManager.get_pending_skill_drafts() > 0
	_selected_replace_idx = -1
	_current_choices = SaveManager.generate_skill_draft_choices("")
	if _is_free_draft_mode:
		subtitle_label.text = "🎉 ยังมีสิทธิ์เลือกสกิลฟรีคงเหลือ %d ครั้ง!" % SaveManager.get_pending_skill_drafts()
	else:
		subtitle_label.text = "ล็อคสกิลดีไว้ แล้วจ่าย Gems รีโรลหาสกิลจับคู่คอมโบ 6 ชุด!"
	refresh_view()


func _on_reroll_draft_pressed() -> void:
	var res: Dictionary = SaveManager.reroll_skill_draft_with_gems()
	if not bool(res.get("ok", false)):
		var reason: String = str(res.get("reason", ""))
		if reason == "not_enough_gems":
			draft_status_label.text = "Gems ไม่พอ! ต้องใช้ %d Gems" % int(res.get("cost", 20))
		elif reason == "all_locked":
			draft_status_label.text = "ล็อคครบทุกช่องแล้ว กรุณาปลดล็อคอย่างน้อย 1 ช่อง"
		return

	var raw_choices: Variant = res.get("choices", [])
	_current_choices.clear()
	if raw_choices is Array:
		for entry in (raw_choices as Array):
			if entry is Dictionary:
				_current_choices.append(entry as Dictionary)

	var pity_hit: String = str(res.get("pity_triggered", ""))
	if not pity_hit.is_empty():
		draft_status_label.text = "🌟 ติดการันตี Pity %s! ดันสกิลคู่คอมโบขึ้นมาให้เลือกแล้ว (-%d Gems)" % [pity_hit, int(res.get("cost", 0))]
	else:
		draft_status_label.text = "🎲 สุ่มสกิลชุดใหม่ 3 ใบเรียบร้อย (-%d Gems)" % int(res.get("cost", 0))
	refresh_view()


func _on_close_pressed() -> void:
	close_draft()


func _on_skills_changed(_skills: Array, _combos: Array) -> void:
	if visible:
		refresh_view()


func _on_currency_changed(_cash: int, _gems: int) -> void:
	if visible:
		_refresh_reroll_button()
