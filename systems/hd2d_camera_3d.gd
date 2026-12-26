extends Camera3D

@export var follow_target: Node3D
@export var follow_speed: float = 6.8
@export var min_bounds: Vector2 = Vector2(-19.5, -15.8)
@export var max_bounds: Vector2 = Vector2(19.5, 11.4)

@export var camera_fov: float = 28.0
@export var camera_offset: Vector3 = Vector3(0.0, 8.8, 19.8)
@export var look_offset: Vector3 = Vector3(0.0, 1.25, -1.0)

var _tracked_focus: Vector3 = Vector3.ZERO
var _trauma: float = 0.0
var _target_fov: float = 28.0
var _target_camera_offset: Vector3 = Vector3(0.0, 8.8, 19.8)
var _target_look_offset: Vector3 = Vector3(0.0, 1.25, -1.0)


func _ready() -> void:
	fov = camera_fov
	_target_fov = camera_fov
	_target_camera_offset = camera_offset
	_target_look_offset = look_offset
	near = 0.2
	far = 140.0
	if EventBus.has_signal(&"camera_shake_requested"):
		EventBus.camera_shake_requested.connect(_on_shake_requested)
	snap_to_target()


func set_boss_colossus_view(enabled: bool) -> void:
	if enabled:
		_target_fov = 36.0
		_target_camera_offset = Vector3(0.0, 8.0, 21.8)
		_target_look_offset = Vector3(0.0, 2.85, -3.8)
	else:
		_target_fov = camera_fov
		_target_camera_offset = Vector3(0.0, 8.8, 19.8)
		_target_look_offset = Vector3(0.0, 1.25, -1.0)


func set_bounds(min_xz: Vector2, max_xz: Vector2) -> void:
	min_bounds = min_xz
	max_bounds = max_xz
	snap_to_target()


func snap_to_target() -> void:
	if follow_target == null:
		return
	_tracked_focus = _clamped_focus(follow_target.global_position)
	_apply_transform(Vector3.ZERO)


func _on_shake_requested(amount: float) -> void:
	_trauma = minf(1.0, _trauma + amount)


func _process(delta: float) -> void:
	if follow_target == null or not is_instance_valid(follow_target):
		return
	var desired := _clamped_focus(follow_target.global_position)
	_tracked_focus = _tracked_focus.lerp(desired, clampf(delta * follow_speed, 0.0, 1.0))
	fov = lerpf(fov, _target_fov, clampf(delta * 2.8, 0.0, 1.0))
	camera_offset = camera_offset.lerp(_target_camera_offset, clampf(delta * 2.8, 0.0, 1.0))
	look_offset = look_offset.lerp(_target_look_offset, clampf(delta * 2.8, 0.0, 1.0))

	var shake_off := Vector3.ZERO
	if _trauma > 0.0:
		_trauma = maxf(0.0, _trauma - delta * 2.4)
		var mag := _trauma * _trauma * 0.42
		shake_off = Vector3(randf_range(-mag, mag), randf_range(-mag * 0.5, mag * 0.5), 0.0)

	_apply_transform(shake_off)


func _clamped_focus(pos: Vector3) -> Vector3:
	return Vector3(
		clampf(pos.x, min_bounds.x, max_bounds.x),
		pos.y,
		clampf(pos.z, min_bounds.y, max_bounds.y)
	)


func _apply_transform(shake_off: Vector3) -> void:
	global_position = _tracked_focus + camera_offset + shake_off
	look_at(_tracked_focus + look_offset, Vector3.UP)
