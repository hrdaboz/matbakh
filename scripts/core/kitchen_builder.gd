class_name KitchenBuilder
extends RefCounted
## Builds the authentic Yemeni Sana'ani MATBAKH kitchen geometry, lighting,
## static counter/island colliders (Y = 0.90m), copper washing basin, spice rack,
## and all physical RigidBody3D InteractableItems (cookware, utensils, ingredients).


static func build_all(root: Node3D) -> void:
	_build_environment_and_lights(root)
	_build_room_architecture(root)
	_build_counters_and_island(root)
	_build_washing_basin(root)
	_build_cookware(root)
	_build_utensils(root)
	_build_prep_ingredients(root)
	_build_spice_jars(root)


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
		env.ambient_light_energy = 0.65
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
	env.tonemap_exposure = 1.08

	var world_env := WorldEnvironment.new()
	world_env.name = "KitchenWorldEnv"
	world_env.environment = env
	root.add_child(world_env)

	# Sun beam through left Sana'ani Qamariya window
	var sun := DirectionalLight3D.new()
	sun.name = "QamariyaSunLight"
	sun.light_color = Color("#FFE3BD")
	sun.light_energy = 1.55
	sun.shadow_enabled = true
	sun.position = Vector3(-2.6, 2.7, 1.4)
	sun.look_at_from_position(sun.position, Vector3(0.0, 0.9, -0.5), Vector3.UP)
	root.add_child(sun)

	# Warm overhead brass pendant fill above Prep Island & Stove
	var warm_fill := OmniLight3D.new()
	warm_fill.name = "IslandPendantLight"
	warm_fill.light_color = Color("#FFD199")
	warm_fill.light_energy = 1.45
	warm_fill.omni_range = 6.2
	warm_fill.position = Vector3(0.35, 2.35, 0.32)
	root.add_child(warm_fill)

	var stove_fill := OmniLight3D.new()
	stove_fill.name = "StoveWarmFill"
	stove_fill.light_color = Color("#FFC78A")
	stove_fill.light_energy = 1.15
	stove_fill.omni_range = 4.5
	stove_fill.position = Vector3(-0.7, 2.15, -1.2)
	root.add_child(stove_fill)


static func _build_room_architecture(root: Node3D) -> void:
	var room := StaticBody3D.new()
	room.name = "KitchenRoomStatic"
	room.collision_layer = 1
	root.add_child(room)

	var floor_mat := GlbLoader.load_pbr_material("floor-terracotta", Color("#D8B89E"), Vector2(8.0, 7.0), 0.88)
	var wall_mat := GlbLoader.load_pbr_material("wall-plaster", Color("#EEDCC8"), Vector2(3.0, 2.0), 0.92)
	var backsplash_mat := GlbLoader.load_pbr_material("backsplash-stone", Color("#DDD0BF"), Vector2(4.5, 1.0), 0.72)

	# Floor slab (Top at Y = 0.0)
	_add_static_box(room, "Floor", Vector3(0.0, -0.05, 0.25), Vector3(5.8, 0.1, 5.0), floor_mat)

	# Woven Yemeni Geometric Runner Rug visual in front of Prep Island
	var rug_mat := StandardMaterial3D.new()
	rug_mat.albedo_color = Color("#7A2E22")
	rug_mat.roughness = 0.94
	_add_visual_box(room, "YemeniRug", Vector3(0.40, 0.005, 1.32), Vector3(1.95, 0.008, 0.86), rug_mat)
	var rug_border_mat := StandardMaterial3D.new()
	rug_border_mat.albedo_color = Color("#C8923A")
	rug_border_mat.roughness = 0.90
	_add_visual_box(room, "YemeniRugInlay", Vector3(0.40, 0.009, 1.32), Vector3(1.65, 0.003, 0.56), rug_border_mat)

	# Back wall (Z = -2.10), Left wall (X = -2.70), Right wall (X = +2.70) on dedicated wall body (layer 64)
	# so surface drag raycasts (layer 1) never hit walls behind counters/pots!
	var walls := StaticBody3D.new()
	walls.name = "KitchenWallsStatic"
	walls.collision_layer = 64
	root.add_child(walls)
	_add_static_box(walls, "BackWall", Vector3(0.0, 1.6, -2.15), Vector3(5.6, 3.2, 0.10), wall_mat)
	_add_static_box(walls, "LeftWall", Vector3(-2.75, 1.6, 0.25), Vector3(0.10, 3.2, 4.8), wall_mat)
	_add_static_box(walls, "RightWall", Vector3(2.75, 1.6, 0.25), Vector3(0.10, 3.2, 4.8), wall_mat)

	# Stone Backsplash above Back Counter
	_add_visual_box(room, "Backsplash", Vector3(0.0, 1.24, -2.09), Vector3(4.58, 0.68, 0.02), backsplash_mat)

	# Sana'ani Qamariya Arch Window decoration on Left Wall
	var qam_frame_mat := StandardMaterial3D.new()
	qam_frame_mat.albedo_color = Color("#F5EDE0")
	qam_frame_mat.roughness = 0.78
	_add_visual_box(room, "QamariyaArch", Vector3(-2.68, 1.85, -0.45), Vector3(0.04, 0.95, 1.05), qam_frame_mat)
	var qam_glass_mat := StandardMaterial3D.new()
	qam_glass_mat.albedo_color = Color("#F4B844")
	qam_glass_mat.emission_enabled = true
	qam_glass_mat.emission = Color("#FFCA66")
	qam_glass_mat.emission_energy_multiplier = 0.75
	_add_visual_box(room, "QamariyaStainedGlass", Vector3(-2.66, 1.88, -0.45), Vector3(0.02, 0.72, 0.82), qam_glass_mat)

	# Decorative Brass Lanterns hanging from ceiling
	var lantern := GlbLoader.load_normalized_model("res://assets/models/brass-lantern.glb", 0.34)
	lantern.position = Vector3(-1.35, 2.15, -1.35)
	room.add_child(lantern)

	var lantern2 := GlbLoader.load_normalized_model("res://assets/models/brass-lantern.glb", 0.32)
	lantern2.position = Vector3(1.55, 2.15, -1.35)
	room.add_child(lantern2)


