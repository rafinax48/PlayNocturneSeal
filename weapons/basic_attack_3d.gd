extends Node

const BOLT_SCENE := "res://entities/projectiles/ofuda_bolt_3d.tscn"
const SPEED_SCALE := 0.035

const WEAPON_BASIC_ANIMS := {
	&"katana_iaido": "res://data/basic_attacks/katana_iaido_basic.tres",
	&"ofuda_barrage": "res://data/basic_attacks/ofuda_barrage_basic.tres",
	&"royal_sword": "res://data/basic_attacks/nocturne_greatsword_basic.tres",
	&"eclipse_slash": "res://data/basic_attacks/eclipse_slash_basic.tres",
	&"spirit_lanterns": "res://data/basic_attacks/spirit_lanterns_basic.tres",
	&"astral_grimoire": "res://data/basic_attacks/astral_grimoire_basic.tres",
}

## Exact swing/fire hit_frame delay (seconds) for overlay-only weapons (5 old weapons + Grace fallback)
## so projectiles/attacks spawn ON the swing/muzzle frame rather than frame 0.
const WEAPON_OVERLAY_HIT_DELAY := {
	&"ofuda_barrage": 0.050,    # f5 muzzle flash at 20 FPS
	&"katana_iaido": 0.090,     # f6 downward slash at 22 FPS (Grace fallback)
	&"royal_sword": 0.090,      # f6 golden cleave at 22 FPS
	&"eclipse_slash": 0.100,    # f6 slash swing at 20 FPS
	&"spirit_lanterns": 0.100,  # f6 lantern swing at 20 FPS
	&"astral_grimoire": 0.050,  # f5 arcane burst at 20 FPS
}

## Per-weapon movement speed multiplier during active basic attack window
const WEAPON_MOVE_SPEED_MULT := {
	&"ofuda_barrage": 0.90,
	&"katana_iaido": 0.55,
	&"royal_sword": 0.35,
	&"eclipse_slash": 0.45,
	&"spirit_lanterns": 0.80,
	&"astral_grimoire": 0.85,
}

## Per-weapon tiny forward step-in (positive) or recoil kick (negative) on hit_frame (meters)
const WEAPON_OVERLAY_STEP_DIST := {
	&"ofuda_barrage": -0.06,
	&"katana_iaido": 0.25,
	&"royal_sword": 0.30,
	&"eclipse_slash": 0.22,
	&"spirit_lanterns": 0.10,
	&"astral_grimoire": 0.0,
}

var weapon_data: WeaponData
var level: int = 1
var player: Node3D
var projectile_parent: Node3D

var _cooldown_timer: float = 0.0
var _tap_lockout: float = 0.0

# Data-driven basic attack animation state (e.g. Gavin Moonshadow Iaido 2-step combo + Tebasan Hunus)
var _anim_data: BasicAttackAnimData = null
var _anim_active: bool = false
var _anim_step_idx: int = 0
var _anim_step_cfg: Dictionary = {}
var _anim_frame: int = 0
var _anim_end_frame: int = 0
var _anim_frame_timer: float = 0.0
var _anim_hit_stop_timer: float = 0.0
var _anim_is_sheath_draw: bool = false
var _anim_cast_dir: Vector3 = Vector3.RIGHT
var _anim_cast_facing: StringName = &"right"
var _anim_pose_anim: StringName = &""
var _anim_pose_flip_h: bool = false
var _anim_using_pose: bool = false
var _anim_step_in_timer: float = 0.0
var _anim_step_in_vel: Vector3 = Vector3.ZERO
var _anim_move_mult: float = 1.0
var _anim_melee_hit_ids: Dictionary = {}

var _next_combo_step: int = 0
var _combo_window_timer: float = 0.0
var _idle_since_attack_sec: float = 2.0  # Starts ready for signature Tebasan Hunus!
var _consecutive_shot_count: int = 0
var _anim_is_burst_shot: bool = false

# Pending overlay-only frame-timed fire (used by weapons without custom body pose yet & Grace fallback)
var _pending_overlay_active: bool = false
var _pending_overlay_timer: float = 0.0
var _pending_overlay_total_timer: float = 0.0
var _pending_overlay_aim: Vector3 = Vector3.RIGHT
var _pending_overlay_wpn_id: StringName = &"ofuda_barrage"
var _pending_overlay_fired: bool = false

# Telemetry for verification & QA
var last_attack_kind: String = ""
var last_attack_hit_frame: int = -1
var last_attack_was_sheath_draw: bool = false
var last_attack_was_burst: bool = false
var last_attack_projectile_count: int = 0
var last_attack_step: int = 0


