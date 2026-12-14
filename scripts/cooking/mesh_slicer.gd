class_name MeshSlicer
extends RefCounted
## Hybrid CSG + Plane Mesh Slicer for MATBAKH:
## Uses PiCode9560's Godot 4 Concave Mesh Slicer (CSGCombiner3D) for crisp watertight
## concave/convex cuts with automatic UV-fitted cross-sections, with geometric fallback.

const ConcaveSlicer := preload("res://addons/concave_mesh_slicer/concave_mesh_slicer.gd")
const EPS: float = 0.00001


class CutFace:
	var v0: Vector3
	var v1: Vector3
	var v2: Vector3
	var n0: Vector3
	var n1: Vector3
	var n2: Vector3
	var uv0: Vector2
	var uv1: Vector2
	var uv2: Vector2
	var has_normals: bool = false
	var has_uvs: bool = false

	func _init(p0: Vector3, p1: Vector3, p2: Vector3) -> void:
		v0 = p0
		v1 = p1
		v2 = p2

	func sub_face(a: Vector3, b: Vector3, c: Vector3) -> CutFace:
		# Preserve original triangle winding direction
		var orig_cross: Vector3 = (v1 - v0).cross(v2 - v0)
		var new_cross: Vector3 = (b - a).cross(c - a)
		var flip: bool = orig_cross.length_squared() > 1e-10 and new_cross.length_squared() > 1e-10 and orig_cross.dot(new_cross) < 0.0
		var pa: Vector3 = a
		var pb: Vector3 = c if flip else b
		var pc: Vector3 = b if flip else c

		var f := CutFace.new(pa, pb, pc)
		f.has_normals = has_normals
		f.has_uvs = has_uvs
		if has_normals or has_uvs:
			var ba := _barycentric(pa)
			var bb := _barycentric(pb)
			var bc := _barycentric(pc)
			if has_normals:
				f.n0 = (n0 * ba.x + n1 * ba.y + n2 * ba.z).normalized()
				f.n1 = (n0 * bb.x + n1 * bb.y + n2 * bb.z).normalized()
				f.n2 = (n0 * bc.x + n1 * bc.y + n2 * bc.z).normalized()
			if has_uvs:
				f.uv0 = uv0 * ba.x + uv1 * ba.y + uv2 * ba.z
				f.uv1 = uv0 * bb.x + uv1 * bb.y + uv2 * bb.z
				f.uv2 = uv0 * bc.x + uv1 * bc.y + uv2 * bc.z
		return f

	func _barycentric(p: Vector3) -> Vector3:
		var edge0 := v1 - v0
		var edge1 := v2 - v0
		var edge2 := p - v0
		var d00 := edge0.dot(edge0)
		var d01 := edge0.dot(edge1)
		var d11 := edge1.dot(edge1)
		var d20 := edge2.dot(edge0)
		var d21 := edge2.dot(edge1)
		var denom := d00 * d11 - d01 * d01
		if absf(denom) < 1e-10:
			return Vector3(1.0, 0.0, 0.0)
		var v := (d11 * d20 - d01 * d21) / denom
		var w := (d00 * d21 - d01 * d20) / denom
		var u := 1.0 - v - w
		return Vector3(u, v, w)


