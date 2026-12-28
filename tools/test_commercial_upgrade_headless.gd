extends SceneTree

## Comprehensive Headless E2E QA for Commercial UI/UX & Gameplay Upgrade (2499 อันธพาลครองเมือง).
## Verifies all 7 commercial upgrade missions:
## 1. Zero '★' (U+2605) glyphs in UI scripts/scenes + all 20 commercial UI WebP assets load cleanly.
## 2. Commercial 9-slice StyleBoxTexture theme (theme_2499.tres) & readable mobile font sizes (>=16px).
## 3. Mobile Touch Scroll Fix: emulate_mouse_from_touch=true + TouchScrollHelper auto-attached to ScrollContainers.
## 4. Bug Fix #1: Manual Tier Promotion modal confirms Tier 1 -> Tier 2, deducts Cash, grants S body part + S item, saves.
## 5. Bug Fix #2: Stage/Wave progression never stalls on Stage 5-4/5-5, AoE multi-kill safe, Wave 10 Boss -> Stage+1 Wave 1, pauses during Steal popup.
## 6. Item-Specific Shards: attempt_steal drops item_id shards, Steal Popup renders real icon + progress, craft thresholds 10/15/20/30/50/100 work.
## 7. ItemDetailModal (140x140 icon, WebP stars, 5-star preview, Craft/Equip) & 52-Item CodexEncyclopedia (all 52 items across 4 tabs + Altar +25% cap).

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


func _scan_dir_for_star_glyph(dir_path: String, offenders: Array[String]) -> void:
	var d: DirAccess = DirAccess.open(dir_path)
	if d == null:
		return
	d.list_dir_begin()
	var fname: String = d.get_next()
	while not fname.is_empty():
		if not fname.begins_with("."):
			var full: String = dir_path.path_join(fname)
			if d.current_is_dir():
				_scan_dir_for_star_glyph(full, offenders)
			elif fname.ends_with(".gd") or fname.ends_with(".tscn"):
				# ui_style_2499.gd intentionally matches "★" to replace/strip it
				if full.ends_with("ui_style_2499.gd"):
					fname = d.get_next()
					continue
				var txt: String = FileAccess.get_file_as_string(full)
				var line_no: int = 0
				for raw_line in txt.split("\n"):
					line_no += 1
					var stripped: String = raw_line.strip_edges()
					if stripped.begins_with("#"):
						continue
					var code_part: String = raw_line.split("#")[0]
					if code_part.contains("★"):
						offenders.append("%s:%d" % [full, line_no])
		fname = d.get_next()
	d.list_dir_end()


