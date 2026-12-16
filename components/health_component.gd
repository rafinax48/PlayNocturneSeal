class_name HealthComponent
extends Node

signal hp_changed(current: float, max_hp: float)
signal died()

@export var max_hp: float = 100.0

var current_hp: float = 100.0
var is_dead: bool = false


func _ready() -> void:
	current_hp = max_hp


func reset_hp(new_max: float) -> void:
	max_hp = maxf(1.0, new_max)
	current_hp = max_hp
	is_dead = false
	hp_changed.emit(current_hp, max_hp)


func set_max_hp_keep_ratio(new_max: float, bonus_heal: float = 0.0) -> void:
	var old_max := max_hp
	max_hp = maxf(1.0, new_max)
	var diff := maxf(0.0, max_hp - old_max)
	current_hp = minf(max_hp, current_hp + diff + bonus_heal)
	hp_changed.emit(current_hp, max_hp)


func heal(amount: float) -> void:
	if is_dead or amount <= 0.0:
		return
	var prev := current_hp
	current_hp = minf(max_hp, current_hp + amount)
	if not is_equal_approx(prev, current_hp):
		hp_changed.emit(current_hp, max_hp)


func take_damage(amount: float) -> float:
	if is_dead or amount <= 0.0:
		return 0.0
	var applied := minf(current_hp, amount)
	current_hp = maxf(0.0, current_hp - amount)
	hp_changed.emit(current_hp, max_hp)
	if current_hp <= 0.0 and not is_dead:
		is_dead = true
		died.emit()
	return applied
