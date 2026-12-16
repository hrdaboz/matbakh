extends Node
## GameManager Autoload
## Manages game modes (guided, challenge, sandbox), active recipe selection,
## bilingual AR/EN localization helpers, persistent settings & star progression (user://matbakh_save.json),
## and culinary dish quality scoring.

signal settings_changed()
signal language_changed(lang: String)
signal recipe_selected(recipe_id: String)
signal mode_changed(mode: String)
signal wallet_changed()

const SAVE_PATH := "user://matbakh_save.json"

var game_mode: String = "guided" # "guided" | "challenge" | "sandbox"
var current_recipe_id: String = "adeni_zurbian"
var language: String = "ar" # "ar" | "en"

var settings: Dictionary = {
	"master_volume": 0.85,
	"foley_volume": 0.90,
	"ambience_volume": 0.72,
	"ui_volume": 0.80,
	"camera_sensitivity": 1.0,
	"show_joystick": true,
	"show_guide": true,
	"haptics_enabled": true,
	"lighting_mood": "day",
	"language": "ar",
}

var progression: Dictionary = {
	"coins": 500,
	"gems": 100,
	"xp": 0,
	"total_dishes_cooked": 0,
	"unlocked_restaurants": ["aden"],
	"recipe_records": {},
}


func _ready() -> void:
	load_save()
	if DisplayServer.get_name() != "headless" and OS.get_name() in ["Android", "iOS"]:
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR_LANDSCAPE)


func tr_text(ar: String, en: String) -> String:
	return en if language == "en" else ar


func set_language(lang: String) -> void:
	language = "en" if lang == "en" else "ar"
	settings["language"] = language
	save_data()
	emit_signal("language_changed", language)
	emit_signal("settings_changed")


func set_game_mode(mode: String) -> void:
	if mode in ["guided", "challenge", "sandbox"]:
		game_mode = mode
		emit_signal("mode_changed", game_mode)


func select_recipe(recipe_id: String) -> void:
	current_recipe_id = recipe_id
	emit_signal("recipe_selected", recipe_id)


func update_setting(key: String, value: Variant) -> void:
	settings[key] = value
	if key == "language":
		language = String(value)
		emit_signal("language_changed", language)
	elif key == "lighting_mood" and is_instance_valid(SimBus):
		SimBus.set_lighting_mood(String(value))
	save_data()
	emit_signal("settings_changed")


func load_save() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var txt := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(txt)
	if parsed is Dictionary:
		var d := parsed as Dictionary
		if d.has("settings") and d["settings"] is Dictionary:
			for k in (d["settings"] as Dictionary).keys():
				settings[k] = d["settings"][k]
		if d.has("progression") and d["progression"] is Dictionary:
			var p := d["progression"] as Dictionary
			progression["coins"] = int(p.get("coins", 500))
			progression["gems"] = int(p.get("gems", 100))
			progression["xp"] = int(p.get("xp", 0))
			progression["total_dishes_cooked"] = int(p.get("total_dishes_cooked", 0))
			if p.has("unlocked_restaurants") and p["unlocked_restaurants"] is Array:
				var ur: Array = (p["unlocked_restaurants"] as Array).duplicate()
				if not ur.has("aden"):
					ur.append("aden")
				progression["unlocked_restaurants"] = ur
			if p.has("recipe_records") and p["recipe_records"] is Dictionary:
				progression["recipe_records"] = (p["recipe_records"] as Dictionary).duplicate(true)
	language = String(settings.get("language", "ar"))


func save_data() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var payload := {
		"version": 1,
		"settings": settings,
		"progression": progression,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(payload, "\t"))
		f.close()


func get_coins() -> int:
	return int(progression.get("coins", 500))


func get_gems() -> int:
	return int(progression.get("gems", 100))


func get_xp() -> int:
	return int(progression.get("xp", 0))


func get_chef_level() -> int:
	return 1 + (get_xp() / 350)


func is_restaurant_unlocked(rest_id: String) -> bool:
	if rest_id == "aden":
		return true
	var arr: Array = progression.get("unlocked_restaurants", ["aden"])
	return arr.has(rest_id)


func unlock_restaurant(rest_id: String) -> bool:
	if is_restaurant_unlocked(rest_id):
		return true
	var rest: Dictionary = RecipeDB.get_restaurant(rest_id)
	var cost: int = int(rest.get("unlock_cost", 350))
	var coins: int = get_coins()
	if coins < cost:
		return false
	progression["coins"] = coins - cost
	var arr: Array = progression.get("unlocked_restaurants", ["aden"])
	if not arr.has(rest_id):
		arr.append(rest_id)
	progression["unlocked_restaurants"] = arr
	save_data()
	emit_signal("wallet_changed")
	return true


