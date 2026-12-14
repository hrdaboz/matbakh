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
var _settle_timer: float = 0.0


func _ready() -> void:
	home_position = global_position
	home_rotation = rotation
	contact_monitor = true
	max_contacts_reported = 4
	linear_damp = 5.0
	angular_damp = 10.0
	can_sleep = true
	continuous_cd = true
	axis_lock_angular_x = true
	axis_lock_angular_z = true
	var pmat := PhysicsMaterial.new()
	pmat.friction = 0.92
	pmat.bounce = 0.0
	physics_material_override = pmat
	_ensure_highlight_ring()


func _physics_process(delta: float) -> void:
	if is_held or freeze or sleeping:
		_settle_timer = 0.0
		return
	if linear_velocity.length_squared() < 0.0016 and angular_velocity.length_squared() < 0.0025:
		_settle_timer += delta
		if _settle_timer >= 0.20:
			linear_velocity = Vector3.ZERO
			angular_velocity = Vector3.ZERO
			sleeping = true
			_settle_timer = 0.0
	else:
		_settle_timer = 0.0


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
	_pour_stream.top_level = true
	_pour_stream.mesh = ArrayMesh.new()
	var stream_shader := load("res://assets/shaders/liquid_stream.gdshader") as Shader
	var is_oil: bool = (pour_liquid_id == "cooking-oil")
	if stream_shader != null:
		var smat := ShaderMaterial.new()
		smat.shader = stream_shader
		smat.set_shader_parameter("stream_color", Color(0.88, 0.66, 0.18, 0.86) if is_oil else Color(0.54, 0.86, 0.97, 0.72))
		smat.set_shader_parameter("highlight_color", Color(1.0, 0.90, 0.54, 0.95) if is_oil else Color(0.95, 0.99, 1.0, 0.94))
		_pour_stream.material_override = smat
	else:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.88, 0.68, 0.22, 0.84) if is_oil else Color(0.55, 0.84, 0.94, 0.74)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.roughness = 0.06
		_pour_stream.material_override = mat
	_pour_stream.visible = false
	add_child(_pour_stream)


func update_pour_arc(target_world: Vector3) -> void:
	if _pour_stream == null:
		return
	if pour_tilt_rad < 0.35 or liquid_remaining_ml <= 0.0:
		_pour_stream.visible = false
		return

	var local_spout := Vector3(-0.04, 0.18, 0.0) if item_id == "prep-cooking-oil" else Vector3(-0.085, 0.23, 0.0)
	var p0: Vector3 = global_transform * local_spout
	var p1: Vector3 = target_world
	if p1.y >= p0.y - 0.02:
		p1.y = p0.y - 0.18

	var mesh := _pour_stream.mesh as ArrayMesh
	if mesh == null:
		mesh = ArrayMesh.new()
		_pour_stream.mesh = mesh
	mesh.clear_surfaces()

	var rings: int = 10
	var sides: int = 8
	var pts: Array[Vector3] = []
	for i in range(rings + 1):
		var t: float = float(i) / float(rings)
		var px: float = lerpf(p0.x, p1.x, t)
		var pz: float = lerpf(p0.z, p1.z, t)
		# Realistic gravity fall curve (gentle horizontal exit -> steeper vertical drop)
		var grav_t: float = t * t * 0.74 + t * 0.26
		var py: float = lerpf(p0.y, p1.y, grav_t)
		pts.append(Vector3(px, py, pz))

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring_verts: Array[Array] = []
	for i in range(rings + 1):
		var t: float = float(i) / float(rings)
		var tangent: Vector3
		if i < rings:
			tangent = (pts[i + 1] - pts[i]).normalized()
		else:
			tangent = (pts[i] - pts[i - 1]).normalized()
		var side_a: Vector3 = tangent.cross(Vector3.FORWARD)
		if side_a.length_squared() < 0.01:
			side_a = tangent.cross(Vector3.RIGHT)
		side_a = side_a.normalized()
		var side_b: Vector3 = tangent.cross(side_a).normalized()
		# Stream thins as fluid accelerates downward under gravity
		var r: float = lerpf(0.011, 0.0055, t)
		var circle: Array[Vector3] = []
		for s in range(sides):
			var ang: float = (float(s) / float(sides)) * TAU
			circle.append(pts[i] + (side_a * cos(ang) + side_b * sin(ang)) * r)
		ring_verts.append(circle)

	for i in range(rings):
		var t0: float = float(i) / float(rings)
		var t1: float = float(i + 1) / float(rings)
		for s in range(sides):
			var ns: int = (s + 1) % sides
			var u0: float = float(s) / float(sides)
			var u1: float = float(s + 1) / float(sides)
			var a: Vector3 = ring_verts[i][s]
			var b: Vector3 = ring_verts[i][ns]
			var c: Vector3 = ring_verts[i + 1][ns]
			var d: Vector3 = ring_verts[i + 1][s]
			var n_tri: Vector3 = (b - a).cross(c - a).normalized()
			st.set_normal(n_tri)
			st.set_uv(Vector2(u0, t0)); st.add_vertex(a)
			st.set_uv(Vector2(u1, t0)); st.add_vertex(b)
			st.set_uv(Vector2(u1, t1)); st.add_vertex(c)
			st.set_uv(Vector2(u0, t0)); st.add_vertex(a)
			st.set_uv(Vector2(u1, t1)); st.add_vertex(c)
			st.set_uv(Vector2(u0, t1)); st.add_vertex(d)

	st.commit(mesh)
	_pour_stream.global_transform = Transform3D.IDENTITY
	_pour_stream.visible = true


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
	is_on_cutting_board = false
	freeze = true
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	# Disable physical self-collision with resting surfaces while being carried smoothly
	collision_layer = 0
	if _cut_chunks_root != null and is_instance_valid(_cut_chunks_root):
		for c in _cut_chunks_root.get_children():
			if c is RigidBody3D:
				(c as RigidBody3D).freeze = true
	SoundSynth.play_pickup(global_position)
	if is_instance_valid(GameManager) and bool(GameManager.settings.get("haptics_enabled", true)):
		if DisplayServer.is_touchscreen_available():
			Input.vibrate_handheld(14)
	set_hovered(true, Color("#5CE08C"))