static func _build_counters_and_island(root: Node3D) -> void:
	var surfaces := StaticBody3D.new()
	surfaces.name = "KitchenCounters"
	surfaces.collision_layer = 1
	root.add_child(surfaces)

	var walnut_mat := GlbLoader.load_pbr_material("cabinet-walnut", Color("#6B472E"), Vector2(2.0, 1.0), 0.68)
	# Smooth honed stone countertop (no blocky checker-tile squares)
	var basalt_mat := StandardMaterial3D.new()
	basalt_mat.albedo_color = Color("#453E38")
	basalt_mat.roughness = 0.42
	basalt_mat.metallic = 0.08

	# Back Countertop Unit: slab centered at Z = -1.72, Top strictly at Y = 0.90m (slab center Y = 0.88, height 0.04)
	_add_static_box(surfaces, "BackCabinetBase", Vector3(0.0, 0.43, -1.74), Vector3(4.50, 0.86, 0.70), walnut_mat)
	_add_static_box(surfaces, "BackCounterSlab", Vector3(0.0, 0.88, -1.72), Vector3(4.58, 0.04, 0.75), basalt_mat)

	# Walnut Spice & Tea Shelves on Back Wall (Y = 1.54 & Y = 2.02)
	_add_static_box(surfaces, "LowerWallShelf", Vector3(0.98, 1.54, -1.94), Vector3(1.42, 0.035, 0.24), walnut_mat)
	_add_static_box(surfaces, "UpperWallShelf", Vector3(0.98, 2.02, -1.94), Vector3(1.42, 0.035, 0.24), walnut_mat)
	_attach_shelf_badge(surfaces, "بهارات الزربيان", Vector3(0.54, 1.54, -1.815))
	_attach_shelf_badge(surfaces, "زعفران منقوع", Vector3(0.76, 1.54, -1.815))
	_attach_shelf_badge(surfaces, "كركم وهيل", Vector3(0.98, 1.54, -1.815))

	var tea_set := GlbLoader.load_normalized_model("res://assets/models/adani-tea-set.glb", 0.44, 0.1)
	tea_set.position = Vector3(1.18, 2.038, -1.94)
	surfaces.add_child(tea_set)

	var med_pot := GlbLoader.load_normalized_model("res://assets/models/brass-pot-medium.glb", 0.26)
	med_pot.position = Vector3(1.98, 0.90, -1.90)
	surfaces.add_child(med_pot)

	# Prep Island Unit at [0.42, 0, 0.44]: Top strictly at Y = 0.90m (slab 1.64 x 0.04 x 0.82)
	_add_static_box(surfaces, "PrepIslandBase", Vector3(0.42, 0.43, 0.44), Vector3(1.54, 0.86, 0.74), walnut_mat)
	_add_static_box(surfaces, "PrepIslandSlab", Vector3(0.42, 0.88, 0.44), Vector3(1.64, 0.04, 0.82), basalt_mat)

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
	basin.position = Vector3(1.34, 0.90, -1.58)
	basin.collision_layer = 1
	root.add_child(basin)

	var copper_mat := StandardMaterial3D.new()
	copper_mat.albedo_color = Color("#B86B43")
	copper_mat.metallic = 0.80
	copper_mat.roughness = 0.30

	var inner_copper := StandardMaterial3D.new()
	inner_copper.albedo_color = Color("#5A331F")
	inner_copper.metallic = 0.70
	inner_copper.roughness = 0.42

	# Hollow copper rim + recessed bottom so water disc is unmistakably visible
	var rim_mesh := MeshInstance3D.new()
	var rim_torus := TorusMesh.new()
	rim_torus.inner_radius = 0.138
	rim_torus.outer_radius = 0.165
	rim_mesh.mesh = rim_torus
	rim_mesh.material_override = copper_mat
	rim_mesh.position.y = 0.098
	basin.add_child(rim_mesh)

	var outer_wall := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.158
	cyl.bottom_radius = 0.12
	cyl.height = 0.088
	outer_wall.mesh = cyl
	outer_wall.material_override = copper_mat
	outer_wall.position.y = 0.044
	basin.add_child(outer_wall)

	var inner_bottom := MeshInstance3D.new()
	var ib := CylinderMesh.new()
	ib.top_radius = 0.145
	ib.bottom_radius = 0.145
	ib.height = 0.008
	inner_bottom.mesh = ib
	inner_bottom.material_override = inner_copper
	inner_bottom.position.y = 0.090
	basin.add_child(inner_bottom)

	var water_mesh := MeshInstance3D.new()
	var wcyl := CylinderMesh.new()
	wcyl.top_radius = 0.140
	wcyl.bottom_radius = 0.138
	wcyl.height = 0.010
	water_mesh.mesh = wcyl
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(0.38, 0.78, 0.90, 0.84)
	wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wmat.roughness = 0.08
	water_mesh.material_override = wmat
	water_mesh.position.y = 0.098
	basin.add_child(water_mesh)

	var bcol := CollisionShape3D.new()
	var bshape := CylinderShape3D.new()
	bshape.radius = 0.16
	bshape.height = 0.105
	bcol.shape = bshape
	bcol.position.y = 0.0525
	basin.add_child(bcol)

	var wash_zone := DropZone.new()
	wash_zone.zone_id = "washing-basin"
	wash_zone.zone_type = "washing_basin"
	wash_zone.indicator_radius = 0.17
	wash_zone.snap_offset = Vector3(0.0, 0.10, 0.0)
	wash_zone.position = Vector3(1.34, 0.98, -1.58)
	var wz_col := CollisionShape3D.new()
	var wz_shape := CylinderShape3D.new()
	wz_shape.radius = 0.18
	wz_shape.height = 0.18
	wz_col.shape = wz_shape
	wash_zone.add_child(wz_col)
	root.add_child(wash_zone)


