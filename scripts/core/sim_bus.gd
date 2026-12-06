extends Node
## SimBus Autoload
## Centralized cooking simulation state & signals for physical interactions,
## thermal progression, pouring, cutting, stirring, burner levels, and Adeni Zurbian stages.

signal burner_changed(slot: String, level: int)
signal vessel_updated(vessel_id: String, state: ThermalModel.VesselState)
signal ingredient_prepped(item_id: String, ingredient_id: String, prep_state: int)
signal feedback_emitted(message_ar: String, severity: String) # "info" | "success" | "warn" | "error"
signal stage_changed(stage_index: int, stage_data: Dictionary)
signal interaction_state_changed(state_name: String, target_name: String)
signal camera_station_requested(station_id: String)
signal lighting_mood_changed(mood: String) # "day" | "evening"
signal reset_requested()

var burners: Dictionary = {
	"front-left": 0,
	"front-right": 0,
	"back-left": 0,
	"back-right": 0,
}

var vessels: Dictionary = {} # vessel_id -> ThermalModel.VesselState
var current_stage_index: int = 0
var recipe_completed: bool = false
var lighting_mood: String = "day"

# Track key vertical-slice milestones triggered by physical player actions
var rice_washed: bool = false
var onion_cut: bool = false
var pot_base_ready: bool = false
var rice_added_to_pot: bool = false
var pot_cooked_done: bool = false
var zurbian_served: bool = false
var primary_pot_id: String = "brass-pot-large"

var _sim_accum: float = 0.0
const SIM_STEP_DT: float = 0.2


func _ready() -> void:
	reset_simulation()


func reset_simulation() -> void:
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
		# Start primary large brass pot open so players can immediately add ingredients on touch
		st.is_lid_open = (eq_id != "enamel-pot" and eq_id != "clay-haradah")
		vessels[eq_id] = st

	current_stage_index = 0
	recipe_completed = false
	rice_washed = false
	onion_cut = false
	pot_base_ready = false
	rice_added_to_pot = false
	pot_cooked_done = false
	zurbian_served = false

	emit_signal("stage_changed", 0, RecipeDB.ZURBIAN_STAGES[0])
	for slot: String in burners.keys():
		emit_signal("burner_changed", slot, 0)
	for v_id: String in vessels.keys():
		emit_signal("vessel_updated", v_id, vessels[v_id])


func _process(delta: float) -> void:
	_sim_accum += delta
	if _sim_accum < SIM_STEP_DT:
		return
	var step_dt: float = _sim_accum
	_sim_accum = 0.0
	step_thermal(step_dt)


func step_thermal(dt: float) -> void:
	var any_active_burner: bool = false
	var max_burner_lvl: int = 0
	var max_pot_temp: float = 24.0
	var any_boiling: bool = false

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
		if ev["cooked"]:
			emit_feedback("نضج «%s»! حان وقت التقديم." % String(spec.get("name_ar", vessel_id)), "success")
		if ev["overheated"]:
			emit_feedback("تنبيه: حرارة «%s» مرتفعة جداً بدون سوائل!" % String(spec.get("name_ar", vessel_id)), "warn")
		if ev["burning"]:
			emit_feedback("تحذير: المحتوى يحترق في «%s» — خفّض الحرارة!" % String(spec.get("name_ar", vessel_id)), "error")
		emit_signal("vessel_updated", vessel_id, vessel)

	SoundSynth.update_ambience(max_burner_lvl if any_active_burner else 0, any_boiling or max_pot_temp > 92.0)
	_evaluate_zurbian_progression()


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
	var spec: Dictionary = RecipeDB.HEAT_SPECS[clamped]
	emit_feedback("%s: %s (%d/5)" % [
		String(RecipeDB.BURNER_SLOTS[slot]["label_ar"]),
		String(spec["label_ar"]),
		clamped
	], "warn" if clamped >= 4 else "info")
	_evaluate_zurbian_progression()
	return clamped


func get_vessel(vessel_id: String) -> ThermalModel.VesselState:
	return vessels.get(vessel_id, null)


