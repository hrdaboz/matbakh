class_name InteractionController
extends Node

const KitchenJoystickScript := preload("res://scripts/ui/virtual_joystick.gd")
## Centralized Pure-Physics 3D Drag-and-Drop & Cooking Interaction Controller.
## States: IDLE -> HOVERING -> SELECTING -> GRABBED -> DRAGGING -> VALIDATING -> RELEASING -> COMPLETED
## Design:
## - Pure physical drag-and-drop for EVERY object (ingredients, pots, lid, knife, spoon, jug, stove knobs).
## - Processes 3D touch/mouse input inside _input() whenever not directly hitting a visible HUD Button,
##   so no HUD layout container/label/margin can ever block 3D grabs or drop releases.
## - Draws a live 3D Drop Shadow Ring directly under carried objects on the tabletop/pot.

enum State {
	IDLE,
	HOVERING,
	SELECTING,
	GRABBED,
	DRAGGING,
	VALIDATING,
	RELEASING,
	COMPLETED,
}

@export var camera_rig_path: NodePath

var state: State = State.IDLE
var hovered_item: InteractableItem = null
var grabbed_item: InteractableItem = null
var hovered_zone: DropZone = null

var _camera_rig: CameraRig = null
var _grab_offset: Vector3 = Vector3.ZERO
var _extra_lift_y: float = 0.0
var _manual_pour_active: bool = false
var _pour_splash_cd: float = 0.0
var _rice_trickle_cd: float = 0.0
var _chop_strike_timer: float = 0.0
var _chop_strike_dur: float = 0.20
var _knife_hover_pos: Vector3 = Vector3.ZERO
var _sink_dip_accum: float = 0.0
var _sink_dip_done_item: InteractableItem = null
var _last_stir_angle: float = 0.0
var _last_stir_pos: Vector3 = Vector3.ZERO
var _has_stir_angle: bool = false
var _last_knife_pos: Vector3 = Vector3.ZERO
var _knife_swipe_accum: float = 0.0
var _active_touch_id: int = -1
var _using_touch: bool = false
var _last_pointer_screen_pos: Vector2 = Vector2.ZERO
var _all_drop_zones: Array[DropZone] = []

# Continuous 3D Stove Knob drag-dial turning
var _active_knob_slot: String = ""
var _knob_drag_start_px: Vector2 = Vector2.ZERO
var _knob_start_level: int = 0
var _knob_moved: bool = false

# Live 3D placement shadow ring showing exact (X, Z) drop spot beneath held object
var _drop_shadow_ring: MeshInstance3D = null


func _ready() -> void:
	if OS.has_feature("android") or OS.has_feature("ios") or DisplayServer.is_touchscreen_available():
		_using_touch = true
	if not camera_rig_path.is_empty():
		_camera_rig = get_node_or_null(camera_rig_path) as CameraRig
	_create_drop_shadow_ring()
	call_deferred("_cache_drop_zones")


func _create_drop_shadow_ring() -> void:
	_drop_shadow_ring = MeshInstance3D.new()
	_drop_shadow_ring.name = "DropShadowRing"
	var t := TorusMesh.new()
	t.inner_radius = 0.072
	t.outer_radius = 0.086
	t.rings = 24
	t.ring_segments = 6
	_drop_shadow_ring.mesh = t
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.82, 0.36, 0.50)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_drop_shadow_ring.material_override = mat
	_drop_shadow_ring.visible = false
	call_deferred("_attach_shadow_ring")


func _attach_shadow_ring() -> void:
	var root := get_tree().current_scene
	if root != null and _drop_shadow_ring != null and _drop_shadow_ring.get_parent() == null:
		root.add_child(_drop_shadow_ring)


func _cache_drop_zones() -> void:
	_all_drop_zones.clear()
	_collect_zones(get_tree().current_scene)


func _collect_zones(node: Node) -> void:
	if node == null:
		return
	if node is DropZone:
		_all_drop_zones.append(node as DropZone)
	for c in node.get_children():
		_collect_zones(c)


func get_state_name() -> String:
	match state:
		State.IDLE: return "Idle"
		State.HOVERING: return "Hovering"
		State.SELECTING: return "Selecting"
		State.GRABBED: return "Grabbed"
		State.DRAGGING: return "Dragging"
		State.VALIDATING: return "Validating"
		State.RELEASING: return "Releasing"
		State.COMPLETED: return "Completed"
	return "Idle"


func _set_state(next: State, target_label: String = "") -> void:
	state = next
	if _camera_rig != null:
		_camera_rig.is_locked_by_interaction = (grabbed_item != null) or (not _active_knob_slot.is_empty())
	SimBus.emit_signal("interaction_state_changed", get_state_name(), target_label)


func _is_over_hud_button(screen_pos: Vector2) -> bool:
	var root := get_tree().current_scene
	if root == null:
		return false
	var hud := root.get_node_or_null("KitchenHUD")
	if hud == null:
		return false
	return _check_buttons_recursive(hud, screen_pos)


func _check_buttons_recursive(node: Node, screen_pos: Vector2) -> bool:
	if node is Control:
		var ctrl := node as Control
		if not ctrl.visible:
			return false
		if ctrl is BaseButton or ctrl is KitchenJoystickScript:
			if ctrl.get_global_rect().has_point(screen_pos):
				return true
		if ctrl.name in ["PauseModal", "RecipeModal", "VictoryCard"] and ctrl.get_global_rect().has_point(screen_pos):
			return true
	for c in node.get_children():
		if _check_buttons_recursive(c, screen_pos):
			return true
	return false


