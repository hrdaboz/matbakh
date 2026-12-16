class_name Kitchen2DItem
extends Node2D
## Tactile 2D interactive kitchen item (ingredient, utensil, lid, spice jar, or pot).
## Features juicy squash-and-stretch pickup, dynamic lift shadow, washed sparkle,
## crisp sliced sprite transitions, and zero 3D physics jitter.

var item_id: String = ""
var display_name_ar: String = ""
var display_name_en: String = ""
var kind: String = "ingredient" # "ingredient" | "utensil" | "lid" | "spice" | "cookware"
var ingredient_id: String = ""
var utensil_type: String = "" # "knife" | "spoon" | "water-jug"
var pour_liquid_id: String = "water"
var liquid_remaining_ml: float = 1800.0
var rice_remaining_g: float = 450.0
var doses_remaining: int = 0
var max_doses: int = 0

var home_pos: Vector2 = Vector2.ZERO
var hit_radius: float = 48.0
var base_z: int = 10
var target_px: float = 92.0

var prep_state: int = RecipeDB.PrepState.RAW
var cut_progress: float = 0.0
var is_on_board: bool = false
var is_held: bool = false

var _raw_tex: Texture2D = null
var _sliced_tex: Texture2D = null
var _sprite: Sprite2D = null
var _shadow: Polygon2D = null
var _badge_lbl: Label = null
var _hovered: bool = false
var _move_tween: Tween = null
var wall_mounted: bool = false
var no_shadow: bool = false


func setup(
	id: String,
	name_ar: String,
	name_en: String,
	p_kind: String,
	p_home: Vector2,
	p_target_px: float,
	raw_tex: Texture2D,
	sliced_tex: Texture2D = null,
	p_base_z: int = 10
) -> void:
	item_id = id
	name = id
	display_name_ar = name_ar
	display_name_en = name_en
	kind = p_kind
	home_pos = p_home
	position = p_home
	target_px = p_target_px
	hit_radius = maxf(38.0, p_target_px * 0.56)
	base_z = p_base_z
	z_index = base_z
	_raw_tex = raw_tex
	_sliced_tex = sliced_tex

	# Soft elliptical ground shadow
	_shadow = Polygon2D.new()
	var pts := PackedVector2Array()
	var rx: float = p_target_px * 0.42
	var ry: float = p_target_px * 0.14
	for i in range(18):
		var a: float = (float(i) / 18.0) * TAU
		pts.append(Vector2(cos(a) * rx, sin(a) * ry))
	_shadow.polygon = pts
	_shadow.color = Color(0.12, 0.07, 0.03, 0.32)
	_shadow.position = Vector2(0.0, p_target_px * 0.34)
	add_child(_shadow)

	_sprite = Sprite2D.new()
	_sprite.texture = _raw_tex
	_apply_sprite_scale(_raw_tex)
	add_child(_sprite)

	_badge_lbl = Label.new()
	_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_badge_lbl.position = Vector2(-42, -p_target_px * 0.62)
	_badge_lbl.size = Vector2(84, 22)
	_badge_lbl.add_theme_font_size_override("font_size", 13)
	_badge_lbl.add_theme_color_override("font_color", Color("#7DF0FF"))
	_badge_lbl.add_theme_color_override("font_outline_color", Color("#1C3442"))
	_badge_lbl.add_theme_constant_override("outline_size", 3)
	_badge_lbl.visible = false
	add_child(_badge_lbl)


func set_fill_badge(txt: String, tint: Color = Color("#8CE8FF")) -> void:
	if _badge_lbl == null:
		return
	if txt.is_empty():
		_badge_lbl.visible = false
	else:
		_badge_lbl.text = txt
		_badge_lbl.add_theme_color_override("font_color", tint)
		_badge_lbl.visible = true


func _apply_sprite_scale(tex: Texture2D) -> void:
	if _sprite == null or tex == null:
		return
	var sz: Vector2 = tex.get_size()
	var max_dim: float = maxf(1.0, maxf(sz.x, sz.y))
	var s: float = target_px / max_dim
	_sprite.scale = Vector2(s, s)


func get_display_name() -> String:
	var is_en: bool = is_instance_valid(GameManager) and GameManager.language == "en"
	return display_name_en if is_en else display_name_ar


func contains_point(world_pt: Vector2) -> bool:
	return position.distance_to(world_pt) <= hit_radius


func set_wall_mounted(on: bool) -> void:
	wall_mounted = on
	_update_shadow_visibility()


func set_no_shadow(on: bool) -> void:
	no_shadow = on
	_update_shadow_visibility()


func _update_shadow_visibility() -> void:
	if _shadow == null:
		return
	_shadow.visible = (not no_shadow) and ((not wall_mounted) or (position.y > 410.0))


