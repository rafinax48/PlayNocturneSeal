extends Node3D

const TEX_DIR := "res://assets/buildings/textures/"
const PROP_DIR := "res://assets/buildings/props/"
const SOFT_GLOW_PATH := "res://assets/textures/hd2d/soft_glow.png"

# Exact city lot cottage_se: 5.40m (-2.70..+2.70) x 3.60m (0.0..-3.60)
# Simplified rounded-corner cottage body via 8-sided chamfered octagonal footprint:
# - Body: 4.64m wide (-2.32..+2.32) x 2.96m deep (-0.18..-3.14) x 2.24m tall, chamfer = 0.44m
# - Eave hip roof: 5.16m wide (-2.58..+2.58) x 3.48m deep (+0.08..-3.40), peak 3.74m
# - Brick chimney top: 4.38m + particle smoke plume
const LOT_W := 5.40
const LOT_D := 3.60
const BODY_W := 4.64
const BODY_D := 2.96
const BODY_CZ := -1.66
const CHAMFER := 0.44
const WALL_H := 2.24

var _tex_cache: Dictionary = {}


func _ready() -> void:
	# Door label sits cleanly high on the mossy brown roof slope above door, lantern & hanging bread sign
	set_meta(&"door_label_y", 2.74)
	set_meta(&"door_label_z", -0.10)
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
	one_to_one: bool = false
) -> StandardMaterial3D:
	var tex := _load_tex(TEX_DIR + fname)
	var uvs: Vector2 = Vector2.ONE if one_to_one else BuildingStandards.uv_scale_for_surface(surf_w, surf_h, 64.0)
	var m := BuildingStandards.make_nearest_material(tex, null, tint, uvs, roughness, false, Color.BLACK, 0.0)
	m.metallic_specular = 0.0
	m.emission_enabled = false
	return m


