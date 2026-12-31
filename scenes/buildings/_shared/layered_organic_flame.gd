class_name LayeredOrganicFlame
extends Node3D

const PROP_DIR := "res://assets/buildings/props/"

var flame_width: float = 0.85
var flame_height: float = 0.56
var ember_width: float = 0.80
var show_logs: bool = true
var linked_light: OmniLight3D = null
var base_light_energy: float = 1.85
var energy_variance: float = 0.16

var _layers: Array[Dictionary] = []
var _sparks: Array[Dictionary] = []
var _time: float = 0.0
var _tex_cache: Dictionary = {}


func configure(
	p_flame_width: float,
	p_flame_height: float,
	p_ember_width: float,
	p_show_logs: bool = true,
	p_light: OmniLight3D = null,
	p_base_energy: float = 1.85
) -> void:
	flame_width = p_flame_width
	flame_height = p_flame_height
	ember_width = p_ember_width
	show_logs = p_show_logs
	linked_light = p_light
	base_light_energy = p_base_energy


func _ready() -> void:
	_build_flame_assembly()
	# Skip per-frame animation work when the flame is outside the camera frustum.
	var vis := VisibleOnScreenNotifier3D.new()
	vis.name = "VisibilityNotifier"
	vis.aabb = AABB(
		Vector3(-flame_width * 0.7, -0.2, -0.5),
		Vector3(flame_width * 1.4, flame_height * 1.6 + 0.4, 1.0)
	)
	vis.screen_entered.connect(func() -> void: set_process(true))
	vis.screen_exited.connect(func() -> void: set_process(false))
	add_child(vis)


func _process(delta: float) -> void:
	_time += delta
	for entry in _layers:
		var sp := entry["node"] as AnimatedSprite3D
		var base_scale: Vector3 = entry["base_scale"] as Vector3
		var base_pos: Vector3 = entry["base_pos"] as Vector3
		var ph: float = float(entry["phase"])
		var sx: float = 1.0 + 0.06 * sin(_time * 6.2 + ph) + 0.03 * cos(_time * 11.4 + ph * 1.4)
		var sy: float = 1.0 + 0.08 * sin(_time * 7.8 + ph * 1.2) + 0.04 * cos(_time * 13.1 + ph)
		sp.scale = Vector3(base_scale.x * sx, base_scale.y * sy, base_scale.z)
		sp.position.x = base_pos.x + 0.014 * sin(_time * 5.1 + ph)

	for sk in _sparks:
		var mi := sk["node"] as MeshInstance3D
		var bx: float = float(sk["bx"])
		var bz: float = float(sk["bz"])
		var ph: float = float(sk["phase"])
		var speed: float = float(sk["speed"])
		var cycle: float = fmod(_time * speed + ph, 1.0)
		mi.position.x = bx + sin(_time * 4.5 + ph * 6.0) * (flame_width * 0.08)
		mi.position.y = flame_height * (0.28 + cycle * 0.78)
		mi.position.z = bz
		var sc: float = maxf(0.15, sin(cycle * PI))
		mi.scale = Vector3.ONE * sc

	if linked_light != null:
		linked_light.light_energy = base_light_energy + energy_variance * (
			0.65 * sin(_time * 7.3) + 0.35 * cos(_time * 13.7 + 0.8)
		)


func _load_tex(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path] as Texture2D
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	if tex == null or tex.get_width() < 16:
		var abs_path: String = ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(abs_path):
			var img := Image.load_from_file(abs_path)
			if img != null and not img.is_empty():
				tex = ImageTexture.create_from_image(img)
	_tex_cache[path] = tex
	return tex


