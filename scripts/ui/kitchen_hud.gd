class_name KitchenHUD
extends CanvasLayer
## Complete Professional Arabic/English Kitchen HUD:
## - Top-left/right adaptive Step Tracker, progress dots, Challenge timer, Station pills,
##   Lighting mood toggle, Recipe Switcher, Reset, and Pause/Settings modal.
## - Bottom-left circular KitchenJoystick (Virtual Joystick) for free movement around kitchen.
## - Bottom-center dynamic Active Vessel Telemetry (Pot name, Temp °C, Liquid ml, Burner 0-5, Cook progress).
## - Floating Hover Inspection Tag + Toast Feedback + Star-Rated Victory Evaluation Card.

const KitchenJoystickScript := preload("res://scripts/ui/virtual_joystick.gd")
const RecipeBookScript := preload("res://scripts/ui/recipe_book_modal.gd")

var _root: Control
var _stage_title: Label
var _stage_instr: Label
var _timer_lbl: Label
var _step_dots: Array[Panel] = []
var _dots_box: HBoxContainer
var _feedback_pill: PanelContainer
var _feedback_lbl: Label
var _feedback_timer: float = 0.0

var _hover_pill: PanelContainer
var _hover_title: Label
var _hover_detail: Label

var _vessel_lbl: Label
var _temp_lbl: Label
var _water_lbl: Label
var _flame_lbl: Label
var _cook_bar: ProgressBar

var _joystick: KitchenJoystick
var _joy_hint_lbl: Label

var _victory_card: PanelContainer
var _v_title: Label
var _v_stars_lbl: Label
var _v_score_lbl: Label
var _v_breakdown_box: VBoxContainer
var _v_replay_btn: Button
var _v_next_btn: Button
var _v_menu_btn: Button

var _pause_modal: PanelContainer
var _recipe_modal: Control

var _active_station: String = "overview"
var _station_btns: Dictionary = {}
var _mood_btn: Button
var _guide_btn: Button
var _recipes_btn: Button
var _reset_btn: Button
var _pause_btn: Button
var _arabic_font: Font = null


func _ready() -> void:
	_load_arabic_font()
	_build_ui()
	SimBus.stage_changed.connect(_on_stage_changed)
	SimBus.feedback_emitted.connect(_on_feedback)
	SimBus.vessel_updated.connect(_on_vessel_updated)
	SimBus.active_vessel_changed.connect(_on_active_vessel_changed)
	SimBus.burner_changed.connect(_on_burner_changed)
	SimBus.camera_station_requested.connect(_on_station_selected)
	SimBus.reset_requested.connect(_on_reset_ui)
	SimBus.hovered_item_changed.connect(_on_hovered_item_changed)
	SimBus.recipe_evaluated.connect(_on_recipe_evaluated)
	SimBus.lighting_mood_changed.connect(_on_mood_changed)
	if is_instance_valid(GameManager):
		GameManager.settings_changed.connect(_apply_settings_to_ui)
		GameManager.language_changed.connect(func(_l: String): _refresh_localization())

	_refresh_localization()
	_apply_settings_to_ui()
	_rebuild_step_dots()
	_sync_active_vessel_ui()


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


func _tr(ar: String, en: String) -> String:
	return GameManager.tr_text(ar, en) if is_instance_valid(GameManager) else ar


func _is_en() -> bool:
	return is_instance_valid(GameManager) and GameManager.language == "en"


func _process(delta: float) -> void:
	if _feedback_timer > 0.0:
		_feedback_timer -= delta
		if _feedback_timer <= 0.0:
			_feedback_pill.visible = false

	if _timer_lbl != null and is_instance_valid(GameManager):
		if GameManager.game_mode == "challenge" and not SimBus.recipe_completed:
			var recipe := RecipeDB.get_recipe(SimBus.current_recipe_id)
			var par_s: float = float(recipe.get("par_time_s", 140.0))
			var rem: float = maxf(0.0, par_s - SimBus.elapsed_time_s)
			var mins: int = int(rem) / 60
			var secs: int = int(rem) % 60
			_timer_lbl.visible = true
			_timer_lbl.text = "%02d:%02d" % [mins, secs]
			_timer_lbl.add_theme_color_override("font_color", Color("#FF6E5C") if rem < 25.0 else Color("#FFE09A"))
		else:
			_timer_lbl.visible = false


