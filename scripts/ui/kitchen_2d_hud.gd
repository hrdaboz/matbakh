class_name Kitchen2DHUD
extends CanvasLayer
## Cozy Hand-Painted Wood & Parchment HUD for MATBAKH 2D.
## Matches the Chef's Recipe Book visual identity across the top step tracker,
## bottom vessel telemetry, warm parchment Settings modal, and Star Victory Card.

class RibbonBannerBg extends Control:
	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		var ear: float = 14.0
		# Left & right darker swallowtail fold ears
		var left_ear := PackedVector2Array([
			Vector2(0.0, 5.0),
			Vector2(ear + 4.0, 4.0),
			Vector2(ear + 4.0, h - 1.0),
			Vector2(0.0, h - 2.0),
			Vector2(6.0, h * 0.5 + 1.0),
		])
		draw_colored_polygon(left_ear, Color("#8F2E14"))
		draw_polyline(left_ear + PackedVector2Array([left_ear[0]]), Color("#4F1A08"), 1.6)

		var right_ear := PackedVector2Array([
			Vector2(w, 5.0),
			Vector2(w - ear - 4.0, 4.0),
			Vector2(w - ear - 4.0, h - 1.0),
			Vector2(w, h - 2.0),
			Vector2(w - 6.0, h * 0.5 + 1.0),
		])
		draw_colored_polygon(right_ear, Color("#8F2E14"))
		draw_polyline(right_ear + PackedVector2Array([right_ear[0]]), Color("#4F1A08"), 1.6)

		# Drop shadow under main center ribbon
		draw_rect(Rect2(ear - 2.0, 3.0, w - (ear - 2.0) * 2.0, h - 3.0), Color(0.18, 0.06, 0.01, 0.35))
		# Main terracotta-amber ribbon plate with gold bevel trim
		var body_rect := Rect2(ear - 4.0, 0.0, w - (ear - 4.0) * 2.0, h - 4.0)
		draw_rect(body_rect, Color("#BF4A22"))
		draw_rect(Rect2(body_rect.position.x, body_rect.position.y, body_rect.size.x, body_rect.size.y * 0.48), Color("#DB6D34"))
		draw_rect(body_rect, Color("#F2C772"), false, 2.0)
		draw_rect(Rect2(body_rect.position.x - 1.5, body_rect.position.y - 1.5, body_rect.size.x + 3.0, body_rect.size.y + 3.0), Color("#59220A"), false, 1.5)


class ParchmentOrnamentLayer extends Control:
	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		var r := Rect2(0, 0, w, h)
		# Soft drop shadow
		draw_rect(Rect2(3, 5, w - 3, h - 2), Color(0.12, 0.06, 0.01, 0.32))
		# Warm illuminated parchment background + darker antique edge band
		draw_rect(r, Color("#E7CE9B"))
		draw_rect(Rect2(6, 6, w - 12, h - 12), Color("#FBF2DA"))
		# Multi-layer gold & walnut borders matching carved scroll frame
		draw_rect(r, Color("#603612"), false, 2.5)
		draw_rect(Rect2(2.5, 2.5, w - 5, h - 5), Color("#D6973F"), false, 2.5)
		draw_rect(Rect2(5.5, 5.5, w - 11, h - 11), Color("#F8E5B8"), false, 1.2)
		draw_rect(Rect2(8.0, 8.0, w - 16, h - 16), Color("#D9B67E"), false, 1.0)

		# Four ornate carved golden corner medallions
		for cp: Vector2 in [
			Vector2(10.0, 10.0),
			Vector2(w - 10.0, 10.0),
			Vector2(10.0, h - 10.0),
			Vector2(w - 10.0, h - 10.0),
		]:
			var sx: float = 1.0 if cp.x < w * 0.5 else -1.0
			var sy: float = 1.0 if cp.y < h * 0.5 else -1.0
			draw_circle(cp, 6.0, Color("#D6953A"))
			draw_circle(cp, 3.2, Color("#FCE6A8"))
			draw_line(cp, cp + Vector2(sx * 22.0, 0.0), Color("#C9852E"), 2.0)
			draw_line(cp, cp + Vector2(0.0, sy * 22.0), Color("#C9852E"), 2.0)
			draw_circle(cp + Vector2(sx * 16.0, sy * 3.0), 2.3, Color("#E4AC52"))
			draw_circle(cp + Vector2(sx * 3.0, sy * 16.0), 2.3, Color("#E4AC52"))


class DotsConnectorLine extends Control:
	var orb_count: int = 5
	var active_idx: int = 0
	var active_tex: Texture2D = null
	var inactive_tex: Texture2D = null
	func _draw() -> void:
		if orb_count <= 0:
			return
		var mid_y: float = size.y * 0.5
		var spacing: float = 40.0
		var span_x: float = float(maxi(0, orb_count - 1)) * spacing
		var x0: float = size.x * 0.5 - span_x * 0.5
		if orb_count > 1:
			draw_line(Vector2(x0, mid_y), Vector2(x0 + span_x, mid_y), Color("#B89668"), 3.0)
		for i in range(orb_count):
			var cx: float = x0 + float(i) * spacing
			var cp := Vector2(cx, mid_y)
			if i == active_idx and active_tex != null:
				draw_texture_rect(active_tex, Rect2(cp - Vector2(20, 20), Vector2(40, 40)), false)
			elif i != active_idx and inactive_tex != null:
				var tint := Color("#CFE8A4") if i < active_idx else Color.WHITE
				draw_texture_rect(inactive_tex, Rect2(cp - Vector2(13, 13), Vector2(26, 26)), false, tint)
			elif i == active_idx:
				draw_circle(cp, 14.0, Color(1.0, 0.72, 0.16, 0.35))
				draw_circle(cp, 10.5, Color("#7A3F0D"))
				draw_circle(cp, 9.0, Color("#FFA824"))
			else:
				draw_circle(cp, 8.0, Color("#593A22"))
				draw_circle(cp, 6.5, Color("#8D6646"))


class ActionVectorIcon extends Control:
	var icon_type: String = "book" # "book" | "reset" | "gear"
	func _draw() -> void:
		var c := size * 0.5
		if icon_type == "book":
			# Crisp red/terracotta hardcover recipe book with cream spine & pages
			var cover := PackedVector2Array([
				c + Vector2(-10, -8),
				c + Vector2(9, -11),
				c + Vector2(11, 7),
				c + Vector2(-8, 10),
			])
			draw_colored_polygon(cover, Color("#A9361F"))
			draw_polyline(cover + PackedVector2Array([cover[0]]), Color("#4F160A"), 1.6)
			# Cream page edges
			var pages := PackedVector2Array([
				c + Vector2(-8, 8),
				c + Vector2(10, 5),
				c + Vector2(10, 9),
				c + Vector2(-8, 12),
			])
			draw_colored_polygon(pages, Color("#F9EBD0"))
			draw_polyline(pages + PackedVector2Array([pages[0]]), Color("#613514"), 1.2)
			# Golden emblem on book cover
			draw_circle(c + Vector2(1.0, -1.0), 3.6, Color("#F5C864"))
		elif icon_type == "reset":
			# Bold circular cream-white & gold refresh arrow
			draw_arc(c + Vector2(0, 1), 9.0, 0.35, TAU - 0.55, 22, Color("#60340C"), 4.4)
			draw_arc(c, 9.0, 0.35, TAU - 0.55, 22, Color("#FFF7DC"), 2.8)
			var ah := PackedVector2Array([
				c + Vector2(11, -3),
				c + Vector2(5, -9),
				c + Vector2(4, 1),
			])
			draw_colored_polygon(ah, Color("#FFF7DC"))
		elif icon_type == "gear":
			# 8-tooth 3D silver metallic gear
			for i in range(8):
				var a: float = (float(i) / 8.0) * TAU
				var tp := c + Vector2(cos(a), sin(a)) * 10.5
				draw_circle(tp + Vector2(0.5, 1.0), 3.2, Color("#213B56"))
				draw_circle(tp, 3.0, Color("#EEF3F8"))
			draw_circle(c + Vector2(0.5, 1.0), 8.2, Color("#243E5A"))
			draw_circle(c, 7.8, Color("#DCE5EE"))
			draw_circle(c, 3.6, Color("#2368A6"))


