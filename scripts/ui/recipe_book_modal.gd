class_name RecipeBookModal
extends Control
## Cozy Illustrated Chef's Recipe Book UI (Open Parchment & Leather Book)
## Features:
## - Left wooden clipboard with numbered recipe cards, dish thumbnails, stars & mastery %
## - Center parchment page with terracotta ribbon banner, star rating, description,
##   hand-painted dish plate illustration, and olive-green mastery progress bar
## - Right parchment page with 4-column illustrated Ingredients Grid, About metadata rows,
##   colorful bookmark tabs, and 3D-beveled "Cook Now!" button.

signal recipe_chosen(recipe_id: String)
signal book_closed()

var _font: Font = null
var _selected_recipe_id: String = "adeni_zurbian"
var _dish_tex_cache: Dictionary = {}
var _ing_icon_cache: Dictionary = {}

# Left clipboard
var _book_title_lbl: Label
var _unlocked_lbl: Label
var _list_vbox: VBoxContainer
var _card_buttons: Dictionary = {}

# Center page (dish showcase)
var _ribbon_lbl: Label
var _stars_lbl: Label
var _desc_lbl: Label
var _dish_art_rect: TextureRect
var _prof_title_lbl: Label
var _prof_bar: ProgressBar
var _prof_note_lbl: Label

# Right page (ingredients & metadata)
var _ing_hdr_lbl: Label
var _ing_grid: GridContainer
var _detail_scroll: ScrollContainer
var _detail_vbox: VBoxContainer
var _about_hdr_lbl: Label
var _about_box: PanelContainer
var _time_key_lbl: Label
var _time_val_lbl: Label
var _diff_key_lbl: Label
var _diff_val_lbl: Label
var _vessel_key_lbl: Label
var _vessel_val_lbl: Label
var _cook_btn: Button


func setup(arabic_font: Font) -> void:
	_font = arabic_font
	_build_book_ui()


func open_book(current_recipe_id: String = "") -> void:
	if not current_recipe_id.is_empty() and RecipeDB.RECIPES.has(current_recipe_id):
		_selected_recipe_id = current_recipe_id
	elif RecipeDB.RECIPE_ORDER.size() > 0:
		_selected_recipe_id = RecipeDB.RECIPE_ORDER[0]
	_refresh_all()
	visible = true


func _is_en() -> bool:
	return is_instance_valid(GameManager) and GameManager.language == "en"


func _tr(ar: String, en: String) -> String:
	return en if _is_en() else ar


