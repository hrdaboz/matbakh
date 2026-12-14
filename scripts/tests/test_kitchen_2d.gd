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


func _click_at(pos: Vector2) -> void:
	var vp := get_viewport()
	var d := InputEventMouseButton.new()
	d.button_index = MOUSE_BUTTON_LEFT
	d.button_mask = MOUSE_BUTTON_MASK_LEFT
	d.pressed = true
	d.position = pos
	d.global_position = pos
	vp.push_input(d, true)
	await get_tree().process_frame
	var u := InputEventMouseButton.new()
	u.button_index = MOUSE_BUTTON_LEFT
	u.button_mask = 0
	u.pressed = false
	u.position = pos
	u.global_position = pos
	vp.push_input(u, true)
	await get_tree().process_frame


func _drag(from_pos: Vector2, to_pos: Vector2, steps: int = 6) -> void:
	var vp := get_viewport()
	var d := InputEventMouseButton.new()
	d.button_index = MOUSE_BUTTON_LEFT
	d.button_mask = MOUSE_BUTTON_MASK_LEFT
	d.pressed = true
	d.position = from_pos
	d.global_position = from_pos
	vp.push_input(d, true)
	await get_tree().process_frame
	for i in range(1, steps + 1):
		var p: Vector2 = from_pos.lerp(to_pos, float(i) / float(steps))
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
	u.position = to_pos
	u.global_position = to_pos
	vp.push_input(u, true)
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

	# 2. Click Pantry Drawer handle with real mouse event (centered at bottom-center)
	_assert(absf(toggle_btn.get_global_rect().get_center().x - 640.0) < 40.0, "Pantry Drawer button is centered horizontally at bottom-center (x=%.0f)" % toggle_btn.get_global_rect().get_center().x)
	await _click_at(toggle_btn.get_global_rect().get_center())
	_assert(bool(pantry.get("is_open")), "Real click opened Lower Pantry Cabinet Drawer")
	for _i in range(16):
		await get_tree().process_frame

	# 3. Click Both Curved-Edge Stove Dials (Left + Right burners) with real mouse events
	await _click_at(Vector2(342, 597))
	_assert(int(SimBus.burners.get("front-left", 0)) == 1, "Real click turned on Right Curved Stove Dial (lvl=%d)" % int(SimBus.burners.get("front-left", 0)))
	await _click_at(Vector2(161, 597))
	_assert(int(SimBus.burners.get("back-left", 0)) == 1, "Real click turned on Left Curved Stove Dial (lvl=%d)" % int(SimBus.burners.get("back-left", 0)))

	# 4. Click Faucet with real mouse event + verify Metal Pot Lid has NO shadow
	var pot_lid_node := kitchen.get_node_or_null("brass-pot-lid") as Node2D
	var lid_shad := pot_lid_node.get("_shadow") as Polygon2D if pot_lid_node else null
	_assert(pot_lid_node != null and lid_shad != null and not lid_shad.visible, "Metal Pot Lid renders cleanly with NO shadow")
	await _click_at(Vector2(1048, 410))
	_assert(bool(kitchen.get("_faucet_on")), "Real click turned on Faucet stream")

	# 5. Spawn Onion -> Drag to Cutting Board -> Chop with Chef Knife -> Drop into Pot (verify consumed!)
	kitchen.call("spawn_and_grab_ingredient", "yellow-onion", Vector2(675, 562))
	await _click_at(Vector2(675, 562))
	var board_onion = kitchen.call("_find_ingredient_on_board")
	_assert(board_onion != null, "Onion placed cleanly onto Cutting Board")

	# Drag Chef Knife from Hook 5 on Wall Shelf across board
	var knife_node: Node2D = kitchen.get("_knife_item")
	_assert(knife_node != null and knife_node.position.y < 360.0 and is_equal_approx(knife_node.position.x, 742.0), "Chef knife hangs cleanly on Wall Shelf Hook 5 (pos=%s)" % str(knife_node.position if knife_node else Vector2.ZERO))
	await _drag(knife_node.position, Vector2(610, 555), 6)
	await _drag(Vector2(610, 555), Vector2(745, 555), 6)
	_assert(SimBus.onion_cut, "Real knife drag sliced Yellow Onion on board")

	# Drag sliced onion into Brass Pot and verify it is CONSUMED (not respawned)
	var before_count: int = (kitchen.get("_items") as Array).size()
	await _drag(Vector2(675, 562), Vector2(370, 502), 6)
	var after_count: int = (kitchen.get("_items") as Array).size()
	_assert(after_count == before_count - 1, "Sliced onion was CONSUMED into Brass Pot (items %d -> %d)" % [before_count, after_count])

	# 5b. Spawn Tomato -> Cut on Board -> Verify swapped texture & cut state -> Drop in Pot
	kitchen.call("spawn_and_grab_ingredient", "tomato", Vector2(675, 562))
	await _click_at(Vector2(675, 562))
	var board_tom = kitchen.call("_find_ingredient_on_board")
	_assert(board_tom != null and String(board_tom.get("ingredient_id")) == "tomato", "Tomato placed cleanly onto Cutting Board")
	await _drag(knife_node.position, Vector2(610, 555), 6)
	await _drag(Vector2(610, 555), Vector2(745, 555), 6)
	var tom_sp: Sprite2D = board_tom.get("_sprite") if board_tom != null else null
	_assert(board_tom != null and float(board_tom.get("cut_progress")) >= 1.0 and board_tom.get("_sliced_tex") != null and tom_sp != null and tom_sp.texture == board_tom.get("_sliced_tex"), "Knife sliced Tomato and swapped to tomato_sliced sprite")
	await _drag(Vector2(675, 562), Vector2(370, 502), 6)

	# 5c. Spawn Potato -> Cut on Board -> Verify swapped texture & cut state -> Drop in Pot
	kitchen.call("spawn_and_grab_ingredient", "potato", Vector2(675, 562))
	await _click_at(Vector2(675, 562))
	var board_pot = kitchen.call("_find_ingredient_on_board")
	_assert(board_pot != null and String(board_pot.get("ingredient_id")) == "potato", "Potato placed cleanly onto Cutting Board")
	await _drag(knife_node.position, Vector2(610, 555), 6)
	await _drag(Vector2(610, 555), Vector2(745, 555), 6)
	var pot_sp: Sprite2D = board_pot.get("_sprite") if board_pot != null else null
	_assert(board_pot != null and float(board_pot.get("cut_progress")) >= 1.0 and board_pot.get("_sliced_tex") != null and pot_sp != null and pot_sp.texture == board_pot.get("_sliced_tex"), "Knife sliced Potato and swapped to potato_sliced sprite")
	await _drag(Vector2(675, 562), Vector2(370, 502), 6)

	# 6. Drop Basmati Rice into Sahfah Soaking Bowl -> Faucet is ON, wait to submerge & fill right up to rim!
	kitchen.call("spawn_and_grab_ingredient", "basmati-rice", Vector2(1048, 565))
	await _click_at(Vector2(1048, 565))
	_assert(bool(kitchen.get("_sahfah_has_rice")) and float(kitchen.get("_sahfah_rice_fill")) >= 0.9, "Basmati rice poured cleanly into Sahfah Soaking Bowl")
	for _i in range(380):
		await get_tree().physics_frame
		await get_tree().process_frame
		if SimBus.rice_washed and float(kitchen.get("_sahfah_water_ml")) >= 440.0:
			break
	_assert(float(kitchen.get("_sahfah_water_ml")) >= 440.0 and SimBus.rice_washed and float(SimBus.prep_stats.get("soak_duration_s", 0.0)) >= 3.9, "Sahfah water rose & tracked real soak duration (ml=%.0f, soak=%.1fs)" % [float(kitchen.get("_sahfah_water_ml")), float(SimBus.prep_stats.get("soak_duration_s", 0.0))])

	# 6b. Turn faucet off, then test Rice Strainer ("مشن الأرز") draining & scooping soaked rice -> Pot + Tea Strainer ("مشن الشاي") + Kettle & Ladle!
	await _click_at(Vector2(1048, 410)) # Turn off faucet so sink stops refilling Sahfah
	var r_str: Node2D = kitchen.get("_rice_strainer_item")
	var t_str: Node2D = kitchen.get("_tea_strainer_item")
	var ktl: Node2D = kitchen.get("_kettle_item")
	var ldl: Node2D = kitchen.get("_ladle_item")
	_assert(r_str != null and t_str != null and ktl != null and ldl != null, "All 4 new utensils (Rice Strainer, Tea Strainer, Tea Kettle, Ladle) spawned cleanly")
	await _drag(r_str.position, Vector2(1048, 565), 6)
	_assert(bool(kitchen.get("_strainer_has_rice")) and not bool(kitchen.get("_sahfah_has_rice")), "Rice Strainer ('مشن الأرز') strained water & scooped soaked rice cleanly")
	await get_tree().create_timer(0.22).timeout
	await _drag(r_str.position, Vector2(370, 502), 6)
	_assert(not bool(kitchen.get("_strainer_has_rice")) and SimBus.get_vessel("brass-pot-large").has_ingredient("basmati-rice"), "Rice Strainer poured strained soaked rice into Brass Pot")
	await _drag(t_str.position, Vector2(1206, 598), 5)
	_assert(bool(SimBus.prep_stats.get("tea_strained", false)), "Tea Strainer ('مشن الشاي') strained over serving station cleanly")

	# 7. Pour Water from Jug into Brass Pot & verify PourStream2D + liquid
	var vp := get_viewport()
	var jd := InputEventMouseButton.new()
	jd.button_index = MOUSE_BUTTON_LEFT; jd.button_mask = MOUSE_BUTTON_MASK_LEFT; jd.pressed = true
	jd.position = Vector2(62, 515); jd.global_position = Vector2(62, 515)
	vp.push_input(jd, true)
	await get_tree().process_frame
	var jm := InputEventMouseMotion.new()
	jm.position = Vector2(302, 430); jm.global_position = Vector2(302, 430); jm.button_mask = MOUSE_BUTTON_MASK_LEFT
	vp.push_input(jm, true)
	for _i in range(35):
		await get_tree().process_frame
	var pot_st := SimBus.get_vessel("brass-pot-large")
	var stream_node: Node2D = kitchen.get("_pour_stream")
	_assert(bool(stream_node.get("is_pouring")) and pot_st.liquid_ml > 50.0, "Water Jug tilted & poured rich PourStream2D arc into Brass Pot (ml=%.0f)" % pot_st.liquid_ml)
	var ju := InputEventMouseButton.new()
	ju.button_index = MOUSE_BUTTON_LEFT; ju.pressed = false; ju.position = Vector2(302, 430); ju.global_position = Vector2(302, 430)
	vp.push_input(ju, true)
	await get_tree().process_frame

	# 8. Drag Wooden Spoon from Wall Shelf into Brass Pot and stir continuously -> verify swirl + stir_count >= 1
	var spoon_node: Node2D = kitchen.get("_spoon_item")
	_assert(spoon_node != null and spoon_node.position.y < 360.0, "Wooden spoon is stored cleanly on Wall Shelf (pos=%s)" % str(spoon_node.position if spoon_node else Vector2.ZERO))
	var sd := InputEventMouseButton.new()
	sd.button_index = MOUSE_BUTTON_LEFT; sd.button_mask = MOUSE_BUTTON_MASK_LEFT; sd.pressed = true
	sd.position = spoon_node.position; sd.global_position = spoon_node.position
	vp.push_input(sd, true)
	await get_tree().process_frame
	for step in range(28):
		var a: float = float(step) * 0.65
		var sp := Vector2(370, 466) + Vector2(cos(a) * 44.0, sin(a) * 14.0)
		var sm := InputEventMouseMotion.new()
		sm.position = sp; sm.global_position = sp; sm.button_mask = MOUSE_BUTTON_MASK_LEFT
		vp.push_input(sm, true)
		await get_tree().process_frame
	var su := InputEventMouseButton.new()
	su.button_index = MOUSE_BUTTON_LEFT; su.pressed = false; su.position = Vector2(370, 466); su.global_position = Vector2(370, 466)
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

	# 10. Verify cutting garlic, lemon & green-chili + full quantitative evaluation & VictoryCard
	kitchen.call("spawn_and_grab_ingredient", "lemon", Vector2(675, 562))
	await _click_at(Vector2(675, 562))
	var board_lem = kitchen.call("_find_ingredient_on_board")
	await _drag(knife_node.position, Vector2(610, 555), 5)
	await _drag(Vector2(610, 555), Vector2(745, 555), 5)
	_assert(board_lem != null and float(board_lem.get("cut_progress")) >= 1.0 and board_lem.get("_sliced_tex") != null, "Lemon sliced cleanly on Cutting Board")
	await _drag(Vector2(675, 562), Vector2(370, 502), 5)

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

	# 11. Verify Wall Shelf tools layout + Tea Kettle empty start + tap-to-open lid & manual water fill
	var ktl2: Node2D = kitchen.get("_kettle_item")
	var rice_s2: Node2D = kitchen.get("_rice_strainer_item")
	var tea_s2: Node2D = kitchen.get("_tea_strainer_item")
	var ladle_s2: Node2D = kitchen.get("_ladle_item")
	_assert(ktl2 != null and rice_s2 != null and tea_s2 != null and ladle_s2 != null and ktl2.position.y < 360.0 and rice_s2.position.y < 360.0 and tea_s2.position.y < 360.0 and ladle_s2.position.y < 360.0, "All hanging utensils & Kettle placed cleanly on Wall Shelf (y < 360)")
	_assert(is_zero_approx(float(ktl2.get("liquid_remaining_ml"))) and not bool(kitchen.get("_kettle_lid_open")), "Tea Kettle starts CLOSED with 0 ml water (no auto water)")

	# Attempt pour with CLOSED lid -> must stay 0.0 ml
	var pour_pt: Vector2 = ktl2.position + Vector2(56, 8)
	var j2d := InputEventMouseButton.new()
	j2d.button_index = MOUSE_BUTTON_LEFT; j2d.button_mask = MOUSE_BUTTON_MASK_LEFT; j2d.pressed = true
	j2d.position = Vector2(62, 515); j2d.global_position = Vector2(62, 515)
	vp.push_input(j2d, true)
	await get_tree().process_frame
	var j2m := InputEventMouseMotion.new()
	j2m.position = pour_pt; j2m.global_position = pour_pt; j2m.button_mask = MOUSE_BUTTON_MASK_LEFT
	vp.push_input(j2m, true)
	for _i in range(18):
		await get_tree().process_frame
	var j2u := InputEventMouseButton.new()
	j2u.button_index = MOUSE_BUTTON_LEFT; j2u.pressed = false; j2u.position = pour_pt; j2u.global_position = pour_pt
	vp.push_input(j2u, true)
	await get_tree().create_timer(0.22).timeout
	_assert(is_zero_approx(float(ktl2.get("liquid_remaining_ml"))), "Closed Tea Kettle rejects automatic/manual water pouring (ml=%.1f)" % float(ktl2.get("liquid_remaining_ml")))

	# Tap Tea Kettle -> lid opens -> pour water cleanly!
	await _click_at(ktl2.position)
	await get_tree().create_timer(0.20).timeout
	var ktl_sp: Sprite2D = ktl2.get("_sprite") as Sprite2D
	_assert(bool(kitchen.get("_kettle_lid_open")) and ktl_sp != null and ktl_sp.texture != null and ktl_sp.texture.resource_path.ends_with("tea_kettle_open.png"), "Tapping Tea Kettle opens lid cleanly (tea_kettle_open.png)")

	j2d.pressed = true; j2d.position = Vector2(62, 515); j2d.global_position = Vector2(62, 515)
	vp.push_input(j2d, true)
	await get_tree().process_frame
	vp.push_input(j2m, true)
	for _i in range(30):
		await get_tree().physics_frame
		await get_tree().process_frame
	vp.push_input(j2u, true)
	await get_tree().create_timer(0.20).timeout
	_assert(float(ktl2.get("liquid_remaining_ml")) > 50.0, "Opened Tea Kettle fills cleanly with water from Jug (ml=%.0f)" % float(ktl2.get("liquid_remaining_ml")))

	print("=== 2D E2E SUMMARY: failures=%d ===" % _failures)
	get_tree().quit(0 if _failures == 0 else 1)
