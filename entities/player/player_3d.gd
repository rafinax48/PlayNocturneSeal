extends CharacterBody3D

const SPEED_SCALE := 0.035

@export var character_data: CharacterData

@onready var sprite: AnimatedSprite3D = $Sprite
@onready var aura_light: OmniLight3D = $AuraLight
@onready var reticle: Node3D = $AimReticle3D
@onready var health: HealthComponent = $HealthComponent
@onready var basic_attack: Node = $BasicAttack3D
@onready var skill_runner: Node = get_node_or_null("SkillRunner3D")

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
var _stun_timer: float = 0.0
var north_wall_limit: float = -999.0
var _stun_ring: MeshInstance3D
var _facing: StringName = &"down"
var _is_4dir: bool = false
var _has_dedicated_left: bool = false
var _aim_yaw: float = 0.0
var _aiming_left: bool = false
var _recoil_amount: float = 0.0
var _recoil_dir: Vector3 = Vector3.RIGHT
var _muzzle_flash_timer: float = 0.0
var _rest_blend: float = 1.0
var _combat_hold_timer: float = 0.0

var _gun_arm_pivot: Node3D
var _gun_arm_sprite: AnimatedSprite3D
var _muzzle_light: OmniLight3D
var _gun_arm_frame_w: float = 44.0
var _gun_arm_frame_h: float = 36.0
var _gun_arm_total_frames: int = 12
var _is_male_mc: bool = true
var _current_weapon_id: StringName = &"ofuda_barrage"
var _loaded_poses: Dictionary = {}

var _skill_override_active: bool = false
var _skill_lunge_vel: Vector3 = Vector3.ZERO
var _skill_wpn_rot_rad: float = 0.0
var _skill_custom_anchor: Vector3 = Vector3.ZERO
var _skill_has_custom_anchor: bool = false
var _skill_using_dedicated_wpn: bool = false
var _basic_body_override_active: bool = false
var _basic_move_speed_mult: float = 1.0
var _basic_step_vel: Vector3 = Vector3.ZERO
var _active_weapon_pivot_px: Vector2 = GUN_SHOULDER_PX
var _saved_normal_wpn_frames: SpriteFrames = null
var _saved_normal_wpn_w: float = 44.0
var _saved_normal_wpn_h: float = 36.0
var _saved_normal_wpn_total: int = 12
var _skill_wpn_frames_cache: Dictionary = {}

# Per-MC, per-animation, per-direction, per-frame RIGHT-SHOULDER anchor table in 64x64 sprite pixels (8 frames/row):
# Each entry is Vector3(px, py, z_depth) where:
#   px, py = exact shoulder joint pixel in displayed 64x64 frame
#   z_depth = +0.045 when character's RIGHT side faces camera (down, right),
#             -0.045 when character's RIGHT side is behind torso (up, left).
# Source: matched 1:1 to 8x8 mc_cowo_combat_sheet.png & mc_cewe_combat_sheet.png (512x512, 64x64/frame).
const GUN_ANCHOR_PX_MALE := {
	&"idle_down":  [Vector3(24.5, 26.5,  0.045), Vector3(24.5, 25.5,  0.045), Vector3(24.5, 25.5,  0.045), Vector3(24.5, 25.5,  0.045), Vector3(24.5, 25.5,  0.045), Vector3(24.5, 25.5,  0.045), Vector3(24.5, 26.5,  0.045), Vector3(24.5, 26.5,  0.045)],
	&"walk_down":  [Vector3(24.5, 25.5,  0.045), Vector3(24.5, 26.5,  0.045), Vector3(24.5, 26.5,  0.045), Vector3(24.5, 25.5,  0.045), Vector3(24.5, 25.5,  0.045), Vector3(24.5, 26.5,  0.045), Vector3(24.5, 26.5,  0.045), Vector3(24.5, 25.5,  0.045)],
	&"idle_up":    [Vector3(39.5, 26.5, -0.045), Vector3(39.5, 25.5, -0.045), Vector3(39.5, 25.5, -0.045), Vector3(39.5, 25.5, -0.045), Vector3(39.5, 25.5, -0.045), Vector3(39.5, 25.5, -0.045), Vector3(39.5, 26.5, -0.045), Vector3(39.5, 26.5, -0.045)],
	&"walk_up":    [Vector3(39.5, 25.5, -0.045), Vector3(39.5, 26.5, -0.045), Vector3(39.5, 26.5, -0.045), Vector3(39.0, 25.5, -0.045), Vector3(39.0, 25.5, -0.045), Vector3(39.5, 26.5, -0.045), Vector3(39.5, 26.5, -0.045), Vector3(39.5, 25.5, -0.045)],
	&"idle_right": [Vector3(26.5, 27.0,  0.045), Vector3(26.5, 26.0,  0.045), Vector3(26.5, 26.0,  0.045), Vector3(26.5, 26.0,  0.045), Vector3(26.5, 26.0,  0.045), Vector3(26.5, 26.0,  0.045), Vector3(26.5, 27.0,  0.045), Vector3(26.5, 27.0,  0.045)],
	&"walk_right": [Vector3(27.0, 27.0,  0.045), Vector3(28.5, 26.0,  0.045), Vector3(28.5, 26.0,  0.045), Vector3(27.5, 28.0,  0.045), Vector3(27.5, 28.0,  0.045), Vector3(28.5, 26.0,  0.045), Vector3(28.5, 26.0,  0.045), Vector3(27.0, 27.0,  0.045)],
	&"idle_left":  [Vector3(31.0, 27.0, -0.045), Vector3(31.0, 26.0, -0.045), Vector3(31.0, 26.0, -0.045), Vector3(31.0, 26.0, -0.045), Vector3(31.0, 26.0, -0.045), Vector3(31.0, 26.0, -0.045), Vector3(31.0, 27.0, -0.045), Vector3(31.0, 27.0, -0.045)],
	&"walk_left":  [Vector3(30.0, 27.0, -0.045), Vector3(28.5, 26.0, -0.045), Vector3(28.5, 26.0, -0.045), Vector3(29.5, 28.0, -0.045), Vector3(29.5, 28.0, -0.045), Vector3(28.5, 26.0, -0.045), Vector3(28.5, 26.0, -0.045), Vector3(30.0, 27.0, -0.045)],
}

