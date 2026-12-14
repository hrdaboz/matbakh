class_name Kitchen2DEffects
extends RefCounted
## Lightweight, high-juice 2D particle & visual effect helpers for MATBAKH 2D:
## water droplets, rice cascades, veggie chop bursts, spice clouds, and golden serve sparkles.


static func spawn_chop_burst(parent: Node, pos: Vector2, col: Color, done: bool = false) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.z_index = 120
	p.one_shot = true
	p.emitting = true
	p.amount = 18 if done else 10
	p.lifetime = 0.45
	p.explosiveness = 0.92
	p.direction = Vector2(0.0, -1.0)
	p.spread = 70.0
	p.initial_velocity_min = 90.0
	p.initial_velocity_max = 220.0
	p.gravity = Vector2(0.0, 560.0)
	p.scale_amount_min = 4.0
	p.scale_amount_max = 8.5
	p.color = col
	parent.add_child(p)
	_auto_free(p, 0.75)


static func spawn_water_splash(parent: Node, pos: Vector2, count: int = 16, col: Color = Color(0.75, 0.94, 1.0, 0.90)) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.z_index = 115
	p.one_shot = true
	p.emitting = true
	p.amount = count
	p.lifetime = 0.44
	p.explosiveness = 0.85
	p.direction = Vector2(0.0, -1.0)
	p.spread = 68.0
	p.initial_velocity_min = 65.0
	p.initial_velocity_max = 185.0
	p.gravity = Vector2(0.0, 520.0)
	p.scale_amount_min = 0.16
	p.scale_amount_max = 0.34
	p.texture = CookingEffects.get_droplet_texture()
	p.color = col
	parent.add_child(p)
	_auto_free(p, 0.75)


static func spawn_stir_swish_puffs(parent: Node, pos: Vector2, col: Color = Color(1.0, 0.96, 0.86, 0.50)) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.z_index = 112
	p.one_shot = true
	p.emitting = true
	p.amount = 8
	p.lifetime = 0.45
	p.explosiveness = 0.75
	p.direction = Vector2(0.0, -1.0)
	p.spread = 110.0
	p.initial_velocity_min = 25.0
	p.initial_velocity_max = 65.0
	p.gravity = Vector2(0.0, 40.0)
	p.scale_amount_min = 0.25
	p.scale_amount_max = 0.55
	p.texture = CookingEffects.get_soft_puff_texture()
	p.color = col
	parent.add_child(p)
	_auto_free(p, 0.70)


static func spawn_rice_cascade(parent: Node, pos: Vector2, count: int = 28) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.z_index = 118
	p.one_shot = true
	p.emitting = true
	p.amount = count
	p.lifetime = 0.55
	p.explosiveness = 0.55
	p.direction = Vector2(0.0, 1.0)
	p.spread = 28.0
	p.initial_velocity_min = 50.0
	p.initial_velocity_max = 130.0
	p.gravity = Vector2(0.0, 480.0)
	p.scale_amount_min = 3.0
	p.scale_amount_max = 5.5
	p.color = Color("#FFFDF4")
	parent.add_child(p)
	_auto_free(p, 0.85)


static func spawn_spice_puff(parent: Node, pos: Vector2, col: Color) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.z_index = 118
	p.one_shot = true
	p.emitting = true
	p.amount = 22
	p.lifetime = 0.65
	p.explosiveness = 0.75
	p.direction = Vector2(0.0, 1.0)
	p.spread = 55.0
	p.initial_velocity_min = 30.0
	p.initial_velocity_max = 100.0
	p.gravity = Vector2(0.0, 120.0)
	p.scale_amount_min = 4.0
	p.scale_amount_max = 9.0
	p.color = Color(col.r, col.g, col.b, 0.82)
	parent.add_child(p)
	_auto_free(p, 0.95)


static func spawn_serve_sparkles(parent: Node, pos: Vector2) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.z_index = 125
	p.one_shot = true
	p.emitting = true
	p.amount = 36
	p.lifetime = 0.90
	p.explosiveness = 0.88
	p.direction = Vector2(0.0, -1.0)
	p.spread = 160.0
	p.initial_velocity_min = 80.0
	p.initial_velocity_max = 220.0
	p.gravity = Vector2(0.0, 180.0)
	p.scale_amount_min = 4.5
	p.scale_amount_max = 10.0
	p.color = Color("#FFD966")
	parent.add_child(p)
	_auto_free(p, 1.2)


static func spawn_confetti_burst(parent: Node, pos: Vector2) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.z_index = 130
	p.one_shot = true
	p.emitting = true
	p.amount = 48
	p.lifetime = 1.6
	p.explosiveness = 0.85
	p.direction = Vector2(0.0, -1.0)
	p.spread = 140.0
	p.initial_velocity_min = 140.0
	p.initial_velocity_max = 320.0
	p.gravity = Vector2(0.0, 260.0)
	p.angular_velocity_min = -180.0
	p.angular_velocity_max = 180.0
	p.scale_amount_min = 5.0
	p.scale_amount_max = 11.0
	p.color = Color("#FFD84D")
	parent.add_child(p)
	_auto_free(p, 1.9)


static func _auto_free(node: Node, delay_s: float) -> void:
	if node.get_tree() == null:
		return
	var t := node.get_tree().create_timer(delay_s)
	t.timeout.connect(func():
		if is_instance_valid(node):
			node.queue_free()
	)