func _make_pill_style(bg: Color, radius: int = 22, border_col: Color = Color(1.0, 1.0, 1.0, 0.12)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.border_color = border_col
	s.set_border_width_all(1)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s


func _make_btn_theme() -> Theme:
	var theme := Theme.new()
	if _arabic_font != null:
		theme.default_font = _arabic_font
	var normal := _make_pill_style(Color(0.14, 0.11, 0.09, 0.86), 18, Color(0.85, 0.65, 0.30, 0.38))
	normal.content_margin_left = 12
	normal.content_margin_right = 12
	normal.content_margin_top = 6
	normal.content_margin_bottom = 6
	var hover := _make_pill_style(Color(0.26, 0.19, 0.13, 0.94), 18, Color("#F3C46C"))
	hover.content_margin_left = 12
	hover.content_margin_right = 12
	hover.content_margin_top = 6
	hover.content_margin_bottom = 6
	var pressed := _make_pill_style(Color(0.72, 0.48, 0.18, 0.96), 18, Color("#FFF3D6"))
	pressed.content_margin_left = 12
	pressed.content_margin_right = 12
	pressed.content_margin_top = 6
	pressed.content_margin_bottom = 6
	theme.set_stylebox("normal", "Button", normal)
	theme.set_stylebox("hover", "Button", hover)
	theme.set_stylebox("pressed", "Button", pressed)
	theme.set_stylebox("focus", "Button", hover)
	theme.set_color("font_color", "Button", Color("#FFF6E8"))
	theme.set_color("font_hover_color", "Button", Color("#FFE09A"))
	theme.set_color("font_pressed_color", "Button", Color("#FFFFFF"))
	return theme


func _build_ui() -> void:
	_root = Control.new()
	_root.name = "HUDRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = _make_btn_theme()
	add_child(_root)

	# === TOP FLOATING CAPSULES ===
	var top_margin := MarginContainer.new()
	top_margin.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_margin.add_theme_constant_override("margin_left", 14)
	top_margin.add_theme_constant_override("margin_right", 14)
	top_margin.add_theme_constant_override("margin_top", 10)
	top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(top_margin)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 10)
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_margin.add_child(top_row)

	var step_pill := PanelContainer.new()
	step_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	step_pill.add_theme_stylebox_override("panel", _make_pill_style(Color(0.08, 0.06, 0.05, 0.80), 20, Color(0.84, 0.62, 0.28, 0.42)))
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
	_stage_title.add_theme_color_override("font_color", Color("#F5CA76"))
	_stage_title.add_theme_font_size_override("font_size", 14)
	title_dots_row.add_child(_stage_title)

	_dots_box = HBoxContainer.new()
	_dots_box.add_theme_constant_override("separation", 5)
	_dots_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_dots_row.add_child(_dots_box)

	_timer_lbl = Label.new()
	_timer_lbl.visible = false
	_timer_lbl.add_theme_font_size_override("font_size", 14)
	title_dots_row.add_child(_timer_lbl)

	_stage_instr = Label.new()
	_stage_instr.add_theme_color_override("font_color", Color("#EFE7DC"))
	_stage_instr.add_theme_font_size_override("font_size", 12)
	step_vbox.add_child(_stage_instr)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(spacer)

	var nav_pill := PanelContainer.new()
	nav_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nav_pill.add_theme_stylebox_override("panel", _make_pill_style(Color(0.08, 0.06, 0.05, 0.76), 22, Color(1.0, 1.0, 1.0, 0.14)))
	top_row.add_child(nav_pill)

	var nav_row := HBoxContainer.new()
	nav_row.add_theme_constant_override("separation", 5)
	nav_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nav_pill.add_child(nav_row)

	for st_id: String in ["overview", "prep", "stove", "spices", "serving"]:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 34)
		btn.add_theme_font_size_override("font_size", 12)
		btn.pressed.connect(func():
			SoundSynth.play_ui_click()
			SimBus.emit_signal("camera_station_requested", st_id)
		)
		nav_row.add_child(btn)
		_station_btns[st_id] = btn

	_recipes_btn = Button.new()
	_recipes_btn.custom_minimum_size = Vector2(0, 34)
	_recipes_btn.add_theme_font_size_override("font_size", 12)
	_recipes_btn.pressed.connect(func():
		SoundSynth.play_ui_click()
		_open_recipe_modal()
	)
	nav_row.add_child(_recipes_btn)

	_mood_btn = Button.new()
	_mood_btn.custom_minimum_size = Vector2(0, 34)
	_mood_btn.add_theme_font_size_override("font_size", 12)
	_mood_btn.pressed.connect(func():
		SoundSynth.play_ui_click()
		SimBus.toggle_lighting_mood()
	)
	nav_row.add_child(_mood_btn)

	_guide_btn = Button.new()
	_guide_btn.custom_minimum_size = Vector2(0, 34)
	_guide_btn.add_theme_font_size_override("font_size", 12)
	_guide_btn.pressed.connect(func():
		SoundSynth.play_ui_click()
		if is_instance_valid(GameManager):
			var cur := bool(GameManager.settings.get("show_guide", true))
			GameManager.update_setting("show_guide", not cur)
	)
	nav_row.add_child(_guide_btn)

	_reset_btn = Button.new()
	_reset_btn.custom_minimum_size = Vector2(0, 34)
	_reset_btn.add_theme_font_size_override("font_size", 12)
	_reset_btn.pressed.connect(func():
		SoundSynth.play_ui_click()
		SimBus.emit_signal("reset_requested")
	)
	nav_row.add_child(_reset_btn)

	_pause_btn = Button.new()
	_pause_btn.text = "⚙"
	_pause_btn.custom_minimum_size = Vector2(36, 34)
	_pause_btn.add_theme_font_size_override("font_size", 14)
	_pause_btn.pressed.connect(func():
		SoundSynth.play_ui_click()
		_toggle_pause_modal(true)
	)
	nav_row.add_child(_pause_btn)

	# === FLOATING TOAST FEEDBACK PILL ===
	_feedback_pill = PanelContainer.new()
	_feedback_pill.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_feedback_pill.offset_top = 84
	_feedback_pill.offset_left = -220
	_feedback_pill.offset_right = 220
	_feedback_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_feedback_pill.add_theme_stylebox_override("panel", _make_pill_style(Color(0.09, 0.07, 0.05, 0.88), 20, Color(0.95, 0.78, 0.40, 0.45)))
	_feedback_pill.visible = false
	_root.add_child(_feedback_pill)

	_feedback_lbl = Label.new()
	_feedback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback_lbl.add_theme_font_size_override("font_size", 13)
	_feedback_pill.add_child(_feedback_lbl)

	# === HOVER INSPECTION BADGE ===
	_hover_pill = PanelContainer.new()
	_hover_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hover_pill.add_theme_stylebox_override("panel", _make_pill_style(Color(0.07, 0.05, 0.04, 0.88), 14, Color(0.95, 0.78, 0.40, 0.55)))
	_hover_pill.visible = false
	_root.add_child(_hover_pill)

	var h_vbox := VBoxContainer.new()
	h_vbox.add_theme_constant_override("separation", 1)
	h_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hover_pill.add_child(h_vbox)

	_hover_title = Label.new()
	_hover_title.add_theme_color_override("font_color", Color("#F5CA76"))
	_hover_title.add_theme_font_size_override("font_size", 13)
	h_vbox.add_child(_hover_title)

	_hover_detail = Label.new()
	_hover_detail.add_theme_color_override("font_color", Color("#EFE7DC"))
	_hover_detail.add_theme_font_size_override("font_size", 11)
	h_vbox.add_child(_hover_detail)

	# === BOTTOM-LEFT VIRTUAL JOYSTICK (always pinned bottom-left regardless of RTL) ===
	var joy_box := VBoxContainer.new()
	joy_box.name = "JoystickContainer"
	joy_box.layout_direction = Control.LAYOUT_DIRECTION_LTR
	joy_box.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	joy_box.offset_left = 18
	joy_box.offset_right = 152
	joy_box.offset_top = -168
	joy_box.offset_bottom = -14
	joy_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joy_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_root.add_child(joy_box)

	_joystick = KitchenJoystickScript.new()
	_joystick.name = "KitchenJoystick"
	_joystick.joystick_moved.connect(_on_joystick_moved)
	joy_box.add_child(_joystick)

	_joy_hint_lbl = Label.new()
	_joy_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_joy_hint_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.82, 0.72))
	_joy_hint_lbl.add_theme_font_size_override("font_size", 11)
	_joy_hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joy_box.add_child(_joy_hint_lbl)

	# === BOTTOM-CENTER DYNAMIC TELEMETRY PILL ===
	var bot_center := CenterContainer.new()
	bot_center.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot_center.offset_top = -62
	bot_center.offset_bottom = -14
	bot_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bot_center)

	var tele_pill := PanelContainer.new()
	tele_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tele_pill.add_theme_stylebox_override("panel", _make_pill_style(Color(0.08, 0.06, 0.05, 0.82), 22, Color(0.84, 0.62, 0.28, 0.38)))
	bot_center.add_child(tele_pill)

	var tele_box := HBoxContainer.new()
	tele_box.add_theme_constant_override("separation", 12)
	tele_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tele_pill.add_child(tele_box)

	_vessel_lbl = Label.new()
	_vessel_lbl.add_theme_color_override("font_color", Color("#F5CA76"))
	_vessel_lbl.add_theme_font_size_override("font_size", 13)
	tele_box.add_child(_vessel_lbl)

	_temp_lbl = Label.new()
	_temp_lbl.text = "24°C"
	_temp_lbl.add_theme_color_override("font_color", Color("#FFA45C"))
	_temp_lbl.add_theme_font_size_override("font_size", 13)
	tele_box.add_child(_temp_lbl)

	_water_lbl = Label.new()
	_water_lbl.add_theme_color_override("font_color", Color("#87D9F2"))
	_water_lbl.add_theme_font_size_override("font_size", 13)
	tele_box.add_child(_water_lbl)

	_flame_lbl = Label.new()
	_flame_lbl.add_theme_color_override("font_color", Color("#FFCC66"))
	_flame_lbl.add_theme_font_size_override("font_size", 13)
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

	_build_victory_card()
	_build_pause_modal()
	_build_recipe_modal()
	_on_station_selected("overview")


