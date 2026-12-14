class_name SahfahInterior2D
extends Node2D
## Renders physically grounded rice mound & rising/submerging water volume inside
## the Sahfah soaking bowl ("صحفة النقع") matching the exact perspective and flared walls.

var rice_fill: float = 0.0 # 0.0 .. 1.0
var water_ml: float = 0.0  # 0.0 .. 450.0 (420 ml = full to rim)
var soak_progress: float = 0.0 # 0.0 .. 1.0

var swirl_strength: float = 0.0
var swirl_angle: float = 0.0
var ripple_strength: float = 0.0
var ripple_phase: float = 0.0
var _time: float = 0.0

var _grains: Array[Dictionary] = []
var _bubbles: Array[Dictionary] = []


func _init() -> void:
	# Pre-generate 140 organic basmati grains distributed across the conical rice dome
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261209
	for i in range(140):
		var t: float = sqrt(float(i + 1) / 140.0)
		var ang: float = float(i) * 2.399963 + rng.randf_range(-0.18, 0.18)
		var r_norm: float = clampf(t * rng.randf_range(0.88, 1.0), 0.0, 1.0)
		_grains.append({
			"nx": cos(ang) * r_norm,
			"nz": sin(ang) * r_norm,
			"r": r_norm,
			"rot": ang + rng.randf_range(-0.9, 0.9),
			"shade": rng.randf_range(0.88, 1.05),
		})
	for b in range(10):
		_bubbles.append({
			"x": rng.randf_range(-34.0, 34.0),
			"y": rng.randf_range(-6.0, 8.0),
			"phase": float(b) / 10.0,
			"speed": rng.randf_range(0.55, 0.95),
		})


func pulse_ripple(amount: float = 0.9) -> void:
	ripple_strength = clampf(maxf(ripple_strength, amount), 0.0, 1.4)
	queue_redraw()


func pulse_swirl(delta_ang: float) -> void:
	swirl_strength = clampf(swirl_strength + absf(delta_ang) * 0.45, 0.0, 1.0)
	swirl_angle += delta_ang
	queue_redraw()


func get_water_surface_local_y() -> float:
	if water_ml <= 2.0:
		return 6.0
	var fill: float = clampf(water_ml / 420.0, 0.0, 1.0)
	return lerpf(5.0, -18.0, fill)


func _process(delta: float) -> void:
	_time += delta
	var dirty: bool = (water_ml > 2.0 and rice_fill > 0.01)
	if swirl_strength > 0.005:
		swirl_strength = maxf(0.0, swirl_strength - delta * 1.4)
		swirl_angle += delta * (2.5 + swirl_strength * 5.0)
		dirty = true
	if ripple_strength > 0.005:
		ripple_strength = maxf(0.0, ripple_strength - delta * 1.6)
		ripple_phase = fmod(ripple_phase + delta * 2.2, 1.0)
		dirty = true
	if dirty:
		queue_redraw()


