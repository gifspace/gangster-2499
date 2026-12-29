class_name UIStyle2499
extends RefCounted

## Central Kunio-kun 1956 Retro Arcade UI Styling Helper for 2499 อันธพาลครองเมือง.
## Provides crisp StyleBoxFlat arcade cards & 4-color beveled buttons (zero busy wood textures!),
## retains hand-drawn 5-tab nav & item/star WebP icons, tactile press bounce, and touch scroll helpers.

# Legacy texture path constants preserved for backwards-compatibility with existing asset checks
const TEX_BTN_GOLD := "res://assets/ui/btn_gold.webp"
const TEX_BTN_CRIMSON := "res://assets/ui/btn_crimson.webp"
const TEX_BTN_CREAM := "res://assets/ui/btn_cream.webp"
const TEX_BTN_DARK_WOOD := "res://assets/ui/btn_dark_wood.webp"

const TEX_PANEL_PARCHMENT := "res://assets/ui/panel_parchment_gold.webp"
const TEX_PANEL_WOOD := "res://assets/ui/panel_wood_frame.webp"
const TEX_MODAL_ORNATE := "res://assets/ui/modal_ornate_2499.webp"

const TEX_NAV_WOOD_BAR := "res://assets/ui/nav_wood_bar.webp"
const TEX_NAV_SOI := "res://assets/ui/nav_soi.webp"
const TEX_NAV_HERO := "res://assets/ui/nav_hero.webp"
const TEX_NAV_BAG := "res://assets/ui/nav_bag.webp"
const TEX_NAV_JOBS := "res://assets/ui/nav_jobs.webp"
const TEX_NAV_BRAWL := "res://assets/ui/nav_brawl.webp"
const TEX_NAV_CHAT := "res://assets/ui/nav_chat.webp"
const TEX_ICON_CODEX := "res://assets/ui/icon_codex.webp"

const TEX_HUD_CASH_PILL := "res://assets/ui/hud_cash_pill.webp"
const TEX_HUD_GEM_PILL := "res://assets/ui/hud_gem_pill.webp"
const TEX_HUD_HP_BAR := "res://assets/ui/hud_hp_bar.webp"
const TEX_ICON_STAR := "res://assets/ui/icon_star.webp"
const TEX_STONE_C := "res://assets/ui/stone_c.webp"
const TEX_STONE_B := "res://assets/ui/stone_b.webp"
const TEX_STONE_A := "res://assets/ui/stone_a.webp"
const TEX_STONE_S := "res://assets/ui/stone_s.webp"
const TEX_STONE_LEGEND := "res://assets/ui/stone_legend.webp"
const TEX_STONE_MYTHIC := "res://assets/ui/stone_mythic.webp"
const TEX_ICON_SHARD := "res://assets/ui/icon_shard_generic.webp"
const TEX_ICON_CASH := "res://assets/ui/icon_cash.webp"
const TEX_ICON_GEM := "res://assets/ui/icon_gem.webp"
const TEX_ICON_STEAL := "res://assets/ui/icon_steal.webp"
const TEX_ICON_FIGHT := "res://assets/ui/icon_fight.webp"
const TEX_ICON_SHOP := "res://assets/ui/icon_shop.webp"
const TEX_ICON_SOUND_ON := "res://assets/ui/icon_sound_on.webp"
const TEX_ICON_SOUND_OFF := "res://assets/ui/icon_sound_off.webp"
const TEX_RO_CRIT_BURST := "res://assets/sprites/vfx/ro_crit_burst.webp"

# Kunio-kun 1956 Retro Arcade Palette
const COLOR_CREAM := Color("#FFFDF5")
const COLOR_NAVY := Color("#161D36")
const COLOR_INK := Color("#111111")
const COLOR_CRIMSON := Color("#D92D20")
const COLOR_CRIMSON_LIP := Color("#881313")
const COLOR_GOLD := Color("#F59E0B")
const COLOR_GOLD_LIP := Color("#B45309")
const COLOR_GOLD_LIGHT := Color("#FDE047")
const COLOR_BLUE := Color("#2563EB")
const COLOR_BLUE_LIP := Color("#1E3A8A")
const COLOR_PURPLE := Color("#7C3AED")
const COLOR_PURPLE_LIP := Color("#4C1D95")
const COLOR_GRAY := Color("#374151")
const COLOR_BAR_BG := Color("#1F2937")

