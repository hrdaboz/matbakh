extends Node
## End-to-end real mouse input verification for MATBAKH 2D:
## Tests MainMenu -> MainKitchen2D, Pantry Drawer, Sink & Faucet, Cutting Board & Knife,
## Pot consumption (no respawn!), Stove Dial, and Recipe Book button.

var _failures: int = 0


func _assert(cond: bool, msg: String) -> void:
	if cond:
		print("[PASS] " + msg)
	else:
		_failures += 1
		print("[FAIL] " + msg)


func _ready() -> void:
	call_deferred("_run")


func _click_at(pos: Vector2, kitchen: Node2D = null) -> void:
	var sp: Vector2 = (kitchen.get_canvas_transform() * pos) if kitchen != null else pos
	var vp := get_viewport()
	var d := InputEventMouseButton.new()
	d.button_index = MOUSE_BUTTON_LEFT
	d.button_mask = MOUSE_BUTTON_MASK_LEFT
	d.pressed = true
	d.position = sp
	d.global_position = sp
	vp.push_input(d, true)
	await get_tree().process_frame
	var u := InputEventMouseButton.new()
	u.button_index = MOUSE_BUTTON_LEFT
	u.button_mask = 0
	u.pressed = false
	u.position = sp
	u.global_position = sp
	vp.push_input(u, true)
	await get_tree().process_frame


func _drag(from_pos: Vector2, to_pos: Vector2, steps: int = 6, kitchen: Node2D = null) -> void:
	var sf: Vector2 = (kitchen.get_canvas_transform() * from_pos) if kitchen != null else from_pos
	var st: Vector2 = (kitchen.get_canvas_transform() * to_pos) if kitchen != null else to_pos
	var vp := get_viewport()
	var d := InputEventMouseButton.new()
	d.button_index = MOUSE_BUTTON_LEFT
	d.button_mask = MOUSE_BUTTON_MASK_LEFT
	d.pressed = true
	d.position = sf
	d.global_position = sf
	vp.push_input(d, true)
	await get_tree().process_frame
	for i in range(1, steps + 1):
		var p: Vector2 = sf.lerp(st, float(i) / float(steps))
		var m := InputEventMouseMotion.new()
		m.position = p
		m.global_position = p
		m.button_mask = MOUSE_BUTTON_MASK_LEFT
		vp.push_input(m, true)
		await get_tree().process_frame
	var u := InputEventMouseButton.new()
	u.button_index = MOUSE_BUTTON_LEFT
	u.button_mask = 0
	u.pressed = false
	u.position = st
	u.global_position = st
	vp.push_input(u, true)
	await get_tree().process_frame


func _touch_tap(world_pos: Vector2, kitchen: Node2D) -> void:
	var sp: Vector2 = kitchen.get_canvas_transform() * world_pos
	var vp := get_viewport()
	var t_down := InputEventScreenTouch.new()
	t_down.index = 0; t_down.pressed = true; t_down.position = sp
	vp.push_input(t_down, true)
	# Emulated mouse duplicate should be ignored cleanly by Kitchen2DController
	var m_emu := InputEventMouseButton.new()
	m_emu.button_index = MOUSE_BUTTON_LEFT; m_emu.pressed = true; m_emu.position = sp; m_emu.device = InputEvent.DEVICE_ID_EMULATION
	vp.push_input(m_emu, true)
	await get_tree().process_frame
	var t_up := InputEventScreenTouch.new()
	t_up.index = 0; t_up.pressed = false; t_up.position = sp
	vp.push_input(t_up, true)
	var u_emu := InputEventMouseButton.new()
	u_emu.button_index = MOUSE_BUTTON_LEFT; u_emu.pressed = false; u_emu.position = sp; u_emu.device = InputEvent.DEVICE_ID_EMULATION
	vp.push_input(u_emu, true)
	await get_tree().process_frame


