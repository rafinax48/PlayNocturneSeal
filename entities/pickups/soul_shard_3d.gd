extends Node3D

@onready var shard_mesh: MeshInstance3D = $ShardMesh

var xp_value: int = 5
var _target: Node3D
var _spin_time: float = 0.0
var _life: float = 28.0
var _released: bool = false


func on_pool_acquire() -> void:
	_released = false
	_life = 28.0
	_spin_time = randf_range(0.0, TAU)


func on_pool_release() -> void:
	_released = true
	_target = null


func setup(val: int, player_target: Node3D) -> void:
	xp_value = maxi(1, val)
	_target = player_target


func _physics_process(delta: float) -> void:
	if _released or not visible:
		return

	_spin_time += delta
	if shard_mesh != null:
		shard_mesh.rotation.y = _spin_time * 3.0
		shard_mesh.position.y = 0.36 + sin(_spin_time * 4.2) * 0.08

	_life -= delta
	if _life <= 0.0:
		_release_self()
		return

	if _target != null and is_instance_valid(_target):
		var dx: float = _target.global_position.x - global_position.x
		var dz: float = _target.global_position.z - global_position.z
		var dist_sq: float = dx * dx + dz * dz
		var pickup_r: float = float(_target.call(&"get_pickup_radius")) if _target.has_method(&"get_pickup_radius") else 3.5
		if dist_sq <= pickup_r * pickup_r:
			if dist_sq <= 0.25:
				EventBus.xp_collected.emit(xp_value)
				AudioManager.play_sfx(&"xp", 0.08)
				_release_self()
				return
			var inv_d: float = 1.0 / sqrt(dist_sq)
			global_position.x += dx * inv_d * 13.5 * delta
			global_position.z += dz * inv_d * 13.5 * delta


func _release_self() -> void:
	if _released:
		return
	_released = true
	PoolManager.release(self)