static var _tex_cache: Dictionary = {}
static var _stylebox_cache: Dictionary = {}
static var _bold_font: Font = null


static func get_bold_font() -> Font:
	if _bold_font != null:
		return _bold_font
	var base_f: Font = load("res://assets/fonts/Sarabun-Regular.ttf") as Font if ResourceLoader.exists("res://assets/fonts/Sarabun-Regular.ttf") else ThemeDB.fallback_font
	if base_f != null:
		var fv := FontVariation.new()
		fv.base_font = base_f
		fv.variation_embolden = 0.55
		_bold_font = fv
	return _bold_font


# Hotfix M.2: Keep [DBG] visible during active web testing (set false only at final public launch)
const DEV_TESTING_DBG_ENABLED := true


static func is_debug_ui_allowed() -> bool:
	if DEV_TESTING_DBG_ENABLED or OS.is_debug_build():
		return true
	if OS.has_feature("web"):
		var js_res: Variant = JavaScriptBridge.eval("typeof window !== 'undefined' && new URLSearchParams(window.location.search).get('debug') === '1'")
		if js_res is bool and bool(js_res):
			return true
	for arg in OS.get_cmdline_args():
		var s: String = str(arg).strip_edges().to_lower()
		if s == "--debug-ui" or s == "debug=1" or s == "?debug=1":
			return true
	return false


static func get_crew_portrait_tex(crew_id: String) -> Texture2D:
	var cid: String = crew_id.strip_edges().to_lower()
	var path: String = ""
	match cid:
		"crew_oliang_kid":
			path = "res://assets/sprites/crew/portrait_oliang_kid.webp"
		"crew_somtum_auntie":
			path = "res://assets/sprites/crew/portrait_somtum_auntie.webp"
		"crew_tech_student":
			path = "res://assets/sprites/crew/portrait_tech_student.webp"
		"crew_win_moto":
			path = "res://assets/sprites/crew/portrait_win_moto.webp"
		"crew_fortune_teller":
			path = "res://assets/sprites/crew/portrait_fortune_teller.webp"
	return load_tex(path)


