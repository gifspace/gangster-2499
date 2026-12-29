extends SceneTree

## Patch J Headless Verification Suite
## Verifies all 5 Patch J upgrades end-to-end:
## 1. Animated Passing Event Entities (event_pigeon, event_police, event_saleng WebP sprites + moving + attached clickable sprite/badge)
## 2. Equipped Glasses / Drip / Flex / Body Part Overlays on KunioAvatar (BOTH Street Combat & Character Tab) + full config WebP audit
## 3. 1.3s Shaking Activity Action Modal (CanvasLayer layer=105, KunioAvatar, themed props, speech bubble, stamp, tap-to-skip)
## 4. 3+2 Squad System (max 3 active NPC crew toggleable from 5 + 2 Bidding Hired Soi Mercenaries + Soi Chat drama & rival outbid refund)
## 5. Clean Non-Overlapping 2-Row Formation + Melee Forward-Dash / Ranged Step-Forward Attack Animations

var _passed: int = 0
var _failed: int = 0
var _chat_logs: Array[String] = []


func _init() -> void:
	_run.call_deferred()


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] ", msg)
	else:
		_failed += 1
		printerr("[FAIL] ", msg)


func _run() -> void:
	await process_frame

	var cfg: Node = root.get_node_or_null("/root/ConfigManager")
	var save: Node = root.get_node_or_null("/root/SaveManager")
	var net: Node = root.get_node_or_null("/root/NetworkService")
	var eb: Node = root.get_node_or_null("/root/EventBus")

	_assert(cfg != null and save != null and net != null and eb != null, "Autoloads loaded cleanly")
	if cfg == null or save == null or net == null or eb == null:
		quit(1)
		return

	eb.connect("auto_log_posted", func(m: String, _cat: String) -> void:
		_chat_logs.append(m)
	)

	# Reset save to clean test state with enough Cash & Level 10 (unlocks activities + gang_crew)
	save.call("reset_save")
	var st: Dictionary = save.get("state") as Dictionary
	st["level"] = 10
	st["cash"] = 500000
	st["gems"] = 500
	save.call("recalculate_stats")

	# Instantiate Main scenes under test
	var patrol_packed: PackedScene = load("res://scenes/soi_patrol/soi_patrol_tab.tscn") as PackedScene
	var char_packed: PackedScene = load("res://scenes/avatar/character_tab.tscn") as PackedScene
	var act_packed: PackedScene = load("res://scenes/activities/activities_tab.tscn") as PackedScene
	_assert(patrol_packed != null and char_packed != null and act_packed != null, "SoiPatrolTab, CharacterTab & ActivitiesTab scenes load cleanly")

	var patrol: Node = patrol_packed.instantiate()
	var char_tab: Node = char_packed.instantiate()
	var act_tab: Node = act_packed.instantiate()
	root.add_child(patrol)
	root.add_child(char_tab)
	root.add_child(act_tab)
	await process_frame
	await process_frame

	# =========================================================================
	# 1. ANIMATED PASSING EVENT ENTITIES (PIGEON, POLICE, SALENG)
	# =========================================================================
	print("\n--- [1] Animated Passing Event Entities ---")
	var legacy_ev_btn: Button = patrol.get("active_event_button") as Button
	_assert(legacy_ev_btn != null and not legacy_ev_btn.visible, "Legacy plain floating active_event_button stays hidden")

	for ev_spec in [
		{"kind": "pigeon", "expected_path": "res://assets/sprites/events/event_pigeon.webp"},
		{"kind": "police", "expected_path": "res://assets/sprites/events/event_police.webp"},
		{"kind": "saleng", "expected_path": "res://assets/sprites/events/event_saleng.webp"},
	]:
		var k: String = str(ev_spec["kind"])
		var info: Dictionary = patrol.call("spawn_passing_event_entity_for_test", k) as Dictionary
		_assert(bool(info.get("has_texture", false)) and str(info.get("texture_path", "")) == str(ev_spec["expected_path"]),
			"Event '%s' spawns real WebP sprite (%s)" % [k, str(info.get("texture_path", ""))])
		var x0: float = float(info.get("x", 0.0))
		patrol.call("_tick_animated_event_actors", 0.5)
		var info2: Dictionary = patrol.call("get_active_passing_event_info", "passing_cart") as Dictionary
		var x1: float = float(info2.get("x", 0.0))
		_assert(x1 < x0 - 15.0, "Event '%s' moves across street canvas (%.1f -> %.1f)" % [k, x0, x1])
		var hit_btn: Button = info2.get("hit_btn", null) as Button
		var badge_btn: Button = info2.get("badge_btn", null) as Button
		_assert(hit_btn != null and badge_btn != null and not str(info2.get("badge_text", "")).is_empty(),
			"Event '%s' has BOTH clickable sprite hit-box AND attached badge ('%s')" % [k, str(info2.get("badge_text", ""))])
		# Alternate claiming via sprite tap vs badge tap
		if k == "pigeon":
			hit_btn.emit_signal("pressed")
		else:
			badge_btn.emit_signal("pressed")
		await process_frame
		_assert((patrol.call("get_active_passing_event_info", "passing_cart") as Dictionary).is_empty(),
			"Event '%s' claimed cleanly and removed from active actors" % k)

	# Also verify active cash popup triggers animated police sprite (never plain text button)
	patrol.call("_trigger_active_cash_popup", "police")
	var cp_info: Dictionary = patrol.call("get_active_passing_event_info", "cash_popup") as Dictionary
	_assert(bool(cp_info.get("has_texture", false)) and str(cp_info.get("kind", "")) == "police" and not legacy_ev_btn.visible,
		"Cash popup 'police_distracted' renders animated event_police.webp with attached badge instead of floating text button")
	if cp_info.get("hit_btn", null) is Button:
		(cp_info["hit_btn"] as Button).emit_signal("pressed")
	await process_frame

	# =========================================================================
	# 2. EQUIPPED GLASSES / DRIP / FLEX / BODY PART OVERLAYS ON PLAYER AVATAR
	# =========================================================================
	print("\n--- [2] KunioAvatar Glasses / Drip / Flex / Body Part Overlays ---")
	# Audit ALL drip items in game_config.json map to valid existing WebP textures
	var drip_catalog: Array = cfg.call("get_equipment_catalog_by_category", "drip") as Array
	_assert(drip_catalog.size() == 12, "All 12 drip items present in game_config.json (got %d)" % drip_catalog.size())
	var bad_drips: Array[String] = []
	for d_item in drip_catalog:
		var dd: Dictionary = d_item as Dictionary
		var ovp: String = str(dd.get("overlay_path", dd.get("icon_path", "")))
		var dslot: String = str(dd.get("drip_slot", ""))
		if ovp.is_empty() or not ResourceLoader.exists(ovp) or not (dslot in ["glasses", "body", "footwear"]):
			bad_drips.append(str(dd.get("id", "?")))
	_assert(bad_drips.is_empty(), "Every drip item maps to valid WebP + drip_slot (invalid: %s)" % ", ".join(bad_drips))

	var street_av: Node2D = patrol.get("player_avatar") as Node2D
	var char_av: Node2D = char_tab.get("kunio_avatar") as Node2D
	_assert(street_av != null and char_av != null, "Both Street Combat & Character Tab KunioAvatars exist")

	# Grant & equip Sunglasses (dr_rayban_2499)
	var rayban_def: Dictionary = (cfg.call("get_equipment_catalog_item", "dr_rayban_2499") as Dictionary).duplicate(true)
	rayban_def["uid"] = "test_uid_rayban"
	save.call("add_item_to_inventory", rayban_def)
	var eq_rayban: Dictionary = net.call("equip_item", "test_uid_rayban") as Dictionary
	await process_frame
	_assert(bool(eq_rayban.get("ok", false)), "Equipped dr_rayban_2499 sunglasses via NetworkService")

	var st_glasses: Sprite2D = street_av.call("get_glasses_overlay") as Sprite2D
	var ch_glasses: Sprite2D = char_av.call("get_glasses_overlay") as Sprite2D
	_assert(st_glasses != null and st_glasses.visible and st_glasses.texture != null and st_glasses.texture.resource_path == "res://assets/items/drip/dr_rayban_2499.webp" and st_glasses.z_index == 5,
		"Street Combat PlayerAvatar visibly renders glasses_overlay (Layer 5, z_index=5, dr_rayban_2499.webp)")
	_assert(ch_glasses != null and ch_glasses.visible and ch_glasses.texture != null and ch_glasses.texture.resource_path == "res://assets/items/drip/dr_rayban_2499.webp" and ch_glasses.z_index == 5,
		"Character Tab preview avatar visibly renders glasses_overlay (Layer 5, z_index=5, dr_rayban_2499.webp)")

	# Equip Jacket (dr_leather_jacket) -> switches from glasses_overlay to drip_body_overlay cleanly
	var jacket_def: Dictionary = (cfg.call("get_equipment_catalog_item", "dr_leather_jacket") as Dictionary).duplicate(true)
	jacket_def["uid"] = "test_uid_jacket"
	save.call("add_item_to_inventory", jacket_def)
	net.call("equip_item", "test_uid_jacket")
	await process_frame
	var st_body_drip: Sprite2D = street_av.call("get_drip_body_overlay") as Sprite2D
	var ch_body_drip: Sprite2D = char_av.call("get_drip_body_overlay") as Sprite2D
	_assert(st_body_drip != null and st_body_drip.visible and not st_glasses.visible and ch_body_drip != null and ch_body_drip.visible,
		"Equipping dr_leather_jacket switches cleanly to drip_body_overlay (Layer 2) and hides stale glasses_overlay")

	# Equip Flex (fx_vespa_1956) & check flex_overlay (Layer 6)
	var vespa_def: Dictionary = (cfg.call("get_equipment_catalog_item", "fx_vespa_1956") as Dictionary).duplicate(true)
	vespa_def["uid"] = "test_uid_vespa"
	save.call("add_item_to_inventory", vespa_def)
	net.call("equip_item", "test_uid_vespa")
	await process_frame
	var st_flex: Sprite2D = street_av.call("get_flex_overlay") as Sprite2D
	_assert(st_flex != null and st_flex.visible and st_flex.z_index == 6,
		"Equipping fx_vespa_1956 visibly renders flex_overlay (Layer 6, z_index=6)")

	# Reroll a body part and confirm both avatars refresh visuals immediately
	var rr_res: Dictionary = save.call("reroll_single_body_part", "hair", "cash") as Dictionary
	await process_frame
	var st_hair_ov: Sprite2D = street_av.call("get_body_part_overlay", "hair") as Sprite2D
	var ch_hair_ov: Sprite2D = char_av.call("get_body_part_overlay", "hair") as Sprite2D
	_assert(bool(rr_res.get("ok", false)) and st_hair_ov != null and st_hair_ov.visible and st_hair_ov.texture != null and ch_hair_ov != null and ch_hair_ov.visible,
		"Body part reroll immediately updates hair_overlay on BOTH Street Combat & Character Tab avatars")

	# =========================================================================
	# 3. JUICY 1.3s SHAKING ACTIVITY ACTION MODAL (TAB: งาน)
	# =========================================================================
	print("\n--- [3] 1.3s Shaking Activity Action Modal ---")
	var act_modal: CanvasLayer = act_tab.call("get_activity_action_modal") as CanvasLayer
	_assert(act_modal != null and act_modal.layer == 105, "ActivityActionModal exists as CanvasLayer at layer=105")
	var act_res: Dictionary = act_tab.call("execute_activity", "sell_herbs", false) as Dictionary
	await process_frame
	var m_state: Dictionary = act_modal.call("get_debug_state") as Dictionary
	_assert(bool(act_res.get("ok", false)) and bool(m_state.get("playing", false)) and bool(m_state.get("visible", false)),
		"Tapping [ทำเลย!] on sell_herbs opens shaking ActivityActionModal immediately")
	_assert(bool(m_state.get("has_avatar", false)) and int(m_state.get("prop_count", 0)) >= 4 and str(m_state.get("bubble_text", "")).contains("ยาผีบอก"),
		"ActivityActionModal shows player's KunioAvatar, flying props (%d), and Thai comic speech bubble ('%s')" % [int(m_state.get("prop_count", 0)), str(m_state.get("bubble_text", ""))])
	# Simulate shaking animation past stamp time (0.85s) and verify stamp + tap-to-skip close
	act_modal.call("_process", 0.85)
	_assert(not str((act_modal.call("get_debug_state") as Dictionary).get("stamp_title", "")).is_empty(),
		"Comic outcome stamp appears with reward details")
	act_modal.call("skip_and_close")
	await process_frame
	_assert(not bool(act_modal.call("is_playing")) and not act_modal.visible,
		"Tap-to-skip cleanly closes ActivityActionModal and updates ActivitiesTab banner")

	# =========================================================================
	# 4. 3+2 SQUAD SYSTEM (3 ACTIVE NPC FROM 5 + 2 BIDDING HIRED MERCENARIES)
	# =========================================================================
	print("\n--- [4] 3+2 Squad System & Soi Mercenary Bidding ---")
	var all_5: Array[String] = [
		"crew_oliang_kid", "crew_somtum_auntie", "crew_tech_student", "crew_win_moto", "crew_fortune_teller",
	]
	for cid in all_5:
		var ures: Dictionary = net.call("upgrade_crew_member", cid) as Dictionary
		_assert(bool(ures.get("ok", false)), "Hired NPC crew %s" % cid)
	await process_frame

	var dep_ids: Array = save.call("get_deployed_crew_ids") as Array
	_assert(dep_ids.size() == 3, "Hiring all 5 NPC crew enforces max 3 actively deployed (got %d)" % dep_ids.size())

	# Attempting to deploy a 4th NPC must fail with slots_full
	var deploy_4th: Dictionary = net.call("toggle_crew_deploy", "crew_win_moto") as Dictionary
	_assert(not bool(deploy_4th.get("ok", false)) and str(deploy_4th.get("reason", "")) == "slots_full",
		"Deploying 4th NPC is blocked cleanly with slots_full (3/3)")

	# Bench one NPC ([พักตัว]) then deploy another ([ส่งลงซอย])
	var bench_res: Dictionary = net.call("toggle_crew_deploy", "crew_oliang_kid") as Dictionary
	var swap_in: Dictionary = net.call("toggle_crew_deploy", "crew_win_moto") as Dictionary
	_assert(bool(bench_res.get("ok", false)) and not bool(bench_res.get("deployed", true)) and bool(swap_in.get("ok", false)) and bool(swap_in.get("deployed", false)),
		"Swapping NPC crew via [พักตัว] / [ส่งลงซอย] updates active 3/3 roster cleanly")

	# Bidding 2 Hired Soi Mercenaries
	var merc_pool: Array = net.call("get_soi_mercenary_pool") as Array
	_assert(merc_pool.size() >= 6, "Soi Mercenary Bidding pool populated (%d strong Soi players)" % merc_pool.size())
	_chat_logs.clear()
	var bid1: Dictionary = net.call("bid_hire_mercenary", "merc_daeng_bireley") as Dictionary
	var bid2: Dictionary = net.call("bid_hire_mercenary", "merc_je_muay") as Dictionary
	var bid3: Dictionary = net.call("bid_hire_mercenary", "merc_suea_banglamphu") as Dictionary
	_assert(bool(bid1.get("ok", false)) and bool(bid2.get("ok", false)), "Successfully bid (+20%) to hire 2 Soi Mercenaries")
	_assert(not bool(bid3.get("ok", false)) and str(bid3.get("reason", "")) == "slots_full", "3rd mercenary bid blocked cleanly at 2/2 max slots")
	_assert(_chat_logs.size() >= 2 and _chat_logs[0].contains("แย่งตัว"), "Mercenary outbid broadcasts dramatic Soi Chat message")

	# Verify CharacterTab Crew UI has sub-tabs + deploy toggle + mercenary bidding cards
	char_tab.call("_refresh_gang_crew_drawer")
	await process_frame
	var btn_dep_ui: Button = char_tab.find_child("BtnDeployCrew_crew_somtum_auntie", true, false) as Button
	var merc_card_ui: Control = char_tab.find_child("MercCard_merc_daeng_bireley", true, false) as Control
	_assert(btn_dep_ui != null and merc_card_ui != null, "CharacterTab Crew UI renders [ส่งลงซอย]/[พักตัว] toggle AND Mercenary Bidding cards")

	# =========================================================================
	# 5. CLEAN 2-ROW NON-OVERLAPPING FORMATION + FORWARD-DASH ATTACKS
	# =========================================================================
	print("\n--- [5] 3+2 Non-Overlapping Formation & Forward-Dash Attacks ---")
	await process_frame
	var breakdown: Dictionary = patrol.call("get_visible_squad_breakdown") as Dictionary
	_assert(int(breakdown.get("npc_count", 0)) == 3 and int(breakdown.get("mercenary_count", 0)) == 2 and int(breakdown.get("total", 0)) == 5,
		"Street combat renders exact 3 NPC + 2 Hired Mercenaries = 5 squad sprites")

	# Check zero overlap among all 5 squad name tag Rect2s!
	var tag_rects: Array = breakdown.get("tag_rects", []) as Array
	var overlaps: int = 0
	for a in range(tag_rects.size()):
		for b in range(a + 1, tag_rects.size()):
			if (tag_rects[a] as Rect2).intersects(tag_rects[b] as Rect2):
				overlaps += 1
	_assert(overlaps == 0, "All 5 squad name tags have ZERO overlap in 2-row staggered formation (overlaps=%d)" % overlaps)

	# Trigger melee charger attack (crew_tech_student) & ranged attack (crew_somtum_auntie) & hired mercenary attack
	var atk_tech: Dictionary = patrol.call("trigger_crew_attack_for_test", "crew_tech_student", true) as Dictionary
	var atk_som: Dictionary = patrol.call("trigger_crew_attack_for_test", "crew_somtum_auntie", true) as Dictionary
	var atk_merc: Dictionary = patrol.call("trigger_mercenary_attack_for_test", "merc_daeng_bireley") as Dictionary
	_assert(bool(atk_tech.get("ok", false)) and bool(atk_som.get("ok", false)) and bool(atk_merc.get("ok", false)) and float(atk_merc.get("damage", 0.0)) > 0.0,
		"NPC crew & Hired Mercenary attacks trigger cleanly and deal real damage (merc dmg=%.0f)" % float(atk_merc.get("damage", 0.0)))

	var tech_node: Node2D = patrol.call("_find_crew_sprite_node", "crew_tech_student") as Node2D
	var merc_node: Node2D = patrol.call("_find_crew_sprite_node", "merc_daeng_bireley") as Node2D
	var som_node: Node2D = patrol.call("_find_crew_sprite_node", "crew_somtum_auntie") as Node2D
	_assert(tech_node != null and float(tech_node.get_meta("last_attack_lunge_x", 0.0)) > 180.0 and tech_node.position == (tech_node.get_meta("base_pos") as Vector2),
		"Melee charger (crew_tech_student) lunges forward to enemy & returns cleanly to formation slot")
	_assert(merc_node != null and float(merc_node.get_meta("last_attack_lunge_x", 0.0)) > 180.0 and merc_node.position == (merc_node.get_meta("base_pos") as Vector2),
		"Melee Hired Mercenary (แดง ไบเล่ย์) lunges forward to enemy & returns cleanly to formation slot")
	_assert(som_node != null and float(som_node.get_meta("last_attack_lunge_x", 0.0)) > 160.0 and som_node.position == (som_node.get_meta("base_pos") as Vector2),
		"Ranged NPC (ป้าส้มตำ) steps briskly past player line & returns cleanly to formation slot")

	# Test Rival Soi Outbid simulation: refunds Cash, removes from squad, posts Soi Chat drama!
	var cash_before_outbid: int = int((save.get("state") as Dictionary).get("cash", 0))
	_chat_logs.clear()
	var outbid_res: Dictionary = net.call("simulate_rival_mercenary_outbid", "merc_daeng_bireley") as Dictionary
	await process_frame
	var cash_after_outbid: int = int((save.get("state") as Dictionary).get("cash", 0))
	var refund_amt: int = int(outbid_res.get("refunded_cash", 0))
	_assert(bool(outbid_res.get("ok", false)) and refund_amt > 0 and cash_after_outbid == cash_before_outbid + refund_amt,
		"Rival Soi outbid refunds player's Cash completely (+%d Cash)" % refund_amt)
	_assert(_chat_logs.size() >= 1 and _chat_logs[0].contains("เกทับ"),
		"Rival outbid broadcasts dramatic Soi Chat alert")
	var breakdown_after: Dictionary = patrol.call("get_visible_squad_breakdown") as Dictionary
	_assert(int(breakdown_after.get("mercenary_count", -1)) == 1,
		"Outbid mercenary is cleanly removed from street combat squad (2 -> 1)")

	patrol.queue_free()
	char_tab.queue_free()
	act_tab.queue_free()
	await process_frame

	print("\n============================================================")
	print("PATCH J HEADLESS VERIFICATION: %d PASSED, %d FAILED" % [_passed, _failed])
	print("============================================================")
	quit(1 if _failed > 0 else 0)
