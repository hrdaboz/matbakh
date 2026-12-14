class_name DropZone
extends Area3D
## Area3D interaction trigger zone for cookware vessels, stove burners, cutting board,
## copper washing basin, and serving dish. Validates item compatibility & shows
## clean glowing placement indicators while holding an object.

@export var zone_id: String = ""
@export var zone_type: String = "cookware" # "cookware" | "burner_slot" | "cutting_board" | "washing_basin" | "serving_dish"
@export var target_vessel_id: String = ""
@export var burner_slot: String = ""
@export var snap_offset: Vector3 = Vector3(0.0, 0.04, 0.0)
@export var indicator_radius: float = 0.14

var _ring: MeshInstance3D = null


func _ready() -> void:
	collision_layer = 16 # layer 5 drop_zones
	collision_mask = 2 | 4 | 8
	monitoring = true
	monitorable = true
	_create_indicator()


func _create_indicator() -> void:
	_ring = MeshInstance3D.new()
	_ring.name = "DropIndicator"
	var torus := TorusMesh.new()
	torus.inner_radius = maxf(0.05, indicator_radius * 0.91)
	torus.outer_radius = indicator_radius
	torus.rings = 24
	torus.ring_segments = 6
	_ring.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.31, 0.88, 0.54, 0.68)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring.material_override = mat
	_ring.position = snap_offset
	_ring.visible = false
	add_child(_ring)


func show_indicator(active: bool, valid: bool = true) -> void:
	if _ring == null:
		return
	_ring.visible = active
	if _ring.material_override is StandardMaterial3D:
		(_ring.material_override as StandardMaterial3D).albedo_color = (
			Color(0.31, 0.88, 0.54, 0.85) if valid else Color(0.95, 0.35, 0.25, 0.85)
		)


func can_accept(item: InteractableItem) -> bool:
	if item == null:
		return false
	match zone_type:
		"cookware", "serving_dish":
			if item.kind in ["ingredient", "spice"]:
				return true
			if item.kind == "cookware" and zone_type == "serving_dish" and item.item_id != "serving-dish":
				return true
			if item.kind == "lid" and item.parent_vessel_id == target_vessel_id:
				return true
			return false
		"burner_slot":
			return item.kind == "cookware" and bool(RecipeDB.EQUIPMENT_SPECS.get(item.item_id, {}).get("is_heat_vessel", false))
		"cutting_board":
			return item.kind == "ingredient" and bool(RecipeDB.INGREDIENTS.get(item.ingredient_id, {}).get("cuttable", false))
		"washing_basin":
			# Allow ingredients, water jug, cookware (pots/pans/kettles), utensils, and lids inside the sink
			return item.kind in ["ingredient", "cookware", "utensil", "lid"]
	return false


func get_snap_position() -> Vector3:
	return global_position + snap_offset


func handle_drop(item: InteractableItem) -> bool:
	if not can_accept(item):
		return false

	match zone_type:
		"washing_basin":
			var tap_spot := Vector3(global_position.x, 0.85, global_position.z - 0.085)
			if item.utensil_type == "water-jug":
				item.liquid_remaining_ml = 1800.0
				CookingEffects.spawn_water_wash(get_tree().current_scene, tap_spot, false)
				SoundSynth.play_water_rinse(tap_spot)
				SimBus.emit_feedback("تمت تعبئة إبريق الماء من الصنبور (1800 مل)!", "success")
				item.teleport_kinematic(item.home_position + Vector3(0.0, 0.004, 0.0), item.home_rotation)
				item.end_grab(true)
				return true

			if item.kind in ["cookware", "utensil", "lid"]:
				# Seat pots, pans, kettles, and utensils cleanly on the recessed sink floor (Y = 0.749)
				var sink_floor_pos := Vector3(
					clampf(item.global_position.x, global_position.x - 0.14, global_position.x + 0.14),
					global_position.y - 0.150,
					clampf(item.global_position.z, global_position.z - 0.10, global_position.z + 0.10)
				)
				var flat_rot := Vector3(0.0, item.home_rotation.y, 0.0)
				item.teleport_kinematic(sink_floor_pos, flat_rot)
				item.end_grab(false)
				SimBus.emit_feedback("وُضع %s داخل الحوض." % item.display_name_ar, "info")
				return true

			CookingEffects.spawn_water_wash(get_tree().current_scene, tap_spot, item.ingredient_id == "basmati-rice")
			item.mark_washed()
			item.end_grab(false)
			# Brief natural rinse directly under the running faucet stream
			item.teleport_kinematic(Vector3(global_position.x, 0.85, global_position.z - 0.085), Vector3.ZERO)
			var tw := item.create_tween()
			tw.tween_interval(0.32)
			tw.tween_callback(func():
				if is_instance_valid(item) and not item.is_held:
					item.teleport_kinematic(item.home_position + Vector3(0.0, 0.004, 0.0), item.home_rotation)
					item.end_grab(true)
			)
			return true

		"cutting_board":
			item.end_grab(false) # Keep item rock-steady on board while swiping knife across it
			item.teleport_kinematic(get_snap_position(), Vector3.ZERO)
			item.is_on_cutting_board = true
			SimBus.emit_feedback("وُضع %s على اللوح. اسحب السكين فوقه ذهاباً وإياباً لتقطيعه!" % item.display_name_ar, "info")
			return true

		"burner_slot":
			item.end_grab(false) # Seat smoothly & stably on burner grate
			item.teleport_kinematic(global_position, Vector3.ZERO)
			SimBus.set_vessel_burner(item.item_id, burner_slot)
			SoundSynth.play_metal_clink()
			SimBus.emit_feedback("تم وضع %s على %s." % [item.display_name_ar, String(RecipeDB.BURNER_SLOTS[burner_slot]["label_ar"])], "success")
			return true

		"cookware", "serving_dish":
			if item.kind == "cookware" and zone_type == "serving_dish":
				var ok: bool = SimBus.transfer_vessel_contents(item.item_id, "serving-dish")
				if ok:
					CookingEffects.spawn_serve_glow(get_tree().current_scene, global_position)
				item.end_grab(false)
				item.teleport_kinematic(item.home_position, item.home_rotation)
				return ok
			elif item.kind == "lid":
				SimBus.toggle_vessel_lid(item.parent_vessel_id, 0)
				item.end_grab(false)
				# Snap lid neatly right on top of its pot (staying grabbable so player can lift it off again!)
				item.teleport_kinematic(global_position + Vector3(0.0, 0.10, 0.0), Vector3.ZERO)
				item.visible = true
				return true
			else:
				var added: bool = SimBus.add_ingredient_to_vessel(target_vessel_id, item.ingredient_id, item.prep_state)
				if added:
					var ing_col: Color = RecipeDB.INGREDIENTS.get(item.ingredient_id, {}).get("color", Color("#E2B96E"))
					var ves := SimBus.get_vessel(target_vessel_id)
					var has_liq: bool = ves != null and ves.liquid_ml > 20.0
					if item.ingredient_id == "basmati-rice":
						CookingEffects.spawn_rice_pour(get_tree().current_scene, global_position, false)
					elif item.kind == "spice":
						CookingEffects.spawn_spice_cloud(get_tree().current_scene, global_position, ing_col)
					else:
						CookingEffects.spawn_pot_drop_splash(get_tree().current_scene, global_position, ing_col, has_liq)
				item.end_grab(false)
				if added:
					item.replenish_stock_from_pantry()
				return added

	return false
