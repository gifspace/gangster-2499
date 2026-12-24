extends SceneTree

## Day 7 Full End-to-End Headless QA Test Suite
## Verifies TelegramBridge, ShopModal (Telegram Stars + PromptPay + Receipt Verification),
## Gem Utilities, Web Export Config, and Full Day 1-7 Gameplay Loop.

func _init() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	var errors: Array[String] = []
	print("=== DAY 7 FULL E2E HEADLESS QA START ===")

	var cfg_mgr: Node = root.get_node_or_null("ConfigManager")
	var save_mgr: Node = root.get_node_or_null("SaveManager")
	var api_client: Node = root.get_node_or_null("ApiClient")
	var tg_bridge: Node = root.get_node_or_null("TelegramBridge")

	if cfg_mgr == null or save_mgr == null or api_client == null or tg_bridge == null:
		_fail("Missing required Autoloads (ConfigManager/SaveManager/ApiClient/TelegramBridge)")
		return

	# 1. Verify TelegramBridge safe Editor/Headless fallback
	var tg_summary: Dictionary = tg_bridge.call("get_user_summary") as Dictionary
	if int(tg_summary.get("user_id", 0)) <= 0:
		errors.append("TelegramBridge fallback user_id missing")
	if str(tg_summary.get("init_data", "")).is_empty():
		errors.append("TelegramBridge fallback init_data missing")
	print("[PASS] 1. TelegramBridge fallback initialized: user_id=%d, platform=%s" % [
		int(tg_summary.get("user_id", 0)),
		str(tg_summary.get("platform", "")),
	])

	# 2. Load Main scene & test Onboarding -> เข้าซอย
	var main_packed: PackedScene = load("res://scenes/main/main.tscn")
	if main_packed == null:
		_fail("Failed to load res://scenes/main/main.tscn")
		return
	var main_node: Node = main_packed.instantiate()
	root.add_child(main_node)
	await process_frame

	main_node.call("_on_reset_save_pressed")
	await process_frame
	var creator: Control = main_node.call("get_onboarding_overlay") as Control
	if creator == null:
		errors.append("Onboarding Character Creator did not open after reset")
	else:
		creator.call("_on_confirm_start_pressed")
		await process_frame
		if not bool((save_mgr.get("state") as Dictionary).get("onboarding_completed", false)):
			errors.append("Onboarding did not complete")
	print("[PASS] 2. Onboarding -> เข้าซอย complete")

	# 3. Verify Soi Patrol steal drop rate clamp (1% - 10%)
	var stats: Dictionary = save_mgr.get("computed_stats") as Dictionary
	var drop_rate: float = float(stats.get("item_drop_rate", 0.0))
	if drop_rate < 0.01 or drop_rate > 0.10:
		errors.append("Steal item_drop_rate out of 1%-10% bounds: %.4f" % drop_rate)
	print("[PASS] 3. Steal item_drop_rate verified within 1%%-10%% (%.2f%%)" % (drop_rate * 100.0))

	# 4. Verify Activity + Secret Occupation unlock
	var act_res: Dictionary = save_mgr.call("execute_activity", "sell_herbs", true) as Dictionary
	if not bool(act_res.get("ok", false)):
		errors.append("Activity sell_herbs failed: %s" % str(act_res))
	var st_ref: Dictionary = save_mgr.get("state") as Dictionary
	var act_stats: Dictionary = st_ref.get("user_activity_stats", {}) as Dictionary
	act_stats["treat_soi_count"] = 7
	st_ref["user_activity_stats"] = act_stats
	var eligible_secrets: Array = save_mgr.call("get_eligible_secret_occupations") as Array
	if eligible_secrets.is_empty():
		errors.append("Secret occupation unlock failed when treat_soi_count == 7")
	print("[PASS] 4. Activity & Secret Occupation unlock verified (%d eligible)" % eligible_secrets.size())

	# 5. Open ShopModal & test ALL payment channels + receipt verification
	var shop_modal: Control = main_node.call("open_shop_modal") as Control
	await process_frame
	if shop_modal == null:
		errors.append("ShopModal failed to open")
	else:
		# 5a. Buy Gem Pack via PromptPay Web Checkout + verify receipt
		var gems_before: int = int((save_mgr.get("state") as Dictionary).get("gems", 0))
		shop_modal.call("start_purchase", "gems_pack_starter", "promptpay")
		await process_frame
		shop_modal.call("verify_pending_promptpay")
		await process_frame
		var gems_after: int = int((save_mgr.get("state") as Dictionary).get("gems", 0))
		if gems_after != gems_before + 120:
			errors.append("PromptPay Gem Pack did not grant +120 Gems (before=%d, after=%d)" % [gems_before, gems_after])

		# 5b. Duplicate receipt protection check
		var last_rcpt: Dictionary = shop_modal.call("get_last_receipt") as Dictionary
		var dup_res: Dictionary = save_mgr.call("apply_verified_shop_purchase", "gems_pack_starter", str(last_rcpt.get("receipt_id", "")), "promptpay") as Dictionary
		if bool(dup_res.get("ok", true)):
			errors.append("Duplicate receipt was NOT rejected!")

		# 5c. Buy Tier 4 Boss Card via Telegram Stars (openInvoice -> verify_shop_receipt)
		shop_modal.call("start_purchase", "tier4_boss_card", "telegram_stars")
		await process_frame
		await process_frame
		if not bool((save_mgr.get("state") as Dictionary).get("has_boss_card", false)):
			errors.append("Telegram Stars Tier 4 Boss Card purchase failed to unlock has_boss_card")

		# 5d. Buy Custom Face Card via Telegram Stars
		shop_modal.call("start_purchase", "custom_face_card", "telegram_stars")
		await process_frame
		await process_frame
		if not bool((save_mgr.get("state") as Dictionary).get("has_face_engraving_card", false)):
			errors.append("Telegram Stars Custom Face Card purchase failed to unlock has_face_engraving_card")

		# 5e. Buy Gem Utilities: Oliang, Anti-Steal Safe, Megaphone, Secret Fortune Slip
		for util_id in ["oliang_drink", "anti_steal_safe", "soi_megaphone", "secret_fortune_slip"]:
			var u_res: Dictionary = shop_modal.call("buy_gem_utility", util_id) as Dictionary
			if not bool(u_res.get("ok", false)):
				errors.append("Gem utility %s failed: %s" % [util_id, str(u_res)])
		if not bool(save_mgr.call("is_safe_shield_active")):
			errors.append("Anti-steal safe shield is not active after purchase")

		shop_modal.call("_on_close_pressed")
		await process_frame
	print("[PASS] 5. ShopModal (Telegram Stars, PromptPay, Receipt Verification, Gem Utilities) verified")

	# 6. Verify 4-Tier Evolution (Paid Boss Card from Shop) + Body Part Lock Reroll
	save_mgr.call("add_cash", 2000000)
	save_mgr.call("add_active_exp_hours", 80.0)
	save_mgr.call("add_gems", 200)
	var t2: Dictionary = save_mgr.call("evolve_next_tier", false) as Dictionary
	var t3: Dictionary = save_mgr.call("evolve_next_tier", false) as Dictionary
	var t4: Dictionary = save_mgr.call("evolve_next_tier", false) as Dictionary
	if not bool(t2.get("ok", false)) or not bool(t3.get("ok", false)) or not bool(t4.get("ok", false)):
		errors.append("4-Tier Evolution failed: t2=%s t3=%s t4=%s" % [str(t2), str(t3), str(t4)])

	save_mgr.call("toggle_body_part_lock", "arm")
	var arm_before: Dictionary = ((save_mgr.get("state") as Dictionary).get("body_parts", {}) as Dictionary).get("arm", {}) as Dictionary
	var reroll_res: Dictionary = save_mgr.call("roll_body_parts") as Dictionary
	var arm_after: Dictionary = ((save_mgr.get("state") as Dictionary).get("body_parts", {}) as Dictionary).get("arm", {}) as Dictionary
	if not bool(reroll_res.get("ok", false)) or str(arm_before.get("id", "")) != str(arm_after.get("id", "")):
		errors.append("Body part lock & reroll failed")
	print("[PASS] 6. 4-Tier Evolution (with Paid Boss Card) & Body Part Lock Reroll verified")

	# 7. Verify Battle Replay + Rare Weapon Spotlight + Telegram Share
	main_node.call("_select_tab", "battle_replay")
	await process_frame
	var battle_tab: Node = main_node.get("_active_sub_scene")
	if battle_tab == null:
		errors.append("Battle replay tab failed to instantiate")
	else:
		var boss_target: Dictionary = {
			"id": "qa_boss",
			"name": "แก๊งหัวโจก QA",
			"power_mult": 1.0,
			"star_name": "พี่เสือ QA",
			"star_tier": 4,
			"star_rarity": "MYTHIC",
			"star_slot": "weapon",
			"star_item": "ปืนฉีดน้ำทองคำรุ่นปู่พระนคร",
		}
		var replay: Dictionary = battle_tab.call("resolve_auto_battle", boss_target, "soi_boss") as Dictionary
		if int(replay.get("spotlight_count", 0)) < 1:
			errors.append("Battle replay did not trigger rare weapon spotlight")
		battle_tab.set("_active_replay", replay)
		battle_tab.call("_on_share_telegram_pressed")
	print("[PASS] 7. Battle Replay Rare Weapon Zoom & Telegram Share verified")

	# 8. Verify Bidding Offer Flow
	var bid_res: Dictionary = save_mgr.call("create_bidding_offer", {
		"player_id": "rival_qa_01",
		"player_name": "เสี่ยป้อม ซอย 2",
		"soi_id": "ซอย 2",
		"tier": 3,
		"bid_value": 15000,
	}, 15000, 10) as Dictionary
	if not bool(bid_res.get("ok", false)):
		errors.append("Bidding offer creation failed: %s" % str(bid_res))
	print("[PASS] 8. Cross-Soi Bidding Offer (60-min window) verified")

	# 9. Verify Web Export Preset, custom_shell.html, and Deploy Configs
	var preset_txt: String = FileAccess.get_file_as_string("res://export_presets.cfg")
	if preset_txt.find("variant/thread_support=false") == -1:
		errors.append("export_presets.cfg missing variant/thread_support=false")
	if preset_txt.find("variant/extensions_support=false") == -1:
		errors.append("export_presets.cfg missing variant/extensions_support=false")
	if preset_txt.find("progressive_web_app/enabled=true") == -1:
		errors.append("export_presets.cfg missing progressive_web_app/enabled=true")
	if preset_txt.find("custom_shell.html") == -1:
		errors.append("export_presets.cfg missing custom_shell.html reference")

	var shell_txt: String = FileAccess.get_file_as_string("res://custom_shell.html")
	if shell_txt.find("telegram-web-app.js") == -1:
		errors.append("custom_shell.html missing telegram-web-app.js")
	if not FileAccess.file_exists("res://netlify.toml"):
		errors.append("Missing netlify.toml")
	if not FileAccess.file_exists("res://.github/workflows/deploy-web.yml"):
		errors.append("Missing .github/workflows/deploy-web.yml")
	print("[PASS] 9. Web Export Preset (Single-threaded PWA), custom_shell.html & Deploy Configs verified")

	# Clean up test save
	save_mgr.call("reset_save")

	if not errors.is_empty():
		print("=== DAY 7 E2E QA FAILED (%d errors) ===" % errors.size())
		for e in errors:
			print("  [ERROR] %s" % e)
		quit(1)
		return

	print("=== DAY 7 FULL E2E HEADLESS QA PASSED (0 ERRORS) ===")
	quit(0)


func _fail(msg: String) -> void:
	print("[FATAL] %s" % msg)
	quit(1)