func setup(owner_player: Node3D, proj_parent: Node3D, starting_weapon: WeaponData) -> void:
	player = owner_player
	projectile_parent = proj_parent
	weapon_data = starting_weapon
	if weapon_data == null:
		weapon_data = load("res://data/weapons/ofuda_barrage.tres") as WeaponData
	level = 1
	_cooldown_timer = 0.25
	_tap_lockout = 0.0
	_next_combo_step = 0
	_combo_window_timer = 0.0
	_idle_since_attack_sec = 2.0
	_consecutive_shot_count = 0
	_anim_is_burst_shot = false
	cancel_active_attack()
	_load_anim_data_for_weapon(weapon_data)


func _load_anim_data_for_weapon(wpn: WeaponData) -> void:
	_anim_data = null
	if wpn == null or player == null:
		return
	if not WEAPON_BASIC_ANIMS.has(wpn.id):
		return
	var path: String = str(WEAPON_BASIC_ANIMS[wpn.id])
	if not ResourceLoader.exists(path):
		return
	var loaded := load(path) as BasicAttackAnimData
	if loaded == null:
		return
	var is_male: bool = bool(player.call(&"is_male_mc")) if player.has_method(&"is_male_mc") else true
	if not loaded.is_available_for_mc(is_male):
		return
	# Safe Grace gate: NEVER activate battle_v2 basic attack for Grace until her dedicated mc_cewe_<pose_id>.png exists!
	if (not is_male) and loaded.require_pose_sheet_for_female:
		if loaded.pose_id == &"":
			return
		var f_r_path := "res://assets/sprites/characters/battle_v2/mc_cewe_%s.png" % String(loaded.pose_id)
		var f_r_alt := "res://assets/sprites/characters/battle_v2/mc_cewe_%s_right.png" % String(loaded.pose_id)
		if (not ResourceLoader.exists(f_r_path)) and (not ResourceLoader.exists(f_r_alt)):
			return
	_anim_data = loaded
	if loaded.pose_id != &"" and player.has_method(&"ensure_pose_loaded"):
		player.call(
			&"ensure_pose_loaded",
			loaded.pose_id,
			loaded.grid_cols,
			loaded.grid_rows,
			loaded.frame_count,
			loaded.frame_durations,
			loaded.omni_directional_sheet
		)


func get_weapon_level(weapon_id: StringName) -> int:
	if weapon_data != null and weapon_data.id == weapon_id:
		return level
	return 0


func equip_or_upgrade(data: WeaponData) -> void:
	if data == null:
		return
	if weapon_data != null and weapon_data.id == data.id:
		level = mini(weapon_data.max_level, level + 1)
		return
	cancel_active_attack()
	weapon_data = data
	level = 1
	_next_combo_step = 0
	_combo_window_timer = 0.0
	_idle_since_attack_sec = 2.0
	_consecutive_shot_count = 0
	_anim_is_burst_shot = false
	_load_anim_data_for_weapon(data)


func get_equipped_summary() -> Array:
	if weapon_data == null:
		return []
	return [{
		"data": weapon_data,
		"level": level,
	}]


func is_basic_attack_active() -> bool:
	return _anim_active or _pending_overlay_active


func is_sheath_draw_ready() -> bool:
	if _anim_data == null or not _anim_data.has_sheath_draw:
		return false
	return (not _anim_active) and _idle_since_attack_sec >= _anim_data.sheath_idle_threshold_sec


func cancel_active_attack() -> void:
	var was_body_anim: bool = _anim_active
	_anim_active = false
	_anim_hit_stop_timer = 0.0
	_anim_step_in_timer = 0.0
	_anim_step_in_vel = Vector3.ZERO
	_anim_move_mult = 1.0
	_pending_overlay_active = false
	_pending_overlay_timer = 0.0
	_pending_overlay_total_timer = 0.0
	_pending_overlay_fired = false
	if player != null:
		if was_body_anim and player.has_method(&"end_basic_attack_override"):
			player.call(&"end_basic_attack_override")
		elif player.has_method(&"set_basic_attack_motion"):
			player.call(&"set_basic_attack_motion", 1.0, Vector3.ZERO)


