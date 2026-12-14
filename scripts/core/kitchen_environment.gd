class_name KitchenEnvironment
extends RefCounted
## Builds the rich Sana'ani 3D room architecture, PBR countertops, arched stained-glass
## Qamariya window, wooden ceiling beams, extractor range hood, cabinet doors with brass
## handles, copper washing basin with brass faucet, and ambient lighting.


static func build(root: Node3D) -> void:
	_build_environment_and_lights(root)
	_build_room_architecture(root)
	_build_counters_and_island(root)
	_build_washing_basin(root)


static func _build_environment_and_lights(root: Node3D) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var hdr_path := "res://assets/hdri/warm-interior.hdr"
	var hdr_tex: Texture2D = null
	if ResourceLoader.exists(hdr_path):
		hdr_tex = ResourceLoader.load(hdr_path) as Texture2D
	if hdr_tex != null:
		var pano := PanoramaSkyMaterial.new()
		pano.panorama = hdr_tex
		sky.sky_material = pano
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_energy = 0.62
	else:
		var proc := ProceduralSkyMaterial.new()
		proc.sky_top_color = Color("#3D2B1F")
		proc.sky_horizon_color = Color("#D69E66")
		proc.ground_bottom_color = Color("#241811")
		sky.sky_material = proc
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color("#D8B894")
		env.ambient_light_energy = 0.55

	env.sky = sky
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.04
	env.glow_enabled = true
	env.glow_intensity = 0.28
	env.glow_bloom = 0.10
	env.glow_hdr_threshold = 1.15

	var world_env := WorldEnvironment.new()
	world_env.name = "KitchenWorldEnv"
	world_env.environment = env
	root.add_child(world_env)

	# Sun beam through left Sana'ani Qamariya window
	var sun := DirectionalLight3D.new()
	sun.name = "QamariyaSunLight"
	sun.light_color = Color("#FFE3BD")
	sun.light_energy = 1.48
	sun.shadow_enabled = true
	sun.position = Vector3(-2.6, 2.7, 1.4)
	sun.look_at_from_position(sun.position, Vector3(0.0, 0.9, -0.5), Vector3.UP)
	root.add_child(sun)

	# Warm overhead brass pendant fill above Prep Island
	var warm_fill := OmniLight3D.new()
	warm_fill.name = "IslandPendantLight"
	warm_fill.light_color = Color("#FFD199")
	warm_fill.light_energy = 1.38
	warm_fill.omni_range = 6.2
	warm_fill.position = Vector3(0.35, 2.35, 0.32)
	root.add_child(warm_fill)

	# Focused task light under stove extractor hood
	var stove_fill := OmniLight3D.new()
	stove_fill.name = "StoveWarmFill"
	stove_fill.light_color = Color("#FFC78A")
	stove_fill.light_energy = 1.15
	stove_fill.omni_range = 4.2
	stove_fill.position = Vector3(-0.86, 1.82, -1.52)
	root.add_child(stove_fill)

	# Subtle warm fill at serving counter
	var serve_fill := OmniLight3D.new()
	serve_fill.name = "ServingWarmFill"
	serve_fill.light_color = Color("#FFD7A6")
	serve_fill.light_energy = 0.72
	serve_fill.omni_range = 3.2
	serve_fill.position = Vector3(1.85, 1.85, -1.35)
	root.add_child(serve_fill)


