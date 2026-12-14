class_name GasStoveNode
extends Node3D
## 4-burner gas range at [-0.86, 0.90, -1.68] matching MATBAKH's GasStove.tsx.
## Provides cast-iron grates, DropZone burner snaps, animated gas flame jets,
## warm OmniLight3D glow, and interactive clickable/rotatable StoveKnobs.

var _flame_groups: Dictionary = {} # slot -> Node3D
var _flame_lights: Dictionary = {} # slot -> OmniLight3D
var _knob_pivots: Dictionary = {} # slot -> Node3D
var _knob_rings: Dictionary = {} # slot -> MeshInstance3D
var _time_acc: float = 0.0


func _ready() -> void:
	position = Vector3(-0.86, 0.90, -1.68)
	_build_stove_chassis()
	_build_burners_and_knobs()
	SimBus.burner_changed.connect(_on_burner_changed)


func _build_stove_chassis() -> void:
	var body := StaticBody3D.new()
	body.name = "StoveChassis"
	body.collision_layer = 1
	add_child(body)

	var steel_mat := StandardMaterial3D.new()
	steel_mat.albedo_color = Color("#AEB2B5")
	steel_mat.metallic = 0.78
	steel_mat.roughness = 0.32

	var dark_mat := StandardMaterial3D.new()
	dark_mat.albedo_color = Color("#1A1817")
	dark_mat.metallic = 0.45
	dark_mat.roughness = 0.45

	var base_mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.84, 0.03, 0.64)
	base_mesh.mesh = box
	base_mesh.material_override = steel_mat
	base_mesh.position = Vector3(0.0, 0.015, 0.0)
	body.add_child(base_mesh)

	var top_tray := MeshInstance3D.new()
	var tray_box := BoxMesh.new()
	tray_box.size = Vector3(0.76, 0.006, 0.54)
	top_tray.mesh = tray_box
	top_tray.material_override = dark_mat
	top_tray.position = Vector3(0.0, 0.032, -0.02)
	body.add_child(top_tray)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.84, 0.055, 0.64)
	col.shape = shape
	col.position = Vector3(0.0, 0.0275, 0.0)
	body.add_child(col)

	# Front control bezel
	var bezel := MeshInstance3D.new()
	var b_box := BoxMesh.new()
	b_box.size = Vector3(0.84, 0.078, 0.045)
	bezel.mesh = b_box
	bezel.material_override = dark_mat
	bezel.position = Vector3(0.0, -0.022, 0.345)
	body.add_child(bezel)


