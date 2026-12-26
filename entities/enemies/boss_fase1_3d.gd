extends CharacterBody3D

signal boss_hp_changed(current: float, max_hp: float, boss_name: String)
signal boss_skill_announced(skill_name: String)
signal boss_defeated()
signal phase2_transform_ready()

const BOSS_SHEET_PATH := "res://assets/sprites/enemies/boss_fase1_sheet.png"
const BOSS_NAME := "PARASITE LORD · FASE 1"
const BOSS_MAX_HP := 2000.0

enum State {
	STALK,
	BASIC_WINDUP,
	SKILL1_WINDUP,
	SKILL2_WINDUP,
	SKILL2_AIRBORNE,
	SKILL3_WINDUP,
	SKILL3_SPIKES,
	SKILL4_WINDUP,
	SKILL4_SPIN,
	SKILL5_WINDUP,
	SKILL5_EXTEND,
	SKILL5_PULL,
	SKILL5_CLEAVE_WARN,
	RECOVER,
	PHASE2_TRANSFORM,
}

@onready var sprite: AnimatedSprite3D = $Sprite
@onready var aura_light: OmniLight3D = $AuraLight
@onready var health: HealthComponent = $HealthComponent

var target: Node3D
var effects_parent: Node3D
var arena_bounds: Rect2 = Rect2(-18.0, -18.0, 36.0, 36.0)
var separation_push: Vector3 = Vector3.ZERO
var hit_radius: float = 0.88
var triggers_phase2_transform: bool = false
var _transform_elapsed: float = 0.0
var _transform_start_pos: Vector3 = Vector3.ZERO

var _state: State = State.STALK
var _state_timer: float = 0.0
var _skill_cooldown: float = 1.35
var _last_skill_id: int = -1
var _basic_attack_cd: float = 0.0
var _basic_attack_dir: Vector3 = Vector3.RIGHT

var _move_speed: float = 3.6
var _knockback_velocity: Vector3 = Vector3.ZERO
var _is_dying: bool = false
var _contact_cd: float = 0.0
var _flash_timer: float = 0.0
var _time: float = 0.0

# Skill 1 (Straight Slash)
var _aim_dir: Vector3 = Vector3.RIGHT
var _telegraph_node: Node3D = null

# Skill 2 (Leap Slam)
var _leap_start: Vector3 = Vector3.ZERO
var _leap_target: Vector3 = Vector3.ZERO
var _leap_duration: float = 0.52

# Skill 3 (Ground Sword — 3 seconds rapid spikes at player)
var _spike_duration_left: float = 0.0
var _spike_spawn_cd: float = 0.0
var _active_spikes: Array[Dictionary] = []

# Skill 4 (Spinning Chase)
var _spin_vortex: Node3D = null
var _spin_hit_cd: float = 0.0

# Skill 5 (Extend Claw Arm -> Pull -> Slash)
var _grab_arm_root: Node3D = null
var _grab_arm_shaft: MeshInstance3D = null
var _grab_claw: Node3D = null
var _grab_dir: Vector3 = Vector3.RIGHT
var _grab_max_len: float = 9.5
var _grab_progress: float = 0.0
var _grab_caught: bool = false
var _pull_start_pos: Vector3 = Vector3.ZERO
var _pull_end_pos: Vector3 = Vector3.ZERO

# Active straight slash projectiles
var _slash_waves: Array[Dictionary] = []
var _transient_vfx: Array[Dictionary] = []


func _ready() -> void:
	add_to_group(&"enemies_3d")
	add_to_group(&"boss_3d")
	_setup_sprite()
	health.hp_changed.connect(_on_hp_changed)
	health.died.connect(_on_died)


func setup_boss(target_node: Node3D, fx_parent: Node3D, bounds: Rect2) -> void:
	target = target_node
	effects_parent = fx_parent if fx_parent != null else get_parent() as Node3D
	arena_bounds = bounds
	health.reset_hp(BOSS_MAX_HP)
	boss_hp_changed.emit(health.current_hp, health.max_hp, BOSS_NAME)
	_skill_cooldown = 1.25
	_state = State.STALK
	_play_anim(&"idle")


