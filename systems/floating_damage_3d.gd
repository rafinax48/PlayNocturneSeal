extends Label3D

var _elapsed: float = 0.0
var _duration: float = 0.55
var _released: bool = false


func on_pool_acquire() -> void:
	_elapsed = 0.0
	_released = false
	modulate.a = 1.0
	outline_modulate.a = 1.0


func on_pool_release() -> void:
	_released = true


func setup(amount: float, is_crit: bool, is_player_hit: bool) -> void:
	text = str(roundi(amount)) + ("!" if is_crit else "")
	_elapsed = 0.0
	_duration = 0.65 if is_crit else 0.52

	if is_player_hit:
		modulate = Color(1.0, 0.28, 0.38, 1.0)
		font_size = 30
	elif is_crit:
		modulate = Color(1.0, 0.86, 0.34, 1.0)
		font_size = 34
	else:
		modulate = Color(0.96, 0.94, 1.0, 1.0)
		font_size = 26
	outline_modulate = Color(0.05, 0.02, 0.1, 1.0)


func _process(delta: float) -> void:
	if _released or not visible:
		return
	_elapsed += delta
	position.y += 1.45 * delta
	var t: float = clampf(_elapsed / _duration, 0.0, 1.0)
	var a: float = 1.0 - t * t
	modulate.a = a
	outline_modulate.a = a
	if _elapsed >= _duration:
		_released = true
		PoolManager.release(self)