func _input(event: InputEvent) -> void:
	if SimBus.is_paused:
		return
	# 1. Keyboard controls
	if event is InputEventKey and event.pressed and not event.echo:
		var ke := event as InputEventKey
		if ke.keycode == KEY_Q:
			_extra_lift_y = clampf(_extra_lift_y + 0.06, -0.08, 0.32)
			get_viewport().set_input_as_handled()
			return
		elif ke.keycode == KEY_E:
			_extra_lift_y = clampf(_extra_lift_y - 0.06, -0.08, 0.32)
			get_viewport().set_input_as_handled()
			return
		elif ke.keycode == KEY_R and grabbed_item != null and grabbed_item.utensil_type == "water-jug":
			_manual_pour_active = not _manual_pour_active
			get_viewport().set_input_as_handled()
			return
		elif ke.keycode == KEY_SPACE and grabbed_item != null and grabbed_item.utensil_type == "knife":
			_trigger_manual_knife_chop()
			get_viewport().set_input_as_handled()
			return
		elif ke.keycode == KEY_ESCAPE and grabbed_item != null:
			_cancel_grab()
			get_viewport().set_input_as_handled()
			return

	# 2. Native Touchscreen Input (Android / mobile)
	if event is InputEventScreenTouch:
		_using_touch = true
		var st := event as InputEventScreenTouch
		if st.pressed:
			if grabbed_item == null and _active_knob_slot.is_empty() and _active_touch_id == -1:
				if _is_over_hud_button(st.position):
					return # Let HUD button receive the click cleanly
				if _try_pointer_down(st.position):
					_active_touch_id = st.index
					get_viewport().set_input_as_handled()
					return
		else:
			if st.index == _active_touch_id or (_active_touch_id == -1 and (grabbed_item != null or not _active_knob_slot.is_empty())):
				_active_touch_id = -1
				if not _active_knob_slot.is_empty():
					_finish_knob_drag()
					get_viewport().set_input_as_handled()
					return
				elif grabbed_item != null:
					_try_pointer_up(st.position)
					get_viewport().set_input_as_handled()
					return

	elif event is InputEventScreenDrag:
		_using_touch = true
		var sd := event as InputEventScreenDrag
		if not _active_knob_slot.is_empty() and (sd.index == _active_touch_id or _active_touch_id == -1):
			_active_touch_id = sd.index
			_update_knob_drag(sd.position)
			get_viewport().set_input_as_handled()
			return
		if grabbed_item != null and (sd.index == _active_touch_id or _active_touch_id == -1):
			_active_touch_id = sd.index
			_try_pointer_move(sd.position)
			get_viewport().set_input_as_handled()
			return

	# Never allow synthetic mouse events from touch to fight real touch gestures
	elif _using_touch and (event is InputEventMouseButton or event is InputEventMouseMotion):
		return

	# 3. Desktop Mouse Input
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and grabbed_item == null and _active_knob_slot.is_empty():
				if _is_over_hud_button(mb.position):
					return
				if _try_pointer_down(mb.position):
					get_viewport().set_input_as_handled()
					return
			elif not mb.pressed:
				if not _active_knob_slot.is_empty():
					_finish_knob_drag()
					get_viewport().set_input_as_handled()
					return
				elif grabbed_item != null:
					_try_pointer_up(mb.position)
					get_viewport().set_input_as_handled()
					return
		elif mb.button_index == MOUSE_BUTTON_RIGHT and grabbed_item != null and grabbed_item.utensil_type == "water-jug":
			_manual_pour_active = mb.pressed
			get_viewport().set_input_as_handled()
			return
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT and grabbed_item != null and grabbed_item.utensil_type == "knife":
			_trigger_manual_knife_chop()
			get_viewport().set_input_as_handled()
			return
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP and grabbed_item != null:
			_extra_lift_y = clampf(_extra_lift_y + 0.04, -0.08, 0.32)
			get_viewport().set_input_as_handled()
			return
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and grabbed_item != null:
			_extra_lift_y = clampf(_extra_lift_y - 0.04, -0.08, 0.32)
			get_viewport().set_input_as_handled()
			return

	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if not _active_knob_slot.is_empty():
			_update_knob_drag(mm.position)
			get_viewport().set_input_as_handled()
			return
		if grabbed_item != null:
			_try_pointer_move(mm.position)
			get_viewport().set_input_as_handled()
			return
		else:
			_update_hover(mm.position)


func _unhandled_input(event: InputEvent) -> void:
	# Only background camera orbit/zoom reaches here when no object/knob is grabbed
	if _camera_rig != null:
		_camera_rig.handle_unhandled_camera_input(event)


