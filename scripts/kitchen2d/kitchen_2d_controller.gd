class_name Kitchen2DController
extends Node2D
## Complete Cozy Hand-Painted 2D Kitchen Gameplay Controller for MATBAKH.
## Unifies all 4 interactive culinary stations (Sink & Faucet, Cutting Board,
## Gas Stove & Brass Pot, Serving Platter) on a crisp 1280x720 canvas with
## tactile drag-and-drop, top-down 2D knife chopping, live pouring, simmering
## steam/bubbles, and full integration with RecipeDB, ThermalModel, SimBus, & SoundSynth.

const ItemScript := preload("res://scripts/kitchen2d/kitchen_2d_item.gd")
const Effects := preload("res://scripts/kitchen2d/kitchen_2d_effects.gd")
const BurnerScript := preload("res://scripts/kitchen2d/stove_burner_2d.gd")
const PourStreamScript := preload("res://scripts/kitchen2d/pour_stream_2d.gd")
const LiquidFXScript := preload("res://scripts/kitchen2d/liquid_surface_fx_2d.gd")
const StrainerDrainFXScript := preload("res://scripts/kitchen2d/strainer_drain_fx_2d.gd")

const SINK_RECT := Rect2(850, 490, 395, 130)
const FAUCET_RECT := Rect2(975, 345, 115, 165)
const FAUCET_NOZZLE := Vector2(1048, 419)
const SINK_DRAIN := Vector2(1048, 592)
const SAHFAH_HOME := Vector2(1048, 565)
const BOARD_RECT := Rect2(520, 505, 330, 120)
const BOARD_CENTER := Vector2(675, 562)
const POT_HOME := Vector2(376, 488)
const BURNER_LEFT_POS := Vector2(215, 488)
const SERVE_POS := Vector2(1206, 598)

const INGREDIENT_SPECS := {
	"water": {"ar": "كوب ماء (250 مل)", "en": "Water Cup (250ml)", "kind": "ingredient", "raw": "water_cup", "sliced": "", "px": 94.0},
	"basmati-rice": {"ar": "أرز بسمتي", "en": "Basmati Rice", "kind": "ingredient", "raw": "rice_bowl", "sliced": "", "px": 106.0},
	"yellow-onion": {"ar": "بصل أصفر", "en": "Yellow Onion", "kind": "ingredient", "raw": "onion_raw", "sliced": "onion_sliced", "px": 78.0},
	"lamb-chunks": {"ar": "قطع لحم الضأن", "en": "Lamb Chunks", "kind": "ingredient", "raw": "lamb_raw", "sliced": "lamb_chopped", "px": 108.0},
	"tomato": {"ar": "طماطم طازجة", "en": "Tomato", "kind": "ingredient", "raw": "tomato_raw", "sliced": "tomato_sliced", "px": 78.0},
	"potato": {"ar": "بطاطس مقشرة", "en": "Potato", "kind": "ingredient", "raw": "potato_raw", "sliced": "potato_sliced", "px": 84.0},
	"garlic": {"ar": "ثوم طازج", "en": "Garlic", "kind": "ingredient", "raw": "garlic_raw", "sliced": "garlic_minced", "px": 72.0},
	"fresh-ginger": {"ar": "زنجبيل طازج", "en": "Fresh Ginger", "kind": "ingredient", "raw": "ginger_raw", "sliced": "ginger_minced", "px": 74.0},
	"lemon": {"ar": "ليمون طازج", "en": "Lemon", "kind": "ingredient", "raw": "lemon_raw", "sliced": "lemon_sliced", "px": 76.0},
	"green-chili": {"ar": "فلفل أخضر حار", "en": "Green Chili", "kind": "ingredient", "raw": "chili_raw", "sliced": "chili_sliced", "px": 76.0},
	"zurbian-spices": {"ar": "ملعقة بهارات زربيان", "en": "Zurbian Spice Spoon", "kind": "spice", "raw": "spoon_zurbian", "sliced": "", "px": 88.0},
	"turmeric-cardamom": {"ar": "ملعقة كركم وهيل", "en": "Turmeric & Cardamom Spoon", "kind": "spice", "raw": "spoon_turmeric", "sliced": "", "px": 88.0},
	"saffron": {"ar": "ملعقة زعفران منقوع", "en": "Saffron Spoon", "kind": "spice", "raw": "spoon_saffron", "sliced": "", "px": 88.0},
	"cooking-oil": {"ar": "ملعقة زيت طبخ", "en": "Cooking Oil Spoon", "kind": "spice", "raw": "spoon_oil", "sliced": "", "px": 88.0},
	"ghee": {"ar": "ملعقة سمن بلدي", "en": "Yemeni Ghee Spoon", "kind": "spice", "raw": "spoon_ghee", "sliced": "", "px": 88.0},
}

var _bg_sprite: Sprite2D
var _tex_cache: Dictionary = {}
var _items: Array = []
var _spawn_counter: int = 0

var _grabbed: Node2D = null
var _hovered: Node2D = null
var _grab_offset: Vector2 = Vector2.ZERO
var _grab_start_pos: Vector2 = Vector2.ZERO

# Faucet & sink state (never auto-opens; player toggles manually)
var _faucet_on: bool = false
var _faucet_stream: Node2D = null
var _faucet_splash_cd: float = 0.0

# Knife top-down chop animation
var _chop_timer: float = 0.0
var _last_knife_pos: Vector2 = Vector2.ZERO
var _knife_swipe_accum: float = 0.0

# Pouring & stirring state
var _pour_stream: Node2D = null
var _pour_splash_cd: float = 0.0
var _last_stir_pos: Vector2 = Vector2.ZERO
var _stir_sfx_cd: float = 0.0
var _stir_swirl_vel: float = 0.0
var _rice_trickle_cd: float = 0.0

# Sahfah soaking bowl ("صحفة النقع") driven by pixel-accurate shader cavity & rice sprite
var _sahfah_item: Node2D = null
var _sahfah_fill_sprite: Sprite2D = null
var _sahfah_mat: ShaderMaterial = null
var _sahfah_status_lbl: Label = null
var _sahfah_has_rice: bool = false
var _sahfah_rice_fill: float = 0.0
var _sahfah_water_ml: float = 0.0
var _sahfah_soak_s: float = 0.0
var _sahfah_soak_prog: float = 0.0
var _sahfah_washed_done: bool = false
var _sahfah_full_notified: bool = false
var _sahfah_ripple_str: float = 0.0
var _sahfah_ripple_ph: float = 0.0
var _sahfah_swirl_str: float = 0.0
var _sahfah_swirl_ang: float = 0.0
var _strainer_has_rice: bool = false
var _strainer_drain_timer: float = 0.0
var _strainer_pour_prog: float = 0.0
var _strainer_drain_fx: Node2D = null
var _ladle_loaded: bool = false
var _rice_strainer_item: Node2D = null
var _tea_strainer_item: Node2D = null
var _kettle_item: Node2D = null
var _ladle_item: Node2D = null
var _spoon_item: Node2D = null
var _knife_item: Node2D = null
var _kettle_lid_open: bool = false
var _just_pulled_kettle: bool = false
var _just_pulled_pot: bool = false
var _just_pulled_pot_kettle: bool = false
var _just_pulled_strainer: bool = false
var _pot_lid_on_pot: bool = false
var _kettle_steam_nodes: Array[Sprite2D] = []
var _kettle_burner_home: Vector2 = Vector2(505, 520)
var _kettle_detached_lid: Sprite2D = null
var _pot_kettle_detached_lid: Sprite2D = null
var _kettle_spices: Array[String] = []
var _kettle_closed_warn_cd: float = 0.0

# Stove flame, rotatable dial, pot interior contents, steam, bubbles & plated dish
var _pot_item: Node2D = null
var _pot_lid_item: Node2D = null
var _pot_burner_home: Vector2 = POT_HOME
var _stove_burner: Node2D = null
var _stove_burner_left: Node2D = null
var _pot_liquid_fx: Node2D = null
var _pot_rice_poly: Polygon2D
var _pot_chunks_root: Node2D
var _steam_nodes: Array[Sprite2D] = []
var _steam_phases: Array[float] = []
var _bubble_nodes: Array[Polygon2D] = []
var _bubble_phases: Array[float] = []
var _served_dish_sprite: Sprite2D

# Subtle station highlight rings & responsive camera framing
var _zone_hint_ring: Polygon2D
var _time_acc: float = 0.0
var _camera: Camera2D = null
var _active_touch_idx: int = -1


func _ready() -> void:
	SimBus.is_paused = false
	_ensure_camera()
	_build_background()
	_build_stove_and_faucet_visuals()
	_build_zone_hint_ring()
	_spawn_all_items()
	_build_pot_interior_overlay()
	_build_sahfah_overlay()
	_build_pour_line()

	SimBus.reset_requested.connect(_on_reset_kitchen)
	SimBus.vessel_updated.connect(_on_vessel_updated)
	SimBus.burner_changed.connect(_on_burner_changed)
	if get_viewport() != null and not get_viewport().size_changed.is_connected(_update_camera_framing):
		get_viewport().size_changed.connect(_update_camera_framing)
	_update_camera_framing()

	# Initialize simulation with current recipe
	SimBus.reset_simulation()
	_bind_primary_pot_to_burner()
	_sync_pot_visuals()
	_sync_sahfah_visuals()
	_sync_strainer_visuals()
	_sync_burner_visuals()
	_sync_kettle_lid_visuals()


func _pot_id() -> String:
	return SimBus.primary_pot_id if not SimBus.primary_pot_id.is_empty() else "brass-pot-large"


func _bind_primary_pot_to_burner() -> void:
	var pid := _pot_id()
	# Only bind to active burner once the player places the Pot/Kettle onto a stove burner
	SimBus.set_vessel_burner(pid, "front-left" if (_pot_item != null and _pot_item.visible) else "")
	SimBus.set_vessel_burner("brass-pot-medium", "" if pid != "brass-pot-medium" else ("" if (_pot_item == null or not _pot_item.visible) else "front-left"))
	var v := SimBus.get_vessel(pid)
	if v != null:
		v.is_lid_open = (pid != "brass-pot-medium")
		SimBus.emit_signal("vessel_updated", pid, v)
	var kv := SimBus.get_vessel("brass-pot-medium")
	if kv != null and pid != "brass-pot-medium":
		kv.is_lid_open = false
		SimBus.emit_signal("vessel_updated", "brass-pot-medium", kv)
	if _pot_item != null:
		var eq_spec: Dictionary = RecipeDB.EQUIPMENT_SPECS.get(pid, {})
		_pot_item.display_name_ar = String(eq_spec.get("name_ar", "القدر المعدني الكبير"))
		_pot_item.display_name_en = String(eq_spec.get("name_en", "Large Metal Pot"))
		var pot_sp := _pot_item.get("_sprite") as Sprite2D
		if pot_sp != null:
			var target_tex := _load_tex("res://assets/2d/sprites/tea_kettle.png" if pid == "brass-pot-medium" else "res://assets/2d/sprites/pot_brass.png")
			if target_tex != null and pot_sp.texture != target_tex:
				pot_sp.texture = target_tex
				_pot_item.call("_apply_sprite_scale", target_tex)
			match pid:
				"clay-haradah":
					pot_sp.modulate = Color("#8D5B46")
					_pot_item.scale = Vector2(0.95, 0.90)
				"enamel-pot":
					pot_sp.modulate = Color("#DCE4EC")
					_pot_item.scale = Vector2(1.02, 1.02)
				"brass-pot-medium":
					pot_sp.modulate = Color.WHITE
					_pot_item.scale = Vector2(0.86, 0.86)
				_:
					pot_sp.modulate = Color.WHITE
					_pot_item.scale = Vector2.ONE
		if _tea_strainer_item != null:
			_tea_strainer_item.visible = true
	_sync_kettle_lid_visuals()


func _sync_kettle_lid_visuals() -> void:
	if _kettle_item != null:
		_kettle_detached_lid = _apply_kettle_lid_state(_kettle_item, _kettle_detached_lid, _kettle_lid_open, Vector2(-68, 36), 0.27)
	var pid := _pot_id()
	if _pot_item != null and pid == "brass-pot-medium":
		var v := SimBus.get_vessel(pid)
		var is_open: bool = (v != null and v.is_lid_open)
		_pot_kettle_detached_lid = _apply_kettle_lid_state(_pot_item, _pot_kettle_detached_lid, is_open, Vector2(-62, 32), 0.27)
	elif _pot_kettle_detached_lid != null:
		_pot_kettle_detached_lid.visible = false


func _apply_kettle_lid_state(host: Node2D, detached_lid: Sprite2D, is_open: bool, lid_offset: Vector2, lid_scale: float = 0.22) -> Sprite2D:
	var sp := host.get("_sprite") as Sprite2D
	if sp != null:
		var path := "res://assets/2d/sprites/tea_kettle_open.png" if is_open else "res://assets/2d/sprites/tea_kettle.png"
		var tex := _load_tex(path)
		if tex != null and sp.texture != tex:
			sp.texture = tex
			host.call("_apply_sprite_scale", tex)
	var lid_sp := detached_lid
	if lid_sp == null:
		lid_sp = Sprite2D.new()
		lid_sp.texture = _load_tex("res://assets/2d/sprites/tea_kettle_lid.png")
		lid_sp.z_index = 2
		host.add_child(lid_sp)
	lid_sp.scale = Vector2(lid_scale, lid_scale)
	lid_sp.position = lid_offset
	lid_sp.visible = is_open
	return lid_sp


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


