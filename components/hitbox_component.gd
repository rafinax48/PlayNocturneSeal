class_name HitboxComponent
extends Area2D

signal hit_landed(hurtbox: HurtboxComponent)

@export var damage: float = 10.0
@export var knockback_force: float = 120.0
@export var hit_cooldown: float = 0.0
@export var use_radial_knockback: bool = true

var is_crit: bool = false
var knockback_direction: Vector2 = Vector2.ZERO
var status_effect: StringName = &""
var status_duration: float = 0.0
var status_dps: float = 0.0

var _hit_targets: Dictionary = {}
var _target_timers: Dictionary = {}
var _overlapping: Array[HurtboxComponent] = []
var _is_active: bool = true


func _ready() -> void:
	set_deferred(&"monitoring", true)
	set_deferred(&"monitorable", false)
	area_entered.connect(_on_area_entered, CONNECT_DEFERRED)
	area_exited.connect(_on_area_exited, CONNECT_DEFERRED)


func _physics_process(delta: float) -> void:
	if not _is_active or hit_cooldown <= 0.0:
		return

	var keys := _target_timers.keys()
	for id in keys:
		var remaining := float(_target_timers[id]) - delta
		if remaining <= 0.0:
			_target_timers.erase(id)
		else:
			_target_timers[id] = remaining

	for i in range(_overlapping.size() - 1, -1, -1):
		if not _is_active:
			break
		var hurtbox := _overlapping[i]
		if not is_instance_valid(hurtbox):
			_overlapping.remove_at(i)
			continue
		_try_hit_hurtbox(hurtbox)


func set_active(enabled: bool) -> void:
	_is_active = enabled
	set_deferred(&"monitoring", enabled)
	if not enabled:
		_overlapping.clear()


func reset_hits() -> void:
	_hit_targets.clear()
	_target_timers.clear()
	_overlapping.clear()


func _on_area_entered(area: Area2D) -> void:
	if not _is_active or not is_instance_valid(area):
		return
	if not (area is HurtboxComponent):
		return
	var hurtbox := area as HurtboxComponent
	if hit_cooldown > 0.0 and not _overlapping.has(hurtbox):
		_overlapping.append(hurtbox)
	_try_hit_hurtbox(hurtbox)


func _on_area_exited(area: Area2D) -> void:
	if is_instance_valid(area) and area is HurtboxComponent:
		_overlapping.erase(area as HurtboxComponent)


func _try_hit_hurtbox(hurtbox: HurtboxComponent) -> void:
	if not _is_active or not is_instance_valid(hurtbox):
		return
	var target_id := hurtbox.get_instance_id()

	if hit_cooldown <= 0.0:
		if _hit_targets.has(target_id):
			return
	else:
		if _target_timers.has(target_id):
			return

	var kb_dir := knockback_direction
	if use_radial_knockback or kb_dir.is_zero_approx():
		kb_dir = (hurtbox.global_position - global_position).normalized()

	var hit_data := {
		"damage": damage,
		"knockback": kb_dir * knockback_force,
		"is_crit": is_crit,
		"source_pos": global_position,
		"status_effect": status_effect,
		"status_duration": status_duration,
		"status_dps": status_dps,
	}

	if hurtbox.receive_hit(hit_data):
		if hit_cooldown <= 0.0:
			_hit_targets[target_id] = true
		else:
			_target_timers[target_id] = hit_cooldown
		hit_landed.emit(hurtbox)