static func _build_cookware(root: Node3D) -> void:
	var vessels := [
		{
			"id": "brass-pot-large",
			"name_ar": "القدر النحاسي الكبير",
			"glb": "res://assets/models/brass-pot-large.glb",
			"size": 0.28,
			"pos": Vector3(-1.08, 0.955, -1.54),
			"inner_r": 0.11,
			"max_h": 0.11,
			"zone_type": "cookware",
			"rot_y": 0.0,
		},
		{
			"id": "brass-pan",
			"name_ar": "المقلاة النحاسية",
			"glb": "res://assets/models/brass-pan.glb",
			"size": 0.38,
			"pos": Vector3(-0.64, 0.955, -1.54),
			"inner_r": 0.10,
			"max_h": 0.032,
			"zone_type": "cookware",
			"rot_y": -PI * 0.72,
		},
		{
			"id": "enamel-pot",
			"name_ar": "قدر المرق المطلي",
			"glb": "res://assets/models/enamel-pot.glb",
			"size": 0.24,
			"pos": Vector3(-1.08, 0.955, -1.83),
			"inner_r": 0.085,
			"max_h": 0.09,
			"zone_type": "cookware",
			"rot_y": PI * 0.15,
		},
		{
			"id": "clay-haradah",
			"name_ar": "الحرضة الفخارية اليمنية",
			"glb": "res://assets/models/clay-haradah.glb",
			"size": 0.28,
			"pos": Vector3(0.30, 0.90, -1.62),
			"inner_r": 0.095,
			"max_h": 0.08,
			"zone_type": "cookware",
			"rot_y": 0.0,
		},
		{
			"id": "mixing-bowl",
			"name_ar": "وعاء الخلط الخشبي",
			"glb": "res://assets/models/mixing-bowl.glb",
			"size": 0.26,
			"pos": Vector3(0.84, 0.90, 0.18),
			"inner_r": 0.09,
			"max_h": 0.06,
			"zone_type": "cookware",
			"rot_y": 0.0,
		},
		{
			"id": "serving-dish",
			"name_ar": "طبق التقديم المحفور",
			"glb": "res://assets/models/serving-dish.glb",
			"size": 0.34,
			"pos": Vector3(2.02, 0.90, -1.56),
			"inner_r": 0.12,
			"max_h": 0.035,
			"zone_type": "serving_dish",
			"rot_y": 0.0,
		},
	]

	for v: Dictionary in vessels:
		var item := InteractableItem.new()
		item.name = String(v["id"])
		item.item_id = String(v["id"])
		item.display_name_ar = String(v["name_ar"])
		item.kind = "cookware"
		item.position = v["pos"]
		item.carry_height_offset = 0.24
		item.mass = 2.4
		item.freeze = true # Pots begin neatly seated on stove grates/counter until grabbed
		item.add_to_group("interactable_items")

		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = float(v["inner_r"]) * 1.32
		cyl.height = 0.20 if item.item_id in ["brass-pot-large", "enamel-pot", "clay-haradah"] else 0.12
		cs.shape = cyl
		cs.position.y = cyl.height * 0.5
		item.add_child(cs)

		var model := GlbLoader.load_normalized_model(String(v["glb"]), float(v["size"]), float(v["rot_y"]))
		var extracted_lid := _extract_named_lid(model)
		if extracted_lid == null and item.item_id == "brass-pot-large":
			var split_res := GlbLoader.split_model_lid_by_height(model, 0.705)
			model = split_res["body"]
			extracted_lid = split_res["lid"]
		elif extracted_lid == null and item.item_id == "clay-haradah":
			var split_res2 := GlbLoader.split_model_lid_by_height(model, 0.83)
			model = split_res2["body"]
			extracted_lid = split_res2["lid"]

		# Dark interior pot bottom so open pots look genuinely recessed
		if item.item_id in ["brass-pot-large", "enamel-pot", "clay-haradah"]:
			var interior := MeshInstance3D.new()
			var icyl := CylinderMesh.new()
			icyl.top_radius = float(v["inner_r"]) * 0.94
			icyl.bottom_radius = float(v["inner_r"]) * 0.90
			icyl.height = 0.008
			interior.mesh = icyl
			var imat := StandardMaterial3D.new()
			imat.albedo_color = Color("#251A12")
			imat.metallic = 0.45
			imat.roughness = 0.65
			interior.material_override = imat
			interior.position.y = 0.025
			model.add_child(interior)

		item.setup_visuals(model, null, float(v["inner_r"]) * 1.45)

		var vv := VesselVisuals.new()
		vv.vessel_id = item.item_id
		vv.inner_radius = float(v["inner_r"])
		vv.base_y = 0.035
		vv.max_fill_height = float(v["max_h"])
		item.add_child(vv)

		if extracted_lid != null:
			if item.item_id == "brass-pot-large":
				# Make the primary Brass Pot's lid a REAL physical draggable 3D InteractableItem!
				var lid_item := InteractableItem.new()
				lid_item.name = "brass-pot-lid"
				lid_item.item_id = "brass-pot-lid"
				lid_item.display_name_ar = "غطاء القدر النحاسي"
				lid_item.kind = "lid"
				lid_item.parent_vessel_id = "brass-pot-large"
				lid_item.position = Vector3(-1.42, 0.90, -1.54)
				lid_item.carry_height_offset = 0.24
				lid_item.mass = 0.65
				lid_item.add_to_group("interactable_items")

				var lcs := CollisionShape3D.new()
				var lcyl := CylinderShape3D.new()
				lcyl.radius = 0.14
				lcyl.height = 0.10
				lcs.shape = lcyl
				lcs.position.y = 0.04
				lid_item.add_child(lcs)

				# Shift extracted lid geometry down so its bottom sits cleanly on counter at Y=0
				var lid_wrap := Node3D.new()
				lid_wrap.add_child(extracted_lid)
				extracted_lid.position.y = -0.15
				lid_item.setup_visuals(lid_wrap, null, 0.15)
				root.add_child(lid_item)
				lid_item.end_grab(false)
			else:
				vv.attach_lid_visual(extracted_lid)
		elif item.item_id in ["enamel-pot", "clay-haradah"]:
			var lid_disc := _make_procedural_lid(float(v["inner_r"]) * 1.05, float(v["max_h"]) + 0.045, item.item_id == "clay-haradah")
			vv.attach_lid_visual(lid_disc)

		# Container DropZone riding with the vessel
		var dz := DropZone.new()
		dz.zone_id = "zone-%s" % item.item_id
		dz.zone_type = String(v["zone_type"])
		dz.target_vessel_id = item.item_id
		dz.indicator_radius = float(v["inner_r"]) * 1.35
		dz.snap_offset = Vector3(0.0, float(v["max_h"]) + 0.06, 0.0)
		dz.position.y = 0.06
		var dz_col := CollisionShape3D.new()
		var dz_shape := CylinderShape3D.new()
		dz_shape.radius = float(v["inner_r"]) * 1.5
		dz_shape.height = 0.22
		dz_col.shape = dz_shape
		dz.add_child(dz_col)
		item.add_child(dz)

		root.add_child(item)
		item.end_grab(false)


