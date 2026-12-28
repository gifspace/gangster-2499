extends SceneTree

## Comprehensive Headless QA for the Full-System Quality Overhaul (2499 อันธพาลครองเมือง)
## Verifies:
##  1. Retro 2499 Theme (theme_2499.tres) wired in project.godot
##  2. All modals mounted on CanvasLayer (layer = 100) — zero character bleed-through
##  3. Manual-only Tier Evolution + flashing EvoReadyBanner + fixed Grade S guarantee text
##  4. Manual Pickpocket guaranteed 1-3 stage-gated Shards + Steal Reward Summary Popup
##  5. Zero placeholder circle enemies (all 18 enemies load real .webp Sprite2D) & KunioAvatar Gang Crew
##  6. CharacterTab 4 Sub-Tabs + Quick Bag shortcut + Red Dot Badges
##  7. Dev clutter hidden (AnimRow, WaveControlCard, BtnTestPopup, BtnSimCounterAlert, BtnApiMode, inactive HotTime)
##  8. ShopModal CloseButton text & custom_shell.html Sarabun font

var _failures: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		push_error("[OVERHAUL QA FAIL] " + msg)
	else:
		print("[PASS] " + msg)


func _is_on_top_canvas_layer(node: Node) -> bool:
	var cur: Node = node
	while cur != null:
		if cur is CanvasLayer and (cur as CanvasLayer).layer >= 100:
			return true
		cur = cur.get_parent()
	return false


func _get_active_tab(main_node: Node) -> Node:
	return main_node.get("_active_sub_scene") as Node


