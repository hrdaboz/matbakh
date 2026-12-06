class_name CookingEffects
extends RefCounted
## Reusable procedural 3D particle & visual feedback bursts (rice pour, water splash,
## vegetable chop bits, spice cloud, pot splash, and serving steam) designed for
## fast GL Compatibility rendering on Android & desktop without shader stalls.


static func spawn_rice_pour(parent: Node, target_pos: Vector3, in_water: bool = false) -> void:
	if parent == null:
		return
	# 1. Cascading long-grain Basmati rice shower
	var grain_mesh := BoxMesh.new()
	grain_mesh.size = Vector3(0.006, 0.0045, 0.015)
	_emit_burst(
		parent,
		target_pos + Vector3(0.0, 0.16, 0.0),
		grain_mesh,
		Color("#FAF4E6"),
		44,
		0.72,
		0.65,
		Vector3(0.0, -1.0, 0.0),
		42.0,
		0.8,
		1.4,
		Vector3(0.0, -5.5, 0.0)
	)

	if in_water:
		# 2. Copper basin water splash droplets
		var drop_mesh := SphereMesh.new()
		drop_mesh.radius = 0.008
		drop_mesh.height = 0.016
		drop_mesh.radial_segments = 6
		drop_mesh.rings = 4
		_emit_burst(
			parent,
			target_pos + Vector3(0.0, 0.02, 0.0),
			drop_mesh,
			Color(0.58, 0.88, 0.98, 0.88),
			28,
			0.58,
			0.88,
			Vector3(0.0, 1.0, 0.0),
			55.0,
			0.75,
			1.55,
			Vector3(0.0, -6.2, 0.0),
			true
		)
		# 3. Expanding water ripple ring
		_spawn_ripple(parent, target_pos + Vector3(0.0, 0.012, 0.0), Color(0.75, 0.94, 1.0, 0.78), 0.04, 0.145, 0.55)
	else:
		# Soft flour/starch puff inside cooking pot
		var puff_mesh := SphereMesh.new()
		puff_mesh.radius = 0.018
		puff_mesh.height = 0.028
		puff_mesh.radial_segments = 6
		puff_mesh.rings = 4
		_emit_burst(
			parent,
			target_pos + Vector3(0.0, 0.05, 0.0),
			puff_mesh,
			Color(0.98, 0.96, 0.90, 0.45),
			10,
			0.65,
			0.75,
			Vector3(0.0, 1.0, 0.0),
			60.0,
			0.25,
			0.55,
			Vector3(0.0, 0.35, 0.0),
			true
		)


static func spawn_chop_burst(parent: Node, board_pos: Vector3, col: Color, completed: bool = false, cut_angle_rad: float = 0.25) -> void:
	if parent == null:
		return
	# Subtle fine moisture mist (mesh splitting in MeshSlicer is the main visual effect)
	var juice_mesh := SphereMesh.new()
	juice_mesh.radius = 0.0032
	juice_mesh.height = 0.0064
	juice_mesh.radial_segments = 6
	juice_mesh.rings = 4
	_emit_burst(
		parent,
		board_pos + Vector3(0.0, 0.032, 0.0),
		juice_mesh,
		Color(col.r, col.g, col.b, 0.58),
		9 if completed else 5,
		0.32,
		0.92,
		Vector3(0.0, 1.0, 0.0),
		45.0,
		0.38,
		0.75,
		Vector3(0.0, -5.8, 0.0),
		true
	)

	_spawn_blade_flash(parent, board_pos + Vector3(0.0, 0.055, 0.0), cut_angle_rad)


