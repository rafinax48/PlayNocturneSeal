extends Node3D

const TEX_DIR := "res://assets/buildings/textures/"
const CREST_PATH := "res://assets/buildings/props/crest_armory_shield.png"

# Fits exact armory lot: 5.8m wide (-2.90..+2.90) x 3.8m deep (0.0..-3.80), height <= 4.6m
const LOT_W := 5.80
const LOT_D := 3.80

var _tex_cache: Dictionary = {}
var _lantern_flames: Array[Dictionary] = []
var _time_accum: float = 0.0


func _ready() -> void:
	# Explicit label sits cleanly above shield+anvil crest and taller battlements (Tahap 13D-1)
	set_meta(&"door_label_y", 3.92)
	set_meta(&"door_label_z", -0.45)
	_build_exterior()


func _process(delta: float) -> void:
	_time_accum += delta
	for fl in _lantern_flames:
		var node := fl["node"] as Node3D
		var ph := float(fl["phase"])
		var s: float = 1.0 + 0.08 * sin(_time_accum * 7.2 + ph) + 0.04 * cos(_time_accum * 12.8 + ph)
		node.scale = Vector3(s, s * 1.1, s)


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


func _mat_tex(
	fname: String,
	surf_w: float,
	surf_h: float,
	tint: Color = Color.WHITE,
	roughness: float = 0.88,
	emission: Color = Color.BLACK,
	emission_energy: float = 0.0,
	one_to_one: bool = false
) -> StandardMaterial3D:
	var tex := _load_tex(TEX_DIR + fname)
	var uvs: Vector2 = Vector2.ONE if one_to_one else BuildingStandards.uv_scale_for_surface(surf_w, surf_h, 64.0)
	return BuildingStandards.make_nearest_material(tex, null, tint, uvs, roughness, emission_energy > 0.0, emission, emission_energy)


func _mat_solid(col: Color, roughness: float = 0.86, metallic: float = 0.0, emission_energy: float = 0.0, emission_col: Color = Color.BLACK) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = roughness
	m.metallic = metallic
	m.metallic_specular = 0.15 if metallic == 0.0 else 0.55
	if emission_energy > 0.0:
		m.emission_enabled = true
		m.emission = emission_col
		m.emission_energy_multiplier = emission_energy
	return m


