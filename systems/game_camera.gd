extends Camera2D

@export var follow_target: Node2D
@export var follow_smoothing: float = 10.0

var _trauma: float = 0.0
var _shake_decay: float = 2.4


func _ready() -> void:
	EventBus.camera_shake_requested.connect(_on_shake_requested)
	limit_smoothed = true


func set_map_limits(rect: Rect2) -> void:
	limit_left = int(rect.position.x)
	limit_top = int(rect.position.y)
	limit_right = int(rect.end.x)
	limit_bottom = int(rect.end.y)


func _process(delta: float) -> void:
	if follow_target != null and is_instance_valid(follow_target):
		var to_mouse := (get_global_mouse_position() - follow_target.global_position) * 0.14
		var look_ahead := to_mouse.limit_length(44.0)
		var desired := follow_target.global_position + look_ahead
		global_position = global_position.lerp(desired, 1.0 - exp(-follow_smoothing * delta))

	if _trauma > 0.0:
		_trauma = maxf(0.0, _trauma - _shake_decay * delta)
		var mag := _trauma * _trauma * 16.0
		offset = Vector2(randf_range(-mag, mag), randf_range(-mag, mag))
	else:
		offset = Vector2.ZERO


func _on_shake_requested(trauma: float) -> void:
	_trauma = minf(1.0, _trauma + trauma)
