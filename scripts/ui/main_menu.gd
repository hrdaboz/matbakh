class_name MainMenu
extends Control
## Illustrated Yemeni Culinary Game Lobby ("المطبخ اليمني - لعبة الطهي الاحترافية")
## Matches the rich mobile lobby layout with sunlit Sana'ani kitchen showcase,
## chef profile & XP bar, currency pills, Daily Quests, Today's Special Order,
## 6 illustrated counter navigation tiles, and prominent "Start Cooking!" CTA
## which opens the Recipe & Mode Selection popup ("عند الضغط على ابدأ تظهر القائمة").

const RecipeBookScript := preload("res://scripts/ui/recipe_book_modal.gd")


class LobbyVectorIcon extends Control:
	var icon_type: String = "gear" # "gear" | "mail" | "trophy" | "play"
	func _draw() -> void:
		var c := size * 0.5
		if icon_type == "gear":
			for i in range(8):
				var a: float = (float(i) / 8.0) * TAU
				var tp := c + Vector2(cos(a), sin(a)) * 10.5
				draw_circle(tp + Vector2(0.5, 1.0), 3.2, Color("#18324B"))
				draw_circle(tp, 3.0, Color("#F2F7FC"))
			draw_circle(c + Vector2(0.5, 1.0), 8.2, Color("#1A3550"))
			draw_circle(c, 7.8, Color("#DFEAFA"))
			draw_circle(c, 3.6, Color("#246BAE"))
		elif icon_type == "mail":
			var r := Rect2(c.x - 11, c.y - 8, 22, 16)
			draw_rect(Rect2(r.position + Vector2(1, 1.5), r.size), Color("#18324B"))
			draw_rect(r, Color("#FBF6EC"))
			draw_rect(r, Color("#4E341D"), false, 1.5)
			draw_line(r.position, c + Vector2(0, 2), Color("#6A4B2D"), 1.6)
			draw_line(Vector2(r.end.x, r.position.y), c + Vector2(0, 2), Color("#6A4B2D"), 1.6)
		elif icon_type == "trophy":
			var cup := PackedVector2Array([
				c + Vector2(-8, -9), c + Vector2(8, -9),
				c + Vector2(6, 1), c + Vector2(-6, 1),
			])
			draw_colored_polygon(cup, Color("#FFD24C"))
			draw_polyline(cup + PackedVector2Array([cup[0]]), Color("#7D4A0A"), 1.5)
			draw_line(c + Vector2(0, 1), c + Vector2(0, 7), Color("#E39C22"), 3.5)
			draw_rect(Rect2(c.x - 6, c.y + 6, 12, 4), Color("#B87014"))
			draw_arc(c + Vector2(-8, -5), 3.5, PI * 0.5, PI * 1.5, 10, Color("#FFD24C"), 2.0)
			draw_arc(c + Vector2(8, -5), 3.5, -PI * 0.5, PI * 0.5, 10, Color("#FFD24C"), 2.0)
		elif icon_type == "play":
			var tri := PackedVector2Array([
				c + Vector2(-7, -10),
				c + Vector2(10, 0),
				c + Vector2(-7, 10),
			])
			draw_colored_polygon(PackedVector2Array([tri[0] + Vector2(1, 2), tri[1] + Vector2(1, 2), tri[2] + Vector2(1, 2)]), Color("#6C3606"))
			draw_colored_polygon(tri, Color("#FFF9E6"))


var _ui_root: Control
var _modal_layer: CanvasLayer
var _arabic_font: Font = null

var _selected_recipe_id: String = "adeni_zurbian"
var _selected_restaurant_id: String = "aden"
var _selected_mode: String = "guided"
var _recipe_btns: Dictionary = {}
var _map_pin_btns: Dictionary = {}
var _mode_btns: Dictionary = {}
var _tex_cache: Dictionary = {}

# Yemen Map Modal Dynamic Controls
var _map_wallet_coins_lbl: Label
var _map_wallet_gems_lbl: Label
var _map_stars_lbl: Label
var _map_rest_title_lbl: Label
var _map_rest_sub_lbl: Label
var _map_unlock_btn: Button
var _map_stages_vb: VBoxContainer
var _map_targets_lbl: Label
var _sandbox_btn: Button

# Dynamic Hero Lobby Controls
var _hero_start_btn: Button
var _lang_btn: Button
var _level_lbl: Label
var _xp_lbl: Label
var _xp_bar: ProgressBar
var _coins_lbl: Label
var _gems_lbl: Label
var _energy_lbl: Label
var _q1_lbl: Label
var _q1_bar: ProgressBar
var _q2_lbl: Label
var _q2_bar: ProgressBar
var _special_img: TextureRect
var _special_title: Label
var _special_sub: Label
var _special_prog: ProgressBar
var _reward_claimed: bool = false

# Popup Overlays (placed on top CanvasLayer layer=10)
var _menu_overlay: Control
var _map_stage1_btn: Button
var _menu_close_btn: Button
var _recipe_modal: Control
var _info_modal: Control
var _info_title_lbl: Label
var _info_body_lbl: Label
var _info_action_btn: Button
var _settings_modal: Control

var _title_lbl: Label
var _sub_lbl: Label
var _desc_lbl: Label
var _dish_preview: TextureRect
var _start_btn: Button


func _ready() -> void:
	_load_arabic_font()
	if is_instance_valid(GameManager):
		_selected_recipe_id = GameManager.current_recipe_id
		_selected_mode = GameManager.game_mode
		var r_sel: Dictionary = RecipeDB.get_recipe(_selected_recipe_id)
		_selected_restaurant_id = String(r_sel.get("restaurant_id", "aden"))
		GameManager.wallet_changed.connect(_refresh_ui)
	_build_menu_ui()
	_refresh_ui()
	if get_viewport() != null and not get_viewport().size_changed.is_connected(_apply_responsive_layout):
		get_viewport().size_changed.connect(_apply_responsive_layout)
	_apply_responsive_layout()


