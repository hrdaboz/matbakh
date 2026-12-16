extends Node
## SimBus Autoload
## Centralized cooking simulation state & signals for physical interactions,
## thermal progression, pouring, cutting, stirring, burner levels, active vessel telemetry,
## and multi-recipe progression evaluation.

signal burner_changed(slot: String, level: int)
signal vessel_updated(vessel_id: String, state: ThermalModel.VesselState)
signal active_vessel_changed(vessel_id: String)
signal ingredient_prepped(item_id: String, ingredient_id: String, prep_state: int)
signal feedback_emitted(message_ar: String, severity: String) # "info" | "success" | "warn" | "error"
signal stage_changed(stage_index: int, stage_data: Dictionary)
signal recipe_evaluated(result: Dictionary)
signal interaction_state_changed(state_name: String, target_name: String)
signal hovered_item_changed(label: String, detail: String, screen_pos: Vector2)
signal camera_station_requested(station_id: String)
signal lighting_mood_changed(mood: String) # "day" | "evening"
signal reset_requested()
signal camera_shake_requested(intensity: float, duration: float)

var burners: Dictionary = {
	"front-left": 0,
	"front-right": 0,
	"back-left": 0,
	"back-right": 0,
}

var vessels: Dictionary = {} # vessel_id -> ThermalModel.VesselState
var current_recipe_id: String = "adeni_zurbian"
var current_stage_index: int = 0
var recipe_completed: bool = false
var lighting_mood: String = "day"
var elapsed_time_s: float = 0.0
var is_paused: bool = false
var last_evaluation: Dictionary = {}

# Compatibility & active recipe milestone flags
var rice_washed: bool = false
var rice_strained: bool = false
var onion_cut: bool = false
var pot_base_ready: bool = false
var rice_added_to_pot: bool = false
var pot_cooked_done: bool = false
var zurbian_served: bool = false
var primary_pot_id: String = "brass-pot-large"
var active_vessel_id: String = "brass-pot-large"

var prep_stats: Dictionary = {
	"rice_washed": false,
	"rice_strained": false,
	"cut_items_count": 0,
	"cut_ingredients": {},
	"washed_ingredients": {},
}

var _sim_accum: float = 0.0
var _last_served_vessel_id: String = ""
const SIM_STEP_DT: float = 0.2


func _ready() -> void:
	if is_instance_valid(GameManager):
		current_recipe_id = GameManager.current_recipe_id
		lighting_mood = String(GameManager.settings.get("lighting_mood", "day"))
	reset_simulation()


func reset_simulation(recipe_id_override: String = "") -> void:
	if not recipe_id_override.is_empty():
		current_recipe_id = recipe_id_override
	elif is_instance_valid(GameManager):
		current_recipe_id = GameManager.current_recipe_id

	var recipe: Dictionary = RecipeDB.get_recipe(current_recipe_id)
	primary_pot_id = String(recipe.get("primary_vessel", "brass-pot-large"))
	active_vessel_id = primary_pot_id

	burners = {
		"front-left": 0,
		"front-right": 0,
		"back-left": 0,
		"back-right": 0,
	}
	vessels.clear()
	for eq_id: String in RecipeDB.EQUIPMENT_SPECS.keys():
		var spec: Dictionary = RecipeDB.EQUIPMENT_SPECS[eq_id]
		var st := ThermalModel.VesselState.new(eq_id, String(spec.get("default_burner", "")))
		# Start primary pot open (and clay haradah open when it is the primary vessel!)
		st.is_lid_open = (eq_id != "enamel-pot" and eq_id != "clay-haradah") or (eq_id == primary_pot_id)
		vessels[eq_id] = st

	current_stage_index = 0
	recipe_completed = false
	elapsed_time_s = 0.0
	last_evaluation.clear()
	_last_served_vessel_id = ""

	rice_washed = false
	rice_strained = false
	onion_cut = false
	pot_base_ready = false
	rice_added_to_pot = false
	pot_cooked_done = false
	zurbian_served = false
	prep_stats = {
		"rice_washed": false,
		"rice_strained": false,
		"soak_duration_s": 0.0,
		"peak_water_ml": 0.0,
		"raw_uncut_added": 0,
		"cut_items_count": 0,
		"cut_ingredients": {},
		"washed_ingredients": {},
	}

	var stages: Array = recipe.get("stages", RecipeDB.ZURBIAN_STAGES)
	if not stages.is_empty():
		emit_signal("stage_changed", 0, stages[0])
	for slot: String in burners.keys():
		emit_signal("burner_changed", slot, 0)
	for v_id: String in vessels.keys():
		emit_signal("vessel_updated", v_id, vessels[v_id])
	emit_signal("active_vessel_changed", active_vessel_id)