func _setup_sprite() -> void:
	var tex := load(BOSS_SHEET_PATH) as Texture2D
	if tex == null:
		var img := Image.load_from_file(ProjectSettings.globalize_path(BOSS_SHEET_PATH))
		if img != null and not img.is_empty():
			tex = ImageTexture.create_from_image(img)
	if tex == null or sprite == null:
		return

	var fw: int = maxi(1, tex.get_width() / 4)
	var fh: int = maxi(1, tex.get_height())

	var sf := SpriteFrames.new()
	var defs := [
		[&"idle", [0], 4.0, true],
		[&"walk", [1, 0], 6.5, true],
		[&"slash", [2], 8.0, false],
		[&"plunge", [3], 6.0, false],
	]
	for d in defs:
		var aname: StringName = d[0]
		sf.add_animation(aname)
		sf.set_animation_speed(aname, float(d[2]))
		sf.set_animation_loop(aname, bool(d[3]))
		for col in d[1]:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(int(col) * fw, 0, fw, fh)
			sf.add_frame(aname, at)

	sprite.sprite_frames = sf
	sprite.pixel_size = 2.25 / float(fh)
	sprite.position.y = 1.12
	sprite.play(&"idle")


func _play_anim(anim: StringName) -> void:
	if sprite != null and sprite.sprite_frames != null and sprite.animation != anim:
		sprite.play(anim)


func _physics_process(delta: float) -> void:
	if _is_dying:
		return
	_time += delta

	if _contact_cd > 0.0:
		_contact_cd = maxf(0.0, _contact_cd - delta)
	if _basic_attack_cd > 0.0:
		_basic_attack_cd = maxf(0.0, _basic_attack_cd - delta)
	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		if sprite != null:
			var t: float = _flash_timer / 0.14
			sprite.modulate = Color(1.0 + t * 0.8, 1.0 - t * 0.55, 1.0 - t * 0.55, 1.0)
	elif sprite != null:
		sprite.modulate = Color.WHITE

	if aura_light != null:
		aura_light.light_energy = 1.55 + sin(_time * 4.5) * 0.25

	_update_slash_waves(delta)
	_update_ground_spikes(delta)
	_update_transient_vfx(delta)

	if target == null or not is_instance_valid(target):
		return

	match _state:
		State.STALK:
			_process_stalk(delta)
		State.BASIC_WINDUP:
			_process_basic_windup(delta)
		State.SKILL1_WINDUP:
			_process_skill1_windup(delta)
		State.SKILL2_WINDUP:
			_process_skill2_windup(delta)
		State.SKILL2_AIRBORNE:
			_process_skill2_airborne(delta)
		State.SKILL3_WINDUP:
			_process_skill3_windup(delta)
		State.SKILL3_SPIKES:
			_process_skill3_spikes(delta)
		State.SKILL4_WINDUP:
			_process_skill4_windup(delta)
		State.SKILL4_SPIN:
			_process_skill4_spin(delta)
		State.SKILL5_WINDUP:
			_process_skill5_windup(delta)
		State.SKILL5_EXTEND:
			_process_skill5_extend(delta)
		State.SKILL5_PULL:
			_process_skill5_pull(delta)
		State.SKILL5_CLEAVE_WARN:
			_process_skill5_cleave_warn(delta)
		State.RECOVER:
			_state_timer -= delta
			_play_anim(&"idle")
			if _state_timer <= 0.0:
				_state = State.STALK
				_skill_cooldown = randf_range(0.95, 1.35)
		State.PHASE2_TRANSFORM:
			_process_phase2_transform(delta)

	_clamp_to_arena()
	separation_push = Vector3.ZERO


func _dir_to_target() -> Vector3:
	if target == null:
		return Vector3.RIGHT
	var d := Vector3(target.global_position.x - global_position.x, 0.0, target.global_position.z - global_position.z)
	return d.normalized() if d.length_squared() > 0.001 else Vector3.RIGHT


func _dist_to_target() -> float:
	if target == null:
		return 999.0
	var dx := target.global_position.x - global_position.x
	var dz := target.global_position.z - global_position.z
	return sqrt(dx * dx + dz * dz)


func _face_dir(dir: Vector3) -> void:
	if sprite != null and absf(dir.x) > 0.05:
		sprite.flip_h = dir.x < 0.0


func _process_stalk(delta: float) -> void:
	var dir := _dir_to_target()
	_face_dir(dir)
	_play_anim(&"walk")

	_knockback_velocity = _knockback_velocity.move_toward(Vector3.ZERO, 26.0 * delta)
	velocity.x = dir.x * _move_speed + _knockback_velocity.x
	velocity.z = dir.z * _move_speed + _knockback_velocity.z
	velocity.y = 0.0
	move_and_slide()
	global_position.y = 0.0

	if _dist_to_target() <= 2.25 and _basic_attack_cd <= 0.0:
		_start_basic_attack()
		return

	_skill_cooldown -= delta
	if _skill_cooldown <= 0.0:
		var skill_id := _pick_random_skill()
		_start_skill(skill_id)


func _pick_random_skill() -> int:
	var candidates: Array[int] = []
	for id in [1, 2, 3, 4, 5]:
		if id != _last_skill_id:
			candidates.append(id)
	var chosen: int = candidates[randi() % candidates.size()]
	_last_skill_id = chosen
	return chosen


