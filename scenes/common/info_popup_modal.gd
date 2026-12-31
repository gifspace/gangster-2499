extends ColorRect

## Reusable Contextual [?] Help Popup Modal (Retro 2499 theme).
## Displays crisp, scannable Thai bullet points with icons for key game panels.

const COLOR_CRIMSON := Color("#8b1e24")
const COLOR_GOLD := Color("#b45309")
const COLOR_GOLD_BRIGHT := Color("#f59e0b")
const COLOR_CREAM := Color("#faf6ef")
const COLOR_CREAM_CARD := Color("#f3ead8")
const COLOR_DARK := Color("#1f2937")

const INFO_POPUP_SCENE_PATH := "res://scenes/common/info_popup_modal.tscn"

const HELP_TOPICS: Dictionary = {
	"patrol": {
		"title": "คู่มือ: เดินซอย 2499",
		"subtitle": "2 เลนส์ลุยซอย — ล้วงกระเป๋า + ออโต้ตี 10 เวฟ",
		"bullets": [
			{"icon": "res://assets/parts/hand_icon.webp", "text": "เลนหลัง (ฟุตบาท): มีขาโจ๋เดินผ่าน กด [ล้วง/ขโมย!] แบบกะจังหวะมือ การันตี Shard 1–3 ชิ้นตาม Stage (โซนทอง x2!) + ลุ้นไอเทมเต็ม 2.5%–5.0%"},
			{"icon": "res://assets/parts/arm_icon.webp", "text": "เลนหน้า (ถนนหลัก): ตัวละครจะออโต้ลุยเวฟ 1–8, ดวลคู่ปรับเวฟ 9 และปราบบอสเวฟ 10 เพื่อขึ้น Stage ใหม่"},
			{"icon": "res://assets/ui/move_rapid_fist.webp", "text": "ท่าไม้ตาย & เกจ AURA: กดปล่อยท่าไม้ตายหรืออัปเลเวลท่าไม้ตายเพื่อเคลียร์ฝูงศัตรูไวขึ้น"},
			{"icon": "res://assets/ui/icon_cash.webp", "text": "Flash Hot-Time: เหตุการณ์พิเศษ 15 นาที (ไฟดับ / สายตรวจพัก / รถคว่ำ) ช่วยบัฟล้วงและคูณเงิน"},
		],
	},
	"stats": {
		"title": "คู่มือ: ตัวละคร & ค่าพลัง 6 อย่าง",
		"subtitle": "สเตตัสเลขจำนวนเต็ม (+1 ตรงไปตรงมา) + ฝึกสเตตัสอัตโนมัติ",
		"bullets": [
			{"icon": "res://assets/parts/arm_icon.webp", "text": "PWR (แขน): +8 ATK, +18 HP, +0.5% ดาเมจสกิล | AGI (ขา): +0.04 ตีไว (ตัน 3.5/วิ), +0.7% หลบหลีก (ตัน 50%) & ลด CD ล้วง"},
			{"icon": "res://assets/parts/hand_icon.webp", "text": "DEX (มือ): +1% แม่นยำ, +3 Min DMG, +0.5% เจาะเกราะ และขยายโซนเขียว/ทองตอนล้วงกระเป๋า"},
			{"icon": "res://assets/parts/face_icon.webp", "text": "DEF (หน้า): +4 DEF, +28 HP, ลดดาเมจ (สูงสุด 65%) + สะท้อนดาเมจ | LCK (ผม): +0.7% คริ, +1.5% คริแรง, +3% Cash ดรอป & ดวงดรอปหิน/เศษ"},
			{"icon": "res://assets/parts/tattoo_icon.webp", "text": "AURA (รอยสัก — ปลดขั้น 2): +2.5% ดาเมจสกิล, -0.5% CD สกิล (ตัน -45%), ชาร์จเกจ AURA ไว และบัฟดาเมจลูกน้อง & มือปืนรับจ้าง!"},
		],
	},
	"equipment": {
		"title": "คู่มือ: กระเป๋าอุปกรณ์ ตีบวก & ผสมดาว",
		"subtitle": "ใส่พร้อมกันได้สูงสุด 3 ช่องจาก 4 หมวด • ผสมดาว 1–5 ดาว & ตีบวก +1..+10",
		"bullets": [
			{"icon": "res://assets/items/weapon/wp_iron_pipe.webp", "text": "4 หมวดอุปกรณ์: อาวุธ (PWR/DEX), พระเครื่อง (AURA/LCK), แต่งกาย (AGI/DEF), ของขิง (DEF/AURA)"},
			{"icon": "res://assets/items/amulet/am_silver_naga_2499.webp", "text": "หิ้งพระ 2499: พระเครื่องระดับ S+ มีพุทธคุณพิเศษ (เหนียว! กันดาเมจ / แคล้วคลาด! รอดตาย) + สะสมครบชุดได้บัฟถาวร +1%/องค์"},
			{"icon": "res://assets/ui/icon_shard_generic.webp", "text": "เศษเฉพาะชิ้น (Item-Specific Shards): ล้วงกระเป๋าในซอยเพื่อสะสมเศษของอาวุธแต่ละชิ้น (C=10, B=15, A=20, S=30, L=50, M=100) แล้วกดหลอมเป็นชิ้นเต็ม 1 ดาวได้ทันที!"},
			{"icon": "res://assets/ui/icon_star.webp", "text": "ผสมดาว 1→5 ดาว: ใช้ไอเทมชื่อเดียวกันและดาวเท่ากัน 2 ชิ้นเพื่อเลื่อนดาวพร้อมปลดออร่าพิเศษ (คงระดับตีบวกสูงสุดไว้!)"},
		],
	},
	"activities": {
		"title": "คู่มือ: กิจกรรม & อาชีพซอย",
		"subtitle": "รับซองฟรี เช็กชื่อ และปั้นอาชีพสายลับ 2499",
		"bullets": [
			{"icon": "res://assets/ui/icon_gem.webp", "text": "ซองขาวฟรีทุก 4 ชม. & เช็กชื่อหน้าซอย: กดรับ Cash + Gems ฟรี และสะสมเควสต์ประจำวัน"},
			{"icon": "res://assets/ui/icon_cash.webp", "text": "10 กิจกรรมคูลดาวน์ (Wave 1–3): กดทำกิจกรรมเพื่อรับ Cash, EXP และค่า Stat Mastery EXP"},
			{"icon": "res://assets/parts/face_icon.webp", "text": "สุ่มอาชีพ & เซียมซีลับ: อาชีพประจำตัวพัฒนาตามขั้น Tier และมีอาชีพลับประจำเพศให้ปลดล็อก!"},
		],
	},
	"brawl": {
		"title": "คู่มือ: ยกพวกตี 5v5 & ชิงหัวโจก",
		"subtitle": "Auto-Battle 10–15 วิ + ซูมขิงอาวุธแรร์ S+",
		"bullets": [
			{"icon": "res://assets/parts/arm_icon.webp", "text": "ยกพวกตี 5v5: ใช้แต้มตีจัดทีมปะทะซอยคู่แข่ง คำนวณจาก PWR, AURA, สกิล, คอมโบ และอุปกรณ์"},
			{"icon": "res://assets/items/weapon/wp_gold_guitar.webp", "text": "ช็อตซูมขิง 1 วินาที: เมื่อมีไอเทมระดับ S / LEGEND / MYTHIC จะซูมโชว์กลางจอพร้อมคำคม 2499"},
			{"icon": "res://assets/ui/icon_cash.webp", "text": "รีแอ็กชัน & บิดดิ้ง: กด [ขอซื้อตัวเลย!] เพื่อเปิดประมูลดึงตัวเก่งเข้าซอย หรือท้าชิงหัวโจกซอย"},
		],
	},
}