func _process(delta: float) -> void:
	if is_paused:
		return
	if not recipe_completed:
		elapsed_time_s += delta
	_sim_accum += delta
	if _sim_accum < SIM_STEP_DT:
		return
	var step_dt: float = _sim_accum
	_sim_accum = 0.0
	step_thermal(step_dt)


func set_active_vessel(vessel_id: String) -> void:
	if vessel_id == "serving-dish" or not vessels.has(vessel_id):
		return
	if active_vessel_id != vessel_id:
		active_vessel_id = vessel_id
		emit_signal("active_vessel_changed", active_vessel_id)
		var st := get_vessel(vessel_id)
		if st != null:
			emit_signal("vessel_updated", vessel_id, st)


func step_thermal(dt: float) -> void:
	var any_active_burner: bool = false
	var max_burner_lvl: int = 0
	var max_pot_temp: float = 24.0
	var any_boiling: bool = false
	var any_sizzling: bool = false

	for slot: String in burners.keys():
		var lvl: int = int(burners[slot])
		if lvl > 0:
			any_active_burner = true
			max_burner_lvl = maxi(max_burner_lvl, lvl)

	for vessel_id: String in vessels.keys():
		var vessel: ThermalModel.VesselState = vessels[vessel_id]
		var spec: Dictionary = RecipeDB.EQUIPMENT_SPECS.get(vessel_id, {})
		if not spec.get("is_heat_vessel", false):
			continue
		var slot: String = vessel.burner_slot
		var burner_lvl: int = int(burners.get(slot, 0)) if not slot.is_empty() else 0
		var ev := ThermalModel.step_vessel(vessel, spec, burner_lvl, dt)
		max_pot_temp = maxf(max_pot_temp, vessel.temperature_c)
		if ev["boiling"]:
			any_boiling = true
		if vessel.temperature_c >= 94.0 and vessel.solid_grams > 30.0 and vessel.liquid_ml < 140.0 and burner_lvl > 0:
			any_sizzling = true
		if ev["cooked"]:
			var nm: String = _eq_name(vessel_id)
			emit_feedback(_tr("نضج «%s»! حان وقت التقديم." % nm, "\"%s\" is cooked! Ready to plate." % nm), "success")
		if ev["overheated"]:
			var nm2: String = _eq_name(vessel_id)
			emit_feedback(_tr("تنبيه: حرارة «%s» مرتفعة جداً بدون سوائل!" % nm2, "Warning: \"%s\" is overheating dry!" % nm2), "warn")
		if ev["burning"]:
			var nm3: String = _eq_name(vessel_id)
			emit_feedback(_tr("تحذير: المحتوى يحترق في «%s» — خفّض الحرارة!" % nm3, "Alert: Food is burning in \"%s\" — lower heat!" % nm3), "error")
			emit_signal("camera_shake_requested", 0.012, 0.25)
		emit_signal("vessel_updated", vessel_id, vessel)

	SoundSynth.update_ambience(max_burner_lvl if any_active_burner else 0, any_boiling or max_pot_temp > 92.0, any_sizzling)
	_evaluate_progression()


func cycle_burner(slot: String) -> int:
	var next_lvl: int = (int(burners.get(slot, 0)) + 1) % 6
	return set_burner_level(slot, next_lvl)