func _apply_responsive_layout() -> void:
	if _ui_root == null or get_viewport() == null:
		return
	var ins: Dictionary = {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}
	if is_instance_valid(GameManager) and GameManager.has_method("get_safe_area_insets"):
		ins = GameManager.get_safe_area_insets(get_viewport())
	_ui_root.offset_left = float(ins.get("left", 0.0))
	_ui_root.offset_top = float(ins.get("top", 0.0))
	_ui_root.offset_right = -float(ins.get("right", 0.0))
	_ui_root.offset_bottom = -float(ins.get("bottom", 0.0))

	var vp_sz: Vector2 = get_viewport().get_visible_rect().size
	var avail_w: float = maxf(480.0, vp_sz.x - float(ins.get("left", 0.0)) - float(ins.get("right", 0.0)))
	var dock := _ui_root.get_node_or_null("BottomLobbyDock") as Control
	if dock != null:
		var ds: float = clampf((avail_w - 24.0) / 1090.0, 0.56, 1.0)
		dock.pivot_offset = Vector2(avail_w * 0.5, 98.0)
		dock.scale = Vector2(ds, ds)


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


func _is_en() -> bool:
	return is_instance_valid(GameManager) and GameManager.language == "en"


func _tr(ar: String, en: String) -> String:
	return en if _is_en() else ar


