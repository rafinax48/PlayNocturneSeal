extends Node3D

var _phase: int = 0
var _frames: int = 0
var _env: Environment
var _world_env: WorldEnvironment
var _cam: Camera3D
var _cam_attr: CameraAttributesPractical
var _img_dof_off: Image
var _img_dof_on: Image
var _img_glow_off: Image
var _img_glow_125: Image
var _img_glow_070: Image
var _cube_near: MeshInstance3D
var _cube_far: MeshInstance3D
var _cube_glow: MeshInstance3D


func _ready() -> void:
	print("RENDER_METHOD=", RenderingServer.get_current_rendering_method())

	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color(0.0, 0.0, 0.0, 1.0)
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.1, 0.1, 0.1, 1.0)
	_env.ambient_light_energy = 0.3

	_world_env = WorldEnvironment.new()
	_world_env.environment = _env
	add_child(_world_env)

	_cam_attr = CameraAttributesPractical.new()
	_cam_attr.dof_blur_near_enabled = true
	_cam_attr.dof_blur_near_distance = 3.0
	_cam_attr.dof_blur_near_transition = 2.0
	_cam_attr.dof_blur_far_enabled = true
	_cam_attr.dof_blur_far_distance = 6.0
	_cam_attr.dof_blur_far_transition = 2.0
	_cam_attr.dof_blur_amount = 0.8

	_cam = Camera3D.new()
	_cam.position = Vector3(0.0, 0.0, 5.0)
	_cam.current = true
	add_child(_cam)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-35.0, -25.0, 0.0)
	light.light_energy = 1.2
	add_child(light)

	var mat_near := StandardMaterial3D.new()
	mat_near.albedo_color = Color(0.9, 0.2, 0.2, 1.0)
	_cube_near = _make_cube(Vector3(-1.2, 0.0, 3.0), Vector3(1.2, 1.2, 1.2), mat_near)

	var mat_far := StandardMaterial3D.new()
	mat_far.albedo_color = Color(0.2, 0.8, 0.9, 1.0)
	_cube_far = _make_cube(Vector3(1.5, 0.0, -8.0), Vector3(2.2, 2.2, 2.2), mat_far)

	var mat_glow := StandardMaterial3D.new()
	mat_glow.albedo_color = Color(1.0, 0.9, 0.6, 1.0)
	mat_glow.emission_enabled = true
	mat_glow.emission = Color(1.0, 0.85, 0.45, 1.0)
	mat_glow.emission_energy_multiplier = 2.0
	_cube_glow = _make_cube(Vector3(0.0, 0.0, 0.0), Vector3(1.0, 1.0, 1.0), mat_glow)
	_cube_glow.visible = false


func _make_cube(pos: Vector3, sz: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = sz
	mi.mesh = box
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	return mi


func _process(_delta: float) -> void:
	_frames += 1
	if _frames < 6:
		return
	_frames = 0

	var vp_img: Image = get_viewport().get_texture().get_image()
	match _phase:
		0:
			_img_dof_off = vp_img
			_cam.attributes = _cam_attr
			_phase = 1
		1:
			_img_dof_on = vp_img
			_cam.attributes = null
			_cube_near.visible = false
			_cube_far.visible = false
			_cube_glow.visible = true
			_env.glow_enabled = false
			_phase = 2
		2:
			_img_glow_off = vp_img
			_env.glow_enabled = true
			_env.glow_hdr_threshold = 1.25
			_env.glow_intensity = 0.8
			_env.glow_bloom = 0.2
			_phase = 3
		3:
			_img_glow_125 = vp_img
			_env.glow_hdr_threshold = 0.70
			_phase = 4
		4:
			_img_glow_070 = vp_img
			_report_and_quit()


func _report_and_quit() -> void:
	var dof_diffs := _compare_images(_img_dof_off, _img_dof_on)
	print("DOF_MAX_PIXEL_DIFF=", dof_diffs.x, " DOF_MEAN_DIFF=", dof_diffs.y)
	print("HALO_NO_GLOW=", _sample_halo(_img_glow_off))
	print("HALO_THRESH_125=", _sample_halo(_img_glow_125))
	print("HALO_THRESH_070=", _sample_halo(_img_glow_070))
	get_tree().quit(0)


func _compare_images(a: Image, b: Image) -> Vector2:
	if a == null or b == null:
		return Vector2(-1.0, -1.0)
	var w: int = mini(a.get_width(), b.get_width())
	var h: int = mini(a.get_height(), b.get_height())
	var max_d: float = 0.0
	var sum_d: float = 0.0
	var count: int = 0
	for y in range(0, h, 4):
		for x in range(0, w, 4):
			var ca: Color = a.get_pixel(x, y)
			var cb: Color = b.get_pixel(x, y)
			var d: float = absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b)
			max_d = maxf(max_d, d)
			sum_d += d
			count += 1
	return Vector2(max_d, sum_d / float(maxi(1, count)))


func _sample_halo(img: Image) -> Dictionary:
	if img == null:
		return {}
	var w: int = img.get_width()
	var h: int = img.get_height()
	var cx: int = w / 2
	var cy: int = h / 2
	var center_col: Color = img.get_pixel(cx, cy)
	var lit_px: int = 0
	var halo_px: int = 0
	var max_edge_luma: float = 0.0
	for x in range(0, w):
		var col: Color = img.get_pixel(x, cy)
		var luma: float = col.r * 0.299 + col.g * 0.587 + col.b * 0.114
		if luma >= 0.85:
			lit_px += 1
		elif luma > 0.015:
			halo_px += 1
			max_edge_luma = maxf(max_edge_luma, luma)
	return {
		"center_rgb": Vector3(center_col.r, center_col.g, center_col.b),
		"core_px": lit_px,
		"halo_px": halo_px,
		"max_halo_luma": max_edge_luma,
	}
