extends Control

## Day 3: Async 2D Side-Scrolling Soi Patrol, Steal-Only Item Drop (1%-10%),
## Tier-Scaled Cooldown + Stamina + Oliang Drink, Active Cash Pop-ups & Flash Hot-Time.

const COLOR_CRIMSON := Color("#8b1e24")
const COLOR_GOLD := Color("#b45309")
const COLOR_GOLD_BRIGHT := Color("#f59e0b")
const COLOR_CREAM := Color("#faf6ef")
const COLOR_CREAM_CARD := Color("#f3ead8")
const COLOR_DARK := Color("#1f2937")
const COLOR_MUTED := Color("#6b7280")
const COLOR_OK := Color("#15803d")
const COLOR_WARN := Color("#b91c1c")

const KUNIO_AVATAR_SCENE: PackedScene = preload("res://scenes/avatar/kunio_avatar.tscn")

const STAGE_SCROLL_WIDTH := 540.0
const PARALLAX_BASE_SPEED := 72.0
const PATROL_PASSIVE_CASH_INTERVAL := 5.0
const PASSERBY_SPEED := 88.0
const ACTIVE_POPUP_MIN_SEC := 30.0
const ACTIVE_POPUP_MAX_SEC := 60.0
const ACTIVE_POPUP_LIFETIME_SEC := 9.0

const NPC_ARCHETYPES: Array[Dictionary] = [
	{"role": "กุ๊ยท้ายซอย", "gender": "male", "names": ["ไอ้จืด", "ไอ้เปี๊ยก", "ไอ้เบี้ยว", "ไอ้แห้ง", "ไอ้ดำ", "ไอ้แหลม"], "tier": 1},
	{"role": "แม่ค้าปากแซ่บ", "gender": "female", "names": ["เจ๊แมว", "ป้าศรี", "เจ๊ติ๋ม", "แม่จำเนียร", "เจ๊อ้วน", "ป้าแดง"], "tier": 1},
	{"role": "สาวซ่าประจำซอย", "gender": "female", "names": ["อีหนูแอน", "เจ๊ฝ้าย", "ดาวรำวง", "หมวยเล็ก", "ส้มจี๊ด", "อีหนูพลอย"], "tier": 2},
	{"role": "นักเลงขาจร", "gender": "male", "names": ["ไอ้เสือ", "ไอ้เขี้ยว", "ไอ้โหด", "ไอ้เกรียง", "ไอ้บอย", "ไอ้ยอด"], "tier": 2},
	{"role": "วินยุคเก่า", "gender": "male", "names": ["ลุงหมาย", "พี่ชิต", "เฮียกวง", "น้าตึ๋ง", "พี่สมชาย", "ลุงสน"], "tier": 2},
]

const ASYNC_PLAYER_PREFIXES_MALE: Array[String] = [
	"แดง", "ปุ๊", "ดำ", "เขียว", "เปี๊ยก", "เสี่ยเฮง", "ตี๋ใหญ่", "จ๊อด", "แหลม", "ช้าง", "เสือ", "โก๋",
]

const ASYNC_PLAYER_PREFIXES_FEMALE: Array[String] = [
	"เจ๊หมวย", "อีหนูฟ้า", "ดาว", "แอน", "ฝ้าย", "ปุ๊ก", "นุช", "จี๊ด", "พลอย", "เจ๊แดง", "ออย", "มีน",
]

const ASYNC_PLAYER_SUFFIXES: Array[String] = [
	"ไบเล่ย์", "ระเบิดขวด", "เอสโซ่", "สะพานพุทธ", "คลองถม", "บางลำพู",
	"วงเวียนใหญ่", "เยาวราช", "ท่าเตียน", "ตรอกจันทน์", "ประตูน้ำ", "สามย่าน",
]

const CASH_POPUP_EVENTS: Array[Dictionary] = [
	{"id": "oliang_spill", "label": "รถโอเลี้ยงตกหล่น! กดเก็บด่วน!", "title": "รถโอเลี้ยงตกหล่น"},
	{"id": "messenger_tribute", "label": "เด็กส่งสาส์นจ่ายส่วย! กดรับไว!", "title": "เด็กส่งสาส์นจ่ายส่วย"},
	{"id": "police_distracted", "label": "ตำรวจเผลอเดินผ่าน! กดคว้าเงิน!", "title": "ตำรวจเผลอเดินผ่าน"},
]

@onready var hot_time_banner: PanelContainer = %HotTimeBanner
@onready var hot_time_title_label: Label = %HotTimeTitleLabel
@onready var hot_time_desc_label: Label = %HotTimeDescLabel
@onready var btn_debug_hot_time: Button = %BtnDebugHotTime

@onready var patrol_stage_panel: Panel = %PatrolStagePanel
@onready var layer_sky: Node2D = %LayerSky
@onready var layer_shophouses: Node2D = %LayerShophouses
@onready var layer_coffee_shop: Node2D = %LayerCoffeeShop
@onready var layer_road: Node2D = %LayerRoad
@onready var player_avatar: Node2D = %PlayerAvatar
@onready var passerby_root: Node2D = %PasserbyRoot

@onready var active_badge_panel: PanelContainer = %ActiveBadgePanel
@onready var active_badge_label: Label = %ActiveBadgeLabel
@onready var soi_count_badge: PanelContainer = %SoiCountBadge
@onready var soi_count_label: Label = %SoiCountLabel
@onready var passerby_info_panel: PanelContainer = %PasserbyInfoPanel
@onready var passerby_info_label: Label = %PasserbyInfoLabel
@onready var steal_popup_button: Button = %StealPopupButton
@onready var active_event_button: Button = %ActiveEventButton
@onready var counter_alert_banner: PanelContainer = %CounterAlertBanner
@onready var counter_alert_label: Label = %CounterAlertLabel
@onready var floating_text_layer: Control = %FloatingTextLayer

@onready var steal_control_card: PanelContainer = %StealControlCard
@onready var cooldown_status_label: Label = %CooldownStatusLabel
@onready var stamina_status_label: Label = %StaminaStatusLabel
@onready var cooldown_bar: ProgressBar = %CooldownBar
@onready var steal_odds_label: Label = %StealOddsLabel
@onready var btn_oliang: Button = %BtnOliang
@onready var btn_test_popup: Button = %BtnTestPopup

@onready var soi_status_card: PanelContainer = %SoiStatusCard
@onready var soi_pool_summary_label: Label = %SoiPoolSummaryLabel
@onready var btn_sim_counter_alert: Button = %BtnSimCounterAlert
@onready var pending_counter_list: VBoxContainer = %PendingCounterList
@onready var recent_log_label: Label = %RecentLogLabel

@onready var celebration_overlay: ColorRect = %CelebrationOverlay
@onready var celebration_modal: PanelContainer = %CelebrationModal
@onready var celebration_title_label: Label = %CelebrationTitleLabel
@onready var celebration_body_label: Label = %CelebrationBodyLabel
@onready var btn_close_celebration: Button = %BtnCloseCelebration

var _parallax_strips: Array[Dictionary] = []
var _soi_pool: Array[Dictionary] = []
var _soi_pool_npc_count: int = 0
var _soi_pool_player_count: int = 0
var _pool_cursor: int = 0

var _current_passerby_data: Dictionary = {}
var _current_passerby_avatar: Node2D = null
var _passerby_x: float = 580.0
var _passerby_stolen_this_pass: bool = false
var _passerby_respawn_timer: float = 0.8

var _passive_cash_timer: float = 0.0
var _ui_tick_timer: float = 0.0
var _active_popup_cooldown: float = 35.0
var _active_popup_remaining: float = 0.0
var _active_popup_data: Dictionary = {}
var _counter_banner_timer: float = 0.0
var _recent_logs: Array[String] = []


func _ready() -> void:
	_apply_theme()
	_build_parallax_street()
	_generate_async_soi_pool()
	_connect_signals()
	_schedule_next_cash_popup()
	_setup_patch_c_idle_combat()
	refresh_all()
	if player_avatar.has_method("play_walk"):
		player_avatar.call("play_walk")


func _process(delta: float) -> void:
	_update_parallax(delta)
	_update_passerby(delta)
	_update_passive_patrol_cash(delta)
	_update_active_cash_popup(delta)
	_update_counter_banner(delta)
	_tick_patch_c_idle_combat(delta)

	_ui_tick_timer += delta
	if _ui_tick_timer >= 0.15:
		_ui_tick_timer = 0.0
		_refresh_cooldown_and_stamina()
		_refresh_hot_time_banner()
		_refresh_pending_counters()


func _apply_theme() -> void:
	hot_time_banner.add_theme_stylebox_override("panel", _make_box(COLOR_DARK, COLOR_GOLD_BRIGHT, 8, 2))
	hot_time_title_label.add_theme_color_override("font_color", COLOR_GOLD_BRIGHT)
	hot_time_desc_label.add_theme_color_override("font_color", COLOR_CREAM)

	patrol_stage_panel.add_theme_stylebox_override("panel", _make_box(Color("#d9c29c"), COLOR_CRIMSON, 10, 2))
	active_badge_panel.add_theme_stylebox_override("panel", _make_box(COLOR_CRIMSON, COLOR_GOLD_BRIGHT, 6, 1))
	active_badge_label.add_theme_color_override("font_color", COLOR_CREAM)
	soi_count_badge.add_theme_stylebox_override("panel", _make_box(COLOR_DARK, COLOR_GOLD, 6, 1))
	soi_count_label.add_theme_color_override("font_color", COLOR_CREAM)
	passerby_info_panel.add_theme_stylebox_override("panel", _make_box(Color(0.12, 0.16, 0.22, 0.88), COLOR_GOLD, 6, 1))
	passerby_info_label.add_theme_color_override("font_color", COLOR_CREAM)
	counter_alert_banner.add_theme_stylebox_override("panel", _make_box(COLOR_WARN, COLOR_GOLD_BRIGHT, 6, 2))
	counter_alert_label.add_theme_color_override("font_color", COLOR_CREAM)

	steal_control_card.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM_CARD, COLOR_GOLD, 10, 2))
	soi_status_card.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM_CARD, COLOR_GOLD, 10, 2))
	celebration_modal.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM, COLOR_GOLD_BRIGHT, 12, 3))

	cooldown_status_label.add_theme_color_override("font_color", COLOR_CRIMSON)
	stamina_status_label.add_theme_color_override("font_color", COLOR_DARK)
	steal_odds_label.add_theme_color_override("font_color", COLOR_DARK)
	soi_pool_summary_label.add_theme_color_override("font_color", COLOR_CRIMSON)
	recent_log_label.add_theme_color_override("font_color", COLOR_DARK)
	celebration_title_label.add_theme_color_override("font_color", COLOR_CRIMSON)
	celebration_body_label.add_theme_color_override("font_color", COLOR_DARK)

	cooldown_bar.add_theme_stylebox_override("background", _make_box(COLOR_DARK, COLOR_GOLD, 4, 1))
	cooldown_bar.add_theme_stylebox_override("fill", _make_box(COLOR_GOLD_BRIGHT, COLOR_CREAM, 4, 0))

	_style_button(btn_debug_hot_time, COLOR_CRIMSON, COLOR_GOLD_BRIGHT, COLOR_CREAM)
	_style_button(steal_popup_button, COLOR_CRIMSON, COLOR_GOLD_BRIGHT, COLOR_CREAM)
	_style_button(active_event_button, COLOR_GOLD, COLOR_CREAM, COLOR_CREAM)
	_style_button(btn_oliang, COLOR_GOLD, COLOR_CRIMSON, COLOR_CREAM)
	_style_button(btn_test_popup, COLOR_DARK, COLOR_GOLD, COLOR_CREAM)
	_style_button(btn_sim_counter_alert, COLOR_CRIMSON, COLOR_GOLD, COLOR_CREAM)
	_style_button(btn_close_celebration, COLOR_CRIMSON, COLOR_GOLD_BRIGHT, COLOR_CREAM)


