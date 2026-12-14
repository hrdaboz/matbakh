class_name KitchenBuilder
extends RefCounted
## Builds all interactive 3D cookware, utensils, ingredients, and spice jars on top
## of KitchenEnvironment, keeping every item physically grounded and touch-friendly.


const KitchenEnv := preload("res://scripts/core/kitchen_environment.gd")
const ProduceMeshes := preload("res://scripts/cooking/watertight_produce.gd")


static func build_all(root: Node3D) -> void:
	KitchenEnv.build(root)
	_build_cookware(root)
	_build_utensils(root)
	_build_prep_ingredients(root)
	_build_spice_jars(root)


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
			"id": "brass-pot-medium",
			"name_ar": "إبريق الغلي النحاسي",
			"glb": "res://assets/models/brass-pot-medium.glb",
			"size": 0.25,
			"pos": Vector3(1.98, 0.90, -1.88),
			"inner_r": 0.085,
			"max_h": 0.075,
			"zone_type": "cookware",
			"rot_y": 0.0,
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
		item.freeze = true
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

		if item.item_id in ["brass-pot-large", "enamel-pot", "clay-haradah", "brass-pot-medium"]:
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
	# 1. Sculpted Chef Knife beside cutting board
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
	k_box.size = Vector3(0.28, 0.036, 0.055)
	k_col.shape = k_box
	k_col.position.y = 0.018
	knife.add_child(k_col)

	var k_vis := _make_sculpted_knife_mesh()
	knife.setup_visuals(k_vis, null, 0.14)
	root.add_child(knife)
	knife.end_grab(true)

	# 2. Wooden Spoon on Prep Island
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

	# 3. Brass Ladle beside Stove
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

	# 4. Water Jug at Serving/Prep Counter
	var jug := InteractableItem.new()
	jug.name = "water-jug"
	jug.item_id = "water-jug"
	jug.display_name_ar = "إبريق الماء المعدني"
	jug.kind = "utensil"
	jug.utensil_type = "water-jug"
	jug.pour_liquid_id = "water"
	jug.liquid_remaining_ml = 1800.0
	jug.position = Vector3(1.74, 0.91, -1.62)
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


