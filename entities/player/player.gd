extends CharacterBody2D

@export var character_data: CharacterData

@onready var visual: Node2D = $PlayerVisual
@onready var reticle: Node2D = $AimReticle
@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: HurtboxComponent = $HurtboxComponent
@onready var pickup_magnet: Area2D = $PickupMagnet
@onready var pickup_shape: CollisionShape2D = $PickupMagnet/CollisionShape2D
@onready var weapon_controller: WeaponController = $WeaponController
@onready var aura_light: PointLight2D = $PointLight2D

var aim_direction: Vector2 = Vector2.RIGHT
var is_aim_locked: bool = false

var level: int = 1
var xp: int = 0
var xp_required: int = 15

var passives: Dictionary = {}
var passive_order: Array[StringName] = []
var bonus_damage_stacks: int = 0

var _dash_timer: float = 0.0
var _dash_cooldown_timer: float = 0.0
var _dash_dir: Vector2 = Vector2.RIGHT
var _afterimage_timer: float = 0.0
var _regen_accum: float = 0.0
var _light_time: float = 0.0

var _stat_damage_mult: float = 1.0
var _stat_crit_chance: float = 0.08
var _stat_crit_mult: float = 1.75
var _stat_move_speed: float = 200.0
var _stat_pickup_radius: float = 100.0
var _stat_xp_mult: float = 1.0
var _stat_dash_cooldown: float = 2.4
var _stat_hp_regen: float = 0.0
var _fury_timer: float = 0.0
var _ward_timer: float = 0.0


func _ready() -> void:
	if character_data == null:
		character_data = load("res://data/characters/exorcist.tres") as CharacterData

	GameManager.player = self
	_setup_aura_light()
	_recalculate_stats(true)

	health.hp_changed.connect(_on_hp_changed)
	health.died.connect(_on_died)
	hurtbox.hit_received.connect(_on_hit_received)
	EventBus.xp_collected.connect(_on_xp_collected)

	EventBus.player_hp_changed.emit(health.current_hp, health.max_hp)
	EventBus.player_xp_changed.emit(xp, xp_required, level)
	EventBus.player_dash_changed.emit(1.0)


func initialize_weapons(projectile_parent: Node2D, starting_weapon: WeaponData) -> void:
	weapon_controller.setup(self, projectile_parent)
	if starting_weapon != null:
		weapon_controller.equip_or_upgrade(starting_weapon)
	_emit_equipment_changed()


func _physics_process(delta: float) -> void:
	if health.is_dead:
		return

	_update_aim()
	_handle_potions(delta)
	_handle_dash(delta)
	_handle_movement()
	_handle_regen(delta)
	_pull_pickups()

	_light_time += delta
	if aura_light != null:
		aura_light.energy = 1.15 + sin(_light_time * 3.1) * 0.06


func _handle_potions(delta: float) -> void:
	if _fury_timer > 0.0:
		_fury_timer = maxf(0.0, _fury_timer - delta)
	if _ward_timer > 0.0:
		_ward_timer = maxf(0.0, _ward_timer - delta)

	if Input.is_action_just_pressed(&"potion_health") and health.current_hp < health.max_hp:
		if PlayerProgress.consume_potion(&"health"):
			health.heal(55.0)
			AudioManager.play_sfx(&"potion", 0.04)
	if Input.is_action_just_pressed(&"potion_fury"):
		if PlayerProgress.consume_potion(&"fury"):
			_fury_timer = 14.0
			AudioManager.play_sfx(&"potion", 0.06)
	if Input.is_action_just_pressed(&"potion_ward"):
		if PlayerProgress.consume_potion(&"ward"):
			_ward_timer = 8.0
			hurtbox.grant_invincibility(2.5)
			AudioManager.play_sfx(&"potion", 0.06)