static func slice_node_hierarchy(src_root: Node3D, world_plane: Plane, cross_mat: Material) -> Dictionary:
	## Slices all sliceable MeshInstance3D nodes under src_root along world_plane.
	## Returns {"upper": Node3D, "lower": Node3D, "sliced": bool}.
	var upper_root := Node3D.new()
	var lower_root := Node3D.new()
	var any_sliced: bool = false

	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(src_root, meshes)
	if meshes.is_empty():
		return {"upper": upper_root, "lower": lower_root, "sliced": false}

	var inv_root: Transform3D = src_root.global_transform.affine_inverse()
	for mi in meshes:
		if mi.mesh == null:
			continue
		var rel_xform: Transform3D = inv_root * mi.global_transform
		var local_plane: Plane = _world_plane_to_local(world_plane, mi.global_transform)
		var eff_cross_mat: Material = cross_mat if cross_mat != null else _get_default_mat(mi)
		var outer_mat: Material = mi.material_override if mi.material_override != null else _get_default_mat(mi)

		# Primary: CSG ConcaveMeshSlicer (clean solid caps with fitted UVs)
		var slice_xf := _plane_to_slice_transform(local_plane)
		var csg_halves: Array[ArrayMesh] = ConcaveSlicer.slice_mesh(slice_xf, mi.mesh, eff_cross_mat, outer_mat)
		var u_mesh: Mesh = null
		var l_mesh: Mesh = null
		var did_slice: bool = false
		if csg_halves.size() == 2:
			l_mesh = csg_halves[0] # SUBTRACTION removes z >= 0 -> leaves -normal (lower)
			u_mesh = csg_halves[1] # INTERSECTION keeps z >= 0 -> leaves +normal (upper)
			did_slice = true
		else:
			var res: Dictionary = slice_by_plane(mi.mesh, local_plane, eff_cross_mat, mi.material_override)
			if bool(res.get("sliced", false)):
				u_mesh = res["upper_mesh"]
				l_mesh = res["lower_mesh"]
				did_slice = true

		if did_slice:
			any_sliced = true
			if u_mesh != null and u_mesh.get_surface_count() > 0:
				var umi := MeshInstance3D.new()
				umi.mesh = u_mesh
				umi.transform = rel_xform
				upper_root.add_child(umi)
			if l_mesh != null and l_mesh.get_surface_count() > 0:
				var lmi := MeshInstance3D.new()
				lmi.mesh = l_mesh
				lmi.transform = rel_xform
				lower_root.add_child(lmi)
		else:
			# Uncut mesh (or missed plane): keep on whichever side its origin sits on
			var side_dist: float = local_plane.distance_to(Vector3.ZERO)
			var dup := MeshInstance3D.new()
			dup.mesh = mi.mesh
			dup.transform = rel_xform
			dup.material_override = mi.material_override
			if mi.has_meta("non_sliceable"):
				dup.set_meta("non_sliceable", true)
				lower_root.add_child(dup)
			elif side_dist >= 0.0:
				upper_root.add_child(dup)
			else:
				lower_root.add_child(dup)

	return {"upper": upper_root, "lower": lower_root, "sliced": any_sliced}


