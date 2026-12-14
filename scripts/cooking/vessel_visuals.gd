class_name VesselVisuals
extends Node3D
## Dynamic cookware visual controller:
## - Shader-animated simmering liquid surface inside vessel that shifts color as dish cooks
## - Steam particle puffs when hot (>= 82 C) & boiling bubbles (>= 88 C) & oil sizzle pops
## - Authentic plated final dish composition on serving-dish
## - Articulated 3D lid pivot that smoothly animates open/closed and reacts to clicks

@export var vessel_id: String = ""
@export var inner_radius: float = 0.11
@export var base_y: float = 0.035
@export var max_fill_height: float = 0.11

var _liquid_mesh: MeshInstance3D
var _liquid_shader_mat: ShaderMaterial = null
var _solid_group: Node3D
var _plated_group: Node3D = null
var _lid_pivot: Node3D
var _lid_collider_body: StaticBody3D
var _steam_puffs: Array[MeshInstance3D] = []
var _steam_phases: Array[float] = []
var _bubbles: Array[MeshInstance3D] = []
var _bubble_phases: Array[float] = []
var _target_lid_open: bool = true
var _time_acc: float = 0.0
var _last_boil_intensity: float = 0.0
var _pour_agitation: float = 0.0
var _last_liquid_ml: float = 0.0
var _sizzle_cd: float = 0.0


func _ready() -> void:
	_build_fill_meshes()
	_build_steam_puffs()
	_build_boil_bubbles()
	SimBus.vessel_updated.connect(_on_vessel_updated)
	var st := SimBus.get_vessel(vessel_id)
	if st != null:
		_on_vessel_updated(vessel_id, st)


func _build_fill_meshes() -> void:
	_liquid_mesh = MeshInstance3D.new()
	_liquid_mesh.name = "LiquidSurface"
	var cyl := CylinderMesh.new()
	cyl.top_radius = inner_radius
	cyl.bottom_radius = inner_radius * 0.92
	cyl.height = 0.015
	cyl.radial_segments = 28
	cyl.rings = 4
	_liquid_mesh.mesh = cyl

	var lshader := load("res://assets/shaders/liquid_surface.gdshader") as Shader
	if lshader != null:
		_liquid_shader_mat = ShaderMaterial.new()
		_liquid_shader_mat.shader = lshader
		_liquid_shader_mat.set_shader_parameter("liquid_color", Color("#8BD4EA"))
		_liquid_shader_mat.set_shader_parameter("boil_intensity", 0.0)
		_liquid_mesh.material_override = _liquid_shader_mat
	else:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("#8BD4EA")
		mat.roughness = 0.22
		mat.metallic = 0.08
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_liquid_mesh.material_override = mat

	_liquid_mesh.position.y = base_y
	_liquid_mesh.visible = false
	add_child(_liquid_mesh)

	_solid_group = Node3D.new()
	_solid_group.name = "SolidContents"
	_solid_group.position.y = base_y
	add_child(_solid_group)


func _build_steam_puffs() -> void:
	var puff_tex: Texture2D = CookingEffects.get_soft_puff_texture()
	for i in range(8):
		var puff := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.085, 0.085)
		puff.mesh = qm
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.albedo_texture = puff_tex
		mat.albedo_color = Color(0.96, 0.95, 0.92, 0.0)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		puff.material_override = mat
		puff.visible = false
		add_child(puff)
		_steam_puffs.append(puff)
		_steam_phases.append(float(i) / 8.0)


func _build_boil_bubbles() -> void:
	for i in range(8):
		var b := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = 0.0075
		sph.height = 0.011
		sph.radial_segments = 8
		sph.rings = 4
		b.mesh = sph
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.96, 0.85, 0.72)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.roughness = 0.12
		b.material_override = mat
		b.visible = false
		add_child(b)
		_bubbles.append(b)
		_bubble_phases.append(float(i) / 8.0)


