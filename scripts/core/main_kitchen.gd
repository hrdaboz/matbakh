class_name MainKitchen
extends Node3D
## Root scene script for MATBAKH.
## Assembles the Sana'ani kitchen, gas stove, interactive objects, camera rig,
## interaction controller, and HUD, and binds reset/mood signals.

@onready var camera_rig: CameraRig = $CameraRig
@onready var interaction_ctrl: InteractionController = $InteractionController


func _ready() -> void:
	SimBus.is_paused = false
	SimBus.reset_simulation()
	KitchenBuilder.build_all(self)

	var stove := GasStoveNode.new()
	stove.name = "GasStoveNode"
	add_child(stove)

	var guide := GuideBeacon.new()
	guide.name = "GuideBeacon"
	add_child(guide)

	SimBus.lighting_mood_changed.connect(_on_mood_changed)
	SimBus.reset_requested.connect(_on_reset_requested)
	_on_mood_changed(SimBus.lighting_mood)

	# Ensure DropZones are cached after KitchenBuilder + GasStoveNode add all zones
	interaction_ctrl.call_deferred("_cache_drop_zones")


func _on_mood_changed(mood: String) -> void:
	var env_node := get_node_or_null("KitchenWorldEnv") as WorldEnvironment
	var sun := get_node_or_null("QamariyaSunLight") as DirectionalLight3D
	var island_light := get_node_or_null("IslandPendantLight") as OmniLight3D
	var is_evening: bool = (mood == "evening")
	if env_node != null and env_node.environment != null:
		env_node.environment.ambient_light_energy = 0.28 if is_evening else 0.62
		env_node.environment.tonemap_exposure = 0.88 if is_evening else 1.04
	if sun != null:
		sun.light_energy = 0.45 if is_evening else 1.48
		sun.light_color = Color("#FFAA5E") if is_evening else Color("#FFE3BD")
	if island_light != null:
		island_light.light_energy = 2.05 if is_evening else 1.38


func _on_reset_requested() -> void:
	SimBus.is_paused = false
	SimBus.reset_simulation()
	for node in get_tree().get_nodes_in_group("interactable_items"):
		if node is InteractableItem:
			var it := node as InteractableItem
			it.reset_to_home(it.kind != "cookware")
	camera_rig.focus_station("overview")
	var r_name: String = String(RecipeDB.get_recipe(SimBus.current_recipe_id).get("name_en" if (is_instance_valid(GameManager) and GameManager.language == "en") else "name_ar", ""))
	SimBus.emit_feedback(
		("Kitchen reset for %s." % r_name) if (is_instance_valid(GameManager) and GameManager.language == "en") else ("تمت إعادة ضبط المطبخ وتجهيز «%s» من البداية." % r_name),
		"info"
	)