const RecipeBookScript := preload("res://scripts/ui/recipe_book_modal.gd")
const PantryDrawerScript := preload("res://scripts/ui/pantry_drawer_2d.gd")

var _root: Control
var _scroll_holder: Control = null
var _btn_row: HBoxContainer = null
var _arabic_font: Font = null
var _pantry_drawer: Control = null
var _tex_cache: Dictionary = {}

var _stage_title: Label
var _stage_instr: Label
var _dots_canvas: Control = null
var _dots_box: HBoxContainer
var _step_dots: Array[Panel] = []
var _timer_lbl: Label

var _recipes_btn: Button
var _reset_btn: Button
var _pause_btn: Button

var _feedback_pill: PanelContainer
var _feedback_lbl: Label
var _feedback_timer: float = 0.0

var _hover_pill: PanelContainer
var _hover_title: Label

var _vessel_lbl: Label
var _temp_lbl: Label
var _water_lbl: Label
var _flame_lbl: Label
var _metrics_lbl: Label
var _cook_bar: TextureProgressBar

var _pause_modal: Control
var _recipe_modal: Control
var _victory_card: Control
var _v_title: Label
var _v_grade_lbl: Label
var _v_banner_title: Label
var _v_title_gfx: TextureRect
var _v_ribbon_lbl: Label
var _v_stars_three: TextureRect
var _v_star_rects: Array[TextureRect] = []
var _v_dish_img: TextureRect
var _v_dish_ring: PanelContainer
var _v_xp_lbl: Label
var _v_gem_lbl: Label
var _v_coin_lbl: Label
var _v_score_lbl: Label
var _v_quest_lbl: Label
var _v_rewards_hdr: Label
var _v_replay_btn: Button
var _v_next_btn: Button
var _v_menu_btn: Button


func _ready() -> void:
	_load_arabic_font()
	_build_ui()
	SimBus.stage_changed.connect(_on_stage_changed)
	SimBus.feedback_emitted.connect(_on_feedback)
	SimBus.vessel_updated.connect(_on_vessel_updated)
	SimBus.active_vessel_changed.connect(func(_v: String): _sync_vessel_ui())
	SimBus.burner_changed.connect(func(_s: String, _l: int): _sync_vessel_ui())
	SimBus.reset_requested.connect(_on_reset_ui)
	SimBus.hovered_item_changed.connect(_on_hovered_item_changed)
	SimBus.recipe_evaluated.connect(_on_recipe_evaluated)
	if is_instance_valid(GameManager):
		GameManager.language_changed.connect(func(_l: String): _refresh_localization())

	_refresh_localization()
	_rebuild_step_dots()
	_sync_vessel_ui()
	if get_viewport() != null and not get_viewport().size_changed.is_connected(_apply_responsive_layout):
		get_viewport().size_changed.connect(_apply_responsive_layout)
	_apply_responsive_layout()


func _apply_responsive_layout() -> void:
	if _root == null or get_viewport() == null:
		return
	var ins: Dictionary = {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}
	if is_instance_valid(GameManager) and GameManager.has_method("get_safe_area_insets"):
		ins = GameManager.get_safe_area_insets(get_viewport())
	_root.offset_left = float(ins.get("left", 0.0))
	_root.offset_top = float(ins.get("top", 0.0))
	_root.offset_right = -float(ins.get("right", 0.0))
	_root.offset_bottom = -float(ins.get("bottom", 0.0))

	var vp_sz: Vector2 = get_viewport().get_visible_rect().size
	var avail_w: float = maxf(480.0, vp_sz.x - float(ins.get("left", 0.0)) - float(ins.get("right", 0.0)))
	var top_scale: float = clampf(avail_w / 920.0, 0.68, 1.0)
	if _scroll_holder != null:
		_scroll_holder.pivot_offset = Vector2.ZERO
		_scroll_holder.scale = Vector2(top_scale, top_scale)
	if _btn_row != null:
		_btn_row.pivot_offset = Vector2(396.0, 0.0)
		_btn_row.scale = Vector2(top_scale, top_scale)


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


func _load_tex(res_path: String) -> Texture2D:
	if _tex_cache.has(res_path):
		return _tex_cache[res_path]
	var tex: Texture2D = null
	if ResourceLoader.exists(res_path):
		tex = ResourceLoader.load(res_path) as Texture2D
	if tex == null:
		var abs_path := ProjectSettings.globalize_path(res_path)
		if FileAccess.file_exists(abs_path):
			var img := Image.load_from_file(abs_path)
			if img != null and not img.is_empty():
				tex = ImageTexture.create_from_image(img)
	_tex_cache[res_path] = tex
	return tex


func _tex_sb(res_path: String, ml: float, mt: float, mr: float, mb: float, pl: int, pr: int, pv: int, tint: Color = Color.WHITE) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = _load_tex(res_path)
	s.texture_margin_left = ml
	s.texture_margin_top = mt
	s.texture_margin_right = mr
	s.texture_margin_bottom = mb
	s.content_margin_left = pl
	s.content_margin_right = pr
	s.content_margin_top = pv
	s.content_margin_bottom = pv
	s.modulate_color = tint
	return s


func _is_en() -> bool:
	return is_instance_valid(GameManager) and GameManager.language == "en"


func _tr(ar: String, en: String) -> String:
	return en if _is_en() else ar