const GUN_ANCHOR_PX_FEMALE := {
	&"idle_down":  [Vector3(25.0, 25.5,  0.045), Vector3(25.0, 24.5,  0.045), Vector3(25.0, 24.5,  0.045), Vector3(25.0, 24.5,  0.045), Vector3(25.0, 24.5,  0.045), Vector3(25.0, 24.5,  0.045), Vector3(25.0, 25.5,  0.045), Vector3(25.0, 25.5,  0.045)],
	&"walk_down":  [Vector3(25.0, 24.5,  0.045), Vector3(25.0, 25.5,  0.045), Vector3(25.0, 25.5,  0.045), Vector3(25.5, 24.5,  0.045), Vector3(25.5, 24.5,  0.045), Vector3(25.0, 25.5,  0.045), Vector3(25.0, 25.5,  0.045), Vector3(25.0, 24.5,  0.045)],
	&"idle_up":    [Vector3(38.5, 25.5, -0.045), Vector3(38.5, 24.5, -0.045), Vector3(38.5, 24.5, -0.045), Vector3(38.5, 24.5, -0.045), Vector3(38.5, 24.5, -0.045), Vector3(38.5, 24.5, -0.045), Vector3(38.5, 25.5, -0.045), Vector3(38.5, 25.5, -0.045)],
	&"walk_up":    [Vector3(39.0, 24.5, -0.045), Vector3(38.5, 25.5, -0.045), Vector3(38.5, 25.5, -0.045), Vector3(38.5, 24.5, -0.045), Vector3(38.5, 24.5, -0.045), Vector3(38.5, 25.5, -0.045), Vector3(38.5, 25.5, -0.045), Vector3(39.0, 24.5, -0.045)],
	&"idle_right": [Vector3(27.0, 26.5,  0.045), Vector3(27.0, 25.5,  0.045), Vector3(27.0, 25.5,  0.045), Vector3(27.0, 25.5,  0.045), Vector3(27.0, 25.5,  0.045), Vector3(27.0, 25.5,  0.045), Vector3(27.0, 26.5,  0.045), Vector3(27.0, 26.5,  0.045)],
	&"walk_right": [Vector3(27.0, 26.5,  0.045), Vector3(29.0, 25.5,  0.045), Vector3(29.0, 25.5,  0.045), Vector3(28.5, 26.5,  0.045), Vector3(28.5, 26.5,  0.045), Vector3(29.0, 25.5,  0.045), Vector3(29.0, 25.5,  0.045), Vector3(27.0, 26.5,  0.045)],
	&"idle_left":  [Vector3(29.5, 26.5, -0.045), Vector3(29.5, 25.5, -0.045), Vector3(29.5, 25.5, -0.045), Vector3(29.5, 25.5, -0.045), Vector3(29.5, 25.5, -0.045), Vector3(29.5, 25.5, -0.045), Vector3(29.5, 26.5, -0.045), Vector3(29.5, 26.5, -0.045)],
	&"walk_left":  [Vector3(30.0, 26.5, -0.045), Vector3(28.5, 25.5, -0.045), Vector3(28.5, 25.5, -0.045), Vector3(29.0, 26.5, -0.045), Vector3(29.0, 26.5, -0.045), Vector3(28.5, 25.5, -0.045), Vector3(28.5, 25.5, -0.045), Vector3(30.0, 26.5, -0.045)],
}

const WALK_FRAME_PITCH_RAD: Array[float] = [0.020, 0.008, -0.014, 0.006, 0.022, 0.008, -0.014, 0.006]
const GUN_SHOULDER_PX := Vector2(7.0, 22.0)
const GUN_MUZZLE_LEN := 0.66


func _ready() -> void:
	if character_data == null:
		character_data = load("res://data/characters/exorcist.tres") as CharacterData

	GameManager.player = self
	_setup_sprite()
	_setup_combat_weapon_rig()
	_recalculate_stats(true)

	health.hp_changed.connect(_on_hp_changed)
	health.died.connect(_on_died)
	EventBus.xp_collected.connect(_on_xp_collected)

	EventBus.player_hp_changed.emit(health.current_hp, health.max_hp)
	EventBus.player_xp_changed.emit(xp, xp_required, level)
	EventBus.player_dash_changed.emit(1.0)


func _load_texture_safe(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path):
		var tex := load(res_path) as Texture2D
		if tex != null and tex.get_width() >= 64:
			return tex
	var abs_path: String = ProjectSettings.globalize_path(res_path)
	if not FileAccess.file_exists(res_path) and not FileAccess.file_exists(abs_path):
		return null
	var img := Image.load_from_file(abs_path)
	if img != null and not img.is_empty():
		return ImageTexture.create_from_image(img)
	return null


func ensure_pose_loaded(pose_id: StringName, cols: int, rows: int, frame_count: int, durations: PackedFloat32Array, omni_sheet: bool = false) -> Dictionary:
	var cache_key := StringName("%s_%s" % [String(pose_id), "m" if _is_male_mc else "f"])
	if _loaded_poses.has(cache_key):
		return _loaded_poses[cache_key] as Dictionary

	var res := {"has_sheet": false, "anims": {}}
	if sprite == null or sprite.sprite_frames == null or pose_id == &"":
		_loaded_poses[cache_key] = res
		return res

	var sf := sprite.sprite_frames
	var mc_prefix: String = "mc_cowo" if _is_male_mc else "mc_cewe"
	var candidates: Array[Array] = []
	if omni_sheet:
		candidates.append([&"omni", "res://assets/sprites/characters/battle_v2/%s_%s.png" % [mc_prefix, String(pose_id)]])
	else:
		# Support both canonical mc_{mc}_{pose_id}.png (Right default) and explicit _right/_left/_down/_up suffixes
		candidates.append([&"right", "res://assets/sprites/characters/battle_v2/%s_%s_right.png" % [mc_prefix, String(pose_id)]])
		candidates.append([&"right", "res://assets/sprites/characters/battle_v2/%s_%s.png" % [mc_prefix, String(pose_id)]])
		for d in ["left", "down", "up"]:
			candidates.append([StringName(d), "res://assets/sprites/characters/battle_v2/%s_%s_%s.png" % [mc_prefix, String(pose_id), d]])

	var anims_map: Dictionary = {}
	for item in candidates:
		var dir_key: StringName = item[0] as StringName
		if anims_map.has(dir_key):
			continue
		var path_str: String = str(item[1])
		var tex := _load_texture_safe(path_str)
		if tex == null:
			continue

		var grid_c: int = maxi(1, cols)
		var grid_r: int = maxi(1, rows)
		# Auto-detect standard battle_v2 sheet layouts (4x4=256x256, 4x3=256x192, 4x2=256x128, 1x8=512x64)
		if tex.get_width() == 256 and tex.get_height() == 256:
			grid_c = 4
			grid_r = 4
		elif tex.get_width() == 256 and tex.get_height() == 192:
			grid_c = 4
			grid_r = 3
		elif tex.get_width() == 256 and tex.get_height() == 128:
			grid_c = 4
			grid_r = 2
		elif tex.get_width() == 512 and tex.get_height() == 64:
			grid_c = 8
			grid_r = 1

		var fw: int = maxi(1, tex.get_width() / grid_c)
		var fh: int = maxi(1, tex.get_height() / grid_r)
		var total_cells: int = mini(maxi(1, frame_count), grid_c * grid_r)
		var anim_name := StringName("skill_%s_%s" % [String(pose_id), String(dir_key)])
		if sf.has_animation(anim_name):
			sf.remove_animation(anim_name)
		sf.add_animation(anim_name)
		sf.set_animation_speed(anim_name, 20.0)
		sf.set_animation_loop(anim_name, false)

		for f_i in total_cells:
			var col_i: int = f_i % grid_c
			var row_i: int = f_i / grid_c
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(col_i * fw, row_i * fh, fw, fh)
			var dur_sec: float = durations[f_i] if f_i < durations.size() else 0.05
			var rel_dur: float = clampf(dur_sec / 0.05, 0.2, 8.0)
			sf.add_frame(anim_name, at, rel_dur)

		anims_map[dir_key] = anim_name

	res["has_sheet"] = not anims_map.is_empty()
	res["anims"] = anims_map
	_loaded_poses[cache_key] = res
	return res