static func _extract_named_lid(node: Node) -> Node3D:
	for child in node.get_children():
		if "lid" in child.name.to_lower() and child is Node3D:
			_clear_owner_recursive(child)
			node.remove_child(child)
			return child as Node3D
		var nested := _extract_named_lid(child)
		if nested != null:
			return nested
	return null


static func _clear_owner_recursive(n: Node) -> void:
	n.owner = null
	for c in n.get_children():
		_clear_owner_recursive(c)


static func _make_procedural_lid(radius: float, y_pos: float, is_clay: bool) -> Node3D:
	var lid := Node3D.new()
	lid.name = "ProceduralLid"
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#7A4F33") if is_clay else Color("#C8923A")
	mat.metallic = 0.05 if is_clay else 0.85
	mat.roughness = 0.82 if is_clay else 0.28

	var cap := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius * 0.86
	cm.bottom_radius = radius
	cm.height = 0.018
	cap.mesh = cm
	cap.material_override = mat
	cap.position.y = y_pos
	lid.add_child(cap)

	var knob := MeshInstance3D.new()
	var km := SphereMesh.new()
	km.radius = 0.016
	km.height = 0.032
	knob.mesh = km
	knob.material_override = mat
	knob.position.y = y_pos + 0.022
	lid.add_child(knob)
	return lid


