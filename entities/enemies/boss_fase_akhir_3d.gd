extends CharacterBody3D

signal boss_hp_changed(current: float, max_hp: float, boss_name: String)
signal boss_skill_announced(skill_name: String)
signal boss_defeated()

const BOSS_SHEET_PATH := "res://assets/sprites/enemies/boss_fase_akhir_sheet.png"
const BOSS_NAME := "PARASITE OVERLORD · FASE AKHIR"
const BOSS_MAX_HP := 6000.0

enum State {
	INTRO_RISE,
	IDLE,
	BASIC_WINDUP,
	SKILL1_WINDUP,
	SKILL2_WINDUP,
	SKILL2_TAILS,
	SKILL3_WINDUP,
	SKILL4_WINDUP,
	SKILL4_SWEEP,
	SKILL5_CHARGE,
	SKILL5_LASER,
	RECOVER,
}

@onready var sprite: AnimatedSprite3D = $Sprite
@onready var aura_light: OmniLight3D = $AuraLight
@onready var health: HealthComponent = $HealthComponent

var target: Node3D
var effects_parent: Node3D
var arena_bounds: Rect2 = Rect2(-18.0, -18.0, 36.0, 36.0)
var separation_push: Vector3 = Vector3.ZERO
var hit_radius: float = 4.6

var _state: State = State.INTRO_RISE
var _state_timer: float = 0.85
var _skill_cooldown: float = 1.6
var _basic_cd: float = 0.9
var _last_skill_id: int = -1
var _is_dying: bool = false
var _flash_timer: float = 0.0
var _time: float = 0.0
var _base_sprite_y: float = 4.9

var _telegraph_node: Node3D = null
var _abyss_mist: Node3D = null

# Basic attack target
var _basic_target: Vector3 = Vector3.ZERO

# Skill 1 (Big Far Slash)
var _slash_dir: Vector3 = Vector3(0.0, 0.0, 1.0)
var _big_slashes: Array[Dictionary] = []

# Skill 2 (Spiked Tails — 5 seconds fast from ground)
var _tail_duration_left: float = 0.0
var _tail_spawn_cd: float = 0.0
var _active_tails: Array[Dictionary] = []

# Skill 3 (Ground Hands — Stun)
var _hand_spots: Array[Vector3] = []
var _hand_warns: Array[Node3D] = []
var _active_hands: Array[Dictionary] = []

# Skill 4 (Giant Horizontal Sword Sweep Left<->Right, Shift Dodge)
var _sweep_from_left: bool = true
var _sweep_progress: float = 0.0
var _sweep_blade_node: Node3D = null
var _sweep_hit_player: bool = false

# Skill 5 (Mouth Laser Beam — 3 seconds tracking player, Shift Dodge)
var _laser_angle: float = 0.0
var _laser_duration_left: float = 0.0
var _laser_tick_cd: float = 0.0
var _laser_root: Node3D = null
var _laser_charge_orb: MeshInstance3D = null
var _laser_impact_ring: Node3D = null

var _transient_vfx: Array[Dictionary] = []


func _ready() -> void:
	add_to_group(&"enemies_3d")
	add_to_group(&"boss_3d")
	_setup_sprite()
	_setup_abyss_mist()
	health.hp_changed.connect(_on_hp_changed)
	health.died.connect(_on_died)


func setup_boss(target_node: Node3D, fx_parent: Node3D, bounds: Rect2) -> void:
	target = target_node
	effects_parent = fx_parent if fx_parent != null else get_parent() as Node3D
	arena_bounds = bounds
	health.reset_hp(BOSS_MAX_HP)
	boss_hp_changed.emit(health.current_hp, health.max_hp, BOSS_NAME)
	_state = State.INTRO_RISE
	_state_timer = 0.85
	_skill_cooldown = 1.4
	_basic_cd = 0.7
	if sprite != null:
		sprite.position.y = -4.5
	_play_anim(&"roar")
	boss_skill_announced.emit("PARASITE OVERLORD · FASE AKHIR BANGKIT!")
	EventBus.camera_shake_requested.emit(0.70)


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
		[&"idle", 0],
		[&"slash", 1],
		[&"roar", 2],
		[&"laser", 3],
	]
	for d in defs:
		var aname: StringName = d[0]
		var col: int = int(d[1])
		sf.add_animation(aname)
		sf.set_animation_speed(aname, 4.0)
		sf.set_animation_loop(aname, true)
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(col * fw, 0, fw, fh)
		sf.add_frame(aname, at)

	sprite.sprite_frames = sf
	sprite.pixel_size = 11.4 / float(fh)
	_base_sprite_y = 4.9
	sprite.position = Vector3(0.0, _base_sprite_y, -1.2)
	sprite.play(&"idle")