func _ensure_camera() -> void:
	_camera = get_node_or_null("KitchenCamera2D") as Camera2D
	if _camera == null:
		_camera = Camera2D.new()
		_camera.name = "KitchenCamera2D"
		add_child(_camera)
	_camera.anchor_mode = Camera2D.ANCHOR_MODE_DRAG_CENTER
	_camera.position = Vector2(640.0, 360.0)
	_camera.enabled = true


func _update_camera_framing() -> void:
	if _camera == null or get_viewport() == null:
		return
	var vp_sz: Vector2 = get_viewport().get_visible_rect().size
	if vp_sz.x <= 0.0 or vp_sz.y <= 0.0:
		return
	_camera.position = Vector2(640.0, 360.0)
	var fit_zoom: float = minf(1.0, minf(vp_sz.x / 1280.0, vp_sz.y / 720.0))
	fit_zoom = maxf(0.35, fit_zoom)
	_camera.zoom = Vector2(fit_zoom, fit_zoom)


func _build_background() -> void:
	# Wide warm architectural bleed underneath 1280x720 so ultra-wide phones (20:9) & tablets (4:3)
	# never show blank clear-color bars around the kitchen scene.
	var bleed_root := Node2D.new()
	bleed_root.name = "KitchenBleedBackdrop"
	bleed_root.z_index = -22
	add_child(bleed_root)

	var base_wall := ColorRect.new()
	base_wall.position = Vector2(-640.0, -480.0)
	base_wall.size = Vector2(2560.0, 1080.0)
	base_wall.color = Color("#5A3B23")
	bleed_root.add_child(base_wall)

	var base_counter := ColorRect.new()
	base_counter.position = Vector2(-640.0, 420.0)
	base_counter.size = Vector2(2560.0, 760.0)
	base_counter.color = Color("#3D2412")
	bleed_root.add_child(base_counter)

	_bg_sprite = Sprite2D.new()
	_bg_sprite.name = "KitchenBackground"
	_bg_sprite.centered = false
	_bg_sprite.z_index = -20
	var bg_tex := _load_tex("res://assets/2d/bg_kitchen_2d.jpg")
	if bg_tex != null:
		_bg_sprite.texture = bg_tex
		var sz := bg_tex.get_size()
		_bg_sprite.scale = Vector2(1280.0 / maxf(1.0, sz.x), 720.0 / maxf(1.0, sz.y))
		_add_bleed_strip(bleed_root, bg_tex, Rect2(0.0, 0.0, minf(48.0, sz.x), sz.y), Rect2(-640.0, 0.0, 640.0, 720.0), Color(0.84, 0.79, 0.75, 1.0))
		_add_bleed_strip(bleed_root, bg_tex, Rect2(maxf(0.0, sz.x - 48.0), 0.0, minf(48.0, sz.x), sz.y), Rect2(1280.0, 0.0, 640.0, 720.0), Color(0.84, 0.79, 0.75, 1.0))
		_add_bleed_strip(bleed_root, bg_tex, Rect2(0.0, 0.0, sz.x, minf(36.0, sz.y)), Rect2(-640.0, -420.0, 2560.0, 420.0), Color(0.74, 0.68, 0.63, 1.0))
		_add_bleed_strip(bleed_root, bg_tex, Rect2(0.0, maxf(0.0, sz.y - 36.0), sz.x, minf(36.0, sz.y)), Rect2(-640.0, 720.0, 2560.0, 420.0), Color(0.74, 0.68, 0.63, 1.0))
	else:
		# Warm fallback wall & counter backdrop
		var wall := ColorRect.new()
		wall.size = Vector2(1280, 420)
		wall.color = Color("#E7D0B0")
		wall.z_index = -20
		add_child(wall)
		var counter := ColorRect.new()
		counter.position = Vector2(0, 420)
		counter.size = Vector2(1280, 300)
		counter.color = Color("#6A4429")
		counter.z_index = -19
		add_child(counter)
	add_child(_bg_sprite)


func _add_bleed_strip(parent: Node2D, tex: Texture2D, src_region: Rect2, dst_rect: Rect2, tint: Color) -> void:
	if src_region.size.x <= 0.0 or src_region.size.y <= 0.0:
		return
	var at := AtlasTexture.new()
	at.atlas = tex
	at.region = src_region
	var sp := Sprite2D.new()
	sp.centered = false
	sp.texture = at
	sp.position = dst_rect.position
	sp.scale = Vector2(dst_rect.size.x / src_region.size.x, dst_rect.size.y / src_region.size.y)
	sp.modulate = tint
	parent.add_child(sp)


func _build_stove_and_faucet_visuals() -> void:
	# 1. Running Faucet Water Stream (off by default; uses PourStream2D anchored at real brass tip)
	_faucet_stream = PourStreamScript.new()
	_faucet_stream.name = "FaucetStream2D"
	_faucet_stream.z_index = 25
	_faucet_stream.visible = false
	add_child(_faucet_stream)

	# 2. Right Main Gas Burner ("الشولة اليمنى") & Front Curved-Edge Dial (342, 597)
	_stove_burner = BurnerScript.new()
	_stove_burner.name = "StoveBurnerRight2D"
	_stove_burner.position = Vector2(376, 535)
	_stove_burner.set_dial_offset(Vector2(-34.0, 62.0))
	_stove_burner.z_index = 14
	add_child(_stove_burner)

	# 3. Left Gas Burner ("الشولة اليسرى") & Front Curved-Edge Dial (161, 597)
	_stove_burner_left = BurnerScript.new()
	_stove_burner_left.name = "StoveBurnerLeft2D"
	_stove_burner_left.position = Vector2(215, 535)
	_stove_burner_left.set_dial_offset(Vector2(-54.0, 62.0))
	_stove_burner_left.z_index = 14
	add_child(_stove_burner_left)

	# 4. Serving Platter Sprite & Plated Dish Reveal
	var platter := Sprite2D.new()
	platter.name = "ServingPlatter2D"
	platter.position = SERVE_POS
	platter.z_index = 12
	var p_tex := _load_tex("res://assets/2d/sprites/serving_platter.png")
	if p_tex != null:
		platter.texture = p_tex
		var s: float = 122.0 / maxf(1.0, maxf(p_tex.get_size().x, p_tex.get_size().y))
		platter.scale = Vector2(s, s)
	add_child(platter)

	_served_dish_sprite = Sprite2D.new()
	_served_dish_sprite.name = "ServedDishOverlay"
	_served_dish_sprite.position = SERVE_POS + Vector2(0, -14)
	_served_dish_sprite.z_index = 18
	_served_dish_sprite.visible = false
	add_child(_served_dish_sprite)


func _build_zone_hint_ring() -> void:
	_zone_hint_ring = Polygon2D.new()
	_zone_hint_ring.z_index = 5
	var pts := PackedVector2Array()
	for i in range(28):
		var a: float = (float(i) / 28.0) * TAU
		pts.append(Vector2(cos(a) * 78.0, sin(a) * 32.0))
	_zone_hint_ring.polygon = pts
	_zone_hint_ring.color = Color(0.45, 0.90, 0.56, 0.32)
	_zone_hint_ring.visible = false
	add_child(_zone_hint_ring)


func _spawn_all_items() -> void:
	# Clean, uncluttered countertop! Pot, Pot Lid, Tea Kettle & Water Cups live inside
	# the Lower Wooden Pantry Cabinet ("دولاب المكونات"), while hanging tools stay on wall hooks.
	# Sahfah soaking bowl ("صحفة النقع") slightly smaller than the wide Rice Strainer ("مشن الأرز")!
	_sahfah_item = _add_item("sahfah-bowl", "صحفة نقع الأرز", "Soaking Sahfah Bowl", "utensil", SAHFAH_HOME, 134.0, "sahfah_bowl", "", 15)
	_sahfah_item.utensil_type = "soaking-bowl"

	_pot_item = _add_item("brass-pot-large", "القدر المعدني الكبير", "Large Metal Pot", "cookware", POT_HOME, 168.0, "pot_brass", "", 16)
	_pot_item.visible = false
	_pot_lid_item = _add_item("brass-pot-lid", "غطاء القدر المعدني", "Metal Pot Lid", "lid", Vector2(215, 514), 134.0, "pot_lid", "", 18)
	_pot_lid_item.call("set_no_shadow", true)
	_pot_lid_item.visible = false

	_kettle_item = _add_item("tea-kettle", "كتلي الشاي", "Yemeni Tea Kettle", "utensil", Vector2(490, 520), 140.0, "tea_kettle", "", 17)
	_kettle_item.utensil_type = "tea-kettle"
	_kettle_item.pour_liquid_id = "water"
	_kettle_item.liquid_remaining_ml = 0.0
	_kettle_item.call("set_wall_mounted", false)
	_kettle_item.visible = false
	_kettle_lid_open = false

	_knife_item = _add_item("chef-knife", "سكين الشيف", "Chef Knife", "utensil", Vector2(742, 350), 148.0, "chef_knife", "", 22)
	_knife_item.utensil_type = "knife"
	_knife_item.call("set_wall_mounted", true)

	# Rice Strainer ("مشن الأرز") is stored inside the Pantry Drawer and lands in the Sink when pulled out!
	# Hanging tools (knife, wooden spoon, tea strainer, ladle) stay mounted on the Wall Shelf hooks.
	_rice_strainer_item = _add_item("rice-strainer", "مشن الأرز", "Rice Colander Strainer", "utensil", Vector2(918, 562), 172.0, "rice_strainer", "", 17)
	_rice_strainer_item.utensil_type = "rice-strainer"
	_rice_strainer_item.call("set_wall_mounted", false)
	_rice_strainer_item.visible = false
	_strainer_drain_fx = StrainerDrainFXScript.new()
	_strainer_drain_fx.name = "StrainerDrainFX2D"
	_strainer_drain_fx.position = Vector2(0.0, 22.0)
	_strainer_drain_fx.z_index = 2
	_strainer_drain_fx.visible = false
	_rice_strainer_item.add_child(_strainer_drain_fx)

	_spoon_item = _add_item("wooden-spoon", "ملعقة التحريك", "Wooden Spoon", "utensil", Vector2(550, 350), 148.0, "wooden_spoon", "", 19)
	_spoon_item.utensil_type = "spoon"
	_spoon_item.call("set_wall_mounted", true)

	_tea_strainer_item = _add_item("tea-strainer", "مشن الشاي", "Tea Mesh Strainer", "utensil", Vector2(614, 345), 136.0, "tea_strainer", "", 20)
	_tea_strainer_item.utensil_type = "tea-strainer"
	_tea_strainer_item.call("set_wall_mounted", true)

	_ladle_item = _add_item("ladle-scoop", "مغرفة التقديم", "Serving Ladle", "utensil", Vector2(678, 350), 148.0, "ladle_scoop", "", 21)
	_ladle_item.utensil_type = "serving-ladle"
	_ladle_item.call("set_wall_mounted", true)


func spawn_and_grab_ingredient_from_screen(ing_id: String, screen_pos: Vector2) -> void:
	spawn_and_grab_ingredient(ing_id, _screen_to_world(screen_pos))


func _ensure_kettle_steam_nodes() -> void:
	if _kettle_item == null or not _kettle_steam_nodes.is_empty():
		return
	var puff_tex: Texture2D = CookingEffects.get_soft_puff_texture()
	for i in range(4):
		var st := Sprite2D.new()
		st.texture = puff_tex
		st.modulate = Color(1.0, 0.98, 0.94, 0.0)
		st.z_index = 26
		st.visible = false
		_kettle_item.add_child(st)
		_kettle_steam_nodes.append(st)


