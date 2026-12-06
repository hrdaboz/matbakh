class_name InteractableItem
extends RigidBody3D
## Physical interactable 3D kitchen object (ingredient, cookware, utensil, lid, or spice jar).
## Hybrid behavior: simulated RigidBody3D under gravity when free/released; switched to
## kinematic freeze while held by InteractionController so cooking feels natural and stable.

@export var item_id: String = ""
@export var display_name_ar: String = ""
@export var kind: String = "ingredient" # "ingredient" | "cookware" | "utensil" | "lid" | "spice"
@export var ingredient_id: String = ""
@export var utensil_type: String = "" # "knife" | "spoon" | "ladle" | "water-jug"
@export var parent_vessel_id: String = "" # Set when kind == "lid"
@export var carry_height_offset: float = 0.22
@export var pour_liquid_id: String = "water"
@export var liquid_remaining_ml: float = 1200.0

var home_position: Vector3 = Vector3.ZERO
var home_rotation: Vector3 = Vector3.ZERO
var prep_state: int = RecipeDB.PrepState.RAW
var is_on_cutting_board: bool = false
var cut_progress: float = 0.0 # 0.0 .. 1.0
var is_held: bool = false
var pour_tilt_rad: float = 0.0
var current_zone: DropZone = null

var _visual_root: Node3D = null
var _highlight_ring: MeshInstance3D = null
var _sliced_visual: Node3D = null
var _raw_visual: Node3D = null
var _cut_chunks_root: Node3D = null
var _cut_stage: int = 0
var _pour_stream: MeshInstance3D = null


func _ready() -> void:
	home_position = global_position
	home_rotation = rotation
	contact_monitor = true
	max_contacts_reported = 4
	linear_damp = 4.2
	angular_damp = 8.5
	can_sleep = true
	continuous_cd = true
	_ensure_highlight_ring()


func _ensure_highlight_ring() -> void:
	if _highlight_ring != null:
		return
	_highlight_ring = MeshInstance3D.new()
	_highlight_ring.name = "HighlightRing"
	var torus := TorusMesh.new()
	torus.inner_radius = 0.074
	torus.outer_radius = 0.084
	torus.rings = 20
	torus.ring_segments = 6
	_highlight_ring.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.95, 0.78, 0.32, 0.45)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_highlight_ring.material_override = mat
	_highlight_ring.position.y = 0.012
	_highlight_ring.visible = false
	add_child(_highlight_ring)


func setup_visuals(raw_node: Node3D, sliced_node: Node3D = null, ring_radius: float = 0.09) -> void:
	_visual_root = Node3D.new()
	_visual_root.name = "VisualRoot"
	add_child(_visual_root)

	_raw_visual = raw_node
	_visual_root.add_child(_raw_visual)

	if sliced_node != null:
		_sliced_visual = sliced_node
		_sliced_visual.visible = false
		_visual_root.add_child(_sliced_visual)

	_ensure_highlight_ring()
	if _highlight_ring.mesh is TorusMesh:
		var tm := _highlight_ring.mesh as TorusMesh
		tm.inner_radius = maxf(0.035, ring_radius * 0.90)
		tm.outer_radius = ring_radius

	if utensil_type == "water-jug":
		_create_pour_stream_mesh()


func _create_pour_stream_mesh() -> void:
	_pour_stream = MeshInstance3D.new()
	_pour_stream.name = "PourStream"
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.008
	cyl.bottom_radius = 0.014
	cyl.height = 0.24
	_pour_stream.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.84, 0.94, 0.78)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.1
	_pour_stream.material_override = mat
	_pour_stream.position = Vector3(-0.14, 0.12, 0.0)
	_pour_stream.rotation = Vector3(0.0, 0.0, -0.45)
	_pour_stream.visible = false
	add_child(_pour_stream)


func set_hovered(hovered: bool, color: Color = Color("#F5C353")) -> void:
	_ensure_highlight_ring()
	# Never stack an extra circle on top of the held item (DropShadowRing already guides placement cleanly)
	_highlight_ring.visible = hovered and not is_held
	if _highlight_ring.material_override is StandardMaterial3D:
		var c := color
		c.a = 0.48
		(_highlight_ring.material_override as StandardMaterial3D).albedo_color = c


func begin_grab() -> void:
	is_held = true
	freeze = true
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	# Disable physical self-collision with resting surfaces while being carried smoothly
	collision_layer = 0
	SoundSynth.play_pickup()
	set_hovered(true, Color("#5CE08C"))