static func _build_utensils(root: Node3D) -> void:
	# 1. Chef Knife beside cutting board ([0.52, 0.90, 0.46]) — clear of board edge
	var knife := InteractableItem.new()
	knife.name = "chef-knife"
	knife.item_id = "chef-knife"
	knife.display_name_ar = "سكين المطبخ الاحترافي"
	knife.kind = "utensil"
	knife.utensil_type = "knife"
	knife.position = Vector3(0.52, 0.90, 0.46)
	knife.carry_height_offset = 0.14
	knife.mass = 0.35
	knife.add_to_group("interactable_items")

	var k_col := CollisionShape3D.new()
	var k_box := BoxShape3D.new()
	k_box.size = Vector3(0.28, 0.05, 0.06)
	k_col.shape = k_box
	k_col.position.y = 0.025
	knife.add_child(k_col)

	var k_vis := Node3D.new()
	var blade := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.19, 0.004, 0.042)
	blade.mesh = bm
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("#D7DCE0")
	steel.metallic = 0.92
	steel.roughness = 0.18
	blade.material_override = steel
	blade.position = Vector3(-0.04, 0.022, 0.0)
	k_vis.add_child(blade)

	var handle := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(0.11, 0.020, 0.026)
	handle.mesh = hm
	var walnut := StandardMaterial3D.new()
	walnut.albedo_color = Color("#4D3322")
	walnut.roughness = 0.65
	handle.material_override = walnut
	handle.position = Vector3(0.09, 0.022, 0.0)
	k_vis.add_child(handle)

	# Brass bolster & handle rivets for close-up detail
	var rivet_mat := StandardMaterial3D.new()
	rivet_mat.albedo_color = Color("#D6A044")
	rivet_mat.metallic = 0.88
	rivet_mat.roughness = 0.22
	for rx: float in [0.062, 0.092, 0.122]:
		var riv := MeshInstance3D.new()
		var rcyl := CylinderMesh.new()
		rcyl.top_radius = 0.0032
		rcyl.bottom_radius = 0.0032
		rcyl.height = 0.023
		riv.mesh = rcyl
		riv.material_override = rivet_mat
		riv.position = Vector3(rx, 0.022, 0.0)
		k_vis.add_child(riv)

	knife.setup_visuals(k_vis, null, 0.14)
	root.add_child(knife)
	knife.end_grab(true)

	# 2. Wooden Spoon on Prep Island ([0.56, 0.90, 0.20])
	var spoon := InteractableItem.new()
	spoon.name = "wooden-spoon"
	spoon.item_id = "wooden-spoon"
	spoon.display_name_ar = "ملعقة التحريك الخشبية"
	spoon.kind = "utensil"
	spoon.utensil_type = "spoon"
	spoon.position = Vector3(0.56, 0.92, 0.20)
	spoon.carry_height_offset = 0.22
	spoon.mass = 0.22
	spoon.add_to_group("interactable_items")
	var s_col := CollisionShape3D.new()
	var s_box := BoxShape3D.new()
	s_box.size = Vector3(0.28, 0.045, 0.08)
	s_col.shape = s_box
	s_col.position.y = 0.02
	spoon.add_child(s_col)
	var spoon_model := GlbLoader.load_normalized_model("res://assets/models/wooden-spoon.glb", 0.29, PI * 0.32)
	spoon.setup_visuals(spoon_model, null, 0.13)
	root.add_child(spoon)
	spoon.end_grab(true)

	# 3. Brass Ladle beside Stove ([-0.32, 0.90, -1.54])
	var ladle := InteractableItem.new()
	ladle.name = "brass-ladle"
	ladle.item_id = "brass-ladle"
	ladle.display_name_ar = "مغرفة المرق النحاسية"
	ladle.kind = "utensil"
	ladle.utensil_type = "ladle"
	ladle.position = Vector3(-0.32, 0.92, -1.54)
	ladle.carry_height_offset = 0.22
	ladle.mass = 0.30
	ladle.add_to_group("interactable_items")
	var l_col := CollisionShape3D.new()
	var l_box := BoxShape3D.new()
	l_box.size = Vector3(0.09, 0.05, 0.24)
	l_col.shape = l_box
	l_col.position.y = 0.025
	ladle.add_child(l_col)
	var l_vis := _make_brass_ladle_mesh()
	ladle.setup_visuals(l_vis, null, 0.11)
	root.add_child(ladle)
	ladle.end_grab(true)

	# 4. Water Jug at Serving/Prep Counter ([1.66, 0.90, -1.62])
	var jug := InteractableItem.new()
	jug.name = "water-jug"
	jug.item_id = "water-jug"
	jug.display_name_ar = "إبريق الماء المعدني"
	jug.kind = "utensil"
	jug.utensil_type = "water-jug"
	jug.pour_liquid_id = "water"
	jug.liquid_remaining_ml = 1800.0
	jug.position = Vector3(1.66, 0.91, -1.62)
	jug.carry_height_offset = 0.26
	jug.mass = 1.4
	jug.add_to_group("interactable_items")
	var j_col := CollisionShape3D.new()
	var j_cyl := CylinderShape3D.new()
	j_cyl.radius = 0.095
	j_cyl.height = 0.26
	j_col.shape = j_cyl
	j_col.position.y = 0.13
	jug.add_child(j_col)
	var jug_model := GlbLoader.load_normalized_model("res://assets/models/water-jug.glb", 0.28, -PI * 0.25, 0.27)
	jug.setup_visuals(jug_model, null, 0.13)
	root.add_child(jug)
	jug.end_grab(true)