func _setup_abyss_mist() -> void:
	_abyss_mist = Node3D.new()
	_abyss_mist.position = Vector3(0.0, 0.08, -1.0)
	add_child(_abyss_mist)

	var mist_mat := StandardMaterial3D.new()
	mist_mat.albedo_color = Color(0.06, 0.01, 0.10, 0.82)
	mist_mat.emission_enabled = true
	mist_mat.emission = Color(0.24, 0.03, 0.36, 1.0)
	mist_mat.emission_energy_multiplier = 0.45
	mist_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var cloud_specs := [
		[Vector3(0.0, 0.0, 0.0), 6.2, 0.16],
		[Vector3(-4.5, 0.02, 0.2), 3.6, 0.14],
		[Vector3(4.5, 0.02, 0.2), 3.6, 0.14],
	]
	for sp in cloud_specs:
		var disc := MeshInstance3D.new()
		var dmesh := CylinderMesh.new()
		dmesh.top_radius = float(sp[1])
		dmesh.bottom_radius = float(sp[1]) * 1.12
		dmesh.height = float(sp[2])
		dmesh.radial_segments = 24
		disc.mesh = dmesh
		disc.material_override = mist_mat
		disc.position = sp[0] as Vector3
		disc.scale = Vector3(1.0, 1.0, 0.36)
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_abyss_mist.add_child(disc)


func _play_anim(anim: StringName) -> void:
	if sprite != null and sprite.sprite_frames != null and sprite.animation != anim:
		sprite.play(anim)


func _mouth_world_pos() -> Vector3:
	return global_position + Vector3(0.0, 4.38, -1.05)


func _physics_process(delta: float) -> void:
	if _is_dying:
		return
	_time += delta

	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		if sprite != null:
			var t := _flash_timer / 0.12
			sprite.modulate = Color(1.0 + t * 0.9, 1.0 - t * 0.45, 1.0 - t * 0.45, 1.0)
	elif sprite != null:
		sprite.modulate = Color.WHITE

	if aura_light != null:
		aura_light.light_energy = 3.0 + sin(_time * 4.2) * 0.5

	_update_big_slashes(delta)
	_update_spiked_tails(delta)
	_update_ground_hands(delta)
	_update_transient_vfx(delta)

	if target == null or not is_instance_valid(target):
		return

	match _state:
		State.INTRO_RISE:
			_state_timer -= delta
			var t := clampf(1.0 - (_state_timer / 0.85), 0.0, 1.0)
			var ease_out := 1.0 - pow(1.0 - t, 3.0)
			if sprite != null:
				sprite.position.y = lerpf(-4.5, _base_sprite_y, ease_out)
			if _state_timer <= 0.0:
				if sprite != null:
					sprite.position.y = _base_sprite_y
				_play_anim(&"idle")
				_state = State.IDLE
		State.IDLE:
			_process_idle(delta)
		State.BASIC_WINDUP:
			_process_basic_windup(delta)
		State.SKILL1_WINDUP:
			_process_skill1_windup(delta)
		State.SKILL2_WINDUP:
			_process_skill2_windup(delta)
		State.SKILL2_TAILS:
			_process_skill2_tails(delta)
		State.SKILL3_WINDUP:
			_process_skill3_windup(delta)
		State.SKILL4_WINDUP:
			_process_skill4_windup(delta)
		State.SKILL4_SWEEP:
			_process_skill4_sweep(delta)
		State.SKILL5_CHARGE:
			_process_skill5_charge(delta)
		State.SKILL5_LASER:
			_process_skill5_laser(delta)
		State.RECOVER:
			_state_timer -= delta
			_play_anim(&"idle")
			if sprite != null:
				sprite.position.y = _base_sprite_y + sin(_time * 2.8) * 0.22
			if _state_timer <= 0.0:
				_state = State.IDLE
				_skill_cooldown = randf_range(1.15, 1.65)


func _process_idle(delta: float) -> void:
	_play_anim(&"idle")
	if sprite != null:
		sprite.position.y = _base_sprite_y + sin(_time * 2.8) * 0.25
		sprite.position.x = sin(_time * 1.4) * 0.35

	_skill_cooldown -= delta
	_basic_cd -= delta

	if _skill_cooldown <= 0.0:
		var sid := _pick_random_skill()
		_start_skill(sid)
	elif _basic_cd <= 0.0:
		_start_basic_attack()


func _pick_random_skill() -> int:
	var candidates: Array[int] = []
	for id in [1, 2, 3, 4, 5]:
		if id != _last_skill_id:
			candidates.append(id)
	var chosen: int = candidates[randi() % candidates.size()]
	_last_skill_id = chosen
	return chosen


# --- BASIC ATTACK: GIANT BLADE SLAM ---
func _start_basic_attack() -> void:
	_clear_telegraph()
	_basic_target = Vector3(target.global_position.x, 0.0, clampf(target.global_position.z, -5.5, 11.0))
	_state = State.BASIC_WINDUP
	_state_timer = 0.48
	_play_anim(&"slash")
	_telegraph_node = _spawn_circle_telegraph(_basic_target, 2.55, Color(0.94, 0.16, 0.44, 0.52))


func _process_basic_windup(delta: float) -> void:
	_state_timer -= delta
	if _state_timer <= 0.0:
		_clear_telegraph()
		_play_anim(&"slash")
		EventBus.camera_shake_requested.emit(0.32)
		AudioManager.play_sfx(&"hit", 0.02)
		_spawn_impact_ring(_basic_target, 2.7, Color(0.98, 0.14, 0.46, 0.92), 0.32)
		if target != null and is_instance_valid(target):
			var dx := target.global_position.x - _basic_target.x
			var dz := target.global_position.z - _basic_target.z
			if dx * dx + dz * dz <= 2.65 * 2.65:
				target.call(&"take_contact_damage", 22.0, Vector3(dx, 0.0, dz).normalized())
		_basic_cd = 1.65
		_state = State.IDLE


