class_name CookingEffects
extends RefCounted
## Realistic procedural 3D water splash, mist, steam, juice droplets, sizzle pops,
## and spice dust bursts using soft radial textures and velocity-aligned droplets
## optimized for Godot 4.7 GL Compatibility.

static var _soft_puff_tex: Texture2D = null
static var _droplet_tex: Texture2D = null


static func get_soft_puff_texture() -> Texture2D:
	if _soft_puff_tex != null:
		return _soft_puff_tex
	var size: int = 64
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var half: float = float(size - 1) * 0.5
	for y in range(size):
		for x in range(size):
			var dx: float = (float(x) - half) / half
			var dy: float = (float(y) - half) / half
			var r2: float = dx * dx + dy * dy
			var a: float = clampf(exp(-r2 * 3.4) * (1.0 - clampf(r2, 0.0, 1.0)), 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	_soft_puff_tex = ImageTexture.create_from_image(img)
	return _soft_puff_tex


static func get_droplet_texture() -> Texture2D:
	if _droplet_tex != null:
		return _droplet_tex
	var size: int = 32
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var half: float = float(size - 1) * 0.5
	for y in range(size):
		for x in range(size):
			var dx: float = (float(x) - half) / half
			var dy: float = (float(y) - half) / half
			var r2: float = dx * dx + dy * dy
			var a: float = clampf(1.0 - smoothstep_f(0.25, 1.0, sqrt(r2)), 0.0, 1.0)
			var spec: float = clampf(exp(-((dx + 0.25) * (dx + 0.25) + (dy + 0.25) * (dy + 0.25)) * 12.0), 0.0, 1.0)
			img.set_pixel(x, y, Color(0.88 + 0.12 * spec, 0.95 + 0.05 * spec, 1.0, a))
	_droplet_tex = ImageTexture.create_from_image(img)
	return _droplet_tex


static func smoothstep_f(edge0: float, edge1: float, x: float) -> float:
	var t := clampf((x - edge0) / maxf(0.0001, edge1 - edge0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func spawn_water_wash(parent: Node, target_pos: Vector3, is_rice: bool = false) -> void:
	if parent == null:
		return
	var basin_water := parent.get_node_or_null("CopperWashingBasin/BasinWaterSurface")
	if basin_water != null and basin_water.has_method("trigger_splash"):
		basin_water.call("trigger_splash", 1.35, false)

	if is_rice:
		spawn_rice_pour(parent, target_pos, true)
	else:
		_emit_water_droplets(parent, target_pos + Vector3(0.0, 0.02, 0.0), Color(0.76, 0.93, 0.99, 0.86), 28, 0.65, 1.45)
		_emit_soft_mist(parent, target_pos + Vector3(0.0, 0.025, 0.0), Color(0.86, 0.95, 1.0, 0.30), 10, 0.42, 0.06)
		_spawn_ripple(parent, target_pos + Vector3(0.0, 0.008, 0.0), Color(0.82, 0.96, 1.0, 0.68), 0.03, 0.16, 0.55)


static func spawn_rice_pour(parent: Node, target_pos: Vector3, in_water: bool = false) -> void:
	if parent == null:
		return
	var grain_mesh := CapsuleMesh.new()
	grain_mesh.radius = 0.0018
	grain_mesh.height = 0.0115
	grain_mesh.radial_segments = 5
	grain_mesh.rings = 2
	_emit_burst(
		parent,
		target_pos + Vector3(0.0, 0.16, 0.0),
		grain_mesh,
		Color("#FFFDF4"),
		68,
		0.72,
		0.55,
		Vector3(0.0, -1.0, 0.0),
		28.0,
		0.55,
		1.25,
		Vector3(0.0, -6.4, 0.0)
	)

	if in_water:
		var basin_water := parent.get_node_or_null("CopperWashingBasin/BasinWaterSurface")
		if basin_water != null and basin_water.has_method("trigger_splash"):
			basin_water.call("trigger_splash", 1.25, false)
		_emit_water_droplets(parent, target_pos + Vector3(0.0, 0.015, 0.0), Color(0.78, 0.94, 0.99, 0.85), 26, 0.60, 1.30)
		_emit_soft_mist(parent, target_pos + Vector3(0.0, 0.02, 0.0), Color(0.90, 0.96, 1.0, 0.28), 8, 0.40, 0.055)
	else:
		_emit_soft_mist(parent, target_pos + Vector3(0.0, 0.04, 0.0), Color(0.98, 0.96, 0.90, 0.24), 8, 0.55, 0.065)


static func spawn_rice_trickle(parent: Node, spout_pos: Vector3) -> void:
	if parent == null:
		return
	var grain_mesh := CapsuleMesh.new()
	grain_mesh.radius = 0.0017
	grain_mesh.height = 0.011
	grain_mesh.radial_segments = 4
	grain_mesh.rings = 2
	_emit_burst(
		parent,
		spout_pos,
		grain_mesh,
		Color("#FFFDF2"),
		16,
		0.45,
		0.35,
		Vector3(-0.18, -1.0, 0.0).normalized(),
		16.0,
		0.35,
		0.78,
		Vector3(0.0, -6.5, 0.0)
	)


static func spawn_pour_splash(parent: Node, hit_pos: Vector3, is_oil: bool = false) -> void:
	if parent == null:
		return
	var col := Color(0.94, 0.78, 0.34, 0.82) if is_oil else Color(0.74, 0.92, 0.99, 0.84)
	_emit_water_droplets(parent, hit_pos, col, 6, 0.38, 0.85)
	if randf() < 0.45:
		_spawn_ripple(parent, hit_pos + Vector3(0.0, 0.004, 0.0), Color(col.r, col.g, col.b, 0.55), 0.015, 0.075, 0.36)


static func spawn_chop_burst(parent: Node, board_pos: Vector3, col: Color, completed: bool = false, _cut_angle_rad: float = 0.25) -> void:
	if parent == null:
		return
	# Fine realistic juice spray droplets aligned to splash arc
	var juice_col := Color(col.r, col.g, col.b, 0.78)
	_emit_water_droplets(parent, board_pos + Vector3(0.0, 0.025, 0.0), juice_col, 14 if completed else 8, 0.42, 0.95)
	_emit_soft_mist(parent, board_pos + Vector3(0.0, 0.028, 0.0), Color(col.r, col.g, col.b, 0.24), 5 if completed else 3, 0.28, 0.042)


static func spawn_spice_cloud(parent: Node, pot_pos: Vector3, col: Color) -> void:
	if parent == null:
		return
	_emit_soft_mist(parent, pot_pos + Vector3(0.0, 0.12, 0.0), Color(col.r, col.g, col.b, 0.45), 18, 0.85, 0.075)
	var mote_mesh := BoxMesh.new()
	mote_mesh.size = Vector3(0.004, 0.004, 0.004)
	_emit_burst(
		parent,
		pot_pos + Vector3(0.0, 0.14, 0.0),
		mote_mesh,
		Color(col.r, col.g, col.b, 0.90),
		28,
		0.72,
		0.65,
		Vector3(0.0, -1.0, 0.0),
		45.0,
		0.30,
		0.78,
		Vector3(0.0, -2.2, 0.0),
		true
	)


static func spawn_pot_drop_splash(parent: Node, pot_pos: Vector3, col: Color, has_liquid: bool = true) -> void:
	if parent == null:
		return
	if has_liquid:
		_emit_water_droplets(parent, pot_pos + Vector3(0.0, 0.04, 0.0), Color(0.88, 0.74, 0.45, 0.86), 16, 0.55, 1.15)
		_spawn_ripple(parent, pot_pos + Vector3(0.0, 0.042, 0.0), Color(0.95, 0.88, 0.70, 0.60), 0.02, 0.095, 0.42)
	else:
		_emit_soft_mist(parent, pot_pos + Vector3(0.0, 0.05, 0.0), Color(col.r, col.g, col.b, 0.30), 8, 0.45, 0.055)


static func spawn_sizzle_burst(parent: Node, pot_pos: Vector3) -> void:
	if parent == null:
		return
	_emit_water_droplets(parent, pot_pos + Vector3(0.0, 0.04, 0.0), Color(0.98, 0.84, 0.42, 0.85), 5, 0.35, 0.75)
	_emit_soft_mist(parent, pot_pos + Vector3(0.0, 0.07, 0.0), Color(0.96, 0.92, 0.85, 0.22), 3, 0.65, 0.065)


static func spawn_serve_glow(parent: Node, dish_pos: Vector3) -> void:
	if parent == null:
		return
	_emit_soft_mist(parent, dish_pos + Vector3(0.0, 0.06, 0.0), Color(1.0, 0.88, 0.54, 0.36), 16, 1.05, 0.085)


static func _emit_water_droplets(parent: Node, world_pos: Vector3, col: Color, count: int, vel_min: float, vel_max: float) -> void:
	var p := CPUParticles3D.new()
	p.position = world_pos
	p.one_shot = true
	p.emitting = true
	p.amount = count
	p.lifetime = 0.46
	p.explosiveness = 0.90
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.spread = 52.0
	p.initial_velocity_min = vel_min
	p.initial_velocity_max = vel_max
	p.gravity = Vector3(0.0, -7.8, 0.0)
	p.scale_amount_min = 0.65
	p.scale_amount_max = 1.35

	var q := QuadMesh.new()
	q.size = Vector2(0.011, 0.020)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_texture = get_droplet_texture()
	mat.albedo_color = col
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	q.surface_set_material(0, mat)
	p.mesh = q
	parent.add_child(p)

	var t := parent.get_tree().create_timer(0.80)
	t.timeout.connect(func():
		if is_instance_valid(p):
			p.queue_free()
	)


static func _emit_soft_mist(parent: Node, world_pos: Vector3, col: Color, count: int, life: float, quad_size: float) -> void:
	var p := CPUParticles3D.new()
	p.position = world_pos
	p.one_shot = true
	p.emitting = true
	p.amount = count
	p.lifetime = life
	p.explosiveness = 0.72
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.spread = 60.0
	p.initial_velocity_min = 0.16
	p.initial_velocity_max = 0.42
	p.gravity = Vector3(0.0, 0.25, 0.0)
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.6

	var q := QuadMesh.new()
	q.size = Vector2(quad_size, quad_size)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_texture = get_soft_puff_texture()
	mat.albedo_color = col
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	q.surface_set_material(0, mat)
	p.mesh = q
	parent.add_child(p)

	var t := parent.get_tree().create_timer(life + 0.30)
	t.timeout.connect(func():
		if is_instance_valid(p):
			p.queue_free()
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
	t.inner_radius = r0 * 0.85
	t.outer_radius = r0
	t.rings = 28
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
	tw.tween_property(mi, "scale", Vector3(ratio, 0.35, ratio), dur).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, dur)
	tw.chain().tween_callback(mi.queue_free)
