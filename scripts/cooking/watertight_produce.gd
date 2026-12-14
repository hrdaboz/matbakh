class_name WatertightProduce
extends RefCounted
## Generates 100% closed, watertight manifold ArrayMesh produce with procedural
## skin textures baked onto Surface 0 so CSG slicing (ConcaveMeshSlicer) always
## yields crisp solid halves and clean cross-sections with zero non-manifold artifacts.

static var _skin_cache: Dictionary = {}


static func make_onion_node() -> Node3D:
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	var mat := _get_skin_material("onion", Color("#C47B2B"), Color("#8F4E18"), 0.42)
	mi.mesh = _build_lathe_solid(24, 18, func(u: float, v: float) -> Vector3:
		# Smooth teardrop onion profile from v=0 (flat base) to v=1 (tapered tip)
		var y: float = v * 0.078
		var s: float = sin(v * PI)
		var neck: float = pow(1.0 - v, 0.55)
		var r: float = 0.044 * pow(s, 0.72) * (0.45 + 0.65 * neck)
		var flute: float = 1.0 + cos(u * TAU * 14.0) * 0.018 * s
		return Vector3(cos(u * TAU) * r * flute, y, sin(u * TAU) * r * flute)
	, mat)
	n.add_child(mi)
	return n


static func make_tomato_node() -> Node3D:
	var n := Node3D.new()
	var mat := _get_skin_material("tomato", Color("#CA3220"), Color("#A62214"), 0.20)
	mat.clearcoat_enabled = true
	mat.clearcoat = 0.40
	var mi := MeshInstance3D.new()
	mi.mesh = _build_lathe_solid(24, 16, func(u: float, v: float) -> Vector3:
		var ang_v: float = v * PI
		var base_r: float = sin(ang_v) * 0.039
		var lobes: float = 1.0 + cos(u * TAU * 5.0) * 0.065 * sin(ang_v)
		var y: float = (1.0 - cos(ang_v)) * 0.029
		# Subtle top stem depression
		if v > 0.82:
			y -= (v - 0.82) * 0.025
		return Vector3(cos(u * TAU) * base_r * lobes, y, sin(u * TAU) * base_r * lobes)
	, mat)
	n.add_child(mi)

	# Small green calyx on top (non-sliceable garnish so stem never stretches cap)
	var stem_mat := StandardMaterial3D.new()
	stem_mat.albedo_color = Color("#2D6B22")
	stem_mat.roughness = 0.65
	for si in range(5):
		var leaf := MeshInstance3D.new()
		var lbox := BoxMesh.new()
		lbox.size = Vector3(0.015, 0.0025, 0.0045)
		leaf.mesh = lbox
		leaf.material_override = stem_mat
		leaf.set_meta("non_sliceable", true)
		var sa: float = float(si) * TAU / 5.0
		leaf.position = Vector3(cos(sa) * 0.008, 0.053, sin(sa) * 0.008)
		leaf.rotation = Vector3(0.0, -sa, -0.22)
		n.add_child(leaf)
	return n


static func make_lemon_node() -> Node3D:
	var n := Node3D.new()
	var mat := _get_skin_material("lemon", Color("#E8C832"), Color("#D5B21E"), 0.36)
	var mi := MeshInstance3D.new()
	mi.mesh = _build_lathe_solid(24, 18, func(u: float, v: float) -> Vector3:
		# Horizontal lemon along X axis
		var x: float = (v - 0.5) * 0.084
		var s: float = sin(v * PI)
		var nipple: float = pow(s, 0.72)
		if v < 0.12 or v > 0.88:
			nipple *= 0.68
		var r: float = nipple * 0.031
		var y: float = 0.031 + sin(u * TAU) * r
		var z: float = cos(u * TAU) * r
		return Vector3(x, y, z)
	, mat)
	n.add_child(mi)
	return n