func _make_box(bg: Color, border: Color, radius: int, border_w: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_corner_radius_all(radius)
	box.set_border_width_all(border_w)
	return box


func _style_button(btn: Button, bg: Color, border: Color, text_col: Color) -> void:
	btn.add_theme_stylebox_override("normal", _make_box(bg, border, 6, 2))
	btn.add_theme_stylebox_override("hover", _make_box(bg.lightened(0.12), border, 6, 2))
	btn.add_theme_stylebox_override("pressed", _make_box(bg.darkened(0.12), border, 6, 2))
	btn.add_theme_stylebox_override("disabled", _make_box(Color("#9ca3af"), Color("#6b7280"), 6, 1))
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)
	btn.add_theme_color_override("font_disabled_color", Color("#f3f4f6"))


func _connect_signals() -> void:
	btn_debug_hot_time.pressed.connect(_on_debug_hot_time_pressed)
	steal_popup_button.pressed.connect(_on_steal_popup_pressed)
	active_event_button.pressed.connect(_on_active_event_pressed)
	btn_oliang.pressed.connect(_on_oliang_pressed)
	btn_test_popup.pressed.connect(_on_test_popup_pressed)
	btn_sim_counter_alert.pressed.connect(_on_sim_counter_alert_pressed)
	btn_close_celebration.pressed.connect(_on_close_celebration_pressed)

	EventBus.stats_recalculated.connect(_on_state_updated)
	EventBus.tier_upgraded.connect(_on_tier_upgraded)
	EventBus.body_parts_changed.connect(_on_avatar_visual_updated)
	EventBus.equipment_changed.connect(_on_avatar_visual_updated)
	EventBus.auto_log_posted.connect(_on_auto_log_posted)
	EventBus.flash_hot_time_changed.connect(_on_hot_time_changed)


func refresh_all() -> void:
	if player_avatar.has_method("apply_from_state"):
		player_avatar.call("apply_from_state", SaveManager.state)
	var active_mult: float = float(SaveManager.computed_stats.get("active_exp_mult", 1.5))
	active_badge_label.text = "Active x%.2f" % active_mult
	var soi_id: String = str(SaveManager.state.get("soi_id", "ซอย 1"))
	soi_count_label.text = "%s • %d คน" % [soi_id, _soi_pool.size()]
	soi_pool_summary_label.text = "Async Soi Pool: %d/%d คน (ผู้เล่นจริง %d | NPC %d)" % [
		_soi_pool.size(),
		ConfigManager.get_soi_max_members(),
		_soi_pool_player_count,
		_soi_pool_npc_count,
	]
	_refresh_cooldown_and_stamina()
	_refresh_hot_time_banner()
	_refresh_pending_counters()


func _build_parallax_street() -> void:
	_parallax_strips.clear()

	# Prefer real illustrated 1956 Bangkok alley background (soi_1956_bg.webp)
	var bg_path: String = "res://assets/bg/soi_1956_bg.webp"
	if ResourceLoader.exists(bg_path):
		var bg_tex: Texture2D = load(bg_path) as Texture2D
		if bg_tex != null:
			var tile_a := Sprite2D.new()
			var tile_b := Sprite2D.new()
			var tex_w: float = maxf(float(bg_tex.get_width()), 1.0)
			var tex_h: float = maxf(float(bg_tex.get_height()), 1.0)
			var scale_x: float = STAGE_SCROLL_WIDTH / tex_w
			var crop_y: float = maxf(tex_h * 0.34, 0.0)
			var crop_h: float = minf(tex_h * 0.44, tex_h - crop_y)
			var scale_y: float = 290.0 / maxf(crop_h, 1.0)
			for spr in [tile_a, tile_b]:
				spr.texture = bg_tex
				spr.centered = false
				spr.region_enabled = true
				spr.region_rect = Rect2(0.0, crop_y, tex_w, crop_h)
				spr.scale = Vector2(scale_x, scale_y)
			tile_a.position = Vector2(0.0, 0.0)
			tile_b.position = Vector2(STAGE_SCROLL_WIDTH, 0.0)
			layer_sky.add_child(tile_a)
			layer_sky.add_child(tile_b)
			_parallax_strips.append({
				"tile_a": tile_a,
				"tile_b": tile_b,
				"speed_mult": 0.42,
			})
			return

	# Layer 1: Sky (Retro 2499 warm sepia sunset)
	var sky_bg := _make_poly([
		Vector2(0, 0), Vector2(STAGE_SCROLL_WIDTH, 0),
		Vector2(STAGE_SCROLL_WIDTH, 165), Vector2(0, 165),
	], Color("#e7c896"))
	layer_sky.add_child(sky_bg)
	var sun := _make_poly(_circle_points(Vector2(430, 56), 28.0, 16), Color("#f6d58e"))
	layer_sky.add_child(sun)
	_add_parallax_layer_tiles(layer_sky, 0.14, _build_skyline_tile)

	# Layer 2: Wooden Shophouses (ตึกแถวไม้ 2499)
	_add_parallax_layer_tiles(layer_shophouses, 0.36, _build_shophouse_tile)

	# Layer 3: Vintage Coffee Shop (ร้านกาแฟโบราณ 2499)
	_add_parallax_layer_tiles(layer_coffee_shop, 0.64, _build_coffee_shop_tile)

	# Layer 4: Street Road (พื้นถนนซอย)
	_add_parallax_layer_tiles(layer_road, 1.0, _build_road_tile)


func _add_parallax_layer_tiles(parent_layer: Node2D, speed_mult: float, builder: Callable) -> void:
	var slot: Sprite2D = parent_layer.get_node_or_null("SpriteSlot") as Sprite2D
	if slot != null and slot.texture != null:
		return
	var tile_a: Node2D = builder.call()
	var tile_b: Node2D = builder.call()
	tile_a.position.x = 0.0
	tile_b.position.x = STAGE_SCROLL_WIDTH
	parent_layer.add_child(tile_a)
	parent_layer.add_child(tile_b)
	_parallax_strips.append({
		"tile_a": tile_a,
		"tile_b": tile_b,
		"speed_mult": speed_mult,
	})


func _build_skyline_tile() -> Node2D:
	var root := Node2D.new()
	var silhouettes: Array[Rect2] = [
		Rect2(10, 88, 70, 82),
		Rect2(95, 72, 58, 98),
		Rect2(175, 96, 85, 74),
		Rect2(280, 68, 66, 102),
		Rect2(368, 90, 92, 80),
		Rect2(474, 78, 56, 92),
	]
	for r in silhouettes:
		root.add_child(_make_rect_poly(r, Color("#c79d6c")))
	return root


func _build_shophouse_tile() -> Node2D:
	var root := Node2D.new()
	var wall_colors: Array[Color] = [
		Color("#a87b51"), Color("#8e6240"), Color("#b88d61"), Color("#9a6d49"),
	]
	for i in range(4):
		var x0: float = float(i) * 135.0
		var wall := _make_rect_poly(Rect2(x0 + 4.0, 96.0, 127.0, 104.0), wall_colors[i % wall_colors.size()])
		root.add_child(wall)
		# Slanted zinc roof
		var roof := _make_poly([
			Vector2(x0, 96.0), Vector2(x0 + 134.0, 96.0),
			Vector2(x0 + 126.0, 78.0), Vector2(x0 + 8.0, 78.0),
		], Color("#6b3f2b"))
		root.add_child(roof)
		# Wooden shutter windows
		for w in range(2):
			var wx: float = x0 + 22.0 + float(w) * 56.0
			root.add_child(_make_rect_poly(Rect2(wx, 112.0, 34.0, 32.0), Color("#3f2718")))
			root.add_child(_make_rect_poly(Rect2(wx + 4.0, 116.0, 26.0, 24.0), Color("#d4a359")))
		# Vintage shopfront doorway
		root.add_child(_make_rect_poly(Rect2(x0 + 36.0, 154.0, 58.0, 46.0), Color("#2c1d13")))
		# Retro Thai signboard
		root.add_child(_make_rect_poly(Rect2(x0 + 18.0, 100.0, 98.0, 10.0), Color("#8b1e24")))
	return root


func _build_coffee_shop_tile() -> Node2D:
	var root := Node2D.new()
	# Vintage coffee shop "สภากาแฟ ๒๔๙๙"
	var shop_x: float = 54.0
	root.add_child(_make_rect_poly(Rect2(shop_x, 128.0, 186.0, 78.0), Color("#6f4428")))
	# Striped crimson/cream awning
	for s in range(6):
		var col: Color = COLOR_CRIMSON if (s % 2 == 0) else COLOR_CREAM
		root.add_child(_make_rect_poly(Rect2(shop_x - 4.0 + float(s) * 32.0, 124.0, 32.0, 18.0), col))
	# Coffee shop signboard
	root.add_child(_make_rect_poly(Rect2(shop_x + 18.0, 104.0, 150.0, 20.0), Color("#1f2937")))
	var sign_lbl := Label.new()
	sign_lbl.text = "สภากาแฟ ๒๔๙๙"
	sign_lbl.position = Vector2(shop_x + 36.0, 105.0)
	sign_lbl.add_theme_font_size_override("font_size", 12)
	sign_lbl.add_theme_color_override("font_color", COLOR_GOLD_BRIGHT)
	root.add_child(sign_lbl)
	# Red lantern + coffee table
	root.add_child(_make_poly(_circle_points(Vector2(shop_x + 14.0, 152.0), 8.0, 10), COLOR_CRIMSON))
	root.add_child(_make_rect_poly(Rect2(shop_x + 28.0, 178.0, 44.0, 26.0), Color("#b45309")))
	root.add_child(_make_rect_poly(Rect2(shop_x + 112.0, 178.0, 44.0, 26.0), Color("#b45309")))

	# Secondary wooden noodle cart / lamp post on right side of tile
	var cart_x: float = 350.0
	root.add_child(_make_rect_poly(Rect2(cart_x, 154.0, 96.0, 48.0), Color("#8b5a2b")))
	root.add_child(_make_rect_poly(Rect2(cart_x + 8.0, 140.0, 80.0, 16.0), Color("#b45309")))
	root.add_child(_make_poly(_circle_points(Vector2(cart_x + 22.0, 202.0), 10.0, 10), Color("#1f2937")))
	root.add_child(_make_poly(_circle_points(Vector2(cart_x + 74.0, 202.0), 10.0, 10), Color("#1f2937")))
	return root


