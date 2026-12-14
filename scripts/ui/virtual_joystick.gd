class_name KitchenJoystick
extends Control
## Sleek circular on-screen Virtual Joystick for free movement around the 3D kitchen.
## Supports independent multi-touch tracking (so left thumb walks while right thumb
## cooks or orbits camera) as well as desktop mouse click-drag inside the ring.

signal joystick_moved(vector: Vector2) # x = strafe (-1..1), y = forward (-1..1, +1 is up/forward)

@export var base_radius: float = 54.0
@export var knob_radius: float = 22.0
@export var deadzone: float = 0.12

var output_vector: Vector2 = Vector2.ZERO
var _active_touch_idx: int = -1
var _mouse_active: bool = false
var _knob_offset: Vector2 = Vector2.ZERO


func _ready() -> void:
	custom_minimum_size = Vector2(base_radius * 2.0 + 16.0, base_radius * 2.0 + 16.0)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(queue_redraw)


func _get_center() -> Vector2:
	return size * 0.5


func _is_point_in_ring(local_pos: Vector2) -> bool:
	return local_pos.distance_to(_get_center()) <= base_radius + 14.0


func is_active() -> bool:
	return _active_touch_idx != -1 or _mouse_active


func _gui_input(event: InputEvent) -> void:
	if not visible:
		return

	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			if _active_touch_idx == -1 and _is_point_in_ring(st.position):
				_active_touch_idx = st.index
				_update_stick(st.position)
				accept_event()
		elif st.index == _active_touch_idx:
			_reset_stick()
			accept_event()

	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _active_touch_idx:
			_update_stick(sd.position)
			accept_event()

	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and _is_point_in_ring(mb.position):
				_mouse_active = true
				_update_stick(mb.position)
				accept_event()
			elif not mb.pressed and _mouse_active:
				_reset_stick()
				accept_event()

	elif event is InputEventMouseMotion and _mouse_active:
		_update_stick((event as InputEventMouseMotion).position)
		accept_event()


func _input(event: InputEvent) -> void:
	# Ensure release outside the control bounds still cleanly resets the stick
	if _active_touch_idx != -1:
		if event is InputEventScreenTouch:
			var st := event as InputEventScreenTouch
			if not st.pressed and st.index == _active_touch_idx:
				_reset_stick()
		elif event is InputEventScreenDrag:
			var sd := event as InputEventScreenDrag
			if sd.index == _active_touch_idx:
				var local_p: Vector2 = sd.position - global_position
				_update_stick(local_p)
	elif _mouse_active:
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
				_reset_stick()
		elif event is InputEventMouseMotion:
			var local_p: Vector2 = (event as InputEventMouseMotion).position - global_position
			_update_stick(local_p)


func _update_stick(local_pos: Vector2) -> void:
	var center := _get_center()
	var delta: Vector2 = local_pos - center
	var max_travel: float = base_radius - knob_radius * 0.45
	if delta.length() > max_travel:
		delta = delta.normalized() * max_travel
	_knob_offset = delta

	var norm: Vector2 = delta / maxf(1.0, max_travel)
	if norm.length() < deadzone:
		output_vector = Vector2.ZERO
	else:
		# Screen Y is down, so negate Y so pushing UP produces +1 forward
		output_vector = Vector2(norm.x, -norm.y)

	emit_signal("joystick_moved", output_vector)
	queue_redraw()


func _reset_stick() -> void:
	_active_touch_idx = -1
	_mouse_active = false
	_knob_offset = Vector2.ZERO
	output_vector = Vector2.ZERO
	emit_signal("joystick_moved", Vector2.ZERO)
	queue_redraw()


func _draw() -> void:
	var center := _get_center()
	var active := is_active()

	# Outer translucent glass base
	draw_circle(center, base_radius, Color(0.08, 0.06, 0.05, 0.56 if active else 0.40))
	draw_arc(center, base_radius, 0.0, TAU, 48, Color(0.95, 0.78, 0.40, 0.75 if active else 0.42), 2.2, true)
	draw_arc(center, base_radius * 0.55, 0.0, TAU, 32, Color(1.0, 1.0, 1.0, 0.10), 1.0, true)

	# Cardinal directional ticks (N / S / E / W)
	for a_deg in [0.0, 90.0, 180.0, 270.0]:
		var a: float = deg_to_rad(a_deg)
		var p0 := center + Vector2(cos(a), sin(a)) * (base_radius - 9.0)
		var p1 := center + Vector2(cos(a), sin(a)) * (base_radius - 3.0)
		draw_line(p0, p1, Color(0.95, 0.78, 0.40, 0.45), 2.0, true)

	# Inner thumb knob
	var knob_pos := center + _knob_offset
	draw_circle(knob_pos + Vector2(0.0, 2.0), knob_radius, Color(0.0, 0.0, 0.0, 0.35))
	draw_circle(knob_pos, knob_radius, Color(0.96, 0.78, 0.44, 0.88 if active else 0.68))
	draw_arc(knob_pos, knob_radius, 0.0, TAU, 32, Color(1.0, 0.96, 0.86, 0.90), 2.0, true)
	draw_circle(knob_pos, knob_radius * 0.38, Color(0.18, 0.13, 0.09, 0.65))
