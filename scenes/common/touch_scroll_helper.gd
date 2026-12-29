class_name TouchScrollHelper
extends Node

## Enables silky-smooth mobile touch & mouse-drag scrolling with inertia on any ScrollContainer,
## and automatically sets MOUSE_FILTER_PASS on descendant layout/panel nodes so cards never eat drags.

const DRAG_DEADZONE_PX := 14.0
const INERTIA_DECAY := 7.5
const MAX_INERTIA_SPEED := 2200.0

var _scroll: ScrollContainer = null
var _pressing: bool = false
var _dragging: bool = false
var _press_pos: Vector2 = Vector2.ZERO
var _last_y: float = 0.0
var _velocity_y: float = 0.0
var _active_touch_idx: int = -1


static func attach(scroll: ScrollContainer) -> TouchScrollHelper:
	if scroll == null or not is_instance_valid(scroll):
		return null
	var existing: Node = scroll.get_node_or_null("TouchScrollHelper")
	if existing is TouchScrollHelper:
		(existing as TouchScrollHelper).refresh_child_mouse_filters()
		return existing as TouchScrollHelper
	var helper := TouchScrollHelper.new()
	helper.name = "TouchScrollHelper"
	scroll.add_child(helper)
	return helper


func _ready() -> void:
	_scroll = get_parent() as ScrollContainer
	if _scroll == null:
		set_process(false)
		set_process_input(false)
		return
	_scroll.scroll_deadzone = int(DRAG_DEADZONE_PX)
	_scroll.follow_focus = false
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	refresh_child_mouse_filters()
	if not _scroll.child_entered_tree.is_connected(_on_descendant_added):
		_scroll.child_entered_tree.connect(_on_descendant_added)
	set_process(true)
	set_process_input(true)


func refresh_child_mouse_filters() -> void:
	if _scroll == null:
		return
	for ch in _scroll.get_children():
		if ch != self:
			_apply_pass_recursive(ch)


func _on_descendant_added(node: Node) -> void:
	if node == self:
		return
	_apply_pass_recursive(node)


func _apply_pass_recursive(node: Node) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node is Control:
		var ctrl: Control = node as Control
		# Interactive widgets keep PASS so ScrollContainer can still intercept drags above deadzone
		if ctrl is BaseButton or ctrl is LineEdit or ctrl is SpinBox or ctrl is Slider or ctrl is OptionButton:
			if ctrl.mouse_filter == Control.MOUSE_FILTER_STOP:
				ctrl.mouse_filter = Control.MOUSE_FILTER_PASS
		elif ctrl is PanelContainer or ctrl is Panel or ctrl is MarginContainer or ctrl is BoxContainer or ctrl is GridContainer or ctrl is CenterContainer or ctrl is FlowContainer:
			ctrl.mouse_filter = Control.MOUSE_FILTER_PASS
		elif ctrl is TextureRect or ctrl is Label or ctrl is RichTextLabel or ctrl is ProgressBar or ctrl is ColorRect:
			if ctrl.mouse_filter == Control.MOUSE_FILTER_STOP:
				ctrl.mouse_filter = Control.MOUSE_FILTER_PASS
	if not node.child_entered_tree.is_connected(_on_descendant_added):
		node.child_entered_tree.connect(_on_descendant_added)
	for ch in node.get_children():
		_apply_pass_recursive(ch)


func _get_my_canvas_layer() -> int:
	var n: Node = _scroll
	while n != null:
		if n is CanvasLayer:
			return (n as CanvasLayer).layer
		n = n.get_parent()
	return 0


func _is_blocked_by_higher_modal() -> bool:
	var vfx: Node = get_node_or_null("/root/VfxManager")
	if vfx == null:
		return false
	var my_layer: int = _get_my_canvas_layer()
	for ch in vfx.get_children():
		if ch is CanvasLayer:
			var cl: CanvasLayer = ch as CanvasLayer
			if cl.layer <= my_layer or cl.layer < 100 or not cl.visible:
				continue
			for m in cl.get_children():
				if m is Control and (m as Control).visible and (m as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE:
					return true
	return false


func _is_point_inside_scroll(global_pt: Vector2) -> bool:
	if _scroll == null or not _scroll.is_visible_in_tree():
		return false
	if _is_blocked_by_higher_modal():
		return false
	return _scroll.get_global_rect().has_point(global_pt)


func _input(event: InputEvent) -> void:
	if _scroll == null or not _scroll.is_visible_in_tree() or _is_blocked_by_higher_modal():
		_pressing = false
		_dragging = false
		return

	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed:
			if _active_touch_idx == -1 and _is_point_inside_scroll(st.position):
				_active_touch_idx = st.index
				_pressing = true
				_dragging = false
				_press_pos = st.position
				_last_y = st.position.y
				_velocity_y = 0.0
		elif st.index == _active_touch_idx:
			_active_touch_idx = -1
			_pressing = false
			_dragging = false
		return

	if event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		if _pressing and sd.index == _active_touch_idx:
			var dy_total: float = absf(sd.position.y - _press_pos.y)
			if not _dragging and dy_total >= DRAG_DEADZONE_PX:
				_dragging = true
			if _dragging:
				var dy: float = sd.position.y - _last_y
				_scroll.scroll_vertical = maxi(0, _scroll.scroll_vertical - int(round(dy)))
				_velocity_y = clampf(-sd.velocity.y, -MAX_INERTIA_SPEED, MAX_INERTIA_SPEED)
				_last_y = sd.position.y
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if _is_point_inside_scroll(mb.position):
					_pressing = true
					_dragging = false
					_press_pos = mb.position
					_last_y = mb.position.y
					_velocity_y = 0.0
			else:
				_pressing = false
				_dragging = false
		return

	if event is InputEventMouseMotion and _pressing and _active_touch_idx == -1:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		var dy_total: float = absf(mm.position.y - _press_pos.y)
		if not _dragging and dy_total >= DRAG_DEADZONE_PX:
			_dragging = true
		if _dragging:
			var dy: float = mm.position.y - _last_y
			_scroll.scroll_vertical = maxi(0, _scroll.scroll_vertical - int(round(dy)))
			_velocity_y = clampf(-mm.velocity.y * 0.65, -MAX_INERTIA_SPEED, MAX_INERTIA_SPEED)
			_last_y = mm.position.y


func _process(delta: float) -> void:
	if _scroll == null or _pressing or absf(_velocity_y) < 12.0:
		if not _pressing:
			_velocity_y = 0.0
		return
	var step_px: int = int(round(_velocity_y * delta))
	if step_px != 0:
		var prev_v: int = _scroll.scroll_vertical
		_scroll.scroll_vertical = maxi(0, prev_v + step_px)
		if _scroll.scroll_vertical == prev_v:
			_velocity_y = 0.0
			return
	_velocity_y = lerpf(_velocity_y, 0.0, clampf(INERTIA_DECAY * delta, 0.0, 1.0))