func _start_basic_attack() -> void:
	_clear_telegraph()
	_basic_attack_dir = _dir_to_target()
	_face_dir(_basic_attack_dir)
	velocity = Vector3.ZERO
	_state = State.BASIC_WINDUP
	_state_timer = 0.24
	_play_anim(&"slash")
	_telegraph_node = _spawn_circle_telegraph(global_position + _basic_attack_dir * 1.35, 1.85, Color(0.86, 0.18, 0.56, 0.45))


func _process_basic_windup(delta: float) -> void:
	_state_timer -= delta
	if _state_timer <= 0.0:
		_clear_telegraph()
		_play_anim(&"slash")
		var hit_center := global_position + _basic_attack_dir * 1.35
		_spawn_impact_ring(hit_center, 1.95, Color(0.92, 0.16, 0.48, 0.88), 0.24)
		AudioManager.play_sfx(&"dash", 0.06)
		EventBus.camera_shake_requested.emit(0.18)
		if target != null and is_instance_valid(target):
			var dx := target.global_position.x - hit_center.x
			var dz := target.global_position.z - hit_center.z
			if dx * dx + dz * dz <= 1.95 * 1.95:
				target.call(&"take_contact_damage", 18.0, _basic_attack_dir)
		_basic_attack_cd = 1.15
		_state = State.STALK


func _start_skill(skill_id: int) -> void:
	_clear_telegraph()
	_aim_dir = _dir_to_target()
	_face_dir(_aim_dir)
	velocity = Vector3.ZERO

	match skill_id:
		1:
			# Skill 1: Straight Slash Wave
			boss_skill_announced.emit("SKILL 1 · SLASH LURUS")
			_state = State.SKILL1_WINDUP
			_state_timer = 0.42
			_play_anim(&"slash")
			_telegraph_node = _spawn_lane_telegraph(global_position, _aim_dir, 1.35, 14.5, Color(0.94, 0.18, 0.46, 0.55))
		2:
			# Skill 2: Leap Slam onto Player
			boss_skill_announced.emit("SKILL 2 · LOMPAT TERJANG")
			_state = State.SKILL2_WINDUP
			_state_timer = 0.36
			_leap_start = global_position
			_leap_target = Vector3(target.global_position.x, 0.0, target.global_position.z)
			_play_anim(&"plunge")
			_telegraph_node = _spawn_circle_telegraph(_leap_target, 2.15, Color(0.96, 0.22, 0.38, 0.55))
		3:
			# Skill 3: Ground Sword Plunge (3 seconds rapid spikes under player)
			boss_skill_announced.emit("SKILL 3 · PEDANG TANAH (3 DETIK)")
			_state = State.SKILL3_WINDUP
			_state_timer = 0.35
			_play_anim(&"plunge")
			_telegraph_node = _spawn_circle_telegraph(global_position, 1.8, Color(0.68, 0.16, 0.96, 0.55))
		4:
			# Skill 4: Spinning Whirlwind Chase
			boss_skill_announced.emit("SKILL 4 · PUTARAN PARASIT")
			_state = State.SKILL4_WINDUP
			_state_timer = 0.32
			_play_anim(&"slash")
			_telegraph_node = _spawn_circle_telegraph(global_position, 1.9, Color(0.82, 0.20, 0.94, 0.55))
		5:
			# Skill 5: Extend Clawed Arm -> Pull Player -> Instant Slash
			boss_skill_announced.emit("SKILL 5 · TARIKAN PARASIT")
			_state = State.SKILL5_WINDUP
			_state_timer = 0.44
			_grab_dir = _aim_dir
			_grab_caught = false
			_play_anim(&"walk")
			_telegraph_node = _spawn_lane_telegraph(global_position, _grab_dir, 1.1, _grab_max_len, Color(0.76, 0.18, 0.98, 0.58))


# --- SKILL 1: STRAIGHT SLASH ---
func _process_skill1_windup(delta: float) -> void:
	_state_timer -= delta
	if _state_timer <= 0.0:
		_clear_telegraph()
		_spawn_straight_slash_wave(global_position + Vector3(0.0, 0.85, 0.0) + _aim_dir * 0.9, _aim_dir)
		EventBus.camera_shake_requested.emit(0.24)
		AudioManager.play_sfx(&"dash", 0.08)
		_state = State.RECOVER
		_state_timer = 0.42


