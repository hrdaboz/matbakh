class_name KitchenHUD
extends CanvasLayer
## Minimalist Pure-Drag-and-Drop Arabic HUD:
## - No gameplay shortcut buttons (everything is done physically via 3D drag-and-drop).
## - Crisp NotoNaskhArabicUI font inside sleek rounded glass pills.
## - Top-left step guide + progress dots; Top-right station camera switch + reset;
## - Bottom compact live telemetry pill (Pot °C, Water ml, Burner Flame level, Cook bar).

var _stage_title: Label
var _stage_instr: Label
var _step_dots: Array[Panel] = []
var _feedback_pill: PanelContainer
var _feedback_lbl: Label
var _feedback_timer: float = 0.0

var _temp_lbl: Label
var _water_lbl: Label
var _flame_lbl: Label
var _cook_bar: ProgressBar
var _victory_card: PanelContainer
var _active_station: String = "overview"
var _station_btns: Dictionary = {}
var _arabic_font: Font = null


func _ready() -> void:
	_load_arabic_font()
	_build_ui()
	SimBus.stage_changed.connect(_on_stage_changed)
	SimBus.feedback_emitted.connect(_on_feedback)
	SimBus.vessel_updated.connect(_on_vessel_updated)
	SimBus.burner_changed.connect(_on_burner_changed)
	SimBus.camera_station_requested.connect(_on_station_selected)
	SimBus.reset_requested.connect(_on_reset_ui)


func _load_arabic_font() -> void:
	for fpath: String in [
		"res://assets/fonts/NotoNaskhArabicUI-Bold.ttf",
		"res://assets/fonts/Cairo-VariableFont.ttf",
	]:
		if ResourceLoader.exists(fpath):
			var res := ResourceLoader.load(fpath)
			if res is Font:
				_arabic_font = res as Font
				return
		if FileAccess.file_exists(fpath):
			var ff := FontFile.new()
			var bytes := FileAccess.get_file_as_bytes(fpath)
			if not bytes.is_empty():
				ff.data = bytes
				_arabic_font = ff
				return


func _process(delta: float) -> void:
	if _feedback_timer > 0.0:
		_feedback_timer -= delta
		if _feedback_timer <= 0.0:
			_feedback_pill.visible = false