static func _plane_to_slice_transform(p: Plane) -> Transform3D:
	var z_axis: Vector3 = p.normal.normalized()
	var up_ref: Vector3 = Vector3.UP if absf(z_axis.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
	var x_axis: Vector3 = up_ref.cross(z_axis).normalized()
	var y_axis: Vector3 = z_axis.cross(x_axis).normalized()
	var origin: Vector3 = z_axis * p.d
	return Transform3D(Basis(x_axis, y_axis, z_axis), origin)


static func _collect_meshes(node: Node, out: Array[MeshInstance3D]) -> void:
	if node == null:
		return
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.visible and mi.mesh != null:
			if not mi.has_meta("non_sliceable"):
				out.append(mi)
	for c in node.get_children():
		_collect_meshes(c, out)


static func _get_default_mat(mi: MeshInstance3D) -> Material:
	if mi.material_override != null:
		return mi.material_override
	if mi.mesh != null and mi.mesh.get_surface_count() > 0:
		return mi.mesh.surface_get_material(0)
	return null


static func _world_plane_to_local(world_plane: Plane, node_xform: Transform3D) -> Plane:
	var origin_w: Vector3 = world_plane.normal * world_plane.d
	var origin_l: Vector3 = node_xform.affine_inverse() * origin_w
	var normal_l: Vector3 = (node_xform.basis.transposed() * world_plane.normal).normalized()
	return Plane(normal_l, normal_l.dot(origin_l))


static func slice_by_plane(mesh: Mesh, plane: Plane, cross_section_mat: Material, outer_mat_override: Material = null) -> Dictionary:
	if mesh == null:
		return {"sliced": false}

	var upper_surfs: Array[Dictionary] = []
	var lower_surfs: Array[Dictionary] = []
	var intersection_pts: Array[Vector3] = []

	if mesh is PrimitiveMesh:
		var pm := mesh as PrimitiveMesh
		var mat: Material = outer_mat_override if outer_mat_override != null else pm.material
		var faces: Array[CutFace] = _faces_from_arrays(pm.get_mesh_arrays())
		var u_faces: Array[CutFace] = []
		var l_faces: Array[CutFace] = []
		for f in faces:
			_split_face_by_plane(plane, f, u_faces, l_faces, intersection_pts)
		if not u_faces.is_empty():
			upper_surfs.append({"faces": u_faces, "mat": mat})
		if not l_faces.is_empty():
			lower_surfs.append({"faces": l_faces, "mat": mat})
	else:
		var surf_count: int = mesh.get_surface_count()
		for s_idx in range(surf_count):
			if mesh is ArrayMesh and (mesh as ArrayMesh).surface_get_primitive_type(s_idx) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			var mat: Material = outer_mat_override if outer_mat_override != null else mesh.surface_get_material(s_idx)
			var faces: Array[CutFace] = _faces_from_arrays(mesh.surface_get_arrays(s_idx))
			var u_faces: Array[CutFace] = []
			var l_faces: Array[CutFace] = []
			for f in faces:
				_split_face_by_plane(plane, f, u_faces, l_faces, intersection_pts)
			if not u_faces.is_empty():
				upper_surfs.append({"faces": u_faces, "mat": mat})
			if not l_faces.is_empty():
				lower_surfs.append({"faces": l_faces, "mat": mat})

	if intersection_pts.size() < 3:
		return {"sliced": false}

	var cap_faces: Array[CutFace] = _monotone_chain_caps(intersection_pts, plane.normal)
	var upper_mesh := ArrayMesh.new()
	var lower_mesh := ArrayMesh.new()

	for us in upper_surfs:
		_add_faces_surface(upper_mesh, us["faces"], us["mat"])
	for ls in lower_surfs:
		_add_faces_surface(lower_mesh, ls["faces"], ls["mat"])

	var cap_mat: Material = cross_section_mat
	if cap_mat == null:
		cap_mat = outer_mat_override if outer_mat_override != null else (mesh.surface_get_material(0) if mesh.get_surface_count() > 0 else null)

	if not cap_faces.is_empty():
		# Upper half cap faces point DOWN (-plane.normal); lower half cap faces point UP (+plane.normal)
		var u_caps: Array[CutFace] = []
		for cf in cap_faces:
			var f := CutFace.new(cf.v0, cf.v2, cf.v1)
			f.has_normals = true
			f.n0 = -plane.normal
			f.n1 = -plane.normal
			f.n2 = -plane.normal
			f.has_uvs = true
			f.uv0 = cf.uv0
			f.uv1 = cf.uv2
			f.uv2 = cf.uv1
			u_caps.append(f)
		_add_faces_surface(upper_mesh, u_caps, cap_mat)
		_add_faces_surface(lower_mesh, cap_faces, cap_mat)

	return {"upper_mesh": upper_mesh, "lower_mesh": lower_mesh, "sliced": true}


static func _faces_from_arrays(arrays: Array) -> Array[CutFace]:
	var out: Array[CutFace] = []
	if arrays.is_empty() or arrays[Mesh.ARRAY_VERTEX] == null:
		return out
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var has_n: bool = arrays[Mesh.ARRAY_NORMAL] != null and (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array).size() == verts.size()
	var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if has_n else PackedVector3Array()
	var has_uv: bool = arrays[Mesh.ARRAY_TEX_UV] != null and (arrays[Mesh.ARRAY_TEX_UV] as PackedVector2Array).size() == verts.size()
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if has_uv else PackedVector2Array()

	var indices: PackedInt32Array
	if arrays[Mesh.ARRAY_INDEX] != null:
		indices = arrays[Mesh.ARRAY_INDEX]
	else:
		indices.resize(verts.size())
		for i in range(verts.size()):
			indices[i] = i

	var tri_count: int = indices.size() / 3
	for t in range(tri_count):
		var i0: int = indices[t * 3]
		var i1: int = indices[t * 3 + 1]
		var i2: int = indices[t * 3 + 2]
		var f := CutFace.new(verts[i0], verts[i1], verts[i2])
		if has_n:
			f.has_normals = true
			f.n0 = norms[i0]
			f.n1 = norms[i1]
			f.n2 = norms[i2]
		if has_uv:
			f.has_uvs = true
			f.uv0 = uvs[i0]
			f.uv1 = uvs[i1]
			f.uv2 = uvs[i2]
		out.append(f)
	return out


static func _side_of(plane: Plane, p: Vector3) -> int:
	var d: float = plane.distance_to(p)
	if d > EPS:
		return 1 # OVER
	elif d < -EPS:
		return -1 # UNDER
	return 0 # ON


static func _line_intersects(plane: Plane, a: Vector3, b: Vector3) -> Variant:
	var ab: Vector3 = b - a
	var denom: float = plane.normal.dot(ab)
	if absf(denom) < 1e-8:
		return null
	var t: float = (plane.d - plane.normal.dot(a)) / denom
	if t >= -EPS and t <= 1.0 + EPS:
		return a + clampf(t, 0.0, 1.0) * ab
	return null


static func _split_face_by_plane(
	plane: Plane,
	face: CutFace,
	upper_faces: Array[CutFace],
	lower_faces: Array[CutFace],
	intersection_pts: Array[Vector3]
) -> void:
	var s0: int = _side_of(plane, face.v0)
	var s1: int = _side_of(plane, face.v1)
	var s2: int = _side_of(plane, face.v2)

	var above: Array[Vector3] = []
	var below: Array[Vector3] = []
	var on_pts: Array[Vector3] = []
	for pair in [[s0, face.v0], [s1, face.v1], [s2, face.v2]]:
		var s: int = int(pair[0])
		var pt: Vector3 = pair[1]
		if s > 0:
			above.append(pt)
		elif s < 0:
			below.append(pt)
		else:
			on_pts.append(pt)

	# 1. All on one side (or all on plane)
	if above.size() == 3:
		upper_faces.append(face)
		return
	if below.size() == 3:
		lower_faces.append(face)
		return
	if on_pts.size() == 3:
		intersection_pts.append(face.v0)
		intersection_pts.append(face.v1)
		intersection_pts.append(face.v2)
		return

	# 2. Two points on plane -> whole face lies on above or below side
	if on_pts.size() == 2:
		if above.size() == 1:
			upper_faces.append(face)
		else:
			lower_faces.append(face)
		return

	# 3. One point on plane and other two on same side -> pointed_away
	if on_pts.size() == 1:
		if above.size() == 2:
			upper_faces.append(face)
			return
		elif below.size() == 2:
			lower_faces.append(face)
			return
		# 4. One point on plane, one above, one below -> split in half
		var ip = _line_intersects(plane, above[0], below[0])
		if ip == null:
			return
		var intersect_pt: Vector3 = ip
		intersection_pts.append(on_pts[0])
		intersection_pts.append(intersect_pt)
		var f_up: CutFace
		var f_lo: CutFace
		var on_v: Vector3 = on_pts[0]
		if on_v.is_equal_approx(face.v0):
			f_up = face.sub_face(face.v0, face.v1, intersect_pt)
			f_lo = face.sub_face(face.v0, intersect_pt, face.v2)
		elif on_v.is_equal_approx(face.v1):
			f_up = face.sub_face(face.v1, face.v2, intersect_pt)
			f_lo = face.sub_face(face.v1, intersect_pt, face.v0)
		else:
			f_up = face.sub_face(face.v2, face.v0, intersect_pt)
			f_lo = face.sub_face(face.v2, intersect_pt, face.v1)
		if _face_centroid_side(plane, f_up) >= 0.0:
			upper_faces.append(f_up)
			lower_faces.append(f_lo)
		else:
			upper_faces.append(f_lo)
			lower_faces.append(f_up)
		return

	# 5. Full split: two points on one side, one lone point on opposite side
	var two_above: bool = (above.size() == 2)
	var same1: Vector3 = above[0] if two_above else below[0]
	var same2: Vector3 = above[1] if two_above else below[1]
	var lone: Vector3 = below[0] if two_above else above[0]

	var ip1 = _line_intersects(plane, same1, lone)
	var ip2 = _line_intersects(plane, same2, lone)
	if ip1 == null or ip2 == null:
		return
	var p_cut1: Vector3 = ip1
	var p_cut2: Vector3 = ip2

	var lone_tri: CutFace
	var same_tri_1: CutFace
	var same_tri_2: CutFace
	if lone.is_equal_approx(face.v0):
		lone_tri = face.sub_face(face.v0, p_cut1, p_cut2)
		same_tri_1 = face.sub_face(face.v1, p_cut2, p_cut1)
		same_tri_2 = face.sub_face(face.v2, p_cut2, face.v1)
	elif lone.is_equal_approx(face.v1):
		lone_tri = face.sub_face(face.v1, p_cut2, p_cut1)
		same_tri_1 = face.sub_face(face.v2, p_cut1, p_cut2)
		same_tri_2 = face.sub_face(face.v0, p_cut1, face.v2)
	else:
		lone_tri = face.sub_face(face.v2, p_cut1, p_cut2)
		same_tri_1 = face.sub_face(face.v0, p_cut2, p_cut1)
		same_tri_2 = face.sub_face(face.v1, p_cut2, face.v0)

	if two_above:
		upper_faces.append(same_tri_1)
		upper_faces.append(same_tri_2)
		lower_faces.append(lone_tri)
	else:
		lower_faces.append(same_tri_1)
		lower_faces.append(same_tri_2)
		upper_faces.append(lone_tri)

	intersection_pts.append(p_cut1)
	intersection_pts.append(p_cut2)


static func _face_centroid_side(plane: Plane, f: CutFace) -> float:
	return plane.distance_to((f.v0 + f.v1 + f.v2) / 3.0)


static func _monotone_chain_caps(pts: Array[Vector3], plane_normal: Vector3) -> Array[CutFace]:
	var result: Array[CutFace] = []
	if pts.size() < 3:
		return result

	# Deduplicate near-coincident points
	var unique: Array[Vector3] = []
	for p in pts:
		var dup: bool = false
		for u_pt in unique:
			if p.distance_squared_to(u_pt) < 1e-8:
				dup = true
				break
		if not dup:
			unique.append(p)
	if unique.size() < 3:
		return result

	var u_axis: Vector3 = plane_normal.cross(Vector3(0.0, 1.0, 0.0))
	if u_axis.length_squared() < 1e-6:
		u_axis = plane_normal.cross(Vector3(0.0, 0.0, -1.0))
	u_axis = u_axis.normalized()
	var v_axis: Vector3 = u_axis.cross(plane_normal).normalized()

	var mapped: Array[Dictionary] = []
	var min_x: float = INF
	var max_x: float = -INF
	var min_y: float = INF
	var max_y: float = -INF
	for p in unique:
		var m := Vector2(p.dot(u_axis), p.dot(v_axis))
		min_x = minf(min_x, m.x)
		max_x = maxf(max_x, m.x)
		min_y = minf(min_y, m.y)
		max_y = maxf(max_y, m.y)
		mapped.append({"orig": p, "m": m})

	mapped.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ma: Vector2 = a["m"]
		var mb: Vector2 = b["m"]
		if not is_equal_approx(ma.x, mb.x):
			return ma.x < mb.x
		return ma.y < mb.y
	)

	var hull: Array[Dictionary] = []
	for item in mapped:
		while hull.size() >= 2 and _tri_area_2d(hull[hull.size() - 2]["m"], hull[hull.size() - 1]["m"], item["m"]) <= 0.0:
			hull.pop_back()
		hull.append(item)

	var lower_len: int = hull.size() + 1
	for i in range(mapped.size() - 2, -1, -1):
		var item: Dictionary = mapped[i]
		while hull.size() >= lower_len and _tri_area_2d(hull[hull.size() - 2]["m"], hull[hull.size() - 1]["m"], item["m"]) <= 0.0:
			hull.pop_back()
		hull.append(item)

	if hull.size() > 1:
		hull.pop_back()
	if hull.size() < 3:
		return result

	var w: float = maxf(1e-5, max_x - min_x)
	var h: float = maxf(1e-5, max_y - min_y)
	var p0_d: Dictionary = hull[0]
	var uv0 := Vector2((p0_d["m"].x - min_x) / w, (p0_d["m"].y - min_y) / h)

	for i in range(1, hull.size() - 1):
		var pb_d: Dictionary = hull[i]
		var pc_d: Dictionary = hull[i + 1]
		var pa: Vector3 = p0_d["orig"]
		var pb: Vector3 = pb_d["orig"]
		var pc: Vector3 = pc_d["orig"]
		var uvb := Vector2((pb_d["m"].x - min_x) / w, (pb_d["m"].y - min_y) / h)
		var uvc := Vector2((pc_d["m"].x - min_x) / w, (pc_d["m"].y - min_y) / h)

		# Ensure winding normal matches +plane_normal
		var fn: Vector3 = (pb - pa).cross(pc - pa)
		var flip: bool = fn.dot(plane_normal) < 0.0
		var face := CutFace.new(pa, pc if flip else pb, pb if flip else pc)
		face.has_normals = true
		face.n0 = plane_normal
		face.n1 = plane_normal
		face.n2 = plane_normal
		face.has_uvs = true
		face.uv0 = uv0
		face.uv1 = uvc if flip else uvb
		face.uv2 = uvb if flip else uvc
		result.append(face)

	return result