func set_burner_level(slot: String, level: int) -> int:
	if not burners.has(slot):
		return 0
	var clamped: int = clampi(level, 0, 5)
	burners[slot] = clamped
	emit_signal("burner_changed", slot, clamped)
	SoundSynth.play_stove_ignition()

	# Switch active telemetry to whichever vessel sits on this burner
	for v_id: String in vessels.keys():
		var v: ThermalModel.VesselState = vessels[v_id]
		if v.burner_slot == slot:
			set_active_vessel(v_id)
			break

	var spec: Dictionary = RecipeDB.HEAT_SPECS[clamped]
	var slot_lbl: String = String(RecipeDB.BURNER_SLOTS[slot].get("label_en" if _is_en() else "label_ar", slot))
	var heat_lbl: String = String(spec.get("label_en" if _is_en() else "label_ar", ""))
	emit_feedback("%s: %s (%d/5)" % [slot_lbl, heat_lbl, clamped], "warn" if clamped >= 4 else "info")
	_evaluate_progression()
	return clamped


func get_vessel(vessel_id: String) -> ThermalModel.VesselState:
	return vessels.get(vessel_id, null)


func set_vessel_burner(vessel_id: String, slot: String) -> void:
	var vessel := get_vessel(vessel_id)
	if vessel == null:
		return
	vessel.burner_slot = slot
	if not slot.is_empty():
		set_active_vessel(vessel_id)
	emit_signal("vessel_updated", vessel_id, vessel)
	_evaluate_progression()


func toggle_vessel_lid(vessel_id: String, force_open: int = -1) -> bool:
	var vessel := get_vessel(vessel_id)
	if vessel == null:
		return true
	vessel.is_lid_open = (not vessel.is_lid_open) if force_open < 0 else (force_open == 1)
	set_active_vessel(vessel_id)
	SoundSynth.play_metal_clink()
	emit_signal("vessel_updated", vessel_id, vessel)
	var nm: String = _eq_name(vessel_id)
	emit_feedback(
		_tr("تم %s غطاء «%s»." % ["فتح" if vessel.is_lid_open else "إغلاق", nm],
			"%s lid of \"%s\"." % ["Opened" if vessel.is_lid_open else "Closed", nm]),
		"info"
	)
	return vessel.is_lid_open


func add_ingredient_to_vessel(vessel_id: String, ingredient_id: String, prep_state: int, custom_amount: float = -1.0) -> bool:
	var vessel := get_vessel(vessel_id)
	if vessel == null:
		return false
	if not vessel.is_lid_open:
		emit_feedback(_tr("افتح غطاء القدر أولاً لإضافة المكونات!", "Open the pot lid first to add ingredients!"), "warn")
		return false
	var ing_spec: Dictionary = RecipeDB.INGREDIENTS.get(ingredient_id, {})
	if ing_spec.is_empty():
		return false

	set_active_vessel(vessel_id)
	var is_liquid: bool = bool(ing_spec.get("is_liquid", false))
	var grams: float = 0.0
	var ml: float = 0.0
	if is_liquid:
		ml = custom_amount if custom_amount > 0.0 else float(ing_spec.get("default_ml", 150.0))
	else:
		grams = custom_amount if custom_amount > 0.0 else float(ing_spec.get("default_grams", 150.0))

	vessel.add_item(ingredient_id, grams, ml, is_liquid, prep_state)
	if is_liquid:
		prep_stats["peak_water_ml"] = maxf(float(prep_stats.get("peak_water_ml", 0.0)), vessel.liquid_ml)
	elif bool(ing_spec.get("cuttable", false)) and prep_state == RecipeDB.PrepState.RAW:
		prep_stats["raw_uncut_added"] = int(prep_stats.get("raw_uncut_added", 0)) + 1
		var uncut_nm: String = String(ing_spec.get("name_en" if _is_en() else "name_ar", ingredient_id))
		emit_feedback(_tr("تنبيه: وُضع %s بدون تقطيع — التقطيع باللوح يرفع التقييم!" % uncut_nm, "Note: Added un-cut %s — slicing first boosts precision!" % uncut_nm), "warn")
	SoundSynth.play_drop_in_pot(is_liquid)
	emit_signal("vessel_updated", vessel_id, vessel)

	if vessel_id == "serving-dish" and (vessel.solid_grams >= 120.0 or vessel.liquid_ml >= 120.0):
		zurbian_served = true
		_last_served_vessel_id = vessel_id

	var ing_nm: String = String(ing_spec.get("name_en" if _is_en() else "name_ar", ingredient_id))
	var eq_nm: String = _eq_name(vessel_id)
	emit_feedback(_tr("تمت إضافة %s إلى %s." % [ing_nm, eq_nm], "Added %s to %s." % [ing_nm, eq_nm]), "success")
	_evaluate_progression()
	return true


