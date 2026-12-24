extends ColorRect

## Face Crop & 2499 Sepia/Halftone Filter Modal ("บัตรสลักหน้าเจ้าพ่อ").
## Supports Desktop FileDialog and Web JavaScriptBridge <input type="file"> upload (No AI).
## Crops circular portrait with zoom & pan, bakes sepia+halftone 2499 filter,
## saves via SaveManager, and uploads via ApiClient.

signal face_applied(face_path: String)
signal modal_closed()

const COLOR_CRIMSON := Color("#8b1e24")
const COLOR_GOLD := Color("#b45309")
const COLOR_CREAM := Color("#faf6ef")
const COLOR_CREAM_CARD := Color("#f3ead8")
const COLOR_DARK := Color("#1f2937")
const COLOR_MUTED := Color("#6b7280")
const SEPIA_HALFTONE_SHADER: Shader = preload("res://scenes/avatar/sepia_halftone_2499.gdshader")

@onready var modal_panel: PanelContainer = %ModalPanel
@onready var title_label: Label = %TitleLabel
@onready var subtitle_label: Label = %SubtitleLabel
@onready var preview_frame: PanelContainer = %PreviewFrame
@onready var preview_texture: TextureRect = %PreviewTexture
@onready var btn_pick_file: Button = %BtnPickFile
@onready var btn_demo_portrait: Button = %BtnDemoPortrait
@onready var zoom_label: Label = %ZoomLabel
@onready var zoom_slider: HSlider = %ZoomSlider
@onready var pan_x_label: Label = %PanXLabel
@onready var pan_x_slider: HSlider = %PanXSlider
@onready var pan_y_label: Label = %PanYLabel
@onready var pan_y_slider: HSlider = %PanYSlider
@onready var status_label: Label = %StatusLabel
@onready var btn_cancel: Button = %BtnCancel
@onready var btn_apply_face: Button = %BtnApplyFace
@onready var file_dialog: FileDialog = %FileDialog

var _source_image: Image = null
var _shader_mat: ShaderMaterial = null
var _dragging_preview: bool = false
var _last_drag_pos: Vector2 = Vector2.ZERO
var _web_file_callback: Variant = null


func _ready() -> void:
	_apply_theme()
	_setup_shader()
	_connect_signals()
	_load_demo_portrait()


func _apply_theme() -> void:
	modal_panel.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM, COLOR_GOLD, 12, 3))
	preview_frame.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM_CARD, COLOR_CRIMSON, 105, 3))
	title_label.add_theme_color_override("font_color", COLOR_CRIMSON)
	subtitle_label.add_theme_color_override("font_color", COLOR_DARK)
	zoom_label.add_theme_color_override("font_color", COLOR_DARK)
	pan_x_label.add_theme_color_override("font_color", COLOR_DARK)
	pan_y_label.add_theme_color_override("font_color", COLOR_DARK)
	status_label.add_theme_color_override("font_color", COLOR_GOLD)

	_style_button(btn_pick_file, COLOR_CRIMSON, COLOR_GOLD, COLOR_CREAM)
	_style_button(btn_demo_portrait, COLOR_DARK, COLOR_GOLD, COLOR_CREAM)
	_style_button(btn_cancel, COLOR_DARK, COLOR_MUTED, COLOR_CREAM)
	_style_button(btn_apply_face, COLOR_GOLD, COLOR_CRIMSON, COLOR_CREAM)


func _make_box(bg: Color, border: Color, radius: int, border_w: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_corner_radius_all(radius)
	box.set_border_width_all(border_w)
	return box


func _style_button(btn: Button, bg: Color, border: Color, text_col: Color) -> void:
	btn.add_theme_stylebox_override("normal", _make_box(bg, border, 6, 1))
	btn.add_theme_stylebox_override("hover", _make_box(bg.lightened(0.12), border, 6, 1))
	btn.add_theme_stylebox_override("pressed", _make_box(bg.darkened(0.12), border, 6, 1))
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)


