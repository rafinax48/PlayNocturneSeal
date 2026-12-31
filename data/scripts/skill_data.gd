class_name SkillData
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var weapon_id: StringName = &"*"
@export var slot_index: int = 0
@export var cooldown: float = 4.0
@export var accent_color: Color = Color(0.45, 0.90, 1.0, 1.0)
@export var icon_kind: StringName = &"dash_slash"
@export var is_temporary: bool = false
@export var supported_mcs: PackedStringArray = PackedStringArray(["male"])

@export var pose_id: StringName = &""
@export var grid_cols: int = 4
@export var grid_rows: int = 4
@export var frame_count: int = 16
@export var omni_directional_sheet: bool = false
@export var fallback_anim_prefix: StringName = &"walk_"
@export var fallback_frame_indices: PackedInt32Array = PackedInt32Array()

@export var frame_durations: PackedFloat32Array = PackedFloat32Array()
@export var weapon_frame_map: PackedInt32Array = PackedInt32Array()
@export var skill_weapon_sheet_male: String = ""
@export var skill_weapon_sheet_female: String = ""
@export var skill_weapon_grip_px: Vector2 = Vector2(20.0, 26.0)
@export var weapon_anchors_male: Array[Vector3] = []
@export var weapon_anchors_female: Array[Vector3] = []
@export var weapon_anchors_male_left: Array[Vector3] = []
@export var weapon_anchors_female_left: Array[Vector3] = []
@export var weapon_rot_deg_offsets: PackedFloat32Array = PackedFloat32Array()
@export var weapon_rot_deg_offsets_left: PackedFloat32Array = PackedFloat32Array()
@export var timeline_events: Array[Dictionary] = []


func get_frame_duration(frame_idx: int) -> float:
	if frame_idx >= 0 and frame_idx < frame_durations.size():
		return maxf(0.015, frame_durations[frame_idx])
	return 0.05


func get_mapped_weapon_frame(frame_idx: int, total_wpn_frames: int) -> int:
	if total_wpn_frames <= 0:
		return 0
	var raw_idx: int = frame_idx
	if frame_idx >= 0 and frame_idx < weapon_frame_map.size():
		raw_idx = weapon_frame_map[frame_idx]
	if raw_idx >= total_wpn_frames:
		var max_src: int = maxi(1, frame_count - 1)
		raw_idx = roundi(float(raw_idx) * float(total_wpn_frames - 1) / float(max_src))
	return clampi(raw_idx, 0, total_wpn_frames - 1)


func is_available_for_mc(is_male: bool) -> bool:
	if supported_mcs.is_empty():
		return true
	var key: String = "male" if is_male else "female"
	return supported_mcs.has(key)


func get_skill_weapon_sheet_path(is_male: bool) -> String:
	if is_male:
		return skill_weapon_sheet_male
	return skill_weapon_sheet_female


func get_weapon_rot_deg(frame_idx: int, is_left: bool = false) -> float:
	if is_left and frame_idx >= 0 and frame_idx < weapon_rot_deg_offsets_left.size():
		return weapon_rot_deg_offsets_left[frame_idx]
	if frame_idx >= 0 and frame_idx < weapon_rot_deg_offsets.size():
		return weapon_rot_deg_offsets[frame_idx]
	return 0.0


func get_custom_anchor(is_male: bool, frame_idx: int, is_left: bool = false) -> Dictionary:
	var arr: Array[Vector3] = []
	if is_left:
		arr = weapon_anchors_male_left if is_male else weapon_anchors_female_left
		if arr.is_empty():
			arr = weapon_anchors_male if is_male else weapon_anchors_female
	else:
		arr = weapon_anchors_male if is_male else weapon_anchors_female
	if frame_idx >= 0 and frame_idx < arr.size():
		return {"has": true, "pos": arr[frame_idx]}
	return {"has": false, "pos": Vector3.ZERO}