static func _tri_area_2d(a: Vector2, b: Vector2, c: Vector2) -> float:
	return (a.x - b.x) * (b.y - c.y) - (b.x - c.x) * (a.y - b.y)


static func _add_faces_surface(mesh: ArrayMesh, faces: Array[CutFace], mat: Material) -> void:
	if faces.is_empty():
		return
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var use_n: bool = faces[0].has_normals
	var use_uv: bool = faces[0].has_uvs
	var n_pts: int = faces.size() * 3
	verts.resize(n_pts)
	if use_n:
		norms.resize(n_pts)
	if use_uv:
		uvs.resize(n_pts)

	for i in range(faces.size()):
		var f: CutFace = faces[i]
		if (f.v1 - f.v0).cross(f.v2 - f.v0).length_squared() < 1e-11:
			continue
		var base: int = i * 3
		verts[base] = f.v0
		verts[base + 1] = f.v1
		verts[base + 2] = f.v2
		if use_n:
			norms[base] = f.n0
			norms[base + 1] = f.n1
			norms[base + 2] = f.n2
		if use_uv:
			uvs[base] = f.uv0
			uvs[base + 1] = f.uv1
			uvs[base + 2] = f.uv2

	# Compact if degenerate triangles were skipped
	var valid_verts := PackedVector3Array()
	var valid_norms := PackedVector3Array()
	var valid_uvs := PackedVector2Array()
	for i in range(faces.size()):
		var f2: CutFace = faces[i]
		if (f2.v1 - f2.v0).cross(f2.v2 - f2.v0).length_squared() < 1e-11:
			continue
		valid_verts.append(f2.v0); valid_verts.append(f2.v1); valid_verts.append(f2.v2)
		if use_n:
			valid_norms.append(f2.n0); valid_norms.append(f2.n1); valid_norms.append(f2.n2)
		if use_uv:
			valid_uvs.append(f2.uv0); valid_uvs.append(f2.uv1); valid_uvs.append(f2.uv2)

	if valid_verts.is_empty():
		return

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = valid_verts
	if use_n:
		arrays[Mesh.ARRAY_NORMAL] = valid_norms
	if use_uv:
		arrays[Mesh.ARRAY_TEX_UV] = valid_uvs

	var idx: int = mesh.get_surface_count()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if mat != null:
		mesh.surface_set_material(idx, mat)