func pour_liquid_into_vessel(vessel_id: String, liquid_id: String, ml: float) -> void:
	var vessel := get_vessel(vessel_id)
	if vessel == null or ml <= 0.0:
		return
	if not vessel.is_lid_open:
		return
	set_active_vessel(vessel_id)
	vessel.add_item(liquid_id, 0.0, ml, true, RecipeDB.PrepState.RAW)
	prep_stats["peak_water_ml"] = maxf(float(prep_stats.get("peak_water_ml", 0.0)), vessel.liquid_ml)
	SoundSynth.play_pour_tick()
	emit_signal("vessel_updated", vessel_id, vessel)
	_evaluate_progression()


func record_stir_motion(vessel_id: String, angle_delta_rad: float, active_dt: float = 0.0) -> bool:
	var vessel := get_vessel(vessel_id)
	if vessel == null or not vessel.is_lid_open:
		return false
	set_active_vessel(vessel_id)
	if active_dt > 0.0:
		vessel.stir_duration_s += active_dt
	vessel.stir_progress += absf(angle_delta_rad)
	var completed_circle: bool = false
	if vessel.stir_progress >= TAU:
		vessel.stir_progress -= TAU
		vessel.stir_count += 1
		completed_circle = true
		SoundSynth.play_stir_swish()
		var eq_nm: String = _eq_name(vessel_id)
		emit_feedback(
			_tr("تحريك ممتاز! (%d دورات في %s)" % [vessel.stir_count, eq_nm],
				"Great stir! (%d circles in %s)" % [vessel.stir_count, eq_nm]),
			"success"
		)
	emit_signal("vessel_updated", vessel_id, vessel)
	_evaluate_progression()
	return completed_circle


func transfer_vessel_contents(from_vessel_id: String, to_vessel_id: String) -> bool:
	var src := get_vessel(from_vessel_id)
	var dst := get_vessel(to_vessel_id)
	if src == null or dst == null or src.contents.is_empty():
		return false
	for item in src.contents:
		dst.add_item(
			String(item["ingredient_id"]),
			float(item["grams"]),
			float(item["ml"]),
			bool(item["is_liquid"]),
			int(item["prep_state"])
		)
	dst.cooking_progress = maxf(dst.cooking_progress, src.cooking_progress)
	dst.stir_count = maxi(dst.stir_count, src.stir_count)
	dst.is_burning = dst.is_burning or src.is_burning
	dst.is_overheated = dst.is_overheated or src.is_overheated
	dst.temperature_c = src.temperature_c
	_last_served_vessel_id = from_vessel_id

	src.contents.clear()
	src.solid_grams = 0.0
	src.liquid_ml = 0.0
	src.cooking_progress = 0.0
	if to_vessel_id == "serving-dish":
		zurbian_served = true
	SoundSynth.play_drop_in_pot(false)
	emit_signal("vessel_updated", from_vessel_id, src)
	emit_signal("vessel_updated", to_vessel_id, dst)
	var dst_nm: String = _eq_name(to_vessel_id)
	emit_feedback(_tr("تم سكب المحتوى إلى «%s»!" % dst_nm, "Plated onto \"%s\"!" % dst_nm), "success")
	_evaluate_progression()
	return true


func notify_soak_progress(soak_s: float) -> void:
	prep_stats["soak_duration_s"] = maxf(float(prep_stats.get("soak_duration_s", 0.0)), soak_s)
	_evaluate_progression()


func notify_rice_washed() -> void:
	rice_washed = true
	prep_stats["rice_washed"] = true
	var w: Dictionary = prep_stats["washed_ingredients"]
	w["basmati-rice"] = true
	_evaluate_progression()