func _sb(bg: Color, radius: int, border: Color = Color(0, 0, 0, 0), bw: int = 0, pad_h: int = 12, pad_v: int = 7, bottom_bevel: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	if bw > 0:
		s.border_color = border
		s.set_border_width_all(bw)
	if bottom_bevel > 0:
		s.border_width_bottom = bottom_bevel
	s.content_margin_left = pad_h
	s.content_margin_right = pad_h
	s.content_margin_top = pad_v
	s.content_margin_bottom = pad_v
	return s


func _make_lbl(txt: String, sz: int, col: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = txt
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	if _font_valid():
		l.add_theme_font_override("font", _arabic_font)
	return l


func _font_valid() -> bool:
	return _arabic_font != null


func _style_wood_btn(btn: Button, bg: Color = Color("#7A4E2D"), bd: Color = Color("#4E2E17"), txt_col: Color = Color("#FFF6E6")) -> void:
	var n := _sb(bg, 12, bd, 2, 14, 7, 4)
	var h := _sb(bg.lightened(0.12), 12, Color("#E8C484"), 2, 14, 7, 4)
	var p := _sb(bg.darkened(0.12), 12, bd, 2, 14, 7, 2)
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", p)
	btn.add_theme_stylebox_override("focus", h)
	btn.add_theme_color_override("font_color", txt_col)
	btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
	btn.add_theme_font_size_override("font_size", 14)
	if _font_valid():
		btn.add_theme_font_override("font", _arabic_font)


func _style_glossy_amber_btn(btn: Button, pad_l: int = 38, pad_r: int = 16, tex_path: String = "res://assets/ui/kitchen_hud/recipes_btn_bg.png") -> void:
	var n := _tex_sb(tex_path, 0, 0, 0, 0, pad_l, pad_r, 8, Color.WHITE)
	var h := _tex_sb(tex_path, 0, 0, 0, 0, pad_l, pad_r, 8, Color(1.08, 1.04, 0.96, 1.0))
	var p := _tex_sb(tex_path, 0, 0, 0, 0, pad_l, pad_r, 8, Color(0.88, 0.84, 0.78, 1.0))
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", p)
	btn.add_theme_stylebox_override("focus", n)
	btn.add_theme_color_override("font_color", Color("#FFF8E4"))
	btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_outline_color", Color("#6B3305"))
	btn.add_theme_constant_override("outline_size", 4)
	btn.add_theme_font_size_override("font_size", 16)
	if _font_valid():
		btn.add_theme_font_override("font", _arabic_font)


func _style_glossy_blue_btn(btn: Button) -> void:
	var n := _tex_sb("res://assets/ui/kitchen_hud/settings_btn.png", 0, 0, 0, 0, 4, 4, 4, Color.WHITE)
	var h := _tex_sb("res://assets/ui/kitchen_hud/settings_btn.png", 0, 0, 0, 0, 4, 4, 4, Color(1.08, 1.08, 1.08, 1.0))
	var p := _tex_sb("res://assets/ui/kitchen_hud/settings_btn.png", 0, 0, 0, 0, 4, 4, 4, Color(0.88, 0.88, 0.88, 1.0))
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", p)
	btn.add_theme_stylebox_override("focus", n)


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
			_timer_lbl.visible = true
			_timer_lbl.text = "%02d:%02d" % [int(rem) / 60, int(rem) % 60]
			_timer_lbl.add_theme_color_override("font_color", Color("#C43628") if rem < 25.0 else Color("#FFF3D6"))
		else:
			_timer_lbl.visible = false


func _build_ui() -> void:
	_root = Control.new()
	_root.name = "HUDRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	# === TOP HUD BAR (Extracted Hand-Painted Instruction Card + Glossy Action Buttons) ===
	var top_bar := Control.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.layout_direction = Control.LAYOUT_DIRECTION_LTR
	top_bar.offset_top = 0.0
	top_bar.offset_bottom = 295.0
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(top_bar)

	# 1. Ornate Top-Left Parchment Instruction & Telemetry Card (1.16x of 393x236 = 456x274)
	var scroll_holder := Control.new()
	_scroll_holder = scroll_holder
	scroll_holder.set_anchors_preset(Control.PRESET_TOP_LEFT)
	scroll_holder.layout_direction = Control.LAYOUT_DIRECTION_LTR
	scroll_holder.offset_left = 14.0
	scroll_holder.offset_top = 12.0
	scroll_holder.offset_right = 470.0
	scroll_holder.offset_bottom = 286.0
	scroll_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(scroll_holder)

	var card_bg := TextureRect.new()
	card_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	card_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	card_bg.stretch_mode = TextureRect.STRETCH_SCALE
	card_bg.texture = _load_tex("res://assets/ui/kitchen_hud/instruction_card_bg.png")
	card_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll_holder.add_child(card_bg)

	# Ribbon Title & Challenge Timer aligned cleanly inside upper terracotta banner
	var ribbon_row := HBoxContainer.new()
	ribbon_row.set_anchors_preset(Control.PRESET_TOP_LEFT)
	ribbon_row.offset_left = 68.0
	ribbon_row.offset_top = 8.0
	ribbon_row.offset_right = 388.0
	ribbon_row.offset_bottom = 42.0
	ribbon_row.alignment = BoxContainer.ALIGNMENT_CENTER
	ribbon_row.add_theme_constant_override("separation", 8)
	ribbon_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll_holder.add_child(ribbon_row)

	_stage_title = _make_lbl("", 15, Color("#FFF8E8"), HORIZONTAL_ALIGNMENT_CENTER)
	_stage_title.add_theme_color_override("font_outline_color", Color("#5B1D09"))
	_stage_title.add_theme_constant_override("outline_size", 4)
	ribbon_row.add_child(_stage_title)

	_timer_lbl = _make_lbl("", 13, Color("#FFE28A"))
	_timer_lbl.visible = false
	ribbon_row.add_child(_timer_lbl)

	# Inner parchment content column (3D Step Orbs, Instruction Text, Telemetry, TextureProgressBar)
	var step_vb := VBoxContainer.new()
	step_vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	step_vb.offset_left = 34
	step_vb.offset_right = -34
	step_vb.offset_top = 62
	step_vb.offset_bottom = -20
	step_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	step_vb.add_theme_constant_override("separation", 8)
	step_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll_holder.add_child(step_vb)

	_dots_box = HBoxContainer.new()
	_dots_box.visible = false
	step_vb.add_child(_dots_box)

	var dots_ctrl := DotsConnectorLine.new()
	dots_ctrl.active_tex = _load_tex("res://assets/ui/kitchen_hud/step_orb_active.png")
	dots_ctrl.inactive_tex = _load_tex("res://assets/ui/kitchen_hud/step_orb_inactive.png")
	dots_ctrl.custom_minimum_size = Vector2(360, 40)
	dots_ctrl.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	dots_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dots_canvas = dots_ctrl
	step_vb.add_child(dots_ctrl)

	_stage_instr = _make_lbl("", 15, Color("#3E220D"), HORIZONTAL_ALIGNMENT_CENTER)
	_stage_instr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stage_instr.custom_minimum_size = Vector2(376, 54)
	_stage_instr.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	step_vb.add_child(_stage_instr)

	var tele_row := HBoxContainer.new()
	tele_row.alignment = BoxContainer.ALIGNMENT_CENTER
	tele_row.add_theme_constant_override("separation", 7)
	tele_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	step_vb.add_child(tele_row)

	_vessel_lbl = _make_lbl("القدر المعدني الكبير", 12, Color("#543118"))
	tele_row.add_child(_vessel_lbl)

	tele_row.add_child(_make_lbl("|", 12, Color("#B48D5B")))

	_temp_lbl = _make_lbl("24°C", 12, Color("#A83B22"))
	tele_row.add_child(_temp_lbl)

	tele_row.add_child(_make_lbl("|", 12, Color("#B48D5B")))

	_water_lbl = _make_lbl("ماء: 0 مل", 12, Color("#246C90"))
	tele_row.add_child(_water_lbl)

	tele_row.add_child(_make_lbl("|", 12, Color("#B48D5B")))

	_flame_lbl = _make_lbl("الشعلة: مطفأة (0/5)", 12, Color("#7A4519"))
	tele_row.add_child(_flame_lbl)

	_metrics_lbl = _make_lbl("", 11, Color("#6C4220"), HORIZONTAL_ALIGNMENT_CENTER)
	step_vb.add_child(_metrics_lbl)

	_cook_bar = TextureProgressBar.new()
	_cook_bar.custom_minimum_size = Vector2(364, 20)
	_cook_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_cook_bar.min_value = 0.0
	_cook_bar.max_value = 100.0
	_cook_bar.nine_patch_stretch = true
	_cook_bar.stretch_margin_left = 8
	_cook_bar.stretch_margin_right = 8
	_cook_bar.stretch_margin_top = 4
	_cook_bar.stretch_margin_bottom = 4
	_cook_bar.texture_under = _load_tex("res://assets/ui/kitchen_hud/progress_bar_bg.png")
	_cook_bar.texture_progress = _load_tex("res://assets/ui/kitchen_hud/progress_bar_fill.png")
	step_vb.add_child(_cook_bar)

	# 2. Top-Right Extracted Game Buttons ([كتاب الوصفات] [إعادة] [⚙])
	var btn_row := HBoxContainer.new()
	_btn_row = btn_row
	btn_row.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	btn_row.layout_direction = Control.LAYOUT_DIRECTION_LTR
	btn_row.offset_left = -410.0
	btn_row.offset_top = 14.0
	btn_row.offset_right = -14.0
	btn_row.offset_bottom = 80.0
	btn_row.alignment = BoxContainer.ALIGNMENT_END
	btn_row.add_theme_constant_override("separation", 8)
	btn_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(btn_row)

	_recipes_btn = Button.new()
	_recipes_btn.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_recipes_btn.custom_minimum_size = Vector2(194, 64)
	_style_glossy_amber_btn(_recipes_btn, 52, 16, "res://assets/ui/kitchen_hud/recipes_btn_bg.png")
	_recipes_btn.pressed.connect(func():
		SoundSynth.play_ui_click()
		_open_recipe_modal()
	)
	btn_row.add_child(_recipes_btn)
	var book_ico := TextureRect.new()
	book_ico.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	book_ico.offset_left = 16.0
	book_ico.offset_top = -17.0
	book_ico.offset_right = 50.0
	book_ico.offset_bottom = 17.0
	book_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	book_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	book_ico.texture = _load_tex("res://assets/ui/kitchen_hud/icon_recipe_book.png")
	book_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_recipes_btn.add_child(book_ico)

	_reset_btn = Button.new()
	_reset_btn.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_reset_btn.custom_minimum_size = Vector2(116, 64)
	_style_glossy_amber_btn(_reset_btn, 44, 14, "res://assets/ui/kitchen_hud/reset_btn_bg.png")
	_reset_btn.pressed.connect(func():
		SoundSynth.play_ui_click()
		SimBus.emit_signal("reset_requested")
	)
	btn_row.add_child(_reset_btn)
	var reset_ico := TextureRect.new()
	reset_ico.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	reset_ico.offset_left = 14.0
	reset_ico.offset_top = -15.0
	reset_ico.offset_right = 44.0
	reset_ico.offset_bottom = 15.0
	reset_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	reset_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	reset_ico.texture = _load_tex("res://assets/ui/kitchen_hud/icon_reset_hud.png")
	reset_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reset_btn.add_child(reset_ico)

	_pause_btn = Button.new()
	_pause_btn.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_pause_btn.text = ""
	_pause_btn.custom_minimum_size = Vector2(64, 64)
	_style_glossy_blue_btn(_pause_btn)
	_pause_btn.pressed.connect(func():
		SoundSynth.play_ui_click()
		_toggle_pause_modal(not _pause_modal.visible)
	)
	btn_row.add_child(_pause_btn)

	# === FLOATING FEEDBACK TOAST (Centered top) ===
	_feedback_pill = PanelContainer.new()
	_feedback_pill.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_feedback_pill.offset_left = -190
	_feedback_pill.offset_right = 230
	_feedback_pill.offset_top = 18
	_feedback_pill.offset_bottom = 54
	_feedback_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_feedback_pill.add_theme_stylebox_override("panel", _sb(Color("#5A341A"), 16, Color("#F0C36B"), 2, 16, 6))
	_feedback_pill.visible = false
	_root.add_child(_feedback_pill)

	_feedback_lbl = _make_lbl("", 13, Color("#FFF7E6"), HORIZONTAL_ALIGNMENT_CENTER)
	_feedback_pill.add_child(_feedback_lbl)

	# === HOVER TOOLTIP ===
	_hover_pill = PanelContainer.new()
	_hover_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hover_pill.add_theme_stylebox_override("panel", _sb(Color("#F6ECD8"), 10, Color("#8B5B32"), 2, 10, 4))
	_hover_pill.visible = false
	_root.add_child(_hover_pill)
	_hover_title = _make_lbl("", 12, Color("#4D2E18"), HORIZONTAL_ALIGNMENT_CENTER)
	_hover_pill.add_child(_hover_title)

	# === LOWER WOODEN PANTRY CABINET DRAWER ("دولاب المكونات") ===
	_pantry_drawer = PantryDrawerScript.new()
	_pantry_drawer.setup(_arabic_font)
	_pantry_drawer.ingredient_spawn_requested.connect(func(ing_id: String, gpos: Vector2):
		var ctrl := get_parent()
		if ctrl != null and ctrl.has_method("spawn_and_grab_ingredient_from_screen"):
			ctrl.call("spawn_and_grab_ingredient_from_screen", ing_id, gpos)
		elif ctrl != null and ctrl.has_method("spawn_and_grab_ingredient"):
			ctrl.call("spawn_and_grab_ingredient", ing_id, gpos)
	)
	_root.add_child(_pantry_drawer)

	_build_pause_modal()
	_build_recipe_modal()
	_build_victory_card()


func _build_pause_modal() -> void:
	_pause_modal = Control.new()
	_pause_modal.name = "PauseModal"
	_pause_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_modal.visible = false
	_root.add_child(_pause_modal)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.08, 0.05, 0.03, 0.62)
	_pause_modal.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_modal.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(440, 390)
	card.add_theme_stylebox_override("panel", _sb(Color("#F6ECD8"), 20, Color("#7A4E2D"), 4, 24, 20, 6))
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var rib := PanelContainer.new()
	rib.add_theme_stylebox_override("panel", _sb(Color("#C24E3A"), 10, Color("#8E3122"), 2, 12, 8, 4))
	vb.add_child(rib)
	var title := _make_lbl("الإعدادات والتوقف المؤقت", 17, Color("#FFF7E8"), HORIZONTAL_ALIGNMENT_CENTER)
	title.name = "PauseTitle"
	rib.add_child(title)

	for item_cfg in [
		{"key": "master_volume", "ar": "الصوت العام", "en": "Master Volume"},
		{"key": "foley_volume", "ar": "أصوات الطهي", "en": "Cooking Foley"},
		{"key": "ambience_volume", "ar": "أجواء الموقد", "en": "Stove Ambience"},
	]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		vb.add_child(row)
		var lbl := _make_lbl(String(item_cfg["ar"]), 13, Color("#4D2E18"))
		lbl.name = "Lbl_%s" % String(item_cfg["key"])
		lbl.custom_minimum_size = Vector2(140, 0)
		row.add_child(lbl)

		var sl := HSlider.new()
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sl.min_value = 0.0
		sl.max_value = 1.0
		sl.step = 0.05
		var s_key: String = String(item_cfg["key"])
		if is_instance_valid(GameManager):
			sl.value = float(GameManager.settings.get(s_key, 0.85))
		sl.value_changed.connect(func(v: float):
			if is_instance_valid(GameManager):
				GameManager.update_setting(s_key, v)
		)
		row.add_child(sl)

	var lang_btn := Button.new()
	lang_btn.name = "ToggleLanguage"
	_style_wood_btn(lang_btn, Color("#D19A3C"), Color("#8F631B"), Color("#3B210B"))
	lang_btn.pressed.connect(func():
		SoundSynth.play_ui_click()
		if is_instance_valid(GameManager):
			GameManager.set_language("en" if GameManager.language == "ar" else "ar")
	)
	vb.add_child(lang_btn)

	var resume_btn := Button.new()
	resume_btn.name = "ResumeBtn"
	resume_btn.custom_minimum_size = Vector2(0, 44)
	_style_wood_btn(resume_btn, Color("#3C84AB"), Color("#245775"), Color("#FFFFFF"))
	resume_btn.pressed.connect(func():
		SoundSynth.play_ui_click()
		_toggle_pause_modal(false)
	)
	vb.add_child(resume_btn)

	var restart_btn := Button.new()
	restart_btn.name = "RestartBtn"
	restart_btn.custom_minimum_size = Vector2(0, 40)
	_style_wood_btn(restart_btn, Color("#7A4E2D"), Color("#4E2E17"), Color("#FFF6E6"))
	restart_btn.pressed.connect(func():
		SoundSynth.play_ui_click()
		_toggle_pause_modal(false)
		SimBus.emit_signal("reset_requested")
	)
	vb.add_child(restart_btn)

	var menu_btn := Button.new()
	menu_btn.name = "MenuBtn"
	menu_btn.custom_minimum_size = Vector2(0, 40)
	_style_wood_btn(menu_btn, Color("#8E4234"), Color("#5B251B"), Color("#FFF6E6"))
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


func _build_victory_card() -> void:
	_victory_card = Control.new()
	_victory_card.name = "VictoryCard"
	_victory_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	_victory_card.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_victory_card.visible = false
	_root.add_child(_victory_card)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.08, 0.05, 0.02, 0.62)
	_victory_card.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_victory_card.add_child(center)

	# Fixed 1.15x calibrated stage matching Documentation/layout_spec.json proportions
	var stage := Control.new()
	stage.custom_minimum_size = Vector2(620, 642)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(stage)

	# 1. Extracted Main Ornamental Panel (Background/main_panel.png)
	var main_panel_tex := TextureRect.new()
	main_panel_tex.set_anchors_preset(Control.PRESET_TOP_LEFT)
	main_panel_tex.offset_left = 13
	main_panel_tex.offset_top = 118
	main_panel_tex.offset_right = 607
	main_panel_tex.offset_bottom = 614
	main_panel_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	main_panel_tex.stretch_mode = TextureRect.STRETCH_SCALE
	main_panel_tex.texture = _load_tex("res://assets/ui/level_complete/main_panel.png")
	stage.add_child(main_panel_tex)

	# 2. Food Showcase Layer (Mand/Zurbian/Kabsa complete platter, or Saltah/Tea crisp dish ring)
	_v_dish_img = TextureRect.new()
	_v_dish_img.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_v_dish_img.offset_left = 80
	_v_dish_img.offset_top = 186
	_v_dish_img.offset_right = 539
	_v_dish_img.offset_bottom = 376
	_v_dish_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_v_dish_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_v_dish_img.texture = _load_tex("res://assets/ui/level_complete/mandi_platter_complete.png")
	stage.add_child(_v_dish_img)

	_v_dish_ring = PanelContainer.new()
	_v_dish_ring.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_v_dish_ring.offset_left = 236
	_v_dish_ring.offset_top = 196
	_v_dish_ring.offset_right = 384
	_v_dish_ring.offset_bottom = 344
	_v_dish_ring.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	_v_dish_ring.add_theme_stylebox_override("panel", _sb(Color("#FFF5DD"), 74, Color("#C88E38"), 3, 1, 1))
	_v_dish_ring.visible = false
	stage.add_child(_v_dish_ring)
	var alt_img := TextureRect.new()
	alt_img.name = "AltDishTex"
	alt_img.set_anchors_preset(Control.PRESET_FULL_RECT)
	alt_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	alt_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_v_dish_ring.add_child(alt_img)

	# 3. Red Ribbon & Native Congratulatory Label (Decorative/red_ribbon.png)
	var rib_img := TextureRect.new()
	rib_img.set_anchors_preset(Control.PRESET_TOP_LEFT)
	rib_img.offset_left = 126
	rib_img.offset_top = 136
	rib_img.offset_right = 494
	rib_img.offset_bottom = 218
	rib_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rib_img.stretch_mode = TextureRect.STRETCH_SCALE
	rib_img.texture = _load_tex("res://assets/ui/level_complete/red_ribbon.png")
	stage.add_child(rib_img)

	_v_ribbon_lbl = _make_lbl("تهانينا! تم طهي الطبق بنجاح", 15, Color("#FFF6D6"), HORIZONTAL_ALIGNMENT_CENTER)
	_v_ribbon_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_v_ribbon_lbl.offset_left = 54
	_v_ribbon_lbl.offset_right = -54
	_v_ribbon_lbl.offset_top = 12
	_v_ribbon_lbl.offset_bottom = -34
	_v_ribbon_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_v_ribbon_lbl.add_theme_color_override("font_outline_color", Color("#5C120E"))
	_v_ribbon_lbl.add_theme_constant_override("outline_size", 3)
	rib_img.add_child(_v_ribbon_lbl)

	# 4. Ornate Brown Dish-Name Plaque & Native Dynamic Dish Name (Panels/dish_name_plaque.png)
	var plaque := TextureRect.new()
	plaque.set_anchors_preset(Control.PRESET_TOP_LEFT)
	plaque.offset_left = 144
	plaque.offset_top = 356
	plaque.offset_right = 476
	plaque.offset_bottom = 435
	plaque.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plaque.stretch_mode = TextureRect.STRETCH_SCALE
	plaque.texture = _load_tex("res://assets/ui/level_complete/dish_name_plaque.png")
	stage.add_child(plaque)

	var pl_vb := VBoxContainer.new()
	pl_vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	pl_vb.offset_left = 34
	pl_vb.offset_right = -34
	pl_vb.offset_top = 6
	pl_vb.offset_bottom = -6
	pl_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	pl_vb.add_theme_constant_override("separation", 1)
	plaque.add_child(pl_vb)

	_v_title = _make_lbl("", 18, Color("#FFF8E4"), HORIZONTAL_ALIGNMENT_CENTER)
	_v_title.add_theme_color_override("font_outline_color", Color("#3A1C08"))
	_v_title.add_theme_constant_override("outline_size", 3)
	pl_vb.add_child(_v_title)

	_v_grade_lbl = _make_lbl("", 11, Color("#FFD466"), HORIZONTAL_ALIGNMENT_CENTER)
	pl_vb.add_child(_v_grade_lbl)

	# 5. Rewards Frame, Icons & Dynamic Rewards/Score/Mission (Panels/rewards_frame.png)
	var rew_frame := TextureRect.new()
	rew_frame.set_anchors_preset(Control.PRESET_TOP_LEFT)
	rew_frame.offset_left = 111
	rew_frame.offset_top = 445
	rew_frame.offset_right = 507
	rew_frame.offset_bottom = 576
	rew_frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rew_frame.stretch_mode = TextureRect.STRETCH_SCALE
	rew_frame.texture = _load_tex("res://assets/ui/level_complete/rewards_frame.png")
	stage.add_child(rew_frame)

	var rew_hdr_bg := PanelContainer.new()
	rew_hdr_bg.set_anchors_preset(Control.PRESET_TOP_LEFT)
	rew_hdr_bg.offset_left = 128
	rew_hdr_bg.offset_top = 4
	rew_hdr_bg.offset_right = 218
	rew_hdr_bg.offset_bottom = 30
	rew_hdr_bg.add_theme_stylebox_override("panel", _sb(Color("#F6E9CB"), 6, Color.TRANSPARENT, 0, 6, 0))
	rew_frame.add_child(rew_hdr_bg)

	_v_rewards_hdr = _make_lbl("المكافآت", 15, Color("#4E2F16"), HORIZONTAL_ALIGNMENT_CENTER)
	rew_hdr_bg.add_child(_v_rewards_hdr)

	# Left Pill: Coin Amount + icon_coin.png
	_v_coin_lbl = _make_lbl("500+", 15, Color("#4E2F16"), HORIZONTAL_ALIGNMENT_CENTER)
	_v_coin_lbl.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_v_coin_lbl.offset_left = 38
	_v_coin_lbl.offset_top = 40
	_v_coin_lbl.offset_right = 96
	_v_coin_lbl.offset_bottom = 68
	rew_frame.add_child(_v_coin_lbl)
	var ci := TextureRect.new()
	ci.set_anchors_preset(Control.PRESET_TOP_LEFT)
	ci.offset_left = 96
	ci.offset_top = 42
	ci.offset_right = 125
	ci.offset_bottom = 66
	ci.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ci.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ci.texture = _load_tex("res://assets/ui/level_complete/icon_coin.png")
	rew_frame.add_child(ci)

	# Center Pill: Gem Amount + icon_gem.png
	_v_gem_lbl = _make_lbl("15+", 15, Color("#4E2F16"), HORIZONTAL_ALIGNMENT_CENTER)
	_v_gem_lbl.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_v_gem_lbl.offset_left = 152
	_v_gem_lbl.offset_top = 40
	_v_gem_lbl.offset_right = 202
	_v_gem_lbl.offset_bottom = 68
	rew_frame.add_child(_v_gem_lbl)
	var gi := TextureRect.new()
	gi.set_anchors_preset(Control.PRESET_TOP_LEFT)
	gi.offset_left = 203
	gi.offset_top = 42
	gi.offset_right = 234
	gi.offset_bottom = 66
	gi.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gi.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	gi.texture = _load_tex("res://assets/ui/level_complete/icon_gem.png")
	rew_frame.add_child(gi)

	# Right Pill: XP Amount + icon_xp.png
	_v_xp_lbl = _make_lbl("200+", 15, Color("#4E2F16"), HORIZONTAL_ALIGNMENT_CENTER)
	_v_xp_lbl.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_v_xp_lbl.offset_left = 255
	_v_xp_lbl.offset_top = 40
	_v_xp_lbl.offset_right = 315
	_v_xp_lbl.offset_bottom = 68
	rew_frame.add_child(_v_xp_lbl)
	var xi := TextureRect.new()
	xi.set_anchors_preset(Control.PRESET_TOP_LEFT)
	xi.offset_left = 317
	xi.offset_top = 43
	xi.offset_right = 351
	xi.offset_bottom = 65
	xi.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	xi.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	xi.texture = _load_tex("res://assets/ui/level_complete/icon_xp.png")
	rew_frame.add_child(xi)

	_v_score_lbl = _make_lbl("", 13, Color("#4E2F16"), HORIZONTAL_ALIGNMENT_CENTER)
	_v_score_lbl.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_v_score_lbl.offset_left = 22
	_v_score_lbl.offset_top = 72
	_v_score_lbl.offset_right = 374
	_v_score_lbl.offset_bottom = 94
	rew_frame.add_child(_v_score_lbl)

	_v_quest_lbl = _make_lbl("", 11, Color("#386F35"), HORIZONTAL_ALIGNMENT_CENTER)
	_v_quest_lbl.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_v_quest_lbl.offset_left = 18
	_v_quest_lbl.offset_top = 94
	_v_quest_lbl.offset_right = 378
	_v_quest_lbl.offset_bottom = 118
	rew_frame.add_child(_v_quest_lbl)

	# 6. Top 3-Star Graphic (stars_three.png for 3 stars, dynamic fallback for 1-2 stars) & Fixed Calligraphy ("مستوى مكتمل!")
	_v_stars_three = TextureRect.new()
	_v_stars_three.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_v_stars_three.offset_left = 206
	_v_stars_three.offset_top = 1
	_v_stars_three.offset_right = 414
	_v_stars_three.offset_bottom = 82
	_v_stars_three.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_v_stars_three.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_v_stars_three.texture = _load_tex("res://assets/ui/level_complete/stars_three.png")
	stage.add_child(_v_stars_three)

	_v_star_rects.clear()
	var star_cfgs := [
		{"x": 206, "y": 18, "sz": 62, "rot": -14.0},
		{"x": 272, "y": 2, "sz": 76, "rot": 0.0},
		{"x": 352, "y": 18, "sz": 62, "rot": 14.0},
	]
	for sc in star_cfgs:
		var st_r := TextureRect.new()
		st_r.set_anchors_preset(Control.PRESET_TOP_LEFT)
		st_r.offset_left = sc["x"]
		st_r.offset_top = sc["y"]
		st_r.offset_right = sc["x"] + sc["sz"]
		st_r.offset_bottom = sc["y"] + sc["sz"]
		st_r.pivot_offset = Vector2(sc["sz"] * 0.5, sc["sz"] * 0.5)
		st_r.rotation_degrees = sc["rot"]
		st_r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		st_r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		st_r.visible = false
		stage.add_child(st_r)
		_v_star_rects.append(st_r)

	_v_title_gfx = TextureRect.new()
	_v_title_gfx.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_v_title_gfx.offset_left = 107
	_v_title_gfx.offset_top = 79
	_v_title_gfx.offset_right = 512
	_v_title_gfx.offset_bottom = 157
	_v_title_gfx.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_v_title_gfx.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_v_title_gfx.texture = _load_tex("res://assets/ui/level_complete/title_stage_complete.png")
	stage.add_child(_v_title_gfx)

	_v_banner_title = _make_lbl("Stage Complete!", 34, Color("#FFF2AD"), HORIZONTAL_ALIGNMENT_CENTER)
	_v_banner_title.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_v_banner_title.offset_left = 107
	_v_banner_title.offset_top = 82
	_v_banner_title.offset_right = 512
	_v_banner_title.offset_bottom = 136
	_v_banner_title.add_theme_color_override("font_outline_color", Color("#6B3305"))
	_v_banner_title.add_theme_constant_override("outline_size", 7)
	_v_banner_title.visible = false
	stage.add_child(_v_banner_title)

	# 7. Center Restart Button (Buttons/restart_button_bg.png + Icons/icon_restart_arrow.png)
	_v_replay_btn = Button.new()
	_v_replay_btn.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_v_replay_btn.offset_left = 234
	_v_replay_btn.offset_top = 577
	_v_replay_btn.offset_right = 386
	_v_replay_btn.offset_bottom = 635
	_v_replay_btn.layout_direction = Control.LAYOUT_DIRECTION_LTR
	var rep_n := _tex_sb("res://assets/ui/level_complete/restart_button_bg.png", 0, 0, 0, 0, 38, 12, 8, Color.WHITE)
	var rep_h := _tex_sb("res://assets/ui/level_complete/restart_button_bg.png", 0, 0, 0, 0, 38, 12, 8, Color(1.08, 1.05, 0.96, 1.0))
	_v_replay_btn.add_theme_stylebox_override("normal", rep_n)
	_v_replay_btn.add_theme_stylebox_override("hover", rep_h)
	_v_replay_btn.add_theme_stylebox_override("pressed", rep_n)
	_v_replay_btn.add_theme_color_override("font_color", Color("#FFF9EC"))
	_v_replay_btn.add_theme_color_override("font_outline_color", Color("#753606"))
	_v_replay_btn.add_theme_constant_override("outline_size", 4)
	_v_replay_btn.add_theme_font_size_override("font_size", 18)
	if _font_valid():
		_v_replay_btn.add_theme_font_override("font", _arabic_font)
	_v_replay_btn.pressed.connect(func():
		SoundSynth.play_ui_click()
		SimBus.emit_signal("reset_requested")
	)
	stage.add_child(_v_replay_btn)
	var vrep_ico := TextureRect.new()
	vrep_ico.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	vrep_ico.offset_left = 22
	vrep_ico.offset_top = -13
	vrep_ico.offset_right = 48
	vrep_ico.offset_bottom = 13
	vrep_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vrep_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	vrep_ico.texture = _load_tex("res://assets/ui/level_complete/icon_restart_arrow.png")
	vrep_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_v_replay_btn.add_child(vrep_ico)

	# 7. Bottom-Left Main Menu Button ("القائمة 🏠") & Bottom-Right Next Dish Button ("الطبق التالي ▶")
	_v_menu_btn = Button.new()
	_v_menu_btn.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_v_menu_btn.offset_left = 18
	_v_menu_btn.offset_top = -70
	_v_menu_btn.offset_right = 176
	_v_menu_btn.offset_bottom = -16
	_v_menu_btn.layout_direction = Control.LAYOUT_DIRECTION_LTR
	var mn_n := _tex_sb("res://assets/2d/lobby/frames/btn_lang_blue.png", 0, 0, 0, 0, 40, 14, 6, Color.WHITE)
	var mn_h := _tex_sb("res://assets/2d/lobby/frames/btn_lang_blue.png", 0, 0, 0, 0, 40, 14, 6, Color(1.08, 1.08, 1.08, 1.0))
	_v_menu_btn.add_theme_stylebox_override("normal", mn_n)
	_v_menu_btn.add_theme_stylebox_override("hover", mn_h)
	_v_menu_btn.add_theme_stylebox_override("pressed", mn_n)
	_v_menu_btn.add_theme_color_override("font_color", Color("#FFFFFF"))
	_v_menu_btn.add_theme_color_override("font_outline_color", Color("#113456"))
	_v_menu_btn.add_theme_constant_override("outline_size", 3)
	_v_menu_btn.add_theme_font_size_override("font_size", 16)
	if _font_valid():
		_v_menu_btn.add_theme_font_override("font", _arabic_font)
	_v_menu_btn.pressed.connect(_go_to_main_menu)
	_victory_card.add_child(_v_menu_btn)
	var home_ico := TextureRect.new()
	home_ico.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	home_ico.offset_left = 12
	home_ico.offset_top = -14
	home_ico.offset_right = 40
	home_ico.offset_bottom = 14
	home_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	home_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	home_ico.texture = _load_tex("res://assets/2d/lobby/icon_home.png")
	home_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_v_menu_btn.add_child(home_ico)

	_v_next_btn = Button.new()
	_v_next_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_v_next_btn.offset_left = -264
	_v_next_btn.offset_top = -82
	_v_next_btn.offset_right = -18
	_v_next_btn.offset_bottom = -14
	_v_next_btn.layout_direction = Control.LAYOUT_DIRECTION_LTR
	var nx_n := _tex_sb("res://assets/2d/lobby/frames/btn_hero_gold.png", 0, 0, 0, 0, 14, 44, 6, Color.WHITE)
	var nx_h := _tex_sb("res://assets/2d/lobby/frames/btn_hero_gold.png", 0, 0, 0, 0, 14, 44, 6, Color(1.08, 1.06, 1.0, 1.0))
	_v_next_btn.add_theme_stylebox_override("normal", nx_n)
	_v_next_btn.add_theme_stylebox_override("hover", nx_h)
	_v_next_btn.add_theme_stylebox_override("pressed", nx_n)
	_v_next_btn.add_theme_color_override("font_color", Color("#FFFCEB"))
	_v_next_btn.add_theme_color_override("font_outline_color", Color("#6B3305"))
	_v_next_btn.add_theme_constant_override("outline_size", 4)
	_v_next_btn.add_theme_font_size_override("font_size", 20)
	if _font_valid():
		_v_next_btn.add_theme_font_override("font", _arabic_font)
	_v_next_btn.pressed.connect(func():
		SoundSynth.play_ui_click()
		var idx: int = RecipeDB.RECIPE_ORDER.find(SimBus.current_recipe_id)
		var next_id: String = RecipeDB.RECIPE_ORDER[(idx + 1) % RecipeDB.RECIPE_ORDER.size()]
		if is_instance_valid(GameManager):
			GameManager.select_recipe(next_id)
		SimBus.emit_signal("reset_requested")
	)
	_victory_card.add_child(_v_next_btn)
	var nx_play := TextureRect.new()
	nx_play.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	nx_play.offset_left = -46
	nx_play.offset_top = -14
	nx_play.offset_right = -18
	nx_play.offset_bottom = 14
	nx_play.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	nx_play.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	nx_play.texture = _load_tex("res://assets/2d/lobby/icon_play.png")
	nx_play.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_v_next_btn.add_child(nx_play)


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