func _make_pill_style(bg: Color, radius: int = 22, border_col: Color = Color(1.0, 1.0, 1.0, 0.10)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.border_color = border_col
	s.set_border_width_all(1)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s


func _make_btn_theme() -> Theme:
	var theme := Theme.new()
	if _arabic_font != null:
		theme.default_font = _arabic_font
	var normal := _make_pill_style(Color(0.14, 0.11, 0.09, 0.85), 20, Color(0.85, 0.65, 0.30, 0.35))
	normal.content_margin_left = 14
	normal.content_margin_right = 14
	normal.content_margin_top = 7
	normal.content_margin_bottom = 7
	var hover := _make_pill_style(Color(0.24, 0.18, 0.13, 0.92), 20, Color("#F3C46C"))
	hover.content_margin_left = 14
	hover.content_margin_right = 14
	hover.content_margin_top = 7
	hover.content_margin_bottom = 7
	var pressed := _make_pill_style(Color(0.72, 0.48, 0.18, 0.95), 20, Color("#FFF3D6"))
	pressed.content_margin_left = 14
	pressed.content_margin_right = 14
	pressed.content_margin_top = 7
	pressed.content_margin_bottom = 7
	theme.set_stylebox("normal", "Button", normal)
	theme.set_stylebox("hover", "Button", hover)
	theme.set_stylebox("pressed", "Button", pressed)
	theme.set_stylebox("focus", "Button", hover)
	theme.set_color("font_color", "Button", Color("#FFF6E8"))
	theme.set_color("font_hover_color", "Button", Color("#FFE09A"))
	theme.set_color("font_pressed_color", "Button", Color("#FFFFFF"))
	return theme


func _build_ui() -> void:
	var root := Control.new()
	root.name = "HUDRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = _make_btn_theme()
	add_child(root)

	# === TOP FLOATING CAPSULES ===
	var top_margin := MarginContainer.new()
	top_margin.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_margin.add_theme_constant_override("margin_left", 16)
	top_margin.add_theme_constant_override("margin_right", 16)
	top_margin.add_theme_constant_override("margin_top", 12)
	top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top_margin)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 12)
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_margin.add_child(top_row)

	var step_pill := PanelContainer.new()
	step_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	step_pill.add_theme_stylebox_override("panel", _make_pill_style(Color(0.08, 0.06, 0.05, 0.78), 22, Color(0.84, 0.62, 0.28, 0.40)))
	top_row.add_child(step_pill)

	var step_vbox := VBoxContainer.new()
	step_vbox.add_theme_constant_override("separation", 3)
	step_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	step_pill.add_child(step_vbox)

	var title_dots_row := HBoxContainer.new()
	title_dots_row.add_theme_constant_override("separation", 10)
	title_dots_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	step_vbox.add_child(title_dots_row)

	_stage_title = Label.new()
	_stage_title.text = String(RecipeDB.ZURBIAN_STAGES[0]["title_ar"])
	_stage_title.add_theme_color_override("font_color", Color("#F5CA76"))
	_stage_title.add_theme_font_size_override("font_size", 15)
	title_dots_row.add_child(_stage_title)

	var dots_box := HBoxContainer.new()
	dots_box.add_theme_constant_override("separation", 5)
	dots_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_dots_row.add_child(dots_box)
	for i in range(RecipeDB.ZURBIAN_STAGES.size()):
		var dot := Panel.new()
		dot.custom_minimum_size = Vector2(10, 10)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ds := StyleBoxFlat.new()
		ds.set_corner_radius_all(5)
		ds.bg_color = Color("#F5CA76") if i == 0 else Color(1, 1, 1, 0.22)
		dot.add_theme_stylebox_override("panel", ds)
		dots_box.add_child(dot)
		_step_dots.append(dot)

	_stage_instr = Label.new()
	_stage_instr.text = String(RecipeDB.ZURBIAN_STAGES[0]["instruction_ar"])
	_stage_instr.add_theme_color_override("font_color", Color("#EFE7DC"))
	_stage_instr.add_theme_font_size_override("font_size", 13)
	step_vbox.add_child(_stage_instr)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(spacer)

	var nav_pill := PanelContainer.new()
	nav_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nav_pill.add_theme_stylebox_override("panel", _make_pill_style(Color(0.08, 0.06, 0.05, 0.72), 24, Color(1.0, 1.0, 1.0, 0.12)))
	top_row.add_child(nav_pill)

	var nav_row := HBoxContainer.new()
	nav_row.add_theme_constant_override("separation", 6)
	nav_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nav_pill.add_child(nav_row)

	var station_labels := {
		"overview": "الكل",
		"prep": "التحضير",
		"stove": "الموقد",
		"spices": "البهارات",
		"serving": "التقديم",
	}
	for st_id: String in ["overview", "prep", "stove", "spices", "serving"]:
		var btn := Button.new()
		btn.text = station_labels[st_id]
		btn.custom_minimum_size = Vector2(0, 36)
		btn.add_theme_font_size_override("font_size", 13)
		btn.pressed.connect(func(): SimBus.emit_signal("camera_station_requested", st_id))
		nav_row.add_child(btn)
		_station_btns[st_id] = btn

	var reset_btn := Button.new()
	reset_btn.text = "إعادة"
	reset_btn.custom_minimum_size = Vector2(0, 36)
	reset_btn.add_theme_font_size_override("font_size", 13)
	reset_btn.pressed.connect(func(): SimBus.emit_signal("reset_requested"))
	nav_row.add_child(reset_btn)

	# === FLOATING TOAST FEEDBACK PILL ===
	_feedback_pill = PanelContainer.new()
	_feedback_pill.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_feedback_pill.offset_top = 88
	_feedback_pill.offset_left = -210
	_feedback_pill.offset_right = 210
	_feedback_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_feedback_pill.add_theme_stylebox_override("panel", _make_pill_style(Color(0.09, 0.07, 0.05, 0.86), 20, Color(0.95, 0.78, 0.40, 0.45)))
	_feedback_pill.visible = false
	root.add_child(_feedback_pill)

	_feedback_lbl = Label.new()
	_feedback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback_lbl.add_theme_font_size_override("font_size", 14)
	_feedback_pill.add_child(_feedback_lbl)

	# === BOTTOM TELEMETRY PILL ONLY (no action shortcut buttons) ===
	var bot_center := CenterContainer.new()
	bot_center.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot_center.offset_top = -62
	bot_center.offset_bottom = -14
	bot_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bot_center)

	var tele_pill := PanelContainer.new()
	tele_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tele_pill.add_theme_stylebox_override("panel", _make_pill_style(Color(0.08, 0.06, 0.05, 0.78), 22, Color(0.84, 0.62, 0.28, 0.35)))
	bot_center.add_child(tele_pill)

	var tele_box := HBoxContainer.new()
	tele_box.add_theme_constant_override("separation", 14)
	tele_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tele_pill.add_child(tele_box)

	_temp_lbl = Label.new()
	_temp_lbl.text = "24°C"
	_temp_lbl.add_theme_color_override("font_color", Color("#FFA45C"))
	_temp_lbl.add_theme_font_size_override("font_size", 14)
	tele_box.add_child(_temp_lbl)

	_water_lbl = Label.new()
	_water_lbl.text = "ماء: 0 مل"
	_water_lbl.add_theme_color_override("font_color", Color("#87D9F2"))
	_water_lbl.add_theme_font_size_override("font_size", 14)
	tele_box.add_child(_water_lbl)

	_flame_lbl = Label.new()
	_flame_lbl.text = "الشعلة: 0/5"
	_flame_lbl.add_theme_color_override("font_color", Color("#FFCC66"))
	_flame_lbl.add_theme_font_size_override("font_size", 14)
	tele_box.add_child(_flame_lbl)

	_cook_bar = ProgressBar.new()
	_cook_bar.custom_minimum_size = Vector2(96, 14)
	_cook_bar.max_value = 100.0
	_cook_bar.value = 0.0
	_cook_bar.show_percentage = false
	_cook_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bar_bg := _make_pill_style(Color(1, 1, 1, 0.14), 7, Color(0, 0, 0, 0))
	bar_bg.set_content_margin_all(0)
	var bar_fg := _make_pill_style(Color("#5CE08C"), 7, Color(0, 0, 0, 0))
	bar_fg.set_content_margin_all(0)
	_cook_bar.add_theme_stylebox_override("background", bar_bg)
	_cook_bar.add_theme_stylebox_override("fill", bar_fg)
	tele_box.add_child(_cook_bar)

	# === VICTORY CELEBRATION PILL CARD ===
	_victory_card = PanelContainer.new()
	_victory_card.set_anchors_preset(Control.PRESET_CENTER)
	_victory_card.offset_left = -220
	_victory_card.offset_right = 220
	_victory_card.offset_top = -90
	_victory_card.offset_bottom = 90
	_victory_card.add_theme_stylebox_override("panel", _make_pill_style(Color(0.08, 0.06, 0.04, 0.92), 28, Color("#F5CA76")))
	_victory_card.visible = false
	root.add_child(_victory_card)

	var v_vbox := VBoxContainer.new()
	v_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	v_vbox.add_theme_constant_override("separation", 12)
	_victory_card.add_child(v_vbox)

	var v_title := Label.new()
	v_title.text = "بالعافية! أتممت تحضير الزربيان العدني"
	v_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v_title.add_theme_color_override("font_color", Color("#72F2A1"))
	v_title.add_theme_font_size_override("font_size", 19)
	v_vbox.add_child(v_title)

	var v_sub := Label.new()
	v_sub.text = "أنجزت الغسل والتقطيع والسكب والتحريك والتسوية والتقديم يدوياً بالكامل."
	v_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v_sub.add_theme_color_override("font_color", Color("#F4ECE1"))
	v_sub.add_theme_font_size_override("font_size", 13)
	v_vbox.add_child(v_sub)

	var replay_btn := Button.new()
	replay_btn.text = "العب من جديد"
	replay_btn.custom_minimum_size = Vector2(180, 44)
	replay_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	replay_btn.pressed.connect(func(): SimBus.emit_signal("reset_requested"))
	v_vbox.add_child(replay_btn)

	_on_station_selected("overview")


