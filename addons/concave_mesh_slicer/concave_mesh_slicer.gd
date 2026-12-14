## Godot 4 Concave Mesh Slicer (MIT, PiCode9560) — adapted for MATBAKH
## Uses Godot's native CSGCombiner3D boolean subtraction & intersection to slice
## closed convex and concave meshes cleanly with automatic cross-section caps and UV fitting.
class_name ConcaveMeshSlicer
extends Node


static func slice_mesh(slice_transform: Transform3D, mesh: Mesh, cross_section_material: Material = null, outer_mat_override: Material = null) -> Array[ArrayMesh]:
	var empty_res: Array[ArrayMesh] = []
	if mesh == null:
		return empty_res

	var root_win := (Engine.get_main_loop() as SceneTree).root
	if root_win == null:
		return empty_res

	# Ensure mesh is an ArrayMesh with material baked on its surface so CSG preserves outer skin material
	var src_mesh := _prepare_source_array_mesh(mesh, outer_mat_override)
	var faces: PackedVector3Array = src_mesh.get_faces()
	if faces.size() < 9:
		return empty_res

	var combiner := CSGCombiner3D.new()
	var obj_csg := CSGMesh3D.new()
	obj_csg.mesh = src_mesh

	var slicer_csg := CSGMesh3D.new()
	var box := BoxMesh.new()
	box.material = cross_section_material
	slicer_csg.mesh = box

	root_win.add_child(combiner)
	combiner.add_child(obj_csg)
	combiner.add_child(slicer_csg)
	slicer_csg.transform = slice_transform

	var max_at := Vector3(-INF, -INF, -INF)
	var min_at := Vector3(INF, INF, INF)
	for v: Vector3 in faces:
		var lv: Vector3 = slicer_csg.to_local(v)
		max_at = max_at.max(lv)
		min_at = min_at.min(lv)

	# Check if slicing plane (local Z = 0) actually intersects the mesh bounds
	if min_at.z >= -0.002 or max_at.z <= 0.002:
		combiner.get_parent().remove_child(combiner)
		combiner.queue_free()
		return empty_res

	# Tight wrapper with small safety margin
	max_at += Vector3(0.025, 0.025, 0.025)
	min_at -= Vector3(0.025, 0.025, 0.025)
	min_at.z = 0.0
	slicer_csg.position = slicer_csg.to_global((max_at + min_at) * 0.5)
	box.size = (max_at - min_at).max(Vector3(0.01, 0.01, 0.01))

	var out_mesh: ArrayMesh = null
	var out_mesh2: ArrayMesh = null

	slicer_csg.operation = CSGShape3D.OPERATION_SUBTRACTION
	combiner._update_shape()
	var meshes1: Array = combiner.get_meshes()
	if meshes1.size() >= 2 and meshes1[1] is ArrayMesh:
		out_mesh = _remap_cap_uvs(meshes1[1] as ArrayMesh, slice_transform, cross_section_material)

	slicer_csg.operation = CSGShape3D.OPERATION_INTERSECTION
	combiner._update_shape()
	var meshes2: Array = combiner.get_meshes()
	if meshes2.size() >= 2 and meshes2[1] is ArrayMesh:
		out_mesh2 = _remap_cap_uvs(meshes2[1] as ArrayMesh, slice_transform, cross_section_material)

	combiner.get_parent().remove_child(combiner)
	combiner.queue_free()

	if out_mesh == null or out_mesh2 == null:
		return empty_res
	if out_mesh.get_faces().size() < 9 or out_mesh2.get_faces().size() < 9:
		return empty_res

	return [out_mesh, out_mesh2]


static func _prepare_source_array_mesh(mesh: Mesh, outer_mat_override: Material) -> ArrayMesh:
	var am := ArrayMesh.new()
	if mesh is PrimitiveMesh:
		var pm := mesh as PrimitiveMesh
		var arrays := pm.get_mesh_arrays()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var m: Material = outer_mat_override if outer_mat_override != null else pm.material
		if m != null:
			am.surface_set_material(0, m)
		return am

	for s_idx in range(mesh.get_surface_count()):
		if mesh is ArrayMesh and (mesh as ArrayMesh).surface_get_primitive_type(s_idx) != Mesh.PRIMITIVE_TRIANGLES:
			continue
		var arrays := mesh.surface_get_arrays(s_idx)
		if arrays.is_empty() or arrays[Mesh.ARRAY_VERTEX] == null:
			continue
		var idx: int = am.get_surface_count()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var m: Material = outer_mat_override if outer_mat_override != null else mesh.surface_get_material(s_idx)
		if m != null:
			am.surface_set_material(idx, m)
	return am


static func _remap_cap_uvs(am: ArrayMesh, slice_transform: Transform3D, cross_mat: Material) -> ArrayMesh:
	## Re-projects UVs on the CSG-generated cross-section surface so radial interior
	## textures (onion rings, tomato seeds, lemon segments) fit edge-to-edge cleanly.
	if cross_mat == null or am.get_surface_count() <= 1:
		return am

	var out := ArrayMesh.new()
	var inv_slice := slice_transform.affine_inverse()

	for s_idx in range(am.get_surface_count()):
		var mat: Material = am.surface_get_material(s_idx)
		var arrays := am.surface_get_arrays(s_idx)
		if arrays.is_empty() or arrays[Mesh.ARRAY_VERTEX] == null:
			continue

		if mat == cross_mat:
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
			uvs.resize(verts.size())
			var min_xy := Vector2(INF, INF)
			var max_xy := Vector2(-INF, -INF)
			var proj: Array[Vector2] = []
			proj.resize(verts.size())
			for i in range(verts.size()):
				var lv: Vector3 = inv_slice * verts[i]
				var p2 := Vector2(lv.x, lv.y)
				proj[i] = p2
				min_xy = min_xy.min(p2)
				max_xy = max_xy.max(p2)
			var span := (max_xy - min_xy).max(Vector2(0.001, 0.001))
			for i in range(verts.size()):
				uvs[i] = (proj[i] - min_xy) / span
			arrays[Mesh.ARRAY_TEX_UV] = uvs

		var new_idx: int = out.get_surface_count()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		if mat != null:
			out.surface_set_material(new_idx, mat)

	return out
