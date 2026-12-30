class_name SkillRunner3D
extends Node

const MAX_SLOTS := 3
const WEAPON_SKILLS := {
	&"katana_iaido": [
		"res://data/skills/iai_flash_draw.tres",
		"res://data/skills/crescent_parry.tres",
		"res://data/skills/tempest_blossom.tres",
	],
}
const AFTERIMAGE_SHADER_PATH := "res://assets/shaders/skill_afterimage_mm.gdshader"
const MAX_AFTERIMAGES := 4

var player: Node3D
var weapon_data: WeaponData

var _slots: Array[SkillData] = [null, null, null]
var _cooldowns: Array[float] = [0.0, 0.0, 0.0]

var _active_skill: SkillData = null
var _active_slot: int = -1
var _current_frame: int = 0
var _frame_timer: float = 0.0
var _hit_stop_timer: float = 0.0
var _cast_dir: Vector3 = Vector3.RIGHT
var _cast_facing: StringName = &"right"
var _using_custom_pose: bool = false
var _active_pose_anim: StringName = &""
var _active_pose_flip_h: bool = false

var _lunge_timer: float = 0.0
var _lunge_velocity: Vector3 = Vector3.ZERO
var _afterimage_spawn_left: int = 0
var _afterimage_spawn_timer: float = 0.0
var _afterimage_spawn_interval: float = 0.045

var _afterimage_mm: MultiMeshInstance3D
var _afterimage_mat: ShaderMaterial
var _ghost_entries: Array[Dictionary] = []

var _slash_vfx: MeshInstance3D
var _slash_mat: StandardMaterial3D
var _mesh_slash_arc: ArrayMesh
var _mesh_whirl_ring: ArrayMesh
var _mesh_parry_flash: ArrayMesh
var _mesh_ground_fissure: ArrayMesh
var _mesh_eclipse_arc: ArrayMesh
var _mesh_lantern_glow: ArrayMesh
var _slash_timer: float = 0.0
var _slash_duration: float = 0.22
var _slash_style: String = "slash_arc"
var _slash_base_scale: float = 1.0

var _parry_guard_timer: float = 0.0
var _parry_triggered: bool = false


func setup(owner_player: Node3D, starting_weapon: WeaponData) -> void:
	player = owner_player
	weapon_data = starting_weapon
	_setup_vfx_pools()
	_load_default_slots_for_weapon(starting_weapon)


func _exit_tree() -> void:
	if _afterimage_mm != null and is_instance_valid(_afterimage_mm):
		_afterimage_mm.queue_free()
	if _slash_vfx != null and is_instance_valid(_slash_vfx):
		_slash_vfx.queue_free()


func _load_default_slots_for_weapon(wpn: WeaponData) -> void:
	weapon_data = wpn
	_slots = [null, null, null]
	_cooldowns = [0.0, 0.0, 0.0]

	# Load weapon-specific real skills ONLY when that weapon is equipped (no TEMP skill in live game)
	if wpn != null and WEAPON_SKILLS.has(wpn.id):
		var paths: Array = WEAPON_SKILLS[wpn.id] as Array
		for p_v in paths:
			var p_str: String = str(p_v)
			if ResourceLoader.exists(p_str):
				var sk := load(p_str) as SkillData
				if sk != null and sk.slot_index >= 0 and sk.slot_index < MAX_SLOTS:
					_slots[sk.slot_index] = sk
					_preload_skill_pose(sk)

	_emit_skill_bar_state()


func equip_skill_in_slot(slot_idx: int, skill: SkillData) -> void:
	if slot_idx < 0 or slot_idx >= MAX_SLOTS:
		return
	_slots[slot_idx] = skill
	_cooldowns[slot_idx] = 0.0
	if skill != null:
		_preload_skill_pose(skill)
	_emit_skill_bar_state()


func _preload_skill_pose(skill: SkillData) -> void:
	if player == null or skill == null or skill.pose_id == &"":
		return
	var is_male: bool = bool(player.call(&"is_male_mc")) if player.has_method(&"is_male_mc") else true
	if not skill.is_available_for_mc(is_male):
		return
	if player.has_method(&"ensure_pose_loaded"):
		player.call(
			&"ensure_pose_loaded",
			skill.pose_id,
			skill.grid_cols,
			skill.grid_rows,
			skill.frame_count,
			skill.frame_durations,
			skill.omni_directional_sheet
		)


func get_slot_skill(slot_idx: int) -> SkillData:
	if slot_idx < 0 or slot_idx >= MAX_SLOTS:
		return null
	return _slots[slot_idx]


func get_slot_cooldown(slot_idx: int) -> float:
	if slot_idx < 0 or slot_idx >= MAX_SLOTS:
		return 0.0
	return _cooldowns[slot_idx]


func is_skill_active() -> bool:
	return _active_skill != null


func get_active_frame() -> int:
	return _current_frame if _active_skill != null else -1


func get_active_vfx_counts() -> Dictionary:
	return {
		"afterimages": _ghost_entries.size(),
		"slash_visible": _slash_vfx != null and _slash_vfx.visible,
		"hit_stop_active": _hit_stop_timer > 0.0,
		"parry_guard_active": _parry_guard_timer > 0.0,
		"parry_triggered": _parry_triggered,
	}


func try_absorb_parry_hit(_amount: float, _push_dir: Vector3) -> bool:
	if _parry_guard_timer <= 0.0 or _active_skill == null or player == null:
		return false
	_parry_triggered = true
	_parry_guard_timer = 0.0
	_hit_stop_timer = maxf(_hit_stop_timer, 0.045)
	_trigger_slash_vfx("parry_flash", 1.15, Color(0.95, 0.98, 1.0, 0.98))
	if player.has_method(&"pulse_skill_muzzle_flash"):
		player.call(&"pulse_skill_muzzle_flash", 0.16)
	EventBus.camera_shake_requested.emit(0.22)
	AudioManager.play_sfx(&"crit", 0.04)
	return true


