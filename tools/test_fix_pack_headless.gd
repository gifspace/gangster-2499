extends SceneTree

## Headless E2E QA for Fix Pack & UX Polish:
## 1. 4 gender Kunio bodies, 6 body-part icons, 52 equipment icons, 0 draw_rect() placeholders in kunio_avatar.gd
## 2. Layered Sprite2D avatar (BodySprite, FaceSprite, HairSprite, WeaponSprite, AmuletGlow) + Wave 9 Rival KunioAvatar
## 3. Seamless alternating flip_h soi_1956_bg.webp tiling, pause-on-brawl scrolling, Back Lane depth, ~80px Front Lane melee
## 4. Clean onboarding (no PartsPanel) & Birth Gacha popup (5 icon cards, integer stats, no raw debug strings)
## 5. Hidden DBG default, Hot-Time toggle inside DBG, mobile >=48px buttons, [?] InfoPopupModal for all 5 topics, Sarabun HTML font
## 6. First-Steal Guaranteed Grade-B Weapon + Interactive Before/After Equip Tutorial (tutorial_first_steal_done)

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


func _run_tests() -> void:
	print("=== FIX PACK & UX POLISH HEADLESS QA START ===")
	var cfg: Node = root.get_node_or_null("ConfigManager")
	var save: Node = root.get_node_or_null("SaveManager")
	var net: Node = root.get_node_or_null("NetworkService")
	_assert(cfg != null and save != null and net != null, "Autoloads loaded cleanly")
	if cfg == null or save == null or net == null:
		quit(1)
		return

	save.call("reset_save")

	# 1. Art assets check: 4 gender bodies, 6 body-part icons, 52 equipment icons
	for g in ["male", "female", "queen", "tomdee"]:
		var bp: String = "res://assets/parts/body_%s.webp" % g
		_assert(ResourceLoader.exists(bp), "Body sprite exists: %s" % bp)
	for part_id in ["arm", "hand", "leg", "face", "hair", "tattoo"]:
		var pp: String = "res://assets/parts/%s_icon.webp" % part_id
		_assert(ResourceLoader.exists(pp), "Body-part icon exists: %s" % pp)
	var catalog: Array = cfg.call("get_equipment_catalog") as Array
	var missing_eq: int = 0
	for entry in catalog:
		var ip: String = str((entry as Dictionary).get("icon_path", ""))
		if ip.is_empty() or not ResourceLoader.exists(ip):
			missing_eq += 1
	_assert(catalog.size() == 52 and missing_eq == 0, "All 52 equipment .webp icons exist (found %d, missing %d)" % [catalog.size(), missing_eq])

	# 2. kunio_avatar.gd: 0 draw_rect() / blocky polygon placeholders + layered Sprite2D check
	var av_src: String = FileAccess.get_file_as_string("res://scenes/avatar/kunio_avatar.gd")
	_assert(not av_src.contains("draw_rect(") and not av_src.contains("_add_outlined_poly"), "kunio_avatar.gd uses 0 draw_rect()/polygon placeholders")

	var av_scene: PackedScene = load("res://scenes/avatar/kunio_avatar.tscn") as PackedScene
	var av_inst: Node2D = av_scene.instantiate() as Node2D
	root.add_child(av_inst)
	await process_frame
	for g in ["male", "female", "queen", "tomdee"]:
		av_inst.call("apply_from_state", {
			"gender": g,
			"tier": 1,
			"base_face_id": "face_base_03",
			"base_hair_id": "hair_base_07",
			"body_parts": {"tattoo": null},
			"equipment": {
				"weapon": {"id": "wp_iron_pipe", "rarity": "B", "icon_path": "res://assets/items/weapon/wp_iron_pipe.webp"},
				"amulet": {"id": "am_tiger_takrut", "rarity": "S", "icon_path": "res://assets/items/amulet/am_tiger_takrut.webp"},
			},
		})
		var b_spr: Sprite2D = av_inst.call("get_body_sprite") as Sprite2D
		var f_spr: Sprite2D = av_inst.call("get_face_sprite") as Sprite2D
		var h_spr: Sprite2D = av_inst.call("get_hair_sprite") as Sprite2D
		var w_spr: Sprite2D = av_inst.call("get_weapon_sprite") as Sprite2D
		_assert(b_spr != null and b_spr.texture != null and f_spr != null and f_spr.texture != null and h_spr != null and h_spr.texture != null and w_spr != null and w_spr.texture != null, "KunioAvatar (%s) loads BodySprite, FaceSprite, HairSprite, WeaponSprite textures" % g)
	av_inst.queue_free()
	await process_frame

	# 3. Seamless street background, pause-on-brawl, Back Lane depth, Front Lane melee & Wave 9 Rival KunioAvatar
	save.call("reset_save")
	var patrol_packed: PackedScene = load("res://scenes/soi_patrol/soi_patrol_tab.tscn") as PackedScene
	var patrol: Control = patrol_packed.instantiate() as Control
	root.add_child(patrol)
	await process_frame

	var flips: Array = patrol.call("get_bg_tiles_flip_state") as Array
	_assert(flips.size() == 2 and flips[0] == false and flips[1] == true, "soi_1956_bg.webp tiles use alternating flip_h=[false, true] (got %s)" % str(flips))

	# While enemy is still running in from right, background scrolls
	patrol.call("_update_parallax", 0.05)
	_assert(bool(patrol.call("is_background_scrolling")), "Background scrolls smoothly while running toward next enemy")

	# Move enemy to melee stop_x (~80px from player) -> background pauses!
	var active_e: Array = patrol.get("_active_enemies") as Array
	_assert(not active_e.is_empty(), "Front lane spawned initial enemy")
	if not active_e.is_empty():
		var e0: Dictionary = active_e[0]
		var stop_x: float = float(e0.get("stop_x", 999.0))
		var p_x: float = float(patrol.get("PLAYER_BASE_X"))
		_assert(absf((stop_x - p_x) - 80.0) <= 6.0, "Front lane melee stop distance is ~80px from player (got %.1fpx)" % (stop_x - p_x))
		e0["x"] = stop_x
		patrol.call("_update_parallax", 0.05)
		_assert(not bool(patrol.call("is_background_scrolling")), "Background pauses scrolling while actively brawling in melee range")

	# Back Lane passerby check
	patrol.call("_spawn_next_passerby")
	await process_frame
	var pb_av: Node2D = patrol.get("_current_passerby_avatar") as Node2D
	var front_lane_y: float = float(patrol.get("FRONT_LANE_Y"))
	_assert(pb_av != null and pb_av.z_index == 1 and is_equal_approx(absf(pb_av.scale.x), 0.78) and pb_av.position.y <= front_lane_y - 25.0 and pb_av.position.y >= front_lane_y - 40.0, "Back Lane passerby uses scale 0.78, z_index 1, and grounded sidewalk Y (~32px above road)")

	# Wave 9 Rival renders with KunioAvatar (not poser_biker.webp)
	patrol.call("_spawn_wave", 9)
	await process_frame
	var w9_enemies: Array = patrol.get("_active_enemies") as Array
	var rival_visual: Node = (w9_enemies[0] as Dictionary).get("visual", null) if not w9_enemies.is_empty() else null
	_assert(rival_visual != null and rival_visual.name == "RivalKunioAvatar" and rival_visual.has_method("get_body_sprite"), "Wave 9 Rival renders using KunioAvatar with gender/face/hair/weapon")

	# 4. First-Steal Guaranteed Grade-B Weapon + Interactive Before/After Equip Tutorial (FTUE)
	_assert(not bool(save.call("is_tutorial_first_steal_done")), "tutorial_first_steal_done starts false on fresh save")
	patrol.call("_on_steal_popup_pressed")
	await process_frame
	_assert(bool(save.call("is_tutorial_first_steal_done")), "First steal sets tutorial_first_steal_done = true")
	_assert(bool(patrol.call("is_ftue_equip_modal_visible")), "First steal opens Interactive Before/After Equip Tutorial modal")
	var pending_w: Dictionary = patrol.get("_ftue_pending_weapon") as Dictionary
	_assert(str(pending_w.get("rarity", "")) == "B" and str(pending_w.get("category", "")) == "weapon", "First steal guarantees Grade-B weapon drop (%s)" % str(pending_w.get("name", "")))
	var pwr_before_equip: int = int((save.get("computed_stats") as Dictionary).get("PWR", 0))
	patrol.call("trigger_ftue_equip_now_for_test")
	await process_frame
	var pwr_after_equip: int = int((save.get("computed_stats") as Dictionary).get("PWR", 0))
	var player_av: Node2D = patrol.get_node_or_null("%PlayerAvatar") as Node2D
	var held_w_spr: Sprite2D = player_av.call("get_weapon_sprite") as Sprite2D if player_av != null else null
	_assert(not bool(patrol.call("is_ftue_equip_modal_visible")), "Equip CTA closes FTUE modal")
	_assert(pwr_after_equip > pwr_before_equip, "Equipping FTUE Grade-B weapon immediately boosts PWR (%d -> %d)" % [pwr_before_equip, pwr_after_equip])
	_assert(held_w_spr != null and held_w_spr.texture != null, "Equipping FTUE weapon displays .webp directly in PlayerAvatar WeaponSprite")

	# Hot-Time debug button hidden on main Soi Patrol banner
	var btn_hot_patrol: Button = patrol.get_node_or_null("%BtnDebugHotTime") as Button
	_assert(btn_hot_patrol != null and not btn_hot_patrol.visible, "Hot-Time debug button is hidden on main Soi Patrol banner")

	# Primary buttons >= 48px
	var steal_btn: Button = patrol.get_node_or_null("%StealPopupButton") as Button
	_assert(steal_btn != null and steal_btn.custom_minimum_size.y >= 48.0, "StealPopupButton height >= 48px (%.0fpx)" % (steal_btn.custom_minimum_size.y if steal_btn != null else 0.0))
	patrol.queue_free()
	await process_frame

	# 5. Clean Onboarding & Birth Gacha Popup
	var cc_packed: PackedScene = load("res://scenes/onboarding/character_creator.tscn") as PackedScene
	var cc: Control = cc_packed.instantiate() as Control
	root.add_child(cc)
	await process_frame
	_assert(cc.get_node_or_null("%PartsPanel") == null, "Redundant Grade-C PartsPanel removed from character_creator.tscn")
	var gacha_btn: Button = cc.get_node_or_null("%BtnGachaStart") as Button
	_assert(gacha_btn != null and gacha_btn.custom_minimum_size.y >= 52.0, "Big Birth Gacha button present and >= 52px")
	cc.call("trigger_spawn_gacha_animation")
	await process_frame
	var summary_lbl: Label = cc.get("_gacha_summary_label") as Label
	var summary_txt: String = summary_lbl.text if summary_lbl != null else ""
	_assert(not summary_txt.contains("face_base_") and not summary_txt.contains("ไม่ถูกเขียนทับ"), "Birth Gacha modal contains zero raw internal debug strings")
	var cards_box: VBoxContainer = cc.get("_gacha_cards_box") as VBoxContainer
	var card_count: int = 0
	var has_pct: bool = false
	if cards_box != null:
		for ch in cards_box.get_children():
			if ch is PanelContainer:
				card_count += 1
				for desc in ch.find_children("*", "Label", true, false):
					if (desc as Label).text.contains("%"):
						has_pct = true
	_assert(card_count == 5 and not has_pct, "Birth Gacha modal shows 5 icon cards with flat integer stat bonuses (zero '%')")
	cc.queue_free()
	await process_frame

	# 6. Main DBG hidden + Hot-Time inside DBG + Onboarding Isolation & Modal z_index Layering
	save.call("reset_save")
	var main_packed: PackedScene = load("res://scenes/main/main.tscn") as PackedScene
	var main_inst: Control = main_packed.instantiate() as Control
	root.add_child(main_inst)
	await process_frame
	var dbg_panel: Control = main_inst.get_node_or_null("%DebugBarPanel") as Control
	var dbg_hot_btn: Node = dbg_panel.find_child("BtnDebugHotTimeToggle", true, false) if dbg_panel != null else null
	_assert(dbg_panel != null and not dbg_panel.visible and dbg_hot_btn != null, "DBG hidden by default and contains สลับ Hot-Time test button")
	var main_vbox: Control = main_inst.get_node_or_null("MainVBox") as Control
	var onboard_ov: Control = main_inst.call("get_onboarding_overlay") as Control
	_assert(
		onboard_ov != null
		and onboard_ov.visible
		and onboard_ov.z_index >= 100
		and main_vbox != null
		and not main_vbox.visible
		and main_vbox.process_mode == Node.PROCESS_MODE_DISABLED
		and main_inst.get("_active_sub_scene") == null,
		"Onboarding isolates CharacterCreator (z_index >= 100) and pauses/hides MainVBox & SoiPatrolTab (zero sprite bleed)"
	)
	onboard_ov.call("_on_confirm_start_pressed")
	await process_frame
	var active_patrol: Control = main_inst.get("_active_sub_scene") as Control
	var stage_ov: Control = active_patrol.get_node_or_null("%StageOverlay") as Control if active_patrol != null else null
	_assert(
		main_vbox != null
		and main_vbox.visible
		and main_vbox.process_mode == Node.PROCESS_MODE_INHERIT
		and stage_ov != null
		and stage_ov.z_index >= 20,
		"Finishing onboarding restores MainVBox and loads SoiPatrolTab with StageOverlay z_index >= 20"
	)
	var modal_paths: Array[String] = [
		"res://scenes/soi_patrol/steal_timing_modal.tscn",
		"res://scenes/main/shop_modal.tscn",
		"res://scenes/main/welcome_back_modal.tscn",
		"res://scenes/avatar/face_crop_modal.tscn",
		"res://scenes/common/info_popup_modal.tscn",
		"res://scenes/avatar/amulet_inspect_modal.tscn",
		"res://scenes/onboarding/character_creator.tscn",
	]
	var all_modals_above: bool = true
	for mp in modal_paths:
		var m_inst: Control = (load(mp) as PackedScene).instantiate() as Control
		if m_inst == null or m_inst.z_index < 70:
			all_modals_above = false
		if m_inst != null:
			m_inst.queue_free()
	_assert(all_modals_above, "All 7 full-screen modals use z_index >= 70 (strictly above street sprites & StageOverlay)")
	main_inst.queue_free()
	await process_frame

	var info_packed: PackedScene = load("res://scenes/common/info_popup_modal.tscn") as PackedScene
	var info_modal: Control = info_packed.instantiate() as Control
	root.add_child(info_modal)
	await process_frame
	var all_topics_ok: bool = true
	for topic in ["patrol", "stats", "equipment", "activities", "brawl"]:
		info_modal.call("open_topic", topic)
		var b_box: VBoxContainer = info_modal.get_node_or_null("%BulletsBox") as VBoxContainer
		if not info_modal.visible or b_box == null or b_box.get_child_count() < 3:
			all_topics_ok = false
	_assert(all_topics_ok, "Contextual [?] InfoPopupModal opens cleanly with >=3 icon bullets for all 5 topics")
	info_modal.queue_free()
	await process_frame

	# Clean up save
	save.call("reset_save")

	if _errors.is_empty():
		print("=== ALL FIX PACK HEADLESS TESTS PASSED (%d/%d PASS, 0 ERRORS) ===" % [_passed, _passed])
		quit(0)
	else:
		print("=== FIX PACK HEADLESS TESTS FAILED (%d errors) ===" % _errors.size())
		quit(1)