@onready var modal_panel: PanelContainer = %ModalPanel
@onready var title_label: Label = %TitleLabel
@onready var subtitle_label: Label = %SubtitleLabel
@onready var bullets_box: VBoxContainer = %BulletsBox
@onready var btn_close: Button = %BtnClose

var _btn_reset_game: Button = null
var _reset_confirm_armed: bool = false


func _ready() -> void:
	_apply_theme()
	_ensure_reset_button()
	btn_close.pressed.connect(_on_close_pressed)


func _ensure_reset_button() -> void:
	if _btn_reset_game != null and is_instance_valid(_btn_reset_game):
		return
	var parent_vb: Node = btn_close.get_parent() if btn_close != null else null
	if parent_vb == null:
		return
	_btn_reset_game = Button.new()
	_btn_reset_game.name = "BtnHelpResetGame"
	_btn_reset_game.custom_minimum_size = Vector2(0, 42)
	_btn_reset_game.text = "เริ่มเกมใหม่ (Reset)"
	UIStyle2499.apply_button(_btn_reset_game, "dark_wood", 14)
	_btn_reset_game.pressed.connect(_on_reset_game_pressed)
	parent_vb.add_child(_btn_reset_game)
	parent_vb.move_child(_btn_reset_game, btn_close.get_index())