func _start_skill(skill_id: int) -> void:
	_clear_telegraph()
	match skill_id:
		1:
			# Skill 1: Giant Far Slash
			boss_skill_announced.emit("SKILL 1 · SLASH BESAR & JAUH")
			_state = State.SKILL1_WINDUP
			_state_timer = 0.55
			var origin := Vector3(global_position.x, 0.0, -7.2)
			var d := Vector3(target.global_position.x - origin.x, 0.0, target.global_position.z - origin.z)
			_slash_dir = d.normalized() if d.length_squared() > 0.01 else Vector3(0.0, 0.0, 1.0)
			_play_anim(&"slash")
			_telegraph_node = _spawn_lane_telegraph(origin, _slash_dir, 3.6, 25.0, Color(0.96, 0.14, 0.44, 0.58))
		2:
			# Skill 2: Spiked Tails erupting rapidly from ground for 5 seconds
			boss_skill_announced.emit("SKILL 2 · EKOR BERDURI (5 DETIK)")
			_state = State.SKILL2_WINDUP
			_state_timer = 0.42
			_play_anim(&"roar")
			EventBus.camera_shake_requested.emit(0.35)
		3:
			# Skill 3: Ground Hands causing STUN
			boss_skill_announced.emit("SKILL 3 · TANGAN TANAH (STUN)")
			_state = State.SKILL3_WINDUP
			_state_timer = 0.52
			_play_anim(&"roar")
			_prepare_ground_hands()
		4:
			# Skill 4: Giant Horizontal Sword Sweep Left<->Right (Shift Dodge!)
			_sweep_from_left = randi() % 2 == 0
			var dir_label := "KIRI → KANAN" if _sweep_from_left else "KANAN → KIRI"
			boss_skill_announced.emit("SKILL 4 · SAPUAN PEDANG (%s · SHIFT DODGE!)" % dir_label)
			_state = State.SKILL4_WINDUP
			_state_timer = 0.68
			_sweep_hit_player = false
			_play_anim(&"slash")
			_telegraph_node = _spawn_sweep_telegraph(_sweep_from_left)
		5:
			# Skill 5: Mouth Laser Beam tracking player for 3 seconds (Shift Dodge!)
			boss_skill_announced.emit("SKILL 5 · LASER BEAM MULUT (3 DETIK · SHIFT DODGE!)")
			_state = State.SKILL5_CHARGE
			_state_timer = 0.65
			_play_anim(&"laser")
			var mouth := _mouth_world_pos()
			var d := Vector3(target.global_position.x - mouth.x, 0.0, target.global_position.z - mouth.z)
			_laser_angle = atan2(d.x, d.z)
			_create_laser_charge()


# --- SKILL 1: GIANT FAR SLASH ---
func _process_skill1_windup(delta: float) -> void:
	_state_timer -= delta
	if _state_timer <= 0.0:
		_clear_telegraph()
		var origin := Vector3(global_position.x, 1.15, -7.2)
		_spawn_big_slash_wave(origin, _slash_dir)
		EventBus.camera_shake_requested.emit(0.45)
		AudioManager.play_sfx(&"dash", 0.0)
		_state = State.RECOVER
		_state_timer = 0.55


func _spawn_big_slash_wave(origin: Vector3, dir: Vector3) -> void:
	var root_fx := Node3D.new()
	effects_parent.add_child(root_fx)
	root_fx.global_position = origin
	root_fx.rotation.y = atan2(dir.x, dir.z)

	var edge_mat := StandardMaterial3D.new()
	edge_mat.albedo_color = Color(0.82, 0.08, 0.26, 0.96)
	edge_mat.emission_enabled = true
	edge_mat.emission = Color(0.96, 0.12, 0.36, 1.0)
	edge_mat.emission_energy_multiplier = 1.45
	edge_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var aura_mat := StandardMaterial3D.new()
	aura_mat.albedo_color = Color(0.28, 0.04, 0.46, 0.78)
	aura_mat.emission_enabled = true
	aura_mat.emission = Color(0.56, 0.08, 0.88, 1.0)
	aura_mat.emission_energy_multiplier = 1.25
	aura_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	# Center crescent tip
	var center_blade := MeshInstance3D.new()
	var cmesh := BoxMesh.new()
	cmesh.size = Vector3(1.8, 0.24, 0.55)
	center_blade.mesh = cmesh
	center_blade.material_override = edge_mat
	center_blade.position = Vector3(0.0, 0.0, 0.35)
	center_blade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root_fx.add_child(center_blade)

	# Swept-back crescent wings (left & right)
	for side_sign in [-1.0, 1.0]:
		var wing := MeshInstance3D.new()
		var wmesh := BoxMesh.new()
		wmesh.size = Vector3(1.85, 0.22, 0.48)
		wing.mesh = wmesh
		wing.material_override = edge_mat
		wing.position = Vector3(side_sign * 1.45, 0.0, -0.18)
		wing.rotation_degrees = Vector3(0.0, -side_sign * 28.0, 0.0)
		wing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root_fx.add_child(wing)

		var wake := MeshInstance3D.new()
		var wkmesh := BoxMesh.new()
		wkmesh.size = Vector3(1.65, 0.14, 1.45)
		wake.mesh = wkmesh
		wake.material_override = aura_mat
		wake.position = Vector3(side_sign * 1.15, -0.06, -0.95)
		wake.rotation_degrees = Vector3(0.0, -side_sign * 18.0, 0.0)
		wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root_fx.add_child(wake)

	_big_slashes.append({
		"node": root_fx,
		"dir": dir,
		"speed": 22.5,
		"life": 1.35,
		"hit": false,
	})


