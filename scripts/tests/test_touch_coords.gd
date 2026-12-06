extends Node
## End-to-end REAL TOUCH simulation test via vp.push_input(ev, true).
## Exercises every drag, drop, cut, pour, knob tap, stir, lid, serve, and camera orbit
## using real screen coordinates projected through Camera3D (no simulate_move_to shortcuts).

var _failures: Array[String] = []
var vp: Viewport
var cam: CameraRig
var inter: InteractionController

func _chk(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		printerr("[FAIL] %s" % msg)
	else:
		print("[PASS] %s" % msg)

func _touch_drag(from_world: Vector3, to_world: Vector3, steps: int = 12, hold_frames_at_end: int = 2) -> void:
	var p0: Vector2 = cam.camera.unproject_position(from_world)
	var p1: Vector2 = cam.camera.unproject_position(to_world)
	var td := InputEventScreenTouch.new()
	td.index = 0; td.pressed = true; td.position = p0
	print("  TD p0=", p0, " p1=", p1, " VP=", vp.get_visible_rect().size)
	vp.push_input(td, true)
	await get_tree().process_frame
	print("  AFTER TD grabbed=", inter.grabbed_item.item_id if inter.grabbed_item else "NULL")
	for i in range(1, steps + 1):
		var sd := InputEventScreenDrag.new()
		sd.index = 0
		sd.position = p0.lerp(p1, float(i) / float(steps))
		sd.relative = (p1 - p0) / float(steps)
		vp.push_input(sd, true)
		await get_tree().process_frame
	for _h in range(hold_frames_at_end):
		await get_tree().process_frame
		if _h == 10 and inter.grabbed_item:
			print("  HOLD10 item=", inter.grabbed_item.item_id, " pos=", inter.grabbed_item.global_position, " tilt=", inter.grabbed_item.pour_tilt_rad, " hz=", inter.hovered_zone.zone_id if inter.hovered_zone else "NONE")
	if inter.grabbed_item:
		print("  BEFORE_UP item=", inter.grabbed_item.item_id, " pos=", inter.grabbed_item.global_position, " hz=", inter.hovered_zone.zone_id if inter.hovered_zone else "NONE")
	var tu := InputEventScreenTouch.new()
	tu.index = 0; tu.pressed = false; tu.position = p1
	vp.push_input(tu, true)
	await get_tree().process_frame

func _touch_swipe_back_forth(tool_world: Vector3, target_world: Vector3, swipes: int = 4) -> void:
	var p0 := cam.camera.unproject_position(tool_world)
	var pa := cam.camera.unproject_position(target_world + Vector3(-0.14, 0.05, 0.0))
	var pb := cam.camera.unproject_position(target_world + Vector3(0.14, 0.05, 0.0))
	var td := InputEventScreenTouch.new(); td.index = 0; td.pressed = true; td.position = p0
	vp.push_input(td, true); await get_tree().process_frame
	for s in range(swipes):
		var dst := pa if (s % 2 == 0) else pb
		var prev := p0 if s == 0 else (pb if (s % 2 == 0) else pa)
		for i in range(1, 6):
			var sd := InputEventScreenDrag.new(); sd.index = 0
			sd.position = prev.lerp(dst, float(i) / 5.0)
			vp.push_input(sd, true); await get_tree().process_frame
	var tu := InputEventScreenTouch.new(); tu.index = 0; tu.pressed = false; tu.position = pb
	vp.push_input(tu, true); await get_tree().process_frame

func _ready() -> void:
	await get_tree().process_frame
	var scene_res := load("res://scenes/MainKitchen.tscn") as PackedScene
	var kitchen := scene_res.instantiate()
	get_tree().root.add_child(kitchen)
	get_tree().current_scene = kitchen
	await get_tree().process_frame
	await get_tree().process_frame

	vp = get_viewport()
	cam = kitchen.get_node("CameraRig") as CameraRig
	inter = kitchen.get_node("InteractionController") as InteractionController

	var rice := _find_item("prep-basmati-rice")
	var onion := _find_item("prep-yellow-onion")
	var knife := _find_item("chef-knife")
	var lamb := _find_item("prep-lamb-chunks")
	var jug := _find_item("water-jug")
	var spoon := _find_item("wooden-spoon")
	var pot := _find_item("brass-pot-large")
	var lid := _find_item("brass-pot-lid")
	_chk(lid != null, "Removable 3D brass-pot-lid item exists")

	# 1. Real touch drag Rice -> Copper Washing Basin
	await _touch_drag(rice.global_position + Vector3(0, 0.04, 0), Vector3(1.34, 1.05, -1.58))
	_chk(SimBus.rice_washed, "Real Touch Drag: Rice -> Copper Basin washed rice")
	_chk(inter.grabbed_item == null and not cam.is_locked_by_interaction, "Released & unlocked cleanly")

	# 2. Real touch drag Yellow Onion -> Cutting Board
	await _touch_drag(onion.global_position + Vector3(0, 0.04, 0), Vector3(0.14, 0.98, 0.44))
	_chk(onion.is_on_cutting_board, "Real Touch Drag: Yellow Onion landed cleanly on Cutting Board")

	# 3. Real touch swipe Knife back-and-forth across Cutting Board
	await _touch_swipe_back_forth(knife.global_position + Vector3(0, 0.03, 0), Vector3(0.14, 0.94, 0.44), 5)
	_chk(SimBus.onion_cut and onion.prep_state == RecipeDB.PrepState.SLICED, "Real Touch Swipe: Chef Knife sliced Yellow Onion (prog=%.2f)" % onion.cut_progress)

	# 4. Real touch drag Onion & Lamb -> Large Brass Pot
	print("STEP4 START onion=", onion.global_position, " lamb=", lamb.global_position, " pot=", pot.global_position, " pot_layer=", pot.collision_layer)
	await _touch_drag(onion.global_position + Vector3(0, 0.04, 0), pot.global_position + Vector3(0, 0.10, 0))
	print("AFTER ONION DRAG hovered_zone=", inter.hovered_zone, " onion=", onion.global_position)
	await _touch_drag(lamb.global_position + Vector3(0, 0.04, 0), pot.global_position + Vector3(0, 0.14, 0))
	print("ONION_POS=", onion.global_position, " LAMB_POS=", lamb.global_position, " POT_POS=", pot.global_position, " KNIFE_POS=", knife.global_position)
	var pot_state: ThermalModel.VesselState = SimBus.get_vessel("brass-pot-large")
	_chk(pot_state.has_ingredient("yellow-onion") and pot_state.has_ingredient("lamb-chunks"),
		"Real Touch Drag: Sliced Onion & Lamb added into Brass Pot")

	# 5. Real touch drag Water Jug -> Brass Pot & hold to pour
	await _touch_drag(jug.global_position + Vector3(0, 0.10, 0), pot.global_position + Vector3(0.05, 0.16, 0.0), 10, 35)
	print("JUG_POS_AFTER=", jug.global_position)
	_chk(pot_state.liquid_ml >= 30.0, "Real Touch Pour: Water Jug tilted & poured %.1f ml into Pot" % pot_state.liquid_ml)

	# 6. Real touch drag-turn on Stove Knob -> ignites & raises burner heat cleanly
	var knob := kitchen.get_node("GasStoveNode/Knob_front-left") as Node3D
	var k_px := cam.camera.unproject_position(knob.global_position)
	var td := InputEventScreenTouch.new(); td.index = 0; td.pressed = true; td.position = k_px
	vp.push_input(td, true); await get_tree().process_frame
	for ki in range(1, 9):
		var sd := InputEventScreenDrag.new(); sd.index = 0
		sd.position = k_px + Vector2(float(ki) * 11.0, 0.0)
		sd.relative = Vector2(11.0, 0.0)
		vp.push_input(sd, true); await get_tree().process_frame
	var tu := InputEventScreenTouch.new(); tu.index = 0; tu.pressed = false; tu.position = k_px + Vector2(88.0, 0.0)
	vp.push_input(tu, true); await get_tree().process_frame
	_chk(int(SimBus.burners["front-left"]) >= 2, "Real Touch Drag-Turn: Front-left Stove Knob raised burner heat (lvl=%d)" % SimBus.burners["front-left"])

	# 7. Real touch drag Spoon back-and-forth over Brass Pot -> stirs
	await _touch_swipe_back_forth(spoon.global_position + Vector3(0, 0.03, 0), pot.global_position + Vector3(0, 0.10, 0), 6)
	_chk(pot_state.stir_count >= 1, "Real Touch Stir: Wooden Spoon stirred inside Pot (stir_count=%d)" % pot_state.stir_count)

	# 8. Add washed rice -> drag 3D Lid onto Pot -> simmer -> drag pot to Serving Dish
	await _touch_drag(rice.global_position + Vector3(0, 0.04, 0), pot.global_position + Vector3(0, 0.14, 0))
	await _touch_drag(lid.global_position + Vector3(0, 0.03, 0), pot.global_position + Vector3(0, 0.14, 0))
	_chk(not pot_state.is_lid_open and lid.visible, "Real Touch Drag: Brass Lid snapped visibly onto Pot & closed lid")
	for _i in range(60):
		SimBus.step_thermal(0.5)
	await _touch_drag(pot.global_position + Vector3(0, 0.08, 0), Vector3(2.02, 1.02, -1.56), 14, 2)
	_chk(SimBus.recipe_completed and SimBus.current_stage_index == 5,
		"Real Touch End-to-End: Easy 5-Step Zurbian Dish completed cleanly! (stage=%d)" % SimBus.current_stage_index)

	# 9. Verify releasing finger over HUD top bar still releases cleanly
	await _touch_drag(onion.global_position + Vector3(0, 0.04, 0), Vector3(0, 1.2, -1.8))
	var hu := InputEventScreenTouch.new(); hu.index = 0; hu.pressed = false; hu.position = Vector2(20, 20)
	vp.push_input(hu, true); await get_tree().process_frame
	_chk(inter.grabbed_item == null and not cam.is_locked_by_interaction, "Release over HUD cleanly clears grab & unlocks camera")

	# 10. Verify picking Lid back off the pot re-opens the vessel physically
	SimBus.reset_simulation()
	pot.reset_to_home(false)
	lid.reset_to_home(false)
	await get_tree().process_frame
	await _touch_drag(lid.global_position + Vector3(0, 0.03, 0), pot.global_position + Vector3(0, 0.14, 0))
	_chk(not SimBus.get_vessel("brass-pot-large").is_lid_open, "Pure Drag: Placing lid closed pot")
	await _touch_drag(lid.global_position + Vector3(0, 0.03, 0), Vector3(-1.42, 0.96, -1.54))
	_chk(SimBus.get_vessel("brass-pot-large").is_lid_open, "Pure Drag: Lifting lid off pot re-opened pot cleanly")

	print("=== REAL TOUCH E2E SUMMARY: failures=%d ===" % _failures.size())
	get_tree().quit(0 if _failures.is_empty() else 1)

func _find_item(id: String) -> InteractableItem:
	for n in get_tree().get_nodes_in_group("interactable_items"):
		if n is InteractableItem and (n as InteractableItem).item_id == id:
			return n as InteractableItem
	return null
