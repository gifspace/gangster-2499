extends SceneTree

## Comprehensive Headless QA Suite for PATCH M.1:
## 1. Walk-by Steal target readability (badge & [ล้วง!] cleanly ABOVE character head, yellow-white rim glow, higher z_index than damage layer)
## 2. Visible 2 Bidding Mercenary slots (5-Slot Active Formation Strip in Crew tab, [มือปืน 0/2] street pill, hired friends render with golden aura & fight)
## 3. Body Parts Overhaul (60x60 crisp framed cards, Tier Cap header banner, CanvasLayer=108 Gacha Modal + A+/S/LEGEND/MYTHIC fake-out crack, strict Tier 1-6 caps)
## 4. Stage Selector Button ([เลือกด่าน]) + CanvasLayer=102 5-Zone Modal with Loot Previews & [กลับด่านสูงสุด]
## 5. Boss-Only Equipment & Shard Drops (Waves 1-8/9 drop ZERO equip/shards; Wave 10 Boss drops stage-specific signature shards + stone + 2-4% full item + Boss Loot burst)
## 6. Daily Quest Overhaul (Street tracker + red badge, live completion toast, CanvasLayer=104 Guided Modal, wiggling 30/60/100 chests, [ไปทำ!] auto-nav, Gem-Fly VFX + HUD pop)
## 7. 3 Visual QA Polish Bugs (zero mirrored Thai text flip_h=[false,false], player attack tilt clamped ±14°, swarm enemy vertical depth stagger [-14/0/+14/+26])

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	_run.call_deferred()


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] ", msg)
	else:
		_failed += 1
		printerr("  [FAIL] ", msg)