func _physics_process(delta: float) -> void:
	if player == null or projectile_parent == null or weapon_data == null:
		return
	if player.has_method(&"is_skill_active") and bool(player.call(&"is_skill_active")):
		if is_basic_attack_active():
			cancel_active_attack()
		return

	if _tap_lockout > 0.0:
		_tap_lockout = maxf(0.0, _tap_lockout - delta)
	if _cooldown_timer > 0.0:
		_cooldown_timer = maxf(0.0, _cooldown_timer - delta)

	if _combo_window_timer > 0.0:
		_combo_window_timer = maxf(0.0, _combo_window_timer - delta)
		if _combo_window_timer <= 0.0:
			_next_combo_step = 0

	if not is_basic_attack_active():
		_idle_since_attack_sec += delta

	# 1) Advance data-driven body+weapon basic attack animation
	if _anim_active:
		_tick_body_anim(delta)
		return

	# 2) Advance overlay-only frame-timed basic attack (other 5 weapons + Grace fallback)
	if _pending_overlay_active:
		_tick_overlay_attack(delta)
		return

	var manual_click: bool = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and _tap_lockout <= 0.0
	if _cooldown_timer <= 0.0 or manual_click:
		trigger_basic_attack()


func trigger_basic_attack(force_sheath_draw: bool = false) -> bool:
	if player == null or projectile_parent == null or weapon_data == null:
		return false
	if player.has_method(&"is_skill_active") and bool(player.call(&"is_skill_active")):
		return false
	if _anim_active or _pending_overlay_active:
		return false

	var eff_cd: float = _get_effective_cooldown()
	_cooldown_timer = eff_cd
	# _tap_lockout synced strictly to effective cooldown (no 0.24s bypass of heavy weapons!)
	_tap_lockout = eff_cd

	if _anim_data != null and _anim_data.steps.size() > 0:
		_start_body_anim_attack(force_sheath_draw)
	else:
		_start_overlay_timed_attack()
	return true


func _start_body_anim_attack(force_sheath_draw: bool) -> void:
	var aim_dir: Vector3 = Vector3.RIGHT
	if player.has_method(&"get_aim_direction_3d"):
		aim_dir = player.call(&"get_aim_direction_3d")
	var flat_aim := Vector3(aim_dir.x, 0.0, aim_dir.z)
	_anim_cast_dir = flat_aim.normalized() if flat_aim.length_squared() > 0.001 else Vector3.RIGHT
	_anim_cast_facing = &"left" if _anim_cast_dir.x < -0.05 else &"right"

	var sheath_ready: bool = force_sheath_draw or (_anim_data.has_sheath_draw and _idle_since_attack_sec >= _anim_data.sheath_idle_threshold_sec)
	if sheath_ready:
		_anim_step_idx = 0
		_anim_is_sheath_draw = true
	else:
		_anim_step_idx = clampi(_next_combo_step, 0, _anim_data.steps.size() - 1)
		_anim_is_sheath_draw = false

	# Signature 3rd-consecutive-shot Twin-Seal Burst tracking (Ofuda Barrage pistol)
	_anim_is_burst_shot = false
	if _anim_data.burst_every_n_shots > 0:
		if _idle_since_attack_sec > _anim_data.burst_reset_idle_sec:
			_consecutive_shot_count = 0
		_consecutive_shot_count += 1
		if (_consecutive_shot_count % _anim_data.burst_every_n_shots) == 0:
			_anim_is_burst_shot = true

	_idle_since_attack_sec = 0.0
	var base_step: Dictionary = (_anim_data.steps[_anim_step_idx] as Dictionary).duplicate()
	if _anim_is_sheath_draw and not _anim_data.sheath_draw_step_override.is_empty():
		for k in _anim_data.sheath_draw_step_override.keys():
			base_step[k] = _anim_data.sheath_draw_step_override[k]
	_anim_step_cfg = base_step

	var start_f: int = int(_anim_step_cfg.get("start_frame", 0))
	var end_f: int = int(_anim_step_cfg.get("end_frame", maxi(start_f, _anim_data.frame_count - 1)))
	_anim_frame = start_f
	_anim_end_frame = end_f
	_anim_hit_stop_timer = 0.0
	_anim_step_in_timer = 0.0
	_anim_step_in_vel = Vector3.ZERO
	_anim_melee_hit_ids.clear()
	_anim_move_mult = float(_anim_step_cfg.get("move_speed_mult", _anim_data.move_speed_mult))

	# Resolve custom battle_v2 pose sheet (dedicated R & L)
	_anim_using_pose = false
	_anim_pose_anim = &""
	_anim_pose_flip_h = false
	if _anim_data.pose_id != &"" and player.has_method(&"ensure_pose_loaded"):
		var load_res: Dictionary = player.call(
			&"ensure_pose_loaded",
			_anim_data.pose_id,
			_anim_data.grid_cols,
			_anim_data.grid_rows,
			_anim_data.frame_count,
			_anim_data.frame_durations,
			_anim_data.omni_directional_sheet
		) as Dictionary
		if bool(load_res.get("has_sheet", false)):
			var avail: Dictionary = load_res.get("anims", {}) as Dictionary
			var prefer_left: bool = (_anim_cast_facing == &"left")
			if prefer_left and avail.has(&"left"):
				_anim_using_pose = true
				_anim_pose_anim = StringName(avail[&"left"])
				_anim_pose_flip_h = false
			elif (not prefer_left) and avail.has(&"right"):
				_anim_using_pose = true
				_anim_pose_anim = StringName(avail[&"right"])
				_anim_pose_flip_h = false
			elif avail.has(&"right"):
				_anim_using_pose = true
				_anim_pose_anim = StringName(avail[&"right"])
				_anim_pose_flip_h = prefer_left

	var is_male: bool = bool(player.call(&"is_male_mc")) if player.has_method(&"is_male_mc") else true
	var wpn_path: String = _anim_data.get_weapon_sheet_path(is_male)
	if player.has_method(&"begin_basic_attack_override"):
		player.call(&"begin_basic_attack_override", _anim_cast_dir, wpn_path, _anim_data.skill_weapon_grip_px, _anim_move_mult)

	_anim_active = true
	last_attack_was_sheath_draw = _anim_is_sheath_draw
	last_attack_was_burst = _anim_is_burst_shot
	last_attack_projectile_count = 0
	last_attack_step = _anim_step_idx
	last_attack_kind = "burst_shot" if _anim_is_burst_shot else ("sheath_draw" if _anim_is_sheath_draw else ("combo_step_b" if _anim_step_idx == 1 else "combo_step_a"))

	# Prepare next combo step if chaining within combo_window_sec
	if _anim_data.steps.size() > 1:
		_next_combo_step = (_anim_step_idx + 1) % _anim_data.steps.size()
		_combo_window_timer = _anim_data.combo_window_sec + 0.28
	else:
		_next_combo_step = 0
		_combo_window_timer = 0.0

	_enter_body_anim_frame(_anim_frame)


