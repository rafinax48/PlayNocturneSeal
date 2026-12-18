extends Node3D

const TEX_DIR := "res://assets/buildings/textures/"
const PROP_DIR := "res://assets/buildings/props/"
const SOFT_GLOW_PATH := "res://assets/textures/hd2d/soft_glow.png"

# Exact city lot house_se: 5.40m (-2.70..+2.70) x 3.60m (0.0..-3.60)
# Priority inside 5.4m width:
# - Symmetrical 2-story warm gray stone hall (w = 3.20m, HALL_CX = -0.05) + pitched gable roof (peak 4.98m)
# - Back-left stone corner watchtower (w = 1.12m x 1.32m, pyramidal slate roof peak 5.78m + iron spire 5.98m)
# - Compact wooden-fenced right training yard (w = 1.13m x 2.55m)
const LOT_W := 5.40
const LOT_D := 3.60
const HALL_CX := -0.05
const HALL_W := 3.20
const HALL_D := 3.10
const HALL_CZ := -1.80
const HALL_H := 3.30

var _tex_cache: Dictionary = {}


func _ready() -> void:
	set_meta(&"door_label_y", 0.95)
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
	# Warm taupe-limestone gray stone & charcoal-slate gable roof (ZERO blue cast, ZERO crenellations!)
	var stone_wall := _mat_tex("stone_knight_warm_gray.png", HALL_W, HALL_H, Color(0.94, 0.90, 0.85, 1.0), 0.90)
	var stone_gable_proj := _mat_tex("stone_knight_warm_gray.png", 1.72, HALL_H, Color(0.94, 0.90, 0.85, 1.0), 0.90)
	var stone_tower := _mat_tex("stone_knight_warm_gray.png", 1.12, 4.50, Color(0.96, 0.92, 0.87, 1.0), 0.90)
	var stone_1x1 := _mat_tex("stone_knight_warm_gray.png", 2.0, 2.0, Color(0.94, 0.90, 0.85, 1.0), 0.90, Color.BLACK, 0.0, true)
	var stone_trim := _mat_tex("stone_knight_warm_gray.png", 1.6, 0.4, Color(0.80, 0.77, 0.72, 1.0), 0.92)
	var roof_slate_1x1 := _mat_tex("roof_knight_slate.png", 2.0, 2.0, Color(1.48, 1.54, 1.66, 1.0), 0.80, Color.BLACK, 0.0, true)
	var roof_ridge := _mat_tex("roof_knight_slate.png", 3.5, 0.4, Color(1.20, 1.24, 1.34, 1.0), 0.84)
	var yard_floor := _mat_tex("floor_knight_stone.png", 1.2, 2.5, Color(0.92, 0.90, 0.86, 1.0), 0.95)
	var wood_fence := _mat_tex("wood_knight_planks.png", 1.2, 0.8, Color(1.18, 1.12, 1.04, 1.0), 0.90)
	var wood_door := _mat_tex("wood_knight_planks.png", 0.9, 1.4, Color(1.06, 0.96, 0.84, 1.0), 0.88)
	var iron_mat := _mat_solid(Color(0.16, 0.17, 0.20, 1.0), 0.48, 0.68)

	# ---------------------------------------------------------
	# 1. SYMMETRICAL 2-STORY WARM-GRAY STONE MANOR HALL (3.20m x 3.10m x 3.30m)
	# ---------------------------------------------------------
	_add_box(Vector3(HALL_W, HALL_H, HALL_D), Vector3(HALL_CX, HALL_H * 0.5, HALL_CZ), stone_wall)
	# Battered stone plinth foundation + floor-division stringcourse + eave cornice
	_add_box(Vector3(HALL_W + 0.18, 0.38, HALL_D + 0.16), Vector3(HALL_CX, 0.19, HALL_CZ), stone_trim)
	_add_box(Vector3(HALL_W + 0.14, 0.14, HALL_D + 0.14), Vector3(HALL_CX, 1.68, HALL_CZ), stone_trim)
	_add_box(Vector3(HALL_W + 0.14, 0.14, HALL_D + 0.14), Vector3(HALL_CX, HALL_H - 0.04, HALL_CZ), stone_trim)
	# Front corner stone pilasters for symmetrical military manor depth
	for sx in [-1.0, 1.0]:
		_add_box(Vector3(0.24, HALL_H, 0.22), Vector3(HALL_CX + sx * (HALL_W * 0.5 - 0.10), HALL_H * 0.5, HALL_CZ + HALL_D * 0.5 - 0.04), stone_trim)

	# ---------------------------------------------------------
	# 2. PITCHED SLATE GABLE ROOF + FRONT CROSS-GABLE (NO crenellations!)
	# ---------------------------------------------------------
	var hx0: float = HALL_CX - HALL_W * 0.5 - 0.18
	var hx1: float = HALL_CX + HALL_W * 0.5 + 0.18
	var zf: float = HALL_CZ + HALL_D * 0.5 + 0.16
	var zb: float = HALL_CZ - HALL_D * 0.5 - 0.16
	var eave_y: float = HALL_H - 0.02
	var ridge_y: float = 4.72

	# Main pitched roof slopes (front facing +Z/+Y, rear facing -Z/+Y)
	_add_quad_cw(Vector3(hx0, eave_y, zf), Vector3(hx1, eave_y, zf), Vector3(hx1, ridge_y, HALL_CZ), Vector3(hx0, ridge_y, HALL_CZ), roof_slate_1x1)
	_add_quad_cw(Vector3(hx1, eave_y, zb), Vector3(hx0, eave_y, zb), Vector3(hx0, ridge_y, HALL_CZ), Vector3(hx1, ridge_y, HALL_CZ), roof_slate_1x1)
	_add_box(Vector3(hx1 - hx0 + 0.08, 0.14, 0.22), Vector3(HALL_CX, ridge_y + 0.02, HALL_CZ), roof_ridge)

	# Front cross-gable over center entrance (projection + stone triangle + twin roof slopes)
	var gx_l: float = HALL_CX - 0.88
	var gx_r: float = HALL_CX + 0.88
	var gz_f: float = HALL_CZ + HALL_D * 0.5 + 0.12
	var g_peak_y: float = 4.94
	_add_box(Vector3(1.72, HALL_H, 0.18), Vector3(HALL_CX, HALL_H * 0.5, gz_f - 0.06), stone_gable_proj)
	_add_triangle_cw(Vector3(gx_l + 0.02, HALL_H, gz_f + 0.04), Vector3(gx_r - 0.02, HALL_H, gz_f + 0.04), Vector3(HALL_CX, g_peak_y, gz_f + 0.04), stone_1x1)
	# Cross-gable roof slopes running along Z from z_front to main ridge
	_add_quad_cw(Vector3(gx_l - 0.14, HALL_H - 0.06, zb * 0.5 + gz_f * 0.5), Vector3(gx_l - 0.14, HALL_H - 0.06, gz_f + 0.14), Vector3(HALL_CX, g_peak_y + 0.06, gz_f + 0.14), Vector3(HALL_CX, g_peak_y + 0.06, HALL_CZ), roof_slate_1x1)
	_add_quad_cw(Vector3(gx_r + 0.14, HALL_H - 0.06, gz_f + 0.14), Vector3(gx_r + 0.14, HALL_H - 0.06, zb * 0.5 + gz_f * 0.5), Vector3(HALL_CX, g_peak_y + 0.06, HALL_CZ), Vector3(HALL_CX, g_peak_y + 0.06, gz_f + 0.14), roof_slate_1x1)
	_add_box(Vector3(0.18, 0.14, (gz_f + 0.16) - HALL_CZ), Vector3(HALL_CX, g_peak_y + 0.08, (gz_f + 0.16 + HALL_CZ) * 0.5), roof_ridge)

	# ---------------------------------------------------------
	# 3. BACK-LEFT CORNER STONE WATCHTOWER (1.12m x 1.32m x 4.50m + pyramidal slate roof)
	# ---------------------------------------------------------
	var tw_cx: float = -2.02
	var tw_cz: float = -2.84
	var tw_w: float = 1.12
	var tw_d: float = 1.32
	var tw_h: float = 4.50
	_add_box(Vector3(tw_w, tw_h, tw_d), Vector3(tw_cx, tw_h * 0.5, tw_cz), stone_tower)
	_add_box(Vector3(tw_w + 0.14, 0.36, tw_d + 0.14), Vector3(tw_cx, 0.18, tw_cz), stone_trim)
	_add_box(Vector3(tw_w + 0.16, 0.16, tw_d + 0.16), Vector3(tw_cx, tw_h - 0.06, tw_cz), stone_trim)
	# Pyramidal 4-sided pointed slate roof (CW triangles, ZERO flat battlements!)
	_build_pyramid_roof(Vector3(tw_cx, tw_h, tw_cz), tw_w * 0.5 + 0.18, tw_d * 0.5 + 0.18, 1.28, roof_slate_1x1)
	_add_cyl(0.03, 0.24, Vector3(tw_cx, tw_h + 1.38, tw_cz), iron_mat)

	# Warm glowing slit/arched guard windows on corner watchtower
	_add_window(Vector3(tw_cx, 3.86, tw_cz + tw_d * 0.5 + 0.02), Vector2(0.32, 0.54), stone_trim)
	_add_window(Vector3(tw_cx, 2.38, tw_cz + tw_d * 0.5 + 0.02), Vector2(0.24, 0.44), stone_trim)

	# ---------------------------------------------------------
	# 4. ARCHED OAK DOORWAY + WINDOWS + NAVY WINGED-SHIELD BANNERS + FLAME SCONCES
	# ---------------------------------------------------------
	var front_z: float = HALL_CZ + HALL_D * 0.5
	# Stone jambs & arched keystone surround centered at HALL_CX = -0.05
	_add_box(Vector3(0.20, 1.36, 0.18), Vector3(HALL_CX - 0.44, 0.68, front_z + 0.04), stone_trim)
	_add_box(Vector3(0.20, 1.36, 0.18), Vector3(HALL_CX + 0.44, 0.68, front_z + 0.04), stone_trim)
	_add_box(Vector3(1.06, 0.18, 0.20), Vector3(HALL_CX, 1.42, front_z + 0.04), stone_trim)
	_add_box(Vector3(0.76, 0.14, 0.21), Vector3(HALL_CX, 1.54, front_z + 0.04), stone_trim)
	_add_box(Vector3(0.32, 0.12, 0.22), Vector3(HALL_CX, 1.60, front_z + 0.05), stone_trim)
	# Recessed double oak door & iron hardware
	_add_box(Vector3(0.72, 1.32, 0.08), Vector3(HALL_CX, 0.68, front_z + 0.01), wood_door)
	_add_box(Vector3(0.05, 1.30, 0.04), Vector3(HALL_CX, 0.68, front_z + 0.05), iron_mat)
	for sy in [0.42, 1.02]:
		_add_box(Vector3(0.62, 0.04, 0.03), Vector3(HALL_CX, sy, front_z + 0.06), iron_mat)
	# Worn slightly uneven doorstep
	_add_box(Vector3(1.16, 0.09, 0.42), Vector3(HALL_CX, 0.045, front_z + 0.26), stone_trim, Vector3(0.0, 1.0, 0.0))

	# Five diamond-paned warm amber windows (2 flanking 1st floor, 3 across 2nd floor + gable slit)
	_add_window(Vector3(HALL_CX - 1.12, 1.02, front_z + 0.02), Vector2(0.56, 0.68), stone_trim)
	_add_window(Vector3(HALL_CX + 1.12, 1.02, front_z + 0.02), Vector2(0.56, 0.68), stone_trim)
	_add_window(Vector3(HALL_CX - 1.12, 2.42, front_z + 0.02), Vector2(0.56, 0.68), stone_trim)
	_add_window(Vector3(HALL_CX, 2.46, front_z + 0.05), Vector2(0.52, 0.64), stone_trim)
	_add_window(Vector3(HALL_CX + 1.12, 2.42, front_z + 0.02), Vector2(0.56, 0.68), stone_trim)
	_add_window(Vector3(HALL_CX, 4.02, gz_f + 0.05), Vector2(0.26, 0.42), stone_trim)

	# Unique Navy Winged-Shield Banners flanking 2nd-story center gable IN FRONT of projecting stone gable!
	var banner_z: float = gz_f + 0.08
	_add_box(Vector3(0.46, 0.04, 0.05), Vector3(HALL_CX - 0.58, 2.86, banner_z - 0.02), iron_mat)
	_add_prop_sprite(self, PROP_DIR + "banner_knight_winged_shield.png", Vector3(HALL_CX - 0.58, 2.84, banner_z), 0.78, "top", false, Color(0.96, 0.98, 1.0, 1.0))
	_add_box(Vector3(0.46, 0.04, 0.05), Vector3(HALL_CX + 0.58, 2.86, banner_z - 0.02), iron_mat)
	var b_right := _add_prop_sprite(self, PROP_DIR + "banner_knight_winged_frayed.png", Vector3(HALL_CX + 0.58, 2.84, banner_z), 0.78, "top", false, Color(0.96, 0.98, 1.0, 1.0))
	if b_right != null:
		b_right.rotation_degrees = Vector3(0.0, 0.0, -2.5)  # subtle frayed lived-in tilt

	# Twin wrought-iron entrance sconces with LayeredOrganicFlame + 1 compact front OmniLight3D
	for sx in [-0.72, 0.72]:
		var s_pos := Vector3(HALL_CX + sx, 1.22, front_z + 0.10)
		_add_box(Vector3(0.05, 0.22, 0.05), s_pos + Vector3(0.0, -0.06, -0.04), iron_mat)
		_add_box(Vector3(0.14, 0.04, 0.14), s_pos + Vector3(0.0, 0.02, 0.02), iron_mat)
		var fl := LayeredOrganicFlame.new()
		fl.configure(0.14, 0.22, 0.08, false, null, 0.0)
		fl.position = s_pos + Vector3(0.0, 0.04, 0.04)
		add_child(fl)
	var door_omni := BuildingStandards.configure_shadowless_omni(
		Vector3(HALL_CX, 1.65, front_z + 1.05),
		Color(1.0, 0.78, 0.44, 1.0),
		1.15,
		6.0,
		1.15
	)
	add_child(door_omni)

	# ---------------------------------------------------------
	# 5. COMPACT FENCED TRAINING YARD ON RIGHT SIDE (1.13m x 2.55m)
	# ---------------------------------------------------------
	var y_x0: float = 1.55
	var y_x1: float = 2.66
	var y_cx: float = (y_x0 + y_x1) * 0.5
	var y_z0: float = -2.88
	var y_z1: float = -0.35
	var y_cz: float = (y_z0 + y_z1) * 0.5
	var y_w: float = y_x1 - y_x0
	var y_d: float = y_z1 - y_z0
	_add_box(Vector3(y_w, 0.06, y_d), Vector3(y_cx, 0.03, y_cz), yard_floor, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Low wooden fence perimeter with crooked corner post + front training gap
	for pz in [y_z0, -1.62, y_z1]:
		_add_box(Vector3(0.09, 0.74, 0.09), Vector3(y_x1 - 0.04, 0.37, pz), wood_fence, Vector3(0.0, 0.0, -3.0 if pz == y_z1 else 1.5))
	_add_box(Vector3(0.09, 0.74, 0.09), Vector3(y_x0 + 0.14, 0.37, y_z1), wood_fence)
	_add_box(Vector3(0.07, 0.06, y_d), Vector3(y_x1 - 0.04, 0.56, y_cz), wood_fence)
	_add_box(Vector3(0.07, 0.06, y_d), Vector3(y_x1 - 0.04, 0.28, y_cz), wood_fence)
	_add_box(Vector3(y_w * 0.45, 0.06, 0.07), Vector3(y_x1 - y_w * 0.22, 0.54, y_z1), wood_fence)
	_add_box(Vector3(y_w * 0.45, 0.06, 0.07), Vector3(y_x1 - y_w * 0.22, 0.28, y_z1), wood_fence)

	# Practice dummy, wooden sword rack & small supply chest inside right training yard
	_add_prop_sprite(self, PROP_DIR + "prop_knight_dummy.png", Vector3(2.14, 0.06, -1.15), 1.10, "bottom", true, Color(0.95, 0.93, 0.90, 1.0))
	_add_prop_sprite(self, PROP_DIR + "prop_knight_sword_rack.png", Vector3(1.98, 0.06, -2.25), 0.78, "bottom", false, Color(0.94, 0.92, 0.90, 1.0))
	_add_prop_sprite(self, PROP_DIR + "prop_knight_chest.png", Vector3(2.38, 0.06, -2.52), 0.56, "bottom", false, Color(0.94, 0.92, 0.90, 1.0))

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
