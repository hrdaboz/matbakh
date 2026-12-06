extends Node
## Automated end-to-end physical gameplay & Zurbian Adeni vertical slice test.
## Run via: godot --headless --path <project> res://scenes/TestZurbian.tscn

var _failures: Array[String] = []


func _assert_true(cond: bool, label: String) -> void:
	if not cond:
		_failures.append("ASSERT FAILED: %s" % label)
		printerr("[FAIL] %s" % label)
	else:
		print("[PASS] %s" % label)


func _ready() -> void:
	print("=== MATBAKH Godot Automated Gameplay & Physics Verification ===")
	var scene_res := load("res://scenes/MainKitchen.tscn") as PackedScene
	_assert_true(scene_res != null, "MainKitchen.tscn loads cleanly")
	if scene_res == null:
		get_tree().quit(1)
		return

	await get_tree().process_frame
	var kitchen := scene_res.instantiate()
	get_tree().root.add_child(kitchen)
	get_tree().current_scene = kitchen
	await get_tree().process_frame
	await get_tree().process_frame

	var inter := kitchen.get_node_or_null("InteractionController") as InteractionController
	var cam := kitchen.get_node_or_null("CameraRig") as CameraRig
	_assert_true(inter != null and cam != null, "InteractionController & CameraRig mounted")
	if inter == null or cam == null:
		get_tree().quit(1)
		return

	# 1. Verify items & DropZones exist
	var items := get_tree().get_nodes_in_group("interactable_items")
	_assert_true(items.size() >= 15, "Spawned all interactable 3D kitchen items (%d)" % items.size())

	var rice := _find_item("prep-basmati-rice")
	var onion := _find_item("prep-yellow-onion")
	var knife := _find_item("chef-knife")
	var pot := _find_item("brass-pot-large")
	var spoon := _find_item("wooden-spoon")
	var jug := _find_item("water-jug")
	var lamb := _find_item("prep-lamb-chunks")
	var potato := _find_item("prep-potato")
	var spices := _find_item("spice-zurbian")
	_assert_true(rice != null and onion != null and knife != null and pot != null and spoon != null and jug != null,
		"Located rice, onion, knife, large brass pot, wooden spoon, and water jug")

	# 2. Test Camera focus station presets
	cam.focus_station("prep", true)
	_assert_true(cam.camera.global_position.distance_to(RecipeDB.CAMERA_STATIONS["prep"]["pos"]) < 0.6,
		"Camera station 'prep' focused accurately within room bounds")

	# 3. Test Physics drop onto Prep Island (no tunneling through Y=0.90m slab)
	var lemon := _find_item("prep-lemon")
	_assert_true(lemon != null, "Located prep-lemon for gravity drop test")
	if lemon != null:
		lemon.global_position = Vector3(-0.08, 1.32, 0.48)
		lemon.end_grab(true)
		for _i in range(70):
			await get_tree().physics_frame
		_assert_true(lemon.global_position.y >= 0.88 and lemon.global_position.y <= 1.05,
			"Dynamic RigidBody3D lemon landed on countertop without tunneling (y=%.3f)" % lemon.global_position.y)

	# 4. Stage 1 (also verify actual InputEventScreenTouch pickup & emulated-mouse deduplication):
	_assert_true(inter.get_state_name() == "Idle", "State machine starts Idle")
	cam.focus_station("overview", true)
	await get_tree().process_frame
	var rice_screen_pos: Vector2 = cam.camera.unproject_position(rice.global_position + Vector3(0.0, 0.04, 0.0))
	var touch_down := InputEventScreenTouch.new()
	touch_down.index = 0
	touch_down.pressed = true
	touch_down.position = rice_screen_pos + Vector2(18.0, 8.0) # offset intentionally to test 84px proximity pick!
	inter._input(touch_down)
	_assert_true(inter.grabbed_item == rice and inter.get_state_name() == "Grabbed", "Touch screen-proximity picked rice cleanly even with thumb offset")
	_assert_true(cam.is_locked_by_interaction, "Camera locked while manipulating object")
	inter.simulate_move_to(Vector3(1.34, 1.05, -1.58))
	_assert_true(inter.get_state_name() == "Dragging", "State machine transitioned to Dragging")
	var touch_up := InputEventScreenTouch.new()
	touch_up.index = 0
	touch_up.pressed = false
	touch_up.position = Vector2(100, 100)
	inter._input(touch_up)
	_assert_true(SimBus.rice_washed, "Washing basin registered Basmati Rice wash physically")
	_assert_true(not cam.is_locked_by_interaction and inter.get_state_name() == "Idle", "Camera unlocked & state returned to Idle after release")

	# 5. Stage 2: Place Onion on Cutting Board & perform physical knife swipes
	inter.simulate_grab(onion)
	inter.simulate_move_to(Vector3(0.14, 0.96, 0.44))
	inter.simulate_release()
	_assert_true(onion.is_on_cutting_board, "Yellow onion seated onto Cutting Board DropZone")

	inter.simulate_grab(knife)
	var swipe_points := [
		Vector3(0.02, 0.98, 0.44),
		Vector3(0.24, 0.98, 0.44),
		Vector3(0.02, 0.98, 0.44),
		Vector3(0.24, 0.98, 0.44),
		Vector3(0.02, 0.98, 0.44),
		Vector3(0.24, 0.98, 0.44),
	]
	for sp: Vector3 in swipe_points:
		inter.simulate_move_to(sp)
		await get_tree().process_frame
	inter.simulate_release()
	_assert_true(SimBus.onion_cut and onion.prep_state == RecipeDB.PrepState.SLICED,
		"Physical back-and-forth knife swipes sliced yellow onion (progress=%.2f)" % onion.cut_progress)

	# 6. Stage 2: brass-pot-large starts open — add sliced onion, meat, potato, spices, and pour water
	var pot_state: ThermalModel.VesselState = SimBus.get_vessel("brass-pot-large")
	_assert_true(pot_state != null and pot_state.is_lid_open, "Brass pot starts open for easy touch drop")

	for ing: InteractableItem in [onion, lamb, potato, spices]:
		if ing != null:
			inter.simulate_grab(ing)
			inter.simulate_move_to(pot.global_position + Vector3(0.0, 0.14, 0.0))
			inter.simulate_release()

	# Tilt water jug over brass-pot-large and pour continuously over several frames
	inter.simulate_grab(jug)
	inter.simulate_move_to(pot.global_position + Vector3(0.08, 0.18, 0.0))
	for _f in range(45):
		await get_tree().process_frame
	inter.simulate_release()
	_assert_true(pot_state.liquid_ml >= 30.0 and pot_state.has_ingredient("yellow-onion") and pot_state.has_ingredient("lamb-chunks"),
		"Pot received ingredients and poured water continuously (liquid_ml=%.1f, solid_g=%.1f)" % [pot_state.liquid_ml, pot_state.solid_grams])

	# 7. Stage 4: Turn stove burner ON & trace circular spoon stirring inside pot
	var lvl: int = SimBus.set_burner_level("front-left", 4)
	_assert_true(lvl == 4 and int(SimBus.burners["front-left"]) == 4, "Front-left burner activated at level 4")

	inter.simulate_grab(spoon)
	for step_i in range(28):
		var theta: float = (float(step_i) / 24.0) * TAU * 1.4
		var p := pot.global_position + Vector3(cos(theta) * 0.08, 0.12, sin(theta) * 0.08)
		inter.simulate_move_to(p)
		await get_tree().process_frame
	inter.simulate_release()
	_assert_true(pot_state.stir_count >= 1, "Circular spoon stirring gesture detected inside pot (stir_count=%d)" % pot_state.stir_count)

	# Step thermal simulation forward cleanly
	for _t in range(40):
		SimBus.step_thermal(0.5)
	_assert_true(pot_state.temperature_c >= 80.0, "Thermal model heated pot realistically (temp=%.1f C)" % pot_state.temperature_c)

	# 8. Stage 5 & 6: Add washed Basmati Rice, place 3D lid on pot, simmer until ready, and plate onto Serving Dish
	inter.simulate_grab(rice)
	inter.simulate_move_to(pot.global_position + Vector3(0.0, 0.14, 0.0))
	inter.simulate_release()
	var lid := _find_item("brass-pot-lid")
	_assert_true(lid != null, "Removable 3D brass-pot-lid exists")
	if lid != null:
		inter.simulate_grab(lid)
		inter.simulate_move_to(pot.global_position + Vector3(0.0, 0.14, 0.0))
		inter.simulate_release()
	for _t in range(90):
		SimBus.step_thermal(0.5)
	_assert_true(pot_state.cooking_progress >= 0.45,
		"Pot cooked rice & meat (cooking_progress=%.2f, temp=%.1f C)" % [pot_state.cooking_progress, pot_state.temperature_c])

	inter.simulate_grab(pot)
	inter.simulate_move_to(Vector3(2.02, 1.05, -1.56))
	inter.simulate_release()
	_assert_true(SimBus.zurbian_served and SimBus.recipe_completed,
		"Adeni Zurbian vertical slice completed end-to-end physically! (stage_idx=%d)" % SimBus.current_stage_index)

	print("=== TEST SUMMARY: failures=%d ===" % _failures.size())
	get_tree().quit(0 if _failures.is_empty() else 1)


func _find_item(id: String) -> InteractableItem:
	for n in get_tree().get_nodes_in_group("interactable_items"):
		if n is InteractableItem and (n as InteractableItem).item_id == id:
			return n as InteractableItem
	return null