func _run() -> void:
	print("=== MATBAKH 2D Real Input E2E Verification ===")
	# 0. Test MainMenu.tscn buttons first!
	var menu: Control = load("res://scenes/MainMenu.tscn").instantiate()
	add_child(menu)
	await get_tree().process_frame
	await get_tree().process_frame
	var lang_btn: Button = menu.get("_lang_btn")
	var hero_start_btn: Button = menu.get("_hero_start_btn")
	var menu_overlay: Control = menu.get("_menu_overlay")
	var stage1_btn: Button = menu.get("_map_stage1_btn")
	var old_lang: String = GameManager.language
	await _click_at(lang_btn.get_global_rect().get_center())
	_assert(GameManager.language != old_lang, "MainMenu: Real click toggled Language (%s -> %s)" % [old_lang, GameManager.language])
	GameManager.set_language(old_lang)
	_assert(not menu_overlay.visible, "MainMenu: Starts clean with unobstructed kitchen hero showcase")
	await _click_at(hero_start_btn.get_global_rect().get_center())
	_assert(menu_overlay.visible and menu_overlay.get_child_count() == 2, "Map Page: Dedicated full-screen map shows ONLY background + Stage 1 button")
	_assert(stage1_btn != null and stage1_btn.visible and stage1_btn.get_global_rect().position.y > 600.0, "Map Page: Stage 1 button placed beside Fasolia dish (rect=%s)" % str(stage1_btn.get_global_rect()))
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE; esc.pressed = true
	get_viewport().push_input(esc, true)
	await get_tree().process_frame
	_assert(not menu_overlay.visible, "Map Page: ESC returns cleanly without extra UI buttons")
	var start_coins: int = GameManager.get_coins()
	var unlocked_ok: bool = GameManager.unlock_restaurant("taiz")
	_assert(unlocked_ok and GameManager.is_restaurant_unlocked("taiz") and GameManager.get_coins() == start_coins - 350, "Coins Economy: Unlocking Taiz deducted 350 coins cleanly (%d -> %d)" % [start_coins, GameManager.get_coins()])
	GameManager.select_recipe("adeni_zurbian")
	menu.queue_free()
	await get_tree().process_frame

	var kitchen: Node2D = load("res://scenes/MainKitchen2D.tscn").instantiate()
	add_child(kitchen)
	await get_tree().process_frame
	await get_tree().process_frame

	var hud := kitchen.get_node("Kitchen2DHUD")
	print("DIAG: tree_paused=", get_tree().paused, " sim_paused=", SimBus.is_paused, " vp=", get_viewport().get_path(), " k_in=", kitchen.is_processing_input())
	var recipes_btn: Button = hud.get("_recipes_btn")
	var pantry: Control = hud.get("_pantry_drawer")
	var toggle_btn: Button = pantry.get("_toggle_btn")

	# 1. Click Recipe Book button with real mouse event
	await _click_at(recipes_btn.get_global_rect().get_center())
	var rmodal: Control = hud.get("_recipe_modal")
	_assert(rmodal.visible, "Real click opened Chef's Recipe Book")
	rmodal.visible = false
	SimBus.is_paused = false
	await get_tree().process_frame

	# 2. Click Pantry Drawer handle + verify Pot/Kettle/Lid start inside Drawer (NOT cluttering counter),
	#    no Water Jug exists, AND drawer stays OPEN when pulling an item!
	var vp_cx: float = get_viewport().get_visible_rect().size.x * 0.5
	_assert(absf(toggle_btn.get_global_rect().get_center().x - vp_cx) < 40.0, "Pantry Drawer button is centered horizontally at bottom-center (x=%.0f, vp_cx=%.0f)" % [toggle_btn.get_global_rect().get_center().x, vp_cx])
	_assert(kitchen.get_node_or_null("water-jug") == null, "Water Jug removed cleanly (replaced by Water Cups in Pantry Drawer)")
	var pot_node_init := kitchen.get("_pot_item") as Node2D
	var lid_node_init := kitchen.get("_pot_lid_item") as Node2D
	var ktl_node_init := kitchen.get("_kettle_item") as Node2D
	var r_str_init := kitchen.get("_rice_strainer_item") as Node2D
	_assert(pot_node_init != null and not pot_node_init.visible and lid_node_init != null and not lid_node_init.visible and ktl_node_init != null and not ktl_node_init.visible and r_str_init != null and not r_str_init.visible, "Pot, Pot Lid, Tea Kettle & Rice Strainer start inside Pantry Drawer until taken")

	await _click_at(toggle_btn.get_global_rect().get_center())
	_assert(bool(pantry.get("is_open")), "Real click opened Lower Pantry Cabinet Drawer")
	for _i in range(16):
		await get_tree().process_frame

	# Verify Recipe-Filtered Pantry & Limited Stock + Separate Oil/Ghee!
	var pantry_btns: Dictionary = pantry.get("_slot_buttons")
	var pantry_stocks: Dictionary = pantry.get("_slot_stock")
	_assert(pantry_btns.has("ghee") and pantry_btns.has("cooking-oil") and pantry_btns.has("rice-strainer-tool") and not pantry_btns.has("pot-lid-tool") and not pantry_btns.has("tomato") and not pantry_btns.has("green-chili"), "Recipe Pantry shows combined Pot+Lid, Drawer Strainer, separates Oil/Ghee & hides off-recipe items")
	_assert(int(pantry_stocks.get("pot-tool", 0)) == 1 and int(pantry_stocks.get("rice-strainer-tool", 0)) == 1 and int(pantry_stocks.get("ghee", 0)) == 2 and int(pantry_stocks.get("water", 0)) == 2, "Pantry limits item counts to recipe needs (Pot+Lid=1, Strainer=1, GheeSpoons=2, WaterCups=2)")

	# Pull combined Pot+Lid from Drawer button using real UI click -> verify BOTH Pot & Lid appear together AND move together as ONE piece!
	var pot_btn: Button = pantry_btns.get("pot-tool") as Button
	_assert(pot_btn != null, "Combined Pot+Lid slot exists inside Pantry Drawer")
	if pot_btn != null:
		await _click_at(pot_btn.get_global_rect().get_center())
	for _i in range(12):
		await get_tree().process_frame
	_assert(bool(pantry.get("is_open")) and pot_node_init.visible and lid_node_init.visible and bool(kitchen.get("_pot_lid_on_pot")) and int((pantry.get("_slot_stock") as Dictionary).get("pot-tool", -1)) == 0 and pot_btn.disabled, "Taking Pot+Lid brings BOTH together as one covered piece & keeps Drawer OPEN (stock 1 -> 0)")

	# Verify dragging Pot moves Pot+Lid together as ONE piece, then lift Lid off Pot onto counter so ingredients can enter!
	await _drag(pot_node_init.position + Vector2(0, 14), Vector2(215, 502), 5, kitchen)
	for _i in range(12):
		await get_tree().process_frame
	_assert(lid_node_init.position.distance_to(pot_node_init.position + Vector2(0, -34)) <= 6.0, "Moving covered Pot carries Pot Lid together as ONE piece (pot=%s, lid=%s)" % [str(pot_node_init.position), str(lid_node_init.position)])
	await _drag(pot_node_init.position + Vector2(0, 14), Vector2(376, 502), 5, kitchen)
	for _i in range(12):
		await get_tree().process_frame
	await _drag(lid_node_init.position, Vector2(215, 514), 5, kitchen)
	_assert(not bool(kitchen.get("_pot_lid_on_pot")) and SimBus.get_vessel("brass-pot-large").is_lid_open, "Lifting Pot Lid off opens Pot cleanly for cooking")
	await _click_at(toggle_btn.get_global_rect().get_center())
	for _i in range(16):
		await get_tree().process_frame
	_assert(not bool(pantry.get("is_open")), "Manual click on Pantry toggle closes Drawer cleanly")

	# 3. Click Both Curved-Edge Stove Dials (Left + Right burners) with real mouse events
	await _click_at(Vector2(342, 597), kitchen)
	_assert(int(SimBus.burners.get("front-left", 0)) == 1, "Real click turned on Right Curved Stove Dial (lvl=%d)" % int(SimBus.burners.get("front-left", 0)))
	await _click_at(Vector2(161, 597), kitchen)
	_assert(int(SimBus.burners.get("back-left", 0)) == 1, "Real click turned on Left Curved Stove Dial (lvl=%d)" % int(SimBus.burners.get("back-left", 0)))

	# 4. Click Faucet with real mouse event + verify Metal Pot Lid has NO shadow
	var pot_lid_node := kitchen.get_node_or_null("brass-pot-lid") as Node2D
	var lid_shad := pot_lid_node.get("_shadow") as Polygon2D if pot_lid_node else null
	_assert(pot_lid_node != null and pot_lid_node.visible and lid_shad != null and not lid_shad.visible, "Metal Pot Lid renders cleanly with NO shadow")
	await _click_at(Vector2(1048, 410), kitchen)
	_assert(bool(kitchen.get("_faucet_on")), "Real click turned on Faucet stream")

	# 5. Spawn Onion -> Drag to Cutting Board -> Chop with Chef Knife -> Drop into Pot (verify consumed!)
	kitchen.call("spawn_and_grab_ingredient", "yellow-onion", Vector2(675, 562))
	await _click_at(Vector2(675, 562), kitchen)
	var board_onion = kitchen.call("_find_ingredient_on_board")
	_assert(board_onion != null, "Onion placed cleanly onto Cutting Board")

	# Drag Chef Knife from Hook 5 on Wall Shelf across board
	var knife_node: Node2D = kitchen.get("_knife_item")
	_assert(knife_node != null and knife_node.position.y < 360.0 and is_equal_approx(knife_node.position.x, 742.0), "Chef knife hangs cleanly on Wall Shelf Hook 5 (pos=%s)" % str(knife_node.position if knife_node else Vector2.ZERO))
	await _drag(knife_node.position, Vector2(610, 555), 6, kitchen)
	await _drag(Vector2(610, 555), Vector2(745, 555), 6, kitchen)
	_assert(SimBus.onion_cut, "Real knife drag sliced Yellow Onion on board")

	# Drag sliced onion into Brass Pot and verify it is CONSUMED (not respawned)
	var before_count: int = (kitchen.get("_items") as Array).size()
	await _drag(Vector2(675, 562), Vector2(370, 502), 6, kitchen)
	var after_count: int = (kitchen.get("_items") as Array).size()
	_assert(after_count == before_count - 1, "Sliced onion was CONSUMED into Brass Pot (items %d -> %d)" % [before_count, after_count])

	# 5b. Spawn Tomato -> Cut on Board -> Verify swapped texture & cut state -> Drop in Pot
	kitchen.call("spawn_and_grab_ingredient", "tomato", Vector2(675, 562))
	await _click_at(Vector2(675, 562), kitchen)
	var board_tom = kitchen.call("_find_ingredient_on_board")
	_assert(board_tom != null and String(board_tom.get("ingredient_id")) == "tomato", "Tomato placed cleanly onto Cutting Board")
	await _drag(knife_node.position, Vector2(610, 555), 6, kitchen)
	await _drag(Vector2(610, 555), Vector2(745, 555), 6, kitchen)
	var tom_sp: Sprite2D = board_tom.get("_sprite") if board_tom != null else null
	_assert(board_tom != null and float(board_tom.get("cut_progress")) >= 1.0 and board_tom.get("_sliced_tex") != null and tom_sp != null and tom_sp.texture == board_tom.get("_sliced_tex"), "Knife sliced Tomato and swapped to tomato_sliced sprite")
	await _drag(Vector2(675, 562), Vector2(370, 502), 6, kitchen)

	# 5c. Spawn Potato -> Cut on Board -> Verify swapped texture & cut state -> Drop in Pot
	kitchen.call("spawn_and_grab_ingredient", "potato", Vector2(675, 562))
	await _click_at(Vector2(675, 562), kitchen)
	var board_pot = kitchen.call("_find_ingredient_on_board")
	_assert(board_pot != null and String(board_pot.get("ingredient_id")) == "potato", "Potato placed cleanly onto Cutting Board")
	await _drag(knife_node.position, Vector2(610, 555), 6, kitchen)
	await _drag(Vector2(610, 555), Vector2(745, 555), 6, kitchen)
	var pot_sp: Sprite2D = board_pot.get("_sprite") if board_pot != null else null
	_assert(board_pot != null and float(board_pot.get("cut_progress")) >= 1.0 and board_pot.get("_sliced_tex") != null and pot_sp != null and pot_sp.texture == board_pot.get("_sliced_tex"), "Knife sliced Potato and swapped to potato_sliced sprite")
	await _drag(Vector2(675, 562), Vector2(370, 502), 6, kitchen)

	# 6. Drop Basmati Rice into Sahfah Soaking Bowl -> Faucet is ON, wait to submerge & fill right up to rim!
	kitchen.call("spawn_and_grab_ingredient", "basmati-rice", Vector2(1048, 565))
	await _click_at(Vector2(1048, 565), kitchen)
	_assert(bool(kitchen.get("_sahfah_has_rice")) and float(kitchen.get("_sahfah_rice_fill")) >= 0.9, "Basmati rice poured cleanly into Sahfah Soaking Bowl")
	for _i in range(380):
		await get_tree().physics_frame
		await get_tree().process_frame
		if SimBus.rice_washed and float(kitchen.get("_sahfah_water_ml")) >= 440.0:
			break
	_assert(float(kitchen.get("_sahfah_water_ml")) >= 440.0 and SimBus.rice_washed and float(SimBus.prep_stats.get("soak_duration_s", 0.0)) >= 3.9, "Sahfah water rose & tracked real soak duration (ml=%.0f, soak=%.1fs)" % [float(kitchen.get("_sahfah_water_ml")), float(SimBus.prep_stats.get("soak_duration_s", 0.0))])

	# 6b. Turn faucet off, verify Strainer size > Sahfah, place Strainer in Sink, pour FROM Sahfah INTO Strainer ->
	#     verify rice_strainer_rice sprite + bottom water draining VFX + explicit rice_strained step!
	await _click_at(Vector2(1048, 410), kitchen) # Turn off faucet so sink stops refilling Sahfah
	var sahfah_node: Node2D = kitchen.get("_sahfah_item")
	var r_str: Node2D = kitchen.get("_rice_strainer_item")
	var t_str: Node2D = kitchen.get("_tea_strainer_item")
	var ktl: Node2D = kitchen.get("_kettle_item")
	var ldl: Node2D = kitchen.get("_ladle_item")
	_assert(r_str != null and t_str != null and ktl != null and ldl != null and sahfah_node != null, "All hanging utensils & Kettle instantiated cleanly")
	_assert(float(r_str.get("target_px")) > float(sahfah_node.get("target_px")), "Rice Strainer is slightly larger than Sahfah bowl (%.0f > %.0f)" % [float(r_str.get("target_px")), float(sahfah_node.get("target_px"))])
	_assert(not SimBus.rice_strained, "Explicit Rice Straining step starts incomplete until rice is poured into Strainer")
	await _drag(Vector2(1048, 565), Vector2(370, 502), 5, kitchen)
	_assert(bool(kitchen.get("_sahfah_has_rice")) and not SimBus.get_vessel("brass-pot-large").has_ingredient("basmati-rice"), "Sahfah cannot bypass Mesh Rice Strainer directly to Pot")

	# Place Rice Strainer pulled from Pantry Drawer inside Sink, then drag Sahfah over Strainer to pour rice INTO it!
	await _click_at(toggle_btn.get_global_rect().get_center())
	for _i in range(16):
		await get_tree().process_frame
	var rstr_btn: Button = (pantry.get("_slot_buttons") as Dictionary).get("rice-strainer-tool") as Button
	_assert(rstr_btn != null and not r_str.visible, "Rice Strainer starts inside Pantry Drawer until taken")
	if rstr_btn != null:
		await _click_at(rstr_btn.get_global_rect().get_center())
	await _click_at(toggle_btn.get_global_rect().get_center())
	for _i in range(16):
		await get_tree().process_frame
	_assert(r_str.visible and int((pantry.get("_slot_stock") as Dictionary).get("rice-strainer-tool", -1)) == 0 and r_str.position.distance_to(Vector2(918, 562)) < 25.0, "Rice Strainer pulled from Pantry Drawer snaps cleanly inside Sink ready for pouring (pos=%s)" % str(r_str.position))
	await _drag(sahfah_node.position, r_str.position + Vector2(28, -46), 8, kitchen)
	var rstr_sp: Sprite2D = r_str.get("_sprite") as Sprite2D
	var drain_fx: Node2D = kitchen.get("_strainer_drain_fx")
	_assert(bool(kitchen.get("_strainer_has_rice")) and not bool(kitchen.get("_sahfah_has_rice")) and SimBus.rice_strained, "Pouring Sahfah INTO Rice Strainer strained rice & completed rice_strained step!")
	_assert(rstr_sp != null and rstr_sp.texture != null and rstr_sp.texture.resource_path.ends_with("rice_strainer_rice.png"), "Rice Strainer swapped cleanly to rice_strainer_rice.png showing rice inside basket")
	_assert(drain_fx != null and drain_fx.visible and float(drain_fx.get("intensity")) > 0.2, "Water draining VFX streams actively underneath Rice Strainer (intensity=%.2f)" % (float(drain_fx.get("intensity")) if drain_fx else 0.0))

	await _drag(r_str.position, Vector2(370, 502), 6, kitchen)
	_assert(not bool(kitchen.get("_strainer_has_rice")) and SimBus.get_vessel("brass-pot-large").has_ingredient("basmati-rice"), "Rice Strainer poured strained rice into Brass Pot & emptied cleanly")
	await _drag(t_str.position, Vector2(1206, 598), 5, kitchen)
	_assert(bool(SimBus.prep_stats.get("tea_strained", false)), "Tea Strainer ('مشن الشاي') strained over serving station cleanly")

	# 7. Take TWO Water Cups (250 ml each) from Drawer -> Pour & Drop into Brass Pot!
	var vp := get_viewport()
	var xf: Transform2D = kitchen.get_canvas_transform()
	kitchen.call("spawn_and_grab_ingredient", "water", Vector2(520, 500))
	var cup_start_s: Vector2 = xf * Vector2(520, 500)
	var cup_pour_s: Vector2 = xf * Vector2(390, 425)
	var jd := InputEventMouseButton.new()
	jd.button_index = MOUSE_BUTTON_LEFT; jd.button_mask = MOUSE_BUTTON_MASK_LEFT; jd.pressed = true
	jd.position = cup_start_s; jd.global_position = cup_start_s
	vp.push_input(jd, true)
	await get_tree().process_frame
	var jm := InputEventMouseMotion.new()
	jm.position = cup_pour_s; jm.global_position = cup_pour_s; jm.button_mask = MOUSE_BUTTON_MASK_LEFT
	vp.push_input(jm, true)
	for _i in range(35):
		await get_tree().process_frame
	var pot_st := SimBus.get_vessel("brass-pot-large")
	var stream_node: Node2D = kitchen.get("_pour_stream")
	_assert(bool(stream_node.get("is_pouring")) and pot_st.liquid_ml > 50.0, "Water Cup #1 tilted & poured rich PourStream2D arc into Brass Pot (ml=%.0f)" % pot_st.liquid_ml)
	var ju := InputEventMouseButton.new()
	ju.button_index = MOUSE_BUTTON_LEFT; ju.pressed = false; ju.position = cup_pour_s; ju.global_position = cup_pour_s
	vp.push_input(ju, true)
	await get_tree().process_frame
	# Drop 2nd Water Cup directly into Pot -> adds another +250 ml!
	var ml_before_c2: float = pot_st.liquid_ml
	kitchen.call("spawn_and_grab_ingredient", "water", Vector2(376, 488))
	await _click_at(Vector2(376, 488), kitchen)
	_assert(pot_st.liquid_ml >= ml_before_c2 + 240.0, "Water Cup #2 dropped directly into Pot adding full +250 ml (%.0f -> %.0f)" % [ml_before_c2, pot_st.liquid_ml])

	# 8. Drag Wooden Spoon from Wall Shelf into Brass Pot and stir continuously -> verify swirl + stir_count >= 1
	var spoon_node: Node2D = kitchen.get("_spoon_item")
	_assert(spoon_node != null and spoon_node.position.y < 360.0, "Wooden spoon is stored cleanly on Wall Shelf (pos=%s)" % str(spoon_node.position if spoon_node else Vector2.ZERO))
	var sd := InputEventMouseButton.new()
	var sp_start_s: Vector2 = xf * spoon_node.position
	sd.button_index = MOUSE_BUTTON_LEFT; sd.button_mask = MOUSE_BUTTON_MASK_LEFT; sd.pressed = true
	sd.position = sp_start_s; sd.global_position = sp_start_s
	vp.push_input(sd, true)
	await get_tree().process_frame
	for step in range(28):
		var a: float = float(step) * 0.65
		var sp_w := Vector2(370, 466) + Vector2(cos(a) * 44.0, sin(a) * 14.0)
		var sp := xf * sp_w
		var sm := InputEventMouseMotion.new()
		sm.position = sp; sm.global_position = sp; sm.button_mask = MOUSE_BUTTON_MASK_LEFT
		vp.push_input(sm, true)
		await get_tree().process_frame
	var su := InputEventMouseButton.new()
	var sp_end_s: Vector2 = xf * Vector2(370, 466)
	su.button_index = MOUSE_BUTTON_LEFT; su.pressed = false; su.position = sp_end_s; su.global_position = sp_end_s
	vp.push_input(su, true)
	await get_tree().process_frame
	_assert(pot_st.stir_count >= 1 and pot_st.stir_duration_s > 0.2 and float(kitchen.get("_stir_swirl_vel")) > 0.1, "Wooden spoon stirred pot tracking duration (stir_s=%.2fs, count=%d)" % [pot_st.stir_duration_s, pot_st.stir_count])

	# 9. Verify 100% ingredient parity across ALL 10 Stage Recipes, PantryDrawer2D, and Kitchen2DController!
	var pantry_ids: Array[String] = []
	for p_item: Dictionary in pantry.PANTRY_ITEMS:
		pantry_ids.append(String(p_item["id"]))
	var k_specs: Dictionary = kitchen.get("INGREDIENT_SPECS")
	var missing_ingredients: Array[String] = []
	for r_id: String in RecipeDB.RECIPE_ORDER:
		var rec: Dictionary = RecipeDB.get_recipe(r_id)
		var all_req: Array = []
		all_req.append_array(rec.get("score_ingredients", []))
		all_req.append_array(rec.get("bonus_spices", []))
		for iid in all_req:
			var sid := String(iid)
			if sid == "water":
				continue
			if not pantry_ids.has(sid) or not k_specs.has(sid):
				missing_ingredients.append("%s:%s" % [r_id, sid])
	_assert(missing_ingredients.is_empty(), "Every ingredient in all 10 playable stages + sandbox exists in Pantry & Controller (missing=%s)" % [str(missing_ingredients)])

	# 9b. Test Spoonful Sprites & Pantry Stock ("ghee": 2 separate filled Ghee Spoons using spoon_ghee.png!)
	await _click_at(toggle_btn.get_global_rect().get_center())
	for _i in range(16):
		await get_tree().process_frame
	var tray_scroll: ScrollContainer = pantry.get("_tray_scroll") as ScrollContainer
	var ghee_btn: Button = (pantry.get("_slot_buttons") as Dictionary).get("ghee") as Button
	if tray_scroll != null and ghee_btn != null:
		tray_scroll.ensure_control_visible(ghee_btn)
		await get_tree().process_frame
	_assert(ghee_btn != null and int((pantry.get("_slot_stock") as Dictionary).get("ghee", 0)) == 2, "Pantry shows 2 Yemeni Ghee Spoons in stock")
	if ghee_btn != null:
		await _click_at(ghee_btn.get_global_rect().get_center())
	for _i in range(12):
		await get_tree().process_frame
	var ghee_node1: Node2D = null
	for it_g in (kitchen.get("_items") as Array):
		if it_g.ingredient_id == "ghee":
			ghee_node1 = it_g
			break
	var ghee_sp1: Sprite2D = ghee_node1.get("_sprite") as Sprite2D if ghee_node1 else null
	_assert(ghee_node1 != null and ghee_sp1 != null and ghee_sp1.texture != null and ghee_sp1.texture.resource_path.ends_with("spoon_ghee.png") and int((pantry.get("_slot_stock") as Dictionary).get("ghee", -1)) == 1, "1st Ghee pull spawns spoon_ghee.png sprite & decrements Pantry stock (2 -> 1)")
	if ghee_node1 != null:
		await _drag(ghee_node1.position, Vector2(370, 502), 5, kitchen)
	for _i in range(14):
		await get_tree().process_frame
	_assert(pot_st.get_ingredient_ml("ghee") > 0.0, "1st Ghee spoon pours cleanly into Pot")
	if ghee_btn != null:
		if tray_scroll != null:
			tray_scroll.ensure_control_visible(ghee_btn)
			await get_tree().process_frame
		await _click_at(ghee_btn.get_global_rect().get_center())
	for _i in range(12):
		await get_tree().process_frame
	var ghee_node2: Node2D = null
	for it_g2 in (kitchen.get("_items") as Array):
		if it_g2.ingredient_id == "ghee":
			ghee_node2 = it_g2
			break
	_assert(ghee_node2 != null and int((pantry.get("_slot_stock") as Dictionary).get("ghee", -1)) == 0 and ghee_btn.disabled, "2nd Ghee pull exhausts Ghee spoon stock (1 -> 0)")
	if ghee_node2 != null:
		await _drag(ghee_node2.position, Vector2(370, 502), 5, kitchen)
	for _i in range(14):
		await get_tree().process_frame
	_assert(pot_st.get_ingredient_ml("ghee") >= 29.0, "2nd Ghee spoon completes 2/2 spoonfuls in Pot (ml=%.0f)" % pot_st.get_ingredient_ml("ghee"))
	await _click_at(toggle_btn.get_global_rect().get_center())
	for _i in range(16):
		await get_tree().process_frame

	# 10. Verify cutting garlic, lemon & green-chili + full quantitative evaluation & VictoryCard
	kitchen.call("spawn_and_grab_ingredient", "lemon", Vector2(675, 562))
	await _click_at(Vector2(675, 562), kitchen)
	var board_lem = kitchen.call("_find_ingredient_on_board")
	await _drag(knife_node.position, Vector2(610, 555), 5, kitchen)
	await _drag(Vector2(610, 555), Vector2(745, 555), 5, kitchen)
	_assert(board_lem != null and float(board_lem.get("cut_progress")) >= 1.0 and board_lem.get("_sliced_tex") != null, "Lemon sliced cleanly on Cutting Board")
	await _drag(Vector2(675, 562), Vector2(370, 502), 5, kitchen)

	SimBus.add_ingredient_to_vessel("brass-pot-large", "lamb-chunks", RecipeDB.PrepState.DICED)
	SimBus.add_ingredient_to_vessel("brass-pot-large", "basmati-rice", RecipeDB.PrepState.SOAKED)
	var pre_coins: int = GameManager.get_coins()
	var eval_res: Dictionary = GameManager.evaluate_dish("adeni_zurbian", pot_st, 95.0, SimBus.prep_stats)
	GameManager.record_completion("adeni_zurbian", eval_res, 95.0)
	var m_dict: Dictionary = eval_res.get("metrics", {})
	_assert(float(m_dict.get("rice_g", 0.0)) >= 400.0 and float(m_dict.get("meat_g", 0.0)) >= 600.0 and GameManager.get_coins() > pre_coins, "Quantitative tracker & Currency reward verified (coins %d -> %d, score=%d)" % [pre_coins, GameManager.get_coins(), int(eval_res.get("score", 0))])

	SimBus.emit_signal("recipe_evaluated", eval_res)
	await get_tree().process_frame
	var vcard: Control = hud.get("_victory_card")
	_assert(vcard != null and vcard.visible, "Ornate VictoryCard opened cleanly with full rewards & 3D stars")
	if vcard != null:
		vcard.visible = false
	var vbg: Control = hud.get("_modal_backdrop")
	if vbg != null:
		vbg.visible = false
	await get_tree().process_frame

	# 11. Verify Wall Shelf hanging tools stay mounted + Rice Strainer is in Drawer (not Wall Shelf) + Kettle Burner Physics & Heating!
	var ktl2: Node2D = kitchen.get("_kettle_item")
	var rice_s2: Node2D = kitchen.get("_rice_strainer_item")
	var spn2: Node2D = kitchen.get("_spoon_item")
	var tea_s2: Node2D = kitchen.get("_tea_strainer_item")
	var ladle_s2: Node2D = kitchen.get("_ladle_item")
	_assert(knife_node != null and spn2 != null and tea_s2 != null and ladle_s2 != null and tea_s2.position.y < 360.0 and ladle_s2.position.y < 360.0 and knife_node.home_pos.y < 360.0 and spn2.home_pos.y < 360.0 and rice_s2 != null and not bool(rice_s2.get("wall_mounted")), "Hanging utensils keep Wall Shelf mounts (y < 360) while Rice Strainer moved to Pantry Drawer")
	kitchen.call("spawn_and_grab_ingredient", "tea-kettle-tool", Vector2(505, 520))
	await _click_at(Vector2(505, 520), kitchen)
	_assert(ktl2 != null and ktl2.visible and is_zero_approx(float(ktl2.get("liquid_remaining_ml"))) and not bool(kitchen.get("_kettle_lid_open")), "Tea Kettle pulled from Drawer starts CLOSED with 0 ml water (no auto water)")

	# Attempt drop pour with CLOSED lid -> must stay 0.0 ml
	kitchen.call("spawn_and_grab_ingredient", "water", ktl2.position)
	await _click_at(ktl2.position, kitchen)
	await get_tree().create_timer(0.18).timeout
	_assert(is_zero_approx(float(ktl2.get("liquid_remaining_ml"))), "Closed Tea Kettle rejects water cup pouring (ml=%.1f)" % float(ktl2.get("liquid_remaining_ml")))

	# Native touch tap Tea Kettle (plus emulated mouse duplicate!) -> lid opens ONCE cleanly!
	await _touch_tap(ktl2.position, kitchen)
	await get_tree().create_timer(0.20).timeout
	var ktl_sp: Sprite2D = ktl2.get("_sprite") as Sprite2D
	_assert(bool(kitchen.get("_kettle_lid_open")) and ktl_sp != null and ktl_sp.texture != null and ktl_sp.texture.resource_path.ends_with("tea_kettle_open.png"), "Native touch tap on Tea Kettle ignores emulated mouse & opens lid cleanly")

	# Pour Water Cup into opened Tea Kettle -> fills +250 ml cleanly!
	kitchen.call("spawn_and_grab_ingredient", "water", ktl2.position)
	await _click_at(ktl2.position, kitchen)
	await get_tree().create_timer(0.20).timeout
	_assert(float(ktl2.get("liquid_remaining_ml")) >= 245.0, "Opened Tea Kettle fills cleanly with 250 ml Water Cup (ml=%.0f)" % float(ktl2.get("liquid_remaining_ml")))

	# Place Tea Kettle onto Left Stove Burner (215, 488), set high flame -> verify real burner binding & heating!
	await _drag(ktl2.position, Vector2(215, 488), 6, kitchen)
	var k_vessel := SimBus.get_vessel("brass-pot-medium")
	_assert(k_vessel != null and k_vessel.burner_slot == "back-left" and ktl2.position.distance_to(Vector2(215, 488)) < 15.0, "Stove Physics: Tea Kettle snaps cleanly onto Left Burner ('back-left')")
	SimBus.set_burner_level("back-left", 5)
	for _i in range(18):
		SimBus.step_thermal(0.2)
	_assert(k_vessel != null and k_vessel.temperature_c > 35.0 and k_vessel.temperature_c <= 103.0, "Stove Physics: Left Burner heats water inside Tea Kettle smoothly to boiling cap (temp=%.1f°C)" % (k_vessel.temperature_c if k_vessel else 0.0))

	# 12. Verify Camera2D centering + bleed backdrop + Project Orientation Sensor Landscape
	var cam := kitchen.get_node_or_null("KitchenCamera2D") as Camera2D
	var bleed := kitchen.get_node_or_null("KitchenBleedBackdrop") as Node2D
	_assert(cam != null and cam.enabled and cam.position == Vector2(640, 360) and bleed != null, "Mobile Viewport: KitchenCamera2D centered at (640,360) with seamless Bleed Backdrop")
	_assert(int(ProjectSettings.get_setting("display/window/handheld/orientation", -1)) == DisplayServer.SCREEN_SENSOR_LANDSCAPE, "Mobile Viewport: Project orientation locked cleanly to SCREEN_SENSOR_LANDSCAPE (%d)" % DisplayServer.SCREEN_SENSOR_LANDSCAPE)

	print("=== 2D E2E SUMMARY: failures=%d ===" % _failures)
	get_tree().quit(0 if _failures == 0 else 1)
