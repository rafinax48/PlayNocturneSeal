extends Node

const BOLT_SCENE := "res://entities/projectiles/ofuda_bolt_3d.tscn"
const SPEED_SCALE := 0.035

var weapon_data: WeaponData
var level: int = 1
var player: Node3D
var projectile_parent: Node3D

var _cooldown_timer: float = 0.0
var _tap_lockout: float = 0.0


func setup(owner_player: Node3D, proj_parent: Node3D, starting_weapon: WeaponData) -> void:
	player = owner_player
	projectile_parent = proj_parent
	weapon_data = starting_weapon
	if weapon_data == null:
		weapon_data = load("res://data/weapons/ofuda_barrage.tres") as WeaponData
	level = 1
	_cooldown_timer = 0.25


func get_weapon_level(weapon_id: StringName) -> int:
	if weapon_data != null and weapon_data.id == weapon_id:
		return level
	return 0


func equip_or_upgrade(data: WeaponData) -> void:
	if data == null:
		return
	if weapon_data != null and weapon_data.id == data.id:
		level = mini(weapon_data.max_level, level + 1)
		return
	weapon_data = data
	level = 1


func get_equipped_summary() -> Array:
	if weapon_data == null:
		return []
	return [{
		"data": weapon_data,
		"level": level,
	}]


func _physics_process(delta: float) -> void:
	if player == null or projectile_parent == null or weapon_data == null:
		return
	if player.has_method(&"is_skill_active") and bool(player.call(&"is_skill_active")):
		return

	if _tap_lockout > 0.0:
		_tap_lockout = maxf(0.0, _tap_lockout - delta)

	_cooldown_timer -= delta
	var manual_click: bool = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and _tap_lockout <= 0.0
	if _cooldown_timer <= 0.0 or manual_click:
		fire_basic_ofuda()
		_cooldown_timer = _get_effective_cooldown()
		_tap_lockout = 0.24


func _get_effective_cooldown() -> float:
	var base_cd: float = weapon_data.base_cooldown if weapon_data else 0.58
	match level:
		1, 2:
			return base_cd
		3, 4:
			return base_cd * 0.86
		_:
			return base_cd * 0.72


func _get_bullet_speed(weapon_id: StringName) -> float:
	match weapon_id:
		&"katana_iaido":
			return 20.5
		&"royal_sword":
			return 16.5
		&"astral_grimoire":
			return 21.5
		&"spirit_lanterns":
			return 19.5
		&"eclipse_slash":
			return 17.5
		_:
			var raw_speed: float = weapon_data.base_speed if weapon_data else 540.0
			return maxf(raw_speed * SPEED_SCALE, 18.0)


func fire_basic_ofuda() -> void:
	var aim_dir: Vector3 = Vector3.RIGHT
	if player.has_method(&"get_aim_direction_3d"):
		aim_dir = player.call(&"get_aim_direction_3d")

	var count: int = 1
	var pierce: int = 1
	var dmg_scale: float = 1.0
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

	var base_dmg: float = (weapon_data.base_damage if weapon_data else 19.0) * dmg_scale
	var weapon_id: StringName = weapon_data.id if weapon_data != null else &"ofuda_barrage"
	if weapon_id == &"royal_sword" or weapon_id == &"katana_iaido":
		pierce += 2
	elif weapon_id == &"astral_grimoire":
		count += 1
	var speed: float = _get_bullet_speed(weapon_id)
	var dmg_mult: float = float(player.call(&"get_damage_multiplier"))
	var crit_chance: float = float(player.call(&"get_crit_chance"))
	var crit_mult: float = float(player.call(&"get_crit_multiplier"))

	var spread_step: float = deg_to_rad(14.0 if weapon_id == &"royal_sword" else (11.0 if weapon_id == &"katana_iaido" else 10.0))
	var start_angle: float = -spread_step * float(count - 1) * 0.5

	var spawn_origin: Vector3 = player.global_position + Vector3(0.0, 0.72, 0.0) + aim_dir * 0.65
	if player.has_method(&"get_muzzle_world_position"):
		spawn_origin = player.call(&"get_muzzle_world_position")

	if player.has_method(&"on_weapon_fired"):
		player.call(&"on_weapon_fired", aim_dir, weapon_id)

	for i in count:
		var angle: float = start_angle + spread_step * float(i)
		var dir: Vector3 = aim_dir.rotated(Vector3.UP, angle)
		var bolt := PoolManager.acquire(BOLT_SCENE, projectile_parent) as Node3D
		if bolt == null:
			continue
		var is_crit: bool = randf() < crit_chance
		var dmg: float = base_dmg * dmg_mult * (crit_mult if is_crit else 1.0)
		bolt.global_position = spawn_origin + dir * 0.12
		bolt.call(&"launch", dir, speed, dmg, is_crit, pierce, weapon_id)