static func _build_room_architecture(root: Node3D) -> void:
	var room := StaticBody3D.new()
	room.name = "KitchenRoomStatic"
	room.collision_layer = 1
	root.add_child(room)

	var floor_mat := GlbLoader.load_pbr_material("floor-terracotta", Color("#D8B89E"), Vector2(8.0, 7.0), 0.88)
	var wall_mat := GlbLoader.load_pbr_material("wall-plaster", Color("#EEDCC8"), Vector2(3.0, 2.0), 0.92)
	var backsplash_mat := GlbLoader.load_pbr_material("backsplash-stone", Color("#DDD0BF"), Vector2(4.5, 1.0), 0.72)
	var walnut_mat := GlbLoader.load_pbr_material("cabinet-walnut", Color("#5B3A23"), Vector2(2.0, 1.0), 0.72)

	# Floor slab (Top at Y = 0.0)
	_add_static_box(room, "Floor", Vector3(0.0, -0.05, 0.25), Vector3(5.8, 0.1, 5.2), floor_mat)

	# Woven Yemeni Geometric Runner Rug with multi-band border
	var rug_mat := StandardMaterial3D.new()
	rug_mat.albedo_color = Color("#7A2E22")
	rug_mat.roughness = 0.94
	_add_visual_box(room, "YemeniRug", Vector3(0.40, 0.004, 1.32), Vector3(2.05, 0.008, 0.92), rug_mat)
	var rug_border_mat := StandardMaterial3D.new()
	rug_border_mat.albedo_color = Color("#C8923A")
	rug_border_mat.roughness = 0.88
	_add_visual_box(room, "YemeniRugInlay", Vector3(0.40, 0.0085, 1.32), Vector3(1.78, 0.003, 0.68), rug_border_mat)
	var rug_center_mat := StandardMaterial3D.new()
	rug_center_mat.albedo_color = Color("#2C1E1A")
	rug_center_mat.roughness = 0.92
	_add_visual_box(room, "YemeniRugCenter", Vector3(0.40, 0.010, 1.32), Vector3(1.52, 0.002, 0.44), rug_center_mat)

	# Walls on layer 64 so surface drag raycasts (layer 1) never hit walls
	var walls := StaticBody3D.new()
	walls.name = "KitchenWallsStatic"
	walls.collision_layer = 64
	root.add_child(walls)
	_add_static_box(walls, "BackWall", Vector3(0.0, 1.65, -2.15), Vector3(5.6, 3.3, 0.10), wall_mat)
	_add_static_box(walls, "LeftWall", Vector3(-2.75, 1.65, 0.25), Vector3(0.10, 3.3, 5.0), wall_mat)
	_add_static_box(walls, "RightWall", Vector3(2.75, 1.65, 0.25), Vector3(0.10, 3.3, 5.0), wall_mat)
	_add_static_box(walls, "FrontWall", Vector3(0.0, 1.65, 2.75), Vector3(5.6, 3.3, 0.10), wall_mat)
	_add_static_box(walls, "CeilingSlab", Vector3(0.0, 3.25, 0.25), Vector3(5.6, 0.10, 5.0), wall_mat)

	# Exposed dark walnut ceiling beams
	for bx in [-1.8, -0.6, 0.6, 1.8]:
		_add_visual_box(room, "CeilingBeam", Vector3(bx, 3.12, 0.25), Vector3(0.14, 0.16, 4.8), walnut_mat)

	# Stone Backsplash + Brass molding strip above Back Counter
	_add_visual_box(room, "Backsplash", Vector3(0.0, 1.24, -2.09), Vector3(4.58, 0.68, 0.02), backsplash_mat)
	var brass_trim := StandardMaterial3D.new()
	brass_trim.albedo_color = Color("#C8923A")
	brass_trim.metallic = 0.82
	brass_trim.roughness = 0.28
	_add_visual_box(room, "BacksplashTrim", Vector3(0.0, 1.585, -2.085), Vector3(4.58, 0.022, 0.025), brass_trim)

	# Authentic Arched Sana'ani Qamariya Window on Left Wall
	_build_qamariya_window(room, Vector3(-2.68, 1.82, -0.45))

	# Extractor Range Hood above Gas Stove
	_build_range_hood(room, Vector3(-0.86, 1.98, -1.78), brass_trim)

	# Decorative Brass Lanterns hanging from ceiling
	var lantern := GlbLoader.load_normalized_model("res://assets/models/brass-lantern.glb", 0.34)
	lantern.position = Vector3(-1.45, 2.18, -1.35)
	room.add_child(lantern)

	var lantern2 := GlbLoader.load_normalized_model("res://assets/models/brass-lantern.glb", 0.32)
	lantern2.position = Vector3(1.58, 2.18, -1.35)
	room.add_child(lantern2)


