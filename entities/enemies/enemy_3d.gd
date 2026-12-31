extends CharacterBody3D

const SPEED_SCALE := 0.035

static var _frames_cache: Dictionary = {}

const STYLE_CONFIG := {
	&"wisp": ["res://assets/sprites/enemies/shadow_wisp.png", Vector2i(32, 32), 5.0, 0.044, 0.70],
	&"acolyte": ["res://assets/sprites/enemies/cursed_acolyte.png", Vector2i(32, 32), 5.0, 0.044, 0.70],
	&"oni": ["res://assets/sprites/enemies/oni_brute.png", Vector2i(48, 48), 4.0, 0.048, 1.15],
	&"kitsune": ["res://assets/sprites/enemies/kitsune_phantom.png", Vector2i(32, 32), 6.0, 0.044, 0.72],
	&"crow": ["res://assets/sprites/enemies/plague_crow.png", Vector2i(32, 32), 7.0, 0.044, 0.76],
	&"samurai": ["res://assets/sprites/enemies/bone_samurai.png", Vector2i(32, 32), 5.0, 0.046, 0.74],
	&"lantern": ["res://assets/sprites/enemies/lantern_specter.png", Vector2i(32, 32), 5.0, 0.044, 0.72],
	&"tengu": ["res://assets/sprites/enemies/crimson_tengu.png", Vector2i(32, 32), 6.0, 0.046, 0.76],
	&"marionette": ["res://assets/sprites/enemies/soul_marionette.png", Vector2i(32, 32), 5.0, 0.044, 0.72],
	&"jorogumo": ["res://assets/sprites/enemies/jorogumo_weaver.png", Vector2i(32, 32), 6.0, 0.046, 0.74],
	&"void_stalker": ["res://assets/sprites/enemies/void_stalker.png", Vector2i(32, 32), 6.0, 0.046, 0.74],
	&"blood_priest": ["res://assets/sprites/enemies/blood_priest.png", Vector2i(48, 48), 4.0, 0.048, 1.15],
	&"dullahan": ["res://assets/sprites/enemies/dullahan_knight.png", Vector2i(48, 48), 4.0, 0.049, 1.15],
	&"oni_shogun": ["res://assets/sprites/enemies/oni_shogun.png", Vector2i(48, 48), 4.0, 0.052, 1.25],
}

@onready var sprite: AnimatedSprite3D = $Sprite
@onready var health: HealthComponent = $HealthComponent

var enemy_data: EnemyData
var target: Node3D
var separation_push: Vector3 = Vector3.ZERO
var hit_radius: float = 0.50

var _move_speed: float = 3.3
var _contact_damage: float = 10.0
var _knockback_velocity: Vector3 = Vector3.ZERO
var _is_dying: bool = false
var _contact_cd: float = 0.0
var _flash_timer: float = 0.0


func _ready() -> void:
	add_to_group(&"enemies_3d")
	health.died.connect(_on_died)


func on_pool_acquire() -> void:
	_is_dying = false
	_knockback_velocity = Vector3.ZERO
	separation_push = Vector3.ZERO
	_contact_cd = 0.0
	_flash_timer = 0.0
	if sprite != null:
		sprite.modulate = Color.WHITE


func on_pool_release() -> void:
	_is_dying = true
	_knockback_velocity = Vector3.ZERO
	separation_push = Vector3.ZERO


func configure(data: EnemyData, hp_scale: float, target_node: Node3D) -> void:
	enemy_data = data
	target = target_node
	_move_speed = (data.move_speed if data else 95.0) * SPEED_SCALE
	_contact_damage = data.contact_damage if data else 10.0
	hit_radius = clampf((data.radius if data else 14.0) * SPEED_SCALE, 0.42, 1.15)
	health.reset_hp((data.max_hp if data else 24.0) * hp_scale)

	var style: StringName = data.visual_style if data else &"wisp"
	_apply_style(style)