func _rebuild_step_dots() -> void:
	for d in _step_dots:
		if is_instance_valid(d):
			d.queue_free()
	_step_dots.clear()
	var stages: Array = RecipeDB.get_recipe(SimBus.current_recipe_id).get("stages", RecipeDB.ZURBIAN_STAGES)
	if _dots_canvas != null:
		_dots_canvas.set("orb_count", stages.size())
		_dots_canvas.set("active_idx", 0)
		_dots_canvas.queue_redraw()


func _refresh_localization() -> void:
	if _root != null:
		_root.layout_direction = Control.LAYOUT_DIRECTION_LTR if _is_en() else Control.LAYOUT_DIRECTION_RTL
	_recipes_btn.text = _tr("كتاب الوصفات", "Recipes")
	_reset_btn.text = _tr("إعادة", "Reset")
	_v_replay_btn.text = _tr("إعادة", "Replay")
	_v_next_btn.text = _tr("الطبق التالي", "Next Dish")
	_v_menu_btn.text = _tr("القائمة", "Menu")
	if _v_title_gfx != null:
		_v_title_gfx.visible = not _is_en()
	if _v_banner_title != null:
		_v_banner_title.visible = _is_en()
		_v_banner_title.text = _tr("مستوى مكتمل!", "Stage Complete!")
	if _v_ribbon_lbl != null:
		_v_ribbon_lbl.text = _tr("تهانينا! تم طهي الطبق بنجاح", "Congrats! Dish Cooked Perfectly")
	if _v_rewards_hdr != null:
		_v_rewards_hdr.text = _tr("المكافآت", "Rewards")

	if _pause_modal != null:
		(_pause_modal.find_child("PauseTitle", true, false) as Label).text = _tr("الإعدادات والتوقف المؤقت", "Settings & Pause")
		(_pause_modal.find_child("Lbl_master_volume", true, false) as Label).text = _tr("الصوت العام", "Master Volume")
		(_pause_modal.find_child("Lbl_foley_volume", true, false) as Label).text = _tr("أصوات الطهي", "Cooking Foley")
		(_pause_modal.find_child("Lbl_ambience_volume", true, false) as Label).text = _tr("أجواء الموقد", "Stove Ambience")
		(_pause_modal.find_child("ToggleLanguage", true, false) as Button).text = _tr("English", "العربية")
		(_pause_modal.find_child("ResumeBtn", true, false) as Button).text = _tr("متابعة اللعب", "Resume")
		(_pause_modal.find_child("RestartBtn", true, false) as Button).text = _tr("إعادة الوصفة", "Restart")
		(_pause_modal.find_child("MenuBtn", true, false) as Button).text = _tr("القائمة الرئيسية", "Main Menu")

	if _recipe_modal != null and _recipe_modal.visible:
		_recipe_modal.open_book(SimBus.current_recipe_id)
	if _pantry_drawer != null and _pantry_drawer.has_method("refresh_localization"):
		_pantry_drawer.call("refresh_localization")

	var stages: Array = RecipeDB.get_recipe(SimBus.current_recipe_id).get("stages", RecipeDB.ZURBIAN_STAGES)
	if SimBus.current_stage_index < stages.size():
		_on_stage_changed(SimBus.current_stage_index, stages[SimBus.current_stage_index])
	_sync_vessel_ui()