func _enter_body_anim_frame(f_idx: int) -> void:
	if _anim_data == null or player == null:
		return
	_anim_frame_timer = _anim_data.get_frame_duration(f_idx)
	var is_male: bool = bool(player.call(&"is_male_mc")) if player.has_method(&"is_male_mc") else true
	var is_left: bool = (_anim_cast_facing == &"left")
	var wpn_total: int = int(player.call(&"get_weapon_frame_count")) if player.has_method(&"get_weapon_frame_count") else 16
	var wpn_f: int = _anim_data.get_mapped_weapon_frame(f_idx, wpn_total, _anim_is_sheath_draw)
	var start_f: int = int(_anim_step_cfg.get("start_frame", 0))
	var hit_f: int = int(_anim_step_cfg.get("hit_frame", start_f + 1))
	if _anim_is_burst_shot and f_idx == hit_f and _anim_data.burst_hit_weapon_frame >= 0:
		wpn_f = clampi(_anim_data.burst_hit_weapon_frame, 0, maxi(0, wpn_total - 1))
	var anc: Dictionary = _anim_data.get_custom_anchor(is_male, f_idx, is_left)
	var rot_deg: float = _anim_data.get_weapon_rot_deg(f_idx, is_left, _anim_is_sheath_draw)

	var body_anim: StringName = _anim_pose_anim if _anim_using_pose else StringName("idle_" + String(_anim_cast_facing))
	var body_frame: int = f_idx if _anim_using_pose else 0
	if player.has_method(&"apply_basic_attack_frame"):
		player.call(&"apply_basic_attack_frame", body_anim, body_frame, _anim_pose_flip_h, wpn_f, anc["pos"] as Vector3, bool(anc["has"]), rot_deg, _anim_cast_facing)

	# Scabbard glint flash at wind-up frame 0 of Tebasan Hunus!
	if _anim_is_sheath_draw and f_idx == start_f:
		if player.has_method(&"pulse_skill_muzzle_flash"):
			player.call(&"pulse_skill_muzzle_flash", 0.14)
		var sr_glint: Node = player.get(&"skill_runner") as Node
		if sr_glint != null and sr_glint.has_method(&"play_pooled_slash_vfx"):
			sr_glint.call(&"play_pooled_slash_vfx", "parry_flash", 0.58, Color(0.92, 0.97, 1.0, 0.92), _anim_cast_dir)

	if f_idx == hit_f:
		last_attack_hit_frame = f_idx
		# Micro step-in lunge (or negative recoil kick for pistol) on hit frame
		var step_dist: float = float(_anim_step_cfg.get("step_in_dist", 0.35))
		var step_dur: float = maxf(0.04, float(_anim_step_cfg.get("step_in_dur", 0.075)))
		if absf(step_dist) > 0.01:
			_anim_step_in_timer = step_dur
			_anim_step_in_vel = _anim_cast_dir * (step_dist / step_dur)
			if player.has_method(&"set_basic_attack_motion"):
				player.call(&"set_basic_attack_motion", _anim_move_mult, _anim_step_in_vel)

		var dmg_mult: float = float(_anim_step_cfg.get("damage_mult", 1.0))
		var bolt_scale: float = float(_anim_step_cfg.get("bolt_scale_mult", 1.0))
		var spawn_bolt: bool = bool(_anim_step_cfg.get("spawn_bolt", true))
		var use_melee: bool = bool(_anim_step_cfg.get("use_melee", true))
		var use_vfx: bool = bool(_anim_step_cfg.get("use_vfx", true))

		# Pooled slash / ground-fissure / eclipse-arc VFX (+1 DC max, +0 OmniLight3D)
		var sr: Node = player.get(&"skill_runner") as Node
		if use_vfx and sr != null and sr.has_method(&"play_pooled_slash_vfx"):
			var vfx_style: String = str(_anim_step_cfg.get("vfx_style", "slash_arc"))
			var vfx_sc: float = float(_anim_step_cfg.get("vfx_scale", 0.85))
			var vfx_col: Color = _anim_step_cfg.get("vfx_color", Color(0.86, 0.94, 1.0, 0.94)) as Color
			sr.call(&"play_pooled_slash_vfx", vfx_style, vfx_sc, vfx_col, _anim_cast_dir)

		var hit_any: bool = false
		if use_melee and sr != null and sr.has_method(&"execute_basic_melee_hitbox"):
			var melee_ratio: float = float(_anim_step_cfg.get("melee_dmg_scale", 0.65 if spawn_bolt else 1.0))
			var base_melee_dmg: float = (weapon_data.base_damage if weapon_data else 31.0) * _get_level_dmg_scale() * melee_ratio
			var hits: int = int(sr.call(&"execute_basic_melee_hitbox", _anim_step_cfg, _anim_cast_dir, base_melee_dmg, _anim_melee_hit_ids))
			hit_any = hits > 0

		if spawn_bolt and _anim_data.stagger_shot_frames.is_empty():
			var extra_cnt: int = _anim_data.burst_extra_projectiles if _anim_is_burst_shot else 0
			_spawn_weapon_projectiles(_anim_cast_dir, dmg_mult, bolt_scale, extra_cnt, _anim_data.split_projectiles_count)

		var shake_val: float = float(_anim_step_cfg.get("shake", 0.08)) * (1.35 if _anim_is_burst_shot else 1.0)
		if shake_val > 0.0:
			EventBus.camera_shake_requested.emit(shake_val)
		if player.has_method(&"pulse_skill_muzzle_flash"):
			player.call(&"pulse_skill_muzzle_flash", 0.14 if _anim_is_burst_shot else 0.10)

		var stop_sec: float = float(_anim_step_cfg.get("hit_stop_sec", 0.0))
		if stop_sec > 0.0 and (hit_any or _anim_is_sheath_draw or _anim_step_idx == 1):
			_anim_hit_stop_timer = maxf(_anim_hit_stop_timer, stop_sec)
	else:
		# Multi-frame active melee window (e.g. Greatsword f3-f4 cleave) with per-attack enemy deduplication
		var hit_end_f: int = int(_anim_step_cfg.get("hit_end_frame", hit_f))
		if f_idx > hit_f and f_idx <= hit_end_f and bool(_anim_step_cfg.get("use_melee", false)):
			var sr2: Node = player.get(&"skill_runner") as Node
			if sr2 != null and sr2.has_method(&"execute_basic_melee_hitbox"):
				var spawn_bolt2: bool = bool(_anim_step_cfg.get("spawn_bolt", true))
				var melee_ratio2: float = float(_anim_step_cfg.get("melee_dmg_scale", 0.65 if spawn_bolt2 else 1.0))
				var base_melee_dmg2: float = (weapon_data.base_damage if weapon_data else 31.0) * _get_level_dmg_scale() * melee_ratio2
				var hits2: int = int(sr2.call(&"execute_basic_melee_hitbox", _anim_step_cfg, _anim_cast_dir, base_melee_dmg2, _anim_melee_hit_ids))
				if hits2 > 0:
					var stop_sec2: float = float(_anim_step_cfg.get("hit_stop_sec", 0.0))
					if stop_sec2 > 0.0:
						_anim_hit_stop_timer = maxf(_anim_hit_stop_timer, stop_sec2)

	# Staggered projectile release (e.g. Astral Grimoire fires star #1 on f1, star #2 60ms later on f2)
	if _anim_data.stagger_shot_frames.size() > 0:
		for s_idx in _anim_data.stagger_shot_frames.size():
			if _anim_data.stagger_shot_frames[s_idx] == f_idx:
				last_attack_hit_frame = f_idx
				var dmg_mult_s: float = float(_anim_step_cfg.get("damage_mult", 1.0))
				var bolt_scale_s: float = float(_anim_step_cfg.get("bolt_scale_mult", 1.0))
				_spawn_staggered_single_projectile(_anim_cast_dir, s_idx, _anim_data.stagger_shot_frames.size(), dmg_mult_s, bolt_scale_s)
				if player.has_method(&"pulse_skill_muzzle_flash"):
					player.call(&"pulse_skill_muzzle_flash", 0.10)
				break