static func _build_qamariya_window(parent: Node3D, center: Vector3) -> void:
	var q_root := Node3D.new()
	q_root.name = "SanaaniQamariya"
	q_root.position = center
	parent.add_child(q_root)

	var gypsum := StandardMaterial3D.new()
	gypsum.albedo_color = Color("#F5EDE0")
	gypsum.roughness = 0.78

	# Lower rectangular sill & outer arch ring
	var sill := MeshInstance3D.new()
	var sbox := BoxMesh.new()
	sbox.size = Vector3(0.05, 0.07, 1.08)
	sill.mesh = sbox
	sill.material_override = gypsum
	sill.position = Vector3(0.0, -0.38, 0.0)
	q_root.add_child(sill)

	var outer_arch := MeshInstance3D.new()
	var atorus := TorusMesh.new()
	atorus.inner_radius = 0.43
	atorus.outer_radius = 0.51
	atorus.rings = 28
	atorus.ring_segments = 8
	outer_arch.mesh = atorus
	outer_arch.material_override = gypsum
	outer_arch.rotation = Vector3(0.0, 0.0, PI * 0.5)
	outer_arch.position = Vector3(0.01, 0.04, 0.0)
	q_root.add_child(outer_arch)

	# Inner stained glass medallions (amber, emerald, ruby, sky)
	var glass_colors := [
		{"r": 0.42, "col": Color("#F5B841"), "em": Color("#FFCC66"), "z": 0.0, "y": 0.04},
		{"r": 0.14, "col": Color("#D6453A"), "em": Color("#FF6A4A"), "z": -0.22, "y": -0.02},
		{"r": 0.14, "col": Color("#2E996B"), "em": Color("#4AE09B"), "z": 0.22, "y": -0.02},
		{"r": 0.13, "col": Color("#3A7EC2"), "em": Color("#64B5FF"), "z": 0.0, "y": 0.24},
	]
	for i in range(glass_colors.size()):
		var g: Dictionary = glass_colors[i]
		var disc := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = float(g["r"])
		cyl.bottom_radius = float(g["r"])
		cyl.height = 0.014 if i == 0 else 0.022
		cyl.radial_segments = 24
		disc.mesh = cyl
		var gmat := StandardMaterial3D.new()
		gmat.albedo_color = g["col"]
		gmat.emission_enabled = true
		gmat.emission = g["em"]
		gmat.emission_energy_multiplier = 0.65 if i == 0 else 0.95
		disc.material_override = gmat
		disc.rotation.z = PI * 0.5
		disc.position = Vector3(0.008 if i == 0 else 0.018, float(g["y"]), float(g["z"]))
		q_root.add_child(disc)


static func _build_range_hood(parent: Node3D, pos: Vector3, brass_mat: Material) -> void:
	var hood := Node3D.new()
	hood.name = "RangeHood"
	hood.position = pos
	parent.add_child(hood)

	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color("#2C2622")
	metal.metallic = 0.65
	metal.roughness = 0.38

	var canopy := MeshInstance3D.new()
	var cbox := BoxMesh.new()
	cbox.size = Vector3(0.92, 0.14, 0.58)
	canopy.mesh = cbox
	canopy.material_override = metal
	hood.add_child(canopy)

	var trim := MeshInstance3D.new()
	var tbox := BoxMesh.new()
	tbox.size = Vector3(0.94, 0.026, 0.60)
	trim.mesh = tbox
	trim.material_override = brass_mat
	trim.position.y = -0.06
	hood.add_child(trim)

	var chimney := MeshInstance3D.new()
	var chbox := BoxMesh.new()
	chbox.size = Vector3(0.32, 1.15, 0.28)
	chimney.mesh = chbox
	chimney.material_override = metal
	chimney.position = Vector3(0.0, 0.62, -0.10)
	hood.add_child(chimney)


