extends Node3D

const TEX_DIR := "res://assets/buildings/textures/"

# Royal Library (library) Phase A — Classical Ivory Shell (NO props yet)
# City lot: 5.80m (-2.90..+2.90) x 4.40m (-4.40..0.00) on Upper Row (y = 0.0)
# Calibrated total height: 5.78m (finial peak) so full dome + cupola stay inside HD2DCamera3D below HUD.
const LOT_W := 5.80
const BODY_W := 5.12
const BODY_D := 3.20
const BODY_Z_FRONT := -1.12
const BODY_Z_BACK := -4.32
const BODY_CZ := -2.72
const PODIUM_H := 0.48
const WALL_TOP_Y := 3.34
const ENTAB_TOP_Y := 3.66
const PED_PEAK_Y := 4.56
const DOME_CZ := -2.52

var _tex_cache: Dictionary = {}


func _ready() -> void:
	# Label sits cleanly above entablature & pediment without covering architrave or door
	set_meta(&"door_label_y", 4.55)
	set_meta(&"door_label_z", -0.50)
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


func _mat_solid(col: Color, roughness: float = 0.90, metallic: float = 0.0, em_energy: float = 0.0, em_col: Color = Color.BLACK) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = roughness
	m.metallic = metallic
	m.metallic_specular = 0.0 if metallic == 0.0 else 0.45
	if em_energy > 0.0:
		m.emission_enabled = true
		m.emission = em_col
		m.emission_energy_multiplier = em_energy
	return m


