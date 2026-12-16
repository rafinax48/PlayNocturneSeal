extends WeaponBase

const OFUDA_SCENE := "res://entities/projectiles/ofuda_projectile.tscn"


func get_effective_cooldown() -> float:
	var base_cd := weapon_data.base_cooldown if weapon_data else 0.58
	match level:
		1, 2:
			return base_cd
		3, 4:
			return base_cd * 0.86
		_:
			return base_cd * 0.72


func fire() -> void:
	if projectile_parent == null:
		return

	var base_dir := Vector2.RIGHT
	if player.has_method(&"get_aim_direction"):
		base_dir = player.call(&"get_aim_direction")

	var count := 1
	var pierce := 1
	var dmg_scale := 1.0
	match level:
		1:
			count = 1
			pierce = 1
			dmg_scale = 1.0
		2:
			count = 2
			pierce = 1
			dmg_scale = 1.2
		3:
			count = 2
			pierce = 2
			dmg_scale = 1.25
		4:
			count = 3
			pierce = 2
			dmg_scale = 1.5
		_:
			count = 4
			pierce = 3
			dmg_scale = 1.75

	var base_dmg := (weapon_data.base_damage if weapon_data else 19.0) * dmg_scale
	var speed := weapon_data.base_speed if weapon_data else 540.0
	var spread_step := deg_to_rad(10.0)
	var start_angle := -spread_step * float(count - 1) * 0.5

	for i in count:
		var angle := start_angle + spread_step * float(i)
		var dir := base_dir.rotated(angle)
		var proj := PoolManager.acquire(OFUDA_SCENE, projectile_parent)
		if proj == null:
			continue
		var rolled := roll_damage(base_dmg)
		proj.global_position = player.global_position + dir * 18.0
		proj.call(&"launch", dir, speed, float(rolled["damage"]), bool(rolled["is_crit"]), pierce)