func _update_big_slashes(delta: float) -> void:
	for i in range(_big_slashes.size() - 1, -1, -1):
		var s: Dictionary = _big_slashes[i]
		var node := s["node"] as Node3D
		s["life"] = float(s["life"]) - delta
		if not is_instance_valid(node) or float(s["life"]) <= 0.0:
			if is_instance_valid(node):
				node.queue_free()
			_big_slashes.remove_at(i)
			continue
		var dir: Vector3 = s["dir"]
		node.global_position += dir * (float(s["speed"]) * delta)
		if not bool(s["hit"]) and target != null and is_instance_valid(target):
			var rel := Vector3(target.global_position.x - node.global_position.x, 0.0, target.global_position.z - node.global_position.z)
			var fwd := rel.dot(dir)
			var right := dir.cross(Vector3.UP).normalized()
			var side := absf(rel.dot(right))
			if absf(fwd) <= 1.25 and side <= 2.15:
				s["hit"] = true
				target.call(&"take_contact_damage", 26.0, dir)


# --- SKILL 2: SPIKED TAILS ERUPTING FROM GROUND FOR 5 SECONDS FAST ---
func _process_skill2_windup(delta: float) -> void:
	_state_timer -= delta
	if _state_timer <= 0.0:
		_state = State.SKILL2_TAILS
		_tail_duration_left = 5.0
		_tail_spawn_cd = 0.0
		_play_anim(&"roar")


func _process_skill2_tails(delta: float) -> void:
	_tail_duration_left -= delta
	_tail_spawn_cd -= delta
	if sprite != null:
		sprite.position.x = sin(_time * 24.0) * 0.25

	if _tail_spawn_cd <= 0.0 and _tail_duration_left > 0.0:
		_tail_spawn_cd = 0.24
		var tpos := Vector3(
			clampf(target.global_position.x + randf_range(-0.65, 0.65), arena_bounds.position.x + 1.5, arena_bounds.end.x - 1.5),
			0.0,
			clampf(target.global_position.z + randf_range(-0.65, 0.65), -5.5, arena_bounds.end.y - 1.5)
		)
		var warn := _spawn_circle_telegraph(tpos, 1.25, Color(0.58, 0.08, 0.92, 0.72))
		_active_tails.append({
			"pos": tpos,
			"warn": warn,
			"mesh": null,
			"phase": 0,
			"timer": 0.26,
		})

	if _tail_duration_left <= 0.0:
		_state = State.RECOVER
		_state_timer = 0.65


func _update_spiked_tails(delta: float) -> void:
	for i in range(_active_tails.size() - 1, -1, -1):
		var tl: Dictionary = _active_tails[i]
		tl["timer"] = float(tl["timer"]) - delta
		var phase: int = int(tl["phase"])
		if phase == 0 and float(tl["timer"]) <= 0.0:
			var warn := tl["warn"] as Node3D
			if is_instance_valid(warn):
				warn.queue_free()
			var pos: Vector3 = tl["pos"]
			tl["mesh"] = _create_spiked_tail_mesh(pos)
			tl["phase"] = 1
			tl["timer"] = 0.30
			AudioManager.play_sfx(&"crit", 0.16)
			EventBus.camera_shake_requested.emit(0.14)
			if target != null and is_instance_valid(target):
				var dx := target.global_position.x - pos.x
				var dz := target.global_position.z - pos.z
				if dx * dx + dz * dz <= 1.32 * 1.32:
					target.call(&"take_contact_damage", 16.0, Vector3(dx, 0.0, dz).normalized())
		elif phase == 1:
			var m := tl["mesh"] as Node3D
			if is_instance_valid(m):
				m.scale.y = maxf(0.1, float(tl["timer"]) / 0.30)
			if float(tl["timer"]) <= 0.0:
				if is_instance_valid(m):
					m.queue_free()
				_active_tails.remove_at(i)