func set_vessel_burner(vessel_id: String, slot: String) -> void:
	var vessel := get_vessel(vessel_id)
	if vessel == null:
		return
	vessel.burner_slot = slot
	emit_signal("vessel_updated", vessel_id, vessel)
	_evaluate_zurbian_progression()


func toggle_vessel_lid(vessel_id: String, force_open: int = -1) -> bool:
	var vessel := get_vessel(vessel_id)
	if vessel == null:
		return true
	vessel.is_lid_open = (not vessel.is_lid_open) if force_open < 0 else (force_open == 1)
	SoundSynth.play_metal_clink()
	emit_signal("vessel_updated", vessel_id, vessel)
	var name_ar: String = String(RecipeDB.EQUIPMENT_SPECS.get(vessel_id, {}).get("name_ar", vessel_id))
	emit_feedback("تم %s غطاء «%s»." % ["فتح" if vessel.is_lid_open else "إغلاق", name_ar], "info")
	return vessel.is_lid_open


func add_ingredient_to_vessel(vessel_id: String, ingredient_id: String, prep_state: int, custom_amount: float = -1.0) -> bool:
	var vessel := get_vessel(vessel_id)
	if vessel == null:
		return false
	if not vessel.is_lid_open:
		emit_feedback("افتح غطاء القدر أولاً لإضافة المكونات!", "warn")
		return false
	var ing_spec: Dictionary = RecipeDB.INGREDIENTS.get(ingredient_id, {})
	if ing_spec.is_empty():
		return false

	var is_liquid: bool = bool(ing_spec.get("is_liquid", false))
	var grams: float = 0.0
	var ml: float = 0.0
	if is_liquid:
		ml = custom_amount if custom_amount > 0.0 else float(ing_spec.get("default_ml", 150.0))
	else:
		grams = custom_amount if custom_amount > 0.0 else float(ing_spec.get("default_grams", 150.0))

	vessel.add_item(ingredient_id, grams, ml, is_liquid, prep_state)
	SoundSynth.play_drop_in_pot(is_liquid)
	emit_signal("vessel_updated", vessel_id, vessel)

	if vessel_id == "serving-dish" and vessel.solid_grams >= 120.0:
		zurbian_served = true

	var ing_ar: String = String(ing_spec.get("name_ar", ingredient_id))
	var eq_ar: String = String(RecipeDB.EQUIPMENT_SPECS.get(vessel_id, {}).get("name_ar", vessel_id))
	emit_feedback("تمت إضافة %s إلى %s." % [ing_ar, eq_ar], "success")
	_evaluate_zurbian_progression()
	return true


func pour_liquid_into_vessel(vessel_id: String, liquid_id: String, ml: float) -> void:
	var vessel := get_vessel(vessel_id)
	if vessel == null or ml <= 0.0:
		return
	if not vessel.is_lid_open:
		return
	vessel.add_item(liquid_id, 0.0, ml, true, RecipeDB.PrepState.RAW)
	SoundSynth.play_pour_tick()
	emit_signal("vessel_updated", vessel_id, vessel)
	_evaluate_zurbian_progression()


func record_stir_motion(vessel_id: String, angle_delta_rad: float) -> bool:
	var vessel := get_vessel(vessel_id)
	if vessel == null or not vessel.is_lid_open:
		return false
	vessel.stir_progress += absf(angle_delta_rad)
	var completed_circle: bool = false
	if vessel.stir_progress >= TAU:
		vessel.stir_progress -= TAU
		vessel.stir_count += 1
		completed_circle = true
		SoundSynth.play_stir_swish()
		emit_feedback("تحريك ممتاز! (%d دورات تحريك في %s)" % [
			vessel.stir_count,
			String(RecipeDB.EQUIPMENT_SPECS.get(vessel_id, {}).get("name_ar", vessel_id))
		], "success")
	emit_signal("vessel_updated", vessel_id, vessel)
	_evaluate_zurbian_progression()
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
	src.contents.clear()
	src.solid_grams = 0.0
	src.liquid_ml = 0.0
	if to_vessel_id == "serving-dish":
		zurbian_served = true
	SoundSynth.play_drop_in_pot(false)
	emit_signal("vessel_updated", from_vessel_id, src)
	emit_signal("vessel_updated", to_vessel_id, dst)
	emit_feedback("تم سكب المحتوى إلى «%s»!" % String(RecipeDB.EQUIPMENT_SPECS.get(to_vessel_id, {}).get("name_ar", to_vessel_id)), "success")
	_evaluate_zurbian_progression()
	return true