func trigger_skill(slot_idx: int) -> bool:
	if player == null or _active_skill != null:
		return false
	if slot_idx < 0 or slot_idx >= MAX_SLOTS:
		return false
	var skill: SkillData = _slots[slot_idx]
	if skill == null:
		return false
	var is_male_check: bool = bool(player.call(&"is_male_mc")) if player.has_method(&"is_male_mc") else true
	if not skill.is_available_for_mc(is_male_check):
		return false
	if _cooldowns[slot_idx] > 0.0:
		return false

	# Skills ALWAYS have immediate cancel priority over any active basic attack
	var ba_node: Node = player.get(&"basic_attack") as Node
	if ba_node != null and ba_node.has_method(&"cancel_active_attack"):
		ba_node.call(&"cancel_active_attack")

	var aim_dir: Vector3 = Vector3.RIGHT
	if player.has_method(&"get_aim_direction_3d"):
		aim_dir = player.call(&"get_aim_direction_3d")
	var flat_aim := Vector3(aim_dir.x, 0.0, aim_dir.z)
	_cast_dir = flat_aim.normalized() if flat_aim.length_squared() > 0.001 else Vector3.RIGHT
	_cast_facing = _dir_to_facing(_cast_dir)

	_active_skill = skill
	_active_slot = slot_idx
	_cooldowns[slot_idx] = maxf(0.25, skill.cooldown)
	_current_frame = 0
	_hit_stop_timer = 0.0
	_parry_guard_timer = 0.0
	_parry_triggered = false
	_lunge_timer = 0.0
	_lunge_velocity = Vector3.ZERO
	_afterimage_spawn_left = 0

	# Resolve custom battle_v2 pose sheet vs automatic fallback to existing MC sheet
	_using_custom_pose = false
	_active_pose_anim = &""
	_active_pose_flip_h = false
	if skill.pose_id != &"" and player.has_method(&"ensure_pose_loaded"):
		var load_res: Dictionary = player.call(
			&"ensure_pose_loaded",
			skill.pose_id,
			skill.grid_cols,
			skill.grid_rows,
			skill.frame_count,
			skill.frame_durations,
			skill.omni_directional_sheet
		) as Dictionary
		if bool(load_res.get("has_sheet", false)):
			var avail: Dictionary = load_res.get("anims", {}) as Dictionary
			var prefer_left: bool = (_cast_facing == &"left") or (_cast_dir.x < -0.05)
			if skill.omni_directional_sheet and avail.has(&"omni"):
				_using_custom_pose = true
				_active_pose_anim = StringName(avail[&"omni"])
				_active_pose_flip_h = false
			elif prefer_left and avail.has(&"left"):
				_using_custom_pose = true
				_active_pose_anim = StringName(avail[&"left"])
				_active_pose_flip_h = false
				_cast_facing = &"left"
			elif (not prefer_left) and avail.has(&"right"):
				_using_custom_pose = true
				_active_pose_anim = StringName(avail[&"right"])
				_active_pose_flip_h = false
				_cast_facing = &"right"
			elif avail.has(_cast_facing):
				_using_custom_pose = true
				_active_pose_anim = StringName(avail[_cast_facing])
				_active_pose_flip_h = false
			elif avail.has(&"right"):
				_using_custom_pose = true
				_active_pose_anim = StringName(avail[&"right"])
				_active_pose_flip_h = prefer_left

	var is_male_cast: bool = bool(player.call(&"is_male_mc")) if player.has_method(&"is_male_mc") else true
	var wpn_sheet_path: String = skill.get_skill_weapon_sheet_path(is_male_cast)
	if player.has_method(&"begin_skill_override"):
		player.call(&"begin_skill_override", _cast_dir, wpn_sheet_path, skill.skill_weapon_grip_px)

	EventBus.player_skill_cooldown_changed.emit(slot_idx, _cooldowns[slot_idx], skill.cooldown, true)
	_enter_frame(0)
	return true


func _physics_process(delta: float) -> void:
	_update_vfx(delta)

	for i in MAX_SLOTS:
		if _cooldowns[i] > 0.0:
			var prev_cd: float = _cooldowns[i]
			_cooldowns[i] = maxf(0.0, prev_cd - delta)
			var sk: SkillData = _slots[i]
			var total_cd: float = sk.cooldown if sk != null else 1.0
			var is_act: bool = (_active_slot == i and _active_skill != null)
			EventBus.player_skill_cooldown_changed.emit(i, _cooldowns[i], total_cd, is_act)

	if player == null or GameManager.state != GameManager.GameState.PLAYING:
		return

	if _active_skill == null:
		if Input.is_action_just_pressed(&"skill_1"):
			trigger_skill(0)
		elif Input.is_action_just_pressed(&"skill_2"):
			trigger_skill(1)
		elif Input.is_action_just_pressed(&"skill_3"):
			trigger_skill(2)
		return

	# Active skill execution
	if _parry_guard_timer > 0.0:
		_parry_guard_timer = maxf(0.0, _parry_guard_timer - delta)

	if _hit_stop_timer > 0.0:
		_hit_stop_timer = maxf(0.0, _hit_stop_timer - delta)
		if player.has_method(&"set_skill_lunge_velocity"):
			player.call(&"set_skill_lunge_velocity", Vector3.ZERO)
		return

	if _lunge_timer > 0.0:
		_lunge_timer = maxf(0.0, _lunge_timer - delta)
		if player.has_method(&"set_skill_lunge_velocity"):
			player.call(&"set_skill_lunge_velocity", _lunge_velocity if _lunge_timer > 0.0 else Vector3.ZERO)
		if _afterimage_spawn_left > 0:
			_afterimage_spawn_timer -= delta
			if _afterimage_spawn_timer <= 0.0:
				_spawn_afterimage()
				_afterimage_spawn_left -= 1
				_afterimage_spawn_timer = _afterimage_spawn_interval
	elif player.has_method(&"set_skill_lunge_velocity"):
		player.call(&"set_skill_lunge_velocity", Vector3.ZERO)

	_frame_timer -= delta
	var safety_steps: int = 0
	while _active_skill != null and _frame_timer <= 0.0 and safety_steps < 4:
		safety_steps += 1
		var next_f: int = _current_frame + 1
		if next_f >= maxi(1, _active_skill.frame_count):
			_finish_active_skill()
			return
		var carry: float = _frame_timer
		_current_frame = next_f
		_enter_frame(next_f)
		if _hit_stop_timer > 0.0:
			break
		_frame_timer += carry


