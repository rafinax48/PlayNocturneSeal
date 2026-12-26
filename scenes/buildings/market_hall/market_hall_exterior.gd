extends Node3D

const TEX_DIR := "res://assets/buildings/textures/"
const PROP_DIR := "res://assets/buildings/props/"

# Exact city lot market_hall: 5.80m (-2.90..+2.90) x 4.40m (0.0..-4.40) on Upper Row (y = 0.0)
# - Stone terrace: 5.50m x 3.90m x 0.24m
# - Open-air timber pavilion (NO solid front wall): 4 front oak pillars, open side stall bays
# - Broad low-slung layered patchwork tent roof: eave 5.72m x 4.28m at y=2.40m -> twin peaks y=3.68m
const LOT_W := 5.80
const LOT_D := 4.40
const TERRACE_W := 5.50
const TERRACE_D := 3.90
const TERRACE_CZ := -2.20
const EAVE_Y := 2.40
const PEAK_Y := 3.68

var _tex_cache: Dictionary = {}


func _ready() -> void:
	# Label sits cleanly high on upper patchwork tent roof, clear of valance, lampions, archway & double gates
	set_meta(&"door_label_y", 3.30)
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


func _mat_tex(
	fname: String,
	surf_w: float,
	surf_h: float,
	tint: Color = Color.WHITE,
	roughness: float = 0.90,
	one_to_one: bool = false
) -> StandardMaterial3D:
	var tex := _load_tex(TEX_DIR + fname)
	var uvs: Vector2 = Vector2.ONE if one_to_one else BuildingStandards.uv_scale_for_surface(surf_w, surf_h, 64.0)
	var m := BuildingStandards.make_nearest_material(tex, null, tint, uvs, roughness, false, Color.BLACK, 0.0)
	m.metallic_specular = 0.0
	m.emission_enabled = false
	return m


func _mat_solid(col: Color, roughness: float = 0.86, metallic: float = 0.0, em_energy: float = 0.0, em_col: Color = Color.BLACK) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = roughness
	m.metallic = metallic
	m.metallic_specular = 0.0 if metallic == 0.0 else 0.50
	if em_energy > 0.0:
		m.emission_enabled = true
		m.emission = em_col
		m.emission_energy_multiplier = em_energy
	return m