func _on_reset_ui() -> void:
	_victory_card.visible = false
	_rebuild_step_dots()
	var stages: Array = RecipeDB.get_recipe(SimBus.current_recipe_id).get("stages", RecipeDB.ZURBIAN_STAGES)
	if not stages.is_empty():
		_on_stage_changed(0, stages[0])
	_sync_vessel_ui()


func _on_stage_changed(idx: int, stage_data: Dictionary) -> void:
	_stage_title.text = String(stage_data.get("title_en" if _is_en() else "title_ar", ""))
	_stage_instr.text = String(stage_data.get("instruction_en" if _is_en() else "instruction_ar", ""))
	if _dots_canvas != null:
		_dots_canvas.set("active_idx", idx)
		_dots_canvas.queue_redraw()


func _on_feedback(msg: String, severity: String) -> void:
	_feedback_lbl.text = msg
	match severity:
		"success": _feedback_lbl.add_theme_color_override("font_color", Color("#98F5B1"))
		"warn": _feedback_lbl.add_theme_color_override("font_color", Color("#FFD56B"))
		"error": _feedback_lbl.add_theme_color_override("font_color", Color("#FF8A7A"))
		_: _feedback_lbl.add_theme_color_override("font_color", Color("#FFF7E6"))
	_feedback_pill.visible = true
	_feedback_timer = 3.0


