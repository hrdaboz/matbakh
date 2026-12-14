extends Node
## Renders live screenshots of MainKitchen across stations and cooking states into scratch/shots/.

func _ready() -> void:
	var out_dir := ProjectSettings.globalize_path("user://shots")
	DirAccess.make_dir_recursive_absolute(out_dir)

	var scene_res := load("res://scenes/MainKitchen.tscn") as PackedScene
	await _wait_frames(1)
	get_tree().root.msaa_3d = Viewport.MSAA_DISABLED
	var kitchen := scene_res.instantiate()
	get_tree().root.add_child(kitchen)
	get_tree().current_scene = kitchen
	await _wait_frames(2)

	var cam := kitchen.get_node("CameraRig") as CameraRig
	var inter := kitchen.get_node("InteractionController") as InteractionController

	# Shot 1: Overview
	cam.focus_station("overview", true)
	await _wait_frames(2)
	await _save_shot(out_dir + "/01_overview.png")

	# Shot 2: Prep Island with onion sliced & knife
	var onion := _find_item("prep-yellow-onion")
	if onion != null:
		onion.teleport_kinematic(Vector3(0.14, 0.945, 0.44), Vector3.ZERO)
		onion.is_on_cutting_board = true
		onion.apply_cut_swipe(1.0)
	var rice := _find_item("prep-basmati-rice")
	if rice != null:
		inter.simulate_grab(rice)
		inter.simulate_move_to(Vector3(0.14, 1.12, 0.24))
		inter.hovered_zone = null
	cam.focus_station("prep", true)
	await _wait_frames(12)
	await _save_shot(out_dir + "/02_prep_sliced.png")
	if rice != null:
		inter.simulate_release()
		rice.reset_to_home(false)
	# Close macro zoom shot directly on the MeshSlicer-split onion quarters
	cam.focus_point(Vector3(0.14, 0.96, 0.44), 0.38)
	for _k in range(18):
		await get_tree().process_frame
	await _save_shot(out_dir + "/06_cut_macro.png")

	# Shot 3: Stove lit + brass pot open with hot spiced broth & steam + water jug pouring
	SimBus.toggle_vessel_lid("brass-pot-large", 1)
	SimBus.add_ingredient_to_vessel("brass-pot-large", "yellow-onion", RecipeDB.PrepState.SLICED)
	SimBus.add_ingredient_to_vessel("brass-pot-large", "zurbian-spices", RecipeDB.PrepState.RAW)
	SimBus.pour_liquid_into_vessel("brass-pot-large", "water", 450.0)
	SimBus.set_burner_level("front-left", 5)
	var pot_state: ThermalModel.VesselState = SimBus.get_vessel("brass-pot-large")
	if pot_state != null:
		pot_state.temperature_c = 104.0
		SimBus.emit_signal("vessel_updated", "brass-pot-large", pot_state)
	var jug := _find_item("water-jug")
	if jug != null:
		inter.simulate_grab(jug)
		inter.simulate_move_to(Vector3(-0.96, 1.285, -1.54))
		jug.set_pour_tilt(0.62)
		jug.update_pour_arc(Vector3(-1.08, 1.04, -1.54))
		CookingEffects.spawn_pour_splash(kitchen, Vector3(-1.08, 1.04, -1.54), false)
	cam.focus_station("stove", true)
	await _wait_frames(3)
	if jug != null:
		print("SHOT3_JUG_POS=", jug.global_position, " VIS=", jug.visible, " TILT=", jug.pour_tilt_rad)
	await _save_shot(out_dir + "/03_stove_cooking_pour.png")

	if jug != null:
		inter.simulate_release()

	# Shot 4: Spices shelf close-up showing Arabic spice labels clearly
	cam.focus_station("spices", true)
	await _wait_frames(2)
	await _save_shot(out_dir + "/05_spices_macro.png")

	# Shot 5: Serving station & recessed kitchen sink with running faucet water
	SimBus.toggle_lighting_mood()
	var bw := kitchen.get_node_or_null("CopperWashingBasin/BasinWaterSurface")
	if bw != null and bw.has_method("set_faucet_running"):
		bw.call("set_faucet_running", true, 0.0)
	cam.focus_station("serving", true)
	await _wait_frames(4)
	await _save_shot(out_dir + "/04_serving_evening.png")

	print("SCREENSHOTS_SAVED_TO=%s" % out_dir)
	get_tree().quit(0)


func _wait_frames(n: int) -> void:
	for _i in range(n):
		await get_tree().process_frame


func _save_shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var tex := get_tree().root.get_texture()
	if tex != null:
		var img := tex.get_image()
		if img != null and not img.is_empty():
			img.save_png(path)
			print("SAVED_SHOT %s (%dx%d)" % [path, img.get_width(), img.get_height()])
		else:
			printerr("EMPTY_IMAGE %s" % path)


func _find_item(id: String) -> InteractableItem:
	for n in get_tree().get_nodes_in_group("interactable_items"):
		if n is InteractableItem and (n as InteractableItem).item_id == id:
			return n as InteractableItem
	return null
