class_name PantryDrawer2D
extends Control
## Interactive Lower Wooden Pantry Cabinet ("دولاب المكونات") for MATBAKH 2D.
## Keeps the kitchen countertop clean & uncluttered: players open the carved walnut
## cabinet drawer at the bottom and pull fresh ingredients onto the board, sink, or pot.

signal ingredient_spawn_requested(ingredient_id: String, global_pos: Vector2)

const PANTRY_ITEMS: Array[Dictionary] = [
	{"id": "pot-tool", "ar": "القدر والغطاء", "en": "Pot & Lid", "sprite": "pot_with_lid", "kind": "cookware"},
	{"id": "tea-kettle-tool", "ar": "الكتلي", "en": "Kettle", "sprite": "tea_kettle", "kind": "cookware"},
	{"id": "rice-strainer-tool", "ar": "مشن الأرز", "en": "Strainer", "sprite": "rice_strainer", "kind": "utensil"},
	{"id": "water", "ar": "كوب ماء", "en": "Water Cup", "sprite": "water_cup", "kind": "ingredient"},
	{"id": "basmati-rice", "ar": "أرز بسمتي", "en": "Rice", "sprite": "rice_bowl", "kind": "ingredient"},
	{"id": "yellow-onion", "ar": "بصل أصفر", "en": "Onion", "sprite": "onion_raw", "kind": "ingredient"},
	{"id": "lamb-chunks", "ar": "لحم ضأن", "en": "Lamb", "sprite": "lamb_raw", "kind": "ingredient"},
	{"id": "tomato", "ar": "طماطم", "en": "Tomato", "sprite": "tomato_raw", "kind": "ingredient"},
	{"id": "potato", "ar": "بطاطس", "en": "Potato", "sprite": "potato_raw", "kind": "ingredient"},
	{"id": "garlic", "ar": "ثوم طازج", "en": "Garlic", "sprite": "garlic_raw", "kind": "ingredient"},
	{"id": "fresh-ginger", "ar": "زنجبيل", "en": "Ginger", "sprite": "ginger_raw", "kind": "ingredient"},
	{"id": "lemon", "ar": "ليمون طازج", "en": "Lemon", "sprite": "lemon_raw", "kind": "ingredient"},
	{"id": "green-chili", "ar": "فلفل حار", "en": "Chili", "sprite": "chili_raw", "kind": "ingredient"},
	{"id": "zurbian-spices", "ar": "بهارات زربيان", "en": "Spices", "sprite": "spoon_zurbian", "kind": "spice"},
	{"id": "turmeric-cardamom", "ar": "كركم وهيل", "en": "Cardamom", "sprite": "spoon_turmeric", "kind": "spice"},
	{"id": "saffron", "ar": "زعفران", "en": "Saffron", "sprite": "spoon_saffron", "kind": "spice"},
	{"id": "cooking-oil", "ar": "زيت طبخ", "en": "Oil", "sprite": "spoon_oil", "kind": "spice"},
	{"id": "ghee", "ar": "سمن بلدي", "en": "Ghee", "sprite": "spoon_ghee", "kind": "spice"},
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
var _tray_panel: PanelContainer = null
var _tray_scroll: ScrollContainer = null
var _tray_hbox: HBoxContainer = null
var _slot_stock: Dictionary = {}
var _slot_buttons: Dictionary = {}
var _slot_badges: Dictionary = {}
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
	offset_left = 16.0
	offset_right = -16.0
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
	_tray_panel = tray
	tray.custom_minimum_size = Vector2(1008.0, 134.0)
	tray.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var tray_sb := _sb(Color("#5C351B"), 16, Color("#C9924A"), 3, 0)
	tray_sb.corner_radius_bottom_left = 0
	tray_sb.corner_radius_bottom_right = 0
	tray_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	tray_sb.shadow_size = 12
	tray_sb.shadow_offset = Vector2(0, -4)
	tray.add_theme_stylebox_override("panel", tray_sb)
	tray_center.add_child(tray)

	var scroll := ScrollContainer.new()
	_tray_scroll = scroll
	scroll.custom_minimum_size = Vector2(996.0, 114.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	tray.add_child(scroll)

	var hbox := HBoxContainer.new()
	_tray_hbox = hbox
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_theme_constant_override("separation", 4)
	scroll.add_child(hbox)

	rebuild_from_sim()
	if is_instance_valid(SimBus) and not SimBus.reset_requested.is_connected(_on_sim_reset):
		SimBus.reset_requested.connect(_on_sim_reset)
	if is_instance_valid(GameManager) and not GameManager.recipe_selected.is_connected(_on_recipe_changed):
		GameManager.recipe_selected.connect(_on_recipe_changed)

	_update_handle_label()
	if get_viewport() != null and not get_viewport().size_changed.is_connected(_update_responsive_layout):
		get_viewport().size_changed.connect(_update_responsive_layout)
	_update_responsive_layout()


func _on_sim_reset() -> void:
	call_deferred("rebuild_from_sim")


func _on_recipe_changed(_rid: String) -> void:
	call_deferred("rebuild_from_sim")


func rebuild_from_sim() -> void:
	var r_id: String = SimBus.current_recipe_id if is_instance_valid(SimBus) else "adeni_zurbian"
	var mode: String = GameManager.game_mode if is_instance_valid(GameManager) else "guided"
	rebuild_for_recipe(r_id, mode)


func _find_catalog_spec(ing_id: String) -> Dictionary:
	for s: Dictionary in PANTRY_ITEMS:
		if String(s["id"]) == ing_id:
			return s
	return {}


func _apply_stock_badge(ing_id: String) -> void:
	var st: int = int(_slot_stock.get(ing_id, -1))
	var btn := _slot_buttons.get(ing_id) as Button
	var b_lbl := _slot_badges.get(ing_id) as Label
	if b_lbl != null:
		if st < 0:
			b_lbl.text = "∞"
			b_lbl.add_theme_color_override("font_color", Color("#FFF3B8"))
		elif st > 0:
			b_lbl.text = "×%d" % st
			b_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
		else:
			b_lbl.text = "✓"
			b_lbl.add_theme_color_override("font_color", Color("#9AE6B4"))
	if btn != null:
		var empty_stock: bool = (st == 0)
		btn.disabled = empty_stock
		btn.modulate = Color(0.62, 0.58, 0.52, 0.72) if empty_stock else Color.WHITE


func rebuild_for_recipe(recipe_id: String, mode: String = "guided") -> void:
	if _tray_hbox == null:
		return
	for ch in _tray_hbox.get_children():
		ch.queue_free()
	_slot_stock.clear()
	_slot_buttons.clear()
	_slot_badges.clear()

	var manifest: Array[Dictionary] = RecipeDB.get_recipe_pantry_manifest(recipe_id, mode)
	for entry: Dictionary in manifest:
		var ing_id: String = String(entry["id"])
		var cat: Dictionary = _find_catalog_spec(ing_id)
		if cat.is_empty():
			continue
		var ar_txt: String = String(entry.get("ar", cat.get("ar", ing_id)))
		var en_txt: String = String(entry.get("en", cat.get("en", ing_id)))
		var spr_key: String = String(entry.get("sprite", cat.get("sprite", "")))
		var stock_cnt: int = int(entry.get("stock", -1))
		_slot_stock[ing_id] = stock_cnt

		var slot_btn := Button.new()
		slot_btn.custom_minimum_size = Vector2(76.0, 98.0)
		var sn := _sb(Color("#F3E6CC"), 12, Color("#A97B4B"), 2, 4)
		var sh := _sb(Color("#FFF8E8"), 12, Color("#E3A325"), 2, 4)
		slot_btn.add_theme_stylebox_override("normal", sn)
		slot_btn.add_theme_stylebox_override("hover", sh)
		slot_btn.add_theme_stylebox_override("pressed", sh)
		slot_btn.add_theme_stylebox_override("focus", sn)
		slot_btn.add_theme_stylebox_override("disabled", _sb(Color("#BFA888"), 12, Color("#7A5A3A"), 2, 2))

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
		icon.texture = _load_tex(spr_key)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(icon)

		var lbl := Label.new()
		lbl.name = "SlotLbl_%s" % ing_id
		lbl.text = en_txt if _is_en() else ar_txt
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", Color("#4B2E18"))
		if _font != null:
			lbl.add_theme_font_override("font", _font)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(lbl)

		# Stock badge ("×2", "×1", "✓", or "∞")
		var b_panel := PanelContainer.new()
		b_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		b_panel.offset_left = -28.0
		b_panel.offset_top = 2.0
		b_panel.offset_right = -2.0
		b_panel.offset_bottom = 20.0
		b_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b_panel.add_theme_stylebox_override("panel", _sb(Color("#5B2E0A"), 8, Color("#F2C772"), 1, 0))
		slot_btn.add_child(b_panel)

		var b_lbl := Label.new()
		b_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b_lbl.add_theme_font_size_override("font_size", 10)
		b_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b_panel.add_child(b_lbl)

		_slot_buttons[ing_id] = slot_btn
		_slot_badges[ing_id] = b_lbl
		_apply_stock_badge(ing_id)

		slot_btn.button_down.connect(func():
			var cur_st: int = int(_slot_stock.get(ing_id, -1))
			if cur_st == 0:
				return
			if cur_st > 0:
				_slot_stock[ing_id] = cur_st - 1
				_apply_stock_badge(ing_id)
			var mpos := get_global_mouse_position()
			ingredient_spawn_requested.emit(ing_id, mpos)
		)
		_tray_hbox.add_child(slot_btn)


func _update_responsive_layout() -> void:
	if get_viewport() == null:
		return
	var avail_w: float = maxf(320.0, get_viewport().get_visible_rect().size.x - 40.0)
	if _tray_panel != null:
		_tray_panel.custom_minimum_size = Vector2(minf(1024.0, avail_w), 134.0)
	if _tray_scroll != null:
		_tray_scroll.custom_minimum_size = Vector2(minf(1004.0, maxf(280.0, avail_w - 20.0)), 114.0)
	if _toggle_btn != null:
		_toggle_btn.custom_minimum_size = Vector2(minf(416.0, avail_w * 0.65), 58.0)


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