func _reset_confirm_state() -> void:
	_reset_confirm_armed = false
	if _btn_reset_game != null and is_instance_valid(_btn_reset_game):
		_btn_reset_game.text = "เริ่มเกมใหม่ (Reset)"
		UIStyle2499.apply_button(_btn_reset_game, "dark_wood", 14)


func _on_reset_game_pressed() -> void:
	if not _reset_confirm_armed:
		_reset_confirm_armed = true
		if _btn_reset_game != null and is_instance_valid(_btn_reset_game):
			_btn_reset_game.text = "ยืนยันลบเซฟ & เริ่มใหม่? (แตะอีกครั้ง)"
			UIStyle2499.apply_button(_btn_reset_game, "crimson", 14)
		return
	_reset_confirm_state()
	visible = false
	EventBus.reset_save_requested.emit()


func _apply_theme() -> void:
	UIStyle2499.apply_panel(modal_panel, "modal")
	title_label.add_theme_color_override("font_color", COLOR_CRIMSON)
	title_label.add_theme_font_size_override("font_size", 22)
	subtitle_label.add_theme_color_override("font_color", COLOR_GOLD)
	subtitle_label.add_theme_font_size_override("font_size", 15)
	UIStyle2499.apply_button(btn_close, "crimson", 18)


func open_topic(topic_id: String) -> void:
	_ensure_reset_button()
	_reset_confirm_state()
	var data: Dictionary = HELP_TOPICS.get(topic_id, HELP_TOPICS["patrol"]) as Dictionary
	title_label.text = str(data.get("title", "คู่มือการเล่น 2499"))
	subtitle_label.text = str(data.get("subtitle", ""))

	for ch in bullets_box.get_children():
		ch.queue_free()

	var bullets: Array = data.get("bullets", []) as Array
	for b_var in bullets:
		if not (b_var is Dictionary):
			continue
		var b: Dictionary = b_var
		var row_card := PanelContainer.new()
		row_card.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM_CARD, COLOR_GOLD, 8, 1))
		bullets_box.add_child(row_card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row_card.add_child(row)

		var icon_path: String = str(b.get("icon", ""))
		if not icon_path.is_empty() and ResourceLoader.exists(icon_path):
			var tex: Texture2D = load(icon_path) as Texture2D
			if tex != null:
				var rect := TextureRect.new()
				rect.texture = tex
				rect.custom_minimum_size = Vector2(36, 36)
				rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				row.add_child(rect)

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", COLOR_DARK)
		lbl.text = str(b.get("text", ""))
		row.add_child(lbl)

	visible = true


func _on_close_pressed() -> void:
	_reset_confirm_state()
	visible = false


static func show_topic(host: Node, topic_id: String) -> Control:
	if host == null:
		return null
	var vfx: Node = host.get_node_or_null("/root/VfxManager")
	var target_parent: Node = null
	if vfx != null and vfx.has_method("get_modal_layer"):
		target_parent = vfx.call("get_modal_layer") as Node
	if target_parent == null:
		target_parent = host.get_tree().current_scene if host.get_tree() != null and host.get_tree().current_scene != null else host
	var existing: Control = target_parent.get_node_or_null("InfoPopupModal") as Control
	if existing == null or not is_instance_valid(existing):
		var packed: PackedScene = load(INFO_POPUP_SCENE_PATH) as PackedScene
		if packed == null:
			return null
		existing = packed.instantiate() as Control
		existing.name = "InfoPopupModal"
		existing.z_index = 95
		target_parent.add_child(existing)
		existing.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	target_parent.move_child(existing, target_parent.get_child_count() - 1)
	if existing.has_method("open_topic"):
		existing.call("open_topic", topic_id)
	return existing


func _make_box(bg: Color, border: Color, radius: int, border_w: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_corner_radius_all(radius)
	box.set_border_width_all(border_w)
	box.content_margin_left = 10
	box.content_margin_right = 10
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	return box


func _style_button(btn: Button, bg: Color, border: Color, text_col: Color) -> void:
	btn.add_theme_stylebox_override("normal", _make_box(bg, border, 10, 2))
	btn.add_theme_stylebox_override("hover", _make_box(bg.lightened(0.12), border, 10, 2))
	btn.add_theme_stylebox_override("pressed", _make_box(bg.darkened(0.12), border, 10, 2))
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)