func _create_spiked_tail_mesh(pos: Vector3) -> Node3D:
	var root_fx := Node3D.new()
	effects_parent.add_child(root_fx)
	root_fx.global_position = pos

	var tail_mat := StandardMaterial3D.new()
	tail_mat.albedo_color = Color(0.16, 0.04, 0.22, 1.0)
	tail_mat.emission_enabled = true
	tail_mat.emission = Color(0.64, 0.10, 0.92, 1.0)
	tail_mat.emission_energy_multiplier = 1.6

	var thorn_mat := StandardMaterial3D.new()
	thorn_mat.albedo_color = Color(0.88, 0.16, 0.44, 1.0)
	thorn_mat.emission_enabled = true
	thorn_mat.emission = Color(0.92, 0.14, 0.48, 1.0)
	thorn_mat.emission_energy_multiplier = 2.0

	var shaft := MeshInstance3D.new()
	var cmesh := CylinderMesh.new()
	cmesh.top_radius = 0.0
	cmesh.bottom_radius = 0.30
	cmesh.height = 3.1
	cmesh.radial_segments = 6
	shaft.mesh = cmesh
	shaft.material_override = tail_mat
	shaft.position = Vector3(0.0, 1.5, 0.0)
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root_fx.add_child(shaft)

	for k in 3:
		var spike := MeshInstance3D.new()
		var smesh := CylinderMesh.new()
		smesh.top_radius = 0.0
		smesh.bottom_radius = 0.09
		smesh.height = 0.55
		smesh.radial_segments = 5
		spike.mesh = smesh
		spike.material_override = thorn_mat
		var ang := float(k) * (TAU / 3.0)
		spike.position = Vector3(cos(ang) * 0.22, 0.7 + float(k) * 0.65, sin(ang) * 0.22)
		spike.rotation = Vector3(0.65, ang, 0.65)
		spike.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root_fx.add_child(spike)

	return root_fx


# --- SKILL 3: GROUND HANDS CAUSING STUN ---
func _prepare_ground_hands() -> void:
	_clear_hand_warns()
	_hand_spots.clear()
	var p := Vector3(target.global_position.x, 0.0, clampf(target.global_position.z, -5.5, 11.0))
	var offsets := [Vector3.ZERO, Vector3(-3.0, 0.0, 1.6), Vector3(3.0, 0.0, -1.4)]
	for off in offsets:
		var spot := Vector3(
			clampf(p.x + off.x, arena_bounds.position.x + 2.0, arena_bounds.end.x - 2.0),
			0.0,
			clampf(p.z + off.z, -5.5, arena_bounds.end.y - 2.0)
		)
		_hand_spots.append(spot)
		_hand_warns.append(_spawn_circle_telegraph(spot, 1.65, Color(0.76, 0.14, 0.98, 0.72)))


func _clear_hand_warns() -> void:
	for w in _hand_warns:
		if is_instance_valid(w):
			w.queue_free()
	_hand_warns.clear()


func _process_skill3_windup(delta: float) -> void:
	_state_timer -= delta
	if _state_timer <= 0.0:
		_clear_hand_warns()
		EventBus.camera_shake_requested.emit(0.40)
		AudioManager.play_sfx(&"hit", 0.0)
		for spot in _hand_spots:
			var hand_node := _create_ground_hand_mesh(spot)
			_active_hands.append({"node": hand_node, "timer": 0.95})
			if target != null and is_instance_valid(target):
				var dx := target.global_position.x - spot.x
				var dz := target.global_position.z - spot.z
				if dx * dx + dz * dz <= 1.72 * 1.72:
					var dodged: bool = target.has_method(&"is_invulnerable") and bool(target.call(&"is_invulnerable"))
					if not dodged:
						if target.has_method(&"apply_stun"):
							target.call(&"apply_stun", 1.5)
						target.call(&"take_contact_damage", 15.0, Vector3.ZERO)
		_state = State.RECOVER
		_state_timer = 0.70


func _create_ground_hand_mesh(pos: Vector3) -> Node3D:
	var root_fx := Node3D.new()
	effects_parent.add_child(root_fx)
	root_fx.global_position = pos

	var skin_mat := StandardMaterial3D.new()
	skin_mat.albedo_color = Color(0.36, 0.06, 0.14, 1.0)
	skin_mat.emission_enabled = true
	skin_mat.emission = Color(0.56, 0.06, 0.24, 1.0)
	skin_mat.emission_energy_multiplier = 0.65

	var claw_mat := StandardMaterial3D.new()
	claw_mat.albedo_color = Color(0.14, 0.03, 0.18, 1.0)
	claw_mat.emission_enabled = true
	claw_mat.emission = Color(0.68, 0.12, 0.96, 1.0)
	claw_mat.emission_energy_multiplier = 1.05

	var rift_mat := StandardMaterial3D.new()
	rift_mat.albedo_color = Color(0.45, 0.06, 0.72, 0.85)
	rift_mat.emission_enabled = true
	rift_mat.emission = Color(0.68, 0.12, 0.98, 1.0)
	rift_mat.emission_energy_multiplier = 1.35
	rift_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rift_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	# Ground crack ring around erupting wrist
	var rift := MeshInstance3D.new()
	var rmesh := TorusMesh.new()
	rmesh.inner_radius = 0.45
	rmesh.outer_radius = 0.88
	rmesh.rings = 16
	rmesh.ring_segments = 6
	rift.mesh = rmesh
	rift.material_override = rift_mat
	rift.position = Vector3(0.0, 0.05, 0.0)
	rift.scale = Vector3(1.0, 0.18, 1.0)
	rift.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root_fx.add_child(rift)

	# Muscular demonic forearm & palm bursting out of ground
	var wrist := MeshInstance3D.new()
	var wmesh := CylinderMesh.new()
	wmesh.top_radius = 0.40
	wmesh.bottom_radius = 0.28
	wmesh.height = 1.25
	wmesh.radial_segments = 8
	wrist.mesh = wmesh
	wrist.material_override = skin_mat
	wrist.position = Vector3(0.0, 0.62, 0.0)
	wrist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root_fx.add_child(wrist)

	# 5 gnarled demonic talons clutching upward
	for f in 5:
		var finger := MeshInstance3D.new()
		var fmesh := CylinderMesh.new()
		fmesh.top_radius = 0.02
		fmesh.bottom_radius = 0.10
		fmesh.height = 1.05
		fmesh.radial_segments = 6
		finger.mesh = fmesh
		finger.material_override = claw_mat
		var ang := float(f) * (TAU / 5.0)
		finger.position = Vector3(cos(ang) * 0.34, 1.62, sin(ang) * 0.34)
		finger.rotation = Vector3(sin(ang) * 0.38, 0.0, -cos(ang) * 0.38)
		finger.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root_fx.add_child(finger)

	return root_fx