func _build_victory_card() -> void:
	_victory_card = PanelContainer.new()
	_victory_card.name = "VictoryCard"
	_victory_card.set_anchors_preset(Control.PRESET_CENTER)
	_victory_card.offset_left = -245
	_victory_card.offset_right = 245
	_victory_card.offset_top = -175
	_victory_card.offset_bottom = 175
	_victory_card.add_theme_stylebox_override("panel", _make_pill_style(Color(0.08, 0.06, 0.04, 0.95), 26, Color("#F5CA76")))
	_victory_card.visible = false
	_root.add_child(_victory_card)

	var v_vbox := VBoxContainer.new()
	v_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	v_vbox.add_theme_constant_override("separation", 10)
	_victory_card.add_child(v_vbox)

	_v_stars_lbl = Label.new()
	_v_stars_lbl.text = "★★★"
	_v_stars_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_v_stars_lbl.add_theme_color_override("font_color", Color("#FFD25A"))
	_v_stars_lbl.add_theme_font_size_override("font_size", 32)
	v_vbox.add_child(_v_stars_lbl)

	_v_title = Label.new()
	_v_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_v_title.add_theme_color_override("font_color", Color("#72F2A1"))
	_v_title.add_theme_font_size_override("font_size", 19)
	v_vbox.add_child(_v_title)

	_v_score_lbl = Label.new()
	_v_score_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_v_score_lbl.add_theme_color_override("font_color", Color("#FFE8B8"))
	_v_score_lbl.add_theme_font_size_override("font_size", 15)
	v_vbox.add_child(_v_score_lbl)

	_v_breakdown_box = VBoxContainer.new()
	_v_breakdown_box.add_theme_constant_override("separation", 4)
	v_vbox.add_child(_v_breakdown_box)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 10)
	v_vbox.add_child(btn_row)

	_v_replay_btn = Button.new()
	_v_replay_btn.custom_minimum_size = Vector2(130, 42)
	_v_replay_btn.pressed.connect(func():
		SoundSynth.play_ui_click()
		SimBus.emit_signal("reset_requested")
	)
	btn_row.add_child(_v_replay_btn)

	_v_next_btn = Button.new()
	_v_next_btn.custom_minimum_size = Vector2(140, 42)
	_v_next_btn.pressed.connect(_on_next_recipe_pressed)
	btn_row.add_child(_v_next_btn)

	_v_menu_btn = Button.new()
	_v_menu_btn.custom_minimum_size = Vector2(130, 42)
	_v_menu_btn.pressed.connect(_go_to_main_menu)
	btn_row.add_child(_v_menu_btn)