func _process(delta: float) -> void:
	if grabbed_item == null:
		return

	if grabbed_item.utensil_type == "water-jug":
		var zone := _find_best_drop_zone_near(grabbed_item.global_position, grabbed_item, true, _last_pointer_screen_pos)
		var over_pot: bool = zone != null and zone.zone_type == "cookware"
		var should_tilt: bool = _manual_pour_active
		if over_pot:
			var pot_state := SimBus.get_vessel(zone.target_vessel_id)
			if pot_state != null and pot_state.is_lid_open:
				should_tilt = true
		var target_tilt: float = 0.62 if should_tilt else 0.0
		grabbed_item.set_pour_tilt(lerpf(grabbed_item.pour_tilt_rad, target_tilt, 1.0 - exp(-18.0 * delta)))
		if should_tilt and over_pot:
			var pour_target := zone.global_position + Vector3(0.11, 0.27, 0.0)
			grabbed_item.teleport_kinematic(grabbed_item.global_position.lerp(pour_target, 1.0 - exp(-14.0 * delta)), grabbed_item.rotation)
		if grabbed_item.pour_tilt_rad >= 0.35:
			var hit_pos: Vector3 = grabbed_item.global_position + Vector3(-0.08, -0.22, 0.0)
			if over_pot:
				var ves := SimBus.get_vessel(zone.target_vessel_id)
				var fill_h: float = 0.04 + (clampf(ves.liquid_ml / 1200.0, 0.0, 1.0) * 0.075 if ves != null else 0.0)
				hit_pos = zone.global_position + Vector3(0.0, fill_h - 0.02, 0.0)
			grabbed_item.update_pour_arc(hit_pos)
			if over_pot:
				var pour_rate: float = 380.0 * clampf(grabbed_item.pour_tilt_rad / 0.55, 0.5, 1.15)
				var ml: float = minf(grabbed_item.liquid_remaining_ml, pour_rate * delta)
				if ml > 0.0:
					grabbed_item.liquid_remaining_ml -= ml
					SimBus.pour_liquid_into_vessel(zone.target_vessel_id, grabbed_item.pour_liquid_id, ml)
					_pour_splash_cd -= delta
					if _pour_splash_cd <= 0.0:
						_pour_splash_cd = 0.12
						CookingEffects.spawn_pour_splash(get_tree().current_scene, hit_pos, grabbed_item.pour_liquid_id == "cooking-oil")
		else:
			grabbed_item.update_pour_arc(Vector3.ZERO)
	elif grabbed_item.utensil_type == "knife":
		# Keep blade vertical (sharp edge pointing straight DOWN) and animate crisp top-down rocking chop
		var base_rot := Vector3(PI * 0.5, -0.35, 0.10)
		var y_plunge: float = 0.0
		if _chop_strike_timer > 0.0:
			_chop_strike_timer = maxf(0.0, _chop_strike_timer - delta)
			var progress: float = 1.0 - (_chop_strike_timer / maxf(0.01, _chop_strike_dur))
			if progress < 0.28:
				var t: float = progress / 0.28
				y_plunge = lerpf(0.0, -0.105, t * t)
				base_rot.z = lerpf(0.18, -0.22, t)
			elif progress < 0.44:
				y_plunge = -0.105
				base_rot.z = -0.22
			else:
				var t: float = (progress - 0.44) / 0.56
				var ease_out: float = 1.0 - pow(1.0 - t, 2.0)
				y_plunge = lerpf(-0.105, 0.0, ease_out)
				base_rot.z = lerpf(-0.22, 0.10, ease_out)
		var cur_rot := grabbed_item.rotation
		var smooth_rot := Vector3(
			lerpf(cur_rot.x, base_rot.x, 1.0 - exp(-22.0 * delta)),
			lerpf(cur_rot.y, base_rot.y, 1.0 - exp(-22.0 * delta)),
			base_rot.z if _chop_strike_timer > 0.0 else lerpf(cur_rot.z, base_rot.z, 1.0 - exp(-16.0 * delta))
		)
		var anim_pos := _knife_hover_pos + Vector3(0.0, y_plunge, 0.0)
		grabbed_item.teleport_kinematic(anim_pos, smooth_rot)
		_check_knife_cutting_swipe()
	elif grabbed_item.kind == "ingredient":
		_check_sink_wash_dip(delta)
	elif grabbed_item.utensil_type in ["spoon", "ladle"]:
		_check_spoon_stirring()
	elif grabbed_item.ingredient_id == "basmati-rice" or grabbed_item.kind == "spice":
		var target_pour_zone := _find_best_drop_zone_near(grabbed_item.global_position, grabbed_item, false, _last_pointer_screen_pos)
		var should_tilt: bool = target_pour_zone != null and target_pour_zone.can_accept(grabbed_item)
		var target_rot: float = 0.52 if should_tilt else 0.0
		grabbed_item.set_pour_tilt(lerpf(grabbed_item.pour_tilt_rad, target_rot, 1.0 - exp(-14.0 * delta)))
		if should_tilt and grabbed_item.ingredient_id == "basmati-rice" and grabbed_item.pour_tilt_rad > 0.30:
			_rice_trickle_cd -= delta
			if _rice_trickle_cd <= 0.0:
				_rice_trickle_cd = 0.14
				CookingEffects.spawn_rice_trickle(get_tree().current_scene, grabbed_item.global_position + Vector3(-0.055, 0.04, 0.0))