func _sb(bg: Color, radius: int, border: Color = Color(0, 0, 0, 0), bw: int = 0, pad_h: int = 12, pad_v: int = 6, bevel: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	if bw > 0:
		s.border_color = border
		s.set_border_width_all(bw)
	if bevel > 0:
		s.border_width_bottom = bevel
	s.content_margin_left = pad_h
	s.content_margin_right = pad_h
	s.content_margin_top = pad_v
	s.content_margin_bottom = pad_v
	return s


func _make_lbl(txt: String, sz: int, col: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = txt
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	if _arabic_font != null:
		l.add_theme_font_override("font", _arabic_font)
	return l


func _tex_sb(res_path: String, ml: float, mt: float, mr: float, mb: float, ph: int = 10, pv: int = 6, tint: Color = Color.WHITE) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = _load_tex(res_path)
	s.texture_margin_left = ml
	s.texture_margin_top = mt
	s.texture_margin_right = mr
	s.texture_margin_bottom = mb
	s.content_margin_left = ph
	s.content_margin_right = ph
	s.content_margin_top = pv
	s.content_margin_bottom = pv
	s.modulate_color = tint
	return s


func _style_plate_btn(btn: Button, res_path: String, ml: float, mt: float, mr: float, mb: float, txt_col: Color = Color("#FFFCEB"), ph: int = 12, pv: int = 6) -> void:
	var n := _tex_sb(res_path, ml, mt, mr, mb, ph, pv, Color.WHITE)
	var h := _tex_sb(res_path, ml, mt, mr, mb, ph, pv, Color(1.08, 1.06, 1.02, 1.0))
	var p := _tex_sb(res_path, ml, mt, mr, mb, ph, pv, Color(0.86, 0.84, 0.80, 1.0))
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", p)
	btn.add_theme_stylebox_override("focus", n)
	btn.add_theme_color_override("font_color", txt_col)
	btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
	btn.add_theme_font_size_override("font_size", 14)
	if _arabic_font != null:
		btn.add_theme_font_override("font", _arabic_font)


func _style_btn(btn: Button, bg: Color, bd: Color, txt_col: Color = Color("#FFF7E8"), bevel: int = 4, rad: int = 12, pad_h: int = 12, pad_v: int = 6) -> void:
	var n := _sb(bg, rad, bd, 2, pad_h, pad_v, bevel)
	n.shadow_color = Color(0.06, 0.03, 0.0, 0.35)
	n.shadow_size = 5
	n.shadow_offset = Vector2(0, 3)
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", _sb(bg.lightened(0.10), rad, Color("#FFE294"), 2, pad_h, pad_v, bevel))
	btn.add_theme_stylebox_override("pressed", _sb(bg.darkened(0.10), rad, bd, 2, pad_h, pad_v, maxi(2, bevel - 2)))
	btn.add_theme_stylebox_override("focus", n)
	btn.add_theme_color_override("font_color", txt_col)
	btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
	btn.add_theme_font_size_override("font_size", 14)
	if _arabic_font != null:
		btn.add_theme_font_override("font", _arabic_font)


func _build_menu_ui() -> void:
	# === 1. FULL SUNLIT LOBBY BACKDROP WITH YEMENI CHEF & ARABIC LOGO ===
	var bg := TextureRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.texture = _load_tex("res://assets/2d/bg_main_lobby.jpg")
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	_ui_root = Control.new()
	_ui_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui_root.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ui_root)

	# === 2. TOP-LEFT PLAYER LEVEL & CHEF PORTRAIT CARD ===
	_build_top_left_profile()

	# === 3. TOP-RIGHT CURRENCIES + BLUE ICON BUTTONS ===
	_build_top_right_hud()

	# === 4. LEFT CARD: DAILY QUESTS ("المهام اليومية") ===
	_build_daily_quests_card()

	# === 5. RIGHT CARD: TODAY'S SPECIAL ORDER ("طلب اليوم الخاص") ===
	_build_special_order_card()

	# === 6. BOTTOM COUNTER DOCK: 6 BLUE NAV TILES + GIANT GOLDEN "ابدأ الطهي!" ===
	_build_bottom_dock()

	# === 7. TOP LAYER MODALS (Popup Menu, Recipe Book, Info Card, Settings) ===
	_modal_layer = CanvasLayer.new()
	_modal_layer.layer = 10
	add_child(_modal_layer)

	_build_recipe_mode_popup()
	_build_recipe_book_modal()
	_build_info_modal()
	_build_settings_modal()


func _build_top_left_profile() -> void:
	var wrap := Control.new()
	wrap.set_anchors_preset(Control.PRESET_TOP_LEFT)
	wrap.offset_left = 14
	wrap.offset_top = 12
	wrap.offset_right = 296
	wrap.offset_bottom = 92
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_root.add_child(wrap)

	var bar := PanelContainer.new()
	bar.set_anchors_preset(Control.PRESET_TOP_LEFT)
	bar.offset_left = 44
	bar.offset_top = 11
	bar.offset_right = 290
	bar.offset_bottom = 69
	bar.custom_minimum_size = Vector2(246, 58)
	bar.add_theme_stylebox_override("panel", _tex_sb("res://assets/2d/lobby/frames/pill_dark_wood.png", 0, 0, 0, 0, 26, 6))
	wrap.add_child(bar)

	var vb := VBoxContainer.new()
	vb.offset_left = 26
	vb.add_theme_constant_override("separation", 4)
	bar.add_child(vb)

	_level_lbl = _make_lbl("المستوى 1", 15, Color("#FFF4D4"), HORIZONTAL_ALIGNMENT_RIGHT)
	_level_lbl.add_theme_color_override("font_outline_color", Color("#3C1F0A"))
	_level_lbl.add_theme_constant_override("outline_size", 2)
	vb.add_child(_level_lbl)

	var xp_wrap := Control.new()
	xp_wrap.custom_minimum_size = Vector2(186, 20)
	vb.add_child(xp_wrap)

	_xp_bar = ProgressBar.new()
	_xp_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_xp_bar.show_percentage = false
	_xp_bar.add_theme_stylebox_override("background", _sb(Color("#2D1D33"), 9, Color("#B9843B"), 1, 0, 0))
	_xp_bar.add_theme_stylebox_override("fill", _sb(Color("#4E86EB"), 8, Color("#9CC4FF"), 1, 0, 0))
	xp_wrap.add_child(_xp_bar)

	_xp_lbl = _make_lbl("0 / 500 XP", 11, Color("#FFFFFF"), HORIZONTAL_ALIGNMENT_CENTER)
	_xp_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_xp_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	xp_wrap.add_child(_xp_lbl)

	# Overlapping circular gold chef avatar badge
	var av_btn := TextureButton.new()
	av_btn.set_anchors_preset(Control.PRESET_TOP_LEFT)
	av_btn.offset_left = 0
	av_btn.offset_top = 0
	av_btn.offset_right = 78
	av_btn.offset_bottom = 78
	av_btn.ignore_texture_size = true
	av_btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	av_btn.texture_normal = _load_tex("res://assets/2d/lobby/chef_avatar.png")
	av_btn.pressed.connect(func():
		SoundSynth.play_ui_click()
		_open_achievements_info()
	)
	wrap.add_child(av_btn)


func _make_currency_pill(icon_name: String, width: float, start_txt: String, out_lbl_ref: Array) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(width, 40)
	var bg := PanelContainer.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.offset_left = 14
	bg.offset_top = 1
	bg.offset_bottom = -1
	bg.add_theme_stylebox_override("panel", _tex_sb("res://assets/2d/lobby/frames/pill_dark_wood.png", 0, 0, 0, 0, 14, 4))
	c.add_child(bg)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	hb.alignment = BoxContainer.ALIGNMENT_END
	bg.add_child(hb)

	var lbl := _make_lbl(start_txt, 14, Color("#FFF7E4"), HORIZONTAL_ALIGNMENT_CENTER)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(lbl)
	out_lbl_ref.append(lbl)

	var plus := Button.new()
	plus.text = "+"
	plus.custom_minimum_size = Vector2(22, 22)
	plus.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_style_btn(plus, Color("#5CC036"), Color("#2E7616"), Color("#FFFFFF"), 2, 11, 0, 0)
	plus.add_theme_font_size_override("font_size", 14)
	plus.pressed.connect(func():
		SoundSynth.play_ui_click()
		_open_shop_info()
	)
	hb.add_child(plus)

	var ico := TextureRect.new()
	ico.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	ico.offset_left = 0
	ico.offset_top = -18
	ico.offset_right = 36
	ico.offset_bottom = 18
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico.texture = _load_tex("res://assets/2d/lobby/%s.png" % icon_name)
	ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(ico)
	return c


func _make_blue_square_btn(icon_file: String, show_alert: bool = false) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(48, 46)
	_style_plate_btn(b, "res://assets/2d/lobby/frames/btn_sq_blue.png", 0, 0, 0, 0, Color("#FFFFFF"), 6, 4)
	var ico := TextureRect.new()
	ico.set_anchors_preset(Control.PRESET_CENTER)
	ico.offset_left = -14
	ico.offset_top = -14
	ico.offset_right = 14
	ico.offset_bottom = 14
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico.texture = _load_tex("res://assets/2d/lobby/%s.png" % icon_file)
	ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(ico)
	if show_alert:
		var badge := PanelContainer.new()
		badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		badge.offset_left = -12
		badge.offset_top = -4
		badge.offset_right = 4
		badge.offset_bottom = 12
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_theme_stylebox_override("panel", _sb(Color("#D83529"), 8, Color("#FFFFFF"), 1, 0, 0))
		badge.add_child(_make_lbl("!", 10, Color("#FFFFFF"), HORIZONTAL_ALIGNMENT_CENTER))
		b.add_child(badge)
	return b


func _build_top_right_hud() -> void:
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	vb.layout_direction = Control.LAYOUT_DIRECTION_LTR
	vb.offset_left = -490
	vb.offset_top = 12
	vb.offset_right = -14
	vb.offset_bottom = 114
	vb.add_theme_constant_override("separation", 8)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_root.add_child(vb)

	var curr_row := HBoxContainer.new()
	curr_row.alignment = BoxContainer.ALIGNMENT_END
	curr_row.add_theme_constant_override("separation", 8)
	curr_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(curr_row)

	var r_coin: Array = []
	curr_row.add_child(_make_currency_pill("coin", 150, "2,500", r_coin))
	_coins_lbl = r_coin[0]

	var r_gem: Array = []
	curr_row.add_child(_make_currency_pill("gem", 118, "120", r_gem))
	_gems_lbl = r_gem[0]

	var r_eng: Array = []
	curr_row.add_child(_make_currency_pill("spice_jar", 142, "100/100", r_eng))
	_energy_lbl = r_eng[0]

	var act_row := HBoxContainer.new()
	act_row.alignment = BoxContainer.ALIGNMENT_END
	act_row.add_theme_constant_override("separation", 8)
	act_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(act_row)

	_lang_btn = Button.new()
	_lang_btn.custom_minimum_size = Vector2(82, 46)
	_style_plate_btn(_lang_btn, "res://assets/2d/lobby/frames/btn_lang_blue.png", 0, 0, 0, 0, Color("#FFFFFF"), 10, 4)
	_lang_btn.add_theme_color_override("font_outline_color", Color("#113456"))
	_lang_btn.add_theme_constant_override("outline_size", 3)
	_lang_btn.pressed.connect(func():
		SoundSynth.play_ui_click()
		if is_instance_valid(GameManager):
			GameManager.set_language("en" if GameManager.language == "ar" else "ar")
		_refresh_ui()
	)
	act_row.add_child(_lang_btn)

	var set_btn := _make_blue_square_btn("icon_gear")
	set_btn.pressed.connect(func():
		SoundSynth.play_ui_click()
		if _settings_modal != null:
			_settings_modal.visible = true
	)
	act_row.add_child(set_btn)

	var mail_btn := _make_blue_square_btn("icon_mail", true)
	mail_btn.pressed.connect(func():
		SoundSynth.play_ui_click()
		_open_info_card(_tr("رسائل الشيف", "Chef Notes"), _tr("أهلاً بك في مطبخ صنعاء الأصيل!\nحضّر أطباق الزربيان العدني والسلتة وكبسة اللحم بأعلى دقة لكسب ٣ نجوم ذهبية في كل وصفة.", "Welcome to the Authentic Yemeni Kitchen!\nMaster Zurbian, Saltah, Kabsa & Adani Tea to earn 3 Gold Stars on every dish."))
	)
	act_row.add_child(mail_btn)

	var trophy_btn := _make_blue_square_btn("icon_trophy")
	trophy_btn.pressed.connect(func():
		SoundSynth.play_ui_click()
		_open_achievements_info()
	)
	act_row.add_child(trophy_btn)


func _build_daily_quests_card() -> void:
	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_TOP_LEFT)
	card.offset_left = 14
	card.offset_top = 182
	card.offset_right = 266
	card.offset_bottom = 524
	card.add_theme_stylebox_override("panel", _tex_sb("res://assets/2d/lobby/frames/panel_parchment.png", 44, 40, 44, 40, 14, 12))
	_ui_root.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	card.add_child(vb)

	var hdr := PanelContainer.new()
	hdr.add_theme_stylebox_override("panel", _sb(Color("#7C4E2C"), 10, Color("#4D2D15"), 2, 10, 6, 3))
	vb.add_child(hdr)
	var hdr_lbl := _make_lbl("المهام اليومية", 16, Color("#FFF4D8"))
	hdr_lbl.name = "DailyHeaderLbl"
	hdr.add_child(hdr_lbl)

	# Quest 1
	var q1_box := PanelContainer.new()
	q1_box.add_theme_stylebox_override("panel", _sb(Color("#FCF5E5"), 12, Color("#C6A373"), 2, 10, 8))
	vb.add_child(q1_box)
	var q1_vb := VBoxContainer.new()
	q1_vb.add_theme_constant_override("separation", 5)
	q1_box.add_child(q1_vb)
	var q1_title := _make_lbl("طهي أطباق يمنية", 13, Color("#482B14"))
	q1_title.name = "Q1Title"
	q1_vb.add_child(q1_title)
	var q1_w := Control.new()
	q1_w.custom_minimum_size = Vector2(0, 20)
	q1_vb.add_child(q1_w)
	_q1_bar = ProgressBar.new()
	_q1_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_q1_bar.show_percentage = false
	_q1_bar.add_theme_stylebox_override("background", _sb(Color("#7A5337"), 9, Color("#4B2E1A"), 1, 0, 0))
	_q1_bar.add_theme_stylebox_override("fill", _sb(Color("#2D9AD8"), 8, Color("#8DE0FF"), 1, 0, 0))
	q1_w.add_child(_q1_bar)
	_q1_lbl = _make_lbl("0/5", 11, Color("#FFFFFF"))
	_q1_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_q1_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	q1_w.add_child(_q1_lbl)

	# Quest 2
	var q2_box := PanelContainer.new()
	q2_box.add_theme_stylebox_override("panel", _sb(Color("#FCF5E5"), 12, Color("#C6A373"), 2, 10, 8))
	vb.add_child(q2_box)
	var q2_vb := VBoxContainer.new()
	q2_vb.add_theme_constant_override("separation", 5)
	q2_box.add_child(q2_vb)
	var q2_title := _make_lbl("تجميع نجوم الوصفات", 13, Color("#482B14"))
	q2_title.name = "Q2Title"
	q2_vb.add_child(q2_title)
	var q2_w := Control.new()
	q2_w.custom_minimum_size = Vector2(0, 20)
	q2_vb.add_child(q2_w)
	_q2_bar = ProgressBar.new()
	_q2_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_q2_bar.show_percentage = false
	_q2_bar.add_theme_stylebox_override("background", _sb(Color("#7A5337"), 9, Color("#4B2E1A"), 1, 0, 0))
	_q2_bar.add_theme_stylebox_override("fill", _sb(Color("#2D9AD8"), 8, Color("#8DE0FF"), 1, 0, 0))
	q2_w.add_child(_q2_bar)
	_q2_lbl = _make_lbl("0/9", 11, Color("#FFFFFF"))
	_q2_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_q2_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	q2_w.add_child(_q2_lbl)

	# Rewards button with Nano Banana glossy pill & Chest sprite
	var rew_btn := Button.new()
	rew_btn.name = "RewardsBtn"
	rew_btn.custom_minimum_size = Vector2(0, 54)
	_style_plate_btn(rew_btn, "res://assets/2d/lobby/frames/btn_pill_gold.png", 0, 0, 0, 0, Color("#4E2A0B"), 16, 8)
	rew_btn.add_theme_font_size_override("font_size", 16)
	rew_btn.pressed.connect(func():
		SoundSynth.play_ui_click()
		_reward_claimed = true
		_refresh_ui()
		_open_info_card(_tr("صندوق المكافآت", "Daily Chest Rewards"), _tr("مبروك! حصلت على مكافأة الشيف اليومية:\n+250 عملة ذهبية و +100 نقطة خبرة XP!", "Congratulations! Claimed Chef's Daily Bonus:\n+250 Gold Coins & +100 XP!"))
	)
	vb.add_child(rew_btn)
	var chest_ico := TextureRect.new()
	chest_ico.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	chest_ico.offset_left = -58
	chest_ico.offset_top = -24
	chest_ico.offset_right = -10
	chest_ico.offset_bottom = 22
	chest_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	chest_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	chest_ico.texture = _load_tex("res://assets/2d/lobby/chest.png")
	chest_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rew_btn.add_child(chest_ico)