func _spawn_straight_slash_wave(origin: Vector3, dir: Vector3) -> void:
	var root_fx := Node3D.new()
	effects_parent.add_child(root_fx)
	root_fx.global_position = origin
	root_fx.rotation.y = atan2(dir.x, dir.z)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.95, 0.18, 0.48, 0.95)
	mat.emission_enabled = true
	mat.emission = Color(0.88, 0.14, 0.58, 1.0)
	mat.emission_energy_multiplier = 2.4
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var core_mat := StandardMaterial3D.new()
	core_mat.albedo_color = Color(0.54, 0.10, 0.78, 0.92)
	core_mat.emission_enabled = true
	core_mat.emission = Color(0.68, 0.16, 0.98, 1.0)
	core_mat.emission_energy_multiplier = 2.0

	var blade := MeshInstance3D.new()
	var bmesh := BoxMesh.new()
	bmesh.size = Vector3(1.85, 0.18, 0.48)
	blade.mesh = bmesh
	blade.material_override = mat
	blade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root_fx.add_child(blade)

	var wake := MeshInstance3D.new()
	var wmesh := BoxMesh.new()
	wmesh.size = Vector3(1.35, 0.10, 1.25)
	wake.mesh = wmesh
	wake.material_override = core_mat
	wake.position = Vector3(0.0, -0.05, -0.68)
	wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root_fx.add_child(wake)

	_slash_waves.append({
		"node": root_fx,
		"dir": dir,
		"speed": 21.0,
		"life": 0.95,
		"hit": false,
	})


func _update_slash_waves(delta: float) -> void:
	for i in range(_slash_waves.size() - 1, -1, -1):
		var w: Dictionary = _slash_waves[i]
		var node := w["node"] as Node3D
		w["life"] = float(w["life"]) - delta
		if not is_instance_valid(node) or float(w["life"]) <= 0.0:
			if is_instance_valid(node):
				node.queue_free()
			_slash_waves.remove_at(i)
			continue
		var dir: Vector3 = w["dir"]
		node.global_position += dir * (float(w["speed"]) * delta)
		if not bool(w["hit"]) and target != null and is_instance_valid(target):
			var dx := target.global_position.x - node.global_position.x
			var dz := target.global_position.z - node.global_position.z
			if dx * dx + dz * dz <= 1.25 * 1.25:
				w["hit"] = true
				target.call(&"take_contact_damage", 22.0, dir)


# --- SKILL 2: LEAP SLAM ---
func _process_skill2_windup(delta: float) -> void:
	_state_timer -= delta
	if _state_timer <= 0.0:
		_state = State.SKILL2_AIRBORNE
		_state_timer = _leap_duration
		_leap_start = global_position
		_play_anim(&"plunge")
		AudioManager.play_sfx(&"dash", 0.04)


func _process_skill2_airborne(delta: float) -> void:
	_state_timer -= delta
	var t := clampf(1.0 - (_state_timer / maxf(0.01, _leap_duration)), 0.0, 1.0)
	var pos := _leap_start.lerp(_leap_target, t)
	var arc_h := sin(t * PI) * 4.2
	global_position = Vector3(pos.x, 0.0, pos.z)
	if sprite != null:
		sprite.position.y = 1.12 + arc_h
		sprite.scale = Vector3(1.0 + sin(t * PI) * 0.14, 1.0 + sin(t * PI) * 0.14, 1.0)

	if _state_timer <= 0.0:
		if sprite != null:
			sprite.position.y = 1.12
			sprite.scale = Vector3.ONE
		_clear_telegraph()
		EventBus.camera_shake_requested.emit(0.48)
		AudioManager.play_sfx(&"hit", 0.02)
		_spawn_impact_ring(global_position, 2.35, Color(0.95, 0.18, 0.46, 0.9), 0.36)
		if _dist_to_target() <= 2.25:
			target.call(&"take_contact_damage", 26.0, _dir_to_target())
		_state = State.RECOVER
		_state_timer = 0.55


# --- SKILL 3: GROUND SWORD PLUNGE (3.0s RAPID SPIKES AT PLAYER) ---
func _process_skill3_windup(delta: float) -> void:
	_state_timer -= delta
	if _state_timer <= 0.0:
		_clear_telegraph()
		_state = State.SKILL3_SPIKES
		_spike_duration_left = 3.0
		_spike_spawn_cd = 0.0
		_play_anim(&"plunge")
		EventBus.camera_shake_requested.emit(0.28)
		_spawn_impact_ring(global_position, 2.0, Color(0.68, 0.18, 0.98, 0.85), 0.45)


func _process_skill3_spikes(delta: float) -> void:
	_spike_duration_left -= delta
	_spike_spawn_cd -= delta
	_play_anim(&"plunge")

	if _spike_spawn_cd <= 0.0 and _spike_duration_left > 0.0:
		_spike_spawn_cd = 0.36
		var spike_pos := Vector3(target.global_position.x, 0.0, target.global_position.z)
		_spawn_tracking_ground_spike(spike_pos)

	if _spike_duration_left <= 0.0:
		_state = State.RECOVER
		_state_timer = 0.55


