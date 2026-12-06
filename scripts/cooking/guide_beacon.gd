class_name GuideBeacon
extends Node3D
## Lightweight bobbing 3D guide arrow + pulsing ring that subtly points at the
## next recommended source item and target zone for the current easy cooking step.

var _source_arrow: MeshInstance3D
var _target_arrow: MeshInstance3D
var _target_ring: MeshInstance3D
var _time: float = 0.0
var _active_src: Vector3 = Vector3.ZERO
var _active_dst: Vector3 = Vector3.ZERO
var _has_src: bool = false
var _has_dst: bool = false


func _ready() -> void:
	_source_arrow = _make_chevron(Color("#FFD15C"))
	_target_arrow = _make_chevron(Color("#5CE08C"))
	add_child(_source_arrow)
	add_child(_target_arrow)


func _make_chevron(col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.036
	cone.bottom_radius = 0.002
	cone.height = 0.095
	mi.mesh = cone
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col
	mi.material_override = mat
	mi.visible = false
	return mi


func _make_ring(col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.14
	t.outer_radius = 0.175
	mi.mesh = t
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(col.r, col.g, col.b, 0.85)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = mat
	mi.visible = false
	return mi


func _process(delta: float) -> void:
	_time += delta
	_update_targets()
	var bob: float = sin(_time * 4.2) * 0.035

	_source_arrow.visible = _has_src
	if _has_src:
		_source_arrow.global_position = _active_src + Vector3(0.0, 0.24 + bob, 0.0)
		_source_arrow.rotation.y = _time * 1.8

	_target_arrow.visible = _has_dst
	if _has_dst:
		_target_arrow.global_position = _active_dst + Vector3(0.0, 0.28 - bob, 0.0)
		_target_arrow.rotation.y = -_time * 1.8


func _update_targets() -> void:
	_has_src = false
	_has_dst = false
	if SimBus.recipe_completed:
		return

	var inter := get_parent().get_node_or_null("InteractionController") as InteractionController
	var held: InteractableItem = inter.grabbed_item if inter != null else null

	var pot := SimBus.get_vessel(SimBus.primary_pot_id)
	var pot_pos := Vector3(-1.08, 1.04, -1.54)
	var pot_node := _find_item(SimBus.primary_pot_id)
	if pot_node != null:
		pot_pos = pot_node.global_position + Vector3(0.0, 0.12, 0.0)

	if not SimBus.rice_washed:
		var rice := _find_item("prep-basmati-rice")
		_has_src = (rice != null and held != rice)
		if rice != null: _active_src = rice.global_position
		_has_dst = true
		_active_dst = Vector3(1.34, 1.00, -1.58)
		return

	if not SimBus.onion_cut:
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

	if pot != null and not pot.has_ingredient("yellow-onion") and not SimBus.pot_base_ready:
		var onion := _find_item("prep-yellow-onion")
		_has_src = (onion != null and held != onion)
		if onion != null: _active_src = onion.global_position
		_has_dst = true; _active_dst = pot_pos
		return

	if pot != null and not pot.has_ingredient("lamb-chunks") and not SimBus.pot_base_ready:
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

	if int(SimBus.burners.get("front-left", 0)) < 2 and not SimBus.pot_cooked_done:
		_has_dst = true
		_active_dst = Vector3(-1.14, 0.90, -1.30) # front-left knob
		return

	if pot != null and pot.stir_count < 1 and not SimBus.pot_cooked_done:
		var spoon := _find_item("wooden-spoon")
		_has_src = (spoon != null and held != spoon)
		if spoon != null: _active_src = spoon.global_position
		_has_dst = true; _active_dst = pot_pos
		return

	if not SimBus.rice_added_to_pot:
		var rice := _find_item("prep-basmati-rice")
		_has_src = (rice != null and held != rice)
		if rice != null: _active_src = rice.global_position
		_has_dst = true; _active_dst = pot_pos
		return

	if pot != null and pot.is_lid_open and not SimBus.pot_cooked_done:
		var lid_node := _find_item("brass-pot-lid")
		_has_src = (lid_node != null and held != lid_node)
		if lid_node != null: _active_src = lid_node.global_position + Vector3(0.0, 0.06, 0.0)
		_has_dst = true; _active_dst = pot_pos + Vector3(0.0, 0.08, 0.0)
		return

	if SimBus.pot_cooked_done and not SimBus.zurbian_served:
		_has_src = (pot_node != null and held != pot_node)
		if pot_node != null: _active_src = pot_node.global_position + Vector3(0.0, 0.12, 0.0)
		_has_dst = true; _active_dst = Vector3(2.02, 0.95, -1.56)


func _find_item(id: String) -> InteractableItem:
	for n in get_tree().get_nodes_in_group("interactable_items"):
		if n is InteractableItem and (n as InteractableItem).item_id == id:
			return n as InteractableItem
	return null
