extends SceneTree

## Generates res://assets/ui/theme_2499.tres — Commercial Retro Thai 2499 Theme.
## Uses 9-Slice StyleBoxTexture (parchment gold, carved teakwood, glossy 3D crimson buttons),
## mobile-readable typography (16px body, 18px buttons, 22-26px headers), and crisp outlines.

func _init() -> void:
	call_deferred("_build")


func _make_9slice(
	tex_path: String,
	tm_l: float, tm_t: float, tm_r: float, tm_b: float,
	cm_l: float, cm_t: float, cm_r: float, cm_b: float,
	mod_col: Color = Color.WHITE
) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	if ResourceLoader.exists(tex_path):
		sb.texture = load(tex_path) as Texture2D
	sb.texture_margin_left = tm_l
	sb.texture_margin_top = tm_t
	sb.texture_margin_right = tm_r
	sb.texture_margin_bottom = tm_b
	sb.content_margin_left = cm_l
	sb.content_margin_top = cm_t
	sb.content_margin_right = cm_r
	sb.content_margin_bottom = cm_b
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.modulate_color = mod_col
	return sb


func _make_flat(
	bg: Color,
	border: Color,
	radius: int,
	border_w: int,
	pad_x: int = 10,
	pad_y: int = 8
) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_corner_radius_all(radius)
	box.set_border_width_all(border_w)
	box.content_margin_left = pad_x
	box.content_margin_right = pad_x
	box.content_margin_top = pad_y
	box.content_margin_bottom = pad_y
	return box