func _build_burners_and_knobs() -> void:
	var slots := {
		"front-left": {"grate": Vector3(-0.22, 0.03, 0.14), "knob_x": -0.28},
		"back-left": {"grate": Vector3(-0.22, 0.03, -0.15), "knob_x": -0.10},
		"back-right": {"grate": Vector3(0.22, 0.03, -0.15), "knob_x": 0.10},
		"front-right": {"grate": Vector3(0.22, 0.03, 0.14), "knob_x": 0.28},
	}

	var iron_mat := StandardMaterial3D.new()
	iron_mat.albedo_color = Color("#1F1D1C")
	iron_mat.metallic = 0.60
	iron_mat.roughness = 0.58

	var brass_cap_mat := StandardMaterial3D.new()
	brass_cap_mat.albedo_color = Color("#9E6E30")
	brass_cap_mat.metallic = 0.82
	brass_cap_mat.roughness = 0.34

	for slot: String in slots.keys():
		var info: Dictionary = slots[slot]
		var gpos: Vector3 = info["grate"]

		# Cast-iron grate visual + brass burner cap
		var grate := Node3D.new()
		grate.position = gpos
		add_child(grate)

		for bar_pos_rot in [
			[Vector3(0.0, 0.012, -0.115), Vector3(0.26, 0.014, 0.014)],
			[Vector3(0.0, 0.012, 0.115), Vector3(0.26, 0.014, 0.014)],
			[Vector3(-0.123, 0.012, 0.0), Vector3(0.014, 0.014, 0.24)],
			[Vector3(0.123, 0.012, 0.0), Vector3(0.014, 0.014, 0.24)],
		]:
			var m := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = bar_pos_rot[1]
			m.mesh = bm
			m.material_override = iron_mat
			m.position = bar_pos_rot[0]
			grate.add_child(m)

		var cap := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.052
		cm.bottom_radius = 0.056
		cm.height = 0.014
		cap.mesh = cm
		cap.material_override = brass_cap_mat
		cap.position = Vector3(0.0, 0.012, 0.0)
		grate.add_child(cap)

		# Flame tongue ring
		var flame_grp := Node3D.new()
		flame_grp.position = gpos + Vector3(0.0, 0.016, 0.0)
		flame_grp.visible = false
		add_child(flame_grp)
		_flame_groups[slot] = flame_grp

		var flame_shader := load("res://assets/shaders/gas_flame.gdshader") as Shader

		for i in range(12):
			var ang: float = (float(i) / 12.0) * TAU
			var tongue := MeshInstance3D.new()
			var cone := CylinderMesh.new()
			cone.top_radius = 0.001
			cone.bottom_radius = 0.010
			cone.height = 0.030
			cone.radial_segments = 8
			cone.rings = 3
			tongue.mesh = cone
			if flame_shader != null:
				var smat := ShaderMaterial.new()
				smat.shader = flame_shader
				smat.set_shader_parameter("phase_offset", float(i) * 0.72)
				tongue.material_override = smat
			else:
				var flame_mat := StandardMaterial3D.new()
				flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				flame_mat.albedo_color = Color(0.25, 0.66, 1.0, 0.88)
				flame_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				tongue.material_override = flame_mat
			tongue.position = Vector3(cos(ang) * 0.054, 0.012, sin(ang) * 0.054)
			tongue.rotation = Vector3(0.0, -ang, -0.26)
			flame_grp.add_child(tongue)

		var light := OmniLight3D.new()
		light.light_color = Color("#FF8A3D")
		light.light_energy = 0.0
		light.omni_range = 1.1
		light.position = gpos + Vector3(0.0, 0.05, 0.0)
		add_child(light)
		_flame_lights[slot] = light

		# Burner DropZone (local y = 0.055 -> world y = 0.955)
		var dz := DropZone.new()
		dz.zone_id = "burner-%s" % slot
		dz.zone_type = "burner_slot"
		dz.burner_slot = slot
		dz.indicator_radius = 0.15
		dz.snap_offset = Vector3(0.0, 0.01, 0.0)
		dz.position = Vector3(gpos.x, 0.055, gpos.z)
		var dz_col := CollisionShape3D.new()
		var dz_shape := CylinderShape3D.new()
		dz_shape.radius = 0.14
		dz_shape.height = 0.12
		dz_col.shape = dz_shape
		dz.add_child(dz_col)
		add_child(dz)

		# Front Stove Knob (layer 6 equipment_controls)
		var knob_body := StaticBody3D.new()
		knob_body.name = "Knob_%s" % slot
		knob_body.position = Vector3(float(info["knob_x"]), -0.02, 0.385)
		knob_body.collision_layer = 32 # layer 6
		knob_body.set_meta("control_type", "knob")
		knob_body.set_meta("burner_slot", slot)
		knob_body.add_to_group("equipment_controls")
		add_child(knob_body)

		var k_col := CollisionShape3D.new()
		var k_shape := CylinderShape3D.new()
		k_shape.radius = 0.042
		k_shape.height = 0.045
		k_col.shape = k_shape
		k_col.rotation.x = PI * 0.5
		knob_body.add_child(k_col)

		var ring := MeshInstance3D.new()
		var r_torus := TorusMesh.new()
		r_torus.inner_radius = 0.019
		r_torus.outer_radius = 0.025
		ring.mesh = r_torus
		ring.rotation.x = PI * 0.5
		var r_mat := StandardMaterial3D.new()
		r_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		r_mat.albedo_color = Color("#58504A")
		ring.material_override = r_mat
		knob_body.add_child(ring)
		_knob_rings[slot] = ring

		var pivot := Node3D.new()
		knob_body.add_child(pivot)
		_knob_pivots[slot] = pivot

		var dial := MeshInstance3D.new()
		var d_cyl := CylinderMesh.new()
		d_cyl.top_radius = 0.017
		d_cyl.bottom_radius = 0.019
		d_cyl.height = 0.022
		dial.mesh = d_cyl
		dial.rotation.x = PI * 0.5
		dial.material_override = iron_mat
		pivot.add_child(dial)

		var pointer := MeshInstance3D.new()
		var p_box := BoxMesh.new()
		p_box.size = Vector3(0.005, 0.015, 0.008)
		pointer.mesh = p_box
		pointer.material_override = brass_cap_mat
		pointer.position = Vector3(0.0, 0.007, 0.013)
		pivot.add_child(pointer)


func _process(delta: float) -> void:
	_time_acc += delta
	for slot: String in _flame_groups.keys():
		var lvl: int = int(SimBus.burners.get(slot, 0))
		var fg: Node3D = _flame_groups[slot]
		var fl: OmniLight3D = _flame_lights[slot]
		var kp: Node3D = _knob_pivots[slot]

		if kp != null:
			kp.rotation.z = lerpf(kp.rotation.z, -float(lvl) * 0.48, 1.0 - exp(-10.0 * delta))

		fg.visible = lvl > 0
		if lvl > 0:
			var flicker: float = 1.0 + sin(_time_acc * 28.0) * 0.06 + cos(_time_acc * 43.0) * 0.04
			var radial: float = 0.72 + float(lvl) * 0.095
			var h_scale: float = (0.38 + float(lvl) * 0.28) * flicker
			fg.scale = Vector3(radial, h_scale, radial)
			fl.light_energy = (0.35 + float(lvl) * 0.34) * (0.92 + sin(_time_acc * 24.0) * 0.08)
		else:
			fl.light_energy = 0.0


func _on_burner_changed(slot: String, level: int) -> void:
	var ring: MeshInstance3D = _knob_rings.get(slot, null)
	if ring != null and ring.material_override is StandardMaterial3D:
		var mat := ring.material_override as StandardMaterial3D
		mat.albedo_color = Color("#FF4B2B") if level >= 4 else (Color("#E87635") if level > 0 else Color("#58504A"))