static func _make_brass_ladle_mesh() -> Node3D:
	var n := Node3D.new()
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color("#C8923A")
	brass.metallic = 0.86
	brass.roughness = 0.26

	var handle := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.005
	cyl.bottom_radius = 0.006
	cyl.height = 0.23
	handle.mesh = cyl
	handle.material_override = brass
	handle.rotation.x = 1.48
	handle.position = Vector3(0.0, 0.02, 0.04)
	n.add_child(handle)

	var cup := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.036
	sph.height = 0.038
	cup.mesh = sph
	cup.material_override = brass
	cup.position = Vector3(0.0, 0.02, -0.075)
	n.add_child(cup)
	return n


static func _build_prep_ingredients(root: Node3D) -> void:
	# 1. Basmati Rice Prep Bowl ([0.24, 0.90, 0.16])
	_spawn_ingredient(root, "prep-basmati-rice", "basmati-rice", "أرز بسمتي", Vector3(0.24, 0.90, 0.16), 0.095, _make_rice_bowl_mesh())

	# 2. Yellow Onion GLB ([-0.24, 0.90, 0.34]) — Unobstructed line-of-sight from overview & prep cameras
	var onion_raw := GlbLoader.load_normalized_model("res://assets/models/ingredient-onion.glb", 0.095)
	var onion_sliced := _make_sliced_rings_mesh(Color("#F0DB9E"), Color("#D7A94E"))
	_spawn_ingredient(root, "prep-yellow-onion", "yellow-onion", "بصل أصفر", Vector3(-0.24, 0.90, 0.34), 0.065, onion_raw, onion_sliced)

	# 3. Lemon GLB ([-0.24, 0.90, 0.62])
	var lemon_raw := GlbLoader.load_normalized_model("res://assets/models/ingredient-lemon.glb", 0.078, 0.6)
	_spawn_ingredient(root, "prep-lemon", "lemon", "ليمون طازج", Vector3(-0.24, 0.90, 0.62), 0.055, lemon_raw)

	# 4. Fresh Ginger GLB ([-0.35, 0.90, 0.48])
	var ginger_raw := GlbLoader.load_normalized_model("res://assets/models/ingredient-ginger.glb", 0.10, 0.9)
	_spawn_ingredient(root, "prep-fresh-ginger", "fresh-ginger", "زنجبيل طازج", Vector3(-0.35, 0.90, 0.48), 0.06, ginger_raw)

	# 5. Fresh Tomato ([-0.02, 0.90, 0.69])
	_spawn_ingredient(root, "prep-tomato", "tomato", "طماطم طازجة", Vector3(-0.02, 0.90, 0.69), 0.055, _make_produce_sphere_mesh(Color("#C9442E"), 0.036, 0.88), _make_diced_cubes_mesh(Color("#C9442E")))

	# 6. Garlic ([-0.18, 0.90, 0.76])
	_spawn_ingredient(root, "prep-garlic", "garlic", "ثوم طازج", Vector3(-0.18, 0.90, 0.76), 0.05, _make_produce_sphere_mesh(Color("#EFE7D6"), 0.028, 0.95), _make_diced_cubes_mesh(Color("#EFE7D6")))

	# 7. Potato ([0.62, 0.90, 0.67])
	_spawn_ingredient(root, "prep-potato", "potato", "بطاطس مقشرة", Vector3(0.62, 0.90, 0.67), 0.07, _make_produce_sphere_mesh(Color("#C9A56B"), 0.044, 0.78), _make_diced_cubes_mesh(Color("#D8B97F")))

	# 8. Lamb Chunks Tray ([0.86, 0.90, 0.48]) — cleanly visible above bottom HUD bar
	_spawn_ingredient(root, "prep-lamb-chunks", "lamb-chunks", "قطع لحم الضأن", Vector3(0.86, 0.90, 0.48), 0.095, _make_meat_tray_mesh(), _make_diced_cubes_mesh(Color("#962E2A")))

	# 9. Cooking Oil Bottle beside stove ([-0.42, 0.91, -1.82]) -> pours cooking-oil!
	var oil_bottle := InteractableItem.new()
	oil_bottle.name = "prep-cooking-oil"
	oil_bottle.item_id = "prep-cooking-oil"
	oil_bottle.display_name_ar = "زيت وسمن الطبخ"
	oil_bottle.kind = "utensil"
	oil_bottle.utensil_type = "water-jug"
	oil_bottle.pour_liquid_id = "cooking-oil"
	oil_bottle.liquid_remaining_ml = 600.0
	oil_bottle.position = Vector3(-0.42, 0.91, -1.82)
	oil_bottle.carry_height_offset = 0.24
	oil_bottle.mass = 0.7
	oil_bottle.add_to_group("interactable_items")
	var oc := CollisionShape3D.new()
	var oshape := CylinderShape3D.new()
	oshape.radius = 0.045
	oshape.height = 0.19
	oc.shape = oshape
	oc.position.y = 0.095
	oil_bottle.add_child(oc)
	oil_bottle.setup_visuals(_make_oil_bottle_mesh("زيت وسمن"), null, 0.08)
	root.add_child(oil_bottle)
	oil_bottle.end_grab(true)