func _build_road_tile() -> Node2D:
	var root := Node2D.new()
	# Sidewalk & curb
	root.add_child(_make_rect_poly(Rect2(0.0, 200.0, STAGE_SCROLL_WIDTH, 18.0), Color("#c2ab86")))
	root.add_child(_make_rect_poly(Rect2(0.0, 216.0, STAGE_SCROLL_WIDTH, 5.0), Color("#594737")))
	# Asphalt road
	root.add_child(_make_rect_poly(Rect2(0.0, 221.0, STAGE_SCROLL_WIDTH, 74.0), Color("#463f3a")))
	# Dashed road lane markings
	for i in range(6):
		root.add_child(_make_rect_poly(Rect2(20.0 + float(i) * 90.0, 254.0, 46.0, 6.0), Color("#e5c17d")))
	# Wooden utility pole
	root.add_child(_make_rect_poly(Rect2(262.0, 114.0, 8.0, 94.0), Color("#3b281c")))
	root.add_child(_make_rect_poly(Rect2(246.0, 122.0, 40.0, 5.0), Color("#3b281c")))
	return root


func _make_rect_poly(r: Rect2, col: Color) -> Polygon2D:
	return _make_poly([
		Vector2(r.position.x, r.position.y),
		Vector2(r.position.x + r.size.x, r.position.y),
		Vector2(r.position.x + r.size.x, r.position.y + r.size.y),
		Vector2(r.position.x, r.position.y + r.size.y),
	], col)


func _make_poly(pts: Array[Vector2], col: Color) -> Polygon2D:
	var poly := Polygon2D.new()
	poly.polygon = PackedVector2Array(pts)
	poly.color = col
	return poly


func _circle_points(center: Vector2, radius: float, segments: int) -> Array[Vector2]:
	var pts: Array[Vector2] = []
	for i in range(segments):
		var ang: float = (TAU * float(i)) / float(segments)
		pts.append(center + Vector2(cos(ang), sin(ang)) * radius)
	return pts


func _update_parallax(delta: float) -> void:
	for strip in _parallax_strips:
		var tile_a: Node2D = strip["tile_a"]
		var tile_b: Node2D = strip["tile_b"]
		var speed: float = PARALLAX_BASE_SPEED * float(strip["speed_mult"])
		tile_a.position.x -= speed * delta
		tile_b.position.x -= speed * delta
		if tile_a.position.x <= -STAGE_SCROLL_WIDTH:
			tile_a.position.x = tile_b.position.x + STAGE_SCROLL_WIDTH
		if tile_b.position.x <= -STAGE_SCROLL_WIDTH:
			tile_b.position.x = tile_a.position.x + STAGE_SCROLL_WIDTH


func _generate_async_soi_pool() -> void:
	_soi_pool.clear()
	_soi_pool_npc_count = 0
	_soi_pool_player_count = 0

	var max_members: int = ConfigManager.get_soi_max_members()
	var rng := RandomNumberGenerator.new()
	rng.seed = 249903
	var rarities: Array[String] = ["C", "B", "A", "S", "LEGEND"]

	var male_hairs: Array[Dictionary] = ConfigManager.get_starter_grade_c_parts("hair", "male")
	var female_hairs: Array[Dictionary] = ConfigManager.get_starter_grade_c_parts("hair", "female")
	var male_faces: Array[Dictionary] = ConfigManager.get_starter_grade_c_parts("face", "male")
	var female_faces: Array[Dictionary] = ConfigManager.get_starter_grade_c_parts("face", "female")

	for i in range(max_members):
		var is_player_snapshot: bool = (i % 20) < 11  # 55 real player snapshots, 45 NPCs
		if is_player_snapshot:
			var p_gender: String = "female" if (rng.randi() % 2 == 1) else "male"
			var pref_pool: Array[String] = ASYNC_PLAYER_PREFIXES_FEMALE if p_gender == "female" else ASYNC_PLAYER_PREFIXES_MALE
			var pref: String = pref_pool[rng.randi() % pref_pool.size()]
			var suff: String = ASYNC_PLAYER_SUFFIXES[rng.randi() % ASYNC_PLAYER_SUFFIXES.size()]
			var p_tier: int = 1 + (rng.randi() % 4)
			var w_rarity: String = rarities[mini(p_tier - 1 + (rng.randi() % 2), rarities.size() - 1)]
			var weapon_name: String = ConfigManager.get_equipment_sample_name("weapon", w_rarity)
			var hair_pool: Array[Dictionary] = female_hairs if p_gender == "female" else male_hairs
			var face_pool: Array[Dictionary] = female_faces if p_gender == "female" else male_faces
			var hair_style: String = str(hair_pool[rng.randi() % hair_pool.size()].get("style", "")) if not hair_pool.is_empty() else ""
			var face_style: String = str(face_pool[rng.randi() % face_pool.size()].get("style", "")) if not face_pool.is_empty() else ""
			_soi_pool.append({
				"id": "async_player_%03d" % (i + 1),
				"type": "player",
				"gender": p_gender,
				"name": "%s %s" % [pref, suff],
				"role": "ร่างจำลองผู้เล่น",
				"tier": p_tier,
				"weapon_name": weapon_name,
				"weapon_rarity": w_rarity,
				"hair_rarity": rarities[rng.randi() % rarities.size()],
				"hair_style": hair_style,
				"face_style": face_style,
			})
			_soi_pool_player_count += 1
		else:
			var arch: Dictionary = NPC_ARCHETYPES[i % NPC_ARCHETYPES.size()]
			var n_gender: String = str(arch.get("gender", "male"))
			var name_list: Array = arch["names"]
			var npc_name: String = "%s (%s)" % [str(name_list[rng.randi() % name_list.size()]), str(arch["role"])]
			var n_tier: int = int(arch.get("tier", 1))
			var w_rarity: String = "C" if n_tier == 1 else "B"
			var weapon_name: String = ConfigManager.get_equipment_sample_name("weapon", w_rarity)
			var hair_pool: Array[Dictionary] = female_hairs if n_gender == "female" else male_hairs
			var face_pool: Array[Dictionary] = female_faces if n_gender == "female" else male_faces
			var hair_style: String = str(hair_pool[rng.randi() % hair_pool.size()].get("style", "")) if not hair_pool.is_empty() else ""
			var face_style: String = str(face_pool[rng.randi() % face_pool.size()].get("style", "")) if not face_pool.is_empty() else ""
			_soi_pool.append({
				"id": "soi_npc_%03d" % (i + 1),
				"type": "npc",
				"gender": n_gender,
				"name": npc_name,
				"role": str(arch["role"]),
				"tier": n_tier,
				"weapon_name": weapon_name,
				"weapon_rarity": w_rarity,
				"hair_rarity": w_rarity,
				"hair_style": hair_style,
				"face_style": face_style,
			})
			_soi_pool_npc_count += 1


func get_soi_pool_size() -> int:
	return _soi_pool.size()


func _spawn_next_passerby() -> void:
	if _soi_pool.is_empty():
		return
	if _current_passerby_avatar != null:
		_current_passerby_avatar.queue_free()
		_current_passerby_avatar = null

	_current_passerby_data = _soi_pool[_pool_cursor % _soi_pool.size()]
	_pool_cursor = (_pool_cursor + 1) % _soi_pool.size()
	_passerby_x = maxf(patrol_stage_panel.size.x, 516.0) + 46.0
	_passerby_stolen_this_pass = false

	var avatar_inst: Node2D = KUNIO_AVATAR_SCENE.instantiate() as Node2D
	avatar_inst.position = Vector2(_passerby_x, 224.0)
	avatar_inst.scale = Vector2(-0.72, 0.72)
	passerby_root.add_child(avatar_inst)
	_current_passerby_avatar = avatar_inst

	var mock_state: Dictionary = {
		"gender": str(_current_passerby_data.get("gender", "male")),
		"tier": int(_current_passerby_data.get("tier", 1)),
		"body_parts": {
			"arm": {"rarity": str(_current_passerby_data.get("weapon_rarity", "C"))},
			"face": {"rarity": "C", "style": str(_current_passerby_data.get("face_style", ""))},
			"hair": {"rarity": str(_current_passerby_data.get("hair_rarity", "C")), "style": str(_current_passerby_data.get("hair_style", ""))},
			"tattoo": null,
		},
		"equipment": {
			"weapon": {
				"name": str(_current_passerby_data.get("weapon_name", "")),
				"rarity": str(_current_passerby_data.get("weapon_rarity", "C")),
			},
		},
		"custom_face_enabled": false,
	}
	if avatar_inst.has_method("apply_from_state"):
		avatar_inst.call("apply_from_state", mock_state)
	if avatar_inst.has_method("play_walk"):
		avatar_inst.call("play_walk")

	var is_player: bool = str(_current_passerby_data.get("type", "npc")) == "player"
	var tag: String = "[ผู้เล่น T%d]" % int(_current_passerby_data.get("tier", 1)) if is_player else "[NPC]"
	passerby_info_label.text = "%s %s\nอาวุธ: %s" % [
		tag,
		str(_current_passerby_data.get("name", "")),
		str(_current_passerby_data.get("weapon_name", "-")),
	]
	passerby_info_panel.visible = true


func _update_passerby(delta: float) -> void:
	if _current_passerby_avatar == null:
		_passerby_respawn_timer -= delta
		if _passerby_respawn_timer <= 0.0:
			_spawn_next_passerby()
		return

	_passerby_x -= PASSERBY_SPEED * delta
	_current_passerby_avatar.position.x = _passerby_x

	var stage_w: float = maxf(patrol_stage_panel.size.x, 516.0)
	var info_x: float = clampf(_passerby_x - 95.0, 6.0, stage_w - 196.0)
	passerby_info_panel.position = Vector2(info_x, 126.0)

	var in_encounter_zone: bool = _passerby_x >= 130.0 and _passerby_x <= (stage_w - 30.0)
	var show_steal_btn: bool = in_encounter_zone and not _passerby_stolen_this_pass
	steal_popup_button.visible = show_steal_btn
	if show_steal_btn:
		var btn_x: float = clampf(_passerby_x - 59.0, 8.0, stage_w - 126.0)
		steal_popup_button.position = Vector2(btn_x, 84.0)
		var cd_rem: float = SaveManager.get_steal_cooldown_remaining()
		var stam: Dictionary = SaveManager.get_stamina_snapshot()
		var can_steal: bool = cd_rem <= 0.0 and int(stam["steal_current"]) > 0
		steal_popup_button.disabled = not can_steal
		if cd_rem > 0.0:
			steal_popup_button.text = "รอ %.0fs" % ceilf(cd_rem)
		elif int(stam["steal_current"]) <= 0:
			steal_popup_button.text = "แต้มหมด!"
		else:
			steal_popup_button.text = "[ล้วง/ขโมย!]"

	if _passerby_x < -64.0:
		_current_passerby_avatar.queue_free()
		_current_passerby_avatar = null
		passerby_info_panel.visible = false
		steal_popup_button.visible = false
		_passerby_respawn_timer = randf_range(0.6, 1.4)


