class_name LiquidSurfaceFX2D
extends Node2D
## Draws realistic 2D surface water ripples, swirling spoon vortex lines,
## submerged floating sparkles, and gentle rising steam wisps inside a pot or Sahfah bowl.

var radius_x: float = 54.0
var radius_y: float = 14.0
var liquid_color: Color = Color(0.55, 0.85, 0.96, 0.45)
var swirl_strength: float = 0.0
var swirl_angle: float = 0.0
var ripple_strength: float = 0.0
var ripple_phase: float = 0.0
var active: bool = false


func setup(rx: float, ry: float) -> void:
	radius_x = rx
	radius_y = ry


func pulse_ripple(amount: float = 0.85) -> void:
	ripple_strength = clampf(maxf(ripple_strength, amount), 0.0, 1.4)
	queue_redraw()


func pulse_swirl(delta_ang: float) -> void:
	swirl_strength = clampf(swirl_strength + absf(delta_ang) * 0.45, 0.0, 1.0)
	swirl_angle += delta_ang
	queue_redraw()


func _process(delta: float) -> void:
	if not active:
		return
	var dirty: bool = false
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
	if not active:
		return

	# 1. Translucent liquid meniscus disc
	var pts := PackedVector2Array()
	for i in range(28):
		var a: float = (float(i) / 28.0) * TAU
		pts.append(Vector2(cos(a) * radius_x, sin(a) * radius_y))
	draw_colored_polygon(pts, liquid_color)

	# Crisp bright specular highlight arc along liquid edge
	var edge_pts := PackedVector2Array()
	for i in range(18):
		var a: float = lerpf(0.25, PI - 0.25, float(i) / 17.0)
		edge_pts.append(Vector2(cos(a) * (radius_x - 3.0), sin(a) * (radius_y - 1.5)))
	draw_polyline(edge_pts, Color(1.0, 1.0, 1.0, 0.34), 1.6, true)

	# 2. Concentric expanding impact ripples (during pouring or splashing)
	if ripple_strength > 0.02:
		for r_idx in range(2):
			var rp: float = fmod(ripple_phase + float(r_idx) * 0.5, 1.0)
			var rx_i: float = radius_x * lerpf(0.18, 0.88, rp)
			var ry_i: float = radius_y * lerpf(0.18, 0.88, rp)
			var ring := PackedVector2Array()
			for k in range(22):
				var a: float = (float(k) / 22.0) * TAU
				ring.append(Vector2(cos(a) * rx_i, sin(a) * ry_i))
			var alpha: float = (1.0 - rp) * ripple_strength * 0.55
			draw_polyline(ring, Color(0.95, 0.99, 1.0, alpha), 2.0, true)

	# 3. Animated spiral stirring streaks while moving the wooden spoon inside
	if swirl_strength > 0.02:
		for arm in range(3):
			var base_a: float = swirl_angle + float(arm) * (TAU / 3.0)
			var sp_pts := PackedVector2Array()
			for s in range(12):
				var t: float = float(s) / 11.0
				var ang: float = base_a + t * 2.4
				var rr: float = lerpf(0.16, 0.82, t)
				sp_pts.append(Vector2(cos(ang) * radius_x * rr, sin(ang) * radius_y * rr))
			draw_polyline(sp_pts, Color(1.0, 0.97, 0.88, swirl_strength * 0.52), 2.4, true)