func _setup_sprite() -> void:
	_is_male_mc = (PlayerProgress.selected_mc == PlayerProgress.MC_MALE)
	var tex := _load_texture_safe(PlayerProgress.get_selected_mc_combat_sheet_path())
	if tex == null:
		tex = _load_texture_safe(PlayerProgress.get_selected_mc_sheet_path())
	if tex == null or sprite == null:
		return

	var cols: int = 8 if tex.get_width() >= 512 else 4
	var fw: int = maxi(1, tex.get_width() / cols)
	_is_4dir = tex.get_height() >= fw * 6
	_has_dedicated_left = tex.get_height() >= fw * 8
	var fh: int = fw if _is_4dir else maxi(1, tex.get_height() / 2)
	var idle_fps: float = 8.5 if cols >= 8 else 5.5
	var walk_fps: float = 13.5 if cols >= 8 else 9.0
	var walk_side_fps: float = 14.0 if cols >= 8 else 9.5

	var sf := SpriteFrames.new()
	if _is_4dir:
		var row_specs := [
			[&"idle_down", 0, idle_fps],
			[&"walk_down", 1, walk_fps],
			[&"idle_up", 2, idle_fps],
			[&"walk_up", 3, walk_fps],
			[&"idle_right", 4, idle_fps],
			[&"walk_right", 5, walk_side_fps],
		]
		if _has_dedicated_left:
			row_specs.append([&"idle_left", 6, idle_fps])
			row_specs.append([&"walk_left", 7, walk_side_fps])
		for spec in row_specs:
			var anim_name: StringName = spec[0]
			var row_idx: int = spec[1]
			var fps: float = spec[2]
			sf.add_animation(anim_name)
			sf.set_animation_speed(anim_name, fps)
			sf.set_animation_loop(anim_name, true)
			for col in cols:
				var at := AtlasTexture.new()
				at.atlas = tex
				at.region = Rect2(col * fw, row_idx * fh, fw, fh)
				sf.add_frame(anim_name, at)
	else:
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
	_apply_sprite_animation(false, 0.0, _stat_move_speed)


func initialize_weapons(projectile_parent: Node3D, starting_weapon: WeaponData) -> void:
	if basic_attack != null:
		basic_attack.call(&"setup", self, projectile_parent, starting_weapon)
	if skill_runner != null:
		skill_runner.call(&"setup", self, starting_weapon)
	if starting_weapon != null:
		_apply_gun_weapon_tint(starting_weapon.id)
	_emit_equipment_changed()


func _physics_process(delta: float) -> void:
	if health.is_dead:
		return

	if _invuln_timer > 0.0:
		_invuln_timer = maxf(0.0, _invuln_timer - delta)
	if _stun_timer > 0.0:
		_stun_timer = maxf(0.0, _stun_timer - delta)
		if _stun_ring != null:
			_stun_ring.visible = true
			_stun_ring.rotation.y += delta * 6.5
	elif _stun_ring != null:
		_stun_ring.visible = false
	if _hit_flash_timer > 0.0:
		_hit_flash_timer = maxf(0.0, _hit_flash_timer - delta)
		if sprite != null:
			var t: float = _hit_flash_timer / 0.16
			sprite.modulate = Color(1.0, 0.35 + 0.65 * (1.0 - t), 0.45 + 0.55 * (1.0 - t), 1.0)
	elif sprite != null and _stun_timer > 0.0:
		sprite.modulate = Color(0.86, 0.58, 1.0, 1.0)
	elif sprite != null and _ward_timer > 0.0:
		sprite.modulate = Color(0.65, 0.92, 1.0, 0.85)
	elif sprite != null:
		sprite.modulate = Color.WHITE

	_update_aim()
	_handle_potions(delta)
	_handle_dash(delta)
	_handle_movement(delta)
	_update_combat_visuals(delta)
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
	if _skill_override_active:
		if reticle != null:
			reticle.rotation.y = atan2(aim_direction.x, aim_direction.z)
		return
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
	_aim_yaw = atan2(aim_direction.x, aim_direction.z)
	_update_facing_from_aim()


