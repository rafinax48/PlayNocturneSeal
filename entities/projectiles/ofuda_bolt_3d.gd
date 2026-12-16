extends Node3D

@onready var visual_pivot: Node3D = $VisualPivot

var _direction: Vector3 = Vector3.RIGHT
var _speed: float = 18.0
var _damage: float = 19.0
var _is_crit: bool = false
var _pierce_left: int = 1
var _lifetime: float = 1.45
var _hit_ids: Dictionary = {}
var _released: bool = false


func on_pool_acquire() -> void:
	_released = false
	_hit_ids.clear()
	_lifetime = 1.45


func on_pool_release() -> void:
	_released = true
	_hit_ids.clear()


func launch(dir: Vector3, speed: float, dmg: float, is_crit: bool, pierce: int) -> void:
	_direction = Vector3(dir.x, 0.0, dir.z).normalized()
	if _direction.is_zero_approx():
		_direction = Vector3.RIGHT
	_speed = speed
	_damage = dmg
	_is_crit = is_crit
	_pierce_left = maxi(1, pierce)
	_lifetime = 1.45
	_hit_ids.clear()
	_released = false

	if visual_pivot != null:
		visual_pivot.rotation.y = atan2(_direction.x, _direction.z)


func _physics_process(delta: float) -> void:
	if _released:
		return

	_lifetime -= delta
	if _lifetime <= 0.0:
		_release_self()
		return

	global_position += _direction * (_speed * delta)

	var hit_radius: float = 0.65
	var enemies := get_tree().get_nodes_in_group(&"enemies_3d")
	for node in enemies:
		if _released or _pierce_left <= 0:
			break
		if not is_instance_valid(node) or not (node is Node3D):
			continue
		var enemy := node as Node3D
		if not enemy.visible:
			continue
		var eid: int = enemy.get_instance_id()
		if _hit_ids.has(eid):
			continue

		var ex: float = enemy.global_position.x - global_position.x
		var ez: float = enemy.global_position.z - global_position.z
		var e_rad: float = float(enemy.get(&"hit_radius")) if enemy.get(&"hit_radius") != null else 0.5
		var comb: float = hit_radius + e_rad
		if ex * ex + ez * ez <= comb * comb:
			_hit_ids[eid] = true
			enemy.call(&"take_projectile_hit", _damage, _is_crit, _direction * 6.5)
			_pierce_left -= 1
			if _pierce_left <= 0:
				_release_self()
				return


func _release_self() -> void:
	if _released:
		return
	_released = true
	PoolManager.release(self)