func _update_hover(screen_pos: Vector2) -> void:
	if grabbed_item != null:
		SimBus.emit_signal("hovered_item_changed", "", "", screen_pos)
		return
	var hit := _raycast_world(screen_pos, 2 | 4 | 8 | 32)
	var col_obj: Object = hit.get("collider", null)
	if col_obj is InteractableItem:
		var item := col_obj as InteractableItem
		if hovered_item != item:
			if hovered_item != null:
				hovered_item.set_hovered(false)
			hovered_item = item
			hovered_item.set_hovered(true, Color("#F5C353"))
			_set_state(State.HOVERING, item.display_name_ar)
		SimBus.emit_signal("hovered_item_changed", _get_item_title(item), _get_item_detail(item), screen_pos)
	else:
		if hovered_item != null:
			hovered_item.set_hovered(false)
			hovered_item = null
		if state == State.HOVERING:
			_set_state(State.IDLE, "")
		SimBus.emit_signal("hovered_item_changed", "", "", screen_pos)


func _get_item_title(item: InteractableItem) -> String:
	var is_en: bool = is_instance_valid(GameManager) and GameManager.language == "en"
	if item.kind == "cookware":
		var spec: Dictionary = RecipeDB.EQUIPMENT_SPECS.get(item.item_id, {})
		return String(spec.get("name_en" if is_en else "name_ar", item.display_name_ar))
	if not item.ingredient_id.is_empty():
		var ing: Dictionary = RecipeDB.INGREDIENTS.get(item.ingredient_id, {})
		return String(ing.get("name_en" if is_en else "name_ar", item.display_name_ar))
	return item.display_name_ar


func _get_item_detail(item: InteractableItem) -> String:
	var is_en: bool = is_instance_valid(GameManager) and GameManager.language == "en"
	if item.kind == "cookware":
		var st := SimBus.get_vessel(item.item_id)
		if st != null:
			if is_en:
				return "%d°C · %d ml · %d items" % [int(round(st.temperature_c)), int(round(st.liquid_ml)), st.contents.size()]
			return "%d°C · %d مل · %d مكون" % [int(round(st.temperature_c)), int(round(st.liquid_ml)), st.contents.size()]
	elif item.kind == "ingredient":
		return RecipeDB.get_prep_label_en(item.prep_state) if is_en else RecipeDB.get_prep_label_ar(item.prep_state)
	elif item.utensil_type == "water-jug":
		return "%d ml" % int(round(item.liquid_remaining_ml)) if is_en else "%d مل" % int(round(item.liquid_remaining_ml))
	return ""


func _try_pointer_down(screen_pos: Vector2) -> bool:
	if grabbed_item != null:
		return false

	_last_pointer_screen_pos = screen_pos
	var hit := _raycast_world(screen_pos, 2 | 4 | 8 | 32)
	var col_obj: Object = hit.get("collider", null)
	var hit_pt: Vector3 = hit.get("position", Vector3.ZERO)

	var is_direct_control: bool = (col_obj is Node and col_obj.has_meta("control_type"))
	if not is_direct_control:
		var prox := _pick_by_screen_proximity(screen_pos, 84.0)
		if col_obj == null:
			col_obj = prox.get("collider", null)
			hit_pt = prox.get("position", Vector3.ZERO)
		elif not prox.is_empty():
			var prox_obj: Object = prox.get("collider", null)
			var allow_override: bool = not (col_obj is InteractableItem and (col_obj as InteractableItem).kind == "cookware" and prox_obj is InteractableItem and (prox_obj as InteractableItem).kind == "lid")
			if allow_override and prox_obj != col_obj and float(prox.get("dist_px", 999.0)) < 42.0:
				col_obj = prox_obj
				hit_pt = prox.get("position", hit_pt)

	if col_obj == null:
		return false

	if col_obj is Node and col_obj.has_meta("control_type"):
		var ctrl_type: String = String(col_obj.get_meta("control_type"))
		if ctrl_type == "knob":
			_active_knob_slot = String(col_obj.get_meta("burner_slot"))
			_knob_drag_start_px = screen_pos
			_knob_start_level = int(SimBus.burners.get(_active_knob_slot, 0))
			_knob_moved = false
			_set_state(State.GRABBED, String(RecipeDB.BURNER_SLOTS[_active_knob_slot]["label_ar"]))
			return true
		elif ctrl_type == "lid":
			var v_id: String = String(col_obj.get_meta("vessel_id"))
			SimBus.toggle_vessel_lid(v_id)
			return true
		elif ctrl_type == "faucet":
			var root := get_tree().current_scene
			var bw := root.get_node_or_null("CopperWashingBasin/BasinWaterSurface") if root != null else null
			if bw != null and bw.has_method("toggle_faucet"):
				var is_on: bool = bool(bw.call("toggle_faucet"))
				SimBus.emit_feedback("تم %s صنبور الماء." % ("فتح" if is_on else "إغلاق"), "info")
			return true

	if col_obj is InteractableItem:
		return _begin_grab_item(col_obj as InteractableItem, hit_pt)

	return false


func _update_knob_drag(screen_pos: Vector2) -> void:
	var delta_px: float = (screen_pos.x - _knob_drag_start_px.x) - (screen_pos.y - _knob_drag_start_px.y)
	if absf(delta_px) > 10.0:
		_knob_moved = true
		var step_delta: int = int(round(delta_px / 28.0))
		var target_lvl: int = clampi(_knob_start_level + step_delta, 0, 5)
		if int(SimBus.burners.get(_active_knob_slot, 0)) != target_lvl:
			SimBus.set_burner_level(_active_knob_slot, target_lvl)


func _finish_knob_drag() -> void:
	if not _knob_moved and not _active_knob_slot.is_empty():
		SimBus.cycle_burner(_active_knob_slot)
	_active_knob_slot = ""
	_knob_moved = false
	_set_state(State.IDLE, "")