func spawn_and_grab_ingredient(ing_id: String, at_pos: Vector2) -> void:
	if ing_id == "pot-tool":
		if _pot_item != null:
			_pot_item.visible = true
			_pot_item.position = at_pos
			_pot_lid_on_pot = (_pot_lid_item != null)
			if _pot_lid_item != null:
				_pot_lid_item.visible = true
				_pot_lid_item.position = at_pos + Vector2(0, -34)
			SimBus.toggle_vessel_lid(_pot_id(), 0)
			_grabbed = _pot_item
			_grab_offset = Vector2.ZERO
			_grab_start_pos = at_pos
			_just_pulled_pot = true
			_pot_item.begin_grab()
			if _pot_lid_item != null:
				_pot_lid_item.begin_grab()
				_pot_lid_item.z_index = 92
			SimBus.emit_feedback("أُخرج %s مع غطائه — ضعهما على الشولة ثم ارفع الغطاء عند الحاجة!" % _pot_item.get_display_name(), "info")
		return
	elif ing_id == "rice-strainer-tool":
		if _rice_strainer_item != null:
			_rice_strainer_item.visible = true
			_rice_strainer_item.position = at_pos
			_grabbed = _rice_strainer_item
			_grab_offset = Vector2.ZERO
			_grab_start_pos = at_pos
			_just_pulled_strainer = true
			_rice_strainer_item.begin_grab()
			_sync_strainer_visuals()
			SimBus.emit_feedback("أُخرج مشن الأرز من الدولاب — ضعه في الحوض لشن الأرز!", "info")
		return
	elif ing_id == "tea-kettle-tool":
		if _pot_id() == "brass-pot-medium" and _pot_item != null:
			_pot_item.visible = true
			_pot_item.position = at_pos
			_grabbed = _pot_item
			_grab_offset = Vector2.ZERO
			_grab_start_pos = at_pos
			_just_pulled_pot = true
			_just_pulled_pot_kettle = true
			_pot_item.begin_grab()
			_sync_kettle_lid_visuals()
			SimBus.emit_feedback("أُخرج كتلي الشاي العدني — ضعه على الشولة واضغط عليه لفتح غطائه!", "info")
			return
		if _kettle_item != null:
			_ensure_kettle_steam_nodes()
			_kettle_item.visible = true
			_kettle_item.position = at_pos
			_grabbed = _kettle_item
			_grab_offset = Vector2.ZERO
			_grab_start_pos = at_pos
			_just_pulled_kettle = true
			_kettle_item.begin_grab()
			_sync_kettle_lid_visuals()
			SimBus.emit_feedback("أُخرج كتلي الشاي — ضعه على الشولة واضغط لفتح غطائه!", "info")
		return

	if not INGREDIENT_SPECS.has(ing_id):
		return
	var spec: Dictionary = INGREDIENT_SPECS[ing_id]
	_spawn_counter += 1
	var uid := "%s_%d" % [ing_id, _spawn_counter]
	var it := _add_item(
		uid,
		String(spec["ar"]),
		String(spec["en"]),
		String(spec["kind"]),
		at_pos,
		float(spec["px"]),
		String(spec["raw"]),
		String(spec["sliced"]),
		24
	)
	it.ingredient_id = ing_id
	if ing_id == "water":
		it.utensil_type = "water-cup"
		it.pour_liquid_id = "water"
		it.liquid_remaining_ml = 250.0
		if it.has_method("set_fill_badge"):
			it.call("set_fill_badge", "250 مل", Color("#8CE8FF"))
	var db_ing: Dictionary = RecipeDB.INGREDIENTS.get(ing_id, {})
	var d_cnt: int = int(db_ing.get("dose_count", 0))
	if d_cnt > 0 and it.has_method("set_fill_badge"):
		it.call("set_fill_badge", "1 ملعقة", Color("#FDE68A"))
	_grabbed = it
	_grab_offset = Vector2.ZERO
	_grab_start_pos = at_pos
	it.begin_grab()
	SimBus.emit_feedback("أُخرج %s من دولاب المكونات." % it.get_display_name(), "info")


func _add_item(id: String, name_ar: String, name_en: String, kind: String, home: Vector2, px: float, raw_key: String, sliced_key: String, z_ord: int) -> Node2D:
	var it := ItemScript.new()
	var r_tex := _load_tex("res://assets/2d/sprites/%s.png" % raw_key)
	var s_tex: Texture2D = _load_tex("res://assets/2d/sprites/%s.png" % sliced_key) if not sliced_key.is_empty() else null
	it.setup(id, name_ar, name_en, kind, home, px, r_tex, s_tex, z_ord)
	add_child(it)
	_items.append(it)
	return it


func _build_pot_interior_overlay() -> void:
	if _pot_item == null:
		return
	# Visible textured rice bed nestled cleanly inside pot rim
	_pot_rice_poly = Polygon2D.new()
	_pot_rice_poly.z_index = 2
	var rpts := PackedVector2Array()
	var ruvs := PackedVector2Array()
	for i in range(20):
		var a: float = (float(i) / 20.0) * TAU
		rpts.append(Vector2(cos(a) * 42.0, -21.0 + sin(a) * 10.5))
		ruvs.append(Vector2(64.0 + cos(a) * 56.0, 64.0 + sin(a) * 56.0))
	_pot_rice_poly.polygon = rpts
	_pot_rice_poly.uv = ruvs
	_pot_rice_poly.texture = WatertightProduce.make_rice_mound_texture()
	_pot_rice_poly.color = Color("#FFF9EA")
	_pot_rice_poly.visible = false
	_pot_item.add_child(_pot_rice_poly)

	# Chunks (sliced onion, chopped lamb, tomato, potato sprites) visibly inside the pot
	_pot_chunks_root = Node2D.new()
	_pot_chunks_root.z_index = 3
	_pot_chunks_root.position = Vector2(0, -21)
	_pot_item.add_child(_pot_chunks_root)

	# Translucent simmering liquid + ripple/swirl overlay neatly inside pot rim
	_pot_liquid_fx = LiquidFXScript.new()
	_pot_liquid_fx.setup(46.0, 11.5)
	_pot_liquid_fx.position = Vector2(0, -22)
	_pot_liquid_fx.z_index = 4
	_pot_item.add_child(_pot_liquid_fx)

	# Boiling bubbles rising inside simmering pot
	for bi in range(6):
		var bub := Polygon2D.new()
		var bpts := PackedVector2Array()
		for k in range(10):
			var a: float = (float(k) / 10.0) * TAU
			bpts.append(Vector2(cos(a) * 4.5, sin(a) * 4.5))
		bub.polygon = bpts
		bub.color = Color(1.0, 0.97, 0.88, 0.72)
		bub.z_index = 5
		bub.visible = false
		_pot_item.add_child(bub)
		_bubble_nodes.append(bub)
		_bubble_phases.append(float(bi) / 6.0)

	# Soft textured rising 2D steam plumes above pot
	var puff_tex: Texture2D = CookingEffects.get_soft_puff_texture()
	for i in range(6):
		var st := Sprite2D.new()
		st.texture = puff_tex
		st.modulate = Color(1.0, 0.98, 0.94, 0.0)
		st.z_index = 26
		st.visible = false
		_pot_item.add_child(st)
		_steam_nodes.append(st)
		_steam_phases.append(float(i) / 6.0)


func _build_sahfah_overlay() -> void:
	if _sahfah_item == null:
		return
	var base_sp: Sprite2D = _sahfah_item.get("_sprite") as Sprite2D
	_sahfah_fill_sprite = Sprite2D.new()
	_sahfah_fill_sprite.name = "SahfahFillOverlay"
	_sahfah_fill_sprite.texture = _load_tex("res://assets/2d/sprites/sahfah_rice_bed.png")
	if base_sp != null:
		_sahfah_fill_sprite.scale = base_sp.scale
	_sahfah_fill_sprite.z_index = 2
	var sh := load("res://assets/shaders/sahfah_fill.gdshader") as Shader
	if sh != null:
		_sahfah_mat = ShaderMaterial.new()
		_sahfah_mat.shader = sh
		_sahfah_mat.set_shader_parameter("mask_tex", _load_tex("res://assets/2d/sprites/sahfah_cavity_mask.png"))
		_sahfah_mat.set_shader_parameter("rice_tex", _load_tex("res://assets/2d/sprites/sahfah_rice_bed.png"))
		_sahfah_fill_sprite.material = _sahfah_mat
	_sahfah_item.add_child(_sahfah_fill_sprite)

	_sahfah_status_lbl = Label.new()
	_sahfah_status_lbl.position = Vector2(-88, 52)
	_sahfah_status_lbl.size = Vector2(176, 24)
	_sahfah_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sahfah_status_lbl.add_theme_font_size_override("font_size", 12)
	_sahfah_status_lbl.add_theme_color_override("font_color", Color("#E6F9FF"))
	_sahfah_status_lbl.add_theme_color_override("font_outline_color", Color("#221509"))
	_sahfah_status_lbl.add_theme_constant_override("outline_size", 3)
	_sahfah_status_lbl.visible = false
	_sahfah_item.add_child(_sahfah_status_lbl)


func _get_sahfah_water_surface_local_y() -> float:
	if _sahfah_water_ml <= 2.0:
		return 6.0
	return lerpf(8.0, -16.0, clampf(_sahfah_water_ml / 440.0, 0.0, 1.0))


func _build_pour_line() -> void:
	_pour_stream = PourStreamScript.new()
	_pour_stream.z_index = 85
	_pour_stream.visible = false
	add_child(_pour_stream)


func _is_over_hud_control(screen_pos: Vector2) -> bool:
	var hud := get_node_or_null("Kitchen2DHUD")
	if hud == null:
		return false
	return _check_hud_recursive(hud, screen_pos)


func _check_hud_recursive(node: Node, screen_pos: Vector2) -> bool:
	if node is Control:
		var c := node as Control
		if not c.visible:
			return false
		if c is BaseButton:
			if c.get_global_rect().has_point(screen_pos):
				return true
		if c.name in ["PauseModal", "RecipeModal", "VictoryCard"] and c.get_global_rect().has_point(screen_pos):
			return true
		if c.name == "PantryDrawer" and c.get("is_open") and c.get_global_rect().has_point(screen_pos):
			return true
	for child in node.get_children():
		if _check_hud_recursive(child, screen_pos):
			return true
	return false


func _screen_to_world(screen_pos: Vector2) -> Vector2:
	return get_canvas_transform().affine_inverse() * screen_pos


func _world_to_screen(world_pos: Vector2) -> Vector2:
	return get_canvas_transform() * world_pos


func _input(event: InputEvent) -> void:
	if SimBus.is_paused:
		return

	if event is InputEventKey and event.pressed and not event.echo:
		var ke := event as InputEventKey
		if ke.keycode == KEY_SPACE and _grabbed != null and _grabbed.utensil_type == "knife":
			_trigger_knife_chop()
			get_viewport().set_input_as_handled()
			return

	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		var pt: Vector2 = _screen_to_world(st.position)
		if st.pressed:
			if _active_touch_idx == -1 and _grabbed == null and not _is_over_hud_control(st.position):
				_active_touch_idx = st.index
				_on_pointer_down(pt)
				if _grabbed != null:
					get_viewport().set_input_as_handled()
		else:
			if st.index == _active_touch_idx:
				_active_touch_idx = -1
				if _grabbed != null:
					_on_pointer_up(pt)
					get_viewport().set_input_as_handled()
		return

	if event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _active_touch_idx and _grabbed != null:
			_on_pointer_drag(_screen_to_world(sd.position))
			get_viewport().set_input_as_handled()
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.device == InputEvent.DEVICE_ID_EMULATION:
			return
		var pt: Vector2 = _screen_to_world(mb.position)
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if _grabbed == null and not _is_over_hud_control(mb.position):
					_on_pointer_down(pt)
			else:
				if _grabbed != null:
					_on_pointer_up(pt)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT:
			if _grabbed != null and _grabbed.utensil_type == "knife":
				_trigger_knife_chop()

	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if mm.device == InputEvent.DEVICE_ID_EMULATION:
			return
		var pt: Vector2 = _screen_to_world(mm.position)
		if _grabbed != null:
			_on_pointer_drag(pt)
		else:
			_update_hover(pt)


func _on_pointer_down(pt: Vector2) -> void:
	# 1. Check Left & Right Curved-Bezel Stove Dials (cycle heat level 0..5)
	if _stove_burner != null and _stove_burner.is_dial_hit(pt):
		SimBus.cycle_burner("front-left")
		_sync_burner_visuals()
		return
	if _stove_burner_left != null and _stove_burner_left.is_dial_hit(pt):
		SimBus.cycle_burner("back-left")
		_sync_burner_visuals()
		return

	# 2. Check Faucet click (toggle running water — no metal clink!)
	if FAUCET_RECT.has_point(pt):
		_set_faucet_running(not _faucet_on)
		return

	# 2. Pick topmost item under pointer
	var best := _pick_item_at(pt)
	if best != null:
		_grabbed = best
		_grab_offset = best.position - pt
		_grab_start_pos = best.position
		best.begin_grab()
		_last_knife_pos = best.position
		_last_stir_pos = best.position
		_knife_swipe_accum = 0.0
		if best.kind == "lid":
			_pot_lid_on_pot = false
			SimBus.toggle_vessel_lid(_pot_id(), 1)
		elif best == _pot_item and _pot_lid_on_pot and _pot_lid_item != null and _pot_lid_item.visible:
			_pot_lid_item.begin_grab()
			_pot_lid_item.z_index = 92
		SimBus.emit_feedback("ممسك بـ: %s" % best.get_display_name(), "info")


func _on_pointer_drag(pt: Vector2) -> void:
	if _grabbed == null:
		return
	var target: Vector2 = pt + _grab_offset
	target.x = clampf(target.x, 45.0, 1235.0)
	target.y = clampf(target.y, 40.0, 670.0)
	_grabbed.position = target
	if _grabbed == _pot_item and _pot_lid_on_pot and _pot_lid_item != null and _pot_lid_item.visible:
		_pot_lid_item.position = target + Vector2(0, -34)
	_update_zone_hint(target)


