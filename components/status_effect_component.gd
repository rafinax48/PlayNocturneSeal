class_name StatusEffectComponent
extends Node

@export var health_component: HealthComponent

var _effects: Dictionary = {}
var _tick_accum: float = 0.0
const TICK_INTERVAL: float = 0.45


func _physics_process(delta: float) -> void:
	if _effects.is_empty():
		return
	if health_component == null or health_component.is_dead:
		_effects.clear()
		return

	_tick_accum += delta
	var should_tick := false
	if _tick_accum >= TICK_INTERVAL:
		_tick_accum -= TICK_INTERVAL
		should_tick = true

	var keys := _effects.keys()
	for effect_id in keys:
		var entry: Dictionary = _effects[effect_id]
		entry["remaining"] = float(entry["remaining"]) - delta
		if should_tick:
			var dmg := float(entry["dps"]) * TICK_INTERVAL
			if dmg > 0.0:
				health_component.take_damage(dmg)
				var owner_2d := get_parent() as Node2D
				if owner_2d != null:
					EventBus.damage_dealt.emit(owner_2d.global_position + Vector2(0, -14), dmg, false, false)
		if float(entry["remaining"]) <= 0.0:
			_effects.erase(effect_id)


func apply_effect(effect_id: StringName, duration: float, dps: float) -> void:
	if effect_id == &"" or duration <= 0.0:
		return
	if _effects.has(effect_id):
		var existing: Dictionary = _effects[effect_id]
		existing["remaining"] = maxf(float(existing["remaining"]), duration)
		existing["dps"] = maxf(float(existing["dps"]), dps)
	else:
		_effects[effect_id] = {
			"remaining": duration,
			"dps": dps,
		}


func get_speed_multiplier() -> float:
	if _effects.has(&"curse"):
		return 0.82
	return 1.0


func has_effect(effect_id: StringName) -> bool:
	return _effects.has(effect_id)


func clear_effects() -> void:
	_effects.clear()
	_tick_accum = 0.0
