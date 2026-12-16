extends Node2D

@onready var hitbox: HitboxComponent = $HitboxComponent

var _pulse: float = 0.0


func on_pool_acquire() -> void:
	hitbox.reset_hits()
	hitbox.set_active(true)


func on_pool_release() -> void:
	hitbox.set_active(false)


func update_damage(dmg: float, hit_cd: float) -> void:
	hitbox.damage = dmg
	hitbox.hit_cooldown = hit_cd
	hitbox.knockback_force = 120.0
	hitbox.use_radial_knockback = true


func _process(delta: float) -> void:
	_pulse += delta * 6.5
	queue_redraw()


func _draw() -> void:
	var r := 10.0 + sin(_pulse) * 1.4
	draw_circle(Vector2.ZERO, r + 9.0, Color(0.28, 0.65, 0.98, 0.22))
	draw_circle(Vector2.ZERO, r + 3.0, Color(0.45, 0.85, 1.0, 0.48))

	# Ghostly hitodama flame tail
	var tail := PackedVector2Array([
		Vector2(-6, 0),
		Vector2(6, 0),
		Vector2(0, -16 - sin(_pulse * 1.4) * 3.0),
	])
	draw_colored_polygon(tail, Color(0.55, 0.92, 1.0, 0.75))
	draw_circle(Vector2.ZERO, 6.0, Color(0.92, 0.98, 1.0, 0.95))