func _build_exterior() -> void:
	var stone_terrace := _mat_tex("floor_market_cobble_worn.png", TERRACE_W, TERRACE_D, Color(0.86, 0.88, 0.86, 1.0), 0.94)
	var stone_trim := _mat_tex("stone_knight_exterior.png", 1.8, 0.5, Color(0.82, 0.82, 0.80, 1.0), 0.92)
	var wood_dark := _mat_tex("wood_dark_beams.png", 1.2, 2.2, Color(0.88, 0.82, 0.76, 1.0), 0.90)
	var wood_counter := _mat_tex("wood_floor_warm.png", 1.6, 0.8, Color(0.86, 0.80, 0.74, 1.0), 0.90)
	var plaster_inner := _mat_tex("plaster_bakery_peeling.png", 5.2, 2.2, Color(0.56, 0.52, 0.46, 1.0), 0.95)
	var tent_1x1 := _mat_tex("tent_market_patchwork.png", 2.0, 2.0, Color(0.90, 0.88, 0.84, 1.0), 0.94, true)
	tent_1x1.cull_mode = BaseMaterial3D.CULL_DISABLED
	var tent_layer := _mat_tex("tent_market_patchwork.png", 2.8, 1.4, Color(0.82, 0.78, 0.74, 1.0), 0.94, true)
	tent_layer.cull_mode = BaseMaterial3D.CULL_DISABLED
	var door_gate_mat := _mat_tex("door_market_double_gate.png", 2.0, 2.0, Color(0.84, 0.78, 0.72, 1.0), 0.90, true)
	var iron_mat := _mat_solid(Color(0.16, 0.17, 0.20, 1.0), 0.48, 0.68)
	var lampion_mat := _mat_solid(Color(1.0, 0.78, 0.36, 1.0), 0.4, 0.0, 0.92, Color(1.0, 0.68, 0.26, 1.0))

	# ---------------------------------------------------------
	# 1. MOSSY STONE TERRACE (5.50m x 3.90m x 0.24m)
	# ---------------------------------------------------------
	_add_box(Vector3(TERRACE_W, 0.24, TERRACE_D), Vector3(0.0, 0.12, TERRACE_CZ), stone_terrace)
	# Front stone entrance step
	_add_box(Vector3(1.88, 0.14, 0.52), Vector3(0.0, 0.07, -0.02), stone_trim)

	# ---------------------------------------------------------
	# 2. OPEN-AIR TIMBER PAVILION (NO SOLID FRONT WALL!)
	# ---------------------------------------------------------
	# Back & side enclosing timber-plaster walls (recessed deep so front bays open straight into stalls)
	_add_box(Vector3(5.26, 2.28, 0.22), Vector3(0.0, 1.38, -3.96), plaster_inner)
	_add_box(Vector3(0.22, 2.28, 3.56), Vector3(-2.52, 1.38, -2.18), wood_dark)
	_add_box(Vector3(0.22, 2.28, 3.56), Vector3(2.52, 1.38, -2.18), wood_dark)

	# Warm golden interior backdrop behind archway so pavilion reads cozy & alive inside
	var warm_back := _mat_solid(Color(0.58, 0.42, 0.24, 1.0), 0.90, 0.0, 0.32, Color(0.95, 0.62, 0.26, 1.0))
	_add_box(Vector3(1.48, 1.56, 0.08), Vector3(0.0, 1.62, -2.85), warm_back, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# 4 Sturdy front oak pillars on stone bases + Tahap 15A worn rope-lashing bands & scuff collars
	var rope_mat := _mat_solid(Color(0.46, 0.36, 0.24, 1.0), 0.94)
	for pi_idx in range(4):
		var px: float = [-2.42, -0.82, 0.82, 2.42][pi_idx]
		_add_box(Vector3(0.32, 0.24, 0.32), Vector3(px, 0.34, -0.36), stone_trim)
		_add_box(Vector3(0.22, 2.08, 0.22), Vector3(px, 1.46, -0.36), wood_dark)
		# Asymmetric rope wrap / iron repair strap showing weathered merchant use
		var band_y: float = [0.68, 1.82, 1.24, 0.74][pi_idx]
		var band_m: Material = rope_mat if (pi_idx % 2 == 0) else iron_mat
		_add_box(Vector3(0.25, 0.11, 0.25), Vector3(px, band_y, -0.36), band_m, Vector3(0.0, 0.0, 4.0 if pi_idx == 1 else -3.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	# Heavy front eave crossbeam
	_add_box(Vector3(5.32, 0.18, 0.24), Vector3(0.0, EAVE_Y - 0.06, -0.36), wood_dark)

	# Left & right open front stall counters with visible goods inside
	for side_x in [-1.62, 1.62]:
		_add_box(Vector3(1.40, 0.68, 0.64), Vector3(side_x, 0.58, -0.62), wood_counter)
		_add_box(Vector3(1.48, 0.08, 0.72), Vector3(side_x, 0.94, -0.62), wood_dark)

	# Open market goods clearly visible on counters & deeper inside pavilion bays
	_add_prop_sprite(self, PROP_DIR + "prop_market_spice_baskets.png", Vector3(-1.55, 0.96, -0.62), 0.58, "bottom", false, Color(1.02, 0.98, 0.94, 1.0))
	_add_prop_sprite(self, PROP_DIR + "prop_market_crates_stack.png", Vector3(-1.95, 0.96, -1.35), 0.78, "bottom", false, Color(0.95, 0.90, 0.86, 1.0))
	_add_prop_sprite(self, PROP_DIR + "prop_market_fabric_rolls.png", Vector3(1.58, 0.96, -0.64), 0.66, "bottom", false, Color(1.02, 0.98, 0.94, 1.0))
	_add_prop_sprite(self, PROP_DIR + "prop_market_jewelry_scale.png", Vector3(1.18, 0.96, -0.58), 0.36, "bottom", false, Color(1.05, 1.00, 0.92, 1.0))

	# ---------------------------------------------------------
	# 3. BROAD LAYERED PATCHWORK TENT ROOF (5.72m x 4.28m, twin peaks y=3.68m)
	# ---------------------------------------------------------
	var hx: float = 2.86
	var zf: float = -0.06
	var zb: float = -4.34
	var rl := Vector3(-1.12, PEAK_Y, TERRACE_CZ)
	var rr := Vector3(1.12, PEAK_Y, TERRACE_CZ)
	var ef_l := Vector3(-hx, EAVE_Y, zf)
	var ef_r := Vector3(hx, EAVE_Y, zf)
	var eb_r := Vector3(hx, EAVE_Y, zb)
	var eb_l := Vector3(-hx, EAVE_Y, zb)

	_add_quad_cw(ef_l, ef_r, rr, rl, tent_1x1, 0.5, 0.5)
	_add_quad_cw(eb_r, eb_l, rl, rr, tent_1x1, 0.5, 0.5)
	_add_triangle_cw(ef_r, eb_r, rr, tent_1x1)
	_add_triangle_cw(eb_l, ef_l, rl, tent_1x1)

	# Second overlapping draped cloth layer along front center slope — shifted slightly off-center (Tahap 15A!)
	_add_quad_cw(
		Vector3(-1.58, EAVE_Y + 0.42, zf + 0.02 - 0.62),
		Vector3(1.26, EAVE_Y + 0.47, zf + 0.02 - 0.62),
		Vector3(0.96, PEAK_Y + 0.05, TERRACE_CZ),
		Vector3(-1.14, PEAK_Y + 0.05, TERRACE_CZ),
		tent_layer, 0.5, 0.5
	)
	# Tahap 15A Anti-Slop: textured woven cloth patches (pixel-art grain!) breaking up checkerboard tent roof regularity!
	var patch_olive := _mat_tex("tent_market_patchwork.png", 1.2, 0.8, Color(0.54, 0.66, 0.50, 1.0), 0.96, true)
	patch_olive.uv1_scale = Vector3(0.45, 0.45, 1.0)
	patch_olive.uv1_offset = Vector3(0.18, 0.12, 0.0)
	var patch_rust := _mat_tex("tent_market_patchwork.png", 1.0, 0.7, Color(0.76, 0.44, 0.42, 1.0), 0.96, true)
	patch_rust.uv1_scale = Vector3(0.42, 0.42, 1.0)
	patch_rust.uv1_offset = Vector3(0.52, 0.34, 0.0)
	var patch_ochre := _mat_tex("tent_market_patchwork.png", 1.1, 0.6, Color(0.86, 0.72, 0.48, 1.0), 0.96, true)
	patch_ochre.uv1_scale = Vector3(0.48, 0.40, 1.0)
	patch_ochre.uv1_offset = Vector3(0.32, 0.64, 0.0)
	var slope_pitch: float = rad_to_deg(atan2(PEAK_Y - EAVE_Y, zf - TERRACE_CZ))
	_add_box(Vector3(1.14, 0.028, 0.72), Vector3(-1.72, 2.86, -0.84), patch_olive, Vector3(slope_pitch, 0.0, 2.5), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.86, 0.028, 0.58), Vector3(1.66, 3.04, -1.16), patch_rust, Vector3(slope_pitch, 0.0, -3.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.98, 0.028, 0.52), Vector3(0.58, 2.66, -0.48), patch_ochre, Vector3(slope_pitch, 0.0, 1.5), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.76, 0.028, 0.48), Vector3(-0.88, 2.62, -0.42), patch_rust, Vector3(slope_pitch, 0.0, -2.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Ridge beam & twin tent pole finials
	_add_box(Vector3(2.44, 0.14, 0.16), Vector3(0.0, PEAK_Y + 0.04, TERRACE_CZ), wood_dark)
	for px in [-1.12, 1.12]:
		_add_box(Vector3(0.16, 0.34, 0.16), Vector3(px, PEAK_Y + 0.16, TERRACE_CZ), wood_dark)

	# Split front valance cloth: main strip + ONE sagging/crooked stitched panel on left bay!
	_add_box(Vector3(3.74, 0.16, 0.06), Vector3(0.96, EAVE_Y - 0.08, zf - 0.02), tent_layer)
	_add_box(Vector3(1.94, 0.22, 0.07), Vector3(-1.86, EAVE_Y - 0.13, zf), patch_olive, Vector3(0.0, 0.0, -3.5), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# ---------------------------------------------------------
	# 4. STANDARDIZED DOUBLE-GATE ENTRANCE + ARCHWAY + THRESHOLD LIGHT
	# ---------------------------------------------------------
	BuildingStandards.build_standard_door_assembly(
		self,
		Vector3(0.0, 0.14, -0.34),
		Vector2(1.18, 1.38),
		door_gate_mat,
		wood_dark,
		stone_trim,
		iron_mat,
		true
	)
	# Curved stone-and-timber archway spanning above double gates
	for k in range(-3, 4):
		var t_ang: float = float(k) * 0.28
		var ax: float = sin(t_ang) * 0.72
		var ay: float = 1.66 + cos(t_ang) * 0.42
		var v_mat: Material = stone_trim if k == 0 else wood_dark
		_add_box(Vector3(0.24, 0.16, 0.20), Vector3(ax, ay, -0.26), v_mat, Vector3(0.0, 0.0, -rad_to_deg(t_ang)))

	# Twin wrought-iron archway lanterns with LayeredOrganicFlame
	for sx in [-0.82, 0.82]:
		var lpos := Vector3(sx, 1.56, -0.18)
		_add_box(Vector3(0.05, 0.05, 0.20), lpos + Vector3(0.0, 0.14, -0.06), iron_mat)
		_add_box(Vector3(0.20, 0.05, 0.20), lpos + Vector3(0.0, 0.11, 0.02), iron_mat)
		_add_box(Vector3(0.16, 0.04, 0.16), lpos + Vector3(0.0, -0.10, 0.02), iron_mat)
		var fl := LayeredOrganicFlame.new()
		fl.configure(0.13, 0.20, 0.07, false, null, 0.0)
		fl.position = lpos + Vector3(0.0, -0.06, 0.02)
		add_child(fl)

	# STRICT 2 OmniLight3Ds total (compact range so sidewalk/terrace stays <= 8 lights)
	add_child(BuildingStandards.configure_shadowless_omni(
		Vector3(0.0, 1.50, 0.72),
		Color(1.0, 0.82, 0.50, 1.0),
		0.76,
		4.6,
		1.28
	))
	add_child(BuildingStandards.configure_shadowless_omni(
		Vector3(0.0, 2.00, -1.65),
		Color(1.0, 0.78, 0.44, 1.0),
		0.95,
		4.8,
		1.24
	))

	# ---------------------------------------------------------
	# 5. EMISSIVE-ONLY LAMPION STRINGS (12 meshes, ZERO OmniLight3D per lampion!)
	# ---------------------------------------------------------
	var bay_spans: Array[Vector2] = [Vector2(-2.42, -0.82), Vector2(-0.82, 0.82), Vector2(0.82, 2.42)]
	for span in bay_spans:
		var sx0: float = span.x
		var sx1: float = span.y
		_add_box(Vector3(sx1 - sx0, 0.025, 0.025), Vector3((sx0 + sx1) * 0.5, 2.18, -0.20), iron_mat)
		for li in range(4):
			var t: float = (float(li) + 0.5) / 4.0
			var lx: float = lerpf(sx0, sx1, t)
			var sag: float = 0.12 * sin(t * PI)
			var ly: float = 2.06 - sag
			_add_emissive_lampion(Vector3(lx, ly, -0.18), lampion_mat, iron_mat)

	# ---------------------------------------------------------
	# 6. HANGING BALANCE-SCALE SIGNBOARD & ASYMMETRIC SIDEWALK PROPS (y=0.12)
	# ---------------------------------------------------------
	_add_box(Vector3(0.62, 0.05, 0.05), Vector3(1.18, 1.72, -0.22), iron_mat)
	_add_prop_sprite(self, PROP_DIR + "sign_market_scale_lantern.png", Vector3(1.36, 1.40, -0.20), 0.54, "center", false, Color(1.02, 0.98, 0.92, 1.0))

	_add_prop_sprite(self, PROP_DIR + "prop_market_crates_stack.png", Vector3(-2.08, 0.12, 0.18), 0.72, "bottom", false, Color(0.98, 0.94, 0.90, 1.0))
	_add_prop_sprite(self, PROP_DIR + "prop_market_spice_baskets.png", Vector3(-1.32, 0.12, 0.22), 0.54, "bottom", false, Color(1.02, 0.98, 0.92, 1.0))
	_add_prop_sprite(self, PROP_DIR + "prop_market_barrels_sack.png", Vector3(2.02, 0.12, 0.20), 0.64, "bottom", false, Color(0.98, 0.94, 0.90, 1.0))

	# ---------------------------------------------------------
	# 7. FULL-LOT COLLIDER (5.48m x 3.6m x 3.92m)
	# ---------------------------------------------------------
	var body := StaticBody3D.new()
	body.name = "MarketHallExteriorCollider"
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(5.48, 3.6, 3.92)
	cs.shape = shape
	cs.position = Vector3(0.0, 1.8, TERRACE_CZ)
	body.add_child(cs)
	add_child(body)


func _add_emissive_lampion(pos: Vector3, glow_mat: Material, cap_mat: Material) -> void:
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.065
	cyl.bottom_radius = 0.055
	cyl.height = 0.14
	cyl.radial_segments = 8
	var mi := MeshInstance3D.new()
	mi.mesh = cyl
	mi.material_override = glow_mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_add_box(Vector3(0.11, 0.025, 0.11), pos + Vector3(0.0, 0.08, 0.0), cap_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.09, 0.025, 0.09), pos + Vector3(0.0, -0.08, 0.0), cap_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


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
