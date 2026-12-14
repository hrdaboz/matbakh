class_name PourStream2D
extends Node2D
## Multi-layered animated 2D water / liquid pour arc with:
## - Gravity-parabolic flow tapering from spout to vessel rim
## - Shimmering animated specular highlight streaks flowing downward
## - Translucent outer liquid body + frothy impact foam ring + splash droplets

var is_pouring: bool = false
var is_oil: bool = false
var spout_pos: Vector2 = Vector2.ZERO
var target_pos: Vector2 = Vector2.ZERO
var _time: float = 0.0


func set_stream(active: bool, p_spout: Vector2, p_target: Vector2, p_is_oil: bool = false) -> void:
	is_pouring = active
	spout_pos = p_spout
	target_pos = p_target
	is_oil = p_is_oil
	visible = active
	if active:
		queue_redraw()


func _process(delta: float) -> void:
	if not is_pouring:
		return
	_time += delta
	queue_redraw()


func _draw() -> void:
	if not is_pouring:
		return

	var base_col := Color(0.95, 0.76, 0.22, 0.84) if is_oil else Color(0.46, 0.84, 0.98, 0.78)
	var mid_col := Color(1.0, 0.92, 0.56, 0.90) if is_oil else Color(0.76, 0.95, 1.0, 0.88)
	var core_col := Color(1.0, 0.98, 0.84, 0.95) if is_oil else Color(0.96, 0.99, 1.0, 0.95)

	var steps: int = 18
	var center_pts := PackedVector2Array()

	# Bezier control point for natural parabolic arc out of pitcher spout
	var ctrl := Vector2(lerpf(spout_pos.x, target_pos.x, 0.42), minf(spout_pos.y, target_pos.y) - 10.0)

	for i in range(steps + 1):
		var t: float = float(i) / float(steps)
		var omt: float = 1.0 - t
		var p: Vector2 = (omt * omt) * spout_pos + (2.0 * omt * t) * ctrl + (t * t) * target_pos
		var wave: float = sin(t * 14.0 - _time * 24.0) * (1.0 + t * 1.1)
		p.x += wave
		center_pts.append(p)

	# Outer liquid stream body (anti-aliased tapered segments — zero polygon triangulation warnings)
	for i in range(steps):
		var t0: float = float(i) / float(steps)
		var w: float = lerpf(13.0, 7.2, t0) + (2.4 if t0 > 0.88 else 0.0)
		draw_line(center_pts[i], center_pts[i + 1], base_col, w, true)
		draw_circle(center_pts[i], w * 0.48, base_col)

	# Inner bright ribbon streams travelling downward
	for i in range(steps):
		var t0: float = float(i) / float(steps)
		var t1: float = float(i + 1) / float(steps)
		var phase: float = fmod(t0 * 3.0 - _time * 4.5, 1.0)
		if phase < 0.0:
			phase += 1.0
		var streak_w: float = lerpf(3.2, 1.8, t0)
		var c: Color = core_col if phase > 0.45 else mid_col
		draw_line(center_pts[i], center_pts[i + 1], c, streak_w, true)
		var off_x: float = sin(t0 * 10.0 - _time * 18.0) * 1.6
		draw_line(center_pts[i] + Vector2(off_x, 0), center_pts[i + 1] + Vector2(off_x, 0), mid_col, streak_w * 0.6, true)

	# Animated impact foam ellipse & splash crown at landing target
	var pulse: float = 0.85 + 0.25 * sin(_time * 28.0)
	var foam_col := Color(1.0, 0.96, 0.80, 0.72) if is_oil else Color(0.92, 0.99, 1.0, 0.78)
	var foam_pts := PackedVector2Array()
	for k in range(16):
		var a: float = (float(k) / 16.0) * TAU
		foam_pts.append(target_pos + Vector2(cos(a) * 14.0 * pulse, sin(a) * 5.0 * pulse))
	draw_colored_polygon(foam_pts, foam_col)

	# Tiny dancing splash droplets around entry point
	for d in range(5):
		var dp: float = fmod(_time * 3.2 + float(d) * 0.2, 1.0)
		var dx: float = (float(d) - 2.0) * 8.5 * (0.4 + dp * 0.8)
		var dy: float = -sin(dp * PI) * 16.0
		draw_circle(target_pos + Vector2(dx, dy), lerpf(2.8, 1.0, dp), core_col)