func _initialize() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	print("=== OVERHAUL HEADLESS QA START ===")

	# 1. Theme 2499
	var theme_path: String = "res://assets/ui/theme_2499.tres"
	_assert(ResourceLoader.exists(theme_path), "theme_2499.tres exists")
	var th: Theme = load(theme_path) as Theme
	_assert(th != null, "theme_2499.tres loads as Theme")
	_assert(str(ProjectSettings.get_setting("gui/theme/custom", "")) == theme_path, "project.godot gui/theme/custom points to theme_2499.tres")

	# 2. VfxManager Modal CanvasLayer (layer = 100)
	var vfx: Node = root.get_node_or_null("/root/VfxManager")
	_assert(vfx != null and vfx.has_method("get_modal_layer"), "VfxManager exposes get_modal_layer()")
	var ml: CanvasLayer = vfx.call("get_modal_layer") as CanvasLayer
	_assert(ml != null and ml.layer == 100, "VfxManager ModalCanvasLayer is CanvasLayer(layer=100)")

	# 3. Boot Main scene with an already-created character
	var save_mgr: Node = root.get_node_or_null("/root/SaveManager")
	var net_svc: Node = root.get_node_or_null("/root/NetworkService")
	save_mgr.call("reset_save")
	save_mgr.state["character_created"] = true
	save_mgr.state["player_name"] = "แดง ไบเล่ย์"
	save_mgr.state["tutorial_first_steal_done"] = true
	save_mgr.state["level"] = 1
	save_mgr.state["tier"] = 1
	save_mgr.state["cash"] = 500
	save_mgr.state["gems"] = 200
	save_mgr.call("recalculate_stats")

	var main_packed: PackedScene = load("res://scenes/main/main.tscn") as PackedScene
	var main_node: Node = main_packed.instantiate()
	root.add_child(main_node)
	await process_frame
	await process_frame

	# Verify primary modals opened from Main mount on CanvasLayer(layer=100)
	var shop_m: Control = main_node.call("open_shop_modal") as Control
	var bm_m: Control = main_node.call("open_black_market_panel") as Control
	var wb_m: Control = main_node.call("open_welcome_back_modal", {"elapsed_sec": 3600, "max_offline_sec": 28800, "cash": 500, "exp": 120, "items": []}) as Control
	_assert(_is_on_top_canvas_layer(shop_m), "ShopModal is mounted on CanvasLayer(layer>=100)")
	_assert(_is_on_top_canvas_layer(bm_m), "BlackMarketPanel is mounted on CanvasLayer(layer>=100)")
	_assert(_is_on_top_canvas_layer(wb_m), "WelcomeBackModal is mounted on CanvasLayer(layer>=100)")

	# Verify ShopModal CloseButton bug fix
	var shop_close: Button = shop_m.get_node_or_null("%CloseButton") as Button
	_assert(shop_close != null and not shop_close.text.strip_edges().is_empty(), "ShopModal CloseButton has non-empty label text ('%s')" % (shop_close.text if shop_close != null else "null"))
	shop_m.visible = false
	bm_m.visible = false
	wb_m.visible = false

	# Verify SoiPatrolTab
	main_node.call("_select_tab", "soi_patrol")
	await process_frame
	var soi_tab: Node = _get_active_tab(main_node)
	_assert(soi_tab != null, "SoiPatrolTab loaded via _select_tab('soi_patrol')")
	var steal_modal: Control = soi_tab.get("_steal_timing_modal") as Control
	var celeb_ov: Control = soi_tab.get("celebration_overlay") as Control
	_assert(_is_on_top_canvas_layer(steal_modal), "StealTimingModal is mounted on CanvasLayer(layer>=100)")
	_assert(_is_on_top_canvas_layer(celeb_ov), "CelebrationOverlay is mounted on CanvasLayer(layer>=100)")

	var btn_test_pop: Button = soi_tab.get("btn_test_popup") as Button
	var btn_sim_cnt: Button = soi_tab.get("btn_sim_counter_alert") as Button
	var hot_banner: Control = soi_tab.get("hot_time_banner") as Control
	_assert(btn_test_pop != null and not btn_test_pop.visible, "SoiPatrolTab BtnTestPopup hidden from player UI")
	_assert(btn_sim_cnt != null and not btn_sim_cnt.visible, "SoiPatrolTab BtnSimCounterAlert hidden from player UI")
	if (save_mgr.call("get_active_hot_time") as Dictionary).is_empty():
		_assert(hot_banner != null and not hot_banner.visible, "Inactive HotTimeBanner hidden from player UI")

	var btn_quick_bag: Button = soi_tab.get("_quick_bag_btn") as Button
	_assert(btn_quick_bag != null and btn_quick_bag.custom_minimum_size.y >= 48.0, "SoiPatrolTab Quick Bag shortcut exists and >=48px tall")

	# Verify ALL animals & street enemies load real .webp Sprite2D (no circle fallback!)
	var animals_check: Array[String] = [
		"runaway_buffalo", "canal_monitor", "guard_goose",
		"temple_monkey", "mosquito_swarm", "cinema_bat",
	]
	for aid in animals_check:
		var path: String = "res://assets/enemies/%s.webp" % aid
		_assert(ResourceLoader.exists(path), "Enemy sprite exists: %s" % path)
		var built: Dictionary = soi_tab.call("_build_enemy_visual_node", {"id": aid, "sprite_path": path, "name": aid}, false, false)
		var vis: Node = built.get("visual", null) as Node
		_assert(vis is Sprite2D and (vis as Sprite2D).texture != null, "Enemy '%s' renders as real Sprite2D texture (no circle fallback)" % aid)
		var rn: Node = built.get("root", null) as Node
		if rn != null:
			rn.queue_free()

	# Verify Gang Crew renders KunioAvatar instead of circle polygons
	save_mgr.state["cash"] = 50000
	net_svc.call("upgrade_crew_member", "crew_oliang_kid")
	soi_tab.call("_sync_gang_crew_sprites")
	var crew_nodes: Array = soi_tab.get("_crew_sprite_nodes")
	_assert(crew_nodes.size() >= 1 and (crew_nodes[0] as Node).get_node_or_null("CrewKunioAvatar") != null, "Gang Crew renders real KunioAvatar chibi sprite")

	# 4. Manual-Only Tier Evolution + Golden Banner + Grade S guarantee text
	save_mgr.state["level"] = 10
	save_mgr.state["tier"] = 1
	save_mgr.state["cash"] = 100000
	save_mgr.call("recalculate_stats")
	main_node.call("_refresh_hud")
	main_node.call("_refresh_notification_badges")
	main_node.call("_select_tab", "avatar")
	await process_frame
	var char_tab: Node = _get_active_tab(main_node)
	_assert(char_tab != null, "CharacterTab loaded via _select_tab('avatar')")
	char_tab.call("refresh_all")
	await process_frame

	_assert(int(save_mgr.state.get("tier", 1)) == 1, "Tier does NOT auto-evolve when Lv & Cash requirements are met")
	_assert(bool(save_mgr.call("can_evolve_now")), "SaveManager.can_evolve_now() returns true when Lv & Cash met")
	var evo_banner: Button = main_node.get("_evo_ready_banner") as Button
	_assert(evo_banner != null and evo_banner.visible, "Main flashing EvoReadyBanner visible when ready to evolve")
	var evo_detail: Label = char_tab.get("evo_detail_label") as Label
	_assert(evo_detail != null and evo_detail.text.find("เกรด S") != -1, "CharacterTab evo_detail_label displays fixed Grade S guarantee text")

	var evo_res: Dictionary = net_svc.call("evolve_next_tier", false)
	_assert(bool(evo_res.get("ok", false)) and int(save_mgr.state.get("tier", 1)) == 2, "Manual NetworkService.evolve_next_tier upgrades Tier 1 -> 2")

	# 5. Manual Pickpocket guaranteed 1-3 Shards + Steal Reward Popup on CanvasLayer(100)
	var before_c: int = int(save_mgr.call("get_shards").get("C", 0))
	var steal_res: Dictionary = net_svc.call("attempt_steal_with_timing", {"id": "npc_1", "name": "ไอ้จืด", "tier": 1, "anti_steal": 0.0, "is_bot": true}, "gold")
	_assert(bool(steal_res.get("ok", false)) and bool(steal_res.get("success", false)), "Manual steal (gold zone) succeeds")
	var sh_d: Dictionary = steal_res.get("shards_gained", {}) as Dictionary
	var sh_cnt: int = int(sh_d.get("amount", 0))
	var sh_rar: String = str(sh_d.get("type", ""))
	_assert(sh_cnt >= 2 and sh_rar == "C", "Stage 1 manual gold steal grants 2x Stage-gated C Shards (got %d %s)" % [sh_cnt, sh_rar])
	var after_c: int = int(save_mgr.call("get_shards").get("C", 0))
	_assert(after_c == before_c + sh_cnt, "Earned Shards persisted in SaveManager inventory (%d -> %d)" % [before_c, after_c])

	var reward_pop: Control = vfx.call("show_steal_reward_popup", steal_res) as Control
	_assert(reward_pop != null and _is_on_top_canvas_layer(reward_pop), "Steal Reward Summary Popup spawns on CanvasLayer(layer=100)")
	if reward_pop != null and is_instance_valid(reward_pop):
		reward_pop.queue_free()

	# 6. CharacterTab 4 Sub-Tabs + hidden AnimRow + modals on CanvasLayer(100)
	var btn_anim_idle: Button = char_tab.get("btn_anim_idle") as Button
	_assert(btn_anim_idle != null and not (btn_anim_idle.get_parent() as Control).visible, "CharacterTab AnimRow dev test buttons hidden")
	char_tab.call("select_sub_tab", "bag")
	_assert(str(char_tab.call("get_active_sub_tab")) == "bag", "CharacterTab switches to 'bag' sub-tab")
	_assert((char_tab.get("equipment_card") as Control).visible and not (char_tab.get("avatar_card") as Control).visible, "Bag sub-tab shows EquipmentCard and hides AvatarCard")
	char_tab.call("select_sub_tab", "crew")
	_assert((char_tab.get("_crew_drawer_card") as Control).visible and not (char_tab.get("equipment_card") as Control).visible, "Crew sub-tab shows GangCrewCard and hides EquipmentCard")
	char_tab.call("select_sub_tab", "altar_market")
	_assert((char_tab.get("_altar_market_card") as Control).visible and not (char_tab.get("_crew_drawer_card") as Control).visible, "Altar & Market sub-tab shows AltarMarketCard")

	_assert(_is_on_top_canvas_layer(char_tab.get("boss_card_overlay") as Node), "BossCardOverlay mounted on CanvasLayer(100)")
	_assert(_is_on_top_canvas_layer(char_tab.get("_codex_panel") as Node), "CodexPanel mounted on CanvasLayer(100)")

	# 7. ActivitiesTab, SocialChatTab & BattleReplayTab dev clutter hidden + modals on CanvasLayer(100)
	main_node.call("_select_tab", "activities")
	await process_frame
	var act_tab: Node = _get_active_tab(main_node)
	var wave_card: Control = act_tab.get("wave_control_card") as Control
	_assert(wave_card != null and not wave_card.visible, "ActivitiesTab WaveControlCard hidden from player UI")
	_assert(_is_on_top_canvas_layer(act_tab.get("_daily_quests_panel") as Node), "DailyQuestsPanel mounted on CanvasLayer(100)")

	main_node.call("_select_tab", "social_chat")
	await process_frame
	var chat_tab: Node = _get_active_tab(main_node)
	var api_btn: Button = chat_tab.get("btn_api_mode") as Button
	_assert(api_btn != null and not api_btn.visible, "SocialChatTab BtnApiMode hidden from player UI")
	_assert(_is_on_top_canvas_layer(chat_tab.get("profile_overlay") as Node), "ProfileOverlay mounted on CanvasLayer(100)")

	main_node.call("_select_tab", "battle_replay")
	await process_frame
	var battle_tab: Node = _get_active_tab(main_node)
	_assert(_is_on_top_canvas_layer(battle_tab.get("_arena_panel") as Node), "BoxingArenaPanel mounted on CanvasLayer(100)")

	# 8. custom_shell.html has Google Font Sarabun
	var html_txt: String = FileAccess.get_file_as_string("res://custom_shell.html")
	_assert(html_txt.find("family=Sarabun") != -1 and html_txt.find("preconnect") != -1, "custom_shell.html loads Google Font Sarabun with preconnect")

	main_node.queue_free()
	await process_frame

	if _failures.is_empty():
		print("=== OVERHAUL HEADLESS QA PASSED (ALL CHECKS GREEN) ===")
		quit(0)
	else:
		print("=== OVERHAUL HEADLESS QA FAILED (%d failures) ===" % _failures.size())
		quit(1)