func _tick_body_anim(delta: float) -> void:
	if _anim_hit_stop_timer > 0.0:
		_anim_hit_stop_timer = maxf(0.0, _anim_hit_stop_timer - delta)
		if player.has_method(&"set_basic_attack_motion"):
			player.call(&"set_basic_attack_motion", 0.0, Vector3.ZERO)
		return

	if _anim_step_in_timer > 0.0:
		_anim_step_in_timer = maxf(0.0, _anim_step_in_timer - delta)
		if player.has_method(&"set_basic_attack_motion"):
			player.call(&"set_basic_attack_motion", _anim_move_mult, _anim_step_in_vel if _anim_step_in_timer > 0.0 else Vector3.ZERO)
	elif player.has_method(&"set_basic_attack_motion"):
		player.call(&"set_basic_attack_motion", _anim_move_mult, Vector3.ZERO)

	_anim_frame_timer -= delta
	var safety: int = 0
	while _anim_active and _anim_frame_timer <= 0.0 and safety < 4:
		safety += 1
		var next_f: int = _anim_frame + 1
		if next_f > _anim_end_frame:
			_finish_body_anim()
			return
		var carry: float = _anim_frame_timer
		_anim_frame = next_f
		_enter_body_anim_frame(next_f)
		if _anim_hit_stop_timer > 0.0:
			break
		_anim_frame_timer += carry