func _setup_shader() -> void:
	_shader_mat = ShaderMaterial.new()
	_shader_mat.shader = SEPIA_HALFTONE_SHADER
	preview_texture.material = _shader_mat
	_sync_shader_params()


func _connect_signals() -> void:
	btn_pick_file.pressed.connect(_on_pick_file_pressed)
	btn_demo_portrait.pressed.connect(_on_demo_portrait_pressed)
	btn_cancel.pressed.connect(_on_cancel_pressed)
	btn_apply_face.pressed.connect(_on_apply_face_pressed)
	zoom_slider.value_changed.connect(_on_slider_changed)
	pan_x_slider.value_changed.connect(_on_slider_changed)
	pan_y_slider.value_changed.connect(_on_slider_changed)
	file_dialog.file_selected.connect(_on_file_selected)
	preview_texture.gui_input.connect(_on_preview_gui_input)


func open_modal() -> void:
	visible = true
	var saved_crop: Dictionary = SaveManager.state.get("custom_face_crop", {})
	zoom_slider.value = float(saved_crop.get("zoom", 1.0))
	pan_x_slider.value = float(saved_crop.get("offset_x", 0.0))
	pan_y_slider.value = float(saved_crop.get("offset_y", 0.0))
	_sync_shader_params()
	var owned: bool = bool(SaveManager.state.get("has_face_engraving_card", false))
	if owned:
		status_label.text = "บัตรสลักหน้าเจ้าพ่อพร้อมใช้งาน • เลือกรูปแล้วปรับซูม/เลื่อนในวงกลมได้เลย"
	else:
		status_label.text = "ปลดล็อกบัตรสลักหน้าเจ้าพ่อ (%d Gems) หรือสลักทดสอบได้ทันที" % SaveManager.FACE_ENGRAVING_GEM_COST


func _on_preview_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging_preview = mb.pressed
			_last_drag_pos = mb.position
	elif event is InputEventMouseMotion and _dragging_preview:
		var mm: InputEventMouseMotion = event
		var delta: Vector2 = mm.position - _last_drag_pos
		_last_drag_pos = mm.position
		pan_x_slider.value = clampf(pan_x_slider.value - delta.x * 0.0025, pan_x_slider.min_value, pan_x_slider.max_value)
		pan_y_slider.value = clampf(pan_y_slider.value - delta.y * 0.0025, pan_y_slider.min_value, pan_y_slider.max_value)


func _on_slider_changed(_value: float) -> void:
	_sync_shader_params()


func _sync_shader_params() -> void:
	zoom_label.text = "ซูม: %.2fx" % zoom_slider.value
	pan_x_label.text = "ซ้าย-ขวา: %.2f" % pan_x_slider.value
	pan_y_label.text = "ขึ้น-ลง: %.2f" % pan_y_slider.value
	if _shader_mat != null:
		_shader_mat.set_shader_parameter("zoom", float(zoom_slider.value))
		_shader_mat.set_shader_parameter("pan_offset", Vector2(float(pan_x_slider.value), float(pan_y_slider.value)))


func _on_pick_file_pressed() -> void:
	if OS.has_feature("web"):
		_trigger_web_file_upload()
		return
	file_dialog.popup_centered()


