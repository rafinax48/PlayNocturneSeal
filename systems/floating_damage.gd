extends Node2D

@onready var label: Label = $Label

var _lifetime: float = 0.55
var _max_lifetime: float = 0.55
var _velocity: Vector2 = Vector2.ZERO


func on_pool_acquire() -> void:
	_lifetime = 0.55
	modulate.a = 1.0
	scale = Vector2.ONE


func setup(amount: float, is_crit: bool, is_player_hit: bool) -> void:
	_max_lifetime = 0.65 if is_crit else 0.5
	_lifetime = _max_lifetime
	_velocity = Vector2(randf_range(-24.0, 24.0), -58.0 if is_crit else -42.0)

	label.text = str(maxi(1, roundi(amount))) + ("!" if is_crit else "")
	if is_player_hit:
		label.modulate = Color(1.0, 0.25, 0.35, 1.0)
		scale = Vector2(1.15, 1.15)
	elif is_crit:
		label.modulate = Color(1.0, 0.85, 0.32, 1.0)
		scale = Vector2(1.3, 1.3)
	else:
		label.modulate = Color(0.92, 0.9, 0.98, 1.0)
		scale = Vector2(0.95, 0.95)


func _process(delta: float) -> void:
	_lifetime -= delta
	position += _velocity * delta
	_velocity.y += 65.0 * delta

	var t := clampf(_lifetime / _max_lifetime, 0.0, 1.0)
	modulate.a = t
	if _lifetime <= 0.0:
		PoolManager.release(self)
