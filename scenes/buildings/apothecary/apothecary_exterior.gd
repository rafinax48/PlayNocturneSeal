extends Node3D

const TEX_DIR := "res://assets/buildings/textures/"
const PROP_DIR := "res://assets/buildings/props/"
const SIGN_PATH := "res://assets/buildings/props/sign_potion_flask.png"
const SOFT_GLOW_PATH := "res://assets/textures/hd2d/soft_glow.png"

# Fits exact apothecary lot: 5.8m (-2.90..+2.90) x 3.8m (0.0..-3.80), peak <= 4.6m
# Exterior narrow leaning stone tower drum diameter = ~3.16m (expands inside to ~9.0m walkable octagonal room)
const LOT_W := 5.80
const LOT_D := 3.80
const TOWER_CX := 0.45
const TOWER_CZ := -1.85
const TOWER_R := 1.56

var _tex_cache: Dictionary = {}
var _lantern_flame: MeshInstance3D = null
var _sign_halo: Sprite3D = null
var _time_accum: float = 0.0


func _ready() -> void:
	_build_exterior()


func _process(delta: float) -> void:
	_time_accum += delta
	if _lantern_flame != null:
		var s: float = 1.0 + 0.09 * sin(_time_accum * 7.2) + 0.04 * cos(_time_accum * 12.4)
		_lantern_flame.scale = Vector3(s, s * 1.1, s)
	if _sign_halo != null:
		_sign_halo.modulate.a = 0.18 + 0.06 * sin(_time_accum * 2.4)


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
	m.metallic_specular = 0.10 if metallic == 0.0 else 0.50
	if emission_energy > 0.0:
		m.emission_enabled = true
		m.emission = emission_col
		m.emission_energy_multiplier = emission_energy
	return m