func _build_special_order_card() -> void:
	var wrap := Control.new()
	wrap.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	wrap.offset_left = -268
	wrap.offset_top = 186
	wrap.offset_right = -14
	wrap.offset_bottom = 588
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_root.add_child(wrap)

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.offset_top = 14
	card.add_theme_stylebox_override("panel", _tex_sb("res://assets/2d/lobby/frames/panel_parchment.png", 44, 40, 44, 40, 14, 12))
	wrap.add_child(card)

	var vb := VBoxContainer.new()
	vb.offset_top = 12
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)

	# Clickable dish preview circle + XP/Coin badges
	var dish_box := Control.new()
	dish_box.custom_minimum_size = Vector2(210, 148)
	dish_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(dish_box)

	var dish_frame := PanelContainer.new()
	dish_frame.set_anchors_preset(Control.PRESET_CENTER)
	dish_frame.offset_left = -64
	dish_frame.offset_top = -62
	dish_frame.offset_right = 64
	dish_frame.offset_bottom = 66
	dish_frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	dish_frame.add_theme_stylebox_override("panel", _sb(Color("#FFF5DD"), 64, Color("#D6973F"), 3, 2, 2))
	dish_box.add_child(dish_frame)

	_special_img = TextureRect.new()
	_special_img.set_anchors_preset(Control.PRESET_FULL_RECT)
	_special_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_special_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	dish_frame.add_child(_special_img)

	var xp_tag := PanelContainer.new()
	xp_tag.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	xp_tag.offset_left = -78
	xp_tag.offset_top = 8
	xp_tag.offset_right = -4
	xp_tag.offset_bottom = 32
	xp_tag.add_theme_stylebox_override("panel", _sb(Color("#2D76BC"), 10, Color("#FFFFFF"), 1, 6, 2))
	xp_tag.add_child(_make_lbl("+200 XP", 11, Color("#FFFFFF")))
	dish_box.add_child(xp_tag)

	var coin_tag := PanelContainer.new()
	coin_tag.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	coin_tag.offset_left = -80
	coin_tag.offset_top = 36
	coin_tag.offset_right = -4
	coin_tag.offset_bottom = 60
	coin_tag.add_theme_stylebox_override("panel", _sb(Color("#D67D1A"), 10, Color("#FFE294"), 1, 6, 2))
	var chb := HBoxContainer.new()
	chb.alignment = BoxContainer.ALIGNMENT_CENTER
	chb.add_theme_constant_override("separation", 4)
	chb.add_child(_make_lbl("500+", 11, Color("#FFF7E4")))
	var mini_c := TextureRect.new()
	mini_c.custom_minimum_size = Vector2(15, 15)
	mini_c.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mini_c.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mini_c.texture = _load_tex("res://assets/2d/lobby/coin.png")
	chb.add_child(mini_c)
	coin_tag.add_child(chb)
	dish_box.add_child(coin_tag)

	_special_title = _make_lbl("الزربيان العدني", 17, Color("#462812"))
	vb.add_child(_special_title)
	_special_sub = _make_lbl("وصفة اليوم المميزة", 12, Color("#7A5232"))
	vb.add_child(_special_sub)

	var cook_now_b := Button.new()
	cook_now_b.custom_minimum_size = Vector2(174, 38)
	cook_now_b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_style_plate_btn(cook_now_b, "res://assets/2d/lobby/frames/btn_pill_gold.png", 0, 0, 0, 0, Color("#4E2A0B"), 14, 4)
	cook_now_b.name = "SpecialPickBtn"
	cook_now_b.pressed.connect(func():
		SoundSynth.play_ui_click()
		_set_menu_open(true)
	)
	vb.add_child(cook_now_b)

	var next_box := PanelContainer.new()
	next_box.add_theme_stylebox_override("panel", _sb(Color("#EFE0BE"), 12, Color("#C4A070"), 2, 10, 8))
	vb.add_child(next_box)
	var nvb := VBoxContainer.new()
	nvb.add_theme_constant_override("separation", 4)
	next_box.add_child(nvb)
	var nl1 := _make_lbl("المطعم التالي:", 11, Color("#6D4A2A"))
	nl1.name = "NextRestLbl1"
	nvb.add_child(nl1)
	var nl2 := _make_lbl("مطعم صنعاء التراثي", 14, Color("#452710"))
	nl2.name = "NextRestLbl2"
	nvb.add_child(nl2)
	var nw := Control.new()
	nw.custom_minimum_size = Vector2(0, 18)
	nvb.add_child(nw)
	_special_prog = ProgressBar.new()
	_special_prog.set_anchors_preset(Control.PRESET_FULL_RECT)
	_special_prog.show_percentage = false
	_special_prog.value = 80.0
	_special_prog.add_theme_stylebox_override("background", _sb(Color("#7A5337"), 8, Color("#4B2E1A"), 1, 0, 0))
	_special_prog.add_theme_stylebox_override("fill", _sb(Color("#35A8E0"), 7, Color("#A4EAFF"), 1, 0, 0))
	nw.add_child(_special_prog)
	var pct_l := _make_lbl("80%", 10, Color("#FFFFFF"))
	pct_l.set_anchors_preset(Control.PRESET_FULL_RECT)
	pct_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nw.add_child(pct_l)

	# Overlapping terracotta header banner ("طلب اليوم الخاص")
	var hdr := PanelContainer.new()
	hdr.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hdr.offset_left = 18
	hdr.offset_right = -18
	hdr.offset_top = 0
	hdr.offset_bottom = 34
	hdr.add_theme_stylebox_override("panel", _sb(Color("#B83625"), 10, Color("#EBB962"), 2, 10, 4, 3))
	var hdr_t := _make_lbl("طلب اليوم الخاص", 14, Color("#FFF7E4"))
	hdr_t.name = "SpecialHdrLbl"
	hdr.add_child(hdr_t)
	wrap.add_child(hdr)


