extends CharacterBody3D

const KUROHA_SHEET_PATH := "res://assets/sprites/characters/kuroha_sheet.png"
const SPEED_SCALE := 0.035

@export var character_data: CharacterData

@onready var sprite: AnimatedSprite3D = $Sprite
@onready var aura_light: OmniLight3D = $AuraLight
@onready var reticle: Node3D = $AimReticle3D
@onready var health: HealthComponent = $HealthComponent
@onready var basic_attack: Node = $BasicAttack3D

var aim_direction: Vector3 = Vector3.RIGHT
var is_aim_locked: bool = false

var level: int = 1
var xp: int = 0
var xp_required: int = 15

var passives: Dictionary = {}
var passive_order: Array[StringName] = []
var bonus_damage_stacks: int = 0

var _dash_timer: float = 0.0
var _dash_cooldown_timer: float = 0.0
var _dash_dir: Vector3 = Vector3.RIGHT
var _regen_accum: float = 0.0
var _light_time: float = 0.0
var _invuln_timer: float = 0.0
var _hit_flash_timer: float = 0.0

var _stat_damage_mult: float = 1.0
var _stat_crit_chance: float = 0.08
var _stat_crit_mult: float = 1.75
var _stat_move_speed: float = 7.0
var _stat_pickup_radius: float = 3.5
var _stat_xp_mult: float = 1.0
var _stat_dash_cooldown: float = 2.4
var _stat_hp_regen: float = 0.0
var _fury_timer: float = 0.0
var _ward_timer: float = 0.0


func _ready() -> void:
	if character_data == null:
		character_data = load("res://data/characters/exorcist.tres") as CharacterData

	GameManager.player = self
	_setup_sprite()
	_recalculate_stats(true)

	health.hp_changed.connect(_on_hp_changed)
	health.died.connect(_on_died)
	EventBus.xp_collected.connect(_on_xp_collected)

	EventBus.player_hp_changed.emit(health.current_hp, health.max_hp)
	EventBus.player_xp_changed.emit(xp, xp_required, level)
	EventBus.player_dash_changed.emit(1.0)


func _load_texture_safe(res_path: String) -> Texture2D:
	var tex := load(res_path) as Texture2D
	if tex != null and tex.get_width() >= 256:
		return tex
	var img := Image.load_from_file(ProjectSettings.globalize_path(res_path))
	if img != null and not img.is_empty():
		return ImageTexture.create_from_image(img)
	return tex


func _setup_sprite() -> void:
	var tex := _load_texture_safe(KUROHA_SHEET_PATH)
	if tex == null or sprite == null:
		return

	var fw: int = maxi(1, tex.get_width() / 4)
	var fh: int = maxi(1, tex.get_height() / 2)

	var sf := SpriteFrames.new()
	sf.add_animation(&"idle")
	sf.set_animation_speed(&"idle", 6.0)
	sf.set_animation_loop(&"idle", true)

	sf.add_animation(&"walk")
	sf.set_animation_speed(&"walk", 10.0)
	sf.set_animation_loop(&"walk", true)

	for col in 4:
		var idle_at := AtlasTexture.new()
		idle_at.atlas = tex
		idle_at.region = Rect2(col * fw, 0, fw, fh)
		sf.add_frame(&"idle", idle_at)

		var walk_at := AtlasTexture.new()
		walk_at.atlas = tex
		walk_at.region = Rect2(col * fw, fh, fw, fh)
		sf.add_frame(&"walk", walk_at)

	sprite.sprite_frames = sf
	sprite.pixel_size = 1.40 / float(fh)
	sprite.position.y = 0.70
	sprite.play(&"idle")


func initialize_weapons(projectile_parent: Node3D, starting_weapon: WeaponData) -> void:
	if basic_attack != null:
		basic_attack.call(&"setup", self, projectile_parent, starting_weapon)
	_emit_equipment_changed()


func _physics_process(delta: float) -> void:
	if health.is_dead:
		return

	if _invuln_timer > 0.0:
		_invuln_timer = maxf(0.0, _invuln_timer - delta)
	if _hit_flash_timer > 0.0:
		_hit_flash_timer = maxf(0.0, _hit_flash_timer - delta)
		if sprite != null:
			var t: float = _hit_flash_timer / 0.16
			sprite.modulate = Color(1.0, 0.35 + 0.65 * (1.0 - t), 0.45 + 0.55 * (1.0 - t), 1.0)
	elif sprite != null and _ward_timer > 0.0:
		sprite.modulate = Color(0.65, 0.92, 1.0, 0.85)
	elif sprite != null:
		sprite.modulate = Color.WHITE

	_update_aim()
	_handle_potions(delta)
	_handle_dash(delta)
	_handle_movement()
	_handle_regen(delta)

	_light_time += delta
	if aura_light != null:
		aura_light.light_energy = 1.15 + sin(_light_time * 3.1) * 0.08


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
			_invuln_timer = maxf(_invuln_timer, 2.5)
			AudioManager.play_sfx(&"potion", 0.06)


func _update_aim() -> void:
	is_aim_locked = Input.is_action_pressed(&"aim_lock")
	if not is_aim_locked:
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			var mouse_pos: Vector2 = get_viewport().get_mouse_position()
			var ray_origin: Vector3 = cam.project_ray_origin(mouse_pos)
			var ray_dir: Vector3 = cam.project_ray_normal(mouse_pos)
			var hit: Variant = Plane(Vector3.UP, 0.0).intersects_ray(ray_origin, ray_dir)
			if hit is Vector3:
				var hit_pos: Vector3 = hit as Vector3
				var flat_delta := Vector3(hit_pos.x - global_position.x, 0.0, hit_pos.z - global_position.z)
				if flat_delta.length_squared() > 0.04:
					aim_direction = flat_delta.normalized()

	if reticle != null:
		reticle.rotation.y = atan2(aim_direction.x, aim_direction.z)


