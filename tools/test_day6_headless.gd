extends SceneTree

func _init() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	var errors: Array[String] = []
	print("=== DAY 6 HEADLESS E2E TEST START ===")

	# 1. Verify Main Scene & all 5 tabs load cleanly
	var main_packed: PackedScene = load("res://scenes/main/main.tscn")
	if main_packed == null:
		_fail("Failed to load main.tscn")
		return
	var main_node: Node = main_packed.instantiate()
	root.add_child(main_node)
	await process_frame

	# Switch through all 5 tabs to ensure 0 errors/warnings across Day 1-6
	for tab_id in ["soi_patrol", "avatar", "activities", "battle_replay", "social_chat"]:
		main_node.call("_select_tab", tab_id)
		await process_frame
		if main_node.get("_active_sub_scene") == null:
			errors.append("Tab '%s' failed to instantiate sub-scene" % tab_id)

	# 2. Test Flow: [ขอซื้อตัวเลย!] under Battle Replay -> opens Bidding Modal -> Auto-Log in Central Chat
	var save_mgr: Node = root.get_node("SaveManager")
	var api_client: Node = root.get_node("ApiClient")
	save_mgr.call("add_cash", 20000)
	save_mgr.call("add_gems", 100)

	main_node.call("_select_tab", "battle_replay")
	await process_frame
	var battle_tab: Node = main_node.get("_active_sub_scene")
	if battle_tab == null:
		errors.append("battle_replay tab missing")
	else:
		battle_tab.call("_on_reaction_pressed", "ขอซื้อตัวเลย!")
		await process_frame

		if str(main_node.get("_active_tab_id")) != "social_chat":
			errors.append("Expected active tab to switch to social_chat after [ขอซื้อตัวเลย!]")

		var social_tab: Node = main_node.get("_active_sub_scene")
		if social_tab == null:
			errors.append("social_chat tab did not instantiate")
		else:
			var bid_overlay: Control = social_tab.get_node("%BiddingOfferOverlay") as Control
			if bid_overlay == null or not bid_overlay.visible:
				errors.append("BiddingOfferOverlay did not open automatically from [ขอซื้อตัวเลย!]")

			var bid_count_before: int = (save_mgr.call("get_active_biddings") as Array).size()
			social_tab.call("_on_confirm_bid_pressed")
			await process_frame

			var bid_count_after: int = (save_mgr.call("get_active_biddings") as Array).size()
			if bid_count_after <= bid_count_before:
				errors.append("Confirming bid did not create a new bidding record")

			var feed: Array = save_mgr.call("get_social_chat_feed")
			if feed.is_empty() or str((feed[0] as Dictionary).get("category", "")) != "bidding":
				errors.append("Bidding Auto-Log did not appear at top of Central Chat feed")
			elif str((feed[0] as Dictionary).get("action_label", "")) != "สู้ราคา":
				errors.append("Bidding Auto-Log missing [สู้ราคา] action button")

			# Test counter-bid, counter-catch, revenge (+15%), rally
			var rev_res: Dictionary = save_mgr.call("execute_revenge_attack")
			if not bool(rev_res.get("ok", false)):
				errors.append("execute_revenge_attack failed")

			var catch_res: Dictionary = save_mgr.call("execute_counter_catch")
			if not bool(catch_res.get("ok", false)):
				errors.append("execute_counter_catch failed")

			var top3: Array = save_mgr.call("get_top_bounty_targets")
			if top3.size() != 3:
				errors.append("Expected Top 3 rich bounty targets, got %d" % top3.size())

			# Test Profile Report + hide_custom_face moderation flag
			save_mgr.call("report_player_custom_face", "rich_01", "เสี่ยเฮง โรงน้ำแข็ง", "ทดสอบ Report")
			save_mgr.call("set_hide_custom_face", true, "rich_01")
			if not bool(save_mgr.call("is_profile_face_hidden", "rich_01")):
				errors.append("hide_custom_face flag did not persist for rich_01")

	# 3. Test Custom Face Crop Modal + Sepia/Halftone 2499 + KunioAvatar apply & hide
	main_node.call("_select_tab", "avatar")
	await process_frame
	var char_tab: Node = main_node.get("_active_sub_scene")
	var crop_modal: Control = char_tab.get_node("%FaceCropModal") as Control
	if crop_modal == null:
		errors.append("FaceCropModal missing from CharacterTab")
	else:
		crop_modal.call("open_modal")
		crop_modal.call("_on_apply_face_pressed")
		await process_frame
		if not bool((save_mgr.get("state") as Dictionary).get("custom_face_enabled", false)):
			errors.append("Custom face was not enabled after apply")
		var kunio: Node2D = char_tab.get_node("%KunioAvatar") as Node2D
		var mask_layer: Node2D = kunio.get_node("%custom_face_mask") as Node2D
		if not mask_layer.visible:
			errors.append("custom_face_mask should be visible after face apply")
		save_mgr.call("set_hide_custom_face", true, "self")
		await process_frame
		if mask_layer.visible:
			errors.append("custom_face_mask should hide immediately when hide_custom_face = true")

	# 4. Test all 8 ApiClient endpoints in MOCK_MODE
	var endpoints_ok: Array = [0]
	var cb := func(ok: bool, _resp: Dictionary) -> void:
		if ok:
			endpoints_ok[0] = int(endpoints_ok[0]) + 1
	api_client.call("auth_telegram", "mock_init_data", cb)
	api_client.call("get_soi_snapshot", "ซอย 1", cb)
	api_client.call("attempt_steal", "rich_01", {}, cb)
	api_client.call("counter_steal", "rev_01", {}, cb)
	api_client.call("claim_activity", "sell_herbs", {}, cb)
	api_client.call("submit_bidding_offer", {"target_name": "test"}, cb)
	api_client.call("fetch_chat_messages", "ซอย 1", 20, cb)
	api_client.call("upload_custom_face", "AAAA", {"zoom": 1.0}, cb)
	if int(endpoints_ok[0]) != 8:
		errors.append("Expected 8 ApiClient mock endpoints OK, got %d" % int(endpoints_ok[0]))

	# Clean up test save changes
	save_mgr.call("reset_save")
	main_node.queue_free()
	await process_frame

	if errors.is_empty():
		print("=== DAY 6 HEADLESS E2E TEST: ALL PASSED (0 ERRORS) ===")
		quit(0)
	else:
		for e in errors:
			push_error("TEST FAIL: " + e)
		quit(1)


func _fail(msg: String) -> void:
	push_error("TEST FAIL: " + msg)
	quit(1)
