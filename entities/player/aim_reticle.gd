extends Node2D

var aim_direction: Vector2 = Vector2.RIGHT
var is_aim_locked: bool = false
var _pulse: float = 0.0


func _process(delta: float) -> void:
	_pulse += delta * 4.0
	queue_redraw()


func _draw() -> void:
	var dir := aim_direction.normalized()
	if dir.is_zero_approx():
		dir = Vector2.RIGHT
	var ang := dir.angle()

	var main_col := Color(0.98, 0.82, 0.35, 0.95) if is_aim_locked else Color(0.95, 0.28, 0.46, 0.92)
	var glow_col := Color(main_col.r, main_col.g, main_col.b, 0.32)

	# HoloCure-style directional arc orbiting player
	var orbit_r := 34.0
	draw_arc(Vector2.ZERO, orbit_r, ang - 0.45, ang + 0.45, 16, glow_col, 3.0)
	draw_arc(Vector2.ZERO, orbit_r, ang - 0.32, ang + 0.32, 12, main_col, 1.8)

	# Sharp arrow tip pointing along manual aim
	var tip := dir * (orbit_r + 11.0)
	var side := dir.orthogonal()
	var base_left := dir * (orbit_r + 1.0) + side * 5.5
	var base_right := dir * (orbit_r + 1.0) - side * 5.5
	draw_colored_polygon(PackedVector2Array([tip, base_left, base_right]), main_col)

	# Occult crosshair at mouse position (relative to player)
	var cursor := get_local_mouse_position()
	var r := 9.0 + sin(_pulse) * 1.0
	var diamond := PackedVector2Array([
		cursor + Vector2(0, -r),
		cursor + Vector2(r, 0),
		cursor + Vector2(0, r),
		cursor + Vector2(-r, 0),
		cursor + Vector2(0, -r),
	])
	draw_polyline(diamond, main_col, 1.5)
	draw_circle(cursor, 2.0, main_col)