func _update_passive_patrol_cash(delta: float) -> void:
	_passive_cash_timer += delta
	if _passive_cash_timer >= PATROL_PASSIVE_CASH_INTERVAL:
		_passive_cash_timer = 0.0
		var reward: Dictionary = SaveManager.claim_patrol_passive_reward()
		_spawn_floating_text(
			"+%d Cash | Active x%.2f" % [int(reward["cash"]), float(reward["active_exp_mult"])],
			Vector2(110.0, 146.0),
			COLOR_GOLD_BRIGHT
		)


func _schedule_next_cash_popup() -> void:
	var min_s: float = ACTIVE_POPUP_MIN_SEC
	var max_s: float = ACTIVE_POPUP_MAX_SEC
	if SaveManager.has_skill("sharp_eye"):
		min_s *= 0.8
		max_s *= 0.8
	_active_popup_cooldown = randf_range(min_s, max_s)


func _trigger_active_cash_popup() -> void:
	_active_popup_data = CASH_POPUP_EVENTS[randi() % CASH_POPUP_EVENTS.size()].duplicate()
	_active_popup_remaining = ACTIVE_POPUP_LIFETIME_SEC
	active_event_button.text = str(_active_popup_data["label"])
	var stage_w: float = maxf(patrol_stage_panel.size.x, 516.0)
	active_event_button.position = Vector2(randf_range(24.0, maxf(24.0, stage_w - 246.0)), 42.0)
	active_event_button.visible = true


func _update_active_cash_popup(delta: float) -> void:
	if active_event_button.visible:
		_active_popup_remaining -= delta
		if _active_popup_remaining <= 0.0:
			active_event_button.visible = false
			_active_popup_data = {}
			_schedule_next_cash_popup()
	else:
		_active_popup_cooldown -= delta
		if _active_popup_cooldown <= 0.0:
			_trigger_active_cash_popup()


func _update_counter_banner(delta: float) -> void:
	if _counter_banner_timer > 0.0:
		_counter_banner_timer -= delta
		if _counter_banner_timer <= 0.0:
			counter_alert_banner.visible = false


func _spawn_floating_text(msg: String, pos: Vector2, col: Color, font_sz: int = 13, duration_sec: float = 1.1) -> void:
	var lbl := Label.new()
	lbl.text = msg
	lbl.position = pos
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color("#111827"))
	lbl.add_theme_constant_override("outline_size", 5 if font_sz >= 20 else 3)
	floating_text_layer.add_child(lbl)

	var tw: Tween = create_tween()
	tw.tween_property(lbl, "position:y", pos.y - (42.0 if font_sz >= 20 else 34.0), duration_sec).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, duration_sec)
	tw.tween_callback(lbl.queue_free)


func _refresh_cooldown_and_stamina() -> void:
	var tier_num: int = int(SaveManager.state.get("tier", 1))
	var tier_data: Dictionary = ConfigManager.get_tier_data(tier_num)
	var base_cd: float = float(tier_data.get("steal_cooldown_sec", 60.0))
	var eff_cd: float = SaveManager.get_effective_steal_cooldown_sec()
	var cd_rem: float = SaveManager.get_steal_cooldown_remaining()

	cooldown_bar.max_value = maxf(eff_cd, 1.0)
	cooldown_bar.value = clampf(eff_cd - cd_rem, 0.0, eff_cd)

	if cd_rem <= 0.0:
		cooldown_status_label.text = "คูลดาวน์ขโมย: พร้อมล้วง! (ฐาน %.0fs → %.1fs)" % [base_cd, eff_cd]
	else:
		cooldown_status_label.text = "รอคูลดาวน์ขโมย: %.1fs / %.1fs" % [cd_rem, eff_cd]

	var stam: Dictionary = SaveManager.get_stamina_snapshot()
	var cur_s: int = int(stam["steal_current"])
	var max_s: int = int(stam["steal_max"])
	if cur_s < max_s:
		var refill_s: int = SaveManager.get_steal_stamina_refill_remaining()
		@warning_ignore("integer_division")
		var mins: int = refill_s / 60
		var secs: int = refill_s % 60
		stamina_status_label.text = "แต้มล้วง: %d/%d (รีฟิล %02d:%02d)" % [cur_s, max_s, mins, secs]
	else:
		stamina_status_label.text = "แต้มล้วง: %d/%d (เต็ม)" % [cur_s, max_s]

	var target_tier: int = int(_current_passerby_data.get("tier", 1))
	var chance_pct: float = SaveManager.get_steal_success_chance(target_tier) * 100.0
	var drop_pct: float = SaveManager.get_steal_item_drop_rate() * 100.0
	var stats_dict: Dictionary = SaveManager.state.get("user_activity_stats", {})
	var caught_cnt: int = int(stats_dict.get("steal_caught", 0))
	steal_odds_label.text = "โอกาสขโมยสำเร็จ ~%.0f%% | ดรอปไอเทม %.1f%% (ล็อก 1%%–10%%) | โดนจับสะสม: %d" % [
		chance_pct,
		drop_pct,
		caught_cnt,
	]


func _refresh_hot_time_banner() -> void:
	var hot_info: Dictionary = SaveManager.get_active_hot_time()
	if bool(hot_info.get("active", false)):
		var ev: Dictionary = hot_info.get("event", {})
		var rem: int = maxi(int(ceil(float(hot_info.get("remaining_sec", 0.0)))), 0)
		@warning_ignore("integer_division")
		var mins: int = rem / 60
		var secs: int = rem % 60
		hot_time_title_label.text = "Flash Hot-Time: %s (%02d:%02d)"% [str(ev.get("name", "")), mins, secs]
		hot_time_desc_label.text = _describe_hot_time_event(ev)
		hot_time_banner.add_theme_stylebox_override("panel", _make_box(COLOR_CRIMSON, COLOR_GOLD_BRIGHT, 8, 2))
	else:
		hot_time_title_label.text = "Flash Hot-Time: รอเหตุการณ์พิเศษ (15 นาที)"
		hot_time_desc_label.text = "ไฟดับหน้าซอย / สายตรวจพักเที่ยง / รถขายของหลุดโค้ง — กดปุ่มขวาเพื่อทดสอบ"
		hot_time_banner.add_theme_stylebox_override("panel", _make_box(COLOR_DARK, COLOR_GOLD, 8, 2))


func _describe_hot_time_event(ev: Dictionary) -> String:
	var parts: PackedStringArray = PackedStringArray()
	if ev.has("steal_rate_bonus"):
		parts.append("ขโมยสำเร็จ +%.0f%%" % (float(ev["steal_rate_bonus"]) * 100.0))
	if ev.has("steal_cd_mult"):
		parts.append("คูลดาวน์ขโมย x%.1f" % float(ev["steal_cd_mult"]))
	if ev.has("brawl_stamina_mult"):
		parts.append("แต้มตี x%.1f" % float(ev["brawl_stamina_mult"]))
	if bool(ev.get("no_loss_penalty", false)):
		parts.append("ไม่เสียค่าปรับตอนโดนจับ")
	if ev.has("popup_cash_mult"):
		parts.append("เงินป็อปอัปหน้าจอ x%.1f" % float(ev["popup_cash_mult"]))
	return " | ".join(parts)


func _refresh_pending_counters() -> void:
	for child in pending_counter_list.get_children():
		child.queue_free()

	var counters: Array = SaveManager.get_active_pending_counters()
	var now_ts: int = int(Time.get_unix_time_from_system())
	if counters.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "• ไม่มีรายการ pending_counter (ล้วงร่างจำลองผู้เล่นจริงเพื่อสร้างช่วงรอลุ้น 3–5 นาที)"
		empty_lbl.add_theme_font_size_override("font_size", 11)
		empty_lbl.add_theme_color_override("font_color", COLOR_MUTED)
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pending_counter_list.add_child(empty_lbl)
		return

	for i in range(mini(counters.size(), 3)):
		var rec: Dictionary = counters[i]
		var rem: int = maxi(int(rec.get("expires_ts", now_ts)) - now_ts, 0)
		@warning_ignore("integer_division")
		var mins: int = rem / 60
		var secs: int = rem % 60
		var lbl := Label.new()
		lbl.text = "• [pending_counter] %s (T%d) — เงิน %d Cash | รอลุ้นจับคาหนังคาเขา %02d:%02d" % [
			str(rec.get("target_name", "")),
			int(rec.get("target_tier", 1)),
			int(rec.get("cash_stolen", 0)),
			mins,
			secs,
		]
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", COLOR_WARN)
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pending_counter_list.add_child(lbl)


func _show_rare_celebration(item_data: Dictionary) -> void:
	var rarity: String = str(item_data.get("rarity", "S")).to_upper()
	var rarity_col: Color = ConfigManager.get_rarity_color(rarity)
	celebration_modal.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM, rarity_col, 12, 4))
	celebration_title_label.text = "ไอเทมระดับ [%s] ดรอปจากการล้วง!"% rarity
	celebration_title_label.add_theme_color_override("font_color", rarity_col)
	var slot_data: Dictionary = ConfigManager.get_equipment_slot_data(str(item_data.get("slot_id", "weapon")))
	var slot_name: String = str(slot_data.get("name", str(item_data.get("slot_id", ""))))
	celebration_body_label.text = "%s\nประเภท: %s\nเก็บเข้าคลัง 69 ชิ้นเรียบร้อย และประกาศลงแชตซอยแล้ว!" % [
		str(item_data.get("name", "")),
		slot_name,
	]
	celebration_overlay.visible = true


func _show_counter_alert(msg: String) -> void:
	counter_alert_label.text = msg
	counter_alert_banner.visible = true
	_counter_banner_timer = 5.0


