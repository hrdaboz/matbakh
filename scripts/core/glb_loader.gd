class_name GlbLoader
extends RefCounted
## Loads GLB models from res://assets/models/*.glb (using Godot's imported PackedScene
## or runtime GLTFDocument fallback if running unimported) and normalizes scale & pivot
## so the bottom center rests cleanly at local Y = 0.0.


static func load_normalized_model(glb_path: String, target_max_size: float, rotate_y: float = 0.0, target_height: float = -1.0) -> Node3D:
	var instance: Node3D = null

	if ResourceLoader.exists(glb_path):
		var res := ResourceLoader.load(glb_path)
		if res is PackedScene:
			instance = (res as PackedScene).instantiate() as Node3D

	if instance == null:
		# Fallback: load directly from res:// bytes via GLTFDocument (works inside Android APK packs too)
		if FileAccess.file_exists(glb_path):
			var bytes := FileAccess.get_file_as_bytes(glb_path)
			if not bytes.is_empty():
				var gltf_doc := GLTFDocument.new()
				var gltf_state := GLTFState.new()
				var err: int = gltf_doc.append_from_buffer(bytes, glb_path.get_base_dir(), gltf_state)
				if err == OK:
					instance = gltf_doc.generate_scene(gltf_state) as Node3D

	if instance == null:
		var fallback := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3.ONE * minf(0.12, target_max_size)
		fallback.mesh = box
		fallback.position.y = box.size.y * 0.5
		return fallback

	var wrapper := Node3D.new()
	wrapper.name = "NormalizedModel"
	wrapper.add_child(instance)
	if absf(rotate_y) > 0.0001:
		instance.rotation.y = rotate_y

	var bounds: AABB = _compute_visual_aabb(instance, Transform3D.IDENTITY)
	if bounds.size.length() > 0.0001:
		var scale_factor: float = 1.0
		if target_height > 0.0 and bounds.size.y > 0.0001:
			scale_factor = target_height / bounds.size.y
		else:
			var max_axis: float = maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z))
			if max_axis > 0.0001:
				scale_factor = target_max_size / max_axis
		instance.scale = Vector3.ONE * scale_factor

		# Recompute bounds after scale to seat bottom center exactly at (0, 0, 0)
		var scaled_bounds: AABB = _compute_visual_aabb(instance, instance.transform)
		var center: Vector3 = scaled_bounds.get_center()
		instance.position -= Vector3(center.x, scaled_bounds.position.y, center.z)

	if not ("lantern" in glb_path):
		_enforce_opaque_materials(wrapper)
	return wrapper