func _finish_body_anim() -> void:
	_anim_active = false
	_anim_step_in_timer = 0.0
	_anim_step_in_vel = Vector3.ZERO
	_anim_move_mult = 1.0
	if player != null and player.has_method(&"end_basic_attack_override"):
		player.call(&"end_basic_attack_override")
	if _anim_data != null and _anim_data.steps.size() > 1:
		_combo_window_timer = _anim_data.combo_window_sec


func _start_overlay_timed_attack() -> void:
	var aim_dir: Vector3 = Vector3.RIGHT
	if player.has_method(&"get_aim_direction_3d"):
		aim_dir = player.call(&"get_aim_direction_3d")
	var flat_aim := Vector3(aim_dir.x, 0.0, aim_dir.z)
	_pending_overlay_aim = flat_aim.normalized() if flat_aim.length_squared() > 0.001 else Vector3.RIGHT
	_pending_overlay_wpn_id = weapon_data.id if weapon_data != null else &"ofuda_barrage"
	_pending_overlay_timer = float(WEAPON_OVERLAY_HIT_DELAY.get(_pending_overlay_wpn_id, 0.08))
	_pending_overlay_total_timer = maxf(_pending_overlay_timer + 0.14, 0.24)
	_pending_overlay_fired = false
	_pending_overlay_active = true
	_idle_since_attack_sec = 0.0
	last_attack_kind = "overlay_timed"
	last_attack_was_sheath_draw = false
	last_attack_step = 0

	var move_mult: float = float(WEAPON_MOVE_SPEED_MULT.get(_pending_overlay_wpn_id, 0.85))
	if player.has_method(&"set_basic_attack_motion"):
		player.call(&"set_basic_attack_motion", move_mult, Vector3.ZERO)
	if player.has_method(&"on_weapon_fired"):
		player.call(&"on_weapon_fired", _pending_overlay_aim, _pending_overlay_wpn_id)