func end_grab(enable_gravity: bool = true) -> void:
	is_held = false
	pour_tilt_rad = 0.0
	if _pour_stream != null:
		_pour_stream.visible = false
	_restore_collision_layer()
	if enable_gravity:
		freeze = false
		sleeping = false
	else:
		freeze = true
		freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	set_hovered(false)


func teleport_kinematic(target_pos: Vector3, target_rot: Vector3 = Vector3.ZERO) -> void:
	global_position = target_pos
	rotation = target_rot
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	force_update_transform()
	PhysicsServer3D.body_set_state(get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(Basis.from_euler(target_rot), target_pos))


func _restore_collision_layer() -> void:
	match kind:
		"cookware":
			collision_layer = 2 # layer 2 cookware
		"ingredient", "spice":
			collision_layer = 4 # layer 3 ingredients
		"utensil", "lid":
			collision_layer = 8 # layer 4 utensils
		_:
			collision_layer = 4


func set_pour_tilt(angle_rad: float) -> void:
	pour_tilt_rad = clampf(angle_rad, 0.0, 1.25)
	rotation.z = pour_tilt_rad
	if _pour_stream != null:
		_pour_stream.visible = pour_tilt_rad >= 0.42 and liquid_remaining_ml > 0.0


func apply_cut_swipe(amount: float, swipe_dir: Vector3 = Vector3(1.0, 0.0, 0.22)) -> bool:
	var ing_spec: Dictionary = RecipeDB.INGREDIENTS.get(ingredient_id, {})
	if not bool(ing_spec.get("cuttable", false)):
		return false
	if prep_state in [RecipeDB.PrepState.SLICED, RecipeDB.PrepState.DICED, RecipeDB.PrepState.MINCED]:
		return false

	cut_progress = clampf(cut_progress + amount, 0.0, 1.0)
	SoundSynth.play_knife_chop()
	var ing_col: Color = ing_spec.get("color", Color("#E2B96E"))
	var done_cut: bool = cut_progress >= 1.0

	var dir_xz := Vector3(swipe_dir.x, 0.0, swipe_dir.z)
	if dir_xz.length_squared() < 0.001:
		dir_xz = Vector3(1.0, 0.0, 0.22)
	dir_xz = dir_xz.normalized()
	var cut_angle: float = atan2(dir_xz.z, dir_xz.x)

	if _cut_stage == 0:
		_perform_mesh_slice(dir_xz, ing_col)
		if done_cut:
			_perform_mesh_slice(dir_xz.rotated(Vector3.UP, PI * 0.48), ing_col)
	elif _cut_stage == 1:
		_perform_mesh_slice(dir_xz.rotated(Vector3.UP, PI * 0.48), ing_col)

	CookingEffects.spawn_chop_burst(get_tree().current_scene, global_position, ing_col, done_cut, cut_angle)
	if _visual_root != null:
		var base_scale := Vector3(1.18, 0.45, 1.18) if (done_cut and _sliced_visual == null and _cut_chunks_root == null) else Vector3.ONE
		_visual_root.scale = Vector3(base_scale.x * 1.12, base_scale.y * 0.78, base_scale.z * 1.12)
		var tw := create_tween()
		tw.tween_property(_visual_root, "scale", base_scale, 0.14).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)

	if done_cut:
		prep_state = int(ing_spec.get("cut_target_state", RecipeDB.PrepState.SLICED))
		if _cut_chunks_root == null and _raw_visual != null and _sliced_visual != null:
			_raw_visual.visible = false
			_sliced_visual.visible = true
		SimBus.emit_signal("ingredient_prepped", item_id, ingredient_id, prep_state)
		if ingredient_id == "yellow-onion":
			SimBus.notify_onion_cut()
		SimBus.emit_feedback("تم تقطيع %s إلى %s!" % [display_name_ar, RecipeDB.get_prep_label_ar(prep_state)], "success")
		return true
	else:
		SimBus.emit_feedback("تقطيع %s (%d%%)..." % [display_name_ar, int(round(cut_progress * 100.0))], "info")
		return false