func _on_steal_popup_pressed() -> void:
	if _current_passerby_data.is_empty():
		return
	var res: Dictionary = NetworkService.attempt_steal(_current_passerby_data)
	if not bool(res.get("ok", false)):
		var reason: String = str(res.get("reason", ""))
		if reason == "on_cooldown":
			_spawn_floating_text("คูลดาวน์ยังไม่หมด!", Vector2(180.0, 120.0), COLOR_WARN)
		elif reason == "no_stamina":
			_spawn_floating_text("แต้มล้วงหมด! กดโอเลี้ยงชูกำลัง", Vector2(140.0, 120.0), COLOR_WARN)
		return

	_passerby_stolen_this_pass = true
	steal_popup_button.visible = false

	if bool(res.get("success", false)):
		_play_sfx("coin")
		if player_avatar.has_method("play_raise_weapon"):
			player_avatar.call("play_raise_weapon")
		if _current_passerby_avatar != null and _current_passerby_avatar.has_method("play_shock"):
			_current_passerby_avatar.call("play_shock")
		var cash_gained: int = int(res.get("cash_gained", 0))
		_spawn_floating_text("ล้วงสำเร็จ! +%d Cash" % cash_gained, Vector2(170.0, 118.0), COLOR_OK)

		var dropped: Dictionary = res.get("dropped_item", {})
		if not dropped.is_empty():
			var rar: String = str(dropped.get("rarity", "C"))
			_spawn_floating_text(
				"ดรอป [%s] %s!" % [rar, str(dropped.get("name", ""))],
				Vector2(140.0, 92.0),
				ConfigManager.get_rarity_color(rar)
			)
			if bool(res.get("is_rare_celebration", false)):
				_show_rare_celebration(dropped)

		var pc: Dictionary = res.get("pending_counter", {})
		if not pc.is_empty():
			_show_counter_alert("สร้างสถานะ pending_counter (3–5 นาที) รอลุ้น %s จับคาหนังคาเขา!"% str(pc.get("target_name", "")))
	else:
		if player_avatar.has_method("play_shock"):
			player_avatar.call("play_shock")
		var fine_paid: int = int(res.get("fine_paid", 0))
		_spawn_floating_text("โดนจับคาหนังคาเขา! -%d Cash" % fine_paid, Vector2(130.0, 118.0), COLOR_WARN)
		_show_counter_alert("โดนประจานลงแชตกลาง! (โดนจับสะสม %d ครั้ง)"% int(res.get("steal_caught_total", 1)))

	_refresh_cooldown_and_stamina()
	_refresh_pending_counters()


func _on_oliang_pressed() -> void:
	var res: Dictionary = SaveManager.buy_oliang_energy_drink()
	if bool(res.get("ok", false)):
		_spawn_floating_text("ซดโอเลี้ยง! รีเซ็ต CD + แต้มเต็ม", Vector2(120.0, 132.0), COLOR_GOLD_BRIGHT)
		_refresh_cooldown_and_stamina()
	else:
		_spawn_floating_text("Gems ไม่พอ! (ใช้ %d Gems)" % int(res.get("cost", 15)), Vector2(140.0, 132.0), COLOR_WARN)


func _play_sfx(sfx_name: String, jitter: float = 0.0) -> void:
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", sfx_name, jitter)


func _play_bgm(track_name: String) -> void:
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_bgm"):
		am.call("play_bgm", track_name)


func _on_active_event_pressed() -> void:
	var title: String = str(_active_popup_data.get("title", "เงินด่วนกลางซอย"))
	var reward: Dictionary = SaveManager.claim_active_cash_popup(title)
	_play_sfx("coin")
	active_event_button.visible = false
	_active_popup_data = {}
	_schedule_next_cash_popup()
	_spawn_floating_text(
		"+%d Cash | +%.0f EXP!" % [int(reward["cash"]), float(reward["exp"])],
		Vector2(150.0, 98.0),
		COLOR_GOLD_BRIGHT
	)


func _on_test_popup_pressed() -> void:
	_trigger_active_cash_popup()


func _on_debug_hot_time_pressed() -> void:
	SaveManager.cycle_debug_hot_time()
	_refresh_hot_time_banner()
	_refresh_cooldown_and_stamina()


func _on_sim_counter_alert_pressed() -> void:
	var res: Dictionary = SaveManager.simulate_counter_caught_alert()
	if bool(res.get("ok", false)):
		_show_counter_alert(str(res.get("message", "จับคาหนังคาเขา!")))
	else:
		_show_counter_alert("ยังไม่มีรายการ pending_counter — ลองล้วงผู้เล่นจริงก่อน!")


func _on_close_celebration_pressed() -> void:
	celebration_overlay.visible = false


func _on_state_updated(_stats: Dictionary) -> void:
	refresh_all()


func _on_tier_upgraded(_new_tier: int) -> void:
	refresh_all()


func _on_avatar_visual_updated(_data: Dictionary) -> void:
	if player_avatar.has_method("apply_from_state"):
		player_avatar.call("apply_from_state", SaveManager.state)


func _on_hot_time_changed(_ev: Dictionary, _rem: float) -> void:
	_refresh_hot_time_banner()
	_refresh_cooldown_and_stamina()


func _on_auto_log_posted(message: String, category: String) -> void:
	_recent_logs.push_front("[%s] %s" % [category.to_upper(), message])
	if _recent_logs.size() > 4:
		_recent_logs.resize(4)
	recent_log_label.text = "\n".join(_recent_logs)


# ==============================================================================
# PATCH C: 10-Wave Idle Combat (Animals/Thugs, Wave 9 Rival, Wave 10 Boss 30s)
# ==============================================================================

const COMBAT_MOVES_BAR_SCENE: PackedScene = preload("res://scenes/soi_patrol/combat_moves_bar.tscn")

var _combat_card: PanelContainer = null
var _combat_header_lbl: Label = null
var _combat_enemy_name_lbl: Label = null
var _combat_enemy_hp_bar: ProgressBar = null
var _combat_boss_timer_lbl: Label = null
var _combat_log_lbl: Label = null
var _combat_moves_bar: Node = null
var _combat_actions_row: HBoxContainer = null
var _btn_reroll_rival: Button = null
var _btn_steal_rival: Button = null
var _btn_bid_rival: Button = null
var _btn_retry_boss: Button = null
var _btn_wave9_share_fb: Button = null
var _btn_wave9_share_tg: Button = null

var _current_wave: int = 1
var _enemy_name: String = ""
var _enemy_hp: float = 100.0
var _enemy_max_hp: float = 100.0
var _enemy_evade: float = 0.08
var _enemy_swarm_count: int = 1
var _enemy_cash_reward: int = 50
var _enemy_exp_reward: int = 25
var _enemy_stun_sec: float = 0.0
var _true_hit_sec: float = 0.0
var _summon_boys_sec: float = 0.0
var _boss_timer_sec: float = 30.0
var _boss_farm_mode: bool = false
var _attack_accum: float = 0.0
var _wave9_rival_data: Dictionary = {}
var _wave9_reroll_cd: float = 0.0
var _wave9_defeated: bool = false
var _wave9_is_boss_retry: bool = false

# Patch D: Miracle Passives & Visual Flex runtime state
var _player_max_hp: float = 220.0
var _player_hp: float = 220.0
var _cheat_death_used_this_match: bool = false
var _hit_counter: int = 0
var _bleed_dot_sec: float = 0.0
var _bleed_dps: float = 0.0
var _enemy_atk_accum: float = 0.0
var _sidekick_node: Node2D = null
var _sidekick_shot_accum: float = 0.0
var _last_miracle_text: String = ""
var _combat_log_lock_timer: float = 0.0


func _setup_patch_c_idle_combat() -> void:
	var parent_vbox: Node = patrol_stage_panel.get_parent()
	if parent_vbox == null:
		return

	_combat_card = PanelContainer.new()
	_combat_card.add_theme_stylebox_override("panel", _make_box(COLOR_CREAM_CARD, COLOR_CRIMSON, 10, 2))
	parent_vbox.add_child(_combat_card)
	parent_vbox.move_child(_combat_card, patrol_stage_panel.get_index() + 1)

	var margin := MarginContainer.new()
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		margin.add_theme_constant_override(side, 10)
	_combat_card.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	margin.add_child(vbox)

	var hdr_row := HBoxContainer.new()
	vbox.add_child(hdr_row)
	_combat_header_lbl = Label.new()
	_combat_header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_combat_header_lbl.add_theme_font_size_override("font_size", 13)
	_combat_header_lbl.add_theme_color_override("font_color", COLOR_CRIMSON)
	hdr_row.add_child(_combat_header_lbl)

	_combat_boss_timer_lbl = Label.new()
	_combat_boss_timer_lbl.add_theme_font_size_override("font_size", 13)
	_combat_boss_timer_lbl.add_theme_color_override("font_color", COLOR_WARN)
	hdr_row.add_child(_combat_boss_timer_lbl)

	_combat_enemy_name_lbl = Label.new()
	_combat_enemy_name_lbl.add_theme_font_size_override("font_size", 12)
	_combat_enemy_name_lbl.add_theme_color_override("font_color", COLOR_DARK)
	_combat_enemy_name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_combat_enemy_name_lbl)

	_combat_enemy_hp_bar = ProgressBar.new()
	_combat_enemy_hp_bar.custom_minimum_size = Vector2(0, 14)
	_combat_enemy_hp_bar.show_percentage = false
	_combat_enemy_hp_bar.add_theme_stylebox_override("background", _make_box(COLOR_DARK, COLOR_GOLD, 4, 1))
	_combat_enemy_hp_bar.add_theme_stylebox_override("fill", _make_box(Color("#dc2626"), COLOR_CREAM, 4, 0))
	vbox.add_child(_combat_enemy_hp_bar)

	_combat_log_lbl = Label.new()
	_combat_log_lbl.add_theme_font_size_override("font_size", 11)
	_combat_log_lbl.add_theme_color_override("font_color", COLOR_GOLD)
	_combat_log_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_combat_log_lbl)

	_combat_actions_row = HBoxContainer.new()
	_combat_actions_row.add_theme_constant_override("separation", 4)
	vbox.add_child(_combat_actions_row)

	_btn_reroll_rival = Button.new()
	_btn_reroll_rival.text = "เปลี่ยนคู่ปรับ"
	_btn_reroll_rival.visible = false
	_style_button(_btn_reroll_rival, COLOR_DARK, COLOR_GOLD, COLOR_CREAM)
	_btn_reroll_rival.pressed.connect(_on_reroll_rival_pressed)
	_combat_actions_row.add_child(_btn_reroll_rival)

	_btn_steal_rival = Button.new()
	_btn_steal_rival.text = "ล้วง/ขโมย!"
	_btn_steal_rival.visible = false
	_style_button(_btn_steal_rival, COLOR_CRIMSON, COLOR_GOLD_BRIGHT, COLOR_CREAM)
	_btn_steal_rival.pressed.connect(_on_steal_popup_pressed)
	_combat_actions_row.add_child(_btn_steal_rival)

	_btn_bid_rival = Button.new()
	_btn_bid_rival.text = "ขอซื้อตัวเลย!"
	_btn_bid_rival.visible = false
	_style_button(_btn_bid_rival, COLOR_GOLD, COLOR_CRIMSON, COLOR_CREAM)
	_btn_bid_rival.pressed.connect(func() -> void:
		EventBus.bidding_requested.emit({
			"player_id": str(_wave9_rival_data.get("user_id", "mock_rival")),
			"player_name": str(_wave9_rival_data.get("name", "คู่ปรับซอย")),
			"tier": int(_wave9_rival_data.get("tier", 1)),
			"weapon_rarity": str(_wave9_rival_data.get("weapon_rarity", "C")),
		})
	)
	_combat_actions_row.add_child(_btn_bid_rival)

	_btn_retry_boss = Button.new()
	_btn_retry_boss.text = "ท้าบอสอีกครั้ง"
	_btn_retry_boss.visible = false
	_style_button(_btn_retry_boss, COLOR_WARN, COLOR_GOLD_BRIGHT, COLOR_CREAM)
	_btn_retry_boss.pressed.connect(func() -> void:
		_boss_farm_mode = false
		_spawn_wave(10)
	)
	_combat_actions_row.add_child(_btn_retry_boss)

	_btn_wave9_share_fb = Button.new()
	_btn_wave9_share_fb.text = "แชร์ FB"
	_btn_wave9_share_fb.visible = false
	_style_button(_btn_wave9_share_fb, Color("#1877f2"), COLOR_GOLD, COLOR_CREAM)
	_btn_wave9_share_fb.pressed.connect(func() -> void:
		var sm: Node = get_node_or_null("/root/ShareManager")
		if sm != null:
			sm.call("share_to_facebook", "ฉันชนะคู่ปรับเวฟ 9 ในเกม 2499 อันธพาลครองเมือง!", "wave9_win")
	)
	_combat_actions_row.add_child(_btn_wave9_share_fb)

	_btn_wave9_share_tg = Button.new()
	_btn_wave9_share_tg.text = "แชร์ TG"
	_btn_wave9_share_tg.visible = false
	_style_button(_btn_wave9_share_tg, Color("#0284c7"), COLOR_GOLD, COLOR_CREAM)
	_btn_wave9_share_tg.pressed.connect(func() -> void:
		var sm: Node = get_node_or_null("/root/ShareManager")
		if sm != null:
			sm.call("share_to_telegram", "ฉันชนะคู่ปรับเวฟ 9 ในเกม 2499 อันธพาลครองเมือง!", "wave9_win")
	)
	_combat_actions_row.add_child(_btn_wave9_share_tg)

	if COMBAT_MOVES_BAR_SCENE != null:
		_combat_moves_bar = COMBAT_MOVES_BAR_SCENE.instantiate()
		vbox.add_child(_combat_moves_bar)
		if _combat_moves_bar.has_signal("move_triggered"):
			_combat_moves_bar.connect("move_triggered", Callable(self, "_on_combat_move_triggered"))

	_sync_sidekick_visual()
	_spawn_wave(1)