static func _make_sculpted_knife_mesh() -> Node3D:
	var k_vis := Node3D.new()
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("#DCE2E6")
	steel.metallic = 0.92
	steel.roughness = 0.16

	# Tapered chef knife blade via SurfaceTool
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var verts := [
		# Spine (top edge, slightly thick) & sharp tip
		Vector3(0.035, 0.025, -0.022), # heel spine
		Vector3(-0.145, 0.024, -0.010), # tip
		Vector3(0.035, 0.025, 0.020), # heel edge
		Vector3(-0.085, 0.024, 0.015), # belly curve
	]
	# Top & bottom faces for crisp blade thickness
	var t_off := Vector3(0.0, 0.0022, 0.0)
	var b_off := Vector3(0.0, -0.0015, 0.0)
	var p0: Vector3 = verts[0]; var p1: Vector3 = verts[1]; var p2: Vector3 = verts[2]; var p3: Vector3 = verts[3]
	# Top triangles
	for tri in [[p0 + t_off, p1 + t_off, p3 + t_off], [p0 + t_off, p3 + t_off, p2 + t_off]]:
		st.set_normal(Vector3.UP)
		for v: Vector3 in tri:
			st.add_vertex(v)
	# Bottom triangles
	for tri in [[p0 + b_off, p3 + b_off, p1 + b_off], [p0 + b_off, p2 + b_off, p3 + b_off]]:
		st.set_normal(Vector3.DOWN)
		for v: Vector3 in tri:
			st.add_vertex(v)
	# Spine edge
	st.set_normal(Vector3.FORWARD)
	for v: Vector3 in [p0 + t_off, p0 + b_off, p1 + t_off, p1 + t_off, p0 + b_off, p1 + b_off]:
		st.add_vertex(v)

	var blade := MeshInstance3D.new()
	blade.mesh = st.commit()
	blade.material_override = steel
	k_vis.add_child(blade)

	# Forged brass bolster
	var brass_mat := StandardMaterial3D.new()
	brass_mat.albedo_color = Color("#D6A044")
	brass_mat.metallic = 0.88
	brass_mat.roughness = 0.22
	var bolster := MeshInstance3D.new()
	var bcyl := CylinderMesh.new()
	bcyl.top_radius = 0.012
	bcyl.bottom_radius = 0.012
	bcyl.height = 0.022
	bolster.mesh = bcyl
	bolster.material_override = brass_mat
	bolster.position = Vector3(0.040, 0.022, 0.0)
	k_vis.add_child(bolster)

	# Ergonomic contoured walnut handle
	var handle := MeshInstance3D.new()
	var hcap := CapsuleMesh.new()
	hcap.radius = 0.0125
	hcap.height = 0.115
	handle.mesh = hcap
	var walnut := StandardMaterial3D.new()
	walnut.albedo_color = Color("#4D3322")
	walnut.roughness = 0.58
	handle.material_override = walnut
	handle.rotation.z = PI * 0.5
	handle.position = Vector3(0.095, 0.022, 0.0)
	k_vis.add_child(handle)

	for rx: float in [0.068, 0.095, 0.122]:
		var riv := MeshInstance3D.new()
		var rcyl := CylinderMesh.new()
		rcyl.top_radius = 0.0032
		rcyl.bottom_radius = 0.0032
		rcyl.height = 0.026
		riv.mesh = rcyl
		riv.material_override = brass_mat
		riv.position = Vector3(rx, 0.022, 0.0)
		k_vis.add_child(riv)
	return k_vis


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
	_spawn_ingredient(root, "prep-basmati-rice", "basmati-rice", "أرز بسمتي", Vector3(0.24, 0.90, 0.16), 0.095, _make_rice_bowl_mesh())

	# Watertight sculpted produce meshes for crisp CSG ConcaveMeshSlicer cuts
	var onion_raw := ProduceMeshes.make_onion_node()
	var onion_sliced := _make_sliced_rings_mesh(Color("#F0DB9E"), Color("#D7A94E"))
	_spawn_ingredient(root, "prep-yellow-onion", "yellow-onion", "بصل أصفر", Vector3(-0.24, 0.90, 0.34), 0.065, onion_raw, onion_sliced)

	var lemon_raw := ProduceMeshes.make_lemon_node()
	_spawn_ingredient(root, "prep-lemon", "lemon", "ليمون طازج", Vector3(-0.24, 0.90, 0.62), 0.055, lemon_raw)

	var ginger_raw := ProduceMeshes.make_ginger_node()
	_spawn_ingredient(root, "prep-fresh-ginger", "fresh-ginger", "زنجبيل طازج", Vector3(-0.35, 0.90, 0.48), 0.06, ginger_raw)

	# Authentic Yemeni Pomegranate GLB on Prep Island
	var pom_raw := GlbLoader.load_normalized_model("res://assets/models/ingredient-pomegranate.glb", 0.095, 0.4)
	_spawn_ingredient(root, "prep-pomegranate", "pomegranate", "رمان يمني طازج", Vector3(-0.22, 0.93, 0.20), 0.06, pom_raw)

	# Sculpted Watertight Tomato, Garlic Bulb, & Potato
	_spawn_ingredient(root, "prep-tomato", "tomato", "طماطم طازجة", Vector3(-0.02, 0.90, 0.69), 0.055, ProduceMeshes.make_tomato_node(), _make_diced_cubes_mesh(Color("#C9442E")))
	_spawn_ingredient(root, "prep-garlic", "garlic", "ثوم طازج", Vector3(-0.18, 0.90, 0.76), 0.05, ProduceMeshes.make_garlic_node(), _make_diced_cubes_mesh(Color("#EFE7D6")))
	_spawn_ingredient(root, "prep-potato", "potato", "بطاطس مقشرة", Vector3(0.62, 0.90, 0.67), 0.07, ProduceMeshes.make_potato_node(), _make_diced_cubes_mesh(Color("#D8B97F")))

	_spawn_ingredient(root, "prep-lamb-chunks", "lamb-chunks", "قطع لحم الضأن", Vector3(0.86, 0.90, 0.48), 0.095, _make_meat_tray_mesh(), _make_diced_cubes_mesh(Color("#962E2A")))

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
	_spawn_ingredient(root, "spice-zurbian", "zurbian-spices", "بهارات الزربيان العدني", Vector3(0.54, 1.565, -1.91), 0.058, _make_spice_jar_mesh(Color("#7C3F1E"), "بهارات الزربيان"), null, "spice")
	_spawn_ingredient(root, "spice-saffron", "saffron", "زعفران منقوع", Vector3(0.76, 1.565, -1.91), 0.058, _make_spice_jar_mesh(Color("#B85212"), "زعفران منقوع"), null, "spice")
	_spawn_ingredient(root, "spice-turmeric", "turmeric-cardamom", "كركم وهيل", Vector3(0.98, 1.565, -1.91), 0.058, _make_spice_jar_mesh(Color("#A87314"), "كركم وهيل"), null, "spice")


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
	sph.radius = clampf(radius * 0.75, 0.032, 0.085)
	sph.height = clampf(radius * 1.15, 0.048, 0.12)
	cs.shape = sph
	cs.position.y = sph.height * 0.5
	item.add_child(cs)

	item.setup_visuals(raw_vis, sliced_vis, radius * 1.25)
	root.add_child(item)
	item.end_grab(false)