func _enter_frame(frame_idx: int) -> void:
	if _active_skill == null or player == null:
		return
	_frame_timer = _active_skill.get_frame_duration(frame_idx)

	# Process facing_dir events first so body animation reflects updated direction immediately
	for ev_v in _active_skill.timeline_events:
		if not (ev_v is Dictionary):
			continue
		var ev: Dictionary = ev_v as Dictionary
		if int(ev.get("frame", -1)) != frame_idx:
			continue
		if str(ev.get("type", "")) == "facing_dir":
			_cast_facing = StringName(str(ev.get("dir", "down")))

	# Resolve body animation + frame index
	var body_anim: StringName
	var body_frame: int = frame_idx
	var flip_h: bool = false
	if _using_custom_pose:
		body_anim = _active_pose_anim
		body_frame = frame_idx
		flip_h = _active_pose_flip_h
	else:
		var prefix_str: String = String(_active_skill.fallback_anim_prefix)
		if prefix_str == "":
			prefix_str = "walk_"
		body_anim = StringName(prefix_str + String(_cast_facing))
		if _active_skill.fallback_frame_indices.size() > 0:
			var idx_clamped: int = clampi(frame_idx, 0, _active_skill.fallback_frame_indices.size() - 1)
			body_frame = clampi(_active_skill.fallback_frame_indices[idx_clamped], 0, 7)
		else:
			body_frame = frame_idx % 8
		flip_h = false

	var wpn_total: int = int(player.call(&"get_weapon_frame_count")) if player.has_method(&"get_weapon_frame_count") else 12
	var wpn_frame: int = _active_skill.get_mapped_weapon_frame(frame_idx, wpn_total)
	var is_male: bool = bool(player.call(&"is_male_mc")) if player.has_method(&"is_male_mc") else true
	var is_left_cast: bool
	if _active_skill.omni_directional_sheet:
		is_left_cast = (_cast_facing == &"left")
	else:
		is_left_cast = (_cast_facing == &"left") or (_cast_dir.x < -0.05)
	var anc: Dictionary = _active_skill.get_custom_anchor(is_male, frame_idx, is_left_cast)
	var rot_deg: float = _active_skill.get_weapon_rot_deg(frame_idx, is_left_cast)

	if player.has_method(&"apply_skill_frame"):
		player.call(
			&"apply_skill_frame",
			body_anim,
			body_frame,
			flip_h,
			wpn_frame,
			anc["pos"] as Vector3,
			bool(anc["has"]),
			rot_deg,
			_cast_facing
		)

	# Fire remaining timeline events on this frame
	var hit_any_enemy: bool = false
	for ev_v in _active_skill.timeline_events:
		if not (ev_v is Dictionary):
			continue
		var ev: Dictionary = ev_v as Dictionary
		if int(ev.get("frame", -1)) != frame_idx:
			continue
		var ev_type: String = str(ev.get("type", ""))
		match ev_type:
			"invuln":
				var sec: float = float(ev.get("sec", 0.25))
				if player.has_method(&"grant_invulnerability"):
					player.call(&"grant_invulnerability", sec)
			"parry_guard":
				var psec: float = float(ev.get("sec", 0.35))
				_parry_guard_timer = maxf(_parry_guard_timer, psec)
				_parry_triggered = false
				if player.has_method(&"grant_invulnerability"):
					player.call(&"grant_invulnerability", psec)
			"lunge":
				var dist: float = float(ev.get("distance", 4.0))
				var dur: float = maxf(0.04, float(ev.get("duration", 0.12)))
				var ghosts: int = clampi(int(ev.get("afterimages", 3)), 0, MAX_AFTERIMAGES)
				_lunge_timer = dur
				_lunge_velocity = _cast_dir * (dist / dur)
				if player.has_method(&"set_skill_lunge_velocity"):
					player.call(&"set_skill_lunge_velocity", _lunge_velocity)
				AudioManager.play_sfx(&"dash", 0.04)
				if ghosts > 0:
					_spawn_afterimage()
					_afterimage_spawn_left = ghosts - 1
					_afterimage_spawn_interval = maxf(0.025, dur / float(maxi(1, ghosts)))
					_afterimage_spawn_timer = _afterimage_spawn_interval
			"hitbox":
				hit_any_enemy = _execute_hitbox(ev) or hit_any_enemy
			"vfx":
				var style: String = str(ev.get("style", "slash_arc"))
				var sc: float = float(ev.get("scale", 1.0))
				var vfx_tint: Color = _active_skill.accent_color if _active_skill != null else Color(0.84, 0.92, 1.0, 1.0)
				if ev.has("color") and (ev["color"] is Color):
					vfx_tint = ev["color"] as Color
				_trigger_slash_vfx(style, sc, vfx_tint)
				if player.has_method(&"pulse_skill_muzzle_flash"):
					player.call(&"pulse_skill_muzzle_flash", 0.11)
			"shake":
				var trauma: float = float(ev.get("trauma", 0.28))
				EventBus.camera_shake_requested.emit(trauma)
			"hit_stop":
				var always_stop: bool = bool(ev.get("always", false))
				if always_stop or hit_any_enemy:
					var stop_sec: float = float(ev.get("sec", 0.06))
					_hit_stop_timer = maxf(_hit_stop_timer, stop_sec)


func _finish_active_skill() -> void:
	var finished_slot: int = _active_slot
	var finished_skill: SkillData = _active_skill
	_active_skill = null
	_active_slot = -1
	_lunge_timer = 0.0
	_lunge_velocity = Vector3.ZERO
	_hit_stop_timer = 0.0
	_parry_guard_timer = 0.0
	_parry_triggered = false
	if player != null and player.has_method(&"end_skill_override"):
		player.call(&"end_skill_override")
	if finished_slot >= 0 and finished_skill != null:
		EventBus.player_skill_cooldown_changed.emit(finished_slot, _cooldowns[finished_slot], finished_skill.cooldown, false)


