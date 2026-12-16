extends WeaponBase

const ORB_SCENE := "res://entities/projectiles/spirit_orb.tscn"

var _orbs: Array[Node2D] = []
var _angle: float = 0.0
var _orbit_radius: float = 78.0
var _orbit_speed: float = 2.6


func setup(data: WeaponData, owner_player: Node2D, proj_parent: Node2D) -> void:
	super.setup(data, owner_player, proj_parent)
	_cooldown_timer = 9999.0


func on_level_changed() -> void:
	_sync_orbs()


func _physics_process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return

	_angle += _orbit_speed * delta
	var count := _orbs.size()
	if count == 0:
		return

	var base_dmg := _get_orb_damage()
	var dmg_mult := 1.0
	if player.has_method(&"get_damage_multiplier"):
		dmg_mult = float(player.call(&"get_damage_multiplier"))

	for i in count:
		var orb := _orbs[i]
		if not is_instance_valid(orb):
			continue
		var a := _angle + float(i) * (TAU / float(count))
		orb.global_position = player.global_position + Vector2.from_angle(a) * _orbit_radius
		orb.call(&"update_damage", base_dmg * dmg_mult, _get_hit_cooldown())


func _exit_tree() -> void:
	for orb in _orbs:
		if is_instance_valid(orb):
			PoolManager.release(orb)
	_orbs.clear()


func _get_orb_count() -> int:
	match level:
		1:
			return 2
		2, 3:
			return 3
		4:
			return 4
		_:
			return 5


func _get_orb_damage() -> float:
	var base := weapon_data.base_damage if weapon_data else 15.0
	match level:
		1:
			return base
		2, 3:
			return base * 1.2
		4:
			return base * 1.45
		_:
			return base * 1.7


func _get_hit_cooldown() -> float:
	return 0.28 if level >= 5 else 0.4


func _sync_orbs() -> void:
	if projectile_parent == null:
		return

	match level:
		1, 2:
			_orbit_radius = 78.0
			_orbit_speed = 2.6
		3, 4:
			_orbit_radius = 94.0
			_orbit_speed = 3.2
		_:
			_orbit_radius = 104.0
			_orbit_speed = 3.7

	var target_count := _get_orb_count()
	while _orbs.size() < target_count:
		var orb := PoolManager.acquire(ORB_SCENE, projectile_parent) as Node2D
		if orb == null:
			break
		_orbs.append(orb)
	while _orbs.size() > target_count:
		var removed := _orbs.pop_back() as Node2D
		if is_instance_valid(removed):
			PoolManager.release(removed)
