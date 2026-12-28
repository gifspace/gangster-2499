extends Control

## Commercial Manual Tier Promotion Confirmation Modal (เลื่อนขั้น 6 ขั้น).
## Opens directly from the golden top HUD banner OR from the Character Tab's Evolve button.
## Displays exact Level + Cash requirements, guaranteed Grade S body part & equipment rewards,
## unlocks (Tattoo / Black Market / Combat Move Slot), and executes promotion immediately on confirm.

signal promotion_completed(result: Dictionary)
signal modal_closed()

var _card: PanelContainer = null
var _title_lbl: Label = null
var _tier_transition_lbl: Label = null
var _req_lv_lbl: Label = null
var _req_cash_lbl: Label = null
var _req_paid_lbl: Label = null
var _rewards_box: VBoxContainer = null
var _feedback_lbl: Label = null
var _btn_confirm: Button = null
var _btn_cancel: Button = null


func _ready() -> void:
	visible = false
	_build_ui()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.name = "DimBg"
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.05, 0.03, 0.02, 0.82)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_card = PanelContainer.new()
	_card.name = "PromoModalCard"
	_card.custom_minimum_size = Vector2(486, 0)
	UIStyle2499.apply_panel(_card, "modal")
	center.add_child(_card)

	var margin := MarginContainer.new()
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		margin.add_theme_constant_override(side, 12)
	_card.add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	margin.add_child(vb)

	# Header row with star WebP icons
	var hdr_row := HBoxContainer.new()
	hdr_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hdr_row.add_theme_constant_override("separation", 8)
	vb.add_child(hdr_row)

	var star_tex: Texture2D = UIStyle2499.load_tex(UIStyle2499.TEX_ICON_STAR)
	for side_i in range(2):
		if side_i == 1:
			_title_lbl = Label.new()
			_title_lbl.text = "ยืนยันเลื่อนขั้นนักเลง 2499"
			_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_title_lbl.add_theme_font_size_override("font_size", 24)
			_title_lbl.add_theme_color_override("font_color", Color("#8b1e24"))
			_title_lbl.add_theme_color_override("font_outline_color", Color(1.0, 0.96, 0.85, 0.85))
			_title_lbl.add_theme_constant_override("outline_size", 2)
			hdr_row.add_child(_title_lbl)
		if star_tex != null:
			var st_icon := TextureRect.new()
			st_icon.texture = star_tex
			st_icon.custom_minimum_size = Vector2(24, 24)
			st_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			st_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			hdr_row.add_child(st_icon)

	_tier_transition_lbl = Label.new()
	_tier_transition_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tier_transition_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tier_transition_lbl.add_theme_font_size_override("font_size", 19)
	_tier_transition_lbl.add_theme_color_override("font_color", Color("#b45309"))
	vb.add_child(_tier_transition_lbl)

	# Requirements Card
	var req_panel := PanelContainer.new()
	UIStyle2499.apply_panel(req_panel, "parchment")
	vb.add_child(req_panel)

	var req_vb := VBoxContainer.new()
	req_vb.add_theme_constant_override("separation", 6)
	req_panel.add_child(req_vb)

	var req_hdr := Label.new()
	req_hdr.text = "เงื่อนไขการเลื่อนขั้น"
	req_hdr.add_theme_font_size_override("font_size", 18)
	req_hdr.add_theme_color_override("font_color", Color("#8b1e24"))
	req_vb.add_child(req_hdr)

	_req_lv_lbl = Label.new()
	_req_lv_lbl.add_theme_font_size_override("font_size", 16)
	_req_lv_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	req_vb.add_child(_req_lv_lbl)

	_req_cash_lbl = Label.new()
	_req_cash_lbl.add_theme_font_size_override("font_size", 16)
	_req_cash_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	req_vb.add_child(_req_cash_lbl)

	_req_paid_lbl = Label.new()
	_req_paid_lbl.visible = false
	_req_paid_lbl.add_theme_font_size_override("font_size", 15)
	_req_paid_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_req_paid_lbl.add_theme_color_override("font_color", Color("#b45309"))
	req_vb.add_child(_req_paid_lbl)

	# Rewards Card
	var rw_panel := PanelContainer.new()
	UIStyle2499.apply_panel(rw_panel, "wood")
	vb.add_child(rw_panel)

	var rw_vb := VBoxContainer.new()
	rw_vb.add_theme_constant_override("separation", 6)
	rw_panel.add_child(rw_vb)

	var rw_hdr := Label.new()
	rw_hdr.text = "ของรางวัลและสิทธิ์ปลดล็อกที่จะได้รับทันที"
	rw_hdr.add_theme_font_size_override("font_size", 18)
	rw_hdr.add_theme_color_override("font_color", Color("#fde047"))
	rw_vb.add_child(rw_hdr)

	_rewards_box = VBoxContainer.new()
	_rewards_box.add_theme_constant_override("separation", 5)
	rw_vb.add_child(_rewards_box)

	_feedback_lbl = Label.new()
	_feedback_lbl.visible = false
	_feedback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback_lbl.add_theme_font_size_override("font_size", 15)
	_feedback_lbl.add_theme_color_override("font_color", Color("#b91c1c"))
	vb.add_child(_feedback_lbl)

	# Action buttons
	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	vb.add_child(btn_row)

	_btn_cancel = Button.new()
	_btn_cancel.name = "BtnPromoCancel"
	_btn_cancel.text = "ไว้ทีหลัง"
	_btn_cancel.custom_minimum_size = Vector2(132, 54)
	UIStyle2499.apply_button(_btn_cancel, "dark_wood", 18)
	_btn_cancel.pressed.connect(close_modal)
	btn_row.add_child(_btn_cancel)

	_btn_confirm = Button.new()
	_btn_confirm.name = "BtnPromoConfirm"
	_btn_confirm.text = "ยืนยันเลื่อนขั้นเลย!"
	_btn_confirm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_confirm.custom_minimum_size = Vector2(0, 54)
	UIStyle2499.apply_button(_btn_confirm, "gold", 19)
	_btn_confirm.pressed.connect(_on_confirm_pressed)
	btn_row.add_child(_btn_confirm)