func attach_lid_visual(lid_node: Node3D) -> void:
	_lid_pivot = Node3D.new()
	_lid_pivot.name = "LidPivot"
	add_child(_lid_pivot)
	_lid_pivot.add_child(lid_node)

	_lid_collider_body = StaticBody3D.new()
	_lid_collider_body.name = "LidControl_%s" % vessel_id
	_lid_collider_body.collision_layer = 32 # layer 6 equipment_controls
	_lid_collider_body.set_meta("control_type", "lid")
	_lid_collider_body.set_meta("vessel_id", vessel_id)
	_lid_collider_body.add_to_group("equipment_controls")
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = inner_radius * 1.15
	cyl.height = 0.05
	cs.shape = cyl
	cs.position.y = base_y + max_fill_height + 0.05
	_lid_collider_body.add_child(cs)
	_lid_pivot.add_child(_lid_collider_body)


func _process(delta: float) -> void:
	_time_acc += delta
	if _lid_pivot != null:
		var t: float = 1.0 - exp(-9.0 * delta)
		var target_y: float = 0.12 if _target_lid_open else 0.0
		var target_x: float = 0.14 if _target_lid_open else 0.0
		var target_rz: float = -0.30 if _target_lid_open else 0.0
		_lid_pivot.position.y = lerpf(_lid_pivot.position.y, target_y, t)
		_lid_pivot.position.x = lerpf(_lid_pivot.position.x, target_x, t)
		_lid_pivot.rotation.z = lerpf(_lid_pivot.rotation.z, target_rz, t)

	var st := SimBus.get_vessel(vessel_id)
	var active_steam: bool = st != null and st.temperature_c >= 80.0 and (st.liquid_ml > 5.0 or st.solid_grams > 40.0)
	for i in range(_steam_puffs.size()):
		var puff := _steam_puffs[i]
		if not active_steam:
			puff.visible = false
			continue
		puff.visible = true
		var phase: float = fmod(_steam_phases[i] + _time_acc * 0.55, 1.0)
		var angle: float = float(i) * 1.3 + _time_acc * 0.8
		var r: float = inner_radius * 0.45 * phase
		puff.position = Vector3(cos(angle) * r, base_y + max_fill_height + 0.02 + phase * 0.24, sin(angle) * r)
		var s: float = lerpf(0.55, 1.65, phase)
		puff.scale = Vector3.ONE * s
		if puff.material_override is StandardMaterial3D:
			var alpha: float = sin(phase * PI) * clampf((st.temperature_c - 75.0) / 45.0, 0.15, 0.50)
			if not st.is_lid_open:
				alpha *= 0.25
			(puff.material_override as StandardMaterial3D).albedo_color.a = alpha

	var active_boil: bool = st != null and st.temperature_c >= 88.0 and st.liquid_ml > 15.0 and st.is_lid_open
	for bi in range(_bubbles.size()):
		var bub := _bubbles[bi]
		if not active_boil:
			bub.visible = false
			continue
		bub.visible = true
		var bp: float = fmod(_bubble_phases[bi] + _time_acc * 1.45, 1.0)
		var ba: float = float(bi) * 2.399
		var br: float = inner_radius * 0.58 * (0.25 + 0.75 * fmod(float(bi) * 0.37, 1.0))
		bub.position = Vector3(cos(ba) * br, _liquid_mesh.position.y + 0.005 + bp * 0.016, sin(ba) * br)
		var bs: float = lerpf(0.45, 1.35, sin(bp * PI))
		bub.scale = Vector3.ONE * bs

	if _liquid_shader_mat != null and st != null:
		var target_boil: float = clampf((st.temperature_c - 84.0) / 26.0, 0.0, 1.0) if (st.liquid_ml > 12.0 or st.solid_grams > 20.0) else 0.0
		if absf(target_boil - _last_boil_intensity) > 0.02:
			_last_boil_intensity = target_boil
			_liquid_shader_mat.set_shader_parameter("boil_intensity", target_boil)
		if _pour_agitation > 0.005:
			_pour_agitation = maxf(0.0, _pour_agitation - delta * 2.2)
			_liquid_shader_mat.set_shader_parameter("pour_agitation", _pour_agitation)

	if st != null and st.temperature_c >= 94.0 and st.solid_grams > 30.0 and st.liquid_ml < 140.0 and not st.burner_slot.is_empty() and int(SimBus.burners.get(st.burner_slot, 0)) > 0:
		_sizzle_cd -= delta
		if _sizzle_cd <= 0.0:
			_sizzle_cd = 0.38
			CookingEffects.spawn_sizzle_burst(get_tree().current_scene, global_position + Vector3(0.0, 0.05, 0.0))