func _pick_by_screen_proximity(screen_pos: Vector2, max_px: float) -> Dictionary:
	if _camera_rig == null or _camera_rig.camera == null:
		return {}
	var cam := _camera_rig.camera
	var best_obj: Object = null
	var best_score: float = max_px
	var best_raw_dist: float = max_px
	var best_pos: Vector3 = Vector3.ZERO

	for ctrl in get_tree().get_nodes_in_group("equipment_controls"):
		if ctrl is Node3D and (ctrl as Node3D).visible:
			var n3 := ctrl as Node3D
			if not cam.is_position_behind(n3.global_position):
				var d: float = cam.unproject_position(n3.global_position).distance_to(screen_pos)
				if d < best_score and d < 46.0:
					best_score = d
					best_raw_dist = d
					best_obj = n3
					best_pos = n3.global_position

	for node in get_tree().get_nodes_in_group("interactable_items"):
		if not (node is InteractableItem):
			continue
		var it := node as InteractableItem
		if not it.visible:
			continue
		var world_center: Vector3 = it.global_position + Vector3(0.0, 0.04, 0.0)
		if cam.is_position_behind(world_center):
			continue
		var proj: Vector2 = cam.unproject_position(world_center)
		var d: float = proj.distance_to(screen_pos)
		var bias: float = 0.0 if it.kind in ["ingredient", "utensil", "spice", "lid"] else 22.0
		if d + bias < best_score:
			best_score = d + bias
			best_raw_dist = d
			best_obj = it
			best_pos = world_center

	if best_obj != null:
		return {"collider": best_obj, "position": best_pos, "dist_px": best_raw_dist}
	return {}


func _begin_grab_item(item: InteractableItem, hit_point: Vector3) -> bool:
	_set_state(State.SELECTING, item.display_name_ar)
	grabbed_item = item
	if hovered_item != null and hovered_item != item:
		hovered_item.set_hovered(false)
	hovered_item = null

	item.begin_grab()
	if item.kind == "cookware":
		SimBus.set_vessel_burner(item.item_id, "")
	elif item.kind == "lid" and not item.parent_vessel_id.is_empty():
		SimBus.toggle_vessel_lid(item.parent_vessel_id, 1)

	_grab_offset = item.global_position - hit_point
	_grab_offset.y = 0.0
	_grab_offset.x = clampf(_grab_offset.x, -0.08, 0.08)
	_grab_offset.z = clampf(_grab_offset.z, -0.08, 0.08)
	_extra_lift_y = 0.0
	_manual_pour_active = false
	_sink_dip_accum = 0.0
	_sink_dip_done_item = null
	_has_stir_angle = false
	_last_knife_pos = item.global_position
	_knife_hover_pos = item.global_position + Vector3(0.0, 0.12, 0.0)
	_knife_swipe_accum = 0.0
	_chop_strike_timer = 0.0
	if item.utensil_type == "knife":
		# Turn blade vertical immediately (sharp edge pointing down) into chef grip
		item.teleport_kinematic(_knife_hover_pos, Vector3(PI * 0.5, -0.35, 0.10))

	_clear_zone_indicators()
	_update_drop_shadow_ring(item.global_position, false)
	_set_state(State.GRABBED, item.display_name_ar)
	SimBus.emit_feedback("ممسك بـ: %s" % item.display_name_ar, "info")
	return true


