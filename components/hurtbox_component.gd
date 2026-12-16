class_name HurtboxComponent
extends Area2D

signal hit_received(hit_data: Dictionary)

@export var health_component: HealthComponent
@export var invincibility_time: float = 0.0

var _invincibility_timer: float = 0.0
var is_disabled: bool = false


func _ready() -> void:
	set_deferred(&"monitoring", false)
	set_deferred(&"monitorable", true)


func _physics_process(delta: float) -> void:
	if _invincibility_timer > 0.0:
		_invincibility_timer = maxf(0.0, _invincibility_timer - delta)


func grant_invincibility(duration: float) -> void:
	_invincibility_timer = maxf(_invincibility_timer, duration)


func reset_state() -> void:
	_invincibility_timer = 0.0
	is_disabled = false
	set_deferred(&"monitorable", true)


func can_receive_hit() -> bool:
	if is_disabled:
		return false
	if _invincibility_timer > 0.0:
		return false
	if health_component != null and health_component.is_dead:
		return false
	return true


func receive_hit(hit_data: Dictionary) -> bool:
	if not can_receive_hit():
		return false

	if invincibility_time > 0.0:
		_invincibility_timer = invincibility_time

	var dmg: float = float(hit_data.get("damage", 0.0))
	if health_component != null and dmg > 0.0:
		health_component.take_damage(dmg)

	hit_received.emit(hit_data)
	return true