func _build_pause_modal() -> void:
	_pause_modal = PanelContainer.new()
	_pause_modal.name = "PauseModal"
	_pause_modal.set_anchors_preset(Control.PRESET_CENTER)
	_pause_modal.offset_left = -220
	_pause_modal.offset_right = 220
	_pause_modal.offset_top = -205
	_pause_modal.offset_bottom = 205
	_pause_modal.add_theme_stylebox_override("panel", _make_pill_style(Color(0.08, 0.06, 0.04, 0.96), 24, Color("#F5CA76")))
	_pause_modal.visible = false
	_root.add_child(_pause_modal)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_pause_modal.add_child(vb)

	var hdr := Label.new()
	hdr.name = "PauseTitle"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_color_override("font_color", Color("#F5CA76"))
	hdr.add_theme_font_size_override("font_size", 18)
	vb.add_child(hdr)

	# Volume sliders
	for item_cfg in [
		{"key": "master_volume", "ar": "الصوت العام", "en": "Master Volume"},
		{"key": "foley_volume", "ar": "أصوات الطهي (Foley)", "en": "Cooking Foley"},
		{"key": "ambience_volume", "ar": "أجواء الموقد والغليان", "en": "Stove Ambience"},
		{"key": "camera_sensitivity", "ar": "حساسية الكاميرا", "en": "Camera Sensitivity", "min": 0.4, "max": 2.0},
	]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		vb.add_child(row)
		var lbl := Label.new()
		lbl.name = "Lbl_%s" % String(item_cfg["key"])
		lbl.custom_minimum_size = Vector2(170, 0)
		lbl.add_theme_font_size_override("font_size", 13)
		row.add_child(lbl)

		var sl := HSlider.new()
		sl.name = "Slider_%s" % String(item_cfg["key"])
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sl.min_value = float(item_cfg.get("min", 0.0))
		sl.max_value = float(item_cfg.get("max", 1.0))
		sl.step = 0.05
		var s_key: String = String(item_cfg["key"])
		if is_instance_valid(GameManager):
			sl.value = float(GameManager.settings.get(s_key, 0.85))
		sl.value_changed.connect(func(v: float):
			if is_instance_valid(GameManager):
				GameManager.update_setting(s_key, v)
		)
		row.add_child(sl)

	# Toggles row
	var t_row := HBoxContainer.new()
	t_row.alignment = BoxContainer.ALIGNMENT_CENTER
	t_row.add_theme_constant_override("separation", 8)
	vb.add_child(t_row)

	var joy_chk := CheckButton.new()
	joy_chk.name = "ToggleJoystick"
	joy_chk.button_pressed = bool(GameManager.settings.get("show_joystick", true)) if is_instance_valid(GameManager) else true
	joy_chk.toggled.connect(func(on: bool):
		if is_instance_valid(GameManager):
			GameManager.update_setting("show_joystick", on)
	)
	t_row.add_child(joy_chk)

	var lang_btn := Button.new()
	lang_btn.name = "ToggleLanguage"
	lang_btn.pressed.connect(func():
		SoundSynth.play_ui_click()
		if is_instance_valid(GameManager):
			GameManager.set_language("en" if GameManager.language == "ar" else "ar")
	)
	t_row.add_child(lang_btn)

	# Action buttons
	var resume_btn := Button.new()
	resume_btn.name = "ResumeBtn"
	resume_btn.custom_minimum_size = Vector2(0, 40)
	resume_btn.pressed.connect(func():
		SoundSynth.play_ui_click()
		_toggle_pause_modal(false)
	)
	vb.add_child(resume_btn)

	var restart_btn := Button.new()
	restart_btn.name = "RestartBtn"
	restart_btn.custom_minimum_size = Vector2(0, 38)
	restart_btn.pressed.connect(func():
		SoundSynth.play_ui_click()
		_toggle_pause_modal(false)
		SimBus.emit_signal("reset_requested")
	)
	vb.add_child(restart_btn)

	var menu_btn := Button.new()
	menu_btn.name = "MenuBtn"
	menu_btn.custom_minimum_size = Vector2(0, 38)
	menu_btn.pressed.connect(_go_to_main_menu)
	vb.add_child(menu_btn)