static func _build_counters_and_island(root: Node3D) -> void:
	var surfaces := StaticBody3D.new()
	surfaces.name = "KitchenCounters"
	surfaces.collision_layer = 1
	root.add_child(surfaces)

	var walnut_mat := GlbLoader.load_pbr_material("cabinet-walnut", Color("#6B472E"), Vector2(2.0, 1.0), 0.68)
	# Use real basalt PBR texture maps bundled in assets/textures/counter-basalt/
	var basalt_mat := GlbLoader.load_pbr_material("counter-basalt", Color("#787068"), Vector2(4.0, 1.2), 0.44, 0.06)
	var island_basalt_mat := GlbLoader.load_pbr_material("counter-basalt", Color("#857C72"), Vector2(2.2, 1.2), 0.40, 0.06)

	var brass_handle := StandardMaterial3D.new()
	brass_handle.albedo_color = Color("#D4A148")
	brass_handle.metallic = 0.88
	brass_handle.roughness = 0.24

	var door_panel_mat := GlbLoader.load_pbr_material("cabinet-walnut", Color("#563621"), Vector2(1.0, 1.0), 0.62)

	# Back Countertop Unit carved cleanly around the recessed Kitchen Sink at X=[1.07..1.61], Z=[-1.81..-1.39]:
	_add_static_box(surfaces, "BackCabinetLeft", Vector3(-0.59, 0.43, -1.74), Vector3(3.32, 0.86, 0.70), walnut_mat)
	_add_static_box(surfaces, "BackCabinetRight", Vector3(1.93, 0.43, -1.74), Vector3(0.64, 0.86, 0.70), walnut_mat)
	_add_static_box(surfaces, "BackCabinetUnderSink", Vector3(1.34, 0.355, -1.74), Vector3(0.54, 0.71, 0.70), walnut_mat)

	_add_static_box(surfaces, "BackCounterLeft", Vector3(-0.61, 0.88, -1.72), Vector3(3.36, 0.04, 0.75), basalt_mat)
	_add_static_box(surfaces, "BackCounterRight", Vector3(1.95, 0.88, -1.72), Vector3(0.68, 0.04, 0.75), basalt_mat)
	_add_static_box(surfaces, "BackCounterSinkBack", Vector3(1.34, 0.88, -1.9525), Vector3(0.54, 0.04, 0.285), basalt_mat)
	_add_static_box(surfaces, "BackCounterSinkFront", Vector3(1.34, 0.88, -1.3675), Vector3(0.54, 0.04, 0.045), basalt_mat)

	# Recessed cabinet doors & brass handles on back cabinet front face (Z = -1.39)
	for i in range(6):
		var dx: float = -1.85 + float(i) * 0.74
		var is_sink_bay: bool = (i == 4)
		var d_h: float = 0.56 if is_sink_bay else 0.68
		var d_y: float = 0.36 if is_sink_bay else 0.42
		_add_visual_box(surfaces, "BackDoor_%d" % i, Vector3(dx, d_y, -1.385), Vector3(0.64, d_h, 0.02), door_panel_mat)
		_add_visual_box(surfaces, "BackHandle_%d" % i, Vector3(dx + 0.22, d_y + 0.12, -1.368), Vector3(0.018, 0.11, 0.018), brass_handle)

	# Walnut Spice & Tea Shelves on Back Wall (Y = 1.54 & Y = 2.02)
	_add_static_box(surfaces, "LowerWallShelf", Vector3(0.98, 1.54, -1.94), Vector3(1.42, 0.035, 0.24), walnut_mat)
	_add_static_box(surfaces, "UpperWallShelf", Vector3(0.98, 2.02, -1.94), Vector3(1.42, 0.035, 0.24), walnut_mat)
	_attach_shelf_badge(surfaces, "بهارات الزربيان", Vector3(0.54, 1.54, -1.815))
	_attach_shelf_badge(surfaces, "زعفران منقوع", Vector3(0.76, 1.54, -1.815))
	_attach_shelf_badge(surfaces, "كركم وهيل", Vector3(0.98, 1.54, -1.815))

	var tea_set := GlbLoader.load_normalized_model("res://assets/models/adani-tea-set.glb", 0.44, 0.1)
	tea_set.position = Vector3(1.18, 2.038, -1.94)
	surfaces.add_child(tea_set)

	# Prep Island Unit at [0.42, 0, 0.44]: Top strictly at Y = 0.90m
	_add_static_box(surfaces, "PrepIslandBase", Vector3(0.42, 0.43, 0.44), Vector3(1.54, 0.86, 0.74), walnut_mat)
	_add_static_box(surfaces, "PrepIslandSlab", Vector3(0.42, 0.88, 0.44), Vector3(1.64, 0.04, 0.82), island_basalt_mat)

	for i in range(2):
		var ix: float = 0.04 + float(i) * 0.76
		_add_visual_box(surfaces, "IslandDoor_%d" % i, Vector3(ix, 0.42, 0.815), Vector3(0.66, 0.66, 0.02), door_panel_mat)
		_add_visual_box(surfaces, "IslandHandle_%d" % i, Vector3(ix + 0.22, 0.56, 0.832), Vector3(0.018, 0.11, 0.018), brass_handle)

	# Woven Wicker Produce Basket on Prep Island back corner
	var basket := GlbLoader.load_normalized_model("res://assets/models/wicker-basket.glb", 0.34, 0.28)
	basket.position = Vector3(-0.22, 0.90, 0.20)
	surfaces.add_child(basket)

	# Hardwood Cutting Board resting on Prep Island at [0.14, 0.90, 0.44]
	var board_model := GlbLoader.load_normalized_model("res://assets/models/cutting-board.glb", 0.44)
	board_model.position = Vector3(0.14, 0.90, 0.44)
	surfaces.add_child(board_model)
	_add_static_box(surfaces, "CuttingBoardCol", Vector3(0.14, 0.916, 0.44), Vector3(0.44, 0.032, 0.24), null, false)

	var board_zone := DropZone.new()
	board_zone.zone_id = "cutting-board"
	board_zone.zone_type = "cutting_board"
	board_zone.indicator_radius = 0.21
	board_zone.snap_offset = Vector3(0.0, 0.025, 0.0)
	board_zone.position = Vector3(0.14, 0.92, 0.44)
	var bz_col := CollisionShape3D.new()
	var bz_shape := BoxShape3D.new()
	bz_shape.size = Vector3(0.42, 0.14, 0.25)
	bz_col.shape = bz_shape
	board_zone.add_child(bz_col)
	root.add_child(board_zone)