func _build_exterior() -> void:
	# Neutral weathered ashlar tower stone & deep purple roof scales (1:1 material on SurfaceTool meshes!)
	var stone_drum_1x1 := _mat_tex("stone_apothecary_tower.png", 2.0, 2.0, Color(1.18, 1.19, 1.18, 1.0), 0.90, Color.BLACK, 0.0, true)
	var roof_purple_1x1 := _mat_tex("roof_purple_scales.png", 2.0, 2.0, Color(1.38, 1.28, 1.44, 1.0), 0.80, Color.BLACK, 0.0, true)
	var roof_eave_mat := _mat_tex("roof_purple_scales.png", 2.0, 1.6, Color(1.06, 1.00, 1.12, 1.0), 0.84)
	var stone_trim := _mat_tex("stone_apothecary_tower.png", 1.8, 0.6, Color(0.98, 0.99, 0.98, 1.0), 0.92)
	var stone_soot := _mat_tex("stone_apothecary_tower.png", 1.2, 1.0, Color(0.72, 0.70, 0.68, 1.0), 0.95)
	var wood_dark := _mat_tex("wood_dark_beams.png", 1.2, 1.8, Color(0.86, 0.82, 0.78, 1.0), 0.88)
	var wood_warm := _mat_tex("wood_floor_warm.png", 1.4, 1.4, Color(0.84, 0.76, 0.68, 1.0), 0.86)

	var iron_mat := _mat_solid(Color(0.15, 0.16, 0.19, 1.0), 0.48, 0.68)
	var lantern_glow := _mat_solid(Color(0.95, 0.62, 0.22, 1.0), 0.24, 0.0, 0.88, Color(1.0, 0.56, 0.18, 1.0))

	# ---------------------------------------------------------
	# 1. SLIGHTLY LEANING NARROW STONE TOWER DRUM (x=+0.45, tilted -3.2 deg, ZERO plaster/cross-bracing!)
	# ---------------------------------------------------------
	var pivot := Node3D.new()
	pivot.name = "TowerPivot"
	pivot.position = Vector3(TOWER_CX, 0.0, TOWER_CZ)
	pivot.rotation_degrees = Vector3(0.0, 0.0, -3.2)  # Charming subtle organic lean!
	add_child(pivot)

	# Battered stone foundation plinth ring + main stone drum (circumference-true 32 px/m UVs!)
	_build_cylinder_ring(pivot, TOWER_R + 0.14, TOWER_R + 0.04, 0.40, 0.0, 16, stone_drum_1x1)
	_build_cylinder_ring(pivot, TOWER_R, TOWER_R - 0.04, 2.02, 0.38, 16, stone_drum_1x1)

	# Under-eave wooden corbel brackets around tower top
	for ci in range(8):
		var ang: float = float(ci) * TAU / 8.0 + 0.2
		var corbel := _make_box(Vector3(0.12, 0.24, 0.24), Vector3(sin(ang) * (TOWER_R + 0.03), 2.28, cos(ang) * (TOWER_R + 0.03)), wood_dark)
		corbel.rotation_degrees = Vector3(0.0, rad_to_deg(ang), 0.0)
		pivot.add_child(corbel)

	# ---------------------------------------------------------
	# 2. TALL CONICAL DARK-PURPLE SHINGLE SPIRE ROOF (4-ring circumference-true 32 px/m UV!)
	# ---------------------------------------------------------
	_build_conical_spire_roof(pivot, TOWER_R + 0.34, 0.10, 2.34, 4.34, 16, 4, roof_purple_1x1)
	# Dark iron spire collar & slightly crooked alchemical crescent finial (peaks at ~4.58m!)
	_add_child_cyl(pivot, 0.14, 0.16, Vector3(0.0, 4.38, 0.0), iron_mat)
	_add_child_cyl(pivot, 0.025, 0.34, Vector3(0.02, 4.56, 0.0), iron_mat, Vector3(0.0, 0.0, -5.0))
	_add_child_box(pivot, Vector3(0.24, 0.035, 0.035), Vector3(0.03, 4.54, 0.0), iron_mat, Vector3(0.0, 0.0, -4.0))

	# ---------------------------------------------------------
	# 3. CROOKED STONE-AND-BRICK CHIMNEY WITH SOOT (sisi kiri atap kerucut, terbaca jelas)
	# ---------------------------------------------------------
	var ch_base := Vector3(-1.08, 2.62, 0.05)
	_add_child_box(pivot, Vector3(0.46, 0.85, 0.46), ch_base + Vector3(0.0, 0.38, 0.0), stone_trim, Vector3(0.0, 0.0, 12.0))
	_add_child_box(pivot, Vector3(0.42, 0.72, 0.42), ch_base + Vector3(-0.20, 1.04, 0.0), stone_soot, Vector3(0.0, 0.0, -9.0))
	_add_child_box(pivot, Vector3(0.52, 0.12, 0.52), ch_base + Vector3(-0.25, 1.42, 0.0), stone_soot, Vector3(0.0, 0.0, -6.0))

	# ---------------------------------------------------------
	# 4. ASYMMETRICAL ROUND CIRCULAR WINDOWS (`jendela bundar` — 3 varied sizes/heights!)
	# ---------------------------------------------------------
	_add_round_window(pivot, -0.58, 1.38, TOWER_R + 0.01, 0.68)  # Mid-left large porthole
	_add_round_window(pivot, -1.04, 0.76, TOWER_R + 0.01, 0.46)  # Low-left small porthole
	_add_round_window(pivot, 0.54, 1.82, TOWER_R + 0.01, 0.58)   # High-right medium porthole

	# ---------------------------------------------------------
	# 5. WEATHERED OAK DOOR + UNEVEN MOSSY STEPS + CROOKED LANTERN + SOFT POTION SIGN
	# ---------------------------------------------------------
	var door_off := Vector3(0.0, 0.0, TOWER_R - 0.03)
	_add_child_box(pivot, Vector3(0.92, 1.46, 0.16), door_off + Vector3(0.0, 0.73, 0.0), stone_trim)
	_add_child_box(pivot, Vector3(0.76, 0.22, 0.18), door_off + Vector3(0.0, 1.50, 0.0), stone_trim)
	_add_child_box(pivot, Vector3(0.70, 1.34, 0.08), door_off + Vector3(0.0, 0.69, 0.05), wood_warm)
	_add_child_box(pivot, Vector3(0.52, 0.045, 0.03), door_off + Vector3(-0.04, 0.40, 0.10), iron_mat)
	_add_child_box(pivot, Vector3(0.52, 0.045, 0.03), door_off + Vector3(-0.04, 1.06, 0.10), iron_mat)
	_add_child_box(pivot, Vector3(0.08, 0.08, 0.04), door_off + Vector3(0.22, 0.70, 0.10), iron_mat)

	# Uneven 2-step worn mossy doorstep grounded outside lean pivot
	_add_box(Vector3(1.16, 0.10, 0.46), Vector3(TOWER_CX - 0.02, 0.05, -0.14), stone_trim, Vector3(0.0, 1.5, 0.0))
	_add_box(Vector3(0.96, 0.08, 0.28), Vector3(TOWER_CX + 0.04, 0.13, -0.26), stone_trim, Vector3(0.0, -2.0, 0.0))

	# Slightly crooked wrought-iron wall lantern left of door + compact warm shadowless door spill
	_build_crooked_wall_lantern(pivot, Vector3(-0.62, 1.10, TOWER_R + 0.04), iron_mat, lantern_glow)
	var lantern_omni := BuildingStandards.configure_shadowless_omni(
		Vector3(-0.58, 1.25, TOWER_R + 0.55),
		Color(1.0, 0.76, 0.42, 1.0),
		1.25,
		5.4,
		1.2
	)
	pivot.add_child(lantern_omni)

	# Soft-glowing Wrought-Iron Potion Bottle Sign on right side of tower (Requirement 5 — zero HDR glare!)
	_add_child_box(pivot, Vector3(0.46, 0.05, 0.05), Vector3(TOWER_R + 0.18, 1.72, 0.48), iron_mat)
	var sign_sp := _add_prop_sprite(pivot, SIGN_PATH, Vector3(TOWER_R + 0.22, 1.70, 0.50), 0.78, "top", false, Color(0.94, 0.98, 0.94, 1.0))
	if sign_sp != null:
		sign_sp.shaded = false  # crisp readability without white specular blow-out
	var halo_tex := _load_tex(SOFT_GLOW_PATH)
	if halo_tex != null:
		_sign_halo = Sprite3D.new()
		_sign_halo.texture = halo_tex
		_sign_halo.pixel_size = 0.0085
		_sign_halo.modulate = Color(0.30, 0.88, 0.58, 0.20)
		_sign_halo.position = Vector3(TOWER_R + 0.22, 1.24, 0.52)
		_sign_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(_sign_halo)

	# ---------------------------------------------------------
	# 6. ASYMMETRIC LEFT TIMBER STOOP + CRATES, HERBS & CARBOYS (Tanda Pemakaian!)
	# ---------------------------------------------------------
	var st_x0: float = -2.68
	var st_x1: float = -1.05
	var st_w: float = st_x1 - st_x0
	var st_cx: float = (st_x0 + st_x1) * 0.5
	var st_cz: float = -1.85
	var st_d: float = 2.15
	_add_box(Vector3(st_w, 0.16, st_d), Vector3(st_cx, 0.08, st_cz), stone_trim)
	_add_box(Vector3(0.11, 1.22, 0.11), Vector3(st_x0 + 0.08, 0.74, st_cz + st_d * 0.44), wood_dark)
	_add_box(Vector3(0.11, 1.22, 0.11), Vector3(st_x0 + 0.08, 0.74, st_cz - st_d * 0.44), wood_dark)
	_add_box(Vector3(0.10, 0.10, st_d + 0.1), Vector3(st_x0 + 0.08, 1.32, st_cz), wood_dark)
	# Slanted purple eave roof over storage stoop
	_add_box(Vector3(st_w + 0.34, 0.10, st_d + 0.24), Vector3(st_cx - 0.06, 1.56, st_cz), roof_eave_mat, Vector3(0.0, 0.0, 18.0))

	# Anti-slop storage crates, hanging herbs, and sidewalk potion jars on left stoop ONLY
	_add_prop_sprite(self, PROP_DIR + "prop_apoth_crates_carboys.png", Vector3(-1.95, 0.16, -1.72), 0.92, "bottom", true, Color(0.94, 0.92, 0.90, 1.0))
	_add_prop_sprite(self, PROP_DIR + "prop_hanging_herbs.png", Vector3(-2.10, 1.34, -0.82), 0.48, "top", false, Color(0.92, 0.92, 0.90, 1.0))
	_add_prop_sprite(self, PROP_DIR + "prop_apoth_mushrooms.png", Vector3(-1.45, 1.48, -0.82), 0.44, "top", false, Color(0.92, 0.92, 0.90, 1.0))
	_add_prop_sprite(self, PROP_DIR + "prop_apoth_bottles_b.png", Vector3(-0.78, 0.0, -0.42), 0.46, "bottom", true, Color(0.94, 0.94, 0.94, 1.0))

	# ---------------------------------------------------------
	# 7. FULL-LOT PHYSICS COLLIDER (Covers tower + side stoop)
	# ---------------------------------------------------------
	var body := StaticBody3D.new()
	body.name = "ApothecaryExteriorCollider"
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(LOT_W - 0.18, 4.2, LOT_D - 0.16)
	cs.shape = shape
	cs.position = Vector3(-0.08, 2.1, -LOT_D * 0.5)
	body.add_child(cs)
	add_child(body)