func _build_weapon_frames_from_path(arm_path: String, weapon_id: StringName) -> Dictionary:
	var arm_tex := _load_texture_safe(arm_path)
	if arm_tex == null:
		return {}

	var w: int = arm_tex.get_width()
	var h: int = arm_tex.get_height()
	var grid_cols: int = 12
	var grid_rows: int = 1
	if h >= 120 and w >= 160 and (w % 4 == 0) and (h % 4 == 0):
		grid_cols = 4
		grid_rows = 4
	elif w >= 704 and h <= 64:
		grid_cols = 16
		grid_rows = 1
	elif w >= 528:
		grid_cols = 12
		grid_rows = 1
	else:
		grid_cols = 4
		grid_rows = 1

	var total_frames: int = grid_cols * grid_rows
	var fw: int = maxi(1, w / grid_cols)
	var fh: int = maxi(1, h / grid_rows)

	var cell_textures: Array[AtlasTexture] = []
	for idx in total_frames:
		var c_i: int = idx % grid_cols
		var r_i: int = idx / grid_cols
		var at := AtlasTexture.new()
		at.atlas = arm_tex
		at.region = Rect2(c_i * fw, r_i * fh, fw, fh)
		cell_textures.append(at)

	var sf := SpriteFrames.new()
	sf.add_animation(&"raw_frames")
	sf.set_animation_speed(&"raw_frames", 20.0)
	sf.set_animation_loop(&"raw_frames", false)
	for at in cell_textures:
		sf.add_frame(&"raw_frames", at)

	sf.add_animation(&"ready")
	sf.set_animation_speed(&"ready", 6.5 if total_frames >= 12 else 4.0)
	sf.set_animation_loop(&"ready", true)
	var ready_cnt: int = 4 if total_frames >= 12 else 1
	for r_i in ready_cnt:
		sf.add_frame(&"ready", cell_textures[r_i])

	sf.add_animation(&"shoot")
	var shoot_fps: float = 22.0 if ((weapon_id == &"royal_sword" or weapon_id == &"katana_iaido") and total_frames >= 12) else (20.0 if total_frames >= 12 else 11.5)
	sf.set_animation_speed(&"shoot", shoot_fps)
	sf.set_animation_loop(&"shoot", false)
	var shoot_seq: Array[int] = []
	if total_frames >= 16:
		shoot_seq = [4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15]
	elif total_frames >= 12:
		shoot_seq = [4, 5, 6, 7, 8, 9, 10, 11]
	else:
		shoot_seq = [1, 2, 3, 0]
	for frame_i in shoot_seq:
		sf.add_frame(&"shoot", cell_textures[clampi(frame_i, 0, total_frames - 1)])
	return {"sf": sf, "fw": float(fw), "fh": float(fh), "total": total_frames}


func _build_weapon_arm_frames(weapon_id: StringName) -> SpriteFrames:
	var arm_path: String = PlayerProgress.get_selected_mc_weapon_arm_path(weapon_id)
	var built: Dictionary = _build_weapon_frames_from_path(arm_path, weapon_id)
	if built.is_empty():
		built = _build_weapon_frames_from_path(PlayerProgress.get_selected_mc_weapon_arm_path(&"ofuda_barrage"), &"ofuda_barrage")
	if built.is_empty():
		return null
	_gun_arm_frame_w = float(built["fw"])
	_gun_arm_frame_h = float(built["fh"])
	_gun_arm_total_frames = int(built["total"])
	return built["sf"] as SpriteFrames


func _setup_combat_weapon_rig() -> void:
	_gun_arm_pivot = Node3D.new()
	_gun_arm_pivot.name = "GunArmPivot"
	_gun_arm_pivot.position = Vector3(-0.14, 0.80, 0.06)
	add_child(_gun_arm_pivot)

	_current_weapon_id = PlayerProgress.equipped_weapon_id
	var sf := _build_weapon_arm_frames(_current_weapon_id)
	if sf == null:
		return

	_gun_arm_sprite = AnimatedSprite3D.new()
	_gun_arm_sprite.name = "GunArmSprite"
	_gun_arm_sprite.sprite_frames = sf
	_gun_arm_sprite.pixel_size = (1.40 / 64.0) * 1.12
	_gun_arm_sprite.centered = true
	# Anchor shoulder pixel (7, 22) in 44x36 frame right onto pivot (0, 0)
	_gun_arm_sprite.offset = Vector2(_gun_arm_frame_w * 0.5 - GUN_SHOULDER_PX.x, GUN_SHOULDER_PX.y - _gun_arm_frame_h * 0.5)
	_gun_arm_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_gun_arm_sprite.shaded = true
	_gun_arm_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_gun_arm_sprite.double_sided = true
	_gun_arm_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_gun_arm_sprite.animation_finished.connect(_on_gun_arm_animation_finished)
	_gun_arm_sprite.play(&"ready")
	_gun_arm_pivot.add_child(_gun_arm_sprite)

	_muzzle_light = OmniLight3D.new()
	_muzzle_light.light_color = Color(0.45, 0.90, 1.0, 1.0)
	_muzzle_light.light_energy = 0.0
	_muzzle_light.omni_range = 3.2
	_muzzle_light.position = Vector3(GUN_MUZZLE_LEN, 0.04, 0.04)
	_gun_arm_pivot.add_child(_muzzle_light)

	_apply_gun_weapon_tint(_current_weapon_id)
	_update_gun_arm_transform(0.0)


func get_muzzle_world_position() -> Vector3:
	if _gun_arm_pivot != null:
		return _gun_arm_pivot.global_position + aim_direction * GUN_MUZZLE_LEN
	return global_position + Vector3(0.0, 0.80, 0.0) + aim_direction * GUN_MUZZLE_LEN


func _apply_gun_weapon_tint(weapon_id: StringName) -> void:
	var light_col := Color(0.45, 0.90, 1.0, 1.0)
	match weapon_id:
		&"katana_iaido":
			light_col = Color(0.84, 0.93, 1.0, 1.0)
		&"royal_sword":
			light_col = Color(1.0, 0.86, 0.42, 1.0)
		&"astral_grimoire":
			light_col = Color(0.76, 0.48, 1.0, 1.0)
		&"eclipse_slash":
			light_col = Color(1.0, 0.32, 0.56, 1.0)
		&"spirit_lanterns":
			light_col = Color(0.28, 0.88, 1.0, 1.0)

	if _muzzle_light != null:
		_muzzle_light.light_color = light_col
	if _gun_arm_sprite != null:
		if weapon_id != _current_weapon_id or _gun_arm_sprite.sprite_frames == null:
			_current_weapon_id = weapon_id
			var sf := _build_weapon_arm_frames(weapon_id)
			if sf != null:
				var was_anim: StringName = _gun_arm_sprite.animation
				var was_playing: bool = _gun_arm_sprite.is_playing()
				_gun_arm_sprite.sprite_frames = sf
				if was_playing:
					_gun_arm_sprite.play(was_anim if sf.has_animation(was_anim) else &"ready")
		_gun_arm_sprite.modulate = Color.WHITE


func _on_gun_arm_animation_finished() -> void:
	if _gun_arm_sprite != null and _gun_arm_sprite.animation == &"shoot":
		_gun_arm_sprite.play(&"ready")