func open_modal() -> void:
	visible = true
	_feedback_lbl.visible = false
	refresh()
	if DisplayServer.get_name() != "headless" and _card != null:
		_card.scale = Vector2(0.88, 0.88)
		var tw: Tween = _card.create_tween()
		tw.tween_property(_card, "scale", Vector2(1.02, 1.02), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(_card, "scale", Vector2.ONE, 0.08)


func close_modal() -> void:
	visible = false
	modal_closed.emit()


func refresh() -> void:
	var evo: Dictionary = SaveManager.get_evolution_status()
	for ch in _rewards_box.get_children():
		ch.queue_free()

	if bool(evo.get("is_max", false)):
		_tier_transition_lbl.text = "คุณถึงระดับสูงสุดแล้ว (ขั้น 6: เจ้าพ่อระดับตำนาน)"
		_req_lv_lbl.text = "ผ่านทุกเงื่อนไขเรียบร้อยแล้ว"
		_req_lv_lbl.add_theme_color_override("font_color", Color("#15803d"))
		_req_cash_lbl.text = ""
		_req_paid_lbl.visible = false
		_btn_confirm.text = "ถึงขั้นสูงสุดแล้ว"
		_btn_confirm.disabled = true
		return

	var cur_tier: int = int(evo.get("cur_tier", 1))
	var next_tier: int = int(evo.get("next_tier", cur_tier + 1))
	var cur_name: String = str(ConfigManager.get_tier_data(cur_tier).get("name", "ขั้น %d" % cur_tier))
	var next_name: String = str(evo.get("next_name", "ขั้น %d" % next_tier))
	var cur_lv: int = int(evo.get("level_cur", 1))
	var req_lv: int = int(evo.get("level_req", 10))
	var cur_cash: int = int(evo.get("cash_cur", 0))
	var req_cash: int = int(evo.get("cash_req", 15000))
	var has_lv: bool = bool(evo.get("has_level", false))
	var has_cash: bool = bool(evo.get("has_cash", false))
	var is_paid: bool = str(evo.get("unlock_type", "free")) == "paid_only"
	var ready_now: bool = has_lv and has_cash

	_tier_transition_lbl.text = "ขั้น %d (%s)  →  ขั้น %d (%s)" % [cur_tier, cur_name, next_tier, next_name]
	_req_lv_lbl.text = "• เลเวลตัวละคร: Lv.%d / Lv.%d  %s" % [cur_lv, req_lv, "[ผ่านแล้ว]" if has_lv else "[ยังไม่ถึง]"]
	_req_lv_lbl.add_theme_color_override("font_color", Color("#15803d") if has_lv else Color("#b91c1c"))
	_req_cash_lbl.text = "• เงินสด Cash: %d / %d $  %s" % [cur_cash, req_cash, "[เพียงพอ]" if has_cash else "[ยังไม่พอ]"]
	_req_cash_lbl.add_theme_color_override("font_color", Color("#15803d") if has_cash else Color("#b91c1c"))

	if is_paid:
		_req_paid_lbl.visible = true
		_req_paid_lbl.text = "• สิทธิ์ขั้น 6: ใช้บัตรเจ้าพ่อ (Paid Only — ปลดล็อกออร่าทอง + บอดี้การ์ด)"
	else:
		_req_paid_lbl.visible = false

	var next_cfg: Dictionary = ConfigManager.get_tier_data(next_tier)
	var promo_g: Dictionary = evo.get("first_promo_guarantee", {}) as Dictionary
	var g_cnt: int = maxi(int(promo_g.get("total_guaranteed_count", 1)), 1)
	var cd_sec: int = int(next_cfg.get("steal_cooldown_sec", 48))

	var sp_bonus: int = ConfigManager.get_tier_evo_stat_points_bonus(next_tier)
	var reward_lines: Array[String] = [
		"• รับโบนัส +%d แต้ม Stat ทันที! (เลือกอัปเองได้ตามสายที่ชอบ)" % sp_bonus,
		"• การันตีอัปเกรดอวัยวะเกรด S ทันที + อุปกรณ์เกรด S x%d ชิ้น!" % g_cnt,
		"• รับสิทธิ์เลือกสกิลประจำซอยฟรี 1 จาก 3 ใบ",
		"• คูลดาวน์ล้วงกระเป๋าพื้นฐานลดเหลือ %d วินาที" % cd_sec,
	]
	if next_tier == 2:
		reward_lines.append("• ปลดล็อกช่องรอยสัก (Tattoo / AURA) + ตลาดมืด 2499!")
	var unlocks: Array[int] = ConfigManager.get_combat_move_slot_unlock_tiers()
	if unlocks.has(next_tier):
		reward_lines.append("• ปลดล็อกช่องท่าไม้ตายนักเลงใหม่! (ใส่ท่าไม้ตายเพิ่มได้อีก 1 ช่อง)")

	for line in reward_lines:
		var lbl := Label.new()
		lbl.text = line
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 16)
		lbl.add_theme_color_override("font_color", Color("#faf6ef"))
		_rewards_box.add_child(lbl)

	if is_paid:
		_btn_confirm.text = "ยืนยันใช้บัตรเจ้าพ่อ เลื่อนขั้น %d!" % next_tier
	else:
		_btn_confirm.text = "ยืนยันเลื่อนขั้น %d ทันที!" % next_tier
	_btn_confirm.disabled = not ready_now