func _on_pointer_up(_pt: Vector2) -> void:
	if _grabbed == null:
		return
	var it := _grabbed
	_grabbed = null
	if _pour_stream != null:
		_pour_stream.set_stream(false, Vector2.ZERO, Vector2.ZERO)
	_zone_hint_ring.visible = false
	if it.utensil_type in ["water-cup", "tea-kettle"] or it.ingredient_id == "basmati-rice":
		if it.has_method("set_fill_badge") and it.utensil_type != "water-cup":
			it.call("set_fill_badge", "")

	var pos: Vector2 = it.position

	# Quick tap on Tea Kettle (when already in kitchen) toggles its lid open/closed cleanly
	if it == _kettle_item and _just_pulled_kettle:
		_just_pulled_kettle = false
	elif it == _pot_item and _just_pulled_pot_kettle:
		_just_pulled_pot_kettle = false
	elif pos.distance_to(_grab_start_pos) <= 10.0 and _grab_start_pos.y < 605.0:
		if it == _kettle_item:
			_kettle_lid_open = not _kettle_lid_open
			if _pot_id() != "brass-pot-medium":
				SimBus.toggle_vessel_lid("brass-pot-medium", 1 if _kettle_lid_open else 0)
			_sync_kettle_lid_visuals()
			SoundSynth.play_metal_clink()
			SimBus.emit_feedback("تم %s غطاء كتلي الشاي!" % ("فتح" if _kettle_lid_open else "إغلاق"), "info")
			it.settle_at(_grab_start_pos, 0.0)
			return
		elif it == _pot_item and _pot_id() == "brass-pot-medium":
			SimBus.toggle_vessel_lid(_pot_id())
			_sync_kettle_lid_visuals()
			SoundSynth.play_metal_clink()
			it.settle_at(_pot_burner_home, 0.0)
			return

	# 0a. Rice Strainer ("مشن الأرز") — stays inside Sink/counter when placed, pours strained rice into Pot!
	if it.utensil_type == "rice-strainer":
		var strainer_just_pulled: bool = _just_pulled_strainer
		_just_pulled_strainer = false
		if _sahfah_item != null and pos.distance_to(_sahfah_item.position) <= 125.0 and _sahfah_has_rice and not _strainer_has_rice:
			SimBus.emit_feedback("ضع مشن الأرز في الحوض ثم اسكب الأرز من الصحفة داخل المشن!", "warning")
			if SINK_RECT.has_point(pos):
				var drop_pt := Vector2(clampf(pos.x, 895.0, 1185.0), 562.0)
				if absf(drop_pt.x - _sahfah_item.position.x) < 115.0:
					drop_pt.x = 918.0 if _sahfah_item.position.x >= 990.0 else 1150.0
				it.settle_at(drop_pt, 0.0)
			else:
				it.settle_at(Vector2(918.0, 562.0), 0.0)
			SoundSynth.play_metal_clink()
			return
		elif _pot_item != null and pos.distance_to(_pot_item.position) <= 130.0 and _strainer_has_rice:
			if not _pot_item.visible:
				SimBus.emit_feedback("أخرج القدر من دولاب المكونات وضعه على الموقد أولاً!", "warning")
				it.settle_at(Vector2(918.0, 562.0), 0.0)
				return
			if SimBus.add_ingredient_to_vessel(_pot_id(), "basmati-rice", RecipeDB.PrepState.SOAKED):
				Effects.spawn_rice_cascade(self, _pot_item.position + Vector2(0, -52), 48)
				SoundSynth.play_drop_in_pot(false)
				_strainer_has_rice = false
				_strainer_drain_timer = 0.0
				if _strainer_drain_fx != null:
					_strainer_drain_fx.set_drain_intensity(0.0)
				_sync_strainer_visuals()
				_sync_pot_visuals()
			it.settle_at(it.home_pos, 0.0)
			return
		elif SINK_RECT.has_point(pos):
			it.settle_at(Vector2(clampf(pos.x, 895.0, 1185.0), clampf(pos.y, 530.0, 578.0)), 0.0)
			SoundSynth.play_metal_clink()
			SimBus.emit_feedback("وُضع مشن الأرز في الحوض — اسكب فيه الأرز من الصحفة!", "info")
			return
		elif pos.y >= 440.0 and pos.y <= 605.0 and not strainer_just_pulled:
			it.settle_at(pos, 0.0)
			SoundSynth.play_metal_clink()
			return
		else:
			it.settle_at(it.home_pos, 0.0)
			if strainer_just_pulled:
				SoundSynth.play_metal_clink()
				SimBus.emit_feedback("وُضع مشن الأرز في الحوض — اسكب فيه الأرز من الصحفة!", "info")
			return

	# 0b. Tea Strainer ("مشن الشاي") filters infusions over Serving Platter or Pot!
	if it.utensil_type == "tea-strainer":
		if pos.distance_to(SERVE_POS) <= 140.0 or (_pot_item != null and pos.distance_to(_pot_item.position) <= 125.0):
			SimBus.prep_stats["tea_strained"] = true
			Effects.spawn_serve_sparkles(self, pos)
			SoundSynth.play_water_rinse()
			SimBus.emit_feedback("تمت التصفية الدقيقة بمشن الشاي!", "success")
		it.settle_at(it.home_pos, 0.0)
		return

	# 0c. Serving Ladle ("مغرفة التقديم") scoops cooked food from Pot to Serving Platter!
	if it.utensil_type == "serving-ladle":
		if _pot_item != null and _pot_item.visible and pos.distance_to(_pot_item.position) <= 120.0:
			var pst := SimBus.get_vessel(_pot_id())
			if pst != null and not pst.contents.is_empty():
				_ladle_loaded = true
				if it.has_method("set_fill_badge"):
					it.call("set_fill_badge", "جاهز للتقديم", Color("#FDE68A"))
				SoundSynth.play_drop_in_pot(false)
				SimBus.emit_feedback("تم غرف الطعام بالمغرفة — اسحبها لطبق التقديم!", "info")
		elif pos.distance_to(SERVE_POS) <= 140.0 and _ladle_loaded:
			if SimBus.transfer_vessel_contents(_pot_id(), "serving-dish"):
				Effects.spawn_serve_sparkles(self, SERVE_POS)
				_show_plated_dish()
				_ladle_loaded = false
				if it.has_method("set_fill_badge"):
					it.call("set_fill_badge", "")
		it.settle_at(it.home_pos, 0.0)
		return

	# 0d. Water Cup ("كوب ماء — 250 مل") dropped directly onto closest Pot, Open Kettle, or Sahfah pours remaining water cleanly!
	if it.utensil_type == "water-cup" and it.liquid_remaining_ml > 0.5:
		var d_pot: float = pos.distance_to(_pot_item.position) if (_pot_item != null and _pot_item.visible) else 9999.0
		var d_ket: float = pos.distance_to(_kettle_item.position) if (_kettle_item != null and _kettle_item.visible) else 9999.0
		var d_sah: float = pos.distance_to(_sahfah_item.position) if _sahfah_item != null else 9999.0
		var min_d: float = minf(d_pot, minf(d_ket, d_sah))
		if d_ket == min_d and d_ket <= 115.0:
			if not _kettle_lid_open:
				SoundSynth.play_metal_clink()
				SimBus.emit_feedback("افتح غطاء الكتلي أولاً لإضافة الماء!", "warning")
				it.settle_at(Vector2(clampf(_kettle_item.position.x + 88.0, 520.0, 820.0), 535.0), 0.0)
				return
			else:
				var ml_k: float = minf(it.liquid_remaining_ml, 1200.0 - _kettle_item.liquid_remaining_ml)
				it.liquid_remaining_ml -= ml_k
				_kettle_item.liquid_remaining_ml = minf(1200.0, _kettle_item.liquid_remaining_ml + ml_k)
				if _pot_id() != "brass-pot-medium":
					SimBus.pour_liquid_into_vessel("brass-pot-medium", "water", ml_k)
				_sync_kettle_badge()
				Effects.spawn_water_splash(self, _kettle_item.position + Vector2(0, -22), 16)
				SoundSynth.play_pour_tick()
				if it.liquid_remaining_ml <= 0.5:
					_consume_item_into(it, _kettle_item.position + Vector2(0, -18))
					return
		elif d_pot == min_d and d_pot <= 120.0:
			var st_cup := SimBus.get_vessel(_pot_id())
			if st_cup != null and not st_cup.is_lid_open:
				SoundSynth.play_metal_clink()
				SimBus.emit_feedback("افتح غطاء القدر أولاً لإضافة الماء!", "warning")
			else:
				var ml_add: float = it.liquid_remaining_ml
				it.liquid_remaining_ml = 0.0
				SimBus.pour_liquid_into_vessel(_pot_id(), "water", ml_add)
				Effects.spawn_water_splash(self, _pot_item.position + Vector2(0, -32), 18)
				SoundSynth.play_pour_tick()
				_pot_liquid_fx.pulse_ripple(1.1)
				_sync_pot_visuals()
				_consume_item_into(it, _pot_item.position + Vector2(0, -24))
				return
		elif d_sah == min_d and d_sah <= 115.0:
			var ml_s: float = it.liquid_remaining_ml
			it.liquid_remaining_ml = 0.0
			_sahfah_water_ml = minf(450.0, _sahfah_water_ml + ml_s)
			_sahfah_ripple_str = clampf(maxf(_sahfah_ripple_str, 0.95), 0.0, 1.4)
			Effects.spawn_water_splash(self, _sahfah_item.position + Vector2(0, -16), 16)
			SoundSynth.play_pour_tick()
			_sync_sahfah_visuals()
			_consume_item_into(it, _sahfah_item.position + Vector2(0, -14))
			return

	# 0. Dropped Basmati Rice into Sahfah Soaking Bowl (pours remaining rice in!)
	if _sahfah_item != null and it.ingredient_id == "basmati-rice" and (pos.distance_to(_sahfah_item.position) <= 115.0 or SINK_RECT.has_point(pos)):
		if it.rice_remaining_g > 5.0:
			_sahfah_has_rice = true
			_sahfah_rice_fill = clampf(_sahfah_rice_fill + (it.rice_remaining_g / 450.0), 0.15, 1.0)
			it.rice_remaining_g = 0.0
			_sahfah_soak_s = 0.0
			_sahfah_soak_prog = 0.0
			_sahfah_washed_done = false
			Effects.spawn_rice_cascade(self, _sahfah_item.position + Vector2(0, -38), 38)
			SoundSynth.play_drop_in_pot(false)
			_sync_sahfah_visuals()
			SimBus.emit_feedback("وُضع الأرز في الصحفة! اسكب عليه كوب ماء أو افتح الصنبور لنقعه ثم شنّه بالمشن.", "info")
		_consume_item_into(it, _sahfah_item.position + Vector2(0, -10))
		return

	# 1. Dropped Sahfah onto Rice Strainer -> Pour soaked rice & water INTO the Mesh Strainer to drain!
	if it == _sahfah_item and _rice_strainer_item != null and _rice_strainer_item.visible and _sahfah_has_rice and pos.distance_to(_rice_strainer_item.position) <= 145.0:
		if not _sahfah_washed_done:
			SimBus.emit_feedback("انقع الأرز بالماء في الصحفة أولاً ثم اسكبه داخل المشن!", "warning")
		elif not _strainer_has_rice:
			_transfer_sahfah_to_strainer()
		it.settle_at(SAHFAH_HOME, 0.0)
		return

	# 1b. Prevent bypassing Mesh Rice Strainer when Sahfah holds soaked/unstrained rice!
	if it == _sahfah_item and _pot_item != null and _pot_item.visible and pos.distance_to(_pot_item.position) <= 118.0:
		if _sahfah_has_rice:
			SimBus.emit_feedback("ضع مشن الأرز في الحوض واسكب الأرز داخله لشنّه أولاً!", "warning")
		it.settle_at(SAHFAH_HOME, 0.0)
		return

	# 2. Dropped in Sink
	if SINK_RECT.has_point(pos):
		if it == _sahfah_item:
			it.settle_at(SAHFAH_HOME, 0.0)
			return
		elif it.utensil_type == "water-cup":
			it.liquid_remaining_ml = 250.0
			if it.has_method("set_fill_badge"):
				it.call("set_fill_badge", "250 مل", Color("#8CE8FF"))
			Effects.spawn_water_splash(self, SINK_DRAIN + Vector2(0, -25), 18)
			SoundSynth.play_water_rinse()
			SimBus.emit_feedback("تمت تعبئة كوب الماء (250 مل)!", "success")
			it.settle_at(Vector2(clampf(pos.x, 895.0, 1175.0), 545.0), 0.0)
			return
		elif it.kind == "ingredient":
			Effects.spawn_water_splash(self, SINK_DRAIN + Vector2(0, -25), 24)
			it.mark_washed()
			it.settle_at(Vector2(822.0, 530.0), 0.0)
			return
		elif it.kind in ["cookware", "utensil", "lid"]:
			it.settle_at(Vector2(clampf(pos.x, 895.0, 1175.0), 565.0), 0.0)
			SimBus.emit_feedback("وُضع %s داخل الحوض." % it.display_name_ar, "info")
			return

	# 3. Dropped on Cutting Board (cuttable ingredients only)
	if BOARD_RECT.has_point(pos) and it.kind == "ingredient":
		var spec: Dictionary = RecipeDB.INGREDIENTS.get(it.ingredient_id, {})
		if bool(spec.get("cuttable", false)):
			it.is_on_board = true
			it.settle_at(BOARD_CENTER, 0.0)
			SoundSynth.play_wood_tap()
			SimBus.emit_feedback("وُضع %s على اللوح. اسحب السكين فوقه لتقطيعه!" % it.display_name_ar, "info")
			return

	# 3b. Dropped ingredient or spice into open Tea Kettle (stove/countertop kettle)
	if _kettle_item != null and _kettle_item.visible and it != _kettle_item and it.utensil_type != "water-cup" and it.kind in ["ingredient", "spice"] and pos.distance_to(_kettle_item.position) <= 98.0:
		if not _kettle_lid_open:
			SoundSynth.play_metal_clink()
			SimBus.emit_feedback("افتح غطاء الكتلي أولاً لإضافة مكونات الشاي!", "warning")
			it.settle_at(Vector2(clampf(pos.x, 540.0, 820.0), 540.0), 0.0)
		else:
			_handle_vessel_ingredient_drop(it, _kettle_item.position, "brass-pot-medium" if _pot_id() != "brass-pot-medium" else _pot_id(), false)
		return

	# 4. Dropped into Primary Pot
	if _pot_item != null and _pot_item.visible and it != _pot_item and pos.distance_to(_pot_item.position) <= 108.0:
		if it.kind == "lid":
			_pot_lid_on_pot = true
			SimBus.toggle_vessel_lid(_pot_id(), 0)
			it.settle_at(_pot_item.position + Vector2(0, -34), 0.0)
			SoundSynth.play_metal_clink()
			return
		elif it.kind in ["ingredient", "spice"] and it.utensil_type != "water-cup":
			_handle_vessel_ingredient_drop(it, _pot_item.position, _pot_id(), true)
			return

	# 5. Dropped Brass Pot onto Serving Platter -> Serve Dish!
	if it == _pot_item and pos.distance_to(SERVE_POS) <= 135.0:
		var served: bool = SimBus.transfer_vessel_contents(_pot_id(), "serving-dish")
		if served:
			Effects.spawn_serve_sparkles(self, SERVE_POS)
			_show_plated_dish()
		it.settle_at(_pot_burner_home, 0.0)
		if _pot_lid_on_pot and _pot_lid_item != null and _pot_lid_item.visible:
			_pot_lid_item.settle_at(_pot_burner_home + Vector2(0, -34), 0.0)
		return

	# 6. Dropped Metal Pot onto Left or Right Stove Burner (or Counter -> turns off burner heat!)
	if it == _pot_item:
		var was_just_pulled: bool = _just_pulled_pot
		_just_pulled_pot = false
		var pot_dst: Vector2 = POT_HOME
		if pos.distance_to(BURNER_LEFT_POS) <= 95.0:
			_pot_burner_home = BURNER_LEFT_POS
			SimBus.set_vessel_burner(_pot_id(), "back-left")
			pot_dst = BURNER_LEFT_POS
		elif pos.distance_to(POT_HOME) <= 115.0 or was_just_pulled:
			_pot_burner_home = POT_HOME
			SimBus.set_vessel_burner(_pot_id(), "front-left")
			pot_dst = POT_HOME
		elif pos.y >= 440.0 and pos.y <= 605.0:
			SimBus.set_vessel_burner(_pot_id(), "")
			pot_dst = pos
		else:
			_pot_burner_home = POT_HOME
			SimBus.set_vessel_burner(_pot_id(), "front-left")
			pot_dst = POT_HOME
		it.settle_at(pot_dst, 0.0)
		if _pot_lid_on_pot and _pot_lid_item != null and _pot_lid_item.visible:
			_pot_lid_item.settle_at(pot_dst + Vector2(0, -34), 0.0)
		SoundSynth.play_metal_clink()
		return

	# Keep Pot Lid cleanly beside burner when lifted off the pot
	if it == _pot_lid_item:
		_pot_lid_on_pot = false
		SimBus.toggle_vessel_lid(_pot_id(), 1)
		if pos.y >= 440.0 and pos.y <= 605.0:
			it.settle_at(Vector2(clampf(pos.x, 80.0, 1200.0), clampf(pos.y, 460.0, 585.0)), 0.0)
		else:
			it.settle_at(Vector2(215, 514), 0.0)
		SoundSynth.play_metal_clink()
		return

	# 7. Tea Kettle ("الكتلي") snaps cleanly onto Left OR Right Burner (heats in SimBus!), Sink, or Serving Platter!
	if it == _kettle_item:
		var kid := "brass-pot-medium"
		if pos.distance_to(SERVE_POS) <= 135.0:
			var k_st := SimBus.get_vessel(kid)
			if k_st != null and (k_st.liquid_ml > 10.0 or not k_st.contents.is_empty()):
				if SimBus.transfer_vessel_contents(kid, "serving-dish"):
					Effects.spawn_serve_sparkles(self, SERVE_POS)
					_show_plated_dish()
					_kettle_item.liquid_remaining_ml = 0.0
			it.settle_at(_kettle_burner_home, 0.0)
			_sync_kettle_badge()
			return
		var right_free: bool = (_pot_item == null or not _pot_item.visible or _pot_item.position.distance_to(POT_HOME) > 75.0)
		if pos.distance_to(BURNER_LEFT_POS) <= 105.0:
			_kettle_burner_home = BURNER_LEFT_POS
			SimBus.set_vessel_burner(kid, "back-left")
			it.settle_at(BURNER_LEFT_POS, 0.0)
			SimBus.emit_feedback("وُضع الكتلي على الشولة اليسرى!", "info")
		elif right_free and pos.distance_to(POT_HOME) <= 105.0:
			_kettle_burner_home = POT_HOME
			SimBus.set_vessel_burner(kid, "front-left")
			it.settle_at(POT_HOME, 0.0)
			SimBus.emit_feedback("وُضع الكتلي على الشولة اليمنى!", "info")
		elif SINK_RECT.has_point(pos):
			SimBus.set_vessel_burner(kid, "")
			it.settle_at(Vector2(clampf(pos.x, 895.0, 1175.0), 555.0), 0.0)
		elif pos.y >= 440.0 and pos.y <= 605.0:
			SimBus.set_vessel_burner(kid, "")
			_kettle_burner_home = pos
			it.settle_at(pos, 0.0)
		else:
			SimBus.set_vessel_burner(kid, "")
			_kettle_burner_home = Vector2(505, 520)
			it.settle_at(_kettle_burner_home, 0.0)
		SoundSynth.play_metal_clink()
		_sync_kettle_badge()
		return

	# Keep Sahfah wherever placed on counter cleanly
	if it == _sahfah_item:
		if pos.y >= 460.0 and pos.y <= 645.0:
			it.settle_at(pos, 0.0)
		else:
			it.settle_at(SAHFAH_HOME, 0.0)
		SoundSynth.play_wood_tap()
		return

	# Default: if dropped near bottom pantry (quick click from cabinet), place cleanly beside cutting board!
	if pos.y > 605.0 and it.kind in ["ingredient", "spice"]:
		var spot := Vector2(490.0 + float((_spawn_counter * 37) % 160), 500.0)
		it.settle_at(spot, 0.0)
		SoundSynth.play_wood_tap()
	elif pos.y >= 440.0 and pos.y <= 645.0 and it.kind != "lid":
		it.settle_at(pos, 0.0)
		SoundSynth.play_wood_tap()
	else:
		it.settle_at(it.home_pos, 0.0)


