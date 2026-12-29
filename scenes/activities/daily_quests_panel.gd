extends Control

## Guided Daily Quests Modal (Patch M.1 — CanvasLayer = 104).
## 7 easy-to-read daily tasks = 100 pts, 30/60/100 interactive wiggling chests (30 Gems/day),
## [ไปทำ!] direct auto-navigation, [รับเลย!] & [รับทั้งหมด], and juicy Gem-Fly claim VFX!

signal close_requested()

const COLOR_CRIMSON := Color("#8b1e24")
const COLOR_GOLD := Color("#b45309")
const COLOR_CREAM := Color("#faf6ef")
const COLOR_DARK := Color("#1f2937")
const COLOR_OK := Color("#15803d")
const COLOR_MUTED := Color("#6b7280")

@onready var modal_card: PanelContainer = %ModalCard
@onready var title_label: Label = %TitleLabel
@onready var points_bar: ProgressBar = %PointsBar
@onready var points_label: Label = %PointsLabel
@onready var chests_row: HBoxContainer = %ChestsRow
@onready var quests_list: VBoxContainer = %QuestsList
@onready var pass_status_label: Label = %PassStatusLabel
@onready var pass_buttons_row: HBoxContainer = %PassButtonsRow
@onready var feedback_label: Label = %FeedbackLabel
@onready var btn_close: Button = %BtnClose

var _btn_claim_all: Button = null
var _chest_wiggle_tweens: Array[Tween] = []
var _last_nav_target: String = ""


func _ready() -> void:
	name = "DailyQuestsPanel"
	modal_card.custom_minimum_size = Vector2(506.0, 770.0)
	UIStyle2499.apply_panel(modal_card, "modal")
	title_label.text = "ภารกิจรายวัน (แจก 30 Gems/วัน!)"
	title_label.add_theme_font_size_override("font_size", 20)
	title_label.add_theme_color_override("font_color", COLOR_CRIMSON)
	points_label.add_theme_color_override("font_color", COLOR_GOLD)
	points_label.add_theme_font_size_override("font_size", 14)
	pass_status_label.add_theme_color_override("font_color", COLOR_DARK)
	feedback_label.add_theme_color_override("font_color", COLOR_OK)
	feedback_label.add_theme_font_size_override("font_size", 13)

	# Style Milestone Progress Bar
	var pb_bg := StyleBoxFlat.new()
	pb_bg.bg_color = Color("#1F2937")
	pb_bg.border_color = Color("#111111")
	pb_bg.set_border_width_all(2)
	pb_bg.set_corner_radius_all(6)
	var pb_fill := StyleBoxFlat.new()
	pb_fill.bg_color = Color("#F59E0B")
	pb_fill.border_color = Color("#FDE047")
	pb_fill.set_border_width_all(1)
	pb_fill.set_corner_radius_all(5)
	points_bar.add_theme_stylebox_override("background", pb_bg)
	points_bar.add_theme_stylebox_override("fill", pb_fill)
	points_bar.custom_minimum_size = Vector2(0, 18)

	# Insert [รับทั้งหมด] button right beneath chests_row
	var vbox: Node = chests_row.get_parent()
	if vbox != null:
		_btn_claim_all = Button.new()
		_btn_claim_all.name = "BtnClaimAllDailyQuests"
		_btn_claim_all.text = "รับทั้งหมด!"
		_btn_claim_all.custom_minimum_size = Vector2(0, 42)
		_btn_claim_all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_btn_claim_all.visible = false
		UIStyle2499.apply_button(_btn_claim_all, "gold", 15)
		_btn_claim_all.pressed.connect(_on_claim_all_pressed)
		vbox.add_child(_btn_claim_all)
		vbox.move_child(_btn_claim_all, chests_row.get_index() + 1)

	UIStyle2499.apply_button(btn_close, "dark_wood", 15)
	btn_close.custom_minimum_size = Vector2(0, 46)
	btn_close.pressed.connect(_on_close_pressed)
	EventBus.daily_quests_updated.connect(_on_quests_updated)
	refresh()


func get_canvas_layer() -> int:
	var p: Node = get_parent()
	if p is CanvasLayer:
		return (p as CanvasLayer).layer
	return 104


func get_last_nav_target() -> String:
	return _last_nav_target


func open_panel() -> void:
	visible = true
	refresh()


