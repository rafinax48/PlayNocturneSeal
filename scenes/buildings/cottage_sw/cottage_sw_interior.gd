extends Node3D

const TEX_DIR := "res://assets/buildings/textures/"

# Explicit L-Plan Interior facing straight south (+Z) toward camera:
#   Left Workspace Wing (Herbalist Mixing): x = -6.2..+0.6 (6.8m), z = -3.8..+1.6 (5.4m)
#   Right Glasshouse Wing (L-Arm Conservatory): x = +0.6..+6.0 (5.4m), z = -3.8..+3.6 (7.4m)
const LEFT_X_MIN := -6.2
const MID_X := 0.6
const RIGHT_X_MAX := 6.0
const Z_BACK := -3.8
const Z_LEFT_FRONT := 1.6
const Z_RIGHT_FRONT := 3.6

@onready var walk_bounds: Node = $WalkBounds
@onready var camera_config: Node = $CameraConfig

var _tex_cache: Dictionary = {}
var _animated_flames: Array[Dictionary] = []
var _dust_motes: Array[Dictionary] = []
var _time_elapsed: float = 0.0
var _omni_count: int = 0


func _ready() -> void:
	walk_bounds.set_meta(&"min_xz", Vector2(LEFT_X_MIN + 0.55, Z_BACK + 0.62))
	walk_bounds.set_meta(&"max_xz", Vector2(RIGHT_X_MAX - 0.55, Z_RIGHT_FRONT - 0.55))

	# Camera frames BOTH L-wings cleanly inside viewport with clear headroom below top HUD
	camera_config.set_meta(&"min_cam", Vector2(-0.9, -0.9))
	camera_config.set_meta(&"max_cam", Vector2(0.9, 0.9))
	camera_config.set_meta(&"camera_offset", Vector3(0.0, 12.2, 24.4))
	camera_config.set_meta(&"look_offset", Vector3(0.0, 2.05, -1.45))

	_build_interior()


func _process(delta: float) -> void:
	_time_elapsed += delta
	for entry in _animated_flames:
		var node := entry["node"] as Node3D
		var phase: float = float(entry["phase"])
		var f: float = 1.0 + 0.10 * sin(_time_elapsed * 6.8 + phase) + 0.05 * cos(_time_elapsed * 11.3 + phase)
		node.scale = Vector3(f, f * 1.12, f)

	for mote in _dust_motes:
		var m_node := mote["node"] as Node3D
		var base_pos := mote["base"] as Vector3
		var phase: float = float(mote["phase"])
		m_node.position = base_pos + Vector3(
			sin(_time_elapsed * 0.55 + phase) * 0.18,
			sin(_time_elapsed * 0.85 + phase * 1.3) * 0.14,
			cos(_time_elapsed * 0.50 + phase * 0.7) * 0.16
		)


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


func _mat_surf(fname: String, surf_w: float, surf_h: float, tint: Color = Color.WHITE, roughness: float = 0.86, emission: Color = Color.BLACK, emission_energy: float = 0.0, one_to_one: bool = false, explicit_uv: Vector2 = Vector2.ZERO) -> StandardMaterial3D:
	var tex := _load_tex(TEX_DIR + fname)
	var uvs: Vector2
	if explicit_uv != Vector2.ZERO:
		uvs = explicit_uv
	elif one_to_one:
		uvs = Vector2.ONE
	else:
		uvs = BuildingStandards.uv_scale_for_surface(surf_w, surf_h, 64.0)
	return BuildingStandards.make_nearest_material(tex, null, tint, uvs, roughness, emission_energy > 0.0, emission, emission_energy)


func _mat_solid(col: Color, roughness: float = 0.86, metallic: float = 0.0, emission_energy: float = 0.0, emission_col: Color = Color.BLACK) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = roughness
	m.metallic = metallic
	if emission_energy > 0.0:
		m.emission_enabled = true
		m.emission = emission_col
		m.emission_energy_multiplier = emission_energy
	return m


func _mat_clear_glass() -> StandardMaterial3D:
	# Thin clear glass verified for gl_compatibility: translucent tint without blocking sprites/props
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(0.68, 0.85, 0.96, 0.18)
	m.roughness = 0.14
	m.metallic = 0.06
	m.emission_enabled = true
	m.emission = Color(0.42, 0.68, 0.88, 1.0)
	m.emission_energy_multiplier = 0.10
	return m