func _trigger_web_file_upload() -> void:
	_web_file_callback = JavaScriptBridge.create_callback(_on_web_file_base64_received)
	var window_obj: JavaScriptObject = JavaScriptBridge.get_interface("window")
	if window_obj == null:
		status_label.text = "ไม่พบ JavaScriptBridge — ใช้รูปตัวอย่างแทนได้"
		return
	window_obj.set("_godotFaceUploadCb", _web_file_callback)
	var js_code: String = """
	(function() {
		var inp = document.createElement('input');
		inp.type = 'file';
		inp.accept = 'image/png,image/jpeg,image/webp';
		inp.onchange = function(e) {
			var f = e.target.files && e.target.files[0];
			if (!f) return;
			var reader = new FileReader();
			reader.onload = function(ev) {
				var dataUrl = ev.target.result || '';
				var idx = dataUrl.indexOf(',');
				var b64 = idx >= 0 ? dataUrl.substring(idx + 1) : dataUrl;
				if (window._godotFaceUploadCb) {
					window._godotFaceUploadCb(b64, f.type || 'image/png');
				}
			};
			reader.readAsDataURL(f);
		};
		inp.click();
	})();
	"""
	JavaScriptBridge.eval(js_code)
	status_label.text = "กำลังเปิดหน้าต่างเลือกไฟล์บนเบราว์เซอร์..."


func _on_web_file_base64_received(args: Array) -> void:
	if args.is_empty():
		return
	var b64: String = str(args[0])
	var mime: String = str(args[1]) if args.size() > 1 else "image/png"
	var raw_bytes: PackedByteArray = Marshalls.base64_to_raw(b64)
	var img := Image.new()
	var err: Error = ERR_INVALID_DATA
	if mime.find("jpeg") != -1 or mime.find("jpg") != -1:
		err = img.load_jpg_from_buffer(raw_bytes)
	elif mime.find("webp") != -1:
		err = img.load_webp_from_buffer(raw_bytes)
	else:
		err = img.load_png_from_buffer(raw_bytes)
	if err != OK:
		status_label.text = "โหลดไฟล์จาก Web ไม่สำเร็จ (รองรับ PNG/JPG/WebP)"
		return
	_set_source_image(img, "อัปโหลดจาก Web สำเร็จ! ปรับกรอบวงกลมแล้วกดสลักหน้าได้เลย")


func _on_file_selected(path: String) -> void:
	var img := Image.new()
	var err: Error = img.load(path)
	if err != OK:
		status_label.text = "ไม่สามารถเปิดไฟล์รูปภาพได้: %s" % path.get_file()
		return
	_set_source_image(img, "โหลดรูป %s แล้ว! ปรับซูม/ตำแหน่งได้เลย" % path.get_file())


func _on_demo_portrait_pressed() -> void:
	_load_demo_portrait()
	status_label.text = "สร้างรูปตัวอย่างสไตล์พระนคร 2499 แล้ว! ลองปรับซูม/เลื่อนตำแหน่งแล้วกดสลักหน้า"


func _load_demo_portrait() -> void:
	var img_size: int = 160
	var img := Image.create(img_size, img_size, false, Image.FORMAT_RGBA8)
	img.fill(Color("#d9c2a3"))
	var center := Vector2(img_size * 0.5, img_size * 0.52)
	for y in range(img_size):
		for x in range(img_size):
			var p := Vector2(float(x), float(y))
			var d: float = p.distance_to(center)
			# Simple stylized retro portrait silhouette (face, shades, pompadour, collar)
			if y < 44 and absf(float(x) - 82.0) < 52.0:
				img.set_pixel(x, y, Color("#1f2937"))
			elif d < 50.0:
				var shade: float = clampf(1.0 - (d / 65.0) * 0.25, 0.72, 1.0)
				img.set_pixel(x, y, Color(0.95 * shade, 0.78 * shade, 0.62 * shade, 1.0))
			elif y > 118 and absf(float(x) - 80.0) < 58.0:
				img.set_pixel(x, y, Color("#7f1d1d"))

	# Retro sunglasses & smirk
	for y in range(66, 82):
		for x in range(48, 74):
			img.set_pixel(x, y, Color("#111827"))
		for x in range(86, 112):
			img.set_pixel(x, y, Color("#111827"))
	for x in range(74, 86):
		img.set_pixel(x, 72, Color("#111827"))
		img.set_pixel(x, 73, Color("#111827"))
	for x in range(64, 96):
		var my: int = 102 - int(absf(float(x - 80)) * 0.12)
		img.set_pixel(x, my, Color("#5c1c1c"))
		img.set_pixel(x, my + 1, Color("#5c1c1c"))

	_set_source_image(img, "พร้อมปรับกรอบรูปหน้าจริงโทน 2499")


