class_name PantryDrawer2D
extends Control
## Interactive Lower Wooden Pantry Cabinet ("دولاب المكونات") for MATBAKH 2D.
## Keeps the kitchen countertop clean & uncluttered: players open the carved walnut
## cabinet drawer at the bottom and pull fresh ingredients onto the board, sink, or pot.

signal ingredient_spawn_requested(ingredient_id: String, global_pos: Vector2)

const PANTRY_ITEMS: Array[Dictionary] = [
	{"id": "basmati-rice", "ar": "أرز بسمتي", "en": "Rice", "sprite": "rice_bowl", "kind": "ingredient"},
	{"id": "yellow-onion", "ar": "بصل أصفر", "en": "Onion", "sprite": "onion_raw", "kind": "ingredient"},
	{"id": "lamb-chunks", "ar": "لحم ضأن", "en": "Lamb", "sprite": "lamb_raw", "kind": "ingredient"},
	{"id": "tomato", "ar": "طماطم", "en": "Tomato", "sprite": "tomato_raw", "kind": "ingredient"},
	{"id": "potato", "ar": "بطاطس", "en": "Potato", "sprite": "potato_raw", "kind": "ingredient"},
	{"id": "garlic", "ar": "ثوم طازج", "en": "Garlic", "sprite": "garlic_raw", "kind": "ingredient"},
	{"id": "fresh-ginger", "ar": "زنجبيل", "en": "Ginger", "sprite": "ginger_raw", "kind": "ingredient"},
	{"id": "lemon", "ar": "ليمون طازج", "en": "Lemon", "sprite": "lemon_raw", "kind": "ingredient"},
	{"id": "green-chili", "ar": "فلفل حار", "en": "Chili", "sprite": "chili_raw", "kind": "ingredient"},
	{"id": "zurbian-spices", "ar": "بهارات زربيان", "en": "Spices", "sprite": "spice_zurbian", "kind": "spice"},
	{"id": "turmeric-cardamom", "ar": "كركم وهيل", "en": "Cardamom", "sprite": "spice_turmeric", "kind": "spice"},
	{"id": "saffron", "ar": "زعفران", "en": "Saffron", "sprite": "spice_saffron", "kind": "spice"},
	{"id": "cooking-oil", "ar": "زيت وسمن", "en": "Oil", "sprite": "cooking_oil", "kind": "spice"},
]

class KnifeBadgeIcon extends Control:
	func _draw() -> void:
		var c := size * 0.5
		# Cream parchment square medallion
		draw_rect(Rect2(2, 2, size.x - 4, size.y - 4), Color("#F7E8C9"))
		draw_rect(Rect2(2, 2, size.x - 4, size.y - 4), Color("#7D4A1D"), false, 2.0)
		# Crisp diagonal chef knife blade & walnut handle
		var blade := PackedVector2Array([
			c + Vector2(-9, 2),
			c + Vector2(6, -11),
			c + Vector2(10, -7),
			c + Vector2(-4, 6),
		])
		draw_colored_polygon(blade, Color("#D8E0E8"))
		draw_polyline(blade + PackedVector2Array([blade[0]]), Color("#4B5563"), 1.3)
		var handle := PackedVector2Array([
			c + Vector2(-12, 9),
			c + Vector2(-6, 3),
			c + Vector2(-3, 6),
			c + Vector2(-9, 12),
		])
		draw_colored_polygon(handle, Color("#6E3E1E"))
		draw_circle(c + Vector2(-7, 7), 1.3, Color("#E7C37A"))


var is_open: bool = false
var _font: Font = null
var _drawer_wrap: Control
var _toggle_btn: Button
var _tex_cache: Dictionary = {}
var _closed_y: float = 662.0
var _open_y: float = 532.0


func setup(arabic_font: Font) -> void:
	_font = arabic_font
	_build_drawer()


func _is_en() -> bool:
	return is_instance_valid(GameManager) and GameManager.language == "en"


func _sb(bg: Color, radius: int, border: Color, bw: int = 2, bevel: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.border_color = border
	s.set_border_width_all(bw)
	if bevel > 0:
		s.border_width_bottom = bevel
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s


func _load_tex(key: String) -> Texture2D:
	if _tex_cache.has(key):
		return _tex_cache[key]
	var res_path := "res://assets/2d/sprites/%s.png" % key
	var tex: Texture2D = null
	if ResourceLoader.exists(res_path):
		tex = ResourceLoader.load(res_path) as Texture2D
	if tex == null:
		var abs_path := ProjectSettings.globalize_path(res_path)
		if FileAccess.file_exists(abs_path):
			var img := Image.load_from_file(abs_path)
			if img != null and not img.is_empty():
				tex = ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	return tex


func _glossy_gold_tab_sb(hover: bool) -> StyleBoxTexture:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.45, 0.52, 1.0])
	if hover:
		grad.colors = PackedColorArray([Color("#F9CA68"), Color("#E69E2E"), Color("#D28219"), Color("#AD630F")])
	else:
		grad.colors = PackedColorArray([Color("#F2B852"), Color("#DA8B22"), Color("#C37314"), Color("#9E560B")])
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.width = 64
	gt.height = 48
	gt.fill_from = Vector2(0.0, 0.0)
	gt.fill_to = Vector2(0.0, 1.0)
	# Fall back cleanly via StyleBoxFlat layered rim + warm amber gradient feel
	var sb := StyleBoxTexture.new()
	sb.texture = gt
	sb.content_margin_left = 14
	sb.content_margin_right = 46
	sb.content_margin_top = 8
	sb.content_margin_bottom = 6
	return sb