func _build_recipe_modal() -> void:
	_recipe_modal = RecipeBookScript.new()
	_recipe_modal.setup(_arabic_font)
	_recipe_modal.recipe_chosen.connect(func(r_id: String):
		if is_instance_valid(GameManager):
			GameManager.select_recipe(r_id)
		SimBus.is_paused = false
		SimBus.emit_signal("reset_requested")
	)
	_recipe_modal.book_closed.connect(func():
		SimBus.is_paused = false
	)
	_root.add_child(_recipe_modal)


func _open_recipe_modal() -> void:
	_pause_modal.visible = false
	SimBus.is_paused = true
	_recipe_modal.open_book(SimBus.current_recipe_id)


func _toggle_pause_modal(open: bool) -> void:
	_recipe_modal.visible = false
	_pause_modal.visible = open
	SimBus.is_paused = open


func _go_to_main_menu() -> void:
	SoundSynth.play_ui_click()
	SimBus.is_paused = false
	if ResourceLoader.exists("res://scenes/MainMenu.tscn"):
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")


func _on_next_recipe_pressed() -> void:
	SoundSynth.play_ui_click()
	var idx: int = RecipeDB.RECIPE_ORDER.find(SimBus.current_recipe_id)
	var next_id: String = RecipeDB.RECIPE_ORDER[(idx + 1) % RecipeDB.RECIPE_ORDER.size()]
	if is_instance_valid(GameManager):
		GameManager.select_recipe(next_id)
	SimBus.emit_signal("reset_requested")