func end_grab(enable_gravity: bool = true) -> void:
	is_held = false
	pour_tilt_rad = 0.0
	_settle_timer = 0.0
	if _pour_stream != null:
		_pour_stream.visible = false
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	rotation = Vector3(0.0, rotation.y, 0.0)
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
	SoundSynth.play_knife_chop(global_position)
	if is_instance_valid(GameManager) and bool(GameManager.settings.get("haptics_enabled", true)):
		if DisplayServer.is_touchscreen_available():
			Input.vibrate_handheld(22)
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
		SimBus.notify_item_cut(ingredient_id)
		SimBus.emit_feedback("تم تقطيع %s إلى %s!" % [display_name_ar, RecipeDB.get_prep_label_ar(prep_state)], "success")
		return true
	else:
		SimBus.emit_feedback("تقطيع %s (%d%%)..." % [display_name_ar, int(round(cut_progress * 100.0))], "info")
		return false


func _perform_mesh_slice(cut_normal_world: Vector3, base_col: Color) -> void:
	if _visual_root == null or _raw_visual == null:
		return
	var cross_mat := MeshSlicer.make_cross_section_material(ingredient_id, base_col)
	var plane_origin: Vector3 = global_position + Vector3(0.0, 0.024, 0.0)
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

		_spawn_physical_cut_piece(res["upper"], Vector3.ZERO, Vector3.ZERO, local_n, 1.0)
		_spawn_physical_cut_piece(res["lower"], Vector3.ZERO, Vector3.ZERO, -local_n, 1.0)
		_cut_stage = 1
	elif _cut_chunks_root != null and is_instance_valid(_cut_chunks_root):
		var old_chunks: Array[Node3D] = []
		for c in _cut_chunks_root.get_children():
			if c is Node3D:
				old_chunks.append(c as Node3D)
		var new_count: int = 0
		for ch in old_chunks:
			var piece_vis := ch.get_node_or_null("PieceVisual") as Node3D
			var target_node: Node3D = piece_vis if piece_vis != null else ch
			var ch_res := MeshSlicer.slice_node_hierarchy(target_node, world_plane, cross_mat)
			if bool(ch_res.get("sliced", false)):
				var p_pos: Vector3 = ch.position
				var p_rot: Vector3 = ch.rotation
				_spawn_physical_cut_piece(ch_res["upper"], p_pos, p_rot, local_n, 1.0)
				_spawn_physical_cut_piece(ch_res["lower"], p_pos, p_rot, -local_n, 1.0)
				ch.queue_free()
				new_count += 2
		if new_count > 0:
			_cut_stage = 2


func _spawn_physical_cut_piece(vis_node: Node3D, local_pos: Vector3, local_rot: Vector3, push_dir: Vector3, spin_sign: float) -> void:
	var rb := RigidBody3D.new()
	rb.name = "SlicedPiece"
	rb.mass = 0.08
	rb.collision_layer = 0
	rb.collision_mask = 1 # Collides cleanly with cutting board & countertops
	rb.linear_damp = 2.4
	rb.angular_damp = 4.2
	rb.continuous_cd = true
	rb.position = local_pos + push_dir * 0.008 + Vector3(0.0, 0.006, 0.0)
	rb.rotation = local_rot

	vis_node.name = "PieceVisual"
	rb.add_child(vis_node)

	var cs := CollisionShape3D.new()
	cs.shape = MeshSlicer.build_piece_collision_shape(vis_node)
	rb.add_child(cs)

	_cut_chunks_root.add_child(rb)

	# Real physical blade wedge separation + gentle board tumble
	var impulse := (push_dir * 0.065) + Vector3(0.0, 0.032, 0.0)
	var torque_axis := push_dir.cross(Vector3.UP).normalized()
	rb.apply_central_impulse(impulse)
	if torque_axis.length_squared() > 0.1:
		rb.apply_torque_impulse(torque_axis * (0.0022 * spin_sign))


func mark_washed() -> void:
	if prep_state == RecipeDB.PrepState.RAW or prep_state == RecipeDB.PrepState.MEASURED:
		prep_state = RecipeDB.PrepState.WASHED
	SimBus.notify_item_washed(ingredient_id)
	SoundSynth.play_water_rinse(global_position)
	SimBus.emit_signal("ingredient_prepped", item_id, ingredient_id, prep_state)
	SimBus.emit_feedback("تم غسل %s تحت صنبور الماء!" % display_name_ar, "success")


func replenish_stock_from_pantry() -> void:
	## Smoothly resets an ingredient back to fresh stock at home position after being dropped in a vessel.
	reset_to_home(false)
	if _visual_root != null:
		_visual_root.scale = Vector3.ONE * 0.05
		var tw := create_tween()
		tw.tween_property(_visual_root, "scale", Vector3.ONE, 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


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
