extends WeaponBase

const SLASH_SCENE := "res://entities/projectiles/eclipse_slash_arc.tscn"


func get_effective_cooldown() -> float:
	var base_cd := weapon_data.base_cooldown if weapon_data else 1.25
	if level >= 5:
		return base_cd * 0.8
	return base_cd


func fire() -> void:
	if projectile_parent == null:
		return

	var base_dir := Vector2.RIGHT
	if player.has_method(&"get_aim_direction"):
		base_dir = player.call(&"get_aim_direction")

	var dmg_scale := 1.0
	var arc_scale := 1.0
	var twin := false
	var knockback := 220.0

	match level:
		1:
			dmg_scale = 1.0
			arc_scale = 1.0
		2:
			dmg_scale = 1.25
			arc_scale = 1.2
		3:
			dmg_scale = 1.35
			arc_scale = 1.25
			twin = true
		4:
			dmg_scale = 1.6
			arc_scale = 1.35
			twin = true
			knockback = 290.0
		_:
			dmg_scale = 1.9
			arc_scale = 1.55
			twin = true
			knockback = 330.0

	var base_dmg := (weapon_data.base_damage if weapon_data else 32.0) * dmg_scale
	_spawn_slash(base_dir, base_dmg, arc_scale, knockback)
	if twin:
		_spawn_slash(-base_dir, base_dmg * 0.85, arc_scale * 0.92, knockback * 0.9)

	EventBus.camera_shake_requested.emit(0.14)


func _spawn_slash(dir: Vector2, base_dmg: float, arc_scale: float, knockback: float) -> void:
	var slash := PoolManager.acquire(SLASH_SCENE, projectile_parent)
	if slash == null:
		return
	var rolled := roll_damage(base_dmg)
	slash.global_position = player.global_position + dir * 42.0 * arc_scale
	slash.call(&"setup_arc", dir, arc_scale, float(rolled["damage"]), bool(rolled["is_crit"]), knockback)