func _on_hovered_item_changed(title: String, _detail: String, screen_pos: Vector2) -> void:
	if title.is_empty():
		_hover_pill.visible = false
		return
	_hover_title.text = title
	var vp := get_viewport().get_visible_rect().size
	_hover_pill.position = Vector2(clampf(screen_pos.x - 50.0, 12.0, vp.x - 160.0), clampf(screen_pos.y - 54.0, 72.0, vp.y - 90.0))
	_hover_pill.visible = true


func _on_vessel_updated(vessel_id: String, state: ThermalModel.VesselState) -> void:
	if vessel_id != SimBus.active_vessel_id:
		return
	_update_vessel_ui(state)


func _sync_vessel_ui() -> void:
	var st := SimBus.get_vessel(SimBus.active_vessel_id)
	if st != null:
		_update_vessel_ui(st)


func _update_vessel_ui(state: ThermalModel.VesselState) -> void:
	var eq_spec: Dictionary = RecipeDB.EQUIPMENT_SPECS.get(state.id, {})
	_vessel_lbl.text = String(eq_spec.get("name_en" if _is_en() else "name_ar", state.id))
	_temp_lbl.text = "%d°C" % int(round(state.temperature_c))
	_water_lbl.text = _tr("ماء: %d مل" % int(round(state.liquid_ml)), "Water: %d ml" % int(round(state.liquid_ml)))
	var b_lvl: int = int(SimBus.burners.get(state.burner_slot, 0)) if not state.burner_slot.is_empty() else 0
	var b_spec: Dictionary = RecipeDB.HEAT_SPECS.get(b_lvl, RecipeDB.HEAT_SPECS[0])
	_flame_lbl.text = _tr("الشعلة: %s (%d/5)" % [String(b_spec.get("label_ar", "")), b_lvl], "Heat: %s (%d/5)" % [String(b_spec.get("label_en", "")), b_lvl])
	_cook_bar.value = state.cooking_progress * 100.0
	if _metrics_lbl != null:
		var recipe: Dictionary = RecipeDB.get_recipe(SimBus.current_recipe_id)
		var tgts: Dictionary = recipe.get("targets", {})
		var tr: float = float(tgts.get("rice_g", 0.0))
		var tm: float = float(tgts.get("meat_g", 0.0))
		var tw: float = float(tgts.get("water_ml", 0.0))
		var ts: float = float(tgts.get("soak_s", 0.0))
		var tst: float = float(tgts.get("stir_s", 0.0))
		var tc: int = int(recipe.get("target_cuts", 0))
		var parts: Array[String] = []
		if tr > 0.0:
			parts.append(_tr("أرز:%d/%dغ" % [int(round(state.get_ingredient_grams("basmati-rice"))), int(tr)], "Rice:%d/%dg" % [int(round(state.get_ingredient_grams("basmati-rice"))), int(tr)]))
		if tm > 0.0:
			parts.append(_tr("لحم:%d/%dغ" % [int(round(state.get_ingredient_grams("lamb-chunks"))), int(tm)], "Meat:%d/%dg" % [int(round(state.get_ingredient_grams("lamb-chunks"))), int(tm)]))
		if tw > 0.0:
			var pw: float = maxf(state.liquid_ml, float(SimBus.prep_stats.get("peak_water_ml", 0.0)))
			parts.append(_tr("ماء:%d/%dمل" % [int(round(pw)), int(tw)], "Water:%d/%dml" % [int(round(pw)), int(tw)]))
		if ts > 0.0:
			var sk: float = float(SimBus.prep_stats.get("soak_duration_s", 0.0))
			parts.append(_tr("نقع:%.1f/%.0fث" % [sk, ts], "Soak:%.1f/%.0fs" % [sk, ts]))
		if tst > 0.0:
			parts.append(_tr("تحريك:%.1f/%.0fث" % [state.stir_duration_s, tst], "Stir:%.1f/%.0fs" % [state.stir_duration_s, tst]))
		if tc > 0:
			var ac: int = int(SimBus.prep_stats.get("cut_items_count", 0))
			parts.append(_tr("تقطيع:%d/%d" % [ac, tc], "Cuts:%d/%d" % [ac, tc]))
		_metrics_lbl.visible = not parts.is_empty()
		_metrics_lbl.text = " · ".join(parts)