static func _build_spice_jars(root: Node3D) -> void:
	# Authentic labeled Sana'ani spice jars on LowerWallShelf
	_spawn_ingredient(root, "spice-zurbian", "zurbian-spices", "بهارات الزربيان العدني", Vector3(0.54, 1.565, -1.91), 0.058, _make_spice_jar_mesh(Color("#8C4B24"), "بهارات الزربيان"), null, "spice")
	_spawn_ingredient(root, "spice-saffron", "saffron", "زعفران منقوع", Vector3(0.76, 1.565, -1.91), 0.058, _make_spice_jar_mesh(Color("#D96E18"), "زعفران منقوع"), null, "spice")
	_spawn_ingredient(root, "spice-turmeric", "turmeric-cardamom", "كركم وهيل", Vector3(0.98, 1.565, -1.91), 0.058, _make_spice_jar_mesh(Color("#C98F1C"), "كركم وهيل"), null, "spice")


static func _spawn_ingredient(root: Node3D, id: String, ing_id: String, name_ar: String, pos: Vector3, radius: float, raw_vis: Node3D, sliced_vis: Node3D = null, kind_str: String = "ingredient") -> void:
	var item := InteractableItem.new()
	item.name = id
	item.item_id = id
	item.ingredient_id = ing_id
	item.display_name_ar = name_ar
	item.kind = kind_str
	item.position = pos
	item.carry_height_offset = 0.16
	item.mass = 0.35
	item.add_to_group("interactable_items")

	var cs := CollisionShape3D.new()
	var sph := CylinderShape3D.new()
	sph.radius = maxf(0.095, radius)
	sph.height = maxf(0.11, radius * 1.2)
	cs.shape = sph
	cs.position.y = sph.height * 0.5
	item.add_child(cs)

	item.setup_visuals(raw_vis, sliced_vis, radius * 1.25)
	root.add_child(item)
	item.end_grab(false)


static func _make_rice_bowl_mesh() -> Node3D:
	var n := Node3D.new()
	var bowl := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.092
	cyl.bottom_radius = 0.068
	cyl.height = 0.056
	bowl.mesh = cyl
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color("#8A5434")
	bmat.roughness = 0.62
	bowl.material_override = bmat
	bowl.position.y = 0.028
	n.add_child(bowl)

	var mound := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.078
	sph.height = 0.068
	mound.mesh = sph
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color("#F3EDE0")
	rmat.roughness = 0.80
	mound.material_override = rmat
	mound.position.y = 0.048
	n.add_child(mound)

	# Macro-detail Basmati grains across rice mound surface
	var grain_mat := StandardMaterial3D.new()
	grain_mat.albedo_color = Color("#FFFBF0")
	grain_mat.roughness = 0.65
	for gi in range(22):
		var g := MeshInstance3D.new()
		var gm := BoxMesh.new()
		gm.size = Vector3(0.0042, 0.0030, 0.0125)
		g.mesh = gm
		g.material_override = grain_mat
		var ga: float = float(gi) * 2.39996
		var gr: float = 0.058 * sqrt((float(gi) + 0.5) / 22.0)
		g.position = Vector3(cos(ga) * gr, 0.079 - gr * gr * 3.8, sin(ga) * gr)
		g.rotation = Vector3(0.18 * sin(ga), ga * 1.4, 0.14 * cos(ga))
		n.add_child(g)
	return n


static func _make_produce_sphere_mesh(col: Color, radius: float, squash_y: float) -> Node3D:
	var n := Node3D.new()
	var m := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = radius
	sph.height = radius * 2.0 * squash_y
	m.mesh = sph
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.45
	m.material_override = mat
	m.position.y = sph.height * 0.5
	n.add_child(m)
	return n


