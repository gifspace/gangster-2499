extends SceneTree

## Headless QA Suite for Patch I ("2499 อันธพาลครองเมือง")
## Verifies all 6 items from the Patch I Verification Checklist:
## 1. All 24 Body Part WebP assets + 5 Elemental Status WebP icons exist & load cleanly
## 2. Body Part icons in CharacterTab Inspection Roll + Live Paper-Doll Overlays on KunioAvatar (CharacterTab & SoiPatrolTab)
## 3. Body Part Gacha Cutscene (CanvasLayer 105, S/LEGEND/MYTHIC fake-out) & Tier Evolution Cutscene (CanvasLayer 110)
## 4. 5 Elemental Comedy Crew attacks, status effects (Poison/Fire/Ice/Shock/Hex), & enemy overhead status icons
## 5. Exponential Crew Upgrade Economy (pow(1.42, lv-1), exact base costs, 3.0x Breakthrough Gates at Lv.10/25/50, x2 potency + vfx_scale, UI badges)

var _passed: int = 0
var _failed: int = 0


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s" % msg)
	else:
		_failed += 1
		push_error("  [FAIL] %s" % msg)


func _initialize() -> void:
	call_deferred("_run_suite")


func _run_suite() -> void:
	root.size = Vector2i(540, 960)
	print("=== Patch I Headless QA Suite ===")
	var cfg: Node = root.get_node_or_null("ConfigManager")
	var save: Node = root.get_node_or_null("SaveManager")
	var net: Node = root.get_node_or_null("NetworkService")
	var vfx: Node = root.get_node_or_null("VfxManager")
	var bus: Node = root.get_node_or_null("EventBus")
	_assert(cfg != null and save != null and net != null and vfx != null and bus != null, "Autoloads ConfigManager/SaveManager/NetworkService/VfxManager/EventBus ready")
	if cfg == null or save == null or net == null or vfx == null or bus == null:
		quit(1)
		return

	save.call("reset_save")

	# ------------------------------------------------------------------
	# 1. Body Part & Status WebP Assets Audit + Config Mapping
	# ------------------------------------------------------------------
	print("--- 1. Body Part & Elemental Status WebP Assets ---")
	var slots: Array[String] = ["arm", "hand", "leg", "face", "hair", "tattoo"]
	var visual_tiers: Array[String] = ["basic", "cool", "epic", "legend"]
	var all_grades: Array[String] = ["C", "B", "A", "S", "LEGEND", "MYTHIC"]

	for s in slots:
		for vt in visual_tiers:
			var p: String = "res://assets/sprites/body_parts/%s_%s.webp" % [s, vt]
			var exists: bool = ResourceLoader.exists(p)
			var tex: Texture2D = load(p) as Texture2D if exists else null
			_assert(exists and tex != null, "Body part WebP loads cleanly: %s" % p)

	for s in slots:
		for g in all_grades:
			var vis: Dictionary = cfg.call("get_body_part_visual_info", s, g) as Dictionary
			var ip: String = str(vis.get("icon_path", ""))
			var op: String = str(vis.get("overlay_path", ""))
			var fn: String = str(vis.get("flavor_name", ""))
			var ac: String = str(vis.get("aura_color", ""))
			_assert(
				ResourceLoader.exists(ip) and ResourceLoader.exists(op) and not fn.is_empty() and ac.begins_with("#"),
				"Config mapping valid for %s[%s]: %s (%s)" % [s, g, fn, ac]
			)

	for elem in ["poison", "fire", "ice", "shock", "hex"]:
		var sp: String = "res://assets/sprites/status/status_%s.webp" % elem
		var exists: bool = ResourceLoader.exists(sp)
		var tex: Texture2D = load(sp) as Texture2D if exists else null
		var info: Dictionary = cfg.call("get_status_effect_info", elem) as Dictionary
		_assert(
			exists and tex != null and str(info.get("icon_path", "")) == sp,
			"Status icon WebP loads & matches config for %s (%s)" % [elem, sp]
		)

	# ------------------------------------------------------------------
	# 2. Inspection Roll Icons & Live Paper-Doll Overlays (CharTab + Street)
	# ------------------------------------------------------------------
	print("--- 2. Inspection Roll 48x48 Icons & Live Paper-Doll Overlays ---")
	var char_packed: PackedScene = load("res://scenes/avatar/character_tab.tscn") as PackedScene
	var char_tab: Control = char_packed.instantiate() as Control
	root.add_child(char_tab)

	var patrol_packed: PackedScene = load("res://scenes/soi_patrol/soi_patrol_tab.tscn") as PackedScene
	var patrol: Control = patrol_packed.instantiate() as Control
	root.add_child(patrol)
	await process_frame
	await process_frame

	if char_tab.has_method("refresh_all"):
		char_tab.call("refresh_all")
	await process_frame

	# Check 6 Inspection Roll rows + 48x48 WebP icons
	for s in slots:
		var row: Control = char_tab.find_child("BodyPartRow_%s" % s, true, false) as Control
		var icon_tr: TextureRect = char_tab.find_child("PartIconTex_%s" % s, true, false) as TextureRect
		_assert(row != null and icon_tr != null and icon_tr.texture != null, "CharacterTab Inspection Roll row & 48x48 WebP icon rendered for %s" % s)
		if row != null:
			_assert(row.size.x <= 540.0, "BodyPartRow_%s width %.1f <= 540px" % [s, row.size.x])

	# Check live KunioAvatar overlays in BOTH CharacterTab and SoiPatrolTab
	var char_avatar: Node = char_tab.get("kunio_avatar") as Node
	var street_avatar: Node = patrol.get("player_avatar") as Node
	_assert(char_avatar != null and street_avatar != null, "Both CharacterTab kunio_avatar & SoiPatrolTab player_avatar exist")
	if char_avatar == null or street_avatar == null:
		quit(1)
		return

	# At Tier 1, 5 base slots (arm/hand/leg/face/hair) are active; tattoo unlocks at Tier 2!
	for s in ["arm", "hand", "leg", "face", "hair"]:
		var c_ov: Sprite2D = char_avatar.call("get_body_part_overlay", s) as Sprite2D
		var p_ov: Sprite2D = street_avatar.call("get_body_part_overlay", s) as Sprite2D
		_assert(
			c_ov != null and c_ov.texture != null and p_ov != null and p_ov.texture != null,
			"Live paper-doll overlay '%s_overlay' has non-null texture on both avatars" % s
		)

	# Unlock Tier 2 tattoo slot and verify tattoo_overlay renders on both avatars
	var state_d: Dictionary = save.get("state") as Dictionary
	state_d["tier"] = 2
	var tat_vis: Dictionary = cfg.call("get_body_part_visual_info", "tattoo", "S") as Dictionary
	var parts_dict: Dictionary = state_d.get("body_parts", {}) as Dictionary
	parts_dict["tattoo"] = {
		"rarity": "S",
		"stat": "AURA",
		"bonus_pct": 12.0,
		"name": str(tat_vis.get("flavor_name", "")),
		"icon_path": str(tat_vis.get("icon_path", "")),
		"overlay_path": str(tat_vis.get("overlay_path", "")),
		"aura_color": str(tat_vis.get("aura_color", "")),
	}
	bus.emit_signal("body_parts_changed", parts_dict)
	await process_frame
	var c_tat: Sprite2D = char_avatar.call("get_body_part_overlay", "tattoo") as Sprite2D
	var p_tat: Sprite2D = street_avatar.call("get_body_part_overlay", "tattoo") as Sprite2D
	_assert(
		c_tat != null and c_tat.texture != null and p_tat != null and p_tat.texture != null
		and p_tat.texture.resource_path == "res://assets/sprites/body_parts/tattoo_epic.webp",
		"Tier 2 tattoo_overlay renders Sak Yant/Tiger WebP on BOTH avatars (%s)" % (p_tat.texture.resource_path.get_file() if (p_tat != null and p_tat.texture != null) else "null")
	)

	# Upgrade `arm` directly to LEGEND and emit EventBus.body_parts_changed -> both avatars must update immediately!
	var arm_before_path: String = (street_avatar.call("get_body_part_overlay", "arm") as Sprite2D).texture.resource_path
	var legend_arm_vis: Dictionary = cfg.call("get_body_part_visual_info", "arm", "LEGEND") as Dictionary
	parts_dict["arm"] = {
		"rarity": "LEGEND",
		"stat": "PWR",
		"bonus_pct": 15.0,
		"name": str(legend_arm_vis.get("flavor_name", "")),
		"icon_path": str(legend_arm_vis.get("icon_path", "")),
		"overlay_path": str(legend_arm_vis.get("overlay_path", "")),
		"aura_color": str(legend_arm_vis.get("aura_color", "")),
	}
	bus.emit_signal("body_parts_changed", parts_dict)
	await process_frame

	var char_arm_after: String = (char_avatar.call("get_body_part_overlay", "arm") as Sprite2D).texture.resource_path
	var street_arm_after: String = (street_avatar.call("get_body_part_overlay", "arm") as Sprite2D).texture.resource_path
	var expected_legend_arm: String = "res://assets/sprites/body_parts/arm_legend.webp"
	_assert(
		char_arm_after == expected_legend_arm and street_arm_after == expected_legend_arm and street_arm_after != arm_before_path,
		"Updating arm to LEGEND immediately updates overlays on BOTH CharacterTab & Street Combat (%s -> %s)" % [arm_before_path.get_file(), street_arm_after.get_file()]
	)

	# Also test live single-part reroll through SaveManager returns prev_part + enriched part
	save.call("add_cash", 100000)
	var reroll_res: Dictionary = save.call("reroll_single_body_part", "hand", "cash") as Dictionary
	_assert(
		bool(reroll_res.get("ok", false))
		and not (reroll_res.get("prev_part", {}) as Dictionary).is_empty()
		and ResourceLoader.exists(str((reroll_res.get("part", {}) as Dictionary).get("icon_path", ""))),
		"reroll_single_body_part returns prev_part & enriched part with valid icon_path"
	)

	# ------------------------------------------------------------------
	# 3. Body Part Gacha Cutscene (Layer 105) & Tier Evo Cutscene (Layer 110)
	# ------------------------------------------------------------------
	print("--- 3. Body Part Gacha Cutscene & Tier Evolution Cutscene ---")
	var bp_cut: Control = vfx.call("get_or_create_body_part_gacha_cutscene") as Control
	_assert(bp_cut != null and int(bp_cut.call("get_canvas_layer")) == 105, "BodyPartGachaCutscene runs on CanvasLayer 105")
	_assert(not bool(bp_cut.call("has_fakeout_for_rarity", "B")), "Grade B does NOT trigger fake-out")
	_assert(
		bool(bp_cut.call("has_fakeout_for_rarity", "S"))
		and bool(bp_cut.call("has_fakeout_for_rarity", "LEGEND"))
		and bool(bp_cut.call("has_fakeout_for_rarity", "MYTHIC")),
		"Grades S / LEGEND / MYTHIC trigger dramatic Blue [A] fake-out"
	)

	# Open single-part LEGEND roll cutscene using the exact payload shape from CharacterTab
	var gacha_open: Dictionary = vfx.call("play_body_part_gacha_cutscene", {
		"mode": "single",
		"featured_slot": "arm",
		"best_rarity": "LEGEND",
		"rolled_parts": {"arm": parts_dict["arm"]},
		"before_parts": {"arm": {"rarity": "C", "stat": "PWR", "bonus_pct": 2.0}},
		"pity_triggered": false,
		"player_state": state_d.duplicate(true),
	}) as Dictionary
	await process_frame
	_assert(
		bool(gacha_open.get("ok", false))
		and str(gacha_open.get("rarity", "")) == "LEGEND"
		and bool(gacha_open.get("fakeout", false))
		and bool(vfx.call("is_body_part_gacha_open")),
		"BodyPartGachaCutscene opens cleanly for LEGEND with fakeout=true"
	)
	bp_cut.call("fast_forward")
	await process_frame
	bp_cut.call("close_cutscene")
	await process_frame
	_assert(
		not bool(vfx.call("is_body_part_gacha_open"))
		and not bp_cut.visible
		and bp_cut.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"BodyPartGachaCutscene closes cleanly without blocking input"
	)

	# Open Tier Evolution Cutscene (CanvasLayer 110)
	var evo_cut: Control = vfx.call("get_or_create_tier_evolution_cutscene") as Control
	_assert(evo_cut != null and int(evo_cut.call("get_canvas_layer")) == 110, "TierEvolutionCutscene runs on CanvasLayer 110")
	var evo_open: Dictionary = vfx.call("play_tier_evolution_cutscene", {
		"ok": true,
		"new_tier": 3,
		"tier_name": "นักเลงแถวหน้า",
		"stat_points_gained": 15,
		"tier_cfg": cfg.call("get_tier_data", 3),
	}) as Dictionary
	await process_frame
	_assert(bool(evo_open.get("ok", false)) and bool(vfx.call("is_tier_evolution_cutscene_open")), "TierEvolutionCutscene opens cleanly for Tier 3")
	evo_cut.call("fast_forward")
	await process_frame
	evo_cut.call("close_cutscene")
	await process_frame
	_assert(
		not bool(vfx.call("is_tier_evolution_cutscene_open"))
		and not evo_cut.visible
		and evo_cut.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"TierEvolutionCutscene closes cleanly without blocking input"
	)

	# ------------------------------------------------------------------
	# 4. Exponential Crew Upgrade Economy & Breakthrough Gates
	# ------------------------------------------------------------------
	print("--- 4. Exponential Crew Upgrade Economy (pow(1.42, lv-1) + 3x Gate) ---")
	# Unlock gang_crew feature (requires Level 3)
	state_d["level"] = 5
	var expected_base_costs: Dictionary = {
		"crew_oliang_kid": 1500,
		"crew_somtum_auntie": 3500,
		"crew_tech_student": 7500,
		"crew_win_moto": 15000,
		"crew_fortune_teller": 30000,
	}
	for cid in expected_base_costs.keys():
		var base_c: int = int(expected_base_costs[cid])
		var cost_lv1: int = int(save.call("get_crew_upgrade_cost_for_level", cid, 1))
		var cost_lv2: int = int(save.call("get_crew_upgrade_cost_for_level", cid, 2))
		var cost_lv9: int = int(save.call("get_crew_upgrade_cost_for_level", cid, 9))
		var cost_lv10: int = int(save.call("get_crew_upgrade_cost_for_level", cid, 10))
		var cost_lv25: int = int(save.call("get_crew_upgrade_cost_for_level", cid, 25))
		var cost_lv50: int = int(save.call("get_crew_upgrade_cost_for_level", cid, 50))
		var exp_lv2: int = int(round(float(base_c) * pow(1.42, 1.0)))
		var exp_lv9: int = int(round(float(base_c) * pow(1.42, 8.0)))
		var exp_lv10: int = int(round(round(float(base_c) * pow(1.42, 9.0)) * 3.0))
		var exp_lv25: int = int(round(round(float(base_c) * pow(1.42, 24.0)) * 3.0))
		var exp_lv50: int = int(round(round(float(base_c) * pow(1.42, 49.0)) * 3.0))
		_assert(
			cost_lv1 == base_c and cost_lv2 == exp_lv2 and cost_lv9 == exp_lv9,
			"Crew %s exponential costs exact: Lv1=%d, Lv2=%d, Lv9=%d" % [cid, cost_lv1, cost_lv2, cost_lv9]
		)
		_assert(
			cost_lv10 == exp_lv10 and cost_lv25 == exp_lv25 and cost_lv50 == exp_lv50,
			"Crew %s 3.0x Breakthrough Gates exact: Lv10=%d, Lv25=%d, Lv50=%d" % [cid, cost_lv10, cost_lv25, cost_lv50]
		)

	# Verify Lv.9 -> Lv.10 Breakthrough Gate doubles elemental potency & upgrades vfx_scale + shows golden badge in UI
	save.call("set_crew_level_for_test", "crew_somtum_auntie", 9)
	_assert(bool(save.call("is_crew_next_level_breakthrough", "crew_somtum_auntie")), "Lv.9 somtum_auntie flags next level as Breakthrough Gate")
	var som_lv9: Dictionary = save.call("get_crew_power", "crew_somtum_auntie") as Dictionary
	# Check UI renders [ปลดขีดจำกัด x2!] badge when Lv.9 and gang_crew is unlocked
	char_tab.call("_refresh_gang_crew_drawer")
	await process_frame
	var som_card: Control = char_tab.find_child("CrewCard_crew_somtum_auntie", true, false) as Control
	var has_bt_badge: bool = false
	if som_card != null:
		for desc in som_card.find_children("*", "Label", true, false):
			if (desc as Label).text.contains("ปลดขีดจำกัด x2!"):
				has_bt_badge = true
				break
	_assert(has_bt_badge, "CharacterTab CrewCard renders golden [ปลดขีดจำกัด x2!] badge at Lv.9")

	save.call("set_crew_level_for_test", "crew_somtum_auntie", 10)
	var som_lv10: Dictionary = save.call("get_crew_power", "crew_somtum_auntie") as Dictionary
	_assert(
		int(som_lv10.get("milestone_mult", 0)) == 2
		and float(som_lv10.get("poison_pct", 0.0)) > float(som_lv9.get("poison_pct", 0.0))
		and float(som_lv10.get("vfx_scale", 1.0)) > float(som_lv9.get("vfx_scale", 1.0)),
		"Crossing Lv.10 Breakthrough Gate doubles potency (poison %.2f%% -> %.2f%%) & grows vfx_scale (%.2f -> %.2f)" % [
			float(som_lv9.get("poison_pct", 0.0)) * 100.0,
			float(som_lv10.get("poison_pct", 0.0)) * 100.0,
			float(som_lv9.get("vfx_scale", 1.0)),
			float(som_lv10.get("vfx_scale", 1.0)),
		]
	)

	# Verify compact cash formatting helper
	_assert(
		UIStyle2499.format_cash_compact(1500) == "1.5K"
		and UIStyle2499.format_cash_compact(47000) == "47K"
		and UIStyle2499.format_cash_compact(1580000) == "1.58M",
		"UIStyle2499.format_cash_compact formats 1.5K / 47K / 1.58M cleanly"
	)

	# ------------------------------------------------------------------
	# 5. 5 Elemental Comedy Crew Attacks, Status Effects & Overhead Icons
	# ------------------------------------------------------------------
	print("--- 5. 5 Elemental Comedy Crew Attacks & Enemy Status Icons ---")
	for cid in expected_base_costs.keys():
		save.call("set_crew_level_for_test", cid, 5)
	await process_frame
	_assert(int(patrol.call("get_visible_crew_sprite_count")) == 3, "Max 3 deployed NPC crew sprites visible on street combat lane (Patch J 3+2 rule)")

	# Prepare a sturdy test enemy entity on the lane so it survives all 5 elemental tests
	var enemies_arr: Array = patrol.get("_active_enemies") as Array
	if enemies_arr.is_empty():
		patrol.call("_spawn_wave_enemies")
		await process_frame
		enemies_arr = patrol.get("_active_enemies") as Array
	_assert(not enemies_arr.is_empty(), "Active enemy spawned in SoiPatrolTab for elemental testing")
	var target_ent: Dictionary = enemies_arr[0] as Dictionary
	target_ent["max_hp"] = 100000.0
	target_ent["hp"] = 100000.0
	var status_icon_nodes: Dictionary = target_ent.get("status_icon_nodes", {}) as Dictionary
	_assert(status_icon_nodes.size() == 5, "Enemy overhead HP bar has all 5 elemental status icon slots")

	# 5A. Somtum Auntie -> Toxic Poison (% Max HP stacking up to 5x)
	var r_som1: Dictionary = patrol.call("trigger_crew_attack_for_test", "crew_somtum_auntie", true) as Dictionary
	var r_som2: Dictionary = patrol.call("trigger_crew_attack_for_test", "crew_somtum_auntie", true) as Dictionary
	var statuses: Dictionary = target_ent.get("statuses", {}) as Dictionary
	var p_data: Dictionary = statuses.get("poison", {}) as Dictionary
	var p_holder: Control = (status_icon_nodes.get("poison", {}) as Dictionary).get("holder", null) as Control
	var p_stack_lbl: Label = (status_icon_nodes.get("poison", {}) as Dictionary).get("stack_lbl", null) as Label
	_assert(
		bool(r_som1.get("ok", false))
		and bool(r_som2.get("ok", false))
		and int(p_data.get("stacks", 0)) == 2
		and p_holder != null and p_holder.visible
		and p_stack_lbl != null and p_stack_lbl.visible and p_stack_lbl.text == "x2",
		"ป้าส้มตำ applies stacking Toxic Poison (stacks=%d) & shows StatusIcon_poison x2" % int(p_data.get("stacks", 0))
	)
	var hp_after_hits: float = float(target_ent["hp"])
	patrol.call("_tick_enemy_elemental_statuses", target_ent, 1.05)
	_assert(float(target_ent["hp"]) < hp_after_hits, "Toxic Poison deals pct Max HP DoT on tick (%.0f -> %.0f)" % [hp_after_hits, float(target_ent["hp"])])

	# 5B. Tech Student -> Burn + Armor Melt (+35% damage amplification)
	var hp_b1: float = float(target_ent["hp"])
	patrol.call("_apply_damage_to_entity", target_ent, 100.0, "test_base", false, false)
	var dmg_no_burn: float = hp_b1 - float(target_ent["hp"])
	var r_tech: Dictionary = patrol.call("trigger_crew_attack_for_test", "crew_tech_student", true) as Dictionary
	var hp_b2: float = float(target_ent["hp"])
	patrol.call("_apply_damage_to_entity", target_ent, 100.0, "test_melt", false, false)
	var dmg_with_burn: float = hp_b2 - float(target_ent["hp"])
	var f_holder: Control = (status_icon_nodes.get("fire", {}) as Dictionary).get("holder", null) as Control
	_assert(
		bool(r_tech.get("ok", false))
		and dmg_with_burn >= dmg_no_burn * 1.34
		and f_holder != null and f_holder.visible,
		"ไอ้ช้าง ช่างกล applies Burn + Armor Melt (+35%% dmg: %.1f -> %.1f) & shows StatusIcon_fire" % [dmg_no_burn, dmg_with_burn]
	)

	# 5C. Oliang Kid -> Ice Chill (-40% slow) + Freeze (1.5s) + Player HP Heal
	patrol.set("_player_max_hp", 1000.0)
	patrol.set("_player_hp", 500.0)
	var r_oli: Dictionary = patrol.call("trigger_crew_attack_for_test", "crew_oliang_kid", true) as Dictionary
	var ice_st: Dictionary = (target_ent.get("statuses", {}) as Dictionary).get("ice", {}) as Dictionary
	var i_holder: Control = (status_icon_nodes.get("ice", {}) as Dictionary).get("holder", null) as Control
	_assert(
		bool(r_oli.get("ok", false))
		and float(ice_st.get("freeze_sec", 0.0)) > 0.0
		and float(patrol.get("_player_hp")) > 500.0
		and i_holder != null and i_holder.visible,
		"น้องโอเลี้ยง applies Ice Chill/Freeze (freeze=%.2fs), heals Player HP (500 -> %.0f), & shows StatusIcon_ice" % [float(ice_st.get("freeze_sec", 0.0)), float(patrol.get("_player_hp"))]
	)

	# 5D. Win Moto -> Shock AoE + Stun + Cash drop boost
	var r_win: Dictionary = patrol.call("trigger_crew_attack_for_test", "crew_win_moto", true) as Dictionary
	var sh_st: Dictionary = (target_ent.get("statuses", {}) as Dictionary).get("shock", {}) as Dictionary
	var s_holder: Control = (status_icon_nodes.get("shock", {}) as Dictionary).get("holder", null) as Control
	var win_pow: Dictionary = save.call("get_crew_power", "crew_win_moto") as Dictionary
	_assert(
		bool(r_win.get("ok", false))
		and float(sh_st.get("stun_sec", 0.0)) > 0.0
		and float(win_pow.get("cash_bonus_pct", 0.0)) > 0.0
		and s_holder != null and s_holder.visible,
		"พี่วินซอย 1 applies Shock AoE + Stun (%.2fs) + Cash boost (+%.0f%%) & shows StatusIcon_shock" % [float(sh_st.get("stun_sec", 0.0)), float(win_pow.get("cash_bonus_pct", 0.0)) * 100.0]
	)

	# 5E. Fortune Teller -> Hex (30% Miss, +50% Crit Damage, Drop Luck)
	var r_for: Dictionary = patrol.call("trigger_crew_attack_for_test", "crew_fortune_teller", true) as Dictionary
	var hx_st: Dictionary = (target_ent.get("statuses", {}) as Dictionary).get("hex", {}) as Dictionary
	var h_holder: Control = (status_icon_nodes.get("hex", {}) as Dictionary).get("holder", null) as Control
	_assert(
		bool(r_for.get("ok", false))
		and float(hx_st.get("miss_chance", 0.0)) >= 0.30
		and float(hx_st.get("crit_dmg_bonus", 0.0)) >= 0.50
		and h_holder != null and h_holder.visible,
		"หมอดูท้ายซอย applies Hex (miss=%.0f%%, crit_dmg=+%.0f%%) & shows StatusIcon_hex" % [float(hx_st.get("miss_chance", 0.0)) * 100.0, float(hx_st.get("crit_dmg_bonus", 0.0)) * 100.0]
	)

	char_tab.queue_free()
	patrol.queue_free()
	await process_frame

	print("=== Patch I QA Summary: %d PASSED, %d FAILED ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