func _on_vessel_updated(updated_id: String, state: ThermalModel.VesselState) -> void:
	if updated_id != vessel_id:
		return
	_target_lid_open = state.is_lid_open
	if state.liquid_ml > _last_liquid_ml + 0.5:
		_pour_agitation = clampf(_pour_agitation + 0.45, 0.0, 1.0)
	_last_liquid_ml = state.liquid_ml

	# Rich plated dish visual on serving-dish
	if vessel_id == "serving-dish":
		if state.contents.is_empty():
			if _plated_group != null:
				_plated_group.visible = false
		else:
			_liquid_mesh.visible = false
			_solid_group.visible = false
			_ensure_plated_dish(state)
			return

	_solid_group.visible = true
	var has_liquid: bool = state.liquid_ml > 5.0
	var fill_ratio: float = clampf((state.liquid_ml / 1200.0) + (state.solid_grams / 2200.0), 0.0, 1.0)
	_liquid_mesh.visible = has_liquid
	_liquid_mesh.position.y = base_y + fill_ratio * max_fill_height * 0.72

	var col := Color("#8BD4EA")
	var is_spiced_broth: bool = false
	if state.has_ingredient("saffron"):
		col = Color("#D98224")
		is_spiced_broth = true
	elif state.has_ingredient("zurbian-spices") or state.has_ingredient("tomato"):
		col = Color("#B55628")
		is_spiced_broth = true
	elif state.has_ingredient("turmeric-cardamom"):
		col = Color("#C9962B")
		is_spiced_broth = true
	elif state.has_ingredient("cooking-oil"):
		col = Color("#D9A842")
		is_spiced_broth = true
	if state.cooking_progress > 0.35:
		col = col.lerp(Color("#D48E38"), state.cooking_progress * 0.65)
	if state.is_burning:
		col = col.lerp(Color("#2D1D17"), 0.78)
	# Keep clear water translucent so rice & meat stay clearly visible under water
	col.a = 0.58 if is_spiced_broth else 0.40

	if _liquid_shader_mat != null:
		_liquid_shader_mat.set_shader_parameter("liquid_color", col)
	elif _liquid_mesh.material_override is StandardMaterial3D:
		(_liquid_mesh.material_override as StandardMaterial3D).albedo_color = col

	# Sync solid chunk meshes efficiently when count changes
	while _solid_group.get_child_count() < mini(state.contents.size(), 18):
		var idx: int = _solid_group.get_child_count()
		var item: Dictionary = state.contents[idx]
		if bool(item["is_liquid"]):
			var dummy := Node3D.new()
			_solid_group.add_child(dummy)
			continue
		var chunk := MeshInstance3D.new()
		var ing_id: String = String(item["ingredient_id"])
		var ing_color: Color = RecipeDB.INGREDIENTS.get(ing_id, {}).get("color", Color("#D8B884"))
		if ing_id == "basmati-rice":
			chunk.set_meta("is_rice", true)
			var dome := SphereMesh.new()
			dome.radius = inner_radius * 0.80
			dome.height = 0.048
			chunk.mesh = dome
			chunk.position = Vector3(0.0, maxf(0.015, fill_ratio * max_fill_height * 0.66), 0.0)
			var r_mat := StandardMaterial3D.new()
			r_mat.albedo_texture = WatertightProduce.make_rice_mound_texture()
			r_mat.albedo_color = Color("#FAF4E6")
			r_mat.roughness = 0.70
			r_mat.uv1_scale = Vector3(2.4, 2.4, 1.0)
			chunk.material_override = r_mat
			var g_mat := StandardMaterial3D.new()
			g_mat.albedo_color = Color("#FFFDF4")
			g_mat.roughness = 0.56
			var gm := CapsuleMesh.new()
			gm.radius = 0.0017
			gm.height = 0.0115
			gm.radial_segments = 5
			gm.rings = 2
			for gi in range(36):
				var grain := MeshInstance3D.new()
				grain.mesh = gm
				grain.material_override = g_mat
				var ga: float = float(gi) * 2.39996
				var gr: float = inner_radius * 0.64 * sqrt((float(gi) + 0.5) / 36.0)
				grain.position = Vector3(cos(ga) * gr, 0.022 - gr * gr * 1.5, sin(ga) * gr)
				grain.rotation = Vector3(PI * 0.5 + 0.22 * sin(ga), ga * 1.5, 0.18 * cos(ga))
				chunk.add_child(grain)
		elif ing_id == "lamb-chunks":
			chunk.mesh = WatertightProduce.make_lamb_cut_mesh(0.95, float(idx) * 1.3)
			var a: float = float(idx) * 2.1
			var dist: float = fmod(float(idx) * 0.027, inner_radius * 0.52)
			chunk.position = Vector3(cos(a) * dist, 0.014 + float(idx % 3) * 0.012, sin(a) * dist)
			chunk.rotation.y = a
		else:
			var sph := SphereMesh.new()
			sph.radius = 0.020
			sph.height = 0.026
			chunk.mesh = sph
			var a: float = float(idx) * 2.1
			var dist: float = fmod(float(idx) * 0.027, inner_radius * 0.58)
			chunk.position = Vector3(cos(a) * dist, 0.015 + float(idx % 3) * 0.01, sin(a) * dist)
			chunk.rotation.y = a
			var m := StandardMaterial3D.new()
			m.albedo_color = ing_color
			m.roughness = 0.68
			chunk.material_override = m
		_solid_group.add_child(chunk)

	# Keep rice bed visibly rising as water/ingredients fill the pot (never hidden beneath water!)
	for child in _solid_group.get_children():
		if child is Node3D and child.has_meta("is_rice"):
			var r_node := child as Node3D
			r_node.position.y = maxf(0.015, fill_ratio * max_fill_height * 0.66)

	while _solid_group.get_child_count() > state.contents.size():
		var last := _solid_group.get_child(_solid_group.get_child_count() - 1)
		_solid_group.remove_child(last)
		last.queue_free()


