extends SceneTree

## Comprehensive Headless QA Suite for PATCH L:
## 1. Top HUD numeric labels visible (clip_text=false, OVERRUN_NO_TRIMMING, white/gold outlined, non-zero min width)
## 2. Enemy elemental status icons strictly 18x18px non-overlapping HBoxContainer with 4px spacing & xN stack badge
## 3. Strict 3-lane vertical separation (Sky 10%-22%, Upper Sidewalk 26%-44% with anti-collision, Front Combat 58%-88% below [ล้วง!])
## 4. Player avatar arm_overlay uses fitted dual-forearm wrap anchored at BODY_SPRITE_POS/SCALE (zero 3rd arm)
## 5. Combat skill icons uncropped (EXPAND_IGNORE_SIZE + 6px padding + distinct colors); RO Crit starburst ~42% (82x60), centered dmg, 0.55s lifetime
## 6. Crew hiring tab displays bright 1956 Kunio portraits (all 5 WebP exist) and ร้านโชห่วย moved to [ร้านค้า] modal
## 7. Rebalanced RO stats (Base 50%-65% vs Bonus 35%-50%), ASPD cap 3.5/s + excess AGI -> Evade% (cap 45%), AURA DR/CDR curve (~180-200 AURA to cap)
## 8. Steal panel has TWO side-by-side refill buttons: Cash +3 ticket (3/day escalating) & Gem 10/10 (15G)
## 9. Stage 21-30 cinema background exists & loads cleanly (540x960)
## 10. DBG button visibility controlled cleanly by UIStyle2499.is_debug_ui_allowed()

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
	print("=== PATCH L HEADLESS QA SUITE ===")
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
	save_mgr.state["level"] = 25
	save_mgr.state["tier"] = 3
	save_mgr.call("add_cash", 437800)
	save_mgr.call("add_gems", 36)
	save_mgr.call("recalculate_stats")

	await _test_1_and_10_top_hud_and_dbg(save_mgr)
	await _test_2_3_5_8_street_combat_and_steal(save_mgr, vfx_mgr, net_svc)
	await _test_4_avatar_fitted_arm_wrap(save_mgr)
	await _test_6_crew_portraits_and_shop_modal(save_mgr)
	await _test_7_ro_stat_balance_aspd_aura(save_mgr)
	await _test_9_stage_21_30_bg()

	save_mgr.call("reset_save")
	print("=== Patch L QA Summary: %d PASSED, %d FAILED ===" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func _test_1_and_10_top_hud_and_dbg(_save_mgr: Node) -> void:
	print("--- 1 & 10. Top HUD Numeric Labels & DBG Button ---")
	var main_scene: PackedScene = load("res://scenes/main/main.tscn") as PackedScene
	var main_inst: Control = main_scene.instantiate() as Control
	root.add_child(main_inst)
	await process_frame
	await process_frame

	var cash_lbl: Label = main_inst.get_node_or_null("%CashLabel") as Label
	var gems_lbl: Label = main_inst.get_node_or_null("%GemsLabel") as Label
	var stam_lbl: Label = main_inst.get_node_or_null("%StaminaLabel") as Label
	var fight_lbl: Label = main_inst.find_child("FightStaminaLabel", true, false) as Label

	_assert(cash_lbl != null and not cash_lbl.clip_text and cash_lbl.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING and cash_lbl.text.contains("K"), "CashLabel visible, non-clipping, formatted ('%s')" % (cash_lbl.text if cash_lbl else "null"))
	_assert(gems_lbl != null and not gems_lbl.clip_text and gems_lbl.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING and gems_lbl.text == "36", "GemsLabel visible, non-clipping, exact value ('%s')" % (gems_lbl.text if gems_lbl else "null"))
	_assert(stam_lbl != null and not stam_lbl.clip_text and stam_lbl.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING and stam_lbl.text.contains("/10"), "StaminaLabel visible, non-clipping, shows X/10 ('%s')" % (stam_lbl.text if stam_lbl else "null"))
	_assert(fight_lbl != null and not fight_lbl.clip_text and fight_lbl.text.contains("/5"), "FightStaminaLabel visible, non-clipping, shows X/5 ('%s')" % (fight_lbl.text if fight_lbl else "null"))
	_assert(cash_lbl.get_theme_constant("outline_size") == 2 and gems_lbl.get_theme_constant("outline_size") == 2 and stam_lbl.get_theme_constant("outline_size") == 2, "Top HUD numeric labels have crisp outline_size=2")
	_assert(cash_lbl.get_combined_minimum_size().x > 20.0 and gems_lbl.get_combined_minimum_size().x > 10.0 and stam_lbl.get_combined_minimum_size().x > 18.0, "Top HUD labels have non-zero minimum widths (no 0px collapse)")

	var dbg_btn: Button = main_inst.get_node_or_null("%DebugToggleButton") as Button
	_assert(dbg_btn != null and dbg_btn.visible == bool(main_inst.call("is_debug_ui_allowed")), "DBG button visibility matches is_debug_ui_allowed() (debug=%s)" % str(main_inst.call("is_debug_ui_allowed")))

	main_inst.queue_free()
	await process_frame


func _test_2_3_5_8_street_combat_and_steal(save_mgr: Node, vfx_mgr: Node, net_svc: Node) -> void:
	print("--- 2, 3, 5 & 8. Status Icons (18x18), 3-Lane Separation, Skill Icons, Crit Starburst, Dual Steal Buttons ---")
	var patrol_scene: PackedScene = load("res://scenes/soi_patrol/soi_patrol_tab.tscn") as PackedScene
	var patrol: Control = patrol_scene.instantiate() as Control
	patrol.size = Vector2(532, 820)
	root.add_child(patrol)
	await process_frame
	await process_frame

	# 2. Check enemy compact 18x18 non-overlapping status icons
	var front_e: Dictionary = patrol.call("_get_front_enemy") as Dictionary
	var s_row: HBoxContainer = front_e.get("status_row", null) as HBoxContainer
	var s_nodes: Dictionary = front_e.get("status_icon_nodes", {}) as Dictionary
	_assert(s_row != null and s_row.get_theme_constant("separation") == 4, "Enemy StatusIconsRow has 4px spacing")
	var poison_entry: Dictionary = s_nodes.get("poison", {}) as Dictionary
	var poison_holder: Control = poison_entry.get("holder", null) as Control
	var poison_icon: TextureRect = poison_entry.get("icon", null) as TextureRect
	_assert(poison_holder != null and poison_holder.custom_minimum_size == Vector2(18, 18), "Status icon holder strictly 18x18px")
	_assert(poison_icon != null and poison_icon.expand_mode == TextureRect.EXPAND_IGNORE_SIZE and poison_icon.size == Vector2(18, 18), "Status icon TextureRect strictly 18x18px (got %s, never 64x64)" % str(poison_icon.size if poison_icon else Vector2.ZERO))

	# 3. Strict 3-lane vertical separation
	patrol.call("_spawn_next_passerby")
	patrol._passerby_x = 260.0
	patrol.call("_update_passerby", 0.016)
	var steal_btn: Button = patrol.get_node_or_null("%StealPopupButton") as Button
	var info_panel: PanelContainer = patrol.get_node_or_null("%PasserbyInfoPanel") as PanelContainer
	var player_oh: Control = patrol._player_overhead_root
	var steal_bottom_y: float = steal_btn.position.y + steal_btn.custom_minimum_size.y
	_assert(info_panel.position.y >= 100.0 and steal_bottom_y <= 182.0, "Walk-by tag & [ล้วง!] stay strictly in Upper Sidewalk Lane (y=%.0f..%.0f)" % [info_panel.position.y, steal_bottom_y])
	_assert(player_oh != null and player_oh.position.y >= steal_bottom_y + 30.0, "Front Combat player HP bar (y=%.0f) sits cleanly BELOW [ล้วง!] bottom (y=%.0f)" % [player_oh.position.y, steal_bottom_y])

	var pigeon_actor: Dictionary = patrol.call("_spawn_animated_event_actor", "test_pigeon", "pigeon", "นกพิราบส่งของ!", Callable()) as Dictionary
	var pigeon_root: Node2D = pigeon_actor.get("root", null) as Node2D
	_assert(pigeon_root != null and pigeon_root.position.y >= 40.0 and pigeon_root.position.y <= 92.0, "Pigeon sits strictly in Sky Lane (y=%.0f)" % (pigeon_root.position.y if pigeon_root else -1.0))

	var saleng_actor: Dictionary = patrol.call("_spawn_animated_event_actor", "test_saleng", "saleng", "รถซาเล้งผ่านมา!", Callable()) as Dictionary
	var saleng_root: Node2D = saleng_actor.get("root", null) as Node2D
	var saleng_badge: Button = saleng_actor.get("badge_btn", null) as Button
	saleng_root.position.x = 260.0
	patrol.call("_sync_event_actor_controls", saleng_actor)
	var p_rect := Rect2(info_panel.position, Vector2(maxf(info_panel.size.x, 132.0), maxf(info_panel.size.y, 24.0)))
	var b_rect := Rect2(saleng_badge.position, Vector2(maxf(saleng_badge.size.x, 140.0), maxf(saleng_badge.size.y, 24.0)))
	_assert(not b_rect.intersects(p_rect), "Saleng badge (%s) horizontally avoids walk-by name tag (%s)" % [str(b_rect), str(p_rect)])

	# 5a. Skill icon buttons uncropped (EXPAND_IGNORE_SIZE + 6px inner padding)
	var moves_bar: Node = patrol._combat_moves_bar
	var slot0_btn: Button = moves_bar.find_child("SkillSlotBtn_0", true, false) as Button
	var slot0_icon: TextureRect = slot0_btn.get_node_or_null("SkillIcon") as TextureRect if slot0_btn != null else null
	_assert(slot0_icon != null and slot0_icon.position == Vector2(6.0, 6.0) and slot0_icon.size == Vector2(52.0, 52.0), "Skill icon has exact 6px inner padding (pos=%s, size=%s)" % [str(slot0_icon.position if slot0_icon else Vector2.ZERO), str(slot0_icon.size if slot0_icon else Vector2.ZERO)])
	_assert(slot0_icon != null and slot0_icon.expand_mode == TextureRect.EXPAND_IGNORE_SIZE and slot0_icon.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED, "Skill icon uncropped with EXPAND_IGNORE_SIZE + KEEP_ASPECT_CENTERED")

	# 5b. RO Crit Starburst ~42% scale (82x60), centered text, 0.55s lifetime
	vfx_mgr.call("reset_crit_cascade")
	var crit_pop: Control = vfx_mgr.call("spawn_ro_crit_damage", patrol.floating_text_layer, "2,499", Vector2(220, 280)) as Control
	var burst_tr: TextureRect = crit_pop.get_node_or_null("CritBurstSprite") as TextureRect
	var dmg_lbl: Label = crit_pop.get_node_or_null("CritDmgLabel") as Label
	_assert(burst_tr != null and burst_tr.size == Vector2(82.0, 60.0), "RO Crit starburst scaled to ~42%% (82x60, got %s)" % str(burst_tr.size if burst_tr else Vector2.ZERO))
	var burst_center_y: float = burst_tr.position.y + burst_tr.size.y * 0.5
	var dmg_center_y: float = dmg_lbl.position.y + dmg_lbl.size.y * 0.5
	_assert(absf(burst_center_y - dmg_center_y) <= 2.0, "Crit damage label centered directly in middle of starburst (%.1f vs %.1f)" % [dmg_center_y, burst_center_y])
	_assert(absf(float(crit_pop.get_meta("lifetime_sec", 0.0)) - 0.55) < 0.01, "RO Crit popup lifetime == 0.55s")

	# 8. Dual side-by-side Steal Refill buttons (Cash +3 ticket & Gem 10/10)
	var cash_ticket_btn: Button = patrol.find_child("BtnStealCashTicket", true, false) as Button
	var gem_refill_btn: Button = patrol.get_node_or_null("%BtnOliang") as Button
	_assert(cash_ticket_btn != null and cash_ticket_btn.visible and cash_ticket_btn.text.contains("+3"), "Cash steal ticket button visible side-by-side ('%s')" % (cash_ticket_btn.text if cash_ticket_btn else "null"))
	_assert(gem_refill_btn != null and gem_refill_btn.visible and gem_refill_btn.text.contains("10/10") and gem_refill_btn.text.contains("15G"), "Gem refill button visible side-by-side ('%s')" % (gem_refill_btn.text if gem_refill_btn else "null"))
	save_mgr.state["stamina"]["steal_current"] = 4
	var buy_res: Dictionary = net_svc.call("buy_daily_cash_shop_item", "cash_steal_refill") as Dictionary
	_assert(bool(buy_res.get("ok", false)) and int(buy_res.get("steal_current", 0)) == 7 and int(buy_res.get("steal_added", 0)) == 3, "Cash ticket adds exactly +3 steal charges (4 -> 7)")

	patrol.queue_free()
	await process_frame


func _test_4_avatar_fitted_arm_wrap(save_mgr: Node) -> void:
	print("--- 4. Avatar arm_overlay Fitted Dual-Forearm Wrap (Zero 3rd Arm) ---")
	var av_scene: PackedScene = load("res://scenes/avatar/kunio_avatar.tscn") as PackedScene
	var av: Node2D = av_scene.instantiate() as Node2D
	root.add_child(av)
	await process_frame

	var st: Dictionary = save_mgr.state.duplicate(true)
	st["body_parts"]["arm"] = {"rarity": "LEGEND", "bonus_pct": 20, "overlay_path": "res://assets/sprites/body_parts/arm_legend.webp"}
	av.call("apply_from_state", st)
	await process_frame

	var arm_ov: Sprite2D = av.call("get_body_part_overlay", "arm") as Sprite2D
	_assert(arm_ov != null and arm_ov.visible and arm_ov.texture != null, "arm_overlay renders fitted forearm wrap cleanly")
	_assert(arm_ov.position == Vector2(0, 18) and arm_ov.scale == Vector2(0.68, 0.68), "arm_overlay anchored 1:1 to BODY_SPRITE_POS/SCALE (pos=%s, scale=%s)" % [str(arm_ov.position), str(arm_ov.scale)])
	_assert(arm_ov.texture.resource_path.contains("arm_wrap_legend.webp"), "Legacy arm_legend.webp auto-remapped to fitted arm_wrap_legend.webp (%s)" % arm_ov.texture.resource_path)

	av.queue_free()
	await process_frame


func _test_6_crew_portraits_and_shop_modal(save_mgr: Node) -> void:
	print("--- 6. 1956 Kunio Crew Portraits & ร้านโชห่วย Moved to [ร้านค้า] Modal ---")
	for cid in ["crew_oliang_kid", "crew_somtum_auntie", "crew_tech_student", "crew_win_moto", "crew_fortune_teller"]:
		var ptex: Texture2D = UIStyle2499.get_crew_portrait_tex(cid)
		_assert(ptex != null, "1956 Kunio portrait loads for %s" % cid)

	var char_scene: PackedScene = load("res://scenes/avatar/character_tab.tscn") as PackedScene
	var char_tab: Control = char_scene.instantiate() as Control
	root.add_child(char_tab)
	await process_frame
	char_tab.call("select_sub_tab", "crew")
	await process_frame

	var portrait_node: TextureRect = char_tab.find_child("CrewPortrait_crew_fortune_teller", true, false) as TextureRect
	_assert(portrait_node != null and portrait_node.texture != null and portrait_node.texture.resource_path.contains("portrait_fortune_teller"), "Crew tab displays bright 1956 Kunio portrait for Fortune Teller")
	var cash_sinks_card: Control = char_tab.find_child("CashSinksCard", true, false) as Control
	_assert(cash_sinks_card == null or not cash_sinks_card.visible, "CashSinksCard (ร้านโชห่วย/กิจการ) removed/hidden from Crew tab")

	var shop_scene: PackedScene = load("res://scenes/main/shop_modal.tscn") as PackedScene
	var shop_modal: Control = shop_scene.instantiate() as Control
	root.add_child(shop_modal)
	await process_frame
	var corner_card: Control = shop_modal.find_child("CornerShopBuffsCard", true, false) as Control
	var oliang_btn: Button = shop_modal.find_child("BtnCornerBuff_oliang_cold", true, false) as Button
	_assert(corner_card != null and oliang_btn != null, "ร้านโชห่วยปากซอย (Cash Buff Shop) cleanly placed inside [ร้านค้า] modal")

	shop_modal.queue_free()
	char_tab.queue_free()
	await process_frame


func _test_7_ro_stat_balance_aspd_aura(save_mgr: Node) -> void:
	print("--- 7. RO Stat Balance (Base 50-65% / Bonus 35-50%), ASPD Cap 3.5/s -> Evade 45%, AURA Curve ---")
	save_mgr.call("reset_save")
	save_mgr.state["level"] = 68
	save_mgr.state["tier"] = 4
	save_mgr.state["occupation_id"] = "boxer_line"
	# Mid-late build: Base PWR=55, Base AGI=30, Base AURA=15 + S body parts + S weapon 3★+5
	save_mgr.state["stat_mastery"]["PWR"]["level"] = 55
	save_mgr.state["stat_mastery"]["AGI"]["level"] = 30
	save_mgr.state["stat_mastery"]["AURA"]["level"] = 15
	save_mgr.state["body_parts"]["arm"] = {"rarity": "S", "bonus_pct": 13}
	save_mgr.state["body_parts"]["leg"] = {"rarity": "S", "bonus_pct": 12}
	save_mgr.state["body_parts"]["tattoo"] = {"rarity": "A", "bonus_pct": 8}
	save_mgr.state["equipment"]["weapon"] = {"id": "wp_gold_guitar", "rarity": "S", "star": 3, "enhance": 5, "stats": {"PWR": 16, "DEX": 8}}
	save_mgr.call("recalculate_stats")

	var pwr_base: int = int(save_mgr.call("get_base_stat", "PWR"))
	var pwr_bonus: int = int(save_mgr.call("get_bonus_stat", "PWR"))
	var pwr_ratio: float = float(pwr_base) / float(maxi(pwr_base + pwr_bonus, 1))
	_assert(pwr_ratio >= 0.45 and pwr_ratio <= 0.70, "Lv.68 PWR Base/Total ratio balanced (~50%%-65%%): Base %d +%d (Base=%.1f%%)" % [pwr_base, pwr_bonus, pwr_ratio * 100.0])

	var aura_low_dr: float = float(save_mgr.computed_stats.get("def_damage_reduction_pct", 0.0))
	var aura_low_cdr: float = float(save_mgr.computed_stats.get("skill_cdr_pct", 0.0))
	_assert(aura_low_dr < 0.25 and aura_low_cdr < 0.12, "Low AURA (Base 15) does NOT hit DR/CDR caps (DR=%.1f%%, CDR=-%.1f%%)" % [aura_low_dr * 100.0, aura_low_cdr * 100.0])

	# Heavy AURA investment (~190 total AURA) reaches 55% DR & -40% CDR caps
	save_mgr.state["stat_mastery"]["AURA"]["level"] = 99
	save_mgr.state["body_parts"]["tattoo"] = {"rarity": "MYTHIC", "bonus_pct": 28}
	save_mgr.state["equipment"]["amulet"] = {"id": "am_benjapakee_soiluek", "rarity": "MYTHIC", "star": 5, "enhance": 10, "stats": {"AURA": 22, "LCK": 10}}
	save_mgr.call("recalculate_stats")
	var aura_hi: int = int(save_mgr.computed_stats.get("AURA", 0))
	var aura_hi_dr: float = float(save_mgr.computed_stats.get("def_damage_reduction_pct", 0.0))
	var aura_hi_cdr: float = float(save_mgr.computed_stats.get("skill_cdr_pct", 0.0))
	_assert(aura_hi >= 180 and aura_hi_dr >= 0.545 and aura_hi_cdr >= 0.395, "Dedicated AURA tank (total=%d) reaches 55%% DR (%.1f%%) & -40%% CDR (-%.1f%%)" % [aura_hi, aura_hi_dr * 100.0, aura_hi_cdr * 100.0])

	# High AGI hits 3.5/s ASPD cap and converts excess AGI into Evade % (capped at 45%)
	save_mgr.state["stat_mastery"]["AGI"]["level"] = 99
	save_mgr.state["body_parts"]["leg"] = {"rarity": "MYTHIC", "bonus_pct": 28}
	save_mgr.state["equipment"]["drip"] = {"id": "dr_white_silk_suit", "rarity": "MYTHIC", "star": 5, "enhance": 10, "stats": {"AGI": 22, "CHA": 12}}
	save_mgr.call("recalculate_stats")
	var eff_aps: float = float(save_mgr.computed_stats.get("effective_aps", 0.0))
	var evade_pct: float = float(save_mgr.computed_stats.get("evade_pct", 0.0))
	_assert(absf(eff_aps - 3.5) < 0.001, "High AGI caps ASPD strictly at 3.5/s (got %.2f/s)" % eff_aps)
	_assert(evade_pct > 0.15 and evade_pct <= 0.4501, "Excess AGI converts cleanly into Evade %% capped at 45%% (got %.1f%%)" % (evade_pct * 100.0))


func _test_9_stage_21_30_bg() -> void:
	print("--- 9. Stage 21-30 Cinema Background ---")
	var path: String = "res://assets/bg/bg_stage_21_30.webp"
	_assert(ResourceLoader.exists(path), "bg_stage_21_30.webp exists")
	var tex: Texture2D = load(path) as Texture2D
	_assert(tex != null and tex.get_width() == 540 and tex.get_height() == 960, "bg_stage_21_30.webp loads cleanly at 540x960")