func _on_joystick_moved(vec: Vector2) -> void:
	var cam := get_parent().get_node_or_null("CameraRig") as CameraRig
	if cam != null:
		cam.set_joystick_move(vec)


func _on_hovered_item_changed(title: String, detail: String, screen_pos: Vector2) -> void:
	if title.is_empty():
		_hover_pill.visible = false
		return
	_hover_title.text = title
	_hover_detail.text = detail
	_hover_detail.visible = not detail.is_empty()
	var vp_size := get_viewport().get_visible_rect().size
	var px: float = clampf(screen_pos.x + 18.0, 12.0, maxf(24.0, vp_size.x - 200.0))
	var py: float = clampf(screen_pos.y - 44.0, 74.0, maxf(90.0, vp_size.y - 110.0))
	_hover_pill.position = Vector2(px, py)
	_hover_pill.visible = true


func _rebuild_step_dots() -> void:
	for d in _step_dots:
		if is_instance_valid(d):
			d.queue_free()
	_step_dots.clear()

	var stages: Array = RecipeDB.get_recipe(SimBus.current_recipe_id).get("stages", RecipeDB.ZURBIAN_STAGES)
	for i in range(stages.size()):
		var dot := Panel.new()
		dot.custom_minimum_size = Vector2(10, 10)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ds := StyleBoxFlat.new()
		ds.set_corner_radius_all(5)
		ds.bg_color = Color("#F5CA76") if i == 0 else Color(1, 1, 1, 0.22)
		dot.add_theme_stylebox_override("panel", ds)
		_dots_box.add_child(dot)
		_step_dots.append(dot)


func _apply_settings_to_ui() -> void:
	if not is_instance_valid(GameManager):
		return
	var joy_parent := _joystick.get_parent() as Control
	if joy_parent != null:
		joy_parent.visible = bool(GameManager.settings.get("show_joystick", true))
	_refresh_localization()


