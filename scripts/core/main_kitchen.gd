class_name MainKitchen
extends Node3D
## Root scene script for MATBAKH Godot Experimental Prototype.
## Assembles the Sana'ani kitchen, gas stove, interactive objects, camera rig,
## interaction controller, and minimalist HUD, and binds reset/mood signals.

@onready var camera_rig: CameraRig = $CameraRig
@onready var interaction_ctrl: InteractionController = $InteractionController


func _ready() -> void:
	KitchenBuilder.build_all(self)

	var stove := GasStoveNode.new()
	stove.name = "GasStoveNode"
	add_child(stove)

	var guide := GuideBeacon.new()
	guide.name = "GuideBeacon"
	add_child(guide)

	SimBus.lighting_mood_changed.connect(_on_mood_changed)
	SimBus.reset_requested.connect(_on_reset_requested)

	# Ensure DropZones are cached after KitchenBuilder + GasStoveNode add all zones
	interaction_ctrl.call_deferred("_cache_drop_zones")


func _on_mood_changed(mood: String) -> void:
	var env_node := get_node_or_null("KitchenWorldEnv") as WorldEnvironment
	var sun := get_node_or_null("QamariyaSunLight") as DirectionalLight3D
	var island_light := get_node_or_null("IslandPendantLight") as OmniLight3D
	var is_evening: bool = (mood == "evening")
	if env_node != null and env_node.environment != null:
		env_node.environment.ambient_light_energy = 0.28 if is_evening else 0.65
		env_node.environment.tonemap_exposure = 0.88 if is_evening else 1.08
	if sun != null:
		sun.light_energy = 0.45 if is_evening else 1.55
		sun.light_color = Color("#FFAA5E") if is_evening else Color("#FFE3BD")
	if island_light != null:
		island_light.light_energy = 2.05 if is_evening else 1.45


func _on_reset_requested() -> void:
	SimBus.reset_simulation()
	for node in get_tree().get_nodes_in_group("interactable_items"):
		if node is InteractableItem:
			var it := node as InteractableItem
			it.reset_to_home(it.kind != "cookware")
	camera_rig.focus_station("overview")
	SimBus.emit_feedback("تمت إعادة ضبط المطبخ وتجهيز الزربيان من البداية.", "info")
