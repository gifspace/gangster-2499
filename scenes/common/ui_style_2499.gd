class_name UIStyle2499
extends RefCounted

## Central Commercial-Quality UI Art & Styling Helper for 2499 อันธพาลครองเมือง.
## Provides 9-Slice StyleBoxTexture builders, 3D tactile press tweening,
## gold star WebP icon renderers (zero '★' missing glyphs!), and mobile touch scroll setup.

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
const TEX_ICON_SHARD := "res://assets/ui/icon_shard_generic.webp"

const COLOR_CREAM := Color("#faf6ef")
const COLOR_INK := Color("#1c1917")
const COLOR_CRIMSON := Color("#8b1e24")
const COLOR_GOLD := Color("#b45309")
const COLOR_GOLD_LIGHT := Color("#fde047")

static var _tex_cache: Dictionary = {}
static var _stylebox_cache: Dictionary = {}


static func load_tex(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if _tex_cache.has(path):
		return _tex_cache[path] as Texture2D
	var tex: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	_tex_cache[path] = tex
	return tex


static func make_9slice(
	path: String,
	tm_left: float,
	tm_top: float,
	tm_right: float,
	tm_bottom: float,
	cm_left: float = 12.0,
	cm_top: float = 8.0,
	cm_right: float = 12.0,
	cm_bottom: float = 8.0,
	modulate_col: Color = Color.WHITE
) -> StyleBoxTexture:
	var cache_key: String = "%s|%.0f,%.0f,%.0f,%.0f|%.0f,%.0f,%.0f,%.0f|%s" % [
		path, tm_left, tm_top, tm_right, tm_bottom, cm_left, cm_top, cm_right, cm_bottom, modulate_col.to_html()
	]
	if _stylebox_cache.has(cache_key):
		return _stylebox_cache[cache_key] as StyleBoxTexture
	var sb := StyleBoxTexture.new()
	var tex: Texture2D = load_tex(path)
	if tex != null:
		sb.texture = tex
	sb.texture_margin_left = tm_left
	sb.texture_margin_top = tm_top
	sb.texture_margin_right = tm_right
	sb.texture_margin_bottom = tm_bottom
	sb.content_margin_left = cm_left
	sb.content_margin_top = cm_top
	sb.content_margin_right = cm_right
	sb.content_margin_bottom = cm_bottom
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.modulate_color = modulate_col
	_stylebox_cache[cache_key] = sb
	return sb


static func get_panel_stylebox(variant: String = "parchment", modulate_col: Color = Color.WHITE) -> StyleBox:
	match variant:
		"wood":
			return make_9slice(TEX_PANEL_WOOD, 36.0, 36.0, 36.0, 36.0, 14.0, 12.0, 14.0, 12.0, modulate_col)
		"modal":
			return make_9slice(TEX_MODAL_ORNATE, 64.0, 66.0, 64.0, 44.0, 22.0, 38.0, 22.0, 20.0, modulate_col)
		"nav_bar":
			return make_9slice(TEX_NAV_WOOD_BAR, 28.0, 22.0, 28.0, 14.0, 6.0, 6.0, 6.0, 10.0, modulate_col)
		"cash_pill":
			return make_9slice(TEX_HUD_CASH_PILL, 76.0, 18.0, 28.0, 18.0, 46.0, 4.0, 12.0, 4.0, modulate_col)
		"gem_pill":
			return make_9slice(TEX_HUD_GEM_PILL, 76.0, 18.0, 28.0, 18.0, 46.0, 4.0, 12.0, 4.0, modulate_col)
		"hp_bar_bg":
			return make_9slice(TEX_HUD_HP_BAR, 36.0, 14.0, 36.0, 14.0, 6.0, 4.0, 6.0, 4.0, modulate_col)
		_:
			return make_9slice(TEX_PANEL_PARCHMENT, 32.0, 32.0, 32.0, 32.0, 12.0, 10.0, 12.0, 10.0, modulate_col)


static func apply_panel(panel: Control, variant: String = "parchment", modulate_col: Color = Color.WHITE) -> void:
	if panel == null:
		return
	panel.add_theme_stylebox_override("panel", get_panel_stylebox(variant, modulate_col))


static func _button_texture_for_variant(variant: String) -> String:
	match variant:
		"gold":
			return TEX_BTN_GOLD
		"cream":
			return TEX_BTN_CREAM
		"dark_wood", "dark", "wood":
			return TEX_BTN_DARK_WOOD
		_:
			return TEX_BTN_CRIMSON


static func apply_button(btn: Button, variant: String = "crimson", font_size: int = -1, tint: Color = Color.WHITE) -> void:
	if btn == null:
		return
	var tex_path: String = _button_texture_for_variant(variant)
	var normal_sb := make_9slice(tex_path, 34.0, 22.0, 34.0, 24.0, 14.0, 8.0, 14.0, 10.0, tint)
	var hover_sb := make_9slice(tex_path, 34.0, 22.0, 34.0, 24.0, 14.0, 8.0, 14.0, 10.0, tint * Color(1.12, 1.10, 1.06, 1.0))
	var pressed_sb := make_9slice(tex_path, 34.0, 22.0, 34.0, 24.0, 14.0, 10.0, 14.0, 8.0, tint * Color(0.86, 0.84, 0.82, 1.0))
	var disabled_sb := make_9slice(tex_path, 34.0, 22.0, 34.0, 24.0, 14.0, 8.0, 14.0, 10.0, Color(0.55, 0.52, 0.50, 0.82))

	btn.add_theme_stylebox_override("normal", normal_sb)
	btn.add_theme_stylebox_override("hover", hover_sb)
	btn.add_theme_stylebox_override("pressed", pressed_sb)
	btn.add_theme_stylebox_override("disabled", disabled_sb)

	var is_light_btn: bool = (variant == "cream" or variant == "gold")
	var txt_col: Color = Color("#1c1108") if is_light_btn else COLOR_CREAM
	var outline_col: Color = Color(1.0, 0.96, 0.85, 0.55) if is_light_btn else Color(0.08, 0.03, 0.02, 0.72)
	btn.add_theme_color_override("font_color", txt_col)
	btn.add_theme_color_override("font_hover_color", Color("#0f0904") if is_light_btn else Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color("#2a1608") if is_light_btn else COLOR_GOLD_LIGHT)
	btn.add_theme_color_override("font_focus_color", txt_col)
	btn.add_theme_color_override("font_disabled_color", Color("#d6d3d1"))
	btn.add_theme_color_override("font_outline_color", outline_col)
	btn.add_theme_constant_override("outline_size", 2 if not is_light_btn else 1)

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
