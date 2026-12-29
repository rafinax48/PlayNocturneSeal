extends Node3D

const TEX_DIR := "res://assets/buildings/textures/"
const CREST_PATH := "res://assets/buildings/props/sign_guild_crest.png"

const LOT_W := 6.2
const LOT_D := 4.6

var _tex_cache: Dictionary = {}


func _ready() -> void:
	# Explicit label in roof valley above twin-gable crest so door, porch & crossed-swords crest stay clear
	set_meta(&"door_label_y", 4.30)
	set_meta(&"door_label_z", -0.35)
	_build_exterior()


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


func _mat_box(fname: String, surf_w: float, surf_h: float, tint: Color = Color.WHITE, roughness: float = 0.86, emission: Color = Color.BLACK, emission_energy: float = 0.0, one_to_one: bool = false, explicit_uv: Vector2 = Vector2.ZERO) -> StandardMaterial3D:
	var tex := _load_tex(TEX_DIR + fname)
	var uvs: Vector2
	if explicit_uv != Vector2.ZERO:
		uvs = explicit_uv
	elif one_to_one:
		uvs = Vector2.ONE
	else:
		uvs = BuildingStandards.uv_scale_for_surface(surf_w, surf_h, 64.0)
	return BuildingStandards.make_nearest_material(tex, null, tint, uvs, roughness, emission_energy > 0.0, emission, emission_energy)


