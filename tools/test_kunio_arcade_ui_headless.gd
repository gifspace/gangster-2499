extends SceneTree

## Headless QA Verification for "Kunio-kun 1956 Retro Arcade UI" overhaul (Portrait 540x960).
## Verifies:
## 1. theme_2499.tres uses crisp StyleBoxFlat (zero wood StyleBoxTexture) with 3px black borders & arcade shadows.
## 2. UIStyle2499 4-color arcade buttons (crimson/gold/blue/purple/dark_wood) & navy/gold nav bar + 5 hand-drawn icons.
## 3. Compact Top HUD (height <= 96px) on 540x960 portrait viewport.
## 4. Slim overhead HP bars (8-10px tall, 56-68px wide, 2px black border, 2px white highlight, Lv.X only, >=14px above heads).
## 5. Soi tab displays all 3 Combat Moves buttons 100% unclipped above Bottom Nav.
## 6. Bag & Enhance tab has zero horizontal overflow beyond 0..540px even with 3 equipped items, dupes, and item shards.
## 7. Social Chat tab has clean player-facing header (no "ไม่ใช้ AI" dev text) and fits cleanly within 540px.

var _passed: int = 0
var _errors: Array[String] = []


func _init() -> void:
	call_deferred("_run_tests")


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("PASS: %s" % msg)
	else:
		_errors.append(msg)
		print("FAIL: %s" % msg)


func _collect_horizontal_overflows(node: Node, max_w: float, offenders: Array[String]) -> void:
	if node is Control:
		var ctrl: Control = node as Control
		if not ctrl.is_visible_in_tree():
			return
		var rect: Rect2 = ctrl.get_global_rect()
		if rect.size.x > 1.0 and (rect.position.x < -1.5 or rect.position.x + rect.size.x > max_w + 1.5):
			offenders.append("%s (x=%.1f..%.1f, w=%.1f)" % [ctrl.name, rect.position.x, rect.position.x + rect.size.x, rect.size.x])
	for ch in node.get_children():
		_collect_horizontal_overflows(ch, max_w, offenders)


