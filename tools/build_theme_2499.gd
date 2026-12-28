extends SceneTree

## Generates res://assets/ui/theme_2499.tres — Kunio-kun 1956 Retro Arcade Theme.
## Crisp StyleBoxFlat panels & buttons with bold 3px black outlines, hard arcade drop shadows,
## high-contrast typography (16px body, 18px buttons), and zero obscuring wood textures.


func _init() -> void:
	call_deferred("_build")


func _make_arcade_panel(
	bg: Color,
	border: Color = Color("#111111"),
	radius: int = 6,
	border_w: int = 3,
	pad_x: int = 10,
	pad_y: int = 8,
	shadow_off: Vector2 = Vector2(3, 3),
	shadow_col: Color = Color("#111111")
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
	box.shadow_size = 0
	box.shadow_offset = shadow_off
	box.shadow_color = shadow_col
	return box


func _make_arcade_btn(
	bg: Color,
	border: Color,
	border_w: int,
	bottom_w: int,
	shadow_col: Color,
	shadow_off: Vector2 = Vector2(0, 2),
	radius: int = 6,
	pad_x: int = 8,
	pad_top: int = 5,
	pad_bottom: int = 6
) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_corner_radius_all(radius)
	box.border_width_left = border_w
	box.border_width_top = border_w
	box.border_width_right = border_w
	box.border_width_bottom = bottom_w
	box.content_margin_left = pad_x
	box.content_margin_right = pad_x
	box.content_margin_top = pad_top
	box.content_margin_bottom = pad_bottom
	box.shadow_size = 0
	box.shadow_offset = shadow_off
	box.shadow_color = shadow_col
	return box


func _make_flat(
	bg: Color,
	border: Color,
	radius: int,
	border_w: int,
	pad_x: int = 8,
	pad_y: int = 6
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
	theme.default_font_size = 16

	var ink := Color("#111111")
	var cream := Color("#FFFDF5")
	var navy := Color("#161D36")
	var kunio_red := Color("#D92D20")
	var kunio_red_hover := Color("#EF4444")
	var kunio_red_pressed := Color("#B91C1C")
	var kunio_red_lip := Color("#881313")
	var gold := Color("#F59E0B")
	var gold_light := Color("#FDE047")
	var gray_dark := Color("#374151")
	var bar_bg := Color("#1F2937")

	# PanelContainer (Bright Clean Cream Card) & Panel (Deep Arcade Navy Card)
	theme.set_stylebox("panel", "PanelContainer", _make_arcade_panel(
		cream, ink, 6, 3, 10, 8, Vector2(3, 3), ink
	))
	theme.set_stylebox("panel", "Panel", _make_arcade_panel(
		navy, ink, 6, 3, 8, 6, Vector2(3, 3), ink
	))

	# Button -> Kunio Red Arcade Button (#D92D20, 3px black border, 5px bottom bevel, crisp white text + 2px black outline)
	theme.set_stylebox("normal", "Button", _make_arcade_btn(
		kunio_red, ink, 3, 5, kunio_red_lip, Vector2(0, 2), 6, 8, 5, 6
	))
	theme.set_stylebox("hover", "Button", _make_arcade_btn(
		kunio_red_hover, ink, 3, 5, kunio_red_lip, Vector2(0, 2), 6, 8, 5, 6
	))
	theme.set_stylebox("pressed", "Button", _make_arcade_btn(
		kunio_red_pressed, ink, 3, 3, kunio_red_lip, Vector2.ZERO, 6, 8, 7, 4
	))
	theme.set_stylebox("disabled", "Button", _make_arcade_btn(
		gray_dark, ink, 2, 2, Color(0, 0, 0, 0), Vector2.ZERO, 6, 8, 5, 6
	))
	var btn_focus := StyleBoxFlat.new()
	btn_focus.draw_center = false
	btn_focus.border_color = gold_light
	btn_focus.set_border_width_all(2)
	btn_focus.set_corner_radius_all(6)
	theme.set_stylebox("focus", "Button", btn_focus)

	theme.set_font_size("font_size", "Button", 18)
	theme.set_color("font_color", "Button", Color("#FFFFFF"))
	theme.set_color("font_hover_color", "Button", Color("#FFFFFF"))
	theme.set_color("font_pressed_color", "Button", gold_light)
	theme.set_color("font_focus_color", "Button", Color("#FFFFFF"))
	theme.set_color("font_disabled_color", "Button", Color("#9CA3AF"))
	theme.set_color("font_outline_color", "Button", ink)
	theme.set_constant("outline_size", "Button", 2)

	# Label & RichTextLabel
	theme.set_font_size("font_size", "Label", 16)
	theme.set_color("font_color", "Label", ink)
	theme.set_font_size("normal_font_size", "RichTextLabel", 16)
	theme.set_color("default_color", "RichTextLabel", ink)

	# ProgressBar -> Crisp Arcade Bar (#1F2937 bg + 2px #111111 border)
	theme.set_stylebox("background", "ProgressBar", _make_flat(bar_bg, ink, 4, 2, 0, 0))
	theme.set_stylebox("fill", "ProgressBar", _make_flat(gold, Color.TRANSPARENT, 2, 0, 0, 0))

	# LineEdit -> Clean Cream Input Box with 2px black border
	theme.set_font_size("font_size", "LineEdit", 16)
	theme.set_stylebox("normal", "LineEdit", _make_flat(cream, ink, 6, 2, 10, 6))
	theme.set_stylebox("focus", "LineEdit", _make_flat(Color("#FFFFFF"), Color("#2563EB"), 6, 3, 10, 6))
	theme.set_color("font_color", "LineEdit", ink)
	theme.set_color("font_placeholder_color", "LineEdit", Color("#6B7280"))
	theme.set_color("caret_color", "LineEdit", kunio_red)

	# OptionButton & PopupMenu -> Clean Cream Dropdown with crisp black border
	theme.set_font_size("font_size", "OptionButton", 15)
	theme.set_stylebox("normal", "OptionButton", _make_arcade_btn(
		cream, ink, 2, 4, Color(0, 0, 0, 0), Vector2.ZERO, 6, 8, 4, 5
	))
	theme.set_stylebox("hover", "OptionButton", _make_arcade_btn(
		Color("#FEF3C7"), ink, 2, 4, Color(0, 0, 0, 0), Vector2.ZERO, 6, 8, 4, 5
	))
	theme.set_stylebox("pressed", "OptionButton", _make_arcade_btn(
		gold, ink, 2, 2, Color(0, 0, 0, 0), Vector2.ZERO, 6, 8, 5, 4
	))
	theme.set_color("font_color", "OptionButton", ink)
	theme.set_color("font_hover_color", "OptionButton", ink)
	theme.set_color("font_pressed_color", "OptionButton", ink)
	theme.set_constant("outline_size", "OptionButton", 0)

	theme.set_font_size("font_size", "PopupMenu", 15)
	theme.set_stylebox("panel", "PopupMenu", _make_arcade_panel(
		cream, ink, 6, 3, 8, 6, Vector2(3, 3), ink
	))
	theme.set_stylebox("hover", "PopupMenu", _make_flat(kunio_red, ink, 4, 2, 8, 6))
	theme.set_color("font_color", "PopupMenu", ink)
	theme.set_color("font_hover_color", "PopupMenu", Color("#FFFFFF"))

	# VScrollBar -> Slim crisp arcade scrollbar
	theme.set_stylebox("scroll", "VScrollBar", _make_flat(Color(0.09, 0.11, 0.21, 0.16), Color.TRANSPARENT, 4, 0, 2, 2))
	theme.set_stylebox("grabber", "VScrollBar", _make_flat(gold, ink, 4, 1, 2, 2))
	theme.set_stylebox("grabber_highlight", "VScrollBar", _make_flat(kunio_red, ink, 4, 1, 2, 2))
	theme.set_stylebox("grabber_pressed", "VScrollBar", _make_flat(kunio_red_lip, gold_light, 4, 1, 2, 2))

	var err: int = ResourceSaver.save(theme, "res://assets/ui/theme_2499.tres")
	print("Saved Kunio 1956 Retro Arcade theme_2499.tres err=%d" % err)
	quit(0 if err == OK else 1)