func _set_source_image(img: Image, msg: String) -> void:
	_source_image = img
	if _source_image.get_format() != Image.FORMAT_RGBA8:
		_source_image.convert(Image.FORMAT_RGBA8)
	var tex := ImageTexture.create_from_image(_source_image)
	preview_texture.texture = tex
	status_label.text = msg


func bake_sepia_halftone_circle(output_size: int = 128) -> Image:
	if _source_image == null or _source_image.is_empty():
		_load_demo_portrait()
	var out := Image.create(output_size, output_size, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))

	var src_w: int = _source_image.get_width()
	var src_h: int = _source_image.get_height()
	var z: float = maxf(0.2, float(zoom_slider.value))
	var ox: float = float(pan_x_slider.value)
	var oy: float = float(pan_y_slider.value)
	var border_col := Color("#78350f")

	for y in range(output_size):
		var uv_y: float = (float(y) + 0.5) / float(output_size)
		for x in range(output_size):
			var uv_x: float = (float(x) + 0.5) / float(output_size)
			var cx: float = uv_x - 0.5
			var cy: float = uv_y - 0.5
			var dist: float = sqrt(cx * cx + cy * cy)
			if dist > 0.5:
				continue
			if dist > 0.455:
				out.set_pixel(x, y, border_col)
				continue

			var sx: float = clampf((cx / z) + 0.5 + ox, 0.0, 0.999)
			var sy: float = clampf((cy / z) + 0.5 + oy, 0.0, 0.999)
			var src_col: Color = _source_image.get_pixel(int(sx * float(src_w)), int(sy * float(src_h)))

			var luma: float = src_col.r * 0.299 + src_col.g * 0.587 + src_col.b * 0.114
			var sep_r: float = minf(1.0, luma * 1.12 + 0.08)
			var sep_g: float = minf(1.0, luma * 0.94 + 0.03)
			var sep_b: float = minf(1.0, luma * 0.72)
			var col := Color(
				lerpf(src_col.r, sep_r, 0.88),
				lerpf(src_col.g, sep_g, 0.88),
				lerpf(src_col.b, sep_b, 0.88),
				1.0
			)

			# Halftone 2499 vintage dots
			var gx: float = fposmod(uv_x * 42.0, 1.0) - 0.5
			var gy: float = fposmod(uv_y * 42.0, 1.0) - 0.5
			var dot_d: float = sqrt(gx * gx + gy * gy)
			var dot_r: float = lerpf(0.42, 0.10, clampf(luma, 0.0, 1.0))
			if dot_d < dot_r:
				col = col.darkened(0.18)

			out.set_pixel(x, y, col)

	return out


func _on_apply_face_pressed() -> void:
	var baked: Image = bake_sepia_halftone_circle(128)
	var crop_meta: Dictionary = {
		"zoom": float(zoom_slider.value),
		"offset_x": float(pan_x_slider.value),
		"offset_y": float(pan_y_slider.value),
	}
	var save_res: Dictionary = SaveManager.save_custom_face_image(baked, crop_meta)
	if not bool(save_res.get("ok", false)):
		status_label.text = "บันทึกรูปไม่สำเร็จ: %s" % str(save_res.get("reason", "unknown"))
		return

	var png_bytes: PackedByteArray = baked.save_png_to_buffer()
	var b64: String = Marshalls.raw_to_base64(png_bytes)
	ApiClient.upload_custom_face(b64, crop_meta)

	var saved_path: String = str(save_res.get("path", ""))
	face_applied.emit(saved_path)
	visible = false
	modal_closed.emit()


func _on_cancel_pressed() -> void:
	visible = false
	modal_closed.emit()