func _build_exterior() -> void:
	# Tahap 13D-1: neutralized warm-gray weathered bastion stone (eliminating blue cast!)
	var wall_center := _mat_tex("stone_armory_ashlar.png", 3.0, 2.86, Color(1.36, 1.16, 0.94, 1.0), 0.88)
	var wall_tower := _mat_tex("stone_armory_ashlar.png", 1.48, 3.08, Color(1.40, 1.20, 0.96, 1.0), 0.88)
	var stone_trim := _mat_tex("stone_foundation_dark.png", 2.0, 0.45, Color(1.18, 1.08, 0.94, 1.0), 0.90)
	var roof_deck := _mat_tex("floor_armory_flagstone.png", 5.6, 3.5, Color(1.20, 1.08, 0.92, 1.0), 0.90)
	roof_deck.metallic_specular = 0.0
	var merlon_mat := _mat_tex("stone_armory_ashlar.png", 0.65, 0.72, Color(1.38, 1.18, 0.95, 1.0), 0.88)

	# Contrasting gunmetal-bronze iron door & brightened carved limestone arch frame (Tahap 13B-C)
	var arch_stone_mat := _mat_tex("stone_foundation_dark.png", 1.8, 0.8, Color(1.22, 1.18, 1.12, 1.0), 0.88)
	var iron_door_mat := _mat_tex("door_iron_studded.png", 1.46, 1.66, Color(1.32, 1.24, 1.14, 1.0), 0.54, Color.BLACK, 0.0, true)
	var bronze_band := _mat_solid(Color(0.72, 0.56, 0.30, 1.0), 0.42, 0.58)
	var banner_tex := _load_tex(TEX_DIR + "banner_armory_crimson.png")
	var banner_mat: Material
	var cloth_sh := load("res://assets/shaders/cloth_banner_sway.gdshader") as Shader
	if cloth_sh != null:
		var bsm := ShaderMaterial.new()
		bsm.shader = cloth_sh
		bsm.set_shader_parameter("albedo_tex", banner_tex)
		bsm.set_shader_parameter("albedo_tint", Color(0.92, 0.88, 0.86, 1.0))
		bsm.set_shader_parameter("alpha_scissor", 0.45)
		bsm.set_shader_parameter("sway_amp", 0.05)
		banner_mat = bsm
	else:
		var bm := StandardMaterial3D.new()
		bm.albedo_texture = banner_tex
		bm.albedo_color = Color(0.92, 0.88, 0.86, 1.0)
		bm.roughness = 0.96
		bm.metallic = 0.0
		bm.metallic_specular = 0.0
		bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		bm.alpha_scissor_threshold = 0.45
		bm.cull_mode = BaseMaterial3D.CULL_DISABLED
		bm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		banner_mat = bm

	var win_warm := _mat_tex("window_leaded_glass.png", 1.0, 1.0, Color(0.94, 0.76, 0.52, 1.0), 0.25, Color(0.95, 0.56, 0.18, 1.0), 0.44, true)
	var iron_mat := _mat_solid(Color(0.14, 0.15, 0.19, 1.0), 0.46, 0.72)
	var lantern_glow := _mat_solid(Color(0.96, 0.64, 0.22, 1.0), 0.24, 0.0, 0.92, Color(1.0, 0.58, 0.18, 1.0))

	# ---------------------------------------------------------
	# 1. MAIN FORTIFIED BASTION KEEP BODY & FLANKING CORNER TOWERS
	# ---------------------------------------------------------
	var center_w: float = 2.92
	var center_h: float = 2.84
	var center_d: float = 3.45
	var center_cz: float = -center_d * 0.5 - 0.12

	# Center recessed keep block (front at z = -0.12)
	_add_box(Vector3(center_w, center_h, center_d), Vector3(0.0, center_h * 0.5, center_cz), wall_center)
	_add_box(Vector3(center_w + 0.16, 0.34, center_d + 0.14), Vector3(0.0, 0.17, center_cz), stone_trim)

	# Left & Right projecting bastion corner wings (x = -2.90..-1.42 and +1.42..+2.90, front flush at z = +0.06)
	var tw: float = 1.48
	var th: float = 3.06
	var td: float = 3.68
	var tcz: float = -td * 0.5 + 0.06
	for sx in [-1.0, 1.0]:
		var tx: float = sx * 2.16
		_add_box(Vector3(tw, th, td), Vector3(tx, th * 0.5, tcz), wall_tower)
		_add_box(Vector3(tw + 0.18, 0.38, td + 0.16), Vector3(tx, 0.19, tcz), stone_trim)
		# Outer stone corner buttress shoulder near street level
		_add_box(Vector3(0.24, 1.65, 1.15), Vector3(sx * 2.84, 0.82, -0.65), stone_trim)
		# Narrow iron-barred embrasure window glowing warm amber
		_build_embrasure_window(Vector3(tx, 1.24, 0.07), Vector2(0.42, 0.92), stone_trim, iron_mat, win_warm)

	# ---------------------------------------------------------
	# 2. FLAT CRENELLATED BATTLEMENT ROOF (ATAP DATAR BERGERIGI — NO GABLE!)
	# ---------------------------------------------------------
	# Flat inner rooftop deck
	_add_box(Vector3(LOT_W - 0.18, 0.16, LOT_D - 0.28), Vector3(0.0, center_h - 0.02, -LOT_D * 0.5), roof_deck)

	# Tahap 13D-1: taller bold fortress merlons (gerigi benteng lebih tegas!)
	# Center bay continuous parapet coping + 3 taller merlons (x = -0.92, 0.0, +0.92)
	_add_box(Vector3(center_w + 0.12, 0.16, 0.32), Vector3(0.0, center_h + 0.08, -0.10), stone_trim)
	for mx in [-0.92, 0.0, 0.92]:
		_add_box(Vector3(0.54, 0.68, 0.28), Vector3(mx, center_h + 0.50, -0.10), merlon_mat)
		_add_box(Vector3(0.60, 0.08, 0.34), Vector3(mx, center_h + 0.86, -0.10), stone_trim)

	# Left & Right Tower Front Parapets + 2 taller merlons per tower (y reaches 3.98m!)
	for sx in [-1.0, 1.0]:
		var tx: float = sx * 2.16
		_add_box(Vector3(tw + 0.12, 0.16, 0.32), Vector3(tx, th + 0.08, 0.04), stone_trim)
		for off_x in [-0.38, 0.38]:
			_add_box(Vector3(0.50, 0.72, 0.28), Vector3(tx + off_x, th + 0.52, 0.04), merlon_mat)
			_add_box(Vector3(0.56, 0.08, 0.34), Vector3(tx + off_x, th + 0.90, 0.04), stone_trim)

	# Side & Back Parapet Battlements (matched taller silhouette!)
	var rear_par_y: float = th + 0.08
	_add_box(Vector3(LOT_W + 0.08, 0.28, 0.32), Vector3(0.0, rear_par_y, -LOT_D + 0.18), stone_trim)
	for rx_i in range(6):
		var rx: float = -2.35 + float(rx_i) * 0.94
		_add_box(Vector3(0.52, 0.64, 0.28), Vector3(rx, rear_par_y + 0.46, -LOT_D + 0.18), merlon_mat)
		_add_box(Vector3(0.58, 0.08, 0.34), Vector3(rx, rear_par_y + 0.80, -LOT_D + 0.18), stone_trim)

	for sx in [-1.0, 1.0]:
		var ex: float = sx * (LOT_W * 0.5 - 0.12)
		_add_box(Vector3(0.28, 0.22, td - 0.24), Vector3(ex, th + 0.04, tcz), stone_trim)
		for sz_i in range(3):
			var sz: float = -0.82 - float(sz_i) * 1.05
			_add_box(Vector3(0.26, 0.58, 0.52), Vector3(ex, th + 0.44, sz), merlon_mat)

	# ---------------------------------------------------------
	# 3. RECESSED ARCHWAY + STUDDED HEAVY IRON DOOR (aligned to DoorAnchor x = 0.0, high contrast vs bastion stone)
	# ---------------------------------------------------------
	_add_box(Vector3(1.94, 0.09, 0.40), Vector3(0.0, 0.045, 0.04), arch_stone_mat)
	# Stepped carved light-ashlar arch jambs & lintel arch surround separating door from dark wall
	_add_box(Vector3(0.26, 1.74, 0.28), Vector3(-0.83, 0.87, -0.04), arch_stone_mat)
	_add_box(Vector3(0.26, 1.74, 0.28), Vector3(0.83, 0.87, -0.04), arch_stone_mat)
	_add_box(Vector3(1.94, 0.24, 0.30), Vector3(0.0, 1.81, -0.03), arch_stone_mat)
	_add_box(Vector3(1.36, 0.16, 0.28), Vector3(0.0, 1.99, -0.03), arch_stone_mat)

	# Studded Hammered Steel-Iron Double Doors with bronze straps & ring pulls
	var door_quad := QuadMesh.new()
	door_quad.size = Vector2(1.40, 1.68)
	var door_mi := MeshInstance3D.new()
	door_mi.mesh = door_quad
	door_mi.material_override = iron_door_mat
	door_mi.position = Vector3(0.0, 0.88, -0.08)
	door_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(door_mi)
	_add_box(Vector3(0.06, 1.66, 0.04), Vector3(0.0, 0.88, -0.07), iron_mat)
	for by in [0.44, 1.32]:
		_add_box(Vector3(1.36, 0.065, 0.035), Vector3(0.0, by, -0.06), bronze_band)
	for hx in [-0.20, 0.20]:
		_add_box(Vector3(0.11, 0.12, 0.05), Vector3(hx, 0.86, -0.05), bronze_band)

	# ---------------------------------------------------------
	# 4. SHIELD + ANVIL + SINGLE BATTLE-AXE CREST (ZERO CROSSED SWORDS!)
	#    + Flanking Banners + Wrought-Iron Wall Lanterns
	# ---------------------------------------------------------
	var crest_tex := _load_tex(CREST_PATH)
	if crest_tex != null:
		var sp := Sprite3D.new()
		sp.name = "ArmoryExteriorCrest"
		sp.texture = crest_tex
		sp.pixel_size = 0.78 / float(maxi(1, crest_tex.get_height()))
		sp.position = Vector3(0.0, 2.46, 0.02)
		sp.shaded = false
		sp.modulate = Color(0.92, 0.93, 0.96, 1.0)
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		add_child(sp)

	for sx in [-1.0, 1.0]:
		# Crimson & gold royal pennants — asymmetric height & subtle wind tilt on right pennant (Tahap 15A anti-slop!)
		var py_off: float = 0.0 if sx < 0.0 else -0.09
		_add_box(Vector3(0.50, 0.05, 0.06), Vector3(sx * 1.08, 2.48 + py_off, -0.04), iron_mat, Vector3(0.0, 0.0, -3.5 if sx > 0.0 else 0.0))
		var b_quad := QuadMesh.new()
		b_quad.size = Vector2(0.42, 0.90)
		var b_mi := MeshInstance3D.new()
		b_mi.mesh = b_quad
		b_mi.material_override = banner_mat
		b_mi.position = Vector3(sx * 1.08, 2.00 + py_off, -0.03)
		if sx > 0.0:
			b_mi.rotation_degrees = Vector3(0.0, 0.0, -3.5)
		b_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(b_mi)

		# Wrought-iron wall lanterns flanking the studded door + subtle warm additive wash (ZERO OmniLight3D)
		_build_wall_lantern(Vector3(sx * 1.12, 1.24 + (0.04 if sx < 0.0 else -0.03), 0.02), iron_mat, lantern_glow, sx * 1.3)
		_add_additive_glow(Vector3(sx * 1.12, 1.24, 0.14), Vector2(1.95, 1.95), Color(1.0, 0.78, 0.44, 0.28))
	_add_additive_glow(Vector3(0.0, 1.35, 0.12), Vector2(4.40, 2.75), Color(1.0, 0.82, 0.54, 0.22))

	# Tahap 15A Anti-Slop: bastion rain/soot streaks (reuses darkened stone/iron mats -> 0 extra DC!), corner moss & repair brace
	var moss_patch := _mat_solid(Color(0.15, 0.22, 0.14, 1.0), 0.96)
	# Subtle darkened stone rain/soot patches under left bastion merlon gap & right parapet
	_add_box(Vector3(0.30, 0.62, 0.015), Vector3(-2.16, 2.52, 0.075), stone_trim, Vector3(0.0, 0.0, 2.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.22, 0.32, 0.015), Vector3(1.88, 2.12, 0.075), stone_trim, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	# Subtle moss cluster & weathered iron repair brace tucked at corner buttresses
	_add_box(Vector3(0.24, 0.14, 0.08), Vector3(-2.68, 0.14, 0.11), moss_patch, Vector3(0.0, 8.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.14, 0.10, 0.08), Vector3(-2.52, 0.22, 0.11), moss_patch, Vector3(0.0, -6.0, 4.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.28, 0.06, 0.06), Vector3(2.44, 0.72, 0.10), iron_mat, Vector3(0.0, 0.0, -5.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	# Scuffed threshold wear marks from weapon crates dragged through door
	_add_box(Vector3(0.56, 0.014, 0.16), Vector3(-0.34, 0.096, 0.12), iron_mat, Vector3(0.0, 9.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# ---------------------------------------------------------
	# 5. FULL-LOT PHYSICS COLLIDER (5.8m x 3.8m)
	# ---------------------------------------------------------
	var body := StaticBody3D.new()
	body.name = "ArmoryExteriorCollider"
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(LOT_W, 3.9, LOT_D)
	cs.shape = shape
	cs.position = Vector3(0.0, 1.95, -LOT_D * 0.5)
	body.add_child(cs)
	add_child(body)


func _build_embrasure_window(pos: Vector3, sz: Vector2, frame_mat: Material, iron_mat: Material, win_mat: Material) -> void:
	_add_box(Vector3(sz.x, sz.y, 0.03), pos, win_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.10, sz.y + 0.14, 0.12), pos + Vector3(-sz.x * 0.5 - 0.04, 0.0, 0.03), frame_mat)
	_add_box(Vector3(0.10, sz.y + 0.14, 0.12), pos + Vector3(sz.x * 0.5 + 0.04, 0.0, 0.03), frame_mat)
	_add_box(Vector3(sz.x + 0.22, 0.12, 0.14), pos + Vector3(0.0, sz.y * 0.5 + 0.05, 0.04), frame_mat)
	_add_box(Vector3(sz.x + 0.26, 0.12, 0.16), pos + Vector3(0.0, -sz.y * 0.5 - 0.05, 0.05), frame_mat)
	for bx in [-0.11, 0.0, 0.11]:
		_add_box(Vector3(0.035, sz.y, 0.04), pos + Vector3(bx, 0.0, 0.03), iron_mat)
	_add_box(Vector3(sz.x, 0.035, 0.04), pos + Vector3(0.0, 0.0, 0.03), iron_mat)


func _build_wall_lantern(pos: Vector3, iron_mat: Material, glow_mat: Material, phase: float) -> void:
	_add_box(Vector3(0.05, 0.05, 0.18), pos + Vector3(0.0, 0.12, -0.05), iron_mat)
	_add_box(Vector3(0.20, 0.05, 0.20), pos + Vector3(0.0, 0.11, 0.02), iron_mat)
	_add_box(Vector3(0.12, 0.05, 0.12), pos + Vector3(0.0, 0.16, 0.02), iron_mat)
	var fl := _add_cylinder(0.058, 0.17, pos + Vector3(0.0, 0.0, 0.02), glow_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_lantern_flames.append({"node": fl, "phase": phase})
	_add_box(Vector3(0.16, 0.04, 0.16), pos + Vector3(0.0, -0.10, 0.02), iron_mat)


func _add_additive_glow(pos: Vector3, sz: Vector2, col: Color) -> void:
	var glow_tex := _load_tex("res://assets/textures/hd2d/soft_glow.png")
	if glow_tex == null:
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = glow_tex
	mat.albedo_color = col
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var q := QuadMesh.new()
	q.size = sz
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _add_box(size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, cast_mode: int = GeometryInstance3D.SHADOW_CASTING_SETTING_ON) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = cast_mode
	add_child(mi)
	return mi


func _add_cylinder(radius: float, height: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, cast_mode: int = GeometryInstance3D.SHADOW_CASTING_SETTING_ON) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = height
	cyl.radial_segments = 10
	mi.mesh = cyl
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = cast_mode
	add_child(mi)
	return mi