static func _enforce_opaque_materials(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.material_override is BaseMaterial3D:
			var bm := mi.material_override as BaseMaterial3D
			bm.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
			bm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
		if mi.mesh != null:
			for s in range(mi.mesh.get_surface_count()):
				var sm := mi.mesh.surface_get_material(s)
				if sm is BaseMaterial3D:
					var bsm := sm as BaseMaterial3D
					bsm.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
					bsm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
	for c in node.get_children():
		_enforce_opaque_materials(c)


static func load_pbr_material(slug: String, tint: Color = Color.WHITE, uv_scale: Vector2 = Vector2.ONE, roughness_bias: float = 1.0, metallic: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = clampf(roughness_bias, 0.05, 1.0)
	mat.metallic = metallic
	mat.uv1_scale = Vector3(uv_scale.x, uv_scale.y, 1.0)

	var base_dir := "res://assets/textures/%s" % slug
	var diff := _load_texture("%s/diffuse.jpg" % base_dir)
	var norm := _load_texture("%s/normal.jpg" % base_dir)
	var rough := _load_texture("%s/roughness.jpg" % base_dir)

	if diff != null:
		mat.albedo_texture = diff
	if norm != null:
		mat.normal_enabled = true
		mat.normal_texture = norm
		mat.normal_scale = 0.45
	if rough != null:
		mat.roughness_texture = rough
		mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED

	return mat


static func _load_texture(tex_path: String) -> Texture2D:
	if ResourceLoader.exists(tex_path):
		var res := ResourceLoader.load(tex_path)
		if res is Texture2D:
			return res as Texture2D
	if FileAccess.file_exists(tex_path):
		var bytes := FileAccess.get_file_as_bytes(tex_path)
		if not bytes.is_empty():
			var img := Image.new()
			var lower := tex_path.to_lower()
			var err := ERR_FILE_UNRECOGNIZED
			if lower.ends_with(".jpg") or lower.ends_with(".jpeg"):
				err = img.load_jpg_from_buffer(bytes)
			elif lower.ends_with(".png"):
				err = img.load_png_from_buffer(bytes)
			elif lower.ends_with(".webp"):
				err = img.load_webp_from_buffer(bytes)
			if err == OK and not img.is_empty():
				img.generate_mipmaps()
				return ImageTexture.create_from_image(img)
	return null


static func _compute_visual_aabb(node: Node, parent_xform: Transform3D) -> AABB:
	var xform: Transform3D = parent_xform
	if node is Node3D:
		xform = parent_xform * (node as Node3D).transform

	var combined := AABB()
	var has_aabb: bool = false

	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			var local_aabb: AABB = mi.mesh.get_aabb()
			var transformed: AABB = xform * local_aabb
			combined = transformed
			has_aabb = true

	for child in node.get_children():
		var child_aabb: AABB = _compute_visual_aabb(child, xform)
		if child_aabb.size.length() > 0.0001:
			if has_aabb:
				combined = combined.merge(child_aabb)
			else:
				combined = child_aabb
				has_aabb = true

	return combined


static func split_model_lid_by_height(model_wrapper: Node3D, split_ratio: float) -> Dictionary:
	## Splits MeshInstance3D surfaces horizontally by local height ratio so closed GLB pots
	## cleanly separate into body + lid without creating duplicate procedural lids.
	var bounds := _compute_visual_aabb(model_wrapper, Transform3D.IDENTITY)
	if bounds.size.y <= 0.001:
		return {"body": model_wrapper, "lid": null}

	var split_y: float = bounds.position.y + bounds.size.y * split_ratio
	var body_root := Node3D.new()
	body_root.name = "PotBody"
	var lid_root := Node3D.new()
	lid_root.name = "PotLid"
	var lid_tris := 0

	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(model_wrapper, meshes)

	for mi in meshes:
		if mi.mesh == null:
			continue
		var rel_xform: Transform3D = _relative_transform(model_wrapper, mi)
		for s_idx in range(mi.mesh.get_surface_count()):
			var mat: Material = mi.get_active_material(s_idx)
			var mdt := MeshDataTool.new()
			var arr_mesh := ArrayMesh.new()
			var arrays := mi.mesh.surface_get_arrays(s_idx)
			arr_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			if mdt.create_from_surface(arr_mesh, 0) != OK:
				continue

			var body_st := SurfaceTool.new()
			body_st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var lid_st := SurfaceTool.new()
			lid_st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var b_count := 0
			var l_count := 0

			for f in range(mdt.get_face_count()):
				var v0 := mdt.get_face_vertex(f, 0)
				var v1 := mdt.get_face_vertex(f, 1)
				var v2 := mdt.get_face_vertex(f, 2)
				var p0 := rel_xform * mdt.get_vertex(v0)
				var p1 := rel_xform * mdt.get_vertex(v1)
				var p2 := rel_xform * mdt.get_vertex(v2)
				var max_y: float = maxf(p0.y, maxf(p1.y, p2.y))
				var target_st: SurfaceTool = lid_st if max_y >= split_y else body_st
				if max_y >= split_y:
					l_count += 1
				else:
					b_count += 1
				for vi in [v0, v1, v2]:
					target_st.set_normal(rel_xform.basis * mdt.get_vertex_normal(vi))
					target_st.set_uv(mdt.get_vertex_uv(vi))
					target_st.add_vertex(rel_xform * mdt.get_vertex(vi))

			if b_count > 0:
				var b_mi := MeshInstance3D.new()
				b_mi.mesh = body_st.commit()
				if mat is BaseMaterial3D:
					(mat as BaseMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
					(mat as BaseMaterial3D).depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
				b_mi.material_override = mat
				body_root.add_child(b_mi)
			if l_count > 0:
				lid_tris += l_count
				var l_mi := MeshInstance3D.new()
				l_mi.mesh = lid_st.commit()
				l_mi.material_override = mat
				lid_root.add_child(l_mi)

	if lid_tris == 0:
		return {"body": model_wrapper, "lid": null}
	model_wrapper.queue_free()
	return {"body": body_root, "lid": lid_root}


static func _collect_meshes(node: Node, out: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		out.append(node as MeshInstance3D)
	for c in node.get_children():
		_collect_meshes(c, out)


static func _relative_transform(ancestor: Node3D, node: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var cur: Node = node
	while cur != null and cur != ancestor:
		if cur is Node3D:
			xf = (cur as Node3D).transform * xf
		cur = cur.get_parent()
	return xf
