class_name GuideBeacon
extends Node3D
## Sleek pulsing guidance ring & subtle soft chevron that points to the next
## recommended item & target zone for any active recipe, respecting user's show_guide setting.

var _source_marker: MeshInstance3D
var _target_marker: MeshInstance3D
var _target_ring: MeshInstance3D
var _time: float = 0.0
var _active_src: Vector3 = Vector3.ZERO
var _active_dst: Vector3 = Vector3.ZERO
var _has_src: bool = false
var _has_dst: bool = false


func _ready() -> void:
	_source_marker = _make_soft_pointer(Color(1.0, 0.84, 0.36, 0.72))
	_target_marker = _make_soft_pointer(Color(0.36, 0.90, 0.56, 0.72))
	_target_ring = _make_ring(Color(0.36, 0.90, 0.56, 0.55))
	add_child(_source_marker)
	add_child(_target_marker)
	add_child(_target_ring)


func _make_soft_pointer(col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.022
	cone.bottom_radius = 0.001
	cone.height = 0.056
	cone.radial_segments = 12
	mi.mesh = cone
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = mat
	mi.visible = false
	return mi


func _make_ring(col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.12
	t.outer_radius = 0.145
	t.rings = 24
	t.ring_segments = 6
	mi.mesh = t
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = mat
	mi.visible = false
	return mi


func _process(delta: float) -> void:
	_time += delta
	var show_guide: bool = true
	if is_instance_valid(GameManager):
		show_guide = bool(GameManager.settings.get("show_guide", true)) and GameManager.game_mode != "sandbox"

	if not show_guide:
		_source_marker.visible = false
		_target_marker.visible = false
		_target_ring.visible = false
		return

	_update_targets()
	var bob: float = sin(_time * 3.8) * 0.022
	var pulse: float = 0.92 + sin(_time * 4.5) * 0.10

	_source_marker.visible = _has_src
	if _has_src:
		_source_marker.global_position = _active_src + Vector3(0.0, 0.19 + bob, 0.0)
		_source_marker.rotation.y = _time * 1.4

	_target_marker.visible = _has_dst
	_target_ring.visible = _has_dst
	if _has_dst:
		_target_marker.global_position = _active_dst + Vector3(0.0, 0.22 - bob, 0.0)
		_target_marker.rotation.y = -_time * 1.4
		_target_ring.global_position = _active_dst + Vector3(0.0, 0.018, 0.0)
		_target_ring.scale = Vector3.ONE * pulse


func _update_targets() -> void:
	_has_src = false
	_has_dst = false
	if SimBus.recipe_completed:
		return

	var inter := get_parent().get_node_or_null("InteractionController") as InteractionController
	var held: InteractableItem = inter.grabbed_item if inter != null else null

	var recipe: Dictionary = RecipeDB.get_recipe(SimBus.current_recipe_id)
	var pot_id: String = SimBus.primary_pot_id
	var pot := SimBus.get_vessel(pot_id)
	var pot_node := _find_item(pot_id)
	var pot_pos: Vector3 = pot_node.global_position + Vector3(0.0, 0.10, 0.0) if pot_node != null else Vector3(-1.08, 1.04, -1.54)

	if bool(recipe.get("needs_wash", false)) and not SimBus.rice_washed:
		var rice := _find_item("prep-basmati-rice")
		_has_src = (rice != null and held != rice)
		if rice != null: _active_src = rice.global_position
		_has_dst = true
		_active_dst = Vector3(1.34, 0.86, -1.60)
		return

	if int(recipe.get("target_cuts", 0)) > 0 and not SimBus.onion_cut:
		var onion := _find_item("prep-yellow-onion")
		if onion != null and not onion.is_on_cutting_board:
			_has_src = (held != onion)
			_active_src = onion.global_position
			_has_dst = true
			_active_dst = Vector3(0.14, 0.96, 0.44)
		else:
			var knife := _find_item("chef-knife")
			_has_src = (knife != null and held != knife)
			if knife != null: _active_src = knife.global_position
			_has_dst = true
			_active_dst = Vector3(0.14, 0.98, 0.44)
		return

	if pot != null and pot.burner_slot.is_empty():
		_has_src = (pot_node != null and held != pot_node)
		if pot_node != null: _active_src = pot_pos
		_has_dst = true
		_active_dst = Vector3(-0.64, 0.96, -1.54)
		return

	if pot != null and not pot.is_lid_open and pot.liquid_ml < 30.0:
		_has_dst = true
		_active_dst = pot_pos + Vector3(0.0, 0.08, 0.0)
		return

	var req_ings: Array = recipe.get("score_ingredients", [])
	if pot != null and "yellow-onion" in req_ings and not pot.has_ingredient("yellow-onion"):
		var onion2 := _find_item("prep-yellow-onion")
		_has_src = (onion2 != null and held != onion2)
		if onion2 != null: _active_src = onion2.global_position
		_has_dst = true; _active_dst = pot_pos
		return

	if pot != null and "lamb-chunks" in req_ings and not pot.has_ingredient("lamb-chunks"):
		var lamb := _find_item("prep-lamb-chunks")
		_has_src = (lamb != null and held != lamb)
		if lamb != null: _active_src = lamb.global_position
		_has_dst = true; _active_dst = pot_pos
		return

	if pot != null and pot.liquid_ml < 30.0 and not SimBus.pot_cooked_done:
		var jug := _find_item("water-jug")
		_has_src = (jug != null and held != jug)
		if jug != null: _active_src = jug.global_position
		_has_dst = true; _active_dst = pot_pos
		return

	var target_slot: String = pot.burner_slot if (pot != null and not pot.burner_slot.is_empty()) else "front-left"
	if int(SimBus.burners.get(target_slot, 0)) < 2 and not SimBus.pot_cooked_done:
		_has_dst = true
		_active_dst = _knob_pos_for_slot(target_slot)
		return

	if pot != null and pot.stir_count < 1 and not SimBus.pot_cooked_done:
		var spoon := _find_item("wooden-spoon")
		_has_src = (spoon != null and held != spoon)
		if spoon != null: _active_src = spoon.global_position
		_has_dst = true; _active_dst = pot_pos
		return

	if "basmati-rice" in req_ings and not SimBus.rice_added_to_pot:
		var rice2 := _find_item("prep-basmati-rice")
		_has_src = (rice2 != null and held != rice2)
		if rice2 != null: _active_src = rice2.global_position
		_has_dst = true; _active_dst = pot_pos
		return

	if pot_id == "brass-pot-large" and pot != null and pot.is_lid_open and not SimBus.pot_cooked_done:
		var lid_node := _find_item("brass-pot-lid")
		_has_src = (lid_node != null and held != lid_node)
		if lid_node != null: _active_src = lid_node.global_position + Vector3(0.0, 0.06, 0.0)
		_has_dst = true; _active_dst = pot_pos + Vector3(0.0, 0.08, 0.0)
		return

	if SimBus.pot_cooked_done and not SimBus.zurbian_served:
		_has_src = (pot_node != null and held != pot_node)
		if pot_node != null: _active_src = pot_pos
		_has_dst = true; _active_dst = Vector3(2.02, 0.95, -1.56)


func _knob_pos_for_slot(slot: String) -> Vector3:
	match slot:
		"front-left": return Vector3(-1.14, 0.90, -1.30)
		"back-left": return Vector3(-0.96, 0.90, -1.30)
		"back-right": return Vector3(-0.76, 0.90, -1.30)
		"front-right": return Vector3(-0.58, 0.90, -1.30)
	return Vector3(-1.14, 0.90, -1.30)


func _find_item(id: String) -> InteractableItem:
	for n in get_tree().get_nodes_in_group("interactable_items"):
		if n is InteractableItem and (n as InteractableItem).item_id == id:
			return n as InteractableItem
	return null
