class_name WeaponBase
extends Node

var weapon_data: WeaponData
var level: int = 1
var player: Node2D
var projectile_parent: Node2D

var _cooldown_timer: float = 0.0


func setup(data: WeaponData, owner_player: Node2D, proj_parent: Node2D) -> void:
	weapon_data = data
	player = owner_player
	projectile_parent = proj_parent
	level = 1
	_cooldown_timer = 0.1
	on_level_changed()


func upgrade_level() -> void:
	if weapon_data == null:
		return
	if level < weapon_data.max_level:
		level += 1
		on_level_changed()


func on_level_changed() -> void:
	pass


func _physics_process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	_cooldown_timer -= delta
	if _cooldown_timer <= 0.0:
		var interval := get_effective_cooldown()
		_cooldown_timer = maxf(0.08, interval)
		fire()


func get_effective_cooldown() -> float:
	if weapon_data == null:
		return 1.0
	return weapon_data.base_cooldown


func fire() -> void:
	pass


func roll_damage(base_dmg: float) -> Dictionary:
	var dmg_mult := 1.0
	var crit_chance := 0.08
	var crit_mult := 1.75
	if player != null and player.has_method(&"get_damage_multiplier"):
		dmg_mult = float(player.call(&"get_damage_multiplier"))
		crit_chance = float(player.call(&"get_crit_chance"))
		crit_mult = float(player.call(&"get_crit_multiplier"))

	var is_crit := randf() < crit_chance
	var final_dmg := base_dmg * dmg_mult * (crit_mult if is_crit else 1.0)
	return {
		"damage": final_dmg,
		"is_crit": is_crit,
	}