func on_weapon_fired(fire_dir: Vector3, weapon_id: StringName = &"ofuda_barrage") -> void:
	_recoil_amount = 1.0
	_recoil_dir = Vector3(fire_dir.x, 0.0, fire_dir.z).normalized()
	if _recoil_dir.is_zero_approx():
		_recoil_dir = aim_direction
	_muzzle_flash_timer = 0.095
	_rest_blend = 0.0
	_combat_hold_timer = 0.52
	_apply_gun_weapon_tint(weapon_id)
	if _gun_arm_sprite != null:
		_gun_arm_sprite.stop()
		_gun_arm_sprite.play(&"shoot")


func _update_facing_from_aim() -> void:
	var ax := absf(aim_direction.x)
	var az := absf(aim_direction.z)
	var hys := 0.08
	if _facing == &"left" or _facing == &"right":
		if az > ax + hys:
			_facing = &"down" if aim_direction.z > 0.0 else &"up"
		else:
			_facing = &"right" if aim_direction.x >= 0.0 else &"left"
	else:
		if ax > az + hys:
			_facing = &"right" if aim_direction.x >= 0.0 else &"left"
		else:
			_facing = &"down" if aim_direction.z >= 0.0 else &"up"


func _resolve_anchor_key() -> StringName:
	var is_walking: bool = false
	if sprite != null:
		is_walking = String(sprite.animation).begins_with("walk")
	var prefix := "walk_" if is_walking else "idle_"
	match _facing:
		&"up":
			return StringName(prefix + "up")
		&"down":
			return StringName(prefix + "down")
		&"left":
			return StringName(prefix + "left")
		_:
			return StringName(prefix + "right")


func _get_right_shoulder_local_pos() -> Vector3:
	var px_anchor: Vector3
	if (_skill_override_active or _basic_body_override_active) and _skill_has_custom_anchor:
		px_anchor = _skill_custom_anchor
	else:
		var table: Dictionary = GUN_ANCHOR_PX_MALE if _is_male_mc else GUN_ANCHOR_PX_FEMALE
		var key: StringName = _resolve_anchor_key()
		var frames: Array = table.get(key, table[&"idle_down"]) as Array
		var f_idx: int = clampi(sprite.frame if sprite != null else 0, 0, frames.size() - 1)
		px_anchor = frames[f_idx] as Vector3

	var px_size: float = sprite.pixel_size if sprite != null else (1.40 / 64.0)
	var sx: float = sprite.scale.x if sprite != null else 1.0
	var sy: float = sprite.scale.y if sprite != null else 1.0
	var base_pos: Vector3 = sprite.position if sprite != null else Vector3(0.0, 0.68, 0.0)
	var yaw_rad: float = sprite.rotation.y if sprite != null else 0.0

	var local_on_sprite := Vector3(
		(px_anchor.x - 32.0) * px_size * sx,
		(32.0 - px_anchor.y) * px_size * sy,
		px_anchor.z
	)
	return base_pos + local_on_sprite.rotated(Vector3.UP, yaw_rad)


func _update_gun_arm_transform(recoil_kick: float) -> void:
	if _gun_arm_pivot == null:
		return

	var shoulder_pos: Vector3 = _get_right_shoulder_local_pos()

	var aim_sx: float = aim_direction.x
	var aim_sy: float = -aim_direction.z * 0.48
	var aim_ang: float = atan2(aim_sy, aim_sx)

	# Hysteresis on left/right flip prevents jitter when aiming nearly straight up/down.
	# During active skill or body-animated basic attack, preserve per-frame facing.
	var body_pose_locked: bool = _skill_override_active or _basic_body_override_active
	if not body_pose_locked:
		if _aiming_left:
			if aim_sx > 0.08:
				_aiming_left = false
		else:
			if aim_sx < -0.08:
				_aiming_left = true

	var is_walking: bool = sprite != null and String(sprite.animation).begins_with("walk")
	var f_idx: int = clampi(sprite.frame if sprite != null else 0, 0, WALK_FRAME_PITCH_RAD.size() - 1)
	var stride_pitch: float = (WALK_FRAME_PITCH_RAD[f_idx] if is_walking else sin(_light_time * 3.8) * 0.018) * (-1.0 if _aiming_left else 1.0)

	# Pivot stays locked to the character's right shoulder pixel (no uncoupled vertical float)
	var recoil_push: Vector3 = -_recoil_dir * (recoil_kick * 0.025)
	_gun_arm_pivot.position = shoulder_pos + Vector3(recoil_push.x, 0.0, 0.0)
	_gun_arm_pivot.scale = Vector3.ONE

	if _gun_arm_sprite != null:
		var piv: Vector2 = _active_weapon_pivot_px
		var off_x: float = _gun_arm_frame_w * 0.5 - piv.x
		var off_y: float = piv.y - _gun_arm_frame_h * 0.5
		_gun_arm_sprite.flip_v = _aiming_left
		_gun_arm_sprite.offset = Vector2(off_x, -off_y if _aiming_left else off_y)

	var recoil_ang: float = recoil_kick * (0.06 if (_current_weapon_id == &"royal_sword" or _current_weapon_id == &"katana_iaido") else 0.16) * (-1.0 if _aiming_left else 1.0)

	# When standing idle (not moving & not attacking), lower weapon naturally downward!
	var drop_deg: float = 36.0 if _current_weapon_id == &"astral_grimoire" else 54.0
	if _facing == &"down":
		drop_deg = 48.0 if _current_weapon_id == &"astral_grimoire" else 74.0
	elif _facing == &"up":
		drop_deg = 40.0 if _current_weapon_id == &"astral_grimoire" else 58.0
	var drop_rad: float = deg_to_rad(drop_deg)
	var rest_ang: float = (PI + drop_rad) if _aiming_left else -drop_rad
	var base_ang: float
	if body_pose_locked and _skill_using_dedicated_wpn:
		base_ang = PI if _aiming_left else 0.0
	else:
		base_ang = lerp_angle(aim_ang, rest_ang, _rest_blend)
	var skill_rot: float = (_skill_wpn_rot_rad * (-1.0 if _aiming_left else 1.0)) if body_pose_locked else 0.0
	var pitch_term: float = 0.0 if (body_pose_locked and _skill_using_dedicated_wpn) else stride_pitch
	_gun_arm_pivot.rotation = Vector3(0.0, 0.0, base_ang + pitch_term + recoil_ang + skill_rot)


func is_skill_active() -> bool:
	return _skill_override_active


func is_male_mc() -> bool:
	return _is_male_mc


