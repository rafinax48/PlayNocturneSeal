extends Node2D

@onready var hitbox: HitboxComponent = $HitboxComponent

var _direction: Vector2 = Vector2.RIGHT
var _speed: float = 540.0
var _pierce_left: int = 1
var _lifetime: float = 1.6


func _ready() -> void:
	hitbox.hit_landed.connect(_on_hit_landed)


func on_pool_acquire() -> void:
	_lifetime = 1.6
	_pierce_left = 1
	hitbox.reset_hits()
	hitbox.set_active(true)


func on_pool_release() -> void:
	hitbox.set_active(false)


func launch(dir: Vector2, speed: float, dmg: float, is_crit: bool, pierce: int) -> void:
	_direction = dir.normalized()
	_speed = speed
	_pierce_left = maxi(1, pierce)
	_lifetime = 1.6
	rotation = _direction.angle()

	hitbox.damage = dmg
	hitbox.is_crit = is_crit
	hitbox.knockback_force = 95.0
	hitbox.use_radial_knockback = false
	hitbox.knockback_direction = _direction
	hitbox.reset_hits()
	hitbox.set_active(true)
	queue_redraw()


func _physics_process(delta: float) -> void:
	global_position += _direction * _speed * delta
	_lifetime -= delta
	if _lifetime <= 0.0:
		PoolManager.release(self)


func _on_hit_landed(_hurtbox: HurtboxComponent) -> void:
	_pierce_left -= 1
	if _pierce_left <= 0:
		PoolManager.release(self)


func _draw() -> void:
	# Glowing aura behind talisman
	draw_circle(Vector2.ZERO, 12.0, Color(0.95, 0.22, 0.38, 0.25))

	# Trailing spirit ribbon
	draw_line(Vector2(-24, 0), Vector2(-6, 0), Color(0.98, 0.42, 0.56, 0.72), 3.0)

	# Consecrated Ofuda paper slip
	var paper := PackedVector2Array([
		Vector2(-9, -4.5),
		Vector2(10, -4.5),
		Vector2(12, 0),
		Vector2(10, 4.5),
		Vector2(-9, 4.5),
	])
	draw_colored_polygon(paper, Color(0.96, 0.92, 0.86, 1.0))
	draw_polyline(paper + PackedVector2Array([paper[0]]), Color(0.92, 0.2, 0.36, 0.95), 1.2)

	# Crimson seal strokes
	draw_line(Vector2(-5, 0), Vector2(6, 0), Color(0.88, 0.12, 0.28, 1.0), 1.8)
	draw_line(Vector2(1, -2.8), Vector2(1, 2.8), Color(0.88, 0.12, 0.28, 1.0), 1.4)
