extends Node2D

@onready var hitbox: HitboxComponent = $HitboxComponent

var _lifetime: float = 0.24
var _max_lifetime: float = 0.24
var _arc_scale: float = 1.0
var _direction: Vector2 = Vector2.RIGHT


func on_pool_acquire() -> void:
	_lifetime = 0.24
	hitbox.reset_hits()
	hitbox.set_active(true)


func on_pool_release() -> void:
	hitbox.set_active(false)


func setup_arc(dir: Vector2, arc_scale: float, dmg: float, is_crit: bool, knockback: float) -> void:
	_direction = dir.normalized()
	_arc_scale = arc_scale
	_lifetime = _max_lifetime
	rotation = _direction.angle()
	scale = Vector2.ONE * _arc_scale

	hitbox.damage = dmg
	hitbox.is_crit = is_crit
	hitbox.knockback_force = knockback
	hitbox.use_radial_knockback = false
	hitbox.knockback_direction = _direction
	hitbox.status_effect = &"curse"
	hitbox.status_duration = 2.8
	hitbox.status_dps = dmg * 0.22
	hitbox.reset_hits()
	hitbox.set_active(true)
	queue_redraw()


func _physics_process(delta: float) -> void:
	global_position += _direction * 95.0 * delta
	_lifetime -= delta
	if _lifetime <= 0.10:
		hitbox.set_active(false)
	if _lifetime <= 0.0:
		PoolManager.release(self)
		return
	queue_redraw()


func _draw() -> void:
	var t := clampf(_lifetime / _max_lifetime, 0.0, 1.0)
	var alpha := t

	# Outer dark violet crescent glow
	draw_arc(Vector2(-14, 0), 46.0, -1.05, 1.05, 22, Color(0.62, 0.22, 0.94, 0.45 * alpha), 14.0 * t)
	# Sharp crimson anime blade edge
	draw_arc(Vector2(-10, 0), 46.0, -0.95, 0.95, 22, Color(0.98, 0.25, 0.45, 0.95 * alpha), 6.0 * t)
	# Bright core glint
	draw_arc(Vector2(-8, 0), 46.0, -0.7, 0.7, 16, Color(1.0, 0.88, 0.94, 0.9 * alpha), 2.2 * t)
