class_name WeaponController
extends Node

var weapons: Dictionary = {}
var weapon_order: Array[StringName] = []
var player: Node2D
var projectile_parent: Node2D


func setup(owner_player: Node2D, proj_parent: Node2D) -> void:
	player = owner_player
	projectile_parent = proj_parent


func equip_or_upgrade(data: WeaponData) -> void:
	if data == null:
		return
	if weapons.has(data.id):
		var existing := weapons[data.id] as WeaponBase
		existing.upgrade_level()
		return

	var script_res := load(data.weapon_script_path) as Script
	if script_res == null:
		push_error("WeaponController: Failed to load script '%s'" % data.weapon_script_path)
		return

	var instance := Node.new()
	instance.set_script(script_res)
	var weapon := instance as WeaponBase
	if weapon == null:
		push_error("WeaponController: Script '%s' does not extend WeaponBase" % data.weapon_script_path)
		instance.queue_free()
		return

	weapon.name = String(data.id)
	add_child(weapon)
	weapon.setup(data, player, projectile_parent)
	weapons[data.id] = weapon
	weapon_order.append(data.id)


func get_weapon_level(weapon_id: StringName) -> int:
	if not weapons.has(weapon_id):
		return 0
	return (weapons[weapon_id] as WeaponBase).level


func get_equipped_summary() -> Array:
	var result: Array = []
	for id in weapon_order:
		var w := weapons[id] as WeaponBase
		result.append({
			"data": w.weapon_data,
			"level": w.level,
		})
	return result