func _apply_style(style: StringName) -> void:
	if sprite == null:
		return
	var cfg: Array = STYLE_CONFIG.get(style, STYLE_CONFIG[&"wisp"])
	var sf := _get_sprite_frames(style)
	if sf != null:
		sprite.sprite_frames = sf
		sprite.play(&"move")
	sprite.pixel_size = float(cfg[3])
	sprite.position.y = float(cfg[4])


static func _get_sprite_frames(style: StringName) -> SpriteFrames:
	if _frames_cache.has(style):
		return _frames_cache[style] as SpriteFrames

	var cfg: Array = STYLE_CONFIG.get(style, STYLE_CONFIG[&"wisp"])
	var path: String = str(cfg[0])
	var cell_size: Vector2i = cfg[1]
	var fps: float = float(cfg[2])

	var tex := load(path) as Texture2D
	if tex == null:
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		if img != null and not img.is_empty():
			tex = ImageTexture.create_from_image(img)
	if tex == null:
		return null

	var sf := SpriteFrames.new()
	sf.add_animation(&"move")
	sf.set_animation_speed(&"move", fps)
	sf.set_animation_loop(&"move", true)

	for col in 2:
		var atlas := AtlasTexture.new()
		atlas.atlas = tex
		atlas.region = Rect2(col * cell_size.x, 0, cell_size.x, cell_size.y)
		sf.add_frame(&"move", atlas)

	_frames_cache[style] = sf
	return sf


func _physics_process(delta: float) -> void:
	if _is_dying or not visible:
		return

	if _contact_cd > 0.0:
		_contact_cd = maxf(0.0, _contact_cd - delta)

	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		if sprite != null:
			var t: float = _flash_timer / 0.14
			sprite.modulate = Color(1.0 + t * 0.8, 1.0 - t * 0.55, 1.0 - t * 0.55, 1.0)
	elif sprite != null:
		sprite.modulate = Color.WHITE

	var move_dir := Vector3.ZERO
	if target != null and is_instance_valid(target):
		var dx: float = target.global_position.x - global_position.x
		var dz: float = target.global_position.z - global_position.z
		var dist_sq: float = dx * dx + dz * dz
		if dist_sq > 0.001:
			var inv_d: float = 1.0 / sqrt(dist_sq)
			move_dir = Vector3(dx * inv_d, 0.0, dz * inv_d)
			if sprite != null and not is_zero_approx(move_dir.x):
				sprite.flip_h = move_dir.x < 0.0

		var touch_r: float = hit_radius + 0.36
		if dist_sq <= touch_r * touch_r and _contact_cd <= 0.0:
			_contact_cd = 0.55
			target.call(&"take_contact_damage", _contact_damage, move_dir)

	_knockback_velocity = _knockback_velocity.move_toward(Vector3.ZERO, 24.0 * delta)
	velocity.x = move_dir.x * _move_speed + _knockback_velocity.x + separation_push.x
	velocity.z = move_dir.z * _move_speed + _knockback_velocity.z + separation_push.z
	velocity.y = 0.0
	move_and_slide()
	global_position.x = clampf(global_position.x, -19.2, 19.2)
	global_position.z = clampf(global_position.z, -19.2, 19.2)
	global_position.y = 0.0
	separation_push = Vector3.ZERO


func take_projectile_hit(amount: float, is_crit: bool, knockback: Vector3) -> void:
	if _is_dying or not visible or amount <= 0.0:
		return
	_flash_timer = 0.14
	var kb_flat := Vector3(knockback.x, 0.0, knockback.z)
	_knockback_velocity += kb_flat
	if _knockback_velocity.length() > 14.0:
		_knockback_velocity = _knockback_velocity.normalized() * 14.0
	AudioManager.play_sfx(&"crit" if is_crit else &"hit", 0.08)
	EventBus.damage_dealt.emit(Vector2(global_position.x, global_position.z), amount, is_crit, false)
	health.take_damage(amount)


func _on_died() -> void:
	if _is_dying:
		return
	_is_dying = true
	EventBus.enemy_died.emit(Vector2(global_position.x, global_position.z), enemy_data)
	PoolManager.release(self)