func _mat_solid(col: Color, roughness: float = 0.90, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = roughness
	m.metallic = metallic
	m.metallic_specular = 0.0 if metallic == 0.0 else 0.45
	return m


func _build_exterior() -> void:
	var stone_lower := _mat_box("stone_foundation_dark.png", LOT_W, 2.02, Color(0.76, 0.76, 0.80, 1.0))
	var stone_plinth := _mat_box("stone_foundation_dark.png", LOT_W + 0.3, 0.36, Color(0.68, 0.68, 0.74, 1.0))
	var plaster_upper := _mat_box("plaster_aged_cream.png", LOT_W, 1.44, Color(0.72, 0.69, 0.64, 1.0))
	var plaster_gable := _mat_box("plaster_aged_cream.png", 2.0, 1.6, Color(0.72, 0.69, 0.64, 1.0))
	var wood_beam := _mat_box("wood_dark_beams.png", 1.2, 1.8, Color(0.84, 0.80, 0.76, 1.0))
	var wood_trim := _mat_box("wood_dark_beams.png", 2.8, 0.4, Color(0.84, 0.80, 0.76, 1.0))
	# Tahap 13D-1: denser 32 px/m roof slate UV scales so individual shingles stay crisp & proportional
	var roof_main_mat := _mat_box("roof_slate_blue.png", 3.4, 3.4, Color(0.80, 0.82, 0.88, 1.0), 0.86, Color.BLACK, 0.0, false, Vector2(7.6, 3.8))
	var roof_gable_mat := _mat_box("roof_slate_blue.png", 2.2, 2.7, Color(0.80, 0.82, 0.88, 1.0), 0.86, Color.BLACK, 0.0, false, Vector2(3.6, 4.2))
	# Polesan 4 + Tahap 17D-5: clearer muted twilight purple banner cloth with gentle West->East wind sway (+0 DC!)
	var banner_mat: Material
	var cloth_sh := load("res://assets/shaders/cloth_banner_sway.gdshader") as Shader
	if cloth_sh != null:
		var bsm := ShaderMaterial.new()
		bsm.shader = cloth_sh
		bsm.set_shader_parameter("albedo_tex", _load_tex(TEX_DIR + "carpet_guild_purple.png"))
		bsm.set_shader_parameter("albedo_tint", Color(1.18, 1.10, 1.26, 1.0))
		bsm.set_shader_parameter("emission_col", Color(0.32, 0.22, 0.42, 1.0))
		bsm.set_shader_parameter("emission_energy", 0.14)
		bsm.set_shader_parameter("sway_amp", 0.048)
		banner_mat = bsm
	else:
		banner_mat = _mat_box("carpet_guild_purple.png", 0.46, 1.18, Color(1.18, 1.10, 1.26, 1.0), 0.92, Color(0.32, 0.22, 0.42, 1.0), 0.14, true)

	# 3 brightness tiers for leaded windows (Revision 5)
	var win_warm := _mat_box("window_leaded_glass.png", 1.0, 1.0, Color(0.90, 0.76, 0.54, 1.0), 0.25, Color(0.95, 0.58, 0.20, 1.0), 0.42, true)
	var win_dim := _mat_box("window_leaded_glass.png", 1.0, 1.0, Color(0.58, 0.48, 0.38, 1.0), 0.35, Color(0.85, 0.48, 0.16, 1.0), 0.16, true)
	var win_dark := _mat_box("window_leaded_glass.png", 1.0, 1.0, Color(0.18, 0.20, 0.26, 1.0), 0.32, Color.BLACK, 0.0, true)

	var iron_mat := StandardMaterial3D.new()
	iron_mat.albedo_color = Color(0.12, 0.12, 0.16, 1.0)
	iron_mat.metallic = 0.65
	iron_mat.roughness = 0.48

	var brass_mat := StandardMaterial3D.new()
	brass_mat.albedo_color = Color(0.76, 0.60, 0.28, 1.0)
	brass_mat.metallic = 0.55
	brass_mat.roughness = 0.38

	var glass_warm := StandardMaterial3D.new()
	glass_warm.albedo_color = Color(0.95, 0.62, 0.22, 1.0)
	glass_warm.emission_enabled = true
	glass_warm.emission = Color(1.0, 0.58, 0.18, 1.0)
	glass_warm.emission_energy_multiplier = 0.85

	var z_center: float = -LOT_D * 0.5

	# 1. Ground Story (Stone Foundation 0.0..2.02m) fitting exact 6.2m x 4.6m lot
	_add_box(Vector3(LOT_W, 2.02, LOT_D), Vector3(0.0, 1.01, z_center), stone_lower)
	_add_box(Vector3(LOT_W + 0.24, 0.34, LOT_D + 0.18), Vector3(0.0, 0.17, z_center), stone_plinth)
	_add_box(Vector3(0.26, 2.02, 0.20), Vector3(-LOT_W * 0.5 + 0.10, 1.01, 0.04), stone_plinth)
	_add_box(Vector3(0.26, 2.02, 0.20), Vector3(LOT_W * 0.5 - 0.10, 1.01, 0.04), stone_plinth)

	# Heavy oak belt beam separating stories (y = 2.04m)
	_add_box(Vector3(LOT_W + 0.30, 0.20, LOT_D + 0.22), Vector3(0.0, 2.04, z_center + 0.04), wood_trim)

	# 2. Compact Upper Half-Timber Story (2.10..3.52m) so twin gables sit fully inside camera frame
	_add_box(Vector3(LOT_W - 0.08, 1.42, LOT_D - 0.08), Vector3(0.0, 2.81, z_center), plaster_upper)

	var post_xs: Array[float] = [-3.00, -1.62, -0.56, 0.56, 1.62, 3.00]
	for px in post_xs:
		_add_box(Vector3(0.16, 1.42, 0.14), Vector3(px, 2.81, 0.02), wood_beam)
	_add_box(Vector3(LOT_W + 0.12, 0.15, 0.16), Vector3(0.0, 2.18, 0.03), wood_trim)
	_add_box(Vector3(LOT_W + 0.16, 0.15, 0.16), Vector3(0.0, 3.46, 0.03), wood_trim)

	var side_zs: Array[float] = [-0.2, -2.3, -4.4]
	for sz in side_zs:
		_add_box(Vector3(0.14, 1.42, 0.16), Vector3(-LOT_W * 0.5 + 0.02, 2.81, sz), wood_beam)
		_add_box(Vector3(0.14, 1.42, 0.16), Vector3(LOT_W * 0.5 - 0.02, 2.81, sz), wood_beam)

	# Decorative oak X-braces framing center Crest bay
	_add_box(Vector3(0.10, 1.05, 0.10), Vector3(-0.34, 2.74, 0.01), wood_beam, Vector3(0.0, 0.0, 24.0))
	_add_box(Vector3(0.10, 1.05, 0.10), Vector3(0.34, 2.74, 0.01), wood_beam, Vector3(0.0, 0.0, -24.0))

	# 3. Compact Twin-Gable + Cross-Ridge Blue-Slate Roof (total top ~5.12m — fully visible below HUD!)
	_build_twin_gable_roof(plaster_gable, roof_main_mat, roof_gable_mat, wood_trim, stone_plinth)

	# 4. Grand Double-Door Entrance at center (1.76m tall > Kuroha 1.68m, no stair platform)
	_add_box(Vector3(1.96, 0.08, 0.28), Vector3(0.0, 0.04, 0.14), stone_plinth)
	_add_box(Vector3(0.22, 1.84, 0.22), Vector3(-0.72, 0.92, 0.06), stone_plinth)
	_add_box(Vector3(0.22, 1.84, 0.22), Vector3(0.72, 0.92, 0.06), stone_plinth)
	_add_box(Vector3(1.68, 0.22, 0.26), Vector3(0.0, 1.88, 0.08), stone_plinth)

	# Two dark oak door leaves + iron straps + brass ring knockers
	_add_box(Vector3(0.56, 1.72, 0.08), Vector3(-0.30, 0.90, 0.02), wood_beam)
	_add_box(Vector3(0.56, 1.72, 0.08), Vector3(0.30, 0.90, 0.02), wood_beam)
	var strap_ys: Array[float] = [0.42, 1.36]
	for sy in strap_ys:
		_add_box(Vector3(0.44, 0.06, 0.03), Vector3(-0.32, sy, 0.07), iron_mat)
		_add_box(Vector3(0.44, 0.06, 0.03), Vector3(0.32, sy, 0.07), iron_mat)
	_add_box(Vector3(0.10, 0.10, 0.04), Vector3(-0.13, 0.88, 0.07), brass_mat)
	_add_box(Vector3(0.10, 0.10, 0.04), Vector3(0.13, 0.88, 0.07), brass_mat)

	# 5. Prominent Guild Crossed-Swords Shield Crest mounted center upper facade
	_add_box(Vector3(0.84, 0.92, 0.12), Vector3(0.0, 3.06, 0.20), wood_trim)
	var crest_tex := _load_tex(CREST_PATH)
	if crest_tex != null:
		var sp := Sprite3D.new()
		sp.name = "GuildCrossedSwordCrest"
		sp.texture = crest_tex
		sp.pixel_size = 1.24 / float(maxi(1, crest_tex.get_height()))
		sp.position = Vector3(0.0, 3.08, 0.30)
		sp.shaded = false
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sp)

	# 6. Legible Muted Dusty-Purple Woven Guild Banners flanking entrance with antique brass trim & diamond emblem
	var banner_xs: Array[float] = [-1.22, 1.22]
	for bx in banner_xs:
		_add_box(Vector3(0.56, 0.07, 0.09), Vector3(bx, 2.02, 0.14), wood_trim)
		_add_box(Vector3(0.48, 1.16, 0.045), Vector3(bx, 1.40, 0.12), banner_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		_add_box(Vector3(0.48, 0.055, 0.055), Vector3(bx, 1.94, 0.125), brass_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		_add_box(Vector3(0.48, 0.055, 0.055), Vector3(bx, 0.86, 0.125), brass_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		_add_box(Vector3(0.14, 0.14, 0.06), Vector3(bx, 1.42, 0.13), brass_mat, Vector3(0.0, 0.0, 45.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# 7. Crafted Wrought-Iron Wall Lanterns beside entrance (zero extra OmniLight3D)
	var lantern_xs: Array[float] = [-0.95, 0.95]
	for lx in lantern_xs:
		_build_wall_lantern(Vector3(lx, 1.66, 0.18), iron_mat, glass_warm)

	# 8. Smaller, Deeply Recessed Windows with Varied Brightness (Revision 5)
	_build_recessed_window(Vector3(-2.18, 1.12, 0.01), Vector2(0.48, 0.62), wood_trim, iron_mat, win_warm)
	_build_recessed_window(Vector3(2.18, 1.12, 0.01), Vector2(0.48, 0.62), wood_trim, iron_mat, win_dim)

	# Upper story: 4 smaller recessed windows with asymmetric brightness (warm / dark / warm / dim)
	_build_recessed_window(Vector3(-2.30, 2.82, 0.01), Vector2(0.46, 0.58), wood_trim, iron_mat, win_warm)
	_build_recessed_window(Vector3(-1.08, 2.82, 0.01), Vector2(0.46, 0.58), wood_trim, iron_mat, win_dark)
	_build_recessed_window(Vector3(1.08, 2.82, 0.01), Vector2(0.46, 0.58), wood_trim, iron_mat, win_warm)
	_build_recessed_window(Vector3(2.30, 2.82, 0.01), Vector2(0.46, 0.58), wood_trim, iron_mat, win_dim)

	# 8B. TAHAP 15A ANTI-SLOP WEAR (reuses plaster/iron/banner mats + 1 moss mat -> only +1 DC!)
	var moss_plinth := _mat_solid(Color(0.16, 0.23, 0.14, 1.0), 0.96)
	_add_box(Vector3(0.42, 0.18, 0.05), Vector3(-2.52, 0.24, 0.06), moss_plinth, Vector3(0.0, 0.0, 5.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.24, 0.04, 0.06), Vector3(0.58, 0.065, 0.26), iron_mat, Vector3(0.0, 14.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	# Crooked parchment bounty sheet nailed to right ground-story post
	_add_box(Vector3(0.26, 0.34, 0.025), Vector3(1.62, 1.30, 0.08), plaster_upper, Vector3(0.0, 0.0, -6.5), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.05, 0.05, 0.03), Vector3(1.64, 1.20, 0.095), banner_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# 9. Main Lot Collider
	var body := StaticBody3D.new()
	body.name = "GuildHallCollider"
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(LOT_W, 5.4, LOT_D)
	cs.shape = shape
	cs.position = Vector3(0.0, 2.7, z_center)
	body.add_child(cs)
	add_child(body)


func _build_twin_gable_roof(plaster_mat: Material, roof_main_mat: Material, roof_gable_mat: Material, wood_mat: Material, stone_mat: Material) -> void:
	# Main cross-gable blue-slate roof behind twin front gables so slate shingles are CLEARLY visible from front camera!
	var eaves_y: float = 3.52
	var cross_h: float = 1.56
	var cross_half_z: float = LOT_D * 0.5 + 0.28
	var cross_slope_len: float = sqrt(cross_half_z * cross_half_z + cross_h * cross_h) + 0.14
	var cross_pitch_deg: float = rad_to_deg(atan2(cross_h, cross_half_z))
	var z_mid: float = -LOT_D * 0.5

	# Front-facing & back-facing blue-slate main roof slopes (spans full building width!)
	_add_box(
		Vector3(LOT_W + 0.58, 0.16, cross_slope_len),
		Vector3(0.0, eaves_y + cross_h * 0.5, z_mid + cross_half_z * 0.5),
		roof_main_mat,
		Vector3(cross_pitch_deg, 0.0, 0.0)
	)
	_add_box(
		Vector3(LOT_W + 0.58, 0.16, cross_slope_len),
		Vector3(0.0, eaves_y + cross_h * 0.5, z_mid - cross_half_z * 0.5),
		roof_main_mat,
		Vector3(-cross_pitch_deg, 0.0, 0.0)
	)
	# Main ridge beam across width (peaks at y = 5.08m — well below top HUD!)
	_add_box(Vector3(LOT_W + 0.66, 0.20, 0.24), Vector3(0.0, eaves_y + cross_h + 0.03, z_mid), wood_mat)

	# Two prominent forward-facing Twin Gables projecting forward from the slate roof (at x = -1.56 & +1.56)
	var half_span: float = 1.44
	var gable_h: float = 1.38
	var g_depth: float = 2.68
	var g_z_front: float = 0.26
	var g_z_back: float = g_z_front - g_depth
	var g_z_center: float = (g_z_front + g_z_back) * 0.5
	var g_slope_len: float = sqrt(half_span * half_span + gable_h * gable_h) + 0.18
	var g_pitch_deg: float = rad_to_deg(atan2(gable_h, half_span))

	var gable_xs: Array[float] = [-1.56, 1.56]
	for gx in gable_xs:
		_add_triangle_gable(Vector3(gx, eaves_y, 0.03), half_span - 0.10, gable_h, true, plaster_mat)
		_add_triangle_gable(Vector3(gx, eaves_y, -LOT_D + 0.02), half_span - 0.10, gable_h, false, plaster_mat)

		# Blue-slate roof slopes on each gable (pitched toward camera view on outer/inner flanks)
		_add_box(
			Vector3(g_slope_len, 0.15, g_depth),
			Vector3(gx - half_span * 0.5, eaves_y + gable_h * 0.5, g_z_center),
			roof_gable_mat,
			Vector3(0.0, 0.0, g_pitch_deg)
		)
		_add_box(
			Vector3(g_slope_len, 0.15, g_depth),
			Vector3(gx + half_span * 0.5, eaves_y + gable_h * 0.5, g_z_center),
			roof_gable_mat,
			Vector3(0.0, 0.0, -g_pitch_deg)
		)

		# Dark oak bargeboards framing the front triangular gable peaks
		_add_box(
			Vector3(g_slope_len + 0.06, 0.16, 0.14),
			Vector3(gx - half_span * 0.5, eaves_y + gable_h * 0.5, g_z_front + 0.02),
			wood_mat,
			Vector3(0.0, 0.0, g_pitch_deg)
		)
		_add_box(
			Vector3(g_slope_len + 0.06, 0.16, 0.14),
			Vector3(gx + half_span * 0.5, eaves_y + gable_h * 0.5, g_z_front + 0.02),
			wood_mat,
			Vector3(0.0, 0.0, -g_pitch_deg)
		)

		# Compact ridge beam & peak finial (peaks ~4.96m)
		_add_box(Vector3(0.20, 0.18, g_depth + 0.08), Vector3(gx, eaves_y + gable_h + 0.02, g_z_center), wood_mat)
		_add_box(Vector3(0.14, 0.30, 0.14), Vector3(gx, eaves_y + gable_h + 0.18, g_z_front - 0.04), wood_mat)

	# Compact stone chimney on back-right slope (kept well inside frame below HUD)
	_add_box(Vector3(0.56, 0.86, 0.56), Vector3(2.25, 4.54, -3.55), stone_mat)
	_add_box(Vector3(0.70, 0.14, 0.70), Vector3(2.25, 4.98, -3.55), stone_mat)


func _add_triangle_gable(base_center: Vector3, half_w: float, height: float, face_front: bool, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var v_left := Vector3(-half_w, 0.0, 0.0)
	var v_right := Vector3(half_w, 0.0, 0.0)
	var v_top := Vector3(0.0, height, 0.0)

	var uv_left := Vector2(-half_w * 0.5, height * 0.5)
	var uv_right := Vector2(half_w * 0.5, height * 0.5)
	var uv_top := Vector2(0.0, 0.0)

	if face_front:
		st.set_normal(Vector3(0.0, 0.0, 1.0))
		st.set_uv(uv_left)
		st.add_vertex(v_left)
		st.set_uv(uv_top)
		st.add_vertex(v_top)
		st.set_uv(uv_right)
		st.add_vertex(v_right)
	else:
		st.set_normal(Vector3(0.0, 0.0, -1.0))
		st.set_uv(uv_right)
		st.add_vertex(v_right)
		st.set_uv(uv_top)
		st.add_vertex(v_top)
		st.set_uv(uv_left)
		st.add_vertex(v_left)

	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.position = base_center
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mi)


func _build_recessed_window(pos: Vector3, sz: Vector2, frame_mat: Material, iron_mat: Material, glass_mat: Material) -> void:
	# Deeply recessed leaded window: dark recess backing + inset glass + iron mullions + projecting 4-sided 3D casing & sill
	_add_box(Vector3(sz.x, sz.y, 0.02), pos + Vector3(0.0, 0.0, -0.02), glass_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	# Protruding left/right jambs & top lintel casting real shadow over glass recess
	_add_box(Vector3(0.09, sz.y + 0.12, 0.16), pos + Vector3(-sz.x * 0.5 - 0.04, 0.0, 0.04), frame_mat)
	_add_box(Vector3(0.09, sz.y + 0.12, 0.16), pos + Vector3(sz.x * 0.5 + 0.04, 0.0, 0.04), frame_mat)
	_add_box(Vector3(sz.x + 0.20, 0.10, 0.18), pos + Vector3(0.0, sz.y * 0.5 + 0.04, 0.05), frame_mat)
	_add_box(Vector3(sz.x + 0.24, 0.09, 0.20), pos + Vector3(0.0, -sz.y * 0.5 - 0.04, 0.06), frame_mat)
	# Dark iron cross-mullion bars just in front of recessed glass
	_add_box(Vector3(0.035, sz.y, 0.03), pos + Vector3(0.0, 0.0, 0.01), iron_mat)
	_add_box(Vector3(sz.x, 0.035, 0.03), pos + Vector3(0.0, 0.0, 0.01), iron_mat)


func _build_wall_lantern(pos: Vector3, iron_mat: Material, glass_mat: Material) -> void:
	_add_box(Vector3(0.06, 0.06, 0.20), pos + Vector3(0.0, 0.14, -0.06), iron_mat)
	_add_box(Vector3(0.22, 0.06, 0.22), pos + Vector3(0.0, 0.12, 0.02), iron_mat)
	_add_box(Vector3(0.12, 0.05, 0.12), pos + Vector3(0.0, 0.17, 0.02), iron_mat)
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.06
	cyl.bottom_radius = 0.06
	cyl.height = 0.18
	cyl.radial_segments = 10
	cyl.rings = 1
	var glass_mi := MeshInstance3D.new()
	glass_mi.mesh = cyl
	glass_mi.material_override = glass_mat
	glass_mi.position = pos + Vector3(0.0, 0.01, 0.02)
	glass_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glass_mi)
	_add_box(Vector3(0.16, 0.05, 0.16), pos + Vector3(0.0, -0.09, 0.02), iron_mat)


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