func _refresh_localization() -> void:
	var dir := Control.TEXT_DIRECTION_LTR if _is_en() else Control.TEXT_DIRECTION_RTL
	if _root != null:
		_root.layout_direction = Control.LAYOUT_DIRECTION_LTR if _is_en() else Control.LAYOUT_DIRECTION_RTL
	for lbl in [_stage_title, _stage_instr, _feedback_lbl, _v_title, _v_score_lbl]:
		if lbl != null:
			lbl.text_direction = dir

	for st_id: String in _station_btns.keys():
		var st_spec: Dictionary = RecipeDB.CAMERA_STATIONS.get(st_id, {})
		(_station_btns[st_id] as Button).text = String(st_spec.get("label_en" if _is_en() else "label_ar", st_id))

	_recipes_btn.text = _tr("الوصفات", "Recipes")
	_reset_btn.text = _tr("إعادة", "Reset")
	_joy_hint_lbl.text = _tr("تحرّك", "Move")
	_on_mood_changed(SimBus.lighting_mood)

	var guide_on: bool = bool(GameManager.settings.get("show_guide", true)) if is_instance_valid(GameManager) else true
	_guide_btn.text = _tr("إرشاد ✓" if guide_on else "إرشاد ✕", "Guide ✓" if guide_on else "Guide ✕")

	_v_replay_btn.text = _tr("العب من جديد", "Replay")
	_v_next_btn.text = _tr("الوصفة التالية", "Next Recipe")
	_v_menu_btn.text = _tr("القائمة الرئيسية", "Main Menu")

	# Pause modal labels
	if _pause_modal != null:
		(_pause_modal.find_child("PauseTitle", true, false) as Label).text = _tr("الإعدادات والتوقف المؤقت", "Settings & Pause")
		(_pause_modal.find_child("Lbl_master_volume", true, false) as Label).text = _tr("الصوت العام", "Master Volume")
		(_pause_modal.find_child("Lbl_foley_volume", true, false) as Label).text = _tr("أصوات الطهي", "Cooking Foley")
		(_pause_modal.find_child("Lbl_ambience_volume", true, false) as Label).text = _tr("أجواء الموقد", "Stove Ambience")
		(_pause_modal.find_child("Lbl_camera_sensitivity", true, false) as Label).text = _tr("حساسية الكاميرا", "Camera Sensitivity")
		(_pause_modal.find_child("ToggleJoystick", true, false) as CheckButton).text = _tr("عصا الحركة", "Joystick")
		(_pause_modal.find_child("ToggleLanguage", true, false) as Button).text = _tr("English", "العربية")
		(_pause_modal.find_child("ResumeBtn", true, false) as Button).text = _tr("متابعة اللعب", "Resume")
		(_pause_modal.find_child("RestartBtn", true, false) as Button).text = _tr("إعادة الوصفة", "Restart Recipe")
		(_pause_modal.find_child("MenuBtn", true, false) as Button).text = _tr("القائمة الرئيسية", "Main Menu")

	if _recipe_modal != null and _recipe_modal.visible:
		_recipe_modal.open_book(SimBus.current_recipe_id)

	var stages: Array = RecipeDB.get_recipe(SimBus.current_recipe_id).get("stages", RecipeDB.ZURBIAN_STAGES)
	if SimBus.current_stage_index < stages.size():
		_on_stage_changed(SimBus.current_stage_index, stages[SimBus.current_stage_index])
	_sync_active_vessel_ui()


func _on_mood_changed(mood: String) -> void:
	if mood == "evening":
		_mood_btn.text = _tr("مسائي", "Evening")
	else:
		_mood_btn.text = _tr("نهاري", "Daylight")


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
	_rebuild_step_dots()
	var stages: Array = RecipeDB.get_recipe(SimBus.current_recipe_id).get("stages", RecipeDB.ZURBIAN_STAGES)
	if not stages.is_empty():
		_on_stage_changed(0, stages[0])
	_sync_active_vessel_ui()


func _on_stage_changed(idx: int, stage_data: Dictionary) -> void:
	_stage_title.text = String(stage_data.get("title_en" if _is_en() else "title_ar", ""))
	_stage_instr.text = String(stage_data.get("instruction_en" if _is_en() else "instruction_ar", ""))
	for i in range(_step_dots.size()):
		var sb := _step_dots[i].get_theme_stylebox("panel") as StyleBoxFlat
		if sb != null:
			if i < idx:
				sb.bg_color = Color("#5CE08C")
			elif i == idx:
				sb.bg_color = Color("#F5CA76")
			else:
				sb.bg_color = Color(1, 1, 1, 0.22)
	if _victory_card != null:
		_victory_card.visible = SimBus.recipe_completed