func _kill_chest_wiggles() -> void:
	for tw in _chest_wiggle_tweens:
		if tw != null and tw.is_valid():
			tw.kill()
	_chest_wiggle_tweens.clear()


func refresh() -> void:
	_kill_chest_wiggles()
	var st: Dictionary = SaveManager.get_daily_quests_status()
	var total_pts: int = int(st.get("total_points", 0))
	var max_pts: int = maxi(int(st.get("max_points", 100)), 100)
	var claimable_cnt: int = int(st.get("claimable_count", 0))
	points_bar.max_value = max_pts
	points_bar.value = total_pts
	points_label.text = "แต้มภารกิจรายวัน: %d / %d แต้ม (รับสูงสุด 30 Gems/วัน)" % [total_pts, max_pts]

	# 1. Top Milestone Bar: 3 Interactive Daily Reward Chests (30 / 60 / 100)
	for ch in chests_row.get_children():
		chests_row.remove_child(ch)
		ch.queue_free()

	for chest_var in st.get("chests", []):
		if not (chest_var is Dictionary):
			continue
		var chest: Dictionary = chest_var as Dictionary
		var req_pts: int = int(chest.get("points", 0))
		var gems_n: int = int(chest.get("gems", 0))
		var claimed: bool = bool(chest.get("claimed", false))
		var unlocked: bool = bool(chest.get("unlocked", false))
		var is_ready: bool = unlocked and not claimed

		var btn := Button.new()
		btn.name = "BtnDailyChest_%d" % req_pts
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 66)
		btn.pivot_offset = Vector2(74.0, 33.0)
		btn.set_meta("chest_ready", is_ready)
		btn.set_meta("chest_wiggling", false)
		var gem_tex: Texture2D = UIStyle2499.load_tex(UIStyle2499.TEX_ICON_GEM)
		if gem_tex != null:
			btn.icon = gem_tex
			btn.expand_icon = true
			btn.add_theme_constant_override("icon_max_width", 22)
		var status_str: String = "รับแล้ว" if claimed else ("เปิดรับเลย!" if is_ready else "ล็อก")
		btn.text = "%d แต้ม\n+%d Gems (%s)" % [req_pts, gems_n, status_str]
		btn.disabled = (not unlocked) or claimed

		if is_ready:
			UIStyle2499.apply_button(btn, "gold", 12)
			btn.set_meta("chest_wiggling", true)
			if DisplayServer.get_name() != "headless":
				var wtw: Tween = btn.create_tween().set_loops()
				wtw.tween_property(btn, "rotation_degrees", -4.5, 0.14).set_trans(Tween.TRANS_SINE)
				wtw.parallel().tween_property(btn, "scale", Vector2(1.05, 1.05), 0.14)
				wtw.tween_property(btn, "rotation_degrees", 4.5, 0.14).set_trans(Tween.TRANS_SINE)
				wtw.tween_property(btn, "rotation_degrees", 0.0, 0.12).set_trans(Tween.TRANS_SINE)
				wtw.parallel().tween_property(btn, "scale", Vector2.ONE, 0.12)
				wtw.tween_interval(0.55)
				_chest_wiggle_tweens.append(wtw)
		elif claimed:
			UIStyle2499.apply_button(btn, "green", 11)
		else:
			UIStyle2499.apply_button(btn, "dark_wood", 11)
			btn.add_theme_color_override("font_disabled_color", Color("#F3F4F6"))

		btn.pressed.connect(_on_claim_chest_pressed.bind(req_pts, btn))
		chests_row.add_child(btn)

	# Show [รับทั้งหมด] whenever >= 2 rewards (quests + chests) are ready!
	if _btn_claim_all != null:
		_btn_claim_all.visible = (claimable_cnt >= 2)
		_btn_claim_all.text = "รับรางวัลทั้งหมดทีเดียว (%d รายการ)!" % claimable_cnt

	# 2. Clear Guided Quest Cards (7 cards with icon, title, progress bar, reward, and [ไปทำ!] / [รับเลย!])
	for ch in quests_list.get_children():
		quests_list.remove_child(ch)
		ch.queue_free()

	for q_var in st.get("quests", []):
		if not (q_var is Dictionary):
			continue
		var q: Dictionary = q_var as Dictionary
		quests_list.add_child(_build_quest_card(q))

	# 3. 30-Day Battle Pass Footer
	var bp_lv: int = int(st.get("battle_pass_level", 1))
	var bp_xp: int = int(st.get("battle_pass_xp", 0))
	var has_bp: bool = bool(st.get("has_battle_pass", false))
	var bp_claimed_free: Array = st.get("battle_pass_claimed_free", []) as Array
	var bp_claimed_paid: Array = st.get("battle_pass_claimed_paid", []) as Array
	var is_free_claimed: bool = bp_claimed_free.has(bp_lv)
	var is_paid_claimed: bool = bp_claimed_paid.has(bp_lv)
	pass_status_label.text = "สมุดบารมี 30 วัน (Battle Pass): Lv.%d / 30 (XP %d) • %s" % [
		bp_lv,
		bp_xp,
		"ปลดล็อกพรีเมียมแล้ว" if has_bp else "สายฟรี",
	]
	for ch in pass_buttons_row.get_children():
		pass_buttons_row.remove_child(ch)
		ch.queue_free()
	var btn_free := Button.new()
	btn_free.name = "BtnBattlePassFree"
	btn_free.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_free.custom_minimum_size = Vector2(0, 42)
	btn_free.text = ("รับสายฟรี Lv.%d แล้ว" % bp_lv) if is_free_claimed else ("รับสายฟรี Lv.%d" % bp_lv)
	btn_free.disabled = is_free_claimed
	UIStyle2499.apply_button(btn_free, "green" if is_free_claimed else "crimson", 13)
	btn_free.pressed.connect(_on_claim_bp_pressed.bind(bp_lv, false, btn_free))
	pass_buttons_row.add_child(btn_free)

	var btn_paid := Button.new()
	btn_paid.name = "BtnBattlePassPaid"
	btn_paid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_paid.custom_minimum_size = Vector2(0, 42)
	btn_paid.text = ("รับพรีเมียม Lv.%d แล้ว" % bp_lv) if is_paid_claimed else ("รับพรีเมียม Lv.%d" % bp_lv)
	btn_paid.disabled = (not has_bp) or is_paid_claimed
	UIStyle2499.apply_button(btn_paid, "green" if is_paid_claimed else ("gold" if has_bp else "dark_wood"), 13)
	if not has_bp:
		btn_paid.add_theme_color_override("font_disabled_color", Color("#E5E7EB"))
	btn_paid.pressed.connect(_on_claim_bp_pressed.bind(bp_lv, true, btn_paid))
	pass_buttons_row.add_child(btn_paid)


