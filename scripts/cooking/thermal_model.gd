class_name ThermalModel
extends RefCounted
## Deterministic thermal, evaporation, stirring evenness, and doneness simulation
## faithful to MATBAKH's TemperatureModel.ts.

const AMBIENT_TEMP_C: float = 24.0


class VesselState:
	var id: String
	var temperature_c: float = AMBIENT_TEMP_C
	var is_lid_open: bool = true
	var burner_slot: String = ""
	var contents: Array[Dictionary] = [] # {"ingredient_id", "grams", "ml", "is_liquid", "prep_state"}
	var solid_grams: float = 0.0
	var liquid_ml: float = 0.0
	var cooking_progress: float = 0.0 # 0.0 .. 1.0
	var stir_count: int = 0
	var stir_progress: float = 0.0 # continuous circular angle accumulator
	var stir_duration_s: float = 0.0 # total real active stirring seconds
	var covered_cook_s: float = 0.0 # total hot seconds cooked under lid
	var burn_progress: float = 0.0
	var is_overheated: bool = false
	var is_burning: bool = false

	func _init(vessel_id: String, default_burner: String = "") -> void:
		id = vessel_id
		burner_slot = default_burner

	func add_item(ingredient_id: String, grams: float, ml: float, is_liquid: bool, prep_state: int) -> void:
		contents.append({
			"ingredient_id": ingredient_id,
			"grams": grams,
			"ml": ml,
			"is_liquid": is_liquid,
			"prep_state": prep_state,
		})
		if is_liquid:
			liquid_ml += ml
		else:
			solid_grams += grams

	func has_ingredient(ingredient_id: String) -> bool:
		for item in contents:
			if item["ingredient_id"] == ingredient_id:
				return true
		return false

	func get_ingredient_grams(ingredient_id: String) -> float:
		var total: float = 0.0
		for item in contents:
			if item["ingredient_id"] == ingredient_id and not bool(item.get("is_liquid", false)):
				total += float(item.get("grams", 0.0))
		return total

	func get_ingredient_ml(ingredient_id: String) -> float:
		var total: float = 0.0
		for item in contents:
			if item["ingredient_id"] == ingredient_id and bool(item.get("is_liquid", false)):
				total += float(item.get("ml", 0.0))
		return total

	func get_non_raw_count() -> int:
		var cnt: int = 0
		for item in contents:
			if not bool(item.get("is_liquid", false)) and int(item.get("prep_state", 0)) != 0:
				cnt += 1
		return cnt


static func step_vessel(vessel: VesselState, spec: Dictionary, burner_level: int, dt: float) -> Dictionary:
	var events := {"overheated": false, "burning": false, "boiling": false, "cooked": false}
	if not spec.get("is_heat_vessel", false) or dt <= 0.0:
		return events

	var active_level: int = burner_level if not vessel.burner_slot.is_empty() else 0
	var heat_spec: Dictionary = RecipeDB.HEAT_SPECS.get(active_level, RecipeDB.HEAT_SPECS[0])

	var thermal_mass: float = float(spec.get("thermal_mass", 1.5))
	var conductivity: float = float(spec.get("conductivity", 0.9))
	var cooling_rate: float = float(spec.get("cooling_rate", 0.022))
	var max_safe_c: float = float(spec.get("max_safe_c", 205.0))
	var burn_temp_c: float = float(spec.get("burn_temp_c", 225.0))

	var effective_mass: float = thermal_mass + vessel.solid_grams * 0.0022 + vessel.liquid_ml * 0.0044
	var lid_retention: float = 0.90 if vessel.is_lid_open else 1.06
	var q_in: float = float(heat_spec["watts"]) * conductivity * lid_retention

	var lid_cooling: float = 1.25 if vessel.is_lid_open else 0.72
	var q_loss: float = (vessel.temperature_c - AMBIENT_TEMP_C) * cooling_rate * 32.0 * lid_cooling

	var raw_delta: float = ((q_in - q_loss) * 0.042 * dt) / maxf(0.6, effective_mass)
	var next_temp: float = maxf(AMBIENT_TEMP_C, vessel.temperature_c + raw_delta)

	var eq_temp: float = float(heat_spec["target_c"]) if active_level > 0 else AMBIENT_TEMP_C
	if active_level > 0 and next_temp > eq_temp and vessel.temperature_c <= eq_temp:
		next_temp = eq_temp

	# Aqueous liquid evaporation & boiling-point latent heat cap near ~100-102 C while water remains
	if vessel.liquid_ml > 1.0 and next_temp > 100.0:
		var evap_factor: float = 0.42 if vessel.is_lid_open else 0.13
		var evap_ml: float = minf(vessel.liquid_ml, (next_temp - 100.0) * evap_factor * dt)
		vessel.liquid_ml = maxf(0.0, vessel.liquid_ml - evap_ml)
		events["boiling"] = true
		next_temp -= evap_ml * 0.02
		if vessel.liquid_ml > 15.0:
			next_temp = minf(next_temp, 102.0)

	vessel.temperature_c = next_temp

	# Cooking progress when contents exist & pot is hot (>= 78 C)
	if (vessel.solid_grams > 0.0 or vessel.liquid_ml > 20.0) and vessel.temperature_c >= 78.0:
		if not vessel.is_lid_open:
			vessel.covered_cook_s += dt
		var lid_speed: float = 1.25 if not vessel.is_lid_open else 0.92
		var stir_bonus: float = 1.0 + minf(0.45, vessel.stir_duration_s * 0.06)
		var rate: float = clampf((vessel.temperature_c - 70.0) / 180.0, 0.08, 0.40) * lid_speed * stir_bonus
		var prev_cooked: bool = vessel.cooking_progress >= 1.0
		vessel.cooking_progress = clampf(vessel.cooking_progress + rate * dt * 0.62, 0.0, 1.0)
		if not prev_cooked and vessel.cooking_progress >= 1.0:
			events["cooked"] = true

	# Overheating / scorching detection when dry at high temperature
	if vessel.temperature_c >= max_safe_c and vessel.liquid_ml < 15.0:
		if not vessel.is_overheated:
			vessel.is_overheated = true
			events["overheated"] = true
	if vessel.temperature_c >= burn_temp_c and vessel.liquid_ml < 5.0:
		vessel.burn_progress += dt * 0.15
		if not vessel.is_burning and vessel.burn_progress >= 1.0:
			vessel.is_burning = true
			events["burning"] = true
	else:
		vessel.is_overheated = vessel.temperature_c >= max_safe_c and vessel.liquid_ml < 15.0
		vessel.burn_progress = maxf(0.0, vessel.burn_progress - dt * 0.08)

	return events