static func _build_washing_basin(root: Node3D) -> void:
	var basin := StaticBody3D.new()
	basin.name = "CopperWashingBasin"
	basin.position = Vector3(1.34, 0.90, -1.60)
	basin.collision_layer = 1
	root.add_child(basin)

	var copper_rim_mat := StandardMaterial3D.new()
	copper_rim_mat.albedo_color = Color("#B87248")
	copper_rim_mat.metallic = 0.82
	copper_rim_mat.roughness = 0.28

	var steel_sink_mat := StandardMaterial3D.new()
	steel_sink_mat.albedo_color = Color("#747A80")
	steel_sink_mat.metallic = 0.86
	steel_sink_mat.roughness = 0.34

	var dark_sink_floor := StandardMaterial3D.new()
	dark_sink_floor.albedo_color = Color("#585E64")
	dark_sink_floor.metallic = 0.82
	dark_sink_floor.roughness = 0.38

	var brass_faucet := StandardMaterial3D.new()
	brass_faucet.albedo_color = Color("#D4A148")
	brass_faucet.metallic = 0.88
	brass_faucet.roughness = 0.22

	# 1. Recessed Sink Cavity (0.54m wide x 0.42m deep, sunk 16cm below Y=0.90 counter!)
	# Bottom floor at local Y = -0.16 (world Y = 0.74) with collider
	_add_static_box(basin, "SinkFloor", Vector3(0.0, -0.165, 0.0), Vector3(0.52, 0.02, 0.40), dark_sink_floor)
	# Inner 4 sink walls
	_add_static_box(basin, "SinkWallLeft", Vector3(-0.26, -0.075, 0.0), Vector3(0.02, 0.17, 0.40), steel_sink_mat)
	_add_static_box(basin, "SinkWallRight", Vector3(0.26, -0.075, 0.0), Vector3(0.02, 0.17, 0.40), steel_sink_mat)
	_add_static_box(basin, "SinkWallBack", Vector3(0.0, -0.075, -0.20), Vector3(0.54, 0.17, 0.02), steel_sink_mat)
	_add_static_box(basin, "SinkWallFront", Vector3(0.0, -0.075, 0.185), Vector3(0.54, 0.17, 0.02), steel_sink_mat)

	# Hammered copper top bezel lip framing the sink cutout cleanly on the basalt counter
	_add_visual_box(basin, "SinkRimBack", Vector3(0.0, 0.006, -0.21), Vector3(0.57, 0.014, 0.032), copper_rim_mat)
	_add_visual_box(basin, "SinkRimFront", Vector3(0.0, 0.006, 0.21), Vector3(0.57, 0.014, 0.032), copper_rim_mat)
	_add_visual_box(basin, "SinkRimLeft", Vector3(-0.272, 0.006, 0.0), Vector3(0.028, 0.014, 0.44), copper_rim_mat)
	_add_visual_box(basin, "SinkRimRight", Vector3(0.272, 0.006, 0.0), Vector3(0.028, 0.014, 0.44), copper_rim_mat)

	# Stainless/Brass Drain Strainer visible through clear water at sink bottom
	var drain_ring := MeshInstance3D.new()
	var dcyl := CylinderMesh.new()
	dcyl.top_radius = 0.042
	dcyl.bottom_radius = 0.042
	dcyl.height = 0.004
	drain_ring.mesh = dcyl
	drain_ring.material_override = brass_faucet
	drain_ring.position = Vector3(0.0, -0.153, -0.02)
	basin.add_child(drain_ring)

	var drain_hole := MeshInstance3D.new()
	var dhcyl := CylinderMesh.new()
	dhcyl.top_radius = 0.026
	dhcyl.bottom_radius = 0.026
	dhcyl.height = 0.005
	drain_hole.mesh = dhcyl
	var hole_mat := StandardMaterial3D.new()
	hole_mat.albedo_color = Color("#181615")
	hole_mat.roughness = 0.7
	drain_hole.material_override = hole_mat
	drain_hole.position = Vector3(0.0, -0.152, -0.02)
	basin.add_child(drain_hole)

	# 2. Curved Gooseneck Brass Faucet + Hot/Cold Handles + Running Stream
	var faucet_z: float = -0.255
	_add_visual_box(basin, "FaucetBasePlate", Vector3(0.0, 0.008, faucet_z), Vector3(0.22, 0.014, 0.055), brass_faucet)

	# Hot & Cold Tap Valves
	for side_x: float in [-0.075, 0.075]:
		var knob_stem := MeshInstance3D.new()
		var kcyl := CylinderMesh.new()
		kcyl.top_radius = 0.011
		kcyl.bottom_radius = 0.014
		kcyl.height = 0.036
		knob_stem.mesh = kcyl
		knob_stem.material_override = brass_faucet
		knob_stem.position = Vector3(side_x, 0.030, faucet_z)
		basin.add_child(knob_stem)

		var lever := MeshInstance3D.new()
		var lbox := BoxMesh.new()
		lbox.size = Vector3(0.045, 0.009, 0.012)
		lever.mesh = lbox
		lever.material_override = brass_faucet
		lever.position = Vector3(side_x, 0.048, faucet_z)
		lever.rotation.y = 0.35 if side_x < 0.0 else -0.35
		basin.add_child(lever)

	# Smooth curved gooseneck pipe via 10 segments rising and arching over the sink
	var arch_pts: Array[Vector3] = []
	arch_pts.append(Vector3(0.0, 0.015, faucet_z))
	arch_pts.append(Vector3(0.0, 0.145, faucet_z))
	for ai in range(9):
		var ang: float = (float(ai) / 8.0) * PI
		var z_off: float = (1.0 - cos(ang)) * 0.085
		var y_off: float = sin(ang) * 0.095
		arch_pts.append(Vector3(0.0, 0.175 + y_off, faucet_z + z_off))
	arch_pts.append(Vector3(0.0, 0.155, faucet_z + 0.170))

	for si in range(arch_pts.size() - 1):
		var a: Vector3 = arch_pts[si]
		var b: Vector3 = arch_pts[si + 1]
		var seg := MeshInstance3D.new()
		var scyl := CylinderMesh.new()
		scyl.top_radius = 0.010
		scyl.bottom_radius = 0.010
		scyl.height = a.distance_to(b) + 0.004
		seg.mesh = scyl
		seg.material_override = brass_faucet
		seg.position = (a + b) * 0.5
		var dir: Vector3 = (b - a).normalized()
		if absf(dir.dot(Vector3.UP)) < 0.999:
			seg.look_at_from_position(seg.position, b, Vector3.RIGHT)
			seg.rotate_object_local(Vector3.RIGHT, PI * 0.5)
		basin.add_child(seg)

	# Flared Aerator Nozzle Tip at (0, 0.155, -0.085)
	var nozzle := MeshInstance3D.new()
	var ncyl := CylinderMesh.new()
	ncyl.top_radius = 0.012
	ncyl.bottom_radius = 0.015
	ncyl.height = 0.022
	nozzle.mesh = ncyl
	nozzle.material_override = brass_faucet
	nozzle.position = Vector3(0.0, 0.152, faucet_z + 0.170)
	basin.add_child(nozzle)

	# Running Tap Water Stream (flows from brass nozzle straight down to the drain strainer at Y = -0.153)
	var faucet_stream := MeshInstance3D.new()
	faucet_stream.name = "FaucetStream"
	var fscyl := CylinderMesh.new()
	fscyl.top_radius = 0.0055
	fscyl.bottom_radius = 0.0085
	fscyl.height = 0.305
	fscyl.radial_segments = 10
	fscyl.rings = 8
	faucet_stream.mesh = fscyl
	var fs_shader := load("res://assets/shaders/liquid_stream.gdshader") as Shader
	if fs_shader != null:
		var fs_mat := ShaderMaterial.new()
		fs_mat.shader = fs_shader
		fs_mat.set_shader_parameter("stream_color", Color(0.62, 0.88, 0.98, 0.72))
		fs_mat.set_shader_parameter("highlight_color", Color(0.95, 0.99, 1.0, 0.95))
		faucet_stream.material_override = fs_mat
	faucet_stream.position = Vector3(0.0, 0.0, faucet_z + 0.170)
	faucet_stream.visible = false
	basin.add_child(faucet_stream)

	# Clickable Faucet Control (layer 6 equipment_controls)
	var faucet_ctrl := StaticBody3D.new()
	faucet_ctrl.name = "FaucetControl"
	faucet_ctrl.position = Vector3(0.0, 0.14, faucet_z + 0.06)
	faucet_ctrl.collision_layer = 32
	faucet_ctrl.set_meta("control_type", "faucet")
	faucet_ctrl.add_to_group("equipment_controls")
	var fcs := CollisionShape3D.new()
	var fbox := BoxShape3D.new()
	fbox.size = Vector3(0.24, 0.28, 0.22)
	fcs.shape = fbox
	faucet_ctrl.add_child(fcs)
	basin.add_child(faucet_ctrl)

	# 3. Faucet & Drain Controller node (no standing/accumulated water pool in sink; water drains directly)
	var BasinWaterScript := preload("res://scripts/cooking/basin_water_controller.gd")
	var water_mesh := BasinWaterScript.new()
	water_mesh.name = "BasinWaterSurface"
	water_mesh.position.y = -0.15
	water_mesh.visible = false
	basin.add_child(water_mesh)

	# 4. Generous Sink Wash DropZone covering the whole recessed basin
	var wash_zone := DropZone.new()
	wash_zone.zone_id = "washing-basin"
	wash_zone.zone_type = "washing_basin"
	wash_zone.indicator_radius = 0.22
	wash_zone.snap_offset = Vector3(0.0, -0.06, 0.0)
	wash_zone.position = Vector3(1.34, 0.90, -1.60)
	var wz_col := CollisionShape3D.new()
	var wz_shape := BoxShape3D.new()
	wz_shape.size = Vector3(0.52, 0.28, 0.40)
	wz_col.shape = wz_shape
	wash_zone.add_child(wz_col)
	root.add_child(wash_zone)


