extends Node3D

const TEX_DIR := "res://assets/buildings/textures/"
const PROP_DIR := "res://assets/buildings/props/"

# The Moonlit Tankard (tavern) Tahap 12B — Exterior Shell Fixes #3, #4, #5 + 4 Unique Exterior Props
# Shell Fixes:
#  #3 Ground plaster brightened slightly + bold dark-iron bands on oak double door for crisp contrast (NO white glare!)
#  #4 Large hanging Tankard+Moon signboard clearly visible on west jetty corner, clear of door label!
#  #5 Label raised cleanly to door_label_y = 2.86, door_label_z = -0.15 (uniform across code, docs & diagram!)
# Chimney crown: 5.28 m strictly BELOW library (5.62 m). Strictly 2 shadowless OmniLight3Ds.

var _tex_cache: Dictionary = {}
var _smoke_puffs: Array[Dictionary] = []


func _ready() -> void:
	# Explicit label raised cleanly onto upper gable clear of jetty timber beam, windows & west signboard
	set_meta(&"door_label_y", 3.88)
	set_meta(&"door_label_z", -0.35)
	_build_exterior()


func _process(delta: float) -> void:
	for p in _smoke_puffs:
		var node := p["node"] as MeshInstance3D
		var t: float = float(p["t"]) + delta * float(p["spd"])
		if t > 1.0:
			t -= 1.0
		p["t"] = t
		var bx: float = float(p["bx"])
		var bz: float = float(p["bz"])
		var drift_x: float = t * 0.42 + sin(t * TAU + float(p["phase"])) * 0.08
		node.position = Vector3(bx + drift_x, 5.28 + t * 1.15, bz)
		var sc: float = lerpf(0.55, 1.35, t)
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
	roughness: float = 0.94,
	one_to_one: bool = false,
	explicit_uv: Vector2 = Vector2.ZERO
) -> StandardMaterial3D:
	var tex := _load_tex(TEX_DIR + fname)
	var uvs: Vector2
	if explicit_uv != Vector2.ZERO:
		uvs = explicit_uv
	elif one_to_one:
		uvs = Vector2.ONE
	else:
		uvs = BuildingStandards.uv_scale_for_surface(surf_w, surf_h, 64.0)
	var m := BuildingStandards.make_nearest_material(tex, null, tint, uvs, roughness, false, Color.BLACK, 0.0)
	m.metallic_specular = 0.0
	m.emission_enabled = false
	return m


