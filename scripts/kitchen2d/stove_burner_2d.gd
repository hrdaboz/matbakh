class_name StoveBurner2D
extends Node2D
## Authentic 2D Gas Stove Burner ("الشولة") with multi-layered animated blue-amber
## gas flame jets, glowing heat halo, and a rotatable brass/cast-iron stove dial (0-5).

signal burner_cycled()

var heat_level: int = 0
var _time: float = 0.0
var _dial_angle: float = -PI * 0.75
var dial_offset: Vector2 = Vector2(0.0, 92.0)
var _dial_radius: float = 12.5
var _dial_hovered: bool = false


func set_dial_offset(off: Vector2) -> void:
	dial_offset = off
	queue_redraw()


func set_heat_level(lvl: int) -> void:
	heat_level = clampi(lvl, 0, 5)
	queue_redraw()


func is_dial_hit(global_pt: Vector2) -> bool:
	return global_pt.distance_to(global_position + dial_offset) <= _dial_radius + 14.0


func set_dial_hovered(h: bool) -> void:
	if _dial_hovered != h:
		_dial_hovered = h
		queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	var target_ang: float = lerpf(-PI * 0.75, PI * 0.75, float(heat_level) / 5.0)
	_dial_angle = lerpf(_dial_angle, target_ang, 1.0 - exp(-16.0 * delta))
	if heat_level > 0 or absf(_dial_angle - target_ang) > 0.005:
		queue_redraw()


func _draw_smooth_circle(center: Vector2, radius: float, col: Color, oval_y: float = 1.0) -> void:
	var pts := PackedVector2Array()
	var steps := 48
	for i in range(steps):
		var a: float = (float(i) / float(steps)) * TAU
		pts.append(center + Vector2(cos(a) * radius, sin(a) * radius * oval_y))
	draw_colored_polygon(pts, col)
	draw_polyline(pts + PackedVector2Array([pts[0]]), Color(col.r, col.g, col.b, col.a * 0.75), 1.0, true)