func _make_dock_tile(name_key: String, icon_file: String, on_press: Callable, alert: bool = false) -> Control:
	# Separate outer container so illustrated icon pops cleanly ABOVE the Nano Banana wood/blue tile frame!
	var wrap := Control.new()
	wrap.custom_minimum_size = Vector2(118, 96)
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var btn := Button.new()
	btn.name = "Dock_" + name_key
	btn.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	btn.offset_top = -80
	btn.offset_bottom = 0
	_style_plate_btn(btn, "res://assets/2d/lobby/frames/btn_tile_blue.png", 0, 0, 0, 0, Color("#FFFFFF"), 6, 4)
	btn.pressed.connect(func():
		SoundSynth.play_ui_click()
		on_press.call()
	)
	wrap.add_child(btn)

	# Pop-out hand-painted icon overhanging top wood border just like reference!
	var ico := TextureRect.new()
	ico.set_anchors_preset(Control.PRESET_CENTER_TOP)
	ico.offset_left = -31
	ico.offset_top = 0
	ico.offset_right = 31
	ico.offset_bottom = 58
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico.texture = _load_tex("res://assets/2d/lobby/%s.png" % icon_file)
	ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(ico)

	var lbl := _make_lbl("", 12, Color("#FFFFFF"))
	lbl.name = "DockLbl_" + name_key
	lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	lbl.offset_top = -31
	lbl.offset_bottom = -8
	lbl.add_theme_color_override("font_outline_color", Color("#0E2D4C"))
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(lbl)

	if alert:
		var badge := PanelContainer.new()
		badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		badge.offset_left = -22
		badge.offset_top = 6
		badge.offset_right = -2
		badge.offset_bottom = 26
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_theme_stylebox_override("panel", _sb(Color("#DB3227"), 10, Color("#FFFFFF"), 2, 0, 0))
		badge.add_child(_make_lbl("!", 11, Color("#FFFFFF")))
		wrap.add_child(badge)

	return wrap


