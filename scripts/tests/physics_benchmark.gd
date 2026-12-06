extends SceneTree
## Physics stability & backend comparison helper for GodotPhysics3D vs JoltPhysics.
## Run with: godot --headless --path <project> -s res://scripts/tests/physics_benchmark.gd

func _initialize() -> void:
	var active_engine: String = str(ProjectSettings.get_setting("physics/3d/physics_engine", "DEFAULT"))
	print("PHYSICS_ENGINE_SETTING=%s" % active_engine)
	for p in ProjectSettings.get_property_list():
		if str(p["name"]) == "physics/3d/physics_engine":
			print("AVAILABLE_PHYSICS_ENGINES=%s" % str(p["hint_string"]))
	print("PHYSICS_SERVER_CLASS=%s" % PhysicsServer3D.get_class())

	# Build simple deterministic counter + stacked cookware/ingredient test space
	var space := Node3D.new()
	root.add_child(space)

	var floor_body := StaticBody3D.new()
	var floor_col := CollisionShape3D.new()
	var fbox := BoxShape3D.new()
	fbox.size = Vector3(2.0, 0.1, 2.0)
	floor_col.shape = fbox
	floor_col.position = Vector3(0.0, 0.85, 0.0)
	floor_body.add_child(floor_col)
	space.add_child(floor_body)

	var bodies: Array[RigidBody3D] = []
	for i in range(12):
		var rb := RigidBody3D.new()
		rb.position = Vector3((float(i % 4) - 1.5) * 0.22, 1.05 + float(i / 4) * 0.16, 0.0)
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.06
		cyl.height = 0.10
		cs.shape = cyl
		rb.add_child(cs)
		rb.linear_damp = 1.6
		rb.angular_damp = 2.8
		space.add_child(rb)
		bodies.append(rb)

	var t0: int = Time.get_ticks_usec()
	for _step in range(180):
		await physics_frame
	var elapsed_ms: float = float(Time.get_ticks_usec() - t0) / 1000.0

	var tunneled: int = 0
	var max_drift_speed: float = 0.0
	for b in bodies:
		if b.global_position.y < 0.82:
			tunneled += 1
		max_drift_speed = maxf(max_drift_speed, b.linear_velocity.length())

	print("BENCHMARK_STEPS=180 ELAPSED_MS=%.2f TUNNELED=%d MAX_RESIDUAL_SPEED=%.5f" % [elapsed_ms, tunneled, max_drift_speed])
	quit(0)