func _draw() -> void:
	# 1. Animated Multi-Layered Gas Burner Ring (under pot)
	if heat_level > 0:
		var strength: float = 0.35 + float(heat_level) * 0.16
		# Soft warm radial heat glow beneath pot
		_draw_smooth_circle(Vector2(0, 4), 66.0 * strength, Color(1.0, 0.48, 0.12, 0.14 + float(heat_level) * 0.03), 0.45)
		_draw_smooth_circle(Vector2(0, 4), 45.0 * strength, Color(0.24, 0.62, 1.0, 0.18 + float(heat_level) * 0.03), 0.45)

		# 12 individual curved blue gas flame jets around the circular burner ring
		var num_jets: int = 12
		for i in range(num_jets):
			var a: float = (float(i) / float(num_jets)) * TAU
			var base_x: float = cos(a) * 44.0
			var base_y: float = sin(a) * 14.0 + 4.0
			var flicker: float = 0.84 + 0.18 * sin(_time * 24.0 + float(i) * 1.7) + 0.08 * cos(_time * 39.0 - float(i) * 2.3)
			var h: float = (14.0 + float(heat_level) * 4.5) * flicker
			var sway: float = cos(a) * (4.0 + float(heat_level) * 1.2) + sin(_time * 18.0 + float(i)) * 1.6

			if heat_level >= 3:
				var tip_pts := PackedVector2Array([
					Vector2(base_x - 5.5, base_y),
					Vector2(base_x + sway * 1.15, base_y - h * 1.12),
					Vector2(base_x + 5.5, base_y),
				])
				draw_colored_polygon(tip_pts, Color(1.0, 0.56, 0.14, 0.45 + float(heat_level - 2) * 0.12))

			var blue_pts := PackedVector2Array([
				Vector2(base_x - 6.0, base_y + 1.0),
				Vector2(base_x + sway, base_y - h),
				Vector2(base_x + 6.0, base_y + 1.0),
			])
			draw_colored_polygon(blue_pts, Color(0.18, 0.58, 1.0, 0.88))

			var core_pts := PackedVector2Array([
				Vector2(base_x - 3.0, base_y + 1.0),
				Vector2(base_x + sway * 0.7, base_y - h * 0.62),
				Vector2(base_x + 3.0, base_y + 1.0),
			])
			draw_colored_polygon(core_pts, Color(0.74, 0.95, 1.0, 0.92))

	# 2. Silky Anti-Aliased Brushed Stainless Stove Knob Seated Flush inside Curved Front Socket
	var dc: Vector2 = dial_offset
	var oy: float = 0.72
	_draw_smooth_circle(dc + Vector2(1.5, 4.0), _dial_radius + 2.5, Color(0.06, 0.05, 0.05, 0.52), oy)
	_draw_smooth_circle(dc, _dial_radius + 2.5, Color("#24282E"), oy)
	var outer_ring := Color("#F5CF7E") if _dial_hovered else Color("#8E96A0")
	_draw_smooth_circle(dc, _dial_radius + 1.0, outer_ring, oy)
	_draw_smooth_circle(dc + Vector2(0, 1.8), _dial_radius - 1.2, Color("#4D535C"), oy)
	_draw_smooth_circle(dc, _dial_radius - 2.6, Color("#C4CBD4"), oy)
	draw_arc(dc, _dial_radius - 3.6, -PI * 0.9, -PI * 0.15, 32, Color(0.97, 0.99, 1.0, 0.85), 2.0, true)
	_draw_smooth_circle(dc, _dial_radius - 7.5, Color("#A1A9B4"), oy)
	draw_arc(dc, _dial_radius - 7.5, 0.15, PI * 0.9, 28, Color(0.32, 0.35, 0.40, 0.60), 1.4, true)

	# 6 heat tick marks (0..5) around the upper dial collar
	for t in range(6):
		var ta: float = lerpf(-PI * 0.75, PI * 0.75, float(t) / 5.0) - PI * 0.5
		var tp: Vector2 = dc + Vector2(cos(ta), sin(ta) * oy) * (_dial_radius + 6.5)
		var active: bool = (t > 0 and t <= heat_level)
		var dot_col: Color = Color("#FF6A24") if active else (Color("#8B929E") if t > 0 else Color("#EAEDF2"))
		_draw_smooth_circle(tp, 3.2 if active else 2.2, dot_col, 1.0)

	# Raised metallic grip bar across knob face
	var ptr_dir := Vector2(cos(_dial_angle - PI * 0.5), sin(_dial_angle - PI * 0.5) * oy)
	var perp := Vector2(-ptr_dir.y, ptr_dir.x).normalized()
	var sh_pts := PackedVector2Array([
		dc - ptr_dir * 9.5 - perp * 3.2 + Vector2(1.0, 1.8),
		dc + ptr_dir * 11.0 - perp * 2.0 + Vector2(1.0, 1.8),
		dc + ptr_dir * 11.0 + perp * 2.0 + Vector2(1.0, 1.8),
		dc - ptr_dir * 9.5 + perp * 3.2 + Vector2(1.0, 1.8),
	])
	draw_colored_polygon(sh_pts, Color(0.18, 0.20, 0.24, 0.52))
	var bar_pts := PackedVector2Array([
		dc - ptr_dir * 9.5 - perp * 2.8,
		dc + ptr_dir * 11.0 - perp * 1.9,
		dc + ptr_dir * 11.0 + perp * 1.9,
		dc - ptr_dir * 9.5 + perp * 2.8,
	])
	draw_colored_polygon(bar_pts, Color("#EBF0F5"))
	draw_line(dc - ptr_dir * 8.5, dc + ptr_dir * 9.8, Color("#FFFFFF"), 1.3, true)
	var notch_col := (Color("#FF6820") if heat_level >= 3 else Color("#2898FF")) if heat_level > 0 else Color("#3A3F47")
	_draw_smooth_circle(dc + ptr_dir * 8.0, 2.4, notch_col, 1.0)