func _build_exterior() -> void:
	# Catatan 13C #1: paler classical moonlit ivory landmark calibrated to 13B harmonic range (~52-55 luma, 0 extra lights)
	var ivory_wall := _mat_tex("stone_library_ivory.png", BODY_W, WALL_TOP_Y - PODIUM_H, Color(0.49, 0.48, 0.45, 1.0), 0.94)
	var ivory_side := _mat_tex("stone_library_ivory.png", BODY_D, WALL_TOP_Y - PODIUM_H, Color(0.41, 0.40, 0.38, 1.0), 0.94)
	var ivory_trim := _mat_tex("stone_library_ivory.png", 1.8, 0.7, Color(0.54, 0.52, 0.48, 1.0), 0.92)
	var ivory_recess := _mat_tex("stone_library_ivory.png", 2.2, 1.2, Color(0.36, 0.35, 0.33, 1.0), 0.95)
	var ivory_fluted := _mat_tex("stone_library_fluted.png", 0.95, 2.55, Color(0.56, 0.54, 0.50, 1.0), 0.91)
	var plinth_mat := _mat_tex("stone_library_ivory.png", 2.8, 0.6, Color(0.43, 0.42, 0.40, 1.0), 0.94)
	var step_mat := _mat_tex("stone_library_ivory.png", 2.8, 0.4, Color(0.46, 0.45, 0.42, 1.0), 0.93)
	var dome_patina := _mat_tex("dome_library_patina.png", 4.0, 2.0, Color(0.68, 0.72, 0.70, 1.0), 0.82, false, Vector2(4.0, 1.2))
	dome_patina.cull_mode = BaseMaterial3D.CULL_DISABLED
	# Cooled deep mahogany door (reduced orange cast per Tahap 13B-C)
	var door_mahogany := _mat_tex("door_library_mahogany.png", 2.0, 2.0, Color(0.52, 0.42, 0.44, 1.0), 0.86, true)

	var win_warm := _mat_tex("window_leaded_glass.png", 1.0, 1.0, Color(0.88, 0.74, 0.52, 1.0), 0.30, false, Vector2(1.0, 2.2))
	win_warm.emission_enabled = true
	win_warm.emission = Color(0.95, 0.62, 0.24, 1.0)
	win_warm.emission_energy_multiplier = 0.32

	var win_dim := _mat_tex("window_leaded_glass.png", 1.0, 1.0, Color(0.72, 0.60, 0.44, 1.0), 0.34, false, Vector2(1.0, 2.2))
	win_dim.emission_enabled = true
	win_dim.emission = Color(0.92, 0.56, 0.20, 1.0)
	win_dim.emission_energy_multiplier = 0.24

	var brass_mat := _mat_solid(Color(0.68, 0.54, 0.28, 1.0), 0.44, 0.52)
	var iron_mat := _mat_solid(Color(0.14, 0.15, 0.19, 1.0), 0.48, 0.66)
	var roof_slate := _mat_tex("roof_knight_slate.png", 5.2, 3.2, Color(0.72, 0.74, 0.78, 1.0), 0.92)
	var book_page_mat := _mat_solid(Color(0.84, 0.80, 0.72, 1.0), 0.92, 0.0)

	# ---------------------------------------------------------
	# 1. PROJECTING PODIUM / PLINTH (y = 0.00..0.48 m) + 5-STEP WIDE STAIRCASE
	# ---------------------------------------------------------
	var wing_w: float = 1.36  # left: -2.74..-1.38, right: +1.38..+2.74
	var podium_d: float = 4.10  # z = -4.34..-0.24
	var podium_cz: float = -2.29
	# Solid rear podium deck under hall & portico floor
	_add_box(Vector3(BODY_W + 0.36, PODIUM_H, 3.22), Vector3(0.0, PODIUM_H * 0.5, -2.73), plinth_mat)
	# Projecting left & right portico wings flanking wide front stair opening (2.76 m gap!)
	for sx in [-1.0, 1.0]:
		var wx: float = sx * (1.38 + wing_w * 0.5)
		_add_box(Vector3(wing_w, PODIUM_H, 0.88), Vector3(wx, PODIUM_H * 0.5, -0.68), plinth_mat)
		# Base lip & top cap molding on podium cheeks
		_add_box(Vector3(wing_w + 0.10, 0.11, 0.98), Vector3(wx, 0.055, -0.66), ivory_trim)
		_add_box(Vector3(wing_w + 0.08, 0.09, 0.96), Vector3(wx, PODIUM_H - 0.045, -0.66), ivory_trim)
	# Portico porch floor between facade (-1.12) and front pillars (-0.24)
	_add_box(Vector3(2.78, PODIUM_H, 0.88), Vector3(0.0, PODIUM_H * 0.5, -0.68), step_mat)

	# 5 crisp front stone steps (y = 0.00..0.48 m, z = -0.24..+0.88, bottom 2.94m wide)
	var step_count: int = 5
	for i in range(step_count):
		var step_top: float = PODIUM_H * (float(step_count - i) / float(step_count))
		var step_w: float = 2.76 + (0.18 if i == step_count - 1 else float(i) * 0.03)
		var tread_d: float = 0.23
		var step_z_front: float = -0.24 + float(i + 1) * tread_d
		var step_z_back: float = -0.28
		var sz: float = step_z_front - step_z_back
		_add_box(Vector3(step_w, step_top, sz), Vector3(0.0, step_top * 0.5, step_z_back + sz * 0.5), step_mat)
		# Subtle projecting nosing lip on each step edge so risers catch moonlight cleanly
		_add_box(Vector3(step_w + 0.04, 0.035, 0.05), Vector3(0.0, step_top - 0.015, step_z_front + 0.01), ivory_trim)

	# Stepped carved cheek walls flanking the staircase + pedestal wrought-iron lanterns
	for sx in [-1.0, 1.0]:
		var cx_cheek: float = sx * 1.48
		_add_box(Vector3(0.24, 0.68, 0.56), Vector3(cx_cheek, 0.34, 0.02), plinth_mat)
		_add_box(Vector3(0.30, 0.08, 0.62), Vector3(cx_cheek, 0.70, 0.02), ivory_trim)
		_add_box(Vector3(0.24, 0.48, 0.58), Vector3(cx_cheek, 0.24, 0.58), plinth_mat)
		_add_box(Vector3(0.30, 0.08, 0.64), Vector3(cx_cheek, 0.50, 0.58), ivory_trim)
		_build_pedestal_lantern(Vector3(cx_cheek, 0.54, 0.60), iron_mat)

	# ---------------------------------------------------------
	# 2. RECESSED MAIN IVORY HALL BODY (z = -1.12..-4.32, y = 0.48..3.34 m)
	# ---------------------------------------------------------
	var body_h: float = WALL_TOP_Y - PODIUM_H
	_add_box(Vector3(BODY_W, body_h, BODY_D), Vector3(0.0, PODIUM_H + body_h * 0.5, BODY_CZ), ivory_wall)
	# Side wall muted faces (slightly darker so building corner reads distinctly)
	for sx in [-1.0, 1.0]:
		_add_box(Vector3(0.08, body_h, BODY_D - 0.04), Vector3(sx * (BODY_W * 0.5 + 0.02), PODIUM_H + body_h * 0.5, BODY_CZ), ivory_side)
		# Rusticated corner pilasters (front & rear)
		_add_box(Vector3(0.32, body_h + 0.06, 0.30), Vector3(sx * (BODY_W * 0.5 - 0.02), PODIUM_H + body_h * 0.5, BODY_Z_FRONT + 0.04), ivory_trim)
		_add_box(Vector3(0.30, body_h + 0.06, 0.28), Vector3(sx * (BODY_W * 0.5 - 0.02), PODIUM_H + body_h * 0.5, BODY_Z_BACK + 0.06), ivory_trim)
		# Subtle horizontal stringcourse on sides
		_add_box(Vector3(0.14, 0.12, BODY_D + 0.08), Vector3(sx * (BODY_W * 0.5 + 0.04), 1.06, BODY_CZ), ivory_trim)

	# Front horizontal molded stringcourse flanking the central doorway
	for sx in [-1.0, 1.0]:
		_add_box(Vector3(1.66, 0.12, 0.12), Vector3(sx * 1.72, 1.06, BODY_Z_FRONT + 0.04), ivory_trim)
	# Rear/side flat slate roof deck + stepped parapet cornice
	_add_box(Vector3(BODY_W + 0.10, 0.16, BODY_D + 0.10), Vector3(0.0, WALL_TOP_Y + 0.08, BODY_CZ), roof_slate)
	_add_box(Vector3(BODY_W + 0.28, 0.24, 0.22), Vector3(0.0, WALL_TOP_Y + 0.20, BODY_Z_BACK + 0.02), ivory_trim)
	for sx in [-1.0, 1.0]:
		_add_box(Vector3(0.22, 0.24, BODY_D + 0.18), Vector3(sx * (BODY_W * 0.5 + 0.04), WALL_TOP_Y + 0.20, BODY_CZ), ivory_trim)

	# ---------------------------------------------------------
	# 3. PROJECTING 4-PILLAR FLUTED PORTICO (z = -0.44, 0.68 m porch depth!)
	# ---------------------------------------------------------
	var pillar_xs: Array[float] = [-2.18, -0.96, 0.96, 2.18]
	for px in pillar_xs:
		_build_fluted_pillar(Vector3(px, PODIUM_H, -0.44), WALL_TOP_Y - PODIUM_H, ivory_fluted, ivory_trim)

	# Portico shadowed ceiling soffit connecting pillars back to main facade
	_add_box(Vector3(5.38, 0.14, 0.96), Vector3(0.0, WALL_TOP_Y - 0.04, -0.72), ivory_recess)

	# ---------------------------------------------------------
	# 4. 2 DEEPLY RECESSED TALL ARCHED LEADED WINDOWS (x = +/-1.56)
	# ---------------------------------------------------------
	_build_arched_recessed_window(Vector3(-1.56, 1.08, BODY_Z_FRONT), ivory_trim, ivory_recess, win_warm)
	_build_arched_recessed_window(Vector3(1.56, 1.08, BODY_Z_FRONT), ivory_trim, ivory_recess, win_dim)

	# ---------------------------------------------------------
	# 5. STANDARDIZED DOUBLE MAHOGANY DOOR + ARCHED TRANSOM
	# ---------------------------------------------------------
	BuildingStandards.build_standard_door_assembly(
		self,
		Vector3(0.0, PODIUM_H, BODY_Z_FRONT + 0.06),
		Vector2(1.24, 1.78),
		door_mahogany,
		ivory_trim,
		step_mat,
		iron_mat,
		true
	)
	# Molded stone arch surround + arched leaded transom glass above doorway (y = 2.26..2.76 m)
	_add_box(Vector3(1.38, 0.50, 0.10), Vector3(0.0, 2.52, BODY_Z_FRONT + 0.02), ivory_recess)
	_add_box(Vector3(1.16, 0.44, 0.06), Vector3(0.0, 2.50, BODY_Z_FRONT + 0.08), win_warm, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	for k in range(-3, 4):
		var ang: float = float(k) * 0.25
		var ax: float = sin(ang) * 0.72
		var ay: float = 2.40 + cos(ang) * 0.46
		var arch_mat: Material = ivory_trim if k != 0 else brass_mat
		_add_box(Vector3(0.24, 0.15, 0.18), Vector3(ax, ay, BODY_Z_FRONT + 0.10), arch_mat, Vector3(0.0, 0.0, -rad_to_deg(ang)))

	# ---------------------------------------------------------
	# 6. MOLDED ENTABLATURE, FRIEZE & REPEATING DENTIL BLOCKS (y = 3.34..3.66 m)
	# ---------------------------------------------------------
	# Lower architrave beam
	_add_box(Vector3(5.38, 0.10, 0.94), Vector3(0.0, WALL_TOP_Y + 0.05, -0.66), ivory_trim)
	# Recessed frieze band
	_add_box(Vector3(5.26, 0.12, 0.86), Vector3(0.0, WALL_TOP_Y + 0.16, -0.70), ivory_recess)
	# Repeating projecting dentil blocks along front cornice
	for di in range(-12, 13):
		var dx: float = float(di) * 0.21
		_add_box(Vector3(0.11, 0.07, 0.10), Vector3(dx, WALL_TOP_Y + 0.24, -0.22), ivory_trim)
	# Overhanging crown cornice molding
	_add_box(Vector3(5.60, 0.09, 1.06), Vector3(0.0, ENTAB_TOP_Y - 0.03, -0.64), ivory_trim)

	# ---------------------------------------------------------
	# 7. TALLER, DEEPLY RELIEVED TRIANGULAR PEDIMENT (y = 3.66..4.56 m, 0.90m rise)
	# ---------------------------------------------------------
	_build_relieved_pediment(ivory_trim, ivory_recess, brass_mat, book_page_mat)

	# ---------------------------------------------------------
	# 8. STEPPED CIRCULAR DRUM + RIBBED PATINA-BRONZE DOME + CUPOLA (peak 5.78m)
	# ---------------------------------------------------------
	_build_dome_assembly(ivory_wall, ivory_trim, ivory_recess, dome_patina, brass_mat, win_dim)

	# ---------------------------------------------------------
	# 8B. TAHAP 15A ANTI-SLOP WEATHERING (reuses ivory_recess/iron_mat + 1 ivy mat -> only +1 DC!)
	# ---------------------------------------------------------
	var soot_stain: Material = ivory_recess
	var crack_dark: Material = iron_mat
	var vine_leaf := _mat_solid(Color(0.17, 0.26, 0.14, 1.0), 0.94)
	var vine_stem: Material = vine_leaf
	var vine_leaf_dark: Material = vine_leaf
	# (a) Subtle translucent soot & rain-runoff streaks below entablature & near transom arch
	_add_box(Vector3(0.46, 0.22, 0.015), Vector3(-1.32, WALL_TOP_Y - 0.14, -0.22), soot_stain, Vector3(0.0, 0.0, 2.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.60, 0.16, 0.015), Vector3(1.18, WALL_TOP_Y - 0.12, -0.22), soot_stain, Vector3(0.0, 0.0, -1.5), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.32, 0.36, 0.015), Vector3(-0.74, 2.76, BODY_Z_FRONT + 0.03), soot_stain, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.48, 0.14, 0.015), Vector3(1.86, 0.22, -0.21), soot_stain, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	# (b) One hairline cracked & worn front stair tread (step 2 left + subtle step 4 right edge wear)
	_add_box(Vector3(0.34, 0.012, 0.020), Vector3(-0.66, 0.386, 0.14), crack_dark, Vector3(0.0, 24.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.18, 0.012, 0.018), Vector3(-0.54, 0.386, 0.09), crack_dark, Vector3(0.0, -34.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.14, 0.032, 0.035), Vector3(-0.75, 0.368, 0.22), crack_dark, Vector3(0.0, 8.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.22, 0.012, 0.018), Vector3(0.84, 0.195, 0.62), crack_dark, Vector3(0.0, -18.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	# (c) Fine asymmetric climbing night-ivy tendrils on WEST side ONLY (cheek wall + outer west fluted pillar)
	_add_box(Vector3(0.03, 0.48, 0.03), Vector3(-1.59, 0.28, 0.22), vine_stem, Vector3(6.0, 0.0, -8.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.03, 1.32, 0.03), Vector3(-2.31, 1.12, -0.34), vine_stem, Vector3(0.0, 0.0, 4.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.025, 0.68, 0.025), Vector3(-2.18, 0.96, -0.29), vine_stem, Vector3(0.0, 0.0, -12.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	for leaf_cfg in [
		[Vector3(-1.58, 0.38, 0.25), Vector3(0.09, 0.07, 0.05), 14.0, true],
		[Vector3(-1.53, 0.48, 0.22), Vector3(0.10, 0.08, 0.05), -18.0, false],
		[Vector3(-2.46, 0.50, -0.21), Vector3(0.12, 0.07, 0.06), 8.0, true],
		[Vector3(-2.34, 0.68, -0.27), Vector3(0.11, 0.09, 0.06), -14.0, false],
		[Vector3(-2.22, 0.84, -0.27), Vector3(0.10, 0.08, 0.06), 22.0, true],
		[Vector3(-2.32, 1.06, -0.28), Vector3(0.11, 0.08, 0.06), -10.0, true],
		[Vector3(-2.26, 1.24, -0.28), Vector3(0.09, 0.08, 0.05), 16.0, false],
		[Vector3(-2.33, 1.44, -0.29), Vector3(0.10, 0.07, 0.05), -20.0, true],
		[Vector3(-2.24, 1.64, -0.30), Vector3(0.08, 0.07, 0.05), 12.0, false],
	]:
		_add_box(
			leaf_cfg[1] as Vector3,
			leaf_cfg[0] as Vector3,
			vine_leaf if (leaf_cfg[3] as bool) else vine_leaf_dark,
			Vector3(0.0, float(leaf_cfg[2]), float(leaf_cfg[2]) * 0.5),
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		)

	# ---------------------------------------------------------
	# 9. STRICT 2 SHADOWLESS OMNILIGHT3Ds (compact range & night-calibrated warmth)
	# ---------------------------------------------------------
	add_child(BuildingStandards.configure_shadowless_omni(
		Vector3(0.0, 2.35, -0.66),
		Color(0.96, 0.86, 0.68, 1.0),
		0.44,
		3.8,
		1.35
	))
	add_child(BuildingStandards.configure_shadowless_omni(
		Vector3(0.0, 1.35, 1.15),
		Color(0.96, 0.86, 0.68, 1.0),
		0.26,
		3.6,
		1.38
	))

	# ---------------------------------------------------------
	# 10. COLLIDERS (hall body + left/right portico wings, open front stair apron)
	# ---------------------------------------------------------
	var body := StaticBody3D.new()
	body.name = "LibraryExteriorCollider"
	body.collision_layer = 1
	body.collision_mask = 0
	var cs_main := CollisionShape3D.new()
	var sh_main := BoxShape3D.new()
	sh_main.size = Vector3(BODY_W + 0.16, 4.0, BODY_D + 0.16)
	cs_main.shape = sh_main
	cs_main.position = Vector3(0.0, 2.0, BODY_CZ)
	body.add_child(cs_main)
	for sx in [-1.0, 1.0]:
		var cs_w := CollisionShape3D.new()
		var sh_w := BoxShape3D.new()
		sh_w.size = Vector3(1.26, 3.6, 0.84)
		cs_w.shape = sh_w
		cs_w.position = Vector3(sx * 2.05, 1.8, -0.68)
		body.add_child(cs_w)
	add_child(body)


func _build_fluted_pillar(base_pos: Vector3, total_h: float, fluted_mat: Material, trim_mat: Material) -> void:
	# Square plinth base
	_add_box(Vector3(0.42, 0.18, 0.42), base_pos + Vector3(0.0, 0.09, 0.0), trim_mat)
	# Lower torus molding
	var torus_bot := CylinderMesh.new()
	torus_bot.top_radius = 0.17
	torus_bot.bottom_radius = 0.19
	torus_bot.height = 0.08
	torus_bot.radial_segments = 10
	torus_bot.rings = 1
	var tb := MeshInstance3D.new()
	tb.mesh = torus_bot
	tb.material_override = trim_mat
	tb.position = base_pos + Vector3(0.0, 0.22, 0.0)
	add_child(tb)

	# 12-sided fluted classical shaft with gentle entasis taper
	var shaft_h: float = total_h - 0.56
	var shaft := CylinderMesh.new()
	shaft.top_radius = 0.135
	shaft.bottom_radius = 0.155
	shaft.height = shaft_h
	shaft.radial_segments = 12
	shaft.rings = 1
	var sm := MeshInstance3D.new()
	sm.mesh = shaft
	sm.material_override = fluted_mat
	sm.position = base_pos + Vector3(0.0, 0.26 + shaft_h * 0.5, 0.0)
	add_child(sm)

	# Necking collar + flared classical capital + square abacus
	var neck := CylinderMesh.new()
	neck.top_radius = 0.195
	neck.bottom_radius = 0.14
	neck.height = 0.14
	neck.radial_segments = 10
	neck.rings = 1
	var nm := MeshInstance3D.new()
	nm.mesh = neck
	nm.material_override = trim_mat
	nm.position = base_pos + Vector3(0.0, total_h - 0.22, 0.0)
	add_child(nm)
	_add_box(Vector3(0.44, 0.11, 0.44), base_pos + Vector3(0.0, total_h - 0.09, 0.0), trim_mat)


func _build_arched_recessed_window(base_pos: Vector3, trim_mat: Material, recess_mat: Material, glass_mat: Material) -> void:
	# Deep recessed reveal frame & projecting stone sill
	_add_box(Vector3(0.92, 0.10, 0.22), base_pos + Vector3(0.0, 0.0, 0.06), trim_mat)
	for sx in [-1.0, 1.0]:
		_add_box(Vector3(0.11, 1.56, 0.16), base_pos + Vector3(sx * 0.37, 0.80, 0.04), trim_mat)
	# Darkened reveal backing
	_add_box(Vector3(0.66, 1.62, 0.04), base_pos + Vector3(0.0, 0.84, -0.01), recess_mat)
	# Rectangular lower leaded glass pane + arched upper cap
	_add_box(Vector3(0.60, 1.48, 0.04), base_pos + Vector3(0.0, 0.78, 0.02), glass_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	var arch_disc := CylinderMesh.new()
	arch_disc.top_radius = 0.30
	arch_disc.bottom_radius = 0.30
	arch_disc.height = 0.04
	arch_disc.radial_segments = 10
	arch_disc.rings = 1
	var ad := MeshInstance3D.new()
	ad.mesh = arch_disc
	ad.material_override = glass_mat
	ad.position = base_pos + Vector3(0.0, 1.52, 0.02)
	ad.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	ad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ad)

	# Molded stone arch hood + protruding keystone
	for k in range(-3, 4):
		var ang: float = float(k) * 0.32
		var ax: float = sin(ang) * 0.36
		var ay: float = 1.52 + cos(ang) * 0.34
		_add_box(Vector3(0.14, 0.11, 0.16), base_pos + Vector3(ax, ay, 0.06), trim_mat, Vector3(0.0, 0.0, -rad_to_deg(ang)))
	_add_box(Vector3(0.15, 0.22, 0.20), base_pos + Vector3(0.0, 1.88, 0.08), trim_mat)


func _build_relieved_pediment(trim_mat: Material, recess_mat: Material, brass_mat: Material, page_mat: Material) -> void:
	# Recessed triangular tympanum (depth z = -0.36..-0.90)
	var half_w: float = 2.72
	var rise: float = PED_PEAK_Y - ENTAB_TOP_Y  # 0.90m
	var tymp_arr := _create_prism_mesh(half_w - 0.16, rise - 0.10, 0.62)
	var tymp := MeshInstance3D.new()
	tymp.mesh = tymp_arr
	tymp.material_override = recess_mat
	tymp.position = Vector3(0.0, ENTAB_TOP_Y, -0.66)
	add_child(tymp)

	# Thick projecting sloped raking cornices (gives strong shadow overhang!)
	var slope_len: float = sqrt(half_w * half_w + rise * rise) + 0.18
	var slope_deg: float = rad_to_deg(atan2(rise, half_w))
	for sx in [-1.0, 1.0]:
		var beam_pos := Vector3(sx * half_w * 0.5, ENTAB_TOP_Y + rise * 0.5 + 0.04, -0.52)
		_add_box(Vector3(slope_len, 0.16, 0.88), beam_pos, trim_mat, Vector3(0.0, 0.0, -sx * slope_deg))
		# Stepped inner molding lip under raking cornice
		_add_box(Vector3(slope_len - 0.34, 0.08, 0.22), beam_pos + Vector3(0.0, -0.10, 0.30), trim_mat, Vector3(0.0, 0.0, -sx * slope_deg))
		# Corner acroterion ornament block
		_add_box(Vector3(0.24, 0.26, 0.26), Vector3(sx * 2.66, ENTAB_TOP_Y + 0.14, -0.34), trim_mat)
	# Apex acroterion plinth
	_add_box(Vector3(0.32, 0.18, 0.28), Vector3(0.0, PED_PEAK_Y + 0.10, -0.36), trim_mat)

	# Sculpted 3D architectural relief inside tympanum: stone circular medallion + open book
	var med := CylinderMesh.new()
	med.top_radius = 0.30
	med.bottom_radius = 0.30
	med.height = 0.08
	med.radial_segments = 12
	med.rings = 1
	var med_mi := MeshInstance3D.new()
	med_mi.mesh = med
	med_mi.material_override = brass_mat
	med_mi.position = Vector3(0.0, ENTAB_TOP_Y + 0.38, -0.34)
	med_mi.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	add_child(med_mi)

	# Relief open book pages (pure architectural stone carving, NOT a prop sprite)
	_add_box(Vector3(0.20, 0.22, 0.07), Vector3(-0.11, ENTAB_TOP_Y + 0.38, -0.29), page_mat, Vector3(0.0, -14.0, 0.0))
	_add_box(Vector3(0.20, 0.22, 0.07), Vector3(0.11, ENTAB_TOP_Y + 0.38, -0.29), page_mat, Vector3(0.0, 14.0, 0.0))
	_add_box(Vector3(0.04, 0.24, 0.08), Vector3(0.0, ENTAB_TOP_Y + 0.38, -0.30), brass_mat)


func _build_dome_assembly(
	ivory_wall: Material,
	ivory_trim: Material,
	ivory_recess: Material,
	dome_patina: Material,
	brass_mat: Material,
	win_dim: Material
) -> void:
	# Square masonry plinth transition base (y = 3.50..3.92 — widened slightly for fuller dome!)
	_add_box(Vector3(3.42, 0.42, 2.94), Vector3(0.0, 3.71, DOME_CZ), ivory_wall)
	_add_box(Vector3(3.56, 0.10, 3.06), Vector3(0.0, 3.94, DOME_CZ), ivory_trim)

	# Circular pilastered stone drum (Tahap 13D-2: enlarged r = 1.62 m, y = 3.94..4.40 m)
	var drum := CylinderMesh.new()
	drum.top_radius = 1.62
	drum.bottom_radius = 1.62
	drum.height = 0.46
	drum.radial_segments = 16
	drum.rings = 1
	var drum_mi := MeshInstance3D.new()
	drum_mi.mesh = drum
	drum_mi.material_override = ivory_wall
	drum_mi.position = Vector3(0.0, 4.17, DOME_CZ)
	add_child(drum_mi)

	# Drum ring cornice
	var cornice := CylinderMesh.new()
	cornice.top_radius = 1.72
	cornice.bottom_radius = 1.68
	cornice.height = 0.10
	cornice.radial_segments = 16
	cornice.rings = 1
	var cor_mi := MeshInstance3D.new()
	cor_mi.mesh = cornice
	cor_mi.material_override = ivory_trim
	cor_mi.position = Vector3(0.0, 4.42, DOME_CZ)
	add_child(cor_mi)

	# 8 raised drum pilasters & recessed clerestory slits around drum
	for i in range(8):
		var a: float = float(i) * TAU / 8.0
		var px: float = sin(a) * 1.64
		var pz: float = DOME_CZ + cos(a) * 1.64
		_add_box(Vector3(0.17, 0.44, 0.12), Vector3(px, 4.17, pz), ivory_trim, Vector3(0.0, rad_to_deg(a), 0.0))

		var wa: float = a + TAU / 16.0
		var wx: float = sin(wa) * 1.61
		var wz: float = DOME_CZ + cos(wa) * 1.61
		_add_box(Vector3(0.20, 0.26, 0.06), Vector3(wx, 4.17, wz), win_dim, Vector3(0.0, rad_to_deg(wa), 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Smooth patina-bronze hemisphere dome (Tahap 13D-2: r = 1.66 m, h = 0.78 m -> y = 4.38..5.16 m, finial peak 5.60 m <= 5.62 m!)
	var dome_base_y: float = 4.38
	var dome_h: float = 0.78
	var dome_mesh := _create_hemisphere_mesh(1.66, dome_h, 24, 10)
	var dome_mi := MeshInstance3D.new()
	dome_mi.mesh = dome_mesh
	dome_mi.material_override = dome_patina
	dome_mi.position = Vector3(0.0, dome_base_y, DOME_CZ)
	add_child(dome_mi)

	# 8 raised antique-brass meridian ribs hugging the ellipse profile tangentially (ZERO outward spikes!)
	for r_idx in range(8):
		var theta: float = float(r_idx) * TAU / 8.0
		var rib_segs: int = 8
		for seg in range(rib_segs):
			var phi0: float = (float(seg) / float(rib_segs)) * (PI * 0.5)
			var phi1: float = (float(seg + 1) / float(rib_segs)) * (PI * 0.5)
			var p0 := Vector3(sin(theta) * cos(phi0) * 1.675, dome_base_y + sin(phi0) * (dome_h + 0.015), DOME_CZ + cos(theta) * cos(phi0) * 1.675)
			var p1 := Vector3(sin(theta) * cos(phi1) * 1.675, dome_base_y + sin(phi1) * (dome_h + 0.015), DOME_CZ + cos(theta) * cos(phi1) * 1.675)
			var mid := (p0 + p1) * 0.5
			var seg_vec := p1 - p0
			var seg_len := seg_vec.length() + 0.02
			var up_dir := seg_vec.normalized()
			var right_dir := Vector3(cos(theta), 0.0, -sin(theta))
			var fwd_dir := right_dir.cross(up_dir).normalized()
			var rib_mi := MeshInstance3D.new()
			var rib_bm := BoxMesh.new()
			rib_bm.size = Vector3(0.055, seg_len, 0.055)
			rib_mi.mesh = rib_bm
			rib_mi.material_override = brass_mat
			rib_mi.transform = Transform3D(Basis(right_dir, up_dir, fwd_dir), mid)
			add_child(rib_mi)

	# Cupola lantern (y = 5.16..5.38 m) + conical patina cap (5.38..5.52 m) + brass finial (5.60 m <= 5.62 m!)
	var cup := CylinderMesh.new()
	cup.top_radius = 0.36
	cup.bottom_radius = 0.38
	cup.height = 0.22
	cup.radial_segments = 10
	cup.rings = 1
	var cup_mi := MeshInstance3D.new()
	cup_mi.mesh = cup
	cup_mi.material_override = ivory_recess
	cup_mi.position = Vector3(0.0, 5.27, DOME_CZ)
	add_child(cup_mi)

	for ci in range(4):
		var ca: float = float(ci) * PI * 0.5 + PI * 0.25
		_add_box(
			Vector3(0.14, 0.14, 0.06),
			Vector3(sin(ca) * 0.35, 5.27, DOME_CZ + cos(ca) * 0.35),
			win_dim,
			Vector3(0.0, rad_to_deg(ca), 0.0),
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		)

	var cap := CylinderMesh.new()
	cap.top_radius = 0.05
	cap.bottom_radius = 0.46
	cap.height = 0.15
	cap.radial_segments = 10
	cap.rings = 1
	var cap_mi := MeshInstance3D.new()
	cap_mi.mesh = cap
	cap_mi.material_override = dome_patina
	cap_mi.position = Vector3(0.0, 5.45, DOME_CZ)
	add_child(cap_mi)

	# Brass finial spire & orb (peak y = 5.60 m <= 5.62 m)
	_add_box(Vector3(0.04, 0.10, 0.04), Vector3(0.0, 5.54, DOME_CZ), brass_mat)
	var orb := SphereMesh.new()
	orb.radius = 0.045
	orb.height = 0.09
	orb.radial_segments = 10
	orb.rings = 6
	var orb_mi := MeshInstance3D.new()
	orb_mi.mesh = orb
	orb_mi.material_override = brass_mat
	orb_mi.position = Vector3(0.0, 5.555, DOME_CZ)
	add_child(orb_mi)


func _build_pedestal_lantern(base_pos: Vector3, iron_mat: Material) -> void:
	_add_box(Vector3(0.18, 0.05, 0.18), base_pos + Vector3(0.0, 0.025, 0.0), iron_mat)
	_add_box(Vector3(0.06, 0.22, 0.06), base_pos + Vector3(0.0, 0.15, 0.0), iron_mat)
	_add_box(Vector3(0.20, 0.05, 0.20), base_pos + Vector3(0.0, 0.28, 0.0), iron_mat)
	_add_box(Vector3(0.22, 0.04, 0.22), base_pos + Vector3(0.0, 0.50, 0.0), iron_mat)
	_add_box(Vector3(0.12, 0.08, 0.12), base_pos + Vector3(0.0, 0.55, 0.0), iron_mat)
	var fl := LayeredOrganicFlame.new()
	fl.configure(0.12, 0.18, 0.06, false, null, 0.0)
	fl.position = base_pos + Vector3(0.0, 0.34, 0.0)
	add_child(fl)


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

	# Front face
	st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(fl)
	st.set_uv(Vector2(0.5, 0.0)); st.add_vertex(ft)
	st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(fr)
	# Back face
	st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(br)
	st.set_uv(Vector2(0.5, 0.0)); st.add_vertex(bt)
	st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(bl)
	# Left slope
	st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(bl)
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(bt)
	st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(ft)
	st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(bl)
	st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(ft)
	st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(fl)
	# Right slope
	st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(fr)
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(ft)
	st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(bt)
	st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(fr)
	st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(bt)
	st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(br)

	st.generate_normals()
	return st.commit()


func _create_hemisphere_mesh(radius: float, height: float, segs: int, rings: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in range(rings):
		var v0: float = float(r) / float(rings)
		var v1: float = float(r + 1) / float(rings)
		var phi0: float = v0 * PI * 0.5
		var phi1: float = v1 * PI * 0.5
		for s in range(segs):
			var u0: float = float(s) / float(segs)
			var u1: float = float(s + 1) / float(segs)
			var th0: float = u0 * TAU
			var th1: float = u1 * TAU

			var p00 := Vector3(sin(th0) * cos(phi0) * radius, sin(phi0) * height, cos(th0) * cos(phi0) * radius)
			var p10 := Vector3(sin(th1) * cos(phi0) * radius, sin(phi0) * height, cos(th1) * cos(phi0) * radius)
			var p01 := Vector3(sin(th0) * cos(phi1) * radius, sin(phi1) * height, cos(th0) * cos(phi1) * radius)
			var p11 := Vector3(sin(th1) * cos(phi1) * radius, sin(phi1) * height, cos(th1) * cos(phi1) * radius)

			st.set_uv(Vector2(u0, 1.0 - v0)); st.add_vertex(p00)
			st.set_uv(Vector2(u0, 1.0 - v1)); st.add_vertex(p01)
			st.set_uv(Vector2(u1, 1.0 - v1)); st.add_vertex(p11)

			st.set_uv(Vector2(u0, 1.0 - v0)); st.add_vertex(p00)
			st.set_uv(Vector2(u1, 1.0 - v1)); st.add_vertex(p11)
			st.set_uv(Vector2(u1, 1.0 - v0)); st.add_vertex(p10)

	st.generate_normals()
	return st.commit()


func _add_box(
	size: Vector3,
	pos: Vector3,
	mat: Material,
	rot_deg: Vector3 = Vector3.ZERO,
	shadow_mode: GeometryInstance3D.ShadowCastingSetting = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
) -> MeshInstance3D:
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
