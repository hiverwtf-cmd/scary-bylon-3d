class_name MobileControls
extends Control

signal interact_requested
signal flashlight_requested
signal look_dragged(delta: Vector2)

var move_vector: Vector2 = Vector2.ZERO
var is_sprinting: bool = false

var action_btn: Button
var flash_btn: Button

var _joy_touch_idx: int = -1
var _look_touch_idx: int = -1
var _joy_knob_offset: Vector2 = Vector2.ZERO

const JOY_RADIUS := 62.0
const KNOB_RADIUS := 24.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_buttons()
	get_viewport().size_changed.connect(func() -> void: queue_redraw())


func _build_buttons() -> void:
	var btn_box := HBoxContainer.new()
	btn_box.anchor_left = 1.0
	btn_box.anchor_right = 1.0
	btn_box.anchor_top = 1.0
	btn_box.anchor_bottom = 1.0
	btn_box.offset_left = -212.0
	btn_box.offset_right = -24.0
	btn_box.offset_top = -124.0
	btn_box.offset_bottom = -28.0
	btn_box.alignment = BoxContainer.ALIGNMENT_END
	btn_box.add_theme_constant_override("separation", 14)
	add_child(btn_box)

	flash_btn = Button.new()
	flash_btn.text = "F\nСВЕТ"
	flash_btn.focus_mode = Control.FOCUS_NONE
	flash_btn.custom_minimum_size = Vector2(76, 72)
	flash_btn.size_flags_vertical = Control.SIZE_SHRINK_END
	flash_btn.add_theme_font_size_override("font_size", 14)
	flash_btn.add_theme_stylebox_override("normal", _make_btn_style(Color(0.08, 0.08, 0.12, 0.72), Color(0.5, 0.55, 0.65, 0.8)))
	flash_btn.add_theme_stylebox_override("pressed", _make_btn_style(Color(0.35, 0.30, 0.10, 0.88), Color(1.0, 0.88, 0.35)))
	flash_btn.pressed.connect(func() -> void: flashlight_requested.emit())
	btn_box.add_child(flash_btn)

	action_btn = Button.new()
	action_btn.text = "E\nДЕЙСТВИЕ"
	action_btn.focus_mode = Control.FOCUS_NONE
	action_btn.custom_minimum_size = Vector2(96, 92)
	action_btn.add_theme_font_size_override("font_size", 15)
	action_btn.add_theme_stylebox_override("normal", _make_btn_style(Color(0.14, 0.04, 0.04, 0.76), Color(0.75, 0.25, 0.25, 0.85)))
	action_btn.add_theme_stylebox_override("pressed", _make_btn_style(Color(0.55, 0.12, 0.10, 0.92), Color(1.0, 0.85, 0.35)))
	action_btn.pressed.connect(func() -> void: interact_requested.emit())
	btn_box.add_child(action_btn)


func _make_btn_style(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.corner_radius_top_left = 14
	sb.corner_radius_top_right = 14
	sb.corner_radius_bottom_left = 14
	sb.corner_radius_bottom_right = 14
	return sb


func _get_joy_center() -> Vector2:
	var sz := get_viewport_rect().size
	return Vector2(108.0, sz.y - 104.0)


func set_flashlight_state(is_on: bool) -> void:
	if is_on:
		flash_btn.add_theme_stylebox_override("normal", _make_btn_style(Color(0.36, 0.30, 0.06, 0.85), Color(1.0, 0.88, 0.35)))
		flash_btn.add_theme_color_override("font_color", Color(1.0, 0.94, 0.55))
	else:
		flash_btn.add_theme_stylebox_override("normal", _make_btn_style(Color(0.08, 0.08, 0.12, 0.72), Color(0.5, 0.55, 0.65, 0.8)))
		flash_btn.add_theme_color_override("font_color", Color(0.88, 0.90, 0.94))


func set_action_hint(active: bool) -> void:
	if active:
		action_btn.add_theme_stylebox_override("normal", _make_btn_style(Color(0.42, 0.24, 0.04, 0.88), Color(1.0, 0.85, 0.30)))
		action_btn.add_theme_color_override("font_color", Color(1.0, 0.95, 0.65))
	else:
		action_btn.add_theme_stylebox_override("normal", _make_btn_style(Color(0.14, 0.04, 0.04, 0.70), Color(0.65, 0.22, 0.22, 0.75)))
		action_btn.add_theme_color_override("font_color", Color(0.92, 0.88, 0.88))


func reset_touch() -> void:
	_joy_touch_idx = -1
	_look_touch_idx = -1
	_joy_knob_offset = Vector2.ZERO
	move_vector = Vector2.ZERO
	is_sprinting = false
	queue_redraw()


func _is_over_buttons(pos: Vector2) -> bool:
	return action_btn.get_global_rect().grow(10.0).has_point(pos) or flash_btn.get_global_rect().grow(10.0).has_point(pos)


func _input(event: InputEvent) -> void:
	if not visible:
		return

	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		var sz := get_viewport_rect().size
		if st.pressed:
			if _is_over_buttons(st.position):
				return
			# Left 42% bottom area -> Virtual Joystick
			if st.position.x < sz.x * 0.42 and st.position.y > sz.y * 0.35 and _joy_touch_idx == -1:
				_joy_touch_idx = st.index
				_update_joystick(st.position)
			elif _look_touch_idx == -1:
				_look_touch_idx = st.index
		else:
			if st.index == _joy_touch_idx:
				_joy_touch_idx = -1
				_joy_knob_offset = Vector2.ZERO
				move_vector = Vector2.ZERO
				is_sprinting = false
				queue_redraw()
			elif st.index == _look_touch_idx:
				_look_touch_idx = -1

	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _joy_touch_idx:
			_update_joystick(sd.position)
		elif sd.index == _look_touch_idx:
			look_dragged.emit(sd.relative)


func _update_joystick(touch_pos: Vector2) -> void:
	var center := _get_joy_center()
	var delta := touch_pos - center
	var dist := delta.length()
	var clamped := delta.limit_length(JOY_RADIUS)
	_joy_knob_offset = clamped
	if dist > 8.0:
		var norm := clamped / JOY_RADIUS
		# X: left(-)/right(+), Y: forward(-)/back(+) matches Input.get_axis
		move_vector = Vector2(norm.x, norm.y)
		is_sprinting = dist > JOY_RADIUS * 0.85
	else:
		move_vector = Vector2.ZERO
		is_sprinting = false
	queue_redraw()


func _draw() -> void:
	var c := _get_joy_center()
	draw_circle(c, JOY_RADIUS, Color(0.06, 0.04, 0.05, 0.48))
	draw_arc(c, JOY_RADIUS, 0.0, TAU, 32, Color(0.85, 0.25, 0.25, 0.65), 2.5)
	draw_arc(c, JOY_RADIUS * 0.45, 0.0, TAU, 24, Color(1.0, 1.0, 1.0, 0.16), 1.5)
	var knob_pos := c + _joy_knob_offset
	var knob_col := Color(1.0, 0.45, 0.25, 0.85) if is_sprinting else Color(0.92, 0.88, 0.86, 0.78)
	draw_circle(knob_pos, KNOB_RADIUS, knob_col)