func _build_bottom_dock() -> void:
	var dock := HBoxContainer.new()
	dock.name = "BottomLobbyDock"
	dock.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	dock.layout_direction = Control.LAYOUT_DIRECTION_LTR
	dock.offset_top = -108
	dock.offset_bottom = -10
	dock.alignment = BoxContainer.ALIGNMENT_CENTER
	dock.add_theme_constant_override("separation", 10)
	dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_root.add_child(dock)

	# Left 3 blue tiles: Recipe Book, Kitchen Upgrades, Restaurant Map
	dock.add_child(_make_dock_tile("recipes", "recipe_book", func():
		if _recipe_modal != null and _recipe_modal.has_method("open_book"):
			_recipe_modal.call("open_book", _selected_recipe_id)
	))
	dock.add_child(_make_dock_tile("upgrades", "upgrade_pan", func():
		_open_info_card(_tr("تطوير المطبخ", "Kitchen Upgrades"), _tr("القدر المعدني الكبير ✓ مفعّل\nالصحفة الفخارية للنقع ✓ مفعّلة\nموقد ٤ عيون معدني ✓ مفعّل\nلوح التقطيع الخشبي الفاخر ✓ مفعّل", "Large Metal Pot ✓ Unlocked\nStoneware Sahfah Bowl ✓ Unlocked\n4-Burner Stove ✓ Unlocked\nOak Chef Cutting Board ✓ Unlocked"))
	))
	dock.add_child(_make_dock_tile("map", "world_map", func():
		_open_map_selector()
	))

	# Center Giant Golden "ابدأ الطهي!" CTA using Nano Banana glossy hero frame + play triangle + chef hat
	var hero_wrap := Control.new()
	hero_wrap.custom_minimum_size = Vector2(314, 96)
	hero_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock.add_child(hero_wrap)

	_hero_start_btn = Button.new()
	_hero_start_btn.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_hero_start_btn.offset_top = -84
	_hero_start_btn.offset_bottom = 0
	_style_plate_btn(_hero_start_btn, "res://assets/2d/lobby/frames/btn_hero_gold.png", 0, 0, 0, 0, Color("#FFFCEB"), 52, 6)
	_hero_start_btn.add_theme_color_override("font_outline_color", Color("#6B3305"))
	_hero_start_btn.add_theme_constant_override("outline_size", 4)
	_hero_start_btn.add_theme_font_size_override("font_size", 24)
	_hero_start_btn.pressed.connect(func():
		SoundSynth.play_ui_click()
		_set_menu_open(true)
	)
	hero_wrap.add_child(_hero_start_btn)

	var play_ico := TextureRect.new()
	play_ico.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	play_ico.offset_left = -64
	play_ico.offset_top = -12
	play_ico.offset_right = -28
	play_ico.offset_bottom = 24
	play_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	play_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	play_ico.texture = _load_tex("res://assets/2d/lobby/icon_play.png")
	play_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero_wrap.add_child(play_ico)

	var hat_ico := TextureRect.new()
	hat_ico.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	hat_ico.offset_left = -54
	hat_ico.offset_top = -4
	hat_ico.offset_right = 12
	hat_ico.offset_bottom = 52
	hat_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hat_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hat_ico.texture = _load_tex("res://assets/2d/lobby/chef_hat.png")
	hat_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero_wrap.add_child(hat_ico)

	# Right 3 blue tiles: Market Shop, Events (with !), Friends
	dock.add_child(_make_dock_tile("shop", "market_stall", func():
		_open_shop_info()
	))
	dock.add_child(_make_dock_tile("events", "events_lantern", func():
		_open_info_card(_tr("فعاليات الموسم", "Seasonal Events"), _tr("تحدي مائدة عدن وصنعاء!\nأنهِ وصفة الزربيان العدني في نمط تحدي الوقت بأقل من دقيقتين لنيل وسام الشيف الملكي.", "Aden & Sana'a Feast Challenge!\nComplete Adeni Zurbian in Chef Challenge mode cleanly under par time to win the Royal Chef Crest."))
	, true))
	dock.add_child(_make_dock_tile("friends", "friends_chefs", func():
		_open_achievements_info()
	))