func _build_quest_card(q: Dictionary) -> PanelContainer:
	var qid: String = str(q.get("id", ""))
	var qname: String = str(q.get("name", qid))
	var pts: int = int(q.get("points", 10))
	var cur: int = int(q.get("current", 0))
	var tgt: int = maxi(int(q.get("target", 1)), 1)
	var done: bool = bool(q.get("done", false))
	var claimed: bool = bool(q.get("claimed", false))
	var rw_cash: int = int(q.get("reward_cash", 0))
	var rw_stone: int = int(q.get("reward_stone", 0))
	var nav_target: String = str(q.get("nav_target", "patrol"))
	var icon_path: String = str(q.get("icon_path", UIStyle2499.TEX_ICON_FIGHT))

	var card := PanelContainer.new()
	card.name = "DailyQuestCard_%s" % qid
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bg_col: Color = Color("#F0FDF4") if (done and not claimed) else (Color("#E5E7EB") if claimed else Color("#FFFDF5"))
	var bdr_col: Color = Color("#16A34A") if (done and not claimed) else (Color("#9CA3AF") if claimed else Color("#B45309"))
	card.add_theme_stylebox_override("panel", UIStyle2499.make_arcade_box(bg_col, bdr_col, 7, 2, 2, 2, 3, 7.0, 6.0, 7.0, 6.0, Vector2(1, 2), Color("#111111")))

	var hb := HBoxContainer.new()
	hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 8)
	card.add_child(hb)

	# Icon Frame
	var ic_frame := PanelContainer.new()
	ic_frame.custom_minimum_size = Vector2(42, 42)
	ic_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ic_frame.add_theme_stylebox_override("panel", UIStyle2499.make_arcade_box(Color("#1F2937"), bdr_col, 6, 2, 2, 2, 2, 3.0, 3.0, 3.0, 3.0, Vector2(1, 1), Color("#111111")))
	hb.add_child(ic_frame)

	var tr := TextureRect.new()
	tr.texture = UIStyle2499.load_tex(icon_path)
	tr.custom_minimum_size = Vector2(32, 32)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic_frame.add_child(tr)

	# Middle info column: bold Thai title + progress bar + reward summary
	var mid := VBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mid.add_theme_constant_override("separation", 2)
	hb.add_child(mid)

	var title_l := Label.new()
	title_l.text = qname
	title_l.clip_text = true
	title_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_l.add_theme_font_size_override("font_size", 13)
	title_l.add_theme_color_override("font_color", Color("#111111") if not claimed else Color("#6B7280"))
	mid.add_child(title_l)

	var prog_row := HBoxContainer.new()
	prog_row.add_theme_constant_override("separation", 6)
	mid.add_child(prog_row)

	var pbar := ProgressBar.new()
	pbar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pbar.custom_minimum_size = Vector2(0, 12)
	pbar.max_value = float(tgt)
	pbar.value = float(cur)
	pbar.show_percentage = false
	var qbg := StyleBoxFlat.new()
	qbg.bg_color = Color("#D6D3D1")
	qbg.set_corner_radius_all(4)
	var qfill := StyleBoxFlat.new()
	qfill.bg_color = Color("#16A34A") if done else Color("#2563EB")
	qfill.set_corner_radius_all(4)
	pbar.add_theme_stylebox_override("background", qbg)
	pbar.add_theme_stylebox_override("fill", qfill)
	prog_row.add_child(pbar)

	var cnt_l := Label.new()
	cnt_l.text = "%d/%d" % [cur, tgt]
	cnt_l.add_theme_font_size_override("font_size", 11)
	cnt_l.add_theme_color_override("font_color", COLOR_OK if done else COLOR_DARK)
	prog_row.add_child(cnt_l)

	var rw_parts: PackedStringArray = PackedStringArray(["+%d แต้ม" % pts])
	if rw_cash > 0:
		rw_parts.append("+%s$" % UIStyle2499.format_cash_compact(rw_cash))
	if rw_stone > 0:
		rw_parts.append("+%d หินตีบวก" % rw_stone)
	var rw_l := Label.new()
	rw_l.text = " • ".join(rw_parts)
	rw_l.add_theme_font_size_override("font_size", 11)
	rw_l.add_theme_color_override("font_color", COLOR_GOLD)
	mid.add_child(rw_l)

	# Right Smart Action Button: [ไปทำ!] (Blue) vs [รับเลย!] (Green/Gold) vs [รับแล้ว]
	var act_btn := Button.new()
	act_btn.custom_minimum_size = Vector2(88, 40)
	act_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if claimed:
		act_btn.name = "BtnQuestDone_%s" % qid
		act_btn.text = "รับแล้ว"
		act_btn.disabled = true
		UIStyle2499.apply_button(act_btn, "dark_wood", 12)
	elif done:
		act_btn.name = "BtnQuestClaim_%s" % qid
		act_btn.text = "รับเลย!"
		UIStyle2499.apply_button(act_btn, "green", 13)
		act_btn.pressed.connect(_on_claim_quest_pressed.bind(qid, act_btn))
	else:
		act_btn.name = "BtnQuestGo_%s" % qid
		act_btn.text = "ไปทำ!"
		UIStyle2499.apply_button(act_btn, "blue", 13)
		act_btn.pressed.connect(_on_go_quest_pressed.bind(nav_target))
	hb.add_child(act_btn)

	return card


