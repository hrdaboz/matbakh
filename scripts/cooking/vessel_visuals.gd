class_name VesselVisuals
extends Node3D
## Dynamic cookware visual controller:
## - Liquid & solid fill surface inside vessel that grows and shifts color as Zurbian cooks
## - Steam particle puffs when hot (>= 85 C)
## - Articulated 3D lid pivot that smoothly animates open/closed and reacts to clicks

@export var vessel_id: String = ""
@export var inner_radius: float = 0.11
@export var base_y: float = 0.035
@export var max_fill_height: float = 0.11

var _liquid_mesh: MeshInstance3D
var _solid_group: Node3D
var _lid_pivot: Node3D
var _lid_collider_body: StaticBody3D
var _steam_puffs: Array[MeshInstance3D] = []
var _steam_phases: Array[float] = []
var _bubbles: Array[MeshInstance3D] = []
var _bubble_phases: Array[float] = []
var _target_lid_open: bool = true
var _time_acc: float = 0.0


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
	_liquid_mesh.mesh = cyl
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
	for i in range(6):
		var puff := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = 0.028
		sph.height = 0.056
		sph.radial_segments = 10
		sph.rings = 6
		puff.mesh = sph
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(0.96, 0.94, 0.90, 0.0)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		puff.material_override = mat
		puff.visible = false
		add_child(puff)
		_steam_puffs.append(puff)
		_steam_phases.append(float(i) / 6.0)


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

	# Clickable collider on the lid itself so user can tap/click lid to open/close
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
	var active_steam: bool = st != null and st.temperature_c >= 82.0 and (st.liquid_ml > 5.0 or st.solid_grams > 40.0)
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
			var alpha: float = sin(phase * PI) * clampf((st.temperature_c - 75.0) / 45.0, 0.15, 0.55)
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


func _on_vessel_updated(updated_id: String, state: ThermalModel.VesselState) -> void:
	if updated_id != vessel_id:
		return
	_target_lid_open = state.is_lid_open

	var has_liquid: bool = state.liquid_ml > 5.0
	var fill_ratio: float = clampf((state.liquid_ml / 1200.0) + (state.solid_grams / 2200.0), 0.0, 1.0)
	_liquid_mesh.visible = has_liquid or state.solid_grams > 10.0
	_liquid_mesh.position.y = base_y + fill_ratio * max_fill_height * 0.72

	if _liquid_mesh.material_override is StandardMaterial3D:
		var mat := _liquid_mesh.material_override as StandardMaterial3D
		var col := Color("#8BD4EA")
		if state.has_ingredient("zurbian-spices") or state.has_ingredient("tomato"):
			col = Color("#B55628")
		elif state.has_ingredient("cooking-oil"):
			col = Color("#D9A842")
		if state.cooking_progress > 0.35:
			col = col.lerp(Color("#D48E38"), state.cooking_progress * 0.65)
		if state.is_burning:
			col = col.lerp(Color("#2D1D17"), 0.75)
		col.a = 0.86 if has_liquid else 0.96
		mat.albedo_color = col

	# Sync solid chunk meshes efficiently when count changes
	while _solid_group.get_child_count() < mini(state.contents.size(), 16):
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
			var dome := SphereMesh.new()
			dome.radius = inner_radius * 0.72
			dome.height = 0.042
			chunk.mesh = dome
			chunk.position = Vector3(0.0, fill_ratio * max_fill_height * 0.65, 0.0)
			# Add individual close-up Basmati rice grain texture across top of dome
			var g_mat := StandardMaterial3D.new()
			g_mat.albedo_color = Color("#FFF9ED")
			g_mat.roughness = 0.65
			for gi in range(20):
				var grain := MeshInstance3D.new()
				var gm := BoxMesh.new()
				gm.size = Vector3(0.0045, 0.0032, 0.012)
				grain.mesh = gm
				grain.material_override = g_mat
				var ga: float = float(gi) * 2.39996
				var gr: float = inner_radius * 0.55 * sqrt((float(gi) + 0.5) / 20.0)
				grain.position = Vector3(cos(ga) * gr, 0.018 - gr * gr * 1.4, sin(ga) * gr)
				grain.rotation.y = ga * 1.3
				chunk.add_child(grain)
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
		m.roughness = 0.72
		chunk.material_override = m
		_solid_group.add_child(chunk)

	while _solid_group.get_child_count() > state.contents.size():
		var last := _solid_group.get_child(_solid_group.get_child_count() - 1)
		_solid_group.remove_child(last)
		last.queue_free()