func is_stage_unlocked(recipe_id: String) -> bool:
	if recipe_id == "sandbox":
		return true
	var r: Dictionary = RecipeDB.get_recipe(recipe_id)
	var rest_id: String = String(r.get("restaurant_id", "aden"))
	if not is_restaurant_unlocked(rest_id):
		return false
	var rest: Dictionary = RecipeDB.get_restaurant(rest_id)
	var rest_stages: Array = rest.get("stages", [])
	var local_idx: int = rest_stages.find(recipe_id)
	if local_idx <= 0:
		return true
	var prev_in_rest: String = String(rest_stages[local_idx - 1])
	return int(get_recipe_record(prev_in_rest).get("stars", 0)) >= 1


func get_recipe_record(recipe_id: String) -> Dictionary:
	var recs: Dictionary = progression.get("recipe_records", {})
	return recs.get(recipe_id, {"stars": 0, "best_score": 0, "best_time_s": 0.0, "completions": 0})


func record_completion(recipe_id: String, eval_result: Dictionary, elapsed_s: float) -> void:
	var recs: Dictionary = progression.get("recipe_records", {})
	var prev: Dictionary = recs.get(recipe_id, {"stars": 0, "best_score": 0, "best_time_s": 0.0, "completions": 0})
	var new_stars: int = int(eval_result.get("stars", 1))
	var new_score: int = int(eval_result.get("score", 50))
	var prev_time: float = float(prev.get("best_time_s", 0.0))
	var first_win: bool = int(prev.get("stars", 0)) == 0 and new_stars >= 1

	recs[recipe_id] = {
		"stars": maxi(int(prev.get("stars", 0)), new_stars),
		"best_score": maxi(int(prev.get("best_score", 0)), new_score),
		"best_time_s": elapsed_s if (prev_time <= 0.0 or elapsed_s < prev_time) else prev_time,
		"completions": int(prev.get("completions", 0)) + 1,
	}
	progression["recipe_records"] = recs
	progression["total_dishes_cooked"] = int(progression.get("total_dishes_cooked", 0)) + 1

	# Credit real coins, gems, and XP based on evaluation precision
	var coins_earned: int = int(eval_result.get("coins_earned", 100))
	var gems_earned: int = int(eval_result.get("gems_earned", 5))
	var xp_earned: int = int(eval_result.get("xp_earned", 80))
	progression["coins"] = get_coins() + coins_earned
	progression["gems"] = get_gems() + gems_earned
	progression["xp"] = get_xp() + xp_earned

	# Automatically unlock the next governorate restaurant when the last stage of the current restaurant is beaten!
	if new_stars >= 1:
		var r_info: Dictionary = RecipeDB.get_recipe(recipe_id)
		var cur_rest_id: String = String(r_info.get("restaurant_id", "aden"))
		var rest_list: Array = RecipeDB.YEMEN_RESTAURANTS
		for i in range(rest_list.size() - 1):
			if String(rest_list[i]["id"]) == cur_rest_id:
				var stages_in_r: Array = rest_list[i].get("stages", [])
				if not stages_in_r.is_empty() and String(stages_in_r[-1]) == recipe_id:
					var nxt_id: String = String(rest_list[i + 1]["id"])
					var ur: Array = progression.get("unlocked_restaurants", ["aden"])
					if not ur.has(nxt_id):
						ur.append(nxt_id)
						progression["unlocked_restaurants"] = ur
				break
	if first_win:
		progression["coins"] = get_coins() + 75

	save_data()
	emit_signal("wallet_changed")


func _ratio_accuracy(actual: float, target: float) -> float:
	if target <= 0.0:
		return 1.0
	if actual <= 0.0:
		return 0.0
	var rel_err: float = absf(actual - target) / target
	return clampf(1.0 - rel_err * 0.85, 0.15, 1.0)