func notify_rice_strained() -> void:
	rice_strained = true
	prep_stats["rice_strained"] = true
	_evaluate_progression()


func notify_item_washed(ingredient_id: String) -> void:
	var w: Dictionary = prep_stats["washed_ingredients"]
	w[ingredient_id] = true
	if ingredient_id == "basmati-rice":
		notify_rice_washed()
	else:
		_evaluate_progression()


func notify_onion_cut() -> void:
	onion_cut = true
	notify_item_cut("yellow-onion")


func notify_item_cut(ingredient_id: String) -> void:
	if ingredient_id == "yellow-onion":
		onion_cut = true
	var cuts: Dictionary = prep_stats["cut_ingredients"]
	if not cuts.has(ingredient_id):
		cuts[ingredient_id] = true
		prep_stats["cut_items_count"] = int(prep_stats.get("cut_items_count", 0)) + 1
	emit_signal("camera_shake_requested", 0.004, 0.10)
	_evaluate_progression()


func set_lighting_mood(mood: String) -> String:
	lighting_mood = "evening" if mood == "evening" else "day"
	emit_signal("lighting_mood_changed", lighting_mood)
	return lighting_mood


func toggle_lighting_mood() -> String:
	var next_m := "evening" if lighting_mood == "day" else "day"
	set_lighting_mood(next_m)
	if is_instance_valid(GameManager):
		GameManager.update_setting("lighting_mood", next_m)
	emit_feedback(
		_tr("وضع الإضاءة: %s" % ("المسائي الدافئ" if lighting_mood == "evening" else "النهاري الطبيعي"),
			"Lighting: %s" % ("Warm Evening" if lighting_mood == "evening" else "Daylight")),
		"info"
	)
	return lighting_mood


func emit_feedback(message_ar: String, severity: String = "info") -> void:
	emit_signal("feedback_emitted", message_ar, severity)