static func _make_tomato_mesh() -> Node3D:
	var n := Node3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#C43624")
	mat.roughness = 0.24
	mat.clearcoat_enabled = true
	mat.clearcoat = 0.35
	for i in range(4):
		var lobe := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = 0.029
		sph.height = 0.052
		lobe.mesh = sph
		lobe.material_override = mat
		var a: float = float(i) * PI * 0.5
		lobe.position = Vector3(cos(a) * 0.008, 0.026, sin(a) * 0.008)
		n.add_child(lobe)
	# Green stem calyx
	var stem_mat := StandardMaterial3D.new()
	stem_mat.albedo_color = Color("#2D6B22")
	stem_mat.roughness = 0.65
	var stem := MeshInstance3D.new()
	var scyl := CylinderMesh.new()
	scyl.top_radius = 0.0025
	scyl.bottom_radius = 0.004
	scyl.height = 0.012
	stem.mesh = scyl
	stem.material_override = stem_mat
	stem.position.y = 0.054
	n.add_child(stem)
	for si in range(5):
		var leaf := MeshInstance3D.new()
		var lbox := BoxMesh.new()
		lbox.size = Vector3(0.014, 0.002, 0.004)
		leaf.mesh = lbox
		leaf.material_override = stem_mat
		var sa: float = float(si) * TAU / 5.0
		leaf.position = Vector3(cos(sa) * 0.008, 0.050, sin(sa) * 0.008)
		leaf.rotation = Vector3(0.0, -sa, -0.25)
		n.add_child(leaf)
	return n


static func _make_garlic_bulb_mesh() -> Node3D:
	var n := Node3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#EDE3CF")
	mat.roughness = 0.72
	for i in range(6):
		var clove := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.0125
		cap.height = 0.040
		clove.mesh = cap
		clove.material_override = mat
		var a: float = float(i) * TAU / 6.0
		clove.position = Vector3(cos(a) * 0.011, 0.020, sin(a) * 0.011)
		clove.rotation = Vector3(sin(a) * 0.22, a, -cos(a) * 0.22)
		n.add_child(clove)
	var stalk := MeshInstance3D.new()
	var scyl := CylinderMesh.new()
	scyl.top_radius = 0.003
	scyl.bottom_radius = 0.007
	scyl.height = 0.022
	stalk.mesh = scyl
	stalk.material_override = mat
	stalk.position.y = 0.042
	n.add_child(stalk)
	return n