func evaluate_dish(recipe_id: String, vessel: ThermalModel.VesselState, elapsed_s: float, prep_stats: Dictionary) -> Dictionary:
	var recipe: Dictionary = RecipeDB.get_recipe(recipe_id)
	var targets: Dictionary = recipe.get("targets", {})
	var breakdown: Array[Dictionary] = []

	if vessel == null:
		return {"score": 0, "stars": 0, "coins_earned": 20, "gems_earned": 0, "xp_earned": 25, "grade_ar": "لم يُكتمل الطبق", "grade_en": "Incomplete", "breakdown": breakdown, "metrics": {}}

	var t_rice: float = float(targets.get("rice_g", 0.0))
	var t_meat: float = float(targets.get("meat_g", 0.0))
	var t_water: float = float(targets.get("water_ml", 0.0))
	var t_soak: float = float(targets.get("soak_s", 0.0))
	var t_stir: float = float(targets.get("stir_s", 0.0))
	var t_done: float = float(targets.get("doneness", 0.78))

	var a_rice: float = vessel.get_ingredient_grams("basmati-rice")
	var a_meat: float = vessel.get_ingredient_grams("lamb-chunks")
	var a_water: float = float(prep_stats.get("peak_water_ml", vessel.liquid_ml))
	var a_soak: float = float(prep_stats.get("soak_duration_s", 0.0))
	var a_stir: float = vessel.stir_duration_s
	var cut_count: int = int(prep_stats.get("cut_items_count", 0))
	var raw_penalty_cnt: int = int(prep_stats.get("raw_uncut_added", 0))

	# 1. Core Ingredients & Exact Weight/Volume Precision (35 pts)
	var req_ings: Array = recipe.get("score_ingredients", [])
	var matched_ings: int = 0
	for ing_id in req_ings:
		if vessel.has_ingredient(String(ing_id)):
			matched_ings += 1
	var ing_ratio: float = 1.0 if req_ings.is_empty() else float(matched_ings) / float(req_ings.size())
	var qty_scores: Array[float] = []
	if t_rice > 0.0: qty_scores.append(_ratio_accuracy(a_rice, t_rice))
	if t_meat > 0.0: qty_scores.append(_ratio_accuracy(a_meat, t_meat))
	if t_water > 0.0: qty_scores.append(_ratio_accuracy(a_water, t_water))
	var qty_avg: float = 1.0
	if not qty_scores.is_empty():
		var s_sum: float = 0.0
		for q in qty_scores: s_sum += q
		qty_avg = s_sum / float(qty_scores.size())
	var ing_pts: int = int(round((ing_ratio * 0.60 + qty_avg * 0.40) * 35.0))
	breakdown.append({
		"label_ar": "دقة المقادير والكميات (%d/%d)" % [matched_ings, req_ings.size()],
		"label_en": "Ingredients & Measurements (%d/%d)" % [matched_ings, req_ings.size()],
		"points": ing_pts,
		"max_points": 35,
	})

	# 2. Genuine Prep: Soak Duration + Cutting Quality (25 pts)
	var soak_ratio: float = 1.0 if t_soak <= 0.0 else clampf(a_soak / t_soak, 0.0, 1.0)
	var target_cuts: int = int(recipe.get("target_cuts", 1))
	var cut_ratio: float = 1.0 if target_cuts <= 0 else clampf(float(cut_count) / float(target_cuts), 0.0, 1.0)
	var prep_pts: int = int(round(soak_ratio * 12.0 + cut_ratio * 13.0)) - mini(8, raw_penalty_cnt * 4)
	prep_pts = maxi(0, prep_pts)
	breakdown.append({
		"label_ar": "التقطيع وزمن النقع (%.1fث)" % a_soak,
		"label_en": "Prep & Soak Duration (%.1fs)" % a_soak,
		"points": prep_pts,
		"max_points": 25,
	})

	# 3. Spices & Flavor Balance (10 pts)
	var spice_ids: Array = recipe.get("bonus_spices", [])
	var spice_hits: int = 0
	for sp_id in spice_ids:
		if vessel.has_ingredient(String(sp_id)):
			spice_hits += 1
	var spice_pts: int = 10 if spice_ids.is_empty() else int(round((float(spice_hits) / float(spice_ids.size())) * 10.0))
	breakdown.append({
		"label_ar": "توازن البهارات والنكهة",
		"label_en": "Spice & Aroma Balance",
		"points": spice_pts,
		"max_points": 10,
	})

	# 4. Thermal Doneness & Active Stir Duration (20 pts)
	var stir_ratio: float = 1.0 if t_stir <= 0.0 else clampf(a_stir / t_stir, 0.0, 1.0)
	var cook_ratio: float = clampf(vessel.cooking_progress / maxf(0.45, t_done), 0.0, 1.0)
	var cook_pts: int = int(round(cook_ratio * 12.0 + stir_ratio * 8.0))
	breakdown.append({
		"label_ar": "النضج والتحريك (%.1fث)" % a_stir,
		"label_en": "Doneness & Stirring (%.1fs)" % a_stir,
		"points": cook_pts,
		"max_points": 20,
	})

	# 5. Heat Safety & Time (10 pts)
	var safety_pts: int = 10
	if vessel.is_burning:
		safety_pts = -40
	elif vessel.is_overheated:
		safety_pts = 2
	elif game_mode == "challenge":
		var par_s: float = float(recipe.get("par_time_s", 160.0))
		if elapsed_s > par_s * 1.4:
			safety_pts = 4
	breakdown.append({
		"label_ar": "ضبط الحرارة (دون احتراق)" if not vessel.is_burning else "عقوبة احتراق الطعام!",
		"label_en": "Heat Control (No Scorch)" if not vessel.is_burning else "Scorched Penalty!",
		"points": safety_pts,
		"max_points": 10,
	})

	var total_score: int = clampi(ing_pts + prep_pts + spice_pts + cook_pts + safety_pts, 0, 100)
	var stars: int = 0
	if vessel.is_burning or total_score < 35:
		stars = 0
	elif total_score >= 85:
		stars = 3
	elif total_score >= 65:
		stars = 2
	else:
		stars = 1

	var grade_ar := "شيف محترف!"
	var grade_en := "Master Chef!"
	if stars == 0:
		grade_ar = "احترق الطبق — حاول مجدداً"
		grade_en = "Dish Scorched — Try Again"
	elif stars == 1:
		grade_ar = "مقبول — اضبط المقادير والنقع"
		grade_en = "Fair — Refine Quantities"
	elif stars == 2:
		grade_ar = "طهي ممتاز!"
		grade_en = "Delicious Cooking!"

	var prev_completions: int = int(get_recipe_record(recipe_id).get("completions", 0))
	var mult: float = 1.0 if prev_completions == 0 else 0.45
	var base_c: int = int(recipe.get("coin_reward", 300))
	var base_g: int = int(recipe.get("gem_reward", 10))
	var base_x: int = int(recipe.get("xp_reward", 150))
	var coins_earned: int = maxi(25, int(round(float(base_c) * (0.35 + 0.65 * (float(total_score) / 100.0)) * mult))) if stars >= 1 else 25
	var gems_earned: int = maxi(2, int(round(float(base_g) * (float(stars) / 3.0) * mult))) if stars >= 1 else 0
	var xp_earned: int = maxi(35, int(round(float(base_x) * (0.4 + 0.6 * (float(total_score) / 100.0)))))

	return {
		"score": total_score,
		"stars": stars,
		"coins_earned": coins_earned,
		"gems_earned": gems_earned,
		"xp_earned": xp_earned,
		"grade_ar": grade_ar,
		"grade_en": grade_en,
		"breakdown": breakdown,
		"elapsed_s": elapsed_s,
		"metrics": {
			"rice_g": a_rice, "target_rice_g": t_rice,
			"meat_g": a_meat, "target_meat_g": t_meat,
			"water_ml": a_water, "target_water_ml": t_water,
			"soak_s": a_soak, "target_soak_s": t_soak,
			"stir_s": a_stir, "target_stir_s": t_stir,
			"cuts": cut_count, "target_cuts": target_cuts,
			"doneness": vessel.cooking_progress, "target_doneness": t_done,
		},
	}


func get_safe_area_insets(vp: Viewport = null) -> Dictionary:
	## Returns top/bottom/left/right display cutout & system bar margins in current viewport units.
	var empty := {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}
	if DisplayServer.get_name() == "headless":
		return empty
	var win_sz: Vector2i = DisplayServer.window_get_size()
	if win_sz.x <= 0 or win_sz.y <= 0:
		return empty
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	if safe.size.x <= 0 or safe.size.y <= 0:
		return empty
	var vp_sz := Vector2(1280.0, 720.0)
	if vp != null:
		var vr := vp.get_visible_rect().size
		if vr.x > 0.0 and vr.y > 0.0:
			vp_sz = vr
	var sx: float = vp_sz.x / float(win_sz.x)
	var sy: float = vp_sz.y / float(win_sz.y)
	return {
		"left": clampf(float(maxi(0, safe.position.x)) * sx, 0.0, 88.0),
		"top": clampf(float(maxi(0, safe.position.y)) * sy, 0.0, 64.0),
		"right": clampf(float(maxi(0, win_sz.x - safe.end.x)) * sx, 0.0, 88.0),
		"bottom": clampf(float(maxi(0, win_sz.y - safe.end.y)) * sy, 0.0, 64.0),
	}