func _build_flame_assembly() -> void:
	# 1. Pixel-art glowing ember bed sprite (never a solid red rectangle)
	var ember_tex := _load_tex(PROP_DIR + "flame_ember_bed.png")
	if ember_tex != null:
		var emb := Sprite3D.new()
		emb.name = "EmberBedSprite"
		emb.texture = ember_tex
		emb.pixel_size = (ember_width * 0.45) / float(maxi(1, ember_tex.get_height()))
		emb.position = Vector3(0.0, 0.04, 0.03)
		emb.shaded = false
		emb.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		emb.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		emb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(emb)

	# 2. Optional crossed charred hearth logs resting on embers
	if show_logs:
		var wood_tex := _load_tex("res://assets/buildings/textures/wood_dark_beams.png")
		var char_mat := BuildingStandards.make_nearest_material(
			wood_tex, null, Color(0.24, 0.16, 0.13, 1.0), Vector2(1.0, 1.0), 0.94
		)
		var log_len: float = clampf(ember_width * 0.68, 0.36, 0.78)
		var log_r: float = clampf(ember_width * 0.085, 0.045, 0.095)
		var log_specs: Array[Dictionary] = [
			{"pos": Vector3(-log_len * 0.22, log_r * 0.95, 0.04), "rot": Vector3(8.0, 16.0, 82.0)},
			{"pos": Vector3(log_len * 0.22, log_r * 1.05, 0.05), "rot": Vector3(-6.0, -18.0, -80.0)},
		]
		for ls in log_specs:
			var cyl := CylinderMesh.new()
			cyl.top_radius = log_r
			cyl.bottom_radius = log_r * 1.05
			cyl.height = log_len
			cyl.radial_segments = 10
			var mi := MeshInstance3D.new()
			mi.mesh = cyl
			mi.material_override = char_mat
			mi.position = ls["pos"] as Vector3
			mi.rotation_degrees = ls["rot"] as Vector3
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)

	# 3. Three layered animated organic flame tongue strips (outer -> mid -> core)
	var layer_specs: Array[Dictionary] = [
		{"file": "flame_organic_outer.png", "w_mul": 1.00, "h_mul": 1.00, "z": 0.02, "fps": 7.5, "start": 0, "phase": 0.0},
		{"file": "flame_organic_mid.png", "w_mul": 0.84, "h_mul": 0.88, "z": 0.065, "fps": 9.2, "start": 1, "phase": 1.9},
		{"file": "flame_organic_core.png", "w_mul": 0.68, "h_mul": 0.76, "z": 0.105, "fps": 10.8, "start": 2, "phase": 3.7},
	]
	for spec in layer_specs:
		var tex := _load_tex(PROP_DIR + str(spec["file"]))
		if tex == null:
			continue
		var fw: int = maxi(1, tex.get_width() / 4)
		var fh: int = maxi(1, tex.get_height())
		var sf := SpriteFrames.new()
		sf.add_animation(&"burn")
		sf.set_animation_loop(&"burn", true)
		sf.set_animation_speed(&"burn", float(spec["fps"]))
		for i in range(4):
			var idx: int = (i + int(spec["start"])) % 4
			var atlas := AtlasTexture.new()
			atlas.atlas = tex
			atlas.region = Rect2(idx * fw, 0, fw, fh)
			sf.add_frame(&"burn", atlas)

		var sp := AnimatedSprite3D.new()
		sp.sprite_frames = sf
		sp.shaded = false
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var px_sz_y: float = (flame_height * float(spec["h_mul"])) / float(fh)
		var px_sz_x: float = (flame_width * float(spec["w_mul"])) / float(fw)
		sp.pixel_size = 1.0
		var b_scale := Vector3(px_sz_x, px_sz_y, 1.0)
		var b_pos := Vector3(0.0, (flame_height * float(spec["h_mul"])) * 0.44 + 0.03, float(spec["z"]))
		sp.scale = b_scale
		sp.position = b_pos
		sp.play(&"burn")
		add_child(sp)
		_layers.append({"node": sp, "base_scale": b_scale, "base_pos": b_pos, "phase": float(spec["phase"])})

	# 4. Five gentle rising warm ember sparks above flame tips
	var spark_mat := StandardMaterial3D.new()
	spark_mat.albedo_color = Color(1.0, 0.72, 0.24, 1.0)
	spark_mat.emission_enabled = true
	spark_mat.emission = Color(1.0, 0.62, 0.16, 1.0)
	spark_mat.emission_energy_multiplier = 1.1
	spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var qm := QuadMesh.new()
	qm.size = Vector2(0.032, 0.032)

	for si in range(5):
		var mi := MeshInstance3D.new()
		mi.mesh = qm
		mi.material_override = spark_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var bx: float = (float(si) - 2.0) * (flame_width * 0.15)
		var bz: float = 0.08 + float(si % 2) * 0.04
		mi.position = Vector3(bx, flame_height * 0.4, bz)
		add_child(mi)
		_sparks.append({
			"node": mi,
			"bx": bx,
			"bz": bz,
			"phase": float(si) * 0.21,
			"speed": 0.48 + float(si % 3) * 0.14,
		})