func _tick_overlay_attack(delta: float) -> void:
	_pending_overlay_total_timer -= delta
	if not _pending_overlay_fired:
		_pending_overlay_timer -= delta
		if _pending_overlay_timer <= 0.0:
			_pending_overlay_fired = true
			last_attack_hit_frame = 1 if _pending_overlay_wpn_id in [&"ofuda_barrage", &"astral_grimoire"] else 2
			# Refresh aim direction right on spawn frame so aiming stays crisp
			var live_aim: Vector3 = _pending_overlay_aim
			if player.has_method(&"get_aim_direction_3d"):
				var a: Vector3 = player.call(&"get_aim_direction_3d")
				var f := Vector3(a.x, 0.0, a.z)
				if f.length_squared() > 0.001:
					live_aim = f.normalized()
			var step_d: float = float(WEAPON_OVERLAY_STEP_DIST.get(_pending_overlay_wpn_id, 0.0))
			var move_mult: float = float(WEAPON_MOVE_SPEED_MULT.get(_pending_overlay_wpn_id, 0.85))
			if absf(step_d) > 0.01 and player.has_method(&"set_basic_attack_motion"):
				player.call(&"set_basic_attack_motion", move_mult, live_aim * (step_d / 0.08))
			_spawn_weapon_projectiles(live_aim, 1.0, 1.0)
	elif _pending_overlay_total_timer <= 0.06:
		var move_mult2: float = float(WEAPON_MOVE_SPEED_MULT.get(_pending_overlay_wpn_id, 0.85))
		if player.has_method(&"set_basic_attack_motion"):
			player.call(&"set_basic_attack_motion", move_mult2, Vector3.ZERO)

	if _pending_overlay_total_timer <= 0.0:
		_pending_overlay_active = false
		if player.has_method(&"set_basic_attack_motion"):
			player.call(&"set_basic_attack_motion", 1.0, Vector3.ZERO)


func _get_effective_cooldown() -> float:
	var base_cd: float = weapon_data.base_cooldown if weapon_data else 0.58
	match level:
		1, 2:
			return base_cd
		3, 4:
			return base_cd * 0.86
		_:
			return base_cd * 0.72


func _get_level_dmg_scale() -> float:
	match level:
		1: return 1.0
		2: return 1.2
		3: return 1.25
		4: return 1.5
		_: return 1.75


func _get_bullet_speed(weapon_id: StringName) -> float:
	match weapon_id:
		&"ofuda_barrage":
			return 22.0
		&"katana_iaido":
			return 20.5
		&"royal_sword":
			return 16.5
		&"astral_grimoire":
			return 21.5
		&"spirit_lanterns":
			return 19.5
		&"eclipse_slash":
			return 17.5
		_:
			var raw_speed: float = weapon_data.base_speed if weapon_data else 540.0
			return maxf(raw_speed * SPEED_SCALE, 18.0)


func fire_basic_ofuda() -> void:
	# Kept public for backwards compatibility; routes cleanly through trigger_basic_attack()
	trigger_basic_attack()