static func _make_meat_tray_mesh() -> Node3D:
	var n := Node3D.new()
	var tray := MeshInstance3D.new()
	var tcyl := CylinderMesh.new()
	tcyl.top_radius = 0.095
	tcyl.bottom_radius = 0.088
	tcyl.height = 0.016
	tray.mesh = tcyl
	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = Color("#DFD3C2")
	tmat.roughness = 0.42
	tray.material_override = tmat
	tray.position.y = 0.008
	tray.set_meta("non_sliceable", true)
	n.add_child(tray)

	var meat_mat := StandardMaterial3D.new()
	meat_mat.albedo_color = Color("#9A2D28")
	meat_mat.roughness = 0.46
	for off in [Vector3(-0.026, 0.028, -0.015), Vector3(0.028, 0.028, 0.018), Vector3(0.0, 0.032, -0.022)]:
		var chunk := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.018
		cap.height = 0.044
		chunk.mesh = cap
		chunk.material_override = meat_mat
		chunk.position = off
		chunk.rotation = Vector3(1.1, off.x * 14.0, 0.4)
		n.add_child(chunk)
	return n


static func _make_sliced_rings_mesh(inner_col: Color, outer_col: Color) -> Node3D:
	var n := Node3D.new()
	var im := StandardMaterial3D.new()
	im.albedo_color = inner_col
	im.roughness = 0.6
	var om := StandardMaterial3D.new()
	om.albedo_color = outer_col
	om.roughness = 0.65
	for i in range(4):
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.014
		tm.outer_radius = 0.025
		ring.mesh = tm
		ring.material_override = im if (i % 2 == 0) else om
		ring.position = Vector3((float(i) - 1.5) * 0.024, 0.01, fmod(float(i) * 0.013, 0.02))
		n.add_child(ring)
	return n


static func _make_diced_cubes_mesh(col: Color) -> Node3D:
	var n := Node3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.52
	for i in range(6):
		var c := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = 0.013
		sph.height = 0.020
		c.mesh = sph
		c.material_override = mat
		var a: float = float(i) * 1.05
		c.position = Vector3(cos(a) * 0.028, 0.01, sin(a) * 0.028)
		c.rotation.y = a
		n.add_child(c)
	return n


static func _make_oil_bottle_mesh(label_ar: String = "") -> Node3D:
	var n := Node3D.new()
	var m := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.024
	cyl.bottom_radius = 0.042
	cyl.height = 0.18
	m.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#D99E2B")
	mat.roughness = 0.18
	mat.metallic = 0.10
	m.material_override = mat
	m.position.y = 0.09
	n.add_child(m)
	if not label_ar.is_empty():
		_attach_jar_label(n, label_ar, Vector3(0.0, 0.085, 0.036))
	return n


static func _make_spice_jar_mesh(col: Color, label_ar: String = "") -> Node3D:
	var n := Node3D.new()
	var body := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.042
	cyl.bottom_radius = 0.042
	cyl.height = 0.112
	body.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.44
	body.material_override = mat
	body.position.y = 0.056
	n.add_child(body)

	# Spun brass rim collar & screw lid
	var collar := MeshInstance3D.new()
	var rcyl := CylinderMesh.new()
	rcyl.top_radius = 0.044
	rcyl.bottom_radius = 0.044
	rcyl.height = 0.010
	collar.mesh = rcyl
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color("#C8923A")
	cmat.metallic = 0.85
	cmat.roughness = 0.26
	collar.material_override = cmat
	collar.position.y = 0.111
	n.add_child(collar)

	var cap := MeshInstance3D.new()
	var ccyl := CylinderMesh.new()
	ccyl.top_radius = 0.038
	ccyl.bottom_radius = 0.041
	ccyl.height = 0.022
	cap.mesh = ccyl
	cap.material_override = cmat
	cap.position.y = 0.125
	n.add_child(cap)

	if not label_ar.is_empty():
		_attach_jar_label(n, label_ar, Vector3(0.0, 0.056, 0.043))
	return n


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


static func _attach_jar_label(parent: Node3D, text_ar: String, pos: Vector3) -> void:
	var plaque := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.078, 0.030, 0.004)
	plaque.mesh = bm
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color("#F5E7CC")
	pmat.roughness = 0.72
	plaque.material_override = pmat
	plaque.position = pos
	parent.add_child(plaque)

	var frame := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(0.083, 0.035, 0.0025)
	frame.mesh = fm
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color("#9B6B28")
	fmat.metallic = 0.55
	fmat.roughness = 0.35
	frame.material_override = fmat
	frame.position = pos - Vector3(0.0, 0.0, 0.001)
	parent.add_child(frame)

	var lbl := Label3D.new()
	lbl.text = text_ar
	lbl.font = _get_arabic_label_font()
	lbl.font_size = 44
	lbl.pixel_size = 0.00032
	lbl.modulate = Color("#2B190B")
	lbl.outline_size = 0
	lbl.text_direction = TextServer.DIRECTION_RTL
	lbl.position = pos + Vector3(0.0, 0.0, 0.0032)
	parent.add_child(lbl)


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