func _build_recipe_mode_popup() -> void:
	# Dedicated full-screen coastal Map Page: keeps exact 16:9 aspect alignment so Stage 1 never drifts.
	_menu_overlay = Control.new()
	_menu_overlay.name = "MapFullPage"
	_menu_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu_overlay.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_menu_overlay.visible = false
	_modal_layer.add_child(_menu_overlay)

	var map_sea_backdrop := ColorRect.new()
	map_sea_backdrop.name = "MapBackdropFill"
	map_sea_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	map_sea_backdrop.color = Color("#184E68")
	map_sea_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_menu_overlay.add_child(map_sea_backdrop)

	var map_aspect := AspectRatioContainer.new()
	map_aspect.name = "MapAspectFrame"
	map_aspect.set_anchors_preset(Control.PRESET_FULL_RECT)
	map_aspect.ratio = 16.0 / 9.0
	map_aspect.stretch_mode = AspectRatioContainer.STRETCH_FIT
	map_aspect.layout_direction = Control.LAYOUT_DIRECTION_LTR
	map_aspect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_overlay.add_child(map_aspect)

	var map_img := TextureRect.new()
	map_img.name = "MapBackground"
	map_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map_img.stretch_mode = TextureRect.STRETCH_SCALE
	map_img.texture = _load_tex("res://assets/ui/map/yemen_map_bg.png")
	map_img.mouse_filter = Control.MOUSE_FILTER_STOP
	map_aspect.add_child(map_img)

	_map_stage1_btn = Button.new()
	_map_stage1_btn.name = "Stage1Btn"
	_map_stage1_btn.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_map_stage1_btn.anchor_left = 104.0 / 1280.0
	_map_stage1_btn.anchor_top = 644.0 / 720.0
	_map_stage1_btn.anchor_right = 208.0 / 1280.0
	_map_stage1_btn.anchor_bottom = 686.0 / 720.0
	_map_stage1_btn.offset_left = 0.0
	_map_stage1_btn.offset_top = 0.0
	_map_stage1_btn.offset_right = 0.0
	_map_stage1_btn.offset_bottom = 0.0
	_style_btn(_map_stage1_btn, Color("#F69D26"), Color("#7D3B08"), Color("#FFFCEB"), 4, 14, 10, 4)
	_map_stage1_btn.add_theme_font_size_override("font_size", 15)
	_map_stage1_btn.add_theme_color_override("font_outline_color", Color("#5B2404"))
	_map_stage1_btn.add_theme_constant_override("outline_size", 3)
	_map_stage1_btn.pressed.connect(func():
		_selected_recipe_id = "adeni_zurbian"
		_selected_mode = "guided"
		_on_start_pressed()
	)
	map_img.add_child(_map_stage1_btn)


func _unhandled_input(event: InputEvent) -> void:
	if _menu_overlay != null and _menu_overlay.visible and event is InputEventKey:
		var kev := event as InputEventKey
		if kev.pressed and not kev.echo and kev.keycode == KEY_ESCAPE:
			_set_menu_open(false)
			get_viewport().set_input_as_handled()


func _build_recipe_book_modal() -> void:
	_recipe_modal = RecipeBookScript.new()
	_recipe_modal.setup(_arabic_font)
	_recipe_modal.recipe_chosen.connect(func(r_id: String):
		_selected_recipe_id = r_id
		_refresh_ui()
		_on_start_pressed()
	)
	_modal_layer.add_child(_recipe_modal)


func _build_info_modal() -> void:
	_info_modal = Control.new()
	_info_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_info_modal.visible = false
	_modal_layer.add_child(_info_modal)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.08, 0.05, 0.02, 0.62)
	_info_modal.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_info_modal.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(460, 290)
	card.add_theme_stylebox_override("panel", _sb(Color("#F6ECD8"), 20, Color("#7A4E2D"), 4, 24, 20, 6))
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	card.add_child(vb)

	var rib := PanelContainer.new()
	rib.add_theme_stylebox_override("panel", _sb(Color("#C24E3A"), 10, Color("#8E3122"), 2, 12, 8, 4))
	vb.add_child(rib)
	_info_title_lbl = _make_lbl("", 18, Color("#FFF7E8"))
	rib.add_child(_info_title_lbl)

	_info_body_lbl = _make_lbl("", 14, Color("#4D2E18"))
	_info_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_info_body_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	vb.add_child(_info_body_lbl)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	vb.add_child(row)

	_info_action_btn = Button.new()
	_info_action_btn.custom_minimum_size = Vector2(150, 42)
	_style_btn(_info_action_btn, Color("#3C84AB"), Color("#245775"), Color("#FFFFFF"), 4)
	_info_action_btn.pressed.connect(func():
		SoundSynth.play_ui_click()
		_info_modal.visible = false
		_set_menu_open(true)
	)
	row.add_child(_info_action_btn)

	var close_b := Button.new()
	close_b.text = "إغلاق"
	close_b.name = "InfoCloseBtn"
	close_b.custom_minimum_size = Vector2(110, 42)
	_style_btn(close_b, Color("#7A4E2D"), Color("#4B2D16"), Color("#FFF7E8"), 4)
	close_b.pressed.connect(func():
		SoundSynth.play_ui_click()
		_info_modal.visible = false
	)
	row.add_child(close_b)


func _build_settings_modal() -> void:
	_settings_modal = Control.new()
	_settings_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings_modal.visible = false
	_modal_layer.add_child(_settings_modal)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.08, 0.05, 0.02, 0.62)
	_settings_modal.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings_modal.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(420, 320)
	card.add_theme_stylebox_override("panel", _sb(Color("#F6ECD8"), 20, Color("#7A4E2D"), 4, 24, 20, 6))
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var rib := PanelContainer.new()
	rib.add_theme_stylebox_override("panel", _sb(Color("#2E80C7"), 10, Color("#133D66"), 2, 12, 8, 4))
	vb.add_child(rib)
	var ttl := _make_lbl("الإعدادات", 18, Color("#FFF7E8"))
	ttl.name = "SettingsModalTitle"
	rib.add_child(ttl)

	for cfg in [
		{"key": "master_volume", "ar": "الصوت العام"},
		{"key": "foley_volume", "ar": "أصوات الطهي"},
		{"key": "ambience_volume", "ar": "أجواء الموقد"},
	]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		vb.add_child(row)
		var l := _make_lbl(String(cfg["ar"]), 13, Color("#4D2E18"), HORIZONTAL_ALIGNMENT_RIGHT)
		l.custom_minimum_size = Vector2(130, 0)
		row.add_child(l)
		var sl := HSlider.new()
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sl.min_value = 0.0
		sl.max_value = 1.0
		sl.step = 0.05
		var sk: String = String(cfg["key"])
		if is_instance_valid(GameManager):
			sl.value = float(GameManager.settings.get(sk, 0.85))
		sl.value_changed.connect(func(v: float):
			if is_instance_valid(GameManager):
				GameManager.update_setting(sk, v)
		)
		row.add_child(sl)

	var close_b := Button.new()
	close_b.text = "حفظ وإغلاق"
	close_b.custom_minimum_size = Vector2(0, 44)
	_style_btn(close_b, Color("#E19627"), Color("#70410D"), Color("#FFF7E4"), 4)
	close_b.pressed.connect(func():
		SoundSynth.play_ui_click()
		_settings_modal.visible = false
	)
	vb.add_child(close_b)


