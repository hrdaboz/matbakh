class_name CameraRig
extends Node3D
## Mobile-first smooth damped 3D orbit/zoom/station camera with free Virtual Joystick
## and WASD kitchen walking movement + subtle camera shake feedback.
## Automatically locks orbit when InteractionController is manipulating an object.

@export var min_distance: float = 0.24
@export var max_distance: float = 3.40
@export var min_pitch_deg: float = -72.0
@export var max_pitch_deg: float = -12.0
@export var orbit_sensitivity: float = 0.0065
@export var zoom_sensitivity: float = 0.14
@export var move_speed: float = 1.65
@export var damping: float = 8.5

@onready var camera: Camera3D = $Camera3D

var is_locked_by_interaction: bool = false
var joystick_move_input: Vector2 = Vector2.ZERO # x = strafe, y = forward

var _target_pivot: Vector3 = Vector3(0.02, 1.08, -0.72)
var _current_pivot: Vector3 = Vector3(0.02, 1.08, -0.72)
var _target_yaw: float = 0.62
var _current_yaw: float = 0.62
var _target_pitch: float = -0.42
var _current_pitch: float = -0.42
var _target_dist: float = 2.95
var _current_dist: float = 2.95
var _target_fov: float = 42.0

var _is_orbiting: bool = false
var _touches: Dictionary = {} # index -> Vector2
var _last_pinch_dist: float = -1.0
var _using_touch: bool = false

var _shake_intensity: float = 0.0
var _shake_time_left: float = 0.0
var _shake_duration: float = 0.1


func _ready() -> void:
	if OS.has_feature("android") or OS.has_feature("ios") or DisplayServer.is_touchscreen_available():
		_using_touch = true
	SimBus.camera_station_requested.connect(focus_station)
	SimBus.camera_shake_requested.connect(trigger_shake)
	focus_station("overview", true)


func trigger_shake(intensity: float, duration: float) -> void:
	_shake_intensity = maxf(_shake_intensity, intensity)
	_shake_duration = maxf(0.05, duration)
	_shake_time_left = maxf(_shake_time_left, duration)


func set_joystick_move(vec: Vector2) -> void:
	joystick_move_input = vec


func _process(delta: float) -> void:
	if not SimBus.is_paused:
		_process_free_movement(delta)

	var t: float = 1.0 - exp(-damping * delta)
	_current_pivot = _current_pivot.lerp(_target_pivot, t)
	_current_yaw = lerpf(_current_yaw, _target_yaw, t)
	_current_pitch = lerpf(_current_pitch, _target_pitch, t)
	_current_dist = lerpf(_current_dist, _target_dist, t)

	if camera != null:
		camera.fov = lerpf(camera.fov, _target_fov, t)

	if _shake_time_left > 0.0:
		_shake_time_left = maxf(0.0, _shake_time_left - delta)
		if _shake_time_left <= 0.0:
			_shake_intensity = 0.0

	_apply_camera_transform()


func _process_free_movement(delta: float) -> void:
	var kb_move := Vector2.ZERO
	if DisplayServer.get_name() != "headless":
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
			kb_move.y += 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
			kb_move.y -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			kb_move.x += 1.0
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			kb_move.x -= 1.0

	var combined: Vector2 = joystick_move_input
	if kb_move.length_squared() > 0.01:
		combined = kb_move.normalized()

	if combined.length_squared() < 0.002:
		return

	var speed_mult: float = 1.55 if Input.is_key_pressed(KEY_SHIFT) else 1.0
	var forward := Vector3(-sin(_current_yaw), 0.0, -cos(_current_yaw)).normalized()
	var right := Vector3(cos(_current_yaw), 0.0, -sin(_current_yaw)).normalized()
	var world_step := (forward * combined.y + right * combined.x) * (move_speed * speed_mult * delta)

	_target_pivot += world_step
	_target_pivot.x = clampf(_target_pivot.x, -1.85, 2.15)
	_target_pivot.z = clampf(_target_pivot.z, -1.78, 1.45)