func _sb(bg: Color, radius: int, border: Color = Color(0, 0, 0, 0), bw: int = 0, pad_h: int = 10, pad_v: int = 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	if bw > 0:
		s.border_color = border
		s.set_border_width_all(bw)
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
	if _font != null:
		l.add_theme_font_override("font", _font)
	return l


func _build_book_ui() -> void:
	name = "RecipeModal"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	# Warm dim backdrop
	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.08, 0.05, 0.03, 0.66)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	backdrop.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
			_close()
	)
	add_child(backdrop)

	# Centered book wrapper
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	# Outer wooden desk tray container
	var desk_panel := PanelContainer.new()
	desk_panel.custom_minimum_size = Vector2(980, 560)
	var desk_sb := _sb(Color("#5C3921"), 22, Color("#9F7043"), 3, 14, 14)
	desk_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	desk_sb.shadow_size = 18
	desk_sb.shadow_offset = Vector2(0, 8)
	desk_panel.add_theme_stylebox_override("panel", desk_sb)
	center.add_child(desk_panel)

	var main_hbox := HBoxContainer.new()
	main_hbox.add_theme_constant_override("separation", 12)
	desk_panel.add_child(main_hbox)

	# =========================================================
	# 1. LEFT WOODEN CLIPBOARD: RECIPE LIST
	# =========================================================
	var clip_panel := PanelContainer.new()
	clip_panel.custom_minimum_size = Vector2(278, 528)
	var clip_sb := _sb(Color("#DFC9A3"), 14, Color("#8B5E34"), 3, 10, 10)
	clip_panel.add_theme_stylebox_override("panel", clip_sb)
	main_hbox.add_child(clip_panel)

	var clip_vbox := VBoxContainer.new()
	clip_vbox.add_theme_constant_override("separation", 8)
	clip_panel.add_child(clip_vbox)

	# Header banner on clipboard
	var hdr_card := PanelContainer.new()
	var hdr_sb := _sb(Color("#F6ECD4"), 10, Color("#A97A4A"), 2, 10, 8)
	hdr_card.add_theme_stylebox_override("panel", hdr_sb)
	clip_vbox.add_child(hdr_card)

	var hdr_vb := VBoxContainer.new()
	hdr_vb.add_theme_constant_override("separation", 3)
	hdr_card.add_child(hdr_vb)

	_book_title_lbl = _make_lbl("كتاب وصفات الشيف", 18, Color("#4D2E18"), HORIZONTAL_ALIGNMENT_CENTER)
	hdr_vb.add_child(_book_title_lbl)

	var unlock_pill := PanelContainer.new()
	unlock_pill.add_theme_stylebox_override("panel", _sb(Color("#7D5231"), 8, Color("#56361D"), 1, 8, 3))
	hdr_vb.add_child(unlock_pill)
	_unlocked_lbl = _make_lbl("5 / 5 وصفات متاحة", 12, Color("#FFF4DE"), HORIZONTAL_ALIGNMENT_CENTER)
	unlock_pill.add_child(_unlocked_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	clip_vbox.add_child(scroll)

	_list_vbox = VBoxContainer.new()
	_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_vbox.add_theme_constant_override("separation", 7)
	scroll.add_child(_list_vbox)

	# =========================================================
	# 2. OPEN LEATHER-BOUND TWO-PAGE PARCHMENT BOOK
	# =========================================================
	var book_cover := PanelContainer.new()
	book_cover.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var cover_sb := _sb(Color("#543828"), 14, Color("#3A2418"), 3, 10, 10)
	cover_sb.border_width_bottom = 6
	book_cover.add_theme_stylebox_override("panel", cover_sb)
	main_hbox.add_child(book_cover)

	var pages_row := HBoxContainer.new()
	pages_row.add_theme_constant_override("separation", 0)
	book_cover.add_child(pages_row)

	# --- LEFT PAGE: DISH SHOWCASE ---
	var left_page := PanelContainer.new()
	left_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var lp_sb := _sb(Color("#F6ECD8"), 8, Color("#D1BC97"), 2, 18, 16)
	lp_sb.corner_radius_top_right = 2
	lp_sb.corner_radius_bottom_right = 2
	left_page.add_theme_stylebox_override("panel", lp_sb)
	pages_row.add_child(left_page)

	var lp_vb := VBoxContainer.new()
	lp_vb.add_theme_constant_override("separation", 8)
	left_page.add_child(lp_vb)

	# Terracotta Ribbon Banner
	var ribbon := PanelContainer.new()
	var rib_sb := _sb(Color("#C24E3A"), 8, Color("#8E3122"), 2, 14, 8)
	rib_sb.border_width_bottom = 4
	ribbon.add_theme_stylebox_override("panel", rib_sb)
	lp_vb.add_child(ribbon)
	_ribbon_lbl = _make_lbl("الزربيان العدني باللحم", 18, Color("#FFF7E8"), HORIZONTAL_ALIGNMENT_CENTER)
	ribbon.add_child(_ribbon_lbl)

	_stars_lbl = _make_lbl("★★★", 20, Color("#E3A325"), HORIZONTAL_ALIGNMENT_CENTER)
	lp_vb.add_child(_stars_lbl)

	_desc_lbl = _make_lbl("", 13, Color("#563C28"), HORIZONTAL_ALIGNMENT_CENTER)
	_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc_lbl.custom_minimum_size = Vector2(260, 44)
	lp_vb.add_child(_desc_lbl)

	# Dish Illustration Frame
	var plate_center := CenterContainer.new()
	plate_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lp_vb.add_child(plate_center)

	var plate_frame := PanelContainer.new()
	plate_frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var pf_sb := _sb(Color("#F6ECD8"), 102, Color("#DECAA6"), 3, 2, 2)
	pf_sb.shadow_color = Color(0.28, 0.18, 0.09, 0.22)
	pf_sb.shadow_size = 10
	pf_sb.shadow_offset = Vector2(0, 4)
	plate_frame.add_theme_stylebox_override("panel", pf_sb)
	plate_center.add_child(plate_frame)

	_dish_art_rect = TextureRect.new()
	_dish_art_rect.custom_minimum_size = Vector2(198, 198)
	_dish_art_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_dish_art_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	plate_frame.add_child(_dish_art_rect)

	# Bottom Proficiency Box
	var prof_box := PanelContainer.new()
	prof_box.add_theme_stylebox_override("panel", _sb(Color("#EFE2C6"), 10, Color("#D2BA90"), 2, 12, 8))
	lp_vb.add_child(prof_box)

	var prof_vb := VBoxContainer.new()
	prof_vb.add_theme_constant_override("separation", 4)
	prof_box.add_child(prof_vb)

	_prof_title_lbl = _make_lbl("مستوى الإتقان", 12, Color("#5A3E28"))
	prof_vb.add_child(_prof_title_lbl)

	_prof_bar = ProgressBar.new()
	_prof_bar.min_value = 0.0
	_prof_bar.max_value = 100.0
	_prof_bar.value = 0.0
	_prof_bar.show_percentage = true
	_prof_bar.custom_minimum_size = Vector2(0, 18)
	_prof_bar.add_theme_stylebox_override("background", _sb(Color("#DDD0B3"), 7, Color("#BEA882"), 1, 0, 0))
	_prof_bar.add_theme_stylebox_override("fill", _sb(Color("#7BA644"), 7, Color("#577A2B"), 1, 0, 0))
	_prof_bar.add_theme_color_override("font_color", Color("#FFFFFF"))
	_prof_bar.add_theme_font_size_override("font_size", 11)
	prof_vb.add_child(_prof_bar)

	_prof_note_lbl = _make_lbl("", 11, Color("#73563C"))
	prof_vb.add_child(_prof_note_lbl)

	# --- CENTER BOOK SPINE CREASE ---
	var spine := ColorRect.new()
	spine.custom_minimum_size = Vector2(8, 0)
	spine.color = Color("#C2AC88")
	pages_row.add_child(spine)

	# --- RIGHT PAGE: INGREDIENTS + ABOUT + COOK NOW BUTTON ---
	var right_page := PanelContainer.new()
	right_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var rp_sb := _sb(Color("#F6ECD8"), 8, Color("#D1BC97"), 2, 18, 16)
	rp_sb.corner_radius_top_left = 2
	rp_sb.corner_radius_bottom_left = 2
	right_page.add_theme_stylebox_override("panel", rp_sb)
	pages_row.add_child(right_page)

	var rp_vb := VBoxContainer.new()
	rp_vb.add_theme_constant_override("separation", 10)
	right_page.add_child(rp_vb)

	# Top row: Ingredients header + Close button
	var rp_top := HBoxContainer.new()
	rp_vb.add_child(rp_top)

	_ing_hdr_lbl = _make_lbl("المكونات المطلوبة", 16, Color("#563822"), HORIZONTAL_ALIGNMENT_CENTER)
	_ing_hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rp_top.add_child(_ing_hdr_lbl)

	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(32, 32)
	var cb_n := _sb(Color("#8E5734"), 16, Color("#E5C794"), 2, 0, 0)
	var cb_h := _sb(Color("#B64B37"), 16, Color("#FFF0D0"), 2, 0, 0)
	close_btn.add_theme_stylebox_override("normal", cb_n)
	close_btn.add_theme_stylebox_override("hover", cb_h)
	close_btn.add_theme_stylebox_override("pressed", cb_h)
	close_btn.add_theme_color_override("font_color", Color("#FFF8EA"))
	close_btn.add_theme_font_size_override("font_size", 14)
	close_btn.pressed.connect(_close)
	rp_top.add_child(close_btn)

	# Ingredients / full recipe container
	var ing_panel := PanelContainer.new()
	ing_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ing_panel.add_theme_stylebox_override("panel", _sb(Color("#EFE2C6"), 10, Color("#D4BE96"), 2, 10, 10))
	rp_vb.add_child(ing_panel)

	var ing_panel_vb := VBoxContainer.new()
	ing_panel_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ing_panel_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ing_panel_vb.add_theme_constant_override("separation", 6)
	ing_panel.add_child(ing_panel_vb)

	_ing_grid = GridContainer.new()
	_ing_grid.columns = 4
	_ing_grid.add_theme_constant_override("h_separation", 8)
	_ing_grid.add_theme_constant_override("v_separation", 8)
	ing_panel_vb.add_child(_ing_grid)

	_detail_scroll = ScrollContainer.new()
	_detail_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_detail_scroll.visible = false
	ing_panel_vb.add_child(_detail_scroll)

	_detail_vbox = VBoxContainer.new()
	_detail_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_vbox.add_theme_constant_override("separation", 6)
	_detail_scroll.add_child(_detail_vbox)

	# About divider
	_about_hdr_lbl = _make_lbl("عن الوصفة", 15, Color("#563822"), HORIZONTAL_ALIGNMENT_CENTER)
	rp_vb.add_child(_about_hdr_lbl)

	_about_box = PanelContainer.new()
	_about_box.add_theme_stylebox_override("panel", _sb(Color("#EFE2C6"), 10, Color("#D4BE96"), 2, 12, 8))
	rp_vb.add_child(_about_box)

	var about_vb := VBoxContainer.new()
	about_vb.add_theme_constant_override("separation", 6)
	_about_box.add_child(about_vb)

	var r1 := _make_meta_row()
	_time_key_lbl = r1[0]; _time_val_lbl = r1[1]
	about_vb.add_child(r1[2])

	var r2 := _make_meta_row()
	_diff_key_lbl = r2[0]; _diff_val_lbl = r2[1]
	about_vb.add_child(r2[2])

	var r3 := _make_meta_row()
	_vessel_key_lbl = r3[0]; _vessel_val_lbl = r3[1]
	about_vb.add_child(r3[2])

	# Prominent 3D-Beveled "Cook Now!" Button
	_cook_btn = Button.new()
	_cook_btn.custom_minimum_size = Vector2(0, 48)
	var cook_n := _sb(Color("#3C84AB"), 12, Color("#245775"), 2, 16, 10)
	cook_n.border_width_bottom = 5
	var cook_h := _sb(Color("#4B9AC4"), 12, Color("#245775"), 2, 16, 10)
	cook_h.border_width_bottom = 5
	var cook_p := _sb(Color("#2D6B8D"), 12, Color("#1C455E"), 2, 16, 10)
	cook_p.border_width_bottom = 2
	_cook_btn.add_theme_stylebox_override("normal", cook_n)
	_cook_btn.add_theme_stylebox_override("hover", cook_h)
	_cook_btn.add_theme_stylebox_override("pressed", cook_p)
	_cook_btn.add_theme_color_override("font_color", Color("#FFFFFF"))
	_cook_btn.add_theme_font_size_override("font_size", 17)
	if _font != null:
		_cook_btn.add_theme_font_override("font", _font)
	_cook_btn.pressed.connect(func():
		SoundSynth.play_ui_click()
		visible = false
		recipe_chosen.emit(_selected_recipe_id)
	)
	rp_vb.add_child(_cook_btn)

	# =========================================================
	# 3. RIGHT-EDGE COLORFUL BOOKMARK TABS (Visual craft detail)
	# =========================================================
	var tabs_vb := VBoxContainer.new()
	tabs_vb.add_theme_constant_override("separation", 8)
	tabs_vb.alignment = BoxContainer.ALIGNMENT_BEGIN
	main_hbox.add_child(tabs_vb)

	var tab_spacer := Control.new()
	tab_spacer.custom_minimum_size = Vector2(0, 32)
	tabs_vb.add_child(tab_spacer)

	for tab_col: Color in [Color("#C95940"), Color("#E2AE3F"), Color("#5493B5"), Color("#89669C")]:
		var tab := Panel.new()
		tab.custom_minimum_size = Vector2(22, 46)
		var tsb := _sb(tab_col, 6, tab_col.darkened(0.28), 2, 0, 0)
		tsb.corner_radius_top_left = 0
		tsb.corner_radius_bottom_left = 0
		tab.add_theme_stylebox_override("panel", tsb)
		tabs_vb.add_child(tab)


func _make_meta_row() -> Array:
	var hb := HBoxContainer.new()
	var k := _make_lbl("", 13, Color("#6C5038"))
	k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := _make_lbl("", 13, Color("#3E2614"), HORIZONTAL_ALIGNMENT_RIGHT)
	hb.add_child(k)
	hb.add_child(v)
	return [k, v, hb]


func _close() -> void:
	SoundSynth.play_ui_click()
	visible = false
	book_closed.emit()


func _refresh_all() -> void:
	_book_title_lbl.text = _tr("كتاب وصفات الشيف", "Chef's Recipe Book")
	var total_r: int = RecipeDB.RECIPE_ORDER.size()
	_unlocked_lbl.text = _tr("%d / %d وصفات مفتوحة" % [total_r, total_r], "%d / %d Recipes Unlocked" % [total_r, total_r])
	_ing_hdr_lbl.text = _tr("المكونات المطلوبة", "Ingredients Required")
	_about_hdr_lbl.text = _tr("عن الوصفة", "About")
	_time_key_lbl.text = _tr("وقت الطهي", "Cooking Time")
	_diff_key_lbl.text = _tr("الصعوبة", "Difficulty")
	_vessel_key_lbl.text = _tr("إناء الطهي", "Cookware")
	_cook_btn.text = _tr("ابدأ الطهي الآن!", "Cook Now!")

	_rebuild_recipe_cards()
	_populate_selected_recipe()


func _rebuild_recipe_cards() -> void:
	for c in _list_vbox.get_children():
		c.queue_free()
	_card_buttons.clear()

	for i in range(RecipeDB.RECIPE_ORDER.size()):
		var r_id: String = RecipeDB.RECIPE_ORDER[i]
		var r: Dictionary = RecipeDB.get_recipe(r_id)
		var rec: Dictionary = GameManager.get_recipe_record(r_id) if is_instance_valid(GameManager) else {}
		var stars: int = int(rec.get("stars", 0))
		var best_score: int = int(rec.get("best_score", 0))
		var is_sel: bool = (r_id == _selected_recipe_id)

		var card := Button.new()
		card.custom_minimum_size = Vector2(0, 68)
		card.clip_contents = true
		var c_bg: Color = Color("#FFF9EB") if is_sel else Color("#F1E4C8")
		var c_bd: Color = Color("#D6922B") if is_sel else Color("#BFA47A")
		var c_bw: int = 3 if is_sel else 2
		var cn := _sb(c_bg, 10, c_bd, c_bw, 8, 6)
		var ch := _sb(Color("#FFF7E4"), 10, Color("#D6922B"), 2, 8, 6)
		card.add_theme_stylebox_override("normal", cn)
		card.add_theme_stylebox_override("hover", ch)
		card.add_theme_stylebox_override("pressed", ch)
		card.add_theme_stylebox_override("focus", cn)

		var card_pad := MarginContainer.new()
		card_pad.set_anchors_preset(Control.PRESET_FULL_RECT)
		card_pad.add_theme_constant_override("margin_left", 10)
		card_pad.add_theme_constant_override("margin_right", 10)
		card_pad.add_theme_constant_override("margin_top", 6)
		card_pad.add_theme_constant_override("margin_bottom", 6)
		card_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(card_pad)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_pad.add_child(row)

		# Small numbered badge
		var num_badge := PanelContainer.new()
		num_badge.custom_minimum_size = Vector2(22, 22)
		num_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		num_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		num_badge.add_theme_stylebox_override("panel", _sb(Color("#C25B3C"), 6, Color("#8D3C25"), 1, 4, 2))
		var nl := _make_lbl(str(i + 1), 11, Color("#FFF8EB"), HORIZONTAL_ALIGNMENT_CENTER)
		nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		num_badge.add_child(nl)
		row.add_child(num_badge)

		# Dish thumbnail
		var thumb := TextureRect.new()
		thumb.custom_minimum_size = Vector2(48, 48)
		thumb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		thumb.texture = _get_dish_texture(r_id)
		thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(thumb)

		# Name + Stars + %
		var info_vb := VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		info_vb.add_theme_constant_override("separation", 2)
		info_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(info_vb)

		var name_lbl := _make_lbl(String(r.get("name_en" if _is_en() else "name_ar", r_id)), 13, Color("#462B16"))
		name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info_vb.add_child(name_lbl)

		var sub_row := HBoxContainer.new()
		sub_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info_vb.add_child(sub_row)

		var st_str: String = ("★".repeat(stars) + "☆".repeat(3 - stars)) if r_id != "sandbox" else "∞"
		var st_lbl := _make_lbl(st_str, 13, Color("#DF9F24"))
		st_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		st_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sub_row.add_child(st_lbl)

		var pct_lbl := _make_lbl("%d%%" % best_score if r_id != "sandbox" else _tr("حر", "Free"), 11, Color("#7A6147"))
		pct_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sub_row.add_child(pct_lbl)

		card.pressed.connect(func():
			SoundSynth.play_ui_click()
			_selected_recipe_id = r_id
			_rebuild_recipe_cards()
			_populate_selected_recipe()
		)
		_list_vbox.add_child(card)
		_card_buttons[r_id] = card


func _populate_selected_recipe() -> void:
	var r: Dictionary = RecipeDB.get_recipe(_selected_recipe_id)
	var rec: Dictionary = GameManager.get_recipe_record(_selected_recipe_id) if is_instance_valid(GameManager) else {}
	var stars: int = int(rec.get("stars", 0))
	var best_score: int = int(rec.get("best_score", 0))

	_ribbon_lbl.text = String(r.get("name_en" if _is_en() else "name_ar", _selected_recipe_id))
	_stars_lbl.text = ("★".repeat(stars) + "☆".repeat(3 - stars)) if _selected_recipe_id != "sandbox" else "★ ★ ★"
	_desc_lbl.text = String(r.get("desc_en" if _is_en() else "desc_ar", ""))
	_dish_art_rect.texture = _get_dish_texture(_selected_recipe_id)

	_prof_title_lbl.text = _tr("مستوى الإتقان", "Proficiency")
	_prof_bar.value = float(best_score) if _selected_recipe_id != "sandbox" else 100.0
	if _selected_recipe_id == "sandbox":
		_prof_note_lbl.text = _tr("مختبر حر — جرّب جميع المكونات والأواني بحرية!", "Free Kitchen — experiment with any ingredients!")
	elif stars >= 3:
		_prof_note_lbl.text = _tr("ممتاز! لقد أتقنت هذه الوصفة باحترافية الشيف.", "Perfect! You've mastered this recipe.")
	elif stars > 0:
		_prof_note_lbl.text = _tr("عمل رائع! أضف البهارات والوقت المثالي لـ 3 نجوم.", "Great job! Add spices & watch timing for 3 stars.")
	else:
		_prof_note_lbl.text = _tr("لم تُطهَ بعد — اضغط ابدأ الطهي لتجربتها!", "Not cooked yet — press Cook Now to begin!")

	# About metadata
	var par_s: int = int(round(float(r.get("par_time_s", 140.0))))
	if _selected_recipe_id == "sandbox":
		_time_val_lbl.text = _tr("مفتوح", "Unlimited")
	else:
		_time_val_lbl.text = _tr("%d د %02d ث" % [par_s / 60, par_s % 60], "%dm %02ds" % [par_s / 60, par_s % 60])
	_diff_val_lbl.text = String(r.get("difficulty_en" if _is_en() else "difficulty_ar", ""))
	var pv_id: String = String(r.get("primary_vessel", "brass-pot-large"))
	var pv_spec: Dictionary = RecipeDB.EQUIPMENT_SPECS.get(pv_id, {})
	_vessel_val_lbl.text = String(pv_spec.get("name_en" if _is_en() else "name_ar", pv_id))

	# Populate 4-column ingredients grid or full traditional recipe view
	for c in _ing_grid.get_children():
		c.queue_free()
	for c in _detail_vbox.get_children():
		c.queue_free()

	var full_recipe: Dictionary = r.get("full_recipe", {})
	var has_full: bool = not full_recipe.is_empty()
	_ing_grid.visible = not has_full
	_detail_scroll.visible = has_full
	_about_hdr_lbl.visible = not has_full
	_about_box.visible = not has_full

	if has_full:
		_ing_hdr_lbl.text = _tr("المقادير وطريقة التحضير بالتفصيل", "Full Ingredients & Preparation")
		_populate_full_recipe_view(full_recipe)
		_detail_scroll.scroll_vertical = 0
		return

	_ing_hdr_lbl.text = _tr("المكونات المطلوبة", "Ingredients Required")

	var all_ings: Array[String] = []
	for ing_id in r.get("score_ingredients", []):
		all_ings.append(String(ing_id))
	for sp_id in r.get("bonus_spices", []):
		var sid := String(sp_id)
		if sid not in all_ings:
			all_ings.append(sid)
	if all_ings.is_empty():
		all_ings = ["basmati-rice", "yellow-onion", "tomato", "lamb-chunks", "potato", "garlic", "zurbian-spices", "saffron"]

	for ing_id: String in all_ings:
		var spec: Dictionary = RecipeDB.INGREDIENTS.get(ing_id, {})
		var col: Color = spec.get("color", Color("#C9975B"))
		var ing_name: String = String(spec.get("name_en" if _is_en() else "name_ar", ing_id))

		var tile := PanelContainer.new()
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.add_theme_stylebox_override("panel", _sb(Color("#F9F1DF"), 8, Color("#D8C39C"), 1, 4, 6))
		_ing_grid.add_child(tile)

		var tvb := VBoxContainer.new()
		tvb.alignment = BoxContainer.ALIGNMENT_CENTER
		tvb.add_theme_constant_override("separation", 3)
		tile.add_child(tvb)

		var icon_rect := TextureRect.new()
		icon_rect.custom_minimum_size = Vector2(36, 36)
		icon_rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.texture = _get_ingredient_icon(ing_id, col)
		tvb.add_child(icon_rect)

		var nl := _make_lbl(ing_name, 10, Color("#4E3521"), HORIZONTAL_ALIGNMENT_CENTER)
		nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tvb.add_child(nl)


func _make_detail_lbl(txt: String, sz: int, col: Color, align_override: int = -1) -> Label:
	var en: bool = _is_en()
	var align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT if en else HORIZONTAL_ALIGNMENT_RIGHT
	if align_override >= 0:
		align = align_override as HorizontalAlignment
	var l := _make_lbl(txt, sz, col, align)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(10, 0)
	l.text_direction = Control.TEXT_DIRECTION_LTR if en else Control.TEXT_DIRECTION_RTL
	return l


func _add_detail_section_banner(title_txt: String) -> void:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", _sb(Color("#C24E3A"), 6, Color("#8E3122"), 1, 10, 4))
	p.add_child(_make_detail_lbl(title_txt, 13, Color("#FFF7E8"), HORIZONTAL_ALIGNMENT_CENTER))
	_detail_vbox.add_child(p)


func _add_detail_card(bg: Color, border: Color) -> VBoxContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _sb(bg, 8, border, 1, 10, 7))
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 4)
	card.add_child(vb)
	_detail_vbox.add_child(card)
	return vb