static func _make_potato_mesh() -> Node3D:
	var n := Node3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#BD955A")
	mat.roughness = 0.82
	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.030
	cap.height = 0.090
	body.mesh = cap
	body.material_override = mat
	body.rotation = Vector3(1.52, 0.25, 0.08)
	body.position.y = 0.030
	n.add_child(body)
	return n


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

	# Warm glazed rim lip around the rice bowl
	var rim := MeshInstance3D.new()
	var rtor := TorusMesh.new()
	rtor.inner_radius = 0.082
	rtor.outer_radius = 0.090
	rtor.rings = 24
	rtor.ring_segments = 8
	rim.mesh = rtor
	var rim_mat := StandardMaterial3D.new()
	rim_mat.albedo_color = Color("#C89448")
	rim_mat.metallic = 0.55
	rim_mat.roughness = 0.34
	rim.material_override = rim_mat
	rim.position.y = 0.055
	n.add_child(rim)

	var mound := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.080
	sph.height = 0.064
	mound.mesh = sph
	var rmat := StandardMaterial3D.new()
	rmat.albedo_texture = ProduceMeshes.make_rice_mound_texture()
	rmat.albedo_color = Color("#FAF4E6")
	rmat.roughness = 0.72
	rmat.uv1_scale = Vector3(2.4, 2.4, 1.0)
	mound.material_override = rmat
	mound.position.y = 0.048
	n.add_child(mound)

	# 56 slender tapered Basmati rice grains scattered naturally over the mound
	var grain_mat := StandardMaterial3D.new()
	grain_mat.albedo_color = Color("#FFFDF4")
	grain_mat.roughness = 0.56
	var grain_mesh := CapsuleMesh.new()
	grain_mesh.radius = 0.0017
	grain_mesh.height = 0.0115
	grain_mesh.radial_segments = 5
	grain_mesh.rings = 2
	for gi in range(56):
		var g := MeshInstance3D.new()
		g.mesh = grain_mesh
		g.material_override = grain_mat
		var ga: float = float(gi) * 2.39996
		var gr: float = 0.068 * sqrt((float(gi) + 0.5) / 56.0)
		var gy: float = 0.079 - (gr * gr) * 4.4
		g.position = Vector3(cos(ga) * gr, gy, sin(ga) * gr)
		g.rotation = Vector3(PI * 0.5 + 0.25 * sin(ga * 2.0), ga * 1.7, 0.22 * cos(ga))
		n.add_child(g)
	return n