func _build_cylinder_ring(parent: Node3D, r_bot: float, r_top: float, h: float, y_base: float, segs: int, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mid_c: float = TAU * ((r_bot + r_top) * 0.5)
	var seg_arc: float = mid_c / float(segs)
	for i in range(segs):
		var a0: float = float(i) * TAU / float(segs)
		var a1: float = float(i + 1) * TAU / float(segs)
		var p_bl := Vector3(sin(a0) * r_bot, y_base, cos(a0) * r_bot)
		var p_br := Vector3(sin(a1) * r_bot, y_base, cos(a1) * r_bot)
		var p_tr := Vector3(sin(a1) * r_top, y_base + h, cos(a1) * r_top)
		var p_tl := Vector3(sin(a0) * r_top, y_base + h, cos(a0) * r_top)
		var n0 := Vector3(sin(a0), 0.0, cos(a0)).normalized()
		var n1 := Vector3(sin(a1), 0.0, cos(a1)).normalized()
		var u0: float = (float(i) * seg_arc) / 2.0
		var u1: float = (float(i + 1) * seg_arc) / 2.0
		var v_bot: float = h / 2.0

		st.set_normal(n0); st.set_uv(Vector2(u0, v_bot)); st.add_vertex(p_bl)
		st.set_normal(n1); st.set_uv(Vector2(u1, v_bot)); st.add_vertex(p_br)
		st.set_normal(n1); st.set_uv(Vector2(u1, 0.0)); st.add_vertex(p_tr)

		st.set_normal(n0); st.set_uv(Vector2(u0, v_bot)); st.add_vertex(p_bl)
		st.set_normal(n1); st.set_uv(Vector2(u1, 0.0)); st.add_vertex(p_tr)
		st.set_normal(n0); st.set_uv(Vector2(u0, 0.0)); st.add_vertex(p_tl)

	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)