func _perform_mesh_slice(cut_normal_world: Vector3, base_col: Color) -> void:
	if _visual_root == null or _raw_visual == null:
		return
	var cross_mat := MeshSlicer.make_cross_section_material(ingredient_id, base_col)
	var plane_origin: Vector3 = global_position + Vector3(0.0, 0.025, 0.0)
	var world_plane := Plane(cut_normal_world, cut_normal_world.dot(plane_origin))
	var local_n: Vector3 = (_visual_root.global_transform.basis.transposed() * cut_normal_world).normalized()

	if _cut_stage == 0:
		_raw_visual.visible = true
		var res := MeshSlicer.slice_node_hierarchy(_raw_visual, world_plane, cross_mat)
		if not bool(res.get("sliced", false)):
			return
		_raw_visual.visible = false
		if _sliced_visual != null:
			_sliced_visual.visible = false
		if _cut_chunks_root != null and is_instance_valid(_cut_chunks_root):
			_cut_chunks_root.queue_free()
		_cut_chunks_root = Node3D.new()
		_cut_chunks_root.name = "SlicedChunksRoot"
		_visual_root.add_child(_cut_chunks_root)

		var u_node: Node3D = res["upper"]
		var l_node: Node3D = res["lower"]
		_cut_chunks_root.add_child(u_node)
		_cut_chunks_root.add_child(l_node)
		var sep := local_n * 0.038
		var tilt_axis := local_n.cross(Vector3.UP).normalized()
		var tw := create_tween().set_parallel(true)
		tw.tween_property(u_node, "position", sep, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(l_node, "position", -sep, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		if tilt_axis.length_squared() > 0.1:
			tw.tween_property(u_node, "rotation", tilt_axis * -0.44, 0.18)
			tw.tween_property(l_node, "rotation", tilt_axis * 0.44, 0.18)
		_cut_stage = 1
	elif _cut_chunks_root != null and is_instance_valid(_cut_chunks_root):
		var old_chunks: Array[Node3D] = []
		for c in _cut_chunks_root.get_children():
			if c is Node3D:
				old_chunks.append(c as Node3D)
		var new_chunks: Array[Node3D] = []
		var next_sep := local_n * 0.030
		var tilt_axis2 := local_n.cross(Vector3.UP).normalized()
		for ch in old_chunks:
			var ch_res := MeshSlicer.slice_node_hierarchy(ch, world_plane, cross_mat)
			if bool(ch_res.get("sliced", false)):
				var u2: Node3D = ch_res["upper"]
				var l2: Node3D = ch_res["lower"]
				u2.position = ch.position
				u2.rotation = ch.rotation
				l2.position = ch.position
				l2.rotation = ch.rotation
				new_chunks.append(u2)
				new_chunks.append(l2)
				_cut_chunks_root.add_child(u2)
				_cut_chunks_root.add_child(l2)
				ch.queue_free()
				var tw2 := create_tween().set_parallel(true)
				tw2.tween_property(u2, "position", u2.position + next_sep, 0.16).set_ease(Tween.EASE_OUT)
				tw2.tween_property(l2, "position", l2.position - next_sep, 0.16).set_ease(Tween.EASE_OUT)
				if tilt_axis2.length_squared() > 0.1:
					tw2.tween_property(u2, "rotation", u2.rotation + tilt_axis2 * -0.35, 0.16)
					tw2.tween_property(l2, "rotation", l2.rotation + tilt_axis2 * 0.35, 0.16)
		if not new_chunks.is_empty():
			_cut_stage = 2


func mark_washed() -> void:
	if prep_state == RecipeDB.PrepState.RAW or prep_state == RecipeDB.PrepState.MEASURED:
		prep_state = RecipeDB.PrepState.WASHED
	if ingredient_id == "basmati-rice":
		SimBus.notify_rice_washed()
	SoundSynth.play_drop_in_pot(true)
	SimBus.emit_signal("ingredient_prepped", item_id, ingredient_id, prep_state)
	SimBus.emit_feedback("تم غسل %s في حوض الغسل النحاسي!" % display_name_ar, "success")


func reset_to_home(make_dynamic: bool = true) -> void:
	is_held = false
	is_on_cutting_board = false
	cut_progress = 0.0
	_cut_stage = 0
	prep_state = RecipeDB.PrepState.RAW
	pour_tilt_rad = 0.0
	if _cut_chunks_root != null and is_instance_valid(_cut_chunks_root):
		_cut_chunks_root.queue_free()
		_cut_chunks_root = null
	if _raw_visual != null:
		_raw_visual.visible = true
	if _sliced_visual != null:
		_sliced_visual.visible = false
	if _visual_root != null:
		_visual_root.scale = Vector3.ONE
	if _pour_stream != null:
		_pour_stream.visible = false
	freeze = true
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	teleport_kinematic(home_position, home_rotation)
	_restore_collision_layer()
	if make_dynamic:
		freeze = false
	visible = true