func _populate_full_recipe_view(full_recipe: Dictionary) -> void:
	var en: bool = _is_en()
	_detail_vbox.layout_direction = Control.LAYOUT_DIRECTION_LTR if en else Control.LAYOUT_DIRECTION_RTL

	# Recipe Info
	var info_list: Array = full_recipe.get("info", [])
	if not info_list.is_empty():
		_add_detail_section_banner(_tr("معلومات الوصفة", "Recipe Information"))
		var info_vb := _add_detail_card(Color("#F9F1DF"), Color("#D8C39C"))
		for row in info_list:
			var k: String = String(row.get("key_en" if en else "key_ar", ""))
			var v: String = String(row.get("val_en" if en else "val_ar", ""))
			info_vb.add_child(_make_detail_lbl("%s: %s" % [k, v], 12, Color("#462B16")))

	# Section 1: Ingredients
	var ing_groups: Array = full_recipe.get("ingredient_groups", [])
	if not ing_groups.is_empty():
		_add_detail_section_banner(_tr("أولاً: المكونات", "1. Ingredients"))
		for grp in ing_groups:
			var grp_vb := _add_detail_card(Color("#F9F1DF"), Color("#D8C39C"))
			var g_title: String = String(grp.get("title_en" if en else "title_ar", ""))
			grp_vb.add_child(_make_detail_lbl(g_title, 13, Color("#8E3122")))
			var items: Array = grp.get("items_en" if en else "items_ar", [])
			for item_txt in items:
				grp_vb.add_child(_make_detail_lbl("• %s" % String(item_txt), 11, Color("#4E3521")))

	# Section 2: Detailed Preparation Phases
	var phases: Array = full_recipe.get("preparation_phases", [])
	if not phases.is_empty():
		_add_detail_section_banner(_tr("ثانياً: طريقة التحضير بالتفصيل", "2. Detailed Preparation"))
		for ph in phases:
			var ph_vb := _add_detail_card(Color("#F9F1DF"), Color("#D8C39C"))
			var p_title: String = String(ph.get("title_en" if en else "title_ar", ""))
			ph_vb.add_child(_make_detail_lbl(p_title, 13, Color("#8E3122")))
			var steps: Array = ph.get("steps_en" if en else "steps_ar", [])
			for s_idx in range(steps.size()):
				ph_vb.add_child(_make_detail_lbl("%d. %s" % [s_idx + 1, String(steps[s_idx])], 11, Color("#4E3521")))
			var note_txt: String = String(ph.get("note_en" if en else "note_ar", ""))
			if not note_txt.is_empty():
				var note_box := PanelContainer.new()
				note_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				note_box.add_theme_stylebox_override("panel", _sb(Color("#F4E4BC"), 6, Color("#C9963A"), 1, 8, 5))
				note_box.add_child(_make_detail_lbl(note_txt, 11, Color("#5E3A12")))
				ph_vb.add_child(note_box)
			var warn_txt: String = String(ph.get("warning_en" if en else "warning_ar", ""))
			if not warn_txt.is_empty():
				var warn_box := PanelContainer.new()
				warn_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				warn_box.add_theme_stylebox_override("panel", _sb(Color("#F8DDD4"), 6, Color("#B9442E"), 1, 8, 5))
				warn_box.add_child(_make_detail_lbl(warn_txt, 11, Color("#7A2214")))
				ph_vb.add_child(warn_box)

	# Section 3: Serving
	var serving_steps: Array = full_recipe.get("serving_steps_en" if en else "serving_steps_ar", [])
	if not serving_steps.is_empty():
		_add_detail_section_banner(_tr("ثالثاً: التقديم", "3. Serving"))
		var srv_vb := _add_detail_card(Color("#F9F1DF"), Color("#D8C39C"))
		for s_idx in range(serving_steps.size()):
			srv_vb.add_child(_make_detail_lbl("%d. %s" % [s_idx + 1, String(serving_steps[s_idx])], 11, Color("#4E3521")))

	# Section 4: Success Secrets
	var secrets: Array = full_recipe.get("success_secrets_en" if en else "success_secrets_ar", [])
	if not secrets.is_empty():
		_add_detail_section_banner(_tr("رابعاً: أسرار نجاح الزربيان العدني", "4. Secrets to Authentic Adeni Zurbian"))
		var sec_vb := _add_detail_card(Color("#F4E8CC"), Color("#C9A564"))
		for sec_txt in secrets:
			sec_vb.add_child(_make_detail_lbl("• %s" % String(sec_txt), 11, Color("#4A301A")))

	# Section 5: Sources
	var sources: Array = full_recipe.get("sources_en" if en else "sources_ar", [])
	if not sources.is_empty():
		_add_detail_section_banner(_tr("خامساً: المصدر", "5. Sources"))
		var src_vb := _add_detail_card(Color("#F9F1DF"), Color("#D8C39C"))
		for src_txt in sources:
			src_vb.add_child(_make_detail_lbl(String(src_txt), 10, Color("#5A422D")))