static func make_potato_node() -> Node3D:
	var n := Node3D.new()
	var mat := _get_skin_material("potato", Color("#C29A5E"), Color("#9E7740"), 0.78)
	var mi := MeshInstance3D.new()
	mi.mesh = _build_lathe_solid(22, 16, func(u: float, v: float) -> Vector3:
		var ang_v: float = v * PI
		var x: float = -cos(ang_v) * 0.044
		var r_base: float = sin(ang_v) * 0.030
		var asym: float = 1.0 + 0.09 * sin(u * TAU * 2.0 + v * 3.0)
		var y: float = 0.028 + sin(u * TAU) * r_base * 0.90 * asym
		var z: float = cos(u * TAU) * r_base * 1.05 * asym
		return Vector3(x, y, z)
	, mat)
	n.add_child(mi)
	return n


static func make_garlic_node() -> Node3D:
	var n := Node3D.new()
	var mat := _get_skin_material("garlic", Color("#EFE7D6"), Color("#D8CCB4"), 0.70)
	var mi := MeshInstance3D.new()
	mi.mesh = _build_lathe_solid(24, 16, func(u: float, v: float) -> Vector3:
		var y: float = v * 0.056
		var r: float = sin(v * PI * 0.88 + 0.08) * 0.030
		if v > 0.74:
			r *= (1.0 - (v - 0.74) / 0.26)
		var cloves: float = 1.0 + absf(cos(u * TAU * 3.0)) * 0.14 * sin(v * PI)
		return Vector3(cos(u * TAU) * r * cloves, y, sin(u * TAU) * r * cloves)
	, mat)
	n.add_child(mi)
	return n


static func make_ginger_node() -> Node3D:
	var n := Node3D.new()
	var mat := _get_skin_material("ginger", Color("#CCA96E"), Color("#A98349"), 0.76)
	var mi := MeshInstance3D.new()
	mi.mesh = _build_lathe_solid(20, 16, func(u: float, v: float) -> Vector3:
		var x: float = (v - 0.5) * 0.092
		var r: float = sin(v * PI) * (0.020 + 0.006 * sin(v * TAU * 2.0))
		var y: float = 0.022 + sin(u * TAU) * r * 0.85
		var z: float = cos(u * TAU) * r * 1.1
		return Vector3(x, y, z)
	, mat)
	n.add_child(mi)
	return n


static func _build_lathe_solid(seg_u: int, seg_v: int, pos_fn: Callable, mat: Material) -> ArrayMesh:
	## Builds a guaranteed closed watertight triangle mesh with exact shared poles (v=0 and v=1).
	var grid: Array[Array] = []
	for iv in range(seg_v + 1):
		var v: float = float(iv) / float(seg_v)
		var ring: Array[Vector3] = []
		if iv == 0 or iv == seg_v:
			var pole_p: Vector3 = pos_fn.call(0.0, v)
			for _iu in range(seg_u + 1):
				ring.append(pole_p)
		else:
			for iu in range(seg_u + 1):
				var u: float = float(iu % seg_u) / float(seg_u)
				ring.append(pos_fn.call(u, v))
		grid.append(ring)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iv in range(seg_v):
		var v0: float = float(iv) / float(seg_v)
		var v1: float = float(iv + 1) / float(seg_v)
		for iu in range(seg_u):
			var u0: float = float(iu) / float(seg_u)
			var u1: float = float(iu + 1) / float(seg_u)
			var p00: Vector3 = grid[iv][iu]
			var p10: Vector3 = grid[iv][iu + 1]
			var p01: Vector3 = grid[iv + 1][iu]
			var p11: Vector3 = grid[iv + 1][iu + 1]

			if iv > 0:
				st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
				st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)
				st.set_uv(Vector2(u1, v0)); st.add_vertex(p10)
			if iv < seg_v - 1:
				st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
				st.set_uv(Vector2(u0, v1)); st.add_vertex(p01)
				st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)

	st.generate_normals()
	var am := st.commit()
	if mat != null:
		am.surface_set_material(0, mat)
	return am