func _consume_item_into(it: Node2D, into_pos: Vector2) -> void:
	_items.erase(it)
	var dtw := it.create_tween()
	dtw.tween_property(it, "position", into_pos, 0.14)
	dtw.parallel().tween_property(it, "scale", Vector2(0.25, 0.25), 0.14)
	dtw.parallel().tween_property(it, "modulate:a", 0.0, 0.14)
	dtw.tween_callback(it.queue_free)


func _process(delta: float) -> void:
	_time_acc += delta
	if _kettle_closed_warn_cd > 0.0:
		_kettle_closed_warn_cd = maxf(0.0, _kettle_closed_warn_cd - delta)

	# 1. Faucet running water animation & filling Sahfah Bowl, Open Tea Kettle, or rinsing Strainer!
	var strainer_under_tap: bool = false
	if _faucet_on:
		var sahfah_under_tap: bool = _sahfah_item != null and not _sahfah_item.is_held and _sahfah_item.position.distance_to(SAHFAH_HOME) < 88.0
		strainer_under_tap = _rice_strainer_item != null and _rice_strainer_item.visible and SINK_RECT.has_point(_rice_strainer_item.position) and _rice_strainer_item.position.distance_to(FAUCET_NOZZLE + Vector2(0, 145)) < 110.0
		var kettle_under_tap: bool = _kettle_item != null and _kettle_item.visible and not _kettle_item.is_held and SINK_RECT.has_point(_kettle_item.position) and _kettle_item.position.distance_to(SINK_DRAIN) < 120.0
		var pot_kettle_under_tap: bool = _pot_item != null and _pot_item.visible and _pot_id() == "brass-pot-medium" and not _pot_item.is_held and SINK_RECT.has_point(_pot_item.position) and _pot_item.position.distance_to(SINK_DRAIN) < 120.0
		var landing_pt: Vector2 = SINK_DRAIN
		if kettle_under_tap:
			landing_pt = _kettle_item.position + Vector2(0, -24)
		elif pot_kettle_under_tap:
			landing_pt = _pot_item.position + Vector2(0, -24)
		elif strainer_under_tap:
			landing_pt = _rice_strainer_item.position + Vector2(0, -14)
		elif sahfah_under_tap:
			landing_pt = _sahfah_item.position + Vector2(0, _get_sahfah_water_surface_local_y())
		_faucet_stream.set_stream(true, FAUCET_NOZZLE, landing_pt, false)

		if kettle_under_tap:
			if not _kettle_lid_open:
				if _kettle_closed_warn_cd <= 0.0:
					_kettle_closed_warn_cd = 1.2
					SimBus.emit_feedback("افتح غطاء الكتلي أولاً لإضافة الماء!", "warning")
			elif _kettle_item.liquid_remaining_ml < 1200.0:
				_kettle_item.liquid_remaining_ml = minf(1200.0, _kettle_item.liquid_remaining_ml + 240.0 * delta)
				if _pot_id() != "brass-pot-medium":
					SimBus.pour_liquid_into_vessel("brass-pot-medium", "water", 240.0 * delta)
				_sync_kettle_badge()
		elif pot_kettle_under_tap:
			var pkv := SimBus.get_vessel(_pot_id())
			if pkv != null and not pkv.is_lid_open:
				if _kettle_closed_warn_cd <= 0.0:
					_kettle_closed_warn_cd = 1.2
					SimBus.emit_feedback("افتح غطاء الكتلي أولاً لإضافة الماء!", "warning")
			elif pkv != null and pkv.liquid_ml < 1200.0:
				SimBus.pour_liquid_into_vessel(_pot_id(), "water", 240.0 * delta)
				_pot_liquid_fx.pulse_ripple(0.85)
		elif sahfah_under_tap:
			if _sahfah_water_ml < 450.0:
				_sahfah_water_ml = minf(450.0, _sahfah_water_ml + 240.0 * delta)
				_sahfah_ripple_str = clampf(maxf(_sahfah_ripple_str, 0.90), 0.0, 1.4)
				_sync_sahfah_visuals()
			if _sahfah_water_ml >= 448.0 and not _sahfah_full_notified:
				_sahfah_full_notified = true
				SimBus.emit_feedback("امتلأت الصحفة بالماء تماماً!", "info")

		_faucet_splash_cd -= delta
		if _faucet_splash_cd <= 0.0:
			_faucet_splash_cd = 0.14
			Effects.spawn_water_splash(self, landing_pt, 9 if (sahfah_under_tap or kettle_under_tap or pot_kettle_under_tap) else 7)
			if sahfah_under_tap and _sahfah_water_ml >= 445.0:
				Effects.spawn_water_splash(self, _sahfah_item.position + Vector2(-48, -14), 5)
				Effects.spawn_water_splash(self, _sahfah_item.position + Vector2(48, -14), 5)
	elif _faucet_stream != null and _faucet_stream.visible:
		_faucet_stream.set_stream(false, Vector2.ZERO, Vector2.ZERO)

	# 1a. Decay Sahfah shader ripples & swirls smoothly
	if _sahfah_ripple_str > 0.005 or _sahfah_swirl_str > 0.005:
		_sahfah_ripple_str = maxf(0.0, _sahfah_ripple_str - delta * 1.4)
		_sahfah_ripple_ph = fmod(_sahfah_ripple_ph + delta * 1.8, 1.0)
		_sahfah_swirl_str = maxf(0.0, _sahfah_swirl_str - delta * 1.4)
		_sahfah_swirl_ang += delta * (2.5 + _sahfah_swirl_str * 4.5)
		if _sahfah_mat != null:
			_sahfah_mat.set_shader_parameter("ripple_strength", _sahfah_ripple_str)
			_sahfah_mat.set_shader_parameter("ripple_phase", _sahfah_ripple_ph)
			_sahfah_mat.set_shader_parameter("swirl_strength", _sahfah_swirl_str)
			_sahfah_mat.set_shader_parameter("swirl_angle", _sahfah_swirl_ang)

	# 1b. Genuine timed rice soaking progress once water submerges rice mound (>= 210 ml)
	if _sahfah_has_rice and _sahfah_water_ml >= 210.0 and not _sahfah_washed_done:
		var t_soak_s: float = maxf(2.0, float(RecipeDB.get_recipe(SimBus.current_recipe_id).get("targets", {}).get("soak_s", 4.0)))
		_sahfah_soak_s += delta
		_sahfah_soak_prog = minf(1.0, _sahfah_soak_s / t_soak_s)
		SimBus.notify_soak_progress(_sahfah_soak_s)
		_sync_sahfah_visuals()
		if _sahfah_soak_prog >= 1.0:
			_complete_sahfah_rice_soak()

	# 1c. Smooth rotational momentum inside Pot when stirring with wooden spoon
	if _stir_swirl_vel > 0.01:
		_stir_swirl_vel = maxf(0.0, _stir_swirl_vel - delta * 2.8)
		if _pot_chunks_root != null:
			_pot_chunks_root.rotation += _stir_swirl_vel * delta * 0.35
			# Keep oval aspect inside perspective pot
			_pot_chunks_root.scale = Vector2(1.0, 0.96 + 0.04 * sin(_time_acc * 12.0))
	if _stir_sfx_cd > 0.0:
		_stir_sfx_cd = maxf(0.0, _stir_sfx_cd - delta)

	# 2. Live Steam & Boiling Bubbles above hot pot
	var st := SimBus.get_vessel(_pot_id())
	var hot: bool = st != null and st.temperature_c >= 78.0 and (st.liquid_ml > 5.0 or st.solid_grams > 30.0)
	for i in range(_steam_nodes.size()):
		var sn := _steam_nodes[i]
		if not hot:
			sn.visible = false
			continue
		sn.visible = true
		var ph: float = fmod(_steam_phases[i] + _time_acc * 0.48, 1.0)
		sn.position = Vector2(sin(_time_acc * 2.0 + float(i) * 1.5) * 26.0, -48.0 - ph * 95.0)
		sn.scale = Vector2.ONE * lerpf(0.65, 2.0, ph)
		sn.modulate.a = sin(ph * PI) * (0.18 if not st.is_lid_open else 0.42)

	var boiling: bool = st != null and st.temperature_c >= 88.0 and st.liquid_ml > 12.0 and st.is_lid_open
	for bi in range(_bubble_nodes.size()):
		var bn := _bubble_nodes[bi]
		if not boiling:
			bn.visible = false
			continue
		bn.visible = true
		var bph: float = fmod(_bubble_phases[bi] + _time_acc * 1.6, 1.0)
		var bx: float = -26.0 + float(bi) * 10.4 + sin(_time_acc * 4.0 + float(bi)) * 2.5
		bn.position = Vector2(bx, -20.0 - bph * 8.0)
		bn.scale = Vector2.ONE * lerpf(0.42, 1.15, sin(bph * PI))

	# 2b. Live Steam Plumes above secondary Tea Kettle when hot on stove!
	if _kettle_item != null and _kettle_item.visible and _pot_id() != "brass-pot-medium":
		var kv := SimBus.get_vessel("brass-pot-medium")
		var khot: bool = kv != null and kv.temperature_c >= 78.0 and (kv.liquid_ml > 5.0 or kv.solid_grams > 10.0)
		for ki in range(_kettle_steam_nodes.size()):
			var ksn := _kettle_steam_nodes[ki]
			if not khot:
				ksn.visible = false
				continue
			ksn.visible = true
			var kph: float = fmod(float(ki) / maxf(1.0, float(_kettle_steam_nodes.size())) + _time_acc * 0.52, 1.0)
			ksn.position = Vector2(sin(_time_acc * 2.2 + float(ki) * 1.4) * 18.0, -34.0 - kph * 75.0)
			ksn.scale = Vector2.ONE * lerpf(0.55, 1.6, kph)
			ksn.modulate.a = sin(kph * PI) * (0.20 if not _kettle_lid_open else 0.44)
		if kv != null:
			_kettle_item.liquid_remaining_ml = kv.liquid_ml
			_sync_kettle_badge()

	# 1d. Live Rice Strainer bottom water-draining streams VFX
	if _strainer_drain_timer > 0.0:
		_strainer_drain_timer = maxf(0.0, _strainer_drain_timer - delta)
		if _strainer_drain_fx != null:
			_strainer_drain_fx.set_drain_intensity(clampf(_strainer_drain_timer / 1.4, 0.22, 1.0))
		if _strainer_drain_timer <= 0.01:
			_sync_strainer_visuals()
	elif strainer_under_tap and _strainer_drain_fx != null:
		_strainer_drain_fx.set_drain_intensity(0.85)
	elif _strainer_drain_fx != null and _strainer_pour_prog <= 0.01:
		_strainer_drain_fx.set_drain_intensity(0.0)

	# 4. Held tool interactive behaviors (Knife, Water Cup, Kettle, Spoon, Rice Bowl, Sahfah, Strainer)
	if _grabbed == null:
		return

	if _grabbed.utensil_type == "knife":
		_update_held_knife(delta)
	elif _grabbed.utensil_type in ["water-cup", "tea-kettle"]:
		_update_held_jug(delta)
	elif _grabbed.utensil_type == "spoon":
		_update_held_spoon(delta)
	elif _grabbed.ingredient_id == "basmati-rice":
		_update_held_rice(delta)
	elif _grabbed == _sahfah_item:
		_update_held_sahfah(delta)
	elif _grabbed == _rice_strainer_item:
		_update_held_strainer(delta)