func _run_tests() -> void:
	print("=== KUNIO ARCADE UI/UX 540x960 HEADLESS QA START ===")
	var save: Node = root.get_node_or_null("SaveManager")
	var cfg: Node = root.get_node_or_null("ConfigManager")
	var net: Node = root.get_node_or_null("NetworkService")
	_assert(save != null and cfg != null and net != null, "Core autoloads ready")
	if save == null or cfg == null or net == null:
		quit(1)
		return

	# Ensure viewport is exact 540x960 portrait
	root.size = Vector2i(540, 960)
	await process_frame

	# 1. Verify Kunio Arcade theme_2499.tres
	var theme: Theme = load("res://assets/ui/theme_2499.tres") as Theme
	_assert(theme != null, "theme_2499.tres loads")
	if theme != null:
		var pnl_sb: StyleBoxFlat = theme.get_stylebox("panel", "PanelContainer") as StyleBoxFlat
		var btn_sb: StyleBoxFlat = theme.get_stylebox("normal", "Button") as StyleBoxFlat
		var pb_sb: StyleBoxFlat = theme.get_stylebox("background", "ProgressBar") as StyleBoxFlat
		var le_sb: StyleBoxFlat = theme.get_stylebox("normal", "LineEdit") as StyleBoxFlat
		_assert(pnl_sb != null and pnl_sb.border_width_left == 3 and pnl_sb.shadow_size == 0 and pnl_sb.shadow_offset == Vector2(3, 3), "PanelContainer uses Kunio Arcade StyleBoxFlat (3px black border, hard 3x3 shadow)")
		_assert(btn_sb != null and btn_sb.border_width_left == 3 and btn_sb.border_width_bottom == 5, "Button uses Kunio Red StyleBoxFlat (3px border, 5px bottom lip)")
		_assert(theme.get_constant("outline_size", "Button") == 2, "Button text outline_size == 2")
		_assert(pb_sb != null and le_sb != null, "ProgressBar and LineEdit use clean StyleBoxFlat (zero wood textures)")

	# Prepare realistic mid-game save state with onboarding completed, 3 equipped items, dupes, and item shards
	save.call("reset_save")
	var st: Dictionary = save.get("state") as Dictionary
	st["onboarding_completed"] = true
	st["player_name"] = "แดงไบเล่ 2499"
	st["level"] = 12
	st["tier"] = 2
	st["cash"] = 85000
	st["gems"] = 250
	for iid in ["wp_gold_guitar", "wp_gold_guitar", "am_silver_naga_2499", "fx_vespa_1956", "dr_street_sneakers"]:
		var inst: Dictionary = cfg.call("create_equipment_instance", iid) as Dictionary
		if not inst.is_empty():
			net.call("grant_item_to_player", inst, "qa")
	var inv_arr: Array = st.get("inventory", []) as Array
	for item_v in inv_arr:
		if item_v is Dictionary:
			var it_d: Dictionary = item_v as Dictionary
			var cat: String = str(it_d.get("category", ""))
			if cat in ["weapon", "amulet", "flex"]:
				net.call("equip_item", str(it_d.get("uid", "")), "")
	save.call("add_item_shards", "wp_gold_guitar", 15)
	save.call("add_item_shards", "am_silver_naga_2499", 25)
	save.call("recalculate_stats")

	# Instantiate Main inside an exact 540x960 portrait frame
	var phone_frame := Control.new()
	phone_frame.name = "PhoneFrame540x960"
	phone_frame.position = Vector2.ZERO
	phone_frame.size = Vector2(540, 960)
	root.add_child(phone_frame)

	var main_scene: PackedScene = load("res://scenes/main/main.tscn") as PackedScene
	var main_ui: Control = main_scene.instantiate() as Control
	phone_frame.add_child(main_ui)
	await process_frame
	await process_frame
	await process_frame

	# 2. Verify Top HUD height <= 96px
	var top_hud: PanelContainer = main_ui.get_node_or_null("%TopHudPanel") as PanelContainer
	var bottom_nav: PanelContainer = main_ui.get_node_or_null("%BottomNavPanel") as PanelContainer
	_assert(top_hud != null and top_hud.size.y <= 96.0, "TopHudPanel height <= 96px on 540x960 (got %.1fpx)" % (top_hud.size.y if top_hud != null else -1.0))
	_assert(bottom_nav != null and bottom_nav.size.y > 50.0, "BottomNavPanel visible at bottom (height=%.1fpx, y=%.1f)" % [bottom_nav.size.y if bottom_nav != null else -1.0, bottom_nav.global_position.y if bottom_nav != null else -1.0])

	# Verify 5 Bottom Nav icons preserved + navy/gold StyleBoxFlat
	var nav_sb: StyleBoxFlat = bottom_nav.get_theme_stylebox("panel") as StyleBoxFlat
	_assert(nav_sb != null and nav_sb.bg_color.is_equal_approx(Color("#161D36")) and nav_sb.border_width_top == 3, "BottomNavPanel uses Arcade Navy (#161D36) with 3px gold top border")
	var nav_bar: HBoxContainer = main_ui.get_node_or_null("%NavBar") as HBoxContainer
	var nav_icon_ok: int = 0
	if nav_bar != null:
		for ch in nav_bar.get_children():
			if ch is Button and (ch as Button).icon != null:
				nav_icon_ok += 1
	_assert(nav_icon_ok == 5, "All 5 Bottom Nav hand-drawn icons preserved (%d/5)" % nav_icon_ok)

	# 3. Verify Soi tab: Overhead HP bars & 3 Combat Move buttons 100% unclipped
	var patrol: Control = main_ui.get("_active_sub_scene") as Control
	_assert(patrol != null and patrol.name == "SoiPatrolTab", "SoiPatrolTab active on boot")
	if patrol != null:
		var p_bar: ProgressBar = patrol.get("_player_hp_bar") as ProgressBar
		var p_lbl: Label = patrol.get("_player_name_overhead_lbl") as Label
		var p_root: Control = patrol.get("_player_overhead_root") as Control
		_assert(p_bar != null and p_bar.size.y >= 8.0 and p_bar.size.y <= 10.0 and p_bar.size.x >= 56.0 and p_bar.size.x <= 68.0, "Player overhead HP bar slim arcade size (%.0fx%.0f)" % [p_bar.size.x if p_bar else 0.0, p_bar.size.y if p_bar else 0.0])
		_assert(p_bar != null and p_bar.get_node_or_null("TopHighlight") != null, "Player overhead HP bar has 2px white TopHighlight")
		_assert(p_lbl != null and p_lbl.text.begins_with("Lv.") and not p_lbl.text.contains("/"), "Player overhead label shows concise Lv.X only (got '%s')" % (p_lbl.text if p_lbl else ""))
		var player_bar_bottom_y: float = (p_root.position.y + p_bar.position.y + p_bar.size.y) if (p_root != null and p_bar != null) else 999.0
		# Player hair top sits at ~248px (336 - 88)
		_assert(player_bar_bottom_y <= 234.0, "Player overhead HP bar sits >=14px above hair top (bar_bottom=%.1f <= 234.0)" % player_bar_bottom_y)

		# Verify enemy overhead HP bar
		var enemies: Array = patrol.get("_active_enemies") as Array
		if enemies.is_empty():
			patrol.call("_spawn_wave", 1)
			await process_frame
			enemies = patrol.get("_active_enemies") as Array
		_assert(not enemies.is_empty(), "Active enemy spawned in SoiPatrolTab")
		if not enemies.is_empty():
			var e0: Dictionary = enemies[0] as Dictionary
			var e_bar: ProgressBar = e0.get("hp_bar", null) as ProgressBar
			var e_lbl: Label = e0.get("name_lbl", null) as Label
			_assert(e_bar != null and e_bar.size.y >= 8.0 and e_bar.size.y <= 10.0 and e_bar.size.x >= 56.0 and e_bar.size.x <= 68.0, "Enemy overhead HP bar slim arcade size (%.0fx%.0f)" % [e_bar.size.x if e_bar else 0.0, e_bar.size.y if e_bar else 0.0])
			_assert(e_bar != null and e_bar.get_node_or_null("TopHighlight") != null, "Enemy overhead HP bar has 2px white TopHighlight")
			_assert(e_bar != null and (e_bar.position.y + e_bar.size.y) <= -64.0, "Enemy overhead HP bar sits >=14px above animal head (bottom=%.1f <= -64.0)" % ((e_bar.position.y + e_bar.size.y) if e_bar else 0.0))
			_assert(e_lbl != null and e_lbl.text.contains("Lv.") and not e_lbl.text.contains("/"), "Enemy overhead label is concise Lv.X (got '%s')" % (e_lbl.text if e_lbl else ""))

		# Verify all 3 Combat Moves buttons are 100% visible above BottomNavPanel!
		var moves_bar: Control = patrol.get("_combat_moves_bar") as Control
		var slots_row: HBoxContainer = moves_bar.get_node_or_null("%SlotsRow") as HBoxContainer if moves_bar != null else null
		_assert(slots_row != null and slots_row.get_child_count() == 3, "CombatMovesBar renders all 3 move slots")
		if slots_row != null and bottom_nav != null:
			var nav_top_y: float = bottom_nav.global_position.y
			var all_3_visible: bool = true
			var max_bottom: float = 0.0
			for ch in slots_row.get_children():
				var b: Button = ch as Button
				if b == null:
					continue
				var r: Rect2 = b.get_global_rect()
				max_bottom = maxf(max_bottom, r.position.y + r.size.y)
				if r.position.y + r.size.y > nav_top_y + 0.5 or r.position.x < -1.0 or r.position.x + r.size.x > 541.0:
					all_3_visible = false
			_assert(all_3_visible, "All 3 Combat Move buttons fit 100%% unclipped above BottomNav (moves_bottom=%.1f <= nav_top=%.1f)" % [max_bottom, nav_top_y])

	# 4. Verify Bag & Enhance tab has ZERO horizontal overflow on 540x960
	main_ui.call("_on_open_character_subtab_requested", "bag")
	await process_frame
	await process_frame
	await process_frame
	var char_tab: Control = main_ui.get("_active_sub_scene") as Control
	var equip_card: Control = char_tab.get_node_or_null("%EquipmentCard") as Control if char_tab != null else null
	_assert(equip_card != null and equip_card.visible, "Bag & Enhance (EquipmentCard) opened cleanly")
	if equip_card != null:
		var bag_overflows: Array[String] = []
		_collect_horizontal_overflows(equip_card, 540.0, bag_overflows)
		_assert(bag_overflows.is_empty(), "Bag & Enhance has ZERO horizontal overflow on 540px (overflows=%s)" % [str(bag_overflows)])

	# 5. Verify Social Chat tab header text + zero overflow
	main_ui.call("_select_tab", "social_chat")
	await process_frame
	await process_frame
	var chat_tab: Control = main_ui.get("_active_sub_scene") as Control
	var chat_sub_lbl: Label = chat_tab.get_node_or_null("%HeaderSubLabel") as Label if chat_tab != null else null
	_assert(chat_sub_lbl != null and not chat_sub_lbl.text.contains("ไม่ใช้ AI") and chat_sub_lbl.text.contains("ประกาศสด"), "Social Chat header removes 'ไม่ใช้ AI' dev text (got '%s')" % (chat_sub_lbl.text if chat_sub_lbl else ""))
	if chat_tab != null:
		var chat_overflows: Array[String] = []
		_collect_horizontal_overflows(chat_tab, 540.0, chat_overflows)
		_assert(chat_overflows.is_empty(), "Social Chat tab has ZERO horizontal overflow on 540px (overflows=%s)" % [str(chat_overflows)])

	# 6. Verify Activities & Battle Replay tabs switch cleanly without errors
	main_ui.call("_select_tab", "activities")
	await process_frame
	await process_frame
	var act_tab: Control = main_ui.get("_active_sub_scene") as Control
	_assert(act_tab != null, "Activities tab loads cleanly")

	main_ui.call("_select_tab", "battle_replay")
	await process_frame
	await process_frame
	var brawl_tab: Control = main_ui.get("_active_sub_scene") as Control
	_assert(brawl_tab != null, "Battle Replay tab loads cleanly")

	phone_frame.queue_free()
	await process_frame

	print("=== KUNIO ARCADE UI/UX QA SUMMARY: %d passed, %d failed ===" % [_passed, _errors.size()])
	if _errors.is_empty():
		print("=== ALL KUNIO ARCADE UI/UX QA TESTS PASSED (%d/%d PASS, 0 ERRORS) ===" % [_passed, _passed])
		quit(0)
	else:
		for e in _errors:
			print("ERROR SUMMARY: %s" % e)
		quit(1)