func _sync_sidekick_visual() -> void:
	var passives: Dictionary = SaveManager.get_equipped_passives()
	var has_sidekick: bool = float(passives.get("sidekick_assist", 0.0)) > 0.0
	if has_sidekick:
		if _sidekick_node == null or not is_instance_valid(_sidekick_node):
			if player_avatar != null and player_avatar.get_parent() != null and KUNIO_AVATAR_SCENE != null:
				_sidekick_node = KUNIO_AVATAR_SCENE.instantiate() as Node2D
				_sidekick_node.name = "SidekickGunner"
				_sidekick_node.scale = Vector2(0.55, 0.55)
				_sidekick_node.position = player_avatar.position + Vector2(-42.0, 12.0)
				player_avatar.get_parent().add_child(_sidekick_node)
				if _sidekick_node.has_method("play_walk"):
					_sidekick_node.call("play_walk")
	else:
		if _sidekick_node != null and is_instance_valid(_sidekick_node):
			_sidekick_node.queue_free()
		_sidekick_node = null


var _combat_enemy_sprite: Sprite2D = null
var _enemy_bounce_tween: Tween = null
var _enemy_hit_tween: Tween = null
var _enemy_base_pos: Vector2 = Vector2(396.0, 212.0)
static var _enemy_tex_cache: Dictionary = {}