func _spawn_tracking_ground_spike(world_pos: Vector3) -> void:
	var warn := _spawn_circle_telegraph(world_pos, 1.15, Color(0.92, 0.16, 0.62, 0.65))
	_active_spikes.append({
		"pos": world_pos,
		"warn_node": warn,
		"blade_node": null,
		"phase": 0,
		"timer": 0.28,
		"hit": false,
	})


func _update_ground_spikes(delta: float) -> void:
	for i in range(_active_spikes.size() - 1, -1, -1):
		var sp: Dictionary = _active_spikes[i]
		sp["timer"] = float(sp["timer"]) - delta
		var phase: int = int(sp["phase"])

		if phase == 0 and float(sp["timer"]) <= 0.0:
			# Erupt parasitic sword blade straight up out of the ground!
			var warn := sp["warn_node"] as Node3D
			if is_instance_valid(warn):
				warn.queue_free()
			var pos: Vector3 = sp["pos"]
			var blade := _create_ground_sword_mesh(pos)
			sp["blade_node"] = blade
			sp["phase"] = 1
			sp["timer"] = 0.34
			AudioManager.play_sfx(&"crit", 0.14)
			EventBus.camera_shake_requested.emit(0.16)
			if target != null and is_instance_valid(target):
				var dx := target.global_position.x - pos.x
				var dz := target.global_position.z - pos.z
				if dx * dx + dz * dz <= 1.25 * 1.25:
					sp["hit"] = true
					target.call(&"take_contact_damage", 16.0, Vector3(dx, 0.0, dz).normalized())

		elif phase == 1:
			var blade := sp["blade_node"] as Node3D
			if is_instance_valid(blade):
				var t := clampf(float(sp["timer"]) / 0.34, 0.0, 1.0)
				blade.scale.y = maxf(0.1, t)
			if float(sp["timer"]) <= 0.0:
				if is_instance_valid(blade):
					blade.queue_free()
				_active_spikes.remove_at(i)


func _create_ground_sword_mesh(pos: Vector3) -> Node3D:
	var root_fx := Node3D.new()
	effects_parent.add_child(root_fx)
	root_fx.global_position = pos

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.14, 0.72, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.88, 0.16, 0.48, 1.0)
	mat.emission_energy_multiplier = 2.0

	var tip := MeshInstance3D.new()
	var cmesh := CylinderMesh.new()
	cmesh.top_radius = 0.0
	cmesh.bottom_radius = 0.24
	cmesh.height = 2.15
	cmesh.radial_segments = 6
	tip.mesh = cmesh
	tip.material_override = mat
	tip.position = Vector3(0.0, 1.05, 0.0)
	tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root_fx.add_child(tip)

	return root_fx


# --- SKILL 4: SPINNING WHIRLWIND CHASE ---
func _process_skill4_windup(delta: float) -> void:
	_state_timer -= delta
	if _state_timer <= 0.0:
		_clear_telegraph()
		_state = State.SKILL4_SPIN
		_state_timer = 2.4
		_spin_hit_cd = 0.0
		_play_anim(&"slash")
		_create_spin_vortex()