static func load_tex(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if _tex_cache.has(path):
		return _tex_cache[path] as Texture2D
	var tex: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	_tex_cache[path] = tex
	return tex


static func make_arcade_box(
	bg: Color,
	border: Color = COLOR_INK,
	radius: int = 6,
	border_l: int = 3,
	border_t: int = 3,
	border_r: int = 3,
	border_b: int = 3,
	pad_l: float = 10.0,
	pad_t: float = 8.0,
	pad_r: float = 10.0,
	pad_b: float = 8.0,
	shadow_off: Vector2 = Vector2(3, 3),
	shadow_col: Color = COLOR_INK
) -> StyleBoxFlat:
	var cache_key: String = "flat|%s|%s|%d|%d,%d,%d,%d|%.0f,%.0f,%.0f,%.0f|%.0f,%.0f|%s" % [
		bg.to_html(), border.to_html(), radius,
		border_l, border_t, border_r, border_b,
		pad_l, pad_t, pad_r, pad_b,
		shadow_off.x, shadow_off.y, shadow_col.to_html()
	]
	if _stylebox_cache.has(cache_key):
		return _stylebox_cache[cache_key] as StyleBoxFlat
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_corner_radius_all(radius)
	sb.border_width_left = border_l
	sb.border_width_top = border_t
	sb.border_width_right = border_r
	sb.border_width_bottom = border_b
	sb.content_margin_left = pad_l
	sb.content_margin_top = pad_t
	sb.content_margin_right = pad_r
	sb.content_margin_bottom = pad_b
	sb.shadow_size = 0
	sb.shadow_offset = shadow_off
	sb.shadow_color = shadow_col
	_stylebox_cache[cache_key] = sb
	return sb


static func _tint_color(base: Color, tint: Color) -> Color:
	if tint == Color.WHITE:
		return base
	return Color(
		clampf(base.r * tint.r, 0.0, 1.0),
		clampf(base.g * tint.g, 0.0, 1.0),
		clampf(base.b * tint.b, 0.0, 1.0),
		clampf(base.a * tint.a, 0.0, 1.0)
	)


static func get_panel_stylebox(variant: String = "parchment", modulate_col: Color = Color.WHITE) -> StyleBox:
	match variant:
		"wood", "navy":
			var bg_navy: Color = _tint_color(COLOR_NAVY, modulate_col)
			return make_arcade_box(bg_navy, COLOR_INK, 6, 3, 3, 3, 3, 8.0, 6.0, 8.0, 6.0, Vector2(3, 3), COLOR_INK)
		"modal":
			var bg_modal: Color = _tint_color(COLOR_CREAM, modulate_col)
			return make_arcade_box(bg_modal, COLOR_INK, 6, 3, 3, 3, 3, 14.0, 12.0, 14.0, 12.0, Vector2(4, 4), COLOR_INK)
		"hud_bar":
			var bg_hud: Color = _tint_color(COLOR_NAVY, modulate_col)
			return make_arcade_box(bg_hud, COLOR_GOLD, 0, 0, 0, 0, 3, 6.0, 3.0, 6.0, 4.0, Vector2.ZERO, Color(0, 0, 0, 0))
		"nav_bar":
			var bg_nav: Color = _tint_color(COLOR_NAVY, modulate_col)
			return make_arcade_box(bg_nav, COLOR_GOLD, 0, 0, 3, 0, 0, 4.0, 4.0, 4.0, 6.0, Vector2.ZERO, Color(0, 0, 0, 0))
		"cash_pill":
			return make_arcade_box(Color("#0F172A"), COLOR_GOLD, 6, 2, 2, 2, 2, 6.0, 2.0, 6.0, 2.0, Vector2.ZERO, Color(0, 0, 0, 0))
		"gem_pill":
			return make_arcade_box(Color("#0F172A"), Color("#38BDF8"), 6, 2, 2, 2, 2, 6.0, 2.0, 6.0, 2.0, Vector2.ZERO, Color(0, 0, 0, 0))
		"stamina_pill":
			return make_arcade_box(Color("#0F172A"), Color("#EF4444"), 6, 2, 2, 2, 2, 6.0, 2.0, 6.0, 2.0, Vector2.ZERO, Color(0, 0, 0, 0))
		"hp_bar_bg":
			return make_arcade_box(COLOR_BAR_BG, COLOR_INK, 4, 2, 2, 2, 2, 0.0, 0.0, 0.0, 0.0, Vector2.ZERO, Color(0, 0, 0, 0))
		_:
			var bg_card: Color = _tint_color(COLOR_CREAM, modulate_col)
			return make_arcade_box(bg_card, COLOR_INK, 6, 3, 3, 3, 3, 10.0, 8.0, 10.0, 8.0, Vector2(3, 3), COLOR_INK)


static func apply_panel(panel: Control, variant: String = "parchment", modulate_col: Color = Color.WHITE) -> void:
	if panel == null:
		return
	panel.add_theme_stylebox_override("panel", get_panel_stylebox(variant, modulate_col))


static func _button_spec_for_variant(variant: String) -> Dictionary:
	match variant:
		"gold", "yellow":
			return {
				"bg": COLOR_GOLD,
				"hover": Color("#FBBF24"),
				"pressed": Color("#D97706"),
				"border": COLOR_INK,
				"bw": 3,
				"bottom_w": 5,
				"lip": COLOR_GOLD_LIP,
				"shadow_off": Vector2(0, 2),
				"txt": COLOR_INK,
				"txt_hover": COLOR_INK,
				"txt_pressed": COLOR_INK,
				"outline": Color("#FEF3C7"),
				"outline_sz": 0,
				"pad_x": 8.0,
				"pad_y": 5.0,
			}
		"blue":
			return {
				"bg": COLOR_BLUE,
				"hover": Color("#3B82F6"),
				"pressed": Color("#1D4ED8"),
				"border": COLOR_INK,
				"bw": 3,
				"bottom_w": 5,
				"lip": COLOR_BLUE_LIP,
				"shadow_off": Vector2(0, 2),
				"txt": Color("#FFFFFF"),
				"txt_hover": Color("#FFFFFF"),
				"txt_pressed": COLOR_GOLD_LIGHT,
				"outline": COLOR_INK,
				"outline_sz": 2,
				"pad_x": 8.0,
				"pad_y": 5.0,
			}
		"purple":
			return {
				"bg": COLOR_PURPLE,
				"hover": Color("#8B5CF6"),
				"pressed": Color("#6D28D9"),
				"border": COLOR_INK,
				"bw": 3,
				"bottom_w": 5,
				"lip": COLOR_PURPLE_LIP,
				"shadow_off": Vector2(0, 2),
				"txt": Color("#FFFFFF"),
				"txt_hover": Color("#FFFFFF"),
				"txt_pressed": COLOR_GOLD_LIGHT,
				"outline": COLOR_INK,
				"outline_sz": 2,
				"pad_x": 8.0,
				"pad_y": 5.0,
			}
		"cream":
			return {
				"bg": COLOR_CREAM,
				"hover": Color("#FEF3C7"),
				"pressed": Color("#FDE68A"),
				"border": COLOR_INK,
				"bw": 2,
				"bottom_w": 4,
				"lip": Color(0, 0, 0, 0),
				"shadow_off": Vector2.ZERO,
				"txt": COLOR_INK,
				"txt_hover": COLOR_INK,
				"txt_pressed": COLOR_INK,
				"outline": Color("#FFFFFF"),
				"outline_sz": 0,
				"pad_x": 8.0,
				"pad_y": 4.0,
			}
		"dark_wood", "dark", "wood", "gray", "slate":
			return {
				"bg": COLOR_GRAY,
				"hover": Color("#4B5563"),
				"pressed": Color("#1F2937"),
				"border": COLOR_INK,
				"bw": 2,
				"bottom_w": 4,
				"lip": Color(0, 0, 0, 0),
				"shadow_off": Vector2.ZERO,
				"txt": Color("#F9FAFB"),
				"txt_hover": Color("#FFFFFF"),
				"txt_pressed": COLOR_GOLD_LIGHT,
				"outline": COLOR_INK,
				"outline_sz": 2,
				"pad_x": 8.0,
				"pad_y": 4.0,
			}
		"nav_active":
			return {
				"bg": COLOR_CRIMSON,
				"hover": Color("#EF4444"),
				"pressed": Color("#B91C1C"),
				"border": COLOR_GOLD,
				"bw": 3,
				"bottom_w": 4,
				"lip": COLOR_CRIMSON_LIP,
				"shadow_off": Vector2(0, 2),
				"txt": Color("#FFFFFF"),
				"txt_hover": Color("#FFFFFF"),
				"txt_pressed": COLOR_GOLD_LIGHT,
				"outline": COLOR_INK,
				"outline_sz": 2,
				"pad_x": 4.0,
				"pad_y": 3.0,
			}
		"nav_inactive":
			return {
				"bg": Color("#222C4A"),
				"hover": Color("#2E3B61"),
				"pressed": Color("#11182E"),
				"border": COLOR_INK,
				"bw": 2,
				"bottom_w": 3,
				"lip": Color(0, 0, 0, 0),
				"shadow_off": Vector2.ZERO,
				"txt": Color("#E2E8F0"),
				"txt_hover": Color("#FFFFFF"),
				"txt_pressed": COLOR_GOLD_LIGHT,
				"outline": COLOR_INK,
				"outline_sz": 2,
				"pad_x": 4.0,
				"pad_y": 3.0,
			}
		_:
			# Primary Kunio Red ("crimson" / "red" / default)
			return {
				"bg": COLOR_CRIMSON,
				"hover": Color("#EF4444"),
				"pressed": Color("#B91C1C"),
				"border": COLOR_INK,
				"bw": 3,
				"bottom_w": 5,
				"lip": COLOR_CRIMSON_LIP,
				"shadow_off": Vector2(0, 2),
				"txt": Color("#FFFFFF"),
				"txt_hover": Color("#FFFFFF"),
				"txt_pressed": COLOR_GOLD_LIGHT,
				"outline": COLOR_INK,
				"outline_sz": 2,
				"pad_x": 8.0,
				"pad_y": 5.0,
			}


static func apply_button(btn: Button, variant: String = "crimson", font_size: int = -1, tint: Color = Color.WHITE) -> void:
	if btn == null:
		return
	var spec: Dictionary = _button_spec_for_variant(variant)
	var bg: Color = _tint_color(spec["bg"] as Color, tint)
	var bg_h: Color = _tint_color(spec["hover"] as Color, tint)
	var bg_p: Color = _tint_color(spec["pressed"] as Color, tint)
	var border_c: Color = spec["border"] as Color
	var bw: int = int(spec["bw"])
	var bottom_w: int = int(spec["bottom_w"])
	var lip: Color = spec["lip"] as Color
	var sh_off: Vector2 = spec["shadow_off"] as Vector2
	var pad_x: float = float(spec["pad_x"])
	var pad_y: float = float(spec["pad_y"])

	var normal_sb := make_arcade_box(bg, border_c, 6, bw, bw, bw, bottom_w, pad_x, pad_y, pad_x, pad_y + 1.0, sh_off, lip)
	var hover_sb := make_arcade_box(bg_h, border_c, 6, bw, bw, bw, bottom_w, pad_x, pad_y, pad_x, pad_y + 1.0, sh_off, lip)
	var pressed_sb := make_arcade_box(bg_p, border_c, 6, bw, bw, bw, bw, pad_x, pad_y + 2.0, pad_x, maxf(pad_y - 1.0, 2.0), Vector2.ZERO, Color(0, 0, 0, 0))
	var disabled_sb := make_arcade_box(COLOR_GRAY, COLOR_INK, 6, 2, 2, 2, 2, pad_x, pad_y, pad_x, pad_y, Vector2.ZERO, Color(0, 0, 0, 0))

	btn.add_theme_stylebox_override("normal", normal_sb)
	btn.add_theme_stylebox_override("hover", hover_sb)
	btn.add_theme_stylebox_override("pressed", pressed_sb)
	btn.add_theme_stylebox_override("disabled", disabled_sb)

	btn.add_theme_color_override("font_color", spec["txt"] as Color)
	btn.add_theme_color_override("font_hover_color", spec["txt_hover"] as Color)
	btn.add_theme_color_override("font_pressed_color", spec["txt_pressed"] as Color)
	btn.add_theme_color_override("font_focus_color", spec["txt"] as Color)
	btn.add_theme_color_override("font_disabled_color", Color("#9CA3AF"))
	btn.add_theme_color_override("font_outline_color", spec["outline"] as Color)
	btn.add_theme_constant_override("outline_size", int(spec["outline_sz"]))

	if font_size > 0:
		btn.add_theme_font_size_override("font_size", font_size)

	attach_press_bounce(btn)


static func attach_press_bounce(btn: BaseButton) -> void:
	if btn == null or btn.has_meta("_bounce_wired"):
		return
	btn.set_meta("_bounce_wired", true)
	btn.button_down.connect(func() -> void:
		if not is_instance_valid(btn) or btn.disabled:
			return
		btn.pivot_offset = btn.size * 0.5
		if DisplayServer.get_name() == "headless":
			return
		var tw: Tween = btn.create_tween()
		tw.tween_property(btn, "scale", Vector2(0.95, 0.95), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)
	btn.button_up.connect(func() -> void:
		if not is_instance_valid(btn):
			return
		btn.pivot_offset = btn.size * 0.5
		if DisplayServer.get_name() == "headless":
			btn.scale = Vector2.ONE
			return
		var tw: Tween = btn.create_tween()
		tw.tween_property(btn, "scale", Vector2.ONE, 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)


static func build_star_row(star_count: int, max_stars: int = 5, icon_px: int = 18, centered: bool = true) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if centered:
		row.alignment = BoxContainer.ALIGNMENT_CENTER
	var tex: Texture2D = load_tex(TEX_ICON_STAR)
	var clamped: int = clampi(star_count, 0, maxi(max_stars, star_count))
	var total: int = maxi(max_stars, clamped)
	for i in range(total):
		var tr := TextureRect.new()
		tr.texture = tex
		tr.custom_minimum_size = Vector2(icon_px, icon_px)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if i >= clamped:
			tr.modulate = Color(0.25, 0.22, 0.20, 0.35)
		row.add_child(tr)
	return row


static func star_bbcode(star_count: int, icon_px: int = 16) -> String:
	var n: int = clampi(star_count, 0, 5)
	if n <= 0:
		return ""
	var unit: String = "[img=%dx%d]%s[/img]" % [icon_px, icon_px, TEX_ICON_STAR]
	var out: String = ""
	for _i in range(n):
		out += unit
	return out


static func bbcode_replace_stars(text: String, icon_px: int = 16) -> String:
	if not text.contains("★"):
		return text
	return text.replace("★", "[img=%dx%d]%s[/img]" % [icon_px, icon_px, TEX_ICON_STAR])


static func strip_star_glyph(text: String) -> String:
	if not text.contains("★"):
		return text
	return text.replace("★", " ดาว")


static func attach_touch_scroll(scroll: ScrollContainer) -> void:
	if scroll == null:
		return
	TouchScrollHelper.attach(scroll)


static func attach_touch_scroll_all(root_node: Node) -> void:
	if root_node == null:
		return
	if root_node is ScrollContainer:
		TouchScrollHelper.attach(root_node as ScrollContainer)
	for ch in root_node.get_children():
		attach_touch_scroll_all(ch)


static func get_enhance_stone_tex(grade: String) -> Texture2D:
	var g: String = grade.strip_edges().to_upper()
	match g:
		"C":
			return load_tex(TEX_STONE_C)
		"B":
			return load_tex(TEX_STONE_B)
		"A":
			return load_tex(TEX_STONE_A)
		"S":
			return load_tex(TEX_STONE_S)
		"LEGEND":
			return load_tex(TEX_STONE_LEGEND)
		"MYTHIC":
			return load_tex(TEX_STONE_MYTHIC)
		_:
			return load_tex(TEX_STONE_C)


static func get_status_icon_tex(element: String) -> Texture2D:
	var el: String = element.strip_edges().to_lower()
	var path: String = ""
	match el:
		"poison":
			path = "res://assets/sprites/status/status_poison.webp"
		"fire", "burn":
			path = "res://assets/sprites/status/status_fire.webp"
		"ice", "chill", "freeze":
			path = "res://assets/sprites/status/status_ice.webp"
		"shock", "stun", "lightning":
			path = "res://assets/sprites/status/status_shock.webp"
		"hex", "curse":
			path = "res://assets/sprites/status/status_hex.webp"
	return load_tex(path)


static func format_cash_compact(amount: int) -> String:
	var abs_v: float = absf(float(amount))
	var sign_s: String = "-" if amount < 0 else ""
	if abs_v >= 1_000_000_000.0:
		var v_b: float = abs_v / 1_000_000_000.0
		return "%s%.2fB" % [sign_s, v_b] if v_b < 10.0 else ("%s%.1fB" % [sign_s, v_b] if v_b < 100.0 else "%s%.0fB" % [sign_s, v_b])
	if abs_v >= 1_000_000.0:
		var v_m: float = abs_v / 1_000_000.0
		return "%s%.2fM" % [sign_s, v_m] if v_m < 10.0 else ("%s%.1fM" % [sign_s, v_m] if v_m < 100.0 else "%s%.0fM" % [sign_s, v_m])
	if abs_v >= 1_000.0:
		var v_k: float = abs_v / 1_000.0
		if v_k < 10.0:
			var s1: String = "%.1f" % v_k
			if s1.ends_with(".0"):
				s1 = s1.substr(0, s1.length() - 2)
			return "%s%sK" % [sign_s, s1]
		return "%s%.0fK" % [sign_s, v_k]
	return "%s%d" % [sign_s, int(abs_v)]