func _try_pointer_move(screen_pos: Vector2) -> void:
	if grabbed_item == null or _camera_rig == null or _camera_rig.camera == null:
		return
	var cam := _camera_rig.camera
	var ray_orig: Vector3 = cam.project_ray_origin(screen_pos)
	var ray_dir: Vector3 = cam.project_ray_normal(screen_pos)

	var world_target: Vector3 = Vector3.ZERO
	var hit_surface: bool = false
	var root := get_tree().current_scene
	if root is Node3D:
		var world3d := (root as Node3D).get_world_3d()
		if world3d != null:
			var q := PhysicsRayQueryParameters3D.create(ray_orig, ray_orig + ray_dir * 14.0, 1 | 2)
			q.collide_with_bodies = true
			q.collide_with_areas = false
			q.exclude = [grabbed_item.get_rid()]
			var res := world3d.direct_space_state.intersect_ray(q)
			if not res.is_empty():
				var hp: Vector3 = res["position"]
				if hp.y >= 0.72 and hp.z >= -2.05:
					world_target = hp
					hit_surface = true

	if not hit_surface:
		var safe_dy: float = minf(ray_dir.y, -0.06)
		var t: float = clampf((0.98 - ray_orig.y) / safe_dy, 0.25, 22.0)
		world_target = ray_orig + ray_dir * t

	var target := world_target
	target.x = clampf(target.x, -1.75, 2.25)
	target.z = clampf(target.z, -1.92, 1.05)

	_last_pointer_screen_pos = screen_pos
	hovered_zone = _find_best_drop_zone_near(target, grabbed_item, grabbed_item.utensil_type in ["water-jug", "spoon", "ladle"], screen_pos)
	var hover_h: float = grabbed_item.carry_height_offset + _extra_lift_y
	if hovered_zone != null:
		if hovered_zone.zone_type == "washing_basin":
			target.x = lerpf(target.x, hovered_zone.global_position.x, 0.45)
			target.z = lerpf(target.z, hovered_zone.global_position.z, 0.45)
			target.y = 0.80 if grabbed_item.kind in ["cookware", "utensil", "lid"] else 0.86
		elif grabbed_item.kind == "lid":
			var lid_d: float = Vector2(target.x - hovered_zone.global_position.x, target.z - hovered_zone.global_position.z).length()
			if lid_d < 0.16:
				target.x = lerpf(target.x, hovered_zone.global_position.x, 0.35)
				target.z = lerpf(target.z, hovered_zone.global_position.z, 0.35)
			else:
				hovered_zone = null
		elif grabbed_item.utensil_type not in ["spoon", "ladle", "knife"]:
			target.x = lerpf(target.x, hovered_zone.global_position.x, 0.70)
			target.z = lerpf(target.z, hovered_zone.global_position.z, 0.70)
		if hovered_zone != null and hovered_zone.zone_type != "washing_basin":
			target.y = maxf(world_target.y + 0.08, hovered_zone.global_position.y + 0.12)
		elif hovered_zone == null:
			target.y = clampf(maxf(world_target.y, 0.90) + hover_h, 0.98, 1.85)
	else:
		target.y = clampf(maxf(world_target.y, 0.90) + hover_h, 0.98, 1.85)

	if grabbed_item.utensil_type == "knife":
		var board_zone: DropZone = null
		for dz in _all_drop_zones:
			if dz.zone_type == "cutting_board":
				board_zone = dz
				break
		if board_zone != null and Vector2(target.x - board_zone.global_position.x, target.z - board_zone.global_position.z).length() <= 0.44:
			var target_ing := _find_ingredient_on_board(board_zone.global_position)
			if target_ing != null:
				# Poise chef knife cleanly above the vegetable for crisp top-down chopping
				target.x = lerpf(target.x, target_ing.global_position.x + 0.04, 0.45)
				target.z = lerpf(target.z, target_ing.global_position.z, 0.45)
			target.y = board_zone.global_position.y + 0.145
		_knife_hover_pos = target
		if _chop_strike_timer <= 0.0:
			grabbed_item.teleport_kinematic(target, Vector3(PI * 0.5, -0.35, 0.10))
	else:
		grabbed_item.teleport_kinematic(target, grabbed_item.rotation)
	_update_hovered_zone_indicator()
	var surf_y: float = maxf(world_target.y, 0.91)
	_update_drop_shadow_ring(Vector3(target.x, surf_y, target.z), hovered_zone != null, maxf(0.0, target.y - surf_y))
	_set_state(State.DRAGGING, grabbed_item.display_name_ar)


func _update_drop_shadow_ring(pos: Vector3, valid_zone: bool, lift_h: float = 0.0) -> void:
	if _drop_shadow_ring == null:
		return
	_drop_shadow_ring.visible = true
	_drop_shadow_ring.global_position = pos + Vector3(0.0, 0.015, 0.0)
	var s: float = clampf(1.0 - lift_h * 0.65, 0.62, 1.08)
	_drop_shadow_ring.scale = Vector3(s, 1.0, s)
	if _drop_shadow_ring.material_override is StandardMaterial3D:
		(_drop_shadow_ring.material_override as StandardMaterial3D).albedo_color = Color(0.36, 0.88, 0.55, 0.82) if valid_zone else Color(1.0, 0.82, 0.36, 0.48)


func _try_pointer_up(screen_pos: Vector2) -> void:
	if grabbed_item == null:
		return
	var item := grabbed_item
	_set_state(State.VALIDATING, item.display_name_ar)
	var rel_pos := screen_pos if screen_pos != Vector2.ZERO else _last_pointer_screen_pos

	var best_zone := _find_best_drop_zone_near(item.global_position, item, false, rel_pos)
	var accepted: bool = false
	if best_zone != null and best_zone.can_accept(item):
		accepted = best_zone.handle_drop(item)

	if not accepted:
		_set_state(State.RELEASING, item.display_name_ar)
		var ray_start := item.global_position + Vector3(0.0, 0.15, 0.0)
		var down_hit := _raycast_segment(ray_start, ray_start + Vector3(0.0, -2.2, 0.0), 1)
		if not down_hit.is_empty() and float(down_hit["position"].y) >= 0.70:
			# Real kitchen placement: let item settle cleanly onto clear countertop/board,
			# but never park pouring/stirring utensils right on top of a pot or hot stove burner.
			var hit_y: float = float(down_hit["position"].y)
			var over_utensil_work_zone: bool = false
			if item.kind == "utensil":
				if _find_best_drop_zone_near(item.global_position, item, true, rel_pos) != null:
					over_utensil_work_zone = true
				elif item.utensil_type == "knife" and hit_y > 0.91 and Vector2(item.global_position.x - 0.14, item.global_position.z - 0.44).length() < 0.25:
					over_utensil_work_zone = true
			if over_utensil_work_zone:
				item.reset_to_home(false)
			else:
				var flat_rot := Vector3(0.0, item.home_rotation.y if item.kind == "utensil" else item.rotation.y, 0.0)
				# Position flush on surface BEFORE unfreezing so RigidBody3D never penetrates or jitters
				item.teleport_kinematic(Vector3(item.global_position.x, hit_y + 0.004, item.global_position.z), flat_rot)
				item.end_grab(true)
				SoundSynth.play_wood_tap(item.global_position)
		else:
			item.reset_to_home(false)
			SimBus.emit_feedback("أُعيد %s إلى الطاولة." % item.display_name_ar, "info")

	grabbed_item = null
	hovered_zone = null
	_manual_pour_active = false
	if _drop_shadow_ring != null:
		_drop_shadow_ring.visible = false
	_clear_zone_indicators()
	_set_state(State.COMPLETED, item.display_name_ar)
	_set_state(State.IDLE, "")