func _evaluate_progression() -> void:
	if recipe_completed:
		return
	var recipe: Dictionary = RecipeDB.get_recipe(current_recipe_id)
	var stages: Array = recipe.get("stages", RecipeDB.ZURBIAN_STAGES)
	var pot := get_vessel(primary_pot_id)
	if pot == null:
		return

	var targets: Dictionary = recipe.get("targets", {})
	var target_rice_g: float = float(targets.get("rice_g", 0.0))
	var target_meat_g: float = float(targets.get("meat_g", 0.0))
	var target_water_ml: float = float(targets.get("water_ml", 30.0))
	var target_soak_s: float = float(targets.get("soak_s", 0.0))
	var target_stir_s: float = float(targets.get("stir_s", 2.0))
	var target_doneness: float = float(targets.get("doneness", 0.65))
	var target_cuts: int = int(recipe.get("target_cuts", 1))
	var cur_cuts: int = int(prep_stats.get("cut_items_count", 0))
	var cur_soak_s: float = float(prep_stats.get("soak_duration_s", 0.0))
	var peak_water: float = maxf(pot.liquid_ml, float(prep_stats.get("peak_water_ml", 0.0)))

	if pot.has_ingredient("yellow-onion") and (pot.has_ingredient("lamb-chunks") or pot.has_ingredient("potato") or pot.has_ingredient("tomato")):
		pot_base_ready = true
	if target_rice_g <= 0.0 or pot.get_ingredient_grams("basmati-rice") >= target_rice_g * 0.70:
		rice_added_to_pot = pot.has_ingredient("basmati-rice")
	if pot.cooking_progress >= target_doneness and (rice_added_to_pot or target_rice_g <= 0.0):
		pot_cooked_done = true

	var any_lit_for_pot: bool = not pot.burner_slot.is_empty() and int(burners.get(pot.burner_slot, 0)) >= 1
	var burner_lvl_req: int = 2 if current_recipe_id in ["adeni_zurbian", "taizzi_zurbian", "yafii_mandi", "sanaani_fahsah", "shabwani_madhbi"] else 1
	var has_spices: bool = pot.has_ingredient("zurbian-spices") or pot.has_ingredient("turmeric-cardamom") or pot.has_ingredient("saffron") or pot.has_ingredient("garlic") or pot.has_ingredient("fresh-ginger") or pot.has_ingredient("ghee")
	var checks_ok := {
		"rice_washed": (not bool(recipe.get("needs_wash", false))) or (rice_washed and cur_soak_s >= target_soak_s * 0.95),
		"rice_strained": (not bool(recipe.get("needs_wash", false))) or rice_strained,
		"onion_cut": onion_cut or cur_cuts >= maxi(1, target_cuts),
		"cuts_met": cur_cuts >= target_cuts,
		"primary_on_burner": not pot.burner_slot.is_empty(),
		"pot_has_onion": pot.has_ingredient("yellow-onion") or pot_base_ready,
		"pot_has_protein": (pot.get_ingredient_grams("lamb-chunks") >= maxf(100.0, target_meat_g * 0.65)) if target_meat_g > 0.0 else (pot.has_ingredient("potato") or pot.has_ingredient("tomato") or pot_base_ready),
		"pot_has_liquid": peak_water >= maxf(40.0, target_water_ml * 0.70) or pot_cooked_done,
		"pot_has_spice": has_spices,
		"burner_lit": (any_lit_for_pot and int(burners.get(pot.burner_slot, 0)) >= burner_lvl_req) or pot_cooked_done,
		"pot_stirred": (pot.stir_duration_s >= target_stir_s) or pot_cooked_done,
		"pot_hot": pot.temperature_c >= 75.0 or pot_cooked_done,
		"pot_has_rice": rice_added_to_pot,
		"pot_cooked": pot_cooked_done,
		"dish_served": zurbian_served,
	}

	while current_stage_index < stages.size():
		var stage: Dictionary = stages[current_stage_index]
		var req_checks: Array = stage.get("checks", [])
		var all_met: bool = true
		for ck in req_checks:
			if not bool(checks_ok.get(String(ck), false)):
				all_met = false
				break
		if not all_met:
			break
		current_stage_index += 1
		if current_stage_index >= stages.size():
			recipe_completed = true
			SoundSynth.play_victory_chime()
			emit_signal("camera_shake_requested", 0.008, 0.22)
			var eval_vessel: ThermalModel.VesselState = get_vessel("serving-dish")
			if eval_vessel == null or eval_vessel.contents.is_empty():
				eval_vessel = pot
			if is_instance_valid(GameManager):
				last_evaluation = GameManager.evaluate_dish(current_recipe_id, eval_vessel, elapsed_time_s, prep_stats)
				GameManager.record_completion(current_recipe_id, last_evaluation, elapsed_time_s)
				emit_signal("recipe_evaluated", last_evaluation)
			var r_name: String = String(recipe.get("name_en" if _is_en() else "name_ar", ""))
			emit_feedback(
				_tr("مبروك! أتممت تحضير %s بنجاح!" % r_name, "Bravo! You completed %s!" % r_name),
				"success"
			)
			emit_signal("stage_changed", current_stage_index, {
				"id": "completed",
				"title_ar": "اكتمل %s!" % r_name,
				"title_en": "%s Complete!" % r_name,
				"instruction_ar": "يمكنك مواصلة الطبخ الحر أو تجربة وصفة أخرى.",
				"instruction_en": "Keep experimenting or try another recipe.",
			})
			break
		else:
			var next_stage: Dictionary = stages[current_stage_index]
			var s_title: String = String(next_stage.get("title_en" if _is_en() else "title_ar", ""))
			emit_feedback(_tr("تقدّم ممتاز: %s" % s_title, "Great progress: %s" % s_title), "success")
			emit_signal("stage_changed", current_stage_index, next_stage)


func _is_en() -> bool:
	return is_instance_valid(GameManager) and GameManager.language == "en"


func _tr(ar: String, en: String) -> String:
	return en if _is_en() else ar


func _eq_name(eq_id: String) -> String:
	var spec: Dictionary = RecipeDB.EQUIPMENT_SPECS.get(eq_id, {})
	return String(spec.get("name_en" if _is_en() else "name_ar", eq_id))