func _update_aim() -> void:
	is_aim_locked = Input.is_action_pressed(&"aim_lock")
	if not is_aim_locked:
		var to_mouse := get_global_mouse_position() - global_position
		if to_mouse.length_squared() > 9.0:
			aim_direction = to_mouse.normalized()

	visual.aim_direction = aim_direction
	reticle.aim_direction = aim_direction
	reticle.is_aim_locked = is_aim_locked


func _handle_dash(delta: float) -> void:
	if _dash_cooldown_timer > 0.0:
		_dash_cooldown_timer = maxf(0.0, _dash_cooldown_timer - delta)
		var ratio := 1.0 - (_dash_cooldown_timer / maxf(0.1, _stat_dash_cooldown))
		EventBus.player_dash_changed.emit(clampf(ratio, 0.0, 1.0))

	if _dash_timer > 0.0:
		_dash_timer -= delta
		_afterimage_timer -= delta
		if _afterimage_timer <= 0.0:
			_afterimage_timer = 0.04
			visual.call(&"spawn_afterimage", global_position)
		if _dash_timer <= 0.0:
			visual.is_dashing = false
		return

	if Input.is_action_just_pressed(&"dash") and _dash_cooldown_timer <= 0.0:
		var input_dir := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
		_dash_dir = input_dir.normalized() if not input_dir.is_zero_approx() else aim_direction
		_dash_timer = 0.18
		_dash_cooldown_timer = _stat_dash_cooldown
		_afterimage_timer = 0.0
		visual.is_dashing = true
		visual.call(&"spawn_afterimage", global_position)
		hurtbox.grant_invincibility(0.24)
		EventBus.player_dash_changed.emit(0.0)


func _handle_movement() -> void:
	var spd := _stat_move_speed * (1.35 if _ward_timer > 0.0 else 1.0)
	if _dash_timer > 0.0:
		velocity = _dash_dir * (spd * 2.85)
	else:
		var input_dir := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
		velocity = input_dir * spd

	move_and_slide()
	visual.move_velocity = velocity


func _handle_regen(delta: float) -> void:
	if _stat_hp_regen <= 0.0:
		return
	_regen_accum += delta * _stat_hp_regen
	if _regen_accum >= 1.0:
		var whole := floorf(_regen_accum)
		_regen_accum -= whole
		health.heal(whole)


func _pull_pickups() -> void:
	for area in pickup_magnet.get_overlapping_areas():
		if area.has_method(&"magnetize_to"):
			area.call(&"magnetize_to", self)


func get_aim_direction() -> Vector2:
	return aim_direction


func get_damage_multiplier() -> float:
	return _stat_damage_mult * (1.4 if _fury_timer > 0.0 else 1.0)


func get_crit_chance() -> float:
	return _stat_crit_chance


func get_crit_multiplier() -> float:
	return _stat_crit_mult


func get_passive_level(passive_id: StringName) -> int:
	if not passives.has(passive_id):
		return 0
	return int((passives[passive_id] as Dictionary)["level"])


func equip_or_upgrade_weapon(data: WeaponData) -> void:
	weapon_controller.equip_or_upgrade(data)
	_emit_equipment_changed()
	check_pending_level_up()


func equip_or_upgrade_passive(data: PassiveData) -> void:
	if data == null:
		return
	if passives.has(data.id):
		var entry: Dictionary = passives[data.id]
		if int(entry["level"]) < data.max_level:
			entry["level"] = int(entry["level"]) + 1
	else:
		passives[data.id] = {
			"data": data,
			"level": 1,
		}
		passive_order.append(data.id)

	_recalculate_stats(false)
	_emit_equipment_changed()
	check_pending_level_up()


func apply_blood_offering() -> void:
	bonus_damage_stacks += 1
	health.heal(25.0)
	_recalculate_stats(false)
	check_pending_level_up()


func check_pending_level_up() -> void:
	if xp >= xp_required and GameManager.state == GameManager.GameState.PLAYING:
		_trigger_level_up()