func _mat_solid(col: Color, roughness: float = 0.86, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = roughness
	m.metallic = metallic
	m.metallic_specular = 0.08 if metallic == 0.0 else 0.50
	return m


func _build_exterior() -> void:
	var brick_1x1 := _mat_tex("brick_red_oven.png", 2.0, 2.0, Color(0.96, 0.84, 0.78, 1.0), 0.93, true)
	var brick_chimney := _mat_tex("brick_red_oven.png", 0.66, 2.15, Color(0.92, 0.80, 0.74, 1.0), 0.93)
	var plaster_1x1 := _mat_tex("plaster_bakery_peeling.png", 2.0, 2.0, Color(0.88, 0.83, 0.76, 1.0), 0.94, true)
	var stone_plinth_1x1 := _mat_tex("stone_foundation_dark.png", 2.0, 2.0, Color(1.10, 1.08, 1.04, 1.0), 0.94, true)
	var stone_trim := _mat_tex("stone_knight_exterior.png", 1.2, 0.4, Color(0.90, 0.88, 0.85, 1.0), 0.92)
	var roof_1x1 := _mat_tex("roof_bakery_brown_shingles.png", 2.0, 2.0, Color(0.92, 0.86, 0.80, 1.0), 0.91, true)
	var roof_ridge_mat := _mat_tex("roof_bakery_brown_shingles.png", 2.5, 0.35, Color(0.66, 0.62, 0.56, 1.0), 0.92)
	var awning_mat: Material
	var cloth_sh := load("res://assets/shaders/cloth_banner_sway.gdshader") as Shader
	if cloth_sh != null:
		var asm := ShaderMaterial.new()
		asm.shader = cloth_sh
		asm.set_shader_parameter("albedo_tex", _load_tex(TEX_DIR + "awning_bakery_stripes.png"))
		asm.set_shader_parameter("albedo_tint", Color(0.84, 0.80, 0.76, 1.0))
		asm.set_shader_parameter("uv_scale", Vector2(2.0, 2.0))
		asm.set_shader_parameter("sway_amp", 0.032)
		awning_mat = asm
	else:
		var am := _mat_tex("awning_bakery_stripes.png", 2.0, 2.0, Color(0.84, 0.80, 0.76, 1.0), 0.94, true)
		am.cull_mode = BaseMaterial3D.CULL_DISABLED
		awning_mat = am
	var door_mat := _mat_tex("door_bakery_arched.png", 2.0, 2.0, Color(0.96, 0.90, 0.84, 1.0), 0.88, true)
	var wood_trim := _mat_tex("wood_dark_beams.png", 1.4, 0.6, Color(0.92, 0.86, 0.80, 1.0), 0.90)
	var iron_mat := _mat_solid(Color(0.16, 0.17, 0.20, 1.0), 0.48, 0.68)

	# ---------------------------------------------------------
	# 1. CHAMFERED 8-SIDED ROUNDED-CORNER COTTAGE BODY (4.64m x 2.96m x 2.24m)
	# ---------------------------------------------------------
	# Dark stone plinth (0.00..0.24m, +0.05m outset)
	_build_chamfer_ring(BODY_W * 0.5 + 0.05, BODY_D * 0.5 + 0.05, BODY_CZ, CHAMFER + 0.02, 0.0, 0.24, stone_plinth_1x1)
	# Red brick lower wainscot (0.24..0.76m, +0.02m outset)
	_build_chamfer_ring(BODY_W * 0.5 + 0.02, BODY_D * 0.5 + 0.02, BODY_CZ, CHAMFER + 0.01, 0.24, 0.76, brick_1x1)
	# Warm cream plaster upper walls (0.76..2.24m)
	_build_chamfer_ring(BODY_W * 0.5, BODY_D * 0.5, BODY_CZ, CHAMFER, 0.76, WALL_H, plaster_1x1)
	# Dark timber eave fascia ring
	_build_chamfer_ring(BODY_W * 0.5 + 0.04, BODY_D * 0.5 + 0.04, BODY_CZ, CHAMFER + 0.02, WALL_H - 0.08, WALL_H + 0.03, wood_trim)

	# 3. Asymmetric exposed red-brick peeling plaster decals (tanda pemakaian)
	var front_z: float = BODY_CZ + BODY_D * 0.5
	var p1 := _add_prop_sprite(self, PROP_DIR + "decal_peeling_brick.png", Vector3(-1.82, 1.15, front_z + 0.016), 0.72, "center", false, Color(1.02, 0.96, 0.92, 1.0))
	if p1 != null:
		p1.shaded = true
	var p2 := _add_prop_sprite(self, PROP_DIR + "decal_peeling_brick.png", Vector3(0.32, 1.84, front_z + 0.016), 0.52, "center", false, Color(1.02, 0.96, 0.92, 1.0))
	if p2 != null:
		p2.flip_h = true
		p2.shaded = true
	var p3 := _add_prop_sprite(self, PROP_DIR + "decal_peeling_brick.png", Vector3(2.12, 1.12, front_z - 0.22), 0.48, "center", false, Color(1.02, 0.96, 0.92, 1.0))
	if p3 != null:
		p3.rotation_degrees = Vector3(0.0, 45.0, 0.0)
		p3.shaded = true

	# ---------------------------------------------------------
	# 2. WARM BROWN SHINGLE HIP ROOF (5.16m x 3.48m eave -> ridge 3.74m)
	# ---------------------------------------------------------
	var rx_e: float = 2.58
	var rz_e: float = 1.74
	var r_ch: float = 0.54
	var eave_y: float = WALL_H - 0.10
	var ridge_y: float = 3.74
	var ridge_hx: float = 1.18

	var ef_l := Vector3(-rx_e + r_ch, eave_y, BODY_CZ + rz_e)
	var ef_r := Vector3(rx_e - r_ch, eave_y, BODY_CZ + rz_e)
	var er_f := Vector3(rx_e, eave_y, BODY_CZ + rz_e - r_ch)
	var er_b := Vector3(rx_e, eave_y, BODY_CZ - rz_e + r_ch)
	var eb_r := Vector3(rx_e - r_ch, eave_y, BODY_CZ - rz_e)
	var eb_l := Vector3(-rx_e + r_ch, eave_y, BODY_CZ - rz_e)
	var el_b := Vector3(-rx_e, eave_y, BODY_CZ - rz_e + r_ch)
	var el_f := Vector3(-rx_e, eave_y, BODY_CZ + rz_e - r_ch)
	var rl := Vector3(-ridge_hx, ridge_y, BODY_CZ)
	var rr := Vector3(ridge_hx, ridge_y, BODY_CZ)

	# Front & Back hip slopes (strictly CW viewed from outside)
	_add_quad_cw(ef_l, ef_r, rr, rl, roof_1x1)
	_add_quad_cw(eb_r, eb_l, rl, rr, roof_1x1)
	# Right hip & chamfer triangles
	_add_triangle_cw(ef_r, er_f, rr, roof_1x1)
	_add_triangle_cw(er_f, er_b, rr, roof_1x1)
	_add_triangle_cw(er_b, eb_r, rr, roof_1x1)
	# Left hip & chamfer triangles
	_add_triangle_cw(eb_l, el_b, rl, roof_1x1)
	_add_triangle_cw(el_b, el_f, rl, roof_1x1)
	_add_triangle_cw(el_f, ef_l, rl, roof_1x1)
	# Ridge beam cap
	_add_box(Vector3(ridge_hx * 2.0 + 0.14, 0.14, 0.24), Vector3(0.0, ridge_y + 0.03, BODY_CZ), roof_ridge_mat)

	# ---------------------------------------------------------
	# 3. LARGE RED-BRICK CHIMNEY + RISING PARTICLE SMOKE (x = +1.42, z = -1.78)
	# ---------------------------------------------------------
	var ch_pos := Vector3(1.42, 0.0, BODY_CZ - 0.12)
	_add_box(Vector3(0.66, 2.15, 0.66), Vector3(ch_pos.x, 3.22, ch_pos.z), brick_chimney)
	_add_box(Vector3(0.78, 0.14, 0.78), Vector3(ch_pos.x, 4.30, ch_pos.z), stone_trim)
	_add_box(Vector3(0.42, 0.06, 0.42), Vector3(ch_pos.x, 4.38, ch_pos.z), _mat_solid(Color(0.09, 0.08, 0.08, 1.0), 0.96))
	_add_chimney_smoke(Vector3(ch_pos.x, 4.44, ch_pos.z))

	# ---------------------------------------------------------
	# 4. WIDE BAKERY DISPLAY WINDOW + STRIPED AWNING (left-front x = -0.80)
	# ---------------------------------------------------------
	var win_cx: float = -0.80
	var win_cy: float = 1.24
	var win_z: float = front_z + 0.025
	# Sill, posts, header
	_add_box(Vector3(1.94, 0.09, 0.18), Vector3(win_cx, win_cy - 0.50, win_z + 0.03), wood_trim)
	_add_box(Vector3(1.94, 0.08, 0.14), Vector3(win_cx, win_cy + 0.50, win_z + 0.02), wood_trim)
	for px in [-0.94, -0.58, 0.58, 0.94]:
		_add_box(Vector3(0.07, 1.02, 0.12), Vector3(win_cx + px, win_cy, win_z + 0.02), wood_trim)

	# Center glowing bread-shelf sprite + flanking golden diamond panes (muted glow, never blown out)
	_add_unshaded_pane(PROP_DIR + "prop_bakery_display_window_bread.png", Vector3(win_cx, win_cy, win_z + 0.01), Vector2(1.12, 0.88), Color(0.92, 0.86, 0.78, 1.0))
	for sx in [-0.76, 0.76]:
		_add_unshaded_pane(TEX_DIR + "window_knight_diamond.png", Vector3(win_cx + sx, win_cy, win_z + 0.01), Vector2(0.32, 0.88), Color(0.94, 0.84, 0.68, 1.0))

	# Sloped striped cloth awning cleanly above window sightline (y = 2.10 -> 1.74, never obscures bread!)
	var awn := MeshInstance3D.new()
	var aq := QuadMesh.new()
	aq.size = Vector2(2.08, 0.70)
	awn.mesh = aq
	awn.material_override = awning_mat
	awn.position = Vector3(win_cx, 1.92, front_z + 0.25)
	awn.rotation_degrees = Vector3(-56.0, 0.0, 0.0)
	awn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(awn)
	# Awning iron support brackets
	for bx in [win_cx - 0.94, win_cx + 0.94]:
		_add_box(Vector3(0.05, 0.05, 0.52), Vector3(bx, 1.82, front_z + 0.22), iron_mat, Vector3(20.0, 0.0, 0.0))

	# ---------------------------------------------------------
	# 5. STANDARDIZED ARCHED DOORWAY + CLEAN ARCH CAP + WALL LANTERN (right-front x = +1.08)
	# ---------------------------------------------------------
	var door_x: float = 1.08
	BuildingStandards.build_standard_door_assembly(
		self,
		Vector3(door_x, 0.06, front_z),
		Vector2(0.84, 1.40),
		door_mat,
		wood_trim,
		stone_trim,
		iron_mat,
		false
	)
	# Simplified clean 3-stone arched lintel cap (replaces cluttered 7-block collar & 13 bright studs)
	_add_box(Vector3(0.30, 0.12, 0.16), Vector3(door_x - 0.34, 1.54, front_z + 0.07), stone_trim, Vector3(0.0, 0.0, 14.0))
	_add_box(Vector3(0.32, 0.14, 0.17), Vector3(door_x, 1.60, front_z + 0.08), stone_trim)
	_add_box(Vector3(0.30, 0.12, 0.16), Vector3(door_x + 0.34, 1.54, front_z + 0.07), stone_trim, Vector3(0.0, 0.0, -14.0))

	# Simple recessed upper door pane (clean glass, thin iron cross, no bulky frame or stud clutter)
	var glass_y: float = 1.24
	var glass_z: float = front_z + 0.095
	_add_unshaded_pane(TEX_DIR + "window_knight_diamond.png", Vector3(door_x, glass_y, glass_z + 0.008), Vector2(0.24, 0.20), Color(0.94, 0.80, 0.46, 1.0))
	_add_box(Vector3(0.25, 0.022, 0.02), Vector3(door_x, glass_y, glass_z + 0.014), iron_mat)
	_add_box(Vector3(0.022, 0.21, 0.02), Vector3(door_x, glass_y, glass_z + 0.014), iron_mat)

	# Wrought-iron hanging lantern beside door + LayeredOrganicFlame + calm warm OmniLight3D
	var lan_pos := Vector3(door_x + 0.68, 1.48, front_z + 0.16)
	_add_box(Vector3(0.05, 0.05, 0.22), lan_pos + Vector3(0.0, 0.16, -0.06), iron_mat)
	_add_box(Vector3(0.22, 0.06, 0.22), lan_pos + Vector3(0.0, 0.13, 0.02), iron_mat)
	_add_box(Vector3(0.18, 0.04, 0.18), lan_pos + Vector3(0.0, -0.10, 0.02), iron_mat)
	var lan_fl := LayeredOrganicFlame.new()
	lan_fl.configure(0.14, 0.22, 0.08, false, null, 0.0)
	lan_fl.position = lan_pos + Vector3(0.0, -0.05, 0.02)
	add_child(lan_fl)

	var bakery_omni := BuildingStandards.configure_shadowless_omni(
		Vector3(0.15, 1.48, front_z + 1.05),
		Color(1.0, 0.80, 0.50, 1.0),
		0.76,
		5.6,
		1.25
	)
	add_child(bakery_omni)

	# ---------------------------------------------------------
	# 6. HANGING WHEAT-BREAD SIGNBOARD + ASYMMETRIC FRONT-LEFT PROPS (flush atop sidewalk y=0.12)
	# ---------------------------------------------------------
	_add_box(Vector3(0.56, 0.05, 0.05), Vector3(2.38, 1.56, -0.56), iron_mat, Vector3(0.0, 18.0, 0.0))
	_add_prop_sprite(self, PROP_DIR + "sign_bakery_wheat_bread.png", Vector3(2.44, 1.24, -0.54), 0.56, "center", false, Color(0.95, 0.90, 0.84, 1.0))

	_add_prop_sprite(self, PROP_DIR + "prop_bakery_firewood_stack.png", Vector3(-1.92, 0.12, front_z + 0.26), 0.46, "bottom", false, Color(0.98, 0.95, 0.90, 1.0))
	_add_prop_sprite(self, PROP_DIR + "prop_bakery_flour_sack_tied.png", Vector3(-1.38, 0.12, front_z + 0.28), 0.52, "bottom", false, Color(1.00, 0.98, 0.94, 1.0))
	_add_prop_sprite(self, PROP_DIR + "prop_bakery_bread_basket.png", Vector3(-0.92, 0.12, front_z + 0.26), 0.44, "bottom", false, Color(1.02, 0.98, 0.92, 1.0))
	# Tahap 15A anti-slop wear: subtle chimney soot band + pale spilled flour dust (reuses iron_mat & plaster_1x1 -> 0 extra DC!)
	_add_box(Vector3(0.48, 0.44, 0.03), Vector3(ch_pos.x + 0.06, 3.86, ch_pos.z + 0.34), iron_mat, Vector3(0.0, 0.0, -3.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.46, 0.012, 0.32), Vector3(-1.26, 0.126, front_z + 0.44), plaster_1x1, Vector3(0.0, 18.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.28, 0.012, 0.22), Vector3(0.76, 0.126, front_z + 0.26), plaster_1x1, Vector3(0.0, -22.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# ---------------------------------------------------------
	# 7. FULL-LOT COLLIDER (4.68m x 3.6m x 3.00m centered at cottage footprint)
	# ---------------------------------------------------------
	var body := StaticBody3D.new()
	body.name = "CottageSeExteriorCollider"
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(BODY_W + 0.04, 3.8, BODY_D + 0.06)
	cs.shape = shape
	cs.position = Vector3(0.0, 1.9, BODY_CZ)
	body.add_child(cs)
	add_child(body)


func _build_chamfer_ring(hw: float, hd: float, cz: float, ch: float, y0: float, y1: float, mat: Material) -> void:
	# Vertices ordered CCW top-down around Y+ so consecutive edges run left-to-right viewed from outside (strictly CW front faces!)
	var pts: Array[Vector2] = [
		Vector2(-hw + ch, cz + hd),
		Vector2(hw - ch, cz + hd),
		Vector2(hw, cz + hd - ch),
		Vector2(hw, cz - hd + ch),
		Vector2(hw - ch, cz - hd),
		Vector2(-hw + ch, cz - hd),
		Vector2(-hw, cz - hd + ch),
		Vector2(-hw, cz + hd - ch),
	]
	for i in range(pts.size()):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % pts.size()]
		var p_bl := Vector3(a.x, y0, a.y)
		var p_br := Vector3(b.x, y0, b.y)
		var p_tr := Vector3(b.x, y1, b.y)
		var p_tl := Vector3(a.x, y1, a.y)
		_add_quad_cw(p_bl, p_br, p_tr, p_tl, mat, 0.5, 0.5)


func _add_chimney_smoke(pos: Vector3) -> void:
	var puffs := CPUParticles3D.new()
	puffs.name = "ChimneySmoke"
	puffs.position = pos
	puffs.amount = 18
	puffs.lifetime = 3.6
	puffs.preprocess = 2.6
	puffs.speed_scale = 0.85
	puffs.explosiveness = 0.0
	puffs.randomness = 0.35
	puffs.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	puffs.emission_sphere_radius = 0.14
	puffs.direction = Vector3(0.24, 1.0, -0.05)
	puffs.spread = 15.0
	puffs.gravity = Vector3(0.08, 0.14, 0.0)
	puffs.initial_velocity_min = 0.42
	puffs.initial_velocity_max = 0.72

	var sc_curve := Curve.new()
	sc_curve.add_point(Vector2(0.0, 0.38))
	sc_curve.add_point(Vector2(0.45, 0.78))
	sc_curve.add_point(Vector2(1.0, 1.18))
	puffs.scale_amount_min = 0.48
	puffs.scale_amount_max = 0.68
	puffs.scale_amount_curve = sc_curve

	var col_grad := Gradient.new()
	col_grad.add_point(0.0, Color(0.84, 0.84, 0.88, 0.48))
	col_grad.add_point(0.55, Color(0.76, 0.78, 0.84, 0.28))
	col_grad.add_point(1.0, Color(0.70, 0.74, 0.82, 0.0))
	puffs.color_ramp = col_grad

	var mat := StandardMaterial3D.new()
	var glow_tex := _load_tex(SOFT_GLOW_PATH)
	if glow_tex != null:
		mat.albedo_texture = glow_tex
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var q := QuadMesh.new()
	q.size = Vector2(0.95, 0.95)
	q.material = mat
	puffs.mesh = q
	puffs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(puffs)


func _add_unshaded_pane(tex_path: String, pos: Vector3, size_m: Vector2, tint: Color) -> void:
	var tex := _load_tex(tex_path)
	if tex == null:
		return
	var q := QuadMesh.new()
	q.size = size_m
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.albedo_color = tint
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = m
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _add_quad_cw(p_bl: Vector3, p_br: Vector3, p_tr: Vector3, p_tl: Vector3, mat: Material, u_mul: float = 0.5, v_mul: float = 0.5) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := (p_br - p_bl).cross(p_tl - p_bl).normalized()
	var u_len: float = p_bl.distance_to(p_br) * u_mul
	var v_len: float = p_bl.distance_to(p_tl) * v_mul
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