func _on_confirm_pressed() -> void:
	var evo: Dictionary = SaveManager.get_evolution_status()
	var is_paid: bool = str(evo.get("unlock_type", "free")) == "paid_only"
	var res: Dictionary = NetworkService.evolve_next_tier(is_paid)
	if not bool(res.get("ok", false)):
		var reason: String = str(res.get("reason", "error"))
		match reason:
			"not_enough_level":
				_feedback_lbl.text = "เลเวลยังไม่ถึงเกณฑ์เลื่อนขั้น!"
			"not_enough_cash":
				_feedback_lbl.text = "เงินสด Cash ไม่เพียงพอ!"
			_:
				_feedback_lbl.text = "เลื่อนขั้นไม่สำเร็จ (%s)" % reason
		_feedback_lbl.visible = true
		refresh()
		return

	visible = false
	_play_gold_celebration(res)
	promotion_completed.emit(res)


func _play_gold_celebration(res: Dictionary) -> void:
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", "gacha_ssr")
	var new_tier: int = int(res.get("new_tier", int(SaveManager.state.get("tier", 1))))
	var t_name: String = str(res.get("tier_name", str(ConfigManager.get_tier_data(new_tier).get("name", "ขั้น %d" % new_tier))))
	var promo: Dictionary = res.get("promo_guarantee", {}) as Dictionary
	var s_parts: Array = promo.get("guaranteed_slots", []) as Array
	var g_items: Array = res.get("guaranteed_items", []) as Array

	var detail_lines: PackedStringArray = PackedStringArray()
	detail_lines.append("เลื่อนขั้นเป็น ขั้น %d: %s เรียบร้อยแล้ว!" % [new_tier, t_name])
	if not s_parts.is_empty():
		detail_lines.append("การันตีอวัยวะเกรด S: %s" % ", ".join(s_parts))
	if not g_items.is_empty():
		detail_lines.append("รับอุปกรณ์เกรด S เข้ากระเป๋า x%d ชิ้น!" % g_items.size())
	if new_tier == 2:
		detail_lines.append("ปลดล็อกช่องรอยสัก (Tattoo) + ตลาดมืด 2499!")
	detail_lines.append("บันทึกเซฟเรียบร้อยแล้ว!")

	var vfx: Node = get_node_or_null("/root/VfxManager")
	if vfx != null:
		if vfx.has_method("play_screen_flash"):
			vfx.call("play_screen_flash", Color("#fde047"), 0.55, 0.40)
		if vfx.has_method("play_milestone_flash"):
			vfx.call("play_milestone_flash", "เลื่อนขั้น %d สำเร็จ!" % new_tier, t_name)
		if vfx.has_method("open_reveal_cutscene"):
			vfx.call("open_reveal_cutscene", {
				"source": "tier_evolution",
				"rarity": "LEGEND" if new_tier >= 4 else "S",
				"title": "เลื่อนขั้น %d: %s!" % [new_tier, t_name],
				"detail": "\n".join(detail_lines),
			})
	EventBus.badges_refresh_requested.emit()