func _get_btn_global_center(btn: Control) -> Vector2:
	if btn != null and is_instance_valid(btn):
		return btn.global_position + btn.size * 0.5
	return Vector2(270.0, 420.0)


func _on_go_quest_pressed(nav_target: String) -> void:
	_last_nav_target = nav_target
	_on_close_pressed()
	match nav_target:
		"patrol":
			EventBus.open_tab_requested.emit("patrol")
		"patrol_boss":
			EventBus.open_tab_requested.emit("patrol")
			EventBus.challenge_boss_requested.emit()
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
			EventBus.open_tab_requested.emit("patrol")


func _on_claim_quest_pressed(quest_id: String, src_btn: Button) -> void:
	var origin: Vector2 = _get_btn_global_center(src_btn)
	var res: Dictionary = NetworkService.claim_daily_quest(quest_id)
	if bool(res.get("ok", false)):
		var rw: Dictionary = res.get("rewards", {}) as Dictionary
		var vfx: Node = get_node_or_null("/root/VfxManager")
		if vfx != null and vfx.has_method("play_quest_reward_claim_vfx"):
			vfx.call("play_quest_reward_claim_vfx", origin, rw, false)
		feedback_label.text = "รับรางวัลภารกิจสำเร็จ! (+%d Cash%s)" % [
			int(rw.get("cash", 0)),
			", +%d หิน %s" % [int(rw.get("stones", 0)), str(rw.get("stone_grade", "C"))] if int(rw.get("stones", 0)) > 0 else "",
		]
	else:
		feedback_label.text = "รับรางวัลไม่ได้ (%s)" % str(res.get("reason", ""))
	refresh()