func _get_dish_texture(recipe_id: String) -> Texture2D:
	if _dish_tex_cache.has(recipe_id):
		return _dish_tex_cache[recipe_id]
	var tex: Texture2D = null
	for ext: String in ["jpg", "png"]:
		var res_path := "res://assets/ui/recipes/%s.%s" % [recipe_id, ext]
		if ResourceLoader.exists(res_path):
			tex = ResourceLoader.load(res_path) as Texture2D
			if tex != null:
				break
		var abs_path := ProjectSettings.globalize_path(res_path)
		if FileAccess.file_exists(abs_path):
			var img := Image.load_from_file(abs_path)
			if img != null and not img.is_empty():
				tex = ImageTexture.create_from_image(img)
				break
	if tex == null:
		tex = _make_fallback_dish_icon(recipe_id)
	_dish_tex_cache[recipe_id] = tex
	return tex


func _make_fallback_dish_icon(recipe_id: String) -> ImageTexture:
	var sz: int = 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var center := Vector2(sz * 0.5, sz * 0.5)
	var fill_col := Color("#D99638") if recipe_id == "adeni_zurbian" else (Color("#B4472B") if recipe_id == "yemeni_saltah" else Color("#C88A3B"))
	for y in range(sz):
		for x in range(sz):
			var d: float = Vector2(x, y).distance_to(center)
			if d <= 56.0:
				var c := Color("#FAF4E8") if d > 44.0 else fill_col.lerp(fill_col.lightened(0.25), clampf(1.0 - d / 44.0, 0.0, 1.0))
				img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


func _get_ingredient_icon(ing_id: String, base_col: Color) -> ImageTexture:
	if _ing_icon_cache.has(ing_id):
		return _ing_icon_cache[ing_id]
	var sz: int = 48
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := Vector2(24.0, 25.0)
	for y in range(sz):
		for x in range(sz):
			var p := Vector2(float(x), float(y))
			var d: float = p.distance_to(c)
			if d <= 17.5:
				var shade: float = clampf(1.0 - (p.distance_to(Vector2(18.0, 18.0)) / 24.0), 0.0, 1.0)
				var pix := base_col.darkened(0.18).lerp(base_col.lightened(0.26), shade)
				if d > 15.5:
					pix = base_col.darkened(0.35)
				img.set_pixel(x, y, pix)
			# Tiny green leaf / stem accent for produce
			if ing_id in ["tomato", "yellow-onion", "lemon", "garlic"] and y >= 4 and y <= 10 and absf(float(x) - 24.0) <= 3.5:
				img.set_pixel(x, y, Color("#4D8E34"))
	var tex := ImageTexture.create_from_image(img)
	_ing_icon_cache[ing_id] = tex
	return tex