func _build_conical_spire_roof(
	parent: Node3D,
	r_base: float,
	r_tip: float,
	y_bot: float,
	y_top: float,
	segs: int,
	rings: int,
	mat: Material
) -> void:
	# Multi-ring frustum cone with circumference-true 32 px/m UVs so shingles NEVER squash or pinch at spire tip!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var total_slope: float = sqrt((r_base - r_tip) * (r_base - r_tip) + (y_top - y_bot) * (y_top - y_bot))

	for rk in range(rings):
		var t_bot: float = float(rk) / float(rings)
		var t_top: float = float(rk + 1) / float(rings)
		var rb: float = lerpf(r_base, r_tip, t_bot)
		var rt: float = lerpf(r_base, r_tip, t_top)
		var yb: float = lerpf(y_bot, y_top, t_bot)
		var yt: float = lerpf(y_bot, y_top, t_top)
		var vb: float = (1.0 - t_bot) * total_slope / 2.0
		var vt: float = (1.0 - t_top) * total_slope / 2.0

		var arc_b: float = (TAU * rb) / float(segs)
		var arc_t: float = (TAU * rt) / float(segs)
		var half_ub: float = (arc_b / 2.0) * 0.5
		var half_ut: float = (arc_t / 2.0) * 0.5

		for i in range(segs):
			var a0: float = float(i) * TAU / float(segs)
			var a1: float = float(i + 1) * TAU / float(segs)
			var p_bl := Vector3(sin(a0) * rb, yb, cos(a0) * rb)
			var p_br := Vector3(sin(a1) * rb, yb, cos(a1) * rb)
			var p_tr := Vector3(sin(a1) * rt, yt, cos(a1) * rt)
			var p_tl := Vector3(sin(a0) * rt, yt, cos(a0) * rt)

			var n0 := Vector3(sin(a0) * 0.82, 1.05, cos(a0) * 0.82).normalized()
			var n1 := Vector3(sin(a1) * 0.82, 1.05, cos(a1) * 0.82).normalized()

			# Subtle per-sector phase shift (0.5 tile offset on alternate sectors keeps shingle laps staggered)
			var u_shift: float = 0.25 * float(i % 2)
			st.set_normal(n0); st.set_uv(Vector2(u_shift + 0.5 - half_ub, vb)); st.add_vertex(p_bl)
			st.set_normal(n1); st.set_uv(Vector2(u_shift + 0.5 + half_ub, vb)); st.add_vertex(p_br)
			st.set_normal(n1); st.set_uv(Vector2(u_shift + 0.5 + half_ut, vt)); st.add_vertex(p_tr)

			st.set_normal(n0); st.set_uv(Vector2(u_shift + 0.5 - half_ub, vb)); st.add_vertex(p_bl)
			st.set_normal(n1); st.set_uv(Vector2(u_shift + 0.5 + half_ut, vt)); st.add_vertex(p_tr)
			st.set_normal(n0); st.set_uv(Vector2(u_shift + 0.5 - half_ut, vt)); st.add_vertex(p_tl)

	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)