func _update_held_sahfah(delta: float) -> void:
	if _rice_strainer_item == null or not _rice_strainer_item.visible:
		return
	var over_strainer: bool = _grabbed.position.distance_to(_rice_strainer_item.position + Vector2(0, -56)) < 148.0
	var can_pour: bool = over_strainer and _sahfah_has_rice and _sahfah_washed_done and not _strainer_has_rice
	if over_strainer and _sahfah_has_rice and not _sahfah_washed_done:
		if _kettle_closed_warn_cd <= 0.0:
			_kettle_closed_warn_cd = 1.2
			SimBus.emit_feedback("انقع الأرز بالماء في الصحفة أولاً ثم اسكبه داخل المشن!", "warning")

	var pour_from_right: bool = (_grabbed.position.x >= _rice_strainer_item.position.x)
	var target_rot: float = (-0.64 if pour_from_right else 0.64) if can_pour else 0.0
	_grabbed.rotation = lerpf(_grabbed.rotation, target_rot, 1.0 - exp(-14.0 * delta))

	if can_pour and absf(_grabbed.rotation) >= 0.30:
		var lip_off := Vector2(-46.0, -14.0) if pour_from_right else Vector2(46.0, -14.0)
		var spout: Vector2 = _grabbed.position + lip_off.rotated(_grabbed.rotation)
		var dst_pt: Vector2 = _rice_strainer_item.position + Vector2(0, -10)
		_pour_stream.set_stream(true, spout, dst_pt, false)
		_strainer_pour_prog = minf(1.0, _strainer_pour_prog + delta * 1.45)
		_sahfah_rice_fill = maxf(0.05, 1.0 - _strainer_pour_prog * 0.92)
		_sahfah_water_ml = maxf(0.0, _sahfah_water_ml - 420.0 * delta)
		_sync_sahfah_visuals()
		if _strainer_drain_fx != null:
			_strainer_drain_fx.set_drain_intensity(0.95)
		_rice_trickle_cd -= delta
		if _rice_trickle_cd <= 0.0:
			_rice_trickle_cd = 0.09
			Effects.spawn_rice_cascade(self, spout + Vector2(0, 6), 16)
			Effects.spawn_water_splash(self, dst_pt, 7)
			SoundSynth.play_pour_tick()
		if _strainer_pour_prog >= 1.0:
			_transfer_sahfah_to_strainer()
	else:
		if _pour_stream != null and _pour_stream.is_pouring:
			_pour_stream.set_stream(false, Vector2.ZERO, Vector2.ZERO)


func _update_held_strainer(delta: float) -> void:
	var over_pot: bool = _pot_item != null and _pot_item.visible and _strainer_has_rice and _grabbed.position.distance_to(_pot_item.position + Vector2(0, -56)) < 130.0
	var target_rot: float = -0.46 if over_pot else 0.0
	_grabbed.rotation = lerpf(_grabbed.rotation, target_rot, 1.0 - exp(-14.0 * delta))


func _transfer_sahfah_to_strainer() -> void:
	_strainer_pour_prog = 0.0
	_sahfah_has_rice = false
	_sahfah_rice_fill = 0.0
	_sahfah_water_ml = 0.0
	_sahfah_soak_s = 0.0
	_sahfah_soak_prog = 0.0
	_sahfah_washed_done = false
	_sahfah_full_notified = false
	_sync_sahfah_visuals()
	if _pour_stream != null:
		_pour_stream.set_stream(false, Vector2.ZERO, Vector2.ZERO)

	_strainer_has_rice = true
	_strainer_drain_timer = 2.4
	if _strainer_drain_fx != null:
		_strainer_drain_fx.set_drain_intensity(1.0)
	_sync_strainer_visuals()
	if _rice_strainer_item != null:
		Effects.spawn_rice_cascade(self, _rice_strainer_item.position + Vector2(0, -24), 34)
		Effects.spawn_water_splash(self, _rice_strainer_item.position + Vector2(0, 32), 22)
	SoundSynth.play_water_rinse()
	SimBus.notify_rice_washed()
	SimBus.notify_rice_strained()
	SimBus.emit_feedback("تم سكب الأرز داخل المشن وتصفية الماء من الأسفل! اسحب المشن للقدر.", "success")


func _sync_strainer_visuals() -> void:
	if _rice_strainer_item == null:
		return
	var sp := _rice_strainer_item.get("_sprite") as Sprite2D
	if sp != null:
		var path := "res://assets/2d/sprites/rice_strainer_rice.png" if _strainer_has_rice else "res://assets/2d/sprites/rice_strainer.png"
		var tex := _load_tex(path)
		if tex != null and sp.texture != tex:
			sp.texture = tex
			_rice_strainer_item.call("_apply_sprite_scale", tex)
	if _rice_strainer_item.has_method("set_fill_badge"):
		if _strainer_has_rice:
			var b_txt := "تصفية الماء..." if _strainer_drain_timer > 0.1 else "أرز مشنّى ✓"
			var b_col := Color("#8CE8FF") if _strainer_drain_timer > 0.1 else Color("#A7F3D0")
			_rice_strainer_item.call("set_fill_badge", b_txt, b_col)
		else:
			_rice_strainer_item.call("set_fill_badge", "")


func _update_held_knife(delta: float) -> void:
	# Tilt vertical hanging knife horizontally forward with sharp edge downward ready to chop
	var base_rot: float = -1.02
	if _chop_timer > 0.0:
		_chop_timer = maxf(0.0, _chop_timer - delta)
		var p: float = 1.0 - (_chop_timer / 0.18)
		var plunge: float = sin(p * PI)
		_grabbed.rotation = lerpf(base_rot, -1.52, plunge)
		_grabbed.position.y += plunge * 14.0
	else:
		_grabbed.rotation = lerpf(_grabbed.rotation, base_rot, 1.0 - exp(-18.0 * delta))

	if BOARD_RECT.grow(32.0).has_point(_grabbed.position):
		var dist: float = _grabbed.position.distance_to(_last_knife_pos)
		_last_knife_pos = _grabbed.position
		if dist > 4.0:
			_knife_swipe_accum += dist
			if _knife_swipe_accum >= 52.0:
				_knife_swipe_accum = 0.0
				_trigger_knife_chop()
	else:
		_last_knife_pos = _grabbed.position


func _trigger_knife_chop() -> void:
	var target := _find_ingredient_on_board()
	if target == null:
		return
	_chop_timer = 0.18
	var col: Color = RecipeDB.INGREDIENTS.get(target.ingredient_id, {}).get("color", Color("#E2B96E"))
	var done: bool = target.apply_cut(0.55)
	Effects.spawn_chop_burst(self, target.position, col, done)


func _find_ingredient_on_board() -> Node2D:
	for it in _items:
		if it.kind == "ingredient" and it.is_on_board and not it.is_held and it.cut_progress < 1.0:
			var spec: Dictionary = RecipeDB.INGREDIENTS.get(it.ingredient_id, {})
			if bool(spec.get("cuttable", false)):
				return it
	return null