static func _make_meat_tray_mesh() -> Node3D:
	var n := Node3D.new()
	# Handcrafted walnut butcher platter
	var tray := MeshInstance3D.new()
	var tcyl := CylinderMesh.new()
	tcyl.top_radius = 0.098
	tcyl.bottom_radius = 0.090
	tcyl.height = 0.014
	tray.mesh = tcyl
	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = Color("#6B442A")
	tmat.roughness = 0.56
	tray.material_override = tmat
	tray.position.y = 0.007
	tray.set_meta("non_sliceable", true)
	n.add_child(tray)

	# Butcher parchment paper liner on top of platter
	var paper := MeshInstance3D.new()
	var pcyl := CylinderMesh.new()
	pcyl.top_radius = 0.084
	pcyl.bottom_radius = 0.084
	pcyl.height = 0.002
	paper.mesh = pcyl
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color("#F2E6D0")
	pmat.roughness = 0.85
	paper.material_override = pmat
	paper.position.y = 0.015
	paper.set_meta("non_sliceable", true)
	n.add_child(paper)

	# 4 sculpted watertight marbled raw lamb cuts (CSG-sliceable!)
	var cuts := [
		{"pos": Vector3(-0.028, 0.016, -0.018), "scale": 1.05, "rot": 0.4, "seed": 0.3},
		{"pos": Vector3(0.028, 0.016, 0.016), "scale": 0.96, "rot": 1.9, "seed": 1.7},
		{"pos": Vector3(-0.012, 0.016, 0.030), "scale": 0.88, "rot": 2.8, "seed": 3.1},
		{"pos": Vector3(0.022, 0.016, -0.026), "scale": 0.92, "rot": -0.7, "seed": 4.4},
	]
	for cut: Dictionary in cuts:
		var chunk := MeshInstance3D.new()
		chunk.mesh = ProduceMeshes.make_lamb_cut_mesh(float(cut["scale"]), float(cut["seed"]))
		chunk.position = cut["pos"] as Vector3
		chunk.rotation.y = float(cut["rot"])
		n.add_child(chunk)

	# Fresh green parsley garnish leaf beside the meat
	var herb_mat := StandardMaterial3D.new()
	herb_mat.albedo_color = Color("#2F7A28")
	herb_mat.roughness = 0.62
	for hi in range(3):
		var leaf := MeshInstance3D.new()
		var lmesh := SphereMesh.new()
		lmesh.radius = 0.009
		lmesh.height = 0.004
		leaf.mesh = lmesh
		leaf.material_override = herb_mat
		var ha: float = float(hi) * 0.65
		leaf.position = Vector3(-0.056 + cos(ha) * 0.010, 0.019, 0.010 + sin(ha) * 0.012)
		leaf.set_meta("non_sliceable", true)
		n.add_child(leaf)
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
	cyl.top_radius = 0.022
	cyl.bottom_radius = 0.040
	cyl.height = 0.175
	m.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#C48A20")
	mat.roughness = 0.16
	mat.metallic = 0.08
	m.material_override = mat
	m.position.y = 0.0875
	n.add_child(m)

	var cork := MeshInstance3D.new()
	var ccyl := CylinderMesh.new()
	ccyl.top_radius = 0.015
	ccyl.bottom_radius = 0.018
	ccyl.height = 0.022
	cork.mesh = ccyl
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color("#C8923A")
	cmat.metallic = 0.82
	cmat.roughness = 0.25
	cork.material_override = cmat
	cork.position.y = 0.184
	n.add_child(cork)

	if not label_ar.is_empty():
		_attach_jar_label(n, label_ar, Vector3(0.0, 0.085, 0.034), 0.056)
	return n


static func _make_spice_jar_mesh(col: Color, label_ar: String = "") -> Node3D:
	var n := Node3D.new()
	# Outer clear glass cylinder + inner rich spice powder core
	var body := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.041
	cyl.bottom_radius = 0.041
	cyl.height = 0.110
	body.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.34
	mat.metallic = 0.04
	body.material_override = mat
	body.position.y = 0.055
	n.add_child(body)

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
		_attach_jar_label(n, label_ar, Vector3(0.0, 0.056, 0.041), 0.068)
	return n


static func _attach_jar_label(parent: Node3D, text_ar: String, pos: Vector3, plaque_w: float = 0.068) -> void:
	var plaque := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(plaque_w, 0.024, 0.003)
	plaque.mesh = bm
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color("#F5E7CC")
	pmat.roughness = 0.72
	plaque.material_override = pmat
	plaque.position = pos
	parent.add_child(plaque)

	var frame := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(plaque_w + 0.005, 0.028, 0.002)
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
	lbl.font = KitchenEnv._get_arabic_label_font()
	lbl.font_size = 38
	lbl.pixel_size = 0.00027
	lbl.modulate = Color("#2B190B")
	lbl.outline_size = 0
	lbl.text_direction = TextServer.DIRECTION_RTL
	lbl.position = pos + Vector3(0.0, 0.0, 0.0028)
	parent.add_child(lbl)
