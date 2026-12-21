extends Node3D

const TEX_DIR := "res://assets/buildings/textures/"
const PROP_DIR := "res://assets/buildings/props/"
const SIGN_PATH := "res://assets/buildings/props/sign_potion_flask.png"
const SOFT_GLOW_PATH := "res://assets/textures/hd2d/soft_glow.png"

# Fits exact apothecary lot: 5.8m (-2.90..+2.90) x 3.8m (0.0..-3.80), spire peaks at ~5.76m (under neighbor ridge)
# Exterior narrow leaning stone tower drum diameter = ~3.00m (expands inside to ~9.2m walkable octagonal room)
const LOT_W := 5.80
const LOT_D := 3.80
const TOWER_CX := 0.45
const TOWER_CZ := -1.85
const TOWER_R := 1.48

var _tex_cache: Dictionary = {}
var _lantern_flame: MeshInstance3D = null
var _sign_halo: Sprite3D = null
var _smoke_puffs: Array[Dictionary] = []
var _time_accum: float = 0.0


func _ready() -> void:
	# Explicit label sits cleanly on taller dark-plum spire above porthole windows
	set_meta(&"door_label_y", 4.35)
	set_meta(&"door_label_z", -0.65)
	_build_exterior()


func _process(delta: float) -> void:
	_time_accum += delta
	if _lantern_flame != null:
		var s: float = 1.0 + 0.09 * sin(_time_accum * 7.2) + 0.04 * cos(_time_accum * 12.4)
		_lantern_flame.scale = Vector3(s, s * 1.1, s)
	if _sign_halo != null:
		_sign_halo.modulate.a = 0.18 + 0.06 * sin(_time_accum * 2.4)
	for p in _smoke_puffs:
		var node := p["node"] as MeshInstance3D
		var t: float = float(p["t"]) + delta * float(p["spd"])
		if t > 1.0:
			t -= 1.0
		p["t"] = t
		var bx: float = float(p["bx"])
		var by: float = float(p["by"])
		var bz: float = float(p["bz"])
		var drift_x: float = t * 0.36 + sin(t * TAU + float(p["phase"])) * 0.07
		node.position = Vector3(bx + drift_x, by + t * 1.05, bz)
		var sc: float = lerpf(0.55, 1.32, t)
		node.scale = Vector3(sc, sc, sc)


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
	# Catatan 13D-1: shift indigo-blue roof texture cleanly into deep reddish-plum (ungu kemerahan tua)
	var stone_drum_1x1 := _mat_tex("stone_apothecary_tower.png", 2.0, 2.0, Color(1.24, 1.18, 1.16, 1.0), 0.88, Color.BLACK, 0.0, true)
	var roof_purple_1x1 := _mat_tex("roof_purple_scales.png", 2.0, 2.0, Color(1.32, 0.42, 0.52, 1.0), 0.86, Color.BLACK, 0.0, true)
	var roof_eave_mat := _mat_tex("roof_purple_scales.png", 2.0, 1.6, Color(1.24, 0.38, 0.48, 1.0), 0.88)
	var stone_trim := _mat_tex("stone_apothecary_tower.png", 1.8, 0.6, Color(1.16, 1.12, 1.10, 1.0), 0.90)
	var stone_soot := _mat_tex("stone_apothecary_tower.png", 1.2, 1.0, Color(0.84, 0.80, 0.80, 1.0), 0.94)
	var wood_dark := _mat_tex("wood_dark_beams.png", 1.2, 1.8, Color(0.88, 0.84, 0.80, 1.0), 0.88)
	var wood_door_mat := _mat_tex("wood_dark_beams.png", 1.2, 1.6, Color(0.68, 0.54, 0.42, 1.0), 0.88)

	var iron_mat := _mat_solid(Color(0.15, 0.16, 0.19, 1.0), 0.48, 0.68)
	var lantern_glow := _mat_solid(Color(0.95, 0.62, 0.22, 1.0), 0.24, 0.0, 0.88, Color(1.0, 0.56, 0.18, 1.0))

	# ---------------------------------------------------------
	# 1. SLIGHTLY LEANING NARROW STONE TOWER DRUM (x=+0.45, tilted -3.2 deg, CW front-facing!)
	# ---------------------------------------------------------
	var pivot := Node3D.new()
	pivot.name = "TowerPivot"
	pivot.position = Vector3(TOWER_CX, 0.0, TOWER_CZ)
	pivot.rotation_degrees = Vector3(0.0, 0.0, -3.2)  # Charming subtle organic lean!
	add_child(pivot)

	# Battered stone foundation plinth ring + taller slender stone drum (Tahap 13D-1: 2.48 -> 3.05m!)
	_build_cylinder_ring(pivot, TOWER_R + 0.14, TOWER_R + 0.04, 0.44, 0.0, 16, stone_drum_1x1)
	_build_cylinder_ring(pivot, TOWER_R, TOWER_R - 0.05, 3.05, 0.42, 16, stone_drum_1x1)

	# Under-eave wooden corbel brackets around taller tower top
	for ci in range(8):
		var ang: float = float(ci) * TAU / 8.0 + 0.2
		var corbel := _make_box(Vector3(0.12, 0.24, 0.24), Vector3(sin(ang) * (TOWER_R + 0.02), 3.35, cos(ang) * (TOWER_R + 0.02)), wood_dark)
		corbel.rotation_degrees = Vector3(0.0, rad_to_deg(ang), 0.0)
		pivot.add_child(corbel)

	# ---------------------------------------------------------
	# 2. TALL CONICAL DARK-PLUM SHINGLE SPIRE ROOF (y = 3.40..5.95m, finial ~6.22m!)
	# ---------------------------------------------------------
	_build_conical_spire_roof(pivot, TOWER_R + 0.36, 0.08, 3.40, 5.95, 16, 5, roof_purple_1x1)
	# Dark iron spire collar & alchemical crescent finial
	_add_child_cyl(pivot, 0.14, 0.18, Vector3(0.0, 5.99, 0.0), iron_mat)
	_add_child_cyl(pivot, 0.025, 0.34, Vector3(0.01, 6.16, 0.0), iron_mat, Vector3(0.0, 0.0, -3.0))
	_add_child_box(pivot, Vector3(0.24, 0.035, 0.035), Vector3(0.02, 6.14, 0.0), iron_mat, Vector3(0.0, 0.0, -3.0))

	# ---------------------------------------------------------
	# 3. UPRIGHT STONE CHIMNEY + LIGHTWEIGHT ANIMATED SMOKE PUFFS (Tahap 13D-1!)
	# ---------------------------------------------------------
	var ch_pos := Vector3(-1.14, 3.60, 0.24)
	_add_child_box(pivot, Vector3(0.46, 1.56, 0.46), ch_pos + Vector3(0.0, 0.78, 0.0), stone_trim)
	_add_child_box(pivot, Vector3(0.56, 0.14, 0.56), ch_pos + Vector3(0.0, 1.60, 0.0), stone_soot)
	_add_child_box(pivot, Vector3(0.32, 0.18, 0.32), ch_pos + Vector3(0.0, 1.74, 0.0), stone_soot)
	var smoke_mat := StandardMaterial3D.new()
	smoke_mat.albedo_color = Color(0.76, 0.74, 0.84, 0.34)
	smoke_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smoke_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	for si in range(5):
		var p_mi := MeshInstance3D.new()
		p_mi.name = "SmokePuff_%d" % si
		var p_bm := BoxMesh.new()
		p_bm.size = Vector3(0.22, 0.18, 0.22)
		p_mi.mesh = p_bm
		p_mi.material_override = smoke_mat
		p_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var by: float = ch_pos.y + 1.88
		p_mi.position = Vector3(ch_pos.x, by, ch_pos.z)
		pivot.add_child(p_mi)
		_smoke_puffs.append({
			"node": p_mi,
			"bx": ch_pos.x,
			"by": by,
			"bz": ch_pos.z,
			"t": float(si) / 5.0,
			"spd": 0.24 + float(si) * 0.02,
			"phase": float(si) * 1.3,
		})

	# ---------------------------------------------------------
	# 4. ASYMMETRICAL ROUND CIRCULAR WINDOWS + WARM GLOW (`jendela bundar`)
	# ---------------------------------------------------------
	_add_round_window(pivot, -0.62, 2.15, TOWER_R + 0.01, 0.70)  # Mid-left large porthole
	_add_round_window(pivot, -1.04, 1.15, TOWER_R + 0.01, 0.48)  # Low-left small porthole
	_add_round_window(pivot, 0.56, 2.52, TOWER_R + 0.01, 0.60)   # High-right medium porthole

	# ---------------------------------------------------------
	# 5. STUDDED ARCHED OAK DOOR CLEAR OF DRUM/PLINTH + VOUSSOIR ARCH + WARM THRESHOLD LIGHT
	# ---------------------------------------------------------
	var door_base_z: float = TOWER_R + 0.16  # 1.64m > plinth 1.62m & drum 1.48m (ZERO clipping!)
	var arch_back_mat := _mat_solid(Color(0.08, 0.07, 0.07, 1.0), 0.96, 0.0)
	_add_child_box(pivot, Vector3(0.84, 1.36, 0.34), Vector3(0.0, 0.68, door_base_z - 0.17), arch_back_mat)
	# Projecting stone jambs connecting curved tower drum cleanly to door portal
	_add_child_box(pivot, Vector3(0.22, 1.10, 0.38), Vector3(-0.46, 0.55, door_base_z - 0.14), stone_trim)
	_add_child_box(pivot, Vector3(0.22, 1.10, 0.38), Vector3(0.46, 0.55, door_base_z - 0.14), stone_trim)
	# Curved voussoir stone arch ring framing rounded top of arched door
	var arch_angles: Array[float] = [-72.0, -48.0, -24.0, 0.0, 24.0, 48.0, 72.0]
	for ang_deg in arch_angles:
		var ar: float = deg_to_rad(ang_deg)
		var abox := _make_box(Vector3(0.22, 0.18, 0.32), Vector3(sin(ar) * 0.45, 0.98 + cos(ar) * 0.45, door_base_z - 0.10), stone_trim, Vector3(0.0, 0.0, -ang_deg))
		pivot.add_child(abox)

	# Crisp 64x64 studded arched oak door QuadMesh cleanly in front of recess backing (ZERO Z-fighting!)
	var door_tex := _load_tex(TEX_DIR + "door_apothecary_oak_arched.png")
	if door_tex != null:
		var dmat := StandardMaterial3D.new()
		dmat.albedo_texture = door_tex
		dmat.albedo_color = Color(1.08, 1.02, 0.96, 1.0)
		dmat.roughness = 0.86
		dmat.metallic = 0.0
		dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		dmat.alpha_scissor_threshold = 0.45
		dmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		var dquad := QuadMesh.new()
		dquad.size = Vector2(0.78, 1.38)
		var dmi := MeshInstance3D.new()
		dmi.mesh = dquad
		dmi.material_override = dmat
		dmi.position = Vector3(0.0, 0.70, door_base_z + 0.025)
		dmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(dmi)

	# Two-tier mossy stone threshold steps projecting in front of arched doorway
	_add_child_box(pivot, Vector3(1.16, 0.08, 0.44), Vector3(0.0, 0.04, door_base_z + 0.22), stone_trim, Vector3(0.0, 1.2, 0.0))
	_add_child_box(pivot, Vector3(0.96, 0.07, 0.24), Vector3(0.02, 0.10, door_base_z + 0.12), stone_trim, Vector3(0.0, -1.5, 0.0))

	# Slightly crooked wrought-iron wall lantern with LayeredOrganicFlame + warm threshold spill
	_build_crooked_wall_lantern(pivot, Vector3(-0.66, 1.24, door_base_z + 0.06), iron_mat, lantern_glow)
	var lantern_omni := BuildingStandards.configure_shadowless_omni(
		Vector3(0.0, 1.05, TOWER_R + 0.85),
		Color(1.0, 0.78, 0.42, 1.0),
		1.35,
		4.6,
		1.20
	)
	pivot.add_child(lantern_omni)
	var step_glow_tex := _load_tex(SOFT_GLOW_PATH)
	if step_glow_tex != null:
		var step_glow := Sprite3D.new()
		step_glow.texture = step_glow_tex
		step_glow.pixel_size = 0.028
		step_glow.position = Vector3(0.0, 0.03, TOWER_R + 0.56)
		step_glow.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		step_glow.shaded = false
		step_glow.modulate = Color(1.0, 0.72, 0.34, 0.34)
		step_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(step_glow)

	# Soft-glowing Wrought-Iron Potion Bottle Sign on right side of tower (Requirement 5 — zero HDR glare!)
	_add_child_box(pivot, Vector3(0.46, 0.05, 0.05), Vector3(TOWER_R + 0.18, 1.76, 0.48), iron_mat)
	var sign_sp := _add_prop_sprite(pivot, SIGN_PATH, Vector3(TOWER_R + 0.22, 1.74, 0.50), 0.78, "top", false, Color(0.94, 0.98, 0.94, 1.0))
	if sign_sp != null:
		sign_sp.shaded = false  # crisp readability without white specular blow-out
	var halo_tex := _load_tex(SOFT_GLOW_PATH)
	if halo_tex != null:
		_sign_halo = Sprite3D.new()
		_sign_halo.texture = halo_tex
		_sign_halo.pixel_size = 0.0085
		_sign_halo.modulate = Color(0.30, 0.88, 0.58, 0.20)
		_sign_halo.position = Vector3(TOWER_R + 0.22, 1.28, 0.52)
		_sign_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(_sign_halo)

	# ---------------------------------------------------------
	# 6. ASYMMETRIC LEFT TIMBER STOOP + CRATES, HERBS & CARBOYS (Peti & botol rapi di teras kiri!)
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
	# Tahap 15A anti-slop wear: creeping night-ivy moss up right drum flank + crooked wooden shelf cleat on stoop post
	var ivy_mat := _mat_solid(Color(0.17, 0.27, 0.16, 1.0), 0.95)
	_add_child_box(pivot, Vector3(0.18, 0.42, 0.10), Vector3(1.24, 0.56, 0.86), ivy_mat, Vector3(0.0, 28.0, -8.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_child_box(pivot, Vector3(0.14, 0.36, 0.09), Vector3(1.32, 1.02, 0.72), ivy_mat, Vector3(0.0, 34.0, 10.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.32, 0.06, 0.12), Vector3(st_x0 + 0.24, 1.06, st_cz + st_d * 0.44), wood_dark, Vector3(0.0, 0.0, -5.5), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Anti-slop storage crates, hanging herbs, and potion jars neatly grouped on left stoop ONLY
	_add_prop_sprite(self, PROP_DIR + "prop_apoth_crates_carboys.png", Vector3(-1.95, 0.16, -1.72), 0.92, "bottom", true, Color(0.96, 0.94, 0.92, 1.0))
	_add_prop_sprite(self, PROP_DIR + "prop_hanging_herbs.png", Vector3(-2.10, 1.34, -0.82), 0.48, "top", false, Color(0.94, 0.94, 0.92, 1.0))
	_add_prop_sprite(self, PROP_DIR + "prop_apoth_mushrooms.png", Vector3(-1.45, 1.48, -0.82), 0.44, "top", false, Color(0.94, 0.94, 0.92, 1.0))
	_add_prop_sprite(self, PROP_DIR + "prop_apoth_bottles_b.png", Vector3(-1.75, 0.0, -0.62), 0.46, "bottom", true, Color(0.96, 0.96, 0.96, 1.0))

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

		# CW front-facing winding in Godot 4
		st.set_normal(n0); st.set_uv(Vector2(u0, v_bot)); st.add_vertex(p_bl)
		st.set_normal(n0); st.set_uv(Vector2(u0, 0.0)); st.add_vertex(p_tl)
		st.set_normal(n1); st.set_uv(Vector2(u1, 0.0)); st.add_vertex(p_tr)

		st.set_normal(n0); st.set_uv(Vector2(u0, v_bot)); st.add_vertex(p_bl)
		st.set_normal(n1); st.set_uv(Vector2(u1, 0.0)); st.add_vertex(p_tr)
		st.set_normal(n1); st.set_uv(Vector2(u1, v_bot)); st.add_vertex(p_br)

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
	# Multi-ring frustum cone with CW winding & snapped circumference UVs so shingles NEVER shear or pinch!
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

		var r_mid: float = 0.5 * (rb + rt)
		var ring_u_tiles: float = maxf(0.5, round((TAU * r_mid / 2.0) * 4.0) / 4.0)

		for i in range(segs):
			var a0: float = float(i) * TAU / float(segs)
			var a1: float = float(i + 1) * TAU / float(segs)
			var p_bl := Vector3(sin(a0) * rb, yb, cos(a0) * rb)
			var p_br := Vector3(sin(a1) * rb, yb, cos(a1) * rb)
			var p_tr := Vector3(sin(a1) * rt, yt, cos(a1) * rt)
			var p_tl := Vector3(sin(a0) * rt, yt, cos(a0) * rt)

			var n0 := Vector3(sin(a0), 0.78, cos(a0)).normalized()
			var n1 := Vector3(sin(a1), 0.78, cos(a1)).normalized()

			var u0: float = (float(i) / float(segs)) * ring_u_tiles
			var u1: float = (float(i + 1) / float(segs)) * ring_u_tiles

			st.set_normal(n0); st.set_uv(Vector2(u0, vb)); st.add_vertex(p_bl)
			st.set_normal(n0); st.set_uv(Vector2(u0, vt)); st.add_vertex(p_tl)
			st.set_normal(n1); st.set_uv(Vector2(u1, vt)); st.add_vertex(p_tr)

			st.set_normal(n0); st.set_uv(Vector2(u0, vb)); st.add_vertex(p_bl)
			st.set_normal(n1); st.set_uv(Vector2(u1, vt)); st.add_vertex(p_tr)
			st.set_normal(n1); st.set_uv(Vector2(u1, vb)); st.add_vertex(p_br)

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
	sp.modulate = Color(1.12, 1.02, 0.86, 1.0)
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(sp)

	var glow_tex := _load_tex(SOFT_GLOW_PATH)
	if glow_tex != null:
		var glow := Sprite3D.new()
		glow.texture = glow_tex
		glow.pixel_size = diam_m * 0.015
		glow.position = Vector3(sin(yaw_rad) * (radius_pos + 0.03), y_pos, cos(yaw_rad) * (radius_pos + 0.03))
		glow.rotation_degrees = Vector3(0.0, rad_to_deg(yaw_rad), 0.0)
		glow.shaded = false
		glow.modulate = Color(1.0, 0.72, 0.30, 0.42)
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(glow)


func _build_crooked_wall_lantern(parent: Node3D, pos: Vector3, iron_mat: Material, _glow_mat: Material) -> void:
	var h := Node3D.new()
	h.position = pos
	h.rotation_degrees = Vector3(0.0, 0.0, 6.5)  # Subtle crooked lantern angle
	parent.add_child(h)
	_add_child_box(h, Vector3(0.05, 0.05, 0.16), Vector3(0.0, 0.12, 0.0), iron_mat)
	_add_child_box(h, Vector3(0.18, 0.05, 0.18), Vector3(0.0, 0.11, 0.06), iron_mat)
	var fl := LayeredOrganicFlame.new()
	fl.configure(0.14, 0.20, 0.08, false, null, 0.0)
	fl.position = Vector3(0.0, -0.05, 0.06)
	h.add_child(fl)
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