func _update_held_jug(delta: float) -> void:
	var over_pot: bool = _pot_item != null and _pot_item.visible and _grabbed != _pot_item and _grabbed.position.distance_to(_pot_item.position + Vector2(0, -68)) < 155.0
	var over_sahfah: bool = _sahfah_item != null and _grabbed.position.distance_to(_sahfah_item.position + Vector2(0, -58)) < 140.0
	var over_kettle: bool = _kettle_item != null and _kettle_item.visible and _grabbed != _kettle_item and _grabbed.utensil_type == "water-cup" and _grabbed.position.distance_to(_kettle_item.position + Vector2(0, -48)) < 135.0
	var st := SimBus.get_vessel(_pot_id())
	var can_pour_pot: bool = over_pot and st != null and st.is_lid_open and _grabbed.liquid_remaining_ml > 0.0
	var can_pour_kettle: bool = (not can_pour_pot) and over_kettle and _kettle_lid_open and _grabbed.liquid_remaining_ml > 0.0 and _kettle_item.liquid_remaining_ml < 1200.0
	var can_pour_sahfah: bool = (not can_pour_pot) and (not can_pour_kettle) and over_sahfah and _grabbed.liquid_remaining_ml > 0.0 and _sahfah_water_ml < 450.0
	var should_tilt: bool = can_pour_pot or can_pour_kettle or can_pour_sahfah

	if ((over_pot and st != null and not st.is_lid_open) or (over_kettle and not _kettle_lid_open)) and _grabbed.liquid_remaining_ml > 0.0:
		if _kettle_closed_warn_cd <= 0.0:
			_kettle_closed_warn_cd = 1.2
			SimBus.emit_feedback("افتح غطاء الكتلي أولاً قبل سكب الماء!", "warning")
	elif _grabbed.utensil_type == "tea-kettle" and (over_pot or over_sahfah) and _grabbed.liquid_remaining_ml <= 0.0:
		if _kettle_closed_warn_cd <= 0.0:
			_kettle_closed_warn_cd = 1.2
			SimBus.emit_feedback("الكتلي فارغ! افتح غطاءه وأضف الماء أولاً.", "warning")

	var sahfah_surf_y: float = _get_sahfah_water_surface_local_y()
	var target_pt: Vector2 = Vector2.ZERO
	if can_pour_pot:
		target_pt = _pot_item.position + Vector2(0, -22)
	elif can_pour_kettle:
		target_pt = _kettle_item.position + Vector2(4, -22)
	elif can_pour_sahfah:
		target_pt = _sahfah_item.position + Vector2(0, sahfah_surf_y)
	var pour_from_right: bool = true
	if should_tilt:
		pour_from_right = (_grabbed.position.x >= target_pt.x)
	var jug_sprite: Sprite2D = _grabbed.get("_sprite") as Sprite2D
	if jug_sprite != null:
		jug_sprite.flip_h = pour_from_right

	if _grabbed.has_method("set_fill_badge"):
		_grabbed.call("set_fill_badge", "%d مل" % int(round(_grabbed.liquid_remaining_ml)), Color("#8CE8FF"))

	if should_tilt and _grabbed.utensil_type == "water-cup" and _grabbed.liquid_remaining_ml <= 0.5:
		var done_cup := _grabbed
		_grabbed = null
		_zone_hint_ring.visible = false
		if _pour_stream != null:
			_pour_stream.set_stream(false, Vector2.ZERO, Vector2.ZERO)
		_consume_item_into(done_cup, target_pt)
		return

	var target_rot: float = (-0.72 if pour_from_right else 0.72) if should_tilt else 0.0
	_grabbed.rotation = lerpf(_grabbed.rotation, target_rot, 1.0 - exp(-15.0 * delta))

	if should_tilt and absf(_grabbed.rotation) >= 0.35:
		var local_spout := Vector2(-43.0, -54.0) if pour_from_right else Vector2(43.0, -54.0)
		var spout: Vector2 = _grabbed.position + (local_spout * _grabbed.scale).rotated(_grabbed.rotation)
		var ml: float = minf(_grabbed.liquid_remaining_ml, 360.0 * delta)
		if can_pour_pot:
			_pour_stream.set_stream(true, spout, target_pt, _grabbed.pour_liquid_id == "cooking-oil")
			_grabbed.liquid_remaining_ml -= ml
			SimBus.pour_liquid_into_vessel(_pot_id(), _grabbed.pour_liquid_id, ml)
			_pot_liquid_fx.pulse_ripple(0.95)
			_pour_splash_cd -= delta
			if _pour_splash_cd <= 0.0:
				_pour_splash_cd = 0.12
				Effects.spawn_water_splash(self, target_pt, 8)
				SoundSynth.play_pour_tick()
		elif can_pour_kettle:
			_pour_stream.set_stream(true, spout, target_pt, false)
			_grabbed.liquid_remaining_ml -= ml
			_kettle_item.liquid_remaining_ml = minf(1200.0, _kettle_item.liquid_remaining_ml + ml)
			if _pot_id() != "brass-pot-medium":
				SimBus.pour_liquid_into_vessel("brass-pot-medium", "water", ml)
			_sync_kettle_badge()
			_pour_splash_cd -= delta
			if _pour_splash_cd <= 0.0:
				_pour_splash_cd = 0.12
				Effects.spawn_water_splash(self, target_pt, 8)
				SoundSynth.play_pour_tick()
		else:
			_pour_stream.set_stream(true, spout, target_pt, false)
			_grabbed.liquid_remaining_ml -= ml
			_sahfah_water_ml = minf(450.0, _sahfah_water_ml + ml * 0.75)
			_sahfah_ripple_str = clampf(maxf(_sahfah_ripple_str, 0.95), 0.0, 1.4)
			_sync_sahfah_visuals()
			if _sahfah_water_ml >= 448.0 and not _sahfah_full_notified:
				_sahfah_full_notified = true
				SimBus.emit_feedback("امتلأت الصحفة بالماء تماماً!", "info")
			_pour_splash_cd -= delta
			if _pour_splash_cd <= 0.0:
				_pour_splash_cd = 0.12
				Effects.spawn_water_splash(self, target_pt, 8)
				SoundSynth.play_pour_tick()
	else:
		if _pour_stream != null:
			_pour_stream.set_stream(false, Vector2.ZERO, Vector2.ZERO)


func _update_held_spoon(delta: float) -> void:
	var over_pot: bool = _pot_item != null and _pot_item.visible and _grabbed.position.distance_to(_pot_item.position + Vector2(0, -36)) < 110.0
	var over_kettle: bool = (not over_pot) and _kettle_item != null and _kettle_item.visible and _kettle_lid_open and _grabbed.position.distance_to(_kettle_item.position + Vector2(0, -26)) < 100.0
	var over_sahfah: bool = _sahfah_item != null and _grabbed.position.distance_to(_sahfah_item.position + Vector2(0, -14)) < 98.0

	if over_pot or over_kettle or over_sahfah:
		var center: Vector2 = (_pot_item.position + Vector2(0, -36)) if over_pot else ((_kettle_item.position + Vector2(0, -26)) if over_kettle else (_sahfah_item.position + Vector2(0, -8)))
		var dx: float = clampf((_grabbed.position.x - center.x) / 60.0, -1.0, 1.0)
		var stir_rot: float = -0.62 + dx * 0.24
		_grabbed.rotation = lerpf(_grabbed.rotation, stir_rot, 1.0 - exp(-18.0 * delta))

		var move_d: float = _grabbed.position.distance_to(_last_stir_pos)
		_last_stir_pos = _grabbed.position
		if move_d > 3.5:
			_stir_swirl_vel = clampf(_stir_swirl_vel + move_d * 0.09, 0.0, 6.5)
			if over_pot:
				_pot_liquid_fx.pulse_swirl(move_d * 0.03)
				SimBus.record_stir_motion(_pot_id(), move_d * 0.028, maxf(delta, 0.05))
			elif over_kettle:
				SimBus.record_stir_motion("brass-pot-medium", move_d * 0.028, maxf(delta, 0.05))
			elif over_sahfah and _sahfah_water_ml > 20.0:
				_sahfah_swirl_str = clampf(_sahfah_swirl_str + move_d * 0.015, 0.0, 1.0)
				_sahfah_swirl_ang += move_d * 0.04
				if _sahfah_has_rice and _sahfah_water_ml >= 210.0 and not _sahfah_washed_done:
					var t_soak_s2: float = maxf(2.0, float(RecipeDB.get_recipe(SimBus.current_recipe_id).get("targets", {}).get("soak_s", 4.0)))
					_sahfah_soak_s += delta * 0.5
					_sahfah_soak_prog = minf(1.0, _sahfah_soak_s / t_soak_s2)
					SimBus.notify_soak_progress(_sahfah_soak_s)
					_sync_sahfah_visuals()
					if _sahfah_soak_prog >= 1.0:
						_complete_sahfah_rice_soak()
			if _stir_sfx_cd <= 0.0:
				_stir_sfx_cd = 0.30
				SoundSynth.play_stir_swish()
				var pcol: Color = _pot_liquid_fx.get("liquid_color") if (over_pot and _pot_liquid_fx != null and _pot_liquid_fx.get("active")) else Color(1.0, 0.96, 0.86, 0.50)
				Effects.spawn_stir_swish_puffs(self, center + Vector2(0, -6), pcol)
	else:
		_grabbed.rotation = lerpf(_grabbed.rotation, 0.0, 1.0 - exp(-14.0 * delta))
		_last_stir_pos = _grabbed.position


func _update_held_rice(delta: float) -> void:
	var over_sahfah: bool = _sahfah_item != null and _grabbed.position.distance_to(_sahfah_item.position + Vector2(0, -52)) < 120.0
	var over_pot: bool = _pot_item != null and _pot_item.visible and _grabbed.position.distance_to(_pot_item.position + Vector2(0, -60)) < 120.0
	var pouring: bool = (over_sahfah or over_pot) and _grabbed.rice_remaining_g > 0.0
	var target_rot: float = -0.58 if pouring else 0.0
	_grabbed.rotation = lerpf(_grabbed.rotation, target_rot, 1.0 - exp(-14.0 * delta))

	if _grabbed.has_method("set_fill_badge"):
		_grabbed.call("set_fill_badge", "%d غ" % int(round(_grabbed.rice_remaining_g)), Color("#FFF5D6"))

	if pouring:
		var pour_g: float = minf(_grabbed.rice_remaining_g, 280.0 * delta)
		_grabbed.rice_remaining_g -= pour_g
		# Visibly shrink rice bowl slightly as rice drains out
		var frac: float = clampf(_grabbed.rice_remaining_g / 450.0, 0.0, 1.0)
		var sp: Sprite2D = _grabbed.get("_sprite") as Sprite2D
		if sp != null:
			var base_s: float = _grabbed.target_px / maxf(1.0, maxf(sp.texture.get_size().x, sp.texture.get_size().y))
			sp.scale = Vector2(base_s, base_s * lerpf(0.72, 1.0, frac))

		if over_sahfah:
			_sahfah_has_rice = true
			_sahfah_rice_fill = clampf(_sahfah_rice_fill + (pour_g / 450.0), 0.05, 1.0)
			_sync_sahfah_visuals()
		_rice_trickle_cd -= delta
		if _rice_trickle_cd <= 0.0:
			_rice_trickle_cd = 0.10
			Effects.spawn_rice_cascade(self, _grabbed.position + Vector2(-28, 12), 14)

		if _grabbed.rice_remaining_g <= 0.5:
			if over_pot:
				SimBus.add_ingredient_to_vessel(_pot_id(), "basmati-rice", _grabbed.prep_state)
				_sync_pot_visuals()
			else:
				SimBus.emit_feedback("تم سكب الأرز بالكامل في الصحفة! اسكب الماء لنقعه.", "info")
			var done_it := _grabbed
			_grabbed = null
			_zone_hint_ring.visible = false
			_consume_item_into(done_it, (_sahfah_item.position if over_sahfah else _pot_item.position) + Vector2(0, -16))


func _complete_sahfah_rice_soak() -> void:
	_sahfah_washed_done = true
	SimBus.notify_item_washed("basmati-rice")
	SimBus.notify_rice_washed()
	SoundSynth.play_water_rinse()
	Effects.spawn_water_splash(self, _sahfah_item.position + Vector2(0, -8), 16)
	_sync_sahfah_visuals()
	SimBus.emit_feedback("اكتمل نقع الأرز! ضع مشن الأرز في الحوض ثم اسكب الأرز من الصحفة داخله.", "success")


func _sync_sahfah_visuals() -> void:
	if _sahfah_mat != null:
		_sahfah_mat.set_shader_parameter("rice_fill", _sahfah_rice_fill if _sahfah_has_rice else 0.0)
		_sahfah_mat.set_shader_parameter("water_fill", clampf(_sahfah_water_ml / 440.0, 0.0, 1.0))
		_sahfah_mat.set_shader_parameter("soak_prog", _sahfah_soak_prog)
		_sahfah_mat.set_shader_parameter("ripple_strength", _sahfah_ripple_str)
		_sahfah_mat.set_shader_parameter("swirl_strength", _sahfah_swirl_str)

	if _sahfah_status_lbl != null:
		if not _sahfah_has_rice:
			if _sahfah_water_ml >= 445.0:
				_sahfah_status_lbl.text = "ممتلئة بالماء (%d مل)" % int(round(_sahfah_water_ml))
				_sahfah_status_lbl.add_theme_color_override("font_color", Color("#7DE8FF"))
				_sahfah_status_lbl.visible = true
			else:
				_sahfah_status_lbl.visible = false
		elif _sahfah_washed_done:
			_sahfah_status_lbl.text = "✓ منقوع — شنّه بالمشن"
			_sahfah_status_lbl.add_theme_color_override("font_color", Color("#8CF5A6"))
			_sahfah_status_lbl.visible = true
		elif _sahfah_water_ml < 210.0:
			var wpct: int = int(round(clampf(_sahfah_water_ml / 210.0, 0.0, 1.0) * 100.0))
			_sahfah_status_lbl.text = "اسكب الماء لغمره (%d%%)" % wpct
			_sahfah_status_lbl.add_theme_color_override("font_color", Color("#7DE8FF"))
			_sahfah_status_lbl.visible = true
		else:
			_sahfah_status_lbl.text = "نقع الأرز... %d%%" % int(round(_sahfah_soak_prog * 100.0))
			_sahfah_status_lbl.add_theme_color_override("font_color", Color("#FFE89A"))
			_sahfah_status_lbl.visible = true


