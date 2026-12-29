extends SceneTree

## Patch M.1.1 Hotfix Headless Verification Suite
## Verifies all 10 browser-playtest fixes end-to-end without skipped assertions.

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
	await process_frame
	await process_frame

	var save_mgr: Node = root.get_node_or_null("SaveManager")
	var share_mgr: Node = root.get_node_or_null("ShareManager")
	var vfx_mgr: Node = root.get_node_or_null("VfxManager")

	_assert(save_mgr != null, "SaveManager autoload present")
	_assert(share_mgr != null, "ShareManager autoload present")
	_assert(vfx_mgr != null, "VfxManager autoload present")

	# 1. ShareManager URL hyphen fix
	var invite_url: String = str(share_mgr.call("get_invite_url"))
	_assert(invite_url.begins_with("https://gangster-2499.pages.dev"), "ShareManager uses fixed gangster-2499.pages.dev domain (got %s)" % invite_url)

	# 2. Auto-Log _infer_chat_action: no [ช่วยกันรุม] on non-combat categories
	var reroll_act: Dictionary = save_mgr.call("_infer_chat_action", "reroll", "สุ่มอวัยวะได้แขนเกรด B!")
	var stage_act: Dictionary = save_mgr.call("_infer_chat_action", "stage", "เข้าสู่ย่านใหม่ Stage 11")
	var quest_act: Dictionary = save_mgr.call("_infer_chat_action", "quest", "เปิดหีบภารกิจรายวัน 30 แต้ม")
	var brawl_act: Dictionary = save_mgr.call("_infer_chat_action", "brawl", "ยกพวกตีกันหน้าซอย!")
	var steal_act: Dictionary = save_mgr.call("_infer_chat_action", "steal", "ล้วงกระเป๋าสำเร็จ")
	_assert(reroll_act.is_empty(), "Auto-Log reroll event has no bogus rally button")
	_assert(stage_act.is_empty(), "Auto-Log stage event has no bogus rally button")
	_assert(quest_act.is_empty(), "Auto-Log quest event has no bogus rally button")
	_assert(str(brawl_act.get("action_type", "")) == "rally", "Auto-Log brawl event still attaches rally button")
	_assert(str(steal_act.get("action_type", "")) == "revenge", "Auto-Log steal event still attaches revenge button")

	# 3. Battle Pass claimed state exposed & disables button in DailyQuestsPanel
	save_mgr.call("reset_save")
	save_mgr.state["battle_pass_level"] = 1
	save_mgr.state["battle_pass_claimed_free"] = []
	var st_before: Dictionary = save_mgr.call("get_daily_quests_status")
	_assert(st_before.has("battle_pass_claimed_free"), "get_daily_quests_status exposes battle_pass_claimed_free")
	_assert(st_before.has("battle_pass_claimed_paid"), "get_daily_quests_status exposes battle_pass_claimed_paid")
	var bp_claim: Dictionary = save_mgr.call("claim_battle_pass_reward", 1, false)
	_assert(bool(bp_claim.get("ok", false)), "Battle Pass Free Lv.1 claim succeeds")

	var dq_scene: PackedScene = load("res://scenes/activities/daily_quests_panel.tscn") as PackedScene
	var dq_inst: Control = dq_scene.instantiate() as Control
	root.add_child(dq_inst)
	await process_frame
	dq_inst.call("refresh")
	var bp_free_btn: Button = dq_inst.find_child("BtnBattlePassFree", true, false) as Button
	_assert(bp_free_btn != null and bp_free_btn.disabled, "Claimed Battle Pass Free Lv.1 button is disabled")
	_assert(bp_free_btn != null and bp_free_btn.text.find("แล้ว") != -1, "Claimed Battle Pass Free Lv.1 button shows claimed text (%s)" % (bp_free_btn.text if bp_free_btn != null else ""))
	dq_inst.queue_free()

	# 4. KunioAvatar leg_basic stray flip-flop hidden while leg_cool+ remains visible
	var av_scene: PackedScene = load("res://scenes/avatar/kunio_avatar.tscn") as PackedScene
	var av_inst: Node2D = av_scene.instantiate() as Node2D
	root.add_child(av_inst)
	await process_frame
	av_inst.call("apply_from_state", {
		"gender": "male",
		"tier": 1,
		"body_parts": {"leg": {"rarity": "C", "bonus_pct": 2.0}},
		"equipment": {},
	})
	var overlays: Dictionary = av_inst.get("_body_part_overlays") as Dictionary
	var leg_spr: Sprite2D = overlays.get("leg", null) as Sprite2D
	_assert(leg_spr != null and not leg_spr.visible, "Basic (C/B) leg overlay hidden so stray blue flip-flop never peeks behind sneakers")
	av_inst.call("apply_from_state", {
		"gender": "male",
		"tier": 3,
		"body_parts": {"leg": {"rarity": "S", "bonus_pct": 12.0}},
		"equipment": {},
	})
	_assert(leg_spr != null and leg_spr.visible, "High-tier (S+) leg overlay remains visible")
	av_inst.queue_free()

	# 5. Gacha Z-order: BodyPartGachaModal & RevealCutsceneModal sunburst strictly behind cards
	var bp_script: Script = load("res://scenes/common/body_part_gacha_cutscene.gd") as Script
	var bp_modal: Control = bp_script.new() as Control
	root.add_child(bp_modal)
	await process_frame
	_assert(bp_modal != null, "BodyPartGachaModal instantiates cleanly")
	if bp_modal != null:
		var sun: Node2D = bp_modal.find_child("SunburstRoot", true, false) as Node2D
		var beam: Polygon2D = bp_modal.find_child("LightBeam", true, false) as Polygon2D
		var holder: Control = bp_modal.find_child("StageHolder", true, false) as Control
		_assert(sun != null and holder != null and sun.z_index < holder.z_index, "BodyPartGachaModal Sunburst z_index (%d) < StageHolder z_index (%d)" % [sun.z_index if sun != null else -1, holder.z_index if holder != null else -1])
		_assert(beam != null and holder != null and beam.z_index < holder.z_index, "BodyPartGachaModal LightBeam z_index (%d) < StageHolder z_index (%d)" % [beam.z_index if beam != null else -1, holder.z_index if holder != null else -1])
		bp_modal.queue_free()

	var rev_scene: PackedScene = load("res://scenes/common/reveal_cutscene_modal.tscn") as PackedScene
	var rev_inst: Control = rev_scene.instantiate() as Control
	root.add_child(rev_inst)
	await process_frame
	var r_rays: Node2D = rev_inst.find_child("GodRaysRoot", true, false) as Node2D
	var r_stage: Control = rev_inst.find_child("StageCenter", true, false) as Control
	_assert(r_rays != null and r_stage != null and r_rays.z_index < r_stage.z_index, "RevealCutsceneModal GodRays z_index (%d) < StageCenter z_index (%d)" % [r_rays.z_index if r_rays != null else -1, r_stage.z_index if r_stage != null else -1])
	rev_inst.queue_free()

	# 6. Onboarding CharacterCreator: gacha overlay z_index=80, hides KunioAvatar, disables background controls
	var cc_scene: PackedScene = load("res://scenes/onboarding/character_creator.tscn") as PackedScene
	var cc_inst: Control = cc_scene.instantiate() as Control
	root.add_child(cc_inst)
	await process_frame
	cc_inst.call("trigger_spawn_gacha_animation")
	var cc_avatar: Node2D = cc_inst.get("kunio_avatar") as Node2D
	var cc_overlay: ColorRect = cc_inst.get("_gacha_overlay") as ColorRect
	var cc_start_btn: Button = cc_inst.get("btn_gacha_start") as Button
	_assert(cc_overlay != null and cc_overlay.z_index >= 80, "Onboarding gacha overlay z_index >= 80 (%d)" % (cc_overlay.z_index if cc_overlay != null else -1))
	_assert(cc_avatar != null and not cc_avatar.visible, "Onboarding KunioAvatar hidden behind gacha modal")
	_assert(cc_start_btn != null and cc_start_btn.disabled and cc_start_btn.focus_mode == Control.FOCUS_NONE, "Onboarding background start button disabled & unfocusable while gacha modal open")
	cc_inst.queue_free()

	# 7. Street Combat (SoiPatrolTab): feathered non-flipped bg, StageSelector stable size,
	# single Boss button in Farm Mode, gender-matched NPC hair, clean NPC badge, Steal target snapshot
	var patrol_scene: PackedScene = load("res://scenes/soi_patrol/soi_patrol_tab.tscn") as PackedScene
	var patrol_inst: Control = patrol_scene.instantiate() as Control
	patrol_inst.size = Vector2(540, 820)
	root.add_child(patrol_inst)
	await process_frame
	await process_frame

	var stage_panel: Control = patrol_inst.get_node_or_null("%PatrolStagePanel") as Control
	_assert(stage_panel != null and stage_panel.custom_minimum_size.y >= 390.0 and stage_panel.custom_minimum_size.y <= 396.0, "PatrolStagePanel height compact yet >= 390px (%.0fpx)" % (stage_panel.custom_minimum_size.y if stage_panel != null else 0.0))

	var bg_tiles: Array = patrol_inst.get("_bg_tile_sprites") as Array
	_assert(bg_tiles.size() >= 2, "Parallax background has 2 tile sprites")
	if bg_tiles.size() >= 2:
		var t0: Sprite2D = bg_tiles[0] as Sprite2D
		var t1: Sprite2D = bg_tiles[1] as Sprite2D
		_assert(not t0.flip_h and not t1.flip_h, "Both bg tiles remain unflipped (flip_h=false)")
		_assert(t0.material is ShaderMaterial and t1.material is ShaderMaterial, "Both bg tiles use feathered edge crossfade ShaderMaterial")
		_assert(t0.z_index != t1.z_index, "Feathered bg tiles have distinct z_index for clean overlap blending")

	var btn_stage: Button = patrol_inst.get("_btn_stage_selector") as Button
	_assert(btn_stage != null and btn_stage.custom_minimum_size.y >= 30.0, "Stage Selector button tall enough (>= 30px, got %.0fpx)" % (btn_stage.custom_minimum_size.y if btn_stage != null else 0.0))

	# Farm Mode: single boss button only (no duplicate _btn_retry_boss)
	patrol_inst.set("_boss_farm_mode", true)
	patrol_inst.call("_refresh_boss_farm_ui")
	var btn_top_boss: Button = patrol_inst.get("_btn_stage_challenge_boss") as Button
	var btn_dup_boss: Button = patrol_inst.get("_btn_retry_boss") as Button
	_assert(btn_top_boss != null and btn_top_boss.visible, "Top golden [ท้าชนบอส] button visible in Farm Mode")
	_assert(btn_dup_boss != null and not btn_dup_boss.visible, "Duplicate red _btn_retry_boss stays hidden in Farm Mode")

	# Gender-matched hair across entire async soi pool
	var pool: Array = patrol_inst.get("_soi_pool") as Array
	var fem_hairs: Array = patrol_inst.get("FEMALE_HAIR_IDS") as Array
	var male_hairs: Array = patrol_inst.get("MALE_HAIR_IDS") as Array
	var hair_mismatch: int = 0
	for p_v in pool:
		var pd: Dictionary = p_v as Dictionary
		var g: String = str(pd.get("gender", "male"))
		var hid: String = str(pd.get("base_hair_id", ""))
		if (g == "male" or g == "tomdee") and not male_hairs.has(hid):
			hair_mismatch += 1
		elif (g == "female" or g == "queen") and not fem_hairs.has(hid):
			hair_mismatch += 1
	_assert(pool.size() > 0 and hair_mismatch == 0, "All %d Soi pool members have gender-matched hair IDs (mismatches=%d)" % [pool.size(), hair_mismatch])

	# Steal Auto-Log matches exact stolen target name
	var custom_target: Dictionary = {"id": "test_target_1", "name": "เปี๊ยก ท่าเตียน", "type": "player", "tier": 2}
	save_mgr.state["tutorial_first_steal_done"] = false
	var s_res: Dictionary = patrol_inst.call("_resolve_timed_steal", "green", custom_target)
	_assert(bool(s_res.get("ok", false)) and str(s_res.get("target_name", "")) == "เปี๊ยก ท่าเตียน", "Steal result preserves exact target name (got %s)" % str(s_res.get("target_name", "")))
	var feed: Array = save_mgr.call("get_social_chat_feed") as Array
	var found_exact_log: bool = false
	for entry_v in feed:
		if entry_v is Dictionary and str((entry_v as Dictionary).get("text", "")).find("เปี๊ยก ท่าเตียน") != -1:
			found_exact_log = true
			break
	_assert(found_exact_log, "Steal Auto-Log records exact stolen target name 'เปี๊ยก ท่าเตียน'")

	patrol_inst.queue_free()

	print("=== Patch M.1.1 Hotfix Headless QA Summary: %d PASSED, %d FAILED ===" % [_pass_count, _fail_count])
	quit(0 if _fail_count == 0 else 1)