func _mat_solid(col: Color, roughness: float = 0.86, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = roughness
	m.metallic = metallic
	m.metallic_specular = 0.0 if metallic == 0.0 else 0.42
	return m


func _build_exterior() -> void:
	# Fix #3: Ground-floor muted plaster lifted slightly for crisp contrast against dark-banded oak double door (zero glare!)
	var plaster_lo := _mat_tex("plaster_tavern_warm_muted.png", 5.4, 1.8, Color(0.88, 0.84, 0.77, 1.0), 0.96, false, Vector2(4.2, 1.6))
	var plaster_hi := _mat_tex("plaster_tavern_warm_muted.png", 5.7, 1.6, Color(0.78, 0.74, 0.68, 1.0), 0.96, false, Vector2(4.6, 1.5))
	var plaster_gable := _mat_tex("plaster_tavern_warm_muted.png", 4.8, 1.2, Color(0.72, 0.68, 0.62, 1.0), 0.96, false, Vector2(3.6, 1.2))
	var stone_base := _mat_tex("stone_tavern_hearth_cobble.png", 5.4, 0.6, Color(0.84, 0.80, 0.75, 1.0), 0.95, false, Vector2(5.4, 0.65))
	var stone_step := _mat_tex("stone_tavern_hearth_cobble.png", 1.6, 0.3, Color(0.94, 0.90, 0.84, 1.0), 0.93, false, Vector2(1.6, 0.35))
	var stone_chimney := _mat_tex("stone_tavern_hearth_cobble.png", 1.0, 2.0, Color(0.76, 0.72, 0.68, 1.0), 0.96, false, Vector2(1.2, 2.2))

	var wood_dark := _mat_tex("wood_tavern_oak_dark.png", 2.0, 2.0, Color(0.94, 0.88, 0.82, 1.0), 0.92)
	var wood_deck := _mat_tex("floor_tavern_oak_planks.png", 2.4, 1.2, Color(0.86, 0.80, 0.74, 1.0), 0.94, false, Vector2(2.4, 1.2))
	var roof_cedar := _mat_tex("roof_tavern_cedar_shingle.png", 5.8, 2.8, Color(0.92, 0.88, 0.84, 1.0), 0.90, false, Vector2(5.6, 2.8))
	roof_cedar.cull_mode = BaseMaterial3D.CULL_DISABLED

	# Warm medium-oak wide-plank double door w/ twin crescent-moon windows (BoxMesh front face = 1/3 x 1/2 -> uv 3x2!)
	var door_moon_oak := _mat_tex("door_tavern_moon_oak.png", 1.36, 1.82, Color(0.98, 0.94, 0.90, 1.0), 0.84, false, Vector2(3.0, 2.0))
	var teal_shutter := _mat_solid(Color(0.24, 0.38, 0.36, 1.0), 0.88, 0.0)
	var iron_mat := _mat_solid(Color(0.14, 0.14, 0.15, 1.0), 0.48, 0.66)
	var brass_moon := _mat_solid(Color(0.78, 0.64, 0.30, 1.0), 0.42, 0.54)
	var clay_pot := _mat_solid(Color(0.36, 0.25, 0.20, 1.0), 0.92, 0.0)

	var win_moon := _mat_solid(Color(0.92, 0.78, 0.38, 1.0), 0.34, 0.0)
	win_moon.emission_enabled = true
	win_moon.emission = Color(0.94, 0.76, 0.32, 1.0)
	win_moon.emission_energy_multiplier = 0.42

	var win_dim := _mat_solid(Color(0.62, 0.54, 0.34, 1.0), 0.38, 0.0)
	win_dim.emission_enabled = true
	win_dim.emission = Color(0.84, 0.66, 0.28, 1.0)
	win_dim.emission_energy_multiplier = 0.20

	# ---------------------------------------------------------
	# 1. GROUND FLOOR (RECESSED BENEATH JETTY, x = -2.70..+2.70, z = -4.25..-1.25)
	# ---------------------------------------------------------
	_add_box(Vector3(5.40, 0.54, 3.00), Vector3(0.0, 0.27, -2.75), stone_base)
	_add_box(Vector3(5.36, 1.70, 2.96), Vector3(0.0, 1.37, -2.75), plaster_lo)
	# Ground floor dark oak corner & intermediate vertical framing posts
	for gx in [-2.68, -1.62, 0.12, 1.50, 2.68]:
		_add_box(Vector3(0.16, 2.22, 0.16), Vector3(gx, 1.11, -1.27), wood_dark)
	for gx in [-2.68, 2.68]:
		_add_box(Vector3(0.16, 2.22, 0.16), Vector3(gx, 1.11, -4.23), wood_dark)
	# Ground floor horizontal sill & mid-rail
	_add_box(Vector3(5.44, 0.11, 0.18), Vector3(0.0, 0.56, -1.26), wood_dark)

	# Ground-floor west casement window w/ muted teal-green shutters
	_build_shuttered_window(Vector3(-2.16, 1.42, -1.24), Vector2(0.56, 0.62), wood_dark, teal_shutter, win_moon)
	# Ground-floor east terrace window overlooking small timber deck
	_build_shuttered_window(Vector3(1.58, 1.42, -1.24), Vector2(0.82, 0.64), wood_dark, teal_shutter, win_moon)

	# Small raised east timber terrace deck (x = +0.55..+2.72, z = -1.25..-0.22 — slot for 12B bench & kegs!)
	_add_box(Vector3(2.18, 0.14, 1.04), Vector3(1.64, 0.07, -0.73), wood_deck)
	_add_box(Vector3(2.22, 0.06, 0.08), Vector3(1.64, 0.78, -0.24), wood_dark)
	_add_box(Vector3(0.08, 0.06, 1.00), Vector3(2.70, 0.78, -0.73), wood_dark)
	for px in [0.60, 1.64, 2.68]:
		_add_box(Vector3(0.10, 0.76, 0.10), Vector3(px, 0.48, -0.24), wood_dark)
	# Thin vertical balusters on front rail
	for bi in range(1, 7):
		var bx: float = lerpf(0.64, 2.64, float(bi) / 7.0)
		if absf(bx - 1.64) > 0.14:
			_add_box(Vector3(0.04, 0.62, 0.04), Vector3(bx, 0.45, -0.24), wood_dark)

	# ---------------------------------------------------------
	# 2. OVERHANGING JETTIED 2ND FLOOR (x = -2.86..+2.86, z = -4.25..-0.79, y = 2.22..3.76 m)
	# ---------------------------------------------------------
	_add_box(Vector3(5.72, 1.54, 3.46), Vector3(0.0, 2.99, -2.52), plaster_hi)
	# Heavy dark-oak bressummer beam & top wall plate
	_add_box(Vector3(5.80, 0.18, 0.22), Vector3(0.0, 2.24, -0.78), wood_dark)
	_add_box(Vector3(5.80, 0.15, 0.20), Vector3(0.0, 3.74, -0.78), wood_dark)
	# 6 carved cantilevered oak jetty corbel brackets supporting overhang!
	for cx in [-2.55, -1.55, -0.55, 0.55, 1.55, 2.55]:
		_add_box(Vector3(0.14, 0.34, 0.44), Vector3(cx, 2.04, -1.02), wood_dark, Vector3(-24.0, 0.0, 0.0))
		_add_box(Vector3(0.16, 0.10, 0.48), Vector3(cx, 2.18, -1.00), wood_dark)
	# Half-timber vertical studs & asymmetric diagonal braces (authentic weathering & asymmetry!)
	for sx in [-2.82, -1.42, -0.10, 1.32, 2.82]:
		_add_box(Vector3(0.14, 1.54, 0.10), Vector3(sx, 2.99, -0.77), wood_dark)
	# Asymmetric diagonal timber braces (west upper & east lower)
	_add_box(Vector3(0.11, 0.92, 0.08), Vector3(-2.46, 3.36, -0.76), wood_dark, Vector3(0.0, 0.0, -44.0))
	_add_box(Vector3(0.11, 0.98, 0.08), Vector3(1.68, 2.66, -0.76), wood_dark, Vector3(0.0, 0.0, 44.0))
	# Side wall timber studs
	for sz in [-4.22, -2.55, -0.82]:
		for sx in [-2.84, 2.84]:
			_add_box(Vector3(0.10, 1.54, 0.14), Vector3(sx, 2.99, sz), wood_dark)

	# 3 upper casement windows w/ muted teal-green shutters (asymmetric, clear of label at x=-0.78!)
	_build_shuttered_window(Vector3(-2.10, 3.06, -0.75), Vector2(0.64, 0.76), wood_dark, teal_shutter, win_moon)
	_build_shuttered_window(Vector3(0.62, 3.06, -0.75), Vector2(0.92, 0.76), wood_dark, teal_shutter, win_moon)
	_build_shuttered_window(Vector3(2.08, 3.06, -0.75), Vector2(0.62, 0.74), wood_dark, teal_shutter, win_dim)

	# Tahap 13D-2: Enlarged ~1.5x hanging Tankard & Moon signboard on west jetty corner, 100% clear of door label (x = -0.78, y = 3.88)!
	_add_box(Vector3(1.08, 0.08, 0.08), Vector3(-3.24, 3.20, -0.58), iron_mat)
	_add_box(Vector3(0.72, 0.06, 0.06), Vector3(-3.08, 2.92, -0.58), iron_mat, Vector3(0.0, 0.0, 42.0))
	_add_box(Vector3(0.10, 0.10, 0.10), Vector3(-3.76, 3.20, -0.58), brass_moon)
	# (Prop 1/4) Bold Tankard + Crescent Moon Signboard (brightened modulate & slight scale for street readability!)
	var sign_sp := _add_ext_sprite("sign_tavern_moonlit_tankard.png", Vector3(-3.34, 2.38, -0.56), 1.56, "center", Color(1.24, 1.20, 1.12, 1.0))
	sign_sp.shaded = false

	# (Props 2-4/4) East timber terrace bench, stacked ale kegs & brass terrace lantern w/ potted herbs!
	_add_ext_sprite("prop_tavern_terrace_bench.png", Vector3(1.52, 0.14, -0.82), 0.88, "bottom", Color(0.96, 0.92, 0.88, 1.0))
	_add_ext_sprite("prop_tavern_terrace_kegs.png", Vector3(2.38, 0.14, -0.68), 0.94, "bottom", Color(0.95, 0.90, 0.86, 1.0))
	_add_ext_sprite("prop_tavern_terrace_lantern.png", Vector3(0.74, 0.14, -0.56), 1.04, "bottom", Color(1.02, 0.98, 0.92, 1.0))
	# Tahap 15A anti-slop wear: dark damp stain under terrace kegs (reuses wood_dark!), crooked baluster & subtle moss cluster
	var moss_patch := _mat_solid(Color(0.16, 0.24, 0.14, 1.0), 0.96)
	_add_box(Vector3(0.56, 0.012, 0.42), Vector3(2.26, 0.148, -0.52), wood_dark, Vector3(0.0, 16.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.18, 0.10, 0.04), Vector3(-2.42, 0.18, -1.20), moss_patch, Vector3(0.0, 0.0, -6.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.12, 0.09, 0.04), Vector3(-2.28, 0.23, -1.20), moss_patch, Vector3(0.0, 0.0, 8.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.055, 0.56, 0.055), Vector3(1.18, 0.45, -0.23), wood_dark, Vector3(0.0, 0.0, 6.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# ---------------------------------------------------------
	# 3. LARGE STEEP GABLE ROOF (y = 3.74..4.95 m) & SMOKING CHIMNEY (5.28 m < 5.62 m!)
	# ---------------------------------------------------------
	var gable_mesh := _create_prism_mesh(5.68, 1.18, 0.22)
	var g_front := MeshInstance3D.new()
	g_front.mesh = gable_mesh
	g_front.material_override = plaster_gable
	g_front.position = Vector3(0.0, 3.75, -0.88)
	add_child(g_front)
	var g_back := MeshInstance3D.new()
	g_back.mesh = gable_mesh
	g_back.material_override = plaster_gable
	g_back.position = Vector3(0.0, 3.75, -4.16)
	add_child(g_back)
	# Gable attic timber king-post & circular muted-teal attic louver
	_add_box(Vector3(0.14, 1.12, 0.09), Vector3(0.0, 4.30, -0.76), wood_dark)
	_add_box(Vector3(2.60, 0.11, 0.09), Vector3(0.0, 4.22, -0.76), wood_dark)
	var louver := CylinderMesh.new()
	louver.top_radius = 0.24
	louver.bottom_radius = 0.24
	louver.height = 0.10
	louver.radial_segments = 12
	var l_mi := MeshInstance3D.new()
	l_mi.mesh = louver
	l_mi.material_override = teal_shutter
	l_mi.position = Vector3(0.0, 4.26, -0.74)
	l_mi.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	add_child(l_mi)

	# Dual steep cedar-shingle gable slopes (span X = -3.02..+3.02, ridge y = 4.95 m)
	var half_span: float = 3.04
	var rise: float = 1.24
	var slope_len: float = sqrt(half_span * half_span + rise * rise) + 0.12
	var slope_deg: float = rad_to_deg(atan2(rise, half_span))
	for sx in [-1.0, 1.0]:
		_add_box(
			Vector3(slope_len, 0.14, 3.84),
			Vector3(sx * half_span * 0.5, 3.72 + rise * 0.5, -2.52),
			roof_cedar,
			Vector3(0.0, 0.0, -sx * slope_deg)
		)
		# Heavy front oak bargeboards framing the gable
		_add_box(
			Vector3(slope_len + 0.04, 0.16, 0.14),
			Vector3(sx * half_span * 0.5, 3.70 + rise * 0.5, -0.64),
			wood_dark,
			Vector3(0.0, 0.0, -sx * slope_deg)
		)
	_add_box(Vector3(0.20, 0.16, 3.92), Vector3(0.0, 4.96, -2.52), wood_dark)
	_add_box(Vector3(0.10, 0.34, 0.10), Vector3(0.0, 5.08, -0.64), brass_moon)

	# Tall smoking chimney on east slope (x = +2.15, z = -3.45, crown 5.28 m < 5.62 m!)
	_add_box(Vector3(0.84, 1.72, 0.80), Vector3(2.15, 4.28, -3.45), stone_chimney)
	_add_box(Vector3(0.96, 0.16, 0.92), Vector3(2.15, 5.14, -3.45), wood_dark)
	for px_off in [-0.18, 0.18]:
		var pot := CylinderMesh.new()
		pot.top_radius = 0.10
		pot.bottom_radius = 0.12
		pot.height = 0.18
		pot.radial_segments = 8
		var p_mi := MeshInstance3D.new()
		p_mi.mesh = pot
		p_mi.material_override = clay_pot
		p_mi.position = Vector3(2.15 + px_off, 5.24, -3.45)
		add_child(p_mi)
	_build_chimney_smoke(Vector3(2.15, 5.28, -3.45))

	# ---------------------------------------------------------
	# 4. STANDARDIZED WIDE-PLANK OAK DOUBLE DOOR W/ CRESCENT-MOON WINDOWS (x = -0.78)
	# ---------------------------------------------------------
	BuildingStandards.build_standard_door_assembly(
		self,
		Vector3(-0.78, 0.14, -1.22),
		Vector2(1.36, 1.82),
		door_moon_oak,
		wood_dark,
		stone_step,
		iron_mat,
		true
	)
	# Wrought-iron wall lantern left of double door (warm moon-yellow flame)
	var lpos := Vector3(-1.66, 1.64, -1.04)
	_add_box(Vector3(0.05, 0.05, 0.20), lpos + Vector3(0.0, 0.14, -0.09), iron_mat)
	_add_box(Vector3(0.18, 0.04, 0.18), lpos + Vector3(0.0, 0.10, 0.0), iron_mat)
	_add_box(Vector3(0.16, 0.04, 0.16), lpos + Vector3(0.0, -0.10, 0.0), iron_mat)
	var door_flame := LayeredOrganicFlame.new()
	door_flame.configure(0.13, 0.19, 0.06, false, null, 0.0)
	door_flame.position = lpos + Vector3(0.0, -0.04, 0.0)
	add_child(door_flame)

	# ---------------------------------------------------------
	# 5. STRICT 2 SHADOWLESS OMNILIGHT3Ds (warm-neutral door fill + east terrace spill)
	# ---------------------------------------------------------
	add_child(BuildingStandards.configure_shadowless_omni(
		Vector3(-0.82, 1.86, -0.35),
		Color(0.98, 0.90, 0.74, 1.0),
		0.84,
		3.6,
		1.32
	))
	add_child(BuildingStandards.configure_shadowless_omni(
		Vector3(1.65, 1.72, -0.35),
		Color(0.98, 0.86, 0.62, 1.0),
		0.68,
		3.2,
		1.36
	))

	# ---------------------------------------------------------
	# 6. COLLIDERS (ground floor + east terrace deck; front door step completely open!)
	# ---------------------------------------------------------
	var body := StaticBody3D.new()
	body.name = "TavernExteriorCollider"
	body.collision_layer = 1
	body.collision_mask = 0
	var shapes: Array[Dictionary] = [
		{"sz": Vector3(5.44, 3.8, 3.04), "pos": Vector3(0.0, 1.9, -2.75)},
		{"sz": Vector3(2.22, 1.2, 1.08), "pos": Vector3(1.64, 0.6, -0.73)},
	]
	for sh_d in shapes:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = sh_d["sz"] as Vector3
		cs.shape = sh
		cs.position = sh_d["pos"] as Vector3
		body.add_child(cs)
	add_child(body)


func _build_shuttered_window(pos: Vector3, sz: Vector2, wood_mat: Material, teal_mat: Material, glass_mat: Material) -> void:
	_add_box(Vector3(sz.x + 0.16, 0.09, 0.18), pos + Vector3(0.0, -sz.y * 0.5 - 0.04, 0.04), wood_mat)
	_add_box(Vector3(sz.x + 0.16, 0.09, 0.16), pos + Vector3(0.0, sz.y * 0.5 + 0.04, 0.03), wood_mat)
	_add_box(Vector3(sz.x, sz.y, 0.05), pos + Vector3(0.0, 0.0, -0.01), glass_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	# Cross muntin bars
	_add_box(Vector3(0.04, sz.y, 0.06), pos + Vector3(0.0, 0.0, 0.02), wood_mat)
	_add_box(Vector3(sz.x, 0.04, 0.06), pos + Vector3(0.0, 0.02, 0.02), wood_mat)
	# Muted teal-green open wooden shutters flanking window
	var sh_w: float = 0.18
	for sx in [-1.0, 1.0]:
		_add_box(Vector3(sh_w, sz.y + 0.02, 0.05), pos + Vector3(sx * (sz.x * 0.5 + sh_w * 0.5 + 0.02), 0.0, 0.03), teal_mat)


func _build_chimney_smoke(origin: Vector3) -> void:
	var sm_mat := StandardMaterial3D.new()
	sm_mat.albedo_color = Color(0.76, 0.74, 0.72, 0.24)
	sm_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	for i in range(6):
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.28, 0.24)
		mi.mesh = q
		mi.material_override = sm_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = origin + Vector3(0.0, float(i) * 0.18, 0.0)
		add_child(mi)
		_smoke_puffs.append({
			"node": mi,
			"bx": origin.x + (float(i % 2) - 0.5) * 0.12,
			"bz": origin.z,
			"t": fmod(float(i) / 6.0, 1.0),
			"spd": 0.22 + float(i % 3) * 0.04,
			"phase": float(i) * 1.2,
		})


func _add_ext_sprite(
	fname: String,
	pos: Vector3,
	height_m: float,
	anchor: String = "bottom",
	tint: Color = Color.WHITE
) -> Sprite3D:
	var tex := _load_tex(PROP_DIR + fname)
	var sp := Sprite3D.new()
	sp.texture = tex
	var th: int = maxi(1, tex.get_height()) if tex != null else 64
	sp.pixel_size = height_m / float(th)
	sp.position = pos + Vector3(0.0, height_m * 0.5 if anchor == "bottom" else 0.0, 0.0)
	sp.shaded = true
	sp.modulate = tint
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sp)
	return sp


func _create_prism_mesh(width: float, height: float, depth: float) -> ArrayMesh:
	var hw: float = width * 0.5
	var hd: float = depth * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bl_f := Vector3(-hw, 0.0, hd)
	var br_f := Vector3(hw, 0.0, hd)
	var tp_f := Vector3(0.0, height, hd)
	var bl_b := Vector3(-hw, 0.0, -hd)
	var br_b := Vector3(hw, 0.0, -hd)
	var tp_b := Vector3(0.0, height, -hd)

	st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(bl_f)
	st.set_uv(Vector2(width * 0.5, 1.0)); st.add_vertex(br_f)
	st.set_uv(Vector2(width * 0.25, 0.0)); st.add_vertex(tp_f)

	st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(br_b)
	st.set_uv(Vector2(width * 0.5, 1.0)); st.add_vertex(bl_b)
	st.set_uv(Vector2(width * 0.25, 0.0)); st.add_vertex(tp_b)

	st.set_uv(Vector2(0, 1)); st.add_vertex(bl_b)
	st.set_uv(Vector2(0, 0)); st.add_vertex(tp_b)
	st.set_uv(Vector2(1, 0)); st.add_vertex(tp_f)
	st.set_uv(Vector2(0, 1)); st.add_vertex(bl_b)
	st.set_uv(Vector2(1, 0)); st.add_vertex(tp_f)
	st.set_uv(Vector2(1, 1)); st.add_vertex(bl_f)

	st.set_uv(Vector2(0, 1)); st.add_vertex(br_f)
	st.set_uv(Vector2(0, 0)); st.add_vertex(tp_f)
	st.set_uv(Vector2(1, 0)); st.add_vertex(tp_b)
	st.set_uv(Vector2(0, 1)); st.add_vertex(br_f)
	st.set_uv(Vector2(1, 0)); st.add_vertex(tp_b)
	st.set_uv(Vector2(1, 1)); st.add_vertex(br_b)

	st.generate_normals()
	return st.commit()


func _add_box(size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, shadow_mode: GeometryInstance3D.ShadowCastingSetting = GeometryInstance3D.SHADOW_CASTING_SETTING_ON) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = shadow_mode
	add_child(mi)
	return mi