func _handle_dash(delta: float) -> void:
	if _dash_cooldown_timer > 0.0:
		_dash_cooldown_timer = maxf(0.0, _dash_cooldown_timer - delta)
		var ratio: float = 1.0 - (_dash_cooldown_timer / maxf(0.1, _stat_dash_cooldown))
		EventBus.player_dash_changed.emit(clampf(ratio, 0.0, 1.0))

	if _dash_timer > 0.0:
		_dash_timer -= delta
		return

	if Input.is_action_just_pressed(&"dash") and _dash_cooldown_timer <= 0.0:
		var input_dir := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
		_dash_dir = Vector3(input_dir.x, 0.0, input_dir.y).normalized() if not input_dir.is_zero_approx() else aim_direction
		_dash_timer = 0.18
		_dash_cooldown_timer = _stat_dash_cooldown
		_invuln_timer = maxf(_invuln_timer, 0.24)
		AudioManager.play_sfx(&"dash", 0.06)
		EventBus.player_dash_changed.emit(0.0)


func _handle_movement() -> void:
	var spd: float = _stat_move_speed * (1.35 if _ward_timer > 0.0 else 1.0)
	if _dash_timer > 0.0:
		velocity.x = _dash_dir.x * (spd * 2.85)
		velocity.z = _dash_dir.z * (spd * 2.85)
	else:
		var input_dir := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
		velocity.x = input_dir.x * spd
		velocity.z = input_dir.y * spd
	velocity.y = 0.0
	move_and_slide()
	global_position.y = 0.0

	if sprite != null:
		var speed_sq: float = velocity.x * velocity.x + velocity.z * velocity.z
		var desired := &"walk" if speed_sq > 0.25 else &"idle"
		if sprite.animation != desired:
			sprite.play(desired)
		if not is_zero_approx(velocity.x):
			sprite.flip_h = velocity.x < 0.0
		elif not is_zero_approx(aim_direction.x):
			sprite.flip_h = aim_direction.x < 0.0


func _handle_regen(delta: float) -> void:
	if _stat_hp_regen <= 0.0:
		return
	_regen_accum += delta * _stat_hp_regen
	if _regen_accum >= 1.0:
		var whole: float = floorf(_regen_accum)
		_regen_accum -= whole
		health.heal(whole)


func take_contact_damage(amount: float, push_dir: Vector3) -> void:
	if health.is_dead or _invuln_timer > 0.0 or amount <= 0.0:
		return
	_invuln_timer = 0.45
	_hit_flash_timer = 0.16
	health.take_damage(amount)
	EventBus.camera_shake_requested.emit(0.32)
	EventBus.damage_dealt.emit(Vector2(global_position.x, global_position.z), amount, false, true)
	if not push_dir.is_zero_approx():
		global_position += Vector3(push_dir.x, 0.0, push_dir.z).normalized() * 0.35


func get_aim_direction_3d() -> Vector3:
	return aim_direction


func get_damage_multiplier() -> float:
	return _stat_damage_mult * (1.4 if _fury_timer > 0.0 else 1.0)


func get_crit_chance() -> float:
	return _stat_crit_chance


func get_crit_multiplier() -> float:
	return _stat_crit_mult


func get_pickup_radius() -> float:
	return _stat_pickup_radius


func get_passive_level(passive_id: StringName) -> int:
	if not passives.has(passive_id):
		return 0
	return int((passives[passive_id] as Dictionary)["level"])


func equip_or_upgrade_weapon(data: WeaponData) -> void:
	if basic_attack != null:
		basic_attack.call(&"equip_or_upgrade", data)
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
	var base_hp: float = character_data.max_hp if character_data else 120.0
	var base_speed: float = (character_data.move_speed if character_data else 200.0) * SPEED_SCALE
	var base_pickup: float = (character_data.pickup_radius if character_data else 100.0) * SPEED_SCALE
	var base_crit: float = character_data.crit_chance if character_data else 0.08
	var base_crit_mult: float = character_data.crit_multiplier if character_data else 1.75
	var base_dash: float = character_data.dash_cooldown if character_data else 2.4

	var rosary_lvl: int = get_passive_level(&"crimson_rosary")
	var ink_lvl: int = get_passive_level(&"cursed_ink")
	var tabi_lvl: int = get_passive_level(&"phantom_tabi")
	var bell_lvl: int = get_passive_level(&"soul_bell")

	var new_max_hp: float = base_hp + float(rosary_lvl) * 20.0 + float(PlayerProgress.enhance_armor) * 15.0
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


func _emit_equipment_changed() -> void:
	var passive_summary: Array = []
	for id in passive_order:
		passive_summary.append(passives[id])
	var wpn_summary: Array = basic_attack.call(&"get_equipped_summary") if basic_attack != null else []
	EventBus.equipment_changed.emit(wpn_summary, passive_summary)


func _on_xp_collected(amount: int) -> void:
	if health.is_dead:
		return
	var gained: int = maxi(1, roundi(float(amount) * _stat_xp_mult))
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


func _on_died() -> void:
	EventBus.player_died.emit()