static func _get_skin_material(key: String, col_a: Color, col_b: Color, rough: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.roughness = rough
	mat.metallic = 0.02

	if _skin_cache.has(key):
		mat.albedo_texture = _skin_cache[key] as Texture2D
		return mat

	var sz: int = 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y in range(sz):
		var v: float = float(y) / float(sz - 1)
		for x in range(sz):
			var u: float = float(x) / float(sz - 1)
			var col := col_a
			match key:
				"onion":
					var stripe: float = sin(u * TAU * 18.0) * 0.5 + 0.5
					var vert_fade: float = sin(v * PI)
					col = col_b.lerp(col_a, 0.35 + 0.55 * vert_fade).lerp(col_b.darkened(0.18), stripe * 0.28)
				"lemon":
					var pore: float = sin(u * 45.0) * sin(v * 45.0) * 0.5 + 0.5
					col = col_a.lerp(col_b, pore * 0.25)
				"potato":
					var speck: float = smoothstep_val(0.84, 0.96, sin(u * 38.0 + v * 17.0) * cos(v * 42.0 - u * 13.0))
					col = col_a.lerp(col_b, speck * 0.55)
				"lamb":
					var vein: float = absf(sin((u * 13.0 + sin(v * 9.0) * 0.9) * PI * 0.7) * cos((v * 11.0 - u * 5.0) * PI * 0.6))
					var fat: float = smoothstep_val(0.74, 0.92, vein)
					var edge_fat: float = smoothstep_val(0.80, 0.96, v)
					col = col_a.lerp(col_b, clampf(fat * 0.75 + edge_fat * 0.65, 0.0, 0.92))
				_:
					var grad: float = 0.5 + 0.5 * sin(v * PI)
					col = col_b.lerp(col_a, grad)
			img.set_pixel(x, y, col)

	var tex := ImageTexture.create_from_image(img)
	_skin_cache[key] = tex
	mat.albedo_texture = tex
	return mat


static func make_lamb_cut_mesh(size_scale: float = 1.0, seed_off: float = 0.0) -> ArrayMesh:
	var mat := _get_skin_material("lamb", Color("#8E2320"), Color("#F0DFC8"), 0.38)
	mat.clearcoat_enabled = true
	mat.clearcoat = 0.16
	return _build_lathe_solid(18, 14, func(u: float, v: float) -> Vector3:
		var phi: float = u * TAU
		var y: float = v * 0.032 * size_scale
		# Flattened organic butcher-cut silhouette (wide, slightly irregular, flat base)
		var profile: float = pow(maxf(0.0, sin(v * PI)), 0.58)
		var wobble: float = 1.0 + 0.16 * sin(phi * 2.0 + seed_off) + 0.10 * cos(phi * 3.0 - seed_off * 1.7 + v * 2.4)
		var rx: float = 0.029 * size_scale * profile * wobble
		var rz: float = 0.022 * size_scale * profile * (1.0 + 0.12 * cos(phi * 2.0 + seed_off * 0.8))
		return Vector3(cos(phi) * rx, y, sin(phi) * rz)
	, mat)


static func make_rice_mound_texture() -> ImageTexture:
	if _skin_cache.has("rice_mound"):
		return _skin_cache["rice_mound"]
	var sz: int = 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color("#EAE0CD"))
	# Draw hundreds of overlapping elongated ivory/pearl basmati grain strokes
	for i in range(420):
		var fi: float = float(i)
		var cx: float = fmod(fi * 37.3 + sin(fi * 1.7) * 19.0, float(sz))
		var cy: float = fmod(fi * 53.7 + cos(fi * 2.3) * 23.0, float(sz))
		var ang: float = fmod(fi * 2.39996, TAU)
		var ca: float = cos(ang)
		var sa: float = sin(ang)
		var shade: float = 0.90 + 0.10 * sin(fi * 4.1)
		var grain_col := Color(0.98 * shade, 0.96 * shade, 0.90 * shade, 1.0)
		var shadow_col := Color(0.78 * shade, 0.73 * shade, 0.64 * shade, 1.0)
		for step in range(-4, 5):
			var px: int = posmod(int(round(cx + ca * float(step))), sz)
			var py: int = posmod(int(round(cy + sa * float(step))), sz)
			img.set_pixel(px, py, grain_col)
			var sx: int = posmod(px + 1, sz)
			var sy: int = posmod(py + 1, sz)
			if abs(step) <= 2:
				img.set_pixel(sx, sy, shadow_col)
	var tex := ImageTexture.create_from_image(img)
	_skin_cache["rice_mound"] = tex
	return tex


static func smoothstep_val(e0: float, e1: float, x: float) -> float:
	var t := clampf((x - e0) / maxf(0.0001, e1 - e0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)