func _create_spin_vortex() -> void:
	_clear_spin_vortex()
	_spin_vortex = Node3D.new()
	_spin_vortex.position = Vector3(0.0, 0.85, 0.0)
	add_child(_spin_vortex)

	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(0.88, 0.16, 0.56, 0.82)
	ring_mat.emission_enabled = true
	ring_mat.emission = Color(0.85, 0.18, 0.92, 1.0)
	ring_mat.emission_energy_multiplier = 2.2
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var ring := MeshInstance3D.new()
	var tmesh := TorusMesh.new()
	tmesh.inner_radius = 1.45
	tmesh.outer_radius = 1.88
	tmesh.rings = 24
	tmesh.ring_segments = 8
	ring.mesh = tmesh
	ring.material_override = ring_mat
	ring.scale = Vector3(1.0, 0.22, 1.0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spin_vortex.add_child(ring)

	for k in 2:
		var arc := MeshInstance3D.new()
		var amesh := BoxMesh.new()
		amesh.size = Vector3(3.4, 0.12, 0.24)
		arc.mesh = amesh
		arc.material_override = ring_mat
		arc.rotation_degrees.y = 90.0 * float(k)
		arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_spin_vortex.add_child(arc)


func _clear_spin_vortex() -> void:
	if _spin_vortex != null and is_instance_valid(_spin_vortex):
		_spin_vortex.queue_free()
	_spin_vortex = null
	if sprite != null:
		sprite.rotation_degrees.y = 0.0


func _process_skill4_spin(delta: float) -> void:
	_state_timer -= delta
	if _spin_hit_cd > 0.0:
		_spin_hit_cd = maxf(0.0, _spin_hit_cd - delta)

	var dir := _dir_to_target()
	velocity.x = dir.x * 5.7
	velocity.z = dir.z * 5.7
	velocity.y = 0.0
	move_and_slide()
	global_position.y = 0.0

	if sprite != null:
		sprite.flip_h = int(_time * 16.0) % 2 == 0
	if _spin_vortex != null:
		_spin_vortex.rotation.y += delta * 18.0

	if _dist_to_target() <= 1.95 and _spin_hit_cd <= 0.0:
		_spin_hit_cd = 0.42
		target.call(&"take_contact_damage", 14.0, dir)
		EventBus.camera_shake_requested.emit(0.22)

	if _state_timer <= 0.0:
		_clear_spin_vortex()
		velocity = Vector3.ZERO
		_state = State.RECOVER
		_state_timer = 0.6


# --- SKILL 5: EXTEND ARM -> PULL PLAYER -> INSTANT SLASH ---
func _process_skill5_windup(delta: float) -> void:
	_state_timer -= delta
	if _state_timer <= 0.0:
		_clear_telegraph()
		_state = State.SKILL5_EXTEND
		_grab_progress = 0.0
		_grab_caught = false
		_create_grab_arm()
		AudioManager.play_sfx(&"dash", 0.06)


func _create_grab_arm() -> void:
	_clear_grab_arm()
	_grab_arm_root = Node3D.new()
	_grab_arm_root.position = Vector3(0.0, 0.92, 0.0)
	_grab_arm_root.rotation.y = atan2(_grab_dir.x, _grab_dir.z)
	add_child(_grab_arm_root)

	var arm_mat := StandardMaterial3D.new()
	arm_mat.albedo_color = Color(0.46, 0.24, 0.56, 1.0)
	arm_mat.emission_enabled = true
	arm_mat.emission = Color(0.68, 0.16, 0.52, 1.0)
	arm_mat.emission_energy_multiplier = 0.95

	_grab_arm_shaft = MeshInstance3D.new()
	var smesh := CylinderMesh.new()
	smesh.top_radius = 0.11
	smesh.bottom_radius = 0.15
	smesh.height = 1.0
	smesh.radial_segments = 8
	_grab_arm_shaft.mesh = smesh
	_grab_arm_shaft.material_override = arm_mat
	_grab_arm_shaft.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_grab_arm_shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_grab_arm_root.add_child(_grab_arm_shaft)

	_grab_claw = Node3D.new()
	_grab_arm_root.add_child(_grab_claw)
	for f in 3:
		var finger := MeshInstance3D.new()
		var fmesh := CylinderMesh.new()
		fmesh.top_radius = 0.0
		fmesh.bottom_radius = 0.055
		fmesh.height = 0.55
		fmesh.radial_segments = 6
		finger.mesh = fmesh
		finger.material_override = arm_mat
		finger.position = Vector3((float(f) - 1.0) * 0.16, 0.0, 0.22)
		finger.rotation_degrees = Vector3(90.0, (float(f) - 1.0) * 18.0, 0.0)
		finger.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_grab_claw.add_child(finger)


func _clear_grab_arm() -> void:
	if _grab_arm_root != null and is_instance_valid(_grab_arm_root):
		_grab_arm_root.queue_free()
	_grab_arm_root = null
	_grab_arm_shaft = null
	_grab_claw = null


func _update_grab_arm_length(length: float) -> void:
	var clamped := maxf(0.2, length)
	if _grab_arm_shaft != null:
		_grab_arm_shaft.scale.y = clamped
		_grab_arm_shaft.position.z = clamped * 0.5
	if _grab_claw != null:
		_grab_claw.position.z = clamped


func _process_skill5_extend(delta: float) -> void:
	_grab_progress += delta / 0.22
	var cur_len := clampf(_grab_progress, 0.0, 1.0) * _grab_max_len
	_update_grab_arm_length(cur_len)

	# Check grab collision along the claw tip
	if not _grab_caught and target != null and is_instance_valid(target):
		var claw_world := global_position + _grab_dir * cur_len
		var dx := target.global_position.x - claw_world.x
		var dz := target.global_position.z - claw_world.z
		var player_invuln: bool = target.has_method(&"is_invulnerable") and bool(target.call(&"is_invulnerable"))
		if dx * dx + dz * dz <= 1.15 * 1.15 and not player_invuln:
			_grab_caught = true
			_pull_start_pos = target.global_position
			_pull_end_pos = global_position + _grab_dir * 1.45
			_state = State.SKILL5_PULL
			_state_timer = 0.22
			EventBus.camera_shake_requested.emit(0.30)
			AudioManager.play_sfx(&"hit", 0.06)
			return

	if _grab_progress >= 1.0:
		# Missed! Retract cleanly
		_clear_grab_arm()
		_state = State.RECOVER
		_state_timer = 0.50


func _process_skill5_pull(delta: float) -> void:
	_state_timer -= delta
	var t := clampf(1.0 - (_state_timer / 0.22), 0.0, 1.0)
	if target != null and is_instance_valid(target):
		var pulled := _pull_start_pos.lerp(_pull_end_pos, t)
		target.global_position = Vector3(pulled.x, 0.0, pulled.z)
		_update_grab_arm_length(maxf(0.4, global_position.distance_to(target.global_position)))

	if _state_timer <= 0.0:
		_clear_grab_arm()
		_state = State.SKILL5_CLEAVE_WARN
		_state_timer = 0.24
		_play_anim(&"slash")
		_telegraph_node = _spawn_circle_telegraph(global_position + _grab_dir * 1.25, 2.35, Color(1.0, 0.14, 0.34, 0.72))


func _process_skill5_cleave_warn(delta: float) -> void:
	_state_timer -= delta
	if _state_timer <= 0.0:
		_clear_telegraph()
		_play_anim(&"slash")
		EventBus.camera_shake_requested.emit(0.50)
		AudioManager.play_sfx(&"crit", 0.02)
		var cleave_center := global_position + _grab_dir * 1.25
		_spawn_impact_ring(cleave_center, 2.45, Color(0.98, 0.12, 0.42, 0.95), 0.34)
		if target != null and is_instance_valid(target):
			var dx := target.global_position.x - cleave_center.x
			var dz := target.global_position.z - cleave_center.z
			if dx * dx + dz * dz <= 2.45 * 2.45:
				target.call(&"take_contact_damage", 30.0, _grab_dir)
		_state = State.RECOVER
		_state_timer = 0.65


# --- TELEGRAPH & VFX HELPERS ---
func _spawn_lane_telegraph(origin: Vector3, dir: Vector3, width: float, length: float, col: Color) -> Node3D:
	var root_fx := Node3D.new()
	effects_parent.add_child(root_fx)
	root_fx.global_position = Vector3(origin.x, 0.05, origin.z)
	root_fx.rotation.y = atan2(dir.x, dir.z)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = Color(col.r, col.g, col.b, 1.0)
	mat.emission_energy_multiplier = 1.6
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var mesh := MeshInstance3D.new()
	var quad := BoxMesh.new()
	quad.size = Vector3(width, 0.03, length)
	mesh.mesh = quad
	mesh.material_override = mat
	mesh.position = Vector3(0.0, 0.0, length * 0.5)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root_fx.add_child(mesh)

	return root_fx


func _spawn_circle_telegraph(world_pos: Vector3, radius: float, col: Color) -> Node3D:
	var root_fx := Node3D.new()
	effects_parent.add_child(root_fx)
	root_fx.global_position = Vector3(world_pos.x, 0.05, world_pos.z)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = Color(col.r, col.g, col.b, 1.0)
	mat.emission_energy_multiplier = 1.8
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var ring := MeshInstance3D.new()
	var tmesh := TorusMesh.new()
	tmesh.inner_radius = maxf(0.1, radius - 0.14)
	tmesh.outer_radius = radius
	tmesh.rings = 28
	tmesh.ring_segments = 8
	ring.mesh = tmesh
	ring.material_override = mat
	ring.scale = Vector3(1.0, 0.15, 1.0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root_fx.add_child(ring)

	var disc := MeshInstance3D.new()
	var dmesh := CylinderMesh.new()
	dmesh.top_radius = radius * 0.94
	dmesh.bottom_radius = radius * 0.94
	dmesh.height = 0.02
	dmesh.radial_segments = 24
	disc.mesh = dmesh
	var disc_mat := mat.duplicate() as StandardMaterial3D
	disc_mat.albedo_color = Color(col.r, col.g, col.b, col.a * 0.35)
	disc.material_override = disc_mat
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root_fx.add_child(disc)

	return root_fx


func _spawn_impact_ring(world_pos: Vector3, radius: float, col: Color, duration: float) -> void:
	var fx := _spawn_circle_telegraph(world_pos, radius, col)
	_transient_vfx.append({"node": fx, "timer": duration, "max_t": duration})


func _update_transient_vfx(delta: float) -> void:
	for i in range(_transient_vfx.size() - 1, -1, -1):
		var v: Dictionary = _transient_vfx[i]
		v["timer"] = float(v["timer"]) - delta
		var node := v["node"] as Node3D
		if not is_instance_valid(node) or float(v["timer"]) <= 0.0:
			if is_instance_valid(node):
				node.queue_free()
			_transient_vfx.remove_at(i)
			continue
		var ratio := 1.0 - (float(v["timer"]) / maxf(0.01, float(v["max_t"])))
		var sc := 0.55 + ratio * 0.65
		node.scale = Vector3(sc, 1.0, sc)


func _clear_telegraph() -> void:
	if _telegraph_node != null and is_instance_valid(_telegraph_node):
		_telegraph_node.queue_free()
	_telegraph_node = null


func _clamp_to_arena() -> void:
	global_position.x = clampf(global_position.x, arena_bounds.position.x + 1.0, arena_bounds.end.x - 1.0)
	global_position.z = clampf(global_position.z, arena_bounds.position.y + 1.0, arena_bounds.end.y - 1.0)


func take_projectile_hit(amount: float, is_crit: bool, knockback: Vector3) -> void:
	if _is_dying or _state == State.PHASE2_TRANSFORM or not visible or amount <= 0.0:
		return
	_flash_timer = 0.12
	_knockback_velocity += Vector3(knockback.x, 0.0, knockback.z) * 0.16
	AudioManager.play_sfx(&"crit" if is_crit else &"hit", 0.08)
	EventBus.damage_dealt.emit(Vector2(global_position.x, global_position.z), amount, is_crit, false)
	health.take_damage(amount)


func _on_hp_changed(current: float, max_hp: float) -> void:
	boss_hp_changed.emit(current, max_hp, BOSS_NAME)


func _process_phase2_transform(delta: float) -> void:
	_transform_elapsed += delta
	var dur := 1.85
	var t := clampf(_transform_elapsed / dur, 0.0, 1.0)
	var ease_t := t * t
	# Fly toward north abyss edge, soar upward, and swell dramatically in size!
	var dest := Vector3(0.0, 0.0, -10.2)
	var xz := _transform_start_pos.lerp(dest, ease_t)
	global_position = Vector3(xz.x, 0.0, xz.z)
	if sprite != null:
		sprite.position.y = 1.12 + ease_t * 7.2
		var sc := 1.0 + ease_t * 2.4
		sprite.scale = Vector3(sc, sc, 1.0)
		sprite.modulate = Color(1.0 + t * 0.6, 0.35 + (1.0 - t) * 0.65, 0.55 + (1.0 - t) * 0.45, 1.0 - maxf(0.0, (t - 0.78) / 0.22))
	if aura_light != null:
		aura_light.light_color = Color(0.98, 0.16, 0.42, 1.0)
		aura_light.light_energy = 2.0 + t * 5.0
		aura_light.omni_range = 6.5 + t * 10.0
	if int(_transform_elapsed * 12.0) % 3 == 0:
		EventBus.camera_shake_requested.emit(0.18)

	if _transform_elapsed >= dur:
		_is_dying = true
		EventBus.camera_shake_requested.emit(0.75)
		phase2_transform_ready.emit()
		queue_free()


func _cleanup_active_skills() -> void:
	_clear_telegraph()
	_clear_spin_vortex()
	_clear_grab_arm()
	for w in _slash_waves:
		if is_instance_valid(w["node"]):
			(w["node"] as Node3D).queue_free()
	_slash_waves.clear()
	for sp in _active_spikes:
		if is_instance_valid(sp["warn_node"]):
			(sp["warn_node"] as Node3D).queue_free()
		if is_instance_valid(sp["blade_node"]):
			(sp["blade_node"] as Node3D).queue_free()
	_active_spikes.clear()


func _on_died() -> void:
	if _is_dying or _state == State.PHASE2_TRANSFORM:
		return
	_cleanup_active_skills()
	if triggers_phase2_transform:
		_state = State.PHASE2_TRANSFORM
		_transform_elapsed = 0.0
		_transform_start_pos = global_position
		velocity = Vector3.ZERO
		_play_anim(&"slash")
		boss_skill_announced.emit("EVOLUSI · FASE AKHIR BANGKIT!")
		AudioManager.play_sfx(&"level_up", 0.0)
		EventBus.camera_shake_requested.emit(0.55)
		_spawn_impact_ring(global_position, 3.2, Color(0.98, 0.14, 0.42, 0.92), 0.75)
		return
	_is_dying = true
	EventBus.camera_shake_requested.emit(0.65)
	boss_defeated.emit()
	queue_free()