func get_weapon_frame_count() -> int:
	return _gun_arm_total_frames


func grant_invulnerability(sec: float) -> void:
	_invuln_timer = maxf(_invuln_timer, sec)


func pulse_skill_muzzle_flash(dur: float = 0.11) -> void:
	_muzzle_flash_timer = maxf(_muzzle_flash_timer, dur)


func begin_skill_override(lock_aim_dir: Vector3, skill_wpn_path: String = "", grip_px: Vector2 = GUN_SHOULDER_PX) -> void:
	_skill_override_active = true
	_skill_lunge_vel = Vector3.ZERO
	_skill_wpn_rot_rad = 0.0
	_skill_has_custom_anchor = false
	_skill_using_dedicated_wpn = false
	_active_weapon_pivot_px = GUN_SHOULDER_PX
	_rest_blend = 0.0
	_combat_hold_timer = 0.65
	if lock_aim_dir.length_squared() > 0.001:
		aim_direction = Vector3(lock_aim_dir.x, 0.0, lock_aim_dir.z).normalized()
		_aim_yaw = atan2(aim_direction.x, aim_direction.z)
		_aiming_left = aim_direction.x < -0.05
		_update_facing_from_aim()

	if skill_wpn_path != "" and _gun_arm_sprite != null:
		var built: Dictionary
		if _skill_wpn_frames_cache.has(skill_wpn_path):
			built = _skill_wpn_frames_cache[skill_wpn_path] as Dictionary
		else:
			built = _build_weapon_frames_from_path(skill_wpn_path, _current_weapon_id)
			if not built.is_empty():
				_skill_wpn_frames_cache[skill_wpn_path] = built
		if not built.is_empty():
			_saved_normal_wpn_frames = _gun_arm_sprite.sprite_frames
			_saved_normal_wpn_w = _gun_arm_frame_w
			_saved_normal_wpn_h = _gun_arm_frame_h
			_saved_normal_wpn_total = _gun_arm_total_frames
			_gun_arm_sprite.sprite_frames = built["sf"] as SpriteFrames
			_gun_arm_frame_w = float(built["fw"])
			_gun_arm_frame_h = float(built["fh"])
			_gun_arm_total_frames = int(built["total"])
			_active_weapon_pivot_px = grip_px
			_skill_using_dedicated_wpn = true


func apply_skill_frame(body_anim: StringName, body_frame: int, flip_body_h: bool, wpn_raw_frame: int, custom_anchor: Vector3, has_anchor: bool, wpn_rot_deg: float, facing_override: StringName) -> void:
	if facing_override != &"":
		_facing = facing_override
		if facing_override == &"left":
			_aiming_left = true
		elif facing_override == &"right" or facing_override == &"up" or facing_override == &"down":
			_aiming_left = false
	_skill_has_custom_anchor = has_anchor
	_skill_custom_anchor = custom_anchor
	_skill_wpn_rot_rad = deg_to_rad(wpn_rot_deg)

	if sprite != null and sprite.sprite_frames != null:
		if sprite.sprite_frames.has_animation(body_anim):
			sprite.animation = body_anim
			sprite.pause()
			var max_f: int = maxi(0, sprite.sprite_frames.get_frame_count(body_anim) - 1)
			sprite.frame = clampi(body_frame, 0, max_f)
		sprite.flip_h = flip_body_h

	if _gun_arm_sprite != null and _gun_arm_sprite.sprite_frames != null and _gun_arm_sprite.sprite_frames.has_animation(&"raw_frames"):
		_gun_arm_sprite.animation = &"raw_frames"
		_gun_arm_sprite.pause()
		var max_wf: int = maxi(0, _gun_arm_sprite.sprite_frames.get_frame_count(&"raw_frames") - 1)
		_gun_arm_sprite.frame = clampi(wpn_raw_frame, 0, max_wf)

	_update_gun_arm_transform(_recoil_amount)


func set_skill_lunge_velocity(vel: Vector3) -> void:
	_skill_lunge_vel = Vector3(vel.x, 0.0, vel.z)


func end_skill_override() -> void:
	_skill_override_active = false
	_skill_lunge_vel = Vector3.ZERO
	_skill_wpn_rot_rad = 0.0
	_skill_has_custom_anchor = false
	_active_weapon_pivot_px = GUN_SHOULDER_PX
	if _skill_using_dedicated_wpn and _gun_arm_sprite != null and _saved_normal_wpn_frames != null:
		_gun_arm_sprite.sprite_frames = _saved_normal_wpn_frames
		_gun_arm_frame_w = _saved_normal_wpn_w
		_gun_arm_frame_h = _saved_normal_wpn_h
		_gun_arm_total_frames = _saved_normal_wpn_total
	_skill_using_dedicated_wpn = false
	_saved_normal_wpn_frames = null
	_combat_hold_timer = 0.45
	if sprite != null:
		sprite.flip_h = false
		_apply_sprite_animation(false, 0.0, _stat_move_speed)
	if _gun_arm_sprite != null and _gun_arm_sprite.sprite_frames != null and _gun_arm_sprite.sprite_frames.has_animation(&"ready"):
		_gun_arm_sprite.play(&"ready")


func begin_basic_attack_override(lock_aim_dir: Vector3, wpn_path: String = "", grip_px: Vector2 = GUN_SHOULDER_PX, move_mult: float = 0.55) -> void:
	if _skill_override_active:
		return
	_basic_body_override_active = true
	_basic_move_speed_mult = clampf(move_mult, 0.0, 1.0)
	_basic_step_vel = Vector3.ZERO
	_skill_wpn_rot_rad = 0.0
	_skill_has_custom_anchor = false
	_active_weapon_pivot_px = GUN_SHOULDER_PX
	_rest_blend = 0.0
	_combat_hold_timer = 0.65
	if lock_aim_dir.length_squared() > 0.001:
		aim_direction = Vector3(lock_aim_dir.x, 0.0, lock_aim_dir.z).normalized()
		_aim_yaw = atan2(aim_direction.x, aim_direction.z)
		_aiming_left = aim_direction.x < -0.05
		_facing = &"left" if _aiming_left else &"right"

	if wpn_path != "" and _gun_arm_sprite != null:
		var built: Dictionary
		if _skill_wpn_frames_cache.has(wpn_path):
			built = _skill_wpn_frames_cache[wpn_path] as Dictionary
		else:
			built = _build_weapon_frames_from_path(wpn_path, _current_weapon_id)
			if not built.is_empty():
				_skill_wpn_frames_cache[wpn_path] = built
		if not built.is_empty():
			if not _skill_using_dedicated_wpn:
				_saved_normal_wpn_frames = _gun_arm_sprite.sprite_frames
				_saved_normal_wpn_w = _gun_arm_frame_w
				_saved_normal_wpn_h = _gun_arm_frame_h
				_saved_normal_wpn_total = _gun_arm_total_frames
			_gun_arm_sprite.sprite_frames = built["sf"] as SpriteFrames
			_gun_arm_frame_w = float(built["fw"])
			_gun_arm_frame_h = float(built["fh"])
			_gun_arm_total_frames = int(built["total"])
			_active_weapon_pivot_px = grip_px
			_skill_using_dedicated_wpn = true


