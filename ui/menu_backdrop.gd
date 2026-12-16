extends Control

var _time: float = 0.0
var _embers: Array[Dictionary] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 28:
		_embers.append({
			"nx": randf(),
			"ny": randf(),
			"speed": randf_range(0.025, 0.075),
			"drift": randf_range(8.0, 22.0),
			"phase": randf() * TAU,
			"size": randf_range(1.6, 3.6),
			"is_crimson": i % 3 == 0,
		})


func _process(delta: float) -> void:
	_time += delta
	for ember in _embers:
		var ny := float(ember["ny"]) - float(ember["speed"]) * delta
		if ny < -0.05:
			ny = 1.05
			ember["nx"] = randf()
		ember["ny"] = ny
	queue_redraw()


func _draw() -> void:
	var s := size
	if s.x <= 1.0 or s.y <= 1.0:
		return

	# Deep midnight-indigo gradient backdrop
	var bg_pts := PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0), s, Vector2(0, s.y)])
	var bg_cols := PackedColorArray([
		Color(0.028, 0.020, 0.060, 1.0),
		Color(0.052, 0.028, 0.095, 1.0),
		Color(0.078, 0.036, 0.125, 1.0),
		Color(0.036, 0.024, 0.072, 1.0),
	])
	draw_polygon(bg_pts, bg_cols)

	# Crimson moon aura behind right tarot card
	var center := Vector2(s.x * 0.72, s.y * 0.48)
	draw_circle(center, minf(s.x, s.y) * 0.34, Color(0.55, 0.12, 0.28, 0.09))
	draw_circle(center, minf(s.x, s.y) * 0.22, Color(0.75, 0.22, 0.42, 0.08))

	# Rotating occult magic seal
	var outer_r := minf(s.x, s.y) * 0.32
	var inner_r := outer_r * 0.72
	draw_arc(center, outer_r, 0.0, TAU, 64, Color(0.62, 0.28, 0.92, 0.18), 2.0)
	draw_arc(center, outer_r - 10.0, 0.0, TAU, 64, Color(0.92, 0.24, 0.42, 0.15), 1.2)
	draw_arc(center, inner_r, 0.0, TAU, 48, Color(0.68, 0.36, 0.96, 0.2), 1.5)

	var rot_a := _time * 0.14
	var rot_b := -_time * 0.22
	for i in 12:
		var ang := rot_a + float(i) * (TAU / 12.0)
		var p1 := center + Vector2.from_angle(ang) * (outer_r - 12.0)
		var p2 := center + Vector2.from_angle(ang) * (outer_r + 6.0)
		draw_line(p1, p2, Color(0.92, 0.3, 0.48, 0.22), 1.5)

	# Inscribed rotating star diamond
	var star_pts := PackedVector2Array()
	for i in 5:
		var ang := rot_b + float(i % 4) * (TAU / 4.0)
		star_pts.append(center + Vector2.from_angle(ang) * inner_r)
	draw_polyline(star_pts, Color(0.86, 0.28, 0.52, 0.18), 1.5)

	# Rising spirit embers
	for ember in _embers:
		var x := float(ember["nx"]) * s.x + sin(_time * 1.4 + float(ember["phase"])) * float(ember["drift"])
		var y := float(ember["ny"]) * s.y
		var sz := float(ember["size"])
		var alpha := 0.28 + 0.22 * sin(_time * 2.5 + float(ember["phase"]))
		var col := Color(0.96, 0.32, 0.48, alpha) if bool(ember["is_crimson"]) else Color(0.66, 0.42, 0.98, alpha)
		draw_circle(Vector2(x, y), sz * 2.1, Color(col.r, col.g, col.b, alpha * 0.3))
		draw_circle(Vector2(x, y), sz, col)
