extends Node2D

@export var camera: Camera2D

@onready var rect: ColorRect = $GroundRect


func _process(_delta: float) -> void:
	var vp_size := get_viewport_rect().size
	var cam_pos := camera.global_position if camera != null else Vector2.ZERO

	# Size slightly larger than viewport to absorb camera shake without showing edges
	var padded := vp_size + Vector2(128.0, 128.0)
	rect.size = padded
	rect.position = cam_pos - padded * 0.5

	if rect.material is ShaderMaterial:
		var mat := rect.material as ShaderMaterial
		mat.set_shader_parameter(&"world_offset", cam_pos)
		mat.set_shader_parameter(&"viewport_size", padded)
