extends Control

var _time: float = 0.0
var _embers: Array[Dictionary] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 26:
		_embers.append({
			"nx": randf(),
			"ny": randf(),
			"speed": randf_range(0.014, 0.042),
			"drift": randf_range(6.0, 18.0),
			"phase": randf() * TAU,
			"size": randf_range(1.1, 2.5),
			"is_crimson": i % 3 == 0,
		})


func _process(delta: float) -> void:
	_time += delta
	for ember in _embers:
		var ny: float = float(ember["ny"]) - float(ember["speed"]) * delta
		if ny < -0.04:
			ny = 1.04
			ember["nx"] = randf()
		ember["ny"] = ny
	queue_redraw()


func _draw() -> void:
	var s := size
	if s.x <= 1.0 or s.y <= 1.0:
		return

	# Deep obsidian-indigo night canvas
	var bg_pts := PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0.0), s, Vector2(0.0, s.y)])
	var bg_cols := PackedColorArray([
		Color("#08070D"),
		Color("#0F0A16"),
		Color("#150B14"),
		Color("#0B0911"),
	])
	draw_polygon(bg_pts, bg_cols)

	# Very soft ambient obsidian-indigo depth behind left typography
	var left_wash := Vector2(s.x * 0.28, s.y * 0.46)
	draw_circle(left_wash, minf(s.x, s.y) * 0.52, Color(0.06, 0.05, 0.11, 0.16))

	# Understated crimson moon aura behind the right character shrine
	var moon_pos := Vector2(s.x * 0.74, s.y * 0.46)
	var min_dim := minf(s.x, s.y)
	var breathe := 0.94 + 0.06 * sin(_time * 0.55)
	draw_circle(moon_pos, min_dim * 0.44 * breathe, Color(0.32, 0.06, 0.11, 0.045))
	draw_circle(moon_pos, min_dim * 0.31 * breathe, Color(0.48, 0.09, 0.15, 0.06))
	draw_circle(moon_pos, min_dim * 0.19, Color(0.60, 0.13, 0.19, 0.065))

	# Whisper-thin tarnished brass lunar halo line (non-rotating, understated)
	draw_arc(moon_pos, min_dim * 0.26, 0.0, TAU, 72, Color(0.788, 0.651, 0.420, 0.075), 1.0)

	# Subtle warm ash / ember motes in tarnished gold and muted crimson
	for ember in _embers:
		var x: float = float(ember["nx"]) * s.x + sin(_time * 0.85 + float(ember["phase"])) * float(ember["drift"])
		var y: float = float(ember["ny"]) * s.y
		var sz: float = float(ember["size"])
		var pulse: float = 0.55 + 0.45 * sin(_time * 1.6 + float(ember["phase"]))
		var alpha: float = (0.11 + 0.16 * pulse)
		var col: Color = Color(0.651, 0.169, 0.220, alpha) if bool(ember["is_crimson"]) else Color(0.788, 0.651, 0.420, alpha)
		draw_circle(Vector2(x, y), sz * 2.2, Color(col.r, col.g, col.b, alpha * 0.22))
		draw_circle(Vector2(x, y), sz, col)

	# Subtle ground darkening band for bottom metadata legibility
	var bot_y := s.y * 0.82
	var bot_pts := PackedVector2Array([Vector2(0.0, bot_y), Vector2(s.x, bot_y), s, Vector2(0.0, s.y)])
	var bot_cols := PackedColorArray([
		Color(0.03, 0.025, 0.045, 0.0),
		Color(0.03, 0.025, 0.045, 0.0),
		Color(0.03, 0.025, 0.045, 0.55),
		Color(0.03, 0.025, 0.045, 0.55),
	])
	draw_polygon(bot_pts, bot_cols)