func _update_ground_hands(delta: float) -> void:
	for i in range(_active_hands.size() - 1, -1, -1):
		var h: Dictionary = _active_hands[i]
		h["timer"] = float(h["timer"]) - delta
		var node := h["node"] as Node3D
		if not is_instance_valid(node) or float(h["timer"]) <= 0.0:
			if is_instance_valid(node):
				node.queue_free()
			_active_hands.remove_at(i)
			continue
		var t := clampf(float(h["timer"]) / 0.25, 0.0, 1.0)
		node.scale.y = maxf(0.1, t)


# --- SKILL 4: GIANT HORIZONTAL SWORD SWEEP LEFT<->RIGHT (SHIFT DODGE!) ---
func _spawn_sweep_telegraph(from_left: bool) -> Node3D:
	var root_fx := Node3D.new()
	effects_parent.add_child(root_fx)
	root_fx.global_position = Vector3(0.0, 0.05, 3.0)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.98, 0.12, 0.36, 0.36)
	mat.emission_enabled = true
	mat.emission = Color(0.98, 0.14, 0.42, 1.0)
	mat.emission_energy_multiplier = 1.5
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var zone := MeshInstance3D.new()
	var zmesh := BoxMesh.new()
	zmesh.size = Vector3(32.0, 0.03, 20.0)
	zone.mesh = zmesh
	zone.material_override = mat
	zone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root_fx.add_child(zone)

	# Bright starting edge bar showing which side the giant blade sweeps from
	var edge := MeshInstance3D.new()
	var emesh := BoxMesh.new()
	emesh.size = Vector3(1.1, 0.12, 20.0)
	edge.mesh = emesh
	var emat := mat.duplicate() as StandardMaterial3D
	emat.albedo_color = Color(1.0, 0.42, 0.56, 0.92)
	emat.emission_energy_multiplier = 2.8
	edge.material_override = emat
	edge.position = Vector3(-15.0 if from_left else 15.0, 0.08, 0.0)
	edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root_fx.add_child(edge)

	return root_fx


func _process_skill4_windup(delta: float) -> void:
	_state_timer -= delta
	if _state_timer <= 0.0:
		_clear_telegraph()
		_state = State.SKILL4_SWEEP
		_sweep_progress = 0.0
		_sweep_hit_player = false
		_play_anim(&"slash")
		_create_giant_sweep_blade()
		AudioManager.play_sfx(&"dash", 0.0)
		EventBus.camera_shake_requested.emit(0.45)


func _create_giant_sweep_blade() -> void:
	_clear_sweep_blade()
	_sweep_blade_node = Node3D.new()
	effects_parent.add_child(_sweep_blade_node)
	var start_x := -15.5 if _sweep_from_left else 15.5
	_sweep_blade_node.global_position = Vector3(start_x, 0.95, 3.0)

	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.16, 0.03, 0.16, 0.96)
	body_mat.emission_enabled = true
	body_mat.emission = Color(0.46, 0.06, 0.38, 1.0)
	body_mat.emission_energy_multiplier = 0.95

	var edge_mat := StandardMaterial3D.new()
	edge_mat.albedo_color = Color(0.92, 0.14, 0.34, 0.98)
	edge_mat.emission_enabled = true
	edge_mat.emission = Color(1.0, 0.16, 0.42, 1.0)
	edge_mat.emission_energy_multiplier = 1.65
	edge_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var wake_mat := StandardMaterial3D.new()
	wake_mat.albedo_color = Color(0.48, 0.06, 0.82, 0.56)
	wake_mat.emission_enabled = true
	wake_mat.emission = Color(0.68, 0.10, 0.96, 1.0)
	wake_mat.emission_energy_multiplier = 1.15
	wake_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var lead_sign := 1.0 if _sweep_from_left else -1.0

	# Colossal dark parasite sword spine
	var spine := MeshInstance3D.new()
	var smesh := BoxMesh.new()
	smesh.size = Vector3(0.62, 0.28, 21.0)
	spine.mesh = smesh
	spine.material_override = body_mat
	spine.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sweep_blade_node.add_child(spine)

	# Razor-sharp crimson cutting edge leading the sweep
	var edge := MeshInstance3D.new()
	var emesh := BoxMesh.new()
	emesh.size = Vector3(0.28, 0.14, 21.6)
	edge.mesh = emesh
	edge.material_override = edge_mat
	edge.position = Vector3(lead_sign * 0.42, 0.0, 0.0)
	edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sweep_blade_node.add_child(edge)

	# Translucent purple slash trail behind blade
	var wake := MeshInstance3D.new()
	var wmesh := BoxMesh.new()
	wmesh.size = Vector3(1.85, 0.10, 20.5)
	wake.mesh = wmesh
	wake.material_override = wake_mat
	wake.position = Vector3(-lead_sign * 1.15, -0.05, 0.0)
	wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sweep_blade_node.add_child(wake)