func _build_interior() -> void:
	var wood_floor := _mat_surf("wood_floor_warm.png", 6.8, 5.4, Color(0.46, 0.39, 0.34, 1.0), 0.86)
	var cobble_floor := _mat_surf("floor_cobble_mossy.png", 5.4, 7.4, Color(0.84, 0.88, 0.86, 1.0), 0.90, Color.BLACK, 0.0, false, Vector2(5.2, 7.0))
	var plinth_mat := _mat_surf("stone_foundation_dark.png", 12.0, 1.0, Color(0.72, 0.74, 0.80, 1.0), 0.92)
	var wall_stone := _mat_surf("stone_foundation_dark.png", 6.8, 2.2, Color(0.84, 0.86, 0.92, 1.0), 0.88)
	var plaster_mat := _mat_surf("plaster_aged_cream.png", 4.0, 1.5, Color(0.68, 0.64, 0.58, 1.0), 0.90)
	var wood_dark := _mat_surf("wood_dark_beams.png", 2.0, 2.0, Color(0.88, 0.84, 0.80, 1.0), 0.84)
	var wood_warm := _mat_surf("wood_floor_warm.png", 2.0, 2.0, Color(0.88, 0.80, 0.70, 1.0), 0.78)
	var win_moon := _mat_tex_moon_window()
	var glass_clear := _mat_clear_glass()

	var iron_mat := _mat_solid(Color(0.14, 0.15, 0.19, 1.0), 0.45, 0.70)
	var brass_mat := _mat_solid(Color(0.74, 0.58, 0.28, 1.0), 0.36, 0.58)
	var copper_mat := _mat_solid(Color(0.74, 0.42, 0.24, 1.0), 0.38, 0.62)
	var fire_mat := _mat_solid(Color(1.0, 0.54, 0.14, 1.0), 0.25, 0.0, 1.15, Color(1.0, 0.50, 0.12, 1.0))
	var parchment_mat := _mat_solid(Color(0.74, 0.66, 0.50, 1.0), 0.88)
	var glass_bottle := _mat_solid(Color(0.46, 0.74, 0.62, 1.0), 0.22, 0.10, 0.20, Color(0.42, 0.78, 0.60))
	var potion_purple := _mat_solid(Color(0.56, 0.34, 0.68, 1.0), 0.22, 0.10, 0.22, Color(0.54, 0.32, 0.68))
	var pot_clay := _mat_solid(Color(0.56, 0.31, 0.20, 1.0), 0.88)
	var soil_mat := _mat_solid(Color(0.24, 0.17, 0.13, 1.0), 0.95)
	var herb_green := _mat_solid(Color(0.26, 0.45, 0.22, 1.0), 0.88)
	var herb_sage := _mat_solid(Color(0.36, 0.52, 0.34, 1.0), 0.88)
	var flower_purple := _mat_solid(Color(0.50, 0.34, 0.62, 1.0), 0.84)
	var rush_mat := _mat_solid(Color(0.54, 0.42, 0.26, 1.0), 0.92)

	# 1. Exact L-Plan Diorama Plinth & Dual Floors (dark oak left, mossy cobble right)
	var lw: float = MID_X - LEFT_X_MIN
	var lcx: float = (LEFT_X_MIN + MID_X) * 0.5
	var ld: float = Z_LEFT_FRONT - Z_BACK
	var lcz: float = (Z_BACK + Z_LEFT_FRONT) * 0.5

	var rw: float = RIGHT_X_MAX - MID_X
	var rcx: float = (MID_X + RIGHT_X_MAX) * 0.5
	var rd: float = Z_RIGHT_FRONT - Z_BACK
	var rcz: float = (Z_BACK + Z_RIGHT_FRONT) * 0.5

	_add_box(Vector3(lw + 0.9, 0.64, ld + 0.9), Vector3(lcx, -0.34, lcz), plinth_mat)
	_add_box(Vector3(rw + 0.9, 0.64, rd + 0.9), Vector3(rcx, -0.34, rcz), plinth_mat)

	_add_box(Vector3(lw, 0.18, ld), Vector3(lcx, -0.09, lcz), wood_floor, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(rw, 0.18, rd), Vector3(rcx, -0.09, rcz), cobble_floor, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Entrance rush doormat at ExitAnchor (x = -2.80, z = +1.18)
	_add_box(Vector3(1.25, 0.025, 0.68), Vector3(-2.80, 0.012, Z_LEFT_FRONT - 0.38), rush_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# 2. L-Plan Perimeter Cutaway Walls + Right Glass Conservatory Walls & Airtight Colliders
	_build_l_walls(wall_stone, plaster_mat, wood_dark, iron_mat, glass_clear, brass_mat, fire_mat, win_moon)

	# 3. Left Workspace Wing: Meja Racik, Rak Toples, Herba Gantung, Peti Kayu & Kotak
	_build_left_workspace(wood_dark, wood_warm, parchment_mat, iron_mat, brass_mat, glass_bottle, potion_purple, fire_mat, herb_green, herb_sage, flower_purple, pot_clay, soil_mat)

	# 4. Right Glasshouse Conservatory Wing: Meja Semai Tengah, Rak Bibit Bertingkat, Penyiram Tembaga & Bedengan
	_build_right_conservatory(wood_dark, wood_warm, iron_mat, copper_mat, pot_clay, soil_mat, herb_green, herb_sage, flower_purple)

	# 5. Strictly <= 3 Room OmniLight3D Shadowless (+ 1 player lantern = 4 max)
	_add_room_omni(Vector3(-2.5, 2.05, -1.8), Color(1.0, 0.78, 0.46, 1.0), 1.65, 8.5)
	_add_room_omni(Vector3(-4.2, 1.80, 0.4), Color(1.0, 0.72, 0.40, 1.0), 1.25, 7.0)
	_add_room_omni(Vector3(3.3, 2.15, -0.4), Color(0.84, 0.90, 1.0, 1.0), 1.60, 9.2)

	# 6. Subtle floating botanical spores/dust
	_spawn_spores()


func _mat_tex_moon_window() -> StandardMaterial3D:
	return _mat_surf("window_leaded_glass.png", 1.0, 1.0, Color(0.46, 0.58, 0.78, 1.0), 0.28, Color(0.32, 0.46, 0.72, 1.0), 0.25, true)


func _build_l_walls(stone_mat: Material, plaster_mat: Material, wood_mat: Material, iron_mat: Material, glass_clear: Material, brass_mat: Material, fire_mat: Material, win_moon: Material) -> void:
	var lw: float = MID_X - LEFT_X_MIN
	var lcx: float = (LEFT_X_MIN + MID_X) * 0.5
	var ld: float = Z_LEFT_FRONT - Z_BACK
	var lcz: float = (Z_BACK + Z_LEFT_FRONT) * 0.5
	var rw: float = RIGHT_X_MAX - MID_X
	var rcx: float = (MID_X + RIGHT_X_MAX) * 0.5
	var rd: float = Z_RIGHT_FRONT - Z_BACK
	var rcz: float = (Z_BACK + Z_RIGHT_FRONT) * 0.5
	var wall_h: float = 2.75

	# --- LEFT WORKSPACE SOLID STONE & PLASTER WALLS ---
	# Back wall (x = -6.2..+0.6, z = -3.8)
	_add_box(Vector3(lw + 0.4, 1.25, 0.36), Vector3(lcx, 0.625, Z_BACK - 0.18), stone_mat)
	_add_box(Vector3(lw + 0.4, 1.50, 0.32), Vector3(lcx, 2.00, Z_BACK - 0.18), plaster_mat)
	_add_box(Vector3(lw + 0.5, 0.18, 0.42), Vector3(lcx, wall_h + 0.08, Z_BACK - 0.16), wood_mat)

	# West side wall (x = -6.2, z = -3.8..+1.6)
	_add_box(Vector3(0.36, 1.25, ld + 0.4), Vector3(LEFT_X_MIN - 0.18, 0.625, lcz), stone_mat)
	_add_box(Vector3(0.32, 1.42, ld + 0.4), Vector3(LEFT_X_MIN - 0.18, 1.96, lcz), plaster_mat)
	_add_box(Vector3(0.42, 0.18, ld + 0.4), Vector3(LEFT_X_MIN - 0.16, 2.72, lcz), wood_mat)

	# Pilasters & rear-left moonlit recessed leaded window
	for px in [LEFT_X_MIN, -3.9, -1.3, MID_X]:
		_add_box(Vector3(0.22, wall_h, 0.18), Vector3(px, wall_h * 0.5, Z_BACK - 0.03), wood_mat)
	_add_box(Vector3(0.68, 0.88, 0.03), Vector3(-2.60, 1.78, Z_BACK + 0.01), win_moon, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.84, 0.09, 0.14), Vector3(-2.60, 2.26, Z_BACK + 0.04), wood_mat)
	_add_box(Vector3(0.88, 0.09, 0.16), Vector3(-2.60, 1.30, Z_BACK + 0.05), wood_mat)
	_add_box(Vector3(0.035, 0.88, 0.04), Vector3(-2.60, 1.78, Z_BACK + 0.03), iron_mat)

	# Low South Cutaway Wall of Left Wing with Entrance Doorway at x = -2.80
	_add_box(Vector3(2.4, 0.40, 0.30), Vector3(-5.00, 0.20, Z_LEFT_FRONT + 0.15), stone_mat)
	_add_box(Vector3(2.4, 0.40, 0.30), Vector3(-0.60, 0.20, Z_LEFT_FRONT + 0.15), stone_mat)
	_add_box(Vector3(2.5, 0.08, 0.36), Vector3(-5.00, 0.44, Z_LEFT_FRONT + 0.15), wood_mat)
	_add_box(Vector3(2.5, 0.08, 0.36), Vector3(-0.60, 0.44, Z_LEFT_FRONT + 0.15), wood_mat)
	_add_box(Vector3(0.20, 0.86, 0.30), Vector3(-3.75, 0.43, Z_LEFT_FRONT + 0.14), wood_mat)
	_add_box(Vector3(0.20, 0.86, 0.30), Vector3(-1.85, 0.43, Z_LEFT_FRONT + 0.14), wood_mat)
	_add_box(Vector3(1.75, 0.04, 0.34), Vector3(-2.80, 0.02, Z_LEFT_FRONT + 0.14), brass_mat)
	_add_mini_lantern(Vector3(-3.75, 0.94, Z_LEFT_FRONT + 0.14), iron_mat, fire_mat)
	_add_mini_lantern(Vector3(-1.85, 0.94, Z_LEFT_FRONT + 0.14), iron_mat, fire_mat)

	# --- RIGHT GLASSHOUSE CONSERVATORY WING (TRULY MULLIONED GLASS WALLS!) ---
	var curb_h: float = 0.48
	var glass_h: float = wall_h - curb_h

	# Low stone curb base around North, East, Inner L-corner & South edges of Right Wing
	_add_box(Vector3(rw + 0.3, curb_h, 0.32), Vector3(rcx, curb_h * 0.5, Z_BACK - 0.16), stone_mat)
	_add_box(Vector3(0.32, curb_h, rd + 0.3), Vector3(RIGHT_X_MAX + 0.16, curb_h * 0.5, rcz), stone_mat)
	# L-step inner west stone curb (x = +0.6, z = +1.6..+3.6) & South glasshouse curb (z = +3.6)
	var step_d: float = Z_RIGHT_FRONT - Z_LEFT_FRONT
	var step_cz: float = (Z_LEFT_FRONT + Z_RIGHT_FRONT) * 0.5
	_add_box(Vector3(0.30, 0.40, step_d + 0.3), Vector3(MID_X - 0.15, 0.20, step_cz), stone_mat)
	_add_box(Vector3(0.36, 0.08, step_d + 0.36), Vector3(MID_X - 0.15, 0.44, step_cz), wood_mat)
	_add_box(Vector3(rw + 0.3, 0.40, 0.30), Vector3(rcx, 0.20, Z_RIGHT_FRONT + 0.15), stone_mat)
	_add_box(Vector3(rw + 0.36, 0.08, 0.36), Vector3(rcx, 0.44, Z_RIGHT_FRONT + 0.15), wood_mat)

	# Timber sill & top plates for Right Conservatory Glass Walls
	_add_box(Vector3(rw + 0.2, 0.08, 0.22), Vector3(rcx, curb_h + 0.04, Z_BACK - 0.06), wood_mat)
	_add_box(Vector3(rw + 0.3, 0.14, 0.26), Vector3(rcx, wall_h + 0.04, Z_BACK - 0.06), wood_mat)
	_add_box(Vector3(0.22, 0.08, rd + 0.2), Vector3(RIGHT_X_MAX + 0.06, curb_h + 0.04, rcz), wood_mat)
	_add_box(Vector3(0.26, 0.14, rd + 0.2), Vector3(RIGHT_X_MAX + 0.06, wall_h + 0.04, rcz), wood_mat)

	# Thin Clear Glass Panels (North + East walls + partial rear conservatory sloped skylights)
	_add_box(Vector3(rw - 0.08, glass_h - 0.08, 0.025), Vector3(rcx, curb_h + glass_h * 0.5, Z_BACK - 0.04), glass_clear, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(Vector3(0.025, glass_h - 0.08, rd - 0.08), Vector3(RIGHT_X_MAX + 0.04, curb_h + glass_h * 0.5, rcz), glass_clear, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Grid Mullions along North Glass Wall (x = +0.6..+6.0)
	for i in range(6):
		var mx: float = MID_X + float(i) * (rw / 5.0)
		var bar_w: float = 0.14 if (i == 0 or i == 5) else 0.055
		_add_box(Vector3(bar_w, glass_h, 0.08), Vector3(mx, curb_h + glass_h * 0.5, Z_BACK - 0.04), iron_mat if (i > 0 and i < 5) else wood_mat)
	_add_box(Vector3(rw, 0.055, 0.06), Vector3(rcx, curb_h + glass_h * 0.52, Z_BACK - 0.04), iron_mat)

	# Grid Mullions along East Glass Wall (z = -3.8..+3.6)
	for i in range(7):
		var mz: float = Z_BACK + float(i) * (rd / 6.0)
		var bar_d: float = 0.14 if (i == 0 or i == 6) else 0.055
		_add_box(Vector3(0.08, glass_h, bar_d), Vector3(RIGHT_X_MAX + 0.04, curb_h + glass_h * 0.5, mz), iron_mat if (i > 0 and i < 6) else wood_mat)
	_add_box(Vector3(0.06, 0.055, rd), Vector3(RIGHT_X_MAX + 0.04, curb_h + glass_h * 0.52, rcz), iron_mat)

	# Partial Cutaway Overhead Glass Conservatory Roof Strip ONLY along rear edge (z = -3.8..-2.55, NEVER covers characters!)
	_add_box(Vector3(rw, 0.025, 1.35), Vector3(rcx, wall_h + 0.14, Z_BACK + 0.62), glass_clear, Vector3(14.0, 0.0, 0.0), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	for rx_i in range(5):
		var rx: float = MID_X + float(rx_i) * (rw / 4.0)
		_add_box(Vector3(0.08, 0.08, 1.40), Vector3(rx, wall_h + 0.16, Z_BACK + 0.62), wood_mat, Vector3(14.0, 0.0, 0.0))

	# --- AIRTIGHT L-PLAN PERIMETER COLLIDERS ---
	_add_collider(Vector3(lw + rw + 1.2, 3.0, 0.7), Vector3((LEFT_X_MIN + RIGHT_X_MAX) * 0.5, 1.5, Z_BACK - 0.35))
	_add_collider(Vector3(0.7, 3.0, ld + 1.0), Vector3(LEFT_X_MIN - 0.35, 1.5, lcz))
	_add_collider(Vector3(lw + 0.8, 3.0, 0.7), Vector3(lcx, 1.5, Z_LEFT_FRONT + 0.35))
	_add_collider(Vector3(0.7, 3.0, step_d + 0.6), Vector3(MID_X - 0.35, 1.5, step_cz))
	_add_collider(Vector3(rw + 0.8, 3.0, 0.7), Vector3(rcx, 1.5, Z_RIGHT_FRONT + 0.35))
	_add_collider(Vector3(0.7, 3.0, rd + 1.0), Vector3(RIGHT_X_MAX + 0.35, 1.5, rcz))


func _build_left_workspace(wood_dark: Material, wood_warm: Material, parchment: Material, iron: Material, brass: Material, glass_bottle: Material, potion_purple: Material, fire_mat: Material, herb_green: Material, herb_sage: Material, flower_purple: Material, pot_clay: Material, soil_mat: Material) -> void:
	# 1. Meja Racik (Herbalist Mixing Workbench) at x = -2.85, z = -2.75 (leaves 2.2m walk corridor in front & 2.3m right aisle to glasshouse)
	var wb_pos := Vector3(-2.85, 0.0, -2.75)
	_add_box(Vector3(2.25, 0.78, 0.86), wb_pos + Vector3(0.0, 0.39, 0.0), wood_dark)
	_add_box(Vector3(2.40, 0.09, 0.96), wb_pos + Vector3(0.0, 0.82, 0.0), wood_warm)
	# Open herbarium tome, stone mortar & pestle, apothecary vials, small brass balance scale & desk lantern
	_add_box(Vector3(0.46, 0.04, 0.32), wb_pos + Vector3(-0.08, 0.88, 0.06), wood_dark)
	_add_box(Vector3(0.20, 0.03, 0.28), wb_pos + Vector3(-0.19, 0.90, 0.06), parchment)
	_add_box(Vector3(0.20, 0.03, 0.28), wb_pos + Vector3(0.03, 0.90, 0.06), parchment)
	_add_cylinder(0.11, 0.14, wb_pos + Vector3(-0.56, 0.93, 0.04), iron)
	_add_cylinder(0.025, 0.20, wb_pos + Vector3(-0.53, 1.00, 0.04), wood_warm, Vector3(0.0, 0.0, -24.0))
	_add_cylinder(0.055, 0.18, wb_pos + Vector3(0.48, 0.95, -0.10), glass_bottle)
	_add_cylinder(0.050, 0.15, wb_pos + Vector3(0.62, 0.94, 0.05), potion_purple)
	_add_cylinder(0.045, 0.14, wb_pos + Vector3(0.75, 0.93, -0.08), glass_bottle)
	_add_box(Vector3(0.04, 0.28, 0.04), wb_pos + Vector3(0.92, 1.00, 0.06), brass)
	_add_box(Vector3(0.32, 0.03, 0.03), wb_pos + Vector3(0.92, 1.12, 0.06), brass)
	_add_mini_lantern(wb_pos + Vector3(-0.92, 0.86, 0.12), iron, fire_mat)
	_add_collider(Vector3(2.45, 1.1, 1.02), wb_pos + Vector3(0.0, 0.55, 0.0))

	# 2. Rear Left & East-Left Apothecary Shelves with Herb Jars (lowered cleanly below top-left HUD)
	_build_jar_shelf(Vector3(-4.85, 1.38, Z_BACK + 0.18), wood_warm, wood_dark, glass_bottle, potion_purple, pot_clay)
	_build_jar_shelf(Vector3(-0.45, 1.38, Z_BACK + 0.18), wood_warm, wood_dark, potion_purple, glass_bottle, pot_clay)

	# 3. High Oak Crossbeam & Tapered Hanging Dried Herb Bundles (Herba Gantung) cleanly below ceiling beam
	_add_box(Vector3(6.6, 0.16, 0.16), Vector3(-2.8, 2.48, Z_BACK + 0.85), wood_dark)
	var herb_xs: Array[float] = [-4.55, -4.12, -3.72, -1.10, -0.68]
	for i in range(herb_xs.size()):
		var hmat: Material = flower_purple if i == 2 else (herb_sage if i % 2 == 1 else herb_green)
		_add_cone_bundle(Vector3(herb_xs[i], 2.18, Z_BACK + 0.85), hmat, parchment)

	# West wall hanging herb rack
	_add_box(Vector3(0.10, 0.12, 1.55), Vector3(LEFT_X_MIN + 0.08, 1.88, -1.45), wood_dark)
	for hz in [-1.95, -1.45, -0.95]:
		_add_cylinder(0.075, 0.36, Vector3(LEFT_X_MIN + 0.16, 1.65, hz), herb_sage)

	# 4. Left Side Crates, Supply Chest & Floor Herb Pots (keeps wide central walkway clear!)
	_build_crate(Vector3(-5.45, 0.0, -3.00), 0.68, wood_warm, wood_dark)
	_build_crate(Vector3(-4.65, 0.0, -3.05), 0.52, wood_warm, wood_dark)
	_build_crate(Vector3(-5.45, 0.68, -3.00), 0.44, wood_warm, wood_dark)

	# Banded Oak Chest at x = -5.50, z = -0.35
	_add_box(Vector3(0.70, 0.56, 1.08), Vector3(-5.50, 0.28, -0.35), wood_dark)
	_add_box(Vector3(0.74, 0.58, 0.08), Vector3(-5.50, 0.29, -0.72), brass)
	_add_box(Vector3(0.74, 0.58, 0.08), Vector3(-5.50, 0.29, 0.02), brass)
	_add_collider(Vector3(0.76, 0.7, 1.14), Vector3(-5.50, 0.35, -0.35))

	# Floor herb pots & seed sacks near corners
	_build_potted_plant(Vector3(-5.52, 0.0, 0.85), 0.20, pot_clay, soil_mat, herb_green, flower_purple)
	_build_potted_plant(Vector3(-4.95, 0.0, 0.96), 0.16, pot_clay, soil_mat, herb_sage, herb_sage)
	_add_collider(Vector3(0.95, 0.7, 0.55), Vector3(-5.25, 0.35, 0.90))


func _build_right_conservatory(wood_dark: Material, wood_warm: Material, iron: Material, copper: Material, pot_clay: Material, soil_mat: Material, herb_green: Material, herb_sage: Material, flower_purple: Material) -> void:
	# 1. Meja Semai Tengah (Center Seedling & Potting Table) at x = 3.20, z = 0.35
	#    Wide walkable aisles around ALL 4 sides (>= 1.24m east, 1.80m west, 2.0m north/south)
	var mt := Vector3(3.20, 0.0, 0.35)
	_add_box(Vector3(1.56, 0.09, 0.96), mt + Vector3(0.0, 0.68, 0.0), wood_warm)
	for lx in [-0.64, 0.64]:
		for lz in [-0.36, 0.36]:
			_add_box(Vector3(0.11, 0.64, 0.11), mt + Vector3(lx, 0.32, lz), wood_dark)
	# Under-shelf slat & soil sack beneath table
	_add_box(Vector3(1.36, 0.05, 0.74), mt + Vector3(0.0, 0.22, 0.0), wood_dark)
	_add_cylinder(0.18, 0.34, mt + Vector3(0.32, 0.41, 0.0), soil_mat)

	# Seedling trays, soil pot, little sprouts & brass trowel on table top
	_add_box(Vector3(0.62, 0.08, 0.46), mt + Vector3(-0.36, 0.76, -0.08), wood_dark)
	_add_box(Vector3(0.56, 0.05, 0.40), mt + Vector3(-0.36, 0.79, -0.08), soil_mat)
	for sx_off in [-0.52, -0.36, -0.20]:
		for sz_off in [-0.18, 0.02]:
			_add_box(Vector3(0.09, 0.11, 0.09), mt + Vector3(sx_off, 0.86, sz_off), herb_green)
	_build_potted_plant(mt + Vector3(0.38, 0.72, -0.14), 0.12, pot_clay, soil_mat, herb_sage, flower_purple)
	_add_box(Vector3(0.24, 0.03, 0.08), mt + Vector3(0.26, 0.74, 0.22), iron, Vector3(0.0, 28.0, 0.0))
	_add_collider(Vector3(1.64, 1.0, 1.04), mt + Vector3(0.0, 0.5, 0.0))

	# 2. Rak Bibit Bertingkat (Multi-Tiered Wooden Seedling Racks) against North & East Glass Walls
	_build_tiered_seedling_rack(Vector3(1.90, 0.0, -3.22), 1.85, 0.0, wood_dark, wood_warm, pot_clay, soil_mat, herb_green, herb_sage, flower_purple)
	_build_tiered_seedling_rack(Vector3(4.15, 0.0, -3.22), 1.85, 0.0, wood_dark, wood_warm, pot_clay, soil_mat, herb_sage, herb_green, flower_purple)
	_build_tiered_seedling_rack(Vector3(5.46, 0.0, -0.85), 2.10, -90.0, wood_dark, wood_warm, pot_clay, soil_mat, herb_green, herb_sage, flower_purple)

	# Copper Watering Can beside North-East rack (x = 5.20, z = -2.45)
	var wc := Vector3(5.20, 0.0, -2.45)
	_add_cylinder(0.14, 0.30, wc + Vector3(0.0, 0.15, 0.0), copper)
	_add_cylinder(0.03, 0.30, wc + Vector3(-0.18, 0.24, 0.0), copper, Vector3(0.0, 0.0, 48.0))
	_add_box(Vector3(0.06, 0.22, 0.06), wc + Vector3(0.15, 0.22, 0.0), copper)

	# 3. Raised Timber Planter Boxes neatly along East-Front & South-East edge (keeps center & entry wide open!)
	_build_planter_box(Vector3(5.42, 0.0, 1.85), Vector3(0.68, 0.36, 1.85), wood_dark, soil_mat, herb_green, flower_purple)
	_build_planter_box(Vector3(4.35, 0.0, 3.05), Vector3(1.85, 0.36, 0.68), wood_dark, soil_mat, herb_sage, flower_purple)
	_build_potted_plant(Vector3(1.22, 0.0, 2.95), 0.20, pot_clay, soil_mat, herb_green, flower_purple)
	_add_collider(Vector3(0.45, 0.7, 0.45), Vector3(1.22, 0.35, 2.95))


func _build_tiered_seedling_rack(pos: Vector3, width: float, yaw_deg: float, wood_dark: Material, wood_warm: Material, pot_clay: Material, soil_mat: Material, leaf_a: Material, leaf_b: Material, bloom: Material) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	add_child(holder)

	var rack_d: float = 0.56
	for lx in [-width * 0.46, width * 0.46]:
		for lz in [-rack_d * 0.42, rack_d * 0.42]:
			holder.add_child(_make_box_node(Vector3(0.09, 1.48, 0.09), Vector3(lx, 0.74, lz), wood_dark))

	var tier_ys: Array[float] = [0.34, 0.88, 1.38]
	for ty in tier_ys:
		holder.add_child(_make_box_node(Vector3(width, 0.06, rack_d), Vector3(0.0, ty, 0.0), wood_warm))
		for pi in range(-2, 3):
			var px: float = float(pi) * (width * 0.19)
			var lmat: Material = leaf_a if (pi % 2 == 0) else leaf_b
			var bmat: Material = bloom if (abs(pi) == 1 and ty > 0.7) else lmat
			_add_local_pot(holder, Vector3(px, ty + 0.03, 0.0), 0.105, pot_clay, soil_mat, lmat, bmat)

	if absf(yaw_deg) > 45.0:
		_add_collider(Vector3(rack_d + 0.08, 1.5, width + 0.08), pos + Vector3(0.0, 0.75, 0.0))
	else:
		_add_collider(Vector3(width + 0.08, 1.5, rack_d + 0.08), pos + Vector3(0.0, 0.75, 0.0))


func _build_planter_box(pos: Vector3, sz: Vector3, wood_dark: Material, soil_mat: Material, leaf_mat: Material, bloom_mat: Material) -> void:
	_add_box(sz, pos + Vector3(0.0, sz.y * 0.5, 0.0), wood_dark)
	_add_box(Vector3(sz.x - 0.10, 0.06, sz.z - 0.10), pos + Vector3(0.0, sz.y - 0.02, 0.0), soil_mat)
	var count: int = 3
	for i in range(count):
		var t: float = -0.32 + float(i) * 0.32
		var off := Vector3(t * sz.x, sz.y + 0.04, 0.0) if sz.x > sz.z else Vector3(0.0, sz.y + 0.04, t * sz.z)
		var base_p: Vector3 = pos + off
		_add_box(Vector3(0.24, 0.22, 0.06), base_p + Vector3(0.0, 0.09, 0.0), leaf_mat, Vector3(16.0, float(i) * 35.0, 12.0))
		_add_box(Vector3(0.24, 0.22, 0.06), base_p + Vector3(0.0, 0.09, 0.0), leaf_mat, Vector3(-16.0, float(i) * 35.0 + 70.0, -12.0))
		if i == 1:
			_add_box(Vector3(0.08, 0.08, 0.08), base_p + Vector3(-0.05, 0.20, 0.03), bloom_mat)
			_add_box(Vector3(0.07, 0.07, 0.07), base_p + Vector3(0.06, 0.22, -0.02), bloom_mat)
	_add_collider(Vector3(sz.x + 0.08, 0.8, sz.z + 0.08), pos + Vector3(0.0, 0.4, 0.0))


func _build_jar_shelf(pos: Vector3, wood_warm: Material, wood_dark: Material, jar_a: Material, jar_b: Material, clay: Material) -> void:
	_add_box(Vector3(1.55, 0.07, 0.34), pos, wood_warm)
	_add_box(Vector3(1.55, 0.07, 0.34), pos + Vector3(0.0, 0.44, 0.0), wood_warm)
	_add_box(Vector3(0.08, 0.52, 0.28), pos + Vector3(-0.68, 0.20, -0.02), wood_dark)
	_add_box(Vector3(0.08, 0.52, 0.28), pos + Vector3(0.68, 0.20, -0.02), wood_dark)
	for ji in range(-2, 3):
		var jx: float = float(ji) * 0.26
		_add_cylinder(0.06, 0.18, pos + Vector3(jx, 0.12, 0.02), jar_a if (ji % 2 == 0) else jar_b)
		_add_cylinder(0.055, 0.16, pos + Vector3(jx * 0.9, 0.55, 0.02), clay if (ji == 0) else jar_b)


func _build_crate(pos: Vector3, sz: float, wood_warm: Material, wood_dark: Material) -> void:
	_add_box(Vector3(sz, sz, sz), pos + Vector3(0.0, sz * 0.5, 0.0), wood_warm)
	_add_box(Vector3(sz + 0.04, 0.07, sz + 0.04), pos + Vector3(0.0, sz - 0.04, 0.0), wood_dark)
	_add_box(Vector3(sz + 0.04, 0.07, sz + 0.04), pos + Vector3(0.0, 0.04, 0.0), wood_dark)
	_add_collider(Vector3(sz + 0.04, sz, sz + 0.04), pos + Vector3(0.0, sz * 0.5, 0.0))


func _build_potted_plant(pos: Vector3, radius: float, pot_mat: Material, soil_mat: Material, leaf_mat: Material, bloom_mat: Material) -> void:
	_add_local_pot(self, pos, radius, pot_mat, soil_mat, leaf_mat, bloom_mat)


func _add_local_pot(parent: Node3D, pos: Vector3, radius: float, pot_mat: Material, soil_mat: Material, leaf_mat: Material, bloom_mat: Material) -> void:
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius * 0.72
	cyl.height = radius * 1.5
	cyl.radial_segments = 8
	var pot_mi := MeshInstance3D.new()
	pot_mi.mesh = cyl
	pot_mi.material_override = pot_mat
	pot_mi.position = pos + Vector3(0.0, radius * 0.75, 0.0)
	parent.add_child(pot_mi)
	parent.add_child(_make_box_node(Vector3(radius * 1.5, 0.04, radius * 1.5), pos + Vector3(0.0, radius * 1.48, 0.0), soil_mat))
	# Crossed angled leaf blades for organic plant silhouette instead of a single cube
	for ang in [-35.0, 25.0, 85.0]:
		var leaf_mi := _make_box_node(Vector3(radius * 1.6, radius * 1.3, radius * 0.34), pos + Vector3(0.0, radius * 2.1, 0.0), leaf_mat)
		leaf_mi.rotation_degrees = Vector3(14.0, ang, ang * 0.2)
		parent.add_child(leaf_mi)
	if bloom_mat != leaf_mat:
		parent.add_child(_make_box_node(Vector3(radius * 0.50, radius * 0.50, radius * 0.50), pos + Vector3(-radius * 0.25, radius * 2.75, 0.03), bloom_mat))
		parent.add_child(_make_box_node(Vector3(radius * 0.44, radius * 0.44, radius * 0.44), pos + Vector3(radius * 0.22, radius * 2.82, -0.03), bloom_mat))


func _add_cone_bundle(pos: Vector3, leaf_mat: Material, tie_mat: Material) -> void:
	# Tapered hanging herb bundle tied with parchment twine
	_add_cylinder(0.035, 0.12, pos + Vector3(0.0, 0.24, 0.0), tie_mat)
	var mi := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.035
	cone.bottom_radius = 0.11
	cone.height = 0.38
	cone.radial_segments = 8
	mi.mesh = cone
	mi.material_override = leaf_mat
	mi.position = pos
	add_child(mi)


func _add_mini_lantern(pos: Vector3, iron_mat: Material, glass_mat: Material) -> void:
	_add_box(Vector3(0.18, 0.04, 0.18), pos + Vector3(0.0, 0.02, 0.0), iron_mat)
	var core := _add_cylinder(0.055, 0.14, pos + Vector3(0.0, 0.10, 0.0), glass_mat, Vector3.ZERO, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_animated_flames.append({"node": core, "phase": pos.x * 1.2 + pos.z})
	_add_box(Vector3(0.20, 0.05, 0.20), pos + Vector3(0.0, 0.19, 0.0), iron_mat)
	_add_box(Vector3(0.10, 0.05, 0.10), pos + Vector3(0.0, 0.24, 0.0), iron_mat)


func _add_room_omni(pos: Vector3, col: Color, energy: float, light_range: float) -> void:
	if _omni_count >= 3:
		return
	var light := BuildingStandards.configure_shadowless_omni(pos, col, energy, light_range, 1.2)
	add_child(light)
	_omni_count += 1


func _spawn_spores() -> void:
	var spore_mat := _mat_solid(Color(0.76, 0.94, 0.68, 0.85), 0.2, 0.0, 1.0, Color(0.64, 0.88, 0.56))
	spore_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spore_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	spore_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var q := QuadMesh.new()
	q.size = Vector2(0.05, 0.05)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4208
	for _i in range(12):
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = spore_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var bp := Vector3(rng.randf_range(0.8, 5.2), rng.randf_range(0.65, 2.15), rng.randf_range(-2.9, 2.6))
		mi.position = bp
		add_child(mi)
		_dust_motes.append({"node": mi, "base": bp, "phase": rng.randf_range(0.0, TAU)})


func _make_box_node(size: Vector3, pos: Vector3, mat: Material, cast_mode: int = GeometryInstance3D.SHADOW_CASTING_SETTING_ON) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = cast_mode
	return mi


func _add_box(size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, cast_mode: int = GeometryInstance3D.SHADOW_CASTING_SETTING_ON) -> MeshInstance3D:
	var mi := _make_box_node(size, pos, mat, cast_mode)
	mi.rotation_degrees = rot_deg
	add_child(mi)
	return mi


func _add_cylinder(radius: float, height: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, cast_mode: int = GeometryInstance3D.SHADOW_CASTING_SETTING_ON) -> MeshInstance3D:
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
	add_child(mi)
	return mi


func _add_collider(size: Vector3, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	add_child(body)
