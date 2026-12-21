extends Node3D

const TEX_DIR := "res://assets/buildings/textures/"
const PROP_DIR := "res://assets/buildings/props/"
const SOFT_GLOW_PATH := "res://assets/textures/hd2d/soft_glow.png"

# Exact city lot house_se: 5.40m (-2.70..+2.70) x 3.60m (0.0..-3.60)
# Priority inside 5.4m width:
# - Symmetrical 2-story warm gray stone hall (w = 2.86m, HALL_CX = -0.15) + pitched gable roof (peak 4.72m)
# - Prominent back-left stone corner watchtower (w = 1.24m x 1.46m, pyramidal slate roof peak 5.55m + spire 5.75m)
# - Clear wooden-fenced right training yard (w = 1.40m x 2.70m)
const LOT_W := 5.40
const LOT_D := 3.60
const HALL_CX := -0.15
const HALL_W := 2.86
const HALL_D := 3.00
const HALL_CZ := -1.78
const HALL_H := 3.05

var _tex_cache: Dictionary = {}


func _ready() -> void:
	# Explicit label sits cleanly on slate gable peak above 2nd-floor windows & banners, zero overlap with door or Kuroha
	set_meta(&"door_label_y", 3.65)
	set_meta(&"door_label_z", -0.45)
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