func _clear_sweep_blade() -> void:
	if _sweep_blade_node != null and is_instance_valid(_sweep_blade_node):
		_sweep_blade_node.queue_free()
	_sweep_blade_node = null


func _process_skill4_sweep(delta: float) -> void:
	_sweep_progress += delta / 0.58
	var t := clampf(_sweep_progress, 0.0, 1.0)
	var cur_x := lerpf(-15.5, 15.5, t) if _sweep_from_left else lerpf(15.5, -15.5, t)
	if _sweep_blade_node != null:
		_sweep_blade_node.global_position.x = cur_x

	if not _sweep_hit_player and target != null and is_instance_valid(target):
		if absf(target.global_position.x - cur_x) <= 1.25:
			var dodged: bool = target.has_method(&"is_invulnerable") and bool(target.call(&"is_invulnerable"))
			if not dodged:
				_sweep_hit_player = true
				var push := Vector3(1.0 if _sweep_from_left else -1.0, 0.0, 0.0)
				target.call(&"take_contact_damage", 32.0, push)
				EventBus.camera_shake_requested.emit(0.55)

	if _sweep_progress >= 1.0:
		_clear_sweep_blade()
		_state = State.RECOVER
		_state_timer = 0.65


# --- SKILL 5: MOUTH LASER BEAM (3 SECONDS TRACKING PLAYER, SHIFT DODGE!) ---
func _create_laser_charge() -> void:
	_clear_laser()
	_laser_charge_orb = MeshInstance3D.new()
	effects_parent.add_child(_laser_charge_orb)
	_laser_charge_orb.global_position = _mouth_world_pos()

	var smesh := SphereMesh.new()
	smesh.radius = 0.65
	smesh.height = 1.3
	_laser_charge_orb.mesh = smesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.75, 1.0, 0.95)
	mat.emission_enabled = true
	mat.emission = Color(0.92, 0.24, 1.0, 1.0)
	mat.emission_energy_multiplier = 3.6
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_laser_charge_orb.material_override = mat
	_laser_charge_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var aim_dir := Vector3(sin(_laser_angle), 0.0, cos(_laser_angle))
	var mouth := _mouth_world_pos()
	_telegraph_node = _spawn_lane_telegraph(Vector3(mouth.x, 0.0, mouth.z), aim_dir, 1.65, 27.0, Color(0.88, 0.18, 1.0, 0.52))


func _process_skill5_charge(delta: float) -> void:
	_state_timer -= delta
	if _laser_charge_orb != null:
		var pulse := 0.75 + sin(_time * 28.0) * 0.28
		_laser_charge_orb.scale = Vector3(pulse, pulse, pulse)
	if _state_timer <= 0.0:
		_clear_telegraph()
		_state = State.SKILL5_LASER
		_laser_duration_left = 3.0
		_laser_tick_cd = 0.0
		_create_laser_beam()
		EventBus.camera_shake_requested.emit(0.45)
		AudioManager.play_sfx(&"crit", 0.0)


func _create_laser_beam() -> void:
	_laser_root = Node3D.new()
	effects_parent.add_child(_laser_root)
	_laser_root.global_position = _mouth_world_pos()

	var core_mat := StandardMaterial3D.new()
	core_mat.albedo_color = Color(1.0, 0.90, 0.98, 0.98)
	core_mat.emission_enabled = true
	core_mat.emission = Color(1.0, 0.42, 0.88, 1.0)
	core_mat.emission_energy_multiplier = 2.6
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var outer_mat := StandardMaterial3D.new()
	outer_mat.albedo_color = Color(0.72, 0.08, 0.88, 0.52)
	outer_mat.emission_enabled = true
	outer_mat.emission = Color(0.86, 0.10, 0.68, 1.0)
	outer_mat.emission_energy_multiplier = 1.85
	outer_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	outer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var core := MeshInstance3D.new()
	var cmesh := CylinderMesh.new()
	cmesh.top_radius = 0.28
	cmesh.bottom_radius = 0.34
	cmesh.height = 28.0
	cmesh.radial_segments = 12
	core.mesh = cmesh
	core.material_override = core_mat
	core.position = Vector3(0.0, 0.0, -14.0)
	core.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_laser_root.add_child(core)

	var outer := MeshInstance3D.new()
	var omesh := CylinderMesh.new()
	omesh.top_radius = 0.68
	omesh.bottom_radius = 0.84
	omesh.height = 28.0
	omesh.radial_segments = 12
	outer.mesh = omesh
	outer.material_override = outer_mat
	outer.position = Vector3(0.0, 0.0, -14.0)
	outer.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_laser_root.add_child(outer)

	_laser_impact_ring = _spawn_circle_telegraph(Vector3(0.0, 0.0, 2.0), 1.35, Color(0.95, 0.22, 1.0, 0.82))