func _build() -> void:
	var theme := Theme.new()
	var font_res: Font = load("res://assets/fonts/Sarabun-Regular.ttf") as Font
	if font_res != null:
		theme.default_font = font_res
	# Commercial mobile readable baseline: 16px body, 18px primary buttons
	theme.default_font_size = 16

	var crimson := Color("#8b1e24")
	var gold := Color("#b45309")
	var gold_bright := Color("#f59e0b")
	var gold_light := Color("#fde047")
	var cream := Color("#faf6ef")
	var ink := Color("#1c1917")

	# PanelContainer & Panel -> 9-Slice Parchment Gold & Carved Teakwood
	theme.set_stylebox("panel", "PanelContainer", _make_9slice(
		"res://assets/ui/panel_parchment_gold.webp",
		32.0, 32.0, 32.0, 32.0,
		10.0, 10.0, 10.0, 10.0
	))
	theme.set_stylebox("panel", "Panel", _make_9slice(
		"res://assets/ui/panel_wood_frame.webp",
		36.0, 36.0, 36.0, 36.0,
		8.0, 8.0, 8.0, 8.0
	))

	# Button -> Glossy 3D 9-Slice Crimson Button with antique gold trim
	theme.set_stylebox("normal", "Button", _make_9slice(
		"res://assets/ui/btn_crimson.webp",
		34.0, 22.0, 34.0, 24.0,
		14.0, 8.0, 14.0, 10.0, Color.WHITE
	))
	theme.set_stylebox("hover", "Button", _make_9slice(
		"res://assets/ui/btn_crimson.webp",
		34.0, 22.0, 34.0, 24.0,
		14.0, 8.0, 14.0, 10.0, Color(1.12, 1.08, 1.05, 1.0)
	))
	theme.set_stylebox("pressed", "Button", _make_9slice(
		"res://assets/ui/btn_crimson.webp",
		34.0, 22.0, 34.0, 24.0,
		14.0, 10.0, 14.0, 8.0, Color(0.86, 0.84, 0.82, 1.0)
	))
	theme.set_stylebox("disabled", "Button", _make_9slice(
		"res://assets/ui/btn_dark_wood.webp",
		34.0, 22.0, 34.0, 24.0,
		14.0, 8.0, 14.0, 10.0, Color(0.55, 0.52, 0.50, 0.80)
	))
	var btn_focus := StyleBoxFlat.new()
	btn_focus.draw_center = false
	btn_focus.border_color = gold_light
	btn_focus.set_border_width_all(2)
	btn_focus.set_corner_radius_all(12)
	theme.set_stylebox("focus", "Button", btn_focus)

	theme.set_font_size("font_size", "Button", 18)
	theme.set_color("font_color", "Button", cream)
	theme.set_color("font_hover_color", "Button", Color("#ffffff"))
	theme.set_color("font_pressed_color", "Button", gold_light)
	theme.set_color("font_focus_color", "Button", cream)
	theme.set_color("font_disabled_color", "Button", Color("#d6d3d1"))
	theme.set_color("font_outline_color", "Button", Color(0.08, 0.03, 0.02, 0.72))
	theme.set_constant("outline_size", "Button", 2)

	# Label & RichTextLabel
	theme.set_font_size("font_size", "Label", 16)
	theme.set_color("font_color", "Label", ink)
	theme.set_font_size("normal_font_size", "RichTextLabel", 16)
	theme.set_color("default_color", "RichTextLabel", ink)

	# ProgressBar -> Ornate antique gold bar frame
	theme.set_stylebox("background", "ProgressBar", _make_9slice(
		"res://assets/ui/hud_hp_bar.webp",
		36.0, 14.0, 36.0, 14.0,
		8.0, 5.0, 8.0, 5.0
	))
	theme.set_stylebox("fill", "ProgressBar", _make_flat(gold_bright, gold_light, 5, 1, 0, 0))

	# LineEdit
	theme.set_font_size("font_size", "LineEdit", 16)
	theme.set_stylebox("normal", "LineEdit", _make_9slice(
		"res://assets/ui/btn_cream.webp",
		28.0, 18.0, 28.0, 18.0,
		12.0, 8.0, 12.0, 8.0
	))
	theme.set_stylebox("focus", "LineEdit", _make_9slice(
		"res://assets/ui/btn_cream.webp",
		28.0, 18.0, 28.0, 18.0,
		12.0, 8.0, 12.0, 8.0, Color(1.06, 1.03, 0.96, 1.0)
	))
	theme.set_color("font_color", "LineEdit", ink)
	theme.set_color("font_placeholder_color", "LineEdit", Color("#78716c"))
	theme.set_color("caret_color", "LineEdit", crimson)

	# OptionButton & PopupMenu
	theme.set_font_size("font_size", "OptionButton", 16)
	theme.set_stylebox("normal", "OptionButton", _make_9slice(
		"res://assets/ui/btn_cream.webp",
		28.0, 18.0, 28.0, 18.0,
		12.0, 8.0, 12.0, 8.0
	))
	theme.set_stylebox("hover", "OptionButton", _make_9slice(
		"res://assets/ui/btn_cream.webp",
		28.0, 18.0, 28.0, 18.0,
		12.0, 8.0, 12.0, 8.0, Color(1.06, 1.04, 0.98, 1.0)
	))
	theme.set_stylebox("pressed", "OptionButton", _make_9slice(
		"res://assets/ui/btn_gold.webp",
		28.0, 18.0, 28.0, 18.0,
		12.0, 8.0, 12.0, 8.0
	))
	theme.set_color("font_color", "OptionButton", ink)
	theme.set_color("font_hover_color", "OptionButton", ink)
	theme.set_color("font_pressed_color", "OptionButton", ink)

	theme.set_font_size("font_size", "PopupMenu", 16)
	theme.set_stylebox("panel", "PopupMenu", _make_9slice(
		"res://assets/ui/panel_parchment_gold.webp",
		28.0, 28.0, 28.0, 28.0,
		10.0, 8.0, 10.0, 8.0
	))
	theme.set_stylebox("hover", "PopupMenu", _make_flat(crimson, gold_bright, 6, 1, 8, 6))
	theme.set_color("font_color", "PopupMenu", ink)
	theme.set_color("font_hover_color", "PopupMenu", cream)

	# VScrollBar (slim unobtrusive antique gold scrollbar)
	theme.set_stylebox("scroll", "VScrollBar", _make_flat(Color(0.2, 0.14, 0.1, 0.12), Color.TRANSPARENT, 4, 0, 2, 2))
	theme.set_stylebox("grabber", "VScrollBar", _make_flat(gold, gold_bright, 4, 1, 2, 2))
	theme.set_stylebox("grabber_highlight", "VScrollBar", _make_flat(crimson, gold_bright, 4, 1, 2, 2))
	theme.set_stylebox("grabber_pressed", "VScrollBar", _make_flat(Color("#6b1419"), gold_light, 4, 1, 2, 2))

	var err: int = ResourceSaver.save(theme, "res://assets/ui/theme_2499.tres")
	print("Saved commercial 9-slice theme_2499.tres err=%d" % err)
	quit(0 if err == OK else 1)