static func spawn_spice_cloud(parent: Node, pot_pos: Vector3, col: Color) -> void:
	if parent == null:
		return
	var mote_mesh := SphereMesh.new()
	mote_mesh.radius = 0.010
	mote_mesh.height = 0.014
	mote_mesh.radial_segments = 6
	mote_mesh.rings = 4
	_emit_burst(
		parent,
		pot_pos + Vector3(0.0, 0.14, 0.0),
		mote_mesh,
		Color(col.r, col.g, col.b, 0.85),
		32,
		0.80,
		0.65,
		Vector3(0.0, -1.0, 0.0),
		48.0,
		0.35,
		0.85,
		Vector3(0.0, -1.6, 0.0),
		true
	)


static func spawn_pot_drop_splash(parent: Node, pot_pos: Vector3, col: Color, has_liquid: bool = true) -> void:
	if parent == null:
		return
	var mesh := SphereMesh.new()
	mesh.radius = 0.009
	mesh.height = 0.014
	mesh.radial_segments = 6
	mesh.rings = 4
	var splash_col := Color("#E2AE4B") if has_liquid else col
	splash_col.a = 0.82
	_emit_burst(
		parent,
		pot_pos + Vector3(0.0, 0.04, 0.0),
		mesh,
		splash_col,
		18,
		0.52,
		0.88,
		Vector3(0.0, 1.0, 0.0),
		48.0,
		0.60,
		1.25,
		Vector3(0.0, -6.2, 0.0),
		true
	)


static func spawn_serve_glow(parent: Node, dish_pos: Vector3) -> void:
	if parent == null:
		return
	var spark_mesh := SphereMesh.new()
	spark_mesh.radius = 0.011
	spark_mesh.height = 0.018
	spark_mesh.radial_segments = 6
	spark_mesh.rings = 4
	_emit_burst(
		parent,
		dish_pos + Vector3(0.0, 0.06, 0.0),
		spark_mesh,
		Color(1.0, 0.86, 0.50, 0.82),
		24,
		0.95,
		0.72,
		Vector3(0.0, 1.0, 0.0),
		45.0,
		0.35,
		0.78,
		Vector3(0.0, 0.45, 0.0),
		true
	)


static func _emit_burst(
	parent: Node,
	world_pos: Vector3,
	particle_mesh: Mesh,
	col: Color,
	count: int,
	life: float,
	expl: float,
	dir: Vector3,
	spread_deg: float,
	vel_min: float,
	vel_max: float,
	grav: Vector3,
	transparent: bool = false
) -> void:
	var p := CPUParticles3D.new()
	p.position = world_pos
	p.one_shot = true
	p.emitting = true
	p.amount = count
	p.lifetime = life
	p.explosiveness = expl
	p.direction = dir
	p.spread = spread_deg
	p.initial_velocity_min = vel_min
	p.initial_velocity_max = vel_max
	p.gravity = grav
	p.scale_amount_min = 0.75
	p.scale_amount_max = 1.25

	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.35
	if transparent:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	particle_mesh.surface_set_material(0, mat)
	p.mesh = particle_mesh
	parent.add_child(p)

	var t := parent.get_tree().create_timer(life + 0.35)
	t.timeout.connect(func():
		if is_instance_valid(p):
			p.queue_free()
	)


static func _spawn_ripple(parent: Node, world_pos: Vector3, col: Color, r0: float, r1: float, dur: float) -> void:
	var mi := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = r0 * 0.78
	t.outer_radius = r0
	t.rings = 24
	t.ring_segments = 6
	mi.mesh = t
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = mat
	mi.position = world_pos
	parent.add_child(mi)

	var ratio: float = r1 / maxf(0.01, r0)
	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(ratio, 1.0, ratio), dur).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, dur)
	tw.chain().tween_callback(mi.queue_free)


static func _spawn_blade_flash(parent: Node, world_pos: Vector3, rot_y: float = 0.25) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.22, 0.003, 0.009)
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.97, 0.85, 0.88)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = mat
	mi.position = world_pos
	mi.rotation.y = rot_y
	parent.add_child(mi)

	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(1.25, 1.0, 0.4), 0.24)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.24)
	tw.chain().tween_callback(mi.queue_free)
