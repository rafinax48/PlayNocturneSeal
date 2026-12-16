extends CharacterBody2D

@onready var visual: Node2D = $EnemyVisual
@onready var body_shape: CollisionShape2D = $CollisionShape2D
@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: HurtboxComponent = $HurtboxComponent
@onready var hurtbox_shape: CollisionShape2D = $HurtboxComponent/CollisionShape2D
@onready var hitbox: HitboxComponent = $HitboxComponent
@onready var hitbox_shape: CollisionShape2D = $HitboxComponent/CollisionShape2D
@onready var status_effects: StatusEffectComponent = $StatusEffectComponent

var enemy_data: EnemyData
var target: Node2D
var separation_push: Vector2 = Vector2.ZERO

var _move_speed: float = 95.0
var _knockback_velocity: Vector2 = Vector2.ZERO
var _is_dying: bool = false


func _ready() -> void:
	health.died.connect(_on_died)
	hurtbox.hit_received.connect(_on_hit_received)


func on_pool_acquire() -> void:
	_is_dying = false
	_knockback_velocity = Vector2.ZERO
	separation_push = Vector2.ZERO
	hurtbox.reset_state()
	hitbox.reset_hits()
	hitbox.set_active(true)
	status_effects.clear_effects()
	visual.call(&"reset_visual")


func on_pool_release() -> void:
	hitbox.set_active(false)
	hurtbox.is_disabled = true
	hurtbox.set_deferred(&"monitorable", false)
	status_effects.clear_effects()
	_knockback_velocity = Vector2.ZERO
	separation_push = Vector2.ZERO


func configure(data: EnemyData, hp_scale: float, target_node: Node2D) -> void:
	enemy_data = data
	target = target_node
	_move_speed = data.move_speed
	health.reset_hp(data.max_hp * hp_scale)

	hitbox.damage = data.contact_damage
	hitbox.knockback_force = 135.0
	hitbox.hit_cooldown = 0.55

	var r := data.radius
	if body_shape.shape is CircleShape2D:
		(body_shape.shape as CircleShape2D).radius = r * 0.8
	if hurtbox_shape.shape is CircleShape2D:
		(hurtbox_shape.shape as CircleShape2D).radius = r
	if hitbox_shape.shape is CircleShape2D:
		(hitbox_shape.shape as CircleShape2D).radius = r * 0.9

	visual.visual_style = data.visual_style
	visual.primary_color = data.primary_color
	visual.glow_color = data.glow_color
	visual.body_radius = r
	visual.call(&"reset_visual")


func _physics_process(delta: float) -> void:
	if _is_dying:
		return

	var move_dir := Vector2.ZERO
	if target != null and is_instance_valid(target):
		move_dir = (target.global_position - global_position).normalized()
		if not is_zero_approx(move_dir.x):
			visual.facing = 1.0 if move_dir.x > 0.0 else -1.0

	var speed_mult := status_effects.get_speed_multiplier()
	visual.is_cursed = status_effects.has_effect(&"curse")

	_knockback_velocity = _knockback_velocity.move_toward(Vector2.ZERO, 950.0 * delta)
	velocity = move_dir * (_move_speed * speed_mult) + _knockback_velocity + separation_push
	move_and_slide()
	separation_push = Vector2.ZERO


func _on_hit_received(hit_data: Dictionary) -> void:
	if _is_dying:
		return

	visual.call(&"trigger_hit_flash")
	var kb: Vector2 = hit_data.get("knockback", Vector2.ZERO)
	if enemy_data != null and enemy_data.is_elite:
		kb *= 0.35
	_knockback_velocity += kb

	var eff: StringName = hit_data.get("status_effect", &"")
	if eff != &"":
		status_effects.apply_effect(
			eff,
			float(hit_data.get("status_duration", 0.0)),
			float(hit_data.get("status_dps", 0.0))
		)

	var dmg := float(hit_data.get("damage", 0.0))
	var is_crit := bool(hit_data.get("is_crit", false))
	if dmg > 0.0:
		EventBus.damage_dealt.emit(global_position + Vector2(0, -16), dmg, is_crit, false)


func _on_died() -> void:
	if _is_dying:
		return
	_is_dying = true
	EventBus.enemy_died.emit(global_position, enemy_data)
	PoolManager.release(self)
