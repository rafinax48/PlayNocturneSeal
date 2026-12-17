extends Node3D

const TEX_DIR := "res://assets/buildings/textures/"
const CREST_PATH := "res://assets/buildings/props/sign_guild_crest.png"

const LOT_W := 6.2
const LOT_D := 4.6

var _tex_cache: Dictionary = {}


func _ready() -> void:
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


func _mat_box(fname: String, surf_w: float, surf_h: float, tint: Color = Color.WHITE, roughness: float = 0.86, emission: Color = Color.BLACK, emission_energy: float = 0.0) -> StandardMaterial3D:
	var tex := _load_tex(TEX_DIR + fname)
	var uvs := BuildingStandards.uv_scale_for_surface(surf_w, surf_h, 64.0)
	return BuildingStandards.make_nearest_material(tex, null, tint, uvs, roughness, emission_energy > 0.0, emission, emission_energy)


func _build_exterior() -> void:
	var stone_lower := _mat_box("stone_foundation_dark.png", LOT_W, 2.55)
	var stone_plinth := _mat_box("stone_foundation_dark.png", LOT_W + 0.3, 0.44, Color(0.88, 0.88, 0.92, 1.0))
	var plaster_upper := _mat_box("plaster_aged_cream.png", LOT_W, 2.25)
	var plaster_gable := _mat_box("plaster_aged_cream.png", 2.0, 2.0)
	var wood_beam := _mat_box("wood_dark_beams.png", 1.2, 2.2)
	var wood_trim := _mat_box("wood_dark_beams.png", 2.8, 0.4)
	var roof_mat := _mat_box("roof_slate_blue.png", 3.4, 4.9, Color.WHITE, 0.82)
	var banner_mat := _mat_box("carpet_guild_purple.png", 2.0, 2.0, Color.WHITE, 0.94)
	var win_mat := _mat_box("window_leaded_glass.png", 2.0, 2.0, Color(0.84, 0.70, 0.48, 1.0), 0.25, Color(0.95, 0.56, 0.18, 1.0), 0.42)

	var iron_mat := StandardMaterial3D.new()
	iron_mat.albedo_color = Color(0.14, 0.14, 0.18, 1.0)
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
	glass_warm.emission_energy_multiplier = 0.90

	var z_center: float = -LOT_D * 0.5

	# 1. Ground Story (Stone Foundation 0.0..2.55m) fitting exact 6.2m x 4.6m lot
	_add_box(Vector3(LOT_W, 2.55, LOT_D), Vector3(0.0, 1.275, z_center), stone_lower)
	_add_box(Vector3(LOT_W + 0.24, 0.42, LOT_D + 0.18), Vector3(0.0, 0.21, z_center), stone_plinth)
	_add_box(Vector3(0.28, 2.55, 0.22), Vector3(-LOT_W * 0.5 + 0.10, 1.275, 0.04), stone_plinth)
	_add_box(Vector3(0.28, 2.55, 0.22), Vector3(LOT_W * 0.5 - 0.10, 1.275, 0.04), stone_plinth)

	# Heavy oak belt beam separating stories
	_add_box(Vector3(LOT_W + 0.32, 0.24, LOT_D + 0.24), Vector3(0.0, 2.56, z_center + 0.04), wood_trim)

	# 2. Upper Half-Timber Story (2.60..4.85m)
	_add_box(Vector3(LOT_W - 0.08, 2.25, LOT_D - 0.08), Vector3(0.0, 3.725, z_center), plaster_upper)

	# Protruding 3D dark oak corner & bay timber framing
	var post_xs: Array[float] = [-3.00, -1.55, -0.58, 0.58, 1.55, 3.00]
	for px in post_xs:
		_add_box(Vector3(0.18, 2.24, 0.14), Vector3(px, 3.72, 0.02), wood_beam)
	_add_box(Vector3(LOT_W + 0.12, 0.18, 0.18), Vector3(0.0, 2.74, 0.03), wood_trim)
	_add_box(Vector3(LOT_W + 0.16, 0.18, 0.18), Vector3(0.0, 4.78, 0.03), wood_trim)

	# Side framing beams
	var side_zs: Array[float] = [-0.2, -2.3, -4.4]
	for sz in side_zs:
		_add_box(Vector3(0.14, 2.24, 0.18), Vector3(-LOT_W * 0.5 + 0.02, 3.72, sz), wood_beam)
		_add_box(Vector3(0.14, 2.24, 0.18), Vector3(LOT_W * 0.5 - 0.02, 3.72, sz), wood_beam)

	# Angled timber cross-braces cleanly inside solid bays without overlapping upper windows
	_add_box(Vector3(0.11, 1.35, 0.12), Vector3(-1.06, 3.72, 0.01), wood_beam, Vector3(0.0, 0.0, 32.0))
	_add_box(Vector3(0.11, 1.35, 0.12), Vector3(1.06, 3.72, 0.01), wood_beam, Vector3(0.0, 0.0, -32.0))

	# 3. Twin Gable Roof (two parallel forward-facing gables at x=-1.55 & x=+1.55, NO terrace/fence)
	_build_twin_gable_roof(plaster_gable, roof_mat, wood_trim, stone_plinth)

	# 4. Grand Double-Door Entrance at front center (x = 0, z = 0) with compact threshold slab
	_add_box(Vector3(2.05, 0.10, 0.34), Vector3(0.0, 0.05, 0.17), stone_plinth)
	_add_box(Vector3(0.24, 2.02, 0.24), Vector3(-0.76, 1.01, 0.06), stone_plinth)
	_add_box(Vector3(0.24, 2.02, 0.24), Vector3(0.76, 1.01, 0.06), stone_plinth)
	_add_box(Vector3(1.78, 0.26, 0.28), Vector3(0.0, 2.08, 0.08), stone_plinth)

	# Two oak door leaves + iron straps + brass ring knockers
	_add_box(Vector3(0.60, 1.88, 0.08), Vector3(-0.32, 0.99, 0.02), wood_beam)
	_add_box(Vector3(0.60, 1.88, 0.08), Vector3(0.32, 0.99, 0.02), wood_beam)
	var strap_ys: Array[float] = [0.45, 1.48]
	for sy in strap_ys:
		_add_box(Vector3(0.46, 0.07, 0.03), Vector3(-0.34, sy, 0.07), iron_mat)
		_add_box(Vector3(0.46, 0.07, 0.03), Vector3(0.34, sy, 0.07), iron_mat)
	_add_box(Vector3(0.11, 0.11, 0.04), Vector3(-0.14, 0.96, 0.07), brass_mat)
	_add_box(Vector3(0.11, 0.11, 0.04), Vector3(0.14, 0.96, 0.07), brass_mat)

	# 5. Large Guild Crossed-Swords Shield Crest mounted prominently at center upper wall (forward of roof valley)
	_add_box(Vector3(0.82, 0.92, 0.12), Vector3(0.0, 4.58, 0.24), wood_trim)
	var crest_tex := _load_tex(CREST_PATH)
	if crest_tex != null:
		var sp := Sprite3D.new()
		sp.name = "GuildCrossedSwordCrest"
		sp.texture = crest_tex
		sp.pixel_size = 1.44 / float(maxi(1, crest_tex.get_height()))
		sp.position = Vector3(0.0, 4.62, 0.34)
		sp.shaded = false
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sp)

	# 6. Muted Dusty-Purple Woven Guild Banners flanking entrance (zero emission)
	var banner_xs: Array[float] = [-1.26, 1.26]
	for bx in banner_xs:
		_add_box(Vector3(0.58, 0.07, 0.08), Vector3(bx, 2.52, 0.14), wood_trim)
		_add_box(Vector3(0.48, 1.34, 0.04), Vector3(bx, 1.82, 0.12), banner_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# 7. Crafted Wrought-Iron Wall Lanterns beside entrance (zero extra OmniLight3D)
	var lantern_xs: Array[float] = [-1.00, 1.00]
	for lx in lantern_xs:
		_build_wall_lantern(Vector3(lx, 1.88, 0.18), iron_mat, glass_warm)

	# 8. Recessed Warm Amber Leaded-Glass Windows (Ground & Upper Stories)
	_build_window(Vector3(-2.22, 1.32, 0.03), Vector2(0.84, 1.02), wood_trim, win_mat)
	_build_window(Vector3(2.22, 1.32, 0.03), Vector2(0.84, 1.02), wood_trim, win_mat)

	var upper_win_xs: Array[float] = [-2.26, -1.06, 0.0, 1.06, 2.26]
	for wx in upper_win_xs:
		_build_window(Vector3(wx, 3.68, 0.03), Vector2(0.76, 1.04), wood_trim, win_mat)

	# 9. Main Lot Collider (no extra fence or terrace colliders)
	var body := StaticBody3D.new()
	body.name = "GuildHallCollider"
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(LOT_W, 6.8, LOT_D)
	cs.shape = shape
	cs.position = Vector3(0.0, 3.4, z_center)
	body.add_child(cs)
	add_child(body)


func _build_twin_gable_roof(plaster_mat: Material, roof_mat: Material, wood_mat: Material, stone_mat: Material) -> void:
	var half_span: float = 1.62
	var ridge_h: float = 1.68
	var base_y: float = 4.84
	var z_front: float = 0.24
	var z_back: float = -LOT_D - 0.16
	var depth: float = z_front - z_back

	var slope_len: float = sqrt(half_span * half_span + ridge_h * ridge_h) + 0.18
	var pitch_deg: float = rad_to_deg(atan2(ridge_h, half_span))

	var gable_xs: Array[float] = [-1.54, 1.54]
	for gx in gable_xs:
		# Front & back triangular gable faces via ArrayMesh (exact 32 px/m UV)
		_add_triangle_gable(Vector3(gx, base_y, 0.02), half_span - 0.08, ridge_h, true, plaster_mat)
		_add_triangle_gable(Vector3(gx, base_y, -LOT_D + 0.02), half_span - 0.08, ridge_h, false, plaster_mat)

		# Left & right slate roof slopes per gable
		_add_box(
			Vector3(slope_len, 0.16, depth),
			Vector3(gx - half_span * 0.5, base_y + ridge_h * 0.5, (z_front + z_back) * 0.5),
			roof_mat,
			Vector3(0.0, 0.0, pitch_deg)
		)
		_add_box(
			Vector3(slope_len, 0.16, depth),
			Vector3(gx + half_span * 0.5, base_y + ridge_h * 0.5, (z_front + z_back) * 0.5),
			roof_mat,
			Vector3(0.0, 0.0, -pitch_deg)
		)

		# Protruding dark oak bargeboards framing the front triangle peak
		_add_box(
			Vector3(slope_len + 0.08, 0.18, 0.16),
			Vector3(gx - half_span * 0.5, base_y + ridge_h * 0.5, z_front + 0.02),
			wood_mat,
			Vector3(0.0, 0.0, pitch_deg)
		)
		_add_box(
			Vector3(slope_len + 0.08, 0.18, 0.16),
			Vector3(gx + half_span * 0.5, base_y + ridge_h * 0.5, z_front + 0.02),
			wood_mat,
			Vector3(0.0, 0.0, -pitch_deg)
		)

		# Ridge beam & carved wooden peak finial
		_add_box(Vector3(0.24, 0.22, depth + 0.10), Vector3(gx, base_y + ridge_h + 0.04, (z_front + z_back) * 0.5), wood_mat)
		_add_box(Vector3(0.18, 0.44, 0.18), Vector3(gx, base_y + ridge_h + 0.26, z_front - 0.04), wood_mat)

	# Connecting stone chimney on rear-left roof slope (marks hearth inside)
	_add_box(Vector3(0.74, 2.25, 0.74), Vector3(-2.15, 6.25, -3.55), stone_mat)
	_add_box(Vector3(0.88, 0.22, 0.88), Vector3(-2.15, 7.42, -3.55), stone_mat)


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


func _build_window(pos: Vector3, sz: Vector2, frame_mat: Material, glass_mat: Material) -> void:
	_add_box(Vector3(sz.x + 0.14, sz.y + 0.14, 0.12), pos, frame_mat)
	_add_box(Vector3(sz.x, sz.y, 0.04), pos + Vector3(0.0, 0.0, 0.06), glass_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(sz.x + 0.24, 0.10, 0.18), pos + Vector3(0.0, -sz.y * 0.5 - 0.06, 0.04), frame_mat)


func _build_wall_lantern(pos: Vector3, iron_mat: Material, glass_mat: Material) -> void:
	_add_box(Vector3(0.06, 0.06, 0.22), pos + Vector3(0.0, 0.16, -0.06), iron_mat)
	_add_box(Vector3(0.24, 0.07, 0.24), pos + Vector3(0.0, 0.14, 0.02), iron_mat)
	_add_box(Vector3(0.14, 0.06, 0.14), pos + Vector3(0.0, 0.20, 0.02), iron_mat)
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.065
	cyl.bottom_radius = 0.065
	cyl.height = 0.20
	cyl.radial_segments = 10
	var glass_mi := MeshInstance3D.new()
	glass_mi.mesh = cyl
	glass_mi.material_override = glass_mat
	glass_mi.position = pos + Vector3(0.0, 0.02, 0.02)
	glass_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glass_mi)
	_add_box(Vector3(0.18, 0.05, 0.18), pos + Vector3(0.0, -0.10, 0.02), iron_mat)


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