func _on_recipe_evaluated(res: Dictionary) -> void:
	var stars: int = int(res.get("stars", 1))
	_v_stars_lbl.text = "★".repeat(stars) + "☆".repeat(3 - stars)
	_v_title.text = String(res.get("grade_en" if _is_en() else "grade_ar", ""))
	var t_s: int = int(round(float(res.get("elapsed_s", 0.0))))
	_v_score_lbl.text = _tr(
		"النتيجة: %d / 100  ·  الزمن: %d ث" % [int(res.get("score", 0)), t_s],
		"Score: %d / 100  ·  Time: %ds" % [int(res.get("score", 0)), t_s]
	)
	for c in _v_breakdown_box.get_children():
		c.queue_free()
	var b_arr: Array = res.get("breakdown", [])
	for row_d in b_arr:
		var lbl := Label.new()
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 12)
		var r_txt: String = String(row_d.get("label_en" if _is_en() else "label_ar", ""))
		lbl.text = "%s: %d / %d" % [r_txt, int(row_d.get("points", 0)), int(row_d.get("max_points", 0))]
		lbl.add_theme_color_override("font_color", Color("#FF7366") if int(row_d.get("points", 0)) < 0 else Color("#EFE7DC"))
		_v_breakdown_box.add_child(lbl)
	_victory_card.visible = true


func _on_feedback(msg: String, severity: String) -> void:
	_feedback_lbl.text = msg
	match severity:
		"success": _feedback_lbl.add_theme_color_override("font_color", Color("#72F2A1"))
		"warn": _feedback_lbl.add_theme_color_override("font_color", Color("#FFCC55"))
		"error": _feedback_lbl.add_theme_color_override("font_color", Color("#FF7366"))
		_: _feedback_lbl.add_theme_color_override("font_color", Color("#FFF3D6"))
	_feedback_pill.visible = true
	_feedback_timer = 3.2


func _on_active_vessel_changed(_v_id: String) -> void:
	_sync_active_vessel_ui()


func _on_burner_changed(_slot: String, _level: int) -> void:
	_sync_active_vessel_ui()


func _on_vessel_updated(vessel_id: String, state: ThermalModel.VesselState) -> void:
	if vessel_id != SimBus.active_vessel_id:
		return
	_update_telemetry_from_state(state)


func _sync_active_vessel_ui() -> void:
	var st := SimBus.get_vessel(SimBus.active_vessel_id)
	if st != null:
		_update_telemetry_from_state(st)


func _update_telemetry_from_state(state: ThermalModel.VesselState) -> void:
	var eq_spec: Dictionary = RecipeDB.EQUIPMENT_SPECS.get(state.id, {})
	_vessel_lbl.text = String(eq_spec.get("name_en" if _is_en() else "name_ar", state.id))
	_temp_lbl.text = "%d°C" % int(round(state.temperature_c))
	_water_lbl.text = _tr("ماء: %d مل" % int(round(state.liquid_ml)), "Liq: %d ml" % int(round(state.liquid_ml)))

	var b_lvl: int = int(SimBus.burners.get(state.burner_slot, 0)) if not state.burner_slot.is_empty() else 0
	var b_spec: Dictionary = RecipeDB.HEAT_SPECS.get(b_lvl, RecipeDB.HEAT_SPECS[0])
	var b_lbl: String = String(b_spec.get("label_en" if _is_en() else "label_ar", ""))
	_flame_lbl.text = _tr("الشعلة: %s (%d/5)" % [b_lbl, b_lvl], "Heat: %s (%d/5)" % [b_lbl, b_lvl])

	_cook_bar.value = state.cooking_progress * 100.0
	var fill_sb := _cook_bar.get_theme_stylebox("fill") as StyleBoxFlat
	if fill_sb != null:
		if state.is_burning:
			fill_sb.bg_color = Color("#FF5247")
		elif state.is_overheated:
			fill_sb.bg_color = Color("#FFA940")
		else:
			fill_sb.bg_color = Color("#5CE08C")