func set_hovered(on: bool) -> void:
	if _hovered == on:
		return
	_hovered = on
	if is_held:
		return
	var tw := create_tween()
	if on:
		tw.tween_property(self, "scale", Vector2(1.07, 1.07), 0.10).set_ease(Tween.EASE_OUT)
		if _sprite != null:
			_sprite.modulate = Color(1.08, 1.06, 1.0, 1.0)
	else:
		tw.tween_property(self, "scale", Vector2.ONE, 0.10).set_ease(Tween.EASE_OUT)
		if _sprite != null:
			_sprite.modulate = Color.WHITE


func begin_grab() -> void:
	if _move_tween != null and _move_tween.is_valid():
		_move_tween.kill()
		_move_tween = null
	is_held = true
	is_on_board = false
	z_index = 90
	if _shadow != null:
		_shadow.visible = not no_shadow
	SoundSynth.play_pickup()
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.16, 1.06), 0.08).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector2(1.08, 1.08), 0.08).set_ease(Tween.EASE_OUT)
	if _shadow != null:
		var stw := create_tween()
		stw.tween_property(_shadow, "position:y", target_px * 0.56, 0.10)
		stw.parallel().tween_property(_shadow, "color:a", 0.16, 0.10)


func settle_at(target_pos: Vector2, rot_rad: float = 0.0) -> void:
	if _move_tween != null and _move_tween.is_valid():
		_move_tween.kill()
	is_held = false
	z_index = base_z
	_move_tween = create_tween()
	_move_tween.tween_property(self, "position", target_pos, 0.14).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_move_tween.parallel().tween_property(self, "rotation", rot_rad, 0.14).set_ease(Tween.EASE_OUT)
	_move_tween.parallel().tween_property(self, "scale", Vector2.ONE, 0.14).set_ease(Tween.EASE_OUT)
	if _shadow != null:
		var stw := create_tween()
		stw.tween_property(_shadow, "position:y", target_px * 0.34, 0.14)
		stw.parallel().tween_property(_shadow, "color:a", 0.32, 0.14)
		_shadow.visible = (not no_shadow) and ((not wall_mounted) or (target_pos.y > 410.0))
	if _sprite != null:
		_sprite.modulate = Color.WHITE


func apply_cut(amount: float) -> bool:
	var ing_spec: Dictionary = RecipeDB.INGREDIENTS.get(ingredient_id, {})
	if not bool(ing_spec.get("cuttable", false)):
		return false
	if prep_state in [RecipeDB.PrepState.SLICED, RecipeDB.PrepState.DICED, RecipeDB.PrepState.MINCED]:
		return false

	cut_progress = clampf(cut_progress + amount, 0.0, 1.0)
	SoundSynth.play_knife_chop()
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.18, 0.78), 0.05)
	tw.tween_property(self, "scale", Vector2.ONE, 0.12).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)

	if cut_progress >= 1.0:
		prep_state = int(ing_spec.get("cut_target_state", RecipeDB.PrepState.SLICED))
		if _sliced_tex != null and _sprite != null:
			_sprite.texture = _sliced_tex
			_apply_sprite_scale(_sliced_tex)
		_badge_lbl.text = "✓"
		_badge_lbl.add_theme_color_override("font_color", Color("#7BF29A"))
		_badge_lbl.visible = true
		SimBus.emit_signal("ingredient_prepped", item_id, ingredient_id, prep_state)
		SimBus.notify_item_cut(ingredient_id)
		SimBus.emit_feedback("تم تقطيع %s إلى %s!" % [display_name_ar, RecipeDB.get_prep_label_ar(prep_state)], "success")
		return true
	else:
		_badge_lbl.text = "%d%%" % int(round(cut_progress * 100.0))
		_badge_lbl.add_theme_color_override("font_color", Color("#FFE082"))
		_badge_lbl.visible = true
		SimBus.emit_feedback("تقطيع %s (%d%%)..." % [display_name_ar, int(round(cut_progress * 100.0))], "info")
		return false


func mark_washed() -> void:
	if prep_state == RecipeDB.PrepState.RAW or prep_state == RecipeDB.PrepState.MEASURED:
		prep_state = RecipeDB.PrepState.WASHED
	SimBus.notify_item_washed(ingredient_id)
	SoundSynth.play_water_rinse()
	_badge_lbl.text = "💧"
	_badge_lbl.visible = true
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.12, 0.90), 0.08)
	tw.tween_property(self, "scale", Vector2.ONE, 0.14).set_ease(Tween.EASE_OUT)
	SimBus.emit_signal("ingredient_prepped", item_id, ingredient_id, prep_state)
	SimBus.emit_feedback("تم غسل %s تحت صنبور الماء!" % display_name_ar, "success")


func reset_to_home() -> void:
	is_held = false
	is_on_board = false
	cut_progress = 0.0
	rice_remaining_g = 450.0
	prep_state = RecipeDB.PrepState.RAW
	if _sprite != null and _raw_tex != null:
		_sprite.texture = _raw_tex
		_apply_sprite_scale(_raw_tex)
		_sprite.modulate = Color.WHITE
	if _badge_lbl != null:
		_badge_lbl.visible = false
	settle_at(home_pos, 0.0)