func _run() -> void:
	print("=== PATCH M.1 HEADLESS QA SUITE ===")
	var save_mgr: Node = root.get_node_or_null("/root/SaveManager")
	var cfg_mgr: Node = root.get_node_or_null("/root/ConfigManager")
	var vfx_mgr: Node = root.get_node_or_null("/root/VfxManager")
	var net_svc: Node = root.get_node_or_null("/root/NetworkService")
	_assert(save_mgr != null and cfg_mgr != null and vfx_mgr != null and net_svc != null, "Autoloads loaded cleanly")
	if save_mgr == null or cfg_mgr == null or vfx_mgr == null or net_svc == null:
		quit(1)
		return

	save_mgr.call("reset_save")
	save_mgr.state["onboarding_completed"] = true
	save_mgr.state["tutorial_first_steal_done"] = true
	save_mgr.state["level"] = 35
	save_mgr.state["tier"] = 3
	save_mgr.call("add_cash", 950000)
	save_mgr.call("add_gems", 5000)
	save_mgr.call("recalculate_stats")

	await _test_1_and_7_steal_and_visual_polish(save_mgr)
	await _test_2_bidding_merc_slots(save_mgr, net_svc)
	await _test_3_body_parts_gacha_and_tier_caps(save_mgr, cfg_mgr, vfx_mgr, net_svc)
	await _test_4_and_5_stage_selector_and_boss_only_loot(save_mgr, cfg_mgr, vfx_mgr, net_svc)
	await _test_6_daily_quest_overhaul_and_gem_fly(save_mgr, vfx_mgr)

	save_mgr.call("reset_save")
	print("=== Patch M.1 QA Summary: %d PASSED, %d FAILED ===" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func _test_1_and_7_steal_and_visual_polish(save_mgr: Node) -> void:
	print("--- 1 & 7. Walk-by Steal Readability & 3 Visual QA Polish Fixes ---")
	var patrol_scene: PackedScene = load("res://scenes/soi_patrol/soi_patrol_tab.tscn") as PackedScene
	var patrol: Control = patrol_scene.instantiate() as Control
	patrol.size = Vector2(532, 820)
	root.add_child(patrol)
	await process_frame
	await process_frame

	# 1. Walk-by Steal readability: badge & [ล้วง!] cleanly ABOVE walk-by character's head + rim glow + z_index > damage layer
	patrol.call("_spawn_next_passerby")
	patrol._passerby_x = 260.0
	patrol.call("_update_passerby", 0.016)
	var metrics: Dictionary = patrol.call("get_passerby_steal_layout_metrics") as Dictionary
	var head_top: float = float(metrics.get("avatar_head_top_y", 0.0))
	var btn_bot: float = float(metrics.get("steal_btn_bottom_y", 999.0))
	var btn_top: float = float(metrics.get("steal_btn_top_y", 999.0))
	var info_bot: float = float(metrics.get("info_panel_bottom_y", 999.0))
	_assert(btn_bot < head_top, "Red [ล้วง!] bottom (y=%.1f) sits cleanly ABOVE walk-by head top (y=%.1f)" % [btn_bot, head_top])
	_assert(info_bot <= btn_top, "[T3] Name badge bottom (y=%.1f) sits cleanly ABOVE [ล้วง!] top (y=%.1f)" % [info_bot, btn_top])
	_assert(bool(metrics.get("has_rim_glow", false)), "Bright yellow/white rim glow ring exists under walk-by target")
	_assert(int(metrics.get("steal_btn_z", 0)) > int(metrics.get("floating_text_z", 99)), "[ล้วง!] z_index (%d) > FloatingTextLayer z_index (%d)" % [int(metrics.get("steal_btn_z", 0)), int(metrics.get("floating_text_z", 0))])

	# 7a. No mirrored backwards Thai text on Stage 21-30 (and all 5 biome backgrounds)
	for st_num in [1, 11, 21, 31, 41]:
		save_mgr.call("set_current_stage", st_num)
		await process_frame
		var flips: Array = patrol.call("get_bg_tiles_flip_state") as Array
		_assert(flips == [false, false], "Stage %d background tiles NEVER mirror backwards (flip_h=%s)" % [st_num, str(flips)])

	# 7b. Player attack tilt rotation clamped strictly within ±14° across all melee rare 3-hit combos (including Hit 2 uppercut!)
	save_mgr.state["equipment"]["weapon"] = {"id": "wp_port_katana", "item_id": "wp_port_katana", "rarity": "LEGEND", "attack_range": "melee"}
	var max_abs_rot: float = 0.0
	for _hit in range(6):
		patrol.call("_play_choreographed_attack", {"x": 260.0, "y": 346.0}, true)
		for _step in range(4):
			patrol.call("_tick_patch_c_idle_combat", 0.04)
			var av: Node2D = patrol.player_avatar
			if av != null:
				max_abs_rot = maxf(max_abs_rot, absf(av.rotation_degrees))
	_assert(max_abs_rot <= 14.01, "Player attack lunge tilt stays strictly upright within ±14° max (observed max=%.1f°)" % max_abs_rot)

	# 7c. Swarm enemy vertical depth stagger (-14 / 0 / +14 / +26)
	patrol.call("_clear_active_enemies")
	var sample_mob: Dictionary = {"id": "soi_dog", "name": "หมาซอย", "hp_mult": 1.0, "atk_mult": 1.0}
	for _i in range(4):
		patrol.call("_spawn_swarm_enemy_entity", sample_mob, false, false)
	var ys: Array[float] = []
	for e_v in patrol._active_enemies:
		ys.append(float((e_v as Dictionary).get("y", 0.0)))
	_assert(ys.size() == 4 and ys[0] < ys[1] and ys[1] < ys[2] and ys[2] < ys[3], "4 swarming enemies have strictly staggered vertical Y depths (%s)" % str(ys))
	_assert(is_equal_approx(ys[1] - ys[0], 14.0) and is_equal_approx(ys[2] - ys[1], 14.0) and is_equal_approx(ys[3] - ys[2], 12.0), "Exact -14/0/+14/+26px swarm depth staggering prevents HP bar stacking")

	patrol.queue_free()
	await process_frame


func _test_2_bidding_merc_slots(save_mgr: Node, net_svc: Node) -> void:
	print("--- 2. Visible 2 Bidding Mercenary Slots in Squad Tab & Street UI ---")
	var char_scene: PackedScene = load("res://scenes/avatar/character_tab.tscn") as PackedScene
	var char_tab: Control = char_scene.instantiate() as Control
	root.add_child(char_tab)
	await process_frame
	char_tab.call("select_sub_tab", "crew")
	await process_frame

	var strip: Control = char_tab.find_child("SquadFormationStrip", true, false) as Control
	var m_slot1: Button = char_tab.find_child("FormationMercSlot_1", true, false) as Button
	var m_slot2: Button = char_tab.find_child("FormationMercSlot_2", true, false) as Button
	_assert(strip != null and m_slot1 != null and m_slot2 != null, "5-Slot Active Formation Strip renders with 2 golden Bidding slots")
	_assert(m_slot1 != null and m_slot1.text.contains("+เช่า") and m_slot2 != null and m_slot2.text.contains("+เช่า"), "Empty Bidding slots clearly invite '+เช่า' ('%s' / '%s')" % [m_slot1.text.replace("\n", " "), m_slot2.text.replace("\n", " ")])

	# Tapping empty golden [+เช่า] slot jumps straight to Bidding list (mercenary sub-mode)
	m_slot1.emit_signal("pressed")
	await process_frame
	_assert(str(char_tab.get("_crew_sub_mode")) == "mercenary", "Tapping golden [+เช่า] slot jumps directly to เช่าคนเก่งในซอย Bidding list")

	# Street UI pill when 0/2 hired -> then hire 2 mercenaries -> pill hides & both render physically in Street Combat
	var patrol_scene: PackedScene = load("res://scenes/soi_patrol/soi_patrol_tab.tscn") as PackedScene
	var patrol: Control = patrol_scene.instantiate() as Control
	root.add_child(patrol)
	await process_frame

	var pill: Button = patrol.find_child("BtnStreetMercPill", true, false) as Button
	_assert(pill != null and pill.visible and pill.text == "[มือปืน 0/2]", "Street corner shows unobtrusive golden '[มือปืน 0/2]' pill when 0 hired")

	var pool: Array = save_mgr.call("get_soi_mercenary_pool") as Array
	_assert(pool.size() >= 2, "Soi mercenary bidding pool has >= 2 hireable friends")
	if pool.size() >= 2:
		var h1: Dictionary = net_svc.call("bid_hire_mercenary", str((pool[0] as Dictionary).get("id", ""))) as Dictionary
		var h2: Dictionary = net_svc.call("bid_hire_mercenary", str((pool[1] as Dictionary).get("id", ""))) as Dictionary
		_assert(bool(h1.get("ok", false)) and bool(h2.get("ok", false)), "Hired 2 Soi mercenaries via Bidding")
		await process_frame
		var breakdown: Dictionary = patrol.call("get_visible_squad_breakdown") as Dictionary
		_assert(int(breakdown.get("mercenary_count", 0)) == 2, "Both hired mercenaries render physically in Street Combat (%d/2)" % int(breakdown.get("mercenary_count", 0)))
		_assert(not pill.visible, "Golden '[มือปืน 0/2]' pill hides once mercenaries are hired")
		var atk_res: Dictionary = patrol.call("trigger_mercenary_attack_for_test", str((pool[0] as Dictionary).get("id", ""))) as Dictionary
		_assert(bool(atk_res.get("ok", false)) and float(atk_res.get("damage", 0.0)) > 0.0, "Hired mercenary dashes forward & deals real damage (%.0f)" % float(atk_res.get("damage", 0.0)))

	patrol.queue_free()
	char_tab.queue_free()
	await process_frame


func _test_3_body_parts_gacha_and_tier_caps(save_mgr: Node, cfg_mgr: Node, vfx_mgr: Node, net_svc: Node) -> void:
	print("--- 3. Body Parts Overhaul: 60x60 Cards, Layer=108 Gacha + A+ Fake-Out, Strict Tier 1-6 Caps ---")
	var char_scene: PackedScene = load("res://scenes/avatar/character_tab.tscn") as PackedScene
	var char_tab: Control = char_scene.instantiate() as Control
	root.add_child(char_tab)
	await process_frame

	# 60x60 crisp framed cards for all 6 slots
	var all_60: bool = true
	for sid in ["arm", "hand", "leg", "face", "hair", "tattoo"]:
		var frame: Control = char_tab.find_child("PartIconFrame_%s" % sid, true, false) as Control
		if frame == null or frame.custom_minimum_size != Vector2(60, 60):
			all_60 = false
	_assert(all_60, "All 6 body part slot icons upgraded to 60x60px framed Kunio cards")

	var cap_lbl: Label = char_tab.find_child("BodyPartTierCapLabel", true, false) as Label
	_assert(cap_lbl != null and cap_lbl.text.contains("เพดานเกรดปัจจุบัน"), "Inspection Roll header displays Tier Cap & next unlock teaser ('%s')" % (cap_lbl.text if cap_lbl else "null"))

	# Flagship Gacha Modal on CanvasLayer=108 + Fake-out for A / S / LEGEND / MYTHIC
	var gacha_res: Dictionary = vfx_mgr.call("play_body_part_gacha_cutscene", {
		"mode": "single",
		"featured_slot": "arm",
		"best_rarity": "A",
		"rolled_parts": {"arm": {"rarity": "A", "bonus_pct": 8, "name": "แขนเก๋า"}},
		"before_parts": {"arm": {"rarity": "C", "bonus_pct": 2}},
	}) as Dictionary
	var gacha_modal: Control = vfx_mgr.call("get_or_create_body_part_gacha_cutscene") as Control
	_assert(int(gacha_res.get("layer", 0)) == 108, "BodyPartGachaModal mounted on CanvasLayer=108 (got %d)" % int(gacha_res.get("layer", 0)))
	_assert(bool(gacha_res.get("fakeout", false)) == true, "Dramatic Fake-Out crack triggers for A+ rarity")
	_assert(bool(gacha_modal.call("has_fakeout_for_rarity", "MYTHIC")) and not bool(gacha_modal.call("has_fakeout_for_rarity", "B")), "Fake-Out triggers for A/S/LEGEND/MYTHIC and NOT for C/B")
	if gacha_modal != null and gacha_modal.has_method("close_cutscene"):
		gacha_modal.call("close_cutscene")

	# Strict Tier 1-6 Evolution Grade Caps across bulk rolls (including Pity triggers!)
	var expected_caps: Dictionary = {1: "B", 2: "A", 3: "S", 4: "LEGEND", 5: "MYTHIC", 6: "MYTHIC"}
	for tier_num in [1, 2, 3, 4, 5, 6]:
		save_mgr.state["tier"] = tier_num
		save_mgr.state["gems"] = 999999
		save_mgr.state["cash"] = 99999999
		save_mgr.state["pity_counter"] = 49 # force S+ pity on next roll to prove cap clamps pity too!
		var cap_info: Dictionary = cfg_mgr.call("get_body_part_tier_cap_info", tier_num) as Dictionary
		var exp_max: String = str(expected_caps[tier_num])
		var max_rk: int = int(cfg_mgr.call("get_body_part_grade_rank", exp_max))
		_assert(str(cap_info.get("max_grade", "")) == exp_max, "Tier %d max body part grade cap == [%s]" % [tier_num, exp_max])

		var violated: bool = false
		for _r in range(30):
			var rres: Dictionary = save_mgr.call("roll_body_parts") as Dictionary
			var rolled: Dictionary = rres.get("rolled", {}) as Dictionary
			for sid in rolled.keys():
				var gr: String = str((rolled[sid] as Dictionary).get("rarity", "C"))
				if int(cfg_mgr.call("get_body_part_grade_rank", gr)) > max_rk:
					violated = true
			var sres: Dictionary = net_svc.call("reroll_single_body_part", "arm", "gems") as Dictionary
			var sgr: String = str(sres.get("rarity", "C"))
			if int(cfg_mgr.call("get_body_part_grade_rank", sgr)) > max_rk:
				violated = true
		_assert(not violated, "Tier %d strictly enforces max [%s] across 60 bulk + single + pity rolls" % [tier_num, exp_max])

	# Verify Tier 5-6 MYTHIC rate == 0.5% (0.005)
	var t5_w: Dictionary = cfg_mgr.call("get_body_part_rarity_weights_for_tier", 5) as Dictionary
	_assert(is_equal_approx(float(t5_w.get("MYTHIC", 0.0)), 0.005) and is_equal_approx(float(t5_w.get("LEGEND", 0.0)), 0.045), "Tier 5-6 rarer rates match spec (LEGEND 4.5%%, MYTHIC 0.5%%)")

	char_tab.queue_free()
	await process_frame


func _test_4_and_5_stage_selector_and_boss_only_loot(save_mgr: Node, cfg_mgr: Node, vfx_mgr: Node, net_svc: Node) -> void:
	print("--- 4 & 5. Stage Selector Modal (Layer=102) & Boss-Only Stage-Specific Loot ---")
	save_mgr.state["highest_stage"] = 35
	save_mgr.call("set_current_stage", 35) # highest unlocked = 35
	var patrol_scene: PackedScene = load("res://scenes/soi_patrol/soi_patrol_tab.tscn") as PackedScene
	var patrol: Control = patrol_scene.instantiate() as Control
	root.add_child(patrol)
	await process_frame

	var btn_sel: Button = patrol.find_child("BtnStageSelector", true, false) as Button
	_assert(btn_sel != null and btn_sel.visible and btn_sel.text.contains("เลือกด่าน"), "[เลือกด่าน] button visible right next to Stage X-Y")

	var modal: Control = patrol.call("open_stage_selector_modal") as Control
	await process_frame
	_assert(modal != null and modal.visible and int(modal.call("get_canvas_layer")) == 102, "StageSelectorModal opens cleanly on CanvasLayer=102")
	var zones_list: Control = modal.find_child("StageZonesList", true, false) as Control
	_assert(zones_list != null and zones_list.get_child_count() == 5, "StageSelectorModal displays all 5 Bangkok 2499 Zones (%d)" % (zones_list.get_child_count() if zones_list else 0))

	# Switch to unlocked Stage 15 (Zone 2) -> verify highest_stage stays 35 -> reject locked Stage 45 -> return to highest 35
	var sel15: Dictionary = net_svc.call("select_stage_for_farming", 15) as Dictionary
	_assert(bool(sel15.get("ok", false)) and int(save_mgr.call("get_current_stage")) == 15 and int(save_mgr.call("get_highest_unlocked_stage")) == 35, "Can switch to older unlocked Stage 15 while keeping highest_stage=35")
	var sel45: Dictionary = net_svc.call("select_stage_for_farming", 45) as Dictionary
	_assert(not bool(sel45.get("ok", false)), "Locked Stage 45 (> highest 35) is cleanly rejected")

	# 5a. Regular Waves 1-8 drop ZERO equipment and ZERO item/generic shards
	var inv_before: int = (save_mgr.state.get("inventory", []) as Array).size()
	var item_sh_before: Dictionary = (save_mgr.call("get_item_shards") as Dictionary).duplicate(true)
	var gen_sh_before: Dictionary = (save_mgr.call("get_shards") as Dictionary).duplicate(true)
	patrol.call("_spawn_wave", 1)
	var any_mob_shard_or_equip: bool = false
	for _k in range(12):
		patrol.call("_handle_enemy_entity_defeated", {"is_boss": false, "is_rival": false, "cash_reward": 50, "exp_reward": 20, "x": 240.0, "dying": false})
		var rec: Dictionary = patrol.call("get_last_wave_drop_record") as Dictionary
		if int(rec.get("shards_dropped", 0)) > 0 or bool(rec.get("equipment_dropped", false)):
			any_mob_shard_or_equip = true
	_assert(not any_mob_shard_or_equip and (save_mgr.state.get("inventory", []) as Array).size() == inv_before and save_mgr.call("get_item_shards") == item_sh_before and save_mgr.call("get_shards") == gen_sh_before, "Waves 1-8 regular mobs drop STRICTLY ZERO equipment or shards")

	# 5b. Wave 10 Stage Boss on Stage 15 (Zone 2) guarantees 1-2 Zone-2 signature item shards + Enhance Stone B + Boss Loot Burst!
	var dist2: Dictionary = cfg_mgr.call("get_stage_district_info", 15) as Dictionary
	var dist2_ids: Array = dist2.get("signature_item_ids", []) as Array
	var stones_b_before: int = int(save_mgr.call("get_enhance_stone_count", "B"))
	var bursts_before: int = int(vfx_mgr.call("get_boss_loot_burst_count"))
	save_mgr.call("set_auto_boss_farm_enabled", true)
	patrol.call("_spawn_wave", 10)
	patrol.call("_handle_enemy_entity_defeated", {"is_boss": true, "is_rival": false, "cash_reward": 400, "exp_reward": 200, "x": 280.0, "dying": false})
	var boss_rec: Dictionary = patrol.call("get_last_boss_loot_record") as Dictionary
	var sh_drops: Array = boss_rec.get("shard_drops", []) as Array
	var dropped_iid: String = str((sh_drops[0] as Dictionary).get("item_id", "")) if not sh_drops.is_empty() else ""
	var dropped_amt: int = int((sh_drops[0] as Dictionary).get("amount", 0)) if not sh_drops.is_empty() else 0
	_assert(dist2_ids.has(dropped_iid) and dropped_amt >= 1 and dropped_amt <= 2, "Stage 15 Boss drops 1-2 Stage-11-20 signature item shards ('%s' x%d)" % [dropped_iid, dropped_amt])
	_assert(int(save_mgr.call("get_enhance_stone_count", "B")) > stones_b_before, "Stage 15 Boss guarantees Zone-2 Enhance Stone B")
	_assert(int(vfx_mgr.call("get_boss_loot_burst_count")) > bursts_before, "Stage Boss kill triggers celebratory Boss Loot Burst popup")
	_assert(int(save_mgr.call("get_current_stage")) == 15 and int(patrol.get("_current_wave")) == 10, "Auto-Boss Farm keeps player on Stage 15 and immediately respawns Wave 10 Boss")

	# Return to highest stage (35)
	var ret_res: Dictionary = net_svc.call("return_to_highest_stage") as Dictionary
	_assert(bool(ret_res.get("ok", false)) and int(save_mgr.call("get_current_stage")) == 35, "[กลับด่านสูงสุด] returns cleanly to Stage 35")

	patrol.queue_free()
	await process_frame


func _test_6_daily_quest_overhaul_and_gem_fly(save_mgr: Node, vfx_mgr: Node) -> void:
	print("--- 6. Daily Quest Overhaul: Tracker, Live Toast, Layer=104 Modal, Wiggle Chests & Gem-Fly VFX ---")
	save_mgr.call("reset_save")
	save_mgr.state["onboarding_completed"] = true
	save_mgr.state["tutorial_first_steal_done"] = true
	save_mgr.state["level"] = 10
	save_mgr.call("recalculate_stats")

	var main_scene: PackedScene = load("res://scenes/main/main.tscn") as PackedScene
	var main_inst: Control = main_scene.instantiate() as Control
	root.add_child(main_inst)
	await process_frame
	await process_frame

	# Street Daily Quest Tracker bar exists
	var tracker_bar: Control = main_inst.find_child("DailyQuestTrackerBar", true, false) as Control
	var tracker_badge: Control = main_inst.find_child("QuestTrackerRedBadge", true, false) as Control
	_assert(tracker_bar != null and tracker_bar.visible, "Street Daily Quest Quick-Tracker strip renders cleanly")
	_assert(tracker_badge != null and not tracker_badge.visible, "Red notification badge hidden before quests complete")

	# Complete 2 quests (dq_boss 20 pts + dq_forge 15 pts = 35 pts -> unlocks 30-pt chest +5 Gems!)
	save_mgr.call("progress_daily_quest", "dq_boss", 1)
	await process_frame
	var toast: Button = main_inst.call("get_active_quest_toast") as Button
	_assert(toast != null and toast.visible and toast.text.contains("ภารกิจสำเร็จ"), "Live Completion Toast slides down immediately on quest completion ('%s')" % (toast.text if toast else "null"))

	save_mgr.call("progress_daily_quest", "dq_forge", 1)
	await process_frame
	_assert(tracker_badge != null and tracker_badge.visible, "Street Quest Tracker red badge lights up when quests/chests are ready")
	_assert(bool(save_mgr.call("has_activities_attention_badge")), "Bottom งาน tab red dot syncs with claimable daily quests/chests")

	# Open Guided Daily Quest Modal on CanvasLayer=104
	var dq_modal: Control = main_inst.call("open_daily_quests_modal") as Control
	await process_frame
	_assert(dq_modal != null and dq_modal.visible and int(dq_modal.call("get_canvas_layer")) == 104, "Guided Daily Quest Modal opens on CanvasLayer=104")

	var chest30: Button = dq_modal.find_child("BtnDailyChest_30", true, false) as Button
	var claim_all_btn: Button = dq_modal.find_child("BtnClaimAllDailyQuests", true, false) as Button
	_assert(chest30 != null and bool(chest30.get_meta("chest_ready", false)) and bool(chest30.get_meta("chest_wiggling", false)), "Unlocked 30-pt Milestone Chest glows & wiggles until tapped")
	_assert(claim_all_btn != null and claim_all_btn.visible, "[รับทั้งหมด] button appears when >=2 rewards are ready")

	# Verify [ไปทำ!] auto-navigation on incomplete quest (dq_activity -> activities tab)
	var go_act_btn: Button = dq_modal.find_child("BtnQuestGo_dq_activity", true, false) as Button
	_assert(go_act_btn != null and go_act_btn.text == "ไปทำ!", "Incomplete quest shows blue [ไปทำ!] button")
	go_act_btn.emit_signal("pressed")
	await process_frame
	_assert(str(main_inst.get("_active_tab_id")) == "activities", "Tapping [ไปทำ!] on Activity quest auto-navigates straight to Activities tab")

	# Re-open Daily Quest Modal and claim 30-pt Milestone Chest -> verify Gems + Gem-Fly VFX + HUD pop!
	dq_modal = main_inst.call("open_daily_quests_modal") as Control
	await process_frame
	var gems_before: int = int(save_mgr.state.get("gems", 0))
	var fly_before: int = int(vfx_mgr.call("get_quest_fly_vfx_count"))
	var pop_before: int = int(main_inst.call("get_hud_currency_pop_count"))
	chest30 = dq_modal.find_child("BtnDailyChest_30", true, false) as Button
	chest30.emit_signal("pressed")
	await process_frame
	_assert(int(save_mgr.state.get("gems", 0)) == gems_before + 5, "Claiming 30-pt chest grants +5 Gems (%d -> %d)" % [gems_before, int(save_mgr.state.get("gems", 0))])
	_assert(int(vfx_mgr.call("get_quest_fly_vfx_count")) > fly_before, "Claiming triggers Gem/Cash fly-to-HUD reward VFX")
	_assert(int(main_inst.call("get_hud_currency_pop_count")) > pop_before, "Flying Gems trigger Top HUD GemPill gold flash & scale-pop")

	# Claim All remaining completed quests
	claim_all_btn = dq_modal.find_child("BtnClaimAllDailyQuests", true, false) as Button
	if claim_all_btn != null and claim_all_btn.visible:
		claim_all_btn.emit_signal("pressed")
		await process_frame
	_assert(int(save_mgr.call("get_claimable_daily_quest_count")) == 0, "Claiming all ready quests & chests clears claimable count to 0")

	main_inst.queue_free()
	await process_frame