func _spawn_staggered_single_projectile(aim_dir: Vector3, wave_idx: int, total_waves: int, step_dmg_mult: float = 1.0, bolt_scale_mult: float = 1.0) -> void:
	# Preserves EXACT total projectile count & damage of weapon (e.g. Astral Grimoire Lv.1 = 2 stars total: 1 on f1, 1 on f2 +60ms)
	var total_count: int = 1
	var pierce: int = 1
	var dmg_scale: float = _get_level_dmg_scale()
	match level:
		1:
			total_count = 1; pierce = 1
		2:
			total_count = 2; pierce = 1
		3:
			total_count = 2; pierce = 2
		4:
			total_count = 3; pierce = 2
		_:
			total_count = 4; pierce = 3
	var weapon_id: StringName = weapon_data.id if weapon_data != null else &"astral_grimoire"
	if weapon_id == &"astral_grimoire":
		total_count += 1
	var waves: int = maxi(1, total_waves)
	# Distribute total_count evenly across staggered waves (e.g. 2 -> [1, 1]; 3 -> [2, 1])
	var wave_count: int = total_count / waves + (1 if wave_idx < (total_count % waves) else 0)
	if wave_count <= 0:
		return
	if wave_idx == 0:
		last_attack_projectile_count = 0
	last_attack_projectile_count += wave_count

	var base_dmg: float = (weapon_data.base_damage if weapon_data else 16.0) * dmg_scale * step_dmg_mult
	var speed: float = _get_bullet_speed(weapon_id)
	var dmg_mult: float = float(player.call(&"get_damage_multiplier"))
	var crit_chance: float = float(player.call(&"get_crit_chance"))
	var crit_mult: float = float(player.call(&"get_crit_multiplier"))
	var spawn_origin: Vector3 = player.global_position + Vector3(0.0, 0.72, 0.0) + aim_dir * 0.65
	if player.has_method(&"get_muzzle_world_position"):
		spawn_origin = player.call(&"get_muzzle_world_position")

	var wave_offset_ang: float = deg_to_rad(-4.5 if (wave_idx % 2 == 0) else 4.5)
	var spread_step: float = deg_to_rad(8.0)
	var start_angle: float = wave_offset_ang - spread_step * float(wave_count - 1) * 0.5
	for i in wave_count:
		var angle: float = start_angle + spread_step * float(i)
		var dir: Vector3 = aim_dir.rotated(Vector3.UP, angle)
		var bolt := PoolManager.acquire(BOLT_SCENE, projectile_parent) as Node3D
		if bolt == null:
			continue
		var is_crit: bool = randf() < crit_chance
		var dmg: float = base_dmg * dmg_mult * (crit_mult if is_crit else 1.0)
		bolt.global_position = spawn_origin + dir * 0.12
		bolt.call(&"launch", dir, speed, dmg, is_crit, pierce, weapon_id, bolt_scale_mult)


func _spawn_weapon_projectiles(aim_dir: Vector3, step_dmg_mult: float = 1.0, bolt_scale_mult: float = 1.0, extra_count: int = 0, split_count: int = 0) -> void:
	var count: int = 1
	var pierce: int = 1
	var dmg_scale: float = _get_level_dmg_scale()
	match level:
		1:
			count = 1
			pierce = 1
		2:
			count = 2
			pierce = 1
		3:
			count = 2
			pierce = 2
		4:
			count = 3
			pierce = 2
		_:
			count = 4
			pierce = 3
	count += maxi(0, extra_count)

	var split_div: float = 1.0
	if split_count > 1:
		count *= split_count
		split_div = float(split_count)

	var base_dmg: float = ((weapon_data.base_damage if weapon_data else 19.0) * dmg_scale * step_dmg_mult) / split_div
	var weapon_id: StringName = weapon_data.id if weapon_data != null else &"ofuda_barrage"
	# Balance of all other weapons intentionally preserved
	if weapon_id == &"royal_sword" or weapon_id == &"katana_iaido":
		pierce += 2
	elif weapon_id == &"astral_grimoire":
		count += 1
	last_attack_projectile_count = count
	var speed: float = _get_bullet_speed(weapon_id)
	var dmg_mult: float = float(player.call(&"get_damage_multiplier"))
	var crit_chance: float = float(player.call(&"get_crit_chance"))
	var crit_mult: float = float(player.call(&"get_crit_multiplier"))

	var spread_step: float = deg_to_rad(14.0 if weapon_id == &"royal_sword" else (11.0 if weapon_id == &"katana_iaido" else (16.0 if weapon_id == &"spirit_lanterns" else (7.0 if weapon_id == &"ofuda_barrage" else 10.0))))
	var start_angle: float = -spread_step * float(count - 1) * 0.5

	var spawn_origin: Vector3 = player.global_position + Vector3(0.0, 0.72, 0.0) + aim_dir * 0.65
	if player.has_method(&"get_muzzle_world_position"):
		spawn_origin = player.call(&"get_muzzle_world_position")

	for i in count:
		var angle: float = start_angle + spread_step * float(i)
		var dir: Vector3 = aim_dir.rotated(Vector3.UP, angle)
		var bolt := PoolManager.acquire(BOLT_SCENE, projectile_parent) as Node3D
		if bolt == null:
			continue
		var is_crit: bool = randf() < crit_chance
		var dmg: float = base_dmg * dmg_mult * (crit_mult if is_crit else 1.0)
		bolt.global_position = spawn_origin + dir * 0.12
		bolt.call(&"launch", dir, speed, dmg, is_crit, pierce, weapon_id, bolt_scale_mult)