func _execute_hitbox(ev: Dictionary) -> bool:
	if player == null:
		return false
	var shape: String = str(ev.get("shape", "box"))
	var dmg_mult_ev: float = float(ev.get("damage_mult", 2.0))
	if _parry_triggered and ev.has("parry_bonus_mult"):
		dmg_mult_ev *= float(ev.get("parry_bonus_mult", 1.45))
	var knock_spd: float = float(ev.get("knockback", 8.0))

	var base_wpn_dmg: float = weapon_data.base_damage if weapon_data != null else 22.0
	var p_dmg_mult: float = float(player.call(&"get_damage_multiplier")) if player.has_method(&"get_damage_multiplier") else 1.0
	var crit_chance: float = float(player.call(&"get_crit_chance")) if player.has_method(&"get_crit_chance") else 0.08
	var crit_mult: float = float(player.call(&"get_crit_multiplier")) if player.has_method(&"get_crit_multiplier") else 1.75

	var origin: Vector3 = player.global_position
	var fwd := Vector2(_cast_dir.x, _cast_dir.z).normalized()
	if fwd.is_zero_approx():
		fwd = Vector2.RIGHT
	var right_v := Vector2(-fwd.y, fwd.x)

	var hit_count: int = 0
	var enemies := get_tree().get_nodes_in_group(&"enemies_3d")
	for node in enemies:
		if not is_instance_valid(node) or not (node is Node3D):
			continue
		var enemy := node as Node3D
		if not enemy.visible:
			continue
		var rel := Vector2(enemy.global_position.x - origin.x, enemy.global_position.z - origin.z)
		var e_rad: float = float(enemy.get(&"hit_radius")) if enemy.get(&"hit_radius") != null else 0.55
		var is_hit: bool = false
		if shape == "circle":
			var rad: float = float(ev.get("radius", 2.8)) + e_rad
			is_hit = rel.length_squared() <= rad * rad
		else:
			var half_len: float = float(ev.get("length", 4.4)) * 0.5 + e_rad
			var half_w: float = float(ev.get("width", 2.0)) * 0.5 + e_rad
			var offset_fwd: float = float(ev.get("offset_fwd", 1.8))
			var local_fwd: float = rel.dot(fwd) - offset_fwd
			var local_side: float = absf(rel.dot(right_v))
			is_hit = absf(local_fwd) <= half_len and local_side <= half_w

		if is_hit:
			var is_crit: bool = randf() < crit_chance
			var final_dmg: float = base_wpn_dmg * dmg_mult_ev * p_dmg_mult * (crit_mult if is_crit else 1.0)
			var push := Vector3(rel.x, 0.0, rel.y)
			var push_dir: Vector3 = push.normalized() if push.length_squared() > 0.01 else _cast_dir
			if enemy.has_method(&"take_projectile_hit"):
				enemy.call(&"take_projectile_hit", final_dmg, is_crit, push_dir * knock_spd)
				hit_count += 1
	return hit_count > 0


func _setup_vfx_pools() -> void:
	if player == null:
		return
	var vfx_parent: Node = player.get_parent() if player.get_parent() != null else player

	# 1) Single MultiMeshInstance3D for up to 4 afterimages (+1 DC max while active, +0 DC idle)
	if _afterimage_mm == null or not is_instance_valid(_afterimage_mm):
		_afterimage_mm = MultiMeshInstance3D.new()
		_afterimage_mm.name = "SkillAfterimageMM"
		_afterimage_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_afterimage_mm.visible = false
		_afterimage_mm.custom_aabb = AABB(Vector3(-30.0, -2.0, -30.0), Vector3(60.0, 8.0, 60.0))

		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.instance_count = MAX_AFTERIMAGES
		mm.visible_instance_count = 0

		var quad := QuadMesh.new()
		quad.size = Vector2(1.40, 1.40)
		mm.mesh = quad
		_afterimage_mm.multimesh = mm

		var sh := load(AFTERIMAGE_SHADER_PATH) as Shader
		_afterimage_mat = ShaderMaterial.new()
		if sh != null:
			_afterimage_mat.shader = sh
		_afterimage_mm.material_override = _afterimage_mat
		vfx_parent.add_child.call_deferred(_afterimage_mm)

	# 2) Single pooled MeshInstance3D for crescent slash / 360 silver petals whirl / parry glint (+1 DC max, +0 DC idle)
	if _slash_vfx == null or not is_instance_valid(_slash_vfx):
		_mesh_slash_arc = _build_crescent_arc_mesh(0.85, 2.45, deg_to_rad(-82.0), deg_to_rad(82.0), 18)
		_mesh_whirl_ring = _build_whirl_petals_mesh(1.10, 2.85, 26)
		_mesh_parry_flash = _build_parry_flash_mesh(1.35)
		_mesh_ground_fissure = _build_ground_fissure_mesh(3.4)
		_mesh_eclipse_arc = _build_eclipse_arc_mesh(1.05, 3.10, deg_to_rad(-110.0), deg_to_rad(110.0), 24)
		_mesh_lantern_glow = _build_lantern_glow_mesh(1.15)

		_slash_vfx = MeshInstance3D.new()
		_slash_vfx.name = "SkillSlashVFX"
		_slash_vfx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_slash_vfx.visible = false
		_slash_vfx.mesh = _mesh_slash_arc

		_slash_mat = StandardMaterial3D.new()
		_slash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_slash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_slash_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_slash_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_slash_mat.vertex_color_use_as_albedo = true
		_slash_mat.no_depth_test = false
		_slash_mat.albedo_color = Color(0.55, 0.95, 1.0, 0.92)
		_slash_vfx.material_override = _slash_mat
		vfx_parent.add_child.call_deferred(_slash_vfx)