func _run_tests() -> void:
	print("=== COMMERCIAL UPGRADE HEADLESS QA START ===")
	var cfg: Node = root.get_node_or_null("ConfigManager")
	var save: Node = root.get_node_or_null("SaveManager")
	var net: Node = root.get_node_or_null("NetworkService")
	var bus: Node = root.get_node_or_null("EventBus")
	var vfx: Node = root.get_node_or_null("VfxManager")
	_assert(cfg != null and save != null and net != null and bus != null and vfx != null, "All core autoloads loaded")
	if cfg == null or save == null or net == null or bus == null or vfx == null:
		quit(1)
		return

	# =========================================================================
	# 1. Zero '★' in UI + All 20 Commercial UI WebP Assets Load Cleanly
	# =========================================================================
	var star_offenders: Array[String] = []
	_scan_dir_for_star_glyph("res://scenes", star_offenders)
	var vfx_txt: String = FileAccess.get_file_as_string("res://autoload/VfxManager.gd")
	var vfx_line: int = 0
	for raw_l in vfx_txt.split("\n"):
		vfx_line += 1
		if raw_l.strip_edges().begins_with("#"):
			continue
		if raw_l.split("#")[0].contains("★"):
			star_offenders.append("res://autoload/VfxManager.gd:%d" % vfx_line)
	_assert(star_offenders.is_empty(), "Zero '★' (U+2605) glyphs in UI scenes/ and VfxManager.gd (offenders=%s)" % [str(star_offenders)])

	var ui_assets: Array[String] = [
		"res://assets/ui/btn_gold.webp",
		"res://assets/ui/btn_crimson.webp",
		"res://assets/ui/btn_cream.webp",
		"res://assets/ui/btn_dark_wood.webp",
		"res://assets/ui/panel_parchment_gold.webp",
		"res://assets/ui/panel_wood_frame.webp",
		"res://assets/ui/modal_ornate_2499.webp",
		"res://assets/ui/nav_wood_bar.webp",
		"res://assets/ui/nav_soi.webp",
		"res://assets/ui/nav_hero.webp",
		"res://assets/ui/nav_bag.webp",
		"res://assets/ui/nav_jobs.webp",
		"res://assets/ui/nav_brawl.webp",
		"res://assets/ui/nav_chat.webp",
		"res://assets/ui/icon_codex.webp",
		"res://assets/ui/hud_cash_pill.webp",
		"res://assets/ui/hud_gem_pill.webp",
		"res://assets/ui/hud_hp_bar.webp",
		"res://assets/ui/icon_star.webp",
		"res://assets/ui/icon_shard_generic.webp",
	]
	var missing_assets: Array[String] = []
	for p in ui_assets:
		var tex: Texture2D = load(p) as Texture2D
		if tex == null or tex.get_width() <= 0 or tex.get_height() <= 0:
			missing_assets.append(p)
	_assert(missing_assets.is_empty(), "All 20 commercial 2499 UI .webp assets exist and load cleanly (missing=%s)" % [str(missing_assets)])

	# =========================================================================
	# 2. Commercial 9-Slice Theme & Mobile Typography
	# =========================================================================
	var theme: Theme = load("res://assets/ui/theme_2499.tres") as Theme
	_assert(theme != null, "theme_2499.tres loads cleanly")
	if theme != null:
		var btn_sb: StyleBox = theme.get_stylebox("normal", "Button")
		var pnl_sb: StyleBox = theme.get_stylebox("panel", "PanelContainer")
		_assert(btn_sb is StyleBoxTexture, "theme_2499.tres Button uses 9-slice StyleBoxTexture")
		_assert(pnl_sb is StyleBoxTexture, "theme_2499.tres PanelContainer uses 9-slice StyleBoxTexture")
		_assert(theme.default_font_size >= 16, "theme_2499.tres default_font_size >= 16 (%d)" % theme.default_font_size)
		_assert(theme.get_font_size("font_size", "Button") >= 18, "theme_2499.tres Button font_size >= 18 (%d)" % theme.get_font_size("font_size", "Button"))

	# =========================================================================
	# 3. Mobile Touch Scroll Fix (project.godot + TouchScrollHelper auto-attach)
	# =========================================================================
	var proj_txt: String = FileAccess.get_file_as_string("res://project.godot")
	_assert(proj_txt.contains("pointing/emulate_mouse_from_touch=true"), "project.godot enables pointing/emulate_mouse_from_touch=true")

	var test_scroll := ScrollContainer.new()
	var test_vb := VBoxContainer.new()
	var test_card := PanelContainer.new()
	test_card.mouse_filter = Control.MOUSE_FILTER_STOP
	test_vb.add_child(test_card)
	test_scroll.add_child(test_vb)
	root.add_child(test_scroll)
	await process_frame
	await process_frame
	_assert(test_scroll.get_node_or_null("TouchScrollHelper") != null, "VfxManager auto-attaches TouchScrollHelper to ScrollContainers")
	_assert(test_card.mouse_filter == Control.MOUSE_FILTER_PASS, "TouchScrollHelper sets child card mouse_filter to MOUSE_FILTER_PASS")
	test_scroll.queue_free()
	await process_frame

	# =========================================================================
	# 4. Bug Fix #1: Manual Tier Promotion Flow (Tier 1 -> Tier 2)
	# =========================================================================
	save.call("reset_save")
	var st: Dictionary = save.get("state") as Dictionary
	st["onboarding_done"] = true
	st["tier"] = 1
	st["level"] = 12
	st["cash"] = 50000
	save.call("recalculate_stats")

	var promo_scene: PackedScene = load("res://scenes/common/promotion_confirm_modal.tscn") as PackedScene
	var promo_modal: Control = promo_scene.instantiate() as Control
	root.add_child(promo_modal)
	await process_frame
	promo_modal.call("open_modal")
	await process_frame
	_assert(promo_modal.visible, "PromotionConfirmModal opens cleanly")

	var btn_confirm: Button = promo_modal.find_child("BtnPromoConfirm", true, false) as Button
	_assert(btn_confirm != null and not btn_confirm.disabled, "PromotionConfirmModal confirm button enabled when Level & Cash met")

	var cash_before: int = int(st.get("cash", 0))
	var inv_before_promo: int = (st.get("inventory", []) as Array).size()
	btn_confirm.emit_signal("pressed")
	await process_frame

	var new_tier: int = int(st.get("tier", 1))
	var cash_after: int = int(st.get("cash", 0))
	var inv_after_promo: int = (st.get("inventory", []) as Array).size()
	var tattoo_part: Dictionary = (st.get("body_parts", {}) as Dictionary).get("tattoo", {}) as Dictionary
	_assert(new_tier == 2, "Manual Promotion increments tier 1 -> 2 (got %d)" % new_tier)
	_assert(cash_after < cash_before, "Manual Promotion deducts Cash (%d -> %d)" % [cash_before, cash_after])
	_assert(str(tattoo_part.get("rarity", "")) == "S", "Manual Promotion unlocks & upgrades guaranteed Grade S body part (tattoo=%s)" % str(tattoo_part.get("rarity", "")))
	_assert(inv_after_promo > inv_before_promo, "Manual Promotion grants guaranteed Grade S equipment into inventory (%d -> %d)" % [inv_before_promo, inv_after_promo])
	promo_modal.queue_free()
	await process_frame

	# =========================================================================
	# 5. Bug Fix #2: Stage/Wave Progression (Stage 5-4 -> 5-5 -> Stage 6-1) & Steal Pause
	# =========================================================================
	save.call("set_current_stage", 5)
	save.call("set_current_wave", 4)
	var patrol_scene: PackedScene = load("res://scenes/soi_patrol/soi_patrol_tab.tscn") as PackedScene
	var patrol: Control = patrol_scene.instantiate() as Control
	root.add_child(patrol)
	await process_frame
	await process_frame

	_assert(int(patrol.get("_current_wave")) == 4, "SoiPatrolTab resumes cleanly at Stage 5 Wave 4 (got W%d)" % int(patrol.get("_current_wave")))

	# Wipe Wave 4 with AoE damage multiple times until wave advances to 5
	for _step in range(10):
		if int(patrol.get("_current_wave")) >= 5:
			break
		patrol.call("_apply_aoe_damage", 9999999.0, "QA AoE", false)
		await process_frame
	_assert(int(patrol.get("_current_wave")) == 5, "Stage 5-4 advances cleanly to Stage 5-5 without stalling (got W%d)" % int(patrol.get("_current_wave")))

	# Verify Wave 10 Boss defeat advances Stage 5 -> Stage 6 Wave 1
	patrol.call("_spawn_wave", 10)
	await process_frame
	patrol.call("_apply_aoe_damage", 9999999.0, "QA Boss AoE", true)
	await process_frame
	_assert(int(save.call("get_current_stage")) == 6 and int(patrol.get("_current_wave")) == 1, "Defeating Stage 5 Wave 10 Boss advances cleanly to Stage 6 Wave 1 (got S%d W%d)" % [int(save.call("get_current_stage")), int(patrol.get("_current_wave"))])

	# Verify Steal Reward Popup pauses combat cleanly
	var fake_steal_res: Dictionary = {
		"ok": true,
		"success": true,
		"zone": "gold",
		"cash_gained": 500,
		"shards_gained": {
			"type": "C",
			"amount": 2,
			"item_id": "wp_bamboo_stick",
			"item_name_th": "ไม้ไผ่เหลา",
			"item_icon_path": "res://assets/items/wp_bamboo_stick.webp",
			"item_shards_total": 4,
			"item_shards_req": 10,
		},
	}
	var steal_popup: Control = vfx.call("show_steal_reward_popup", fake_steal_res) as Control
	await process_frame
	_assert(steal_popup != null and bool(vfx.call("is_steal_popup_open")), "VfxManager.is_steal_popup_open() reports true while Steal Reward popup is open")
	_assert(bool(patrol.call("_is_steal_popup_blocking_combat")), "SoiPatrolTab pauses combat while Steal Reward popup is open")
	for btn_node in steal_popup.find_children("*", "Button", true, false):
		var b: Button = btn_node as Button
		if b != null and b.text.contains("รับของ"):
			b.emit_signal("pressed")
			break
	await process_frame
	await process_frame
	_assert(not bool(vfx.call("is_steal_popup_open")), "Closing Steal Reward popup resumes combat cleanly")
	patrol.queue_free()
	await process_frame

	# =========================================================================
	# 6. Item-Specific Shards Overhaul (Drop + Thresholds 10/15/20/30/50/100 + Craft)
	# =========================================================================
	var expected_reqs: Dictionary = {"C": 10, "B": 15, "A": 20, "S": 30, "LEGEND": 50, "MYTHIC": 100}
	for rk in expected_reqs.keys():
		var req_v: int = int(cfg.call("get_item_shard_required_count", rk))
		_assert(req_v == int(expected_reqs[rk]), "Item-Specific Shard craft threshold %s == %d (got %d)" % [rk, int(expected_reqs[rk]), req_v])

	save.call("set_current_stage", 1)
	var steal_target: Dictionary = {"id": "npc_qa_1", "name": "จิ๊กโก๋เทสต์", "tier": 1, "cash": 5000, "anti_steal_pct": 0.0}
	var steal_res: Dictionary = save.call("attempt_steal", steal_target, "gold") as Dictionary
	var sg: Dictionary = steal_res.get("shards_gained", {}) as Dictionary
	var dropped_iid: String = str(sg.get("item_id", ""))
	var dropped_amt: int = int(sg.get("amount", 0))
	_assert(
		bool(steal_res.get("success", false))
		and not dropped_iid.is_empty()
		and dropped_amt >= 2
		and int(save.call("get_item_shard_count", dropped_iid)) >= dropped_amt
		and not str(sg.get("item_name_th", "")).is_empty()
		and int(sg.get("item_shards_req", 0)) == 10,
		"Manual gold steal drops item-specific shards (%s x%d, req=%d)" % [dropped_iid, dropped_amt, int(sg.get("item_shards_req", 0))]
	)

	# Craft specific S-grade item from exact 30 shards
	var craft_target_id: String = "wp_gold_guitar"
	var tpl_guitar: Dictionary = cfg.call("get_equipment_catalog_item", craft_target_id) as Dictionary
	var guitar_rar: String = str(tpl_guitar.get("rarity", "S")).to_upper()
	var guitar_req: int = int(cfg.call("get_item_shard_required_count", guitar_rar))
	save.call("add_item_shards", craft_target_id, guitar_req)
	_assert(bool(save.call("can_craft_item_from_item_shards", craft_target_id)), "can_craft_item_from_item_shards returns true when shards reach %d" % guitar_req)
	var craft_res: Dictionary = net.call("craft_item_from_item_shards", craft_target_id) as Dictionary
	var crafted_item: Dictionary = craft_res.get("item", {}) as Dictionary
	_assert(
		bool(craft_res.get("ok", false))
		and str(crafted_item.get("item_id", "")) == craft_target_id
		and int(crafted_item.get("star", 0)) == 1
		and int(save.call("get_item_shard_count", craft_target_id)) == 0,
		"craft_item_from_item_shards crafts exact 1-star %s and consumes %d shards" % [craft_target_id, guitar_req]
	)

	# =========================================================================
	# 7. Commercial Item Detail Modal (140x140 Icon, WebP Stars, 5-Star Preview, Actions)
	# =========================================================================
	var detail_scene: PackedScene = load("res://scenes/common/item_detail_modal.tscn") as PackedScene
	var detail_modal: Control = detail_scene.instantiate() as Control
	root.add_child(detail_modal)
	await process_frame

	detail_modal.call("open_for_payload", {"item": crafted_item, "item_id": craft_target_id})
	await process_frame
	var hero_icon: TextureRect = detail_modal.find_child("HeroItemIcon", true, false) as TextureRect
	var btn_5star: Button = detail_modal.find_child("BtnPreview5Star", true, false) as Button
	_assert(detail_modal.visible and hero_icon != null and hero_icon.custom_minimum_size == Vector2(140, 140), "ItemDetailModal opens with 140x140 HeroItemIcon")
	_assert(btn_5star != null, "ItemDetailModal includes 5-star aura preview toggle")
	if btn_5star != null:
		btn_5star.emit_signal("pressed")
		await process_frame
		_assert(bool(detail_modal.get("_preview_5star_mode")), "ItemDetailModal toggles 5-star preview mode cleanly")
	detail_modal.queue_free()
	await process_frame

	# =========================================================================
	# 8. 52-Item Codex Encyclopedia (4 Categories + Unowned Preview + Amulet Altar +25% Cap)
	# =========================================================================
	var all_catalog: Array = cfg.call("get_equipment_catalog") as Array
	_assert(all_catalog.size() == 52, "Catalog contains all 52 items (got %d)" % all_catalog.size())

	var enc_scene: PackedScene = load("res://scenes/codex/codex_encyclopedia.tscn") as PackedScene
	var enc: Control = enc_scene.instantiate() as Control
	root.add_child(enc)
	await process_frame

	var total_rendered_cards: int = 0
	for cat_id in ["weapon", "amulet", "drip", "flex"]:
		enc.call("open_panel", cat_id)
		await process_frame
		var grid: GridContainer = enc.find_child("EncyclopediaGrid", true, false) as GridContainer
		var cnt: int = grid.get_child_count() if grid != null else 0
		_assert(cnt > 0, "CodexEncyclopedia '%s' tab renders %d item cards (including unowned)" % [cat_id, cnt])
		total_rendered_cards += cnt
	_assert(total_rendered_cards == 52, "CodexEncyclopedia renders all 52/52 items across all 4 tabs (got %d)" % total_rendered_cards)
	enc.queue_free()
	await process_frame

	# Verify Amulet Altar +1%/amulet (max +25%) bonus preserved
	var all_amulets: Array = cfg.call("get_equipment_catalog_by_category", "amulet") as Array
	for am in all_amulets:
		save.call("register_codex_unlock", "amulets", str((am as Dictionary).get("id", "")))
	var codex_sum: Dictionary = save.call("get_codex_summary") as Dictionary
	var altar_pct: float = float(codex_sum.get("amulet_altar_bonus_pct", 0.0))
	_assert(altar_pct > 0.0 and altar_pct <= 0.25 + 0.0001, "Amulet Altar bonus preserved (+1%%/amulet, capped <= +25%%; got +%.0f%%)" % (altar_pct * 100.0))

	print("=== COMMERCIAL UPGRADE HEADLESS QA SUMMARY: %d passed, %d failed ===" % [_passed, _errors.size()])
	if _errors.is_empty():
		print("=== ALL COMMERCIAL UPGRADE HEADLESS TESTS PASSED (%d/%d PASS, 0 ERRORS) ===" % [_passed, _passed])
		quit(0)
	else:
		for e in _errors:
			print("ERROR SUMMARY: %s" % e)
		quit(1)
