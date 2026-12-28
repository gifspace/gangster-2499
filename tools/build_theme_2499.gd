extends SceneTree

## Generates res://assets/ui/theme_2499.tres — Central Retro Thai 2499 Movie Poster Theme.
## Deep Crimson (#8b1e24), Antique Gold (#d97706 / #f59e0b), Warm Cream (#faf6ef / #f3ead8),
## Ink Charcoal borders (#1c1917), soft drop shadows, and 3D tactile button bevels.

func _init() -> void:
	call_deferred("_build")


func _make_box(
	bg: Color,
	border: Color,
	radius: int,
	border_w: int,
	bottom_extra: int = 0,
	shadow_sz: int = 0,
	shadow_off: Vector2 = Vector2.ZERO,
	pad_x: int = 10,
	pad_y: int = 8
) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_corner_radius_all(radius)
	box.border_width_left = border_w
	box.border_width_top = border_w
	box.border_width_right = border_w
	box.border_width_bottom = border_w + bottom_extra
	box.content_margin_left = pad_x
	box.content_margin_right = pad_x
	box.content_margin_top = pad_y
	box.content_margin_bottom = pad_y
	if shadow_sz > 0:
		box.shadow_color = Color(0.12, 0.05, 0.03, 0.28)
		box.shadow_size = shadow_sz
		box.shadow_offset = shadow_off
	return box


func _build() -> void:
	var theme := Theme.new()
	var font_res: Font = load("res://assets/fonts/Sarabun-Regular.ttf") as Font
	if font_res != null:
		theme.default_font = font_res
	theme.default_font_size = 14

	var crimson := Color("#8b1e24")
	var crimson_hover := Color("#a4262d")
	var crimson_press := Color("#6b1419")
	var gold := Color("#b45309")
	var gold_bright := Color("#f59e0b")
	var gold_light := Color("#fde047")
	var cream := Color("#faf6ef")
	var cream_card := Color("#f5ecdc")
	var ink := Color("#1c1917")
	var muted := Color("#78716c")

	# PanelContainer & Panel
	theme.set_stylebox("panel", "PanelContainer", _make_box(cream_card, gold, 12, 2, 1, 4, Vector2(0, 3), 0, 0))
	theme.set_stylebox("panel", "Panel", _make_box(Color("#ede1c9"), crimson, 10, 2, 0, 3, Vector2(0, 2), 0, 0))

	# Button (3D tactile bevel + shadow)
	theme.set_stylebox("normal", "Button", _make_box(crimson, gold_bright, 10, 2, 2, 3, Vector2(0, 2), 12, 8))
	theme.set_stylebox("hover", "Button", _make_box(crimson_hover, gold_light, 10, 2, 2, 4, Vector2(0, 2), 12, 8))
	var btn_pressed := _make_box(crimson_press, gold_bright, 10, 2, 0, 1, Vector2(0, 1), 12, 8)
	btn_pressed.content_margin_top = 10
	btn_pressed.content_margin_bottom = 6
	theme.set_stylebox("pressed", "Button", btn_pressed)
	theme.set_stylebox("disabled", "Button", _make_box(muted, Color("#57534e"), 10, 1, 0, 0, Vector2.ZERO, 12, 8))
	var btn_focus := StyleBoxFlat.new()
	btn_focus.draw_center = false
	btn_focus.border_color = gold_light
	btn_focus.set_border_width_all(2)
	btn_focus.set_corner_radius_all(10)
	theme.set_stylebox("focus", "Button", btn_focus)

	theme.set_color("font_color", "Button", cream)
	theme.set_color("font_hover_color", "Button", Color("#ffffff"))
	theme.set_color("font_pressed_color", "Button", gold_light)
	theme.set_color("font_focus_color", "Button", cream)
	theme.set_color("font_disabled_color", "Button", Color("#e7e5e4"))
	theme.set_color("font_outline_color", "Button", Color(0.1, 0.04, 0.04, 0.45))
	theme.set_constant("outline_size", "Button", 1)

	# Label
	theme.set_color("font_color", "Label", ink)

	# ProgressBar
	theme.set_stylebox("background", "ProgressBar", _make_box(Color("#231712"), gold, 6, 1, 0, 0, Vector2.ZERO, 0, 0))
	theme.set_stylebox("fill", "ProgressBar", _make_box(gold_bright, gold_light, 5, 1, 0, 0, Vector2.ZERO, 0, 0))

	# LineEdit
	theme.set_stylebox("normal", "LineEdit", _make_box(Color("#fffdf8"), gold, 8, 2, 0, 0, Vector2.ZERO, 10, 6))
	theme.set_stylebox("focus", "LineEdit", _make_box(Color("#ffffff"), crimson, 8, 2, 0, 2, Vector2(0, 1), 10, 6))
	theme.set_color("font_color", "LineEdit", ink)
	theme.set_color("font_placeholder_color", "LineEdit", Color("#78716c"))
	theme.set_color("caret_color", "LineEdit", crimson)

	# OptionButton & PopupMenu
	theme.set_stylebox("normal", "OptionButton", _make_box(Color("#fffdf8"), gold, 8, 2, 1, 2, Vector2(0, 1), 10, 6))
	theme.set_stylebox("hover", "OptionButton", _make_box(Color("#fef3c7"), gold_bright, 8, 2, 1, 2, Vector2(0, 1), 10, 6))
	theme.set_stylebox("pressed", "OptionButton", _make_box(Color("#fde68a"), crimson, 8, 2, 0, 0, Vector2.ZERO, 10, 6))
	theme.set_color("font_color", "OptionButton", ink)
	theme.set_color("font_hover_color", "OptionButton", ink)
	theme.set_color("font_pressed_color", "OptionButton", crimson)

	theme.set_stylebox("panel", "PopupMenu", _make_box(cream, gold_bright, 10, 2, 0, 6, Vector2(0, 4), 6, 6))
	theme.set_stylebox("hover", "PopupMenu", _make_box(crimson, gold_bright, 6, 1, 0, 0, Vector2.ZERO, 8, 4))
	theme.set_color("font_color", "PopupMenu", ink)
	theme.set_color("font_hover_color", "PopupMenu", cream)

	# VScrollBar
	theme.set_stylebox("scroll", "VScrollBar", _make_box(Color(0.2, 0.14, 0.1, 0.14), Color.TRANSPARENT, 4, 0, 0, 0, Vector2.ZERO, 2, 2))
	theme.set_stylebox("grabber", "VScrollBar", _make_box(gold, gold_bright, 4, 1, 0, 0, Vector2.ZERO, 2, 2))
	theme.set_stylebox("grabber_highlight", "VScrollBar", _make_box(crimson, gold_bright, 4, 1, 0, 0, Vector2.ZERO, 2, 2))
	theme.set_stylebox("grabber_pressed", "VScrollBar", _make_box(crimson_press, gold_light, 4, 1, 0, 0, Vector2.ZERO, 2, 2))

	var err: int = ResourceSaver.save(theme, "res://assets/ui/theme_2499.tres")
	print("Saved theme_2499.tres err=%d" % err)
	quit(0 if err == OK else 1)
