extends Control

## Codex Panel (สมุดสะสม 2499) — Patch B
## Tracks unlocked items, body parts, and occupations for permanent account-wide stat bonuses.

signal close_requested()

const COLOR_CRIMSON := Color("#8b1e24")
const COLOR_GOLD := Color("#b45309")
const COLOR_CREAM := Color("#faf6ef")
const COLOR_CREAM_CARD := Color("#f3ead8")
const COLOR_DARK := Color("#1f2937")
const COLOR_MUTED := Color("#6b7280")
const COLOR_OK := Color("#15803d")

@onready var modal_card: PanelContainer = %ModalCard
@onready var title_label: Label = %TitleLabel
@onready var bonus_label: Label = %BonusLabel
@onready var items_list_label: Label = %ItemsListLabel
@onready var parts_list_label: Label = %PartsListLabel
@onready var occs_list_label: Label = %OccsListLabel
@onready var btn_close: Button = %BtnClose


func _ready() -> void:
	modal_card.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM, COLOR_GOLD, 12, 3))
	title_label.add_theme_color_override("font_color", COLOR_CRIMSON)
	bonus_label.add_theme_color_override("font_color", COLOR_OK)
	items_list_label.add_theme_color_override("font_color", COLOR_DARK)
	parts_list_label.add_theme_color_override("font_color", COLOR_DARK)
	occs_list_label.add_theme_color_override("font_color", COLOR_DARK)
	btn_close.add_theme_stylebox_override("normal", _make_box(COLOR_CRIMSON, COLOR_GOLD, 6, 1))
	btn_close.add_theme_color_override("font_color", COLOR_CREAM)
	btn_close.pressed.connect(_on_close_pressed)
	EventBus.codex_updated.connect(_on_codex_updated)
	refresh()


func open_panel() -> void:
	visible = true
	refresh()


func refresh() -> void:
	var summary: Dictionary = SaveManager.get_codex_summary()
	var items_arr: Array = summary.get("items", [])
	var parts_arr: Array = summary.get("body_parts", [])
	var occs_arr: Array = summary.get("occupations", [])
	var bonus: Dictionary = summary.get("permanent_bonus", {})

	bonus_label.text = "โบนัสถาวรทั้งไอดี (ทำงานแม้ไม่ได้สวมใส่):\nPWR +%.1f | DEX +%.1f | CHA +%.1f | AGI +%.1f | AURA +%.1f | LCK +%.1f" % [
		float(bonus.get("PWR", 0.0)),
		float(bonus.get("DEX", 0.0)),
		float(bonus.get("CHA", 0.0)),
		float(bonus.get("AGI", 0.0)),
		float(bonus.get("AURA", 0.0)),
		float(bonus.get("LCK", 0.0)),
	]
	items_list_label.text = "🎒 ไอเทมสวมใส่: %d / %d ชิ้น\n(+1.0 PWR, +0.5 DEX ต่อชิ้น)" % [items_arr.size(), int(summary.get("items_total", 69))]
	parts_list_label.text = "🧍 อวัยวะ/รอยสัก: %d / %d ชิ้น\n(+1.0 CHA, +0.5 AGI ต่อชิ้น)" % [parts_arr.size(), int(summary.get("body_parts_total", 66))]
	occs_list_label.text = "💼 อาชีพหลัก & อาชีพลับ: %d / %d อาชีพ\n(+2.0 AURA, +1.0 LCK ต่ออาชีพ)" % [occs_arr.size(), int(summary.get("occupations_total", 14))]


func _on_codex_updated(_count: int) -> void:
	if visible:
		refresh()


func _on_close_pressed() -> void:
	visible = false
	close_requested.emit()


func _make_box(bg: Color, border: Color, radius: int, border_w: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_corner_radius_all(radius)
	box.set_border_width_all(border_w)
	return box
