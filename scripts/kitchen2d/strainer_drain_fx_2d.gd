class_name StrainerDrainFX2D
extends Node2D
## Procedural multi-stream water draining & droplet VFX underneath the wire-mesh Rice Strainer.
## Shows 11 translucent water jets + gravity droplets + bottom sink foam while rice drains.

var intensity: float = 0.0 # 0.0 = off, 0.1..1.0 = draining flow strength
var _time: float = 0.0


func set_drain_intensity(val: float) -> void:
	intensity = clampf(val, 0.0, 1.0)
	visible = intensity > 0.01
	if visible:
		queue_redraw()


func _process(delta: float) -> void:
	if intensity <= 0.01:
		visible = false
		return
	_time += delta
	queue_redraw()


func _draw() -> void:
	if intensity <= 0.01:
		return

	var base_a: float = clampf(intensity, 0.0, 1.0)
	var stream_col := Color(0.55, 0.88, 0.99, 0.58 * base_a)
	var core_col := Color(0.92, 0.98, 1.0, 0.82 * base_a)
	var drop_col := Color(0.84, 0.96, 1.0, 0.88 * base_a)

	# 11 multi-stream thin jets dripping from bottom curvature of wire mesh down to sink basin
	var count: int = 11
	var drop_dist: float = lerpf(28.0, 62.0, base_a)
	for i in range(count):
		var frac: float = (float(i) / float(count - 1)) * 2.0 - 1.0 # -1.0 .. +1.0
		var sx: float = frac * 42.0
		var sy: float = -absf(frac) * 9.0 + 4.0
		var converge_x: float = sx * 0.72 + sin(_time * 9.0 + float(i) * 1.7) * 2.2
		var ey: float = sy + drop_dist * (0.78 + 0.22 * sin(float(i) * 2.1 + _time * 5.0))

		var seg_w: float = lerpf(1.4, 3.2, base_a) * (1.0 - 0.3 * absf(frac))
		draw_line(Vector2(sx, sy), Vector2(converge_x, ey), stream_col, seg_w, true)

		# Moving specular tear-streaks travelling downward along each mesh jet
		for k in range(2):
			var ph: float = fmod(_time * (2.6 + float(i % 3) * 0.45) + float(i) * 0.19 + float(k) * 0.5, 1.0)
			var py: float = lerpf(sy + 2.0, ey + 6.0, ph)
			var px: float = lerpf(sx, converge_x, ph)
			var r: float = lerpf(2.8, 1.4, ph) * (0.65 + 0.35 * base_a)
			draw_circle(Vector2(px, py), r, core_col)
			if ph > 0.15:
				draw_line(Vector2(px, py - 4.0), Vector2(px, py), drop_col, maxf(1.0, r * 0.9), true)

	# Soft splash foam puddle right beneath the strainer
	var pool_y: float = drop_dist + 4.0
	var pulse: float = 0.88 + 0.18 * sin(_time * 16.0)
	var pool_pts := PackedVector2Array()
	for p in range(18):
		var a: float = (float(p) / 18.0) * TAU
		pool_pts.append(Vector2(cos(a) * 34.0 * pulse, pool_y + sin(a) * 7.5 * pulse))
	draw_colored_polygon(pool_pts, Color(0.68, 0.92, 1.0, 0.28 * base_a))
	draw_polyline(pool_pts + PackedVector2Array([pool_pts[0]]), Color(0.92, 0.99, 1.0, 0.45 * base_a), 1.4, true)