func _cancel_grab() -> void:
	if grabbed_item != null:
		grabbed_item.reset_to_home(false)
		grabbed_item = null
	hovered_zone = null
	_active_touch_id = -1
	if _drop_shadow_ring != null:
		_drop_shadow_ring.visible = false
	_clear_zone_indicators()
	_set_state(State.IDLE, "")


func _check_sink_wash_dip(delta: float) -> void:
	if hovered_zone == null or hovered_zone.zone_type != "washing_basin":
		_sink_dip_accum = 0.0
		return
	if _sink_dip_done_item == grabbed_item:
		return
	_sink_dip_accum += delta
	if _sink_dip_accum >= 0.35:
		_sink_dip_done_item = grabbed_item
		var water_surf := Vector3(hovered_zone.global_position.x, 0.84, hovered_zone.global_position.z)
		CookingEffects.spawn_water_wash(get_tree().current_scene, water_surf, grabbed_item.ingredient_id == "basmati-rice")
		grabbed_item.mark_washed()


func _trigger_manual_knife_chop() -> void:
	if grabbed_item == null or grabbed_item.utensil_type != "knife":
		return
	var board_zone: DropZone = null
	for dz in _all_drop_zones:
		if dz.zone_type == "cutting_board":
			board_zone = dz
			break
	if board_zone == null:
		return
	var target_ing := _find_ingredient_on_board(board_zone.global_position)
	if target_ing == null:
		return
	_knife_hover_pos = Vector3(target_ing.global_position.x + 0.04, board_zone.global_position.y + 0.145, target_ing.global_position.z)
	_chop_strike_timer = _chop_strike_dur
	var blade_normal := Vector3(cos(-0.35), 0.0, sin(-0.35)).normalized()
	target_ing.apply_cut_swipe(0.55, blade_normal)


func _check_knife_cutting_swipe() -> void:
	var board_zone: DropZone = null
	for dz in _all_drop_zones:
		if dz.zone_type == "cutting_board":
			board_zone = dz
			break
	if board_zone == null:
		return
	var probe_pos: Vector3 = _knife_hover_pos if _knife_hover_pos != Vector3.ZERO else grabbed_item.global_position
	if Vector2(probe_pos.x - board_zone.global_position.x, probe_pos.z - board_zone.global_position.z).length() > 0.45:
		_last_knife_pos = probe_pos
		return

	var swipe_vec: Vector3 = probe_pos - _last_knife_pos
	var move_dist: float = Vector2(swipe_vec.x, swipe_vec.z).length()
	_last_knife_pos = probe_pos
	if move_dist < 0.008:
		return
	_knife_swipe_accum += move_dist
	if _knife_swipe_accum >= 0.045:
		_knife_swipe_accum = 0.0
		var target_ing := _find_ingredient_on_board(board_zone.global_position)
		if target_ing != null:
			_chop_strike_timer = _chop_strike_dur
			var cut_norm: Vector3 = swipe_vec.cross(Vector3.UP)
			if cut_norm.length_squared() < 0.0001:
				cut_norm = Vector3(1.0, 0.0, 0.22)
			target_ing.apply_cut_swipe(0.55, cut_norm.normalized())


func _check_spoon_stirring() -> void:
	var zone := _find_best_drop_zone_near(grabbed_item.global_position, grabbed_item, true, _last_pointer_screen_pos)
	if zone == null or zone.zone_type != "cookware":
		_has_stir_angle = false
		return
	var rel: Vector3 = grabbed_item.global_position - zone.global_position
	var ang: float = atan2(rel.z, rel.x)
	if not _has_stir_angle:
		_last_stir_angle = ang
		_last_stir_pos = grabbed_item.global_position
		_has_stir_angle = true
		return
	var delta_ang: float = absf(wrapf(ang - _last_stir_angle, -PI, PI))
	var move_dist: float = grabbed_item.global_position.distance_to(_last_stir_pos)
	_last_stir_angle = ang
	_last_stir_pos = grabbed_item.global_position
	var stir_amount: float = maxf(delta_ang, move_dist * 8.0)
	if stir_amount > 0.03:
		SimBus.record_stir_motion(zone.target_vessel_id, stir_amount)


func _find_ingredient_on_board(board_pos: Vector3) -> InteractableItem:
	var best: InteractableItem = null
	var best_dist: float = 999.0
	var ref_pos: Vector3 = _knife_hover_pos if _knife_hover_pos != Vector3.ZERO else board_pos
	for node in get_tree().get_nodes_in_group("interactable_items"):
		if not (node is InteractableItem):
			continue
		var it := node as InteractableItem
		if it.kind != "ingredient" or it.is_held:
			continue
		var ing_spec: Dictionary = RecipeDB.INGREDIENTS.get(it.ingredient_id, {})
		if not bool(ing_spec.get("cuttable", false)) or it.cut_progress >= 1.0:
			continue
		# Strictly check exact wooden cutting board rectangle (0.44m x 0.24m) so items on the counter NEVER get sliced
		var dx: float = absf(it.global_position.x - board_pos.x)
		var dz: float = absf(it.global_position.z - board_pos.z)
		var on_board_rect: bool = (dx <= 0.215 and dz <= 0.125 and it.global_position.y >= board_pos.y - 0.025)
		if not (it.is_on_cutting_board and dx <= 0.24 and dz <= 0.145) and not on_board_rect:
			continue
		var d: float = Vector2(it.global_position.x - ref_pos.x, it.global_position.z - ref_pos.z).length()
		if d < best_dist:
			best_dist = d
			best = it
	return best