func _on_claim_chest_pressed(req_pts: int, src_btn: Button) -> void:
	var origin: Vector2 = _get_btn_global_center(src_btn)
	var res: Dictionary = NetworkService.claim_daily_quest_chest(req_pts)
	if bool(res.get("ok", false)):
		var rw: Dictionary = res.get("rewards", {}) as Dictionary
		var vfx: Node = get_node_or_null("/root/VfxManager")
		if vfx != null and vfx.has_method("play_quest_reward_claim_vfx"):
			vfx.call("play_quest_reward_claim_vfx", origin, rw, true)
		var parts: PackedStringArray = PackedStringArray()
		if int(rw.get("gems", 0)) > 0:
			parts.append("+%d Gems" % int(rw["gems"]))
		if int(rw.get("cash", 0)) > 0:
			parts.append("+%d Cash" % int(rw["cash"]))
		if int(rw.get("shards", 0)) > 0:
			parts.append("+%d %s Shards" % [int(rw["shards"]), str(rw.get("shard_type", "C"))])
		if int(rw.get("oliang_energy", 0)) > 0:
			parts.append("+%d โอเลี้ยง" % int(rw["oliang_energy"]))
		feedback_label.text = "เปิดหีบ %d แต้มสำเร็จ! (%s)" % [req_pts, ", ".join(parts)]
	else:
		feedback_label.text = "เปิดหีบไม่สำเร็จ (%s)" % str(res.get("reason", ""))
	refresh()


func _on_claim_all_pressed() -> void:
	var origin: Vector2 = _get_btn_global_center(_btn_claim_all)
	var res: Dictionary = NetworkService.claim_all_daily_quests_and_chests()
	if bool(res.get("ok", false)):
		var rw: Dictionary = res.get("rewards", {}) as Dictionary
		var vfx: Node = get_node_or_null("/root/VfxManager")
		if vfx != null and vfx.has_method("play_quest_reward_claim_vfx"):
			vfx.call("play_quest_reward_claim_vfx", origin, rw, int(rw.get("gems", 0)) > 0)
		feedback_label.text = "รับรางวัลทั้งหมด %d รายการ! (+%d Gems, +%s Cash)" % [
			int(res.get("claimed_count", 0)),
			int(rw.get("gems", 0)),
			UIStyle2499.format_cash_compact(int(rw.get("cash", 0))),
		]
	else:
		feedback_label.text = "ยังไม่มีรางวัลพร้อมรับ"
	refresh()


func _on_claim_bp_pressed(day_lv: int, is_paid: bool, src_btn: Button) -> void:
	var origin: Vector2 = _get_btn_global_center(src_btn)
	var res: Dictionary = SaveManager.claim_battle_pass_reward(day_lv, is_paid)
	if bool(res.get("ok", false)):
		var vfx: Node = get_node_or_null("/root/VfxManager")
		if vfx != null and vfx.has_method("play_quest_reward_claim_vfx"):
			vfx.call("play_quest_reward_claim_vfx", origin, {"cash": int(res.get("cash", 0)), "gems": int(res.get("gems", 0))}, true)
		feedback_label.text = "รับรางวัลสมุดบารมี Lv.%d สำเร็จ! (+%d Cash, +%d Gems)" % [
			day_lv,
			int(res.get("cash", 0)),
			int(res.get("gems", 0)),
		]
	else:
		feedback_label.text = "รับรางวัลไม่ได้ (%s)" % str(res.get("reason", ""))
	refresh()


func _on_quests_updated(_total_pts: int) -> void:
	if visible:
		refresh()


func _on_close_pressed() -> void:
	_kill_chest_wiggles()
	visible = false
	close_requested.emit()