func _recalculate_stats(reset_full_hp: bool) -> void:
	var base_hp := character_data.max_hp if character_data else 120.0
	var base_speed := character_data.move_speed if character_data else 200.0
	var base_pickup := character_data.pickup_radius if character_data else 100.0
	var base_crit := character_data.crit_chance if character_data else 0.08
	var base_crit_mult := character_data.crit_multiplier if character_data else 1.75
	var base_dash := character_data.dash_cooldown if character_data else 2.4

	var rosary_lvl := get_passive_level(&"crimson_rosary")
	var ink_lvl := get_passive_level(&"cursed_ink")
	var tabi_lvl := get_passive_level(&"phantom_tabi")
	var bell_lvl := get_passive_level(&"soul_bell")

	var new_max_hp := base_hp + float(rosary_lvl) * 20.0 + float(PlayerProgress.enhance_armor) * 15.0
	_stat_hp_regen = float(rosary_lvl) * 0.6
	_stat_damage_mult = 1.0 + float(ink_lvl) * 0.15 + float(bonus_damage_stacks) * 0.05 + float(PlayerProgress.enhance_weapon) * 0.12
	_stat_crit_chance = minf(0.85, base_crit + float(ink_lvl) * 0.05)
	_stat_crit_mult = base_crit_mult
	_stat_move_speed = base_speed * (1.0 + float(tabi_lvl) * 0.12 + float(PlayerProgress.enhance_boots) * 0.05)
	_stat_dash_cooldown = maxf(0.75, base_dash * pow(0.9, float(tabi_lvl)) * pow(0.96, float(PlayerProgress.enhance_boots)))
	_stat_pickup_radius = base_pickup * (1.0 + float(bell_lvl) * 0.30)
	_stat_xp_mult = 1.0 + float(bell_lvl) * 0.10

	if reset_full_hp:
		health.reset_hp(new_max_hp)
	else:
		health.set_max_hp_keep_ratio(new_max_hp, 0.0)

	if pickup_shape != null and pickup_shape.shape is CircleShape2D:
		(pickup_shape.shape as CircleShape2D).radius = _stat_pickup_radius


func _emit_equipment_changed() -> void:
	var passive_summary: Array = []
	for id in passive_order:
		passive_summary.append(passives[id])
	EventBus.equipment_changed.emit(weapon_controller.get_equipped_summary(), passive_summary)


func _on_xp_collected(amount: int) -> void:
	if health.is_dead:
		return
	var gained := maxi(1, roundi(float(amount) * _stat_xp_mult))
	xp += gained
	if xp >= xp_required:
		_trigger_level_up()
	else:
		EventBus.player_xp_changed.emit(xp, xp_required, level)


func _trigger_level_up() -> void:
	xp -= xp_required
	level += 1
	xp_required = 15 + (level - 1) * 12 + int(pow(float(level - 1), 1.35) * 4.0)
	EventBus.player_xp_changed.emit(xp, xp_required, level)
	EventBus.player_leveled_up.emit(level)


func _on_hp_changed(current: float, max_hp: float) -> void:
	EventBus.player_hp_changed.emit(current, max_hp)


func _on_hit_received(hit_data: Dictionary) -> void:
	visual.call(&"trigger_hit_flash")
	EventBus.camera_shake_requested.emit(0.32)
	var dmg := float(hit_data.get("damage", 0.0))
	if dmg > 0.0:
		EventBus.damage_dealt.emit(global_position + Vector2(0, -18), dmg, false, true)


func _on_died() -> void:
	hurtbox.is_disabled = true
	EventBus.player_died.emit()


func _setup_aura_light() -> void:
	if aura_light == null:
		return
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 0.92, 0.96, 1.0),
		Color(0.75, 0.52, 0.95, 0.55),
		Color(0.0, 0.0, 0.0, 0.0),
	])
	var tex := GradientTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.gradient = grad
	aura_light.texture = tex
	aura_light.color = Color(0.95, 0.78, 0.92, 1.0)
	aura_light.energy = 1.15
	aura_light.texture_scale = 2.6