func _zone_accept_radius(dz: DropZone) -> float:
	match dz.zone_type:
		"cutting_board":
			return 0.30
		"washing_basin", "serving_dish":
			return 0.28
		"burner_slot":
			return 0.24
		"cookware":
			if dz.target_vessel_id == "brass-pot-large":
				return 0.26
			return 0.20
	return 0.24


func _is_pos_inside_zone(pos: Vector3, dz: DropZone) -> bool:
	var dx: float = pos.x - dz.global_position.x
	var dz_off: float = pos.z - dz.global_position.z
	var vert_d: float = absf(pos.y - dz.global_position.y)
	if vert_d >= 0.90:
		return false
	if dz.zone_type == "cutting_board":
		return absf(dx) <= 0.28 and absf(dz_off) <= 0.21
	return Vector2(dx, dz_off).length() <= _zone_accept_radius(dz)


func _find_best_drop_zone_near(pos: Vector3, item: InteractableItem, allow_stir: bool = false, screen_pos: Vector2 = Vector2(-1, -1)) -> DropZone:
	# 1. Exact 3D footprint match first (so adjacent zones like mixing-bowl never hijack cutting-board or vice-versa)
	var best: DropZone = null
	var best_d: float = 999.0
	for dz in _all_drop_zones:
		var acceptable: bool = dz.can_accept(item) or (allow_stir and dz.zone_type == "cookware")
		if not acceptable or not _is_pos_inside_zone(pos, dz):
			continue
		var horiz_d: float = Vector2(pos.x - dz.global_position.x, pos.z - dz.global_position.z).length()
		if horiz_d < best_d:
			best_d = horiz_d
			best = dz
	if best != null:
		return best

	# 2. Screen-space proximity helper for tall background cookware/basins while still guarding 3D reach
	var cam := _camera_rig.camera if (_camera_rig != null and _camera_rig.camera != null) else null
	if cam != null and screen_pos.x >= 0.0:
		var best_px_zone: DropZone = null
		var best_px_d: float = 999.0
		for dz in _all_drop_zones:
			var acceptable: bool = dz.can_accept(item) or (allow_stir and dz.zone_type == "cookware")
			if not acceptable or cam.is_position_behind(dz.global_position):
				continue
			var horiz_d: float = Vector2(pos.x - dz.global_position.x, pos.z - dz.global_position.z).length()
			var max_reach: float = 0.24 if item.kind == "lid" else 0.65
			if horiz_d > max_reach:
				continue
			var max_px: float = 96.0 if dz.zone_type == "cutting_board" else 68.0
			var px_d: float = cam.unproject_position(dz.global_position).distance_to(screen_pos)
			if px_d < max_px and px_d < best_px_d:
				best_px_d = px_d
				best_px_zone = dz
		if best_px_zone != null:
			return best_px_zone

	return null


func _update_hovered_zone_indicator() -> void:
	for dz in _all_drop_zones:
		dz.show_indicator(dz == hovered_zone and hovered_zone != null, true)


func _refresh_zone_indicators(item: InteractableItem) -> void:
	for dz in _all_drop_zones:
		dz.show_indicator(dz == hovered_zone and dz.can_accept(item), true)


func _clear_zone_indicators() -> void:
	for dz in _all_drop_zones:
		dz.show_indicator(false)


func _raycast_world(screen_pos: Vector2, mask: int) -> Dictionary:
	if _camera_rig == null or _camera_rig.camera == null:
		return {}
	var cam := _camera_rig.camera
	var from: Vector3 = cam.project_ray_origin(screen_pos)
	var to: Vector3 = from + cam.project_ray_normal(screen_pos) * 14.0
	return _raycast_segment(from, to, mask)


func _raycast_segment(from: Vector3, to: Vector3, mask: int) -> Dictionary:
	var root := get_tree().current_scene
	if root == null or not (root is Node3D):
		return {}
	var world: World3D = (root as Node3D).get_world_3d()
	if world == null:
		return {}
	var query := PhysicsRayQueryParameters3D.create(from, to, mask)
	query.collide_with_bodies = true
	query.collide_with_areas = false
	return world.direct_space_state.intersect_ray(query)


func simulate_grab(item: InteractableItem) -> bool:
	return _begin_grab_item(item, item.global_position)


func simulate_move_to(world_pos: Vector3) -> void:
	if grabbed_item == null:
		return
	if grabbed_item.utensil_type == "knife":
		_knife_hover_pos = world_pos
		grabbed_item.teleport_kinematic(world_pos, Vector3(PI * 0.5, -0.35, 0.10))
	else:
		grabbed_item.teleport_kinematic(world_pos, grabbed_item.rotation)
	_set_state(State.DRAGGING, grabbed_item.display_name_ar)


func simulate_release() -> void:
	_try_pointer_up(Vector2.ZERO)