func _on_station_selected(station_id: String) -> void:
	_active_station = station_id
	for sid: String in _station_btns.keys():
		var b: Button = _station_btns[sid]
		if sid == _active_station:
			b.add_theme_color_override("font_color", Color("#F5CA76"))
		else:
			b.add_theme_color_override("font_color", Color("#EFE7DC"))


func _on_reset_ui() -> void:
	_victory_card.visible = false
	_on_stage_changed(0, RecipeDB.ZURBIAN_STAGES[0])


func _on_stage_changed(idx: int, stage_data: Dictionary) -> void:
	_stage_title.text = String(stage_data.get("title_ar", ""))
	_stage_instr.text = String(stage_data.get("instruction_ar", ""))
	for i in range(_step_dots.size()):
		var sb := _step_dots[i].get_theme_stylebox("panel") as StyleBoxFlat
		if sb != null:
			if i < idx:
				sb.bg_color = Color("#5CE08C")
			elif i == idx:
				sb.bg_color = Color("#F5CA76")
			else:
				sb.bg_color = Color(1, 1, 1, 0.22)
	_victory_card.visible = SimBus.recipe_completed


func _on_feedback(msg: String, severity: String) -> void:
	_feedback_lbl.text = msg
	match severity:
		"success": _feedback_lbl.add_theme_color_override("font_color", Color("#72F2A1"))
		"warn": _feedback_lbl.add_theme_color_override("font_color", Color("#FFCC55"))
		"error": _feedback_lbl.add_theme_color_override("font_color", Color("#FF7366"))
		_: _feedback_lbl.add_theme_color_override("font_color", Color("#FFF3D6"))
	_feedback_pill.visible = true
	_feedback_timer = 3.2


func _on_burner_changed(slot: String, level: int) -> void:
	if slot != "front-left":
		return
	var spec: Dictionary = RecipeDB.HEAT_SPECS.get(level, RecipeDB.HEAT_SPECS[0])
	_flame_lbl.text = "الشعلة: %s (%d/5)" % [String(spec["label_ar"]), level]


func _on_vessel_updated(vessel_id: String, state: ThermalModel.VesselState) -> void:
	if vessel_id != SimBus.primary_pot_id:
		return
	_temp_lbl.text = "%d°C" % int(round(state.temperature_c))
	_water_lbl.text = "ماء: %d مل" % int(round(state.liquid_ml))
	_cook_bar.value = state.cooking_progress * 100.0
