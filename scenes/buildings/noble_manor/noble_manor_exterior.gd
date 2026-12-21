extends Node3D

const TEX_DIR := "res://assets/buildings/textures/"
const PROP_DIR := "res://assets/buildings/props/"

# Noble Manor House (noble_manor) Tahap 10B — Asymmetrical Gothic/Tudor-Gothic Exterior
# Shell fixes #2, #5, #6:
# - Deep wine-burgundy door (#56222D) with gleaming brass handles & flanking door-jamb lanterns
# - Grandeur: burgundy heraldic banners, stepped quoins, carved stone foundation plinth,
#   pointed Gothic upper gable window, prominent carved Valerian stone shield
# - Label confirmed at door_label_y = 3.55 m, door_label_z = -0.35 (matches code, docs & diagram)
# Peak height: 5.44 m (turret finial) strictly BELOW library (5.62 m).
const LOT_W := 6.00

var _tex_cache: Dictionary = {}


func _ready() -> void:
	# Label sits cleanly high on upper dark stone beside gable slope, keeping door, pointed arch & shield 100% clear!
	set_meta(&"door_label_y", 3.55)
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
	roughness: float = 0.92,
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


func _mat_solid(col: Color, roughness: float = 0.88, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = roughness
	m.metallic = metallic
	m.metallic_specular = 0.0 if metallic == 0.0 else 0.45
	return m


func _build_exterior() -> void:
	# Gothic aristocrat palette: warm dark stone, ebony, steep graphite slate, deep burgundy, tarnished gold
	# Zero ivory, zero emerald green, zero pure white blowout.
	var stone_wall := _mat_tex("stone_manor_dark_warm.png", 3.3, 3.4, Color(0.96, 0.92, 0.88, 1.0), 0.94)
	var stone_side := _mat_tex("stone_manor_dark_warm.png", 3.6, 3.4, Color(0.80, 0.77, 0.75, 1.0), 0.95)
	var stone_trim := _mat_tex("stone_manor_dark_warm.png", 1.8, 0.8, Color(1.06, 1.02, 0.96, 1.0), 0.92)
	var stone_moss := _mat_tex("stone_manor_dark_warm.png", 2.0, 0.5, Color(0.72, 0.71, 0.64, 1.0), 0.96)
	var ebony_mat := _mat_tex("wood_manor_ebony_panel.png", 2.0, 1.2, Color(0.96, 0.92, 0.88, 1.0), 0.90)
	var slate_roof := _mat_tex("roof_manor_slate_steep.png", 3.2, 2.2, Color(0.94, 0.96, 1.00, 1.0), 0.88)
	slate_roof.cull_mode = BaseMaterial3D.CULL_DISABLED
	var slate_cone := _mat_tex("roof_manor_slate_steep.png", 4.0, 2.0, Color(0.92, 0.94, 0.98, 1.0), 0.86, false, Vector2(3.6, 1.6))
	slate_cone.cull_mode = BaseMaterial3D.CULL_DISABLED
	var door_gothic := _mat_tex("door_manor_gothic_ebony.png", 2.0, 2.0, Color(0.76, 0.56, 0.60, 1.0), 0.84, true)
	var burgundy_mat := _mat_tex("carpet_manor_burgundy.png", 1.2, 1.2, Color(0.92, 0.86, 0.88, 1.0), 0.94, true)
	var iron_mat := _mat_solid(Color(0.12, 0.13, 0.16, 1.0), 0.46, 0.68)
	var gold_mute := _mat_solid(Color(0.62, 0.52, 0.28, 1.0), 0.42, 0.56)

	var win_warm := _mat_tex("window_leaded_glass.png", 1.0, 1.0, Color(0.88, 0.72, 0.48, 1.0), 0.30, false, Vector2(1.0, 1.8))
	win_warm.emission_enabled = true
	win_warm.emission = Color(0.95, 0.60, 0.22, 1.0)
	win_warm.emission_energy_multiplier = 0.34

	var win_dim := _mat_tex("window_leaded_glass.png", 1.0, 1.0, Color(0.66, 0.54, 0.38, 1.0), 0.34, false, Vector2(1.0, 1.8))
	win_dim.emission_enabled = true
	win_dim.emission = Color(0.88, 0.54, 0.20, 1.0)
	win_dim.emission_energy_multiplier = 0.20

	var win_dark := _mat_tex("window_leaded_glass.png", 1.0, 1.0, Color(0.18, 0.19, 0.24, 1.0), 0.36, false, Vector2(1.0, 1.6))

	# ---------------------------------------------------------
	# 1. COURTYARD BASE, WEATHED PLINTH & STONE WALKWAY
	# ---------------------------------------------------------
	_add_box(Vector3(5.84, 0.12, 4.78), Vector3(0.0, 0.06, -2.02), stone_moss)
	# Entry walkway slab leading from iron gate to Gothic front door
	_add_box(Vector3(1.66, 0.14, 1.64), Vector3(0.20, 0.07, -0.18), stone_trim)
	# Subtle weathered front steps rising to door threshold (y = 0.24 m)
	_add_box(Vector3(1.56, 0.24, 0.46), Vector3(0.20, 0.12, -0.78), stone_trim)
	_add_box(Vector3(1.70, 0.13, 0.28), Vector3(0.20, 0.065, -0.44), stone_trim)

	# ---------------------------------------------------------
	# 2. TALLER WEST GOTHIC GABLED WING (x = -2.85..+0.45 -> w = 3.30m, eave 3.42m, peak 4.82m)
	# ---------------------------------------------------------
	var w_cx: float = -1.20
	var w_cz: float = -2.72
	_add_box(Vector3(3.30, 3.42, 3.16), Vector3(w_cx, 1.71, w_cz), stone_wall)
	# Prominent stepped carved stone foundation plinth (alas batu y = 0.0..0.46m) + corner quoins (anti-slop)
	_add_box(Vector3(3.48, 0.44, 3.34), Vector3(w_cx, 0.22, w_cz), stone_moss)
	_add_box(Vector3(3.56, 0.08, 3.42), Vector3(w_cx, 0.46, w_cz), stone_trim)
	for sx in [-1.0, 1.0]:
		var qx: float = w_cx + sx * 1.63
		for qi in range(5):
			var qw: float = 0.34 if (qi % 2 == 0) else 0.22
			_add_box(Vector3(qw, 0.46, 0.22), Vector3(qx, 0.68 + float(qi) * 0.56, -1.08), stone_trim)
	# Side wall muted face
	_add_box(Vector3(0.08, 3.42, 3.12), Vector3(-2.87, 1.71, w_cz), stone_side)

	# Steep Gothic gable stone triangle (y = 3.42..4.68 m)
	var gable_mesh := _create_prism_mesh(1.65, 1.32, 3.16)
	var gable_mi := MeshInstance3D.new()
	gable_mi.mesh = gable_mesh
	gable_mi.material_override = stone_wall
	gable_mi.position = Vector3(w_cx, 3.42, w_cz)
	add_child(gable_mi)

	# Steep pitched dark slate roof slopes overhanging gable (peak ~4.82m)
	var slope_rise: float = 1.40
	var slope_run: float = 1.78
	var slope_len: float = sqrt(slope_rise * slope_rise + slope_run * slope_run) + 0.18
	var slope_deg: float = rad_to_deg(atan2(slope_rise, slope_run))
	for sx in [-1.0, 1.0]:
		_add_box(
			Vector3(slope_len, 0.14, 3.52),
			Vector3(w_cx + sx * slope_run * 0.5, 3.42 + slope_rise * 0.5 + 0.04, w_cz + 0.04),
			slate_roof,
			Vector3(0.0, 0.0, -sx * slope_deg)
		)
	# Ebony bargeboard fascia trim & Gothic pointed crest finial at gable apex
	for sx in [-1.0, 1.0]:
		_add_box(
			Vector3(slope_len, 0.18, 0.14),
			Vector3(w_cx + sx * slope_run * 0.5, 3.42 + slope_rise * 0.5 + 0.02, -1.00),
			ebony_mat,
			Vector3(0.0, 0.0, -sx * slope_deg)
		)
	_add_box(Vector3(0.08, 0.44, 0.08), Vector3(w_cx, 4.98, -1.00), iron_mat)
	# Proper pointed Gothic mullioned upper window in west gable (replaces small dark vent — Fix #5!)
	_add_box(Vector3(0.62, 0.10, 0.18), Vector3(w_cx, 3.64, -1.06), stone_trim)
	_add_box(Vector3(0.46, 0.58, 0.08), Vector3(w_cx, 3.96, -1.07), win_dim, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.06, 0.58, 0.12), Vector3(w_cx, 3.96, -1.04), ebony_mat)
	for sx in [-1.0, 1.0]:
		_add_box(Vector3(0.11, 0.58, 0.14), Vector3(w_cx + sx * 0.26, 3.96, -1.05), stone_trim)
		_add_box(Vector3(0.38, 0.11, 0.16), Vector3(w_cx + sx * 0.14, 4.30, -1.04), stone_trim, Vector3(0.0, 0.0, -sx * 44.0))

	# Projecting 3-faceted ground-floor Bay Window (x = -1.78, y = 0.36..2.02m)
	_build_bay_window(Vector3(-1.78, 0.36, -1.08), stone_trim, stone_moss, ebony_mat, win_warm, win_dim)
	# Corbelled small iron balcony above Bay Window + tall Gothic French window (dim/warm)
	_build_small_balcony(Vector3(-1.78, 2.02, -0.78), stone_trim, ebony_mat, iron_mat, win_dim)

	# Tall Clustered Gothic Stone Chimney (x = -2.25, peak 5.26–5.40m < 5.62m, reads clearly above west slope)
	_add_box(Vector3(0.62, 2.10, 0.56), Vector3(-2.25, 4.19, -3.45), stone_wall)
	_add_box(Vector3(0.76, 0.16, 0.68), Vector3(-2.25, 5.20, -3.45), stone_trim)
	for px_off in [-0.15, 0.15]:
		_add_box(Vector3(0.18, 0.22, 0.18), Vector3(-2.25 + px_off, 5.36, -3.45), ebony_mat)

	# ---------------------------------------------------------
	# 3. RECESSED CENTRAL/EAST ENTRY WING (x = -0.55..+1.75, eave 3.10m, steep roof 4.12m)
	# ---------------------------------------------------------
	_add_box(Vector3(2.30, 3.10, 3.04), Vector3(0.60, 1.55, -2.62), stone_wall)
	_add_box(Vector3(2.40, 0.36, 3.12), Vector3(0.60, 0.18, -2.62), stone_moss)
	# Steep shed/gable roof sloping down to entry wing front eave
	_add_box(Vector3(2.58, 0.14, 2.48), Vector3(0.60, 3.60, -2.02), slate_roof, Vector3(36.0, 0.0, 0.0))
	_add_box(Vector3(2.56, 0.14, 1.65), Vector3(0.60, 3.62, -3.48), slate_roof, Vector3(-36.0, 0.0, 0.0))
	# Entry porch stone side buttresses + stepped quoins + flanking wall lanterns illuminating burgundy door (Fix #2!)
	for sx in [-1.0, 1.0]:
		var bx: float = 0.20 + sx * 0.78
		_add_box(Vector3(0.26, 2.58, 0.38), Vector3(bx, 1.29, -0.96), stone_trim)
		_add_box(Vector3(0.30, 0.16, 0.44), Vector3(bx, 2.60, -0.94), stone_trim)
		# Wrought-iron wall lantern mounted on door jamb buttress with LayeredOrganicFlame
		var lpos := Vector3(bx, 1.72, -0.72)
		_add_box(Vector3(0.05, 0.05, 0.18), lpos + Vector3(0.0, 0.14, -0.06), iron_mat)
		_add_box(Vector3(0.18, 0.04, 0.18), lpos + Vector3(0.0, 0.11, 0.01), iron_mat)
		_add_box(Vector3(0.16, 0.04, 0.16), lpos + Vector3(0.0, -0.10, 0.01), iron_mat)
		var lfl := LayeredOrganicFlame.new()
		lfl.configure(0.12, 0.18, 0.06, false, null, 0.0)
		lfl.position = lpos + Vector3(0.0, -0.04, 0.01)
		add_child(lfl)

	# 2 deep wine-burgundy heraldic banners flanking entry / upper stone bays (Fix #5)
	_add_ext_sprite("prop_manor_exterior_banner.png", Vector3(-0.62, 2.58, -0.92), 0.96)
	_add_ext_sprite("prop_manor_exterior_banner.png", Vector3(1.12, 2.48, -0.96), 0.88)

	# STANDARDIZED GOTHIC DOUBLE DOOR (readable deep wine-burgundy #56222D — NOT black hole, NOT orange!)
	BuildingStandards.build_standard_door_assembly(
		self,
		Vector3(0.20, 0.24, -1.04),
		Vector2(1.18, 1.80),
		door_gothic,
		stone_trim,
		stone_trim,
		iron_mat,
		true
	)
	# Pointed Gothic stone arch hood + burgundy lancet tympanum + prominent carved stone Valerian shield relief
	_build_pointed_arch_hood(Vector3(0.20, 2.04, -0.94), stone_trim, burgundy_mat, gold_mute)
	_add_ext_sprite("sign_manor_stone_shield.png", Vector3(0.20, 2.46, -0.78), 0.62)

	# ---------------------------------------------------------
	# 4. EAST CORNER CONICAL TURRET (x = +2.10, z = -1.75, r = 0.84m, finial 5.44m < 5.62m!)
	# ---------------------------------------------------------
	_build_corner_turret(Vector3(2.10, 0.0, -1.75), stone_wall, stone_trim, slate_cone, iron_mat, gold_mute, win_warm, win_dark)

	# ---------------------------------------------------------
	# 5. FRONT COURTYARD WROUGHT-IRON FENCE & ASYMMETRICALLY OPEN GATE (z = +0.44)
	# ---------------------------------------------------------
	_build_courtyard_fence_and_gate(stone_moss, stone_trim, iron_mat)

	# 5B. TAHAP 15A ANTI-SLOP WEAR (reuses existing stone_moss/ebony_mat/iron_mat -> 0 extra DC!)
	_add_box(Vector3(0.42, 0.18, 0.06), Vector3(-2.48, 0.16, -1.04), stone_moss, Vector3(0.0, 0.0, 5.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.28, 0.14, 0.08), Vector3(-1.32, 0.42, -0.68), stone_moss, Vector3(0.0, 12.0, -4.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.36, 0.28, 0.03), Vector3(1.18, 2.86, -1.08), ebony_mat, Vector3(0.0, 0.0, -2.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.045, 0.28, 0.045), Vector3(-1.02, 0.62, 0.44), iron_mat, Vector3(0.0, 0.0, 11.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# ---------------------------------------------------------
	# 6. STRICT 2 SHADOWLESS OMNILIGHT3Ds (balanced door fill + forecourt gate pool)
	# ---------------------------------------------------------
	add_child(BuildingStandards.configure_shadowless_omni(
		Vector3(0.20, 1.95, -0.45),
		Color(1.0, 0.86, 0.68, 1.0),
		0.95,
		3.5,
		1.32
	))
	add_child(BuildingStandards.configure_shadowless_omni(
		Vector3(0.20, 1.25, 0.95),
		Color(0.95, 0.82, 0.62, 1.0),
		0.72,
		3.3,
		1.35
	))

	# ---------------------------------------------------------
	# 7. COLLIDERS (main wings + turret + side fences, open gate entrance!)
	# ---------------------------------------------------------
	var body := StaticBody3D.new()
	body.name = "NobleManorExteriorCollider"
	body.collision_layer = 1
	body.collision_mask = 0
	var shapes: Array[Dictionary] = [
		{"sz": Vector3(3.38, 4.0, 3.24), "pos": Vector3(-1.20, 2.0, -2.72)},
		{"sz": Vector3(2.38, 3.6, 3.10), "pos": Vector3(0.60, 1.8, -2.62)},
		{"sz": Vector3(1.70, 4.0, 1.70), "pos": Vector3(2.10, 2.0, -1.75)},
		{"sz": Vector3(2.15, 1.1, 0.30), "pos": Vector3(-1.78, 0.55, 0.44)},
		{"sz": Vector3(1.78, 1.1, 0.30), "pos": Vector3(1.98, 0.55, 0.44)},
	]
	for sh_d in shapes:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = sh_d["sz"] as Vector3
		cs.shape = sh
		cs.position = sh_d["pos"] as Vector3
		body.add_child(cs)
	add_child(body)


func _build_bay_window(base_pos: Vector3, trim_mat: Material, moss_mat: Material, ebony_mat: Material, glass_a: Material, glass_b: Material) -> void:
	# Lower stone apron + projecting 3-faceted bay base
	_add_box(Vector3(1.38, 0.48, 0.48), base_pos + Vector3(0.0, 0.24, 0.14), moss_mat)
	_add_box(Vector3(1.48, 0.10, 0.56), base_pos + Vector3(0.0, 0.48, 0.16), trim_mat)
	# Center & angled side window mullions
	_add_box(Vector3(0.56, 1.06, 0.08), base_pos + Vector3(0.0, 1.06, 0.36), glass_a, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.42, 1.06, 0.08), base_pos + Vector3(-0.49, 1.06, 0.22), glass_b, Vector3(0.0, -34.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.42, 1.06, 0.08), base_pos + Vector3(0.49, 1.06, 0.22), glass_a, Vector3(0.0, 34.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	# Vertical stone corner mullions & ebony top lintel
	for mx in [-0.66, -0.28, 0.28, 0.66]:
		var mz: float = 0.36 if absf(mx) < 0.4 else 0.16
		_add_box(Vector3(0.11, 1.12, 0.14), base_pos + Vector3(mx, 1.06, mz), trim_mat)
	_add_box(Vector3(1.50, 0.14, 0.58), base_pos + Vector3(0.0, 1.62, 0.18), ebony_mat)


func _build_small_balcony(pos: Vector3, trim_mat: Material, ebony_mat: Material, iron_mat: Material, glass_mat: Material) -> void:
	# Corbelled stone slab + wrought-iron railing + tall Gothic French window behind
	_add_box(Vector3(1.44, 0.12, 0.58), pos + Vector3(0.0, 0.06, 0.0), trim_mat)
	for cx in [-0.54, 0.0, 0.54]:
		_add_box(Vector3(0.14, 0.18, 0.26), pos + Vector3(cx, -0.09, -0.08), trim_mat)
	# Iron top & bottom rails + vertical balusters
	_add_box(Vector3(1.44, 0.045, 0.05), pos + Vector3(0.0, 0.54, 0.26), iron_mat)
	for bi in range(-6, 7):
		_add_box(Vector3(0.032, 0.44, 0.032), pos + Vector3(float(bi) * 0.11, 0.32, 0.26), iron_mat)
	for sx in [-1.0, 1.0]:
		_add_box(Vector3(0.045, 0.045, 0.54), pos + Vector3(sx * 0.70, 0.54, 0.0), iron_mat)
		_add_box(Vector3(0.06, 0.52, 0.06), pos + Vector3(sx * 0.70, 0.36, 0.26), iron_mat)
	# Recessed upper French door/window
	_add_box(Vector3(0.76, 1.08, 0.08), pos + Vector3(0.0, 0.60, -0.32), ebony_mat)
	_add_box(Vector3(0.60, 0.96, 0.05), pos + Vector3(0.0, 0.60, -0.26), glass_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


func _build_pointed_arch_hood(pos: Vector3, trim_mat: Material, burgundy_mat: Material, gold_mat: Material) -> void:
	# Angled Gothic pointed arch molding enclosing a deep burgundy tympanum
	_add_box(Vector3(1.06, 0.12, 0.20), pos + Vector3(0.0, 0.04, 0.02), trim_mat)
	for sx in [-1.0, 1.0]:
		_add_box(Vector3(0.86, 0.14, 0.22), pos + Vector3(sx * 0.34, 0.34, 0.04), trim_mat, Vector3(0.0, 0.0, -sx * 44.0))
	# Recessed burgundy lancet tympanum triangle
	var tymp := _create_prism_mesh(0.56, 0.52, 0.10)
	var tmi := MeshInstance3D.new()
	tmi.mesh = tymp
	tmi.material_override = burgundy_mat
	tmi.position = pos + Vector3(0.0, 0.06, -0.02)
	add_child(tmi)
	# Carved small Valerian stone shield crest at apex (pure architecture, NOT a prop sprite)
	_add_box(Vector3(0.24, 0.28, 0.09), pos + Vector3(0.0, 0.36, 0.08), trim_mat)
	_add_box(Vector3(0.14, 0.16, 0.06), pos + Vector3(0.0, 0.36, 0.11), gold_mat)


func _build_corner_turret(pos: Vector3, stone_wall: Material, stone_trim: Material, slate_cone: Material, iron_mat: Material, gold_mat: Material, win_warm: Material, win_dark: Material) -> void:
	# Stepped stone plinth ring wrapping turret base (alas batu — Fix #5)
	var t_plinth := CylinderMesh.new()
	t_plinth.top_radius = 0.94
	t_plinth.bottom_radius = 0.98
	t_plinth.height = 0.44
	t_plinth.radial_segments = 12
	t_plinth.rings = 1
	var tp_mi := MeshInstance3D.new()
	tp_mi.mesh = t_plinth
	tp_mi.material_override = stone_trim
	tp_mi.position = pos + Vector3(0.0, 0.22, 0.0)
	add_child(tp_mi)

	# Cylindrical stone tourelle body (r = 0.84, y = 0.0..3.68m)
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.84
	cyl.bottom_radius = 0.86
	cyl.height = 3.68
	cyl.radial_segments = 12
	cyl.rings = 1
	var cmi := MeshInstance3D.new()
	cmi.mesh = cyl
	cmi.material_override = stone_wall
	cmi.position = pos + Vector3(0.0, 1.84, 0.0)
	add_child(cmi)

	# Corbelled stone ring cornice (y = 3.56..3.74m)
	var cor := CylinderMesh.new()
	cor.top_radius = 0.94
	cor.bottom_radius = 0.82
	cor.height = 0.22
	cor.radial_segments = 12
	cor.rings = 1
	var cor_mi := MeshInstance3D.new()
	cor_mi.mesh = cor
	cor_mi.material_override = stone_trim
	cor_mi.position = pos + Vector3(0.0, 3.63, 0.0)
	add_child(cor_mi)

	# Steep conical slate roof (y = 3.74..5.28m) + wrought-iron finial (5.44m < 5.62m!)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.04
	cone.bottom_radius = 1.02
	cone.height = 1.54
	cone.radial_segments = 14
	cone.rings = 1
	var cn_mi := MeshInstance3D.new()
	cn_mi.mesh = cone
	cn_mi.material_override = slate_cone
	cn_mi.position = pos + Vector3(0.0, 3.74 + 0.77, 0.0)
	add_child(cn_mi)

	_add_box(Vector3(0.04, 0.20, 0.04), pos + Vector3(0.0, 5.34, 0.0), iron_mat)
	var orb := SphereMesh.new()
	orb.radius = 0.055
	orb.height = 0.11
	orb.radial_segments = 10
	orb.rings = 6
	var omi := MeshInstance3D.new()
	omi.mesh = orb
	omi.material_override = gold_mat
	omi.position = pos + Vector3(0.0, 5.38, 0.0)
	add_child(omi)

	# Narrow Gothic lancet slits on turret face (one warm, one dark for asymmetry)
	_add_box(Vector3(0.20, 0.62, 0.06), pos + Vector3(0.06, 1.48, 0.83), win_warm, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.18, 0.56, 0.06), pos + Vector3(0.16, 2.74, 0.82), win_dark, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


func _build_courtyard_fence_and_gate(stone_moss: Material, stone_trim: Material, iron_mat: Material) -> void:
	var fz: float = 0.44
	# Left & Right low stone curbs + black wrought-iron spear fences
	var spans: Array[Vector2] = [Vector2(-2.85, -0.68), Vector2(1.08, 2.85)]
	for sp in spans:
		var x0: float = sp.x
		var x1: float = sp.y
		var sw: float = x1 - x0
		var cx_s: float = (x0 + x1) * 0.5
		_add_box(Vector3(sw, 0.22, 0.22), Vector3(cx_s, 0.11, fz), stone_moss)
		_add_box(Vector3(sw + 0.04, 0.05, 0.26), Vector3(cx_s, 0.24, fz), stone_trim)
		_add_box(Vector3(sw, 0.04, 0.04), Vector3(cx_s, 0.72, fz), iron_mat)
		_add_box(Vector3(sw, 0.04, 0.04), Vector3(cx_s, 0.36, fz), iron_mat)
		var count: int = int(floor(sw / 0.20))
		for bi in range(count + 1):
			var bx: float = lerpf(x0 + 0.06, x1 - 0.06, float(bi) / float(maxi(1, count)))
			_add_box(Vector3(0.032, 0.64, 0.032), Vector3(bx, 0.56, fz), iron_mat)

	# Twin stone gate piers with wrought-iron LayeredOrganicFlame lanterns
	for gx in [-0.68, 1.08]:
		_add_box(Vector3(0.32, 1.06, 0.32), Vector3(gx, 0.53, fz), stone_moss)
		_add_box(Vector3(0.38, 0.09, 0.38), Vector3(gx, 1.08, fz), stone_trim)
		_add_box(Vector3(0.18, 0.05, 0.18), Vector3(gx, 1.15, fz), iron_mat)
		_add_box(Vector3(0.20, 0.04, 0.20), Vector3(gx, 1.39, fz), iron_mat)
		var fl := LayeredOrganicFlame.new()
		fl.configure(0.11, 0.16, 0.055, false, null, 0.0)
		fl.position = Vector3(gx, 1.24, fz)
		add_child(fl)

	# Asymmetrically swung-open wrought-iron gate leaves (78 deg left, 66 deg right) — unobstructed sightline!
	_build_iron_gate_leaf(Vector3(-0.54, 0.26, fz), 0.72, 78.0, iron_mat)
	_build_iron_gate_leaf(Vector3(0.94, 0.26, fz), -0.72, -66.0, iron_mat)


func _build_iron_gate_leaf(hinge_pos: Vector3, leaf_dx: float, yaw_deg: float, iron_mat: Material) -> void:
	var holder := Node3D.new()
	holder.position = hinge_pos
	holder.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	add_child(holder)
	var lw: float = absf(leaf_dx)
	var dir: float = signf(leaf_dx)
	_add_box_to(holder, Vector3(lw, 0.04, 0.04), Vector3(dir * lw * 0.5, 0.58, 0.0), iron_mat)
	_add_box_to(holder, Vector3(lw, 0.04, 0.04), Vector3(dir * lw * 0.5, 0.14, 0.0), iron_mat)
	for i in range(4):
		var px: float = dir * (0.08 + float(i) * (lw - 0.14) / 3.0)
		_add_box_to(holder, Vector3(0.032, 0.62, 0.032), Vector3(px, 0.34, 0.0), iron_mat)


func _create_prism_mesh(half_w: float, height: float, depth: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hz: float = depth * 0.5
	var fl := Vector3(-half_w, 0.0, hz)
	var fr := Vector3(half_w, 0.0, hz)
	var ft := Vector3(0.0, height, hz)
	var bl := Vector3(-half_w, 0.0, -hz)
	var br := Vector3(half_w, 0.0, -hz)
	var bt := Vector3(0.0, height, -hz)
	st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(fl)
	st.set_uv(Vector2(0.5, 0.0)); st.add_vertex(ft)
	st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(fr)
	st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(br)
	st.set_uv(Vector2(0.5, 0.0)); st.add_vertex(bt)
	st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(bl)
	st.generate_normals()
	return st.commit()


func _add_ext_sprite(fname: String, pos: Vector3, height_m: float) -> Sprite3D:
	var tex := _load_tex(PROP_DIR + fname)
	var sp := Sprite3D.new()
	sp.texture = tex
	var th: int = maxi(1, tex.get_height()) if tex != null else 64
	sp.pixel_size = height_m / float(th)
	sp.position = pos
	sp.shaded = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sp)
	return sp


func _add_box(size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, shadow_mode: GeometryInstance3D.ShadowCastingSetting = GeometryInstance3D.SHADOW_CASTING_SETTING_ON) -> MeshInstance3D:
	return _add_box_to(self, size, pos, mat, rot_deg, shadow_mode)


func _add_box_to(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, shadow_mode: GeometryInstance3D.ShadowCastingSetting = GeometryInstance3D.SHADOW_CASTING_SETTING_ON) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = shadow_mode
	parent.add_child(mi)
	return mi