static func build_piece_collision_shape(piece_root: Node3D) -> Shape3D:
	var pts := PackedVector3Array()
	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(piece_root, meshes)
	var inv_root := piece_root.transform.affine_inverse()
	for mi in meshes:
		if mi.mesh == null:
			continue
		var xf := inv_root * mi.transform
		for s in range(mi.mesh.get_surface_count()):
			var arr := mi.mesh.surface_get_arrays(s)
			if arr.size() > Mesh.ARRAY_VERTEX and arr[Mesh.ARRAY_VERTEX] != null:
				var va: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var step: int = maxi(1, va.size() / 48)
				for k in range(0, va.size(), step):
					pts.append(xf * va[k])
	if pts.size() >= 8:
		var conv := ConvexPolygonShape3D.new()
		conv.points = pts
		return conv
	var fallback := BoxShape3D.new()
	fallback.size = Vector3(0.032, 0.024, 0.032)
	return fallback


static var _cross_tex_cache: Dictionary = {}


static func make_cross_section_material(ingredient_id: String, base_col: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.roughness = 0.28 if ingredient_id in ["tomato", "lemon", "yellow-onion", "lamb-chunks"] else 0.48
	mat.metallic = 0.02
	mat.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX

	if _cross_tex_cache.has(ingredient_id):
		mat.albedo_texture = _cross_tex_cache[ingredient_id] as Texture2D
		return mat

	var sz: int = 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half: float = float(sz - 1) * 0.5
	for y in range(sz):
		for x in range(sz):
			var nx: float = (float(x) - half) / half
			var ny: float = (float(y) - half) / half
			var r: float = sqrt(nx * nx + ny * ny)
			var ang: float = atan2(ny, nx)
			var col: Color = base_col
			match ingredient_id:
				"yellow-onion":
					# Realistic concentric papery-cream onion rings
					var ring_wave: float = sin(r * 34.0) * 0.5 + 0.5
					var ring_line: float = smoothstep_val(0.82, 0.98, ring_wave)
					col = Color("#FAF3D8").lerp(Color("#DFBE6B"), ring_line * 0.85)
					if r < 0.14:
						col = Color("#EFE2A8")
					elif r > 0.90:
						col = Color("#C98932")
				"tomato":
					# Juicy tomato flesh + radial seed locules + pale seeds
					var seg: float = absf(sin(ang * 2.5))
					var in_pocket: bool = (r > 0.24 and r < 0.72 and seg > 0.42)
					col = Color("#DC412E") if not in_pocket else Color("#A82218")
					if in_pocket and sin(r * 28.0) > 0.55 and cos(ang * 10.0) > 0.45:
						col = Color("#F5D882")
					elif r < 0.18:
						col = Color("#ED8A68")
				"lemon":
					# Crisp radial citrus segments with pith rind
					if r > 0.86:
						col = Color("#E8C838")
					elif r > 0.76:
						col = Color("#FAF6E4")
					else:
						var spoke: float = absf(sin(ang * 4.0))
						col = Color("#FAF5DB") if (spoke < 0.11 or r < 0.10) else Color("#F5DC4A").lerp(Color("#FFF28C"), sin(r * 16.0) * 0.25 + 0.25)
				"lamb-chunks":
					# Ruby meat fibers + white marbling veins
					var vein: float = smoothstep_val(0.76, 0.95, sin(nx * 14.0 + ny * 9.0) * cos(ny * 17.0 - nx * 6.0))
					col = Color("#8D221D").lerp(Color("#E5BBB2"), vein * 0.75)
				"potato":
					var starch: float = sin(r * 18.0) * 0.04
					col = Color("#F4E7BC").lerp(Color("#BC9454"), smoothstep_val(0.86, 1.0, r))
					col = col.lightened(maxf(0.0, starch))
				_:
					var grain: float = sin(r * 22.0) * 0.08
					col = base_col.lightened(0.24 + grain)
			img.set_pixel(x, y, col)

	var tex := ImageTexture.create_from_image(img)
	_cross_tex_cache[ingredient_id] = tex
	mat.albedo_texture = tex
	return mat


static func smoothstep_val(e0: float, e1: float, x: float) -> float:
	var t := clampf((x - e0) / maxf(0.0001, e1 - e0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)