func _clear_laser() -> void:
	if _laser_root != null and is_instance_valid(_laser_root):
		_laser_root.queue_free()
	_laser_root = null
	if _laser_charge_orb != null and is_instance_valid(_laser_charge_orb):
		_laser_charge_orb.queue_free()
	_laser_charge_orb = null
	if _laser_impact_ring != null and is_instance_valid(_laser_impact_ring):
		_laser_impact_ring.queue_free()
	_laser_impact_ring = null


func _process_skill5_laser(delta: float) -> void:
	_laser_duration_left -= delta
	if _laser_tick_cd > 0.0:
		_laser_tick_cd = maxf(0.0, _laser_tick_cd - delta)

	var mouth := _mouth_world_pos()
	var to_p := Vector3(target.global_position.x - mouth.x, 0.0, target.global_position.z - mouth.z)
	var desired_angle := atan2(to_p.x, maxf(1.5, to_p.z))
	# Track player steadily while leaving fair Shift-dodge counterplay
	var diff := wrapf(desired_angle - _laser_angle, -PI, PI)
	var max_step := 0.85 * delta
	_laser_angle += clampf(diff, -max_step, max_step)

	var beam_dir := Vector3(sin(_laser_angle), 0.0, cos(_laser_angle)).normalized()
	if _laser_root != null:
		# Aim downward from open mouth (y=4.38) straight across player plane (y=0.65)
		var ground_target := Vector3(mouth.x + beam_dir.x * 14.0, 0.65, mouth.z + beam_dir.z * 14.0)
		_laser_root.scale = Vector3.ONE
		_laser_root.look_at(ground_target, Vector3.UP)
		var pulse := 0.92 + sin(_time * 36.0) * 0.14
		_laser_root.scale = Vector3(pulse, pulse, 1.0)
		if _laser_impact_ring != null and is_instance_valid(_laser_impact_ring):
			_laser_impact_ring.global_position = Vector3(ground_target.x, 0.06, ground_target.z)

	if int(_time * 16.0) % 3 == 0:
		EventBus.camera_shake_requested.emit(0.10)

	# Damage check along beam corridor (Shift dash i-frames cleanly dodge through!)
	if _laser_tick_cd <= 0.0 and target != null and is_instance_valid(target):
		var rel := Vector3(target.global_position.x - mouth.x, 0.0, target.global_position.z - mouth.z)
		var proj := rel.dot(beam_dir)
		if proj > 1.0 and proj < 26.0:
			var perp := (rel - beam_dir * proj).length()
			if perp <= 1.05:
				var dodged: bool = target.has_method(&"is_invulnerable") and bool(target.call(&"is_invulnerable"))
				if not dodged:
					_laser_tick_cd = 0.30
					target.call(&"take_contact_damage", 14.0, beam_dir)

	if _laser_duration_left <= 0.0:
		_clear_laser()
		_state = State.RECOVER
		_state_timer = 0.80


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
	mat.emission_energy_multiplier = 1.8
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
	mat.emission_energy_multiplier = 1.9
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


func take_projectile_hit(amount: float, is_crit: bool, _knockback: Vector3) -> void:
	if _is_dying or _state == State.INTRO_RISE or not visible or amount <= 0.0:
		return
	_flash_timer = 0.12
	AudioManager.play_sfx(&"crit" if is_crit else &"hit", 0.08)
	EventBus.damage_dealt.emit(Vector2(global_position.x + randf_range(-1.8, 1.8), global_position.z + 2.5), amount, is_crit, false)
	health.take_damage(amount)


func _on_hp_changed(current: float, max_hp: float) -> void:
	boss_hp_changed.emit(current, max_hp, BOSS_NAME)


func _on_died() -> void:
	if _is_dying:
		return
	_is_dying = true
	_clear_telegraph()
	_clear_hand_warns()
	_clear_sweep_blade()
	_clear_laser()
	for s in _big_slashes:
		if is_instance_valid(s["node"]):
			(s["node"] as Node3D).queue_free()
	_big_slashes.clear()
	for tl in _active_tails:
		if is_instance_valid(tl["warn"]):
			(tl["warn"] as Node3D).queue_free()
		if is_instance_valid(tl["mesh"]):
			(tl["mesh"] as Node3D).queue_free()
	_active_tails.clear()
	for h in _active_hands:
		if is_instance_valid(h["node"]):
			(h["node"] as Node3D).queue_free()
	_active_hands.clear()
	EventBus.camera_shake_requested.emit(0.90)
	boss_defeated.emit()
	queue_free()
