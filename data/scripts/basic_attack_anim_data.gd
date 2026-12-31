class_name BasicAttackAnimData
extends Resource

## Data-driven per-weapon basic attack animation, timing, movement scaling,
## combo chaining, and signature draw-slash specification.

@export var weapon_id: StringName = &""
@export var supported_mcs: PackedStringArray = PackedStringArray(["male"])
@export var require_pose_sheet_for_female: bool = true

@export_group("Body Pose Sheet (battle_v2)")
@export var pose_id: StringName = &""
@export var grid_cols: int = 8
@export var grid_rows: int = 1
@export var frame_count: int = 8
@export var omni_directional_sheet: bool = false
@export var frame_durations: PackedFloat32Array = PackedFloat32Array([0.05, 0.05, 0.08, 0.08, 0.05, 0.05, 0.08, 0.08])

@export_group("Weapon Overlay & Per-Frame Hand Anchors")
@export var skill_weapon_sheet_male: String = ""
@export var skill_weapon_sheet_female: String = ""
@export var skill_weapon_grip_px: Vector2 = Vector2(20.0, 26.0)
@export var weapon_frame_map: PackedInt32Array = PackedInt32Array()
@export var sheath_draw_weapon_frame_map: PackedInt32Array = PackedInt32Array()
@export var weapon_anchors_male: Array[Vector3] = []
@export var weapon_anchors_female: Array[Vector3] = []
@export var weapon_anchors_male_left: Array[Vector3] = []
@export var weapon_anchors_female_left: Array[Vector3] = []
@export var weapon_rot_deg_offsets: PackedFloat32Array = PackedFloat32Array()
@export var weapon_rot_deg_offsets_left: PackedFloat32Array = PackedFloat32Array()
@export var sheath_draw_rot_deg_offsets: PackedFloat32Array = PackedFloat32Array()
@export var sheath_draw_rot_deg_offsets_left: PackedFloat32Array = PackedFloat32Array()

@export_group("Combo, Movement & Signature Draw Slash")
@export var move_speed_mult: float = 0.55
@export var combo_window_sec: float = 0.50
@export var has_sheath_draw: bool = false
@export var sheath_idle_threshold_sec: float = 1.5
@export var burst_every_n_shots: int = 0
@export var burst_reset_idle_sec: float = 1.8
@export var burst_extra_projectiles: int = 1
@export var burst_hit_weapon_frame: int = -1
@export var stagger_shot_frames: PackedInt32Array = PackedInt32Array()
@export var split_projectiles_count: int = 0
## Each Dictionary step defines:
##   start_frame, end_frame, hit_frame, damage_mult, step_in_dist, step_in_dur,
##   move_speed_mult, hit_stop_sec, shake, vfx_style, vfx_scale, vfx_color,
##   melee_shape ("box"/"circle"), melee_length, melee_width, melee_offset,
##   melee_knockback, spawn_bolt (bool), bolt_scale_mult (float)
@export var steps: Array[Dictionary] = []
@export var sheath_draw_step_override: Dictionary = {}


func is_available_for_mc(is_male: bool) -> bool:
	if supported_mcs.is_empty():
		return true
	var key: String = "male" if is_male else "female"
	return supported_mcs.has(key)


func get_weapon_sheet_path(is_male: bool) -> String:
	return skill_weapon_sheet_male if is_male else skill_weapon_sheet_female


func get_frame_duration(frame_idx: int) -> float:
	if frame_idx >= 0 and frame_idx < frame_durations.size():
		return maxf(0.02, frame_durations[frame_idx])
	return 0.06


func get_mapped_weapon_frame(frame_idx: int, total_wpn_frames: int, is_sheath_draw: bool = false) -> int:
	var table: PackedInt32Array = sheath_draw_weapon_frame_map if (is_sheath_draw and sheath_draw_weapon_frame_map.size() > 0) else weapon_frame_map
	if frame_idx >= 0 and frame_idx < table.size():
		return clampi(table[frame_idx], 0, maxi(0, total_wpn_frames - 1))
	return clampi(frame_idx, 0, maxi(0, total_wpn_frames - 1))


func get_custom_anchor(is_male: bool, frame_idx: int, is_left: bool = false) -> Dictionary:
	var arr: Array[Vector3]
	if is_left:
		arr = weapon_anchors_male_left if is_male else weapon_anchors_female_left
		if arr.is_empty():
			arr = weapon_anchors_male if is_male else weapon_anchors_female
	else:
		arr = weapon_anchors_male if is_male else weapon_anchors_female
	if frame_idx >= 0 and frame_idx < arr.size():
		return {"has": true, "pos": arr[frame_idx]}
	return {"has": false, "pos": Vector3.ZERO}


func get_weapon_rot_deg(frame_idx: int, is_left: bool = false, is_sheath_draw: bool = false) -> float:
	var arr: PackedFloat32Array
	if is_sheath_draw:
		if is_left and sheath_draw_rot_deg_offsets_left.size() > 0:
			arr = sheath_draw_rot_deg_offsets_left
		elif (not is_left) and sheath_draw_rot_deg_offsets.size() > 0:
			arr = sheath_draw_rot_deg_offsets
	if arr.is_empty():
		if is_left and weapon_rot_deg_offsets_left.size() > 0:
			arr = weapon_rot_deg_offsets_left
		else:
			arr = weapon_rot_deg_offsets
	if frame_idx >= 0 and frame_idx < arr.size():
		return arr[frame_idx]
	return 0.0
