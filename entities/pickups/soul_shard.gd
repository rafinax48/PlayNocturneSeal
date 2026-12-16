extends Area2D

var xp_value: int = 5

var _magnet_target: Node2D = null
var _pull_speed: float = 120.0
var _bob_time: float = 0.0
var _collected: bool = false


func _ready() -> void:
	_bob_time = randf() * TAU


func on_pool_acquire() -> void:
	_magnet_target = null
	_pull_speed = 140.0
	_collected = false
	set_deferred(&"monitorable", true)


func on_pool_release() -> void:
	_magnet_target = null
	set_deferred(&"monitorable", false)


func configure(value: int) -> void:
	xp_value = maxi(1, value)
	queue_redraw()


func add_merged_xp(amount: int) -> void:
	xp_value += amount
	queue_redraw()


func magnetize_to(target: Node2D) -> void:
	if _collected:
		return
	if _magnet_target == null:
		_magnet_target = target


func _physics_process(delta: float) -> void:
	_bob_time += delta * 4.5
	if _magnet_target != null and is_instance_valid(_magnet_target) and not _collected:
		_pull_speed = minf(680.0, _pull_speed + 980.0 * delta)
		var to_target := _magnet_target.global_position - global_position
		var dist := to_target.length()
		if dist <= 18.0:
			_collected = true
			EventBus.xp_collected.emit(xp_value)
			PoolManager.release(self)
			return
		global_position += (to_target / dist) * _pull_speed * delta
	queue_redraw()


func _draw() -> void:
	var col := Color(0.32, 0.85, 0.98, 1.0)
	if xp_value >= 30:
		col = Color(0.98, 0.8, 0.3, 1.0)
	elif xp_value >= 10:
		col = Color(0.76, 0.42, 0.98, 1.0)

	var y := sin(_bob_time) * 2.0
	var s := 6.5 if xp_value >= 30 else (5.2 if xp_value >= 10 else 4.2)

	draw_circle(Vector2(0, y), s + 3.5, Color(col.r, col.g, col.b, 0.25))
	var diamond := PackedVector2Array([
		Vector2(0, -s * 1.35 + y),
		Vector2(s * 0.85, y),
		Vector2(0, s * 1.35 + y),
		Vector2(-s * 0.85, y),
	])
	draw_colored_polygon(diamond, col)
	draw_circle(Vector2(0, y - s * 0.2), s * 0.3, Color(1, 1, 1, 0.85))