func _set_faucet_running(on: bool) -> void:
	_faucet_on = on
	_faucet_stream.visible = _faucet_on
	SoundSynth.set_faucet_sound(_faucet_on)
	SimBus.emit_feedback("تم %s صنبور الماء." % ("فتح" if _faucet_on else "إغلاق"), "info")


func _update_zone_hint(pos: Vector2) -> void:
	if _grabbed == null:
		_zone_hint_ring.visible = false
		return
	if _rice_strainer_item != null and _rice_strainer_item.visible and _grabbed == _sahfah_item and _sahfah_has_rice and pos.distance_to(_rice_strainer_item.position) <= 145.0:
		_zone_hint_ring.position = _rice_strainer_item.position + Vector2(0, 4)
		_zone_hint_ring.visible = true
	elif _sahfah_item != null and (_grabbed.ingredient_id == "basmati-rice" or _grabbed.utensil_type in ["water-cup", "tea-kettle", "spoon"]) and pos.distance_to(_sahfah_item.position) <= 120.0:
		_zone_hint_ring.position = _sahfah_item.position + Vector2(0, 6)
		_zone_hint_ring.visible = true
	elif BOARD_RECT.has_point(pos) and _grabbed.kind == "ingredient" and _grabbed.utensil_type != "water-cup":
		_zone_hint_ring.position = BOARD_CENTER
		_zone_hint_ring.visible = true
	elif _pot_item != null and _pot_item.visible and _grabbed != _pot_item and pos.distance_to(_pot_item.position) <= 120.0:
		_zone_hint_ring.position = _pot_item.position + Vector2(0, -32)
		_zone_hint_ring.visible = true
	elif (_grabbed == _pot_item or _grabbed.utensil_type in ["tea-strainer", "serving-ladle"]) and pos.distance_to(SERVE_POS) <= 135.0:
		_zone_hint_ring.position = SERVE_POS
		_zone_hint_ring.visible = true
	else:
		_zone_hint_ring.visible = false


func _update_hover(pt: Vector2) -> void:
	var hit := _pick_item_at(pt)
	if hit != _hovered:
		if _hovered != null:
			_hovered.set_hovered(false)
		_hovered = hit
		if _hovered != null:
			_hovered.set_hovered(true)
	if _stove_burner != null:
		var over_dial_r: bool = _stove_burner.is_dial_hit(pt)
		_stove_burner.set_dial_hovered(over_dial_r)
		if over_dial_r and _hovered == null:
			SimBus.emit_signal("hovered_item_changed", "مفتاح الشولة اليمنى (اضغط لضبط النار)", "", _world_to_screen(pt))
			return
	if _stove_burner_left != null:
		var over_dial_l: bool = _stove_burner_left.is_dial_hit(pt)
		_stove_burner_left.set_dial_hovered(over_dial_l)
		if over_dial_l and _hovered == null:
			SimBus.emit_signal("hovered_item_changed", "مفتاح الشولة اليسرى (اضغط لضبط النار)", "", _world_to_screen(pt))
			return

	if _hovered != null:
		var hover_lbl: String = _hovered.get_display_name()
		if _hovered == _kettle_item:
			hover_lbl += (" (مفتوح — %d مل)" % int(round(_kettle_item.liquid_remaining_ml))) if _kettle_lid_open else " (مغلق — اضغط لفتح الغطاء)"
		elif _hovered == _pot_item and _pot_id() == "brass-pot-medium":
			var pkv := SimBus.get_vessel(_pot_id())
			var p_open: bool = (pkv != null and pkv.is_lid_open)
			hover_lbl += " (مفتوح)" if p_open else " (مغلق — اضغط لفتح الغطاء)"
		SimBus.emit_signal("hovered_item_changed", hover_lbl, "", _world_to_screen(pt))
	elif FAUCET_RECT.has_point(pt):
		SimBus.emit_signal("hovered_item_changed", "صنبور الماء (اضغط للفتح/الإغلاق)", "", _world_to_screen(pt))
	else:
		SimBus.emit_signal("hovered_item_changed", "", "", _world_to_screen(pt))


func _pick_item_at(pt: Vector2) -> Node2D:
	var best: Node2D = null
	var best_score: float = 99999.0
	for it in _items:
		if it.visible and it.contains_point(pt):
			# Prioritize closest center under cursor so neighboring tools never steal clicks!
			var score: float = it.position.distance_to(pt) - float(it.z_index) * 0.25
			if score < best_score:
				best_score = score
				best = it
	return best


func _on_vessel_updated(vessel_id: String, _state: ThermalModel.VesselState) -> void:
	if vessel_id == _pot_id():
		_sync_pot_visuals()


func _sync_pot_visuals() -> void:
	var st := SimBus.get_vessel(_pot_id())
	if st == null:
		return
	var has_liq: bool = st.liquid_ml > 5.0
	if _pot_liquid_fx != null:
		_pot_liquid_fx.set("active", has_liq)
		if has_liq:
			var col := Color(0.50, 0.84, 0.96, 0.44)
			if st.has_ingredient("saffron"):
				col = Color(0.88, 0.56, 0.16, 0.58)
			elif st.has_ingredient("turmeric-cardamom"):
				col = Color(0.84, 0.62, 0.12, 0.58)
			elif st.has_ingredient("zurbian-spices") or st.has_ingredient("tomato"):
				col = Color(0.75, 0.36, 0.18, 0.56)
			elif st.has_ingredient("cooking-oil") or st.has_ingredient("ghee"):
				col = Color(0.90, 0.72, 0.24, 0.62)
			_pot_liquid_fx.set("liquid_color", col)
		_pot_liquid_fx.queue_redraw()

	_pot_rice_poly.visible = st.has_ingredient("basmati-rice")

	for c in _pot_chunks_root.get_children():
		c.queue_free()
	var idx: int = 0
	var chunk_tex_map := {
		"yellow-onion": "onion_sliced",
		"lamb-chunks": "lamb_chopped",
		"tomato": "tomato_sliced",
		"potato": "potato_sliced",
		"garlic": "garlic_minced",
		"fresh-ginger": "ginger_minced",
		"lemon": "lemon_sliced",
		"green-chili": "chili_sliced",
	}
	for item_d: Dictionary in st.contents:
		if bool(item_d.get("is_liquid", false)):
			continue
		var iid: String = String(item_d.get("ingredient_id", ""))
		if iid == "basmati-rice":
			continue
		var t_key: String = String(chunk_tex_map.get(iid, ""))
		if not t_key.is_empty():
			var sp := Sprite2D.new()
			var tex := _load_tex("res://assets/2d/sprites/%s.png" % t_key)
			if tex != null:
				sp.texture = tex
				var sc: float = 34.0 / maxf(1.0, maxf(tex.get_size().x, tex.get_size().y))
				sp.scale = Vector2(sc, sc)
				sp.position = Vector2(-28.0 + float((idx * 21) % 56), -3.0 + float((idx * 7) % 10))
				_pot_chunks_root.add_child(sp)
				idx += 1


func _on_burner_changed(_slot: String, _level: int) -> void:
	_sync_burner_visuals()


func _sync_burner_visuals() -> void:
	if _stove_burner != null:
		_stove_burner.set_heat_level(int(SimBus.burners.get("front-left", 0)))
	if _stove_burner_left != null:
		_stove_burner_left.set_heat_level(int(SimBus.burners.get("back-left", 0)))


func _show_plated_dish() -> void:
	var r_id: String = SimBus.current_recipe_id
	var thumb_nm: String = String(RecipeDB.get_recipe(r_id).get("thumb", "%s.jpg" % r_id))
	var tex := _load_tex("res://assets/ui/recipes/%s" % thumb_nm)
	if tex != null:
		_served_dish_sprite.texture = tex
		var s: float = 128.0 / maxf(1.0, maxf(tex.get_size().x, tex.get_size().y))
		_served_dish_sprite.scale = Vector2(s, s)
		_served_dish_sprite.visible = true


func _handle_vessel_ingredient_drop(it: Node2D, target_pos: Vector2, vessel_id: String, sync_pot: bool) -> void:
	if it.max_doses > 0 and it.doses_remaining <= 0:
		SimBus.emit_feedback("اكتملت الكمية المحددة من %s!" % it.display_name_ar, "info")
		it.settle_at(Vector2(clampf(target_pos.x + 150.0, 500.0, 790.0), 515.0), 0.0)
		return

	var added: bool = SimBus.add_ingredient_to_vessel(vessel_id, it.ingredient_id, it.prep_state)
	if not added:
		it.settle_at(Vector2(clampf(it.position.x, 540.0, 820.0), 540.0), 0.0)
		return

	var col: Color = RecipeDB.INGREDIENTS.get(it.ingredient_id, {}).get("color", Color("#E2B96E"))
	var is_liq: bool = bool(RecipeDB.INGREDIENTS.get(it.ingredient_id, {}).get("is_liquid", false))
	if it.ingredient_id == "basmati-rice":
		Effects.spawn_rice_cascade(self, target_pos + Vector2(0, -55), 42)
	elif is_liq:
		Effects.spawn_water_splash(self, target_pos + Vector2(0, -42), 18, Color(col.r, col.g, col.b, 0.90))
	elif it.kind == "spice":
		Effects.spawn_spice_puff(self, target_pos + Vector2(0, -50), col)
	else:
		Effects.spawn_water_splash(self, target_pos + Vector2(0, -40), 14, col)

	if sync_pot:
		_pot_liquid_fx.pulse_ripple(1.1)
		_sync_pot_visuals()
	elif vessel_id == "brass-pot-medium":
		_kettle_spices.append(it.ingredient_id)
		_sync_kettle_badge()

	if it.max_doses > 0:
		it.doses_remaining = maxi(0, it.doses_remaining - 1)
		var used_cnt: int = it.max_doses - it.doses_remaining
		if it.has_method("set_fill_badge"):
			if it.doses_remaining > 0:
				it.call("set_fill_badge", "%d/%d م" % [it.doses_remaining, it.max_doses], Color("#FDE68A"))
			else:
				it.call("set_fill_badge", "✓", Color("#A7F3D0"))
		SimBus.emit_feedback("أُضيفت ملعقة (%d/%d) من %s!" % [used_cnt, it.max_doses, it.display_name_ar], "success")
		if it.doses_remaining > 0:
			it.settle_at(Vector2(clampf(target_pos.x + 150.0, 500.0, 790.0), 515.0), 0.0)
		else:
			_consume_item_into(it, target_pos + Vector2(0, -28))
	else:
		_consume_item_into(it, target_pos + Vector2(0, -32))


func _sync_kettle_badge() -> void:
	if _kettle_item == null or not _kettle_item.visible:
		return
	var kv := SimBus.get_vessel("brass-pot-medium")
	var t_c: float = kv.temperature_c if kv != null else 24.0
	var ml: float = kv.liquid_ml if kv != null else _kettle_item.liquid_remaining_ml
	if _kettle_item.has_method("set_fill_badge"):
		if ml > 1.0 and t_c >= 35.0:
			_kettle_item.call("set_fill_badge", "%d°C | %d مل" % [int(round(t_c)), int(round(ml))], Color("#FDE68A") if t_c >= 78.0 else Color("#8CE8FF"))
		elif ml > 1.0:
			_kettle_item.call("set_fill_badge", "%d مل" % int(round(ml)), Color("#8CE8FF"))
		else:
			_kettle_item.call("set_fill_badge", "")


func _on_reset_kitchen() -> void:
	_set_faucet_running(false)
	_served_dish_sprite.visible = false
	_sahfah_has_rice = false
	_sahfah_rice_fill = 0.0
	_sahfah_water_ml = 0.0
	_sahfah_soak_s = 0.0
	_sahfah_soak_prog = 0.0
	_sahfah_washed_done = false
	_sahfah_full_notified = false
	_strainer_has_rice = false
	_strainer_drain_timer = 0.0
	_strainer_pour_prog = 0.0
	if _strainer_drain_fx != null:
		_strainer_drain_fx.set_drain_intensity(0.0)
	_ladle_loaded = false
	_kettle_lid_open = false
	_just_pulled_kettle = false
	_just_pulled_pot = false
	_just_pulled_pot_kettle = false
	_just_pulled_strainer = false
	_pot_lid_on_pot = false
	_kettle_burner_home = Vector2(505, 520)
	for ksn in _kettle_steam_nodes:
		ksn.visible = false
	_kettle_spices.clear()
	_stir_swirl_vel = 0.0
	_pot_burner_home = POT_HOME
	if _pour_stream != null:
		_pour_stream.set_stream(false, Vector2.ZERO, Vector2.ZERO)
	# Remove all spawned loose ingredients and reset tools cleanly
	for idx in range(_items.size() - 1, -1, -1):
		var it = _items[idx]
		if it.kind in ["ingredient", "spice"]:
			_items.remove_at(idx)
			it.queue_free()
		else:
			it.reset_to_home()
			if it.has_method("set_fill_badge"):
				it.call("set_fill_badge", "")
			if it == _pot_item or it == _pot_lid_item or it == _kettle_item or it == _rice_strainer_item:
				it.visible = false
				if it == _kettle_item:
					it.liquid_remaining_ml = 0.0
	SimBus.reset_simulation()
	_bind_primary_pot_to_burner()
	_sync_pot_visuals()
	_sync_sahfah_visuals()
	_sync_strainer_visuals()
	_sync_burner_visuals()
	_sync_kettle_lid_visuals()