func _add_round_window(parent: Node3D, yaw_rad: float, y_pos: float, radius_pos: float, diam_m: float) -> void:
	var tex := _load_tex(TEX_DIR + "window_round_alchemy.png")
	if tex == null:
		return
	var sp := Sprite3D.new()
	sp.texture = tex
	sp.pixel_size = diam_m / float(maxi(1, tex.get_height()))
	sp.position = Vector3(sin(yaw_rad) * radius_pos, y_pos, cos(yaw_rad) * radius_pos)
	sp.rotation_degrees = Vector3(0.0, rad_to_deg(yaw_rad), 0.0)
	sp.shaded = false
	sp.modulate = Color(0.95, 0.92, 0.88, 1.0)
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(sp)


func _build_crooked_wall_lantern(parent: Node3D, pos: Vector3, iron_mat: Material, glow_mat: Material) -> void:
	var h := Node3D.new()
	h.position = pos
	h.rotation_degrees = Vector3(0.0, 0.0, 6.5)  # Subtle crooked lantern angle
	parent.add_child(h)
	_add_child_box(h, Vector3(0.05, 0.05, 0.16), Vector3(0.0, 0.12, 0.0), iron_mat)
	_add_child_box(h, Vector3(0.18, 0.05, 0.18), Vector3(0.0, 0.11, 0.06), iron_mat)
	_lantern_flame = _add_child_cyl(h, 0.055, 0.16, Vector3(0.0, 0.0, 0.06), glow_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_child_box(h, Vector3(0.15, 0.04, 0.15), Vector3(0.0, -0.09, 0.06), iron_mat)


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


func _make_box(size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, cast_mode: int = GeometryInstance3D.SHADOW_CASTING_SETTING_ON) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = cast_mode
	return mi


func _add_child_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, cast_mode: int = GeometryInstance3D.SHADOW_CASTING_SETTING_ON) -> MeshInstance3D:
	var mi := _make_box(size, pos, mat, rot_deg, cast_mode)
	parent.add_child(mi)
	return mi


func _add_child_cyl(parent: Node3D, radius: float, height: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, cast_mode: int = GeometryInstance3D.SHADOW_CASTING_SETTING_ON) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = height
	cyl.radial_segments = 12
	mi.mesh = cyl
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = cast_mode
	parent.add_child(mi)
	return mi


func _add_box(size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, cast_mode: int = GeometryInstance3D.SHADOW_CASTING_SETTING_ON) -> MeshInstance3D:
	return _add_child_box(self, size, pos, mat, rot_deg, cast_mode)