func _draw() -> void:
	var fill_w: float = clampf(water_ml / 420.0, 0.0, 1.0)
	var water_y: float = get_water_surface_local_y()
	var w_rx: float = lerpf(32.0, 51.0, fill_w)
	var w_ry: float = lerpf(7.5, 13.5, fill_w)
	var floor_y: float = 7.0

	# 1. Grounded contact shadow on inner ceramic floor
	if rice_fill > 0.01 or water_ml > 2.0:
		var sh_pts := PackedVector2Array()
		for i in range(22):
			var a: float = (float(i) / 22.0) * TAU
			sh_pts.append(Vector2(cos(a) * 34.0, floor_y + sin(a) * 6.5))
		draw_colored_polygon(sh_pts, Color(0.24, 0.14, 0.06, 0.25))

	# 2. 3D-Shaded Rice Mound Base & Grains tucked strictly inside inner glazed cavity
	var rf: float = clampf(rice_fill, 0.0, 1.0)
	var r_rx: float = lerpf(14.0, 40.0, rf)
	var r_ry: float = lerpf(4.0, 9.5, rf)
	var peak_h: float = lerpf(4.0, 22.0, rf)
	var base_y: float = floor_y - 1.0
	var peak_y: float = base_y - peak_h

	if rf > 0.02:
		var wet_factor: float = clampf(water_ml / 240.0, 0.0, 1.0)
		var base_col := Color("#EADEC4").lerp(Color("#D4DCE0"), wet_factor * 0.35)
		var crown_col := Color("#FFFDF5").lerp(Color("#E6EEF0"), wet_factor * 0.25)

		# Rounded conical rice mound silhouette
		var mound_pts := PackedVector2Array()
		for i in range(15):
			var t: float = float(i) / 14.0
			var ang: float = lerpf(PI, 0.0, t)
			var mx: float = cos(ang) * r_rx
			var arch: float = sin(t * PI)
			var my: float = base_y - arch * peak_h
			mound_pts.append(Vector2(mx, my))
		for i in range(14, -1, -1):
			var t: float = float(i) / 14.0
			var ang: float = lerpf(PI, 0.0, t)
			mound_pts.append(Vector2(cos(ang) * r_rx, base_y + sin(ang) * r_ry * 0.65))
		draw_colored_polygon(mound_pts, base_col)

		# Highlighted upper crown of rice mound
		var hi_pts := PackedVector2Array()
		for i in range(13):
			var t: float = float(i) / 12.0
			var ang: float = lerpf(PI, 0.0, t)
			var arch: float = sin(t * PI)
			hi_pts.append(Vector2(cos(ang) * r_rx * 0.72, base_y - peak_h * 0.28 - arch * peak_h * 0.70))
		for i in range(12, -1, -1):
			var t: float = float(i) / 12.0
			var ang: float = lerpf(PI, 0.0, t)
			hi_pts.append(Vector2(cos(ang) * r_rx * 0.72, base_y - peak_h * 0.20 + sin(ang) * r_ry * 0.35))
		draw_colored_polygon(hi_pts, crown_col)

		# Draw individual elongated Basmati rice grains sitting along mound curvature
		var g_count: int = int(ceil(float(_grains.size()) * rf))
		for i in range(g_count):
			var g: Dictionary = _grains[i]
			var rr: float = float(g["r"])
			var gx: float = float(g["nx"]) * r_rx * 0.94
			var gz: float = float(g["nz"]) * r_ry * 0.78
			var dome_lift: float = (1.0 - rr * rr) * peak_h * 0.92
			var gy: float = base_y + gz - dome_lift
			var dir := Vector2(cos(float(g["rot"])), sin(float(g["rot"])) * 0.55).normalized()
			var sh: float = float(g["shade"])
			var gcol := Color(0.99 * sh, 0.97 * sh, 0.91 * sh, 0.95)
			if water_ml > 10.0 and gy > water_y:
				gcol = gcol.lerp(Color("#D8E8EE"), 0.45)
			draw_line(Vector2(gx, gy) - dir * 3.0, Vector2(gx, gy) + dir * 3.0, gcol, 1.8, true)

	# 3. Real Bowl-Conforming Water Volume (fills from bottom curved floor UP to rising water_y!)
	if water_ml > 2.0:
		var starch: float = soak_progress if rf > 0.02 else 0.0
		var clear_body := Color(0.42, 0.80, 0.94, 0.46)
		var milky_body := Color(0.84, 0.90, 0.93, 0.62)
		var body_col: Color = clear_body.lerp(milky_body, starch)

		var clear_top := Color(0.56, 0.89, 0.99, 0.50)
		var milky_top := Color(0.90, 0.94, 0.96, 0.64)
		var top_col: Color = clear_top.lerp(milky_top, starch)

		# Curved lower water volume hugging strictly inside the inner glazed cavity (front lip stays above brass rim!)
		var vol_pts := PackedVector2Array()
		for i in range(15):
			var t: float = float(i) / 14.0
			var a: float = lerpf(PI, 0.0, t)
			vol_pts.append(Vector2(cos(a) * w_rx, water_y - sin(a) * w_ry * 0.80))
		for i in range(15):
			var t: float = float(i) / 14.0
			var a: float = lerpf(0.0, PI, t)
			var wall_rx: float = cos(a) * w_rx
			var bottom_curve_y: float = lerpf(water_y + sin(a) * w_ry * 0.2, floor_y + 4.5, sin(a))
			vol_pts.append(Vector2(wall_rx * lerpf(1.0, 0.78, sin(a)), bottom_curve_y))
		draw_colored_polygon(vol_pts, body_col)

		# Top translucent water meniscus ellipse
		var top_pts := PackedVector2Array()
		for i in range(28):
			var a: float = (float(i) / 28.0) * TAU
			top_pts.append(Vector2(cos(a) * w_rx, water_y + sin(a) * w_ry))
		draw_colored_polygon(top_pts, top_col)

		# Bright wet meniscus ring touching inner Sahfah wall
		var rim_arc := PackedVector2Array()
		for i in range(29):
			var a: float = (float(i) / 28.0) * TAU
			rim_arc.append(Vector2(cos(a) * (w_rx - 1.5), water_y + sin(a) * (w_ry - 0.8)))
		draw_polyline(rim_arc, Color(1.0, 1.0, 1.0, 0.44), 1.6, true)

		# Tiny rising soaking bubbles when rice is submerged
		if rf > 0.05 and water_y < peak_y + 8.0:
			for b in _bubbles:
				var bp: float = fmod(_time * float(b["speed"]) + float(b["phase"]), 1.0)
				var bx: float = float(b["x"]) * clampf(w_rx / 50.0, 0.5, 1.0)
				var by: float = lerpf(minf(floor_y - 4.0, water_y + 12.0), water_y, bp)
				draw_circle(Vector2(bx, by), lerpf(1.2, 2.6, sin(bp * PI)), Color(1.0, 1.0, 1.0, sin(bp * PI) * 0.55))

		# Concentric water ripples from faucet/jug pour
		if ripple_strength > 0.02:
			for r_i in range(2):
				var rp: float = fmod(ripple_phase + float(r_i) * 0.5, 1.0)
				var ring := PackedVector2Array()
				for k in range(24):
					var a: float = (float(k) / 24.0) * TAU
					ring.append(Vector2(cos(a) * w_rx * lerpf(0.15, 0.88, rp), water_y + sin(a) * w_ry * lerpf(0.15, 0.88, rp)))
				draw_polyline(ring, Color(0.95, 0.99, 1.0, (1.0 - rp) * ripple_strength * 0.62), 2.0, true)

		# Swirling vortex arcs when stirred with spoon
		if swirl_strength > 0.02:
			for arm in range(3):
				var base_a: float = swirl_angle + float(arm) * (TAU / 3.0)
				var sp_pts := PackedVector2Array()
				for s in range(10):
					var t: float = float(s) / 9.0
					var ang: float = base_a + t * 2.2
					var rr: float = lerpf(0.16, 0.80, t)
					sp_pts.append(Vector2(cos(ang) * w_rx * rr, water_y + sin(ang) * w_ry * rr))
				draw_polyline(sp_pts, Color(1.0, 0.98, 0.92, swirl_strength * 0.52), 2.2, true)