func _build_crescent_arc_mesh(inner_r: float, outer_r: float, start_a: float, end_a: float, segs: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in segs:
		var t0: float = float(i) / float(segs)
		var t1: float = float(i + 1) / float(segs)
		var a0: float = lerpf(start_a, end_a, t0)
		var a1: float = lerpf(start_a, end_a, t1)

		var taper0: float = sin(t0 * PI)
		var taper1: float = sin(t1 * PI)
		var r_in0: float = lerpf(outer_r * 0.92, inner_r, taper0)
		var r_in1: float = lerpf(outer_r * 0.92, inner_r, taper1)

		var p0_in := Vector3(sin(a0) * r_in0, 0.0, cos(a0) * r_in0)
		var p0_out := Vector3(sin(a0) * outer_r, 0.02, cos(a0) * outer_r)
		var p1_in := Vector3(sin(a1) * r_in1, 0.0, cos(a1) * r_in1)
		var p1_out := Vector3(sin(a1) * outer_r, 0.02, cos(a1) * outer_r)

		var c0_in := Color(0.42, 0.82, 1.0, 0.10 * taper0)
		var c0_out := Color(0.95, 0.98, 1.0, 0.95 * taper0)
		var c1_in := Color(0.42, 0.82, 1.0, 0.10 * taper1)
		var c1_out := Color(0.95, 0.98, 1.0, 0.95 * taper1)

		st.set_color(c0_in); st.add_vertex(p0_in)
		st.set_color(c0_out); st.add_vertex(p0_out)
		st.set_color(c1_out); st.add_vertex(p1_out)

		st.set_color(c0_in); st.add_vertex(p0_in)
		st.set_color(c1_out); st.add_vertex(p1_out)
		st.set_color(c1_in); st.add_vertex(p1_in)
	return st.commit()


func _build_whirl_petals_mesh(inner_r: float, outer_r: float, segs: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Base 360 silver whirlwind slash ribbon
	for i in segs:
		var t0: float = float(i) / float(segs)
		var t1: float = float(i + 1) / float(segs)
		var a0: float = t0 * TAU * 0.95
		var a1: float = t1 * TAU * 0.95
		var taper0: float = 0.25 + 0.75 * sin(t0 * PI)
		var taper1: float = 0.25 + 0.75 * sin(t1 * PI)
		var r_in0: float = lerpf(outer_r * 0.88, inner_r, taper0)
		var r_in1: float = lerpf(outer_r * 0.88, inner_r, taper1)
		var p0_in := Vector3(sin(a0) * r_in0, 0.0, cos(a0) * r_in0)
		var p0_out := Vector3(sin(a0) * outer_r, 0.03, cos(a0) * outer_r)
		var p1_in := Vector3(sin(a1) * r_in1, 0.0, cos(a1) * r_in1)
		var p1_out := Vector3(sin(a1) * outer_r, 0.03, cos(a1) * outer_r)
		var c0_in := Color(0.76, 0.82, 0.98, 0.14 * taper0)
		var c0_out := Color(0.96, 0.95, 1.0, 0.95 * taper0)
		var c1_in := Color(0.76, 0.82, 0.98, 0.14 * taper1)
		var c1_out := Color(0.96, 0.95, 1.0, 0.95 * taper1)
		st.set_color(c0_in); st.add_vertex(p0_in)
		st.set_color(c0_out); st.add_vertex(p0_out)
		st.set_color(c1_out); st.add_vertex(p1_out)
		st.set_color(c0_in); st.add_vertex(p0_in)
		st.set_color(c1_out); st.add_vertex(p1_out)
		st.set_color(c1_in); st.add_vertex(p1_in)

	# 18 silver sakura/moonlight petals & flash shards baked into the SAME mesh (+0 extra DC!)
	for k in 18:
		var ang: float = (float(k) / 18.0) * TAU + (0.14 if (k % 2 == 0) else -0.10)
		var rad: float = lerpf(1.25, outer_r * 1.08, float((k * 5) % 9) / 8.0)
		var py: float = 0.08 + float((k * 3) % 7) * 0.13
		var cx: float = sin(ang) * rad
		var cz: float = cos(ang) * rad
		var tx: float = cos(ang) * 0.24
		var tz: float = -sin(ang) * 0.24
		var rx: float = sin(ang) * 0.11
		var rz: float = cos(ang) * 0.11
		var p_a := Vector3(cx - tx, py - 0.04, cz - tz)
		var p_b := Vector3(cx + rx, py + 0.08, cz + rz)
		var p_c := Vector3(cx + tx, py + 0.02, cz + tz)
		var p_d := Vector3(cx - rx, py - 0.08, cz - rz)
		var pcol := Color(0.98, 0.90, 0.98, 0.96) if (k % 3 == 0) else Color(0.86, 0.95, 1.0, 0.94)
		st.set_color(pcol); st.add_vertex(p_a)
		st.set_color(pcol); st.add_vertex(p_b)
		st.set_color(pcol); st.add_vertex(p_c)
		st.set_color(pcol); st.add_vertex(p_a)
		st.set_color(pcol); st.add_vertex(p_c)
		st.set_color(pcol); st.add_vertex(p_d)
	return st.commit()


func _build_parry_flash_mesh(radius: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Crisp 4-point silver parry star glint + outer defensive crescent ring (1 single mesh = +1 DC)
	var rays: Array[Vector3] = [
		Vector3(radius, 0.0, 0.0), Vector3(-radius, 0.0, 0.0),
		Vector3(0.0, radius * 0.85, 0.0), Vector3(0.0, -radius * 0.65, 0.0),
		Vector3(radius * 0.68, radius * 0.55, 0.0), Vector3(-radius * 0.68, -radius * 0.55, 0.0),
		Vector3(radius * 0.68, -radius * 0.55, 0.0), Vector3(-radius * 0.68, radius * 0.55, 0.0),
	]
	var center := Vector3(0.0, 0.12, 0.20)
	var c_core := Color(1.0, 1.0, 1.0, 0.98)
	var c_tip := Color(0.76, 0.92, 1.0, 0.12)
	for tip in rays:
		var perp := Vector3(-tip.y, tip.x, 0.0).normalized() * 0.10
		st.set_color(c_core); st.add_vertex(center + perp)
		st.set_color(c_tip); st.add_vertex(center + tip)
		st.set_color(c_core); st.add_vertex(center - perp)
	return st.commit()


func _spawn_afterimage() -> void:
	if player == null or _afterimage_mm == null or not is_instance_valid(_afterimage_mm):
		return
	var spr: AnimatedSprite3D = player.get(&"sprite") as AnimatedSprite3D
	if spr == null or spr.sprite_frames == null:
		return
	var tex := spr.sprite_frames.get_frame_texture(spr.animation, spr.frame)
	if not (tex is AtlasTexture):
		return
	var at := tex as AtlasTexture
	if at.atlas == null:
		return

	if _afterimage_mat != null:
		_afterimage_mat.set_shader_parameter(&"sprite_sheet", at.atlas)

	var tw: float = maxf(1.0, float(at.atlas.get_width()))
	var th: float = maxf(1.0, float(at.atlas.get_height()))
	var uv_x: float = at.region.position.x / tw
	var uv_y: float = at.region.position.y / th
	var uv_w: float = at.region.size.x / tw
	var uv_h: float = at.region.size.y / th
	if spr.flip_h:
		uv_w = -uv_w

	var tint: Color = _active_skill.accent_color if _active_skill != null else Color(0.45, 0.90, 1.0, 1.0)
	var xform := Transform3D(Basis.from_euler(Vector3(0.0, spr.rotation.y, 0.0)), spr.global_position + Vector3(0.0, 0.0, -0.02))
	var entry := {
		"xform": xform,
		"custom": Color(uv_x, uv_y, uv_w, uv_h),
		"tint": tint,
		"life": 0.28,
		"max_life": 0.28,
	}
	if _ghost_entries.size() >= MAX_AFTERIMAGES:
		_ghost_entries.pop_front()
	_ghost_entries.append(entry)
	_sync_afterimage_mm()


func play_pooled_slash_vfx(style: String, sc: float, tint_col: Color, dir: Vector3) -> void:
	if _active_skill != null:
		return
	var flat := Vector3(dir.x, 0.0, dir.z)
	if flat.length_squared() > 0.001:
		_cast_dir = flat.normalized()
	_trigger_slash_vfx(style, sc, tint_col)


func execute_basic_melee_hitbox(ev: Dictionary, cast_dir: Vector3, base_dmg: float, exclude_ids: Dictionary = {}) -> int:
	if player == null:
		return 0
	var shape: String = str(ev.get("melee_shape", ev.get("shape", "box")))
	var dmg_mult_ev: float = float(ev.get("damage_mult", 1.0))
	var knock_spd: float = float(ev.get("melee_knockback", ev.get("knockback", 6.5)))

	var p_dmg_mult: float = float(player.call(&"get_damage_multiplier")) if player.has_method(&"get_damage_multiplier") else 1.0
	var crit_chance: float = float(player.call(&"get_crit_chance")) if player.has_method(&"get_crit_chance") else 0.08
	var crit_mult: float = float(player.call(&"get_crit_multiplier")) if player.has_method(&"get_crit_multiplier") else 1.75

	var origin: Vector3 = player.global_position
	var fwd := Vector2(cast_dir.x, cast_dir.z).normalized()
	if fwd.is_zero_approx():
		fwd = Vector2.RIGHT
	var right_v := Vector2(-fwd.y, fwd.x)

	var hit_count: int = 0
	var enemies := get_tree().get_nodes_in_group(&"enemies_3d")
	for node in enemies:
		if not is_instance_valid(node) or not (node is Node3D):
			continue
		var enemy := node as Node3D
		if not enemy.visible:
			continue
		var eid: int = enemy.get_instance_id()
		if exclude_ids.has(eid):
			continue
		var rel := Vector2(enemy.global_position.x - origin.x, enemy.global_position.z - origin.z)
		var e_rad: float = float(enemy.get(&"hit_radius")) if enemy.get(&"hit_radius") != null else 0.55
		var is_hit: bool = false
		if shape == "circle":
			var rad: float = float(ev.get("melee_radius", ev.get("radius", 2.8))) + e_rad
			is_hit = rel.length_squared() <= rad * rad
		elif shape == "sector":
			var rad_s: float = float(ev.get("melee_radius", ev.get("radius", 3.1))) + e_rad
			var half_arc: float = deg_to_rad(float(ev.get("melee_arc_deg", 220.0)) * 0.5)
			if rel.length_squared() <= rad_s * rad_s:
				if rel.length_squared() <= 0.16:
					is_hit = true
				else:
					var ang_diff: float = absf(fwd.angle_to(rel.normalized()))
					is_hit = ang_diff <= half_arc
		else:
			var half_len: float = float(ev.get("melee_length", ev.get("length", 2.8))) * 0.5 + e_rad
			var half_w: float = float(ev.get("melee_width", ev.get("width", 2.1))) * 0.5 + e_rad
			var offset_fwd: float = float(ev.get("melee_offset", ev.get("offset_fwd", 1.15)))
			var local_fwd: float = rel.dot(fwd) - offset_fwd
			var local_side: float = absf(rel.dot(right_v))
			is_hit = absf(local_fwd) <= half_len and local_side <= half_w

		if is_hit:
			exclude_ids[eid] = true
			var is_crit: bool = randf() < crit_chance
			var final_dmg: float = base_dmg * dmg_mult_ev * p_dmg_mult * (crit_mult if is_crit else 1.0)
			var push_v := Vector3(fwd.x, 0.0, fwd.y) * knock_spd
			if enemy.has_method(&"take_projectile_hit"):
				enemy.call(&"take_projectile_hit", final_dmg, is_crit, push_v)
				hit_count += 1
	return hit_count


func _build_ground_fissure_mesh(length: float) -> ArrayMesh:
	# Single 1-DC ArrayMesh for Nocturne Greatsword ground slam: jagged golden fissure + 14 flying dust/stone shards!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs: int = 8
	for i in segs:
		var t0: float = float(i) / float(segs)
		var t1: float = float(i + 1) / float(segs)
		var z0: float = 0.55 + t0 * length
		var z1: float = 0.55 + t1 * length
		var zig0: float = sin(float(i) * 2.4) * 0.22
		var zig1: float = sin(float(i + 1) * 2.4) * 0.22
		var w0: float = lerpf(0.46, 0.14, t0)
		var w1: float = lerpf(0.46, 0.14, t1)
		var c0 := Color(1.0, 0.88, 0.42, lerpf(0.96, 0.45, t0))
		var c1 := Color(1.0, 0.78, 0.28, lerpf(0.96, 0.25, t1))
		var a := Vector3(zig0 - w0, 0.04, z0)
		var b := Vector3(zig0 + w0, 0.04, z0)
		var c := Vector3(zig1 + w1, 0.04, z1)
		var d := Vector3(zig1 - w1, 0.04, z1)
		st.set_color(c0); st.add_vertex(a); st.set_color(c0); st.add_vertex(b); st.set_color(c1); st.add_vertex(c)
		st.set_color(c0); st.add_vertex(a); st.set_color(c1); st.add_vertex(c); st.set_color(c1); st.add_vertex(d)
	# 14 flying stone/gold dust shards bursting upward along the fissure
	for k in 14:
		var fk: float = float(k) / 14.0
		var sz: float = 0.65 + fk * (length * 0.92)
		var sx: float = (0.35 + float((k * 3) % 5) * 0.16) * (1.0 if (k % 2 == 0) else -1.0)
		var sy: float = 0.12 + float((k * 5) % 7) * 0.11
		var r: float = 0.11 + float(k % 3) * 0.03
		var col := Color(0.98, 0.84, 0.44, 0.92) if (k % 3 == 0) else Color(0.76, 0.72, 0.66, 0.78)
		st.set_color(col); st.add_vertex(Vector3(sx - r, sy, sz))
		st.set_color(col); st.add_vertex(Vector3(sx + r, sy + r * 0.8, sz + r * 0.5))
		st.set_color(col); st.add_vertex(Vector3(sx, sy - r * 0.6, sz - r * 0.5))
	return st.commit()


func _build_eclipse_arc_mesh(inner_r: float, outer_r: float, start_a: float, end_a: float, segs: int) -> ArrayMesh:
	# Single 1-DC 220-deg persistent crimson-violet scythe sweep arc + blood-moon ember wisps (+0 extra DC!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in segs:
		var t0: float = float(i) / float(segs)
		var t1: float = float(i + 1) / float(segs)
		var a0: float = lerpf(start_a, end_a, t0)
		var a1: float = lerpf(start_a, end_a, t1)
		var taper0: float = sin(t0 * PI)
		var taper1: float = sin(t1 * PI)
		var r_in0: float = lerpf(outer_r * 0.90, inner_r, taper0)
		var r_in1: float = lerpf(outer_r * 0.90, inner_r, taper1)
		var p0_in := Vector3(sin(a0) * r_in0, -0.02, cos(a0) * r_in0)
		var p0_out := Vector3(sin(a0) * outer_r, 0.05, cos(a0) * outer_r)
		var p1_in := Vector3(sin(a1) * r_in1, -0.02, cos(a1) * r_in1)
		var p1_out := Vector3(sin(a1) * outer_r, 0.05, cos(a1) * outer_r)
		var c0_in := Color(0.54, 0.16, 0.78, 0.14 * taper0)
		var c0_out := Color(0.98, 0.24, 0.48, 0.96 * taper0)
		var c1_in := Color(0.54, 0.16, 0.78, 0.14 * taper1)
		var c1_out := Color(0.98, 0.24, 0.48, 0.96 * taper1)
		st.set_color(c0_in); st.add_vertex(p0_in)
		st.set_color(c0_out); st.add_vertex(p0_out)
		st.set_color(c1_out); st.add_vertex(p1_out)
		st.set_color(c0_in); st.add_vertex(p0_in)
		st.set_color(c1_out); st.add_vertex(p1_out)
		st.set_color(c1_in); st.add_vertex(p1_in)
	# 12 blood-violet ember shards floating along outer sweep arc
	for k in 12:
		var tk: float = (float(k) + 0.5) / 12.0
		var ak: float = lerpf(start_a, end_a, tk)
		var rk: float = lerpf(inner_r * 1.15, outer_r * 1.06, float((k * 3) % 5) / 4.0)
		var cx: float = sin(ak) * rk
		var cz: float = cos(ak) * rk
		var py: float = 0.08 + float(k % 4) * 0.07
		var ec := Color(0.98, 0.36, 0.62, 0.92) if (k % 2 == 0) else Color(0.68, 0.32, 0.96, 0.90)
		st.set_color(ec); st.add_vertex(Vector3(cx - 0.14, py, cz))
		st.set_color(ec); st.add_vertex(Vector3(cx + 0.14, py + 0.06, cz + 0.10))
		st.set_color(ec); st.add_vertex(Vector3(cx, py - 0.06, cz - 0.12))
	return st.commit()


func _build_lantern_glow_mesh(radius: float) -> ArrayMesh:
	# Single 1-DC teal-cyan lantern spirit aura ring + 6 floating spark pips
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs: int = 16
	for i in segs:
		var a0: float = (float(i) / float(segs)) * TAU
		var a1: float = (float(i + 1) / float(segs)) * TAU
		var r_in: float = radius * 0.52
		var p0_in := Vector3(sin(a0) * r_in, 0.0, cos(a0) * r_in)
		var p0_out := Vector3(sin(a0) * radius, 0.02, cos(a0) * radius)
		var p1_in := Vector3(sin(a1) * r_in, 0.0, cos(a1) * r_in)
		var p1_out := Vector3(sin(a1) * radius, 0.02, cos(a1) * radius)
		var c_in := Color(0.84, 1.0, 1.0, 0.72)
		var c_out := Color(0.24, 0.76, 1.0, 0.14)
		st.set_color(c_in); st.add_vertex(p0_in)
		st.set_color(c_out); st.add_vertex(p0_out)
		st.set_color(c_out); st.add_vertex(p1_out)
		st.set_color(c_in); st.add_vertex(p0_in)
		st.set_color(c_out); st.add_vertex(p1_out)
		st.set_color(c_in); st.add_vertex(p1_in)
	return st.commit()


func _trigger_slash_vfx(style: String, sc: float, tint_col: Color = Color(0.84, 0.92, 1.0, 1.0)) -> void:
	if _slash_vfx == null or not is_instance_valid(_slash_vfx) or player == null:
		return
	_slash_style = style
	_slash_base_scale = maxf(0.4, sc)
	_slash_duration = 0.26 if style == "whirl_ring" else (0.16 if style == "parry_flash" else (0.28 if style == "ground_fissure" else (0.38 if style == "eclipse_arc" else (0.24 if style == "lantern_glow" else 0.22))))
	_slash_timer = _slash_duration
	if style == "whirl_ring":
		_slash_vfx.mesh = _mesh_whirl_ring
	elif style == "parry_flash":
		_slash_vfx.mesh = _mesh_parry_flash
	elif style == "ground_fissure":
		_slash_vfx.mesh = _mesh_ground_fissure
	elif style == "eclipse_arc":
		_slash_vfx.mesh = _mesh_eclipse_arc
	elif style == "lantern_glow":
		_slash_vfx.mesh = _mesh_lantern_glow
	else:
		_slash_vfx.mesh = _mesh_slash_arc
	_slash_vfx.global_position = player.global_position + Vector3(_cast_dir.x * (0.65 if style == "lantern_glow" else 0.0), 0.06 if style == "ground_fissure" else 0.78, _cast_dir.z * (0.65 if style == "lantern_glow" else 0.0))
	var yaw: float = atan2(_cast_dir.x, _cast_dir.z)
	_slash_vfx.rotation = Vector3(0.0, 0.0 if style == "parry_flash" else yaw, 0.0)
	if _slash_mat != null:
		_slash_mat.albedo_color = Color(tint_col.r, tint_col.g, tint_col.b, 0.96)
	_slash_vfx.scale = Vector3(_slash_base_scale, 1.0, _slash_base_scale)
	_slash_vfx.visible = true


func _update_vfx(delta: float) -> void:
	if _ghost_entries.size() > 0:
		var kept: Array[Dictionary] = []
		for g in _ghost_entries:
			var life: float = float(g["life"]) - delta
			if life > 0.0:
				g["life"] = life
				kept.append(g)
		_ghost_entries = kept
		_sync_afterimage_mm()

	if _slash_vfx != null and is_instance_valid(_slash_vfx) and _slash_timer > 0.0:
		_slash_timer = maxf(0.0, _slash_timer - delta)
		var progress: float = 1.0 - (_slash_timer / maxf(0.01, _slash_duration))
		if _slash_style == "whirl_ring" and player != null:
			_slash_vfx.global_position = player.global_position + Vector3(0.0, 0.76, 0.0)
			_slash_vfx.rotation.y += delta * 24.0
			var sc_w: float = _slash_base_scale * (0.88 + progress * 0.36)
			_slash_vfx.scale = Vector3(sc_w, 1.0, sc_w)
		elif _slash_style == "parry_flash" and player != null:
			_slash_vfx.global_position = player.global_position + Vector3(_cast_dir.x * 0.45, 0.84, 0.12)
			var sc_p: float = _slash_base_scale * (0.75 + progress * 0.65)
			_slash_vfx.scale = Vector3(sc_p, sc_p, sc_p)
			_slash_vfx.rotation.z += delta * 6.0
		elif _slash_style == "ground_fissure":
			var sc_g: float = _slash_base_scale * (0.82 + progress * 0.40)
			_slash_vfx.scale = Vector3(sc_g, 1.0 + progress * 0.45, sc_g)
		elif _slash_style == "eclipse_arc":
			# Lingers briefly in mid-air as a crimson-violet crescent trace, expanding gently then dissolving
			var sc_e: float = _slash_base_scale * (0.94 + progress * 0.24)
			_slash_vfx.scale = Vector3(sc_e, 1.0, sc_e)
			_slash_vfx.rotation.y += delta * 1.15
		elif _slash_style == "lantern_glow":
			var sc_l: float = _slash_base_scale * (0.80 + progress * 0.55)
			_slash_vfx.scale = Vector3(sc_l, sc_l, sc_l)
		else:
			var sc_a: float = _slash_base_scale * (0.85 + progress * 0.42)
			_slash_vfx.scale = Vector3(sc_a, 1.0, sc_a)
			_slash_vfx.rotation.y += delta * 2.2
		if _slash_mat != null:
			var col: Color = _slash_mat.albedo_color
			col.a = clampf((1.0 - progress) * 1.15, 0.0, 0.95)
			_slash_mat.albedo_color = col
		if _slash_timer <= 0.0:
			_slash_vfx.visible = false


func _sync_afterimage_mm() -> void:
	if _afterimage_mm == null or not is_instance_valid(_afterimage_mm):
		return
	var mm := _afterimage_mm.multimesh
	if mm == null:
		return
	var cnt: int = mini(_ghost_entries.size(), MAX_AFTERIMAGES)
	mm.visible_instance_count = cnt
	_afterimage_mm.visible = cnt > 0
	for i in cnt:
		var g: Dictionary = _ghost_entries[i]
		var alpha: float = clampf(float(g["life"]) / maxf(0.01, float(g["max_life"])), 0.0, 1.0) * 0.72
		var base_c: Color = g["tint"] as Color
		mm.set_instance_transform(i, g["xform"] as Transform3D)
		mm.set_instance_custom_data(i, g["custom"] as Color)
		mm.set_instance_color(i, Color(base_c.r, base_c.g, base_c.b, alpha))


func _dir_to_facing(dir: Vector3) -> StringName:
	if absf(dir.x) >= absf(dir.z):
		return &"right" if dir.x >= 0.0 else &"left"
	return &"down" if dir.z >= 0.0 else &"up"


func _emit_skill_bar_state() -> void:
	var summary: Array = []
	var is_male: bool = bool(player.call(&"is_male_mc")) if (player != null and player.has_method(&"is_male_mc")) else true
	for i in MAX_SLOTS:
		var sk: SkillData = _slots[i]
		if sk == null:
			summary.append({
				"slot": i,
				"empty": true,
				"disabled": false,
				"hotkey": str(i + 1),
				"name": "Slot Kosong",
				"cooldown": 0.0,
				"remaining": 0.0,
				"accent": Color(0.45, 0.44, 0.56, 1.0),
				"icon_kind": &"empty",
				"is_temporary": false,
			})
		elif not sk.is_available_for_mc(is_male):
			summary.append({
				"slot": i,
				"empty": false,
				"disabled": true,
				"disabled_label": "Belum tersedia untuk Grace",
				"id": sk.id,
				"hotkey": str(i + 1),
				"name": sk.display_name,
				"cooldown": sk.cooldown,
				"remaining": 0.0,
				"accent": Color(0.48, 0.42, 0.58, 1.0),
				"icon_kind": sk.icon_kind,
				"is_temporary": false,
			})
		else:
			summary.append({
				"slot": i,
				"empty": false,
				"disabled": false,
				"id": sk.id,
				"hotkey": str(i + 1),
				"name": sk.display_name,
				"cooldown": sk.cooldown,
				"remaining": _cooldowns[i],
				"accent": sk.accent_color,
				"icon_kind": sk.icon_kind,
				"is_temporary": sk.is_temporary,
			})
	EventBus.player_skills_changed.emit(summary)