func _apply_camera_transform() -> void:
	var offset := Vector3(
		cos(_current_pitch) * sin(_current_yaw),
		-sin(_current_pitch),
		cos(_current_pitch) * cos(_current_yaw)
	) * _current_dist

	var desired_pos := _current_pivot + offset
	desired_pos.x = clampf(desired_pos.x, -2.42, 2.42)
	desired_pos.y = clampf(desired_pos.y, 0.96, 2.82)
	desired_pos.z = clampf(desired_pos.z, -1.68, 2.55)

	if _shake_time_left > 0.0 and _shake_intensity > 0.0:
		var decay: float = _shake_time_left / maxf(0.01, _shake_duration)
		var amp: float = _shake_intensity * decay
		desired_pos += Vector3(
			randf_range(-amp, amp),
			randf_range(-amp * 0.7, amp * 0.7),
			randf_range(-amp, amp)
		)

	if camera != null:
		camera.global_position = desired_pos
		if desired_pos.distance_squared_to(_current_pivot) > 0.0001:
			camera.look_at(_current_pivot, Vector3.UP)


func focus_station(station_id: String, immediate: bool = false) -> void:
	var st: Dictionary = RecipeDB.CAMERA_STATIONS.get(station_id, {})
	if st.is_empty():
		return
	var pos: Vector3 = st["pos"]
	var tgt: Vector3 = st["target"]
	var vec: Vector3 = pos - tgt
	var dist: float = clampf(vec.length(), min_distance, max_distance)
	var horiz: float = sqrt(vec.x * vec.x + vec.z * vec.z)

	_target_pivot = tgt
	_target_dist = dist
	_target_yaw = atan2(vec.x, vec.z)
	_target_pitch = clampf(-atan2(vec.y, maxf(0.01, horiz)), deg_to_rad(min_pitch_deg), deg_to_rad(max_pitch_deg))
	_target_fov = float(st.get("fov", 42.0))

	if immediate:
		_current_pivot = _target_pivot
		_current_dist = _target_dist
		_current_yaw = _target_yaw
		_current_pitch = _target_pitch
		if camera != null:
			camera.fov = _target_fov
		_apply_camera_transform()


func focus_point(world_point: Vector3, distance: float = 1.15) -> void:
	_target_pivot = world_point
	_target_dist = clampf(distance, min_distance, max_distance)


func handle_unhandled_camera_input(event: InputEvent) -> void:
	if is_locked_by_interaction or SimBus.is_paused:
		_is_orbiting = false
		_touches.clear()
		_last_pinch_dist = -1.0
		return

	if event is InputEventScreenTouch:
		_using_touch = true
		var ev := event as InputEventScreenTouch
		if ev.pressed:
			_touches[ev.index] = ev.position
		else:
			_touches.erase(ev.index)
			_last_pinch_dist = -1.0

	elif event is InputEventScreenDrag:
		_using_touch = true
		var ev := event as InputEventScreenDrag
		_touches[ev.index] = ev.position
		if _touches.size() >= 2:
			var keys := _touches.keys()
			var p0: Vector2 = _touches[keys[0]]
			var p1: Vector2 = _touches[keys[1]]
			var dist_px: float = p0.distance_to(p1)
			if _last_pinch_dist > 0.0:
				var delta_px: float = dist_px - _last_pinch_dist
				_target_dist = clampf(_target_dist - delta_px * 0.0045, min_distance, max_distance)
			_last_pinch_dist = dist_px
		elif _touches.size() == 1:
			_orbit_by(ev.relative)

	elif _using_touch and (event is InputEventMouseButton or event is InputEventMouseMotion):
		return

	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_MIDDLE:
			_is_orbiting = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_LEFT and not is_locked_by_interaction:
			_is_orbiting = mb.pressed
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_target_dist = clampf(_target_dist - zoom_sensitivity, min_distance, max_distance)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_target_dist = clampf(_target_dist + zoom_sensitivity, min_distance, max_distance)

	elif event is InputEventMouseMotion and _is_orbiting:
		var mm := event as InputEventMouseMotion
		_orbit_by(mm.relative)


func _orbit_by(rel: Vector2) -> void:
	var sens_mult: float = float(GameManager.settings.get("camera_sensitivity", 1.0)) if is_instance_valid(GameManager) else 1.0
	_target_yaw -= rel.x * orbit_sensitivity * sens_mult
	var p_rad: float = _target_pitch - rel.y * orbit_sensitivity * sens_mult
	_target_pitch = clampf(p_rad, deg_to_rad(min_pitch_deg), deg_to_rad(max_pitch_deg))