func apply_basic_attack_frame(body_anim: StringName, body_frame: int, flip_body_h: bool, wpn_raw_frame: int, custom_anchor: Vector3, has_anchor: bool, wpn_rot_deg: float, facing_override: StringName) -> void:
	if _skill_override_active:
		return
	apply_skill_frame(body_anim, body_frame, flip_body_h, wpn_raw_frame, custom_anchor, has_anchor, wpn_rot_deg, facing_override)


func set_basic_attack_motion(move_mult: float, step_vel: Vector3) -> void:
	_basic_move_speed_mult = clampf(move_mult, 0.0, 1.0)
	_basic_step_vel = Vector3(step_vel.x, 0.0, step_vel.z)


func end_basic_attack_override() -> void:
	_basic_body_override_active = false
	_basic_move_speed_mult = 1.0
	_basic_step_vel = Vector3.ZERO
	if _skill_override_active:
		return
	_skill_wpn_rot_rad = 0.0
	_skill_has_custom_anchor = false
	_active_weapon_pivot_px = GUN_SHOULDER_PX
	if _skill_using_dedicated_wpn and _gun_arm_sprite != null and _saved_normal_wpn_frames != null:
		_gun_arm_sprite.sprite_frames = _saved_normal_wpn_frames
		_gun_arm_frame_w = _saved_normal_wpn_w
		_gun_arm_frame_h = _saved_normal_wpn_h
		_gun_arm_total_frames = _saved_normal_wpn_total
	_skill_using_dedicated_wpn = false
	_saved_normal_wpn_frames = null
	_combat_hold_timer = 0.45
	if sprite != null:
		sprite.flip_h = false
		_apply_sprite_animation(false, 0.0, _stat_move_speed)
	if _gun_arm_sprite != null and _gun_arm_sprite.sprite_frames != null and _gun_arm_sprite.sprite_frames.has_animation(&"ready"):
		_gun_arm_sprite.play(&"ready")


func _update_combat_visuals(delta: float) -> void:
	if _recoil_amount > 0.0:
		_recoil_amount = maxf(0.0, _recoil_amount - delta * 6.5)
	if _muzzle_flash_timer > 0.0:
		_muzzle_flash_timer = maxf(0.0, _muzzle_flash_timer - delta)
	if _combat_hold_timer > 0.0:
		_combat_hold_timer = maxf(0.0, _combat_hold_timer - delta)

	var is_walking_anim: bool = sprite != null and String(sprite.animation).begins_with("walk")
	var is_shooting_anim: bool = _gun_arm_sprite != null and _gun_arm_sprite.animation == &"shoot"
	var want_rest: bool = (not _skill_override_active) and (not _basic_body_override_active) and (not is_walking_anim) and _dash_timer <= 0.0 and _combat_hold_timer <= 0.0 and _recoil_amount <= 0.02 and (not is_shooting_anim)
	var rest_target: float = 1.0 if want_rest else 0.0
	if delta <= 0.0:
		_rest_blend = rest_target
	else:
		var blend_spd: float = 6.5 if want_rest else 18.0
		_rest_blend = move_toward(_rest_blend, rest_target, blend_spd * delta)

	if sprite != null:
		var recoil_offset := -_recoil_dir * (_recoil_amount * 0.055)
		var ready_stance_y := 0.68 - _recoil_amount * 0.02
		sprite.position = Vector3(recoil_offset.x, ready_stance_y, recoil_offset.z)
		sprite.scale = Vector3(1.0 + _recoil_amount * 0.05, 1.0 - _recoil_amount * 0.04, 1.0)
		sprite.rotation_degrees.y = clampf(aim_direction.x * 10.0, -10.0, 10.0)

	# Update gun arm AFTER body sprite transform so shoulder anchor tracks recoil, scale & Y-turn identically
	_update_gun_arm_transform(_recoil_amount)

	if _muzzle_light != null:
		var flash_ratio := clampf(_muzzle_flash_timer / 0.095, 0.0, 1.0)
		_muzzle_light.light_energy = flash_ratio * 2.1


func _handle_dash(delta: float) -> void:
	if _dash_cooldown_timer > 0.0:
		_dash_cooldown_timer = maxf(0.0, _dash_cooldown_timer - delta)
		var ratio: float = 1.0 - (_dash_cooldown_timer / maxf(0.1, _stat_dash_cooldown))
		EventBus.player_dash_changed.emit(clampf(ratio, 0.0, 1.0))

	if _dash_timer > 0.0:
		_dash_timer -= delta
		return

	if Input.is_action_just_pressed(&"dash") and _dash_cooldown_timer <= 0.0 and _stun_timer <= 0.0:
		if basic_attack != null and basic_attack.has_method(&"cancel_active_attack"):
			basic_attack.call(&"cancel_active_attack")
		var input_dir := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
		_dash_dir = Vector3(input_dir.x, 0.0, input_dir.y).normalized() if not input_dir.is_zero_approx() else aim_direction
		_dash_timer = 0.20
		_dash_cooldown_timer = _stat_dash_cooldown
		_invuln_timer = maxf(_invuln_timer, 0.30)
		AudioManager.play_sfx(&"dash", 0.06)
		EventBus.player_dash_changed.emit(0.0)