func _ensure_plated_dish(state: ThermalModel.VesselState) -> void:
	if _plated_group != null:
		_plated_group.queue_free()
	_plated_group = Node3D.new()
	_plated_group.name = "PlatedDishHero"
	_plated_group.position.y = base_y - 0.008
	add_child(_plated_group)

	var is_burnt: bool = state.is_burning
	var has_rice: bool = state.has_ingredient("basmati-rice")

	if has_rice:
		# Saffron & white layered Basmati rice dome
		var rice_mound := MeshInstance3D.new()
		var dome := SphereMesh.new()
		dome.radius = inner_radius * 0.96
		dome.height = 0.095
		rice_mound.mesh = dome
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = Color("#3D2B22") if is_burnt else (Color("#EBB354") if state.has_ingredient("saffron") else Color("#F5EBD4"))
		rmat.roughness = 0.72
		rice_mound.material_override = rmat
		rice_mound.position.y = 0.012
		_plated_group.add_child(rice_mound)

		# Individual long-grain Basmati & saffron highlights across mound
		var white_grain := StandardMaterial3D.new()
		white_grain.albedo_color = Color("#4B382D") if is_burnt else Color("#FFFDF6")
		white_grain.roughness = 0.6
		var saffron_grain := StandardMaterial3D.new()
		saffron_grain.albedo_color = Color("#422A1E") if is_burnt else Color("#E8891E")
		saffron_grain.roughness = 0.58
		for gi in range(38):
			var g := MeshInstance3D.new()
			var gm := BoxMesh.new()
			gm.size = Vector3(0.004, 0.003, 0.013)
			g.mesh = gm
			g.material_override = saffron_grain if (gi % 3 == 0) else white_grain
			var ga: float = float(gi) * 2.39996
			var gr: float = inner_radius * 0.78 * sqrt((float(gi) + 0.5) / 38.0)
			g.position = Vector3(cos(ga) * gr, 0.056 - gr * gr * 2.4, sin(ga) * gr)
			g.rotation = Vector3(0.22 * sin(ga), ga * 1.4, 0.18 * cos(ga))
			_plated_group.add_child(g)
	else:
		# Rich stew/broth base (Saltah / Adani Tea)
		var stew := MeshInstance3D.new()
		var scyl := CylinderMesh.new()
		scyl.top_radius = inner_radius * 0.92
		scyl.bottom_radius = inner_radius * 0.80
		scyl.height = 0.025
		stew.mesh = scyl
		var smat := StandardMaterial3D.new()
		smat.albedo_color = Color("#2C1C14") if is_burnt else Color("#C46828")
		smat.roughness = 0.28
		stew.material_override = smat
		stew.position.y = 0.015
		_plated_group.add_child(stew)

	# Seared lamb chunks on top
	if state.has_ingredient("lamb-chunks"):
		var lamb_mat := StandardMaterial3D.new()
		lamb_mat.albedo_color = Color("#2A1814") if is_burnt else Color("#7A331E")
		lamb_mat.roughness = 0.42
		for idx in range(4):
			var a: float = float(idx) * 1.57 + 0.35
			var ch := MeshInstance3D.new()
			var cap := CapsuleMesh.new()
			cap.radius = 0.017
			cap.height = 0.038
			ch.mesh = cap
			ch.material_override = lamb_mat
			ch.position = Vector3(cos(a) * 0.038, 0.048 if has_rice else 0.028, sin(a) * 0.038)
			ch.rotation = Vector3(1.15, a, 0.3)
			_plated_group.add_child(ch)

	# Caramelized onion strips & potato cubes
	if state.has_ingredient("yellow-onion"):
		var on_mat := StandardMaterial3D.new()
		on_mat.albedo_color = Color("#291A12") if is_burnt else Color("#8C4A19")
		on_mat.roughness = 0.50
		for oi in range(8):
			var oa: float = float(oi) * 0.785
			var strip := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.018, 0.004, 0.005)
			strip.mesh = bm
			strip.material_override = on_mat
			strip.position = Vector3(cos(oa) * 0.055, 0.052 if has_rice else 0.028, sin(oa) * 0.055)
			strip.rotation.y = oa + 0.4
			_plated_group.add_child(strip)

	if state.has_ingredient("potato"):
		var pot_mat := StandardMaterial3D.new()
		pot_mat.albedo_color = Color("#D9A852")
		pot_mat.roughness = 0.62
		for pi in range(3):
			var pa: float = float(pi) * 2.1 + 0.8
			var cube := MeshInstance3D.new()
			var cm := BoxMesh.new()
			cm.size = Vector3(0.020, 0.018, 0.020)
			cube.mesh = cm
			cube.material_override = pot_mat
			cube.position = Vector3(cos(pa) * 0.062, 0.042 if has_rice else 0.024, sin(pa) * 0.062)
			cube.rotation = Vector3(0.2, pa, 0.15)
			_plated_group.add_child(cube)

	# Fresh lemon wedge / garnish
	var gar_mat := StandardMaterial3D.new()
	gar_mat.albedo_color = Color("#E8CA43")
	gar_mat.roughness = 0.45
	var wedge := MeshInstance3D.new()
	var wmesh := CylinderMesh.new()
	wmesh.top_radius = 0.022
	wmesh.bottom_radius = 0.022
	wmesh.height = 0.006
	wedge.mesh = wmesh
	wedge.material_override = gar_mat
	wedge.position = Vector3(0.065, 0.036, 0.045)
	wedge.rotation = Vector3(0.35, 0.2, -0.3)
	_plated_group.add_child(wedge)