static func _get_arabic_label_font() -> Font:
	for fp: String in [
		"res://assets/fonts/NotoNaskhArabicUI-Bold.ttf",
		"res://assets/fonts/Cairo-VariableFont.ttf",
	]:
		if ResourceLoader.exists(fp):
			var r := ResourceLoader.load(fp)
			if r is Font:
				return r as Font
		if FileAccess.file_exists(fp):
			var ff := FontFile.new()
			var b := FileAccess.get_file_as_bytes(fp)
			if not b.is_empty():
				ff.data = b
				return ff
	return null


static func _attach_shelf_badge(parent: Node3D, text_ar: String, pos: Vector3) -> void:
	var badge := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.175, 0.036, 0.005)
	badge.mesh = bm
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color("#2E1C10")
	bmat.roughness = 0.52
	badge.material_override = bmat
	badge.position = pos
	parent.add_child(badge)

	var rim := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(0.182, 0.042, 0.003)
	rim.mesh = rm
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color("#C8923A")
	rmat.metallic = 0.72
	rmat.roughness = 0.30
	rim.material_override = rmat
	rim.position = pos + Vector3(0.0, 0.0, -0.0015)
	parent.add_child(rim)

	var lbl := Label3D.new()
	lbl.text = text_ar
	lbl.font = _get_arabic_label_font()
	lbl.font_size = 46
	lbl.pixel_size = 0.00050
	lbl.modulate = Color("#FFE8B8")
	lbl.outline_size = 3
	lbl.outline_modulate = Color("#1A0E06")
	lbl.text_direction = TextServer.DIRECTION_RTL
	lbl.position = pos + Vector3(0.0, 0.0, 0.0040)
	parent.add_child(lbl)


static func _add_static_box(parent: StaticBody3D, box_name: String, pos: Vector3, size: Vector3, mat: Material, add_mesh: bool = true) -> void:
	if add_mesh:
		var mi := MeshInstance3D.new()
		mi.name = box_name
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		if mat != null:
			mi.material_override = mat
		mi.position = pos
		parent.add_child(mi)

	var col := CollisionShape3D.new()
	col.name = "%sCol" % box_name
	var bs := BoxShape3D.new()
	bs.size = size
	col.shape = bs
	col.position = pos
	parent.add_child(col)


static func _add_visual_box(parent: Node3D, box_name: String, pos: Vector3, size: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.name = box_name
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