func _build_drawer() -> void:
	name = "PantryDrawer"
	set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	offset_left = 120.0
	offset_right = -120.0
	offset_top = -58.0
	offset_bottom = 140.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var left_vb := VBoxContainer.new()
	left_vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	left_vb.add_theme_constant_override("separation", 0)
	left_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(left_vb)

	var handle_row := HBoxContainer.new()
	handle_row.alignment = BoxContainer.ALIGNMENT_CENTER
	handle_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_vb.add_child(handle_row)

	# Bottom-Left Extracted Ornate Pantry Pull-Tab with Integrated Chef-Knife Ear (`347x49` -> `416x58`)
	_toggle_btn = Button.new()
	_toggle_btn.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_toggle_btn.custom_minimum_size = Vector2(416.0, 58.0)
	var tab_tex: Texture2D = null
	if ResourceLoader.exists("res://assets/ui/kitchen_hud/pantry_drawer_tab.png"):
		tab_tex = ResourceLoader.load("res://assets/ui/kitchen_hud/pantry_drawer_tab.png") as Texture2D
	if tab_tex == null:
		var img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/ui/kitchen_hud/pantry_drawer_tab.png"))
		if img != null and not img.is_empty():
			tab_tex = ImageTexture.create_from_image(img)
	var tb_n := StyleBoxTexture.new()
	tb_n.texture = tab_tex
	tb_n.content_margin_left = 18
	tb_n.content_margin_right = 96
	tb_n.content_margin_top = 12
	tb_n.content_margin_bottom = 6
	var tb_h := tb_n.duplicate() as StyleBoxTexture
	tb_h.modulate_color = Color(1.08, 1.04, 0.96, 1.0)
	_toggle_btn.add_theme_stylebox_override("normal", tb_n)
	_toggle_btn.add_theme_stylebox_override("hover", tb_h)
	_toggle_btn.add_theme_stylebox_override("pressed", tb_h)
	_toggle_btn.add_theme_stylebox_override("focus", tb_n)
	_toggle_btn.add_theme_color_override("font_color", Color("#FFF8E8"))
	_toggle_btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
	_toggle_btn.add_theme_color_override("font_outline_color", Color("#5B2E0A"))
	_toggle_btn.add_theme_constant_override("outline_size", 4)
	_toggle_btn.add_theme_font_size_override("font_size", 15)
	if _font != null:
		_toggle_btn.add_theme_font_override("font", _font)
	_toggle_btn.pressed.connect(func():
		SoundSynth.play_wood_tap()
		set_open(not is_open)
	)
	handle_row.add_child(_toggle_btn)

	# Main carved walnut wooden cabinet tray (centered cleanly at bottom-center)
	var tray_center := HBoxContainer.new()
	tray_center.alignment = BoxContainer.ALIGNMENT_CENTER
	tray_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_vb.add_child(tray_center)

	var tray := PanelContainer.new()
	tray.custom_minimum_size = Vector2(1008.0, 134.0)
	var tray_sb := _sb(Color("#5C351B"), 16, Color("#C9924A"), 3, 0)
	tray_sb.corner_radius_bottom_left = 0
	tray_sb.corner_radius_bottom_right = 0
	tray_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	tray_sb.shadow_size = 12
	tray_sb.shadow_offset = Vector2(0, -4)
	tray.add_theme_stylebox_override("panel", tray_sb)
	tray_center.add_child(tray)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 4)
	tray.add_child(hbox)

	for spec: Dictionary in PANTRY_ITEMS:
		var ing_id: String = String(spec["id"])
		var slot_btn := Button.new()
		slot_btn.custom_minimum_size = Vector2(72.0, 98.0)
		var sn := _sb(Color("#F3E6CC"), 12, Color("#A97B4B"), 2, 4)
		var sh := _sb(Color("#FFF8E8"), 12, Color("#E3A325"), 2, 4)
		slot_btn.add_theme_stylebox_override("normal", sn)
		slot_btn.add_theme_stylebox_override("hover", sh)
		slot_btn.add_theme_stylebox_override("pressed", sh)
		slot_btn.add_theme_stylebox_override("focus", sn)

		var vb := VBoxContainer.new()
		vb.set_anchors_preset(Control.PRESET_FULL_RECT)
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_theme_constant_override("separation", 4)
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_btn.add_child(vb)

		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(52, 52)
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture = _load_tex(String(spec["sprite"]))
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(icon)

		var lbl := Label.new()
		lbl.name = "SlotLbl_%s" % ing_id
		lbl.text = String(spec["en"] if _is_en() else spec["ar"])
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", Color("#4B2E18"))
		if _font != null:
			lbl.add_theme_font_override("font", _font)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(lbl)

		slot_btn.button_down.connect(func():
			var mpos := get_global_mouse_position()
			ingredient_spawn_requested.emit(ing_id, mpos)
			set_open(false)
		)
		hbox.add_child(slot_btn)

	_update_handle_label()


func set_open(open: bool) -> void:
	is_open = open
	_update_handle_label()
	var tw := create_tween()
	tw.tween_property(self, "offset_top", -194.0 if is_open else -58.0, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.parallel().tween_property(self, "offset_bottom", 0.0 if is_open else 140.0, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


func _update_handle_label() -> void:
	if _toggle_btn == null:
		return
	if _is_en():
		_toggle_btn.text = "▼ Close Pantry" if is_open else "▲ Pantry (Drag to Open)"
	else:
		_toggle_btn.text = "▼ إغلاق دولاب المكونات" if is_open else "▲ دولاب المكونات (اسحب للفتح)"


func refresh_localization() -> void:
	_update_handle_label()
	for spec: Dictionary in PANTRY_ITEMS:
		var lbl := find_child("SlotLbl_%s" % String(spec["id"]), true, false) as Label
		if lbl != null:
			lbl.text = String(spec["en"] if _is_en() else spec["ar"])