func _handle_movement(delta: float) -> void:
	if _skill_override_active:
		velocity.x = _skill_lunge_vel.x
		velocity.z = _skill_lunge_vel.z
		velocity.y = 0.0
		move_and_slide()
		global_position.y = 0.0
		if global_position.z < north_wall_limit:
			global_position.z = north_wall_limit
		return

	var base_spd: float = _stat_move_speed * (1.35 if _ward_timer > 0.0 else 1.0)
	var spd: float = base_spd * (_basic_move_speed_mult if _dash_timer <= 0.0 else 1.0)
	var input_dir := Vector2.ZERO if _stun_timer > 0.0 else Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if _dash_timer > 0.0 and _stun_timer <= 0.0:
		velocity.x = _dash_dir.x * (base_spd * 2.85)
		velocity.z = _dash_dir.z * (base_spd * 2.85)
	elif _basic_step_vel.length_squared() > 0.01 and _stun_timer <= 0.0:
		var step_v: Vector3 = _basic_step_vel
		# Prevent forward attack lunge from tunneling into or through enemies
		var step_dir := Vector2(step_v.x, step_v.z)
		if step_dir.length_squared() > 0.01:
			var sn := step_dir.normalized()
			var enemies := get_tree().get_nodes_in_group(&"enemies_3d")
			for node in enemies:
				if not is_instance_valid(node) or not (node is Node3D):
					continue
				var e := node as Node3D
				if not e.visible:
					continue
				var rel := Vector2(e.global_position.x - global_position.x, e.global_position.z - global_position.z)
				var e_rad: float = float(e.get(&"hit_radius")) if e.get(&"hit_radius") != null else 0.50
				var min_sep: float = e_rad + 0.42
				if rel.dot(sn) > 0.0 and rel.length() <= min_sep:
					step_v = Vector3.ZERO
					break
		velocity.x = input_dir.x * spd + step_v.x
		velocity.z = input_dir.y * spd + step_v.z
	else:
		var accel: float = maxf(spd, 1.5) * 11.0
		var friction: float = maxf(base_spd, 1.5) * 13.0
		var rate: float = accel if not input_dir.is_zero_approx() else friction
		velocity.x = move_toward(velocity.x, input_dir.x * spd, rate * delta)
		velocity.z = move_toward(velocity.z, input_dir.y * spd, rate * delta)
	velocity.y = 0.0
	move_and_slide()
	global_position.x = clampf(global_position.x, -19.2, 19.2)
	global_position.z = clampf(global_position.z, -19.2, 19.2)
	global_position.y = 0.0
	if global_position.z < north_wall_limit:
		global_position.z = north_wall_limit

	if not _basic_body_override_active:
		var planar_vel := Vector2(velocity.x, velocity.z)
		var planar_speed := planar_vel.length()
		var is_moving := not input_dir.is_zero_approx() or _dash_timer > 0.0 or planar_speed > 0.35
		_apply_sprite_animation(is_moving, planar_speed, base_spd, planar_vel)


func _apply_sprite_animation(is_moving: bool, planar_speed: float, max_spd: float, planar_vel: Vector2 = Vector2.ZERO) -> void:
	if sprite == null or sprite.sprite_frames == null:
		return
	var anim: StringName
	if _is_4dir:
		var prefix := "walk_" if is_moving else "idle_"
		match _facing:
			&"up":
				anim = StringName(prefix + "up")
				sprite.flip_h = false
			&"down":
				anim = StringName(prefix + "down")
				sprite.flip_h = false
			&"left":
				if _has_dedicated_left:
					anim = StringName(prefix + "left")
					sprite.flip_h = false
				else:
					anim = StringName(prefix + "right")
					sprite.flip_h = true
			_:
				anim = StringName(prefix + "right")
				sprite.flip_h = false
	else:
		anim = &"walk" if is_moving else &"idle"
		if _facing == &"left":
			sprite.flip_h = true
		elif _facing == &"right":
			sprite.flip_h = false

	if sprite.animation != anim:
		sprite.play(anim)
	if is_moving:
		var rate := clampf(planar_speed / maxf(0.1, max_spd), 0.65, 1.25)
		var move_dot := planar_vel.normalized().dot(Vector2(aim_direction.x, aim_direction.z).normalized()) if planar_speed > 0.2 else 1.0
		sprite.speed_scale = -rate if move_dot < -0.35 else rate
	else:
		sprite.speed_scale = 1.0


func _handle_regen(delta: float) -> void:
	if _stat_hp_regen <= 0.0:
		return
	_regen_accum += delta * _stat_hp_regen
	if _regen_accum >= 1.0:
		var whole: float = floorf(_regen_accum)
		_regen_accum -= whole
		health.heal(whole)


func take_contact_damage(amount: float, push_dir: Vector3) -> void:
	if not health.is_dead and amount > 0.0 and skill_runner != null and skill_runner.has_method(&"try_absorb_parry_hit"):
		if bool(skill_runner.call(&"try_absorb_parry_hit", amount, push_dir)):
			return
	if health.is_dead or _invuln_timer > 0.0 or amount <= 0.0:
		return
	_invuln_timer = 0.45
	_hit_flash_timer = 0.16
	health.take_damage(amount)
	EventBus.camera_shake_requested.emit(0.32)
	EventBus.damage_dealt.emit(Vector2(global_position.x, global_position.z), amount, false, true)
	if not push_dir.is_zero_approx():
		global_position += Vector3(push_dir.x, 0.0, push_dir.z).normalized() * 0.35


func is_invulnerable() -> bool:
	return _invuln_timer > 0.0 or _dash_timer > 0.0


func apply_stun(duration: float) -> void:
	if health.is_dead or is_invulnerable() or duration <= 0.0:
		return
	_stun_timer = maxf(_stun_timer, duration)
	_dash_timer = 0.0
	velocity = Vector3.ZERO
	if _stun_ring == null:
		_stun_ring = MeshInstance3D.new()
		var tmesh := TorusMesh.new()
		tmesh.inner_radius = 0.28
		tmesh.outer_radius = 0.36
		tmesh.rings = 18
		tmesh.ring_segments = 8
		_stun_ring.mesh = tmesh
		var smat := StandardMaterial3D.new()
		smat.albedo_color = Color(0.92, 0.42, 1.0, 0.95)
		smat.emission_enabled = true
		smat.emission = Color(0.95, 0.55, 1.0, 1.0)
		smat.emission_energy_multiplier = 2.4
		_stun_ring.material_override = smat
		_stun_ring.position = Vector3(0.0, 1.52, 0.0)
		_stun_ring.scale = Vector3(1.0, 0.25, 1.0)
		_stun_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_stun_ring)
	_stun_ring.visible = true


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
	var prev_id: StringName = _current_weapon_id
	if basic_attack != null:
		basic_attack.call(&"equip_or_upgrade", data)
	if data != null:
		_apply_gun_weapon_tint(data.id)
		if skill_runner != null and data.id != prev_id:
			skill_runner.call(&"setup", self, data)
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