func _on_recipe_evaluated(res: Dictionary) -> void:
	var stars: int = clampi(int(res.get("stars", 1)), 1, 3)
	if _v_stars_three != null:
		_v_stars_three.visible = (stars == 3)
	var lit_tex := _load_tex("res://assets/2d/lobby/star_lit.png")
	var dim_tex := _load_tex("res://assets/2d/lobby/star_dim.png")
	for i in range(_v_star_rects.size()):
		_v_star_rects[i].visible = (stars < 3)
		_v_star_rects[i].texture = lit_tex if i < stars else dim_tex

	var recipe := RecipeDB.get_recipe(SimBus.current_recipe_id)
	_v_title.text = String(recipe.get("name_en" if _is_en() else "name_ar", ""))
	var is_rice_platter: bool = SimBus.current_recipe_id in ["adeni_zurbian", "taizzi_zurbian", "yafii_mandi", "meat_kabsa"]
	if _v_dish_img != null:
		_v_dish_img.visible = is_rice_platter
	if _v_dish_ring != null:
		_v_dish_ring.visible = not is_rice_platter
		if not is_rice_platter:
			var alt_tex := _v_dish_ring.find_child("AltDishTex", true, false) as TextureRect
			if alt_tex != null:
				var th_nm: String = String(recipe.get("thumb", "%s.jpg" % SimBus.current_recipe_id))
				alt_tex.texture = _load_tex("res://assets/ui/recipes/%s" % th_nm)

	var score_val: int = int(res.get("score", 85))
	var grade_txt: String = String(res.get("grade_en" if _is_en() else "grade_ar", "ممتاز"))
	_v_grade_lbl.text = _tr("تقييم الطبق: %s  %s" % [grade_txt, "★".repeat(maxi(1, stars + 2))], "Rating: %s  %s" % [grade_txt, "★".repeat(maxi(1, stars + 2))])

	var coin_rw: int = int(res.get("coins_earned", 200 + stars * 100))
	var gem_rw: int = int(res.get("gems_earned", stars * 5))
	var xp_rw: int = int(res.get("xp_earned", 100 + score_val))
	_v_coin_lbl.text = "%d+" % coin_rw
	_v_gem_lbl.text = "%d+" % gem_rw
	_v_xp_lbl.text = "%d+" % xp_rw

	var t_s: int = int(round(float(res.get("elapsed_s", 0.0))))
	_v_score_lbl.text = _tr("النقاط: %d / 100  ·  الزمن: %d ث" % [score_val, t_s], "Score: %d / 100  ·  Time: %ds" % [score_val, t_s])
	_v_quest_lbl.text = _tr("المهام اليومية: طهي %s (مكتمل ✓)" % _v_title.text, "Daily Quest: %s (Completed ✓)" % _v_title.text)
	_victory_card.visible = true
	var parent_n := get_parent()
	if parent_n != null:
		Kitchen2DEffects.spawn_confetti_burst(parent_n, Vector2(640, 260))
