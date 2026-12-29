extends SceneTree

## Hotfix M.2 Headless Verification Suite
## Verifies all 4 urgent visual & dev-tooling hotfixes:
## 1. Seamless alternating flip_h scrolling background (zero vertical seam, clean cinema marquee)
## 2. Walk-by Soi character planted firmly on sidewalk curb (feet ~270px) with ground shadow & [ล้วง!] above head
## 3. Unclipped top quick-action bar (กระเป๋า | สมุด 52 ชิ้น | ตลาดมืด | ?) pinned cleanly above [ภารกิจ] & MainScroll
## 4. Always-visible [DBG] button + DBG Dev Modal (+100K Cash, +500 Gems, Refill 10/10, Skip +5, Spawn Boss, Unlock All, Red Reset Save) + [?] modal Reset button

var _pass_count: int = 0
var _fail_count: int = 0


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_pass_count += 1
		print("[PASS] %s" % msg)
	else:
		_fail_count += 1
		printerr("[FAIL] %s" % msg)


func _initialize() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	root.size = Vector2i(540, 960)
	await process_frame
	await process_frame

	var save_mgr: Node = root.get_node_or_null("SaveManager")
	_assert(save_mgr != null, "SaveManager autoload present")
	save_mgr.call("reset_save")
	save_mgr.state["onboarding_completed"] = true
	save_mgr.state["current_stage"] = 11
	save_mgr.state["highest_stage"] = 25

	var main_sc: PackedScene = load("res://scenes/main/main.tscn") as PackedScene
	var main_inst: Control = main_sc.instantiate() as Control
	root.add_child(main_inst)
	for _i in range(6):
		await process_frame

	# --- CHECK 1: Seamless alternating flip_h scrolling background ---
	var patrol: Control = main_inst.get("_active_sub_scene") as Control
	_assert(patrol != null, "SoiPatrolTab mounted as active sub-scene")
	var bg_tiles: Array = patrol.get("_bg_tile_sprites") as Array
	_assert(bg_tiles.size() >= 2, "Scrolling background has 2 tile sprites")
	if bg_tiles.size() >= 2:
		var t0: Sprite2D = bg_tiles[0] as Sprite2D
		var t1: Sprite2D = bg_tiles[1] as Sprite2D
		_assert(not t0.flip_h and t1.flip_h, "Adjacent bg tiles alternate flip_h (tile_a=false, tile_b=true) for zero vertical cut seam")
		_assert(t0.material == null and t1.material == null, "No ghosty edge-feather shader material on bg tiles")
		# Switch to cinema district (Stage 21) and verify flip_h persists cleanly
		save_mgr.call("set_current_stage", 21)
		await process_frame
		_assert(str(patrol.call("get_current_bg_path")) == "res://assets/bg/bg_stage_21_30.webp", "Stage 21 loads cleaned cinema background bg_stage_21_30.webp")
		_assert(not t0.flip_h and t1.flip_h, "Stage 21 cinema bg preserves alternating flip_h (false, true)")

	# --- CHECK 2: Walk-by Soi player planted firmly on sidewalk curb (no floating) ---
	patrol.call("_spawn_next_passerby")
	patrol.set("_passerby_x", 280.0)
	patrol.call("_update_passerby", 0.016)
	await process_frame
	var metrics: Dictionary = patrol.call("get_passerby_steal_layout_metrics") as Dictionary
	var av_y: float = float(metrics.get("avatar_y", 0.0))
	var feet_y: float = float(metrics.get("avatar_feet_y", 0.0))
	var head_y: float = float(metrics.get("avatar_head_top_y", 0.0))
	var steal_bot: float = float(metrics.get("steal_btn_bottom_y", 0.0))
	var info_bot: float = float(metrics.get("info_panel_bottom_y", 0.0))
	var steal_top: float = float(metrics.get("steal_btn_top_y", 0.0))
	_assert(feet_y >= 262.0 and feet_y <= 278.0, "Walk-by character shoes grounded firmly on sidewalk curb (feet_y=%.1f in 262..278)" % feet_y)
	_assert(bool(metrics.get("has_ground_shadow", false)), "Walk-by character has soft oval ground shadow under feet")
	_assert(steal_bot <= head_y + 2.0, "Red [ล้วง!] button (bottom=%.1f) sits cleanly above character head (head_top=%.1f)" % [steal_bot, head_y])
	_assert(info_bot <= steal_top + 2.0, "[T3] Name badge (bottom=%.1f) sits cleanly above [ล้วง!] (top=%.1f)" % [info_bot, steal_top])
	_assert(int(metrics.get("steal_btn_z", 0)) >= 40, "[ล้วง!] button stays at high z_index (%d)" % int(metrics.get("steal_btn_z", 0)))

	# --- CHECK 3: Unclipped top quick-action bar above [ภารกิจ] & trimmed stage panel ---
	var top_hud: Control = main_inst.get_node_or_null("%TopHudPanel") as Control
	var header_vb: Control = patrol.get_node_or_null("%PatrolHeaderVBox") as Control
	var quick_bar: Control = patrol.find_child("StreetQuickBar", true, false) as Control
	var quest_bar: Control = patrol.find_child("DailyQuestTrackerBar", true, false) as Control
	var stage_panel: Control = patrol.get_node_or_null("%PatrolStagePanel") as Control
	var main_scroll: ScrollContainer = patrol.find_child("MainScroll", true, false) as ScrollContainer
	_assert(header_vb != null and quick_bar != null and quick_bar.get_parent() == header_vb, "StreetQuickBar pinned inside PatrolHeaderVBox outside MainScroll")
	_assert(quest_bar != null and quest_bar.get_parent() == header_vb, "DailyQuestTrackerBar pinned inside PatrolHeaderVBox right under StreetQuickBar")
	_assert(not quick_bar.clip_contents, "StreetQuickBar has clip_contents=false so top/bottom borders never clip")
	var hud_rect: Rect2 = top_hud.get_global_rect()
	var qb_rect: Rect2 = quick_bar.get_global_rect()
	var qt_rect: Rect2 = quest_bar.get_global_rect()
	var st_rect: Rect2 = stage_panel.get_global_rect()
	_assert(qb_rect.position.y >= hud_rect.end.y, "Row 2 StreetQuickBar (y=%.1f) starts cleanly below Row 1 TopHudPanel (bottom=%.1f)" % [qb_rect.position.y, hud_rect.end.y])
	_assert(qb_rect.size.y >= 44.0, "Row 2 StreetQuickBar has full unclipped height (%.1fpx >= 44px)" % qb_rect.size.y)
	_assert(qt_rect.position.y >= qb_rect.end.y, "Row 3 DailyQuestTrackerBar (y=%.1f) sits cleanly below Row 2 (bottom=%.1f)" % [qt_rect.position.y, qb_rect.end.y])
	_assert(qt_rect.size.y >= 34.0, "Row 3 DailyQuestTrackerBar has full unclipped height (%.1fpx >= 34px)" % qt_rect.size.y)
	_assert(stage_panel.custom_minimum_size.y == 374.0, "PatrolStagePanel cleanly trimmed by 18px to 374px (got %.0fpx)" % stage_panel.custom_minimum_size.y)
	_assert(st_rect.position.y >= qt_rect.end.y, "PatrolStagePanel (y=%.1f) sits cleanly below Row 3 (bottom=%.1f)" % [st_rect.position.y, qt_rect.end.y])
	# Verify scrolling MainScroll does NOT clip Row 2 or Row 3!
	if main_scroll != null:
		main_scroll.scroll_vertical = 60
		await process_frame
		_assert(quick_bar.get_global_rect().position.y == qb_rect.position.y, "Scrolling MainScroll never slices or moves Row 2 StreetQuickBar")

	# --- CHECK 4: Always-visible [DBG] button + DBG Dev Modal + [?] Reset button ---
	var dbg_btn: Button = main_inst.get_node_or_null("%DebugToggleButton") as Button
	_assert(bool(UIStyle2499.is_debug_ui_allowed()), "UIStyle2499.is_debug_ui_allowed() is true for active web testing")
	_assert(dbg_btn != null and dbg_btn.visible, "[DBG] button is visible in top-right bar next to [ร้าน]")

	dbg_btn.pressed.emit()
	await process_frame
	var dbg_modal: Control = main_inst.call("get_debug_dev_modal") as Control
	_assert(dbg_modal != null and dbg_modal.visible, "Clicking [DBG] opens DBG Dev Modal")

	var btn_cash: Button = dbg_modal.find_child("BtnDbgAdd100kCash", true, false) as Button
	var btn_gems: Button = dbg_modal.find_child("BtnDbgAdd500Gems", true, false) as Button
	var btn_refill: Button = dbg_modal.find_child("BtnDbgRefillSteal", true, false) as Button
	var btn_skip: Button = dbg_modal.find_child("BtnDbgSkip5Stages", true, false) as Button
	var btn_boss: Button = dbg_modal.find_child("BtnDbgSpawnBoss", true, false) as Button
	var btn_unlock: Button = dbg_modal.find_child("BtnDbgUnlockAllStages", true, false) as Button
	var btn_reset: Button = dbg_modal.find_child("BtnDbgModalResetSave", true, false) as Button
	_assert(btn_cash != null and btn_gems != null and btn_refill != null and btn_skip != null and btn_boss != null and btn_unlock != null and btn_reset != null, "All 7 required DBG Dev Modal buttons exist")

	var cash_before: int = int(save_mgr.state.get("cash", 0))
	btn_cash.pressed.emit()
	_assert(int(save_mgr.state.get("cash", 0)) == cash_before + 100000, "+100K Cash grants exactly +100,000 Cash")

	var gems_before: int = int(save_mgr.state.get("gems", 0))
	btn_gems.pressed.emit()
	_assert(int(save_mgr.state.get("gems", 0)) == gems_before + 500, "+500 Gems grants exactly +500 Gems")

	(save_mgr.state["stamina"] as Dictionary)["steal_current"] = 1
	save_mgr.state["steal_cooldown_end_ts"] = Time.get_unix_time_from_system() + 50.0
	btn_refill.pressed.emit()
	var stam_after: Dictionary = save_mgr.call("get_stamina_snapshot") as Dictionary
	_assert(int(stam_after.get("steal_current", 0)) >= 10 and float(save_mgr.call("get_steal_cooldown_remaining")) <= 0.0, "เติมแต้มล้วง 10/10 refills steal stamina to 10/10 and clears cooldown")

	var st_before: int = int(save_mgr.call("get_current_stage"))
	btn_skip.pressed.emit()
	_assert(int(save_mgr.call("get_current_stage")) == st_before + 5, "ข้าม +5 ด่าน advances stage by +5 (%d -> %d)" % [st_before, int(save_mgr.call("get_current_stage"))])

	btn_unlock.pressed.emit()
	_assert(int(save_mgr.call("get_highest_unlocked_stage")) >= 50, "ปลดล็อกทุกด่าน unlocks up to Stage 50 (highest=%d)" % int(save_mgr.call("get_highest_unlocked_stage")))

	btn_boss.pressed.emit()
	await process_frame
	_assert(int(patrol.get("_current_wave")) == 10, "เสกบอสทันที spawns Wave 10 Boss immediately (wave=%d)" % int(patrol.get("_current_wave")))
	_assert(not dbg_modal.visible, "เสกบอสทันที closes DBG Dev Modal cleanly")

	# Verify [?] Help Modal has [เริ่มเกมใหม่ (Reset)] button
	var info_script: GDScript = load("res://scenes/common/info_popup_modal.gd") as GDScript
	var help_modal: Control = info_script.call("show_topic", patrol, "patrol") as Control
	await process_frame
	var help_reset_btn: Button = help_modal.find_child("BtnHelpResetGame", true, false) as Button
	_assert(help_reset_btn != null and help_reset_btn.visible, "[?] modal contains visible [เริ่มเกมใหม่ (Reset)] button")
	# First tap arms confirmation; second tap triggers clean full reset & onboarding!
	help_reset_btn.pressed.emit()
	_assert(help_reset_btn.text.find("ยืนยัน") != -1, "[?] Reset button asks for 2nd tap confirmation first")
	help_reset_btn.pressed.emit()
	await process_frame
	await process_frame
	_assert(not bool(save_mgr.state.get("onboarding_completed", true)), "Reset from [?] modal resets onboarding_completed to false")
	_assert(int(save_mgr.state.get("cash", -1)) == 0 and int(save_mgr.state.get("gems", -1)) == 0, "Reset wipes Cash & Gems back to 0")
	_assert(bool(main_inst.call("is_onboarding_visible")), "Reset opens fresh FTUE / Character Creator screen immediately")

	# Also verify Red [เริ่มต้นใหม่ / Reset Save] button inside DBG Dev Modal wipes & restarts directly
	save_mgr.state["onboarding_completed"] = true
	save_mgr.add_cash(50000)
	main_inst.call("_on_onboarding_finished")
	await process_frame
	main_inst.call("open_debug_dev_modal")
	await process_frame
	btn_reset.pressed.emit()
	await process_frame
	await process_frame
	_assert(not bool(save_mgr.state.get("onboarding_completed", true)) and int(save_mgr.state.get("cash", -1)) == 0, "DBG Red [เริ่มต้นใหม่ / Reset Save] wipes save cleanly")
	_assert(bool(main_inst.call("is_onboarding_visible")) and not dbg_modal.visible, "DBG Reset closes modal and restarts fresh Character Creation")

	main_inst.queue_free()
	print("=== Hotfix M.2 Headless QA Summary: %d PASSED, %d FAILED ===" % [_pass_count, _fail_count])
	quit(0 if _fail_count == 0 else 1)