func _open_info_card(title: String, body: String) -> void:
	_info_title_lbl.text = title
	_info_body_lbl.text = body
	_info_action_btn.text = _tr("اختر وصفة الآن", "Pick Recipe")
	var cb := _info_modal.find_child("InfoCloseBtn", true, false) as Button
	if cb != null:
		cb.text = _tr("إغلاق", "Close")
	_info_modal.visible = true


func _open_shop_info() -> void:
	_open_info_card(_tr("متجر المكونات", "Culinary Market"), _tr("جميع المكونات الطازجة والبهارات العدنية جاهزة ومفتوحة لك مجاناً في دولاب المكونات داخل المطبخ!\nاضغط «اختر وصفة الآن» للبدء فوراً.", "All fresh produce, spices, lamb & saffron are unlocked and ready in your kitchen pantry!\nClick Pick Recipe to start cooking right away."))


func _open_map_selector() -> void:
	_set_menu_open(true)
	_refresh_ui()


func _open_achievements_info() -> void:
	var dishes: int = int(GameManager.progression.get("total_dishes_cooked", 0)) if is_instance_valid(GameManager) else 0
	var stars: int = 0
	for r_id: String in RecipeDB.RECIPE_ORDER:
		if r_id == "sandbox":
			continue
		if is_instance_valid(GameManager):
			stars += int(GameManager.get_recipe_record(r_id).get("stars", 0))
	_open_info_card(_tr("سجل الشيف والإنجازات", "Chef Records"), _tr("الأطباق المنجزة: %d\nإجمالي النجوم المكتسبة: %d / 12 ★\nاستمر في الطهي لرفع مستواك وفتح الأوسمة!", "Dishes Cooked: %d\nTotal Stars Earned: %d / 12 ★\nKeep cooking to level up your Chef rank!") % [dishes, stars])


func _set_menu_open(open: bool) -> void:
	if _menu_overlay != null:
		_menu_overlay.visible = open


func _refresh_ui() -> void:
	var dir: Control.LayoutDirection = Control.LAYOUT_DIRECTION_LTR if _is_en() else Control.LAYOUT_DIRECTION_RTL
	if _menu_overlay != null:
		_menu_overlay.layout_direction = Control.LAYOUT_DIRECTION_LTR
	if _info_modal != null:
		_info_modal.layout_direction = dir
	if _settings_modal != null:
		_settings_modal.layout_direction = dir

	var total_dishes: int = int(GameManager.progression.get("total_dishes_cooked", 0)) if is_instance_valid(GameManager) else 0
	var total_stars: int = 0
	for r_id: String in RecipeDB.STAGE_ORDER:
		if is_instance_valid(GameManager):
			total_stars += int(GameManager.get_recipe_record(r_id).get("stars", 0))

	var level: int = GameManager.get_chef_level() if is_instance_valid(GameManager) else 1
	var xp_total: int = GameManager.get_xp() if is_instance_valid(GameManager) else 0
	var xp_cur: int = xp_total % 350
	var xp_max: int = 350
	_level_lbl.text = _tr("المستوى %d" % level, "Level %d" % level)
	_xp_bar.value = clampf((float(xp_cur) / float(xp_max)) * 100.0, 8.0, 100.0)
	_xp_lbl.text = "%d / %d XP" % [xp_cur, xp_max]

	var coins: int = GameManager.get_coins() if is_instance_valid(GameManager) else 500
	var gems: int = GameManager.get_gems() if is_instance_valid(GameManager) else 100
	_coins_lbl.text = "%d" % coins
	_gems_lbl.text = "%d" % gems
	_energy_lbl.text = "100/100"

	var q1_cur: int = mini(total_dishes, 10)
	_q1_lbl.text = "%d/10" % q1_cur
	_q1_bar.value = (float(q1_cur) / 10.0) * 100.0
	var q2_cur: int = mini(total_stars, 30)
	_q2_lbl.text = "%d/30" % q2_cur
	_q2_bar.value = (float(q2_cur) / 30.0) * 100.0

	var sel_r: Dictionary = RecipeDB.get_recipe(_selected_recipe_id)
	_special_title.text = String(sel_r.get("name_en" if _is_en() else "name_ar", ""))
	_special_sub.text = _tr("المرحلة %d · %s" % [int(sel_r.get("stage_number", 1)), String(RecipeDB.get_restaurant(String(sel_r.get("restaurant_id", "aden"))).get("name_ar", ""))], "Stage %d" % int(sel_r.get("stage_number", 1)))
	_special_img.texture = _load_tex("res://assets/ui/recipes/%s" % String(sel_r.get("thumb", "adeni_zurbian.jpg")))

	var sp_btn := find_child("SpecialPickBtn", true, false) as Button
	if sp_btn != null:
		sp_btn.text = _tr("اختر الطبق", "Select Dish")
	var rew_btn := find_child("RewardsBtn", true, false) as Button
	if rew_btn != null:
		rew_btn.text = _tr("المكافآت", "Rewards")

	var dock_map := {
		"recipes": _tr("كتاب الوصفات", "Recipes"),
		"upgrades": _tr("تطوير المطبخ", "Upgrades"),
		"map": _tr("خريطة المطاعم", "Map"),
		"shop": _tr("المتجر", "Shop"),
		"events": _tr("الفعاليات", "Events"),
		"friends": _tr("الأصدقاء", "Friends"),
	}
	for k: String in dock_map.keys():
		var dl := find_child("DockLbl_" + k, true, false) as Label
		if dl != null:
			dl.text = dock_map[k]

	_hero_start_btn.text = _tr("ابدأ الطهي!", "Start Cooking!")
	_lang_btn.text = _tr("English", "العربية")
	if _map_stage1_btn != null:
		_map_stage1_btn.text = _tr("المرحلة ١", "Stage 1")


func _on_start_pressed() -> void:
	SoundSynth.play_ui_click()
	if is_instance_valid(GameManager):
		GameManager.select_recipe(_selected_recipe_id)
		GameManager.set_game_mode(_selected_mode)
	get_tree().change_scene_to_file("res://scenes/MainKitchen2D.tscn")