func notify_rice_washed() -> void:
	rice_washed = true
	_evaluate_zurbian_progression()


func notify_onion_cut() -> void:
	onion_cut = true
	_evaluate_zurbian_progression()


func toggle_lighting_mood() -> String:
	lighting_mood = "evening" if lighting_mood == "day" else "day"
	emit_signal("lighting_mood_changed", lighting_mood)
	emit_feedback("وضع الإضاءة: %s" % ("المسائي الدافئ" if lighting_mood == "evening" else "النهاري الطبيعي"), "info")
	return lighting_mood


func emit_feedback(message_ar: String, severity: String = "info") -> void:
	emit_signal("feedback_emitted", message_ar, severity)


func _evaluate_zurbian_progression() -> void:
	if recipe_completed:
		return
	var pot := get_vessel(primary_pot_id)
	if pot == null:
		return

	if pot.has_ingredient("yellow-onion") and (pot.has_ingredient("lamb-chunks") or pot.has_ingredient("potato") or pot.has_ingredient("tomato")):
		pot_base_ready = true
	if pot.has_ingredient("basmati-rice"):
		rice_added_to_pot = true
	if pot.cooking_progress >= 0.45 and rice_added_to_pot:
		pot_cooked_done = true

	var checks_ok := {
		"rice_washed": rice_washed,
		"onion_cut": onion_cut,
		"pot_has_onion": pot.has_ingredient("yellow-onion") or pot_base_ready,
		"pot_has_protein": pot.has_ingredient("lamb-chunks") or pot.has_ingredient("potato") or pot.has_ingredient("tomato") or pot_base_ready,
		"pot_has_liquid": pot.liquid_ml >= 30.0 or pot_cooked_done,
		"burner_lit": (not pot.burner_slot.is_empty() and int(burners.get(pot.burner_slot, 0)) >= 2) or pot_cooked_done,
		"pot_stirred": pot.stir_count >= 1 or pot_cooked_done,
		"pot_hot": pot.temperature_c >= 75.0 or pot_cooked_done,
		"pot_has_rice": rice_added_to_pot,
		"pot_cooked": pot_cooked_done,
		"dish_served": zurbian_served,
	}

	while current_stage_index < RecipeDB.ZURBIAN_STAGES.size():
		var stage: Dictionary = RecipeDB.ZURBIAN_STAGES[current_stage_index]
		var req_checks: Array = stage.get("checks", [])
		var all_met: bool = true
		for ck in req_checks:
			if not bool(checks_ok.get(String(ck), false)):
				all_met = false
				break
		if not all_met:
			break
		current_stage_index += 1
		if current_stage_index >= RecipeDB.ZURBIAN_STAGES.size():
			recipe_completed = true
			SoundSynth.play_victory_chime()
			emit_feedback("مبروك! أتممت تحضير وتقديم الزربيان العدني الأصيل بنجاح!", "success")
			emit_signal("stage_changed", current_stage_index, {"id": "completed", "title_ar": "اكتمل الزربيان العدني!", "instruction_ar": "يمكنك مواصلة الطبخ الحر أو إعادة التجربة."})
			break
		else:
			var next_stage: Dictionary = RecipeDB.ZURBIAN_STAGES[current_stage_index]
			emit_feedback("تقدّم ممتاز: %s" % String(next_stage["title_ar"]), "success")
			emit_signal("stage_changed", current_stage_index, next_stage)