func _load_enemy_texture(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if _enemy_tex_cache.has(path):
		return _enemy_tex_cache[path] as Texture2D
	var tex: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	_enemy_tex_cache[path] = tex
	return tex


func _update_combat_enemy_sprite(sprite_path: String, is_boss: bool) -> void:
	if passerby_root == null:
		return
	var tex: Texture2D = _load_enemy_texture(sprite_path)
	if tex == null:
		if _combat_enemy_sprite != null and is_instance_valid(_combat_enemy_sprite):
			_combat_enemy_sprite.visible = false
		return
	if _combat_enemy_sprite == null or not is_instance_valid(_combat_enemy_sprite):
		_combat_enemy_sprite = Sprite2D.new()
		_combat_enemy_sprite.name = "CombatEnemySprite"
		_combat_enemy_sprite.centered = true
		passerby_root.add_child(_combat_enemy_sprite)
	_combat_enemy_sprite.texture = tex
	_combat_enemy_sprite.visible = true
	var s: float = 0.88 if is_boss else 0.62
	_enemy_base_pos = Vector2(396.0, 198.0 if is_boss else 212.0)
	_combat_enemy_sprite.position = _enemy_base_pos
	_combat_enemy_sprite.scale = Vector2(s, s)
	_combat_enemy_sprite.rotation_degrees = 0.0
	_combat_enemy_sprite.modulate = Color.WHITE
	if _enemy_bounce_tween != null and _enemy_bounce_tween.is_valid():
		_enemy_bounce_tween.kill()
	_enemy_bounce_tween = create_tween().set_loops()
	_enemy_bounce_tween.tween_property(_combat_enemy_sprite, "position:y", _enemy_base_pos.y - (8.0 if is_boss else 6.0), 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_enemy_bounce_tween.parallel().tween_property(_combat_enemy_sprite, "rotation_degrees", -4.0, 0.24)
	_enemy_bounce_tween.tween_property(_combat_enemy_sprite, "position:y", _enemy_base_pos.y, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_enemy_bounce_tween.parallel().tween_property(_combat_enemy_sprite, "rotation_degrees", 2.0, 0.24)


func _play_enemy_hit_feedback(is_heavy: bool = false) -> void:
	if _combat_enemy_sprite == null or not is_instance_valid(_combat_enemy_sprite) or not _combat_enemy_sprite.visible:
		return
	if _enemy_hit_tween != null and _enemy_hit_tween.is_valid():
		_enemy_hit_tween.kill()
	var kb_x: float = 22.0 if is_heavy else 12.0
	_combat_enemy_sprite.modulate = Color(2.2, 0.85, 0.85, 1.0) if is_heavy else Color(1.8, 1.8, 1.8, 1.0)
	_enemy_hit_tween = create_tween()
	_enemy_hit_tween.tween_property(_combat_enemy_sprite, "position:x", _enemy_base_pos.x + kb_x, 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_enemy_hit_tween.parallel().tween_property(_combat_enemy_sprite, "modulate", Color.WHITE, 0.14)
	_enemy_hit_tween.tween_property(_combat_enemy_sprite, "position:x", _enemy_base_pos.x, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _spawn_wave(wave_num: int) -> void:
	_current_wave = clampi(wave_num, 1, 10)
	var stage_num: int = SaveManager.get_current_stage()
	var stage_scale: float = 1.0 + float(stage_num - 1) * 0.45
	_enemy_stun_sec = 0.0
	_bleed_dot_sec = 0.0
	_bleed_dps = 0.0
	_enemy_atk_accum = 0.0
	_player_max_hp = 200.0 + float(SaveManager.computed_stats.get("PWR", 0.0)) * 3.0 + float(SaveManager.computed_stats.get("AURA", 0.0)) * 2.5
	if _current_wave == 1 or _current_wave >= 9:
		_player_hp = _player_max_hp
		_cheat_death_used_this_match = false

	var keep_wave9_actions: bool = (_current_wave == 10 and _wave9_defeated)
	if not keep_wave9_actions:
		_wave9_defeated = false
	_btn_reroll_rival.visible = false
	_btn_steal_rival.visible = keep_wave9_actions
	_btn_bid_rival.visible = keep_wave9_actions
	_btn_wave9_share_fb.visible = keep_wave9_actions
	_btn_wave9_share_tg.visible = keep_wave9_actions
	_btn_retry_boss.visible = _boss_farm_mode

	var enemy_sprite_path: String = ""
	var is_boss_wave: bool = false
	if _current_wave <= 8:
		var enemies: Array[Dictionary] = ConfigManager.get_idle_enemies()
		var e: Dictionary = enemies[randi() % enemies.size()] if not enemies.is_empty() else {"id": "soi_dog", "name": "หมาซอยปากจัด", "hp_mult": 1.0, "evade": 0.08, "cash_base": 45, "exp_base": 25, "swarm_min": 1, "swarm_max": 1}
		enemy_sprite_path = str(e.get("sprite_path", "res://assets/enemies/%s.webp" % str(e.get("id", "soi_dog"))))
		var smin: int = maxi(int(e.get("swarm_min", 1)), 1)
		var smax: int = maxi(int(e.get("swarm_max", 1)), smin)
		_enemy_swarm_count = randi_range(smin, smax)
		_enemy_name = "%s%s" % [str(e.get("name", "กุ๊ยซอย")), (" x%d" % _enemy_swarm_count) if _enemy_swarm_count > 1 else ""]
		_enemy_max_hp = round(90.0 * stage_scale * float(e.get("hp_mult", 1.0)) * float(_enemy_swarm_count))
		_enemy_evade = float(e.get("evade", 0.08))
		_enemy_cash_reward = int(round(float(e.get("cash_base", 45)) * stage_scale * float(_enemy_swarm_count)))
		_enemy_exp_reward = int(round(float(e.get("exp_base", 25)) * stage_scale * float(_enemy_swarm_count)))
		_combat_header_lbl.text = "Stage %d-%d (เวฟปกติ)"% [stage_num, _current_wave]
		_combat_boss_timer_lbl.text = ""
	elif _current_wave == 9:
		enemy_sprite_path = "res://assets/enemies/poser_biker.webp"
		_wave9_rival_data = SaveManager.pick_wave9_rival_snapshot(-1, _wave9_is_boss_retry)
		var rs: Dictionary = _wave9_rival_data.get("computed_rival_stats", {}) as Dictionary
		_enemy_swarm_count = 1
		_enemy_name = str(_wave9_rival_data.get("nameplate", "คู่ปรับซอย Lv.1"))
		_enemy_max_hp = maxf(round(160.0 * stage_scale + float(rs.get("PWR", 10.0)) * 4.0), 120.0)
		_enemy_evade = clampf(float(rs.get("AGI", 5.0)) * 0.003, 0.05, 0.25)
		_enemy_cash_reward = int(round(180.0 * stage_scale))
		_enemy_exp_reward = int(round(90.0 * stage_scale))
		_combat_header_lbl.text = "Stage %d-9 — คู่ปรับขวางซอย!"% stage_num
		_combat_boss_timer_lbl.text = "RIVAL"
		_btn_reroll_rival.visible = true
	else:
		is_boss_wave = true
		var bosses: Array[Dictionary] = ConfigManager.get_stage_bosses()
		var b: Dictionary = bosses[(stage_num - 1) % bosses.size()] if not bosses.is_empty() else {"id": "boss_market_matron", "name": "เจ๊ใหญ่คุมตลาดสด", "timer_sec": 30, "hp_mult": 4.2, "cash_base": 600, "exp_base": 280, "s_shard": 1}
		enemy_sprite_path = str(b.get("sprite_path", "res://assets/enemies/%s.webp" % str(b.get("id", "boss_market_matron"))))
		_enemy_swarm_count = 1
		_enemy_name = "BOSS: %s" % str(b.get("name", "บอสประจำด่าน"))
		_enemy_max_hp = round(180.0 * stage_scale * float(b.get("hp_mult", 4.2)))
		_enemy_evade = 0.08
		_enemy_cash_reward = int(round(float(b.get("cash_base", 600)) * stage_scale))
		_enemy_exp_reward = int(round(float(b.get("exp_base", 280)) * stage_scale))
		_boss_timer_sec = float(b.get("timer_sec", 30.0))
		_combat_header_lbl.text = "Stage %d-10 BOSS!"% stage_num
		_combat_boss_timer_lbl.text = "%.1fs" % _boss_timer_sec

	_enemy_hp = _enemy_max_hp
	_update_combat_enemy_sprite(enemy_sprite_path, is_boss_wave)
	if is_boss_wave:
		_play_bgm("bgm_boss")
	else:
		_play_bgm("bgm_soi")
	if enemy_sprite_path.contains("dog") or enemy_sprite_path.contains("alpha"):
		_play_sfx("dog_bark")
	_sync_sidekick_visual()

	# Patch D: Wave-start passives (wave_start_stun & wave_entry_ram)
	var passives: Dictionary = SaveManager.get_equipped_passives()
	var start_stun: float = float(passives.get("wave_start_stun", 0.0))
	if start_stun > 0.0:
		_enemy_stun_sec = maxf(_enemy_stun_sec, start_stun)
		_spawn_floating_text("คำรามสตั๊น %.1fs!"% start_stun, Vector2(180.0, 96.0), COLOR_GOLD_BRIGHT)

	var ram_mult: float = float(passives.get("wave_entry_ram", 0.0))
	if ram_mult > 0.0:
		var pwr: float = maxf(float(SaveManager.computed_stats.get("PWR", 5.0)), 5.0)
		var ram_dmg: float = (22.0 + pwr * 1.8) * ram_mult
		_spawn_floating_text("รถจี๊ปพุ่งชน! -%.0f"% ram_dmg, Vector2(170.0, 112.0), COLOR_GOLD_BRIGHT)
		_apply_enemy_damage(ram_dmg, "รถจี๊ปทหารพุ่งชนเปิดเวฟ! -%.0f"% ram_dmg)
		return

	_refresh_combat_ui()


func _tick_patch_c_idle_combat(delta: float) -> void:
	if _combat_card == null:
		return
	if _wave9_reroll_cd > 0.0:
		_wave9_reroll_cd = maxf(_wave9_reroll_cd - delta, 0.0)
		if _btn_reroll_rival != null:
			_btn_reroll_rival.disabled = _wave9_reroll_cd > 0.0
			_btn_reroll_rival.text = ("เปลี่ยน (%.0fs)" % _wave9_reroll_cd) if _wave9_reroll_cd > 0.0 else "เปลี่ยนคู่ปรับ"

	if _combat_log_lock_timer > 0.0:
		_combat_log_lock_timer = maxf(_combat_log_lock_timer - delta, 0.0)
	if _enemy_stun_sec > 0.0:
		_enemy_stun_sec = maxf(_enemy_stun_sec - delta, 0.0)
	if _true_hit_sec > 0.0:
		_true_hit_sec = maxf(_true_hit_sec - delta, 0.0)
	if _summon_boys_sec > 0.0:
		_summon_boys_sec = maxf(_summon_boys_sec - delta, 0.0)

	# Bleed DoT tick (wp_barbed_bat)
	if _bleed_dot_sec > 0.0 and _enemy_hp > 0.0:
		_bleed_dot_sec = maxf(_bleed_dot_sec - delta, 0.0)
		_apply_enemy_damage(_bleed_dps * delta, "เลือดไหลต่อเนื่อง...")
		if _enemy_hp <= 0.0:
			return

	if _current_wave == 10 and _enemy_hp > 0.0:
		_boss_timer_sec -= delta
		_combat_boss_timer_lbl.text = "%.1fs" % maxf(_boss_timer_sec, 0.0)
		if _boss_timer_sec <= 0.0:
			_boss_farm_mode = true
			_wave9_is_boss_retry = true
			_combat_log_lbl.text = "หมดเวลาบอส! วนฟาร์มเวฟ 1–9 และกด [ท้าบอสอีกครั้ง] เมื่อพร้อม"
			_spawn_wave(1)
			return

	var passives: Dictionary = SaveManager.get_equipped_passives()
	var agi: float = maxf(float(SaveManager.computed_stats.get("AGI", 0.0)), 0.0)
	var walk_spd_bonus: float = float(passives.get("wave_walk_speed", 0.0))
	var atk_interval: float = clampf(1.05 / (1.0 + agi * 0.015 + walk_spd_bonus), 0.28, 1.1)
	if bool(passives.get("double_sandal_max_spd", false)):
		atk_interval = 0.26

	_attack_accum += delta
	if _attack_accum >= atk_interval:
		_attack_accum = 0.0
		_perform_idle_attack()
		if _combat_moves_bar != null and _combat_moves_bar.has_method("tick_auto_cast"):
			_combat_moves_bar.call("tick_auto_cast")

	# Sidekick assist periodic shot (fx_righthand_gunner)
	var sidekick_mult: float = float(passives.get("sidekick_assist", 0.0))
	if sidekick_mult > 0.0 and _enemy_hp > 0.0:
		_sidekick_shot_accum += delta
		if _sidekick_shot_accum >= 1.6:
			_sidekick_shot_accum = 0.0
			var pwr: float = maxf(float(SaveManager.computed_stats.get("PWR", 5.0)), 5.0)
			var sk_dmg: float = (18.0 + pwr * 1.6) * sidekick_mult
			_spawn_floating_text("ปัง! -%.0f"% sk_dmg, Vector2(150.0, 130.0), COLOR_GOLD_BRIGHT)
			_apply_enemy_damage(sk_dmg, "ลูกน้องมือขวาช่วยยิงเสริม! -%.0f"% sk_dmg)

	# Enemy counter-attack (Boss / Rival / regular waves) triggering Miracle Passives
	if _enemy_hp > 0.0 and _enemy_stun_sec <= 0.0:
		_enemy_atk_accum += delta
		var enemy_interval: float = 1.8 if _current_wave >= 9 else 2.6
		if _enemy_atk_accum >= enemy_interval:
			_enemy_atk_accum = 0.0
			var stage_scale: float = 1.0 + float(SaveManager.get_current_stage() - 1) * 0.45
			var raw_enemy_dmg: float = (14.0 if _current_wave <= 8 else (28.0 if _current_wave == 9 else 42.0)) * stage_scale
			apply_incoming_damage(raw_enemy_dmg, _current_wave >= 9)


func apply_incoming_damage(raw_dmg: float, is_boss_or_arena: bool = false, force_invuln_block: bool = false) -> Dictionary:
	var passives: Dictionary = SaveManager.get_equipped_passives()
	var dmg: float = maxf(raw_dmg, 0.0)
	_last_miracle_text = ""

	# 1. Evade check (e.g. dr_leather_jacket +20%)
	var evade_ch: float = float(passives.get("evade", 0.0))
	if not force_invuln_block and evade_ch > 0.0 and randf() < evade_ch:
		_spawn_floating_text("พลิ้วหลบ!", Vector2(120.0, 120.0), Color("#38bdf8"))
		return {"blocked": false, "evaded": true, "cheated_death": false, "damage_taken": 0.0, "remaining_hp": _player_hp, "floating_text": "พลิ้วหลบ!"}

	# 2. Amulet S+ invulnerable_block ("เหนียว!" / "ไม่เข้า!")
	var block_ch: float = float(passives.get("invulnerable_block_chance", 0.0))
	if (force_invuln_block and block_ch > 0.0) or (block_ch > 0.0 and randf() < block_ch):
		var block_txt: String = "เหนียว!" if (randi() % 2 == 0) else "ไม่เข้า!"
		_last_miracle_text = block_txt
		_play_sfx("block_invuln")
		_spawn_floating_text(block_txt, Vector2(78.0, 96.0), COLOR_GOLD_BRIGHT, 26, 2.2)
		if _combat_log_lbl != null:
			_combat_log_lbl.text = "[พุทธคุณ] %s (กันดาเมจ 100%%)" % block_txt
			_combat_log_lbl.add_theme_color_override("font_color", COLOR_GOLD_BRIGHT.darkened(0.15))
			_combat_log_lock_timer = 2.2
		return {"blocked": true, "evaded": false, "cheated_death": false, "damage_taken": 0.0, "remaining_hp": _player_hp, "floating_text": block_txt}

	# 3. Boss damage reduction (am_tiger_takrut -20%)
	if is_boss_or_arena:
		var boss_red: float = float(passives.get("boss_dmg_reduce", 0.0))
		if boss_red > 0.0:
			dmg *= (1.0 - boss_red)

	# 4. Reflect damage (am_leklai_2499 25%)
	var reflect_pct: float = float(passives.get("reflect_dmg", 0.0))
	var reflected: float = 0.0
	if reflect_pct > 0.0 and dmg > 0.0 and _enemy_hp > 0.0:
		reflected = dmg * reflect_pct
		_apply_enemy_damage(reflected, "[เหล็กไหล] สะท้อนดาเมจ -%.0f!" % reflected)

	# 5. Cheat death once (am_benjapakee_soiluek — survive lethal hit at 25% HP with golden flash + "แคล้วคลาด!")
	var has_cheat_death: bool = bool(passives.get("cheat_death_once", false))
	if (_player_hp - dmg) <= 0.0 and has_cheat_death and not _cheat_death_used_this_match and is_boss_or_arena:
		_cheat_death_used_this_match = true
		_player_hp = maxf(round(_player_max_hp * 0.25), 1.0)
		_last_miracle_text = "แคล้วคลาด!"
		_play_sfx("cheat_death_gong")
		_spawn_floating_text("แคล้วคลาด!", Vector2(64.0, 92.0), Color("#fde047"), 26, 2.5)
		_play_golden_flash()
		if _combat_log_lbl != null:
			_combat_log_lbl.text = "[แคล้วคลาด!] ชุดเบญจภาคีช่วยชีวิต รอดตายที่ 25% HP!"
			_combat_log_lbl.add_theme_color_override("font_color", COLOR_CRIMSON)
			_combat_log_lock_timer = 2.5
		return {
			"blocked": false,
			"evaded": false,
			"cheated_death": true,
			"damage_taken": 0.0,
			"remaining_hp": _player_hp,
			"reflected_dmg": reflected,
			"floating_text": "แคล้วคลาด!",
		}

	_player_hp = maxf(_player_hp - dmg, 0.0)
	if _player_hp <= 0.0:
		# Reset player HP for next wave attempt (or drop boss into farm mode)
		_player_hp = _player_max_hp
		if _current_wave == 10:
			_boss_farm_mode = true
			_wave9_is_boss_retry = true
			_spawn_wave(1)

	return {
		"blocked": false,
		"evaded": false,
		"cheated_death": false,
		"damage_taken": dmg,
		"remaining_hp": _player_hp,
		"reflected_dmg": reflected,
		"floating_text": "",
	}


func debug_jump_to_boss_and_hit(mode: String = "cheat_death") -> Dictionary:
	_boss_farm_mode = false
	_spawn_wave(10)
	_cheat_death_used_this_match = false
	_player_hp = 50.0
	if mode == "invuln":
		return apply_incoming_damage(120.0, true, true)
	# Ensure cheat_death visual test hits deterministically in browser QA
	var res: Dictionary = {}
	for _i in range(25):
		_player_hp = 50.0
		_cheat_death_used_this_match = false
		res = apply_incoming_damage(9999.0, true, false)
		if bool(res.get("cheated_death", false)):
			break
		if not bool(res.get("blocked", false)) and not bool(res.get("evaded", false)):
			break
	return res


func _play_golden_flash() -> void:
	if patrol_stage_panel == null:
		return
	var flash := ColorRect.new()
	flash.color = Color(1.0, 0.9, 0.3, 0.55)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	patrol_stage_panel.add_child(flash)
	var tw: Tween = create_tween()
	tw.tween_property(flash, "modulate:a", 0.0, 0.45)
	tw.tween_callback(flash.queue_free)


func _spawn_vespa_stage_clear_flex() -> void:
	if patrol_stage_panel == null:
		return
	_spawn_floating_text("เวสป้า 1956 ซิ่งโชว์!", Vector2(120.0, 84.0), COLOR_GOLD_BRIGHT, 16, 1.5)
	var vespa := Label.new()
	vespa.text = ">> เวสป้า 1956 <<"
	vespa.add_theme_font_size_override("font_size", 18)
	vespa.add_theme_color_override("font_color", COLOR_GOLD_BRIGHT)
	vespa.position = Vector2(-120.0, 165.0)
	floating_text_layer.add_child(vespa)
	var tw: Tween = create_tween()
	tw.tween_property(vespa, "position:x", 560.0, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(vespa.queue_free)


func _perform_idle_attack() -> void:
	if _enemy_hp <= 0.0:
		return
	var passives: Dictionary = SaveManager.get_equipped_passives()
	var dex: float = maxf(float(SaveManager.computed_stats.get("DEX", 0.0)), 0.0)
	var acc_bonus: float = float(passives.get("accuracy_vs_fast", 0.0))
	var eff_evade: float = 0.0 if _true_hit_sec > 0.0 else maxf(_enemy_evade - (dex * 0.004) - acc_bonus, 0.0)
	if randf() < eff_evade:
		_combat_log_lbl.text = "MISS! %s หลบพ้น (เพิ่ม DEX / แว่นดำเรย์แบน!)" % _enemy_name
		return

	_hit_counter += 1
	var pwr: float = maxf(float(SaveManager.computed_stats.get("PWR", 5.0)), 5.0)
	var lck: float = maxf(float(SaveManager.computed_stats.get("LCK", 0.0)), 0.0)
	var crit_chance: float = clampf(0.08 + lck * 0.004 + float(passives.get("crit_chance_bonus", 0.0)), 0.08, 0.70)
	var crit_mult: float = maxf(float(passives.get("crit_dmg_mult", 1.75)), 1.75)
	var is_crit: bool = randf() < crit_chance
	var dmg: float = (18.0 + pwr * 1.8) * (crit_mult if is_crit else 1.0)

	# Weapon & Drip offensive passives
	var extra_tag: String = ""
	if int(passives.get("bounce_hit", 0)) >= 2 and _enemy_swarm_count > 1:
		dmg *= 1.35
		extra_tag = " [ช้างดาวชิ่ง 2 เป้า]"
	if float(passives.get("piercing_wave", 0.0)) > 0.0:
		dmg *= float(passives.get("piercing_wave", 1.6))
		extra_tag = " [ลูกซองทะลุคลื่น]"
	if int(passives.get("rapid_barrage_zoom", 0)) >= 3 and (_hit_counter % 4 == 0):
		dmg *= 1.5
		extra_tag = " [เหล็กไหลรัว 3 ชุด!]"
	if bool(passives.get("double_sandal_max_spd", false)):
		dmg *= 1.25
		extra_tag = " [ช้างดาวคู่ x2]"
	if float(passives.get("bleed_dot", 0.0)) > 0.0:
		_bleed_dot_sec = 3.0
		_bleed_dps = dmg * float(passives.get("bleed_dot", 0.25)) * 0.5
	var aoe_n: int = int(passives.get("aoe_every_n_hits", 0))
	if aoe_n > 0 and (_hit_counter % aoe_n == 0):
		dmg *= 1.65
		extra_tag = "[คลื่นเสียงกีตาร์ AoE!]"
		_spawn_floating_text("คลื่นเสียง AoE!", Vector2(180.0, 100.0), COLOR_GOLD_BRIGHT)

	if _summon_boys_sec > 0.0:
		dmg *= 1.45
	_play_sfx("crit_hit" if is_crit else "punch", 0.08)
	_apply_enemy_damage(dmg, ("CRIT! -%.0f%s" % [dmg, extra_tag]) if is_crit else ("-%.0f%s" % [dmg, extra_tag]))


func _on_combat_move_triggered(move_data: Dictionary, level: int) -> void:
	var pwr: float = maxf(float(SaveManager.computed_stats.get("PWR", 5.0)), 5.0)
	var aura: float = maxf(float(SaveManager.computed_stats.get("AURA", 0.0)), 0.0)
	var hits: int = maxi(int(move_data.get("hits", 1)), 1)
	var pm: float = float(move_data.get("power_mult", 1.2)) * (1.0 + float(level - 1) * 0.12)
	var total_dmg: float = (20.0 + pwr * 2.0 + (aura * 1.5 if str(move_data.get("scale_stat", "")) == "AURA" else 0.0)) * pm * float(hits)
	if bool(move_data.get("true_hit", false)):
		_true_hit_sec = 4.0
	if float(move_data.get("stun_sec", 0.0)) > 0.0:
		_enemy_stun_sec = float(move_data.get("stun_sec", 2.0))
	if float(move_data.get("summon_sec", 0.0)) > 0.0:
		_summon_boys_sec = float(move_data.get("summon_sec", 3.0))
	var mid: String = str(move_data.get("id", ""))
	if mid == "changdao_boomerang":
		_play_sfx("throw_sandal")
	elif mid == "guitar_soundwave":
		_play_sfx("guitar_chord")
	elif mid == "whistle_gang_rush":
		_play_sfx("whistle")
	else:
		_play_sfx("crit_hit")
	_apply_enemy_damage(total_dmg, "%s (Lv.%d)! -%.0f"% [str(move_data.get("name", "")), level, total_dmg])


func _apply_enemy_damage(dmg: float, label_text: String) -> void:
	_enemy_hp = maxf(_enemy_hp - dmg, 0.0)
	_play_enemy_hit_feedback(label_text.contains("CRIT") or label_text.contains("Lv."))
	if _combat_log_lbl != null and _combat_log_lock_timer <= 0.0:
		_combat_log_lbl.text = label_text
		_combat_log_lbl.add_theme_color_override("font_color", COLOR_GOLD)
	if _enemy_hp <= 0.0:
		_handle_enemy_defeated()
	_refresh_combat_ui()


func _handle_enemy_defeated() -> void:
	_play_sfx("coin")
	var passives: Dictionary = SaveManager.get_equipped_passives()
	var cha: float = maxf(float(SaveManager.computed_stats.get("CHA", 0.0)), 0.0)
	var lck: float = maxf(float(SaveManager.computed_stats.get("LCK", 0.0)), 0.0)
	var cash_passive_mult: float = 1.0 + float(passives.get("cash_mult", 0.0))
	var cash_gain: int = int(round(float(_enemy_cash_reward) * (1.0 + cha * 0.01) * cash_passive_mult))
	var exp_gain: int = int(round(float(_enemy_exp_reward) * (1.0 + lck * 0.008)))
	if _current_wave == 9:
		cash_gain *= 2
		exp_gain *= 2
		_wave9_defeated = true
		_btn_steal_rival.visible = true
		_btn_bid_rival.visible = true
		_btn_wave9_share_fb.visible = true
		_btn_wave9_share_tg.visible = true
		SaveManager.add_cash(cash_gain)
		SaveManager.add_exp(exp_gain, false)
		_combat_log_lbl.text = "ชนะคู่ปรับเวฟ 9! +%d$ +%d EXP (x2) กดล้วง/ซื้อตัว/แชร์!"% [cash_gain, exp_gain]
		_spawn_wave(10)
		return
	elif _current_wave == 10:
		SaveManager.add_cash(cash_gain)
		SaveManager.add_exp(exp_gain, false)
		SaveManager.add_shards("S", 1)
		_boss_farm_mode = false
		_wave9_is_boss_retry = false
		if bool(passives.get("stage_clear_vespa", false)):
			_spawn_vespa_stage_clear_flex()
		var new_st: int = SaveManager.advance_stage()
		_combat_log_lbl.text = "ปราบบอสสำเร็จ! ขึ้น Stage %d (+%d$, +1 S Shard)"% [new_st, cash_gain]
		_spawn_wave(1)
		return
	else:
		SaveManager.add_cash(cash_gain)
		SaveManager.add_exp(exp_gain, false)
		var next_w: int = _current_wave + 1
		if _boss_farm_mode and next_w >= 10:
			next_w = 1
		_spawn_wave(next_w)


func _on_reroll_rival_pressed() -> void:
	if _wave9_reroll_cd > 0.0:
		return
	var cfg: Dictionary = ConfigManager.get_wave9_rival_config()
	_wave9_reroll_cd = float(cfg.get("reroll_cd_sec", 30.0))
	_wave9_rival_data = SaveManager.pick_wave9_rival_snapshot(-1, _wave9_is_boss_retry)
	_enemy_name = str(_wave9_rival_data.get("nameplate", "คู่ปรับซอย"))
	_enemy_hp = _enemy_max_hp
	_refresh_combat_ui()


func _refresh_combat_ui() -> void:
	if _combat_enemy_name_lbl == null:
		return
	_combat_enemy_name_lbl.text = "%s  (HP %.0f / %.0f)" % [_enemy_name, _enemy_hp, _enemy_max_hp]
	_combat_enemy_hp_bar.max_value = maxf(_enemy_max_hp, 1.0)
	_combat_enemy_hp_bar.value = _enemy_hp