func _mat_solid(col: Color, roughness: float = 0.86, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = roughness
	m.metallic = metallic
	m.metallic_specular = 0.10 if metallic == 0.0 else 0.52
	return m


func _build_exterior() -> void:
	# Crisp 32 px/m running-bond warm gray stone & darker slate gable roof matching concept (ZERO crenellations!)
	var stone_wall := _mat_tex("stone_knight_exterior.png", HALL_W, HALL_H, Color(0.86, 0.84, 0.82, 1.0), 0.91)
	var stone_gable_proj := _mat_tex("stone_knight_exterior.png", 1.62, HALL_H, Color(0.86, 0.84, 0.82, 1.0), 0.91)
	var stone_tower := _mat_tex("stone_knight_exterior.png", 1.24, 4.15, Color(0.88, 0.86, 0.83, 1.0), 0.91)
	var stone_1x1 := _mat_tex("stone_knight_exterior.png", 2.0, 2.0, Color(0.86, 0.84, 0.82, 1.0), 0.91, Color.BLACK, 0.0, true)
	var stone_trim := _mat_tex("stone_knight_exterior.png", 1.6, 0.4, Color(0.84, 0.81, 0.77, 1.0), 0.92)
	var roof_slate_1x1 := _mat_tex("roof_knight_slate.png", 2.0, 2.0, Color(0.76, 0.80, 0.88, 1.0), 0.86, Color.BLACK, 0.0, true)
	var roof_ridge := _mat_tex("roof_knight_slate.png", 3.4, 0.4, Color(0.62, 0.66, 0.74, 1.0), 0.88)
	var yard_floor := _mat_tex("floor_knight_stone.png", 1.4, 2.7, Color(1.24, 1.18, 1.10, 1.0), 0.94)
	var wood_fence := _mat_tex("wood_knight_planks.png", 1.2, 0.8, Color(1.38, 1.24, 1.06, 1.0), 0.90)
	var wood_door := _mat_tex("wood_knight_planks.png", 0.9, 1.4, Color(1.38, 1.12, 0.88, 1.0), 0.86)
	var verge_wood := _mat_solid(Color(0.20, 0.16, 0.14, 1.0), 0.88)
	var iron_mat := _mat_solid(Color(0.16, 0.17, 0.20, 1.0), 0.48, 0.68)

	# ---------------------------------------------------------
	# 1. SYMMETRICAL 2-STORY WARM-GRAY STONE MANOR HALL (2.86m x 3.00m x 3.05m)
	# ---------------------------------------------------------
	_add_box(Vector3(HALL_W, HALL_H, HALL_D), Vector3(HALL_CX, HALL_H * 0.5, HALL_CZ), stone_wall)
	_add_box(Vector3(HALL_W + 0.16, 0.34, HALL_D + 0.14), Vector3(HALL_CX, 0.17, HALL_CZ), stone_trim)
	_add_box(Vector3(HALL_W + 0.12, 0.12, HALL_D + 0.12), Vector3(HALL_CX, 1.54, HALL_CZ), stone_trim)
	_add_box(Vector3(HALL_W + 0.14, 0.14, HALL_D + 0.14), Vector3(HALL_CX, HALL_H - 0.04, HALL_CZ), stone_trim)
	for sx in [-1.0, 1.0]:
		_add_box(Vector3(0.22, HALL_H, 0.20), Vector3(HALL_CX + sx * (HALL_W * 0.5 - 0.09), HALL_H * 0.5, HALL_CZ + HALL_D * 0.5 - 0.03), stone_trim)

	# ---------------------------------------------------------
	# 2. PITCHED SLATE GABLE ROOF + CRISP FRONT CROSS-GABLE + VERGE FASCIAS
	# ---------------------------------------------------------
	var hx0: float = HALL_CX - HALL_W * 0.5 - 0.22
	var hx1: float = HALL_CX + HALL_W * 0.5 + 0.22
	var zf: float = HALL_CZ + HALL_D * 0.5 + 0.20
	var zb: float = HALL_CZ - HALL_D * 0.5 - 0.18
	var eave_y: float = HALL_H - 0.05
	var ridge_y: float = 4.56

	_add_quad_cw(Vector3(hx0, eave_y, zf), Vector3(hx1, eave_y, zf), Vector3(hx1, ridge_y, HALL_CZ), Vector3(hx0, ridge_y, HALL_CZ), roof_slate_1x1)
	_add_quad_cw(Vector3(hx1, eave_y, zb), Vector3(hx0, eave_y, zb), Vector3(hx0, ridge_y, HALL_CZ), Vector3(hx1, ridge_y, HALL_CZ), roof_slate_1x1)
	_add_box(Vector3(hx1 - hx0 + 0.08, 0.15, 0.22), Vector3(HALL_CX, ridge_y + 0.03, HALL_CZ), roof_ridge)

	# Front cross-gable projecting over entrance (1.62m wide, 1.70m high stone triangle + clear slate slopes + dark bargeboard)
	var gx_l: float = HALL_CX - 0.81
	var gx_r: float = HALL_CX + 0.81
	var gz_f: float = HALL_CZ + HALL_D * 0.5 + 0.14
	var g_peak_y: float = 4.72
	_add_box(Vector3(1.62, HALL_H, 0.18), Vector3(HALL_CX, HALL_H * 0.5, gz_f - 0.06), stone_gable_proj)
	_add_triangle_cw(Vector3(gx_l + 0.02, HALL_H - 0.02, gz_f + 0.03), Vector3(gx_r - 0.02, HALL_H - 0.02, gz_f + 0.03), Vector3(HALL_CX, g_peak_y, gz_f + 0.03), stone_1x1)

	var g_eave_x_l: float = gx_l - 0.15
	var g_eave_x_r: float = gx_r + 0.15
	var g_eave_y: float = HALL_H - 0.07
	var g_roof_zf: float = gz_f + 0.16
	_add_quad_cw(Vector3(g_eave_x_l, g_eave_y, HALL_CZ * 0.5 + g_roof_zf * 0.5), Vector3(g_eave_x_l, g_eave_y, g_roof_zf), Vector3(HALL_CX, g_peak_y + 0.06, g_roof_zf), Vector3(HALL_CX, g_peak_y + 0.06, HALL_CZ), roof_slate_1x1)
	_add_quad_cw(Vector3(g_eave_x_r, g_eave_y, g_roof_zf), Vector3(g_eave_x_r, g_eave_y, HALL_CZ * 0.5 + g_roof_zf * 0.5), Vector3(HALL_CX, g_peak_y + 0.06, HALL_CZ), Vector3(HALL_CX, g_peak_y + 0.06, g_roof_zf), roof_slate_1x1)
	_add_box(Vector3(0.20, 0.14, g_roof_zf - HALL_CZ + 0.06), Vector3(HALL_CX, g_peak_y + 0.08, (g_roof_zf + HALL_CZ) * 0.5), roof_ridge)

	# Dark sloped bargeboard trim (verge fascia) outlining the front gable silhouette cleanly
	var fascia_dx: float = HALL_CX - g_eave_x_l
	var fascia_dy: float = (g_peak_y + 0.06) - g_eave_y
	var fascia_len: float = sqrt(fascia_dx * fascia_dx + fascia_dy * fascia_dy) + 0.08
	var fascia_ang: float = rad_to_deg(atan2(fascia_dy, fascia_dx))
	_add_box(Vector3(fascia_len, 0.11, 0.10), Vector3((g_eave_x_l + HALL_CX) * 0.5, (g_eave_y + g_peak_y + 0.06) * 0.5, g_roof_zf - 0.03), verge_wood, Vector3(0.0, 0.0, fascia_ang))
	_add_box(Vector3(fascia_len, 0.11, 0.10), Vector3((g_eave_x_r + HALL_CX) * 0.5, (g_eave_y + g_peak_y + 0.06) * 0.5, g_roof_zf - 0.03), verge_wood, Vector3(0.0, 0.0, -fascia_ang))

	# ---------------------------------------------------------
	# 3. PROMINENT CORNER STONE WATCHTOWER (1.24m x 1.46m x 4.15m, brought forward for full visibility)
	# ---------------------------------------------------------
	var tw_cx: float = -2.04
	var tw_cz: float = -2.35
	var tw_w: float = 1.24
	var tw_d: float = 1.46
	var tw_h: float = 4.15
	_add_box(Vector3(tw_w, tw_h, tw_d), Vector3(tw_cx, tw_h * 0.5, tw_cz), stone_tower)
	_add_box(Vector3(tw_w + 0.14, 0.34, tw_d + 0.14), Vector3(tw_cx, 0.17, tw_cz), stone_trim)
	_add_box(Vector3(tw_w + 0.14, 0.12, tw_d + 0.14), Vector3(tw_cx, 2.55, tw_cz), stone_trim)
	_add_box(Vector3(tw_w + 0.16, 0.16, tw_d + 0.16), Vector3(tw_cx, tw_h - 0.06, tw_cz), stone_trim)
	_build_pyramid_roof(Vector3(tw_cx, tw_h, tw_cz), tw_w * 0.5 + 0.20, tw_d * 0.5 + 0.20, 1.40, roof_slate_1x1)
	_add_cyl(0.03, 0.24, Vector3(tw_cx, tw_h + 1.50, tw_cz), iron_mat)

	# Guard windows on corner watchtower
	_add_window(Vector3(tw_cx, 3.55, tw_cz + tw_d * 0.5 + 0.02), Vector2(0.32, 0.56), stone_trim)
	_add_window(Vector3(tw_cx, 2.15, tw_cz + tw_d * 0.5 + 0.02), Vector2(0.24, 0.44), stone_trim)

	# ---------------------------------------------------------
	# 4. STANDARDIZED ARCHED DOORWAY ON PROJECTING BAY + WINDOWS + WINGED BANNERS
	# ---------------------------------------------------------
	# Tahap 13D-1: enlarged noble knight-hall entrance door (0.76x1.32 -> 1.02x1.54m)
	var front_z: float = HALL_CZ + HALL_D * 0.5
	var proj_front_z: float = gz_f + 0.03
	BuildingStandards.build_standard_door_assembly(
		self,
		Vector3(HALL_CX, 0.0, proj_front_z),
		Vector2(1.02, 1.54),
		wood_door,
		stone_trim,
		stone_trim,
		iron_mat,
		true
	)
	_add_box(Vector3(1.04, 0.12, 0.22), Vector3(HALL_CX, 1.76, proj_front_z + 0.08), stone_trim)
	_add_box(Vector3(0.36, 0.11, 0.24), Vector3(HALL_CX, 1.83, proj_front_z + 0.09), stone_trim)

	# Five diamond-paned warm amber windows cleanly visible in front of respective bay faces
	_add_window(Vector3(HALL_CX - 0.98, 0.96, front_z + 0.02), Vector2(0.50, 0.62), stone_trim)
	_add_window(Vector3(HALL_CX + 0.98, 0.96, front_z + 0.02), Vector2(0.50, 0.62), stone_trim)
	_add_window(Vector3(HALL_CX - 0.98, 2.26, front_z + 0.02), Vector2(0.50, 0.62), stone_trim)
	_add_window(Vector3(HALL_CX, 2.30, proj_front_z + 0.01), Vector2(0.48, 0.60), stone_trim)
	_add_window(Vector3(HALL_CX + 0.98, 2.26, front_z + 0.02), Vector2(0.50, 0.62), stone_trim)
	_add_window(Vector3(HALL_CX, 3.74, gz_f + 0.05), Vector2(0.26, 0.42), stone_trim)

	# Navy Winged-Shield Banners high on 2nd-story front projection (ZERO overlap with door label!)
	var banner_z: float = gz_f + 0.09
	_add_box(Vector3(0.44, 0.04, 0.05), Vector3(HALL_CX - 0.54, 2.68, banner_z - 0.02), iron_mat)
	_add_prop_sprite(self, PROP_DIR + "banner_knight_winged_shield.png", Vector3(HALL_CX - 0.54, 2.66, banner_z), 0.74, "top", false, Color(0.96, 0.98, 1.0, 1.0))
	_add_box(Vector3(0.44, 0.04, 0.05), Vector3(HALL_CX + 0.54, 2.68, banner_z - 0.02), iron_mat)
	var b_right := _add_prop_sprite(self, PROP_DIR + "banner_knight_winged_frayed.png", Vector3(HALL_CX + 0.54, 2.66, banner_z), 0.74, "top", false, Color(0.96, 0.98, 1.0, 1.0))
	if b_right != null:
		b_right.rotation_degrees = Vector3(0.0, 0.0, -2.5)

	# Twin wrought-iron entrance sconces cleanly framing enlarged doorway
	for sx in [-0.74, 0.74]:
		var s_pos := Vector3(HALL_CX + sx, 1.24, proj_front_z + 0.08)
		_add_box(Vector3(0.05, 0.22, 0.05), s_pos + Vector3(0.0, -0.06, -0.04), iron_mat)
		_add_box(Vector3(0.14, 0.04, 0.14), s_pos + Vector3(0.0, 0.02, 0.02), iron_mat)
		var fl := LayeredOrganicFlame.new()
		fl.configure(0.14, 0.22, 0.08, false, null, 0.0)
		fl.position = s_pos + Vector3(0.0, 0.04, 0.04)
		add_child(fl)
	var door_omni := BuildingStandards.configure_shadowless_omni(
		Vector3(0.20, 1.65, proj_front_z + 1.15),
		Color(1.0, 0.78, 0.44, 1.0),
		0.76,
		4.4,
		1.25
	)
	add_child(door_omni)

	# ---------------------------------------------------------
	# 5. EXPANDED FENCED TRAINING YARD ON RIGHT SIDE (1.40m x 2.70m, clearly readable!)
	# ---------------------------------------------------------
	var y_x0: float = 1.28
	var y_x1: float = 2.68
	var y_cx: float = (y_x0 + y_x1) * 0.5
	var y_z0: float = -2.95
	var y_z1: float = -0.25
	var y_cz: float = (y_z0 + y_z1) * 0.5
	var y_w: float = y_x1 - y_x0
	var y_d: float = y_z1 - y_z0
	_add_box(Vector3(y_w, 0.06, y_d), Vector3(y_cx, 0.03, y_cz), yard_floor, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	for pz in [y_z0, -1.60, y_z1]:
		_add_box(Vector3(0.10, 0.78, 0.10), Vector3(y_x1 - 0.04, 0.39, pz), wood_fence, Vector3(0.0, 0.0, -3.0 if pz == y_z1 else 1.5))
	_add_box(Vector3(0.10, 0.78, 0.10), Vector3(y_x0 + 0.16, 0.39, y_z1), wood_fence)
	_add_box(Vector3(0.07, 0.07, y_d), Vector3(y_x1 - 0.04, 0.60, y_cz), wood_fence)
	_add_box(Vector3(0.07, 0.07, y_d), Vector3(y_x1 - 0.04, 0.30, y_cz), wood_fence)
	_add_box(Vector3(y_w * 0.45, 0.07, 0.07), Vector3(y_x1 - y_w * 0.22, 0.58, y_z1), wood_fence)
	_add_box(Vector3(y_w * 0.45, 0.07, 0.07), Vector3(y_x1 - y_w * 0.22, 0.30, y_z1), wood_fence)

	_add_prop_sprite(self, PROP_DIR + "prop_knight_dummy.png", Vector3(2.18, 0.06, -0.95), 1.16, "bottom", true, Color(0.98, 0.96, 0.92, 1.0))
	_add_prop_sprite(self, PROP_DIR + "prop_knight_sword_rack.png", Vector3(1.72, 0.06, -2.05), 0.86, "bottom", false, Color(0.96, 0.94, 0.90, 1.0))
	_add_prop_sprite(self, PROP_DIR + "prop_knight_chest.png", Vector3(2.34, 0.06, -2.35), 0.62, "bottom", false, Color(0.96, 0.94, 0.90, 1.0))
	# Tahap 15A anti-slop wear: creeping moss at watchtower base corner + splintered wood chips (reuses wood_fence -> only +1 DC!)
	var moss_tw := _mat_solid(Color(0.16, 0.24, 0.14, 1.0), 0.96)
	_add_box(Vector3(0.32, 0.24, 0.06), Vector3(tw_cx - 0.34, 0.36, tw_cz + tw_d * 0.5 + 0.04), moss_tw, Vector3(0.0, 0.0, 8.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.20, 0.42, 0.06), Vector3(tw_cx - 0.46, 0.68, tw_cz + tw_d * 0.5 + 0.04), moss_tw, Vector3(0.0, 0.0, -6.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	for wc in [Vector3(2.02, 0.068, -0.74), Vector3(2.30, 0.068, -0.82), Vector3(2.14, 0.068, -0.64)]:
		_add_box(Vector3(0.09, 0.015, 0.05), wc, wood_fence, Vector3(0.0, wc.x * 55.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# ---------------------------------------------------------
	# 6. FULL-LOT PHYSICS COLLIDER (5.24m x 4.5m x 3.46m)
	# ---------------------------------------------------------
	var body := StaticBody3D.new()
	body.name = "HouseSeExteriorCollider"
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(LOT_W - 0.16, 4.5, LOT_D - 0.14)
	cs.shape = shape
	cs.position = Vector3(0.0, 2.25, -LOT_D * 0.5)
	body.add_child(cs)
	add_child(body)


func _build_pyramid_roof(base_center: Vector3, hw: float, hd: float, height: float, mat: Material) -> void:
	var apex := base_center + Vector3(0.0, height, 0.0)
	var fl := base_center + Vector3(-hw, 0.0, hd)
	var fr := base_center + Vector3(hw, 0.0, hd)
	var br := base_center + Vector3(hw, 0.0, -hd)
	var bl := base_center + Vector3(-hw, 0.0, -hd)
	# All 4 faces strictly Clockwise viewed from outside!
	_add_triangle_cw(fl, fr, apex, mat)
	_add_triangle_cw(fr, br, apex, mat)
	_add_triangle_cw(br, bl, apex, mat)
	_add_triangle_cw(bl, fl, apex, mat)


func _add_quad_cw(p_bl: Vector3, p_br: Vector3, p_tr: Vector3, p_tl: Vector3, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := ((p_br - p_bl).cross(p_tl - p_bl).normalized() + Vector3(0.0, 0.25, 0.0)).normalized()
	var u_len: float = p_bl.distance_to(p_br) * 0.5
	var v_len: float = p_bl.distance_to(p_tl) * 0.5
	st.set_normal(n); st.set_uv(Vector2(0.0, v_len)); st.add_vertex(p_bl)
	st.set_normal(n); st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(p_tl)
	st.set_normal(n); st.set_uv(Vector2(u_len, 0.0)); st.add_vertex(p_tr)

	st.set_normal(n); st.set_uv(Vector2(0.0, v_len)); st.add_vertex(p_bl)
	st.set_normal(n); st.set_uv(Vector2(u_len, 0.0)); st.add_vertex(p_tr)
	st.set_normal(n); st.set_uv(Vector2(u_len, v_len)); st.add_vertex(p_br)

	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mi)


func _add_triangle_cw(p_left: Vector3, p_right: Vector3, p_top: Vector3, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := ((p_right - p_left).cross(p_top - p_left).normalized() + Vector3(0.0, 0.20, 0.0)).normalized()
	var u_span: float = p_left.distance_to(p_right) * 0.5
	var v_span: float = ((p_left + p_right) * 0.5).distance_to(p_top) * 0.5
	st.set_normal(n); st.set_uv(Vector2(0.0, v_span)); st.add_vertex(p_left)
	st.set_normal(n); st.set_uv(Vector2(u_span * 0.5, 0.0)); st.add_vertex(p_top)
	st.set_normal(n); st.set_uv(Vector2(u_span, v_span)); st.add_vertex(p_right)

	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mi)


func _add_window(pos: Vector3, win_size: Vector2, trim_mat: Material) -> void:
	var tex := _load_tex(TEX_DIR + "window_knight_diamond.png")
	if tex == null:
		return
	_add_box(Vector3(win_size.x + 0.14, 0.09, 0.10), pos + Vector3(0.0, -win_size.y * 0.5 - 0.03, 0.01), trim_mat)
	_add_box(Vector3(win_size.x + 0.10, 0.07, 0.08), pos + Vector3(0.0, win_size.y * 0.5 + 0.02, 0.01), trim_mat)
	var q := QuadMesh.new()
	q.size = win_size
	var wmat := StandardMaterial3D.new()
	wmat.albedo_texture = tex
	wmat.albedo_color = Color(1.06, 0.96, 0.80, 1.0)
	wmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = wmat
	mi.position = pos + Vector3(0.0, 0.0, 0.02)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

	var glow_tex := _load_tex(SOFT_GLOW_PATH)
	if glow_tex != null:
		var glow := Sprite3D.new()
		glow.texture = glow_tex
		glow.pixel_size = win_size.y * 0.012
		glow.position = pos + Vector3(0.0, 0.0, 0.04)
		glow.shaded = false
		glow.modulate = Color(1.0, 0.74, 0.34, 0.32)
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(glow)


func _add_prop_sprite(parent: Node3D, path: String, pos: Vector3, height_m: float, anchor_mode: String = "bottom", billboard_y: bool = false, tint: Color = Color.WHITE) -> Sprite3D:
	var tex := _load_tex(path)
	if tex == null:
		return null
	var sp := Sprite3D.new()
	sp.texture = tex
	sp.pixel_size = height_m / float(maxi(1, tex.get_height()))
	var y_off: float = height_m * 0.48 if anchor_mode == "bottom" else (-height_m * 0.48 if anchor_mode == "top" else 0.0)
	sp.position = pos + Vector3(0.0, y_off, 0.0)
	sp.shaded = true
	sp.modulate = tint
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y if billboard_y else BaseMaterial3D.BILLBOARD_DISABLED
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(sp)
	return sp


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


func _add_cyl(radius: float, height: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = height
	cyl.radial_segments = 10
	mi.mesh = cyl
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	return mi
